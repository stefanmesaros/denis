# Cambios de configuración (cuándo cambió la configuración de un switch)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/config-changes.md).*

**Experimental** (4.6.0, desactivada hasta que la active para un switch). Para un switch Cisco que DENIS ya lee por SNMP,
y en parte para cinco cortafuegos y controladores (abajo), DENIS puede decirle **que** la configuración cambió,
**cuándo** y, para un switch Cisco, **si la configuración en ejecución se guardó**. **No** le dice qué cambió ni quién lo
cambió, y no almacena ninguna configuración. La parte de Cisco solo se probó contra un switch simulado en 127.0.0.1:
**todavía no se ha ejecutado contra un switch real.** Las partes de cortafuegos y controladores se apoyan en mediciones en
el laboratorio del propietario (indicado en cada sección).

Con qué seguridad se afirma cada cosa en esta página:

* **documentado**: lo dice un texto de MIB o un documento del fabricante (se nombra);
* **verificado**: leído en el código fuente de DENIS, comprobado con las pruebas propias de DENIS en 127.0.0.1 o visto en
  equipos reales (entonces se nombran la fecha y el dispositivo);
* **mejor estimación**: ninguna de las dos cosas; todavía hay que comprobarlo en equipos reales.

## Qué hace y qué no hace

* **Nivel 1: que cambió, no qué.** La consola dice, en todas las vistas, que DENIS puede decir cuándo cambió la
  configuración, no qué cambió (verificado). Obtener configuraciones de un dispositivo y mostrar la diferencia entre
  dos (nivel 2) **no está construido**. Desde la 4.11.0 puede guardar un archivo que haya guardado usted mismo:
  [Archivos de configuración](config-files.md).
* **Ningún texto de configuración, ninguna orden, ningún nombre de usuario.** No se almacena nada de lo que envía el
  dispositivo salvo unas pocas marcas de tiempo. La tabla de historial de Cisco, que además nombra al usuario de un
  cambio, no se lee, porque un nombre de usuario es un dato personal (verificado: un evento solo contiene números de
  marcas de tiempo sin procesar y un indicador que dice si el propio DENIS cambió un puerto de ese switch en ese tiempo).
* **Solo lectura.** DENIS envía peticiones `GET` con la credencial de lectura del switch, como hace para el estado de los
  puertos. No se escribe nada en el switch (verificado).
