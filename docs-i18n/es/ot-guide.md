# Usar DENIS en una red industrial (OT)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/ot-guide.md).*

Las redes industriales se diferencian de las de oficina de formas que cambian cómo debe comportarse una herramienta de
supervisión:

* Los dispositivos son **frágiles**. El firmware de algunos PLC/RTU se bloquea ante conexiones inesperadas, avalanchas de
  ping o escaneos de puertos.
* El tráfico es **sobre todo interno**: la pregunta interesante no es «quién habla con Internet» sino «**quién habla con
  qué controlador, y está leyendo o cambiando algo**».
* Los cambios son **raros y deliberados**. Un dispositivo nuevo, una ruta de comunicación nueva o un comando de
  STOP/descarga son significativos.

Por eso DENIS tiene un modo OT construido en torno a la **observación pasiva**.

## Arrancar en modo OT

```bash
denis run --profile ot --iface eth1
```

`--profile ot` significa:

* **Solo escuchar.** Sin barrido ARP, sin ping, sin escaneo de puertos (añada `--active` para permitir un barrido ARP
  *lento*, con un ritmo de 50 ms por dirección).
* **Análisis de tráfico activado**: se decodifican los protocolos industriales y se construye una matriz de comunicaciones.
* En *cualquier* perfil, a los dispositivos identificados como industriales (por protocolo, fabricante o tipo; la
  ventana del dispositivo lo dice, con el motivo, desde la 4.11.0) **nunca se les
  hace ping ni escaneo de puertos**, y tampoco a un dispositivo cuyo tipo un administrador haya fijado como industrial en su
  ficha del registro (PLC, HMI, RTU y los demás; desde la 4.7.0 desde el momento en que se guarda en la consola, ya sea una
  edición individual, en bloque o una importación; en otro caso, en menos de un minuto; hasta que DENIS haya leído esos
  tipos una vez después de arrancar, no se hace ping ni escaneo de puertos a ningún dispositivo del registro). Use
  `--exclude 10.20.0.0/24` (repetible) para prohibir los sondeos a rangos enteros; se siguen observando de forma pasiva.

La decodificación industrial está **activada de forma predeterminada** en todos los perfiles. En una red sin equipos
industriales se puede desactivar en *Ajustes → Captura → Interfaz de red → Avanzado → Protocolos industriales* (de
inmediato, sin reiniciar) o con `--industrial-decoding=false`; entonces ninguna trama llega a un decodificador industrial,
las reglas industriales no ven conversaciones nuevas, y el recuento de flujos, LLDP y CDP siguen como estaban. Mientras
está desactivada, la página Estado lo dice en una nota (no un problema) con un enlace al ajuste, y `/metrics` tiene
`denis_industrial_decoding 0`.

Cuando **durante 7 días de captura no se ha visto ningún protocolo industrial ni ningún dispositivo industrial** mientras la
decodificación está activada, DENIS sugiere desactivarla, discretamente, en esa tarjeta y como una nota en Estado: «No se ha visto ningún protocolo industrial en 7 días. ¿Desactivar la decodificación industrial? Ahorra tiempo de procesador. Puede volver a activarla en cualquier momento.» con un solo botón. DENIS nunca la desactiva por sí mismo: solo lo hace el clic de un administrador. «Mantener
activada» (en la tarjeta, u *Ocultar durante 30 días* en Estado) se recuerda, y la sugerencia no vuelve en 30 días. Los 7
días cuentan solo tiempo de captura: una máquina que estuvo apagada, o un reloj que salta, no hacen una semana tranquila, y
la cuenta empieza desde cero cuando se ve una conversación industrial o un dispositivo industrial, o cuando se vuelve a
activar la decodificación. MQTT, CoAP y TLS que no se identifique como industrial no cuentan aquí como industriales
(documentado: `src/industrial_quiet.rs`).

Los decodificadores cuestan poco en el tráfico que no es industrial: antes de que se ejecute un decodificador, una
comprobación previa de los puertos y de los primeros bytes de la carga útil decide que un paquete no puede ser industrial
(no está en ningún puerto industrial y no es TLS), y ese paquete no sigue adelante (4.9.0; las mismas operaciones,
identidades, alertas y evidencias industriales que la decodificación completa, demostrado con una prueba de igualdad sobre
el corpus de fuzzing y el tráfico generado).

### Dónde conectar

Las conversaciones industriales solo son visibles si atraviesan la interfaz del recolector. Conecte DENIS a un **puerto
SPAN / espejo** o a un **TAP de red** del switch que transporta el tráfico de la celda o del área. Use, si puede, una interfaz
de captura dedicada sin dirección IP propia, y ejecute un recolector por segmento (o por celda). Un puerto espejo de solo
lectura no puede perturbar la red de proceso.

### Tráfico de capa 2: GOOSE, Sampled Values, PROFINET

Parte del tráfico industrial no es IP en absoluto y se queda dentro de un switch o una VLAN, así que **dónde haga el espejo
decide lo que ve**:

* **IEC 61850 GOOSE** (multidifusión, EtherType 0x88B8) se queda en el **bus de estación**. **Sampled Values** (0x88BA) se
  queda en el **bus de proceso**. Un espejo del enlace hacia el centro de control transporta MMS e IEC 104 pero normalmente
  **no GOOSE**. Para ver los publicadores GOOSE, haga el espejo de un switch del bus de estación (o de su enlace entre
  switches); para Sampled Values, de un switch del bus de proceso.
* El tráfico en tiempo real de **PROFINET** y DCP se quedan dentro de la celda: haga el espejo del switch de la celda. La
  gestión de conexiones (UDP 34964) solo atraviesa un router en montajes poco habituales.
* GOOSE se decodifica de forma predeterminada siempre que la decodificación OT esté activada (es de baja tasa). **Sampled
  Values está desactivado de forma predeterminada**: cada flujo envía unas 4000 tramas por segundo, y un bus de proceso
  lleva de 10 a 30 flujos. Actívelos en *Ajustes → Captura → Interfaz de red → Avanzado → IEC 61850 Sampled Values* (o
  arranque
  con `--ot-sv`); el cambio se aplica tras un reinicio. DENIS lee entonces como máximo una trama por flujo y por segundo,
  pero la interfaz de captura sigue recibiendo todas las tramas, así que dimensione el recolector para ello.
* Se aceptan las tramas con etiqueta VLAN (habituales en GOOSE y PROFINET). Qué tramas llegan al programa en una tarjeta de
  red dada depende de su descarga de VLAN; compruebe que los publicadores que espera aparecen en la pestaña **OT** en unos
  minutos.
* Redes redundantes: los duplicados de PRP se analizan con normalidad. Las tramas etiquetadas con HSR (EtherType 0x892F)
  **todavía no** se desencapsulan.
* Un mensaje de capa 2 no tiene dirección IP. Los publicadores GOOSE y Sampled Values aparecen como dispositivos sin
  dirección, y una publicación multidifusión nunca es una «conversación» (no tiene cliente), así que no está en la matriz de
  comunicaciones. Las zonas formadas por rangos de direcciones no pueden juzgar el tráfico de capa 2.

## Qué reconoce

Decodificado de forma pasiva (nunca se envía nada):

