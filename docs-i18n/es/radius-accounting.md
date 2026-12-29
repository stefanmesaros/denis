# Contabilidad RADIUS (inicios de sesión en la red)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/radius-accounting.md).*

**Experimental** (4.6.0, desactivada de forma predeterminada). DENIS puede recibir los registros de contabilidad RADIUS
(RFC 2866) que sus switches, controladores inalámbricos o servidor RADIUS ya generan, y mostrar quién tiene la sesión
iniciada en qué dispositivo, a través de qué equipo de acceso y puerto, y desde cuándo. Solo se ha probado contra
registros escritos por las pruebas propias de DENIS en 127.0.0.1, y una vez en equipo real (vea *Resultado de
laboratorio 2026-11-18* más abajo). **Solo está verificada esa única ejecución en un Cisco Catalyst 2960-X; todo lo demás
aún no se ha ejecutado contra equipo real.**

Lo segura que es cada afirmación de esta página:

* **documentado**: lo dice un RFC o un documento de un fabricante (se nombra);
* **verificado**: leído en el código fuente de DENIS, comprobado por las pruebas propias de DENIS en 127.0.0.1 o visto en
  equipo real (entonces se nombran la fecha, el dispositivo y la versión);
* **mejor estimación**: ninguna de las dos; aún hay que comprobarlo en el banco de pruebas.

## Qué hace y qué no hace

* **DENIS no es un servidor RADIUS.** Abre un puerto UDP que solo recibe paquetes Accounting-Request. Nunca responde a
  una solicitud de inicio de sesión (Access-Request): nadie puede autenticarse contra DENIS, y un dispositivo cuyo inicio
  de sesión dependiera de DENIS nunca entraría. Un Access-Request que llegue de todos modos se cuenta, y Estado dice que
  a algún equipo se le indicó usar DENIS como servidor de inicio de sesión (verificado).
* **Un servidor de contabilidad más.** Usted añade DENIS a sus equipos *además* del servidor de contabilidad que ya
  tiene. Su servidor RADIUS sigue decidiendo quién puede iniciar sesión. DENIS queda fuera del camino de inicio de sesión
  (mejor estimación de que los inicios de sesión de un switch no se ven afectados cuando DENIS está caído; por
  comprobar en el banco).
* **Solo responde después de guardar** (documentado: RFC 2866, sección 2). Si la base de datos no puede admitir un
  registro, DENIS no responde y el equipo lo vuelve a enviar (verificado).
