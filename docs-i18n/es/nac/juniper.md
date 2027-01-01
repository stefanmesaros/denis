# Aplicación: Juniper SRX

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/juniper.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la documentación de Juniper sobre NETCONF y la API XML de Junos y se comprobó contra un SRX simulado en las propias pruebas de DENIS. Nunca se ha ejecutado contra un SRX real. Nada de lo que hay aquí figura como validado en hardware.

Uso de laboratorio: el bloqueo de un host (address set) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Las acciones nuevas de la 4.1 (bloqueo de flujo, cuarentena, finalizar sesiones) necesitan además *Permitir acciones experimentales (uso de laboratorio)*. Liberar una acción y retirar lo que DENIS creó siempre funciona.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para las direcciones de la lista protegida de este conector, para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo) y para cualquier dirección que pertenezca al propio SRX, antes de que se envíe nada. Liberar nunca se rechaza por estos motivos.

DENIS habla con el SRX por **NETCONF sobre SSH**, con el programa `ssh` propio del host (y `sshpass` para una contraseña o una clave protegida): no implementa SSH por sí mismo. Ambos programas deben estar en una carpeta del sistema, y ellos y su carpeta deben pertenecer a root sin permiso de escritura para nadie más (4.10.1); por eso se rechaza `sshpass` de Homebrew en macOS. Desde la 4.10.1 solo cuentan los ajustes del conector: DENIS no lee los archivos de configuración de `ssh` del host ni del usuario del servicio, y no ofrece ninguna clave de un agente SSH. No hay ninguna API REST en Junos que sea tan universal.

