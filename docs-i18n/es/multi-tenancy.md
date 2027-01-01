# Multiinquilino: clientes separados en una sola instalación

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/multi-tenancy.md).*

Una instalación que nunca añade un inquilino se comporta exactamente como antes: nada de lo que sigue cambia nada hasta
que ejecuta `denis tenant add`. Con un inquilino, DENIS da a un segundo (o centésimo) cliente su propia base de datos,
su detector, sus trabajos en segundo plano y su consola, servidos desde el mismo proceso en marcha, sin que nada de un
cliente sea accesible desde otro.

## Añadir un inquilino

```bash
denis tenant add acme --name "Acme"
denis tenant set-hosts acme acme.msp.example
```

`add` solo registra el inquilino; el siguiente arranque de `denis run` crea su base de datos
(`<data dir>/tenants/acme.db`), arranca su entorno de ejecución y su consola, y crea su primer administrador con una
contraseña de un solo uso, igual que hace el primer arranque de una instalación. La contraseña se escribe en
`first-admin-password` en la carpeta de datos del propio inquilino (`<data dir>/tenants/acme/first-admin-password`,
legible solo por la cuenta del servicio; el registro solo dice dónde está), debe cambiarse en el primer inicio de sesión
en el nombre de host del inquilino, y el archivo se borra entonces.
`set-hosts` le da el nombre de host en el que responde su consola (la cabecera `Host` de una petición elige el
inquilino); no indique ningún host para borrarlos, y se rechaza un host que ya reclama otro inquilino.
Un inquilino añadido mientras DENIS está en marcha se sirve tras el siguiente reinicio.

Una vez añadido, un inquilino tiene sus propios:

* base de datos, detector y trabajos en segundo plano (captura, sondeos, alertas, copias de seguridad);
* usuarios, marca, ajustes, integraciones, canales de notificación y registro de auditoría;
* tokens de agente: emitidos en la consola de ese inquilino, o con `denis agent-token issue --tenant acme`, y que
  informan solo a ese inquilino, a través del mismo puerto de ingesta que los demás inquilinos.

