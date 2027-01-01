# Switches y la topología física (SNMP)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/switches.md).*

*Red* → **Mapa** es un solo mapa: sus equipos (switches, cortafuegos, routers, puntos de acceso, controladores) con los
cables entre ellos, cada uno marcado como confirmado, mejor estimación o establecido a mano (vea más abajo) y, cuando
usted los pide, los dispositivos bajo cada puerto de switch. Haga clic en un switch para ver sus puertos y lo que está
conectado a cada uno; **Equipos** tiene los mismos puertos como una cuadrícula. Necesitan que sus switches respondan a
SNMP, así que usted indica a DENIS cuáles leer.

![Red → Equipos: los switches que DENIS lee y una fila de controlador UniFi abierta](../../docs/img/network-equipment.png)

## Qué lee DENIS

De cada switch que añade (*Red* → **Equipos** → **Añadir equipo…**), DENIS lee, y solo lee, cada pocos minutos:

| MIB | Para qué |
|---|---|
| system (`sysDescr`, `sysName`) | el nombre y la descripción del switch |
| IF-MIB (`ifName`, si no `ifDescr`; `ifAlias`, `ifOperStatus`, `ifAdminStatus`, `ifType`, `ifHighSpeed`) | los puertos: nombre, la etiqueta que alguien tecleó, activo o caído (enlace), encendido o apagado (administrativamente), físico o no, velocidad |
| LLDP-MIB (`lldpRemTable`, `lldpLocChassisId`) | lo que cada puerto ve en el otro extremo del cable: otro switch, un punto de acceso, un teléfono, según lo anuncia ese dispositivo |
| Q-BRIDGE-MIB (`dot1qTpFdbPort`), si no BRIDGE-MIB (`dot1dTpFdbPort`) | la tabla de reenvío: qué dirección MAC se aprendió en qué puerto |

Donde el switch los tiene, una consulta lee también para qué sirve el puerto: agregación de enlaces (IEEE8023-LAG-MIB
`dot3adAggPortAttachedAggID`, IF-MIB `ifStackStatus`) y vecinos CDP (CISCO-CDP-MIB `cdpCacheTable`) y, en **Cisco IOS**, el
modo troncal 802.1Q de cada puerto (CISCO-VTP-MIB `vlanTrunkPortDynamicStatus`) y la lista de VLAN (CISCO-VTP-MIB
`vtpVlanTable`, si no las VLAN de acceso de los puertos). El control de puertos usa todo esto para advertir sobre troncales,
miembros de agregaciones e infraestructura (solo a mano, con advertencias que marcar); nada más se apoya en ello.