## Qué puede hacer DENIS en un SRX

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (address set) | Un objeto de dirección `denis-<tag>-<id>` (la dirección del dispositivo, `/32`) en el libro de direcciones global, añadido al address-set que usted creó para los bloqueos. Después termina las sesiones abiertas del dispositivo, sean cuantas sean. Cuando el SRX lo rechaza o no se puede llegar a él para eso, el bloqueo sigue en vigor y se puede liberar, pero está «Sin confirmar» y dice por qué. | Nunca crea ni edita la política que usa el conjunto. Se rechaza una dirección que ya está en el conjunto con otro nombre: DENIS nunca se apropia de una entrada que no creó. |
| **Cuarentena** (address set de cuarentena) | Lo mismo, en un segundo address-set que usted creó para la cuarentena. | Nunca crea una política de permiso ni edita sus políticas. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias políticas para ese conjunto (DHCP, DNS, NTP, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear flujo** (regla de denegación) | Una política de seguridad `denis-<tag>-<id>` (`then deny`, con registro) para exactamente un origen, destino, protocolo y puerto, **la primera en la lista de políticas del par de zonas** por el que se llega a las dos direcciones, más dos objetos de dirección de un solo host y, con un puerto, una aplicación personalizada, todos nombrados a partir de ella. Un flujo en ambos sentidos son dos políticas, en los dos pares de zonas. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este cortafuegos*. Solo denegación: ningún camino del código construye una política permit ni reject. Nunca `any` como dirección. Nunca una política global (vea más abajo). Las sesiones que ya están abiertas continúan hasta que terminan o se borran: la política detiene las nuevas. |
| **Finalizar sesiones** (borrado de sesiones) | `clear security flow session source-prefix <ip>/32` y `destination-prefix <ip>/32`, después de contar las sesiones de la dirección (como máximo 2000). | No se puede deshacer. El dispositivo puede abrir sesiones nuevas enseguida. Si no se puede leer el recuento, o está por encima de 2000, DENIS no termina ninguna. |
| Desactivar puerto | No disponible: un SRX no tiene un puerto de acceso que DENIS pueda apagar. (Los switches EX son otro conector.) | |

Cada objeto que DENIS crea lleva `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` en su `description`. El texto que usted escribió como motivo nunca se envía al SRX. DENIS solo elimina objetos que llevan su propia etiqueta de propietario. Un objeto con un nombre al estilo de DENIS que no lleve la etiqueta nunca se toca, y la acción se rechaza.

## El commit forma parte de la acción

Junos mantiene una configuración **candidata** junto a la que está en ejecución, y un **commit** publica toda la candidata. DENIS trata esto como parte de la acción y registra cada paso:

1. **Bloquea** la candidata y la **compara** con la configuración en ejecución. Si otra persona tiene en ella cambios sin confirmar, DENIS rechaza y no cambia nada: un commit publicaría su trabajo sin terminar. No toca ni descarta esos cambios.
2. **Edita** la candidata y **comprueba** el resultado (`commit check`), de modo que un cambio que el SRX rechazaría se rechaza sin nada confirmado. Un fallo posterior a la edición deja la candidata como estaba (`discard-changes`, también desde una segunda sesión cuando la primera se perdió, y solo cuando la diferencia menciona nombres propios de DENIS).
3. Un cambio que **añade** algo (un miembro de un conjunto, una política) se confirma con **`commit confirmed 2`**: salvo que DENIS lo confirme, el SRX revierte el cambio por sí mismo a los dos minutos. Así, si DENIS se cae, pierde la sesión o encuentra que la configuración en ejecución no es como se planeó, una política mala no se queda.
4. DENIS vuelve a leer la configuración **en ejecución** (la política está ahí, la primera en su par, como se planeó) y solo entonces envía el **commit de confirmación**, registrado como el paso *confirm the commit*. La relectura de la acción cuenta el cambio como vigente solo cuando ese paso terminó. Una confirmación rechazada o perdida deja la acción como *no confirmado* (o *aplicada parcialmente* cuando tampoco se puede confirmar la limpieza), activa y visible, y el SRX revierte el cambio.
5. Un cambio que **retira** algo es un commit normal: quitar un bloqueo no puede dejar a nadie fuera. Con el bloqueo de la configuración puesto, DENIS vuelve a leer la configuración en ejecución; cuando no es aquella con la que se preparó la retirada, no se retira nada y la acción dice que se intente de nuevo (4.10.1).
6. El bloqueo de la candidata siempre se libera.

DENIS no usa la confirmación del commit como su propio deshacer: retira lo que creó por nombre y etiqueta de propietario.

## Cómo encuentra un bloqueo de flujo sus zonas

Una política de seguridad pertenece a un par de zonas. DENIS nunca escribe una política que no pueda atar a uno. Busca la **red conectada directamente** (la más específica) de cada dirección entre las direcciones de interfaz del SRX y toma la **zona** de esa interfaz. Si la dirección no está en una red conectada, pregunta a la tabla de rutas (`get-route-information`) por la interfaz por la que sale la ruta. Si no puede determinarlo, o la interfaz no está en ninguna zona, o ambas direcciones están detrás de la misma interfaz, rechaza y dice por qué. Un rechazo es una respuesta normal, no un error.

**Por qué nunca una política global.** Junos evalúa primero las políticas de un par de zonas y solo después las políticas **globales**. Una denegación en una política global no detendría el tráfico que permite una política del par de zonas, así que parecería un bloqueo y no detendría nada. En su lugar, DENIS rechaza un flujo cuyas zonas no puede determinar.

## Configuración

1. **Conjunto de bloqueo.** En `security address-book global` cree un **address-set** para los bloqueos de DENIS y una **política de denegación** (o de rechazo) que lo use, arriba en la lista de políticas. DENIS nunca crea ni edita esta política. Junos no conserva un address-set sin miembros, así que ponga en el conjunto una dirección de relleno (por ejemplo `192.0.2.255/32`, una dirección de documentación que nunca se enruta). DENIS rechaza un conjunto sin miembros y nunca saca el último miembro de un conjunto.
2. **Conjunto de cuarentena (opcional).** Cree un segundo address-set del mismo modo, también con un relleno, y **sus propias políticas** para él: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y deniegue el resto. DENIS nunca las crea. Escriba su nombre en *Nombre del address-set de cuarentena*. Déjelo vacío para desactivar la cuarentena.
3. **Cuenta.** Cree un usuario para DENIS con una clase de inicio de sesión que pueda usar NETCONF sobre SSH (`set system services netconf ssh`; DENIS usa el subsistema NETCONF en el puerto 830, o en el puerto SSH si NETCONF se sirve ahí). Dele solo lo que necesita: acceso de configuración a `security address-book`, `security policies` y `applications` (bloqueos de flujo), el permiso `commit`, `view` para interfaces, zonas y rutas, y las órdenes operativas `show security flow session` y `clear security flow session`. Una clave o una contraseña (*Contraseña SSH*; para una clave protegida, la frase de paso). El host donde se ejecuta DENIS necesita `ssh` y, para una contraseña o una clave protegida, `sshpass`.
4. **Clave de host.** Ponga la clave de host del SRX en un archivo `known_hosts` que el proceso de DENIS pueda leer e indique su ruta. DENIS nunca confía en una clave desconocida en el primer uso. Desactive la verificación solo para un dispositivo de laboratorio.
5. *Red → Equipos* → **Juniper SRX** → **Añadir…**: dirección, puerto, usuario, autenticación, secretos, nombre del address-set de bloqueo, *No bloquear nunca estas direcciones IPv4* (el propio DENIS, la puerta de enlace, el SRX) y, opcionalmente, el conjunto de cuarentena.
6. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba políticas en este SRX. Está desactivado de forma predeterminada, y DENIS no creará ninguna política mientras esté desactivado; una política que creó antes se sigue quitando cuando se libera su acción. Cambiarlo necesita su contraseña. Una política de denegación equivocada puede cortar tráfico; la confirmación del commit la revierte si DENIS no puede confirmarla.

## Qué está verificado

Solo contra el servidor SRX simulado de `src/nac_juniper/tests.rs` (una configuración candidata y una en ejecución como árboles XML, editadas por las mismas peticiones que envía DENIS; un commit confirmado que se revierte salvo que se confirme; el paso de órdenes CLI): la creación, la búsqueda por nombre, la colocación en primer lugar y la eliminación de la política, las direcciones y la aplicación, en ambos sentidos; el traslado a cuarentena y la restauración; los rechazos sobre miembros (conjunto ausente, conjunto vacío, último miembro, una dirección que ya está en el conjunto); la terminación de sesiones por prefijo; todo el modelo de commit (una candidata sucia, un bloqueo rechazado, una comprobación rechazada, un commit rechazado, una confirmación rechazada o perdida, una respuesta perdida en la edición o en el commit, un dispositivo que no responde a tiempo); los rechazos por falta de consentimiento expreso y de interruptor de laboratorio; los huérfanos encontrados por etiqueta de propietario y retirados solo cuando la llevan; y que las rutas antiguas siguen haciendo las mismas llamadas. **No verificado en ningún SRX real.**

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `<commit-configuration>` con `<confirmed/>` y `<confirm-timeout>` (minutos), `<check/>` y `<log>` funcionan por NETCONF, y el propio dispositivo revierte un `commit confirmed` sin confirmar.
* `<get-configuration compare="rollback" rollback="0" format="text"/>` responde una salida vacía cuando la candidata es igual a la configuración en ejecución. Cuando no se puede preguntar, DENIS rechaza.
* El libro de direcciones global es `<address-book><name>global</name>...` (un nivel). El código que había en DENIS antes de la 4.1 escribe el elemento dos veces, y nunca se ejecutó en un SRX real: las rutas antiguas siguen haciéndolo, DENIS lee cualquiera de las dos formas y las acciones nuevas escriben un solo nivel. **Si su SRX responde a las rutas antiguas con un error, este es el primer lugar que mirar.**
* Una dirección acepta `description` e `ip-prefix`; una `application` personalizada acepta `protocol` y `destination-port` (también un rango como `5000-5010`); existen las aplicaciones predefinidas `junos-tcp-any`, `junos-udp-any` y `junos-icmp-all`.
* `<policy insert="first">` coloca una política la primera en la lista del par de zonas, y se acepta `then { deny; log { session-init; } }`.
* Junos rechaza en el commit un conjunto sin miembros.
* `<get-route-information><destination>` responde la interfaz en `via`.
* `clear security flow session source-prefix <ip>/32` (y `destination-prefix`) termina solo las sesiones de esa dirección, `show security flow session ... summary` imprime `Total sessions: N`, y el paso `<command format="text">` ejecuta ambas. Las rutas antiguas usan otra orden (`destination-address`) que tampoco se confirmó nunca y se dejan como estaban.
* Las políticas surten efecto solo para las sesiones nuevas; las sesiones abiertas continúan salvo que se borren (salvo que `policy-rematch` esté activado).
* El tiempo de commit de un SRX puede ser largo: DENIS espera hasta 180 segundos por un commit y después deja la acción como *no confirmado*.

## Límites

* Solo IPv4 (el reenvío basado en flujos para IPv6 es un ajuste aparte en un SRX).
* Solo se edita el libro de direcciones **global**.
* El tráfico entre dos dispositivos de la misma subred no pasa por el cortafuegos, y ninguna política en él lo detiene.
* La colocación de la política es solo la primera posición del par de zonas. No se ofrece ningún otro punto de anclaje.
* La candidata es compartida: mientras DENIS mantiene el bloqueo nadie más puede hacer commit, y lo mantiene lo que dura el cambio (de segundos a uno o dos minutos en un commit lento). Una liberación también hace commit. El cuadro Responder, el plan y la liberación lo dicen (4.11.0).
* En un clúster de chasis, el commit va a todo el clúster; DENIS no mira los nodos.
* NAT: Junos compara las políticas después del NAT estático y de destino y antes del NAT de origen.

## Credenciales

La contraseña SSH (`nac.juniper.password`) y la frase de paso de la clave (`nac.juniper.key_passphrase`) se guardan solo en el almacén de secretos cifrado y se entregan al proceso hijo `ssh` en su entorno, nunca en sus argumentos, ni en el libro, el registro de auditoría o una notificación. La clave privada es una ruta de archivo que DENIS debe poder leer.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: el mismo address-set de bloqueo, los mismos objetos de dirección (`denis-block-<ip>`), el mismo commit normal, las mismas filas del libro. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). Los registros de las acciones nuevas se liberan desde la lista de acciones.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre del conjunto de direcciones de cuarentena (opcional)**: el address-set que usted creó para la cuarentena, en el libro de direcciones global. DENIS mete una dirección en él y la vuelve a sacar, y nada más: lo que puede alcanzar el conjunto lo deciden sus propias políticas de seguridad en el SRX. DENIS nunca crea una política de permiso. Déjelo vacío para desactivar la cuarentena.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una política de seguridad de denegación por cada bloqueo de flujo en este SRX, la primera en la lista de políticas del par de zonas, llamada denis-... y etiquetada DENIS managed, confirmarla con una reversión automática que cancela una vez que la configuración en ejecución muestra la política, y eliminarla de nuevo cuando la acción termina. Nunca crea una política de permiso. Una política de denegación equivocada puede cortar tráfico.