| Protocolo | Puerto | Lecturas / escrituras / control detectados | Identidad aprendida |
|---|---|---|---|
| Modbus/TCP | 502 | lectura, escritura (con los registros a los que apunta una escritura, 4.4), diagnóstico (reinicio/solo escucha); las peticiones rechazadas (respuestas de excepción) se cuentan por ruta | fabricante, código de producto y revisión por identificador de unidad (la respuesta a «read device identification», 43/14) |
| Siemens S7comm (S7-300/400, S7-1200/1500 con PUT/GET) | 102 | lectura/escritura de variables, **descarga del programa**, **carga del programa**, **arranque/parada del PLC**, lectura de la lista de estado del sistema (SZL) | – |
| Siemens S7comm-plus (S7-1200/1500: TIA Portal, la mayoría de las HMI) | 102 | establecimiento de sesión, lectura, escritura. **La parada/arranque y la descarga del programa no se notifican como comandos de control** (vea más abajo). Marcado `s7plus` | cliente de ingeniería o HMI |
| EtherNet/IP + CIP | 44818 | lectura/escritura CIP, reinicio/arranque/**parada** | fabricante, producto, número de serie, revisión (ListIdentity) |
| DNP3 | 20000 | lectura, escritura, select/operate, reinicios, parada de la aplicación | – |
| BACnet/IP | 47808 | ReadProperty, WriteProperty, **ReinitializeDevice**, DeviceCommunicationControl, Who-Is/Who-Has | instancia del dispositivo, fabricante (I-Am) |
| OPC UA (binario, `opc.tcp`) | 4840 | lectura, exploración, suscripción/publicación, **escritura**, actualización del historial, cambios del espacio de direcciones, **llamada a método (contada como escritura)**, sesión y el tipo de identidad de usuario (anónimo, nombre de usuario, certificado, token emitido). Solo cuando el canal no está cifrado: vea *Tráfico cifrado* | la dirección del punto de conexión que pidió el cliente |
| IEC 61850 MMS (subestaciones; también ICCP/TASE.2) | 102 | lectura, escritura, **operate / select** (el modelo de control de IEC 61850), arranque/parada/reinicio/eliminación de invocaciones de programa, descarga de dominio, transferencia de archivos, cambios de conjuntos de datos. Un dispositivo IEC 61850 ya no aparece como PLC de Siemens solo porque responde en el puerto 102 | fabricante, modelo, revisión (respuesta Identify) |
| IEC 61850 GOOSE | capa de enlace (0x88B8) | quién publica, no qué: GOOSE es multidifusión, así que no hay «conversación» | los bloques de control que anuncia cada publicador (como máximo 8 por dispositivo) |
| IEC 61850 Sampled Values | capa de enlace (0x88BA) | desactivado de forma predeterminada: vea *Tráfico de capa 2*. Comprobado solo con tramas construidas a mano (no existe ninguna captura pública) | los flujos que anuncia cada publicador |
| PROFINET IO | UDP 34964 (gestión de conexiones), capa de enlace (DCP Set) | un controlador que se conecta a un dispositivo IO, lectura/escritura de registros, **DCP set de nombre de estación / dirección IP**, **restablecimiento de fábrica por DCP** | número de pedido, número de serie y firmware (datos I&M; comprobado solo con tramas construidas a mano: la captura pública muestra la lectura del registro, no su respuesta) |
| CODESYS V2 / V3 | TCP 1200, 2455, 11740, UDP 1740–1743 | **solo identificado**: se reconoce el entorno de ejecución y se muestra la ruta, no se lee, escribe ni controla nada en el sentido de un comando | – |
| IEC 60870-5-104 | 2404 | comandos (tipos 45–64), sincronización de reloj, reinicio | – |
| Omron FINS (solo UDP) | 9600 | lectura/escritura de áreas de memoria/parámetros/programa, **escritura/borrado del área de programa** (comando de control desde la 4.3), **activación/desactivación forzada (forced set/reset)** (desde la 4.10.1), **run/stop** | – |
| HART-IP | 5094 | solo protocolo y sesión (vea más abajo) | – |
| MQTT | 1883 | PUBLISH de un cliente (escritura; lo que el broker entrega a un suscriptor no lo es), SUBSCRIBE (lectura) | – |
| CoAP | 5683 | GET (lectura), POST/PUT/DELETE (escritura) | – |
| KNXnet/IP | 3671 | solo protocolo y tipo de mensaje (vea más abajo) | – |
| LLDP, CDP | capa de enlace | – | nombre/descripción del sistema, puerto, capacidades |
| PROFINET DCP | capa de enlace | respuestas Identify/Hello (y Set, arriba) | nombre de estación, fabricante, función, IP |

Cuánto de un flujo de comandos sigue cada decodificador (TCP; «mensajes completos» = todos los de un segmento, hasta 16):

| Protocolo | Mensajes por segmento | Divididos entre segmentos | Fragmentos a nivel de protocolo |
|---|---|---|---|
| Modbus/TCP | todos los completos | se retienen y se completan | no procede |
| S7comm | todos los completos (TPKT) | se retienen y se completan | las piezas COTP (EOT en cero) se unen y se decodifican cuando llega la última (hasta 4 KB) |
| S7comm-plus | todos los completos (TPKT); **parada/arranque/descarga nunca se notifican como control, a propósito** | se retienen y se completan | las piezas COTP se unen como en S7comm; los fragmentos de continuación propios de S7comm-plus no se siguen |
| IEC 61850 MMS | todos los completos (TPKT); se comprueba cada elemento de una escritura (un `Oper` como segundo elemento cuenta) | se retienen y se completan | las piezas COTP se unen como en S7comm |
| EtherNet/IP + CIP | todos los completos; se abren un Multiple Service Packet (0x0A) y un Unconnected Send (0x52) (2 niveles, 16 servicios) | se retienen y se completan | no procede |
| DNP3 | todas las tramas de enlace completas, en un segmento TCP o en un datagrama UDP | se retienen y se completan | los segmentos de transporte (de FIR a FIN) se unen: el código de función se lee de los datos unidos, estén en la trama que estén, y las tramas posteriores de un mensaje no se cuentan como mensajes propios |
| IEC 104 | todas las APDU completas (una trama de supervisión delante de un comando no importa) | se retienen y se completan | no procede |
| OPC UA | todos los fragmentos completos; **sin clase de control**: una llamada a método es una escritura | se retienen; los fragmentos largos se clasifican por su primer 1 KB | se clasifica el primer fragmento de un mensaje de varios, los intermedios son «fragmento de mensaje» |
| MQTT | todos los paquetes completos | se retienen y se completan | no procede |
| BACnet, FINS, CoAP, KNX (UDP) | el primer mensaje del datagrama (estos protocolos llevan un mensaje por datagrama) | no procede | no se siguen |
| HART-IP, CODESYS | solo el primer mensaje (nombrado, no leído) | no | no |

**Fragmentos IP** (desde la 4.1.2): para todos los protocolos anteriores, sobre TCP y UDP, IPv4 e IPv6 (cabecera de
extensión Fragment), un datagrama entre dos dispositivos locales que se dividió en fragmentos IP se vuelve a ensamblar antes
de decodificarlo, cuando va a uno de estos puertos o viene de él, en cualquier orden de los fragmentos. Los límites y
rechazos están en [Límites que conviene conocer](#límites-que-conviene-conocer).

Cada decodificador verifica la propia firma del protocolo (bytes mágicos, un campo de longitud que debe coincidir, una
versión declarada). **Ningún decodificador comprueba una suma de verificación ni un CRC**, y DENIS no valida los números de
secuencia TCP contra el estado del receptor, así que una trama falsificada que parezca correcta se decodifica como una real.
Así, el tráfico corriente que simplemente usa el mismo número de puerto no se confunde con tráfico industrial, y **un número
de puerto por sí solo nunca se trata como identificación**. **HART-IP**, **KNXnet/IP** y **CODESYS** se nombran y se conoce
su dirección, pero no se lee más de ellos: la tabla de comandos de HART y el formato cEMI/APCI de KNX necesitarían una
captura para comprobar las posiciones exactas de los bytes, que DENIS no tenía, así que se detiene en «esto es HART-IP» /
«esto es KNXnet/IP» antes que adivinar si es lectura o escritura. CODESYS es igual, con una salvedad más: CODESYS no publica
ninguna descripción del protocolo y **no se encontró ninguna captura pública de su tráfico**, así que las firmas de CODESYS
se construyen a partir de artículos de investigación de terceros y solo se han probado con secuencias de bytes escritas a
mano, nunca con un entorno de ejecución real. La comprobación UDP (1740–1743) es más débil que la TCP. Si el puerto 1200
muestra rutas CODESYS falsas en su red, díganoslo: se comparte con software sin relación y se puede quitar V2 en ese puerto.
Los demás decodificadores (incluidos HART-IP y KNXnet/IP) se han comprobado contra una captura real de ese protocolo, tomada
de colecciones públicas de capturas de control industrial; OPC UA se comprueba contra el tráfico de una implementación
independiente de código abierto.

Contra qué se han comprobado los decodificadores de 2026, con honestidad. **Grabaciones reales**: lecturas, escrituras y
peticiones de exploración de S7comm-plus (S7-1200 y S7-1511 con TIA Portal y HMI), lectura, escritura, lista de nombres,
identify y una primera escritura de MMS, publicadores GOOSE, DCP Set de dirección IP de PROFINET y una lectura de registro
del gestor de conexiones. **Solo tramas construidas a mano** (no existe ninguna grabación pública, o las disponibles no
sirven): operate/select, arranque/parada y descarga de dominio de MMS, Sampled Values, la identidad I&M de PROFINET y el
restablecimiento de fábrica por DCP, el tipo de cliente de S7comm-plus y la protección para que OPC UA cifrado no se
confunda con una escritura. **Solo reconocido, no decodificado**: CODESYS (sin captura pública). La primera vez que aparezca
en su red uno de los casos construidos a mano, confírmelo y díganos si está mal.

Cuánto muestra cada protocolo, en palabras sencillas:

* **Decodificado**: la función (lectura, escritura, control) se distingue en la línea: Modbus, S7comm, EtherNet/IP, DNP3,
  BACnet, OPC UA (canales sin cifrar o firmados), IEC 61850 MMS, IEC 104, FINS, MQTT, CoAP, gestión de conexiones de
  PROFINET y DCP Set.
* **Decodificado en parte**: S7comm-plus. Se distinguen lecturas, escrituras y establecimiento de sesión (el
  establecimiento de sesión nunca se cuenta como escritura). Con TLS solo se muestra la ruta. Una parada/arranque de CPU o
  una descarga de programa desde TIA Portal se ven como cualquier otra escritura para un observador pasivo a menos que exista
  una grabación con la que compararlas, y no había ninguna disponible, así que **no** se notifican como comandos de control
  (la regla `ot_control_command` no se activa para S7-1200/1500 sobre S7comm-plus). El S7comm clásico en el mismo PLC sí los
  sigue notificando.
* **Solo identificado**: HART-IP, KNXnet/IP, CODESYS. Se muestran la ruta y el protocolo; los comandos no.
* **Solo publicador**: GOOSE y Sampled Values muestran quién publica y qué bloques de control o flujos anuncia; los valores de
  proceso que van dentro (posiciones de interruptores, medidas) nunca se leen ni se guardan.

Los puertos cuyo protocolo no tiene **una firma pública y comprobable** (Niagara Fox 1911, GE SRTP 18245, MELSEC 5007,
PCWorx 1962, pasarela CODESYS V3 1217) se usan **solo** para el hallazgo *«puerto industrial que cruza el límite»* más abajo:
ver que ese puerto sale de la red merece una mirada sea lo que sea lo que realmente haya en él, pero DENIS nunca nombra una
conversación, ni juzga si es lectura o escritura, a partir de un número de puerto solo. Los puertos del entorno de ejecución
de CODESYS (11740, 2455) están en esa lista *y además* se decodifican como se ha dicho, así que el hallazgo se sigue
activando solo con el puerto.

De esto DENIS deduce automáticamente las **funciones** (servidor/PLC frente a cliente/HMI), los tipos (`plc`, `rtu`, `hmi`,
`building controller`, `industrial switch`, `industrial device`…) y los iconos, y los muestra en la pestaña **OT**.

## La pestaña OT

* **Dispositivos industriales**: nombre, IP, nivel Purdue, zona, tipo, protocolos con sus funciones (`S` servidor, `C`
  cliente) y la identidad que anunció el dispositivo (producto, fabricante, número de serie).
* **Matriz de comunicaciones**: `client → server`, protocolo, recuentos de **lecturas, escrituras, comandos de control**,
  última vez visto. Las filas con comandos de control son rojas, con escrituras ámbar. Filtre por protocolo o muestre solo
  escrituras/control. **Comandos vistos** lista las funciones que usó la ruta y con qué frecuencia (`write single register
  (6)` ×1200, `PLC stop (0x29)` ×1). Pulse una para crear una [regla de OT](#reglas-de-ot) para ella, rellenada con ese
  protocolo y destino.

Fije el **nivel Purdue** (0–5, 3.5 para la DMZ) y la **Zona / celda** por dispositivo (Editar dispositivo). Aparecen en la
pestaña OT, la matriz y los informes, de modo que puede detectar, por ejemplo, un dispositivo de nivel oficina (L4) que habla
directamente con un controlador (L1).

El estado propio de un switch no es una regla de OT: un enlace caído, un switch que se reinició, un puerto con errores llegan
como avisos de [salud de puertos](switches.md#salud-de-puertos-tráfico-errores-y-reinicios-experimental-460) (Experimental,
4.6.0, desactivado hasta que lo active para cada switch) y en la lista *Requiere atención* del panel; nunca cambian nada en
el switch.

## Alertas de OT

| Regla | Cuándo | Puntuación |
|---|---|---|
| `ot_new_conversation` | aparece una ruta cliente/servidor/protocolo que no existía durante el periodo de aprendizaje | 50; +20 escrituras; +25 comandos de control; +10 el destino es un controlador; +10 el propio cliente es nuevo (<1 h); −15 solo establecimiento de sesión |
| `ot_control_command` | DENIS **ve** un STOP/START, una descarga de programa, un reinicio o un comando operate (no todos los comandos se pueden ver: lea *Límites que conviene conocer*; la parada y la descarga de S7comm-plus nunca se notifican). El establecimiento de una conexión CIP (Forward Open), que hace todo panel de operador, no es un comando (desde la 4.10.1; un agente antiguo lo sigue notificando como tal hasta que se actualiza). Nunca la suprime el aprendizaje | 85 la primera vez que este origen lo hace a este destino; 45 si ya lo ha hecho antes; 60 durante el aprendizaje; +10 para destinos industriales. Las repeticiones se retienen 10 min |
| `ot_goose_conflict` | el mismo **bloque de control GOOSE** (`gocbRef`) se publica desde dos direcciones MAC de origen distintas: un publicador suplantado o duplicado. Las copias PRP (una sola dirección) no cuentan; los bloques que las dos direcciones publicaron durante el aprendizaje son la línea base | 60; +15 una dirección inventada (administrada localmente); +10 fabricantes distintos; +10 el publicador más reciente es nuevo (<1 h). Una vez cada 6 h por dispositivo, archivada bajo el publicador más reciente; confRev y el indicador de simulación son solo evidencia |
| `ot_internet_exposure` | tráfico de protocolo industrial entre un dispositivo y una dirección **fuera de la red local** (desde la 4.3 también Unitronics PCOM 20256, Red Lion 789, Niagara Fox TLS 4911, MELSEC 5006 sobre TCP y E/S EtherNet/IP 2222 sobre UDP) | 90, sin periodo de aprendizaje; 35 cuando se leyó el contenido y es otro protocolo (desde la 4.10.1); una vez cada 6 h por dispositivo |
| `ot_new_function` | una ruta **aprendida** (cliente, controlador, protocolo) usa una **función que nunca usó**: una escritura Modbus de varios registros en una ruta que solo leía, un servicio CIP nuevo. Se juzga solo cuando el sitio y la ruta tienen cada uno al menos un periodo de aprendizaje; los comandos de control y las cargas tienen sus propias reglas | 30; +25 cuando la misma ventana llevaba escrituras o comandos de control. Una vez por ruta y hora |
| `ot_program_upload` | un cliente **copia el programa fuera** de un controlador (carga de S7comm, carga de dominio MMS). Nunca silenciosa | 70 la primera vez que este cliente se lo hace a este controlador; 45 si ya lo ha hecho antes, o durante el aprendizaje. Una vez por pareja y hora |
| `ot_concurrent_masters` | **dos clientes escriben en un mismo dispositivo industrial en 10 minutos**, uno de ellos sin ser un escritor establecido (una ruta que escribió antes y tiene al menos un periodo de aprendizaje). Nunca silenciosa | 65; +15 con comandos de control. Una pareja redundante de escritores establecidos nunca alerta. Una vez por dispositivo y pareja cada 6 h |
| `ot_identity_changed` | la **propia respuesta de identificación** de un dispositivo (ListIdentity de EtherNet/IP, Identify de MMS, I&M0 de PROFINET, 43/14 de Modbus) da ahora otra **revisión de firmware**, otro **número de serie**, producto o fabricante. Nunca silenciosa | 65 una revisión nueva; 75 otro número de serie/producto/fabricante; +10 varios campos. Una vez por dispositivo y campo al día; no durante el aprendizaje |
| `ot_recon` | un dispositivo **pregunta a dispositivos industriales quiénes son** (43/17 de Modbus, ListIdentity, Who-Is/Who-Has, Identify de MMS, descubrimiento de OPC UA, lectura SZL de S7): cinco o más en diez minutos, o por primera vez en absoluto. Los que descubren durante el periodo de aprendizaje se aprenden con su tamaño habitual de barrido, hasta 256 dispositivos en diez minutos (4.10.1; antes 16): un dispositivo que suele preguntar a más no genera alerta de barrido | 65 un barrido; +10 empezado en la última hora; 45 una primera petición. Una vez por dispositivo y hora |
| `ot_cross_cell` | una **escritura o un comando de control entre dos celdas** del registro («Zona / celda»), sin que ninguna política de zonas decida sobre la pareja. Una ruta que ha escrito durante un periodo de aprendizaje queda aprendida | 55; +15 control. Una vez por pareja cada 6 h |
| `ot_new_protocol` | un dispositivo industrial **sirve o habla un protocolo que nunca usó**: un protocolo industrial nuevo, o un servicio de TI (SSH, Telnet, web, SMB, RDP, VNC, ...) visto en tráfico este-oeste. Se aprende por dispositivo durante un periodo de aprendizaje | 50; +15 si sirve un servicio de administración remota. Una vez por dispositivo y protocolo |
| `ot_remote_access_path` | **RDP, VNC, TeamViewer, AnyDesk o RustDesk hacia una celda de control**: desde el nivel Purdue 4+ al nivel 2 o inferior (este-oeste), o desde internet al nivel 2 o inferior o a un dispositivo industrial sin nivel | 70; 80 desde internet. Una vez por destino, origen y puerto cada 6 h |
| `ot_write_rate` | una ruta **escribe más de cinco veces su hora máxima** de los últimos 14 días (y al menos 100 en la hora) | 55; +10 a partir de 20 veces. Una vez por ruta cada 6 h |
| `ot_offhours_command` | una escritura o un comando de control a un dispositivo industrial **fuera del horario de operación declarado del sitio** (hora del sitio). Sin horario: inactiva | 60; +15 control. Una vez por pareja y hora |
| `ot_exception_burst` | un dispositivo **rechaza 20 o más peticiones en una ruta en diez minutos** (respuestas de excepción de Modbus), más del triple del máximo aprendido de la ruta | 45; +10 con 200 o más. Una vez por ruta y hora |
| `ot_time_source_changed` (4.4) | un dispositivo industrial **toma la hora de una fuente que no usaba antes**: otro dispositivo que responde a sus peticiones NTP (este-oeste), un servidor fuera de la red (flujo NTP, IPv4) o una estación de control que le envía la sincronización de reloj IEC 104. La primera fuente de un dispositivo después del aprendizaje se aprende sin alerta | 45; +15 una fuente fuera de la red; +10 un dispositivo clasificado como de criticidad alta o crítica. Una vez por dispositivo al día |
| `ot_register_range` (4.4) | una **petición de escritura Modbus apunta a registros en los que la ruta nunca escribió** mientras se aprendía (la dirección inicial y el número se leen de la petición). Una escritura que se solapa con un rango aprendido queda dentro | 55; +10 cien registros o más más allá; +10 quien escribe no es una estación de ingeniería ni de operador. Una vez por ruta al día |

*Aprendizaje:* durante las primeras 24 horas (`--learning-minutes`), las rutas normales se registran en silencio. Ejecute
DENIS durante un **periodo de producción representativo** (incluidas las ventanas de mantenimiento si los ingenieros
descargan programas) antes de fiarse de `ot_new_conversation`.

*Aprendizaje en las reglas de la 4.3:* `ot_new_function` necesita que se aprendan las funciones de una ruta: el sitio pasado
su periodo de aprendizaje y la propia ruta con al menos un periodo de antigüedad (una ruta que aparezca más tarde aprende sus
funciones en su primer día). `ot_concurrent_masters` llama *escritor establecido* a un cliente una vez que su ruta escribió y
tiene un periodo de aprendizaje de antigüedad. `ot_identity_changed` compara con el valor que el dispositivo anunció antes;
la primera respuesta se aprende. Una actualización de firmware hecha a través de EtherNet/IP (una captura pública de un cambio
de firmware por EtherNet/IP muestra miles de escrituras de variables y un reinicio) la ve como un reinicio
`ot_control_command` y, una vez que el dispositivo vuelve a responder a ListIdentity, como una revisión nueva
`ot_identity_changed`; DENIS no tiene un nombre de comando propio de «actualización de firmware» para CIP, ya que no había
disponible ninguna captura del servicio en sí para comprobarlo. DeviceCommunicationControl y ReinitializeDevice de BACnet son
comandos de control (silencian o reinician un controlador) y llegan a `ot_control_command`.

*Aprendizaje en las reglas del paquete 2 de la 4.3:* `ot_recon` aprende qué dispositivos identifican a otros (servidores
SCADA, herramientas de inventario) y a cuántos suelen preguntar; un dispositivo que empiece a hacerlo después del periodo de
aprendizaje se juzga de inmediato. `ot_new_protocol` aprende los protocolos de cada dispositivo industrial durante un periodo
de aprendizaje desde que ve el dispositivo por primera vez (protocolos industriales a partir de las conversaciones, servicios
de TI a partir del tráfico este-oeste). `ot_write_rate` y `ot_exception_burst` aprenden la hora con más escrituras de cada
ruta y los diez minutos con más peticiones rechazadas en 14 días, y juzgan una ruta una vez que la conocen desde hace un
periodo de aprendizaje; los valores aprendidos se guardan cada diez minutos. `ot_cross_cell` aprende los escritores entre
celdas del periodo de aprendizaje. `ot_remote_access_path` y `ot_offhours_command` no aprenden nada: juzgan lo que dicen el
registro y su horario.

*Horario de operación (`ot_offhours_command`):* Reglas → *Reglas OT integradas* → *OT: comando fuera del horario de
operación* → detalles → *Horario de operación*. Elija el sitio, los días laborables y el inicio y el fin de la jornada en la
hora propia del sitio (fije la zona horaria del sitio en la página Sitios). Un turno de noche se escribe con un fin anterior
a su inicio (de 22:00 a 06:00 empieza en los días que marque). El mismo ajuste es `ot_schedules` en `PUT /api/rules`, por
ejemplo
`{"ot_schedules": {"local": {"days": ["mon","tue","wed","thu","fri"], "start": "06:00", "end": "22:00"}}}`
(`local` es el sitio propio de este servidor, el sitio de un agente es su identificador; `null` quita un horario).

*Aprendizaje en las reglas del paquete 3 de la 4.4:* `ot_time_source_changed` guarda en su línea base hasta cuatro fuentes de
hora por dispositivo (una huella del dispositivo o la dirección del servidor NTP, o de la estación de control IEC 104) y las
aprende en silencio mientras aprende el sitio; solo juzga dispositivos que sean industriales y, para NTP entre dispositivos,
solo el lado que DENIS toma por cliente (UDP no tiene establecimiento de conexión, así que es una suposición a partir de los
números de puerto). `ot_register_range` guarda hasta cuatro intervalos de registros por ruta Modbus, guardados cada diez
minutos; el decodificador lee la dirección y el número de las peticiones de escritura (funciones 5, 6, 15, 16, 22, 23) y no
se conserva nada más de ellas. Las dos reglas son Experimentales: se probaron contra tráfico sintético y los escenarios de
ruido, no contra una grabación larga de una planta. No se recomiendan de forma predeterminada: en una actualización llegan
apagadas, con la marca *Nuevo en 4.4.0*, hasta que las active.

*Sobrecarga:* ninguna de las reglas del paquete 2 de la 4.3 está en la lista de las que nunca se silencian ni en la de las que
nunca se pausan. Con el ajuste predeterminado de sobrecarga industrial (*solo avisar*) nunca se pausan; con la activación
avanzada, una regla del paquete 2 que siga superando su presupuesto puede pausarse como cualquier otra regla industrial no
crítica.

### Las reglas de la 4.4 y los datos que necesita cada una

Dos de las doce reglas de la 4.4 son industriales (`ot_time_source_changed`, `ot_register_range`, las dos Experimentales); las
otras diez están en el [resumen de las reglas de detección](detection-rules.md#las-reglas-añadidas-en-la-44-de-un-vistazo).
En una actualización llegan desactivadas. Ninguna está en la lista de las que nunca se silencian, así que «Esto es normal» y
un perfil silencioso pueden acallarlas; con el ajuste predeterminado de sobrecarga industrial (*solo avisar*) ninguna se
pausa, y con la activación avanzada el interruptor de protección puede pausarlas.

| Regla | Datos que necesita | De dónde salen | Si faltan los datos |
|---|---|---|---|
| `ot_time_source_changed` | un intercambio NTP (UDP 123) entre dos de sus dispositivos, o un flujo NTP de un dispositivo industrial a una dirección externa, o un comando de sincronización de reloj IEC 104 (tipo 103) | el recuento este-oeste o un puerto espejo que transporte el tráfico entre dispositivos; análisis de tráfico (`--flows`); el decodificador IEC 104 | el tipo de evidencia que falta no se juzga; la regla se calla para él. La primera fuente de un dispositivo se aprende sin alerta |
| `ot_register_range` | la dirección inicial y el número de registros de las peticiones de escritura Modbus/TCP (funciones 5, 6, 15, 16, 22, 23) | los decodificadores industriales (Ajustes → Captura → Interfaz de red → Avanzado), en un puerto espejo o un TAP que vea el tráfico Modbus | sin decodificador, sin juicio; una ruta que nunca escribió mientras el sitio aprendía aprende su primer rango en silencio |

Todo lo demás de una petición queda sin leer (no se guarda ningún valor).

*Las estaciones de ingeniería* descargan programas de forma legítima. Después de la primera alerta, una alerta para el mismo
origen y destino puntúa 45 en lugar de 85 y se retiene 10 minutos; si para usted es rutina, baje
`--rule-weight ot_control_command=…`, o confírmela.

<a id="command-watches"></a>
## Reglas de OT

![Las reglas OT integradas en la página Reglas, desde el encabezado OT hacia abajo (las reglas de OT propias están en la tarjeta Sus reglas de arriba)](../../docs/img/ot-watches.png)

*Reglas → Sus reglas.* Una regla de OT dice: **cuando este comando llegue a ese dispositivo, avíseme**. **+ Nueva regla →
regla de OT** (en la tarjeta *Sus reglas* o en la parte superior de la página) abre el cuadro de diálogo descrito en
[Sus propias reglas](detection-rules.md#sus-propias-reglas-reglas-de-ti-y-reglas-de-ot), con una plantilla para cada caso
habitual y una vista previa de cuántas veces se habría activado la regla.

| Campo | Significado |
|---|---|
| Nombre | Se muestra en la alerta: `Stop commands to line 1: HMI sent PLC stop (0x29) to PLC Line 1 (s7)`. |
| Protocolo | un protocolo (Modbus, Siemens S7, S7comm-plus, EtherNet/IP, DNP3, BACnet, OPC UA, IEC 104, IEC 61850 MMS / GOOSE / Sampled Values, PROFINET IO / DCP, CODESYS, o *cualquier TLS* y las variantes protegidas) o cualquiera. |
| Qué | **cualquier comunicación** (también cifrada: vea más abajo), **cualquier comando de control** (parada, arranque, descarga, reinicio, operate), **cualquier escritura** (registros, bobinas, variables, consignas) y/o **funciones cuyo nombre contenga** palabras que usted escriba (`PLC stop`, `write single register`, `0x29`, `restart`). Basta con que coincida cualquiera de ellas. El formulario ofrece las funciones realmente vistas en su red. |
| Destinos | solo cuando el dispositivo receptor es uno de estos: dispositivos, tipos de dispositivo, etiquetas, redes (la dirección que tiene ahora, IPv4 o IPv6), un nivel Purdue, un valor de «Zona / celda» del registro o un sitio. Vacío = cualquier dispositivo. |
| Remitentes permitidos | nunca para estos remitentes (las mismas opciones que Destinos): su **estación de ingeniería**, por ejemplo. |
| Puntuación / intervalo | la puntuación que recibe la alerta (1-100; se genera aunque quede por debajo del mínimo global, porque usted la pidió) y como máximo una alerta por remitente, destino y protocolo en estos minutos. |

Empiece por una ya preparada («Siemens S7: parada de la CPU», «Modbus: cualquier escritura», «DNP3: reinicio», «BACnet:
reinicializar dispositivo», «IEC 61850: operate or select», «OPC UA: cualquier escritura o llamada a método», «PROFINET:
device renamed, re-addressed or factory reset»…) y ajústela. Como las llamadas a métodos de OPC UA se cuentan como
escrituras, «cualquier escritura» también las cubre; una llamada a método puede hacer cualquier cosa, desde «arrancar la
línea» hasta «devolver una lista», así que DENIS no la llama comando de control, y un administrador que sepa qué métodos
importan usa una regla de OT. Las reglas de OT también funcionan durante el periodo de aprendizaje. Están en pie de igualdad
con las reglas integradas: el *peso* de `ot_command_watch` las escala o las desactiva todas, y sus alertas llevan los mismos
consejos y van a los mismos canales. Una regla de OT coincide con lo que DENIS decodifica de la línea (vea *Qué reconoce*);
**cualquier comunicación** no necesita decodificar el contenido (sección siguiente), pero sigue necesitando un mensaje que
DENIS pueda delimitar (un segmento que no sepa interpretar no produce nada).

## Tráfico cifrado: quién habla con quién sigue siendo visible

Cuando un protocolo está cifrado (OPC UA sobre TLS, Modbus/TCP Security, IEC 104 o DNP3 sobre TLS, MQTT sobre TLS, o TLS
simple hacia el puerto web o de gestión de un controlador) DENIS no puede leer lo que se dice, pero las cabeceras van en
claro, y para la seguridad OT eso a menudo basta: **un dispositivo que nunca debería hablar con un cliente, y lo hace, es el
problema, diga lo que diga.**

DENIS ve, entre dos dispositivos locales, sin leer ningún contenido:

* **que se hablan**, por qué puerto, en qué dirección (quién abrió la sesión), cuántos paquetes y bytes, y cuándo;
* el **protocolo**, cuando un puerto protegido con TLS lo nombra: `opcua-tls` (4843), `modbus-tls` (802), `iec104-tls`
  (19998), `dnp3-tls` (19999), `mqtt-tls` (8883), o simplemente `tls` en cualquier otro puerto;
* del **establecimiento de conexión TLS**: la versión del protocolo (de la 1.0 a la 1.3: conviene saber que un controlador
  sigue en TLS 1.0) y el **nombre del servidor** que pidió el cliente (SNI). Aparecen en la columna *comandos vistos* de la
  pestaña OT, por ejemplo `TLS 1.3 handshake (server name plc1.plant.local)`.

### Qué oculta realmente cada tipo de protección

* **OPC UA (`opc.tcp`, puerto 4840).** Decide el *modo* de seguridad. Con **None**, los servicios se pueden leer. Con **Sign**,
  los mensajes van firmados pero **no cifrados**, así que DENIS los lee exactamente como con None (Sign no es «cifrado»). Con
  **Sign & Encrypt**, DENIS ve la conexión, la política de seguridad (nombrada en el mensaje de apertura del canal, por ejemplo
  `Basic256Sha256`), los tamaños y recuentos de mensajes, pero **no si un mensaje lee o escribe**: esos mensajes se listan como
  `encrypted or unrecognised message` y no cuentan como ninguna de las dos cosas. DENIS solo llama lectura o escritura a un
  mensaje cuando toda la cabecera de petición que le sigue también se analiza con valores verosímiles, así que unos bytes
  cifrados nunca se toman por una escritura. Sobre TLS (puerto 4843) solo se ven la versión de TLS y el nombre del servidor,
  como arriba.
* **S7comm-plus.** El firmware antiguo de S7-1200/1500 y las versiones de TIA Portal anteriores a la V17 usan protección de
  integridad, que **no** es cifrado: las lecturas y escrituras son visibles. Con la «comunicación PG/HMI segura» (TIA Portal V17
  y posteriores) la sesión cambia a TLS tras el establecimiento: DENIS muestra quién habla con qué PLC (`s7plus-tls`) y la
  versión de TLS, **no lo que se dice**.
* **IEC 61850 MMS** sobre TLS (puerto 3782, IEC 62351-4) se muestra como `mms-tls`: la ruta, no el contenido. GOOSE y Sampled
  Values con seguridad IEC 62351-6 se siguen reconociendo como publicadores; sus datos de autenticación no se comprueban.
* **CODESYS** V3 tiene una variante cifrada; DENIS puede reconocer que el canal es CODESYS y (cuando lo está) cifrado, nada más.

Estas rutas alimentan las mismas reglas que las decodificadas: `ot_new_conversation` alerta cuando aparece una ruta que nunca
existió (con el motivo «el contenido está cifrado: DENIS ve quién habla con quién, no lo que se dice», y sin la deducción por
«solo tráfico de establecimiento»), y la **matriz OT** las lista. El TLS entre dos máquinas corrientes (dos PC de oficina)
**no** se registra: solo las rutas en las que interviene un dispositivo industrial o un puerto industrial conocido. El TLS
simple en un puerto que no usa ningún protocolo industrial (8443, por ejemplo) cuenta como conversación industrial solo cuando
uno de los dos dispositivos tiene evidencia industrial propia (un protocolo industrial decodificado o un tipo de dispositivo
industrial; no basta un nombre de fabricante), y entonces se muestra como *TLS (no identificado como industrial)*. Una ruta
nunca marca por sí sola un dispositivo como industrial.

### Una lista de permitidos: solo estos dispositivos pueden hablar con él

La regla más fuerte para la OT cifrada no trata del contenido sino de **quién**. Añada una regla de OT (*Reglas* → *Nueva regla
de OT*, o empiece desde **Only these devices may talk to it**), marque **cualquier comunicación**, fije como **destinos** el
controlador y como **remitentes permitidos** los dispositivos que deben hablar con él (la HMI, la estación de ingeniería).
Cualquier otro dispositivo que hable con ese controlador, por cualquier protocolo, cifrado o no, genera la alerta
`ot_command_watch` con el nombre de la regla, el remitente, el destino y «comunicación» o «comunicación cifrada». Se activa
desde el primer minuto, mientras todo lo demás aún está aprendiendo. Indique un protocolo (por ejemplo *OPC UA (TLS)*) para
acotarla, o deje *cualquier protocolo*.

Para esto el puerto espejo tiene que transportar el tráfico entre los dispositivos (el mismo requisito que para todo en el
modo OT).

## Probarlo sin una planta

* **`denis replay capture.pcap`** pasa cualquier captura de paquetes Ethernet por los mismos decodificadores,
  inventario y reglas para conversaciones industriales que usa el recolector en vivo e imprime los dispositivos, las
  conversaciones (con las funciones usadas) y las alertas. Las reglas para el resto del tráfico (conexiones a
  Internet, escaneos) no se ejecutan sobre un archivo, así que una lista de alertas vacía no dice nada de ese tráfico.
  Un archivo cortado o dañado se lee hasta ese punto, y la salida lo dice. No se guarda nada. `--subnet` acota qué
  cuenta como local; `--learning-secs` fija cuánto tiempo se aceptan en silencio las rutas nuevas (0 de forma
  predeterminada, así que cada ruta nueva alerta).
* **La comprobación de muestras** (un script del propio conjunto de pruebas del proyecto, que no forma parte del paquete de la
  versión) descarga capturas reales de las colecciones públicas [ICS-pcap](https://github.com/automayt/ICS-pcap) e ITI
  ICS-Security-Tools (Modbus, Siemens S7 y S7comm-plus, IEC 61850 MMS y GOOSE, PROFINET, IEC 104, BACnet, cambio de firmware por
  EtherNet/IP…) y comprueba que DENIS encuentra lo que se sabe que contiene cada una, y genera una captura de tráfico cifrado a
  partir de establecimientos de conexión reales de OpenSSL. También comprueba OPC UA contra el tráfico de la pila de código
  abierto `asyncua` (una sesión en cada uno de los modos None, Sign y Sign & Encrypt, con una lectura, una escritura y una
  llamada a método; se omite con un aviso cuando `asyncua` no está instalado). Se ejecuta antes de cada versión. Puede obtener el
  mismo efecto con `denis replay` sobre cualquier captura que tenga.
* Para un banco de pruebas *en vivo* hay simuladores de código abierto (por ejemplo Conpot, un honeypot de ICS que habla Modbus,
  S7 y BACnet, y OpenPLC, un PLC por software con servidores Modbus, DNP3 y EtherNet/IP); ejecute uno en una máquina virtual,
  ponga DENIS en el espejo de su switch virtual y apunte un cliente hacia él. DENIS no se ha ejecutado aquí contra ellos; las
  capturas anteriores son con lo que se ha comprobado.

## Límites que conviene conocer

* La decodificación es **superficial a propósito**: lo suficiente para decir *qué protocolo, quién es el servidor, si es una
  lectura, una escritura o un cambio de estado*, y en Modbus a qué registros se dirige una escritura. No decodifica variables ni
  valores, así que no puede decir *qué* se escribió.
* **Que no haya una alerta no demuestra que no se enviara ningún comando.** DENIS decodifica **por segmento TCP**, con una
  ayuda pequeña y acotada para los mensajes que no caben en un segmento; **no** reensambla flujos TCP. Exactamente qué está
  cubierto:
  * **Varios mensajes en un segmento** (Modbus/TCP, S7comm y los demás protocolos ISO-on-TCP, EtherNet/IP, DNP3, IEC 104, OPC
    UA, MQTT): se lee cada mensaje completo, hasta 4096 por segmento, y el segmento se notifica como el mensaje más fuerte que
    contenga (control, después escritura, después lectura). Un mensaje inofensivo delante de un comando no lo oculta.
  * **Un mensaje dividido entre dos o más segmentos**: se retiene un mensaje incompleto por dirección de una conexión (como
    máximo 4 KB, durante como máximo 30 s, en como máximo 1024 conexiones, primero en salir el menos usado recientemente) y lo
    completa el **siguiente segmento en secuencia**. Se ve un comando cortado en cualquier byte, incluida la cabecera. Todo lo
    que llegue desordenado, con un hueco, solapado o pasado el plazo descarta lo retenido y se cuenta (`reassembly gap`): DENIS
    nunca reordena segmentos. Estos contadores están en `/metrics` (`denis_ot_stream_*`, `denis_ot_conversations_dropped_total`)
    y Estado avisa cuando hubo que olvidar estados de conexión, un segmento contenía más mensajes de los que se leen o se
    perdieron mil continuaciones. Un mensaje de más de 4 KB no se clasifica (OPC UA sí, por su primer 1 KB); los bytes que
    siguen se saltan para encontrar el mensaje siguiente.
  * Una captura que empiece **a mitad de un flujo** retoma el flujo en el primer segmento que empiece con una cabecera válida.
  * Un segmento **duplicado exacto** (una retransmisión, o una copia SPAN doble) no se cuenta dos veces.
  * **Un mensaje enviado en piezas COTP** (TPDU de datos ISO-on-TCP con el bit de fin de transmisión en cero: un mensaje S7comm
    o MMS grande) se compone a partir de sus piezas, en orden, hasta 4 KB, y se decodifica cuando llega la última pieza. Un
    mensaje que supere los 4 KB se descarta junto con sus piezas restantes (contado como demasiado largo para leerlo).
  * **Un mensaje DNP3 sobre varias tramas de enlace** (transporte de FIR a FIN) se compone de la misma forma: el código de
    función se lee de los datos de aplicación unidos, así que un comando cuyo código de función esté en la segunda trama, o
    después de una primera trama que solo contenga el byte de transporte, se sigue viendo, y las tramas de continuación no se
    cuentan como mensajes aparte. Las tramas fuera de la secuencia de transporte se leen a la antigua (como «fragmento de
    continuación»).
  * **Varias tramas DNP3 en un datagrama UDP** se leen todas (se notifica la más fuerte). Los demás protocolos UDP llevan
    exactamente un mensaje por datagrama, y solo se lee ese.
  * **Un mensaje cortado por fragmentación IP** (desde la 4.1.2) se vuelve a ensamblar, igual en IPv4 e IPv6, en
    cualquier orden de los fragmentos, cuando el datagrama va a un puerto industrial o viene de él (los puertos de la
    tabla anterior); el resto del tráfico nunca se reensambla, y los paquetes sin fragmentar siguen el mismo camino
    que antes. Límites estrictos, por hilo de captura: como máximo 64 datagramas componiéndose a la vez y 16 por
    dirección de origen (pasado eso, se descarta el más antiguo), 1 MB de búferes en total y 256 KB por dirección IP
    de origen (desde la 4.1.3; un origen que supere su cuota expulsa primero sus propios datagramas más antiguos), 64
    fragmentos y 65 535 bytes por datagrama, y 5 segundos desde el primer fragmento hasta el último. **Los fragmentos
    que sobrescriben bytes ya recibidos con otros bytes** (las evasiones por solapamiento y teardrop), o dos finales
    distintos de un mismo datagrama, descartan el datagrama entero y sus fragmentos restantes se ignoran: DENIS nunca
    adivina qué copia creerá el dispositivo. Una repetición exacta de un fragmento se acepta. **Los fragmentos
    diminutos** se rechazan: un primer fragmento sin la cabecera TCP o UDP completa, o un fragmento que no sea el
    último con menos de 48 bytes. Cuando se acaba el espacio, los datagramas cuyo primer fragmento no ha llegado se
    van antes que uno industrial, y otro tráfico nunca expulsa uno. Desde la 4.1.3: un datagrama **UDP** reensamblado
    se lee solo hasta su campo de longitud UDP, como lo lee el dispositivo receptor (los bytes posteriores se ignoran;
    una longitud UDP menor de 8 o que sobrepase el datagrama lo descarta, `malformed`). La **suma de verificación**
    TCP o UDP de un datagrama reensamblado se comprueba sobre la pseudocabecera IPv4 o IPv6; una incorrecta **no**
    detiene la decodificación (un dispositivo cuya pila no verifique las sumas ejecuta ese comando), se cuenta
    (`denis_ot_checksum_mismatch_total{reassembled="true"}`) y se muestra en el aviso de Estado. El **mismo datagrama
    visto dos veces** (mismas direcciones, protocolo, identificación IP y bytes en 5 segundos) con otra MAC de origen,
    como lo entrega un espejo que ve los dos lados de un router, se decodifica una vez
    (`denis_ot_fragments_duplicate_total`); una repetición exacta con la misma MAC de origen se decodifica otra vez.
    Los contadores están en `/metrics` (`denis_ot_fragments_reassembled_total`,
    `denis_ot_fragments_dropped_total{reason="timeout|limit|overlap|oversize|tiny|malformed|truncated"}`) y cuentan
    solo los datagramas cuyos puertos son industriales; Estado avisa en el primer datagrama solapado, diminuto,
    demasiado grande o expulsado, en el primero con una suma incorrecta, o tras cien incompletos. Límites conocidos:
    la cuota de memoria es por dirección IP de origen, así que un remitente que use muchas direcciones locales sigue
    obteniendo muchas cuotas, y pasado el límite de 1 MB se expulsa el datagrama abierto más antiguo de cualquier
    origen (contado como `limit` y avisado); una copia de un datagrama desde otra MAC no se distingue de la copia de
    un router (se cuenta como duplicado, no se decodifica).
  * **No cubierto**: la fragmentación interna de los protocolos por encima de estas capas (los mensajes de varios fragmentos de
    S7comm-plus y OPC UA se clasifican por su primer fragmento); HART-IP y CODESYS (solo se nombran); nada cifrado. Un
    dispositivo en la red de la celda puede usar cualquiera de estas cosas a propósito, y una tarjeta de captura con GRO/LRO
    activados une tramas por sí sola. **Desactive GRO/LRO en la interfaz de captura**: vea
    [Despliegue, descarga de recepción](deployment.md#descarga-de-recepción-grolro-en-la-interfaz-de-captura) para saber cómo,
    cómo mantenerlo tras un reinicio y el aviso de Estado que indica cuándo sigue activado.
  * **Ninguna comprobación de suma de verificación, CRC o validez TCP detiene la decodificación**, así que una trama falsificada
    o corrupta se lee como una real (una trama falsificada puede iniciar el intervalo de repetición de 10 minutos de
    `ot_control_command`). Las sumas de verificación TCP/UDP solo se cuentan (`denis_ot_checksum_mismatch_total`,
    `reassembled="false"` para los paquetes sin fragmentar, cuya suma la descarga y la coalescencia de recepción del equipo que
    captura pueden dejar sin terminar; `"true"` para los reensamblados).
  * Los canales cifrados u opacos (TLS, Sign & Encrypt, S7comm-plus con TLS) muestran solo la conexión, nunca los comandos.
  * Los recuentos son «mensajes vistos», no totales. S7comm-plus y MMS aceptan también un segmento que empiece sin la cabecera
    ISO-on-TCP habitual (continuación COTP sin cabecera); el S7comm clásico **no** tiene esa tolerancia (una cabecera TPKT sola
    seguida del resto en el segmento siguiente la resuelve la retención anterior).
* Las lecturas, escrituras y llamadas a métodos de OPC UA se decodifican solo cuando el canal es None o Sign; con Sign & Encrypt
  no son visibles (vea *Tráfico cifrado*). Un mensaje que abarque varios fragmentos se cuenta como un «fragmento de mensaje».
  OPC UA PubSub, las correspondencias con HTTPS y WebSocket y OPC Classic (DCOM) no se decodifican. Con Reverse Connect (el
  servidor llama al cliente), la dirección se toma del tipo de mensaje.
* S7comm-plus se distingue del S7comm clásico, pero la parada/arranque de la CPU y la descarga del programa no se notifican como
  comandos de control, y las sesiones protegidas con TLS se muestran solo como rutas. Siemens no publica ninguna especificación,
  así que el decodificador solo notifica lo que ha verificado contra grabaciones y en otro caso dice «no reconocido».
* IEC 61850 GOOSE y Sampled Values: solo publicadores y sus bloques de control, y solo cuando el espejo transporta el bus de
  estación (GOOSE) o el bus de proceso (Sampled Values): vea *Tráfico de capa 2*. DENIS no sigue los números de estado ni de
  secuencia, así que no detecta GOOSE reproducidos; sí informa de un mismo bloque de control publicado desde dos direcciones de
  origen (`ot_goose_conflict`). R-GOOSE / R-SV (sobre UDP) y las tramas etiquetadas con HSR no se decodifican.
* PROFINET: se decodifican la gestión de conexiones, las lecturas y escrituras de registros, DCP Set y la identidad I&M. Los
  datos cíclicos en tiempo real y las alarmas **no** se notifican (no añadirían nada que el establecimiento de la conexión no
  diga ya).
* CODESYS solo se identifica (vea *Qué reconoce*).
* Los protocolos industriales cifrados (OPC UA con Sign & Encrypt, S7comm-plus con TLS, cualquier cosa en TLS) se muestran como
  **rutas** (quién habla con quién, cuánto, la versión de TLS y el nombre del servidor), nunca como comandos: vea *Tráfico
  cifrado*. Los conjuntos de cifrado, los certificados y los patrones temporales del tráfico no se analizan.
* Tras una actualización que enseñe a DENIS a decodificar más de un protocolo (por ejemplo las lecturas y escrituras de OPC UA, o
  S7comm-plus), las rutas que descubra ahora se aprenden en silencio durante un periodo de aprendizaje, de modo que la propia
  actualización no genera alertas. Los comandos de control nunca se retienen por esto. Tras actualizar un recolector remoto, lo
  mismo se aplica a las rutas que notifica por primera vez.
* IPv4 y (con `--ipv6`) IPv6; la capa de tiempo real de PROFINET y EtherCAT no se analizan.
* Lo que no sea visible en el puerto espejo no se ve. Verifique que el puerto transporta realmente el tráfico que le interesa (la
  pestaña **OT** debería mostrar los controladores esperados en unos minutos).
* DENIS es una herramienta de **supervisión**. Nunca envía comandos a los controladores y, de forma predeterminada, nunca bloquea
  nada por sí solo (un administrador puede, opcionalmente, desactivar un puerto de switch desde él; vea
  [Desactivar un puerto](switches.md#desactivar-un-puerto); la aplicación automática de medidas es un interruptor aparte,
  experimental y desactivado de forma predeterminada, vea [Medidas de aplicación](enforcement.md)).

## Importación SCL (archivo de ingeniería IEC 61850)

Una subestación IEC 61850 se describe con un **archivo SCL** de la herramienta de ingeniería (un SCD para toda la estación, o un
CID, ICD o IID para un IED). Nombra cada IED, dónde se sitúa cada uno en la red y qué bloques de control GOOSE, Sampled Values y
de informes está diseñado para publicar. DENIS puede importarlo y usarlo como **contexto**: muestra cuáles de los dispositivos que
ha observado están en el archivo y cuáles no, y qué IED definidos no ha visto. **No** genera ninguna alerta a partir del archivo
ni bloquea nada. (Una regla de lista de permitidos basada en él, «GOOSE desde un origen que no está en el archivo», es un posible
paso posterior.)

**Importar.** En la pestaña **OT**, en *Archivo de ingeniería (IEC 61850 SCL)*, elija el archivo y pulse *Importar archivo SCL*.
Solo un administrador puede importar o eliminar. Cada sitio (la consola local y el sitio de cada recolector remoto) tiene su
propia importación, y volver a importar **sustituye** la anterior de ese sitio. *Eliminar la importación* la quita. Cada
importación y eliminación se escribe en el registro de auditoría con quién la hizo, el SHA-256 del archivo y los recuentos, nunca
el contenido del archivo. El archivo en sí no se guarda: solo el contexto extraído.

**Qué se lee.**

| Del archivo | Se usa para |
|---|---|
| cada IED: nombre, tipo, fabricante, versión de configuración | la lista de IED definidos; se muestra en la fila y el panel del dispositivo como *Definido en el SCL* |
| la dirección del IED en la sección `Communication` (IP, subred, puerta de enlace y su MAC cuando el archivo la da) | asociar un IED con un dispositivo descubierto |
| cada bloque de control GOOSE: nombre, conjunto de datos, `confRev`, identificador GOOSE y la dirección `GSE` (MAC multidifusión, APPID, identificador y prioridad de VLAN) | saber si un publicador observado está definido; la referencia del bloque de control se compone como la lleva la línea (`<IED name><LDevice inst>/LLN0$GO$<name>`, o el `ldName` del dispositivo lógico) |
| cada bloque de control de Sampled Values: nombre, `smvID`, conjunto de datos, `confRev`, frecuencia de muestreo y la dirección `SMV` | lo mismo para los flujos de Sampled Values |
| los bloques de control de informes y si un punto de acceso contiene un `Server` | el número de bloques de informes, y qué IED son servidores MMS |

**Qué nunca se lee ni se guarda.** Valores de ningún tipo (`Val`, así que ningún ajuste, consigna ni valor de atributo de datos),
las plantillas de tipos de datos, los miembros de los conjuntos de datos, la sección de la subestación y nada de una extensión
privada de un fabricante. Esas partes del archivo solo se comprueban en cuanto a que estén bien formadas y se descartan.

**Qué muestra la pestaña OT tras una importación.**

* La lista de IED definidos, con el dispositivo descubierto con el que se asoció cada uno (por dirección IP, o por MAC cuando el
  archivo da la MAC propia del IED). Un dispositivo asociado muestra además *Definido en el SCL: nombre del IED, fabricante, bloques
  de control* en la tabla de dispositivos OT y en su panel de detalle.
* **Publicadores y servidores observados: en el SCL o no.** Una fila por dispositivo y protocolo (GOOSE, Sampled Values, servidor
  MMS): *en el SCL*, *en parte en el SCL* (algunos de los bloques de control vistos están definidos, otros no) o *no está en el
  SCL*. Un publicador GOOSE o Sampled Values se juzga por el bloque de control que publica (el `gocbRef` o `svID` visto en la
  línea), así que un dispositivo que publique un bloque que el archivo no tiene *no está en el SCL* aunque su dirección coincida
  con un IED. Los detalles dicen además cuándo el APPID de un bloque, o su revisión de configuración, difiere del archivo (una
  revisión cambiada significa que el publicador se reconfiguró desde que se hizo el archivo). Un servidor MMS se juzga por su
  dirección.
* **Esperados en el SCL pero no vistos**: los IED que el archivo define para publicar o servir algo que DENIS no ha observado en
  este sitio, con lo que faltaba y si hay en la red un dispositivo con esa dirección.

**Límites que conviene conocer.**

* Este es un archivo que usted proporciona, no algo que DENIS verifique. Si el archivo está desactualizado, los dispositivos
  aparecerán correctamente como «no está en el SCL». Un dispositivo listado como *no está en el SCL* es una pregunta que hacerse, no
  un hallazgo.
* Sampled Values solo se decodifica cuando está activado (Ajustes, Captura, Interfaz de red, Avanzado), y el puerto espejo debe
  transportar el segmento: un IED listado como no visto puede estar simplemente en un segmento que el espejo no cubre.
* La dirección multidifusión de un elemento `GSE` o `SMV` es el *destino*. DENIS no registra el destino de una trama, así que la MAC
  definida se guarda y se muestra como referencia, pero un publicador se asocia por la referencia de su bloque de control y su
  propia dirección, no por la MAC multidifusión.
* El lector es deliberadamente estricto: solo UTF-8, como máximo 5 MB; un archivo con un `DOCTYPE` o cualquier declaración de
  entidad se rechaza (esto cierra los ataques de entidades externas y de «mil millones de risas»), igual que los archivos anidados a
  más de 64 niveles, con más de 400 000 elementos, más de 64 atributos en un elemento, más de 1000 IED o más de 4000 bloques de
  control de un mismo tipo. El archivo debe estar en el espacio de nombres SCL de IEC 61850 (`http://www.iec.ch/61850/2003/SCL`).
  Los elementos de otros espacios de nombres (extensiones de fabricantes) se saltan. Un archivo rechazado no cambia nada, y se
  muestra el motivo.
* Qué se validó: el analizador contra archivos pequeños escritos a mano que siguen la estructura del esquema público IEC 61850-6, y
  la forma de la referencia de bloque de control GOOSE contra las grabaciones GOOSE que ya usa la sección OT. **No** se ha probado
  contra archivos SCD reales de todas las herramientas de ingeniería; merece la pena informar de un archivo que DENIS lea de forma
  distinta a como lo lee su herramienta. Las notas que DENIS imprime sobre un archivo (duplicados, una dirección que no es una
  dirección, una dirección para un bloque de control que el IED no tiene) se muestran bajo la importación.

<!-- source-sha256: df92a41289c13ec91dff521ce06ff5041fcbb7ac7c372cb3c41df57cb45f6ae7 -->