* **Entre los switches, solo Cisco en la 4.6.0.** Las marcas de tiempo solo se piden a un switch que DENIS reconoce como
  Cisco. Otra marca muestra que no es compatible y no se afirma nada (verificado). Un FortiGate se vigila **solo en
  parte**, vea [FortiGate: una vigilancia parcial](#fortigate-una-vigilancia-parcial); un cortafuegos Palo Alto, por sus
  commits, vea [Palo Alto: commits y cambios que esperan uno](#palo-alto-commits-y-cambios-que-esperan-uno); un router
  MikroTik, por su propio historial, vea
  [MikroTik: el historial de cambios del router](#mikrotik-el-historial-de-cambios-del-router); un controlador UniFi,
  **en parte**, por lo que envía a sus dispositivos, vea
  [UniFi: la configuración enviada a un dispositivo](#unifi-la-configuración-enviada-a-un-dispositivo); un controlador
  Omada, por el registro de auditoría de su sitio, vea
  [Omada: el registro de auditoría del sitio](#omada-el-registro-de-auditoría-del-sitio).
* **Ni alerta, ni incidente, ni acción.** Un cambio es un aviso (la campana y sus canales), nunca una alerta de seguridad,
  y ninguna regla, respuesta ni Autopilot parte de él (verificado). Que un cambio fuera legítimo lo debe decir una
  persona.
* **Por switch, desactivada de forma predeterminada.** Un switch que ya estaba antes de la actualización queda «sin
  decidir» y no se le pregunta hasta que un administrador de toda la instalación la active (verificado).

## Cómo funciona

En cada lectura de un switch con la vigilancia activada (el calendario normal, o *Leer ahora*) se piden además, en una
sola petición, cuatro valores de CISCO-CONFIG-MAN-MIB y su propio tiempo de funcionamiento (documentado: la MIB los
nombra; que un modelo Catalyst concreto responda es una mejor estimación):

| Valor | Significado (documentado) |
|---|---|
| `ccmHistoryRunningLastChanged` (`1.3.6.1.4.1.9.9.43.1.1.1.0`) | el tiempo de funcionamiento del switch cuando cambió por última vez su configuración en ejecución |
| `ccmHistoryRunningLastSaved` (`...43.1.1.2.0`) | cuándo se copió por última vez la configuración en ejecución a cualquier sitio (no solo a la de arranque) |
| `ccmHistoryStartupLastChanged` (`...43.1.1.3.0`) | cuándo cambió por última vez la configuración de arranque |
| `sysUpTime` | el tiempo de funcionamiento en la lectura, para convertirlos en horas |

DENIS conserva una fila por switch (la recogida más reciente y los números sin procesar con los que se compara) y una fila
por evento. Compara **solo números sin procesar de un mismo arranque del switch**, nunca horas de reloj, así que un salto
del reloj del servidor de DENIS o del reloj de calendario del switch no puede ni fabricar un cambio ni ocultarlo
(verificado en las pruebas).

Los eventos:

| Evento | Significa | Con qué seguridad la hora |
|---|---|---|
| `changed` | la configuración en ejecución cambió desde la lectura anterior | la marca de tiempo del propio switch, o «visto entre dos lecturas» cuando no dio ninguna |
| `saved` | se escribió la configuración de arranque | igual |
| `restart_unsaved` | el switch se reinició con cambios sin guardar | visto entre dos lecturas |
| `log_reset` (4.10.1) | el registro de auditoría de un sitio Omada se vació o retrocedió, o un router MikroTik se reinició: un cambio hecho justo antes no se puede ver | visto entre dos lecturas |

**Guardada o no.** DENIS dice que la configuración en ejecución está *guardada* cuando la de arranque se escribió en el
momento del último cambio de la de ejecución o después. También la cuenta como guardada cuando la de ejecución cambió por
última vez dentro de los cinco minutos siguientes al arranque del switch (es la configuración de arranque cargándose; mejor
estimación, una constante del programa). `ccmHistoryRunningLastSaved` no se usa para esto, porque también se mueve cuando
la configuración se copia a un servidor de archivos (documentado en la MIB). Si no se leyó un valor necesario para ello,
la respuesta es *desconocido*, nunca «no guardada» (verificado).

### Lo que nunca se convierte en un cambio

* **Una lectura fallida.** Un switch que no respondió, o respondió solo en parte, da un resultado propio (`failed`,
  `partial`, `not_supported`, `ok`). Un valor que no se leyó nunca se compara con uno que sí, así que una lectura fallida
  nunca puede producir un «cambio» ni oculta la línea de partida (verificado; una prueba por regla).
* **La primera lectura** después de activar la vigilancia no produce ningún evento: no hay con qué comparar (verificado).
* **Un reinicio del switch.** El tiempo de funcionamiento vuelve atrás, así que los números antiguos no significan nada:
  DENIS empieza una nueva línea de partida y no lo llama cambio (verificado). Desde la 4.6.1, un tiempo de funcionamiento
  más corto que el transcurrido desde la lectura anterior también cuenta como reinicio (el switch arrancó después de esa
  lectura, aunque desde entonces lleve más tiempo encendido que en la línea de partida; mejor estimación a partir del
  código, todavía no visto en un switch real). La misma comprobación la usan las lecturas de puertos. Si había cambios sin
  guardar en el reinicio, el evento `restart_unsaved` lo dice, y un aviso abierto de «no guardada» se cierra sin un
  segundo mensaje (nunca dice «ahora guardada»: los cambios se perdieron). El desbordamiento a los 497 días del tiempo de
  funcionamiento no es un reinicio: nueva línea de partida, sin `restart_unsaved`, y los cambios que esperaban conservan
  su hora (verificado en las pruebas de DENIS).
* **Una lectura sin el tiempo de funcionamiento.** Sin él no se puede descartar un reinicio, así que no se compara nada y
  «guardada» es «desconocido» en esa lectura (verificado en las pruebas de DENIS).
* **Un dispositivo que no se puede leer** nunca muestra «cambiada» ni «no guardada» como un hecho actual. Muestra que
  ahora no se sabe y lo último que se supo, con su hora (verificado).

DENIS solo puede ver que algo cambió **entre dos lecturas**, así que varios cambios entre dos lecturas son un solo evento
(mejor estimación; la comparación es la marca de tiempo del switch, que debería moverse con cada cambio).

## Cómo configurarlo

1. Asegúrese de que el switch está en la lista ([Switches](switches.md)) y de que DENIS puede leerlo (basta la credencial
   de lectura; no hace falta credencial de escritura).
2. En *Red*, en la fila del switch de *Equipos*, hay una línea «Configuración» junto al switch (como en la consola); un
   administrador de toda la instalación activa la vigilancia para uno o varios switches (`PUT /api/switches/config-watch`).
   Desactivarla conserva el historial y cierra sin mensaje un aviso abierto de «no guardada» (ya nada lee el switch, así
   que nada lo cerraría); lo mismo cuando se quita o se pausa un switch, o se desactiva la vigilancia de un conector.
3. *Red → Cambios de configuración* (como en la consola) se abre con una línea de estado («Vigilando 2 de 3 switches y 1
   FortiGate (en parte)», lo que no se pudo leer, lo que no está guardado) y su pestaña **Cambios**: los dispositivos cuyos
   cambios no están guardados y después los últimos cambios, los más recientes primero, de todos los dispositivos
   vigilados o de uno que elija. Su pestaña **Configuración** (`#network/config-changes/setup`) lista todos los
   dispositivos en tres columnas: el dispositivo y lo que DENIS lee de él, la vigilancia (la casilla de un switch; un
   cortafuegos, router o controlador se activa en su propio formulario; una marca que no la ofrece dice «No compatible con
   esta marca») y el estado con la última lectura y la línea de guardado.
4. En la pestaña Configuración, elija tras cuántas horas de cambios sin guardar se abre el aviso de «no guardada»: de 1 a
   168, 1 de forma predeterminada (`unsaved_after_hours`, `PUT /api/config-watch/settings`).

Quién puede hacer qué: toda persona con sesión que puede leer el sitio de un switch lee la lista y los eventos, y un token
de API del área Network también. Solo un administrador de toda la instalación activa o desactiva la vigilancia o cambia el
ajuste (ningún token, ningún administrador de sitio); ambas cosas se auditan (`switches.config_watch`,
`config_watch.settings`).

## Avisos

Todos en la categoría *infrastructure*, para editores y administradores (verificado):

| Aviso | Cuándo | Canales |
|---|---|---|
| `config_changed` | la configuración cambió | campana y canales, agrupado (vea abajo) |
| `config_saved` | se escribió la configuración de arranque | solo campana |
| `config_unsaved` / `config_unsaved_cleared` | hay cambios sin guardar desde hace las horas elegidas / se guardaron | campana y canales |
| `config_restart_unsaved` | el switch se reinició con cambios sin guardar | campana y canales, gravedad alta |
| `config_log_reset` (4.10.1) | lo mismo para un registro de auditoría Omada o un router MikroTik; las repeticiones en una hora son una sola fila | campana y canales, advertencia |

Un aviso dice cuándo y lo segura que es la hora (la marca de tiempo del propio switch, o «visto entre dos lecturas»).
Cuando el propio DENIS cambió un puerto de ese switch en ese tiempo (según su propio registro de acciones), el aviso lo
dice, para que pueda distinguir su propia acción de la de otra persona. Una acción que DENIS registró como fallida sin que
se hiciera nada en el dispositivo no cuenta, y el periodo que se mira nunca es superior a las últimas 24 horas (verificado
en las pruebas de DENIS). Un aviso se genera al menos una vez, aunque DENIS se detenga entre la escritura y el aviso, y
una repetición se agrupa en la misma fila (verificado). Solo anuncia el nodo activo de un par de alta disponibilidad.

**Agrupación** (verificado en las pruebas de DENIS). Un cambio se agrupa en el aviso del cambio anterior mientras se
suceden con menos de una hora de diferencia, así que una sesión de trabajo es un solo aviso que va contando: cada cambio
adelanta la hora. Un aviso nunca cubre más de un día: uno nuevo empieza como muy tarde a medianoche UTC. La razón es que un
cambio agrupado no se vuelve a enviar a los canales: sin el límite, un dispositivo que cambiara en casi todas las
lecturas sería un solo aviso durante días y solo se enviaría su primer cambio. Un cambio mientras actuaba el propio DENIS
es un aviso aparte, así que un cambio de una persona hecho después de uno de DENIS nunca queda agrupado en él sin verse.
Los guardados (`config_saved`) se agrupan de la misma forma.

## Avisos y estados de Estado

Un switch vigilado está en uno de los cuatro estados
([Qué significan los cuatro estados](operations.md#qué-significan-los-cuatro-estados)): *Degradado* (motivo
`config_unsaved`) mientras esté en vigor «no guardada»; *desconocido* (motivo `config_not_read`) cuando la lectura falló y
la última lectura que respondió (del todo o en parte) es más antigua que tres intervalos; como «No supervisado» cuando la
vigilancia está desactivada. Estado muestra estos avisos, cada uno con un código estable:

| Código | Dice |
|---|---|
| `config_not_supported` (consejo) | La vigilancia de configuración está activada, pero este switch no ofrece marcas de tiempo de configuración. |
| `config_partial` | Solo se pudo leer parte de las marcas de tiempo; un valor que no se leyó nunca se compara. |
| `config_read_failing` | No se pudieron leer las marcas de tiempo en más de 3 lecturas; los cambios hechos entretanto se encuentran en la siguiente lectura. |

`/metrics` lleva `denis_config_events_total{kind}` y `denis_config_unsaved` (el número de dispositivos vigilados cuyo «no
guardada» está en vigor; no se cuenta un dispositivo quitado o que ya no se vigila) (verificado en el código).

## Retención

Los eventos se conservan `config_history_days` (de 30 a 1825, 400 de forma predeterminada; se fija en *Retención de datos*
en la consola o mediante `PUT /api/retention`, vea [Operación](operations.md#retención)), y como máximo 100 000 filas,
saliendo primero las más antiguas. Quitar un switch de la lista o un conector, o *Borrar todos los datos*, borra sus
filas. El registro no contiene ningún secreto ni ninguna configuración.

## FortiGate: una vigilancia parcial

**Experimental**, desactivada hasta que marque *Avisarme cuando cambien partes vigiladas de su configuración
(Experimental)* en el formulario propio del conector FortiGate (Red → Equipos, el FortiGate, y luego Editar). DENIS dice
entonces «un cambio en una de las partes vigiladas de la configuración», **nunca** «la configuración cambió»: lee una
lista fija de partes, y un cambio en cualquier otro sitio no se ve.

**Qué se midió** (verificado en equipos reales: el FortiGate 40F del propietario, 2026-11-18, con una sonda de solo lectura
que el propietario ejecutó en el laboratorio; la versión de FortiOS no se anotó en la medición, la misma unidad ejecutaba
7.2.3 en pruebas anteriores, mejor estimación que la sigue ejecutando):

* Cada respuesta de tabla `cmdb` de la API REST lleva su propio token `revision` (32 caracteres hexadecimales), y el token
  se mueve exactamente con un cambio de esa tabla: un comentario de política cambió el token de `firewall/policy` y no el
  de `system/global`; un nombre de host cambió `system/global` y no `firewall/policy`. Dos lecturas sin cambios dieron los
  mismos tokens.
* Una lectura con un filtro `format=` (`?format=policyid|name`) sigue llevando el token, así que DENIS pide solo los campos
  clave.
* Ninguna lectura única cubre toda la configuración: `monitor/system/ha-checksums` no responde nada en una unidad
  independiente, y `monitor/system/config-revision` lista revisiones guardadas y no se movió tras un cambio de política o
  de nombre de host.
* Tras varias llamadas rechazadas (HTTP 403, la dirección de origen no era un host de confianza), el FortiGate responde
  HTTP 429.

**Cómo lo lee DENIS.** Cada 15 minutos, solo en el nodo que puede actuar, DENIS envía un `GET` por cada tabla vigilada con
la dirección, el token de API y el ajuste TLS del propio conector, con 2 segundos entre dos lecturas (verificado en las
pruebas de DENIS contra un FortiGate simulado en 127.0.0.1). No se escribe nada en el FortiGate. Compara cada token con el
de la última lectura y almacena solo los nombres de las tablas y un hash corto de cada token, nunca un token, un nombre de
objeto ni ninguna configuración (verificado en las mismas pruebas).

Las partes vigiladas (16 tablas; las dos primeras verificadas, para las demás es una mejor estimación que se comportan
igual):

| Parte | Tablas |
|---|---|
| políticas de cortafuegos | `firewall/policy` (verificado) |
| ajustes del sistema | `system/global` (verificado) |
| direcciones, grupos de direcciones e IP virtuales | `firewall/address`, `firewall/addrgrp`, `firewall/vip` |
| servicios y grupos de servicios | `firewall.service/custom`, `firewall.service/group` |
| interfaces y zonas | `system/interface`, `system/zone` |
| rutas estáticas | `router/static` |
| túneles VPN IPsec | `vpn.ipsec/phase1-interface`, `vpn.ipsec/phase2-interface` |
| servidores DHCP | `system.dhcp/server` |
| usuarios locales y grupos de usuarios | `user/local`, `user/group` |
| administradores | `system/admin` |

**Qué significa y sus límites:**

* **«No guardada» no se aplica.** FortiOS guarda un cambio en cuanto se hace en su modo predeterminado (`cfg-save
  automatic`: documentado), así que la consola muestra que se guarda al hacerse y no hay aviso de «no guardada».
* **Cuándo:** «entre» dos lecturas (visto por DENIS), nunca una hora del FortiGate.
* **No cubierto:** todo lo que quede fuera de las 16 tablas (por ejemplo, los perfiles de seguridad, SD-WAN, el registro,
  los certificados, otros VDOM). Un cambio ahí no se ve.
* **VDOM:** el VDOM que nombra el conector; si no, el VDOM predeterminado del FortiGate (root). Los demás VDOM no se leen
  (mejor estimación que las tablas globales responden igual en todos los VDOM).
* **Una tabla que este modelo no tiene** (HTTP 404 o 424) es «no ofrecida» y nunca es un cambio.
* **Una lectura rechazada o fallida nunca se convierte en un cambio.** HTTP 401 o 403 detiene la lectura de inmediato, sin
  reintentar. HTTP 429 se reintenta una vez tras 2 segundos y después la lectura espera al siguiente ciclo. Lo que no se
  leyó conserva su último valor y se compara la próxima vez que se lea, así que un cambio hecho entretanto se encuentra
  entonces. Una lectura que no leyó nada es «no se pudo leer»; una que leyó solo algunas partes es «leída en parte»
  (verificado en las pruebas de DENIS).
* **El token de API** necesita acceso de lectura a todas las tablas listadas; una tabla que no puede leer detiene esa
  lectura (HTTP 403), así que las partes posteriores se leen solo en parte. La tabla de administradores se lee la última
  por esa razón.
* **La primera lectura** solo anota los tokens; un cambio se encuentra a partir de la segunda.
* **Cambios propios de DENIS.** Cada bloqueo y liberación que DENIS hace a través de este FortiGate escribe en tablas
  vigiladas (direcciones, grupos de direcciones, políticas, servicios). Cuando DENIS aplicó o liberó una acción por este
  conector entre las dos lecturas, el evento y el aviso dicen que el propio DENIS hizo un cambio por este conector en ese
  tiempo; el evento se muestra igualmente, porque una persona puede haber cambiado algo en esos mismos minutos (verificado
  en las pruebas de DENIS). Una lectura leída solo en parte conserva la hora de la última completa como inicio del
  «entre», así que ese inicio puede quedar muy atrás; que DENIS actuara se sigue mirando solo en las últimas 24 horas.
* **La hora de cada lectura** es la hora en que empezó (una lectura de 16 tablas dura alrededor de un minuto), así que un
  cambio hecho mientras se ejecutaba lo encuentra la siguiente con el «entre» correcto (verificado en las pruebas de
  DENIS). Lo mismo vale para todos los conectores siguientes.

## Palo Alto: commits y cambios que esperan uno

**Experimental**, desactivada hasta que marque *Avisarme cuando haya un commit o haya cambios esperando uno
(Experimental)* en el formulario propio del conector Palo Alto (Red → Equipos, el cortafuegos, y luego Editar). DENIS dice
entonces **que hubo un commit** y **si hay cambios esperando un commit**. No dice qué cambió ni quién hizo el commit.

**Qué se midió** (verificado en equipos reales: el PA-220 del propietario con PAN-OS 10.1.14-h9, un solo vsys,
independiente, 2026-11-18, con una sonda de solo lectura y una clave de API de un rol con acceso a la API XML para
peticiones operativas y lectura de configuración):

* La respuesta de `show system last-commit-info` (`type=op`, unos 6 kB) era la misma en cada lectura sin commit, cambió
  tras un commit y **no** cambió con un cambio sin commit.
* La respuesta de `show config list change-summary` era corta y fija (55 bytes) sin cambios en espera, distinta (95 bytes)
  mientras existía un cambio sin commit, y volvió a la primera tras el commit.
* `show system info` cambia en cada lectura (contiene el tiempo de funcionamiento): no se usa.

**Cómo lo lee DENIS.** Cada 15 minutos, solo en el nodo que puede actuar, DENIS envía las dos órdenes como `GET
/api/?type=op&cmd=…` con la dirección, la clave de API (en la cabecera `X-PAN-KEY`, nunca en la dirección) y el ajuste TLS
del conector, separadas 2 segundos (verificado en las pruebas de DENIS contra un cortafuegos simulado en 127.0.0.1). No se
escribe nada en el cortafuegos ni se hace ningún commit.

* **Un commit** es un cambio de la primera respuesta desde la última lectura: evento `changed`, «visto entre dos
  lecturas». DENIS conserva solo una huella corta (16 caracteres hexadecimales de un SHA-256) de esa respuesta, nunca su
  texto. La respuesta nombra al administrador que hizo el commit y la hora (mejor estimación: sus campos no se leyeron),
  así que DENIS solo sabe que hubo un commit entre esas dos lecturas.
* **Sin commit** («guardado» en la terminología del switch): hay cambios en espera cuando el `<result>` de la segunda
  respuesta no está vacío. Que la respuesta vacía sea un elemento `<result>` vacío es una mejor estimación a partir de su
  tamaño medido; la prueba ignora espacios en blanco, el orden de atributos y `<result/>`. Una respuesta que no se pudo
  leer es «no se sabe si hay cambios esperando un commit», nunca «con commit» ni «sin commit» (verificado en las pruebas
  de DENIS). Cuando los cambios han esperado las horas que eligió (`unsaved_after_hours`, 1 de forma predeterminada), se
  abre el aviso de que tiene cambios sin commit; se cierra cuando ya no espera nada (un commit, o los cambios se
  revirtieron).
* **Commits propios de DENIS.** Un bloqueo por el grupo de direcciones estático hace commit. Cuando DENIS aplicó o liberó
  una acción por este conector entre las dos lecturas (según su propio registro de acciones), el evento y el aviso dicen
  que el propio DENIS hizo un cambio por este conector en ese tiempo. El evento se muestra igualmente: una persona puede
  haber hecho un commit en esos mismos minutos (verificado en las pruebas de DENIS). Un bloqueo por el grupo dinámico no
  hace commit.
* **Varios commits entre dos lecturas** son un solo evento.
* **Una lectura rechazada o fallida nunca se convierte en un cambio.** HTTP 401 o 403, o la respuesta propia de PAN-OS
  «Invalid Credential», detiene la lectura de inmediato, sin reintentar; HTTP 429 se reintenta una vez tras 2 segundos y
  después la lectura espera al siguiente ciclo. Lo que no se leyó conserva su último valor (verificado en las pruebas de
  DENIS).
* **La primera lectura** solo anota la huella; un commit se encuentra a partir de la segunda.

**Abierto (mejor estimación, sin medir):** si la respuesta nombra al administrador (no se ha mirado a propósito); si el
commit que PAN-OS hace por sí mismo tras un reinicio mueve la primera respuesta (si lo hace, un reinicio se muestra como un
`changed`); si un commit parcial o uno enviado por Panorama se ven igual (mejor estimación: sí); un par de alta
disponibilidad (cada cortafuegos es su propio conector e informa de sus commits); multi-vsys (las órdenes son de todo el
dispositivo, mejor estimación); otras versiones y modelos de PAN-OS.

## MikroTik: el historial de cambios del router

**Experimental**, desactivada hasta que marque *Avisarme cuando cambie su configuración (Experimental)* en el formulario
propio del conector MikroTik (Red → Equipos, el router, y luego Editar). DENIS dice entonces **que la configuración cambió,
al menos una vez, entre dos lecturas**. No dice qué cambió ni quién lo cambió. **Solo RouterOS 7**: RouterOS 6 no tiene API
REST (solo la API binaria) y no está admitido.

**Qué se midió** (verificado en equipos reales: el hEX E50UG del propietario con RouterOS 7.21.4, 2026-11-18, con una sonda
de solo lectura):

* `GET /rest/system/history` (también con `?.proplist=time`) respondió igual en cada lectura sin cambios; cada cambio de
  configuración hecho en un terminal (añadir una entrada de lista de direcciones, quitarla) añadió una entrada (ids `*6`,
  `*7`, la más nueva primero) y cambió la respuesta.
* `GET /rest/system/resource?.proplist=uptime` cambia con el tiempo (solo se lee para el tiempo en funcionamiento).
* El registro del router también creció con cada cambio, pero es ruidoso y está en memoria: no se usa.

**Cómo lo lee DENIS.** Cada 15 minutos, solo en el nodo que puede actuar, DENIS envía `GET
/rest/system/history?.proplist=.id,time` y, 2 segundos después, `GET /rest/system/resource?.proplist=uptime`, con la
dirección, el usuario, la contraseña, el certificado fijado y el ajuste TLS del conector (verificado en las pruebas de
DENIS contra un router simulado en 127.0.0.1). Pedir solo `.id` y `time` significa que las órdenes y nombres de usuario del
historial nunca se envían a DENIS (`.proplist` es sintaxis REST documentada; que esta versión responda `.id,time` igual que
`time` solo es una mejor estimación). No se escribe nada en el router.

* **Un cambio** es una entrada más nueva o una huella distinta de los ids de todas las entradas: evento `changed`, «visto
  entre dos lecturas». DENIS conserva el id más nuevo y una huella de 16 caracteres, nunca el texto de una entrada. Las
  horas de las entradas no están en la huella: no se ha medido si RouterOS escribe la hora de una entrada antigua relativa
  a hoy (de modo que su texto cambie a medianoche), y los ids por sí solos se mueven con cada entrada nueva. Una huella
  escrita por una compilación de prueba anterior se sustituye en la primera lectura sin evento (verificado en las pruebas
  de DENIS).
* **El historial conserva como máximo 100 entradas** (documentado, «Configuration Management» de MikroTik). Cuando está
  lleno, una entrada nueva expulsa a la más antigua y el número de entradas se queda en 100. Por eso DENIS **nunca compara
  el número de entradas**; compara el id más nuevo y la huella, que se mueven ambos (verificado en las pruebas de DENIS).
  Varios cambios entre dos lecturas son un solo evento («al menos una vez»).
* **«No guardada» no se aplica.** RouterOS aplica y conserva un cambio de inmediato (documentado), así que la consola
  muestra que se guarda al hacerse y no hay aviso de «no guardada».
* **Un reinicio.** Cuando el tiempo en funcionamiento vuelve atrás, o el arranque que indica queda más de 2 minutos después
  del conocido, DENIS toma una nueva línea de partida y no lo llama cambio, diga lo que diga el historial (verificado en las
  pruebas de DENIS). La segunda comprobación usa el reloj del servidor de DENIS: un salto de ese reloj hacia delante puede
  parecer un reinicio, lo que solo crea una nueva línea de partida (se puede perder un cambio, no se inventa ninguno). El
  historial solo se compara en una lectura que también leyó el tiempo en funcionamiento.
  Desde la 4.10.1 es el evento `log_reset` con un aviso propio: un cambio hecho entre la última lectura y el
  reinicio no se puede ver.
* **Cambios propios de DENIS.** Cuando DENIS aplicó o liberó una acción por este conector entre las dos lecturas, el evento
  y el aviso lo dicen; el evento se muestra igualmente.
* **Una lectura rechazada o fallida nunca se convierte en un cambio.** HTTP 401 o 403 detiene la lectura de inmediato, sin
  reintentar; HTTP 429 se reintenta una vez tras 2 segundos y después la lectura espera al siguiente ciclo. Lo que no se
  leyó conserva su último valor (verificado en las pruebas de DENIS).
* **La primera lectura** solo anota el historial; un cambio se encuentra a partir de la segunda.

**Abierto (mejor estimación, sin medir):** si un cambio hecho por la API REST (como los bloqueos propios de DENIS) aparece en
el historial; si un reinicio borra el historial (se trata igual en los dos casos: un reinicio es una nueva línea de
partida); si los cambios en modo seguro que se deshacen dejan una entrada; otras versiones y modelos de RouterOS 7; si el
grupo del usuario necesita más que las políticas `read`, `api` y `rest-api` para leer el historial (el usuario del
conector tiene más, así que puede).

## UniFi: la configuración enviada a un dispositivo

**Experimental**, desactivada hasta que marque *Avisarme cuando cambie la configuración enviada a un dispositivo
(Experimental)* en el formulario del conector UniFi (Red → Equipos, el conector UniFi, y luego Editar). DENIS dice
entonces **que cambió la configuración que el controlador envió a un dispositivo del sitio**, y para cuántos dispositivos.
No dice qué dispositivo, qué cambió ni quién lo cambió. Es una vigilancia **parcial**: ve lo que el controlador envía a
sus dispositivos, no todos los ajustes del controlador.

**Qué se midió** (verificado en equipos reales: el UniFi Cloud Gateway Ultra del propietario con un punto de acceso nanoHD,
2026-11-18, con una sonda de solo lectura y una cuenta local de solo lectura (Network: View Only); la versión de la
aplicación Network no se anotó):

* Cada fila de `GET /proxy/network/api/s/default/stat/device` lleva `cfgversion` (16 caracteres hexadecimales). Fue igual en
  cada lectura sin cambios (el resto de la respuesta cambia en cada lectura: contadores).
* Renombrar el punto de acceso movió `cfgversion` de **los dos** dispositivos. Cambiar el tiempo de concesión DHCP de la red
  predeterminada lo movió solo para **un** dispositivo (la puerta de enlace, mejor estimación por el comportamiento).
* Una actualización del controlador lo movió otra vez (para un dispositivo durante la actualización y para los dos
  después): una actualización se ve como una configuración enviada. **Un cambio puede por tanto venir también de una
  actualización del controlador o de un dispositivo.**
* Añadir y renombrar un cliente no movió nada: los nombres de clientes no son configuración de dispositivo.
* Devolver el tiempo de concesión a su valor **no** trajo de vuelta el valor anterior. El valor dice «se volvió a enviar una
  configuración», no es una huella de los ajustes: DENIS nunca dice «devuelta a como estaba».

**Cómo lo lee DENIS.** Cada 15 minutos, solo en el nodo que puede actuar, DENIS envía `GET
{prefix}/api/s/<site>/stat/device` con la cuenta local del conector (el mismo inicio de sesión y sesión que las acciones del
conector, así que no hay un inicio de sesión adicional mientras la sesión siga viva), la dirección, el sitio y el ajuste
TLS, con 2 segundos entre dos conectores (verificado en las pruebas de DENIS contra una consola simulada en 127.0.0.1). De
cada fila solo toma `_id` y `cfgversion`; el resto de la fila (nombres, direcciones MAC e IP, puertos, contadores) se omite
y nunca se conserva. DENIS guarda por dispositivo una huella corta de su id y otra de ese id con su versión, más el número
de dispositivos (verificado en las pruebas de DENIS). Nunca lee los ajustes del sitio (`rest/setting`) ni las redes Wi-Fi
(`rest/wlanconf`): contienen secretos como las claves Wi-Fi. No se escribe nada en el controlador.

* **Un cambio** es un dispositivo presente en las dos lecturas cuya versión se movió: evento `changed`, «visto entre dos
  lecturas», con el número de dispositivos que cambiaron y el de los vigilados. Varios cambios entre dos lecturas son un
  solo evento.
* **Un dispositivo que aparece o desaparece** (adoptado, quitado, o su fila ya no está) es un cambio de lo que hay en el
  sitio, no de una configuración: DENIS lo incorpora a su registro o lo suelta **sin** evento (verificado en las pruebas de
  DENIS). El cambio de otro dispositivo en la misma lectura se sigue notificando, contando solo ese dispositivo. El mapa de
  Red muestra los dispositivos en sí.
* **Un dispositivo cuya fila no tiene versión** conserva su último valor y no se compara (la lectura se muestra como «leída
  en parte»); una lista en la que ningún dispositivo la da, o un conector que solo inicia sesión con la clave de API,
  muestra «no ofrecida»: no se ha medido si la Integration API da la versión.
* **«No guardada» no se aplica.** El controlador aplica un cambio de inmediato. Las filas llevan además
  `known_cfgversion` y `last_config_applied_*`; lo que significan es una mejor estimación, así que DENIS no los lee y no dice
  nada sobre «guardada».
* **Cambios propios de DENIS.** Una acción de puerto de DENIS (perfil de puerto, puerto desactivado) cambia la configuración
  de un switch. Cuando DENIS aplicó o liberó una acción por este conector entre las dos lecturas, el evento y el aviso dicen
  que el propio DENIS hizo un cambio por este conector en ese tiempo; el evento se muestra igualmente.
* **Una lectura rechazada o fallida nunca se convierte en un cambio.** HTTP 401 (una sesión olvidada: un nuevo inicio de
  sesión, el propio de la sesión) o 403 detiene la lectura; HTTP 429 se reintenta una vez tras 2 segundos y después la
  lectura espera al siguiente ciclo. Lo que no se leyó conserva su último valor (verificado en las pruebas de DENIS).
* **La primera lectura** solo anota las versiones; un cambio se encuentra a partir de la segunda.

**Abierto (mejor estimación, sin medir):** un cambio de Wi-Fi, cortafuegos o perfil de puerto (mejor estimación: el
controlador los envía y la versión se mueve); un controlador clásico (no UniFi OS); si la Integration API con una clave de
API da la versión; otras versiones de la aplicación Network; sitios grandes (se leen como máximo 2000 dispositivos; una
lista más larga no se lee).

## Omada: el registro de auditoría del sitio

**Experimental**, desactivada hasta que marque *Avisarme cuando se registre un cambio en el registro de auditoría de este
sitio (Experimental)* en el formulario del conector Omada (Red → Equipos, el conector Omada, y luego Editar). DENIS dice
entonces **que se anotó un cambio en el registro de auditoría del controlador para este sitio** entre dos lecturas. No dice
qué cambió ni quién lo cambió.

**Qué se midió** (verificado en equipos reales: el controlador de software Omada del propietario con un router ER605 y un
punto de acceso EAP110, 2026-11-18, con una sonda de solo lectura y una aplicación Open API con el rol Viewer; la versión
del controlador no se anotó esta vez):

* `GET /openapi/v1/{omadacId}/sites/{siteId}/audit-logs?page=1&pageSize=1` respondió con una fila cuyos campos incluyen
  `time` (milisegundos desde 1970). La fila contiene además lo que cambió, los valores antiguos y nuevos, quién lo hizo y
  desde dónde.
* El registro estaba vacío antes de cualquier cambio. Apareció una fila nueva tras renombrar el punto de acceso, bloquear un
  cliente, desbloquearlo y devolver el nombre al punto de acceso.
* Un inicio y un cierre de sesión web simples **no** movieron el registro del sitio. El registro de auditoría **global**
  (`/openapi/v1/{omadacId}/audit-logs`) sí se movió con los inicios de sesión web, así que no es señal de un cambio de
  configuración y DENIS nunca lo lee.
* La lista de dispositivos del sitio no tiene versión de configuración: no se usa.

**Cómo lo lee DENIS.** Cada 15 minutos, solo en el nodo que puede actuar, DENIS pide la lista de sitios (para encontrar el
id del sitio, como hace el conector) y, 2 segundos después, la fila más nueva del registro de auditoría del sitio, con la
aplicación Open API del conector (`Authorization: AccessToken=…`; el token se comparte en memoria con las acciones del
conector), la dirección, el Omada ID, el sitio, el certificado fijado y el ajuste TLS (verificado en las pruebas de DENIS
contra un controlador simulado en 127.0.0.1). De la respuesta solo toma el `time` de la fila y descarta el resto sin
leerlo: lo que dice la fila, sus valores antiguos y nuevos y el nombre de la persona nunca se almacenan, registran ni
muestran (verificado en las pruebas de DENIS, que colocan un valor en cada uno de los demás campos y lo buscan en todo lo
que DENIS almacena y responde). No se escribe nada en el controlador.

* **Un cambio** es una fila más nueva que la conocida, o una primera fila en un registro que estaba vacío: evento `changed`,
  «visto entre dos lecturas». Varias filas entre dos lecturas son un solo evento.
* **Un registro vacío** es el punto de partida «todavía sin entradas», no un error.
* **Un registro depurado o borrado.** Cuando la hora más nueva vuelve atrás, o el registro queda vacío, DENIS toma un nuevo
  punto de partida y **no** lo llama cambio (se puede perder un cambio, no se inventa ninguno; verificado en las pruebas de
  DENIS). **No se ha medido cuánto tiempo conserva el controlador su registro de auditoría.**
  Desde la 4.10.1 es el evento `log_reset` con un aviso propio: faltan entradas más recientes, así que un cambio
  registrado antes no se puede reconocer.
* **Los bloqueos y desbloqueos propios de DENIS** se escriben en el mismo registro (verificado). Cuando DENIS aplicó o
  liberó una acción por este conector entre las dos lecturas, el evento y el aviso dicen que el propio DENIS hizo un cambio
  por este conector en ese tiempo; el evento se muestra igualmente, porque una persona puede haber cambiado algo en esos
  mismos minutos.
* **«No guardada» no se aplica.** El controlador aplica un cambio de inmediato (mejor estimación), así que no hay «no
  guardada».
* **Una lectura rechazada o fallida nunca se convierte en un cambio.** Un token rechazado se renueva una vez y la lectura se
  reintenta una vez; HTTP 403 detiene la lectura de inmediato; HTTP 429 se reintenta una vez tras 2 segundos y después la
  lectura espera al siguiente ciclo. Lo que no se leyó conserva su último valor (verificado en las pruebas de DENIS).
* **La primera lectura** solo anota la hora más nueva; un cambio se encuentra a partir de la segunda.

**Abierto (mejor estimación, sin medir):** la retención del registro de auditoría; si se puede desactivar el registro de
auditoría en un controlador (entonces nunca se ve nada); si se registra todo tipo de cambio; si el rol Viewer puede leer el
registro en todas las versiones del controlador (aquí pudo); un controlador en la nube (mejor estimación: la misma forma,
otra dirección); otras versiones del controlador.

## Qué está verificado y qué no

Verificado (las pruebas propias de DENIS, contra un switch simulado en 127.0.0.1): cada caso de la comparación (una primera
lectura, una lectura fallida o parcial, un reinicio, una marca de tiempo que va hacia atrás, un cambio entre dos lecturas,
saltos de reloj), que no se almacena nada salvo números de marcas de tiempo, los avisos y su agrupación, y los roles.

**No verificado:** ningún switch real. Qué modelos Catalyst u otros Cisco y qué versiones de IOS o IOS XE responden los tres
objetos, y con qué números; si `ccmHistoryRunningLastChanged` se mueve con todo tipo de cambio (incluido uno hecho por un
controlador o un script); cómo lo informa una pila de switches; y si la regla de los cinco minutos para la configuración de
arranque encaja en los modelos reales (mejor estimación). No se ha ejecutado nada contra un switch real.

No construido: almacenar configuraciones, mostrar qué cambió, nombrar quién lo cambió, otras marcas (un FortiGate se vigila
solo en parte, un cortafuegos Palo Alto por sus commits, un router MikroTik con RouterOS 7 por su historial, un controlador
UniFi en parte por lo que envía a sus dispositivos, un controlador Omada por el registro de auditoría de su sitio, vea
arriba; RouterOS 6 no está admitido) y una regla de detección de «cambio de configuración inesperado».

<!-- source-sha256: 6d1c531f8180e5613c1bd8f2eaac90c1af30a6bd31cf333855238c78f1033346 -->