## 4.5.0: la candidata y el orden de las políticas

* **Un resto propio de DENIS en la candidata** (una parada entre la edición y el commit) se retira al comienzo del siguiente cambio
  cuando cada línea cambiada nombra objetos de esta instalación, y se dice en un paso; cualquier otra cosa en la candidata se sigue
  rechazando. La limpieza tras una sesión perdida pide el bloqueo varias veces antes de rendirse.
* Solo las políticas de denegación de esta instalación (nombre, marcador y acción) cuentan como «políticas de DENIS por delante de esta».

## 4.6.2: un address set renombrado y una descripción editada

Documentado a partir del código; no probado en un SRX.

* Una respuesta `get-config` sin el elemento de configuración es un error, nunca una configuración vacía.
* Un address set que no se encuentra con su nombre mientras el objeto de dirección de DENIS sigue ahí es «no determinable»: la liberación no retira
  nada y sigue abierta.
* La comprobación periódica distingue ahora un miembro cambiado de uno retirado: el nombre de DENIS en el conjunto con otra dirección o una
  descripción editada es una desviación, y solo se da por desaparecido cuando el nombre no está en el conjunto.
* Una liberación ya no se rechaza para siempre cuando se editó la descripción del objeto de dirección de DENIS: se saca el nombre del
  conjunto (el bloqueo), el objeto se deja en su sitio y se enumera como dejado atrás. Lo mismo desde la 4.10.1 cuando otro conjunto de direcciones o
  una política suya usa ese objeto: Junos se negaría a eliminarlo, y con él toda la liberación.
