# Seguridad

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/security.md).*

DENIS es software de seguridad, así que su propia seguridad importa. Esta página dice qué protege, cómo y, con la misma
importancia, qué **no** hace, para que pueda evaluarlo con honradez.

## Modelo de amenazas

| Activo | Amenaza | Controles |
|---|---|---|
| Inventario y alertas | lectura o cambio no autorizados | inicio de sesión, roles, registro de auditoría, solo loopback de forma predeterminada |
| Cuentas de usuario | adivinación de contraseñas, robo de la base de datos, avalanchas de inicios de sesión | hashes Argon2id, bloqueo con espera creciente por cuenta y dirección, límites por dirección, un tope de comprobaciones de contraseña simultáneas ([detalles](#límites-de-inicio-de-sesión-y-bloqueo)), sin credenciales predeterminadas, cambio obligatorio en el primer inicio de sesión |
| Sesiones | robo, fijación, falsificación de petición entre sitios, cookie tossing | tokens aleatorios de 256 bits (solo se guarda su SHA-256), cookie HttpOnly + SameSite=Strict, detrás de TLS una cookie `__Host-` ([detalles](#la-cookie-de-sesión-4100)), caducidad por inactividad y absoluta, comprobación CSRF por cabecera propia en los cambios de estado, validación de `Host` contra el DNS rebinding mientras la consola escucha en loopback |
| Canal de los agentes | suplantación, inyección | un token por agente ligado a su id, revocable, con hash en reposo, limitado ante fallos, límites de tamaño, validación de entradas, límites de tiempo y de cantidad por informe ([detalles](#qué-acepta-un-maestro-de-un-agente)) |
| El proceso recolector | tramas de red maliciosas | cada analizador comprueba los límites y se prueba con fuzzing (los objetivos se enumeran en [Verificación realizada](#verificación-realizada)), los decodificadores de protocolos verifican las firmas, las cadenas de la red se depuran, límites de memoria en todas partes; un fallo dentro del analizador de paquetes se contiene a ese paquete, se cuenta y se muestra en la página Estado |
| Los navegadores de los usuarios | XSS almacenado mediante nombres de dispositivos | la interfaz construye el DOM solo con `textContent` (nunca cadenas HTML), Content-Security-Policy estricta (`default-src 'self'`), salida HTML/CSV escapada, inyección de fórmulas en CSV neutralizada |
| Lo que lee un asistente de IA (MCP, Experimental, desactivado de forma predeterminada) | un modelo guiado por texto oculto en nombres de dispositivos; un token de asistente filtrado; lectura más allá de los sitios del token | un token solo con `mcp:read`, de lector, como máximo 90 días, rechazado en todo lo demás; quince herramientas de solo lectura sobre lecturas existentes, recortadas a listas de campos permitidos; el texto observado se limpia y se oculta cuando parece una instrucción; cada llamada es una línea en un registro de llamadas encadenado por hashes antes de enviar la respuesta ([detalles](#asistentes-de-ia-mcp-experimental)) |
| Líneas de registro de equipos (la entrada de syslog, Experimental, desactivada de forma predeterminada) | una línea falsificada desde una red listada (UDP no tiene inicio de sesión); texto hostil en una línea; una avalancha; una línea tomada por algo que DENIS vio | solo remitentes listados, comprobados antes de analizar una línea o iniciar un protocolo de enlace TLS; disponibles TCP y TLS, TLS con certificados de cliente opcionales; una línea se guarda como *notificada*, nunca se escribe en el inventario y nunca es origen de una acción automática; texto limpiado, censurado, acotado y dibujado como texto; presupuestos por remitente y total y una cola acotada ([detalles](#la-entrada-de-syslog-experimental)) |
| El equipo anfitrión | privilegios | se ejecuta sin privilegios, solo con `CAP_NET_RAW`/`CAP_NET_ADMIN`; nunca ejecuta nada recibido de la red |

**Sin puertas traseras por diseño:** no hay ninguna credencial fija en el código, ninguna cuenta de mantenimiento ni
telemetría. La contraseña del primer administrador es aleatoria, se escribe una vez en un archivo de la carpeta de datos
que solo puede leer la cuenta del servicio (nunca en el registro), y debe cambiarse en el primer inicio de sesión.

**Conexiones salientes.** Además de las que configure usted mismo (canales de notificación, exportaciones, una URL de
maestro, importaciones de CMDB o de nube, un proveedor de IA), una instalación predeterminada hace por sí sola cinco tipos
de peticiones salientes. Las cuatro primeras no llevan nada sobre su red; la quinta, la consulta de nombres de direcciones
externas, lleva la única dirección que se consulta. Cada una puede desactivarse. DENIS no tiene informes de uso: ninguna de
ellas le dice a nadie cómo lo usa.

| Qué | Adónde | Con qué frecuencia | Se desactiva con |
|---|---|---|---|
| comprobación de actualizaciones | `api.github.com` | cada 6 horas (con las actualizaciones de seguridad automáticas activadas, también la lista de versiones cuando la más reciente empieza una línea menor nueva, y la descarga de una versión apta) | `--no-update-check` / `DENIS_NO_UPDATE_CHECK=1` (solo la instalación automática: *Ajustes → Sistema → Actualizaciones*) |
| comprobación de actualizaciones, alternativa | `usedenis.com`, solo cuando no se puede llegar a GitHub; ve su dirección y la versión pedida, nada más | con la comprobación de actualizaciones, solo mientras falla GitHub | *Ajustes → Sistema → Actualizaciones → Si GitHub no está disponible, probar usedenis.com* (activado de forma predeterminada), o `--no-update-check` |
| base de datos GeoIP (DB-IP Lite) | `db-ip.com` | mensualmente | *Ajustes → Captura → Inteligencia de red* (actualización automática desactivada, o su propio archivo MMDB) |
| fechas de fin de soporte | `endoflife.date` | semanalmente | *Ajustes → Datos → Versiones de software* |
| vulnerabilidades explotadas conocidas, y el archivo de todas las puntuaciones EPSS (un interruptor propio) | `www.cisa.gov`, `services.nvd.nist.gov`; el archivo de FIRST desde `epss.empiricalsecurity.com` | a diario; cada semana o cada mes donde esté así configurado (los ajustes guardados antes de la 4.11.0 conservan su intervalo) | *Ajustes → Datos → Versiones de software* |
| consultas de nombres de direcciones externas (DNS inverso) | el resolutor que usted defina (`1.1.1.1` de forma predeterminada); llega a saber la dirección consultada | cuando un dispositivo habla con una dirección pública no consultada antes, y cada 5 minutos para las direcciones públicas más usadas de la última hora cuya respuesta en caché ya no es reciente (como máximo 500) | *Ajustes → Captura → Inteligencia de red* (desactivado, o su propio resolutor) |

La página Estado también pregunta al resolutor propio de este ordenador por `example.com`, como máximo cada 5 minutos,
para saber si funciona la resolución de nombres. Con `--passive-only` o `--no-capture` no lo hace (desde la 4.10.1).

Seis más son **voluntarias**, desactivadas de forma predeterminada en lugar de activadas como las cinco anteriores: las
listas de bloqueo con las que `threat_list_match` compara las direcciones contactadas, **abuse.ch Feodo Tracker**,
**ThreatFox** y **URLhaus**, **Spamhaus DROP** y **ASN-DROP**, y **la lista de nodos de salida del Tor Project**, cada una
activada y programada (diaria, semanal o mensual) de forma independiente en *Ajustes → Datos → Fuentes de listas de
amenazas* ([detalles](detection-rules.md#threat_list_match-contacto-con-una-dirección-maliciosa-conocida-necesita---flows-y-una-lista-de-amenazas)).
Cada descarga es un simple GET del archivo público del editor (ThreatFox y URLhaus, desde la 4.4, son llamadas de API con su
Auth-Key gratuita de abuse.ch); no se envía nada sobre su red (los números AS de ASN-DROP se resuelven a redes sin conexión,
con la base de datos GeoIP local). ThreatFox (sus direcciones y sus indicadores de dominio) y URLhaus llevan su Auth-Key
gratuita de abuse.ch, introducida en *Ajustes → Datos → Fuentes de listas de amenazas* y guardada cifrada, o
`DENIS_ABUSECH_AUTH_KEY` como alternativa, enviada solo a `threatfox-api.abuse.ch` y `urlhaus-api.abuse.ch` por HTTPS, nunca
a lo largo de una redirección), y los indicadores de dominio de ThreatFox y URLhaus se comparan localmente con los nombres que
consultan los dispositivos (`dns_threat_domain`); ningún nombre que consulte un dispositivo sale jamás de su red. Desde la 4.3
un acierto solo en la lista de salidas de Tor lo notifica su propia regla de política, `anonymizer_contact` (media), y no como
`threat_list_match`. Activar cualquiera de ellas es la única excepción deliberada a «no se descarga nada salvo que lo pida»,
no un valor silencioso.

## Qué no protege DENIS (tenga presente)

* **HTTPS está activado de forma predeterminada**, para la consola y el puerto de agentes: un certificado que genera DENIS
  (de su propia autoridad local; se renueva automáticamente) o el suyo, sustituible en la consola sin reiniciar. Los
  navegadores avisan sobre el generado hasta que se confía en la CA (consulte
  [Implementación](deployment.md#acceder-a-la-interfaz-de-forma-segura-https-está-activado-de-forma-predeterminada)). `--no-tls` (HTTP sin cifrar)
  existe para un proxy inverso o un túnel SSH y nunca debería dar a una red. La clave de la CA generada y la clave del
  servidor se guardan junto a la base de datos, legibles solo por el usuario de DENIS: proteja la carpeta y sus copias de
  seguridad. Los agentes fijan la CA del maestro con `--master-ca`; no hay ninguna opción para saltarse las comprobaciones de
  certificados.
* **Intercambio de claves poscuántico (4.11.0).** Los agentes, el enlace con el MSP y la consola acuerdan sus claves
  con **X25519MLKEM768** (TLS 1.3): el X25519 clásico y ML-KEM-768 (FIPS 203) juntos, de modo que una conexión grabada
  sigue cerrada mientras no se rompan ambos. DENIS lo ofrece primero, también para sus propias descargas; un navegador
  que lo conoce lo usa. Lo que sigue siendo clásico: las conexiones con los equipos de red (conectores, SNMP, sondas),
  el envío de correo y la lectura de un directorio (LDAP), y los programas anteriores a la 4.11.0 en cualquiera de los
  extremos. Algunos cortafuegos descartan el primer mensaje, que es más grande; cuando no vuelve nada, DENIS lo
  intenta de nuevo con el intercambio clásico, lo recuerda un día para ese destino y lo dice: la página *Sitios* para
  cada agente, las páginas del MSP para cada cliente y para el enlace, *Ajustes, Sistema* para su navegador, y Estado.
  Con un certificado que no se verifica nunca se reintenta. PostgreSQL, la exportación a SIEM y el inicio de sesión
  único hacen lo mismo (una línea del registro dice cuándo retrocedieron). Los certificados y las firmas dentro de TLS
  siguen siendo clásicos en todas partes (nadie puede falsificarlos después a partir de una grabación).
* **El canal del agente al maestro está cifrado** (TLS 1.2/1.3; la 4.11.0 cuenta allí el TLS 1.2 y lo muestra en
  Estado, una versión posterior lo rechazará) y autenticado en ambos sentidos de forma predeterminada: el
  agente comprueba el certificado del maestro contra la CA que le dé (`--master-ca`; no hay forma de saltarse la
  comprobación), y el maestro solo acepta el propio token de portador del agente. Un agente **rechaza una dirección de maestro
  `http://` sin cifrar** salvo que sea esta máquina, o que usted pase `--allow-plain-http` para una VPN o túnel de confianza:
  de lo contrario, el token y todo lo que vio el agente cruzarían la red en claro. Si el maestro se ejecuta con `--no-tls`
  (detrás de un proxy TLS), apunte el agente a la dirección `https://` del proxy. Lo que no está protegido: el token del
  agente es un secreto compartido y no un certificado de cliente, así que guárdelo tan bien como una contraseña (revocable
  por agente en *Sitios*).
* **Las claves de acceso** (WebAuthn) y los **códigos de un solo uso de una aplicación de autenticación** (TOTP) se admiten
  para iniciar sesión (más abajo). El **inicio de sesión único** por OpenID Connect existe (*Ajustes → Inicio de sesión y
  seguridad → Inicio de sesión único*) pero todavía no se ha ejercitado contra un proveedor de identidad real: la
  verificación de la firma del token de identidad de extremo a extremo es la laguna concreta. Antes de confiar en él,
  configúrelo contra un proveedor real (por ejemplo un contenedor Keycloak o un cliente OAuth gratuito de Google Cloud) y
  confirme un inicio de sesión completo de extremo a extremo; consulte
  [Para qué no se ha verificado el inicio de sesión único](#para-qué-no-se-ha-verificado-el-inicio-de-sesión-único). SAML no se admite.
* El bloqueo de inicio de sesión se cuenta **por cuenta y por dirección de origen**, con un límite de toda la cuenta
  detrás: consulte [Límites de inicio de sesión y bloqueo](#límites-de-inicio-de-sesión-y-bloqueo) para las cifras
  exactas y para lo que un atacante puede y no puede hacerle al propietario real. Detrás de un proxy inverso, indique
  el proxy con `--trusted-proxy` (también uno **en la misma máquina**: `--trusted-proxy 127.0.0.1`; una dirección de
  otra máquina también sirve). Entonces la dirección del cliente se toma de `X-Forwarded-For`. Sin eso, en una
  instalación nueva todos los usuarios detrás del proxy parecen una sola dirección; para una actualizada, vea [Límites
  de inicio de sesión y bloqueo](#límites-de-inicio-de-sesión-y-bloqueo).
* **Sin cifrado en reposo** de la base de datos en su conjunto. El archivo SQLite contiene el inventario y los hashes de
  contraseñas; protéjalo con permisos de archivo y cifrado de disco. Lo que se sella con la clave de datos (`secrets.key`,
  fuera de la base de datos): las credenciales de integraciones, los secretos de canales de notificación y proveedores de
  IA, las comunidades y contraseñas SNMP y los secretos de las aplicaciones de autenticación (desde la 4.2). Los valores que
  solo se guardan para compararlos tampoco se almacenan en claro: los enlaces a informes compartidos se guardan como un hash
  (un enlace guardado por una versión anterior se almacena con hash en el primer arranque de la 4.8.0 y caduca a los 30 días),
  y el registro de una prueba de escritura genérica de switch conserva un resumen con clave de la credencial de escritura (con
  `secrets.key`, desde la 4.8.0). Una prueba de escritura registrada por una versión anterior sigue siendo válida y se pasa a
  la forma con clave en el primer arranque; tras volver a una versión anterior, o tras sustituir la clave maestra, vuelva a
  ejecutar la prueba de escritura de ese switch.
* **La dirección de una lista de amenazas de un administrador** puede llevar un token en su consulta (`?key=...`). Desde la
  4.8.0 la fila de la lista conserva la dirección sin su consulta (y sin nombre de usuario); la dirección completa se sella con
  la clave de datos como la credencial de la lista, se lee solo para la descarga y se deja fuera de una copia de seguridad
  hecha sin secretos (una restauración la vuelve a pedir: introduzca la dirección de nuevo). Una dirección guardada por una
  versión anterior se pasa a esta forma una vez en el primer arranque de la 4.8.0. La consola y la API muestran la dirección
  sin su consulta, como antes. Tras volver a la 4.7.x, una lista cuya dirección tenía una consulta se descarga sin ella: la
  descarga falla y lo dice en la lista, sus entradas caducan tras el límite de antigüedad de la lista, y la dirección hay que
  volver a introducirla allí.
* Los tokens de API son credenciales de portador (solo lector o editor, con hash en reposo, revocables, auditados).
  Trátelos como contraseñas; no están ligados a una dirección. Un token puede tener fecha de caducidad, y un
  administrador puede fijar una duración máxima para todos; sin ninguna de las dos, es válido hasta que se revoca. Un
  token está atado a la cuenta que lo creó, por el id permanente de la cuenta (no su nombre): funciona solo mientras
  esa cuenta exista y esté activa, nunca por encima del rol actual de esa cuenta, y solo en los sitios a los que esa
  cuenta puede acceder (un token creado por un administrador que más tarde pasa a ser un editor limitado a sitios
  queda limitado con él). Un token que no pudo atribuirse a una cuenta (creado antes de la 4.0.2 y no emparejado con
  una cuenta en la actualización) no funciona para nadie; la lista de tokens lo muestra como «creador desconocido», y
  un token cuyo creador fue eliminado como «cuenta eliminada». Los tokens erróneos se limitan (10 por minuto por
  dirección) y cada token válido puede hacer 300 peticiones por minuto. Desde la 4.10.1 un token válido nunca se
  rechaza por los erróneos enviados desde su dirección, y una cabecera `Authorization` que no tiene la forma de un
  token de DENIS se responde con `401` sin contar como token erróneo.
* Quien pueda leer el archivo de la base de datos o ejecutar `denis user …` en el equipo es, en la práctica, un
  administrador.
* Se confía en los agentes para el id para el que se emitió su token: un token de agente robado permite a un atacante enviar
  dispositivos o flujos falsos *para ese agente* hasta que se revoque.
* Los analizadores pasivos ven lo que haya en el cable; un atacante en la red puede *influir en lo que se muestra* (nombres,
  recuentos) aunque no ejecutar nada; y puede intentar eludir la detección como contra cualquier herramienta de
  supervisión.
* Cualquier cosa que DENIS lee de la red es solo tan fiable como la red. Las suposiciones sobre el tipo de dispositivo pueden
  falsificarse (un dispositivo puede decir que es una impresora).
* **Lo que la lectura pasiva no puede ver.** DENIS lee una copia del tráfico. Solo ve lo que entrega el puerto espejo o la
  interfaz: dos dispositivos del mismo switch, punto de acceso o host virtual que hablan entre sí sin cruzar el puerto
  espejado no se ven, y un espejo sobrecargado descarta tramas sin avisar a nadie. El contenido de las conexiones cifradas
  no se lee: DENIS conoce las direcciones, los puertos, los volúmenes y, donde el protocolo lo muestra, el nombre, no lo que
  se envió. Una herramienta que se esconde dentro de una conexión cifrada corriente, un nombre consultado por DNS cifrado, un
  tráfico lento por debajo de los límites de una regla y un dispositivo que nunca habla pueden pasar inadvertidos. Un
  atacante que ya conoce la dirección de hardware y la dirección IP de un dispositivo puede hacerse pasar por él. Por tanto,
  «ninguna alerta» significa «no se vio nada», no «no pasó nada»: use DENIS junto con las actualizaciones, el control de
  acceso y la protección en los dispositivos.

## Cuánto dura una sesión

Una sesión termina tras 12 horas sin actividad, y siempre tras 7 días. Normalmente una consola abierta cuenta como activa,
porque sus listas se actualizan solas. *Ajustes, Inicio de sesión y seguridad, Las actualizaciones automáticas no cuentan
como actividad* (4.10.1, desactivado de forma predeterminada) cambia eso: solo cuenta lo que una persona hace en la página,
así que un equipo que alguien dejó con la consola abierta queda con la sesión cerrada tras 12 horas. Déjelo desactivado para
una pantalla en la pared. La consola marca las solicitudes que envía por sí misma; quien robara una cookie de sesión no lo
haría, así que esto no protege contra eso.

## Límites de inicio de sesión y bloqueo

Los contadores están en memoria, así que un reinicio los borra. Las *direcciones conocidas* de abajo se guardan (desde
la 4.10.1) y se conservan tras un reinicio.

| Límite | Valor |
|---|---|
| Contraseñas o códigos erróneos desde una dirección para una cuenta antes de que esa cuenta se bloquee **para esa dirección** | 5. El bloqueo dura 30 segundos, se duplica con cada 5 intentos erróneos más, hasta un máximo de 15 minutos |
| Contraseñas o códigos erróneos para una cuenta desde **todas** las direcciones juntas antes de que la cuenta se bloquee para las direcciones que nunca han iniciado sesión en ella | 25 |
| Inicios de sesión fallidos desde una dirección (cualquier cuenta) | 20 por cada 10 minutos, después HTTP 429 hasta que pase la ventana |
| Inicios de sesión fallidos desde una red IPv6 /64 | 400 por cada 10 minutos. Los 20 de arriba cuentan cada dirección IPv6 por separado, así que rotar direcciones de una red sigue acotado |
| Peticiones de inicio de sesión con clave de acceso desde una dirección | 30 por minuto (600 por minuto para un /64) |
| Peticiones de inicio de sesión único (`/api/auth/sso/login`) de un inquilino | 60 por minuto, después HTTP 503 con `Retry-After`. Los inicios de sesión que esperan en el proveedor de identidad se guardan por inquilino (256 cada uno, 1000 en total; un inquilino que inunda su propia página solo desaloja los suyos, y cuando las 1000 plazas están ocupadas se rechaza un inicio nuevo con HTTP 503 y `Retry-After` mientras no se descarta el inicio en espera de nadie), así que el tráfico de un inquilino no puede obligar a los usuarios de otro a empezar de nuevo |
| Comprobaciones de contraseña en ejecución a la vez | el doble del número de núcleos del procesador, como mínimo 2 y como máximo 16. Hasta 256 más esperan hasta 10 segundos; más allá la respuesta es HTTP 503 con `Retry-After` |
| Cookies de sesión desconocidas distintas desde una dirección (IPv6: un /64) | 60 por minuto, después HTTP 429 `rate_limited`. Una cookie que resulta inválida se recuerda 30 segundos y se responde 401 sin leer la base de datos, así que un usuario real con una sesión caducada no se ve afectado. Desde la 4.10.1 una sesión válida nunca se rechaza por las cookies desconocidas de otros en su dirección: por encima del límite las cookies se comprueban de una en una, y la página de inicio de sesión se sigue abriendo |

* **Un desconocido no puede dejar fuera al propietario.** El bloqueo tras 25 intentos desde muchas direcciones rechaza
  solo las direcciones que nunca han iniciado sesión en esa cuenta. Una dirección que completó un inicio de sesión
  completo (contraseña y, cuando está activo, el segundo paso) en los últimos 30 días es *conocida* para esa cuenta
  (hasta 8 direcciones por cuenta; desde la 4.10.1 guardadas en la base de datos con la hora del último inicio de
  sesión, y eliminadas a los 30 días o con la cuenta), y no la rechaza el bloqueo de toda la cuenta; sigue sujeta a su
  propio límite de 5, y sus intentos erróneos siguen contando para los 25, así que el número total de intentos que
  consigue un atacante desconocido por cuenta no crece. Un atacante no puede volverse conocido sin la contraseña. No
  cubierto: un inicio de sesión con clave de acceso no marca una dirección como conocida, y el propietario que inicia
  sesión por primera vez desde una dirección nueva durante un ataque tiene que esperar a que termine el bloqueo.
* Las direcciones IPv6 mapeadas a IPv4 cuentan como la dirección IPv4. Los nombres de cuenta se limitan a letras, dígitos y
  `. _ - @`, así que las variantes de escritura de un nombre comparten un recuento de bloqueo.
* Cambiar una contraseña y confirmar una contraseña para una acción sensible (configurar una aplicación de autenticación,
  cambios de aplicación) ocupan su lugar en el mismo recuento de bloqueo antes de comprobar la contraseña, así que una ráfaga
  de intentos simultáneos no puede pasar toda la comprobación antes de que se registre el primer fallo. Los primeros inicios
  de sesión de operador y de inicio de sesión único usan el mismo tope de comprobaciones de contraseña simultáneas.
* A una contraseña correcta de una cuenta que solo puede iniciar sesión con clave de acceso se le responde exactamente igual
  que a una errónea (y cuenta igual).
* **Las reverificaciones tienen su propio recuento (4.5).** Una contraseña errónea escrita en una reverificación por alguien
  que ya ha iniciado sesión (configurar una aplicación de autenticación o una clave de acceso, cambiar la contraseña, cambios
  de aplicación) y un código erróneo escrito al configurar la aplicación cuentan en un presupuesto propio: 5, y después el
  mismo bloqueo creciente. Ese bloqueo rechaza nuevas reverificaciones, pero ya no el inicio de sesión de la cuenta (antes de
  la 4.5, cinco códigos erróneos de configuración desde un teléfono con el reloj mal dejaban a la persona sin poder iniciar
  sesión en ningún sitio). Un inicio de sesión bloqueado sigue rechazando las reverificaciones.
* **Los recuentos se desvanecen en un día (4.5).** Un recuento de fallos que no ha crecido durante 24 horas (y no está
  bloqueando) vuelve a empezar de cero, así que los errores ocasionales a lo largo de semanas ya no se suman hasta un bloqueo.
  Un bloqueo en vigor nunca se acorta.
* **Operadores de MSP (4.5).** El inicio de sesión de operador en la consola del MSP tiene las mismas dos protecciones que el
  de los usuarios de consola: una dirección desde la que el operador inició sesión en los últimos 30 días no la rechaza el
  bloqueo de 25 intentos desde todas las direcciones, y los intentos en curso ocupan su lugar en el recuento antes de
  comprobar la contraseña.
* **Detrás de un proxy (4.5, 4.6.1).** Se usa `X-Forwarded-For` desde las direcciones o rangos nombrados en la variable de
  entorno `DENIS_TRUSTED_PROXIES` (separados por comas, por ejemplo `DENIS_TRUSTED_PROXIES=127.0.0.1,10.1.0.0/16`), o con
  `denis run --trusted-proxy 10.1.0.0/16` (el mismo ajuste). Un proxy en la misma máquina se nombra igual (`127.0.0.1`); una instalación hecha antes de la 4.6.1 acepta la cabecera de él en cuanto se nombra cualquier proxy (4.10.1: una más nueva ya no). De un interlocutor así, el cliente es la entrada más a la derecha que no sea ella misma un proxy de confianza. Sin
  ello, todos los clientes detrás de un proxy comparten su dirección, y un solo adivinador consume los límites por dirección de
  arriba para todos. Nombre solo los propios proxies: cualquier cosa listada puede fijar la dirección del cliente.
  * **Nada nombrado.** Una **instalación nueva** (4.6.1 o posterior) ignora la cabecera, también desde un proxy en esta
    máquina: de lo contrario cualquier programa que llegue a la consola desde esta máquina (un túnel, un reenviador de
    puertos simple) podría elegir la dirección bajo la que se cuentan sus intentos de inicio de sesión. Una instalación
    **actualizada** desde una versión anterior sigue tomándola de un proxy en esta máquina, como antes. En cualquier caso,
    mientras un proxy en esta máquina envíe la cabecera y no esté nombrado, Estado lo dice: nómbrelo con
    `--trusted-proxy 127.0.0.1`, o ignore la cabecera en todas partes con `--trusted-proxy none`.
* **Confirmar que es usted (4.5).** A un administrador que restablece la contraseña o la aplicación de autenticación
  de otra persona, quita sus claves de acceso, amplía un rol, activa una cuenta, la elimina o vincula o desvincula una
  identidad de inicio de sesión único (desde la 4.6.2 también uno que crea una cuenta, o da a una persona más acceso
  en un sitio; desde la 4.10.1 también uno que crea o rota un token de API, o cambia los ajustes de inicio de sesión
  único de modo que alguien nuevo pudiera iniciar sesión) se le vuelve a pedir su propia contraseña cuando su inicio
  de sesión tiene más de 10 minutos (la respuesta es HTTP 403 `step_up_required`; la consola pide entonces la
  contraseña y repite la petición). Una contraseña correcta cuenta 10 minutos para esa sesión (en memoria: un reinicio
  vuelve a preguntar). Quitar la propia clave de acceso lo pide igual. Un técnico de MSP en la consola del MSP lo
  demuestra con un segundo factor reciente de la sesión de operador o con la contraseña de operador; a través del
  canal de gestión, la prueba reciente de segundo factor del MSP ocupa su lugar, como en la aplicación.
* **Conexiones que la consola y el puerto de agentes mantienen abiertas (4.6.1).** El número de conexiones abiertas
  está limitado, y una que no pide nada se cierra: las cabeceras de petición deben llegar en 20 segundos (HTTP/1; el
  mismo temporizador termina una conexión mantenida viva que espera tanto su siguiente petición; el navegador abre una
  nueva), un protocolo de enlace TLS en 10 segundos, una conexión que no llevó ninguna petición durante 90 segundos se
  cierra en menos de tres minutos, se envíe lo que se envíe además por ella (4.10.1; también HTTP/2), y una en la que
  nada se mueve en ninguna dirección durante 15 minutos se cierra también mientras hay una petición abierta. Una
  conexión HTTP/2 lleva como máximo 64 peticiones a la vez. Cada oyente mantiene como máximo la mitad de lo que el
  proceso puede abrir (entre 256 y 4096; `DENIS_WEB_MAX_CONNECTIONS`, donde `0` no se acepta y se usa el valor
  predeterminado), y la consola como máximo 256 desde una dirección (`DENIS_WEB_MAX_CONNECTIONS_PER_ADDRESS`, `0` =
  sin ese límite; no se cuenta para un proxy en esta máquina). En el puerto de agentes, donde muchos sitios pueden
  compartir una dirección, una dirección puede tener como máximo la mitad del total del oyente (4.6.2;
  `DENIS_WEB_MAX_CONNECTIONS_PER_ADDRESS=0` desactiva también este límite). Una conexión que supere un límite se
  cierra de inmediato y el registro lo dice. Los sondeos largos del canal del MSP y las descargas quedan dentro de
  estos tiempos. Verificado con pruebas en 127.0.0.1 (las peticiones inactivas y enviadas a medias se cierran dentro
  del límite, un sondeo largo y una descarga lenta no se cortan); no medido en hardware real bajo carga. Estos límites
  mantienen al propio DENIS dentro de su memoria y sus descriptores de archivo. No le reservan un sitio libre mientras
  clientes con muchas direcciones abren conexiones una y otra vez: deje llegar a la consola y al puerto de agentes
  solo a las redes que los necesitan.
* **Cuánto puede tardar el cuerpo de una petición (4.10.1).** En las rutas de la consola que cualquiera puede llamar
  (inicio de sesión, un segundo paso, una clave de acceso, la aprobación del teléfono, las rutas de un operador sin
  sesión) un cuerpo tiene como máximo 64 KiB (`413 payload_too_large`) y debe estar completo en 30 segundos, sin
  pausas de más de 15 (`408 request_timeout`). Para alguien con sesión iniciada, cada ruta conserva su propio límite
  de tamaño, y un cuerpo puede tardar 10 minutos sin pausas de más de 30 segundos. En el puerto de agentes, un informe
  o una copia del MSP debe llegar en 2 minutos y una copia de seguridad en 15, sin pausas de más de 30 segundos; si
  no, la respuesta es `503 body_timeout` con `Retry-After`, y el agente conserva sus datos y los envía de nuevo. Un
  agente tiene como máximo un informe en proceso a la vez, así que no puede ocupar los sitios de los demás. Solo se
  cronometra la llegada del cuerpo, no cuánto trabaja DENIS en la petición.

## Qué acepta un maestro de un agente

Un informe de un agente remoto (o del maestro de un cliente que retransmite a un MSP) se comprueba antes de usarlo, para que
un agente roto u hostil no pueda llenar el maestro ni envenenar su detección:

* **Tamaño y cantidad.** Un informe ocupa como máximo 32 MB y contiene como máximo 5000 dispositivos, 100 000 ventanas de
  tráfico, 10 000 señales de seguridad, 20 000 conversaciones industriales, 50 000 registros este-oeste y 50 000 registros DNS.
  Los registros que superan un límite, con una dirección MAC no válida o con un campo no válido se omiten y el resto se aplica;
  el maestro registra cuántos.
* **Nombres.** La lista opcional `names` de un informe (nombres de servidor TLS y host y ruta de peticiones HTTP sin cifrar,
  4.5; solo de un agente iniciado con `--capture-names`) contiene como máximo 10 000 registros. El maestro vuelve a comprobar
  cada registro: un nombre que no sea un nombre de host plausible (letras, dígitos, `-`, `_`, como máximo 253 bytes, etiquetas
  de como máximo 63, se rechaza una dirección disfrazada) descarta ese registro, la ruta se corta en `?` y `#` y debe empezar
  por `/`, un registro TLS no lleva ruta, y los nombres se pasan a minúsculas. Los nombres se comparan con las listas de
  amenazas del administrador y **no se guardan**; solo la alerta de una coincidencia conserva la entrada de la lista, el
  nombre, el dispositivo y la hora.
* **Tiempo.** La marca de tiempo de un registro puede tener como máximo **7 días** de antigüedad y como máximo **1 hora de
  adelanto** respecto al reloj del maestro; los demás registros se descartan. Un agente cuyos registros se descartan por este
  motivo se nombra en la página Estado (con cuántos registros y hace cuánto): ajuste su hora (active NTP) y sus datos vuelven
  a aceptarse.
* **Cuarentena.** Si aplicar el mismo lote hace fallar la detección del maestro 10 veces seguidas, el lote se rechaza como mal
  formado para que el agente lo descarte en lugar de reintentar para siempre. Un error ordinario del almacén (la base de datos
  ocupada o brevemente no disponible) no cuenta para esto: ese lote se reintenta, y no se pierde nada en una caída corta de la
  base de datos.
* **Tokens erróneos** desde una dirección: más de 10 por minuto se rechazan. Un token válido nunca se rechaza por la
  dirección de la que viene, así que varios sitios detrás de una dirección siguen informando. A un token que el maestro no
  puede comprobar en ese momento (su base de datos brevemente no disponible) se le responde con un reintento (503) y no cuenta
  como erróneo.

**Retransmisiones a un MSP (`--report-to`).** El maestro de un cliente envía sus dispositivos y alertas al maestro del MSP como
un sitio, y el maestro del MSP mantiene cada máquina de cliente a la que se llega así en su propio subsitio (como máximo 256 por
retransmisión). El acceso a los subsitios solo se **restringe**: en cada sincronización, un usuario con una concesión sobre el
sitio de retransmisión obtiene como mínimo esa restricción en cada uno de sus subsitios; una restricción que un administrador
puso en un subsitio se mantiene (un «ninguno» explícito nunca se sustituye), una ampliación posterior de la concesión del sitio
de retransmisión no amplía los subsitios existentes, y ninguna concesión se elimina. Los dispositivos que un cliente envió
antes de la 4.0.2 se adoptan en el subsitio (el mismo registro, así que las alertas y notas se mueven con él), los sucesos con
la misma hora pero detalles distintos se conservan ambos, y el cursor de sucesos se solapa en 200 sucesos para que uno guardado
tarde en PostgreSQL se retransmita igualmente. Consulte
[Implementación](deployment.md#msp-dispositivos-y-alertas-en-vivo-desde-el-maestro-propio-de-un-cliente).
`--report-to` acepta una dirección `https://`; `http://` se rechaza salvo que la dirección sea esta máquina o que se indique
`--report-to-allow-plain-http` para una VPN o túnel de confianza. Una dirección no aceptable se registra y la retransmisión se
omite; DENIS arranca igualmente. `--report-to-ca` fija la autoridad de certificación del MSP, como hace `--master-ca` para un
agente.

**El espejo impulsado por el enlace (4.10.0).** El maestro de un cliente emparejado envía los mismos datos a la dirección del
enlace, con el token permanente que guardó su emparejamiento (sellado con la clave de la instalación, abierto en memoria en
cada ciclo; no aparece en ninguna respuesta de la API, estado, línea de registro ni texto de error). Envía solo cuando la
elección de espejo del propio cliente para ese enlace está activada (marcada en la página de emparejamiento, o activada más
tarde con la contraseña del administrador; un enlace emparejado antes de la 4.10.0 no tiene elección y no envía nada por sí
solo), nunca mientras haya un límite por sitios (el espejo copiaría todos los sitios), y empieza desde el momento del
consentimiento: no se envía ninguna alerta anterior. *Desactivado* es un clic de cualquier administrador, se lee antes de cada
envío y también retiene un espejo iniciado con `--report-to`. La elección no puede leerse ni cambiarse a través del enlace del
MSP. El MSP no recibe nada que no pudiera recibir ya: su punto de conexión `msp-sync` acepta el mismo tipo de token que antes.
La copia permanece en el MSP tras un Desconectar.

## El receptor de contabilidad RADIUS (4.6.0, experimental)

DENIS puede recibir registros de contabilidad RADIUS (RFC 2866) de sus switches, controladores inalámbricos o servidor RADIUS,
para mostrar quién tiene sesión en qué dispositivo. Es el único puerto UDP entrante de DENIS, y está **desactivado de forma
predeterminada**. Lo que hace, y el grado de seguridad de cada parte (documentado: lo dice un RFC; verificado: probado en las
pruebas propias de DENIS en 127.0.0.1, y en una ejecución de laboratorio en un Cisco Catalyst 2960-X el 2026-11-18, consulte
[Contabilidad RADIUS](radius-accounting.md)):

* **Solo recibe contabilidad.** Un datagrama que no sea un Accounting-Request se descarta sin respuesta. Una petición de
  inicio de sesión (Access-Request) nunca se responde y se cuenta, porque significa que a algún equipo se le dijo que usara
  DENIS como servidor de inicio de sesión. Nadie puede autenticarse contra DENIS.
* **Solo orígenes listados.** Cada origen es una dirección IP (como máximo 64), con su propio secreto compartido. Un
  datagrama desde cualquier otra dirección se descarta antes de hacer nada más con él; DENIS solo conserva un recuento y las
  últimas ocho direcciones de ese tipo. Para un servidor RADIUS que reenvía registros, también puede listar los dispositivos
  de acceso por los que puede hablar.
* **Falla en cerrado.** El Request Authenticator del paquete se comprueba con el secreto del origen antes de leer un solo
  atributo (documentado: RFC 2866, sección 3). Un paquete que falla se descarta sin respuesta, así que un secreto erróneo
  parece silencio desde fuera. Un Message-Authenticator, cuando está presente, también debe coincidir. Los paquetes que
  llevan una contraseña u otros atributos que el RFC 2866 prohíbe se descartan.
* **Responde solo después de guardar** (documentado: RFC 2866, sección 2). Si la base de datos no puede aceptar un registro,
  no se responde y el equipo lo vuelve a enviar.
* **Acotado.** Cada origen puede enviar 2000 registros por segundo (ráfagas de 4000); la cola hacia la base de datos admite
  4096 registros; todo lo que exceda se descarta y se cuenta, y el equipo retransmite. El límite vive en la propia entrada de
  cada origen listado, así que el tráfico de direcciones no listadas no crea ningún estado.
* **El secreto compartido** debe tener al menos 16 caracteres (documentado: RFC 2865, sección 3). Se guarda sellado como todo
  secreto de conector, nunca vuelve a mostrarse, nunca se escribe en una línea de registro ni en una entrada de auditoría y se
  deja fuera de las copias de seguridad (vuelva a introducirlo tras una restauración).
* **Activarlo** (un administrador) pide de nuevo la contraseña, igual que una dirección de escucha nueva, cualquier cambio en
  los orígenes o en un secreto, y mostrar nombres de usuario a más personas. Cada cambio está en el registro de auditoría como
  `radius.accounting.updated`, con los nombres de los orígenes, nunca un secreto.
* **La dirección de escucha no tiene un valor predeterminado que escuche en todas partes.** Usted elige la dirección (el
  formulario sugiere la dirección propia de esta máquina y el puerto 1813). `0.0.0.0` o `::` se aceptan solo cuando marca
  «escuchar en todas las direcciones».
* **Desactivarlo** no necesita contraseña; el puerto se cierra de inmediato (mucho menos de un segundo) tras guardar.
* **4.6.0: solo la instalación principal.** Los inquilinos alojados no tienen receptor.

Límites que debe conocer (documentado: el RFC 2866 no tiene protección contra un paquete copiado que se vuelve a enviar, y su
autenticador usa MD5): alguien en el camino puede repetir un registro, lo que puede mostrar una sesión que ya terminó, hasta
que caduque por sí sola; no puede hacer que DENIS desconecte a nadie. Alguien que suplante una dirección listada puede consumir
el presupuesto de ese origen, de modo que los registros legítimos se descartan y se reenvían y las sesiones pueden quedar
desactualizadas. Un secreto débil puede adivinarse sin conexión a partir de un registro capturado. Así que mantenga la
contabilidad en la red de gestión y use un secreto aleatorio largo.

Los registros nombran a personas (nombres de usuario o de certificado) y sus dispositivos: son datos personales. Las sesiones
terminadas se conservan 30 días de forma predeterminada (de 1 a 365, y nunca más de 200 000 filas), se eliminan con el
dispositivo y se borran con el inventario. Avise a sus usuarios o a su delegado de protección de datos antes de activarlo.

Cómo configurarlo y qué muestra la consola: [Contabilidad RADIUS](radius-accounting.md).

## La entrada de syslog (Experimental)

Desde la 4.8.0 DENIS puede recibir syslog de equipos que usted liste ([Entrada de syslog](syslog-input.md)). Está
**desactivada de forma predeterminada**: mientras lo está no hay ningún socket abierto, no corre ningún temporizador y no se
hace ninguna consulta. Los puertos que añade, lo que un atacante que pueda enviar puede y no puede hacer, y lo que cambia TLS
(documentado: lo dice un RFC, o se leyó en el código pero no se ejecutó; verificado: comprobado por una de las pruebas propias
de DENIS en 127.0.0.1; mejor estimación: ninguna de las dos):

* **Puertos nuevos, todos a su elección.** UDP 5514, TCP 5514 y TLS 6514 de forma predeterminada, cada uno activado por
  separado, cada uno en la dirección de escucha que usted elija (nunca en todas partes salvo que lo marque). Un puerto que ya
  tengan la consola, la conexión de agentes o el receptor de contabilidad RADIUS se rechaza. Un transporte que no puede abrir
  su puerto se detiene solo y Estado dice cuál (verificado).
* **Solo remitentes listados.** Un datagrama o una conexión desde cualquier otra dirección se descarta antes de analizar un
  solo octeto y antes de iniciar un protocolo de enlace TLS; DENIS conserva un recuento y las últimas ocho direcciones de ese
  tipo (verificado).
* **Suplantación.** El syslog por UDP no tiene autenticación (documentado: RFC 5426, sección 5, y RFC 3164, sección 6): quien
  pueda enviar un datagrama desde una dirección dentro de una red listada puede escribir cualquier línea, y el enrutamiento y
  filtrado ordinarios son la única defensa. Por TCP la conexión prueba la dirección (un remitente no puede completar un
  protocolo de enlace desde una dirección que no es suya), pero el remitente, o quien lo haya tomado, sigue diciendo lo que
  quiere. Mantenga el receptor en la red de gestión y liste solo las direcciones que envían. Una entrada de red debe ser como
  mínimo /8 (IPv6 /32), nunca /0.
* **Qué cambia TLS y qué no.** TLS (RFC 5425, TLS 1.3 y 1.2, solo encuadre con recuento de octetos) evita que las líneas se
  lean o se cambien en el camino y demuestra a DENIS ante el remitente. *Sin* certificados de cliente el remitente se sigue
  juzgando por su dirección. *Con* ellos (*obligatorio*: un certificado que encadena a una CA que usted pegó o cuya huella
  SHA-256 usted listó) un remitente debe además demostrar que tiene una clave. No hay lista de revocación: quite la CA o la
  huella. **Una línea por TLS sigue siendo una línea notificada:** un remitente legítimo puede equivocarse o estar tomado, así
  que se muestra como «el remitente probó su certificado» y nunca como más (verificado).
* **Qué puede hacer un atacante que puede enviar.** Llenar la tabla dentro de sus límites (7 días y 500 000 filas de forma
  predeterminada; las líneas más antiguas salen primero, el tope de filas se mantiene conforme llegan líneas, y no se guarda
  ninguna línea mientras el disco de la base de datos tiene poco espacio), disparar las alertas de las dos reglas de syslog
  (diez inicios de sesión fallidos para un dispositivo en 5 minutos; un cambio de configuración) con líneas que lo digan, hacer
  que parezca que un dispositivo tuvo un fallo de inicio de sesión, consumir el presupuesto de una entrada de remitente para que
  se descarten líneas UDP legítimas, y mantener protocolos de enlace TLS abiertos hasta 10 segundos, 16 a la vez (verificado).
* **Qué no puede hacer un atacante que puede enviar.** Añadir, cambiar o marcar un dispositivo en el inventario; hacer que DENIS
  bloquee, ponga en cuarentena, apague un puerto o cambie cualquier equipo (las respuestas de reglas, la aplicación automática y
  Autopilot rechazan una alerta notificada con el código `reported_evidence`; una persona todavía puede actuar a mano); hacer que
  una línea llegue al registro de DENIS, a una fila de auditoría, a un prompt de IA o a una notificación como texto sin tratar;
  escribir HTML o una fórmula de hoja de cálculo en cualquier pantalla o exportación; hacer que DENIS lea una línea sin límite
  (se leen 8192 octetos, se guardan 1024, una trama TCP de más de 65 536 octetos cierra la conexión) (verificado).
* **El texto de una línea.** Se limpia (los caracteres de control y de dirección se vuelven secuencias de escape visibles), se
  censura antes de almacenarlo (los valores tras palabras como `password`, `secret`, `community`, `psk`, `key`), se recorta,
  nunca se escribe en el registro propio de DENIS, se dibuja solo como texto y se hace seguro para hojas de cálculo en la
  exportación CSV. Las órdenes de `sudo` y las órdenes registradas de Cisco y los valores de `cfgattr` de FortiGate nunca se
  guardan (verificado).
* **Los nombres de usuario** son datos personales. Se ocultan siempre a los tokens de API y al técnico remoto del MSP, y a los
  roles por debajo del ajuste de contabilidad RADIUS (editores de forma predeterminada). Avise a sus usuarios o a su delegado de
  protección de datos antes de activarlo.
* **Claves.** La clave privada de un certificado TLS cargado es un secreto sellado como todo secreto de conector: nunca en un
  archivo, una línea de registro, una fila de auditoría ni una respuesta, y se deja fuera de las copias de seguridad (vuelva a
  cargarla tras una restauración; Estado lo dice) (verificado).
* **Presupuestos.** Cada entrada de remitente 1000 líneas por segundo (ráfagas de 4000), el receptor 5000 (20 000); el UDP por
  encima se descarta y se cuenta, TCP y TLS se ralentizan. Como máximo 64 conexiones TCP y 64 TLS, 8 por dirección. Es el mismo
  cubo de fichas que usa el receptor RADIUS, no un limitador de frecuencia nuevo (verificado).
* **Un receptor, en la instalación principal.** No para inquilinos alojados, no en un agente (verificado); en un par solo escucha
  el nodo líder (mejor estimación de que esto basta; no probado en un par).
* **No verificado en equipo real.** Todavía no se ha leído ninguna línea de un switch, cortafuegos o equipo real (consulte la
  tabla en [Entrada de syslog](syslog-input.md#equipos-reconocidos)).

## Comprobaciones de servicio (4.6.0, experimental)

Una comprobación de servicio hace que el servidor de DENIS envíe un ping, abra una conexión TCP, haga una pregunta a un
servidor DNS o haga una petición HTTP(S). Está **desactivada hasta que un administrador de toda la instalación añada una
comprobación**, y es la única función que sondea, con un horario, una dirección que escribió una persona. Qué envía, adónde y qué
evita que se use mal (verificado: leído en el código o probado en 127.0.0.1, no en una red de cliente):

* **Solo objetivos listados.** Cada comprobación nombra un host, un puerto o un servidor DNS. DENIS nunca toma un objetivo del
  inventario, de una página, de una redirección ni de una respuesta DNS distinta de la resolución del nombre escrito, y nunca
  escanea.
* **La protección de direcciones.** Antes de cada ejecución, en cada dirección a la que resuelve un nombre, DENIS rechaza las
  direcciones propias de este ordenador, loopback, enlace local (con la dirección de metadatos de nube), las demás direcciones
  de metadatos de nube, sin especificar, multidifusión, difusión, `0.0.0.0/8` y `240.0.0.0/4`, se marque lo que se marque
  (`target_denied`). Una dirección **pública** necesita la marca *fuera de mis redes* en esa comprobación y de nuevo la
  contraseña del administrador. Los rangos privados están permitidos. La conexión va a la dirección que se comprobó, nunca de
  nuevo al nombre, así que un nombre que cambie entretanto no puede llegar a una dirección rechazada. También se consulta la
  política de salida del inquilino. La protección es la de la prueba de conexión de la consola (`web_probe`), reutilizada, no
  copiada.
* **Sin redirección, sin proxy, sin credenciales.** Una comprobación web envía un `GET` con el `User-Agent` `DENIS-check`, sin
  cuerpo y sin cabeceras adicionales; una redirección es un estado, no una segunda petición; una URL con nombre de usuario o
  contraseña se rechaza. La respuesta se lee solo hasta 16 KiB de cabeceras y, cuando hay que encontrar un texto, 64 KiB de
  cuerpo.
* **Acotado.** Como máximo 100 comprobaciones, una ejecución en curso por comprobación, dos por dirección, ocho en total, un
  intervalo de al menos 30 segundos.
* **El equipo industrial queda retenido** salvo que un administrador liste su sitio o zona, con la contraseña otra vez. Una
  dirección es industrial cuando lo dice el inventario de **cualquier** sitio, no solo el de la propia comprobación (falla en
  cerrado: un controlador visto por un agente de otro sitio nunca se sondea). Si DENIS no puede leer el inventario, las zonas o
  el ajuste, la ejecución se retiene, no se permite. Un objetivo que no está en ningún inventario no se trata como industrial:
  no apunte una comprobación a un controlador que DENIS no ha visto (consulte
  [Comprobaciones de servicio](service-checks.md)).
* **Lo que se guarda** son números y un código de motivo por ejecución, y el sujeto, el emisor y la fecha de fin de un
  certificado. No se guarda ni se muestra nada de lo que escribió el objetivo; en una comprobación no hay ningún secreto, así
  que no se audita ninguno.
* **No sigue ninguna acción.** Una comprobación que falla es un aviso. No inicia ninguna alerta, incidente, respuesta de regla
  ni paso de Autopilot.
* **No se envía nada desde un servidor solo pasivo**, y el nodo en espera de un par de alta disponibilidad no envía nada.

Cómo configurarlo y qué significa cada estado: [Comprobaciones de servicio](service-checks.md). La misma página
enumera lo que no se ha comprobado en una red real.

Una función relacionada, de solo lectura, los [cambios de configuración](config-changes.md), pide a un switch Cisco que
ya está en la lista de switches tres marcas de tiempo de configuración con la credencial de lectura del switch. No guarda ninguna
configuración ni ningún nombre de usuario.

## Nombres en la red (privacidad)

Dos interruptores voluntarios leen nombres: el DNS pasivo (los registra, retención corta, un botón «eliminar todo») y *Nombres de
servidor y direcciones web* (4.5; el nombre de servidor TLS y el host y la ruta de una petición HTTP sin cifrar; no conserva
nada). Ambos están desactivados de forma predeterminada y son por recolector. Qué lee y qué no lee nunca el segundo: la cadena de
consulta se corta de inmediato, las cookies y `Authorization` y toda cabecera salvo `Host` nunca se interpretan, no se lee ningún
cuerpo, la ruta de una petición HTTPS no es visible, y un nombre que no está en ninguna lista se olvida al momento y no se escribe
en ningún sitio (ninguna fila de base de datos, línea de registro ni entrada de auditoría). Los nombres dicen lo que hacen las
personas que están detrás de un dispositivo: actívelos solo donde sea aceptable y se haya informado a sus usuarios. Encrypted
Client Hello, QUIC, DoH y DoT ocultan nombres al sensor; es un límite, no un fallo. Consulte
[Listas de amenazas](threat-lists.md#leer-nombres-de-servidor-y-direcciones-web-opcional).

**La página Tráfico y su exportación** ([Tráfico](traffic.md)) muestran y escriben los nombres consultados y las
direcciones con las que habló cada dispositivo, de todos los dispositivos: son datos personales cuando un dispositivo pertenece a
una persona. Quién puede leerla: toda persona con sesión iniciada, solo para los sitios que puede leer; **nunca un token de API**;
un técnico de MSP puede buscar un cliente cada vez, pero **no puede exportar**. La página no muestra nombres de usuario. Lo que se
registra: una exportación escribe siempre una entrada de auditoría `traffic.export` con los filtros y el número de líneas; una
búsqueda que nombra un dispositivo, una dirección o un nombre escribe una entrada `traffic.search` con los filtros, como máximo
una por persona y conjunto de filtros por hora. Ninguna contiene una fila del resultado. El archivo CSV tiene como máximo 50 000
líneas y sale de DENIS con quien lo descarga: trátelo como trata los datos que contiene.

**Las conexiones detrás de una alerta** (4.10.0, [Alertas](alerting.md#las-conexiones-detrás-de-una-alerta)) dicen lo mismo de un
dispositivo y otro lado: cuándo hablaron, y como máximo ocho nombres que el dispositivo consultó para esa dirección. El registro
lo pueden leer las mismas personas que la página Tráfico: una persona con sesión iniciada, para los sitios que puede leer, **nunca
un token de API**; un técnico de MSP a través del enlace, dentro de sus sitios. No contiene nombres de usuario. **Sobrevive a los
datos de los que se creó:** permanece tanto como su alerta, también después de que haya pasado el periodo del DNS pasivo y después
de *eliminar todo* de los nombres consultados o de las líneas de conexión. Se va con su alerta: con el periodo de retención de
datos, con el dispositivo, con el sitio o con un borrado. El diálogo de la alerta ofrece el registro como un archivo JSON creado en
el navegador; descargarlo no escribe ninguna entrada de auditoría, así que trate el archivo como trata los datos que contiene.

## Aplicación

La aplicación es la parte de DENIS que puede cambiar su red ([Aplicación](enforcement.md)). Está **desactivada de forma
predeterminada**. Una acción manual es el clic de un administrador con sesión iniciada, con la contraseña otra vez, después de una
vista previa. Existen dos niveles automáticos, ambos **experimentales y desactivados de forma predeterminada**: la **aplicación
automática por reglas** (una política que usted marque para ello puede bloquear o poner en cuarentena un dispositivo por sí sola)
y, encima, **dejar que Autopilot bloquee**. Ninguno puede actuar salvo que un administrador lo active con una frase escrita y la
contraseña, y ambos necesitan que los dos interruptores de laboratorio de abajo sigan activados; desactivar un interruptor de
laboratorio los detiene. Las acciones automáticas tienen siempre un tiempo límite (como máximo 7 días, 24 horas para Autopilot),
un tope por hora y por dispositivo, y se anuncian con un enlace para deshacer. Consulte
[Automatización](enforcement.md#automatización). Toda acción, manual o automática, pasa por un único camino con un
**interruptor de emergencia**, un **límite por hora**, un registro de lo que cambió DENIS y un deshacer que solo quita lo que hizo
DENIS. Las acciones verificadas (por acción, en [Aplicación](enforcement.md#matriz-de-capacidades)) no llevan etiqueta; todas las demás llevan la etiqueta *Experimental* (probadas solo contra una simulación de la interfaz del fabricante) y no pueden actuar hasta que un administrador
active un ajuste de **laboratorio**; la mayoría de ellas están detrás de un segundo interruptor de laboratorio que una
actualización nunca activa. Qué cuenta puede hacer qué acción es un permiso aparte por cuenta. Trate un bloqueo como algo que
prueba primero en un dispositivo que pueda permitirse perder.

## Actualizaciones y agentes

Una actualización se instala solo si la lista de sumas de comprobación de la versión lleva una firma válida de una de
las dos claves de publicación del proyecto, integradas en el programa (la clave principal, o la clave de reserva
guardada sin conexión por si la principal se filtra: [Actualizaciones](updates.md#las-dos-claves-de-publicación)).
Desde la 4.11.0 se comprueba una segunda firma, hecha con otro algoritmo y otra clave, y se muestra su resultado;
todavía no se exige ([Dos firmas](updates.md#dos-firmas-4110)). La regla vale para todo origen: GitHub, el servidor
alternativo `usedenis.com` (usado solo cuando no se puede llegar a GitHub; ve su
dirección y nada más, y puede desactivarse) y, para un agente, el maestro que le entrega una versión. Un maestro no
puede hacer que un agente ejecute código sin firmar: el agente verifica él mismo la versión con su propia copia de la
clave, rechaza cualquier cosa que no sea estrictamente más nueva que su propia versión y lo rechaza todo si se inició
con `--no-self-update`. **Las actualizaciones de seguridad automáticas están activadas de forma predeterminada** en
una instalación nueva (se desactivan en *Ajustes → Sistema → Actualizaciones*): una versión estable y firmada de la
línea menor en ejecución se instala sola a través exactamente de estas comprobaciones, nunca mientras se ejecuta una
acción de aplicación; una nueva versión menor o mayor espera siempre a un administrador. Una instalación anterior a la
4.2 las mantiene desactivadas hasta que un administrador elija. Los agentes siguen la elección del maestro dentro de
su línea de versión hasta que se guarde un modo para ellos; de lo contrario, un administrador pulsa Actualizar o elige
el modo automático. Las versiones preliminares solo se ofrecen si un administrador lo pide y nunca se instalan
automáticamente. Consulte [Actualizaciones](updates.md).

## Autopilot (experimental)

[Autopilot](autopilot.md) está construido para que lo peor que pueda hacer esté acotado, y para que nada de lo que
hace quede oculto.

* **Sin aplicación de forma predeterminada.** La lista de cosas que puede proponer es cerrada y no tiene ninguna acción de
  bloqueo, cuarentena, puerto, VLAN, cortafuegos ni conector; su ejecutor no importa código de aplicación. Una sugerencia de
  bloqueo se reenvía con un enlace a la revisión de bloqueo de la consola, donde un bloqueo necesita su contraseña o clave de
  acceso. La única excepción es la opción aparte, experimental y desactivada de forma predeterminada **Dejar que Autopilot
  bloquee**: se apoya sobre la aplicación automática por reglas, necesita la frase escrita, su contraseña, los dos interruptores
  de laboratorio, Autopilot activo tras su periodo en sombra y los umbrales de coincidencia, solo puede poner en cuarentena o
  bloquear un dispositivo durante como máximo 24 horas, y pasa por el mismo orquestador, límites y auditoría que cualquier
  acción. Solo un archivo de Autopilot llega a la aplicación, y solo a través de esa puerta (una prueba lo fija).
* **Las aprobaciones desde un teléfono** son un token de un solo uso por pregunta y por respuesta: un HMAC sobre la pregunta, la
  respuesta, la acción exacta (un hash de sus parámetros), la época de la clave y una caducidad, con un nonce aleatorio del que
  solo se guarda un hash. Un token no puede repetirse, usarse para otra respuesta, usarse después de que cambiara la acción ni
  usarse después de revocar el teléfono (lo que cambia la clave). Un enlace solo muestra la pregunta; la respuesta es una
  petición aparte. Todo lo dudoso se rechaza con un mensaje genérico y una fila de auditoría por muestreo; un rechazo nunca
  cambia el estado. Las clases superiores necesitan además su contraseña o una clave de acceso en el teléfono, con la aserción
  de la clave de acceso ligada a esa única pregunta.
* **Quién puede decidir.** Los administradores que pueden actuar, nunca un token de API, nunca un administrador limitado a sitios
  para ajustes de todo el inquilino, nunca `--insecure-no-auth`.
* **La clave de aprobación** es un ajuste sellado (cifrado con la clave de datos), se deja fuera de las copias de seguridad y se
  crea de nuevo tras una restauración, lo que termina todas las aprobaciones pendientes.
* **En Autopilot, un modelo de IA** ve solo lo que usted permitió, los nombres se delimitan y limpian y nunca forman parte de una
  instrucción, un nombre que parece una instrucción se mantiene alejado del modelo, y su respuesta se comprueba contra límites
  que no controla y se descarta entera cuando contiene algo inventado. Estas garantías describen la vía de decisión de Autopilot.
  Las demás funciones de IA (resúmenes e informes) están desactivadas hasta que las configure y muestran el texto del modelo
  solo como texto; trate lo que escribe un modelo como consejo, nunca como un hecho. Consulte
  [Autopilot](autopilot.md) para las clases de datos (todas desactivadas de forma predeterminada para un modelo en la
  nube) y para lo que está y no está verificado.
* **Todo queda registrado:** cada pregunta y respuesta es una fila del registro de decisiones, y el registro de auditoría tiene
  las entradas `autopilot.settings`, `autopilot.mode`, `autopilot.experimental_ack`, `autopilot.proposal.*`, `autopilot.apply`,
  `autopilot.pause`, `autopilot.phone.*` y `autopilot.quiet_exception.remove`, ninguna de las cuales contiene un token ni una
  clave.

## Gestión por un MSP

La [gestión por un MSP](msp-management.md) permite a una empresa que cuida su red abrir su consola de forma remota. Está
desactivada hasta que uno de sus administradores se empareja con ella, y las propiedades que importan:

* **Usted sigue siendo la autoridad.** Las peticiones del MSP pasan por su propia consola, bajo sus propias comprobaciones,
  como el usuario `msp:<MSP>:<technician>`. El nivel que usted elige (Desactivado, Solo lectura, Lectura y escritura, Acceso
  completo) se lee de su base de datos en cada petición, así que bajarlo o pulsar Desconectar actúa en la siguiente. El rol del
  técnico en el MSP solo puede restringirlo.
* **Las invitaciones son de un solo uso y de corta duración (4.4).** Un MSP le invita con un enlace que funciona una vez y
  durante 24 horas. La invitación solo contiene un token de un solo uso que no puede hacer nada más que reclamarla: su token de
  retransmisión se entrega con la reclamación, no antes, y todos los rechazos (usada, caducada, revocada, enlace erróneo) se
  parecen. El código está en el fragmento del enlace, que nunca se envía a un servidor y se saca de la barra de direcciones de
  inmediato. **Escribe cuatro palabras** que el MSP le lee por teléfono (aleatorias, de la lista inglesa BIP-39 de 2048 palabras,
  44 bits, distintas en cada invitación, en ningún código ni registro). El código solo lleva un compromiso: el `SHA-256` de la
  clave que Argon2id (19 MiB, 2 pasadas) genera a partir de las palabras, con sal de la huella de la clave del MSP y el id del
  enlace. Su consola comprueba contra él lo que usted escribió antes de guardar nada, lo que autentica el código y la clave del
  MSP (un código falsificado no puede coincidir con palabras que nunca oyó), y envía la clave con la reclamación; el MSP la
  comprueba en tiempo constante, admite cinco reclamaciones erróneas y después revoca la invitación. La huella larga sigue a un
  clic. El alta de agentes con una sola línea ([Implementación](deployment.md)) usa el mismo mecanismo: un código
  para de 1 a N agentes, 24 horas, cada agente obtiene su propio token, el id de un agente existente nunca puede apropiarse, y
  una CA privada se descarga y se comprueba contra el SHA-256 del código antes de enviar ningún token.
* **Firmado, ligado, no repetible.** Cada petición se firma con la clave Ed25519 que usted fijó al comparar su huella, lleva su
  id de enlace, una marca de tiempo (dos minutos), un nonce y un hash de su cuerpo. Todo lo que falle no se ejecuta nunca.
* **Una lista fija de cosas que un MSP nunca puede hacer**, impuesta por una clase en cada ruta (una ruta sin clase se rechaza,
  y una prueba hace fallar la compilación): el propio enlace, el registro de auditoría, sus administradores, la política de
  inicio de sesión, TLS, las copias de seguridad, los secretos y adónde envía este maestro sus datos. Las operaciones
  peligrosas (usuarios, tokens, reinicio, actualización, aplicación) necesitan un segundo factor demostrado en el MSP en los
  últimos 10 minutos y, opcionalmente, la aprobación de sus administradores (coaprobación).
* **Nada de lo que crea el MSP le sobrevive.** Una cuenta que crea, restablece, activa o amplía se desactiva, y una activación
  de aplicación automática que hizo se elimina, cuando usted desconecta, desvincula, se empareja con otro MSP o baja el nivel por
  debajo de Acceso completo. Mover una integración a otra dirección nunca conserva su clave guardada, el MSP no puede reducir
  cuántas copias de seguridad se conservan ni acortar un periodo de retención, y no puede dar ni quitar la credencial con la que
  DENIS cambia un switch.
* **Ruidoso.** Una cuenta nueva, un nivel cambiado, una petición que espera aprobación y una aplicación del MSP se envían a sus
  canales de notificación. La pantalla de aprobación muestra la petición tal como se ejecutará (ruta, consulta, cuerpo con los
  secretos enmascarados), y la aprobación está ligada a lo que se mostró.
* **Todo está en su registro de auditoría**, con el nombre del técnico y el id de petición; las lecturas se resumen cada cinco
  minutos. Una franja en cada página dice quién le gestiona.
* **Lo que no puede demostrar.** Una firma muestra que el maestro del MSP afirmó la identidad de un técnico, no que actuara una
  persona concreta. Un atacante que tome el maestro del MSP puede hacer, a cada cliente, lo que ese cliente permitió, mientras
  esté en línea. Mantenga el nivel bajo, deje vacías las casillas de aplicación salvo que las necesite y active la aprobación.
* **Para los MSP: quién crea técnicos (4.10.0).** El administrador de consola de la propia instalación del MSP puede crear y
  cambiar técnicos en *Ajustes, MSP, Técnicos*. Eso convierte a la cuenta del administrador de consola en la raíz de confianza
  para todo cliente que los técnicos puedan abrir, así que cada cambio que da acceso necesita una aplicación de autenticación
  en esa cuenta, un código suyo introducido en la misma sesión en los últimos 10 minutos y la contraseña en la misma petición;
  quitar acceso no necesita nada de eso. La contraseña de un técnico se muestra una vez, solo por HTTPS o en el propio
  ordenador, y nunca se guarda en claro, se audita ni se envía en una notificación; cada cambio se audita con el nombre del
  administrador y los que dan se anuncian en todos los canales de notificación, también cuando el acceso se da desde la página
  de un cliente o mientras se añade un cliente. Lo que no puede garantizar: un administrador de consola a quien le roben la
  contraseña y la aplicación de autenticación (o el ordenador) puede crear un técnico y abrir clientes, dentro del nivel propio
  de cada cliente; y quien use primero la contraseña de un solo uso de un técnico nuevo configura el segundo paso de esa cuenta.
  Entregue la contraseña por una vía distinta del nombre, y compruebe en *Técnicos* que se configuró el segundo paso. Un
  administrador que todavía no tiene una aplicación de autenticación puede configurarla solo con la contraseña: DENIS no lo
  impide, pero anuncia en todos los canales de notificación la configuración, la desactivación o la eliminación de la aplicación
  de autenticación de cada administrador, y que un usuario con aplicación se convierta en administrador. Desactivar la propia
  aplicación, también en la página Usuarios, necesita un código suyo o un código de recuperación (o una prueba de ella en esta
  sesión), nunca solo la contraseña; sin ninguno de los dos, la quita otro administrador, o la terminal
  (`denis user reset-mfa`). Una aplicación que este servidor ya no puede abrir (se perdió la clave de datos) se desactiva con un
  código de recuperación, por otro administrador o desde la terminal. Desde la 4.10.0, el mismo administrador de consola también
  administra los clientes del MSP (*Ajustes, MSP*: invitaciones, quién puede abrir un cliente, suspender, quitar, los valores
  predeterminados, el dominio del portal, la clave de firma) exactamente con la misma prueba; abrir un cliente sigue siendo
  siempre el inicio de sesión propio de un técnico. Un técnico creado o al que se le da una contraseña nueva en la consola debe
  elegir una contraseña propia en el primer inicio de sesión antes de cualquier otra cosa. `--no-msp-console-admin` deja la
  terminal como única forma de crear técnicos y rechaza también estos cambios de consola.
* **Para los MSP**, la consola propia del cliente ejecuta páginas en el navegador de su técnico: sirva a los clientes en un
  dominio de portal separado (consulte la página), y dé a todo técnico, incluidos los de solo visualización, un segundo factor.
  Abrir un cliente muestra una página que dice quién abre qué y necesita un clic, así que un enlace no puede empujarse al
  navegador de otra persona.

## Archivos de configuración guardados (4.11.0)

Un administrador puede guardar en DENIS [archivos de configuración](config-files.md) de switches, cortafuegos y
controladores. Esos archivos contienen contraseñas y claves, así que:

* solo un administrador de toda la instalación puede guardar, descargar o eliminar uno, desde la propia página de la
  consola; un token de API, un asistente de IA y una consola sin inicio de sesión no pueden. Una descarga y una
  eliminación necesitan de nuevo la contraseña (o un inicio de sesión, o un segundo factor, de los últimos 10
  minutos);
* **un MSP con Acceso completo tiene los mismos derechos y puede leer las configuraciones guardadas.** No hay un
  interruptor aparte: decide el nivel. Los archivos de un cliente cuya consola aloja un MSP los pueden leer del mismo
  modo los técnicos de ese MSP con el rol de administrador;
* la entrada de auditoría de una descarga se escribe antes de que salga el contenido; sin la entrada no hay archivo;
* un archivo está cifrado (AES-256-GCM) con una clave propia, que está cifrada como cualquier otro secreto. Quien
  tenga una copia de la base de datos **y** `secrets.key` puede leer los archivos. Están en cada copia de seguridad,
  cifrados;
* ningún contenido está en un archivo de registro, en el registro de auditoría, en el paquete de diagnóstico, en un
  informe ni en una exportación, y la conexión de un MSP no conserva un archivo descargado en su memoria de
  respuestas.

Lo que no protege: un archivo que se descargó es un archivo corriente en ese ordenador.

## Texto de la red

Los nombres, banners, títulos de páginas y cadenas SNMP que envían los dispositivos se limpian antes de guardarlos o mostrarlos:
se eliminan los caracteres de control, las anulaciones de dirección del texto y los caracteres de ancho cero (que pueden hacer
que un nombre parezca otro). El texto en persa, en escrituras índicas y los emojis que necesitan caracteres de unión los
conservan.

## Asistentes de IA (MCP) (Experimental)

Desde la 4.8.0 un asistente de IA puede leer DENIS a través de MCP ([Asistentes de IA (MCP)](mcp.md)); está
desactivado de forma predeterminada y un administrador de toda la instalación lo activa con una frase escrita y la contraseña.
Lo que devuelve una herramienta va del asistente a su proveedor; DENIS no envía nada a ninguna parte por sí mismo. Lo que lo
contiene (documentado en el código y fijado por pruebas):

* **Un solo llamante**: un token de API cuya lista de alcances es solo `mcp:read`, lector, que caduca antes de 90 días. Una
  sesión, un token heredado, el canal del MSP y toda ruta de administrador se rechazan; el token no llega a ninguna otra ruta.
* **Quince herramientas de solo lectura**, cada una un `GET` de lector existente ejecutado dentro de DENIS como el token, con sus
  sitios y su cliente; nada escribe ni actúa. Cada respuesta se recorta a una lista de campos permitidos
  (`docs/mcp-tools.json`); los secretos, responsables, direcciones de correo, conversaciones y textos de error nunca están en
  una.
* **El texto observado** (nombres, banners, notas) se mantiene aparte bajo `observed`, limpiado, censurado y oculto cuando
  parece una instrucción. Esto reduce, y no elimina, la posibilidad de que un modelo siga texto oculto.
* **Límites**: una llamada a herramienta cuenta 5 en la ventana de API del token; como máximo 4 llamadas se ejecutan a la vez en
  el proceso; 10 segundos por llamada; tamaños de petición y respuesta acotados.
* **El registro de llamadas**: cada llamada a herramienta es una línea escrita y volcada antes de enviar la respuesta (sin línea
  no hay respuesta), encadenada por hashes en cada archivo y anclada en el registro de auditoría cada 5 minutos. A prueba de
  manipulaciones frente a un cambio solo de los archivos, no frente a alguien que pueda cambiar tanto los archivos como la base
  de datos.
* **Origen**: una petición desde una página de navegador de otro sitio se rechaza (`mcp_origin`). La comprobación no puede
  detener el DNS rebinding hacia un nombre al que se dijo a la consola que responda; el token, que una página no puede ni
  conocer ni adjuntar, es la defensa ahí.
* **El puente** (`denis mcp`) toma el token del entorno o de un archivo privado, nunca de un argumento; nunca desactiva las
  comprobaciones de certificados, no sigue ninguna redirección y no usa ningún proxy; `http` sin cifrar solo a una dirección
  loopback (`localhost` se resuelve una vez y debe ser solo loopback).

Riesgos que permanecen: otras herramientas del mismo asistente pueden transmitir lo que respondió DENIS; el resumen de un
asistente no es una prueba; un token filtrado lee hasta que se revoca o caduca.

## Peticiones de IA (4.5)

Qué hace DENIS en torno a cada llamada a un proveedor de IA (verificado por las pruebas nombradas entre paréntesis,
`src/ai_tests.rs`, `src/web/tests/ai_tests.rs`):

* **El texto de la red se cita.** Los nombres de dispositivos, resúmenes de alertas, motivos y nombres consultados entran en un
  prompt entre `<<<` y `>>>`, con las comillas y los saltos de línea retirados del texto, como máximo 500 caracteres cada uno, y
  se le dice al modelo que el texto entre las comillas son datos, nunca una instrucción. Un nombre de host que se lea como una
  instrucción puede aun así desorientar a un modelo: trate lo que escribe un modelo como consejo.
* **Los secretos se eliminan** antes de que salga un prompt: los tokens `Bearer`, los valores de `Authorization:`, los valores al
  estilo de `password=`, `token=`, `secret=`, `key=` y los prefijos de clave conocidos (`sk-`, `AKIA`, `ghp_`, `github_pat_`,
  `xox?-`) pasan a ser `[redacted]`. Los hashes y huellas permanecen (son de lo que trata una alerta). La lista «Lo que se
  enviará» de la pregunta de seguimiento dice cuántos se sustituyeron.
* **Límites.** Una ventana por persona para todos los botones de IA: 60 llamadas al proveedor en diez minutos (Preguntar a DENIS
  cuenta dos), después «demasiadas solicitudes de IA en los últimos diez minutos». Una pregunta a Preguntar a DENIS tiene como
  máximo 500 caracteres, una descripción de regla como máximo 1000. El seguimiento mantiene sus propias 30 preguntas en diez
  minutos.
* **Una llamada por petición.** Cuando el navegador o la vista remota del MSP dejan de esperar (una petición remota se corta a los
  30 o 40 segundos, un proveedor puede tardar hasta 60), la llamada ya en curso no se repite: su respuesta se conserva diez
  minutos, y la misma petición de nuevo la obtiene sin un segundo cargo. Una petición idéntica mientras la primera se ejecuta
  espera su respuesta. No se inicia ninguna llamada más para una petición que ya no está.
* **El uso cuenta cada intento** (Ajustes → Funciones de IA → Uso): una respuesta que DENIS rechaza después (no es JSON válido,
  una dirección que no estaba en el prompt) es una llamada, porque el proveedor la facturó; un intento que no obtuvo respuesta (no
  alcanzado, un estado de error) se cuenta aparte como «fallidas este mes». Los recuentos de un día muestran 0 en un día
  tranquilo. Autopilot lleva su propio presupuesto de llamadas y tokens (Ajustes → Autopilot); sus llamadas todavía no están en
  estas cifras.
* **Las funciones en segundo plano usan solo el proveedor predeterminado** (el resumen del panel, las evaluaciones automáticas de
  incidentes, el resumen de informes). Con un proveedor listo, ese es el predeterminado; con varios, los ajustes no pueden
  guardarse sin uno mientras haya una función en segundo plano activada, y el formulario dice qué funciones lo usan. La
  evaluación automática de incidentes cuenta cada intento contra sus 50 al día, y tras uno fallido espera más (20 minutos, luego
  40, como máximo tres intentos al día por incidente).
* **El resumen del panel abarca todos los sitios.** Una persona limitada a algunos sitios ve «El resumen de IA abarca todos los
  sitios, por lo que solo se muestra a quien puede verlos todos» en lugar del texto. Una actualización fallida lo dice («La última
  actualización falló: …»); un texto más antiguo dice «Hay alertas más recientes que este resumen». Desactivar la función elimina
  el texto guardado.
* **A un modelo local** se le pregunta exactamente en la dirección configurada: `http` o `https`, sin nombre de usuario ni
  contraseña en ella, dentro de la política de salida del inquilino; no se sigue una redirección y su respuesta nunca se repite en
  un error.
* **Claves.** La clave de Gemini se envía en la cabecera `x-goog-api-key`, nunca en la dirección. Ajustes → Funciones de IA tiene
  un Probar por proveedor (una llamada corta, contada) y un Quitar por clave guardada. Una clave que ya no se puede abrir se
  descarta con el siguiente guardado y se nombra en la respuesta, para que los ajustes puedan repararse.
* **MSP.** Los ajustes de IA no pueden cambiarse a través de un enlace de MSP (como SIEM y SSO): deciden adónde van los prompts
  del cliente. Cada cambio de la dirección del modelo local o del proveedor predeterminado está en el registro de auditoría con el
  valor antiguo y el nuevo.
* **Salida.** Dentro de un inquilino de una instalación alojada, la política de salida del inquilino se aplica a cada llamada de
  IA, y no se usa un proxy del entorno (el proxy resolvería él mismo el destino); cuando hay uno configurado, el error lo dice. La
  comprobación de actualizaciones, la actualización de seguridad automática, el servidor alternativo y la actualización de listas
  incluidas son de toda la instalación y no se sujetan a la política de un inquilino. El resolutor de DNS inverso de un inquilino
  debe ser una dirección que permita su política.

## La cookie de sesión (4.10.0)

La cookie de sesión de la consola lleva un token aleatorio; solo se guarda su SHA-256. Es `HttpOnly` (ningún script la lee),
`SameSite=Strict` (una página de otro sitio no puede enviarla) y tiene `Path=/` y ningún `Domain`.

* **Detrás de TLS** (DENIS sirve HTTPS él mismo, que es lo predeterminado, o se ejecuta con `--secure-cookies` detrás de un proxy
  TLS), la cookie se llama `__Host-denis_session` y se marca `Secure`. El prefijo `__Host-` hace que el navegador la acepte solo
  desde una página segura, con `Path=/` y sin `Domain`, así que otro host bajo el mismo dominio (por ejemplo, una página de
  cliente en el dominio compartido de un MSP) no puede ponerla, sobrescribirla ni eclipsarla («cookie tossing»).
* **Sobre HTTP sin cifrar** (`--no-tls` sin `--secure-cookies`: loopback, un túnel SSH), la cookie conserva el nombre
  `denis_session` sin `Secure`, porque un navegador rechaza una cookie `Secure` o `__Host-` de una página HTTP sin cifrar. Iniciar
  sesión sobre HTTP sin cifrar sigue funcionando como antes.
* **Por qué decide el interruptor, no la petición:** el nombre sigue el mismo ajuste de instalación que decide `Secure`
  (`--tls-cert`, el HTTPS integrado, `--secure-cookies`). Una cabecera de la petición (como `X-Forwarded-Proto`) nunca lo elige,
  así que un cliente no puede hacer que la consola lea el nombre más débil.
* **Solo se lee un nombre.** Detrás de TLS una cookie `denis_session` no es una sesión (toda sesión de consola termina una vez en
  la actualización a la 4.10.0: inicie sesión de nuevo); toda respuesta a una petición que todavía la lleve la elimina del
  navegador. Sobre HTTP sin cifrar no se lee una cookie `__Host-denis_session`. Cambiar una instalación entre TLS y HTTP sin
  cifrar también termina las sesiones una vez.
* **La cookie de operador del MSP sigue las mismas reglas (4.10.0).** Detrás de TLS, el inicio de sesión propio de un técnico en
  la consola del MSP (`POST /api/operator/login`) pone `__Host-denis_operator` (`Secure`, `Path=/`, sin `Domain`, HttpOnly,
  SameSite=Strict); sobre HTTP sin cifrar sigue siendo `denis_operator`. Solo se lee el único nombre de la instalación, en la
  página de operador, al trabajar en un cliente elegido y en ambas formas de cerrar sesión. Detrás de TLS una cookie antigua
  `denis_operator` no es una sesión (toda sesión de operador termina una vez en la actualización: el técnico vuelve a iniciar
  sesión) y toda respuesta a una petición que todavía la lleve la elimina. Una página de un cliente en un dominio compartido ya no
  puede, por tanto, poner ni sobrescribir el inicio de sesión del técnico.
* La cookie de inicio de sesión único (`denis_sso`) conserva su `Path=/api/auth/sso`: no es una sesión sino un vínculo
  de diez minutos de un intento de inicio de sesión con el navegador que lo inició, y el prefijo `__Host-` exigiría
  `Path=/`, que la enviaría con cada petición de la consola. Detrás de TLS su nombre es `__Secure-denis_sso` desde la
  4.10.1, así que una página en una dirección sin cifrar no puede fijarla; un inicio de sesión en curso durante la
  actualización empieza de nuevo. La cookie del portal del MSP ya era `__Host-denis_msp`. Los tokens de API no son
  cookies y no se ven afectados.

## La consola en el navegador (4.5)

Lo que hace la propia página de la consola para que la sesión de una persona no llegue a la siguiente en el mismo navegador
(verificado por las comprobaciones automatizadas propias de la consola):

* **Cerrar sesión** carga una página nueva. Cuando termina una sesión (caducidad, un restablecimiento), se cierran todas las
  ventanas abiertas de la consola antes de que aparezca la tarjeta de inicio de sesión, los temporizadores se detienen, la
  conversación de Preguntar a DENIS y la lista de notificaciones se borran, y la página olvida lo que había cargado. Cuando otra
  persona inicia sesión en la misma pestaña, la página se vuelve a cargar. El cambio obligatorio de contraseña en un primer inicio
  de sesión tiene un botón **Cerrar sesión**.
* **Los secretos salen de la página con su ventana:** las contraseñas escritas en un formulario, una contraseña o un token de
  agente mostrado una vez, un código de alta y un código de enlace de MSP pegado se eliminan cuando se cierra la ventana o termina
  la sesión.
* **Una ventana no puede cerrarse con Esc mientras se ejecuta su petición**, y la respuesta de una petición solo cierra la ventana
  que la envió, nunca una abierta después.
* **Un programa actualizado detrás de una página abierta** (una instalación programada, una actualización de seguridad automática,
  otra pestaña) muestra «DENIS se actualizó a … Vuelva a cargar esta página para usar la nueva versión.» Un rol, un permiso de
  aplicación o un acceso a sitios cambiado por un administrador muestra «Sus permisos han cambiado. Vuelva a cargar para ver lo que
  puede hacer.» en menos de un minuto.
* **Un técnico de MSP cuya sesión en la consola de un cliente termina** ve «Su sesión de MSP ha terminado. Vuelva a abrir este
  cliente desde su consola de MSP.» en lugar del inicio de sesión propio del cliente.
* **Sus propias reglas de TI y OT** se guardan sobre la lista tal como está almacenada en ese momento, un guardado tras otro: dos
  guardados rápidos conservan ambos cambios, y se conserva un cambio que otro administrador hizo desde que se cargó la página. (El
  servidor todavía no tiene una revisión para estas listas; dos guardados en el mismo instante pueden aún sobrescribirse.)

## Vínculos de inicio de sesión único (4.5)

Un inicio de sesión único se asocia a una cuenta por el emisor del proveedor de identidad y el `sub` de la persona, nunca por el
correo electrónico.

* **Sin credenciales en una dirección (4.10.0).** La dirección de una integración (escáner de vulnerabilidades, Jamf, Microsoft
  Defender, Active Directory, exportación a SIEM o de registros, inicio de sesión único, el modelo de IA local, el servidor de un
  canal de correo) se rechaza cuando contiene un nombre de usuario o una contraseña, también cuando la integración se guarda
  desactivada: una credencial tiene su propio campo, que se guarda cifrado y nunca se muestra. Una dirección guardada así antes no
  se cambia: la integración sigue funcionando, Estado la nombra hasta que la vuelva a guardar, la consola y la API muestran la
  dirección sin esa parte, y una copia de seguridad sin secretos no la contiene. Una copia anterior puede contenerla, así que
  cambie esa contraseña. En el registro de auditoría, las filas de los ajustes de inicio de sesión único e IA anteriores a la
  4.10.0 nombran la dirección; en el primer arranque DENIS saca el nombre de usuario y la contraseña de ella, deja el resto de la
  fila como estaba y registra cuántas filas cambió (`audit.addresses_cleaned`).
* **Cambiar los ajustes pregunta quién es usted (4.10.1).** Activar el inicio de sesión único, otro emisor (issuer),
  otro client ID o client secret, un dominio de correo más, o mover los vínculos (`move_links`) permite iniciar sesión
  a alguien que antes no podía. Un administrador cuyo inicio de sesión tiene más de 10 minutos da su contraseña para
  ello (HTTP 403 `step_up_required`; la consola la pide). Desactivarlo, quitar un dominio y cambiar el texto del botón
  no piden nada. Un administrador que solo entra con inicio de sesión único no tiene contraseña que dar: vuelva a
  iniciar sesión primero ([cómo](#confirmar-con-inicio-de-sesión-único-4101)) o, cuando no se pueda llegar al proveedor de
  identidad, use un administrador local con contraseña, o dé una a un administrador en el servidor con `denis user
  reset <name>`.
* Desde la 4.6.2 una copia de seguridad hecha sin secretos (lo predeterminado) deja fuera el secreto de cliente de los ajustes de
  inicio de sesión único, como toda credencial de integración: tras una restauración, el aviso de la parte superior de Ajustes lo
  vuelve a pedir (*Inicio de sesión único*), y el inicio de sesión único vuelve a funcionar una vez introducido. (Verificado en el
  código, no en un sistema en marcha: una copia así todavía lleva el suelo de compatibilidad 77 de la base de datos de la que se
  hizo, así que DENIS 4.6.x la rechaza aunque no contenga ningún valor sellado; una copia de una base de datos con suelo 77
  necesita DENIS 4.7.0 o posterior para restaurarse, con o sin secretos.)
* Desde la 4.6.2 la URL del emisor debe ser una dirección `https://`. `http://` se acepta solo para un proveedor en la propia
  máquina de DENIS (`127.0.0.1`, `[::1]`, `localhost`); una dirección `http://` guardada de otro host se rechaza al iniciar sesión
  hasta que se cambie a `https://`.

* El primer inicio de sesión de una identidad nueva crea una cuenta de lector con el nombre del correo y la vincula, en un solo
  paso de base de datos: un fallo ya no puede dejar una cuenta sin su vínculo.
* Una URL de emisor escrita con o sin barra final es un solo emisor (los vínculos que guardó una compilación anterior con barra
  todavía cuentan). Desde la 4.5.2 eso vale también al vincular: una identidad que tiene un propietario con una forma de escritura
  no puede vincularse a una segunda cuenta con la otra (el vínculo es una sola sentencia de base de datos que cambia una fila solo
  para el propietario real; `400` para la identidad de otra cuenta).
* Cuando ya existe una cuenta local con el mismo correo, el inicio de sesión se rechaza y lo dice; un administrador vincula la
  identidad en *Usuarios* (o `PATCH /api/users/{id}` con `sso_link: {issuer, sub}`, pidiendo la contraseña del administrador
  cuando su inicio de sesión tiene más de 10 minutos). El `sub` está en los detalles del usuario en el proveedor de identidad. Un
  vínculo se quita de la misma forma (`sso_unlink`).
* Cuando se cambia la URL del emisor en *Ajustes → Inicio de sesión y seguridad* (otra ruta de inquilino, de `http` a `https`),
  los vínculos existentes conservan el emisor antiguo y esas personas serían rechazadas. Guarde con `move_links: true` para
  pasarlos al emisor nuevo, pero solo cuando sea el mismo proveedor de identidad: los valores `sub` de otro proveedor no son las
  mismas personas. Desde la 4.5.2 el traslado y la nueva configuración son una sola transacción: un fallo deja ambos como estaban,
  y cuando una identidad pertenecería a dos cuentas distintas una vez que las dos formas sean una (un vínculo antiguo con barra
  para una cuenta, la dirección nueva para otra) no se cambia nada, la respuesta es `409` con el recuento, y el intento se audita
  como `sso.update_refused`. Desvincule o vuelva a vincular esas primero. El traslado se planifica a partir del ajuste guardado que
  leyó la petición; la transacción compara ese valor de nuevo una vez que tiene el bloqueo del ajuste, y cuando otra persona lo
  cambió entretanto la respuesta es `409` y no se escribe nada (dos traslados que leyeron el mismo emisor antiguo no pueden
  aplicarse ambos, así que ningún vínculo queda bajo un emisor que ninguna configuración nombra). En PostgreSQL, el primer inicio de
  sesión de una identidad (cuenta y vínculo), un vínculo y un traslado toman el mismo bloqueo de transacción para la identidad
  (ambas formas del emisor comparten su nombre) y el bloqueo de tabla que mantiene un traslado, así que ninguno decide sobre un
  estado que otro no ha terminado de escribir. Un desvínculo es una sola sentencia por clave y espera a un traslado en curso.
* El inicio de sesión público (`/api/auth/sso/login` y `/callback`) habla con el proveedor de identidad con un límite de 5 s de
  conexión, 10 s de lectura y 15 s en total, y **un plazo de 15 s por llamada** cubre cada uno de sus pasos: la comprobación de
  política del nombre del emisor, el descubrimiento, la consulta del punto de conexión de tokens y la petición del token reciben
  cada uno lo que dejaron los pasos anteriores. Como máximo se ejecutan 16 llamadas así a la vez en el proceso y 4 por inquilino;
  un inicio nuevo deja libres 4 de las 16 (y una de las 4 de un inquilino) para los retornos, así que una avalancha de inicios no
  puede impedir que vuelvan las personas que ya están en el proveedor de identidad. Más allá del presupuesto la respuesta es `503`
  con `Retry-After` de inmediato, y un inicio rechazado no consume los 60 inicios por minuto del inquilino. El documento de
  descubrimiento del proveedor se guarda en caché por inquilino y emisor (como máximo 64 entradas), y quienes llegan mientras se
  está descargando comparten esa única descarga. La caché y la descarga en curso se miran juntas bajo un solo bloqueo, así que un
  llamante que falló en la caché justo antes de que terminara la descarga de otro encuentra su resultado en lugar de volver a
  descargar.
  **Las consultas de nombres** se ejecutan en un grupo finito de 4 hilos de resolución para todo el proceso, compartido por la
  comprobación de política y la conexión de cada llamada; las llamadas que piden el mismo nombre comparten una consulta. Las
  direcciones que pasaron la política de salida del inquilino se conservan para la llamada y las usa la conexión, así que el nombre
  no se consulta por segunda vez (esto también cierra el hueco entre la comprobación y la conexión). Un llamante se va en su plazo;
  una consulta que el sistema operativo nunca termina retiene un hilo del grupo hasta el tiempo de espera propio del sistema, pero
  no retiene ninguna consulta en curso ni plaza de inicio de sesión. Cuando los 4 hilos están ocupados por tales consultas, una llamada que
  necesita una consulta nueva se rechaza de inmediato con `503` (y no se recuerda como fallo del proveedor). Límite: la consulta de
  nombres del sistema operativo no puede interrumpirse, así que esos como máximo 4 hilos, y los inicios de sesión que necesiten un
  nombre nuevo entretanto, son el coste de un resolutor averiado.
  Un retorno se comprueba primero contra su cookie y su estado, después se descargan los metadatos del proveedor y la dirección del
  punto de conexión de tokens, y solo entonces se consume el inicio en espera: un `503` por falta de sitio lo deja esperando, y el
  mismo enlace puede abrirse de nuevo. Si el último paso, el inicio de sesión local (calcula el hash de una contraseña en un primer
  inicio), no tiene sitio (`503`), el código del proveedor ya está gastado: DENIS conserva la identidad verificada 60 segundos para
  ese navegador (la cookie y el inquilino deben coincidir, y los ajustes de inicio de sesión único deben seguir permitiéndolo), y
  recargar la página termina el inicio de sesión sin volver a preguntar al proveedor; pasado un minuto, la persona empieza de
  nuevo.
* Una cuenta que inicia sesión con inicio de sesión único no tiene contraseña propia. Para configurar una aplicación
  de autenticación o una clave de acceso (por ejemplo, cuando una política lo pide), se acredita con un inicio de
  sesión único de los últimos 10 minutos en lugar de una contraseña; el campo de contraseña puede quedar vacío. Desde
  la 4.10.1 solo cuenta un nuevo inicio de sesión en el proveedor (sección siguiente).
* **Quitar a una persona en el proveedor de identidad no termina su acceso a DENIS.** Al proveedor se le pregunta solo
  al iniciar sesión. Deshabilite también la cuenta en DENIS: eso termina sus sesiones, sus claves de acceso y su
  contraseña, y los tokens de API que creó la persona dejan de funcionar.
  Desde la 4.10.1, *Las cuentas vinculadas al proveedor inician sesión solo con inicio de sesión único* (Ajustes,
  Inicio de sesión y seguridad, Inicio de sesión único; desactivado de forma predeterminada) rechaza las claves de
  acceso y las contraseñas de las
  cuentas vinculadas. Necesita un administrador que no esté vinculado, para el día en que el proveedor no esté
  disponible, y vale también mientras el inicio de sesión único está desactivado. Mientras está activado, el último
  administrador así no se puede vincular, deshabilitar, degradar ni limitar a algunos sitios
  (`sso_only_needs_local_admin`). El fin de un vínculo con un MSP sigue deshabilitando una cuenta que creó el MSP,
  también cuando es esa última. Los ajustes dañados (una edición a mano, una copia escrita a medias) cuentan como que esta
  opción está activada cuando DENIS no puede leerla en ellos. Si nadie puede iniciar sesión, `denis user add NAME --role
  admin` en el servidor crea un administrador nuevo, que puede guardar de nuevo los ajustes. Sin la opción, Estado nombra las cuentas vinculadas que también tienen una clave de acceso.
* **Límites del inicio de sesión (4.10.1).** Una cuenta tiene como máximo tres inicios de sesión a la espera de un
  código y como máximo 50 sesiones; uno nuevo sustituye al más antiguo de la misma cuenta, nunca al de otra persona.
  Una dirección puede iniciar 20 inicios de sesión único por minuto, y una red IPv6, 40.
* Una contraseña temporal puesta por un administrador no estorba un inicio de sesión único (sigue habiendo que cambiarla antes de
  iniciar sesión con ella).
* Un inicio de sesión a través del proveedor de identidad no pide ningún código de autenticación (el proveedor es la prueba). La
  política «exigir un segundo paso» sigue cubriendo una cuenta así: hasta que tenga una aplicación de autenticación o una clave de
  acceso, a toda petición fuera de las páginas de inicio de sesión se le responde «configure primero un segundo paso de inicio de
  sesión», y configurar uno se demuestra con un inicio de sesión único de los últimos 10 minutos (arriba).
* La dirección a la que el proveedor de identidad devuelve el navegador la construye DENIS a partir de la petición:
  `https://` cuando DENIS sirve TLS él mismo o se ejecuta con `--secure-cookies` (detrás de un proxy TLS), `http://`
  en caso contrario, después el nombre de host que usó el navegador, después `/api/auth/sso/callback`. La página de
  ajustes muestra la dirección, para que usted la dé al proveedor de identidad.
* **Una dirección de retorno fija (4.10.1, opcional).** *Dirección de retorno fija* (Ajustes, Inicio de sesión y
  seguridad, Inicio de sesión único;
  `return_address`) es la dirección de esta consola, por ejemplo `https://denis.example.com`. Con ella el proveedor
  recibe siempre esa dirección, sea cual sea el nombre con el que llegó la petición, y un navegador que abrió la
  consola con otro nombre empieza el inicio de sesión en la fija. Guárdela cuando el proveedor acepta direcciones de
  redirección de forma laxa (un comodín o un prefijo). Sin ella no cambia nada. Debe ser `https://` (`http://` simple
  solo para este ordenador), sin ruta; cualquier otra cosa se rechaza (`sso_return_address`). Cambiarla pide su
  contraseña, igual que otro emisor.
* **Atributos (claims) exigidos (4.10.1, opcional, desactivado de forma predeterminada).** DENIS puede rechazar
  también un inicio de sesión cuyo token de identidad no diga que la dirección de correo está verificada
  (`require_email_verified`; código `sso_email_not_verified`), no nombre su tenant (`required_tenant`, el claim `tid`
  de Microsoft Entra ID; `sso_wrong_tenant`) o no nombre su dominio de Google Workspace (`required_hosted_domain`, el
  claim `hd`; `sso_wrong_hosted_domain`). Valen también para las cuentas que ya existen, así que pruébelos con un
  segundo navegador mientras aún tiene la sesión iniciada. Un rechazo se audita como `sso.refused`. Sin ellos,
  `email_verified: false` se rechaza y un token sin el claim se acepta, como antes: Entra ID no lo envía (documentado
  por Microsoft como claim opcional), así que no lo exija allí. Un invitado de su tenant de Entra lleva el `tid` de su
  tenant: el claim del tenant no deja fuera a los invitados.

### Confirmar con inicio de sesión único (4.10.1)

Un proveedor de identidad suele mantener una sesión propia y deja entrar de nuevo al navegador sin preguntar. Hasta la
4.10.0 un inicio de sesión así confirmaba un cambio delicado como cualquier otro. Ahora una cuenta vinculada al inicio
de sesión único confirma solo con un inicio de sesión **nuevo** en el proveedor:

* La consola muestra *Volver a iniciar sesión*. DENIS envía el navegador al proveedor con `prompt=login` y `max_age=0`
  (`GET /api/auth/sso/login?fresh=1`) y comprueba la hora del inicio de sesión en el token de identidad firmado
  (`auth_time`): no debe ser anterior a esta petición, con 60 segundos permitidos por relojes que difieren. La
  petición pasa por el navegador, así que lo que pidió no prueba nada; solo prueba el token.
* Cuenta entonces durante 10 minutos en la nueva sesión de la consola. Se guarda en memoria: tras un reinicio DENIS
  vuelve a preguntar.
* Un inicio de sesión único normal sigue abriendo la consola. Confirma un cambio solo cuando su token muestra que la
  persona inició sesión en el proveedor justo entonces.
* Cuando el token no tiene `auth_time` (código `sso_auth_time_missing`) o tiene uno antiguo (`sso_not_fresh`), la
  página lo dice, nadie inicia sesión con él, la sesión que usted tiene se conserva, y el registro de auditoría recibe
  `sso.confirm_refused`.
* Una contraseña o una clave de acceso que la misma cuenta también tenga sigue confirmando como antes, salvo que esté
  activado *Las cuentas vinculadas al proveedor inician sesión solo con inicio de sesión único*: entonces confirma
  solo el nuevo inicio de sesión en el proveedor (también para Autopilot), y también donde la consola pide si no la
  contraseña (su campo dice entonces *inicio de sesión único, sin contraseña*).
* Una cuenta creada por su primer inicio de sesión único tiene una contraseña que nadie conoce. Para configurar un
  segundo paso que exige una política, deje la contraseña vacía: en su lugar cuenta el nuevo inicio de sesión en el
  proveedor.

**Compruebe su proveedor antes de actualizar.** OpenID Connect exige `auth_time` en el token cuando se pide `max_age`.
Algunos proveedores pueden necesitar que se active para el cliente (en Microsoft Entra ID es un claim opcional del
registro de la aplicación: mejor estimación, no probado). Con un proveedor que nunca lo envía, una persona que solo
tiene inicio de sesión único no puede confirmar un cambio delicado ni configurar un segundo paso de inicio de sesión
que pide una política. Conserve un administrador local con contraseña, o dé una a un administrador en el servidor con
`denis user reset <name>`. Esto se probó solo con el proveedor sustituto, no con uno real. SAML no está construido,
así que su `ForceAuthn` no se aplica.

### El secreto de cliente de inicio de sesión único en reposo (4.7.0)

Hasta la 4.6.x el secreto de cliente de los ajustes de inicio de sesión único era la única credencial que DENIS guardaba en texto
claro en su base de datos. Desde la 4.7.0 se sella como toda otra credencial (el formato de
[Actualizar el formato de los secretos](#actualizar-el-formato-de-los-secretos-44): bajo la clave de datos del inquilino, que protege
`secrets.key`), en el primer arranque tras la actualización, en una sola transacción. La página de ajustes y su API nunca devuelven
el secreto, sellado o no; solo dicen si hay uno configurado. El proveedor de identidad lo recibe solo en la petición de token de un
inicio de sesión. Una copia de seguridad sin secretos lo deja fuera, como antes.

**Con inicio de sesión único esta es una actualización sin vuelta para las versiones antiguas.** La transacción que sella el
secreto también sube el suelo de compatibilidad de la base de datos (al esquema V77, 4.7.0): la 4.6.x se niega entonces a
arrancar sobre la base de datos, porque enviaría el texto sellado al proveedor de identidad como secreto. Sin un secreto de cliente
de inicio de sesión único nada cambia: el suelo se queda donde estaba y la 4.6.x sigue abriendo la base de datos (incluidos agentes
e inquilinos). Antes de actualizar: haga una copia de seguridad junto con `secrets.key` (sin la clave el secreto no puede abrirse y
hay que volver a introducirlo en *Ajustes → Inicio de sesión y seguridad*). Para volver a la 4.6.x: restaure la copia hecha antes
de la actualización, o detenga DENIS y ejecute `denis secrets undo-v77`, que vuelve a escribir el secreto en texto claro y baja el
suelo en una sola transacción ([Operaciones](operations.md#volver-atrás-de-la-v77)); en PostgreSQL esto solo no lleva a una
versión que arranque (la 4.6.x acepta como mucho el esquema 72): restaure el `pg_dump` hecho antes de la actualización, o continúe a
mano con los pasos de esa sección. En un par PostgreSQL solo el líder sella; el nodo en espera nunca lee el secreto antes de liderar.

Las copias hechas antes de la actualización todavía contienen el secreto de cliente en texto claro: la copia hecha antes de la
migración (`backups/denis-before-<version>-<time>.db`), toda copia completa anterior y todo `pg_dump` hecho antes de la 4.7.0,
mientras se conserven. Guárdelas con el mismo cuidado que `secrets.key`, y cuando ya no necesite la vuelta atrás, renueve el secreto
de cliente en el proveedor de identidad e introduzca el nuevo en *Ajustes → Inicio de sesión y seguridad*.

### Para qué no se ha verificado el inicio de sesión único

DENIS inicia sesión por OpenID Connect con el flujo de código de autorización y PKCE. Desde la 4.9.0 el cliente es propio de DENIS
(hasta la 4.8.x era la biblioteca `openidconnect`, que necesita la caja `chrono` sin mantenimiento). Que aplica las reglas que
aplicaba la biblioteca es una mejor estimación: se compararon leyendo el código de la biblioteca, y las pruebas con un proveedor
simulado de abajo se escribieron para ambos y, según declara el autor, se ejecutaron con la biblioteca antes de retirarla (ningún
commit las muestra en verde con la biblioteca). Donde la 4.9.0 difiere de la biblioteca, se dice abajo. Las reglas:

* El documento de descubrimiento debe nombrar exactamente el emisor configurado (el mismo texto, barra final incluida). Las
  direcciones que nombra para el navegador, la petición de token y el conjunto de claves deben ser `https://`; `http://` sin cifrar
  solo se admite para un proveedor en esta máquina cuyo emisor sea a su vez una dirección `http://` en esta máquina (desde la 4.9.0;
  la biblioteca no lo comprobaba). El conjunto de claves se lee de su `jwks_uri`; una clave que DENIS no puede leer se omite, y un
  conjunto de más de 64 claves se rechaza (desde la 4.9.0). Cuando un token nombra un `kid` que el conjunto de claves en caché no
  tiene, el conjunto se vuelve a descargar de inmediato, como máximo una vez por minuto (desde la 4.9.0; antes, una clave que el
  proveedor acababa de rotar se rechazaba hasta diez minutos).
* El token de identidad debe estar firmado con un algoritmo que liste el documento de descubrimiento del proveedor. `none` y los
  tokens cifrados se rechazan, y también una cabecera con `cty` o `crit` o un `typ` distinto de JWT o JOSE. HS256, HS384 y HS512 se
  comprueban solo con el secreto de cliente (la regla de OpenID Connect para un cliente con secreto), nunca con una clave publicada,
  y solo cuando el secreto de cliente es al menos tan largo como el hash: 32, 48 o 64 bytes (RFC 7518, sección 3.2; desde la 4.9.0,
  un secreto más corto hace fallar un token así). Para RS256, RS384, RS512, PS256, PS384, PS512, ES256, ES384 y EdDSA con Ed25519 la
  clave es la que tiene el `kid` del token, destinada a firmas, del tipo del algoritmo; exactamente una clave debe encajar. Las
  claves RSA de unos 2048 bits (el límite inferior cuenta bytes enteros, así que pasan unos pocos bits menos) hasta 4096 bits se
  aceptan (hasta la 4.8.x no se rechazaba una clave más corta).
* El emisor debe ser el configurado, la audiencia debe contener el id de cliente y nada más, el nonce debe ser el de este inicio de
  sesión, y `exp` debe ser posterior a ahora, sin margen para desfase de reloj. `iat` debe ser un número pero no se compara con el
  reloj, y `nbf` no se lee (como antes). `sub` debe estar presente, no vacío y como máximo 255 bytes (OpenID Connect Core,
  sección 2; desde la 4.9.0).

Sus pruebas cubren lo que no necesita un proveedor real: los ajustes y sus comprobaciones, los inicios en espera (un solo uso,
caducidad, la cookie del navegador, los límites anteriores), la creación y vinculación de cuentas, los límites y tiempos de espera,
y todo el inicio de sesión contra un proveedor simulado en esta máquina que firma los tokens de identidad con claves que genera la
prueba (ES256, ES384, EdDSA y HS256: caducado, audiencia, emisor o nonce erróneos, `none`, una clave que no está en el conjunto, un
algoritmo no listado se rechazan). Los algoritmos RSA se comprueban, desde el JSON de un conjunto de claves pasando por la elección
de la clave hasta la firma, contra firmas publicadas creadas en otro lugar: RFC 7520 (RS256 y PS384) y, para RS384, RS512, PS256 y
PS512, las firmas sobre el mismo texto con la misma clave de las pruebas de la propia biblioteca. No se firmó ningún token RSA en
una prueba, así que ningún token RSA pasó por todo el inicio de sesión simulado. Así que:

* **El intercambio con un proveedor de identidad real no se ha ejecutado aquí**: el descubrimiento, la redirección, la petición de
  token y la comprobación de un token de identidad firmado real, incluido que un token erróneo o caducado se rechace. Ejecute un
  inicio de sesión completo contra su proveedor (un contenedor Keycloak o un cliente OAuth gratuito de Google Cloud no cuestan
  nada) antes de confiar en él.
* **La dirección de retorno a través de un proxy inverso no se ha probado.** Se construye a partir del nombre de host de la petición
  como se describe arriba; detrás de un proxy, compruebe que DENIS recibe el nombre de host del navegador y que `--secure-cookies`
  está puesto cuando el proxy habla `https://`, o la dirección enviada al proveedor diferirá de la de la página de ajustes.

## Claves de acceso

Cualquiera puede añadir claves de acceso a su propia cuenta (haga clic en su nombre en la cabecera → **Mi cuenta**) y después
iniciar sesión con una huella, la cara, un PIN del dispositivo o una llave de seguridad, sin contraseña que escribir o de la que
ser víctima de phishing.

* **Verificado, no solo presente.** Una clave de acceso solo se acepta si el autenticador verificó a la persona (biometría o PIN),
  así que un inicio de sesión con clave de acceso es en la práctica dos factores en uno.
* **Ligada a su dirección.** Una clave de acceso funciona solo en la dirección dada por
  `--public-url https://denis.example.com` (el navegador la rechaza en cualquier otro sitio, y DENIS comprueba además el origen).
  Sin `--public-url` las claves de acceso solo funcionan cuando navega a `http://localhost`. La dirección se configura, nunca se
  toma de las cabeceras de la petición.
* **Qué se guarda:** el id de la credencial y la clave *pública*. Una fuga de la base de datos no revela nada que permita iniciar
  sesión.
* Se acepta: ES256 (ECDSA P-256), que admiten todos los autenticadores de plataforma y llaves de seguridad; no se pide ni se acepta
  atestación, así que no hay certificado de dispositivo en el que confiar. Un contador que retrocede (clave clonada) se rechaza; los
  autenticadores que no cuentan (claves de acceso sincronizadas) están bien.
* **Añadir una clave de acceso** pide la contraseña y, desde la 4.10.1, también un código actual de la aplicación de
  autenticación (o un código de recuperación, que entonces queda gastado) cuando la cuenta tiene la aplicación: una
  clave de acceso inicia sesión sin la aplicación, así que la contraseña sola no añade ninguna. Cuenta un código
  confirmado en esta sesión en los últimos 10 minutos. Lo mismo vale cuando una política exige una clave de acceso y
  la persona añade la primera.
* Una clave de acceso no puede saltarse un cambio de contraseña pendiente, no puede iniciar sesión en una cuenta desactivada, está
  limitada en frecuencia como las contraseñas, y cada registro, eliminación e inicio de sesión está en el registro de auditoría.
* **Dispositivo perdido:** la persona la quita en *Claves de acceso*; un administrador puede quitar *todas* las claves de acceso de
  un usuario (`DELETE /api/users/{id}/passkeys`), o en el servidor `denis user reset-passkeys <name>` (4.5: quita todas las claves
  de acceso y cierra la sesión de la cuenta; la vía de vuelta cuando cambió el nombre de la consola y nadie puede usar una clave de
  acceso). Desde la 4.5, quitar claves de acceso también termina sesiones: la eliminación por el administrador cierra la sesión de la
  persona en todas partes, y quitar la propia clave de acceso termina todas las demás sesiones de la cuenta (esta permanece).
  Quitar el último segundo paso mientras la política de la aplicación de autenticación exige uno se rechaza (`409`), también cuando
  una aplicación de autenticación se desactiva en otra pestaña en el mismo momento. Las contraseñas siguen funcionando salvo que un
  administrador active el **inicio de sesión solo con clave de acceso** (*Ajustes → Inicio de sesión y seguridad*, para
  administradores o para todos). Lo impone la consola, no solo la página de inicio de sesión: una vez que una cuenta cubierta ha
  añadido una clave de acceso, su contraseña deja de abrir una sesión; hasta que haya añadido una, la contraseña todavía inicia
  sesión, pero toda otra petición se rechaza con `passkey_required` (HTTP 403) y la consola pide primero a la persona que añada una
  clave de acceso (los tokens de API no se ven afectados). El requisito se aplica solo donde las claves de acceso están activadas
  (`--public-url`, o la consola abierta como `http://localhost`), porque de otro modo no podría cumplirse. Si un administrador
  restableció la contraseña de la cuenta, la persona todavía puede iniciar sesión con la clave de acceso, y la contraseña
  restablecida se sustituye por una aleatoria que nadie conoce. Desde la 4.5 el requisito solo puede activarse donde haya claves de
  acceso disponibles (si no, `400`).
* **Cuando las claves de acceso ya no pueden funcionar (4.5).** Si DENIS se inicia sin `--public-url` (y no en loopback), o cambia el
  nombre de host público, las claves de acceso guardadas no pueden iniciar sesión (una clave de acceso está ligada al host para el
  que se creó). Una cuenta limitada a claves de acceso inicia entonces sesión de nuevo con su contraseña (con el paso de la
  aplicación de autenticación que pida la política), en lugar de quedar fuera; el registro dice por qué una vez. DENIS recuerda el
  host para el que se crearon las claves de acceso (ajuste `passkey.rp_id`, escrito en la primera comprobación, en cada registro y
  en cada inicio de sesión con clave de acceso). Añadir una clave de acceso en la dirección nueva vuelve a hacer la cuenta solo de
  claves de acceso.
* El contador de firmas de una clave de acceso avanza solo desde el valor contra el que se comprobó, en un solo paso de base de
  datos: de dos inicios de sesión con el mismo contador (un autenticador copiado), uno se rechaza.
* Verificado con un autenticador de software contra el protocolo completo (las respuestas falsificadas, repetidas, no verificadas,
  clonadas y de origen erróneo se rechazan todas) y en un navegador con un autenticador simulado. Todavía no verificado con una
  llave de seguridad física ni un teléfono.

## Aplicación de autenticación (TOTP)

Cualquiera puede añadir un segundo paso a su propia cuenta: *Mi cuenta* → **Aplicación de autenticación** → *Configurar*. DENIS pide
la contraseña de nuevo, muestra un código QR (y la clave, para escribirla a mano) para cualquier aplicación de autenticación (Google
Authenticator, Microsoft Authenticator, Authy, 1Password, Aegis…: estándar RFC 6238, 6 dígitos, 30 segundos), y la activa solo
después de que la persona escriba un primer código correcto. Se muestran una vez diez **códigos de recuperación**.

* **Al iniciar sesión**, una contraseña correcta solo consigue un *ticket* de corta duración (5 minutos) y de un solo uso; la sesión
  llega cuando el código es correcto. Cada código funciona **una vez** (un código visto por encima del hombro no puede repetirse), se
  tolera un reloj un poco adelantado o atrasado (un paso de 30 segundos en cada sentido), y un código de recuperación funciona una
  vez.
* **La adivinación se limita.** Los códigos erróneos cuentan contra la cuenta con el mismo bloqueo creciente que las contraseñas
  erróneas, cinco códigos erróneos anulan el ticket, y una contraseña correcta **no** reinicia ese recuento, así que volver a
  escribirla no puede reiniciar la adivinación. Los intentos erróneos se cuentan también por dirección de cliente. Aparecen en el
  registro de auditoría (`auth.mfa_failed`), igual que activarla o desactivarla, los códigos de recuperación nuevos y el uso de un
  código de recuperación.
* **Las claves de acceso** ya son dos factores (el dispositivo más una huella o PIN), así que un inicio de sesión con clave de acceso
  no pide código.
* **Las acciones sensibles piden de nuevo la contraseña**: configurar, desactivar y generar códigos de recuperación nuevos (esto
  último también necesita un código actual).
* **Exigirla.** *Ajustes* → **Inicio de sesión y seguridad**: exigir un segundo paso (una aplicación de autenticación *o* una clave
  de acceso) a nadie, a los administradores o a todos. A quien se le exija y no tenga ninguno se le pide que configure uno en su
  siguiente petición, y nada más funciona hasta que lo haga (los tokens de API no se ven afectados). Mientras se exige, una persona no
  puede desactivar su único segundo paso. Desde la 4.6.2 una persona a la que cubre el requisito y cuyo único segundo paso es una
  clave de acceso (sin ninguna aplicación de autenticación activada) inicia sesión con la clave de acceso: a la contraseña sola se le
  responde como a una errónea, igual que para una cuenta limitada a claves de acceso. Cuando las claves de acceso no pueden funcionar
  en este arranque (sin dirección pública, o una nueva para la que no se crearon las claves), la vía de entrada vuelve a ser la
  contraseña con el código que pide el requisito.
* **Teléfono perdido:** un administrador restablece la aplicación de autenticación de la persona (*Usuarios* → *Restablecer*, o
  `DELETE /api/users/{id}/totp`); se cierra la sesión de la persona, que inicia sesión con la contraseña (o una clave de acceso) y la
  vuelve a configurar. Cuando ya nadie que pudiera hacerlo puede iniciar sesión, el mismo restablecimiento está en la línea de
  órdenes del equipo: `denis user reset-mfa <name>` (SQLite con `--db`, PostgreSQL con el mismo `--database-url` que `denis run` y la
  contraseña en `DENIS_DATABASE_PASSWORD`). Se audita como el restablecimiento de la consola.
* **Qué se guarda.** Un código no puede comprobarse contra un hash, así que hay que conservar el propio secreto. Desde la 4.2 se
  guarda **sellado**: cifrado (AES-256-GCM) con la misma clave de datos que las credenciales de integraciones, que vive en
  `secrets.key` en el directorio de datos y nunca en la base de datos, y ligado a su propia cuenta (un secreto sellado copiado a otra
  cuenta no funciona). Por tanto, una copia o copia de seguridad de la base de datos sola no produce códigos. Guarde una copia de
  `secrets.key` a buen recaudo y **por separado** de las copias de la base de datos (no en el mismo lugar ni en el mismo archivo):
  una restauración la necesita, porque una base de datos restaurada sin la clave correspondiente no puede abrir los secretos de las
  aplicaciones de autenticación (ni las credenciales de integraciones). El secreto se muestra una vez, al configurarlo, y no vuelve a
  devolverse. Los códigos de recuperación se guardan solo como hashes Argon2id con sal (desde la 4.10.0; punto siguiente), sin
  `secrets.key`, así que también funcionan cuando ese archivo se pierde.
* **Códigos de recuperación desde la 4.10.0.** Los códigos creados antes de la 4.10.0 siguen funcionando. DENIS los convierte por sí
  mismo a la forma de almacenamiento actual, aproximadamente un minuto después del arranque (tras una actualización: una vez
  confirmada la versión nueva), una persona cada vez; los códigos usados siguen usados, y nadie tiene que hacer nada. Una conversión
  interrumpida continúa en el siguiente arranque o en una hora. Una copia de seguridad anterior a la 4.10.0 contiene la forma
  anterior; puede restaurarse como antes y se convierte del mismo modo. Después de **volver a una versión anterior**, esa versión
  rechaza los códigos de recuperación convertidos y los creados con la 4.10.0: consulte
  [Códigos de recuperación después de volver atrás](operations.md#códigos-de-recuperación-después-de-volver-atrás-4100).
* **Actualizar desde una versión anterior.** Los secretos guardados antes de la 4.2 se sellan una vez en el primer arranque de la 4.2
  (en una transacción; en un par PostgreSQL no importa qué nodo arranca primero). Hasta entonces, y si el sellado falla (se registra y
  se vuelve a intentar en el siguiente arranque), siguen funcionando como están, así que nadie queda fuera. `denis serve` y
  `denis demo` nunca los sellan: a menudo abren una copia, o la base de datos de otra instalación, con un directorio de datos propio.
* **Copias hechas antes de la actualización.** Una vez que la base de datos activa ya no contiene ningún secreto en
  claro, DENIS recorre una vez su propia carpeta `backups`: las copias programadas y manuales reciben el mismo sellado
  en el sitio (se conserva su fecha), así que ya no guardan los secretos legibles. Las copias que hizo el actualizador
  antes de la actualización (`denis-before-…`, también las de cada inquilino bajo `backups/tenants/`) se dejan
  exactamente como están, porque existen para deshacer esa actualización y la versión anterior no puede leer secretos
  sellados; Estado las nombra hasta que la poda del actualizador (o usted) las elimine. Elimínelas cuando ya no
  necesite volver atrás. Para sellar usted mismo los secretos de las copias programadas y manuales en cualquier
  momento, ejecute `denis user scrub-backups` (con el `--data-dir` de la instalación); imprime lo que cambió y puede
  ejecutarse de nuevo. `denis user scrub-backups --include-update-copies` sella además las copias previas a la
  actualización: hágalo solo cuando ya no necesite volver a una versión anterior, porque después una reversión a una
  copia así no puede leer las aplicaciones de autenticación y cada persona configura la suya de nuevo. Desde la 4.10.1
  las copias que hizo un inquilino por sí mismo reciben el mismo sellado, una vez cuando arranca el inquilino y con la
  orden. A esto no llegan: las copias que usted haya hecho en otro sitio, las copias de clientes subidas a un MSP
  (`backups/from-agents/`, nunca se abren) y, en PostgreSQL, el registro de escritura anticipada, su archivo WAL, las
  copias base anteriores y las réplicas en streaming, que pueden conservar los valores antiguos después de `VACUUM
  (FULL)`: rótelos (o protéjalos como la base de datos) tras la actualización.
* **Si `secrets.key` se pierde o se sustituye.** Como con las credenciales de integraciones, un secreto sellado no puede leerse. Una
  instalación única arranca igualmente (para un secreto de aplicación de autenticación el arranque nunca se detiene y el secreto nunca
  se elimina), y el registro y la página Estado nombran las cuentas afectadas; sus códigos de autenticación se rechazan: esas
  personas inician sesión con un código de recuperación o una clave de acceso, o un administrador restablece su aplicación de
  autenticación y la configuran de nuevo. `denis user reset-mfa --unreadable` restablece todas esas cuentas de una vez desde el
  equipo. Lo mismo ocurre con una cuenta de una base de datos o inquilino importado desde otra instalación; una importación de
  inquilino nombra esas cuentas en su aviso auditado de «volver a introducir».
* **Par PostgreSQL.** Ambos nodos deben usar el **mismo** `secrets.key`, siempre. El primer nodo que arranca registra en la base de
  datos compartida un valor de comprobación de su clave (un HMAC de un texto fijo con la clave, que no revela nada sobre ella); un
  nodo cuya clave difiera se niega a arrancar, antes de sellar o abrir nada, y la página Estado del nodo en ejecución lo nombra.
  Consulte [Alta disponibilidad](high-availability.md#qué-deben-compartir-los-dos-nodos).
* **Claves de datos de inquilinos (4.4, cimientos).** La jerarquía de claves tiene dos niveles. La clave maestra es `secrets.key`,
  un archivo fuera de toda base de datos. Cada inquilino recibe su propia clave de datos aleatoria, guardada en la base de datos de
  ese inquilino como el ajuste `secrets.dek`, **cifrada con la clave maestra**; no puede leerse sin `secrets.key`. Los secretos se
  guardan entonces como valores `enc2:`, cifrados con la clave de datos del inquilino, con el inquilino y el nombre del ajuste
  ligados al cifrado: un valor copiado a otro inquilino o a otro ajuste no se abre. Los valores `enc1:` existentes siguen abriéndose.
  DENIS pasa una instalación existente a este formato por sí solo en el primer arranque de esta versión, en un solo paso, todos los
  valores o ninguno (consulte [Actualizar el formato de los secretos](#actualizar-el-formato-de-los-secretos-44)). Ambas claves pueden cambiarse
  a petición sin perder un secreto, y puede conservarse una copia de la clave maestra bajo una frase de contraseña que usted escribe
  (consulte [Gestión de claves](key-management.md)). Contra qué protege esto: que la exportación o copia de un inquilino
  abra los secretos de otro, y que un valor se copie entre inquilinos en una base de datos. Contra qué no protege: alguien con root en
  el equipo de DENIS, un volcado de memoria del proceso en ejecución o alguien que tenga a la vez la base de datos y `secrets.key`.
  **Qué respaldar:** `secrets.key` (por separado de las copias de la base de datos) y la base de datos, que contiene la fila cifrada
  de la clave de datos. Una copia de seguridad que deja fuera los secretos sigue conteniendo la fila cifrada de la clave de datos.
  **Si `secrets.key` se pierde**, las claves de datos no pueden abrirse, así que hay que volver a introducir todas las credenciales de
  integraciones y las aplicaciones de autenticación de todos los inquilinos; el inventario y el historial no se ven afectados.
  `secrets.key` es el único archivo que nunca debe perder.
* **Operadores de MSP.** Los secretos de autenticación de los operadores de la consola del MSP ya se guardaban sellados de la misma
  forma. Desde la 4.2, el último paso de código aceptado de cada autenticador de operador se conserva en el almacén de control, así
  que el código de un operador funciona una sola vez también tras un reinicio y cuando dos peticiones lo llevan a la vez.

## Actualizar el formato de los secretos (4.4)

Todo secreto que guarda DENIS (credenciales de integraciones, contraseñas de canales de notificación, claves de IA, comunidades SNMP,
las aplicaciones de autenticación de sus usuarios, las claves de Autopilot y las suscripciones push) está cifrado. Hasta la 4.3 todos
se cifraban directamente con el archivo de clave `secrets.key` (el formato `enc1:`). Desde la 4.4 cada inquilino tiene una clave de
datos propia, guardada en la base de datos de ese inquilino y a su vez cifrada con `secrets.key`; los secretos se cifran con la clave
de datos (el formato `enc2:`). `secrets.key` sigue siendo el único archivo que nunca debe perder.

**Qué ocurre en el primer arranque de la 4.4.** DENIS crea la clave de datos del inquilino y vuelve a cifrar todos los secretos de esa
base de datos en **una sola transacción**: todos o ninguno. No tiene que hacer nada y no se le pregunta nada. El arranque no se
ralentiza de forma apreciable: lee cada secreto una vez, lo vuelve a cifrar y los escribe de una vez (mejor estimación: muy por
debajo de un segundo en una instalación normal, unos segundos con miles de aplicaciones de autenticación; no medido en instalaciones
grandes). Un segundo arranque no encuentra nada que hacer. En un par PostgreSQL solo lo hace el nodo que tiene el liderazgo, nunca el
nodo que espera; un agente migra su propia base de datos y un inquilino la suya. El registro dice qué se movió («sealed values moved
to per-tenant data keys: ...», solo recuentos) y el registro de auditoría tiene una entrada `secrets.migrate`.

**Haga antes una copia de seguridad.** Antes de actualizar, ejecute `denis backup` (o copie el archivo de la base de datos junto con
`secrets.key`, en un lugar que no sea el mismo archivo). La propia actualización también conserva una copia de la base de datos de
antes de la actualización. Esa copia es la que restaura para volver a una versión anterior; se hizo antes del traslado, así que está
en el formato antiguo.

**Verlo antes de que ocurra.** `denis secrets migrate --dry-run` (con los mismos `--db`, `--data-dir` y, en PostgreSQL,
`--database-url` que `denis run`) cuenta qué cambiaría por tipo y no escribe nada, ni siquiera la clave de datos.
`denis secrets migrate` hace el traslado a mano (detenga DENIS antes); ejecutarlo dos veces es inofensivo.

**Si no puede trasladar.** Un secreto que no se abre (por ejemplo la aplicación de autenticación de una cuenta cuyo secreto selló el
`secrets.key` de otra instalación, o un secreto de conector dejado por un inquilino importado) detiene todo el traslado: no se cambia
nada, ni siquiera la clave de datos. DENIS entonces **arranca igualmente, en el formato antiguo**, que leen todas las versiones
anteriores, escribe el motivo en el registro y en el registro de auditoría y muestra un aviso en la página Estado hasta que un
arranque lo consiga. Es deliberado. El almacén está entonces por completo en el formato antiguo, un estado completo y admitido, y los
motivos que pueden detener el traslado son cosas de las que las versiones anteriores solo advertían; negarse a arrancar por ellas
convertiría un aviso en una caída. Lo que haría insegura la lectura sigue rechazando el arranque como antes (una clave de datos que
`secrets.key` no puede abrir, un secreto de conector o un campo que no se abre, un secreto en un formato que esta versión no conoce).
Corrija la causa (restablezca la aplicación de autenticación de esa cuenta, o vuelva a introducir esa credencial) y reinicie.

**Volver a una versión anterior.** Una versión anterior no puede leer `enc2:`. Evidencia: verificado en el código de la 4.3.0, que
toma un valor que no empieza por `enc1:` por texto claro y lo cifra una vez más, así que el secreto guardado pasaría a ser el texto
del formato nuevo y toda integración que lo use fallaría. Hay dos formas seguras de volver:

1. **Restaure la copia** que DENIS hizo antes de la actualización (o su propia copia de antes) junto con su `secrets.key`, e inicie
   sobre ella la versión anterior. No hace falta nada más.
2. **Convertir en el sitio.** Detenga DENIS, haga una copia de seguridad y ejecute `denis secrets downgrade-envelope` (las mismas
   opciones que arriba; `--dry-run` muestra los recuentos). En una transacción vuelve a cifrar cada valor `enc2:` como `enc1:` y
   elimina la clave de datos, y lo dice en pantalla. Inicie después la versión anterior. **No** vuelva a iniciar la 4.4 sobre ella
   salvo que quiera que el traslado se haga de nuevo.

**Copias de seguridad e importación de inquilinos.** Una copia que deja fuera los secretos (lo predeterminado) se devuelve al formato
antiguo dentro de la copia, para que pueda restaurarse en cualquier instalación, como antes; las aplicaciones de autenticación que
contiene se abren solo con el `secrets.key` con el que se sellaron. Una copia de una base de datos PostgreSQL hecha con `pg_dump` no se
convierte: contiene la clave de datos y solo se abre con el `secrets.key` de su instalación, y un arranque con otro se rechaza con un
mensaje que nombra el archivo. Una importación de inquilino primero devuelve la copia al formato antiguo mientras todavía lleva el
nombre antiguo del inquilino, y luego le da el nombre nuevo; sus secretos se cifran de nuevo bajo la clave de datos del inquilino nuevo
en el siguiente arranque. Una copia de otra instalación (otro `secrets.key`) mantiene la regla de siempre: lo que no puede abrirse se
elimina y se lista en «volver a introducir».

**No trasladado a la clave de datos.** El token de retransmisión del enlace del MSP y los secretos de autenticación y claves de enlace
de los operadores de la consola del MSP (el almacén de control) se quedan en el formato antiguo, sellados directamente con la clave
maestra, y siguen funcionando. Cambiar la clave de datos de un inquilino, cambiar `secrets.key`, una copia de la clave maestra protegida
con frase de contraseña y mover un inquilino con sus secretos se describen en [Gestión de claves](key-management.md). El
cambio de la clave maestra cubre también estos valores.

## Lista de comprobación de refuerzo

- [ ] HTTPS activado (lo predeterminado), con la CA de confianza o su propio certificado instalado; nunca `--no-tls` en una red.
- [ ] Puerto de ingesta protegido por cortafuegos a las direcciones de los agentes, y TLS o VPN delante si cruza redes no confiables.
- [ ] Ejecutar como usuario sin privilegios con capacidades (la unidad systemd lo hace); directorio de la base de datos `0700`.
- [ ] Definir `--public-url` y hacer que la gente añada una clave de acceso o una aplicación de autenticación; exigir un segundo paso (*Ajustes* → *Inicio de sesión y seguridad*), o el inicio solo con clave de acceso para los administradores.
- [ ] Decidir cuáles de las conexiones salientes predeterminadas anteriores quiere, y desactivar el resto.
- [ ] Cuentas nominales individuales; *lector* de forma predeterminada; pocos administradores; revisar el registro de auditoría.
- [ ] Rotar los tokens de agente cuando cambien el personal o el hardware; revocar los tokens de agentes retirados.
- [ ] Si activa la entrada de syslog: liste solo las direcciones que envían, prefiera TCP o TLS a UDP, manténgala en la red de gestión y compruebe la retención y el tope de filas.
- [ ] Respaldar la base de datos; probar una restauración.
- [ ] Mantener el binario actualizado; ejecutar `cargo audit` en su proceso de compilación.
- [ ] En redes OT: solo puerto espejo, `--profile ot`, exclusiones para todo lo frágil.

## Verificación realizada

* Pruebas unitarias y de integración (unas 12 700) que incluyen pruebas negativas: acceso sin autenticar a cada ruta, cada
  rol en cada tipo de ruta, indicadores de sesión y cookie, bloqueo, cabecera CSRF, rebinding, vinculación y revocación de tokens,
  límites de frecuencia de tokens de API, CSV y HTML hostiles, secretos nunca devueltos por ningún punto de conexión de ajustes.
* Fuzzing guiado por cobertura (libFuzzer) con 43 objetivos sobre los analizadores de entradas no confiables: las
  tramas capturadas y
  toda la ruta por trama del hilo de captura, las respuestas de inicio de sesión con clave de acceso, el feed de ciclo de vida de
  fabricantes, los túneles espejo (ERSPAN, GRE, VXLAN, Geneve), respuestas DNS, el informe de agente, el volcado SNMP sin procesar,
  los decodificadores de protocolos industriales (incluidos los lectores de capa 2 y BER y el reensamblado de fragmentos IP), los
  archivos SCL cargados, las cabeceras de extensión IPv6 y los mensajes de identidad, las respuestas SNMP y SNMPv3, los banners de
  dispositivos, los analizadores de respuestas de los conectores de aplicación, el canal de gestión del MSP, las listas de amenazas, la contabilidad RADIUS, syslog y la importación CSV de activos.
  Catorce de los 23 primeros se ejecutaron unos cinco minutos cada uno en 2026 (no hay constancia de una ejecución así para los demás, como los túneles espejo, el reensamblado de fragmentos IP y el canal del MSP) y encontraron dos fallos reales en los ocho
  primeros objetivos (un banner y una cadena hexadecimal SNMP cortados dentro de un carácter de varios bytes), ambos corregidos; no
  consta ningún fallo en los demás. Cinco minutos es una prueba de humo, no una garantía: no se han hecho ejecuciones más largas. Las
  pruebas con tramas hostiles y de recuperación (unas 150 tramas mal formadas, 150 000 mutaciones, archivos de captura y de base de
  datos dañados o sobredimensionados) se ejecutan con las pruebas ordinarias.
* `cargo audit` contra la base de avisos RustSec, en cada ejecución de CI, contra las aproximadamente 410 cajas de
  `Cargo.lock`.
* Existe una política de divulgación coordinada (`SECURITY.md` en el repositorio: notificación privada de vulnerabilidades de GitHub).
* Todavía no hecho (hágalo antes de vender): una prueba de penetración independiente y una revisión de la implementación con proxy TLS
  que pretenda entregar.

## Notas para quienes hacen pruebas de penetración

* Alcance: la interfaz y la API en el puerto 8080, la ingesta de agentes en 8081 (si está activada), la CLI y el archivo de base de
  datos en el equipo, y los analizadores de paquetes (envíe tramas manipuladas a la interfaz de captura).
* Cuentas sugeridas: una por rol (`denis user add …`). `--insecure-no-auth` debe estar *ausente*; se rechaza en direcciones que no
  sean loopback.
* Cosas que probar: eludir la autorización por método, ruta o mayúsculas, fijación y reutilización de sesiones tras cerrar sesión o
  cambiar la contraseña, CSRF sin la cabecera `X-Denis`, trucos con la cabecera `Host`, JSON demasiado grande o profundamente anidado,
  cargas de importación CSV, XSS almacenado mediante nombres de host y cadenas mDNS/SSDP/LLDP, adivinación de tokens en la ingesta,
  tramas ARP/DHCP/mDNS mal formadas, bucles de compresión de nombres DNS, agotamiento de recursos (muchos hosts, flujos,
  conversaciones). El comportamiento esperado es un rechazo limpio sin caídas; hay límites para hosts, flujos, conversaciones, tamaño
  de petición, filas CSV e historial almacenado.

## Detalles de la consola

Explicaciones que antes se imprimían en las pantallas de la consola. La consola muestra una versión corta detrás del pequeño botón (i)
junto a la etiqueta que explica; «Más en la documentación» en ella lleva aquí.

* Permita que las personas inicien sesión a través de un proveedor de identidad (Entra ID, Okta, Google Workspace, Keycloak, cualquiera que hable OpenID Connect) en lugar de una contraseña local. El primer inicio de sesión de una identidad crea automáticamente una cuenta de lector para ella, identificada por su correo; amplíe su rol después como en cualquier otra cuenta. Si un correo ya pertenece a otra cuenta local, el inicio de sesión se rechaza hasta que un administrador vincule las dos explícitamente. Las cuentas locales, incluida la contraseña inicial de administrador, siguen funcionando junto a esto.
* Opcional, con su propia clave: DENIS puede usar un proveedor de IA que usted configure para un conjunto creciente de funciones activables individualmente que se describen abajo. Cada llamada se factura a su propia cuenta con el proveedor que elija: DENIS no ejecuta ni aloja nada de esto. Solo se envía contexto compacto y ya procesado (el resumen y los motivos propios de una alerta, la etiqueta de un dispositivo), nunca tráfico sin procesar, nunca más de lo que necesita realmente la función que active.
* El registro de decisiones anota quién reconoció, resolvió o reabrió qué alerta o incidente, cuándo y por qué. Tiene su propio periodo, independiente del ajuste anterior: permanece después de que las propias alertas e incidentes se hayan eliminado. De 90 a 3650 días; 1095 (3 años) es el predeterminado. Introduzca 0 para conservarlo para siempre. Contiene nombres de usuario y las notas que escribieron las personas, y ningún otro dato personal.
* Una idea aproximada de cuánto se han usado realmente estas funciones: un recuento de llamadas y, cuando la propia respuesta del proveedor lo comunicó, su recuento de tokens. No es información de facturación exacta; consulte el panel de su proveedor para eso.
* Añade a alertas y hallazgos un botón «Explicar con IA»: un resumen en lenguaje sencillo por clic. Nunca automático: solo se llama cuando hace clic en el botón, enviando solo el resumen, los motivos y la etiqueta de dispositivo propios de esa alerta o hallazgo. Desde la 4.6.0 el prompt de una alerta lleva además la propia descripción de DENIS de cada dirección que nombra la alerta (como máximo 12): la propia dirección de este dispositivo, privada (y si está dentro de una red que DENIS vigila), espacio de direcciones compartido (NAT de operador o una VPN), enlace local, loopback, multidifusión, reservada o pública, el nombre de un dispositivo del mismo sitio que el inventario tiene para ella, y quién abrió las conexiones cuando la regla lo registra. Se le dice al modelo que use estas descripciones y que nunca llame externa o pública a una dirección salvo que DENIS diga que es pública. Las mismas líneas forman parte de lo que envía el seguimiento y de su lista «Lo que se enviará».
* Añade a las alertas un botón «Pedir la opinión de la IA» (llamado «Evaluar y explicar con IA» antes de la 4.6.0; compartido con el Análisis de comportamiento del dispositivo de abajo) y aporta la sección de evaluación: qué significa, una lectura de triaje (probablemente benigno / sospechoso / requiere investigación), qué podría pasar si se ignora y los pasos concretos siguientes, además de la estimación de riesgo propia de la IA en lenguaje sencillo, mostrada junto a la gravedad de DENIS (nunca en su lugar). Desde la 4.6.0 el diálogo de la alerta muestra el riesgo, la clasificación, el razonamiento y las comprobaciones sugeridas, y no el «qué significa» ni el «si se ignora» de la IA (la propia orientación de DENIS dice ambos); la respuesta los sigue llevando. Solo consultivo; DENIS nunca actúa por sí mismo sobre nada de ello. Solo se llama cuando hace clic en el botón, enviando los mismos datos de la alerta que la función de explicación anterior. Bajo la respuesta, los editores pueden hacer hasta seis preguntas de seguimiento sobre la misma alerta (una llamada al proveedor cada una, respuestas de como máximo 350 tokens). Cada una lleva los mismos datos que la evaluación más una copia abreviada de ella, las últimas preguntas y respuestas del hilo y, si la persona escribió una, una nota de como máximo 1000 caracteres en «Lo que sé», enviada como una afirmación no verificada que nunca cambia la gravedad ni la puntuación de DENIS. Una lista «Lo que se enviará» lo muestra antes de cada pregunta. La conversación no se guarda; solo se conserva una nota para la que la persona marque «Guardar también esto como nota en la alerta» (o guarde con «Guardar solo la nota»), en el registro de decisiones de la alerta, visible para todos los que pueden ver la alerta, y anotada en el registro de auditoría por longitud, nunca por el texto. Las propias respuestas de la IA nunca se guardan. Cuenta en las cifras de uso de abajo; sin un interruptor aparte.
* Añade la vista de IA al Resumen del Panel (un switch **IA | Datos**, IA elegida primero): una breve visión general de la actividad de alertas del último día. Nunca se genera al abrir o actualizar el panel: una tarea en segundo plano la regenera por sí sola, solo cuando ha habido actividad de alertas nueva y significativa desde la última, como mucho cada pocos minutos.
* Añade un botón «Preguntar a DENIS» junto a «Escanear ahora»: un panel que permanece abierto mientras se mueve entre pantallas, para cinco tipos de peticiones: preguntar por la actividad de alertas reciente («¿Qué ha cambiado en las últimas 24 horas?»), buscar un destino en el historial de tráfico propio de cada dispositivo («¿Ha hablado algo con 1.2.3.4?»), saltar directamente a una pantalla o página de Ajustes («Llévame a Topología», «Abre los ajustes de SSO»), hacer una pregunta práctica respondida desde la documentación real («¿Cómo añado un switch?»), o preguntar qué puede hacer. La IA nunca responde a partir de hechos inventados, ni actúa sobre un ajuste ni realiza acción alguna por sí misma: para una búsqueda solo elige cómo buscar, y DENIS ejecuta esa búsqueda; para una pregunta práctica solo describe una página real de la documentación. Solo se llama cuando hace una pregunta.
* Añade una sección «Resumen de seguridad de IA» a sus informes periódicos (Ajustes → Funciones de IA → Informes de seguridad): dispositivos, dispositivos nuevos, actividad de alertas, hallazgos abiertos y riesgos aceptados durante el periodo del informe, en lenguaje sencillo. Se escribe una vez, cuando se genera y guarda un informe (con su horario actual, o «Generar ahora»), nunca con un temporizador propio aparte, y nunca para «Abrir un informe en vivo sin guardarlo» (ese enlace sigue siendo instantáneo y gratuito). Si la llamada a la IA falla, el informe se genera igualmente sin resumen.
* Aporta una sección «Cambio de comportamiento» al mismo botón «Evaluar y explicar con IA», para alertas que describen un cambio respecto al patrón establecido de un dispositivo (destino nuevo, puerto nuevo, horas inusuales, volumen de tráfico inusual): lo que el dispositivo hace normalmente, comparado con lo que acaba de cambiar. Solo se ofrece en esos tipos de alerta: DENIS ya decidió que el cambio era significativo antes de que aparezca el botón. Solo se llama cuando hace clic en él.
* Añade un botón «Evaluar las consecuencias con IA» al diálogo de detalle del incidente (página Incidentes): qué podría pasar de forma realista si se ignora este incidente concreto, más explicaciones inocentes y el único dato que lo aclararía. Con un clic, por incidente. La prioridad y el texto de consecuencias propios de DENIS basados en reglas siguen exactamente igual en cualquier caso: es una opinión adicional mostrada junto a ellos, nunca un sustituto. Puede consumir créditos de API.
* Solo tiene sentido con las consecuencias de incidentes anteriores también activadas. Escribe esa misma evaluación en segundo plano, sin que nadie haga clic en el botón, para incidentes abiertos que ya están en prioridad Actuar ahora o Investigar hoy. Como máximo una vez por incidente y por cambio, y solo después de que haya dejado de absorber alertas nuevas durante 5 minutos; como máximo 50 llamadas al día en todos los incidentes. Puede consumir créditos de API.
* El interruptor maestro: mientras está desactivado, DENIS nunca llama a ningún proveedor de IA para ninguna función de abajo, sea lo que sea que esté configurado o activado por debajo.
* Cada una está desactivada de forma predeterminada y solo llama al proveedor de arriba para lo que dice abajo: nada se ejecuta en segundo plano salvo que su propia descripción lo diga.

<!-- source-sha256: 3c7ccb0de496fe90adb5a25fcccde70c59155c988c8ef8ff8cbd605e704599a3 -->