* **El receptor es de solo lectura.** Muestra sesiones y no cambia nada. Desde 4.10.0 una persona puede finalizar un
  inicio de sesión actual desde la ventana del dispositivo (**Finalizar este inicio de sesión en la red…**, Experimental,
  nunca ejecutado contra equipo real). Es una acción del [conector RADIUS CoA](nac/radius_coa.md#finalizar-este-inicio-de-sesión-en-la-red-una-sesión-registrada),
  aparte, con sus propios ajustes y ambos interruptores de laboratorio, desactivado de forma predeterminada. Los
  registros que se reciben aquí deciden si se puede nombrar la sesión y prueban que terminó.
* **Ningún bloqueo, ningún cambio de VLAN, ninguna automatización.** Ninguna regla ni Autopilot usa los inicios de sesión
  para actuar.
* **Solo la instalación principal.** Los inquilinos alojados no tienen receptor en 4.6.0; su consola lo dice (verificado).
* **Ningún receptor en un agente remoto.** El equipo debe llegar al puerto UDP del maestro, por una ruta o una VPN
  (verificado).
* **Sin RadSec** (RADIUS sobre TLS) ni RADIUS sobre TCP (verificado).
* **También se ejecuta con `--passive-only`.** `--passive-only` impide que DENIS envíe sondeos a la red; el receptor no
  envía nada por sí solo, solo escucha y responde a los registros que se le enviaron, así que un receptor configurado
  sigue en marcha (verificado, por el código). Para un ensayo sobre una copia de una base de datos, apague primero el
  receptor en esa copia, o arránquelo en una dirección de loopback a la que el equipo no pueda llegar.

## Dos formas de enviar registros a DENIS

| | El equipo de acceso envía a DENIS él mismo (tipo de fuente *Equipo de acceso*) | El servidor RADIUS reenvía (tipo de fuente *Servidor RADIUS*) |
|---|---|---|
| Cómo | Cada switch o controlador recibe DENIS como un servidor de contabilidad más. | Su servidor RADIUS copia cada registro de contabilidad a DENIS. |
| Qué ve DENIS | La dirección propia del equipo de acceso, un secreto por dispositivo. | Una dirección (el servidor RADIUS) y un secreto; el equipo de acceso solo se conoce por NAS-IP-Address o NAS-Identifier dentro del registro. |
| Cuando DENIS está caído | El dispositivo repite un registro varias veces y luego desiste: esos registros se pierden, las sesiones quedan desactualizadas y vuelven con el siguiente registro interino (documentado: retransmisión de RFC 2866; con qué frecuencia reintenta un Catalyst: mejor estimación). | No se pierde nada cuando el servidor RADIUS conserva sus copias y reintenta (documentado para `copy-acct-to-home-server` de FreeRADIUS, v3.2.x). |
| Funciona con | Cualquier equipo que envíe contabilidad RFC 2866. | FreeRADIUS (documentado); Microsoft NPS y Cisco ISE tienen su propio reenvío, no examinado. |

Para un servidor RADIUS que reenvía, puede enumerar los equipos de acceso por los que puede hablar (*equipos de acceso por
los que puede hablar*); un registro que nombra otro equipo de acceso se responde pero no se guarda (verificado). Vacío
significa cualquier equipo de acceso que el servidor reenvíe.

## Configuración en DENIS

*Red → Inicios de sesión → Configuración* (un administrador de toda la instalación; un administrador de sitio, un editor,
un observador y un token de API no pueden abrirlo, verificado):

1. **Fuentes.** Añada una fuente por cada dirección emisora: un nombre, el tipo (*Equipo de acceso* o *Servidor RADIUS*),
   la única dirección IP desde la que envía (sin nombre de host, sin prefijo; IPv4 o IPv6), el sitio al que pertenecen sus
   sesiones, el intervalo interino que tiene configurado (0 cuando no envía ninguno; si no, de 60 a 86 400 segundos; 900
   de forma predeterminada) y su **secreto compartido**. Como máximo 64 fuentes; dos fuentes con la misma dirección se
   rechazan (verificado).
2. **El secreto compartido, por fuente.** Al menos 16 caracteres (documentado: RFC 2865, sección 3, pide al menos 16
   octetos), como máximo 128. Se guarda sellado, no se vuelve a mostrar, tampoco a los administradores, no se escribe
   nunca en una línea de registro ni en una entrada de auditoría y no se incluye en las copias de seguridad:
   introdúzcalo de nuevo tras una restauración (verificado). Use un valor aleatorio largo y uno distinto para cada fuente.
3. **La dirección de escucha.** Una dirección de este servidor y un puerto, por ejemplo `192.0.2.20:1813` (1813 es el
   puerto de contabilidad, documentado: RFC 2866, sección 3). No hay un valor predeterminado que escuche en todas partes;
   `0.0.0.0` o `::` solo se aceptan si marca *Escuchar en todas las direcciones de este servidor* (verificado). Prefiera la
   dirección de su red de gestión. Su cortafuegos debe dejar que el UDP de las fuentes listadas llegue a ella. Con *todas
   las direcciones*, el sistema operativo elige la dirección de origen de cada respuesta según su ruta: en un servidor con
   una segunda dirección en la misma red, o con enrutamiento asimétrico, una respuesta puede salir desde una dirección
   distinta de aquella a la que envió el equipo, y el equipo entonces la ignora y vuelve a enviar el registro
   (documentado: comportamiento de Linux y BSD para un socket ligado a todas las direcciones; no visto en una prueba). Una
   dirección de escucha propia lo evita.
   El puerto no puede ser el puerto UDP de la entrada de syslog (Experimental, 4.8.0) cuando esta está activada con UDP en la misma dirección (5514 de forma predeterminada); el guardado se rechaza con `port_used_by_syslog_input` (verificado por una prueba), y el guardado de la entrada de syslog rechaza igualmente el puerto de RADIUS.
4. **Quién puede ver los nombres de usuario** y **cuánto tiempo se conservan las sesiones terminadas** (vea *Privacidad* y
   *Retención* más abajo).
5. Marque *Recibir contabilidad RADIUS* y pulse **Guardar**. Guardar pide de nuevo su contraseña, igual que cualquier
   cambio de la dirección, las fuentes, un secreto o quién puede ver los nombres de usuario; cada cambio se audita como
   `radius.accounting.updated` con los nombres y direcciones de las fuentes, nunca un secreto (verificado). Al guardar se
   despierta el receptor de inmediato: el puerto está abierto bastante antes de un segundo después del guardado (verificado
   por una prueba en loopback; antes de la corrección de 4.6.0 tardaba hasta cinco segundos) y mientras tanto *Estado*
   dice *iniciando*. El registro del servicio dice entonces
   `RADIUS accounting: receiving on udp <address> from <n> source(s)` (verificado). Un registro enviado antes de que el
   puerto esté abierto no llega a ningún receptor y no se responde; el equipo lo vuelve a enviar tras su tiempo de espera
   (5 segundos en un Catalyst) y esa copia se guarda (documentado: retransmisión de RFC 2866). Configure el equipo después
   de que aparezca la línea. Un Catalyst cuenta un registro así como un tiempo agotado y una retransmisión en
   `show aaa servers`; no se pierde nada. Un cambio guardado mientras llegan registros reinicia el receptor: los registros
   ya recibidos se guardan y responden primero (verificado por una prueba, dos segundos como máximo), y el equipo vuelve a
   enviar los enviados durante el reinicio.

*Apagar el receptor ahora* no necesita contraseña; el puerto se cierra de inmediato, bastante antes de un segundo
(verificado por una prueba en loopback). Las sesiones ya registradas se quedan, quedan desactualizadas y terminan solas
tras siete días de silencio.

**Apagado no hay trabajo.** Mientras el receptor está apagado y no hay ninguna fuente listada (una instalación nueva), no
funciona nada de él: ningún puerto, ningún temporizador propio, ningún secreto abierto, ninguna lectura de la base de datos
salvo la fila de ajustes una vez cada diez minutos como red de seguridad, y *Estado* y `/metrics` no muestran ni leen nada
(verificado por una prueba que cuenta cada acceso a la base de datos). Mientras está apagado pero quedan sesiones abiertas,
el trabajo de tiempo de sesiones se ejecuta una vez por minuto hasta que termina la última, y entonces se detiene
(verificado por una prueba).

El **Message-Authenticator** de un registro, cuando está presente, se comprueba como describe RFC 5176, sección 3.4, para los
paquetes Disconnect (documentado para Disconnect y CoA; mejor estimación de que los emisores de contabilidad lo calculan
igual). Si todos los registros de una fuente se descartan como *Message-Authenticator incorrecto* aunque el secreto sea
correcto, marque *Ignorar el Message-Authenticator de esta fuente* solo para esa fuente.

## Configuración en un switch Cisco (IOS 15.2, Catalyst 2960-X)

Escrito para un Catalyst 2960-X con IOS 15.2(7)E4 (el switch del laboratorio del propietario). Las direcciones son ejemplos:
el switch `192.0.2.5` (su VLAN de gestión 10), su servidor RADIUS `192.0.2.10`, DENIS `192.0.2.20`. Los secretos son
marcadores de posición: elija los suyos.

**Lea esto antes de teclear nada.** Estas líneas cambian la configuración AAA del switch, que decide quién puede iniciar
sesión en el propio switch y en sus puertos. Dos errores dejan a la gente fuera:

* En un switch sin `aaa new-model` (inicios de sesión con contraseñas de línea), `aaa new-model` cambia el inicio de sesión
  remoto a los métodos AAA: sin un usuario local y sin `aaa authentication login default local` primero, nadie puede volver
  a iniciar sesión en remoto (documentado: guía de configuración de AAA de Cisco IOS; que un switch sin usuario local
  rechace entonces los inicios de sesión vty es una mejor estimación según el comportamiento de IOS).
* En un switch que ya hace 802.1X, sus líneas `aaa ... default` ya nombran su grupo RADIUS (por ejemplo, `group ISE`). La
  línea de contabilidad de abajo **sustituye** su línea actual `aaa accounting dot1x default`: nombre el grupo o los grupos
  que nombra hoy y después `G-DENIS`. No teclee las líneas `aaa authentication dot1x` ni `aaa authorization network` del
  bloque de laboratorio en un switch así: sustituirían sus listas de métodos de inicio de sesión.

Así que trabaje dentro de una red de seguridad (`reload in 15`: salvo que se cancele, el switch vuelve a su configuración
guardada en 15 minutos), mantenga primero funcionando su propio inicio de sesión y guarde solo cuando funcione un segundo
inicio de sesión.

```
! --- 0. Look first; change nothing yet
show version
show running-config | include aaa|radius|dot1x|username|login
!     Note the group your "aaa accounting dot1x default" line names today (below: G-RADIUS).
!
! --- 1. Safety net: unless cancelled, the switch reloads its SAVED configuration in 15 minutes.
!     Answer "no" if it asks to save. Never "write memory" until step 5.
reload in 15
configure terminal
!
! --- 2. ONLY on a switch that does not have "aaa new-model" yet: keep your own login working first.
!     Skip the username line if a local administrator already exists.
username <local admin> privilege 15 secret <a password of your own>
aaa new-model
aaa authentication login default local
aaa authorization exec default local
!
! --- 3. DENIS as one more ACCOUNTING server. Nothing here changes who may sign in.
radius server DENIS
 address ipv4 192.0.2.20 auth-port 1812 acct-port 1813
 key <secret of the DENIS source, 16 characters or more>
 exit
ip radius source-interface Vlan10
aaa group server radius G-DENIS
 server name DENIS
 exit
!     This line REPLACES your current "aaa accounting dot1x default" line: name the group(s) it names today, then G-DENIS.
aaa accounting dot1x default start-stop broadcast group G-RADIUS group G-DENIS
aaa accounting update newinfo periodic 15
end
!
! --- 4. Check, from a SECOND session (a new SSH login) before closing this one:
!     you can still log in; "show aaa servers" lists DENIS; DENIS Health shows accepted records.
!
! --- 5. Only when all of step 4 is fine:
reload cancel
write memory
```

**Solo para un switch de laboratorio que todavía no hace 802.1X** (es lo que usó la ejecución de laboratorio del
propietario; nunca en un switch cuyos puertos ya inician sesión a personas): dentro de la misma ventana de `reload in 15`,
después del paso 2 y antes del paso 3, añada su servidor RADIUS y active 802.1X, con el puerto de prueba en modo abierto
para que el tráfico fluya aunque falle un inicio de sesión:

```
radius server MY-RADIUS
 address ipv4 192.0.2.10 auth-port 1812 acct-port 1813
 key <secret of your RADIUS server>
 exit
aaa group server radius G-RADIUS
 server name MY-RADIUS
 exit
aaa authentication dot1x default group G-RADIUS
aaa authorization network default group G-RADIUS
radius-server vsa send accounting
dot1x system-auth-control
interface GigabitEthernet1/0/10
 authentication open
 authentication port-control auto
 mab
 exit
```

| Línea | Qué hace | Seguridad |
|---|---|---|
| `reload in 15` / `reload cancel` | La red de seguridad: salvo que se cancele, el switch recarga su configuración guardada tras 15 minutos, lo que deshace toda línea no guardada. | documentado (referencia de órdenes de Cisco IOS); usado en el laboratorio del propietario el 2026-11-18 (verificado) |
| `aaa authentication login default local` (con un `username` local) | Mantiene el inicio de sesión remoto funcionando con un usuario local una vez activado `aaa new-model`. | documentado (guía de configuración de AAA de Cisco IOS); usado en el laboratorio del propietario el 2026-11-18; que el switch mantuviera el inicio de sesión remoto es una mejor estimación (no se anotó) |
| `aaa authorization exec default local` | Un usuario local de privilegio 15 entra en modo privilegiado tras iniciar sesión. | mejor estimación (orden documentada, no usada en la ejecución de laboratorio) |
| `aaa accounting dot1x default start-stop broadcast group G-RADIUS group G-DENIS` | Envía cada Start, Interim y Stop al primer servidor de **cada** grupo, así que los reciben su servidor RADIUS y DENIS. | documentado (referencia de órdenes del Catalyst 2960-X 15.2(2)E: `broadcast`); aceptada y conservada en 15.2(7)E4, y Start y Stop llegaron a DENIS, 2026-11-18 (verificado); que el servidor RADIUS también los recibiera en esa ejecución: mejor estimación |
| DENIS solo en `G-DENIS`, nunca en las líneas `aaa authentication` o `aaa authorization` | A DENIS nunca se le pregunta por un inicio de sesión. | mejor estimación de que un switch con DENIS caído deja entrar a los clientes como antes; punto para el banco |
| `aaa accounting update newinfo periodic 15` | Un registro interino cada 15 minutos: es lo que dice a DENIS que una sesión sigue en curso. Ponga el intervalo interino de la fuente en DENIS a 900 segundos para que coincida. | documentado (referencia de órdenes de IOS, minutos, desactivado de forma predeterminada); verificado en 2960-X, IOS 15.2(7)E4 (2026-11-18): con 1 minuto llegó a DENIS un registro aproximadamente cada minuto; que un intervalo nuevo solo se aplique a una sesión abierta después del cambio: mejor estimación a partir de esa ejecución |
| `radius-server vsa send accounting` | Permite que el switch ponga atributos de Cisco (el identificador de sesión de auditoría) en los registros de contabilidad. | documentado (guía de implementación 802.1X de Cisco); no se conserva en 2960-X, IOS 15.2(7)E4 (ausente después en la configuración en ejecución; mejor estimación: activado de forma predeterminada) |
| `ip radius source-interface Vlan10` | Hace que el switch envíe desde la dirección de esa interfaz. Debe ser la dirección que listó como fuente en DENIS; si no, todo registro se descarta como *no listado*. Escríbala **antes** de los bloques `aaa group server radius` (o salga primero del grupo con `exit`): si se escribe directamente tras las líneas de un grupo, el switch la toma como una orden de ese grupo. | verificado en 2960-X, IOS 15.2(7)E4, 2026-11-18 (aceptada; el orden importa como se describe) |
| `radius server …` / `address ipv4 … acct-port 1813` / `key`, `aaa group server radius`, `aaa new-model`, `dot1x system-auth-control` | La configuración habitual de RADIUS y 802.1X. | verificado en 2960-X, IOS 15.2(7)E4, 2026-11-18 (aceptada y conservada en la configuración en ejecución) |
| Las líneas del puerto (`authentication port-control auto`, `dot1x pae authenticator`, `mab`) | 802.1X en un puerto. Ya están en un switch que usa 802.1X. | `authentication port-control auto` y `mab` (con `authentication open`) verificados en 2960-X, IOS 15.2(7)E4, 2026-11-18; `dot1x pae authenticator` mejor estimación (no usada en esa ejecución) |

Compruebe primero con `show version` que la imagen es LAN Base o superior (802.1X no está en LAN Lite: mejor
estimación). El switch verificado es un WS-C2960X-48TS-L (que el sufijo L signifique LAN Base es una mejor estimación).

## Resultado de laboratorio 2026-11-18

Primera ejecución en equipo real, en el laboratorio del propietario: Cisco Catalyst WS-C2960X-48TS-L, IOS 15.2(7)E4;
FreeRADIUS 3.2.6 (Docker) aceptando MAC authentication bypass desde el switch; DENIS 4.6.0 recibiendo en UDP 1813 de una
fuente de tipo *Equipo de acceso*. Verificado: el switch envió Accounting Start y Stop para un inicio de sesión MAB (2
Start, 1 Stop tras volver a enchufar el cable) y DENIS los guardó; *Red, Inicios de sesión* mostró el inicio de sesión MAB
activo con el equipo de acceso nombrado; *Estado* mostró 5 aceptados, 0 descartados, 1 sesión activa y 1 terminada;
`show aaa servers` mostró 4 transacciones de contabilidad correctas, 0 fallidas. El switch contó un tiempo agotado y una
retransmisión hacia DENIS (la respuesta más larga, unos 6,2 segundos); no se perdió ningún registro. La primera respuesta
lenta fue muy probablemente un registro enviado en el hueco de hasta cinco segundos entre *Guardar* y el puerto abierto,
respondido a partir de su retransmisión (mejor estimación; el hueco en sí se midió en loopback, 4,8 segundos); 4.6.0
abre el puerto de inmediato tras el guardado.
Registros interinos, verificados el mismo día: con `aaa accounting update newinfo periodic 1` (un minuto, puesto para la
prueba) y una sesión nueva (el cable vuelto a enchufar), el switch envió un registro aproximadamente cada minuto; *Estado*
los contó (8 y luego 10 aceptados), el número de sesiones no cambió (1 activa, 2 terminadas) y la sesión siguió activa. Un
intervalo cambiado se aplica a una sesión nueva, no a una ya abierta (mejor estimación a partir de esta ejecución: los
primeros minutos tras el cambio no mostraron nada). No se ejercitó: 802.1X con un suplicante (EAP), la topología de reenvío
de FreeRADIUS, la asociación de una sesión a un dispositivo conocido (el DENIS de laboratorio no tenía dispositivos).
Tampoco se ejercitó Disconnect/CoA.

**El puerto de Disconnect no es necesario para la contabilidad.** `aaa server radius dynamic-author` (UDP 1700 de forma
predeterminada en Cisco IOS, 3799 en la mayoría de los demás equipos y en RFC 5176) es lo que usa el conector
[RADIUS CoA](nac/radius_coa.md), aparte, para terminar una sesión. La contabilidad hacia DENIS solo necesita que
el switch pueda enviar UDP a la dirección de escucha (documentado para los puertos: RFC 5176, sección 3, guía de AAA de
Cisco IOS XE; mejor estimación de que el 2960-X usa el mismo valor predeterminado).

## Configuración en FreeRADIUS (reenvío)

FreeRADIUS 3.2 puede copiar la contabilidad a DENIS con el servidor virtual `copy-acct-to-home-server` que incluye, que lee
el archivo `detail` y reintenta un registro hasta que se responde (documentado:
`raddb/sites-available/copy-acct-to-home-server`, v3.2.x). La configuración es la misma que para cualquier otro servidor de
origen: en `proxy.conf`, un servidor de origen que apunte a la dirección de escucha de DENIS, y el servidor virtual
`copy-acct-to-home-server` habilitado. En DENIS, añada la dirección del servidor FreeRADIUS como fuente de tipo *Servidor
RADIUS* y enumere sus switches en *equipos de acceso por los que puede hablar*. Que el módulo `detail` deba escribir
exactamente en el archivo que lee el servidor virtual es una mejor estimación, por comprobar en el ensayo.

## Qué ve en la consola

* **Red → Inicios de sesión → Configuración**: el interruptor, la dirección de escucha, las fuentes con *Secreto definido*
  o *Aún no hay secreto definido*, el estado del receptor (*escuchando en … desde …*, *no se pudo abrir …*) y cuántos
  inicios de sesión se conservan (verificado).
* **La ventana del dispositivo, sección Red, bloque «Inicios de sesión en la red»**: el inicio de sesión actual y los
  anteriores: nombre de usuario o de certificado tal como lo informó el equipo de acceso (u *oculto*), cómo inició sesión
  (802.1X o MAC address bypass, con *derivado* cuando DENIS lo dedujo del nombre de usuario), el equipo de acceso, el
  puerto o la red Wi-Fi, la VLAN cuando se informa, desde cuándo, cuándo se oyó por última vez, por qué terminó y *Qué tan
  seguro* (*Seguro*, *Probable*, *Poco claro* con el motivo). Un valor que el registro no llevaba dice *No informado*,
  nunca una suposición (verificado). El bloque no se muestra en una instalación en la que nunca se configuró el receptor.
* **El cuadro de diálogo de la alerta**: una línea *Con sesión iniciada en el momento de la alerta: …* cuando una sesión
  del dispositivo de la alerta cubre la hora de la alerta; abre el bloque del dispositivo (verificado).
* **Red → Inicios de sesión**: cada inicio de sesión registrado, el oído más recientemente primero, con filtros por estado,
  sitio, fuente, dirección física, equipo de acceso y texto, y *Sin asociar a un dispositivo* (verificado).
* **Estado**, *Supervisión*, fila *Inicios de sesión en la red* (`#health/sign-ins`): el receptor, cada fuente, el último
  registro oído y los recuentos de registros aceptados y descartados en la última hora (verificado).

**Cómo se asocia una sesión a un dispositivo**: solo por la dirección física exacta de Calling-Station-Id, contra los
dispositivos del propio sitio de la fuente; nunca por nombre de usuario, nombre de host o dirección IP. Una dirección
repartida entre más de un dispositivo se muestra como *Puede pertenecer a este dispositivo*; un registro sin dirección
física queda *sin correspondencia*. La contabilidad nunca crea un dispositivo ni escribe nada en el inventario
(verificado).

**Reciente o desactualizada.** Una sesión está *activa* mientras sigan llegando registros en el doble de su intervalo
interino más dos minutos (24 horas para una fuente que no envía registros interinos). Después está *desactualizada*, se
muestra como *observada por última vez a las …*, nunca como activa confirmada; una sesión desactualizada de la que no se ha
oído nada en siete días se termina como *no se ha oído en 7 días* (verificado). Un Accounting-On de un equipo de acceso
(se reinició) termina las sesiones abiertas de ese dispositivo (verificado).

**Dos relojes (4.6.0).** «Que llegue» se mide con el reloj de este servidor: cuándo llegó el registro más reciente, no la
hora que el equipo escribió en él. La hora propia del equipo (Event-Timestamp) solo ordena los registros de una sesión. Un
registro cuya hora difiere más de 5 minutos del reloj de este servidor, sin un Acct-Delay-Time que lo explique (un switch sin
NTP, o uno que se reinició antes de que se pusiera su reloj), se aplica en su lugar con la hora de llegada de este servidor,
y la sesión dice *Probable: las horas proceden del reloj de DENIS, no del equipo de acceso*. Por qué: con el reloj del equipo,
un switch dos horas atrasado hacía que toda sesión quedara desactualizada y la terminaba al cabo de una semana mientras aún
se usaba, un switch adelantado un año mantenía las sesiones *activas* durante un año, y el registro de reinicio de un switch
cuyo reloj aún no estaba puesto no terminaba nada. Con esta regla el reinicio, las horas de inicio y fin, *quién tenía la
sesión iniciada en el momento de una alerta*, el orden de la lista y la retención usan todos un mismo reloj (verificado por
pruebas con un reloj dos horas atrasado, uno adelantado un año y uno corregido en mitad de una sesión).

**Un registro interino de otro dispositivo (4.6.0).** Cuando llega un registro interino de una sesión abierta pero nombra una
dirección física distinta de la que tiene la sesión, la sesión conserva su usuario, dirección y puerto, se muestra como *Poco
claro: llegaron registros de otra dirección física con este número de sesión*, y el registro se cuenta
(`interim_mismatch`); no se crea una sesión nueva. Por qué: un switch que se reinicia numera sus sesiones otra vez desde 1;
si se perdieron su registro de reinicio y el inicio de la sesión nueva, los registros interinos del siguiente dispositivo
llevan el número antiguo, y tomar su nombre de usuario mostraría a la persona equivocada en un dispositivo como *Seguro*. Se
hace lo mismo con un registro de fin que no encaja (verificado por pruebas).

**Un número de sesión que vuelve a usar el mismo dispositivo.** Cuando no se notificó un reinicio y el mismo
dispositivo inicia sesión con el mismo nombre de usuario bajo su número antiguo, DENIS no puede distinguirlo de un
registro de inicio repetido mientras la sesión antigua está *Activa*: la sesión se queda como está, y su registro de
fin puede mostrarse como uno que no encaja. Una vez que la sesión antigua está *Desactualizada*, un registro de inicio
con una hora más reciente del equipo de acceso abre una sesión nueva (verificado por pruebas).

## Advertencias de Estado

Cada advertencia enlaza con la página de ajustes. El código es el nombre estable de `GET /api/system` (verificado:
`src/health.rs`). Una fuente que solo está listada mientras el receptor está apagado recibe una fila y ninguna advertencia.

| Código | Cuándo |
|---|---|
| `radius_listen_failed` | El receptor no puede abrir su dirección (en uso, no es una dirección de este servidor, `0.0.0.0` sin la marca). Vuelve a intentarlo cada pocos segundos. |
| `radius_bad_secret` | Una fuente envió 5 o más registros en la última hora que no superaron la comprobación del secreto compartido, y ninguno que la superara: lo más probable es que los secretos difieran. |
| `radius_bad_authenticator` | Como arriba, mientras otros registros de la misma dirección sí superaron la comprobación: un segundo dispositivo con otro secreto, o registros falsificados. |
| `radius_queue_full` | Se descartaron registros en la última hora porque la cola hacia la base de datos estaba llena. |
| `radius_rate_limited` | Se descartaron registros en la última hora porque una fuente envió más de 2000 por segundo. |
| `radius_store_failing` | Registros de los últimos 10 minutos no se pudieron guardar, así que no se respondieron. |
| `radius_no_secret` | Una fuente listada no tiene secreto guardado (por ejemplo, tras una restauración): no se lee nada de lo que envía. |
| `radius_unknown_source` | Llegaron 3 o más paquetes en la última hora desde direcciones no listadas (se muestran las direcciones), incluidas solicitudes de inicio de sesión de esas direcciones. |
| `radius_access_request` | Llegaron 3 o más solicitudes de inicio de sesión en la última hora desde una fuente listada: quite DENIS de los servidores de autenticación de ese equipo. |
| `radius_source_silent` | Una fuente con sesiones abiertas no ha enviado nada durante más tiempo que su ventana: sus sesiones quedan desactualizadas. |
| `radius_clock` | 10 o más registros de una fuente en la última hora llevaban una hora con más de 5 minutos de diferencia respecto al reloj de este servidor: compruebe NTP. Esos registros se aplican con el reloj de este servidor (vea *Dos relojes*). |
| `radius_near_cap` | Las sesiones conservadas alcanzan el 90 % del límite de 200 000. |
| `radius_open_limit` | Registros de la última hora habrían abierto una sesión por encima del límite de sesiones abiertas (vea *Retención*): ni guardados ni respondidos. |
| `radius_disk_low` | Registros de la última hora que habrían añadido una sesión no se guardaron ni se respondieron, porque el disco con la base de datos está casi lleno. |
| `radius_tick_stalled` | El trabajo de tiempo de sesiones no ha completado una pasada durante 5 minutos, así que las sesiones no se marcan como desactualizadas ni terminan a tiempo. |

`/metrics` añade `denis_radius_listening`, `denis_radius_listen_failed`, `denis_radius_packets_total`,
`denis_radius_unlisted_packets_total`, `denis_radius_queue_depth`, `denis_radius_queue_high` y
`denis_radius_source_heard_age_seconds` (verificado: `src/web/system.rs`).

Por qué `radius_source_silent` necesita sesiones abiertas (4.6.0): una fuente que no tiene nada que informar no envía nada
(un switch tranquilo por la noche tras su último registro de fin). Eso no es un fallo, y una advertencia cada noche desde
media hora después del último cierre de sesión enseñaría a la gente a ignorarla; la línea *Silenciosa* de la tabla lo sigue
mostrando. Una fuente con sesiones abiertas que se queda callada sí es un fallo: sus sesiones quedan desactualizadas. Un solo
paquete que cualquiera puede enviar sin secreto no activa `radius_unknown_source` ni `radius_access_request`; un equipo mal
configurado reintenta enseguida, así que un error real llega a 3 en segundos (verificado por pruebas).

## Privacidad

Los registros nombran personas (nombres de usuario o de certificado) y sus dispositivos: son datos personales.

* **Quién ve los nombres de usuario**: los editores y administradores de forma predeterminada. Un administrador puede elegir
  *Solo administradores* o *Todos los que pueden iniciar sesión (también lectores)*. Todos los demás ven *oculto*, y el
  filtro de texto no coincide con nombres que no pueden ver (verificado).
* **Los tokens de API y un técnico de MSP nunca ven nombres de usuario**, se elija lo que se elija (verificado).
* **Adónde van**: solo las páginas y la API de contabilidad RADIUS leen la tabla de sesiones; las notificaciones, los mensajes
  de canales, las exportaciones syslog y SIEM, los informes y las entradas de Autopilot y de la IA no (verificado por una
  búsqueda en el código de todo lector de la tabla; ninguna prueba automática lo mantiene así).
* Las sesiones de un dispositivo se borran con el dispositivo y con su sitio, y se borran con el inventario (verificado).
  Están en una copia de seguridad de la base de datos como el resto de ella (mejor estimación).
* Avise a sus usuarios o a su delegado de protección de datos antes de activarlo.

## Retención

Las sesiones terminadas se conservan 30 días de forma predeterminada (de 1 a 365, en *Conservar los inicios de sesión
terminados durante estos días*), y por encima de 200 000 filas salen primero las terminadas más antiguas, sea cual sea
su antigüedad. Las sesiones abiertas nunca se podan; terminan solas tras siete días de silencio. Su número está
limitado (4.10.1): como máximo 50 000 sesiones abiertas de una fuente y 150 000 en total, para que ninguna fuente
pueda llenar la tabla en perjuicio de las demás. Un registro que abriría una más no se guarda ni se responde, así que
el equipo lo envía de nuevo; los registros de sesiones que DENIS ya conoce siempre pasan. Lo mismo vale para todo
registro que añadiría una sesión mientras el disco con la base de datos está casi lleno (verificado por pruebas). La
pasada de retención de cada hora borra como máximo 10 000 filas por antigüedad cada vez; las filas que superan el
límite de 200 000 tienen un presupuesto propio, así que la tabla vuelve a su límite tras cada pasada, sean cuantas
sean las sesiones que terminen en una hora (4.6.0); una fila de ajustes que no se puede leer no borra nada en esa hora
(verificado). Tamaño: unos 90 MB en el tope (mejor estimación: unos 450 bytes por fila con sus índices).

## Límites

* **UDP y MD5.** RFC 2866 no protege contra el reenvío de un registro copiado, y su autenticador es un hash MD5 con el
  secreto compartido (documentado). DENIS recuerda los últimos 8192 registros de cada fuente mientras el programa está
  en marcha (4.10.1), así que una copia de uno de ellos no cambia nada. Alguien en el camino puede repetir un registro
  más antiguo: puede hacer que una sesión terminada parezca abierta hasta que quede desactualizada o, con una copia
  del registro que un equipo de acceso envía al reiniciarse, cerrar en la lista sus sesiones abiertas hasta su
  siguiente registro; no puede hacer que DENIS cambie nada en la red, y un inicio de sesión copiado no se toma como
  prueba de que una petición de terminar una sesión funcionó, porque no se usa su propia hora. Por eso, un equipo de
  acceso sin NTP tampoco da nunca esa prueba. Alguien que suplante una dirección listada puede agotar el presupuesto
  de esa fuente, de modo que se descartan y reenvían registros legítimos. Un secreto débil se puede adivinar sin
  conexión a partir de un solo registro capturado. Mantenga la contabilidad en la red de gestión y use un secreto
  aleatorio largo.
* **Límites.** 2000 registros por segundo y fuente (ráfagas de 4000), una cola de 4096 registros y paquetes de como máximo
  4096 bytes (documentado: RFC 2865, sección 3). Por encima, los registros se descartan y se cuentan, y el equipo los vuelve
  a enviar (verificado).
* **Lo que envía un switch real aún no se conoce.** Qué atributos pone un Catalyst en sus registros Start, Interim y Stop,
  cómo escribe la dirección física, si envía Event-Timestamp, Framed-IP-Address, la VLAN o el método de inicio de sesión:
  todo son mejores estimaciones hasta el banco. Todo atributo es opcional en DENIS, y la consola dice lo que no se informó.
* **Alta disponibilidad**: solo el nodo líder ejecuta el receptor; el equipo debe enviar a la dirección que sigue al líder
  (mejor estimación de que no hace falta nada más; no probado en un par).
* Los atributos y fabricantes desconocidos se omiten y se cuentan, nunca se rechazan (verificado).

Más sobre la seguridad del receptor en [Seguridad](security.md#el-receptor-de-contabilidad-radius-460-experimental), y sobre
su funcionamiento (registros, restauración, retención) en
[Operaciones](operations.md#el-receptor-de-contabilidad-radius-460-experimental). Las rutas están en la
[referencia de la API](api.md#contabilidad-radius).

<!-- source-sha256: ab246294e300c298237e1cdd94a9ea3690199ea8998b33259e31e7a0301bcdcd -->
