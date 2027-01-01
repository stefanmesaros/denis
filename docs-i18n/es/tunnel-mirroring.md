# Espejado a través de VLAN y túneles (RSPAN, ERSPAN, VXLAN)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/tunnel-mirroring.md).*

DENIS aprende lo que hay en una red a partir de las tramas que ve. La forma más sencilla de mostrarle el tráfico de un
switch es un puerto espejo (SPAN) local conectado a una tarjeta de red sobrante (`--mirror-iface`, o
Ajustes > Captura > Interfaz de red). Esta página trata de las otras formas en que un espejo llega a DENIS:

| Entrega | Qué recibe el recolector | Opción de DENIS |
| --- | --- | --- |
| Puerto SPAN local | las tramas espejadas, tal como eran | `--mirror-iface` |
| RSPAN | las tramas espejadas, transportadas en una VLAN dedicada (etiqueta 802.1Q) a través de los switches | `--mirror-iface` (nada más que activar) |
| ERSPAN | las tramas espejadas dentro de GRE/IP, encaminadas a la dirección IP del recolector | `--tunnel-mirror erspan` |
| AWS VPC Traffic Mirroring, Azure vTAP, otros espejos VXLAN | las tramas espejadas dentro de VXLAN (UDP 4789) | `--tunnel-mirror vxlan` |

Estado de esta función: nueva en la 4.1.0, **verificada solo con tramas construidas a mano y capturas de ejemplo
públicas, todavía no en switches ni espejos de la nube reales**. Vea «Verificado y no verificado» al final.

## RSPAN y tramas con etiqueta VLAN

RSPAN (Remote SPAN) copia el tráfico espejado a una VLAN especial que se transporta por los enlaces troncales hasta un
switch que tiene el recolector en uno de sus puertos. El recolector ve entonces tramas Ethernet corrientes, cada una
con una etiqueta 802.1Q cuyo identificador de VLAN es la VLAN de RSPAN (algunos diseños usan etiquetas exteriores 802.1ad
«QinQ», o dos etiquetas 802.1Q). DENIS no necesita activar nada para esto: la etiqueta se atraviesa al leer.

Lo que hace DENIS con las etiquetas:

- El filtro de captura del núcleo admite una trama ARP, IPv4, IPv6, DHCP, mDNS/SSDP, LLDP, CDP, PROFINET o GOOSE **sin
  etiqueta, con una etiqueta (802.1Q o 802.1ad) o con dos** allí donde admite la trama sin etiquetar. Una tercera
  etiqueta no se admite ni se decodifica.
- Todos los decodificadores (ARP, DHCP, mDNS, SSDP, firmas TCP, flujos, DNS pasivo, IPv6, LLDP/CDP, los protocolos
  industriales) leen la misma trama igual, lleve 0, 1 o 2 etiquetas.