Los **ajustes de toda la instalación** (actualizaciones, reinicio, TLS, interfaces de captura, la licencia (una por
instalación: los dispositivos activos de todos los inquilinos se suman contra ella, vea
[Licencias](licensing.md#inquilinos-dentro-de-una-instalación)), datos KEV/GeoIP, inicio de sesión único) se rechazan en
la consola de un inquilino: responden que lo gestiona el operador de esta instalación. El control de puertos (NAC) se
configura por inquilino.

Otras órdenes: `denis tenant list`, `denis tenant suspend <id>` / `resume <id>` y
`denis tenant limit <id> [key] [value]` (abajo).

**Suspender un inquilino lo detiene todo, sin reiniciar.** Un `denis run` en marcha detecta el cambio en unos
segundos: los agentes del inquilino reciben `503`, su consola rechaza las peticiones y se detienen todos sus trabajos
en segundo plano (canales de notificación, exportación SIEM, conectores de control de puertos, importaciones de la
nube y de escáneres, copias de seguridad, Autopilot y sus suscriptores por teléfono). Dos trabajos siguen funcionando,
porque una suspensión detiene el trabajo nuevo y nunca el camino de vuelta: el que libera las acciones de aplicación
cuando vence su plazo, y el que compara el libro de acciones con los equipos. Un bloqueo puesto para una hora sigue
terminando pasada la hora mientras el inquilino está suspendido. Desde la 4.6.2, el segundo solo lee y libera mientras
el inquilino está suspendido (o ya no está en el almacén de control): no se vuelve a poner un bloqueo que se haya
debilitado en el dispositivo, y la acción dice por qué (*Este inquilino está suspendido*). Desde la 4.10.1 esto vale
también cuando DENIS arranca con un inquilino suspendido: el inquilino se carga solo con esos dos trabajos en marcha,
y reanudarlo no necesita un reinicio. No se borra nada, y los agentes conservan su cola y la envían al reanudar.
`resume` vuelve a aceptar los agentes de inmediato y arranca los trabajos que se pueden reconstruir; los pocos que
poseen algo que no se puede reconstruir (tareas puntuales) permanecen detenidos hasta el siguiente reinicio de DENIS.

### Límites y lista de salida permitida (los fija el MSP, no el inquilino)

Los administradores del propio inquilino no pueden cambiarlos; viven en el almacén de control:

```bash
denis tenant limit acme                                  # show all, with their defaults
denis tenant limit acme ingest.agent_backup_quota_mb 5000
denis tenant limit acme egress.allow "10.20.0.0/16, siem.acme.example"
denis tenant limit acme ingest.agent_backup_quota_mb     # no value: back to the default
```

| Clave | Significado | Predeterminado |
|---|---|---|
| `ingest.max_concurrent_applies` | Informes de agentes aplicados (o esperando el bloqueo de aplicación del inquilino) a la vez. A los que sobran se responde `429` con `Retry-After`; los agentes reintentan. Un agente tiene como máximo uno de ellos (4.10.1). Se lee al arrancar. | 4 (1-64) |
| `ingest.max_requests_per_minute` | Peticiones por minuto para un token de agente (`429` por encima). `0` = sin límite. | 120 |
| `ingest.agent_backup_quota_mb` | Tamaño total de las copias de seguridad que pueden subir los agentes de este inquilino (contando lo que libera la depuración hasta el número que se conserva). Superado, una subida recibe `507` y Estado muestra un aviso a ese inquilino. `0` = sin límite. Una sola subida sigue limitada a 500 MiB. | 20480 |
| `storage.own_backups_max` | Cuántas copias de seguridad propias puede tener el inquilino, a mano y programadas juntas, en todos los lugares (4.10.1). En el límite, una copia a mano se rechaza (`507`, código `tenant_backup_limit`), y una programada ocupa el lugar de la programada más antigua (si no hay ninguna, se rechaza y se comunica como copia fallida). Bajar el límite no elimina nada. Aparte de él, no se hace ninguna copia que deje libre menos del 5 % del disco (como máximo 5 GiB). `0` = sin límite. | 30 |
| `egress.allow` | Direcciones, redes CIDR o nombres de host que las integraciones del inquilino pueden alcanzar aunque sean privados (vea más abajo). | vacío |

Los límites se aplican a un DENIS en marcha en cuestión de segundos. Si el almacén de control no se puede leer durante un momento, el inquilino conserva los límites y la lista de permitidos que tenía (un error de lectura nunca se toma por «no hay nada puesto»), una suspensión o reanudación se sigue aplicando y Estado muestra *Límites del inquilino del almacén de control* tras tres intentos fallidos seguidos; la siguiente consulta correcta aplica los valores actuales. Si no se puede leer cuando DENIS arranca, el inquilino arranca con los valores predeterminados incorporados y sin lista de permitidos adicional (el estado más restrictivo que tiene el código; no se amplía nada) hasta que pueda. Una subida se escribe en disco a medida que llega (nunca se
mantiene entera en memoria) y se rechaza en cuanto supera el tope o la cuota, sin dejar ningún archivo parcial.

### A qué pueden conectarse las integraciones de un inquilino

Todos los inquilinos salvo `default` se consideran no fiables respecto a la posición de red del equipo del MSP. Para los
webhooks y canales de notificación de un inquilino (incluidos los servidores de correo), la exportación SIEM, los
conectores de control de puertos (API HTTP y switches SNMP), las importaciones de la nube, de la CMDB y de
escáneres, los servidores de directorio (LDAP) y los puntos de acceso de IA, DENIS se niega a conectarse a: direcciones
de loopback, de enlace local (incluida la dirección de metadatos de la nube 169.254.169.254), sin especificar,
multidifusión y difusión, **las direcciones propias del equipo de DENIS** y los rangos privados (RFC 1918,
100.64.0.0/10, IPv6 local única fc00::/7), salvo que el MSP los permita para ese inquilino con `egress.allow`. Un nombre
de host se resuelve y se comprueba **cada** dirección a la que resuelve, en el momento de conectar y sobre la dirección
que realmente se usa (un nombre que responde de otra forma la segunda vez no puede llegar a una dirección denegada);
un nombre que apunta en parte a una dirección denegada se rechaza entero. El inquilino `default` no cambia.

Los switches y cortafuegos de un inquilino suelen estar en la red privada del cliente: permita el rango del cliente
(y nada más amplio) para el inquilino, por ejemplo `10.20.0.0/16`. Un destino inalcanzable muestra el rechazo en el
texto de error propio del conector o del canal.

## Mover un cliente dentro o fuera

```bash
denis tenant export acme --to acme-2026-10-01.db
denis tenant import acme --from acme-2026-10-01.db --name "Acme"
```

`export` escribe la base de datos de un inquilino como una base de datos independiente de DENIS: es seguro ejecutarlo
con DENIS en marcha, se puede abrir con `denis serve --db`, se puede ejecutar como su propia instalación o importar en
otro sitio. `default` exporta la base de datos de la propia instalación. `import` trae una base de datos independiente
(el `denis.db` de una instalación, una copia de seguridad, la exportación de otra instalación) como un inquilino
nuevo; el archivo de origen nunca se cambia. Tras una importación todos vuelven a iniciar sesión (desde la 4.10.1);
las cuentas y contraseñas son las que había cuando se hizo el archivo, así que revíselas si desde entonces se
desactivó o cambió alguna. Los agentes de un cliente importado necesitan que se reescriba su token actual con el
prefijo del inquilino (`dat_<id>_…` en lugar de `dat_…`): los tokens se almacenan como hash, así que DENIS no puede
hacerlo por usted.

**Quitar un inquilino.** Detenga primero DENIS (la orden se niega mientras se ejecuta). `denis tenant delete acme --yes` elimina el registro (nombres de host de la consola, límites,
pertenencias de operadores) y renombra el archivo de base de datos del inquilino a `acme.db.deleted`; borre ese
archivo usted mismo cuando esté seguro. En una instalación PostgreSQL (`--database-url`, Experimental) elimina el
esquema y el rol del inquilino con todo lo que contienen, definitivamente. `default` no se puede borrar. Desde la
4.10.1 también se renombran las carpetas del inquilino (sus copias y las de sus agentes, en cada lugar para copias), a
`acme.deleted-<time>`; un lugar cuyo disco no está se nombra y le queda a usted por limpiar. El borrado consta en el
registro de auditoría de la instalación (`tenant.delete`; uno que falló a medias es `tenant.delete_failed`, 4.11.0).

Cuando hay acciones de aplicación del inquilino aún en vigor en sus equipos (bloqueos, cuarentenas, puertos), DENIS
nunca las libera una vez que el inquilino ya no está, así que desde la 4.10.1 la orden se detiene y le pide que elija:

* `denis tenant delete acme --yes --release-first`: la orden libera cada acción, relee el dispositivo,
  vuelve a contar lo que sigue en vigor y después borra el inquilino. Si una no se puede liberar (un dispositivo que
  no responde) o el recuento no es cero, no se borra nada y DENIS lo vuelve a intentar cuando arranca.
* `denis tenant delete acme --yes --leave-actions-in-force`: borra el inquilino y deja las acciones en los equipos
  definitivamente; usted las deshace allí a mano. El número se escribe en el registro de auditoría.

Si un inquilino ya no está en la lista de inquilinos pero su archivo de base de datos (en PostgreSQL: su esquema) sigue
ahí, la orden no puede contar sus acciones y no borra nada. Compruebe sus equipos y añada después
`--delete-uncounted` (4.10.1).

También puede liberarlas antes en la consola del inquilino. La liberación se probó con simuladores, no en equipos
reales mediante esta orden (usa la misma vía que la liberación de una acción con plazo).

**Volver a usar un id (4.10.1).** `denis tenant add` y `denis tenant import` rechazan un id mientras haya archivos de
un inquilino anterior con ese id, y los nombran: un cliente nuevo nunca ve las copias del anterior. Un DENIS en marcha
que todavía tiene el inquilino borrado no sirve el nuevo a partir de él: la consola del inquilino nuevo responde `503
tenant_not_running` y sus agentes reciben `503` hasta que se reinicia DENIS.

**Inquilinos en PostgreSQL (Experimental).** `denis tenant move-to-postgres --database-url ...` copia el almacén de
control y los archivos SQLite de los inquilinos a la base de datos de una instalación que se ejecuta con
`--database-url`, para que un par de nodos pueda ejecutar los mismos inquilinos. Detenga antes DENIS; `--dry-run` muestra
lo que pasaría. Los archivos SQLite no se tocan, después se comprueba cada tabla y la orden se puede volver a ejecutar
tras una interrupción. Vea
[Alta disponibilidad](high-availability.md#el-esquema-de-control-y-los-esquemas-de-inquilinos-en-postgresql-44).

**Los secretos de otra instalación no se trasladan.** Los secretos sellados (credenciales de conectores, webhooks y
contraseñas de canales, claves de IA) solo se pueden leer con la clave de la instalación que los selló. Al importar,
un secreto que esta instalación no puede leer se elimina y se lista como «volver a introducir» (Ajustes muestra lo que
falta, el mismo aviso que después de restaurar una copia de seguridad), y una entrada de auditoría
`tenant.secrets.reentry_required` los nombra. Nunca detiene la importación. Los secretos que sí se descifran (una
exportación de esta misma instalación) se conservan. En un arranque posterior no se elimina nada por una clave
equivocada: cuando la clave de datos de un inquilino no se abre con el `secrets.key` actual, o falta ese archivo, el
inquilino no se abre (503) y su base de datos se queda como está hasta que vuelva la clave correcta (4.10.1).

**Una base de datos sabe a qué inquilino pertenece.** Cada base de datos de inquilino lleva su identificador de
inquilino (marcado cuando se crea o importa el inquilino; las bases de datos antiguas se marcan en su primera apertura).
Un archivo colocado en el hueco de otro inquilino (por ejemplo, restaurar `acme.db` sobre `globex.db`) se rechaza con un
error claro y ese inquilino se deja fuera, 503, en lugar de servir los datos del cliente equivocado.

## Cuentas de operador del MSP

Aparte de los usuarios propios de cada inquilino, un **operador** es un técnico que trabaja en varios clientes sin tener
un inicio de sesión separado en cada uno:

```bash
denis operator add alex                  # prints a one-time password, shown once
denis operator grant alex acme editor    # role: viewer, editor or admin
denis operator revoke alex acme
denis operator disable alex              # ends their sessions; enable reverses it
denis operator reset-password alex
denis operator delete alex
```

Un operador inicia sesión en `/operator.html` en la consola propia de la instalación, ve los inquilinos que se le han
concedido y, de cada uno, el número de dispositivos, las alertas abiertas, los sitios y el último informe de agente, y
abre uno para trabajar dentro de él con el rol concedido. Un operador que tiene un segundo factor solo ve estas cifras
después de demostrarlo en esta sesión (4.10.1). El registro de auditoría propio de ese inquilino lo anota como
`operator:<name>`, no como uno de los usuarios del inquilino; la política de inicio de sesión propia del inquilino
(SSO, 2FA obligatorio) no se le aplica, y no puede usar las páginas de cuenta del inquilino. El acceso se vuelve a
comprobar en cada petición, así que una revocación o desactivación surte efecto de inmediato, no en el siguiente
inicio de sesión.

**Las órdenes funcionan con DENIS en marcha (4.9.0).** Los operadores, los clientes del MSP, los inquilinos, el dominio
del portal y la clave de firma del MSP se guardan en el almacén de control, el archivo `control.db` del directorio de
datos (con `--database-url`, el esquema `denis_control`). DENIS crea el archivo en su primer arranque, y todas las
órdenes `denis operator`, `denis tenant` y `denis msp` escriben en ese mismo archivo, así que el DENIS en marcha ve el
cambio en su siguiente petición: un operador añadido y con permisos inicia sesión de inmediato, sin reiniciar
(verificado con una prueba que arranca DENIS y añade el operador después). Indique a las órdenes el directorio de datos
del DENIS en marcha (`--data-dir` o `DENIS_DATA_DIR`; sin él, `denis operator` y `denis tenant` usan la carpeta actual,
y `denis msp` la carpeta de `--db`): si apunta a otro sitio, una orden escribe un `control.db` propio que el DENIS en
marcha nunca lee. Hasta la 4.8, una instalación que no tenía `control.db` al arrancar DENIS funcionaba con un almacén en
memoria, y un operador añadido después se rechazaba (`invalid_credentials`) hasta un reinicio. No hay que mover nada
para la 4.9.0: lo que una orden escribió en el archivo se lee en el primer arranque, y el almacén en memoria estaba
vacío en cada arranque.

**Cuando no se puede crear el archivo** (un directorio de datos en el que DENIS no puede escribir, sus permisos), DENIS
arranca igualmente y la consola funciona, pero se rechaza todo cambio en el almacén de control en lugar de mantenerlo en
memoria hasta el siguiente reinicio: las rutas de administración del MSP responden `503` con el código
`control_store_not_durable`, y Estado muestra un aviso con el mismo código, el archivo y el motivo. Dé al servicio de
DENIS permiso de escritura en su directorio de datos y reinicie DENIS. Un `control.db` que existe pero no se puede abrir
detiene el arranque, como antes.

**El almacén de control en las copias de seguridad (4.9.0).** Toda copia de seguridad de la base de datos propia de la
instalación en SQLite lleva una instantánea de `control.db` (operadores y sus segundos factores, clientes remotos, las
claves de firma de los vínculos, inquilinos y sus nombres de host, ajustes del MSP), tomada de forma coherente, con los
valores sellados todavía sellados con `secrets.key`, sin sesiones ni códigos de traspaso. La copia de un inquilino, una
exportación de inquilino y la copia enviada a un MSP con `--backup-upstream` nunca la llevan: la copia del MSP solo
restaura la base de datos, y los operadores y vínculos de clientes vuelven desde la copia local de la propia instalación;
una copia importada como inquilino pierde su parte de control. Cuando no se puede tomar el almacén de control, la copia
de la base de datos se hace igualmente, sin él, y se dice en la propia copia, en el registro de auditoría y en Estado
(`backup_without_control_part`). `denis restore <backup>` (con DENIS detenido, ejecutado como el usuario del servicio)
comprueba primero la copia y su parte de control, después pone ambas en su sitio y conserva los archivos que había como
`*.before-restore-<time>`; una copia hecha antes de la 4.9.0 restaura la base de datos y deja `control.db` como está. Lo
que una restauración de la parte de control trae de vuelta y lo que quita (vuelven operadores borrados desde entonces,
los clientes emparejados desde entonces deben emparejarse de nuevo, los inquilinos creados desde entonces dejan de
figurar) y lo que pasa con la clave de otra instalación (la aplicación de autenticación de un operador que no se abre
rechaza códigos hasta `denis operator reset-factors <name>`; una clave de vínculo que no se abre no firma nada) está en
[Operación](operations.md#copia-de-seguridad-y-restauración). En PostgreSQL, el almacén de control es el esquema
`denis_control` de la base de datos: la copia de la consola solo vuelca el esquema propio del almacén y no lo contiene;
lo conservan el volcado previo a una actualización y la copia propia de la base de datos (documentado; no ejecutado en
un servidor PostgreSQL real).

**Segundo factor (4.1).** Cada operador puede registrar un segundo factor en la página de operador: una aplicación de
autenticación (TOTP) o una clave de acceso, que solo se registra y se quita con la contraseña (y una prueba reciente
una vez que existe un factor). Es obligatorio, no opcional, siempre que un operador llegue a un cliente de forma
remota: abrir un cliente del MSP y cada petición posterior necesitan un factor registrado y una prueba en la sesión
actual, y las peticiones peligrosas necesitan una prueba de los últimos 10 minutos. Cambiar la lista de clientes del
MSP necesita un factor, una prueba reciente y la contraseña. Desde la 4.7.0, un operador que tiene un factor
registrado también lo demuestra en la sesión actual antes de trabajar en un inquilino de esta instalación (incluido
`default`). Desde la 4.10.1 la página de operador lo pide justo después de la contraseña: hasta la prueba no muestra
ningún cliente, inquilino ni cifra, y cualquier otra petición de esa sesión se rechaza (código `stepup_required` en
las rutas propias de la página de operador, `operator_stepup_required` en la consola de un inquilino).

**Exigirlo.** `denis operator require-factor on` pide un segundo factor a cada operador, también para los inquilinos
de esta instalación: quien no lo tiene solo puede configurarlo (`operator_second_factor_required`). Una instalación
cuyo primer operador se crea con la 4.10.1 o posterior empieza con esto activado; una existente se queda como está
hasta que lo active (lo dice la tarjeta Técnicos). Mientras está desactivado, un operador sin factor sigue abriendo un
inquilino de esta instalación solo con la contraseña, así que haga que cada operador registre uno. `off` lo revierte,
y sin palabra la orden dice qué está puesto. Un factor también se puede configurar y demostrar con la gestión remota
de clientes desactivada; solo necesita la clave secreta de la instalación. La configuración del primer factor de un
operador se anuncia en todos los canales de notificación, porque hasta entonces basta la contraseña para hacerla.

`denis operator reset-factors <name>` quita los factores de un operador y, desde la 4.10.1, cierra todas sus sesiones.
Los códigos erróneos bloquean la sesión en la que se escribieron, y 25 erróneos de todas las sesiones juntas bloquean
las demás sesiones del operador (con un anuncio: puede que alguien conozca la contraseña), nunca una que ya haya
demostrado un factor. Un operador conserva como máximo 20 sesiones; un inicio de sesión más termina la más antigua. Lo
que `denis operator` cambia desde la terminal queda en el registro de auditoría de la instalación como un cambio hecho
en la consola (`msp.technician.*`, por `command line`). Las horas de las pruebas solo se guardan en memoria, así que
un reinicio o una conmutación por error pide una prueba nueva. Vea [Gestión de MSP](msp-management.md).

## Qué significa el aislamiento en la práctica

Cada ruta se comprueba contra el inquilino con sesión iniciada: ninguna respuesta, exportación, copia de seguridad,
canal de notificación ni alerta contiene nunca datos de otro inquilino, y una petición que nombre identificadores de
otro inquilino (un dispositivo, un agente, un usuario) se rechaza como si no existiera. Los datos de enriquecimiento de
toda la instalación (DNS inverso, GeoIP) se comparten, por diseño, ya que describen la internet pública, no a un
cliente.

## Límites conocidos

El aislamiento de los *datos* está incorporado en la estructura (cada inquilino tiene su propia base de datos, usuarios,
detector, alertas y consola, y cada petición se comprueba contra el inquilino de su nombre de host). El aislamiento de la
*capacidad* y de algunos controles operativos no es completo. Cuente con unos diez inquilinos de confianza por
instalación; más funciona, pero estos límites empiezan a importar.

* **Un inquilino que no se carga no detiene a los demás.** Si la base de datos de un inquilino no se puede abrir (por
  ejemplo, está corrupta, quedó en un esquema más nuevo o pertenece a otro inquilino), DENIS lo registra, arranca todo lo
  demás y responde 503 en el host de ese inquilino hasta que se corrija la causa y se reinicie DENIS. Compruebe el
  registro después de cada arranque y de cada actualización. La copia de seguridad automática que se hace antes de una
  actualización cubre la base de datos de **todos** los inquilinos, y una vuelta atrás automática los restaura todos (los
  archivos más nuevos se conservan junto a ellos), así que el programa antiguo nunca se encuentra con una base de datos
  que rechaza.
* **Limitadores compartidos.** La compuerta de comprobación de contraseñas (Argon2; como máximo cuatro comprobaciones
  a la vez, con un puesto reservado para quienes ya han iniciado sesión) y el freno a los tokens de agente
  erróneos (por dirección de origen) son compartidos, así que una avalancha de inicios de sesión o un intento de adivinar
  tokens de un inquilino puede ralentizar o bloquear a otro. La propia ingesta de agentes tiene, por inquilino, bloqueos
  de aplicación, concurrencia, ritmo de peticiones y cuota de copias (arriba).
* **Una clave maestra para toda la instalación, una clave de datos por inquilino (4.4).** Los secretos sellados de cada
  inquilino se cifran con una clave de datos de ese inquilino, que abre la única clave de la instalación
  (`secrets.key`), así que quien tenga esa clave y la base de datos sigue pudiendo leer los secretos de todos los
  inquilinos. Un texto cifrado copiado de la base de datos de un inquilino a la de otro no se abre (el inquilino forma
  parte de lo que se autentica). La clave de datos se puede cambiar por inquilino y la clave maestra cuando se quiera
  ([Gestión de claves](key-management.md)). Las instalaciones que todavía no han arrancado la 4.4 siguen teniendo la
  única clave para todos; el primer arranque de la 4.4 las migra
  ([Seguridad](security.md#actualizar-el-formato-de-los-secretos-44)). Un inquilino importado de **otra instalación**
  trae secretos sellados con la clave de aquella: las credenciales de conectores se eliminan y se listan para volver a
  introducirlas, y las aplicaciones de autenticación (que nunca se eliminan, porque eso desactivaría el segundo paso) no
  se abren aquí, así que los códigos de esas personas se rechazan. El aviso auditado de la importación
  (`tenant.secrets.reentry_required`) lista ambas cosas; restablezca cada aplicación de autenticación listada
  (*Usuarios*, o `denis user reset-mfa`) para que la persona la configure de nuevo.
* **El uso de disco solo está acotado en parte.** Las copias de seguridad de agentes tienen una cuota de bytes por
  inquilino, las copias propias de un inquilino están limitadas en número, y no se hace ninguna copia que deje libre
  menos del 5 % del disco (como máximo 5 GiB); el crecimiento de los datos propios de un inquilino se limita con sus
  ajustes de retención, no con un tope de tamaño, así que un inquilino todavía puede llenar el disco de todos.
* **Un inquilino nuevo necesita un reinicio** para arrancar sus trabajos y su consola (los inquilinos se cargan cuando
  DENIS arranca). `denis tenant delete` quita un inquilino (arriba).
* **Datos de enriquecimiento compartidos.** Las consultas de DNS inverso y GeoIP son de toda la instalación, por diseño.
* **Los correos no enlazan a la consola de un inquilino.** `--public-url` es la dirección del inquilino `default`. Los
  correos de informes programados y los avisos de aplicación automática de un inquilino no llevan enlace a la consola; el
  aviso dice en su lugar dónde encontrar la acción.
* **La alta disponibilidad con inquilinos es Experimental (4.4).** Con `--database-url`, los inquilinos viven en la base
  de datos (un esquema y un rol de base de datos cada uno) y los dos nodos de un par los ejecutan; los inquilinos que
  todavía estén en archivos SQLite se rechazan al arrancar hasta que `denis tenant move-to-postgres` los haya copiado.
  Todavía no se ha medido con muchos inquilinos. Vea
  [Alta disponibilidad](high-availability.md#el-esquema-de-control-y-los-esquemas-de-inquilinos-en-postgresql-44).
* **Un nombre de loopback de otro lugar no llega a ningún inquilino** (4.10.1): con inquilinos, una petición cuyo
  `Host` es `localhost` o una dirección de loopback pertenece al inquilino predeterminado solo cuando viene del propio
  equipo (o DENIS escucha solo en loopback). Detrás de un puerto de contenedor publicado, la petición viene de la red
  del contenedor y recibe un 404 que lo dice: arranque DENIS con `--allowed-host localhost` (`DENIS_ALLOWED_HOSTS`) y
  publique el puerto solo en `127.0.0.1`.
* **Las cuentas que creó un técnico se quedan** (4.10.1): una cuenta que el técnico de un operador creó en la consola
  de un inquilino no termina cuando el técnico se va. La página Usuarios la marca («creada por un técnico que se ha
  ido»); decide el administrador del inquilino. Las cuentas creadas antes de la 4.10.1 no tienen marca (el registro de
  auditoría nombra a quien las creó).
* **Los proxies inversos deben pasar el nombre de host** (`proxy_set_header Host $host;`). Un proxy que reescriba el host
  a `127.0.0.1` envía el tráfico de todos los inquilinos a la consola predeterminada, donde las credenciales no coinciden
  (falla cerrando, pero nadie puede iniciar sesión).

## Todavía no construido

* Inicio de sesión único y claves de acceso dentro de la consola propia de un inquilino.
* La consola de un inquilino muestra los controles de toda la instalación como gestionados por el operador de esta
  instalación en lugar de ocultarlos por completo.

* Los inquilinos en PostgreSQL están construidos, pero son **Experimental** (4.4): vea el límite de arriba. No hecho:
  medir con 10, 50 y 100 inquilinos y una ejecución en un servicio PostgreSQL gestionado. No se promete ningún número de
  inquilinos por servidor en PostgreSQL.

## Detalles de la consola

Explicaciones que antes se mostraban impresas en las pantallas de la consola. La consola muestra una versión breve detrás del pequeño botón (i) que hay después de la etiqueta que explica; «Más en la documentación» lleva aquí.

* Una fila por sitio (número de dispositivos, alertas abiertas, último informe). Útil cuando gestiona más de un par de sitios: un MSP con varios clientes, o una empresa con varias oficinas.
* Cuántas de las copias de seguridad subidas por cada cliente conserva esta instalación: primero la más reciente de cada día, después otras (4.10.1); lo que pasa del número se elimina automáticamente. Solo es relevante cuando los clientes envían copias aquí.

<!-- source-sha256: 06dc3c4fe1def62abd29c6267f03325951e8c8cb79858a37d12a60e282a145be -->