Con la salud de puertos activada en un switch (Experimental, 4.6.0), la misma lectura toma además los contadores de tráfico
y de errores de sus puertos y el tiempo de actividad del switch, en solo lectura: vea
[Salud de puertos](#salud-de-puertos-tráfico-errores-y-reinicios-experimental-460).

Una consulta solo lee, siempre con la comunidad de lectura (SNMPv2c) o el usuario de lectura (SNMPv3). DENIS escribe
**tres objetos** y nada más: `ifAdminStatus` de **un puerto** (apagarlo y encenderlo) y, para la VLAN de cuarentena,
`vmVlan` (Cisco IOS) o `dot1qPvid` (otros switches, experimental) de **un puerto**. Solo en un switch al que usted dio una
**comunidad de escritura** o un **usuario de escritura** aparte, y solo cuando un **administrador lo pide y lo confirma**
con su contraseña (vea [Desactivar un puerto](#desactivar-un-puerto)), cuando termina una duración que usted fijó, o
cuando deja que lo haga la [automatización](enforcement.md#automatización). En un switch sin comunidad de escritura nunca se
escribe. SNMPv2c no cifra ni firma sus respuestas (documentado, RFC 3584 y RFC 3414): quien esté en el camino entre
DENIS y el switch puede leerlas y cambiarlas, incluidas las tablas de quién está enchufado dónde. Para un switch cuyos
puertos DENIS puede apagar, use SNMPv3 con autenticación y cifrado, o mantenga su gestión en una red propia. El plan
de una acción de puerto en un switch leído por SNMPv2c también lo dice (4.10.1). Una tabla que un switch no implementa
simplemente se omite; solo un switch que no responde en absoluto es un error, que se muestra en la línea del switch
con el motivo.

## Cualquier switch gestionado con SNMP estándar (Experimental, 4.3)

Un switch que no sea Cisco IOS no necesita ningún soporte especial para que se **lea**. DENIS lee las tablas estándar
enumeradas arriba en cualquier marca, nombra la marca y dice en el detalle del switch (*Red* → *Equipos*, abra la fila del
switch) qué encontró y qué no puede hacer con ese switch. Nada de este paso escribe en un switch.

**La marca** sale de `sysObjectID` (el número tras `1.3.6.1.4.1.` es el número de empresa SNMP del fabricante) y de
`sysDescr`, mediante una tabla de unas 80 líneas del programa (`src/snmp_profile/vendors.tsv`): Cisco, HPE y Aruba
(ArubaOS-Switch, ArubaOS-CX), Juniper, MikroTik, Ubiquiti, Netgear, TP-Link, D-Link, Zyxel, Dell, Extreme, Huawei, Fortinet
(FortiSwitch) y algunas más. El modelo es una mejor estimación a partir de la descripción (o de ENTITY-MIB
`entPhysicalModelName`) y puede estar vacío. Un switch que nadie listó se lee igualmente: el detalle dice «Make not
recognised» y continúa con las tablas estándar. La marca no cambia ningún comportamiento; solo se muestra.

**Qué se lee y qué da cada tabla:**

| Tabla | Qué obtiene DENIS de ella |
|---|---|
| IF-MIB `ifTable` / `ifXTable` | puertos: nombre, enlace, velocidad, encendido o apagado |
| BRIDGE-MIB `dot1dBasePortIfIndex`, `dot1dTpFdbPort` | qué interfaz es cada puerto de puente; la tabla de reenvío antigua |
| Q-BRIDGE-MIB `dot1qTpFdbPort`, `dot1qVlanFdbId`, `dot1qPvid`, `dot1qVlanStaticName` | quién está conectado a qué puerto, en qué VLAN; la VLAN de acceso de cada puerto |
| Q-BRIDGE-MIB `dot1qVlanStaticEgressPorts`, `dot1qVlanStaticUntaggedPorts` (si no, `dot1qVlanCurrentEgressPorts` y `dot1qVlanCurrentUntaggedPorts`) | de qué VLAN es cada puerto miembro **etiquetado** y **sin etiqueta VLAN** |
| LLDP-MIB | los vecinos que ve cada puerto |
| ENTITY-MIB `entPhysicalModelName`, POWER-ETHERNET-MIB | se preguntan una vez cada una, solo para registrar si el switch las tiene (y un nombre de modelo) |

**Puertos de acceso y troncales.** Un puerto etiquetado en **dos o más** VLAN se trata como troncal (una advertencia en las
acciones de puerto, sin movimiento de VLAN). Un puerto que solo es miembro sin etiqueta, y solo cuando ambas listas de
puertos se leyeron hasta el final y cada puerto de puente pudo asignarse a una interfaz, se registra como no troncal. Una
sola VLAN etiquetada no basta para llamarlo troncal, porque un puerto de teléfono se ve igual. Todo lo demás queda como
desconocido, como antes.

**Límites.** Toda petición está acotada igual que el resto de la consulta (filas, tiempo y bytes por tabla; las listas de
puertos de VLAN se cortan en 1024 bytes cada una, 2000 puertos y 4094 VLAN). Una tabla que el switch no ofrece se omite y se
nombra en el detalle del switch, nunca es un error; una tabla cortada en un límite se muestra como incompleta, y una tabla que
solo está en parte (por ejemplo, listas de puertos que no se pueden vincular a interfaces porque el switch no da un mapa de
puertos de puente) cuenta como parcial: DENIS lo dice entonces y no actúa sobre esos puertos. Los switches «inteligentes»
sencillos (la familia D-Link DGS-1100 es el ejemplo) a menudo implementan solo parte de Q-BRIDGE-MIB, o nada de ella más
allá de la tabla de interfaces.

**Control de puertos en estos switches.** Apagar un puerto usa la escritura estándar de `ifAdminStatus` en cualquier marca
(validado en un D-Link DGS-1100-08V2). Mover un puerto a la VLAN de cuarentena en un switch que no es Cisco IOS pasa solo por
el **control SNMP genérico experimental** (4.3): desactivado de forma predeterminada y activado switch por switch por un
administrador, solo tras superar una prueba de escritura en un puerto libre, solo en puertos de acceso que esta lectura
demuestra (listas de puertos de VLAN completas, una sola VLAN sin etiqueta que es la `dot1qPvid` del puerto, ninguna
etiquetada, el lugar del dispositivo leído del switch), releyendo las listas de puertos tras la escritura. Vea
[Control de puertos: switches SNMP](nac/snmp.md#experimental-control-snmp-genérico-cualquier-switch-que-no-sea-cisco-ios)
para los pasos, la prueba de escritura y cómo informar de lo que hizo su switch.

**Cómo comprobar qué responde su switch**, desde cualquier equipo que pueda consultarlo (sustituya la comunidad y la
dirección; añada las opciones `-v3` para SNMPv3). Si una línea no muestra nada, DENIS tampoco obtendrá esa tabla:

```
snmpget  -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.1.2.0                  # sysObjectID: the make
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.31.1.1.1.1             # ifName: the ports
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.1.4.1.2             # dot1dBasePortIfIndex: bridge port -> interface
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.2.2.1.2         # dot1qTpFdbPort: who is plugged in where, with the VLAN
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.4.3.1.2             # dot1dTpFdbPort: the older table
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.4.5.1.1         # dot1qPvid
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.4.3.1           # dot1qVlanStatic: names, egress and untagged port lists
snmpwalk -v2c -c COMMUNITY SWITCH 1.0.8802.1.1.2.1.4.1.1.9           # lldpRemSysName: LLDP neighbours
```

Las mismas respuestas se pueden guardar como un volcado sin procesar para un informe de fallo (un *Leer ahora* de un
administrador con `?raw=1`, vea la página de la API); nunca contiene una comunidad.

### Qué puede leer DENIS de un switch

Tras cada lectura, el detalle del switch (*Red* → *Equipos*, abra la fila) enumera en palabras sencillas qué respondió este
switch y qué no, para cualquier marca, listada o no. Una marca que nadie listó se lee mediante las tablas estándar de la
misma forma, se marca como **Lectura de puertos SNMP: experimental** y no recibe control de puertos. La marca no se muestra
en un router o cortafuegos que DENIS no usa como switch, en equipos que tienen su propio conector ni en el D-Link DGS-1100,
cuyo apagado y encendido de puertos está verificado. Una línea solo se muestra para lo que el switch realmente respondió:

* **Puertos** (IF-MIB): nombre, enlace, velocidad, encendido o apagado.
* **Quién está conectado a qué puerto** (BRIDGE-MIB `dot1dTpFdbPort`, Q-BRIDGE-MIB `dot1qTpFdbPort`; en Cisco IOS una tabla por VLAN, leída con `community@vlan` o con el contexto SNMPv3 `vlan-<id>`) y **la VLAN de cada dispositivo**.
* **VLAN**: la lista y los nombres (`dot1qVlanStaticName`), y a qué VLAN pertenece cada puerto, etiquetado o sin etiqueta (`dot1qVlanStaticEgressPorts` / `dot1qVlanStaticUntaggedPorts`, `dot1qPvid`).
* **Vecinos**: LLDP (LLDP-MIB `lldpRemTable`) y CDP en Cisco.
* **Alimentación por Ethernet** (POWER-ETHERNET-MIB): si el switch la responde. Solo lectura.

Cuando falta una tabla se muestra en su lugar un motivo breve (por ejemplo, *no forwarding table over SNMP*, *LLDP is off or
not offered*, *the VLAN table answered only in part*). Evidencia: **documentado** (los nombres de las tablas y los OID son los de
las MIB estándar, RFC 4188, RFC 4363, RFC 3621, IEEE 802.1AB); **verificado** (2026-10: Cisco Catalyst 2960-X y D-Link
DGS-1100-08V2, vea abajo); toda otra marca es `mejor estimación` hasta que haya respondido un switch real de esa marca.

### Unión de puertos: el puerto de un punto de acceso o switch que un controlador no nombró

Un controlador (FortiGate, Meraki, Omada, UniFi, Catalyst 9800) a menudo dice de qué switch cuelga un punto de acceso, pero
no de qué puerto. Cuando ese switch es uno que DENIS lee por SNMP, DENIS rellena el puerto a partir de lo que muestra el
propio switch. Usa lo ya leído (sin consultas adicionales) y solo cuando la respuesta es segura:

* **Primero por LLDP:** el switch lista el punto de acceso como vecino en un puerto (su identificador de chasis es la
  dirección MAC del dispositivo, o su nombre de sistema es el nombre del dispositivo). **Si no, por la tabla MAC:** la
  dirección MAC del dispositivo se aprende en exactamente un puerto que es un puerto de acceso normal.
* **Nunca se adivina:** el puerto queda vacío cuando la dirección MAC se ve en dos puertos, solo en enlaces ascendentes o
  troncales, o en ninguno; cuando el controlador ya dio un puerto; cuando el enlace es una malla Wi-Fi; o cuando el padre no
  es un switch que DENIS lee (un puerto de otro switch sería la caja equivocada).
* **En el mapa:** el enlace muestra el puerto, y la línea dice *port learned from <switch> by LLDP* (o *by the MAC table*) en
  lugar de *indicado por el controlador*. Es solo para mostrar; no se bloquea ni cambia nada por ello, y desaparece cuando el
  switch deja de mostrar el dispositivo. `GET /api/topology/controller-clients` lo lleva como `infra[].uplink.port`, con
  `uplink.via` puesto a `learned from <switch> by lldp` o `learned from <switch> by mac table`.
* **Límites:** `mejor estimación`: la dirección MAC que el controlador da para un punto de acceso es la que aprende su switch.
  Algunos puntos de acceso usan una dirección MAC base distinta en su puerto Ethernet; entonces no se encuentra nada y el
  puerto queda vacío. **verificado**: todavía no en equipo real (probado solo con datos de prueba grabados).

### Verificado con

**No verificado en equipo real.** La lectura genérica de un switch se prueba solo con un switch simulado y con respuestas
grabadas: switches simulados HPE ProCurve, Juniper EX, MikroTik CRS y del estilo D-Link DGS-1100 (incluido uno que
implementa solo parte de Q-BRIDGE-MIB), una copia hecha a mano de las respuestas del D-Link DGS-1100-08V2 y respuestas
hostiles (basura, listas sobredimensionadas, tipos erróneos). Por eso la fila del switch lleva la marca **Lectura de puertos
SNMP: experimental** para toda marca que no sea Cisco IOS (salvo el D-Link DGS-1100, cuya lectura de puertos está
verificada, y los routers y cortafuegos que DENIS no usa como switches). Las lecturas reales del Cisco Catalyst 2960-X y del
D-Link DGS-1100-08V2 descritas en [Qué está verificado y qué no](#qué-está-verificado-y-qué-no) son anteriores y tratan de la
lectura específica de Cisco y de los puertos de ese D-Link; las listas de puertos de VLAN, la tabla de marcas y la regla de
troncales anterior todavía no se han visto en ningún switch real. El movimiento de VLAN genérico experimental y su prueba de
escritura se prueban solo de la misma forma (un switch del estilo D-Link DGS-1100 cuyas listas de puertos siguen una escritura
de `dot1qPvid`, uno cuyas listas no, uno con parte de Q-BRIDGE-MIB, las respuestas grabadas del DGS-1100-08V2, escrituras
perdidas y rechazadas, comunidades de solo lectura y erróneas); ningún modelo está validado. Por favor, informe de lo que
muestre su switch.

### TP-Link sin controlador (4.4)

Los dispositivos pequeños de TP-Link (puntos de acceso Omada EAP en modo autónomo, switches Easy Smart y JetStream, routers
Archer) no tienen ninguna interfaz REST que DENIS conozca, y **DENIS no se inventa ninguna**. Lo que hace con ellos es lo que
hace con cualquier dispositivo: SNMP estándar donde el dispositivo lo ofrece, LLDP y lo que ve en el cable. Toda afirmación de
esta página está etiquetada como **documentado** (en una página que publica TP-Link, leída el 2 de noviembre de 2026),
**mejor estimación** (memoria, informes de campo, nombres de producto: no comprobado) o **verificado** (en equipo real, con
una fecha). **Aquí nada está verificado: DENIS no ha consultado ningún switch ni punto de acceso TP-Link.**

| Qué | Etiqueta | Fuente y detalle |
|---|---|---|
| El número de empresa SNMP de TP-Link es 11863. | documentado | TP-Link FAQ 1330 (objetos de CPU y memoria de los switches T1600/T2600, `1.3.6.1.4.1.11863.6.4...`). DENIS nombra un dispositivo como `TP-Link` a partir de un `sysObjectID` bajo `1.3.6.1.4.1.11863` (`src/snmp_profile/vendors.tsv`). |
| Los switches JetStream ofrecen SNMP v1/v2c (Maintenance, SNMP), con comunidades de solo lectura o de lectura y escritura. | documentado | TP-Link FAQ 3282 (VLAN por SNMP en un switch JetStream). SNMP v3 solo se menciona allí, con una remisión a la guía. |
| La misma FAQ lee las VLAN de un switch JetStream con los archivos MIB propios de TP-Link, descargados por modelo. | documentado | DENIS lee en su lugar la Q-BRIDGE-MIB estándar; que un modelo JetStream la rellene es **mejor estimación**. |
| Un EAP autónomo tiene una página SNMP entre sus funciones de gestión (se nombran EAP225 3.0 y EAP245 3.0). | documentado | Guía de inicio rápido del EAP autónomo de TP-Link. Qué MIB responde **no está documentado** en lo que DENIS pudo comprobar. |
| Los modelos JetStream responden a las tablas de reenvío estándar IF-MIB, BRIDGE-MIB/Q-BRIDGE-MIB y a LLDP-MIB. | mejor estimación | Los datos de las pruebas de DENIS se construyen a partir de nombres de producto de TP-Link, no capturados. DENIS lee la tabla que responda y dice en el detalle del switch cuáles lo hicieron. |
| Los switches Easy Smart (`TL-SG105E`, `TL-SG108E`, `TL-SG1016DE`, ...) responden poco o nada por SNMP. | mejor estimación | Las fichas de venta y un informe de usuario se contradicen. DENIS lee lo que responde; un switch que solo responde a `ifTable` se lee como «solo puertos», sin ubicación. |
| Un EAP autónomo no es un switch SNMP; DENIS lo ve por captura pasiva, DHCP y LLDP. | mejor estimación | Vea abajo. |
| Escribir `ifAdminStatus` (apagar un puerto) funciona en cualquier modelo TP-Link. | **no documentado** | Ninguna página de TP-Link que DENIS encontrara lo dice. El control de puertos por la vía genérica sigue siendo **Experimental** para todo modelo TP-Link. |

**Cómo se reconoce un dispositivo TP-Link.** Tres indicios independientes, cada uno un voto, ninguno una orden: la **marca** a
partir de `sysObjectID` y `sysDescr` (las filas de la empresa 11863: `t1600`, `t2600` y `t3700` JetStream, `sg3` JetStream
gestionado, `sg2` JetStream smart, `sg10` Easy Smart, `eap` punto de acceso autónomo, `archer` router: las palabras son una
**mejor estimación** a partir de nombres de producto); la **dirección de hardware** (el fabricante del OUI, «TP-LINK
TECHNOLOGIES» es un indicio débil de «dispositivo de red», «TP-Link Systems» es el negocio de hogar inteligente Kasa/Tapo y se
lee como IoT); y el **nombre de host** que el dispositivo anuncia al tomar una dirección (`EAP245`, `TL-SG3428`, `Archer_C7`:
un modelo seguido de un número, **mejor estimación**). Un `eap` o `tl-` suelto en un nombre no basta.

**Un EAP en modo autónomo.** Sin Omada, DENIS no tiene para él ninguna lista de clientes: un EAP autónomo enumera sus clientes
solo en su propia página web (**mejor estimación**; TP-Link documenta que la página web autónoma gestiona el propio punto de
acceso y no es accesible mientras un controlador lo gestiona). DENIS ve el punto de acceso como un dispositivo (su dirección
por DHCP o captura, su modelo por su nombre), ve a los clientes a medida que aparecen en el cable, y ve su posición cuando el
punto de acceso o el switch del que cuelga anuncia LLDP. No puede enumerar los clientes Wi-Fi de ese punto de acceso, no puede
saber qué SSID usa un cliente y no puede bloquear ni desconectar a un cliente a través de él. Para eso, adopte el punto de
acceso en un controlador Omada y use el [conector Omada](nac/omada.md). Si el punto de acceso responde a SNMP, las
tablas estándar que ofrece se leen como las de cualquier switch; si lo hace es una **mejor estimación**.

**Modelos TP-Link que se sabe que responden / no probados.** *Se sabe que responden:* ninguno. No se ha consultado ningún
dispositivo TP-Link; las pruebas usan datos construidos. *Documentado que ofrecen SNMP:* los switches JetStream (FAQ 3282:
T1600/T2600 nombrados para los objetos de CPU y memoria en la FAQ 1330) y los EAP autónomos (EAP225 3.0, EAP245 3.0 nombrados
en la guía de inicio rápido). *No probados en absoluto:* todos los modelos, en particular las familias JetStream SG2/SG3/T3700,
Easy Smart (TL-SG105E, TL-SG108E, TL-SG1016DE y similares), los EAP autónomos de toda generación y los routers Archer. Un
informe de lo que muestra `snmpwalk` en uno de ellos (las órdenes anteriores) es la forma más rápida de sacar un modelo de este
párrafo.

## Configuración

Para los dos switches probados en equipo real hay una configuración rápida paso a paso, con las órdenes del switch, los campos
de DENIS, una primera prueba y los problemas habituales: [Cisco Catalyst 2960-X](nac/snmp.md#configuración-rápida-cisco-catalyst-2960-x)
y [D-Link DGS-1100](nac/snmp.md#configuración-rápida-d-link-dgs-1100). A continuación van los pasos generales.

1. En el switch, cree un **usuario SNMPv3 de solo lectura** (recomendado, vea [SNMPv3](#snmpv3)) o una **comunidad SNMP v2c de
   solo lectura**, y permita que la use **solo la dirección del servidor de DENIS** (una lista de acceso en el switch). En v2c la
   comunidad viaja sin cifrar, así que dele un nombre largo y aleatorio y trátela como una contraseña que cualquiera que pueda
   observar ese enlace podría averiguar.
2. *Red* → *Equipos* → **+ Añadir equipo…**, *Añadir un switch*: un nombre, la dirección del switch (`192.168.1.2`, o
   `192.168.1.2:1161` para otro puerto), la **Versión de SNMP** (un switch nuevo empieza en SNMPv3, 4.10.1) y la
   comunidad o, para SNMPv3, el usuario y sus contraseñas. La comunidad y las contraseñas se guardan cifradas, no se
   vuelven a mostrar (déjelas vacías al editar para conservarlas) y nunca aparecen en el registro de auditoría.
3. Pulse **Leer ahora**. Dice cuántos puertos, vecinos y direcciones MAC se leyeron, o por qué no («no hay respuesta del
   dispositivo»: compruebe que SNMP está activado, la comunidad y que UDP 161 es accesible desde el servidor de DENIS).
4. Abra **Red** → *Mapa* para ver los switches y cables, y **Red** → *Equipos* (abra la fila del switch) para ver lo leído. El
   panel propio de un dispositivo tiene un bloque **Ubicación y respuesta** que dice a qué puerto está conectado. *Red* →
   *Configuración* recorre estos pasos para varios switches y un cortafuegos.

![Añadir equipo: elija el producto y DENIS pide solo lo que necesita](../../docs/img/network-add-equipment.png)

La consulta se ejecuta desde el recolector de DENIS (no en una consola de lectura `denis serve`). El intervalo es de 5 minutos de forma
predeterminada (de 60 a 3600 segundos).

## Desactivar un puerto

Esta es una de las acciones descritas en la página de [Aplicación](enforcement.md), que también trata las
duraciones, los permisos y los demás conectores.

**De forma predeterminada DENIS nunca bloquea nada por sí solo** (la aplicación automática es un interruptor aparte,
experimental y desactivado de forma predeterminada, vea [Aplicación](enforcement.md)). Una persona con el rol de
administrador pide cada bloqueo, para un puerto cada vez. Ve exactamente lo que se cortará antes de confirmar. Confirma con su
contraseña. Cada bloqueo se registra, se anuncia en todos los canales de alerta y queda enumerado hasta que alguien lo deshace.

### Activarlo (dos veces)

1. *Ajustes* → **Política de respuesta**: *Permitir que los administradores bloqueen dispositivos desde DENIS* (desactivado de forma
   predeterminada; este único interruptor cubre también los conectores de cortafuegos y de nube, vea
   [Zonas y políticas](segmentation.md#conectores-de-aplicación)), y el máximo de bloqueos por hora de todos los
   administradores juntos (10 de forma predeterminada). Desactivarlo detiene de inmediato los bloqueos nuevos; no vuelve a
   activar los puertos ya apagados, y volver a activarlos desde DENIS sigue funcionando.
2. Por switch: *Red* → *Equipos* → el switch → *Editar* → **Permitir que DENIS desactive puertos en este switch**, e
   introduzca una **comunidad de escritura**. La línea de cada switch dice entonces *Control de puertos* (o *Control de puertos
   (desactivado)* mientras el paso 1 está apagado) en lugar de *Solo lectura*. Como la comunidad de lectura, no se vuelve a
   mostrar ni se registra ni audita (el registro de auditoría solo dice `port_control: true`); déjela vacía para conservarla, o
   marque *Quitar la comunidad de escritura* para borrarla. Puede ser la misma que la comunidad de lectura (algunos switches
   económicos solo tienen una), pero entonces cada consulta periódica envía una comunidad que puede escribir, y el formulario lo
   dice.

Recomendado en el switch, **todavía no verificado por fabricante**:

* una **comunidad de escritura aparte**, limitada por una lista de acceso a la dirección del servidor de DENIS;
* donde el switch admita vistas SNMP, una vista que permita escribir **solo `ifAdminStatus`** (`1.3.6.1.2.1.2.2.1.7`);
* idealmente, SNMP en una VLAN de gestión.

SNMP v2c envía la comunidad de escritura **sin cifrar** cada vez que se desactiva o activa un puerto: la misma salvedad que
para la lectura, pero para una credencial que puede tirar puertos. SNMPv3 (abajo) no tiene este problema.

### Quién puede y cómo

Solo un **administrador** con sesión iniciada con permiso para desactivar puertos: nunca un lector o editor, nunca un token
de API, nunca con `--insecure-no-auth`. Un puerto se apaga desde el menú **Responder** (el panel de un dispositivo, o un puerto
de la tabla de puertos de un switch), a través del cuadro de diálogo de respuesta y la API de acciones
(`POST /api/nac/actions/plan` y después `/api/nac/actions/apply`). Las rutas anteriores a 4.2 (`POST /api/nac/plan` y
`/api/nac/apply`) están retiradas: responden HTTP 410 y remiten a la API de acciones (allí una sola marca reconocía todas las
advertencias, y al aplicar no se volvía a juzgar el puerto). Un puerto que DENIS desactivó antes de 4.2 se sigue volviendo a
activar, y comprobar, desde *Respuestas activas*.

DENIS primero **lee de nuevo el switch, en ese momento**, y muestra un plan construido a partir de esa lectura: el switch y el
puerto, cada dispositivo que puede nombrar detrás del puerto, cuántas direcciones MAC no puede nombrar, y cada advertencia y
rechazo. El plan es válido durante **dos minutos** y se puede confirmar una sola vez, solo por quien lo pidió. Confirmar
requiere un **Motivo** (de 3 a 200 caracteres) y su **Contraseña** (las respuestas erróneas cuentan para el bloqueo de la
cuenta, como al reiniciar DENIS). Justo antes de actuar, DENIS vuelve a leer el puerto y se niega si ese índice lleva ahora el
nombre de otro puerto (algunos switches renumeran los puertos tras un reinicio o un cambio de módulo). Entonces envía el SET y
**vuelve a leer el puerto**:

* **desactivado**: el switch lo lee como apagado;
* **no confirmado**: el SET o la relectura no obtuvieron una respuesta clara; el puerto puede estar apagado o no. Compruebe el
  switch, o use **Comprobar ahora**;
* **rechazado**: el switch respondió con un error (por ejemplo, «esta comunidad no puede escribir»); no cambió nada.

### Lo que DENIS rechaza, confirme lo que confirme

* dejarse fuera usted mismo (el autobloqueo): el puerto detrás del que está **el propio DENIS** (su propia conexión, y por tanto
  el camino por el que llega al switch), el puerto detrás del que está la **puerta de enlace**, el puerto tras el cual se llega
  al **propio switch que se cambia** (allí se aprende su dirección de gestión), el **puerto de gestión** del switch
  (`Fa0`/`FastEthernet0`, `Gi0/0`, `mgmt0`) por su nombre, y un puerto marcado como **destino de espejo (SPAN)**: apagarlo deja
  ciego a DENIS, que no vería nada de la red, ni siquiera lo que hace la propia acción;
* un puerto que **lleva a otro switch que DENIS lee** (un vecino LLDP, o la dirección de chasis o de gestión de ese switch
  aprendida detrás de él) o es el puerto **hacia la raíz de spanning-tree**, salvo que DENIS pueda mostrar que su propio camino
  al switch pasa por otro puerto: su propia dirección de hardware se aprende en otro puerto de este switch o, cuando DENIS está
  en otra red y el switch no la aprende en absoluto, la de la puerta de enlace (y no en este puerto). Código `denis_path`
  (4.2). DENIS no lee la tabla ARP del switch, así que la puerta de enlace que DENIS conoce representa la dirección por la que
  el switch encamina el tráfico de DENIS; cuando DENIS está en el registro como él mismo y se aprende en otro puerto, un enlace
  ascendente sigue siendo posible a mano, con sus advertencias (el D-Link detrás del Catalyst, cuando DENIS está conectado al
  Catalyst);
* el puerto del **dispositivo que usted está usando** para esta misma petición (la dirección de su sesión pertenece a un
  dispositivo detrás del puerto: `own_session`);
* una **tabla de reenvío leída solo en parte** (`snapshot_truncated`): un recorrido Q-BRIDGE o BRIDGE que se detuvo en
  un límite, o las tablas por VLAN de un switch Cisco cortadas (el límite de filas, contextos de VLAN que no
  respondieron, o una VLAN no alcanzada que ninguna consulta ha leído todavía). También cuenta como leída en parte una
  tabla que el switch devuelve desordenada, que deja de responder o que no responde aunque lo hizo en una consulta
  anterior; una tabla Q-BRIDGE que no responde nunca se sustituye por la de BRIDGE-MIB, más corta. Las VLAN no
  alcanzadas que se arrastran de la consulta que las leyó por última vez están completas. La lectura justo antes de
  una acción de puerto recorre las VLAN de un switch Cisco por páginas como la consulta habitual (su propio ajuste de
  *VLAN leídas por consulta*, continuando donde se detuvo la última);
* una lista que DENIS no puede leer (el registro, las alertas de conflicto de direcciones, las acciones activas, las puertas de
  enlace confirmadas, las marcas de puertos y las interfaces de un dispositivo: `unreadable`): nunca se lee como vacía. Las
  alertas de conflicto de direcciones solo se consultan sobre los dispositivos detrás del puerto (su tabla de reenvío, sus
  vecinos LLDP, un dispositivo ubicado a mano): una alerta que DENIS no puede leer, o más alertas sobre un dispositivo de las que
  caben en una respuesta sin una que lo nombre, rechazan el puerto de ese dispositivo, no el resto del switch. Cuando el menú
  Responder no puede juzgar un puerto, lo dice (`unreadable`) en lugar de mostrarlo sin rechazos;
* un dispositivo cuya identidad está en duda: una alerta abierta de **conflicto de direcciones**, o su MAC aprendida ahora
  mismo en **más de un puerto de acceso** (clonación de MAC, un intermediario: el puerto puede ser el de la víctima). Busque el
  puerto correcto a mano;
* un dispositivo o dirección de la lista de **no tocar**, o un dispositivo protegido detrás del puerto;
* cualquier cosa que no sea un **puerto Ethernet físico** (`ifType` 6): ni interfaces VLAN, ni port-channels (`ifType` 161), ni
  loopbacks ni la CPU;
* un dispositivo que **cambió entre la vista previa y la confirmación**: justo antes del SET DENIS vuelve a leer la tabla de
  reenvío del switch y se detiene, sin cambiar ni escribir nada, si un dispositivo del plan ya no está en el puerto
  (desenchufado, sustituido), se aprende en otro sitio, o si hay otro dispositivo en el puerto;
* un switch que no devolvió **ninguna tabla de reenvío**, o entradas de reenvío sin mapa de puertos de puente: DENIS no puede
  saber qué hay en el puerto y no va a adivinar. **Muchos switches «inteligentes» económicos son así** (el D-Link
  DGS-1100-08V2 es uno): DENIS lee sus puertos, pero no puede desactivar ninguno;
* un dispositivo que DENIS **no ve** ahora mismo en ningún puerto de acceso;
* un puerto que **ya está apagado** en el switch (para que deshacer un bloqueo nunca pueda encender un puerto que alguien
  cerró a propósito), o cuyo estado el switch no informa;
* más del límite por hora, otra acción en curso en el mismo switch, un switch sin comunidad de escritura, o uno que no se lee
  con regularidad (DENIS no podría notar que el puerto vuelve).

Permitido, pero solo tras marcar que entiende qué más se queda sin red (por ejemplo *Entiendo que esto deja sin red todo lo que hay detrás de este puerto.*): **varias MAC** detrás del puerto
(un teléfono de mesa con un PC detrás, un switch pequeño bajo una mesa), un **vecino LLDP que no es un switch** (un punto de
acceso: todos los clientes inalámbricos detrás de él), o **nada observado** ahora mismo en el puerto.

### Puertos que no son puertos de acceso normales: solo a mano, con advertencias que marcar

Hasta 4.2 se rechazaban. Ahora decide un administrador, y DENIS advierte con fuerza (decisión del propietario del 19 de
octubre de 2026). Cada caso es una **advertencia propia que hay que marcar en el plan y de nuevo al aplicarlo**, junto al
motivo obligatorio, su contraseña y el nombre del puerto tecleado para confirmar. Cada advertencia nombra el puerto, dice
cuántas direcciones MAC se han aprendido en él y qué switches, puntos de acceso u otros equipos hay detrás, y qué corta el
apagarlo:

| Advertencia (código) | Cuándo |
| --- | --- |
| `uplink` | un vecino LLDP del puerto es otro switch que DENIS lee (solo cuando se ha mostrado que DENIS llega al switch por otro puerto; si no, `denis_path` lo rechaza) |
| `switch_behind` | la MAC de chasis o la dirección de gestión de otro switch que DENIS lee se ha aprendido en el puerto (la misma condición) |
| `trunk` | más MAC detrás del puerto de las que tiene un puerto de acceso (24 de forma predeterminada; un administrador puede bajarlo, de 1 a 24, con `trunk_mac_threshold`, nunca subirlo) |
| `trunk_port` | el switch dice que el puerto es un **troncal 802.1Q** (Cisco IOS), aunque tenga una sola MAC detrás |
| `lag_member` | el puerto es miembro de un **EtherChannel/LAG** (en cualquier switch que lo informe) |
| `cdp_neighbour` | un dispositivo Cisco se anuncia en el puerto por **CDP** (un switch, un punto de acceso, un router, un teléfono IP Cisco) |
| `class_unknown` | un puerto Cisco IOS cuyo modo troncal el switch no informó, salvo que detrás haya exactamente un dispositivo y ningún vecino; o cualquier puerto mientras el switch solo haya dado una parte de una tabla que nombra vecinos, troncales o agregación de enlaces (cuando DENIS no puede mostrar que su propio camino al switch va por otro puerto, una tabla de vecinos leída en parte rechaza con `denis_path`) |
| `behind_port` | cualquier puerto que la regla de un solo puerto no llame puerto de acceso normal (un enlace ascendente, un troncal, equipo de red aprendido ahí, spanning tree, un puerto marcado como equipo no gestionado), con el recuento y los nombres de lo que hay detrás |

Estos puertos DENIS **nunca los propone** (el cuadro Responder los enumera en *Solo a mano*, con la advertencia, nunca como la
opción recomendada) y **la automatización y Autopilot nunca actúan sobre ellos**: nunca aceptan un plan que tenga una
advertencia. Justo antes de escribir, DENIS vuelve a leer el puerto; si entonces encuentra un tipo de puerto sobre el que el
plan que usted confirmó no advertía, no cambia nada y le pide que vuelva a planificar. El movimiento de VLAN sigue rechazado
en un troncal y en un miembro de agregación (no tienen una sola VLAN de acceso que cambiar) y en cualquier puerto con más de
un dispositivo detrás.

La pertenencia a un LAG se lee de `dot3adAggPortAttachedAggID` e `ifStackStatus` cuando el switch los tiene; un switch que no
tiene ninguno no puede mostrar que un puerto es miembro de una agregación.

### Cisco IOS: una tabla de reenvío por VLAN

Cisco IOS sirve la BRIDGE-MIB por VLAN: la comunidad `public@20` muestra la tabla de la VLAN 20, y un `public` simple solo la
de la VLAN 1 (e IOS no sirve las tablas Q-BRIDGE). Cuando un switch dice que es Cisco IOS (`sysObjectID` bajo 1.3.6.1.4.1.9 y
`sysDescr` que nombra IOS, no NX-OS ni un ASA), DENIS enumera las VLAN (CISCO-VTP-MIB, si no las VLAN de acceso de los
puertos) y lee una vez el mapa de puertos de puente y la tabla de reenvío de cada una, con `<community>@<vlan>`. Lee como
máximo 64 VLAN por consulta (se ajusta por switch en *VLAN leídas por consulta*, de 2 a 512) y durante 30 segundos como máximo,
se detiene tras dos VLAN seguidas sin respuesta (el dispositivo no indexa por comunidad) y anota lo que dejó fuera en el
detalle del switch (Red → Equipos) como una lectura incompleta; la tabla simple sigue en uso siempre que la lectura por VLAN no
dé nada.
**Un switch con más VLAN se lee a lo largo de varias consultas:** la VLAN 1 se lee cada vez (la última, después de las demás:
su tabla simple se lee de todos modos, así que nunca consume el tiempo de una consulta antes que ellas), y las demás por
turnos, continuando cada consulta donde se detuvo la anterior (el límite, o los 30 segundos), de modo que toda VLAN se lee en
pocas consultas. Las VLAN que una consulta no alcanza conservan las entradas de la consulta que las leyó por última vez, salvo
para un dispositivo que esta consulta vio en otro sitio (solo se muestra donde está ahora), y el detalle del switch dice qué
VLAN son. Una vez que alguna consulta ha leído todas las VLAN, la tabla de un switch así cuenta como completa (una nota en el
detalle del switch, no una lectura incompleta): las acciones de puerto y una cuarentena por VLAN no se rechazan por ello. Hasta
entonces (las primeras consultas tras añadir el switch o actualizar) es una lectura incompleta. El ajuste por switch en el
formulario del switch (`cisco_per_vlan`): *Automático* (predeterminado), *Siempre* o *Nunca*. Los demás switches nunca se leen
así. Probado en un Catalyst
WS-C2960X-48TS-L (IOS 15.2(7)E4) con SNMPv2c y SNMPv3.

### Cisco IOS: lo que el switch necesita para las acciones de puerto

* **SNMPv3:** un usuario de escritura en un grupo cuya vista de escritura contenga **ambos**, `ifAdminStatus`
  (`1.3.6.1.2.1.2.2.1.7`) y `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`), vea
  [los pasos de SNMPv3](#configurar-snmpv3-en-un-switch-cisco-ios-catalyst-2960-x). Con solo `ifAdminStatus` en la vista,
  *Desactivar puerto* funciona y *Mover el puerto a la VLAN de cuarentena* falla en el switch.
* **SNMPv2c:** la **Comunidad SNMP de escritura** en el formulario del switch (*Permitir que DENIS desactive puertos en este
  switch*), con una vista de escritura que contenga los mismos dos objetos. **Sin la comunidad de escritura el switch no
  ofrece ninguna acción de puerto:** *Desactivar puerto* y *Mover el puerto a la VLAN de cuarentena* simplemente faltan en el
  cuadro Responder, sin ningún error. Si faltan las acciones, compruebe primero la comunidad de escritura.
* Para la VLAN de cuarentena, además la propia VLAN y la marca *He probado esta VLAN* (vea
  [el cuadro de respuesta](#el-cuadro-de-respuesta-y-la-cuarentena-por-vlan-41)).

### Cisco IOS: VLAN que se quedan calladas

Algunas VLAN no dan tabla de reenvío aunque todo lo demás funcione. Los motivos habituales:

* **La VLAN no tiene ningún puerto activo.** IOS mantiene una tabla de reenvío (y una instancia de spanning-tree) solo para
  una VLAN que tiene al menos un puerto activo. Una VLAN sin ningún dispositivo conectado, o una que solo existe en troncales,
  no responde nada. `show spanning-tree vlan 20` dice entonces que la instancia no existe. Es normal y no hay nada que
  arreglar.
* **La VLAN no tiene contexto SNMP para el usuario de DENIS.** Con SNMPv3 cada VLAN es un contexto `vlan-<n>`, y el grupo de
  lectura necesita la línea `snmp-server group <RO group> v3 priv context vlan- match prefix read <read view>`. Sin ella toda
  VLAN menos la VLAN 1 está callada. Con SNMPv2c el switch debe aceptar `<community>@<vlan>`.

  La línea que DENIS muestra en la tarjeta del switch, con un botón de copiar, es la misma:

  ```
  snmp-server group <group> v3 priv context vlan- match prefix read <view>
  ```

  **Verificado** en un Catalyst 2960-X, IOS 15.2(7)E4, SNMPv3, el 3 de noviembre de 2026: los grupos `DENIS-RO` y `DENIS-RW` no
  tenían contexto `vlan-`. Después de añadirles la línea, las lecturas por VLAN funcionaron: la lectura pasó de 20 a 29
  direcciones MAC y la VLAN de cada dispositivo pasó a estar disponible. Para SNMPv2c el equivalente es que la comunidad se
  acepte con `<community>@<vlan>` (documentado, no verificado).

Lo que hace entonces DENIS: lee el resto. Las VLAN que respondieron se usan como de costumbre, y el detalle del switch nombra
las VLAN que no respondieron. En 4.2.4 una acción de puerto solo se rechaza en un puerto que lleva una VLAN que DENIS no pudo
leer (DENIS no puede saber qué hay detrás de él allí); cualquier otro puerto del switch se puede apagar o mover como de
costumbre.

### Solución de problemas de un switch Cisco

Ejecute las órdenes del switch en el modo privilegiado del switch. En los ejemplos, la VLAN 20 representa la VLAN en cuestión
y `192.0.2.2` el switch.

| Texto en el detalle del switch (Red → Equipos) | Causa | Comprobación | Solución |
|---|---|---|---|
| «VLANs 20, 30 did not answer their per-VLAN read; the others were read.» | Las VLAN no tienen ningún puerto activo, o el usuario de lectura no tiene contexto para ellas | `show vlan brief` (¿está la VLAN, qué puertos), `show interfaces status` (¿está *connected* alguno de esos puertos), `show spanning-tree vlan 20` (¿existe la instancia) | Ningún puerto activo: nada que arreglar, la VLAN se lee cuando haya un dispositivo en ella. Puertos activos: añada la línea `context vlan- match prefix` al grupo de lectura (SNMPv3) |
| «The switch did not answer the per-VLAN reads (VLANs ...)» | Ningún contexto de VLAN funciona para este usuario o comunidad | `show snmp group` (el grupo de lectura necesita una segunda línea con `context vlan-`), `show snmp user` (el usuario está en ese grupo) | Añada `snmp-server group <RO group> v3 priv context vlan- match prefix read <read view>`; en SNMPv2c compruebe que la comunidad se acepta con `@<vlan>` (prueba más abajo) |
| Desactivar puerto y Mover el puerto a la VLAN de cuarentena faltan en el cuadro Responder | No hay usuario de escritura (SNMPv3) ni comunidad de escritura (SNMPv2c) en el formulario del switch | El formulario del switch, *Permitir que DENIS desactive puertos en este switch* | Introduzca el usuario de escritura o la comunidad de escritura |
| El movimiento de cuarentena falla, Desactivar puerto funciona | La vista de escritura no contiene `vmVlan` | `show snmp view \| include DENIS` (deben figurar en la vista de escritura `1.3.6.1.2.1.2.2.1.7` y `1.3.6.1.4.1.9.9.68.1.2.2.1.2`), `show snmp group` (qué vista usa el grupo de escritura) | Añada `snmp-server view <write view> 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included` |
| «The switch rejected the authentication ...» | El protocolo o la contraseña difieren entre el switch y DENIS | `show snmp user` (protocolo de autenticación y de privacidad del usuario) | IOS 15.2: SHA-1 y AES-128 en DENIS; introduzca de nuevo las contraseñas |
| «No answer from the device» | UDP 161 bloqueado, lista de acceso, usuario o comunidad erróneos, contraseña de privacidad errónea | `show snmp user`, `show snmp group`, la lista de acceso que nombran | Permita la dirección del servidor de DENIS en la lista de acceso; compruebe el usuario y las contraseñas |
| *ID de motor cambiado* | Se sustituyó el switch o se restableció su configuración SNMP | `show snmp engineID` | Confirme el nuevo ID de motor en *Red → Equipos* (vuelva a crear los usuarios si el ID de motor se cambió a propósito) |

**Una prueba desde otro equipo.** La lista de acceso solo permite el servidor de DENIS, así que ejecute la prueba allí, o añada
la dirección del equipo de prueba a la lista de acceso para la prueba y quítela después. El recorrido lee la tabla de reenvío
de la VLAN 20 (`dot1dTpFdbPort`); unas líneas de salida significan que la VLAN es legible, ninguna salida significa que está
callada:

```
# SNMPv2c: the read community with @ and the VLAN number
snmpwalk -v2c -c '<read community>@20' 192.0.2.2 1.3.6.1.2.1.17.4.3.1.2
# SNMPv3: the same user, the context vlan-20
snmpwalk -v3 -l authPriv -u denis-ro -a SHA -A '<auth password>' -x AES -X '<privacy password>' -n vlan-20 192.0.2.2 1.3.6.1.2.1.17.4.3.1.2
```

No deje las contraseñas en el historial del intérprete de órdenes: tecléelas cuando se le pidan o borre el historial después.

**Verificado con:** Cisco Catalyst 2960-X, IOS 15.2, con SNMPv3 `authPriv` (SHA-1 y AES-128) y con SNMPv2c y una comunidad de
escritura. Apagar un puerto y mover un puerto a la VLAN de cuarentena se verificaron en el laboratorio del propietario. Las
mismas dos acciones, la prueba de escritura y la lectura de las tablas de puertos, MAC y VLAN también se verificaron en el
entorno de pruebas DevNet de Cisco el 29 de octubre de 2026, en un Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) y en un
Catalyst C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3). Las imágenes de IOS XE más nuevas pueden rechazar la configuración SNMPv2c
antigua: use SNMPv3 allí (funciona a través de una VRF de gestión). Los switches de laboratorio virtual que no sirven ninguna
tabla de reenvío por SNMP (Cisco IOL) se leen solo para los puertos; DENIS no mueve ni apaga sus puertos.

### Deshacer, desviaciones y qué se anuncia

* **Activar** (*Red* → *Respuesta* → *Bloqueado actualmente por DENIS*, o la tarjeta del puerto en *Equipos*) requiere una
  confirmación ordinaria y ninguna contraseña, y funciona aunque el control de puertos esté desactivado. DENIS solo activa
  los puertos que **él** desactivó (su propio libro de acciones), tras comprobar que el índice sigue llevando el mismo nombre
  de puerto.
* Quitar un switch, o su comunidad de escritura, mientras los puertos que DENIS desactivó siguen apagados pide antes una
  confirmación: DENIS ya no podrá activarlos después; habría que hacerlo en el switch.
* **Desviación**: cada consulta periódica lee `ifAdminStatus`. Un puerto que DENIS desactivó y que se vuelve a encender (`no
  shutdown` en el switch, o el switch se reinició) se anota como *encendido fuera de DENIS*, registrado por `system`, y se
  anuncia. DENIS nunca lo vuelve a desactivar por su cuenta.
* **Reinicios**: en muchos switches un puerto desactivado por SNMP solo está apagado en la configuración en ejecución y vuelve
  a encenderse cuando el switch se reinicia, salvo que alguien guarde la configuración. **No se garantiza que un bloqueo de
  DENIS sobreviva a un reinicio del switch.** También ocurre lo contrario: si alguien guarda la configuración del switch mientras
  DENIS mantiene un puerto apagado (o en la VLAN de cuarentena), la configuración guardada también lo contiene. DENIS solo
  restablece la configuración en ejecución, así que tras un reinicio posterior el puerto puede volver a estar apagado (o en
  la VLAN de cuarentena). Guarde la configuración de nuevo cuando DENIS haya liberado el puerto. (Mejor estimación: por la forma en que los switches conservan su configuración, no probado en ninguno.)
* Todo bloqueo, activación, resultado *no confirmado* y desviación va a **todos los canales de alerta activados**, sin importar
  su puntuación mínima ni el modo de mantenimiento. Mientras haya alguna acción de DENIS en vigor, **Estado** muestra una
  advertencia que las cuenta. Los puertos que apagó el primer control de puertos (4.0 y 4.1, antes de 4.2) no tienen un final
  propio: **Estado** los nombra en una segunda nota, «actions made by DENIS through a route it no longer uses have no end
  time», con el recuento de puertos de switch (y de bloqueos hechos mediante la petición Block propia de un conector, el otro
  tipo así), y `GET /api/nac` lleva los recuentos como `without_end`, sobre los sitios que el lector puede ver (la nota cuenta
  todos los sitios). Todo el que puede ver *Red* ve la lista de puertos que DENIS apagó (quién, cuándo); solo los
  administradores ven el motivo y pueden activarlos.
* El registro de auditoría anota `nac.plan.refused`, `nac.disable`, `nac.disable.denied` (contraseña errónea, plan caducado,
  puerto renombrado), `nac.restore`, `nac.check`, `nac.drift` y `nac.settings`. Ninguna comunidad aparece nunca en ellos.

### El cuadro de respuesta y la cuarentena por VLAN (4.1)

Cada switch se ofrece además en el cuadro de respuesta (el botón Responder), con dos acciones. Los botones anteriores siguen
funcionando como antes.

* **Desactivar puerto** con una **duración** (la predeterminada es una hora; la permanente necesita una marca adicional).
  Cuando se acaba el tiempo DENIS vuelve a activar el puerto, y una liberación hace lo mismo. Es una acción por puerto físico,
  teclea el nombre del puerto para confirmar, el puerto se vuelve a leer justo antes del cambio, y un puerto que alguien activó
  entretanto se anota como *eliminado en otro sitio* y no se vuelve a desactivar.
* **Mover el puerto a la VLAN de cuarentena**. En el formulario del switch, en *Cuarentena por VLAN*, introduzca la VLAN que
  construyó para la cuarentena (de 2 a 4094, no de 1002 a 1005) y marque *He probado esta VLAN*. Sin la marca el switch no
  ofrece cuarentena. DENIS mueve **un puerto de acceso** a ella y de vuelta (Cisco IOS: `vmVlan`; otros switches:
  `dot1qPvid`, que es Experimental); nunca crea la VLAN, su DHCP, su puerta de enlace ni ninguna regla. Un dispositivo con
  dirección estática, y cualquier dispositivo OT, queda simplemente cortado hasta que se restaura el puerto. Se rechaza,
  confirme lo que confirme: un troncal o un miembro de EtherChannel (no hay una sola VLAN de acceso que cambiar: apáguelo a
  mano), el puerto de gestión, un puerto espejo, el puerto de la puerta de enlace o del propio DENIS, un puerto con más de un
  dispositivo o un vecino (un teléfono, un punto de acceso; esto cubre un enlace ascendente), una VLAN de voz, autenticación
  802.1X o MAC, una VLAN que no existe en el switch y un puerto que ya está en ella. El *rebote* opcional apaga y enciende el
  puerto una vez para que el dispositivo vuelva a pedir una dirección; está desactivado de forma predeterminada. Los detalles,
  los OID y lo que no se verificó están en
  [Control de puertos SNMP](nac/snmp.md#el-diálogo-de-respuesta-41-desactivar-un-puerto-o-moverlo-a-la-vlan-de-cuarentena).

## Switches en varios sitios

Cuando el inquilino tiene dos o más sitios (la captura local y uno o más agentes), el formulario del switch ofrece **Sitio**.
Un switch ligado a un sitio solo ubica los dispositivos de ese sitio: la misma dirección MAC en dos sitios son dos
dispositivos, cada uno ubicado en el switch de su propio sitio, y un cambio de topología (un dispositivo movido, un cambio de
VLAN, un dispositivo nuevo en un puerto vigilado) se genera sobre el dispositivo del sitio propio del switch. Un dispositivo
nuevo encontrado en un puerto vigilado se crea en el sitio del switch.

Un switch **no ligado** sigue funcionando como antes (es de todo el inquilino), pero no puede saber a qué sitio pertenece el
dispositivo de una MAC cuando dispositivos de dos sitios la comparten: no se asocia nada a tal MAC (se cuenta en
`denis_topology_ambiguous_mac_total`) en lugar de adivinar. Una vez que algún switch está ligado, el control de puertos (NAC)
pregunta solo a los switches ligados al sitio del propio dispositivo dónde está, y nunca actúa sobre un dispositivo de un sitio
a través de un switch de otro. Cuando solo un switch que no está ligado a ningún sitio ve el dispositivo, el cuadro de respuesta
lo dice («Only a switch that is not bound to this device's site sees it»), mientras el mapa sigue dibujando el dispositivo en
ese switch (4.5). Al guardar la lista, la consola conserva la asociación de cada switch (el formulario la devuelve): un cliente
de API que guarde la lista debe enviar también `site`, o desliga los switches.

**Dos personas guardando la lista (4.5).** `GET /api/switches` responde un `revision`; un `PUT` que lo cite se rechaza con 409
(`code: stale`, el `revision` actual) cuando la lista cambió entretanto, y la consola vuelve a leer la lista, así que un editor
abierto antes nunca quita un switch que añadió otra persona. Un `PUT` sin `revision` no se comprueba (un cliente de API
antiguo). La entrada de auditoría nombra los identificadores de switch que el guardado añadió, quitó y cambió. Una lista
guardada que no se puede leer es un error, nunca una lista vacía: no se olvida nada, y el bucle de consulta espera hasta poder
leerla de nuevo.

## Cómo se ubica un dispositivo

* Un dispositivo se dibuja en el puerto donde se **aprendió su dirección MAC**. Si se aprende en varios sitios, gana el puerto
  con **menos** otras MAC detrás: un puerto de acceso gana a un enlace ascendente.
* Un puerto que lleva a **otro switch que usted consulta** (lo dice LLDP), o que tiene **más de 24 MAC** detrás, es un troncal:
  lo que aprende es solo «en algún lugar más abajo», así que no se afirma que ningún dispositivo esté conectado a él. El
  dispositivo aparece en su puerto real una vez que se añade también el switch del que cuelga.
* Un vecino que **se anuncia por LLDP** (un punto de acceso, un teléfono) se dibuja con lo que dice y se empareja con el
  registro por su MAC de chasis.
* Las MAC en puertos de acceso que **no están en el registro** solo se cuentan (el mapa dice cuántas).
* **Una tabla leída a medias (4.5).** Cuando un switch deja de responder en medio de una tabla (ocupado, pérdida de paquetes
  tras los reintentos), la tabla se marca como leída solo en parte (el distintivo *Datos incompletos*), toda acción de puerto
  en ese switch se rechaza por ello, y un dispositivo ubicado a partir de ella no es seguro. Una tabla de reenvío Q-BRIDGE que
  falló a medias no se sustituye por BRIDGE-MIB (que muchos de esos switches rellenan solo para una VLAN). La consulta se guarda
  igualmente.
* **Un switch que no se lee desde hace un tiempo (4.5).** Cuando un switch que DENIS leyó hace poco ve un dispositivo, un switch
  leído por última vez hace más de dos lecturas (en pausa, o sin responder) no cuenta para el cuadro de respuesta; solo, su
  lectura antigua da el motivo «last placed ... minutes ago». El mapa sigue dibujando lo que decía la lectura antigua.
* **Puerto encontrado solo por número (4.5).** Cuando un anuncio LLDP no nombra ningún puerto que DENIS pueda emparejar por
  nombre y el puerto se encuentra solo por el número de puerto local de LLDP (el ifIndex solo en algunos switches), el
  dispositivo se muestra allí pero nunca como una ubicación de la que DENIS esté seguro (`via: lldp_number`, motivo
  `location_by_number`).
* **Aprendido en un puerto que el switch no nombró (4.10.1).** Cuando un segundo switch, leído hace poco, tiene el
  dispositivo solo en un puerto que no asoció a ninguna interfaz, el dispositivo puede estar enchufado allí: la
  ubicación en el primer switch se muestra, pero DENIS no está seguro de ella (motivo `no_ifindex`). Un puerto sin
  nombre que tiene también otros dispositivos lleva a otro sitio y no cuenta.
* **VLAN de Cisco arrastradas (4.5).** Las entradas de una VLAN que una consulta no alcanzó se toman de la consulta anterior solo
  cuando esa consulta leyó el mismo dispositivo (identificador de chasis, nombre, sysObjectID) y tiene como máximo tres horas.
  Si no, la VLAN cuenta como no leída y las acciones en sus puertos se rechazan.
* **Un dispositivo silencioso que el switch olvidó (4.6.0).** Un switch descarta una dirección MAC que no envía nada durante su
  tiempo de envejecimiento (a menudo cinco minutos), así que un televisor o un receptor encendido pero callado perdería su
  puerto en el mapa y se dibujaría bajo la puerta de enlace como «sin ubicar». El mapa lo dibuja entonces en el puerto donde se
  vio de verdad por última vez, marcado *visto por última vez en este puerto* (`via: "remembered"` en `GET /api/topology`),
  cuando se cumple todo esto:
  * El propio DENIS vio el dispositivo en la red en los últimos 15 minutos (captura, ARP, DHCP o un agente). La memoria nunca
    hace que un dispositivo esté presente; un dispositivo que DENIS no ha visto en los últimos 15 minutos no se dibuja allí.
  * Nada en la lectura actual lo ubica: ningún switch lo aprende en un puerto que ubique dispositivos, y no se anuncia. El switch
    en el que se vio por última vez no lo enumera ahora en ningún puerto. La lectura actual siempre gana.
  * El último avistamiento tiene como máximo 30 minutos, es el más reciente guardado para esa MAC, fue en un puerto de acceso
    conocido por su número (ifIndex), y ese puerto sigue activo, su enlace no ha cambiado desde entonces y es ahora un puerto de
    acceso.
  * El puerto no es un enlace ascendente. Un puerto que alguna vez aprendió la dirección propia de otro switch o de un router (un
    enlace LLDP a un switch que DENIS lee, el puerto raíz de spanning-tree o un puerto bloqueado, un vecino CDP o LLDP que es
    equipo de red, o la dirección de equipo de red en su tabla de reenvío o en el historial guardado de ese puerto) sigue siendo
    un enlace ascendente durante siete días, incluso tras una lectura fallida. Esta memoria se mantiene en el programa (como
    máximo 4096 puertos) y vuelve a empezar tras un reinicio a partir del historial guardado. Los avistamientos en esos puertos
    nunca se usan.

  Una observación Wi-Fi de un controlador gana a un puerto recordado. El lugar recordado es solo para el mapa y el panel del
  dispositivo: el cuadro de respuesta, las acciones de puerto, el registro de cambios y toda regla usan únicamente la lectura
  actual. Probado contra datos de prueba, todavía no en equipo real.
* **Una consulta de un switch cada vez (4.5).** El bucle de consulta, *Leer ahora* y la lectura antes de una acción de puerto se
  turnan, y una lectura nunca sustituye a una más nueva.

### Probar la credencial de escritura

De otro modo, una comunidad o un usuario de escritura erróneos se descubren en mitad de un incidente. `POST /api/switches/{id}/test-write` (administradores que pueden actuar, y solo mientras la aplicación está activada) la prueba sin cambiar nada: DENIS elige un puerto físico que está apagado, o sin enlace, sin ningún dispositivo aprendido en él, sin vecino y sin enlace a otro switch que lea, y que es un puerto de acceso normal según las mismas reglas que para una acción real. Vuelve a leer el puerto, fija `ifAdminStatus` en **el valor que el puerto ya tiene** y lo vuelve a leer. Si el switch no tiene tal puerto, DENIS lo dice y no escribe nada; desenchufe o apague un puerto sin usar, lea de nuevo el switch y vuelva a probar. La prueba se audita (`nac.write_test`), toma el bloqueo de una cosa cada vez del switch y sigue la misma regla de interruptor de laboratorio que una acción real para SNMPv3.

### Roles de puerto

Cada puerto en `GET /api/topology` (`switches[].ports[]`) lleva `role` y `role_reason`: `uplink` (lleva a otro switch que DENIS lee), `lag`, `trunk`, `management`, `infrastructure` (CDP o LLDP dice que ahí hay equipo de red), `unknown` (un puerto Cisco cuyo modo troncal DENIS no puede saber) o `access`. Las palabras salen de una sola función (`topology::port_role`), que lee los mismos datos por los que se rechaza el control de puertos, así que un puerto nunca tiene una palabra en el mapa y otra en un rechazo. La misma respuesta lleva `gateway` (`{asset_id, ip, mac, switch, port, confidence: "likely", evidence[]}`, o `null`): el dispositivo que DENIS trata hoy como puerta de enlace (según su propia ruta) y dónde dice un switch que está conectado.

### La puerta de enlace y lo seguro que está DENIS

DENIS busca el dispositivo que conecta su red con Internet a partir de varios testigos, y dice lo seguro que está. Ya no confía
solo en la dirección por la que encamina su propio equipo (errónea en una VLAN de gestión, detrás de un segundo router, o en un
recolector que no está en su red).

* **Lo que se dice a los clientes.** El router que los servidores DHCP entregan a los dispositivos (opción 3), contado en el
  tiempo. Tres avistamientos y un dispositivo que tiene esa dirección hacen que la puerta de enlace sea **seguro**.
* **Quién lleva el tráfico de Internet.** El dispositivo en el otro extremo de las tramas hacia y desde direcciones públicas.
* **La propia ruta de DENIS.** La señal de 4.1, que se mantiene como **probable**.
* **Un switch que encamina.** Un switch que DENIS lee y que dice que encamina (`ipForwarding`, `sysServices`) y tiene la
  dirección de puerta de enlace se muestra como la propia puerta de enlace y como el núcleo.
* **Una dirección virtual.** Una dirección VRRP, HSRP o GLBP es una sola puerta de enlace, sean cuales sean los routers que
  haya detrás.
* **Parecido.** Un dispositivo que la huella llama router, cuando no se sabe nada más, es **posible**.

Cuando la ruta y lo que se dice a los clientes apuntan a dispositivos distintos (un recolector en una VLAN de gestión, la caja
de un proveedor delante de su propio cortafuegos), el seguro se muestra primero y el otro se marca **no seguro**, con el motivo
en palabras. Se muestran las dos puertas de enlace que sirven cada una a sus propias redes. Cada tarjeta tiene **Por qué DENIS
lo cree**.

Un administrador puede **Confirmar** la puerta de enlace, **Cambiar…**, decir **Hay más de una…** o **Detectar de nuevo**
(olvidar lo confirmado a mano). Lo que confirmó una persona prevalece sobre toda inferencia, se audita y convierte al
dispositivo en intocable como la puerta de enlace que nombra la ruta; solo puede añadir un rechazo. El switch central (el switch
al que está conectada la puerta de enlace, o un switch de capa 3 en sí) es la parte superior del mapa; un administrador puede
nombrar otro. Los switches vistos por LLDP que DENIS no lee se muestran como cajas grises con **Añadir…** (el formulario se abre
con su dirección de gestión) y **Marcar como no gestionado** (un hub, un switch tonto).

Lo que DENIS no hace: no aprende la máscara ni la VLAN de cada concesión DHCP (las redes se muestran como grupos /24), no sondea
el número de saltos, así que un segundo router delante del suyo solo se ve como una discrepancia entre la ruta y lo que se dice
a los clientes, y no lee la ruta predeterminada de un switch de capa 3.

Spanning tree ayuda con los enlaces ascendentes: el puerto hacia el puente raíz y los puertos en estado de bloqueo se tratan
como enlaces ascendentes, así que nunca se apagan ni se mueven. La dirección de gestión de un vecino (LLDP) se conserva para el
paso «añadirlo».

### El cableado entre sus equipos (4.2, el mapa desde 4.3)

*Red* → *Mapa* dibuja sus switches, cortafuegos, routers y puntos de acceso con los cables entre ellos, el lado de Internet
arriba (la puerta de enlace y luego lo que hay detrás). Es donde se comprueba el cableado: DENIS muestra primero su mejor
estimación, usted la corrige una vez al configurar y después simplemente se muestra. Cada cable dice cómo lo sabe DENIS, en
palabras y por el patrón de la línea (nunca solo por el color):

* **confirmado** (continuo): el equipo lo anuncia él mismo, por LLDP o CDP, en un puerto con un solo vecino, y DENIS puede
  saber qué equipo es: por una dirección de su chasis que DENIS conoce para ese equipo o, para un switch que DENIS lee, porque
  ese switch anuncia a este de vuelta. Desde 4.6.2 un vecino que solo se empareja por el nombre o la dirección de gestión que
  envía es una **mejor estimación** (media: una sola trama puede llevar cualquier nombre o dirección), no marca el puerto
  como un enlace entre switches y no impide que las tablas de reenvío ubiquen ese equipo. Los nombres y direcciones se
  emparejan solo en el sitio propio del switch que anuncia, un nombre que comparten dos switches de un mismo sitio no empareja
  con ninguno, y cada sitio tiene sus propias cajas de red en la vista de capa 3 (dos sucursales que usan ambas
  192.168.1.0/24 son dos redes).
* **mejor estimación** (discontinuo, con lo seguro que está: alta, media, baja): a partir de las tablas de reenvío. Un puerto
  que solo lleva las direcciones propias de un dispositivo es el cable de ese dispositivo (alta). Un switch que DENIS lee cuya
  dirección propia se aprende en un puerto compartido se supone detrás de él (media); el equipo visto solo ahí se supone
  detrás de ese switch, puerto desconocido (baja). Un switch que no lee ninguna tabla de reenvío propia (el D-Link DGS-1100) se
  ubica desde la vista de los otros switches. Dos o más vecinos que se anuncian en un puerto los retransmite un equipo
  intermedio, así que no se consideran cableados ahí.
* **establecido a mano** (punteado): un cable que dibujó un administrador, o un puerto marcado como que lleva a equipo no
  gestionado. La marca se mantiene cuando escribe el puerto de forma distinta que el switch (`Gi1/0/5` por
  `GigabitEthernet1/0/5`): lo aprendido en el puerto se dibuja detrás de la caja de la marca (desde 4.6.2; antes se perdía del
  mapa).

Un cortafuegos que DENIS también lee como switch, o cuyas interfaces son un solo dispositivo en el registro, es una sola caja.
Donde DENIS no está seguro lo dice en **Donde DENIS no está seguro** y ofrece las opciones (*Sí, es correcto*, *Elegir el cable
yo mismo…*, *Un switch o punto de acceso que DENIS no lee*, *Un switch de escritorio compartido o un hub*); nunca presenta una
suposición como un hecho.

**Corregir un cable** (administradores): pulse **Añadir cable…** en el mapa (o arrastre desde el punto bajo una caja), haga clic
en el primer dispositivo y en el segundo; un cuadro en medio del mapa, *¿Qué puertos están conectados?*, pide los dos puertos
(de la lista del switch) y una nota, y usted pulsa *Confirmar el cable* (Esc o *Cancelar* vuelve a quitar el cable). El paso 5 de
configuración, *Cables de los que DENIS no está seguro*, le envía al mapa y de vuelta. Un cable dibujado a mano siempre gana a
toda suposición entre los mismos equipos o en el mismo puerto, se guarda para todos los administradores, sobrevive a un
reinicio, se escribe en el registro de auditoría con el valor antiguo y el nuevo, y se deshace con **Eliminar el cable** en el
panel del cable. Cuando el propio equipo anuncia otra cosa, se usa el cable que usted dibujó y el mapa muestra el conflicto. Un
puerto de switch con un cable dibujado a mano nunca se trata como un puerto de acceso normal para las acciones de puerto (más
advertencias, nunca menos). Desde 4.5 un cable conserva también el ifIndex del puerto: cuando el puerto se renombra más tarde
(un miembro de una pila renumerado), el puerto que ahora está en ese índice tampoco es un puerto de acceso.

Desde 4.5 todo cambio de los cables, las marcas de puerto (no gestionado, espejo), las puertas de enlace confirmadas, el switch
central y los niveles es un solo paso de leer, cambiar y escribir: dos administradores que cambian elementos distintos conservan
ambos su cambio, y una lista guardada que no se puede leer rechaza el cambio (500) en lugar de guardar una lista vacía encima de
todo.

La configuración (Red → Configuración de red, paso 5, *Cables de los que DENIS no está seguro*) hace sus preguntas a partir de
ellos y enumera *Redes y cortafuegos* (qué cortafuegos encamina qué red, y si DENIS además ve que es la puerta de enlace de esa
red). La API es `GET /api/topology/relations`, `POST /api/topology/links` y `DELETE /api/topology/links/{id}` (vea la referencia
de la API).

### Colocación manual de puertos (Experimental)

Algunos switches no pueden decir qué dirección MAC está en qué puerto. El **D-Link DGS-1100-08V2** (firmware 1.00.015) es uno: por SNMP expone solo el grupo system y `ifTable`/`ifXTable`. No responde ni a BRIDGE-MIB, ni a Q-BRIDGE-MIB (sin tabla de reenvío, sin objetos de VLAN) ni a LLDP, aunque escribir `ifAdminStatus` funciona. Es un límite del modelo, no de DENIS. DENIS rechaza entonces toda acción de puerto en él («sin tabla de reenvío»), lo cual es correcto y antes dejaba al administrador atascado.

Un administrador puede decir en su lugar «este dispositivo está en el puerto N»:

* **Dónde.** En el panel del dispositivo, en *Ubicación y respuesta*, **Ubicarlo a mano…** (un switch, un puerto de la lista de puertos de acceso normales que tienen enlace, mostrados con su rol, y una nota). El panel muestra entonces **ubicado a mano** con quién lo hizo y cuándo termina, y **Cambiar**, **Confirmar de nuevo** y **Borrar**. *Red → Equipos* muestra **Ubicados a mano…** (en el menú **⋯** de la fila y en su detalle) en un switch sin tabla de reenvío, con la lista de sus ubicaciones (confirmar de nuevo, borrar). La API es `GET/PUT /api/switches/{id}/manual-ports` y `DELETE …/{entry}`; fijar una requiere un administrador que pueda actuar, y todo cambio se audita (`nac.manual_port.set`, `nac.manual_port.clear`).
* **Solo donde DENIS no tiene una palabra mejor.** Una ubicación se rechaza cuando el switch informa una tabla de reenvío (nunca se anula; si aparece una después la ubicación se ignora), cuando el switch no se ha leído últimamente, cuando el puerto no es un puerto de acceso normal con enlace y nada anunciándose (no un enlace ascendente, troncal, agregación de enlaces, puerto de gestión ni un puerto con un vecino LLDP o CDP), cuando el dispositivo es el propio DENIS, la puerta de enlace, un servidor DNS o de directorio (por el tipo que usted le dio) o intocable, o cuando un switch que sabe más dice que el dispositivo está en otro sitio. Dos dispositivos en un puerto requieren que el administrador diga que compartirlo es intencionado.
* **Qué permite.** Solo **apagar** el puerto. Un movimiento de VLAN se rechaza para un puerto así (necesita lo que el switch dice sobre la VLAN del puerto). En el plan, el rechazo «sin tabla de reenvío» se convierte en **una advertencia que hay que marcar** («{who} placed a device on this port by hand on {date}. DENIS cannot verify what is on this port.»), el nombre del puerto tecleado se mantiene, y el dispositivo ubicado cuenta en «lo que esto corta», así que DENIS mismo, la puerta de enlace y los dispositivos intocables se rechazan como en cualquier puerto.
* **Cuánto dura.** 30 días (se muestra el final; un clic la confirma de nuevo), y no más allá de un cambio del enlace del puerto: DENIS lee `ifLastChange` y rechaza una ubicación hecha antes del último cambio del enlace, o cuando el switch no lo dice. Se rechaza cuando el puerto no tiene enlace, y cuando el propio DENIS está detrás del switch (otro switch aprende a DENIS en un puerto que lleva a él), porque entonces cualquier puerto podría ser el camino hacia DENIS. Es **Experimental**: necesita el segundo interruptor de laboratorio como toda acción nueva, además del interruptor de emergencia, el límite por hora y la contraseña como siempre.
* **Justo antes de escribir.** El switch se vuelve a leer; el enlace, los vecinos, la antigüedad y el cambio de enlace se juzgan de nuevo, y `ifAdminStatus` se lee y se vuelve a leer como en toda acción de puerto. No hay tabla de reenvío que comparar, así que la habitual comparación «los mismos dispositivos siguen detrás del puerto» se sustituye por esas comprobaciones.

Lo que DENIS no puede saber aquí: que el dispositivo esté realmente en ese puerto. La advertencia lo dice, y la fila de auditoría también. «El único camino conocido hacia DENIS» se juzga solo a partir de lo que informan otros switches.

## Vigilar puertos y VLAN, y lo que DENIS advierte

DENIS conserva un historial acotado de dónde se ha visto cada MAC (por switch, puerto y VLAN) y un registro de cambios, y un
cambio solo se cree cuando **dos consultas consecutivas coinciden**, así que una lectura inestable nunca genera nada. Un puerto o
una VLAN se puede **vigilar** (*Vigilar* en la tarjeta del puerto en *Red* → *Equipos*; solo administradores, hasta 64 de cada
uno, los puertos por ifIndex, así que solo se ofrece en switches que respondieron un mapa de puertos de puente). Cuatro reglas de
detección leen esto, vea [Reglas de detección](detection-rules.md): `port_move`, `new_on_port` (solo puertos y VLAN
vigilados), `vlan_change` y `fingerprint_changed` (que no necesita ningún switch). Los cambios de configuración a nivel de puerto
(PVID, estado administrativo cambiado por otra persona, vecinos que aparecen y desaparecen) se registran y se muestran en el
panel lateral, pero no alertan. El historial se puede explorar: `GET /api/topology/changes` y `GET /api/assets/{id}/locations`
([API](api.md)).

## Salud de puertos: tráfico, errores y reinicios (Experimental, 4.6.0)

Con la salud de puertos activada en un switch, DENIS lee además lo cargado que está cada puerto, si cuenta errores y si el switch
se reinició; guarda un historial corto por puerto y le avisa cuando cae un enlace que usted eligió o cuando ya no puede leer el
switch. Es **Experimental**: se ha probado solo contra un switch simulado, todavía no contra uno real (vea
[Qué está verificado y qué no](#qué-está-verificado-y-qué-no)). En esta versión eso significa:

* **Desactivada en un switch que ya estaba antes de la actualización**, hasta que un administrador la active. Su fila en *Red* →
  *Equipos* dice «Desactivado. DENIS lee los puertos de este switch, pero no lo cargados que están.» con **Activar**. Una tarjeta sobre la
  tabla (*Tráfico y errores*, solo administradores de toda la instalación) ofrece **Activar para todos**, **Elegir…** y
  **Dejarlos desactivados** para todo switch sobre el que nadie ha decidido aún, y la
  [guía de configuración](quickstart.md#2a-la-guía-de-configuración-su-primer-vistazo-a-la-red) muestra el paso *Activar los
  contadores de tráfico y de errores* mientras quede alguno. *Dejarlos desactivados* también es una decisión: esos switches salen
  de la tarjeta, y cada uno se puede activar más tarde en su fila.
* **Activada en un switch añadido después**: la marca *Leer los contadores de tráfico y de errores (solo lectura)* ya está puesta
  en el formulario de alta. Desmárquela para dejar los contadores desactivados en ese switch.
* **Solo lectura.** DENIS solo envía peticiones de lectura (`GET`, `GETNEXT`, `GETBULK`) con la comunidad o el usuario de lectura;
  para esto no se escribe nada en el switch y la credencial de escritura nunca se usa.
* **Unas 30 peticiones de lectura más por lectura** (mejor estimación: depende del número de puertos y de cuántas filas pone
  el switch en una respuesta), solo a la dirección de gestión del switch, dentro de la lectura normal y con su propio límite de
  tiempo de 5 segundos.
* **La lee este servidor de DENIS**, desde la red de gestión, nunca el agente de un sitio remoto. Un switch en un sitio remoto solo
  se lee si este servidor tiene una ruta o una VPN a su dirección de gestión (y un cortafuegos intermedio deja pasar el puerto
  UDP 161 desde este servidor). La consola dice «Read from this DENIS server» en cada switch y, para un switch ligado a un sitio
  remoto, «Este servidor necesita una ruta o una VPN hasta la dirección de gestión del switch.»
* **Historial de 8 días** de muestras de forma predeterminada (de 1 a 30) y, desde 4.6.0, cifras horarias de hasta un año, vea
  [Historial y su tamaño](#historial-y-su-tamaño).
* **Los umbrales son fijos en esta versión** y no son ajustes: errores en 3 de las 4 últimas lecturas buenas, uso igual o superior
  al 90 % de la velocidad del enlace en 3 de 4 (la marca termina cuando las 4 están por debajo del 80 %), un enlace vigilado caído
  en 2 lecturas seguidas, un switch que no se puede leer tras 3 lecturas programadas fallidas seguidas; vea además las filas de
  procesador, memoria, PoE y cambios de enlace más abajo.

### Qué se lee

IF-MIB estándar por SNMP v2c y v3 (RFC 2863), con el tiempo de actividad del switch (RFC 3418, y RFC 2790 donde el switch lo
tiene). Los identificadores son los de los textos de las MIB (documentado); cuáles ofrece de verdad un modelo concreto no se sabe
hasta que se lee un switch real.

| Objeto | Para qué |
|---|---|
| `ifHCInOctets`, `ifHCOutOctets` (64 bits) | bytes de entrada y salida de cada puerto: el tráfico. Se usan siempre que el switch los tenga |
| `ifInOctets`, `ifOutOctets` (32 bits) | lo mismo, solo cuando el switch no da ningún contador de 64 bits |
| `ifInErrors`, `ifOutErrors`, `ifInDiscards`, `ifOutDiscards` | errores y descartes de entrada y salida |
| `ifCounterDiscontinuityTime` | la marca propia del switch de que los contadores de un puerto volvieron a empezar |
| `sysUpTime`, `hrSystemUptime` | la hora de la lectura en el reloj del switch y si el switch se reinició |

Desde 4.6.0 una lectura pide además las cifras de procesador, memoria y Alimentación por Ethernet del switch, y las pruebas de
cambios de enlace de cada puerto ([Cifras del equipo](#cifras-del-equipo-procesador-memoria-tiempo-en-marcha-460),
[Alimentación por Ethernet](#alimentación-por-ethernet-460),
[Un enlace que no deja de cambiar](#un-enlace-que-no-deja-de-cambiar-460)); y, para un switch Cisco con la vigilancia activada,
tres marcas de tiempo de configuración ([Cambios de configuración](config-changes.md)).

La lista de puertos en sí (nombre, etiqueta, enlace, encendido o apagado, tipo, velocidad) es la que ya toma cada lectura
([Qué lee DENIS](#qué-lee-denis)); nada se lee dos veces. Los contadores solo se leen cuando la última medición de un puerto tiene
unos 4 minutos (vea *Una sola vía para cada lectura*), así que un **Leer ahora** justo después de una lectura programada no envía
ninguna petición de contadores.

**Contadores de 32 bits.** Un contador de bytes de 32 bits vuelve a cero tras 4 GiB, y DENIS no puede ver cuántas veces ocurrió
entre dos lecturas. Solo confía en un contador así mientras el tiempo entre dos lecturas es menor que la mitad de lo que el puerto
necesita a plena velocidad para contar hasta el máximo. Con el intervalo predeterminado de 5 minutos eso solo vale para un puerto
de 10 Mbit/s; un puerto más rápido con contadores de solo 32 bits dice «Este switch no lo ofrece» (deducido de la regla del
código, documentado). La mayoría de los switches gestionados tienen los contadores de 64 bits (mejor estimación).

### Qué muestra un puerto

La fila abierta de un switch enumera sus interfaces en cuatro grupos: **Puertos** (los físicos), **Agregaciones de enlaces**,
**Interfaces VLAN** y **Otras interfaces** (puente, túnel, loopback y todo tipo que DENIS no conoce). Los puertos y las
agregaciones de enlaces guardan historial; las interfaces VLAN y otras solo muestran su lectura actual. Un puerto sin etiqueta en
el switch muestra solo su nombre (sin paréntesis vacíos). *Mostrar como tabla* da lo mismo en una tabla con columnas que se
pueden ordenar.

**La velocidad del enlace y el tráfico medido son dos cosas distintas**, y la consola nunca las pone en una columna sin etiqueta:
la **Velocidad del enlace** es lo que el puerto puede llevar (2,5 Gbit/s se lee «2.5 Gbit/s»; «desconocida» cuando el switch no
lo dice, o solo da el máximo de 32 bits, que según RFC 2863 significa «más rápido que esto»); el **Tráfico de entrada** y el
**Tráfico de salida** son la media medida entre dos lecturas, y el **Uso** es el mayor de los dos como parte de la velocidad del
enlace (no se conoce cuando no se conoce la velocidad). Los errores y descartes son los recuentos entre las dos lecturas.

Al hacer clic en un puerto se abre su tarjeta: los valores actuales (bajo «Now», o «Últimos valores conocidos (no actuales)»), los
gráficos **Últimas 24 horas** y **Últimos 7 días**, los cambios que DENIS vio en el puerto (enlace activo y caído, encendido y
apagado, velocidad), los dispositivos conectados (un dispositivo silencioso que el mapa solo recuerda en este puerto aparece
aparte, bajo **Visto aquí por última vez**: el switch no lo enumera ahora, y el control de apagado del puerto, encima, actúa
sobre lo que está conectado ahora) y **Avisarme cuando este enlace se caiga**.

### Cuando un valor no se conoce

DENIS nunca muestra un cero que no midió. La lectura de cada puerto está en uno de estos estados, en palabras, nunca solo por el
color (entre paréntesis, el `state` de la API):

| La consola dice | Significa |
|---|---|
| un número (`current`) | las dos lecturas más recientes dieron una medición buena |
| Measuring: needs two readings (`measuring`) | la primera lectura tras activarlo, tras una interrupción o de un puerto nuevo: una tasa necesita dos |
| Not known: the switch restarted or its counters started again (`unknown`, `reset`) | el tiempo de actividad retrocedió, o la marca de discontinuidad propia del puerto se movió; la siguiente lectura vuelve a ser buena. Un recuento de errores o descartes que faltaba en la lectura del reinicio se cuenta a partir de las dos lecturas siguientes que lo tengan |
| Not known: the port list of the switch changed (`unknown`, `renumbered`) | el switch dio este número de puerto a otro puerto (otro nombre o tipo) |
| Not known: the reading was not plausible (`unknown`, `implausible`) | más tráfico del que el puerto puede llevar, los dos relojes discrepan o no pasó tiempo: DENIS no lo muestra |
| Not known: too long since the reading before (`unknown`, `gap`) | más de tres intervalos (al menos una hora) entre las dos lecturas, así que una media ocultaría demasiado |
| Partly read (`partial`) | el switch respondió solo parte de los contadores de bytes |
| Not offered by this switch (`unsupported`) | no hay contadores de bytes, o solo de 32 bits demasiado pequeños para este puerto |
| Skipped (`skipped`) | DENIS dejó los contadores fuera de esta lectura (tardaron más de 5 segundos), o la lectura no estaba permitida |
| Last known *time* (`stale`) | no hay una medición más nueva desde hace más de dos espaciados de muestra y un minuto (un espaciado de muestra es el intervalo, o el intervalo más 4 minutos cuando el intervalo es menor de 4 minutos: los contadores se miden como mucho cada 4 minutos); el número mostrado es antiguo y se etiqueta así. Un puerto sin enlace cuyos contadores no se movieron cuenta como medido en cada lectura. Una medición fechada más de dos intervalos (al menos 10 minutos) por delante del reloj del servidor también está desactualizada (vea *Cuando se atrasa el reloj del servidor*) |
| Could not be read from this server (`failed`) | el último intento de leer el switch falló; los últimos números conocidos se muestran aparte, con su hora |
| Counters are off for this switch (`off`) | la salud de puertos está desactivada para este switch |

Una lectura fallida dice «DENIS could not read switch … from this server». Nunca dice que el switch, o los dispositivos que hay
detrás, estén caídos: este servidor no obtuvo respuesta, y es todo lo que sabe.

**Huecos en un gráfico.** Un tramo de un gráfico sin una medición buena se dibuja rayado como hueco, nunca como cero, y la lista
*Huecos en este gráfico* bajo el gráfico (y el texto emergente) da el motivo en palabras (el switch se reinició o sus contadores
volvieron a empezar, cambió la lista de puertos, no plausible, demasiado desde la lectura anterior, leído en parte, omitido, no
ofrecido, midiendo) y la hora de la última medición válida anterior. Un puerto que no tenía enlace es un cero medido, no un hueco
(«Sin enlace»). Un tramo de más de tres pasos del gráfico en el que el switch no se leyó en absoluto es «Pérdida de supervisión: el switch no se leyó desde este servidor». El gráfico de 24 horas tiene pasos de 5 minutos, el de 7 días de 35 minutos.

### Vigilar un enlace

En la tarjeta de un puerto, un administrador de toda la instalación marca **Avisarme cuando este enlace se caiga** (como máximo
64 enlaces por switch; puertos físicos y agregaciones de enlaces, incluidos los enlaces ascendentes). DENIS lo dice entonces
cuando el enlace está caído en dos lecturas seguidas, y de nuevo cuando está activo en dos lecturas seguidas («Recovered after
…»). Un puerto que alguien apagó no es un fallo: un aviso abierto sobre él se retira sin un «recuperado». La vigilancia se
conserva por el número y el nombre del puerto: cuando el switch da al puerto otro número (tras un reinicio o un cambio de módulo)
y exactamente un puerto tiene el nombre antiguo, la vigilancia se mueve allí; cuando ninguno o varios lo tienen, el enlace no se
juzga hasta que se vuelve a marcar. Mientras el switch no se puede leer, sus enlaces vigilados son «no se sabe», no caídos. Los
puertos y VLAN vigilados para *movimientos* (arriba) son una lista aparte.

### Los eventos, y lo que no son

Tres eventos pasan por la campana y sus canales, igual que una interfaz de captura que cae: **un enlace vigilado está caído**,
**un switch se reinició** (una vez por reinicio, solo cuando el tiempo de actividad retrocedió y las pruebas son sólidas, vea
abajo) y **un switch no se puede leer desde este servidor** (tras tres lecturas programadas fallidas seguidas; se cierra con la
primera lectura buena). Las dos marcas, **errores** y **muy cargado**, se muestran en Equipos y en el Panel y solo van a la
campana, para editores y administradores. Las cifras y la tabla completa están en
[Condiciones de salud de puertos](#condiciones-de-salud-de-puertos-460).

Son **avisos**, categoría *Infraestructura*: nunca una alerta, nunca un incidente, nunca el inicio de una regla de detección, una
respuesta de regla, una sugerencia de bloqueo o una propuesta de Autopilot, y nunca un motivo para cambiar nada en un switch.
Quién ve qué aviso y qué va a los canales (el mínimo de cada canal, el modo de mantenimiento, la resolución en PagerDuty) está en
[cómo se lee un switch y qué se anuncia](#salud-de-puertos-cómo-se-lee-un-switch-y-qué-se-anuncia-460).

### En el Panel y en la página Estado

La lista **Requiere atención** del Panel muestra lo que necesita a una persona: incidentes de seguridad abiertos, un enlace
vigilado caído, un switch o un sitio que no se puede leer, una interfaz de captura caída, los informes incompletos de un sitio y
las marcas de puerto. Los elementos van en grupos, siempre en este orden: incidentes de seguridad, fallos, supervisión, huecos de
datos y notas (los informes incompletos de un sitio son un hueco de datos, un switch que este servidor no puede leer es
supervisión). Se muestran como máximo tres líneas por grupo y siete en total; **Mostrar todo** bajo un grupo abre el resto. Cada
línea dice la gravedad, qué pasó, su estado, desde cuándo y **Abrir**; un clic en la línea muestra sus detalles: dónde, desde
cuándo, cómo lo sabe DENIS («Leído por SNMP desde este servidor DENIS», el último intento y la última lectura válida) y el paso
siguiente. Un switch que este servidor no puede leer es **Loss of monitoring**: el estado del propio switch no se conoce, y las
condiciones de puertos de ese switch se pliegan en esa sola línea. Una lista vacía dice qué se está vigilando y qué no (switches
leídos, cuántos con contadores, enlaces vigilados, sitios que informan), no «todo bien». Cada persona ve solo los sitios que puede
leer. La respuesta que hay detrás es [`GET /api/attention`](api.md#requiere-atención).

Un incidente de seguridad abierto siempre va primero, sea cual sea su prioridad, y dentro de cada grupo los elementos van por
gravedad: una avalancha de elementos operativos (cincuenta enlaces caídos, sesenta comprobaciones que fallan) nunca expulsa un
incidente de la lista. Por qué: un incidente es una persona o un programa actuando en su red, y los elementos operativos a su
alrededor son a menudo su consecuencia o su ruido; un incidente marcado «revisar» sigue siendo uno que una persona tiene que
mirar. Las condiciones de un switch en pausa, o cuya salud de puertos está desactivada, no se enumeran: ese switch está «No
supervisado». Cuando no se puede leer la lista de comprobaciones de servicio, una línea lo dice en lugar de no mostrar ninguna
comprobación.

La página **Estado** tiene una tabla **Lecturas de los switches**: por switch la última lectura, la última buena, el retraso de las
lecturas, los fallos seguidos, lo que pasó con los contadores y las últimas 24 horas en cifras, con advertencias cuando un switch
no se puede leer, cuando las lecturas van retrasadas, cuando los contadores se omiten o no se ofrecen y cuando una política no
permite una lectura
([Operaciones](operations.md#advertencias-de-estado-que-señalan-datos-que-no-puede-ver)).

### Cifras del equipo: procesador, memoria, tiempo en marcha (4.6.0)

Con la salud de puertos activada, una lectura pide además las cifras propias del switch (solo lectura, en la misma lectura, en una
fase propia con un límite de 3 segundos que queda dentro del tiempo que ya tenían los contadores, un reintento por petición y como
máximo 256 filas de cualquier tabla). Cuáles de estas ofrece un switch concreto es una **mejor estimación**: los
identificadores son los de los textos de las MIB (documentado) y no se ha leído nada de un switch real.

| Cifra | Se pide en este orden | Objeto |
|---|---|---|
| Carga del procesador | solo de un switch que DENIS reconoce como Cisco: `cpmCPUTotal5minRev` (CISCO-PROCESS-MIB, `1.3.6.1.4.1.9.9.109.1.1.1.1.8`); después `hrProcessorLoad` (HOST-RESOURCES-MIB, media de los procesadores); después `100 - ssCpuIdle` (UCD-SNMP-MIB) | porcentaje |
| Uso de memoria | solo de un switch Cisco: el grupo 1, «Procesador», de CISCO-MEMORY-POOL-MIB (`ciscoMemoryPoolUsed` y `Free`; en IOS XE puede describir solo el grupo de un proceso, mejor estimación); después las filas `hrStorageRam` de `hrStorageTable`; después `memTotalReal` y `memAvailReal` (UCD-SNMP-MIB). Un switch que ejecuta Linux con net-snmp cuenta los búferes y la caché como usados; DENIS los descuenta donde el switch los enumera (`Memory buffers`, `Cached memory`, `memBuffer`, `memCached`; desde la 4.10.1, mejor estimación) | porcentaje del total |
| Tiempo en marcha | `sysUpTime` y `hrSystemUptime`, que toda lectura ya tomaba | se muestra como cifra desde 4.6.0 |

La consola muestra la cifra con la fuente que respondió (`GET /api/switches/{id}/device-health` la nombra en `sources`). Una cifra
que el switch no ofrece es «Este switch no lo ofrece» y no se juzga nada. Una cifra que no se pudo leer esta vez (se acabó el
tiempo, el switch calló) es «no se sabe»: una marca abierta pasa a gris y una despejada sigue despejada. Ninguna se muestra nunca
como 0 %, y ninguna dice que el switch esté caído. Desde la 4.11.0, una tabla de procesadores más larga que las
256 filas que DENIS lee también es «no se sabe»: una cifra sobre una parte de los procesadores no sería la del switch.

**Leer una tabla sube la carga del procesador del switch** (documentado por Cisco para tablas SNMP grandes; mejor estimación
para otras marcas), así que una cifra tomada durante una lectura incluye la lectura del propio DENIS. Por eso se prefiere la cifra
de 5 minutos y por eso `cpu_high` es una **marca** (solo campana, nunca un mensaje a un canal): el procesador al 90 % o más en 3 de
las 4 últimas lecturas que lo conocían, y termina cuando las 4 están por debajo del 80 %. `mem_high` es lo mismo con 90 % y 85 %.
Los umbrales son fijos en 4.6.0.

### Alimentación por Ethernet (4.6.0)

Si el switch ofrece POWER-ETHERNET-MIB (RFC 3621, documentado; qué modelos la implementan es una mejor estimación), una lectura
pide además la potencia, el estado, el consumo y el umbral de uso de cada grupo PoE y, solo cuando hay un grupo, el estado de
detección y la clase de cada puerto PoE.

* **Estado y clase, no vatios.** La MIB estándar no tiene una cifra para la potencia de un puerto, así que DENIS muestra el estado
  de un puerto PoE (desactivado, buscando, entregando potencia, fallo, prueba, otro fallo) y la clase, y lo dice (documentado).
* **`poe_fault`** (una marca, solo campana): un puerto informa un fallo mientras su alimentación está encendida, en 2
  lecturas seguidas. **`poe_budget`** (una marca, solo campana): la fuente informa un fallo, o el uso de un grupo PoE
  (a menudo un miembro de una pila) es igual o superior al umbral propio de ese grupo (90 % de su potencia cuando no
  da ninguno) en 3 de las 4 últimas lecturas. Los vatios mostrados son la suma de los grupos; la marca se juzga por
  grupo, así que los demás no ocultan a un miembro lleno. Los grupos que comparten su potencia también se juzgan uno
  por uno (mejor estimación).
* **¿Qué puerto es?** RFC 3621 no dice cómo se relaciona un puerto PoE (grupo y número) con una interfaz. DENIS asigna
  uno solo cuando exactamente el nombre de una interfaz física termina en `/<port>` dentro de ese módulo (de varios,
  el de los puertos integrados, `1/0/5` y no `1/1/5`), o cuando el switch tiene un grupo y tantos puertos PoE como
  puertos físicos; si no, el puerto PoE se enumera por su propio número y sin asignar. Toda respuesta dice cómo se
  asignó (`name` o `position`), y es una **mejor estimación** (verificado solo contra un switch simulado).
* Un switch sin PoE responde «no ofrecido», no un error. `GET /api/switches/{id}/poe` responde `200` con `"offered": false`.

### Un enlace que no deja de cambiar (4.6.0)

Una lectura anota un **cambio de enlace** en un puerto cuando su estado de enlace difiere de la lectura anterior, o cuando su propia
hora de «último cambio» se movió sin que el switch se reiniciara (ambas columnas son IF-MIB, RFC 2863, documentado). Se comparan
los números en bruto del reloj del switch, así que un reinicio o un contador de actividad que ha dado la vuelta es «sin pruebas»,
nunca un cambio (verificado). Un enlace que rebotó tres veces entre dos lecturas es **un** cambio anotado, que es todo lo que una
lectura puede ver.

* La tarjeta del puerto muestra el **número de cambios de enlace en las últimas 24 horas**.
* Para un enlace que usted vigila, la condición **`flapping`** se abre con 3 cambios anotados en 60 minutos y se
  cierra cuando pasan 60 minutos sin ninguno (campana y canales). Un switch que se lee con menos frecuencia que cada
  10 minutos se juzga en cambio por sus 6 últimas lecturas, porque una lectura anota un cambio. Antes de 4.6.0 un
  enlace que rebotaba entre lecturas no abría nada; si el recuento coincide con lo que una persona llamaría oscilación
  en un switch real es una mejor estimación.

### Historial y su tamaño

Se conservan dos clases de historial.

* **Muestras**, las cifras de tráfico y de errores de cada lectura y el registro de cada lectura: **8 días** de forma
  predeterminada, de 1 a 30, podadas cada hora según su propio periodo (independiente del periodo de eventos y alertas). El periodo
  es `port_history_days`, que se fija en *Retención de datos*, en la consola, o con `PUT /api/retention`.
* **Cifras horarias** (4.6.0), para un historial largo que no cueste una fila por puerto y lectura: `port_hourly` y `switch_hourly`
  contienen una fila por puerto y hora (tráfico, errores, cuántos segundos fueron buenos o desconocidos, cambios de enlace y el uso
  más alto) y una por switch y hora (procesador, memoria, PoE). Se conservan `port_rollup_days` (de 30 a 400, 90 de forma
  predeterminada; se fija igual, vea [Operaciones](operations.md#retención)) y como máximo 5 000 000 de filas, la hora más antigua
  primero.

Una hora se consolida cuando tiene al menos dos horas de antigüedad (más con un intervalo de lectura largo), como máximo 48 horas por
switch y por pasada, así que una parada larga se recupera en varias pasadas. Una hora en la que un puerto no tiene lectura no escribe
ninguna fila para ese puerto: un gráfico muestra ahí un agujero, nunca un «caído» adivinado. **Las muestras en bruto solo se eliminan
de las horas ya consolidadas**, así que una consolidación que falla o se retrasa no pierde nada de lo que conservan los ajustes
(verificado). La consolidación reparte una lectura a caballo entre dos horas exactamente como lo hace un gráfico, así que un gráfico
a partir de horas es igual a uno a partir de muestras en el mismo intervalo, salvo redondeo (verificado).

El gráfico de un puerto y el gráfico de cifras de un switch ofrecen **24 horas, 7 días, 30 días, 90 días y un año**
(`?range=24h|7d|30d|90d|1y`), como máximo 300 intervalos. La respuesta dice de dónde proceden los datos (`source`: `samples`,
`hourly` o `mixed`) y desde cuándo hay datos (`kept_from`); un intervalo más largo que lo conservado se dibuja desde `kept_from` en
adelante, sin rellenar.

**Tamaño** (mejor estimación, no medido): con 50 switches de 48 puertos leídos cada 5 minutos, 8 días de muestras son unos 200 a
400 MB más en la base de datos. Las cifras horarias de un switch de 48 puertos con todos los puertos activos son 48 x 24 = 1152 filas
al día, unas 104 000 en 90 días (aritmética). Un switch quitado de la lista se lleva sus filas; las filas de un puerto que el switch
ya no enumera desaparecen cuando su historial caduca. *Borrar todos los datos* también las borra.

### Condiciones de salud de puertos (4.6.0)

Con la salud activada en un switch, DENIS mantiene para él estas clases de condición. Cada lectura del switch se juzga como mala,
buena, ninguna de las dos, desconocida o nada que juzgar, y la condición se mueve según la tabla de abajo (se genera a partir del
código). Una lectura fallida es «desconocida» para todo puerto: un fallo abierto se queda y se pone gris, un puerto despejado no
abre nada, y el propio switch solo es «no se puede leer desde este servidor» tras tres fallos programados seguidos. DENIS nunca dice
que un switch, o un dispositivo detrás de él, esté caído porque falló una lectura. Un puerto que alguien apagó es «nada que juzgar»:
un fallo abierto sobre él se retira sin un mensaje de «recuperado». También una marca `errors` o `busy` en un puerto cuyo enlace ya
no está activo (un cable desenchufado): un puerto sin enlace no tiene tráfico que juzgar, y dejar la marca como «desconocida» lo
pondría en gris, a él y a todo el switch, mientras el puerto siga desenchufado. Probado solo contra un switch simulado.

<!-- port-conditions:begin -->

| Condición | Sobre | Mala cuando | Buena cuando | Lecturas malas seguidas para abrir (B) | Lecturas buenas seguidas para cerrar (G) | Canales |
|---|---|---|---|---|---|---|
| `unreadable` | un switch | falló una lectura programada | una lectura tuvo éxito | 3 | 1 | campana y canales |
| `link_down` | un enlace vigilado | el enlace está caído, ausente o caído en una capa inferior mientras el puerto está encendido | el enlace está activo | 2 | 2 | campana y canales |
| `errors` | un puerto con historial | errores de entrada o salida en al menos 3 de las 4 últimas muestras buenas | ningún error en las 4 últimas muestras buenas | 1 | 1 | solo campana |
| `busy` | un puerto con historial y velocidad conocida | uso igual o superior al 90 % en al menos 3 de las 4 últimas muestras buenas | uso inferior al 80 % en las 4 últimas muestras buenas | 1 | 1 | solo campana |
| `flapping` | un enlace vigilado | 3 o más cambios de enlace anotados en los últimos 60 minutos (6 lecturas, cuando tardan más) | ningún cambio de enlace en ese tiempo | 1 | 1 | campana y canales |
| `cpu_high` | un switch que ofrece su carga de procesador | procesador igual o superior al 90 % en al menos 3 de las 4 últimas lecturas que lo conocían | inferior al 80 % en las 4 últimas lecturas que lo conocían | 1 | 1 | solo campana |
| `mem_high` | un switch que ofrece su uso de memoria | uso de memoria igual o superior al 90 % en al menos 3 de las 4 últimas lecturas que lo conocían | inferior al 85 % en las 4 últimas lecturas que lo conocían | 1 | 1 | solo campana |
| `poe_fault` | un puerto PoE | el puerto informa un fallo mientras su alimentación está encendida | el puerto entrega potencia, busca o está desactivado | 2 | 2 | solo campana |
| `poe_budget` | un switch que ofrece su fuente PoE | la fuente está averiada, o el uso de un grupo PoE es igual o superior a su propio umbral (si no, 90 % de su potencia) en al menos 3 de las 4 últimas lecturas | por debajo de eso en las 4 últimas lecturas | 1 | 1 | solo campana |

| Desde | Mala | Buena | Ninguna | Desconocida | Nada que juzgar |
|---|---|---|---|---|---|
| clear | `pending` n=1; con n = B: `open`, **abierto** | clear | clear | clear | clear |
| `pending` | `pending` n+1; con n = B: `open`, **abierto** | clear | `pending` | clear | clear |
| `open` | `open` | `recovering` n=1; con n = G: clear, **recuperado** | `open` | `unknown` | clear, **retirado** |
| `recovering` | `open` (sin evento nuevo) | `recovering` n+1; con n = G: clear, **recuperado** | `recovering` | `unknown` | clear, **retirado** |
| `unknown` | `open` (sin evento nuevo) | `recovering` n=1; con n = G: clear, **recuperado** | `unknown` | `unknown` | clear, **retirado** |

<!-- port-conditions:end -->

### Salud de puertos: cómo se lee un switch y qué se anuncia (4.6.0)

Probado solo contra un switch simulado; todavía no se ha leído ningún switch real con ello.

**Una sola vía para cada lectura.** La programación y **Leer ahora** leen un switch de la misma forma, una tras otra (un bloqueo por
switch, en el que también espera la relectura antes de una acción de puerto). Con la salud activada, los contadores de tráfico y de
errores se leen dentro de la misma lectura, justo después de la lista de puertos, con su propio límite de 5 segundos; cuando se
agota, los contadores quedan «omitidos» en esa lectura y el resto del switch se lee como siempre. Los contadores solo se leen cuando
la última medición de un puerto tiene unos 4 minutos (3 minutos 30 segundos: un tic del bucle de holgura, ya que la medición se toma
un momento después de empezar la lectura), así que un **Leer ahora** justo después de una lectura programada (o un intervalo de
consulta de 60 segundos) no añade una segunda medición: la siguiente lectura mide todo el tramo. Una lectura entera puede durar como
máximo el intervalo y nunca más de 2 minutos; un switch que deja de responder a medias se corta ahí, las tablas que no alcanzó se
marcan como incompletas (la lectura es «leída con una tabla cortada») y el siguiente switch se lee a tiempo. Solo un corte de los
propios nombres de puerto deja un enlace vigilado como «no se sabe»; una tabla de alias, velocidad o estado cortada no lo hace. DENIS
solo lee (`GET`, `GETNEXT`, `GETBULK`) con la comunidad o el usuario de lectura; la credencial de escritura nunca se usa para esto.

**Se anota cada intento.** Cada lectura escribe una fila con su resultado: leído, sin respuesta desde este servidor, rechazado u otro
error, no permitido por la política de salida del inquilino (como máximo una fila así por intervalo), o leído con una tabla cortada;
y qué pasó con los contadores (leídos, en parte, omitidos, no ofrecidos por el switch, aún no tocaban, desactivados). Estado y la
tarjeta del puerto del switch leen estas filas. Se escriben para todo switch, con la salud activada o no.

**Cuando fallan las lecturas.** Un switch que falló tres lecturas seguidas se lee cada dos intervalos hasta que una lectura tiene
éxito (un **Leer ahora** correcto lo devuelve enseguida al calendario normal). «No se puede leer» se abre tras tres fallos
**programados** seguidos; un **Leer ahora** fallido nunca lo abre (alguien probando a mano una contraseña errónea), uno correcto lo
cierra. El aviso dice lo que vio este servidor: «DENIS could not read switch … from this server». Nunca dice que el switch, o un
dispositivo detrás de él, esté caído o desconectado.

**El estado de un switch** (Estado, Red -> Equipos, el mapa, la página de un dispositivo) se juzga a partir de su
intento más reciente. Un switch cuyo intento más reciente no estaba permitido por la política de salida del inquilino
es *No se sabe* (motivo `not_allowed`: no se preguntó nada), nunca *En buen estado*; sus condiciones abiertas (un
enlace que estaba caído) son *desconocidas* hasta que se vuelva a leer, y ningún aviso dice que hayan terminado. Tras
un intento fallido que todavía no lo ha convertido en «no se puede leer» (menos de tres seguidos), el switch conserva
su último estado según la última lectura que lo leyó, y ese estado queda desactualizado por sí solo cuando ninguna
lectura tiene éxito durante tres intervalos y dos minutos. Una clase de condición que esta versión no conoce (escrita
por una versión más nueva) es *No se sabe*, nunca se omite. La advertencia «no permitido» de Estado permanece mientras
sigan llegando las filas rechazadas (también cuando el switch se prueba cada dos intervalos tras los fallos), y un
switch no permitido no se enumera como «could not be read N times».

**Cuando se atrasa el reloj del servidor.** DENIS sella cada lectura con el reloj de este servidor. Cuando ese reloj iba adelantado y
luego se corrige (NTP arreglando un reloj de hardware erróneo, una máquina virtual restaurada desde una instantánea), los sellos
guardados quedan en el futuro. Un sello de más de dos intervalos, y al menos 10 minutos, por delante del reloj se toma como un
salto así: las lecturas programadas y **Leer ahora** siguen como si la última lectura no estuviera, la instantánea del switch se
guarda de nuevo, tocan los contadores, las filas nuevas se sellan con la hora corregida y un estado juzgado a partir de tal sello se
lee *No se sabe* (desactualizado) hasta que llega una lectura nueva. Por qué: de otro modo no se leería nada, y una tarea detenida
seguiría mostrando *En buen estado*, durante tanto tiempo como el reloj hubiera ido adelantado. Una corrección pequeña (unos
segundos) no es un salto. Las filas futuras permanecen en el historial hasta que el tiempo real las supera, así que un gráfico puede
acabar ahí en un hueco corto.

**`--passive-only` y el perfil OT.** Un switch que usted añadió se lee digan lo que digan estos, contadores incluidos: es una
dirección que usted introdujo, leída solo con la credencial de lectura, no un sondeo de la red. Si una instalación no debe enviar
nada en absoluto, no le añada switches. Las excepciones de sondeo por red (sin escaneo de puertos, sin ping) tampoco se aplican a
SNMP hacia un switch configurado. La política de salida de un inquilino sí: una dirección fuera de ella no se lee.

**Alta disponibilidad.** Solo el nodo activo lee switches; un nodo que pierde su concesión mientras un switch responde no escribe
nada de esa lectura.

**Qué se anuncia.** Las condiciones anteriores pasan a ser avisos en la campana, categoría **Infraestructura**, y van a los canales
por la vía habitual (el mínimo de cada canal, el modo de mantenimiento, el tope; un incidente de PagerDuty se resuelve cuando termina
la condición):

| Aviso | Quién lo ve | Canales |
|---|---|---|
| No se puede leer el switch {switch} desde este servidor, y «se puede volver a leer» | todo el que pueda leer el sitio del switch | sí (`warn`) |
| El enlace {port} de {switch} está caído, y «vuelve a estar activo» | todo el que pueda leer el sitio del switch | sí (`high`) |
| El switch {switch} se reinició (el tiempo de actividad retrocedió y la mayoría de los contadores volvieron a empezar) | todo el que pueda leer el sitio del switch | sí (`warn`) |
| El puerto {port} de {switch} tiene errores / está muy cargado, y su final | editores y administradores | solo campana |

Una condición a la que ya no queda nada que juzgar (salud desactivada, switch en pausa o quitado, enlace ya no vigilado, puerto
apagado) cierra su aviso sin un mensaje propio. Cada condición conserva un aviso mientras dura, cambie el nombre del puerto como
cambie (la clave es el identificador del switch y el número de puerto). Si DENIS se detiene entre anotar un cambio y generar su
aviso, el aviso se genera en la siguiente pasada del bucle de switches (en 30 segundos); un aviso generado dos veces es una sola
fila en la campana.

**Nunca una acción.** Esto son avisos, no alertas ni incidentes: de ellos no parte ninguna regla de detección, respuesta de regla,
sugerencia de bloqueo ni propuesta de Autopilot, y nunca se cambia nada en un switch por ellos.

**El registro de cambios** (*Cambios* en el switch, `GET /api/topology/changes`) anota además que el enlace de un puerto sube o baja
entre dos lecturas programadas (`port_link`), un reinicio del switch (`switch_restart`), un reinicio solo de su agente SNMP
(`snmp_restart`, sin aviso) y el desbordamiento de su tiempo de actividad a los 497 días (`uptime_wrap`).

**Historial.** Las muestras y las filas de lectura se conservan 8 días de forma predeterminada (de 1 a 30 días, `port_history_days`
de `PUT /api/retention` o la página *Retención de datos* de la consola) y se podan cada hora; las filas de un puerto que el switch
ya no enumera desaparecen cuando se pierde su historial ([Historial y su tamaño](#historial-y-su-tamaño)).

## Qué está verificado y qué no

El cliente SNMP (codificación y decodificación BER, GET, recorridos GETBULK y GETNEXT) se prueba contra secuencias de bytes
deducidas de las especificaciones, contra respuestas hostiles y corruptas (nunca entra en pánico; toda longitud está acotada) y
contra dos switches simulados independientes (uno escrito en Rust para las pruebas, otro en JavaScript para la prueba de navegador).
Se ha probado contra **dos switches reales: un Cisco Catalyst WS-C2960X-48TS-L** (IOS 15.2(7)E4, SNMPv2c y SNMPv3 con SHA-1 y
AES-128; lectura, control de puertos, movimiento a la VLAN de cuarentena, ubicación por LLDP; vea
[Control de puertos SNMP](nac/snmp.md#configuración-rápida-cisco-catalyst-2960-x)) **y un D-Link DGS-1100-08V2** (2026-10-01). El
D-Link responde a IF-MIB (nombres solo en `ifDescr`, «port1» a «port8»; `ifType`, `ifAdminStatus`, `ifOperStatus`), pero **sin
tabla de reenvío, sin mapa de puertos de puente y sin LLDP**, así que DENIS enumera sus puertos y no puede ubicar ningún
dispositivo en ellos. Responde a peticiones GETBULK mayores con `tooBig` (DENIS pide ahora menos filas por respuesta) y a un GET de
varias variables, una de las cuales le falta, solo con esa (DENIS empareja ahora las respuestas por OID y vuelve a pedir el resto).
Los fabricantes difieren (comunidades específicas por VLAN en algunos modelos Cisco, numeración local de puertos en LLDP, mapas de
puerto de puente a interfaz), así que lea el mapa con ojo crítico al principio y, por favor, informe de un switch que muestre algo
mal.

Control de puertos en el D-Link (un puerto vacío, a mano, con el propio código de conector de DENIS): un SET de `ifAdminStatus` con
la comunidad de escritura se aceptó y se releyó como apagado; el puerto volvió con un SET de vuelta a encendido; un SET con la
comunidad de **lectura** no obtuvo **ninguna respuesta** (silencio, no un estado de error) y no cambió nada; un puerto encendido
desde fuera de DENIS (`snmpset`) lo advirtió la siguiente consulta como desviación. Un plan a través de la consola se rechaza en
todo puerto de este switch («sin tabla de reenvío»), como debe ser. El rechazo del enlace ascendente se vio en el Catalyst 2960-X,
que tiene tabla de reenvío (desde 4.2 un enlace ascendente es en cambio una advertencia que marcar a mano; eso no se probó todavía
en el switch). **Todavía no verificado:** si un bloqueo sobrevive a un reinicio del switch (con y sin guardar la configuración) y el
rechazo del autobloqueo en hardware real; eso solo se prueba contra los switches simulados.

El cuadro de respuesta de 4.1 para switches (caducidad, una acción por puerto, desviación releída por el trabajo de reconciliación)
y la **cuarentena por VLAN** se probaron en el **Catalyst 2960-X** (`vmVlan`, las comprobaciones de VLAN, ampliación, liberación, el
rechazo del enlace ascendente) con SNMPv2c y SNMPv3, y por lo demás contra el switch simulado. No probado en ningún switch real: que
una escritura de `dot1qPvid` de Q-BRIDGE por sí sola mueva un puerto en un switch que no es Cisco, y qué hace el rebote en un
dispositivo real. Por eso la cuarentena por VLAN en un switch que no es Cisco lleva la etiqueta Experimental.

**La salud de puertos (4.6.0)** se ha probado solo contra el switch simulado: los contadores, las muestras, la regla «aún no toca»,
un enlace vigilado que cae y vuelve, un switch que deja de responder, un reinicio y las comprobaciones de alta disponibilidad.
Todavía no se ha leído ningún switch real con ella, así que no se sabe qué contadores ofrece un modelo concreto, con qué frecuencia
los actualiza y cómo informa de un reinicio.

Las adiciones de 4.6.0 (procesador, memoria, PoE, cambios de enlace y la consolidación horaria) se han probado del mismo modo, solo
contra el switch simulado: un switch que no ofrece ninguna (todo «no ofrecido», la lectura igualmente tiene éxito), un switch que
deja de responder dentro de la fase adicional (la lectura y sus muestras se escriben igualmente), tres rebotes de enlace entre
lecturas que abren un `flapping`, una cifra de memoria de 64 GiB sin desbordamiento, la consolidación igual a las muestras y una
consolidación que falla sin perder nada. **No verificado:** qué modelo real ofrece qué objeto de procesador, memoria o PoE y con qué
cifras (Cisco, Hewlett Packard Enterprise, D-Link, TP-Link y otros difieren); si `cpmCPUTotal5minRev` y el grupo de memoria
describen todo el switch en IOS XE y en una pila; la asignación de puerto PoE a interfaz en cualquier switch real; y cuánta carga
adicional ponen las lecturas extra en un switch pequeño.

Lo que significan los cuatro estados de un switch, comprobación o configuración supervisados está en
[Operaciones](operations.md#qué-significan-los-cuatro-estados).

## SNMPv3

Un switch se puede leer, y sus puertos controlar, con **SNMPv3** en lugar de SNMPv2c. Elija la **Versión de SNMP** en el formulario
del switch. Un switch configurado con SNMPv3 **nunca** se consulta con SNMPv2c: no hay retroceso, y una respuesta con un nivel de
seguridad inferior al de la petición se descarta.

**Qué se admite** (el modelo de seguridad basado en usuarios, RFC 3414):

| | Admitido |
|---|---|
| Niveles de seguridad | `authPriv` (firmado y cifrado, **recomendado**), `authNoPriv` (solo firmado), `noAuthNoPriv` (nada, solo para un laboratorio aislado) |
| Autenticación | HMAC-SHA-1 (RFC 3414) y HMAC-SHA-2: SHA-224, **SHA-256**, SHA-384, **SHA-512** (RFC 7860) |
| Privacidad | **AES-128** (RFC 3826); AES-192 y AES-256 se ofrecen pero son **experimentales** (los fabricantes derivan estas claves de formas distintas, DENIS usa el método de net-snmp) |
| No admitido | privacidad **DES** y autenticación **MD5** (ambas retiradas), traps e informs (DENIS solo consulta) |
| Peticiones | GET, GETNEXT, GETBULK y el único SET del control de puertos, con reintentos, tiempos de espera y tamaños de mensaje acotados |

**Recomendado:** `authPriv`, SHA-256 o SHA-512, AES-128, contraseñas de 8 a 128 caracteres (use largas). Use los protocolos más
fuertes que ofrezca el switch: el **Catalyst 2960-X con IOS 15.2 solo ofrece SHA-1 y AES-128**, así que elija SHA-1 y AES-128 para
él; sigue siendo mucho mejor que SNMPv2c.

**Dos usuarios, como con las dos comunidades.** El **usuario de lectura** se usa en cada consulta y solo necesita acceso de lectura.
El **usuario de escritura** se usa solo para apagar y encender un puerto y para moverlo a la VLAN de cuarentena y de vuelta (vea
[Desactivar un puerto](#desactivar-un-puerto)); dele acceso de escritura solo a `ifAdminStatus` (en un switch Cisco también
`vmVlan` para la VLAN de cuarentena, vea abajo), y manténgalo como un usuario distinto, para que la consulta nunca lleve permisos de
escritura. Deje vacío el nombre del usuario de escritura y DENIS se queda en solo lectura en ese switch. El control de puertos por
SNMPv3 está validado en el Catalyst 2960-X (SHA-1, AES-128) y, desde 4.2, no necesita *Permitir acciones experimentales (uso de
laboratorio)*, igual que SNMPv2c; los demás modelos de switch siguen sin probar. Las mismas reglas que para las comunidades se
aplican a las contraseñas: se guardan cifradas con la clave secreta de la instalación, la API nunca las devuelve ni se vuelven a
mostrar, nunca se registran ni auditan, se dejan fuera de las copias de seguridad (la restauración las vuelve a pedir), y una
contraseña vacía al guardar conserva la guardada **solo mientras la dirección del switch y el nombre de usuario sigan siendo los
mismos**. Tras un cambio de dirección o de usuario, introduzca de nuevo las contraseñas.

**Cómo funciona.** DENIS primero pide al switch su **ID de motor** (una petición no autenticada que responde todo agente SNMPv3),
convierte cada contraseña en una clave para ese motor (RFC 3414, apéndice A.2: la contraseña se resume sobre 1 MiB, el resultado se
guarda en memoria para que una consulta no lo repita) y después firma y cifra cada petición. El switch comprueba el mensaje contra su
propio reloj: un mensaje con más de 150 segundos de desfase, o anterior a un reinicio, se rechaza con un informe
`notInTimeWindows`, que va firmado, así que DENIS toma de él el recuento de arranques y la hora del switch y vuelve a preguntar (dos
veces como máximo). Una contraseña errónea, un usuario desconocido o un nivel que el usuario no tiene permitido aparece como una
frase sencilla en la línea del switch («The switch rejected the authentication. The authentication protocol is the most likely cause
...»; un «SHA» a secas en un switch significa SHA-1, no SHA-256, así que compruebe primero el protocolo y después la contraseña). Un
switch que no responde en absoluto dice «no answer from the device». Una contraseña de **privacidad** errónea es a menudo silencio,
porque muchos agentes simplemente descartan lo que no pueden descifrar.

**El ID de motor queda fijado (4.1.2).** Como la primera petición no está autenticada, alguien en el camino podría responderla por
otro switch. Por eso la primera consulta cuya respuesta está autenticada fija el ID de motor del switch, y el control de puertos solo
se envía a ese motor (un switch añadido antes de 4.1.2 se fija en su siguiente consulta). Si más tarde el switch responde con otro ID
de motor (se sustituyó o se restableció su configuración SNMP, o alguien responde por él), las consultas continúan, la línea del
switch en *Red → Equipos* se marca como *ID de motor cambiado* y su detalle muestra ambos ID, y desactivar o activar un puerto se
rechaza hasta que un administrador pulse **Confirmar el nuevo ID de motor**. Cambiar la dirección del switch descarta la fijación.
Dé a cada switch su propia contraseña de usuario de escritura: una clave localizada para un switch no sirve entonces nunca en otro.

**Lectura por VLAN de Cisco.** Con SNMPv2c un switch Cisco IOS da la tabla de reenvío de cada VLAN mediante `community@vlan`. Con
SNMPv3 DENIS lee en su lugar el **contexto** SNMP `vlan-<n>`, con el mismo usuario y claves. El grupo del switch debe tener permiso
para usar estos contextos (vea los pasos de Cisco abajo).

### Configurar SNMPv3 en un switch Cisco IOS (Catalyst 2960-X)

Ejemplo para un servidor de DENIS en `192.0.2.10`. Sustituya los nombres de grupo, usuario y contraseña. Haga primero el usuario de
lectura y pulse **Leer ahora** antes de añadir el usuario de escritura.

```
ip access-list standard DENIS-SNMP
 permit 192.0.2.10
!
snmp-server view DENIS-READ iso included
! write view: ifAdminStatus (switch a port off and on) and vmVlan (move a port to the quarantine VLAN)
snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
!
! read group: read-only, authentication and encryption required, also for the per-VLAN contexts
snmp-server group DENIS-RO v3 priv read DENIS-READ access DENIS-SNMP
snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ access DENIS-SNMP
! write group: may write only what the write view contains
snmp-server group DENIS-RW v3 priv read DENIS-READ write DENIS-WRITE access DENIS-SNMP
!
snmp-server user denis-ro DENIS-RO v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
snmp-server user denis-rw DENIS-RW v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
```

Después, en DENIS: *Red* → *Equipos* → añada o edite el switch → **Versión de SNMP: SNMPv3** → usuario `denis-ro`, nivel
`authPriv`, autenticación **SHA-1**, privacidad **AES-128** y las dos contraseñas. Para el control de puertos, abra *Permitir que
DENIS desactive puertos en este switch* e introduzca `denis-rw` y sus contraseñas.

**La vista de escritura necesita las dos líneas.** `1.3.6.1.2.1.2.2.1.7` (`ifAdminStatus`) es lo que escribe *Desactivar puerto*;
`1.3.6.1.4.1.9.9.68.1.2.2.1.2` (`vmVlan`, CISCO-VLAN-MEMBERSHIP-MIB `vmMembershipEntry.2`) es lo que escribe *Mover el puerto a la
VLAN de cuarentena*. Una vista de escritura con solo `ifAdminStatus` permite a DENIS apagar puertos, y todo movimiento de cuarentena
falla en el switch. Omita la segunda línea solo si nunca va a usar la VLAN de cuarentena. `show snmp view | include DENIS` muestra
lo que contiene cada vista. La segunda línea de contexto del grupo de lectura (`context vlan- match prefix`) es la que permite al
usuario de lectura leer la tabla de reenvío de cada VLAN; sin ella solo se lee la VLAN 1.

Notas: las líneas de usuario no aparecen en `show running-config` (las claves se guardan de una forma ligada al ID de motor SNMP del
switch, así que cambiar `snmp-server engineID` las invalida: vuelva a crear los usuarios). `show snmp user` las enumera. Las líneas
de contexto por VLAN son la parte que comprobar en su versión de IOS; si la tabla de reenvío de las VLAN distintas de la 1 sigue
vacía, eso es lo primero que mirar. DENIS nunca guarda la configuración del switch. Esto se configuró y leyó en un Catalyst
WS-C2960X-48TS-L con IOS 15.2(7)E4; la configuración rápida completa, con la vista de escritura para la VLAN de cuarentena, está en
[Control de puertos SNMP](nac/snmp.md#configuración-rápida-cisco-catalyst-2960-x).

### Configurar SNMPv3 en otro switch

Los nombres difieren, las piezas son las mismas:

1. Cree un **usuario SNMPv3 de solo lectura** con nivel de seguridad **authPriv**, autenticación SHA-256 o SHA-512 (SHA-1 si es lo
   único que hay), privacidad AES-128 y contraseñas de al menos 8 caracteres.
2. Dele una vista de lectura de al menos los árboles system, interfaces (IF-MIB), LLDP, BRIDGE-MIB y Q-BRIDGE-MIB (o todo el árbol
   `iso`).
3. Permita que lo use solo la dirección del servidor de DENIS (una lista de acceso o ACL de gestión, donde el switch la tenga).
4. Para el control de puertos, cree un **segundo usuario** asignado a un grupo con acceso de **escritura** solo a `ifAdminStatus`
   (`1.3.6.1.2.1.2.2.1.7`). El movimiento a la VLAN de cuarentena en un switch que no es Cisco escribe `dot1qPvid`
   (`1.3.6.1.2.1.17.7.1.4.5.1.1`), que entonces también debe estar en la vista de escritura.
5. Introduzca ambos en DENIS como arriba, pulse **Leer ahora** y compruebe que aparecen los puertos y las direcciones MAC.

Si el switch solo ofrece DES o MD5, DENIS no puede usar SNMPv3 con él: use SNMPv2c en una red de gestión.

**Verificación.** SNMPv3 se comprobó contra vectores de prueba de RFC, contra una segunda implementación SNMP independiente
(net-snmp, con SHA-1 y AES-128) y contra switches simulados (cada nivel y protocolo, contraseñas erróneas, un reloj desfasado, un
mensaje repetido, un intento de degradación), y después en un **Catalyst 2960-X** real (IOS 15.2(7)E4, SHA-1 y AES-128,
`authPriv`). No se ha probado en otra marca, así que trate las primeras lecturas de otro switch como una prueba.

**Todavía no admitido (solo SNMPv2c):** nada de esto cambia para los switches SNMPv2c; funcionan exactamente como antes.

## Detalles de la consola

Explicaciones que antes se imprimían en las pantallas de la consola. La consola muestra una versión breve tras el pequeño botón (i) junto a la etiqueta que explica; «Más en la documentación» dentro de él lleva aquí.

* Las líneas curvas muestran detrás de qué puerta de enlace está un dispositivo, no quién habla con quién: un solo recolector no puede ver el tráfico ordinario entre dispositivos. Las flechas discontinuas son conversaciones reales que DENIS decodificó para protocolos industriales (OT), mostradas en sitios de hasta 60 dispositivos. Los arcos punteados agrupan dispositivos de un mismo tipo. El color es el nivel de riesgo; los nodos atenuados no se han visto recientemente; un punto rojo marca alertas sin confirmar. Arrastre para desplazar; Ctrl o ⌘ + rueda (o pellizco) para hacer zoom.

<!-- source-sha256: 8c006c7d64aa7aba823d8c7aa94312b2b7b938ed9bcf0789c9094b3836f5e328 -->