- Desde la 4.1, DENIS **registra** el identificador de VLAN de una trama espejada (su etiqueta más exterior o, para una
  trama ERSPAN sin etiqueta propia, la VLAN de la cabecera ERSPAN) como **prueba** en el dispositivo («Visto en la VLAN
  10, 20 por eth1» en el panel del dispositivo). No cambia lo que *es* un dispositivo: un dispositivo sigue siendo su
  dirección MAC en un sitio, y una MAC vista en dos VLAN es **un solo dispositivo**, marcado como «varias VLAN:
  compruebe que es un solo dispositivo» (una puerta de enlace, un router o un switch de capa 3 nunca se marcan:
  tienen una interfaz en cada VLAN). De una trama con doble etiqueta solo se lee la exterior. Vea
  [qué se anota y qué no se combina](#las-vlan-en-la-41-qué-se-anota-y-qué-no-se-combina).
  (Los datos SNMP del switch siguen dando la VLAN de cada dispositivo, vea *Red → Equipos*.)

Linux frente a macOS y Windows: muchas tarjetas de red de Linux quitan la etiqueta 802.1Q exterior antes de que la trama
llegue a la biblioteca de captura, así que el filtro del núcleo ve una trama sin etiquetar. En macOS, con Npcap en Windows
y en tarjetas de Linux sin descarga de VLAN, la etiqueta se queda en los bytes y el EtherType exterior es 0x8100 (o
0x88a8). El filtro y el analizador de DENIS admiten ambos casos. Si quiere ver las etiquetas en Linux,
`ethtool -K <iface> rxvlan off` las deja en la trama. La decodificación no lo necesita, pero **registrar la VLAN sí**: si
su tarjeta de red quita la etiqueta antes de que la biblioteca de captura vea la trama, DENIS no ve ninguna VLAN, no
registra ninguna y juzga cada reclamación de dirección exactamente como antes de la 4.1 (la dirección segura). Que una
tarjeta y una versión de libpcap concretas entreguen la etiqueta depende del controlador; compruébelo en sus propios
equipos y desactive la descarga en la interfaz de captura si el panel del dispositivo no muestra ninguna VLAN aunque el
espejo las lleve.

### Las VLAN en la 4.1: qué se anota y qué no se combina

- **La misma dirección en dos VLAN.** ARP no cruza el límite de una VLAN, así que dos dispositivos que reclaman la misma
  dirección desde dos VLAN *distintas* suelen ser dos redes que usan el mismo rango privado, no un envenenamiento. DENIS
  sigue generando el conflicto (lo predeterminado, `alert`, sin cambiar la gravedad), pero lo dice en la alerta: «visto
  en VLAN distintas (10 y 20); normalmente reutilización de direcciones, no suplantación». El administrador puede elegir
  `quiet` (ajuste `cross_vlan_conflicts` de los ajustes de ruido, API
  `PUT /api/noise {"cross_vlan_conflicts": "quiet"}`): ese conflicto se guarda entonces en el flujo silencioso con el
  motivo `other_vlan`. **Nunca** es silencioso cuando la dirección reclamada es la de la puerta de enlace o quien reclama
  reclama tres direcciones o más, en cualquiera de los dos modos. Una trama sin VLAN visible cuenta como «la misma VLAN
  que cualquiera», así que una captura sin etiquetas se comporta exactamente como antes.
- **Espejos de redes separadas (4.3).** Dos interfaces espejo de un mismo DENIS que llevan dos redes distintas pueden
  usar ambas la VLAN 10. De forma predeterminada, todas las interfaces son una sola red (un espejo y la interfaz
  principal suelen ver la misma), así que la misma dirección en la VLAN 10 de ambas es un conflicto simple, como antes.
  Coloque las interfaces en redes separadas (`PUT /api/interfaces/capture/l2-domains`, p. ej.
  `{"networks": {"eth1": "Plant A", "eth2": "Plant B"}}`) y DENIS las trata como dos redes: la alerta dice «visto en dos
  redes distintas (VLAN 10 de Plant A y VLAN 10 de Plant B)», se aplica la misma elección `quiet` y, dentro de una red,
  una trama sin etiquetar sigue contando como «la misma VLAN que cualquiera».
- **No se combina, no se adivina.** Mientras dos VLAN reclaman una dirección, un resultado que solo nombra un
  dispositivo por su dirección (un escaneo de puertos, un banner, un sondeo de servicio) se omite y se cuenta
  (`denis_identity_ambiguous_ip_skips_total`) en lugar de atribuirse a uno de los dos dispositivos. El índice de
  direcciones conserva al primer titular; la ambigüedad termina una hora después de la última reclamación entre VLAN.
- **Un punto de captura enrutado.** Un espejo de un enlace entre router y cortafuegos lleva los paquetes salientes de
  todos los hosts con la MAC del *router*. Antes de la 4.1 eso hacía que el router «reclamara» la dirección de cada host
  y generaba `arp_conflict` nombrando al router. La dirección de origen de un paquete saliente ahora solo vincula una
  dirección que nadie tiene, nunca genera un conflicto, y un dispositivo cuyos paquetes llevan ocho o más direcciones de
  origen distintas en diez minutos se trata como un reenviador: no se le vincula nada. **Límite:** un host que solo
  suplanta direcciones de origen en el tráfico saliente ya no se notifica por esa vía (su propia reclamación ARP sí).
- **No en la 4.1:** espacios de direcciones (VRF), un dominio L2 como parte de la identidad de un dispositivo, dividir una
  MAC en dos dispositivos, la etiqueta interior de una trama con doble etiqueta, orígenes por sesión de túnel. Una
  dirección MAC que comparten dos equipos clonados sigue siendo un solo dispositivo (marcado, no dividido).

### No solape sus espejos

Cada fuente de captura (la interfaz principal, cada `--mirror-iface`) cuenta su propio tráfico y los recuentos se
**suman**. Dos fuentes que ven los mismos paquetes (una sesión de switch espejada a dos tarjetas, un TAP y un SPAN del
mismo enlace, un ERSPAN entregado en dos interfaces) cuentan por tanto cada byte dos veces. De forma predeterminada
DENIS no elimina los duplicados ([Paquetes duplicados de un espejo](deployment.md#paquetes-duplicados-de-un-espejo)
puede hacerlo, por interfaz y entre interfaces). Estima el solapamiento: cuando las mayores conversaciones de dos
fuentes coinciden en bytes (dentro
de un 10 %) en tres ventanas de diez segundos seguidas, Estado dice que las fuentes de captura eth0 y eth1 parecen ver el
mismo tráfico y que los volúmenes de tráfico se cuentan dos veces, y `denis_capture_source_overlap_ratio{a,b}` muestra la
proporción. Un TAP que da cada sentido en su propia interfaz no lo provoca (cada sentido existe solo en una fuente).
La mejor solución está en el switch: espejar cada enlace una sola vez. La estimación es aproximada (las 2000
conversaciones más
grandes por ventana, ventanas sin alinear): una pista, nunca una corrección.

El filtro es la misma expresión tres veces: para una trama sin etiquetar, luego detrás de `vlan and` para una etiqueta y
luego detrás de un segundo `vlan and` para dos etiquetas. La palabra clave `vlan` de libpcap desplaza el desplazamiento de
todos los términos posteriores, y los desplazamientos se suman, así que las cláusulas con etiquetas son siempre los
últimos términos. Con la contabilidad de flujos activada (todas las interfaces espejo), el filtro admite además una trama
todavía etiquetada por su EtherType interior en desplazamientos fijos, sin la palabra clave `vlan`, de modo que una
captura cuyo controlador deja la etiqueta en la trama no depende de cómo trate libpcap `vlan` en Linux.

### Configurar RSPAN (Cisco Catalyst, IOS / IOS-XE)

Compruébelo con la documentación de su firmware; las órdenes difieren según el modelo y la versión (algunos switches
de acceso necesitan un puerto reflector).

En cada switch del camino (y en el de origen), defina la VLAN de RSPAN:

    vlan 999
     name RSPAN
     remote-span

En el switch de origen:

    monitor session 1 source interface Gi1/0/1 both
    monitor session 1 destination remote vlan 999

En el switch de destino (el que tiene la tarjeta de red de DENIS en el puerto Gi1/0/24):

    monitor session 1 source remote vlan 999
    monitor session 1 destination interface Gi1/0/24

Conecte Gi1/0/24 a la tarjeta de red indicada en `--mirror-iface`. La tarjeta no necesita dirección IP.

## Espejos entregados como paquetes IP (ERSPAN, VXLAN, Geneve, GRE)

Un switch puede espejar un puerto a un recolector que no está en el mismo cable: ERSPAN envuelve cada trama espejada
en un paquete GRE dirigido a la dirección IP del recolector. Las nubes hacen lo mismo con VXLAN (AWS VPC Traffic
Mirroring, Azure virtual network TAP). A DENIS le llega como tráfico IP corriente en una tarjeta de red normal. Con un
túnel activado, DENIS mira dentro de esos paquetes y analiza la trama **espejada** exactamente como si hubiera llegado de
un puerto espejo local.

Qué hace y qué no hace esto:

- El paquete exterior (de la loopback del switch al recolector, o de la interfaz de red de la nube al recolector)
  **nunca** se muestra al análisis. El switch y el recolector no se convierten en dispositivos y sus direcciones no
  aparecen en los registros de flujo. Los paquetes solo se cuentan (vea «Contadores»).
- Solo se decodifican las tramas que usted activa. Nada cambia en una captura que no pida túneles, y el filtro de captura
  del núcleo solo se amplía para los tipos que active.
- Un solo nivel de túnel. Una trama espejada que sea a su vez uno de estos túneles (una red superpuesta transportada
  dentro de un espejo) se descarta y se cuenta como `nested`.
- El identificador de VLAN de la trama espejada (ERSPAN lo lleva en su cabecera) se registra como prueba en el
  dispositivo cuando la trama interior no tiene etiqueta propia (vea arriba); el id de sesión de ERSPAN es solo una
  etiqueta de contador.

### Activarlo

En la línea de órdenes, en `run` y en `agent`:

    denis run --iface eth0 --tunnel-mirror erspan
    denis run --iface eth0 --tunnel-mirror erspan,vxlan --flows

`--tunnel-mirror` admite una lista separada por comas. `--erspan` es una abreviatura oculta de `--tunnel-mirror erspan`;
use la lista en la documentación y en los scripts.

| Valor | Decodifica | Término que se añade al filtro del núcleo |
| --- | --- | --- |
| `erspan` | protocolo GRE 0x88BE (ERSPAN Type II) y 0x22EB (ERSPAN Type III) | `ip proto 47` (e `ip6 proto 47` con `--ipv6`) |
| `gre` | protocolo GRE 0x6558 (puente Ethernet transparente, como lo envían `gretap` de Linux y Open vSwitch) | `ip proto 47` |
| `vxlan` | puerto UDP 4789 (RFC 7348) | `ip and udp dst port 4789` (y la forma `ip6`) |
| `geneve` | puerto UDP 6081 (RFC 8926) | `ip and udp dst port 6081` (y la forma `ip6`) |

Listas de permitidos opcionales:

- `--erspan-session <ID>` (repetible, 0-1023): solo se analizan las sesiones de espejo con estos ids de sesión ERSPAN.
  Todo lo demás se descarta y se cuenta como `filtered`.
- `--tunnel-vni <VNI>` (repetible, 0-16777215): lo mismo para los identificadores de red de VXLAN y Geneve.
- `--tunnel-source <IP or CIDR>` (repetible): solo se desempaquetan los paquetes de túnel cuya dirección de origen
  exterior está en la lista (la dirección de origen ERSPAN del switch, la interfaz de la nube); un paquete de otro
  origen se cuenta como `source` y se analiza como el paquete corriente que es, así que aparece como una conexión del
  dispositivo que lo envió (desde la 4.10.1; antes se omitía).
- `--tunnel-dest <IP or CIDR>` (repetible, desde la 4.10.1): solo se desempaquetan los paquetes de túnel enviados a
  una dirección de la lista, normalmente la del propio recolector; los paquetes a otras direcciones son tráfico
  corriente. Póngalo cuando DENIS vea también los túneles de otros, por ejemplo en un puerto espejo.

**Un túnel no está autenticado.** Sin estas listas DENIS desempaqueta todos los paquetes GRE o VXLAN de los tipos
activados que ve su captura, sea cual sea la dirección a la que se envían, no solo los paquetes a la dirección del
recolector. Quien pueda hacer pasar un paquete así por delante de la captura puede inyectar tramas que DENIS analiza
como tráfico espejado: un dispositivo inventado, una respuesta ARP o DHCP falsificada. Estado se lo recuerda mientras
hay un túnel activado y no se ha puesto `--tunnel-source`. Un puerto espejo local tiene la misma confianza solo para
quienes pueden conectarse a la red supervisada. Ponga en `--tunnel-source` la dirección del emisor (un dispositivo de
la misma red puede falsificar una dirección, así que ponga también `--tunnel-dest`) y limite además con un cortafuegos
quién puede llegar al recolector (y, en una nube, con un grupo de seguridad o grupo de seguridad de red que permita
UDP 4789 solo desde el origen del espejo).

En `run`, **Ajustes > Captura > Interfaz de red > Avanzado > Túneles de espejo** activa y desactiva los mismos cuatro
tipos. Una elección guardada prevalece sobre la línea de órdenes (también un «ninguno» guardado); se aplica después de
reiniciar DENIS, como la elección de interfaz, porque el filtro del núcleo se construye al abrir la captura. Las
listas de permitidos de sesión, VNI, origen y destino solo existen en la línea de órdenes.

Los paquetes exteriores IPv6 solo se miran con `--ipv6`. Un túnel se decodifica en todas las interfaces de captura (la
principal y cada `--mirror-iface`); para que el tráfico espejado se contabilice como flujos o se decodifique como
protocolos industriales, la captura necesita el filtro amplio, como en cualquier espejo (`--flows`, una interfaz espejo o
`--profile ot`).

### Qué se acepta exactamente

Todo lo demás en estos protocolos se cuenta como descartado, nunca se adivina.

- **Exterior**: Ethernet (se atraviesan hasta dos etiquetas VLAN), luego IPv4, o IPv6 con `--ipv6` y sin ninguna cabecera
  de extensión salvo una de fragmento. Protocolo 47 (GRE) o UDP.
- **GRE** (RFC 2784 con los campos de clave y secuencia de RFC 2890): los campos de suma de comprobación, clave y
  secuencia se omiten según sus bits, y una suma de comprobación presente se verifica (una errónea se descarta como
  `checksum`; no se puede verificar en una captura recortada por la longitud de instantánea). El bit de enrutamiento, el
  de ruta de origen estricta, los bits de control de recursión y una versión GRE distinta de cero se rechazan
  (`unsupported`).
- **ERSPAN Type II** (protocolo GRE 0x88BE): una cabecera de 8 bytes cuyo campo de versión debe ser 1 (si no, `version`);
  se leen el id de sesión de 10 bits y el bit de truncado. Sigue la trama Ethernet espejada.
- **ERSPAN Type III** (protocolo GRE 0x22EB): una cabecera de 12 bytes cuyo campo de versión debe ser 2, el tipo de trama
  debe ser 0 (Ethernet; el tipo 2, un paquete IP sin cabecera Ethernet, es `unsupported`), una subcabecera de plataforma
  de 8 bytes cuando está puesto el bit O, y después la trama Ethernet. El sentido (entrada o salida) se lee pero no se
  usa.
- **ERSPAN «Type I»** (un paquete GRE con protocolo 0x88BE y sin ninguna cabecera ERSPAN) **no** se acepta: no se puede
  distinguir de una cabecera Type II mal formada, y no hay ninguna especificación a mano para comprobarlo.
- **GRE simple** (`gre`, protocolo 0x6558): la trama Ethernet va justo después de la cabecera GRE.
- **VXLAN**: byte de indicadores 0x08 (VNI válido), o 0x88 (con el bit de política de grupo); los bytes reservados se
  ignoran como exige RFC 7348; cualquier otra cosa (VXLAN-GPE, bits reservados de indicadores) es `unsupported`. La suma
  de comprobación UDP no se verifica (los emisores VXLAN suelen enviar 0).
- **Geneve**: versión 0, tipo de protocolo 0x6558, opciones omitidas según su longitud; una trama OAM o una con el bit de
  opciones críticas es `unsupported` (no se entiende su significado, así que la trama no se adivina).
- **Paquetes marcador de ERSPAN** (UDP 8880, primeros bytes 00 40 22 eb) que envía un switch Cisco Nexus junto a sus
  sesiones: llevan una marca de tiempo, no una trama espejada; se cuentan como `marker`. (Reconocido a partir de las dos
  capturas de Nexus de la wiki de Wireshark; la disposición de los campos no está documentada en ningún sitio que DENIS
  pudiera comprobar, así que solo se compara ese prefijo.)
- **Límites**: la trama espejada debe tener al menos 14 y como máximo 9216 bytes (`inner_size`); cada campo de
  longitud se comprueba contra el paquete y contra la longitud en el cable que informa la captura (una longitud que
  «miente» es `malformed`); un paquete exterior que sea un **fragmento** IP no se reensambla (`fragment`; los
  fragmentos posteriores de un datagrama no dicen qué llevan: con una lista de orígenes o destinos de las de arriba se omite todo fragmento
  GRE o UDP posterior desde y hacia direcciones de las listas; sin lista, solo los de un datagrama cuyo primer fragmento
  fue un paquete de túnel, y los demás se leen como tráfico normal (4.10.1)); no se
  reserva memoria por paquete.

### Contadores, Estado y métricas

`/metrics` (formato de exposición de Prometheus, como las demás métricas `denis_`):

| Métrica | Significado |
| --- | --- |
| `denis_tunnel_frames_total{kind}` | tramas espejadas desencapsuladas y analizadas; `kind` es `erspan2`, `erspan3`, `gre`, `vxlan`, `geneve` |
| `denis_tunnel_dropped_total{reason}` | paquetes de túnel omitidos: `fragment`, `malformed`, `unsupported`, `version`, `checksum`, `filtered`, `inner_size`, `nested`, `marker`; y `source`, que se cuenta aquí pero se analiza como un paquete corriente |
| `denis_tunnel_session_frames{kind,session}` | tramas por id de sesión ERSPAN o VNI de VXLAN/Geneve desde el arranque (se siguen como máximo 1024 sesiones; las demás no se listan) |
| `denis_tunnel_seen_while_off_total{kind}` | paquetes ERSPAN o VXLAN que llegaron mientras ese decodificador estaba desactivado |

La página Estado lo dice cuando llega tráfico de túnel al recolector mientras está desactivado (que llega tráfico
GRE/ERSPAN a este recolector pero su decodificación está desactivada ... `--tunnel-mirror erspan`), cuando una
proporción constante de los paquetes de túnel llega fragmentada (vea MTU más abajo) y cuando se desempaquetan túneles
de cualquier emisor.

`denis replay capture.pcap` decodifica todos los tipos de túnel que encuentre en un archivo de captura e imprime una
línea «mirror tunnels: N mirrored frames decoded, M tunnel packets skipped (...)». Una captura tomada con
`tcpdump -i eth0 -w erspan.pcap 'ip proto 47 or udp port 4789'` en el recolector se reproduce como la red espejada.

### Qué interfaz, y qué necesita el recolector

- El túnel va dirigido a una **dirección IP del recolector**. El origen del espejo debe poder enrutar hasta ella. Capture
  en la interfaz que tiene esa dirección: normalmente la misma tarjeta de red que `--iface`, una interfaz corriente, no un
  puerto espejo. No necesita modo promiscuo (los paquetes van dirigidos a ella); DENIS lo pide igualmente donde el
  controlador lo permite.
- El núcleo del recolector no escucha GRE ni VXLAN, así que responde a cada paquete con un ICMP «protocolo/puerto
  inalcanzable» al switch. La captura ocurre antes del cortafuegos, así que descartarlos no pierde nada y detiene las
  respuestas:

      iptables -I INPUT -p gre -j DROP
      iptables -I INPUT -p udp --dport 4789 -j DROP

- Una interfaz espejo sin dirección IP (`--mirror-iface`, para SPAN local) no puede recibir un túnel: use la interfaz que
  tiene la dirección.
- ERSPAN necesita el tráfico espejado de todas las sesiones que envía el switch (varias sesiones pueden ir a un
  recolector, distinguidas por el id de sesión y la dirección de origen).

### MTU y fragmentación

El túnel añade una cabecera a cada trama espejada: ERSPAN Type II son 20 (IPv4) + 8 (GRE con número de secuencia) + 8
(ERSPAN) = **36 bytes** sobre la trama Ethernet espejada, Type III 40 o 48, VXLAN 20 + 8 + 8 = 36 (50 con la cabecera
Ethernet exterior, la cifra que citan los fabricantes). Una trama espejada de 1514 bytes se convierte por tanto en un
paquete de unos 1550 bytes, que no cabe en un camino corriente de 1500 bytes. Lo que pasa entonces depende del emisor:
fragmenta el paquete exterior (DENIS **no reensambla** fragmentos, así que esas tramas se pierden y se cuentan como
`fragment`), o trunca la trama espejada (bit `T` de ERSPAN), o la descarta.

Arréglelo en el camino: suba la MTU entre el origen del espejo y el recolector al menos 60 bytes por encima de la mayor
trama espejada (tramas jumbo de 9000 bytes de extremo a extremo son la respuesta limpia), o diga al switch que
trunque las tramas espejadas donde pueda (muchos orígenes ERSPAN tienen un ajuste `mtu` o de truncado; las cabeceras son
lo que identifica un dispositivo). La propia captura conserva los primeros 1600 bytes de cada paquete; una trama
espejada mayor se analiza a partir de su primera parte y su longitud completa se sigue contando por las cabeceras
exteriores.

### Rendimiento

Cada byte espejado vuelve a llegar como bytes de túnel más unos 50 bytes por trama, en una tarjeta de red normal. Un
puerto de 10 Gbit/s espejado a una tarjeta de recolector de 1 Gbit/s pierde paquetes, y la pérdida es silenciosa en el
switch; DENIS muestra los descartes del núcleo en la página Estado. Mídalo con `examples/tunnel_decap_bench.rs`
(`cargo run --release --example tunnel_decap_bench`): desencapsular una trama cuesta un pequeño múltiplo de lo que cuesta
mirar una corriente. Es preferible espejar los puertos que necesita (enlaces ascendentes, puertos de servidores), no
todo, y usar la lista de sesiones permitidas cuando un switch envía varias sesiones a un recolector.

### Configurar el emisor

Compruebe cada ejemplo con la documentación de su firmware: la sintaxis difiere según versiones y modelos, y estos
ejemplos no se han ejecutado contra hardware real (vea «Verificado y no verificado»). `192.0.2.10` es el recolector,
`192.0.2.1` el switch.

**Cisco IOS-XE (Catalyst 9000 y otros que admiten sesiones de origen ERSPAN)**

    monitor session 1 type erspan-source
     source interface GigabitEthernet1/0/1
     destination
      erspan-id 100
      ip address 192.0.2.10
      origin ip address 192.0.2.1
     no shutdown

**Cisco NX-OS (Nexus)**

    monitor session 1 type erspan-source
      erspan-id 100
      vrf default
      destination ip 192.0.2.10
      source interface ethernet 1/1 both
      no shut

NX-OS también elige el tipo de cabecera por sesión (`header-type 2` o `3`) en las versiones que admiten Type III; ambos
se decodifican. Un switch Nexus envía además paquetes marcador (vea arriba).

**Arista EOS** puede espejar hacia un destino de túnel GRE en algunas plataformas (`monitor session ... destination tunnel
mode gre ...`). Las opciones exactas y qué tipo de protocolo GRE se envía difieren según la plataforma; **compruebe que
envía ERSPAN (protocolo GRE 0x88BE) o Ethernet-en-GRE simple (0x6558)** y active `erspan` o `gre` en consecuencia.

**Juniper, MikroTik, Ubiquiti, FS y otros**: no cubiertos. El streaming del analizador de paquetes de MikroTik usa TZSP
(UDP 37008) y **no** está admitido. Use el espejo ERSPAN o Ethernet-en-GRE de un fabricante si lo tiene, y diga cuál en
un informe de error con una captura tomada en el recolector:
`tcpdump -i <iface> -w erspan.pcap -c 200 'ip proto 47 or udp port 4789'`.

**Un equipo Linux como emisor** (útil para una primera prueba sin switch; iproute2 y el núcleo documentan estas
órdenes):

    # ERSPAN Type II toward the collector, session id 100
    ip link add dev erspan1 type erspan local 192.0.2.1 remote 192.0.2.10 seq key 100 erspan_ver 1 erspan 123
    ip link set erspan1 up
    # mirror everything arriving on eth1 into it
    tc qdisc add dev eth1 ingress
    tc filter add dev eth1 parent ffff: matchall action mirred egress mirror dev erspan1

    # the same as plain Ethernet-in-GRE or VXLAN (VNI 42)
    ip link add dev gretap1 type gretap local 192.0.2.1 remote 192.0.2.10
    ip link add dev vxlan1 type vxlan id 42 dstport 4789 local 192.0.2.1 remote 192.0.2.10

### AWS VPC Traffic Mirroring

AWS copia el tráfico de una interfaz de red de origen a un destino como VXLAN (UDP 4789). El destino puede ser una
interfaz de red de la instancia que ejecuta DENIS. Los orígenes y destinos deben ser tipos de instancia admitidos (AWS
documenta cuáles; en el momento de escribir esto, las instancias basadas en Nitro).

    aws ec2 create-traffic-mirror-target --network-interface-id eni-0target...
    aws ec2 create-traffic-mirror-filter --description "all"
    aws ec2 create-traffic-mirror-filter-rule --traffic-mirror-filter-id tmf-... \
        --traffic-direction ingress --rule-number 100 --rule-action accept \
        --source-cidr-block 0.0.0.0/0 --destination-cidr-block 0.0.0.0/0
    aws ec2 create-traffic-mirror-filter-rule --traffic-mirror-filter-id tmf-... \
        --traffic-direction egress --rule-number 100 --rule-action accept \
        --source-cidr-block 0.0.0.0/0 --destination-cidr-block 0.0.0.0/0
    aws ec2 create-traffic-mirror-session --network-interface-id eni-0source... \
        --traffic-mirror-target-id tmt-... --traffic-mirror-filter-id tmf-... \
        --session-number 1 --virtual-network-id 42

En la instancia de DENIS: permita en su grupo de seguridad UDP 4789 entrante desde la dirección del origen, ejecute
`denis run --iface <the target's interface> --tunnel-mirror vxlan --tunnel-vni 42 --tunnel-source <the source interface's private address>`
y descarte los paquetes en el cortafuegos del equipo como arriba. Lo que muestra un espejo en la nube es tráfico IP:
**en una VPC no hay difusiones ARP ni DHCP**, así que lo que DENIS aprende de la instancia espejada son sus flujos y
protocolos y (por la trama interior) su dirección de interfaz, no el descubrimiento de vecinos. AWS añade unos 50 bytes
por paquete; vea la sección de MTU (la opción `--packet-length` de una sesión trunca los paquetes espejados).

### Azure virtual network TAP (vTAP)

El virtual network TAP de Azure copia el tráfico de una interfaz de red a un destino (una interfaz de red o un front end
de equilibrador de carga interno) encapsulado en VXLAN. Microsoft documenta para él un identificador VXLAN fijo y la
disponibilidad de la función ha variado (versión preliminar o disponibilidad general según la región y la época): lea la
documentación actual de Microsoft y después ejecute `denis run --iface <the destination's interface> --tunnel-mirror vxlan`,
con el grupo de seguridad de red permitiendo UDP 4789 hacia el recolector. Como en AWS, espere tráfico IP, no ARP ni DHCP.

## Verificado y no verificado

Con franqueza, por orden de confianza:

**Verificado (pruebas automáticas y lo que cubren)**

- libpcap compila todas las cadenas de filtro que construye DENIS, y el filtro compilado admite por igual las tramas
  etiquetadas (802.1Q, 802.1ad, dobles) y sin etiquetar de cada protocolo, y solo los paquetes exteriores de cada tipo de
  túnel activado. Esto es libpcap sobre un manejador Ethernet muerto: **la vía de descarga de VLAN específica de Linux de
  libpcap no se ejercita**.
- Todos los analizadores de protocolos leen la misma trama de forma idéntica con 0, 1 o 2 etiquetas VLAN, y el id de
  VLAN de cada una (exterior, interior y el campo de la cabecera ERSPAN II/III) se lee como dicen las pruebas unitarias.
- ERSPAN II y III construidos a mano (con y sin subcabecera de plataforma), GRE (todas las combinaciones de suma de
  comprobación, clave y secuencia), VXLAN, Geneve (con opciones), paquetes exteriores IPv6, tramas exteriores con
  etiqueta VLAN, fragmentos, longitudes que mienten, túneles anidados, truncado en cada desplazamiento de byte, miles de
  paquetes dañados al azar y un objetivo de fuzzing (`fuzz/fuzz_targets/tunnel.rs`).
- Dos capturas públicas reales: los paquetes marcador ERSPAN de Cisco Nexus de la wiki de Wireshark (el decodificador los
  reconoce y no los convierte en tráfico). En esa wiki **no se encontró ninguna captura pública de tramas realmente
  encapsuladas en ERSPAN**: los formatos de paquetes de datos anteriores se construyeron a partir de la especificación
  ERSPAN y de la implementación del núcleo de Linux, no se comprobaron contra una captura de un fabricante.
- `denis replay` de un archivo de captura con todos los tipos de túnel.

**No verificado**

- Ningún switch, router ni servicio en la nube real como emisor: los bytes exactos que envían Cisco, Arista, AWS y
  Azure (valores de los campos, uso de los indicadores GRE, campos opcionales, el formato del marcador más allá de sus
  cuatro primeros bytes) solo se han comprobado contra especificaciones y documentación.
- El comportamiento de las cláusulas `vlan` de libpcap en una interfaz Linux activa con y sin descarga de VLAN.
- El rendimiento a velocidad de línea en hardware real (el benchmark solo mide el coste de desencapsular por trama).
- Tipos de trama ERSPAN Type III distintos de Ethernet, enrutamiento GRE, VXLAN-GPE, opciones de Geneve: no se
  decodifican a propósito.
- El comportamiento de MTU de camino de cada emisor (fragmentar, truncar o descartar).

Están previstas pruebas en hardware real; hasta que se hagan, trate como no verificado un espejo de un fabricante que no
haya visto funcionar, y envíe una captura (vea arriba) si no se decodifica.

## Detalles de la consola

Explicaciones que antes se mostraban impresas en las pantallas de la consola. La consola muestra una versión breve detrás del pequeño botón (i) que hay después de la etiqueta que explica; «Más en la documentación» lleva aquí.

* Las interfaces espejo son opcionales y solo de captura: nunca se sondean ni se usan para el descubrimiento. Use una en un espejo de switch o puerto SPAN para ver el tráfico entre otros dispositivos. Se guardan con el botón Guardar de arriba.

<!-- source-sha256: 077f2821d72869de1445097bc7f3f898bb98f5a20155c5c8f7205066a4302873 -->