* Lo mismo para un bloqueo de flujo: una política de denegación con el nombre de la acción cuya descripción se editó sigue siendo de DENIS cuando está
  hecha solo de los objetos de dirección propios de la acción, y la liberación la retira; una dirección o aplicación cuya descripción
  se editó se deja en su sitio y se enumera como dejada atrás, y ya no frena la relectura. Una política con ese nombre hecha
  de otros objetos se sigue rechazando.
* Una respuesta que tiene la configuración pero omite su parte de seguridad (el libro de direcciones global) no dice nada sobre el
  conjunto: la liberación no retira nada y sigue abierta, y la comprobación muestra que no puede determinarlo. Una respuesta que tiene la parte de seguridad
  pero no el libro de direcciones global (su última dirección se eliminó en el SRX) no contiene nada de DENIS: la liberación no tiene nada que
  retirar y queda liberada (4.6.2; mejor estimación de lo que responde Junos entonces, por leer en un SRX de laboratorio).
* La liberación de una fila de la vía antigua (hecha antes de la vía de acciones) se confirma solo a partir de una respuesta que contenga el libro
  de direcciones, y un conjunto que no se encuentra mientras su objeto de dirección `denis-block-...` sigue ahí es «no determinable», nunca liberado.

## 4.10.1: una política de flujo cambiada

* **Una política de flujo movida por debajo de otra, desactivada o editada, o con uno de los dos sentidos borrado, es
  una desviación:** la acción sigue abierta con un aviso. Solo se cierra como desaparecida cuando ninguna de las dos
  políticas está ya en la configuración en ejecución. Una respuesta sin la parte security es «no determinable».
* **Una parte desactivada de la configuración no está en vigor.** Cuando la política, la dirección o el address-set de
  DENIS se desactivó en el SRX, la comprobación periódica muestra una desviación, y un bloqueo nuevo en un conjunto
  desactivado se rechaza. La liberación sigue quitando lo que haya. Que Junos marque una parte así en su respuesta
  está documentado, no verificado en un SRX real.
* **Un objeto renombrado se encuentra por la marca de DENIS.** Cuando la dirección o la política que creó DENIS se
  renombró, la comprobación muestra una desviación y la liberación la quita con el nombre que tiene ahora.
* **Una comprobación durante el tiempo de confirmación no confirma nada.** Cuando DENIS no sabe si llegó su commit de
  confirmación, el SRX todavía puede revertir el cambio; hasta que pase ese tiempo, la comprobación responde «no
  determinable».

<!-- source-sha256: c16a8c8c89ff6e0cba332541eef4647b10b5b5dc05d2a42891afdf89f788ce41 -->
