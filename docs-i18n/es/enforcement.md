# Aplicación

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/enforcement.md).*

<!-- enforcement-experimental -->
**La mayor parte de la aplicación es experimental.** En equipo real están validados el control de puertos de switch en un Cisco
Catalyst 2960-X (desactivar un puerto, moverlo a una VLAN de cuarentena; las mismas dos acciones se verificaron además en un
Catalyst C9300 y en un C9200CX en el entorno de pruebas DevNet de Cisco) y algunas acciones de cuatro conectores: UniFi en un
Cloud Gateway Ultra (bloquear un dispositivo mediante una política de cortafuegos, bloquear un flujo), FortiGate en un 40F
(bloquear un dispositivo, bloquear un flujo, cuarentena, finalizar sesiones), Palo Alto en un PA-220 (bloquear un dispositivo y
cuarentena mediante el grupo dinámico de direcciones, bloquear un flujo, finalizar sesiones) y MikroTik en un E50UG (bloquear un
flujo, cuarentena por dirección), cada una con su liberación (vea la tabla siguiente). Todas las demás acciones solo se han
probado contra una simulación local de la interfaz documentada del fabricante. Una acción puede dejar un dispositivo fuera de
su red, y un error en su propia configuración de cuarentena puede cortar más de lo que pretendía. Pruebe cada conector primero en
un dispositivo que pueda permitirse perder, y libérelo para comprobar el camino de vuelta.
<!-- /enforcement-experimental -->

La aplicación es la parte de DENIS que cambia algo en su red: bloquea un dispositivo, lo pone en cuarentena, apaga un puerto de
switch o finaliza sus sesiones. Todo lo demás de DENIS solo mira. La aplicación está **desactivada de forma predeterminada**,
actúa solo a través de equipos que usted haya conectado a propósito, y cada acción es la decisión de un administrador con sesión
iniciada, que se le muestra entera antes de ocurrir y se registra después.

Esta página explica cómo funciona la aplicación, qué hace y qué no hace cada acción, qué debe preparar usted por su lado y qué
está disponible hoy. La configuración de cada tipo de dispositivo está en su propia página, enumeradas al final.

*Comprobado contra el código el 2026-10-13, después de fusionar el último paquete de fabricante.*

## Qué está disponible hoy

* **Puertos de switch por SNMP.** Desactivar un puerto y mover un puerto a una VLAN de cuarentena están validados en un Cisco
  Catalyst 2960-X (IOS 15.2(7)E4, SNMPv2c y SNMPv3). En un D-Link DGS-1100 solo funciona apagar y encender un puerto; ese modelo
  no puede decir qué dispositivo está en qué puerto. Vea [Control de puertos SNMP](nac/snmp.md) y
  [Switches](switches.md#desactivar-un-puerto).
  Desde 4.3 cualquier otro switch gestionado con SNMP estándar se puede leer, y sus acciones de apagar un puerto y de VLAN de
  cuarentena existen como **Experimental**: desactivadas de forma predeterminada, necesitan antes una prueba de escritura y solo
  se han probado contra switches simulados
  ([detalles](switches.md#cualquier-switch-gestionado-con-snmp-estándar-experimental-43)).
* **Bloqueo, cuarentena y fin de sesiones mediante los conectores** (cortafuegos, UniFi, Meraki, AWS, Azure, NSX-T, Hyper-V,
  Proxmox, RADIUS Disconnect), por la vía general de abajo.
  Algunas acciones de UniFi, FortiGate, Palo Alto y MikroTik están validadas en dispositivos reales (la tabla siguiente dice
  cuáles); los demás conectores son Experimental.
* **La vía general**, con planes, duraciones, caducidad, permisos por acción, un libro de registro de acciones y una API
  (`/api/nac/actions/...`), está construida en el servidor, y **los 22 tipos de conector ya están en ella** (bloqueos de flujo,
  cuarentena, fin de sesiones y, donde el dispositivo las tiene, acciones de puerto; validada en el switch Cisco para SNMP,
  validada por acción en un UniFi, un FortiGate, un Palo Alto y un MikroTik, Experimental para el resto). En la consola se llega a
  ella con el botón **Responder…** de un dispositivo, un incidente, un puerto de switch o una conexión, que abre el cuadro de
  diálogo de respuesta (vea [Responder](#responder) y [El cuadro del plan](#el-cuadro-del-plan)), y mediante la API.

## Probado en equipo real

| Equipo | Probado | Estado |
|---|---|---|
| Cisco Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c y SNMPv3 | lectura, desactivar puerto, VLAN de cuarentena, liberación, ampliación, rechazo de enlace ascendente (desde 4.2 una advertencia que marcar a mano, aún no probada en el switch), ubicación por LLDP | **Validado** ([configuración](nac/snmp.md#configuración-rápida-cisco-catalyst-2960-x)) |
| D-Link DGS-1100-08V2 (firmware 1.00.015), SNMPv2c | lectura, apagar y encender puerto; sin tabla de reenvío, sin LLDP, sin VLAN por SNMP (un límite del modelo, los dispositivos se ubican a mano) | **Probado en parte**: apagar y encender un puerto funciona; la ubicación a mano es experimental ([configuración](nac/snmp.md#configuración-rápida-d-link-dgs-1100)) |
| Fortinet FortiGate 40F (FortiOS 7.2.3) | bloqueo de dispositivo (grupo de direcciones, liberado a mano en 3 s), bloqueo de flujo (efecto y liberación inmediatos), caducidad, ampliación, finalizar sesiones (una sesión SSH abierta cortada en 1-2 s), cuarentena mediante el grupo de direcciones (entra enseguida, acceso web bloqueado, liberada tras 5 minutos con el tráfico de vuelta en 1 s), limpieza | **Validado** para estas acciones; no probado: IPv6, HA, modo VDOM ([configuración](nac/fortigate.md#configuración-rápida-unos-10-minutos)) |
| MikroTik E50UG (RouterOS 7.21.4) | bloqueo de dispositivo, bloqueo de flujo, cuarentena por dirección, eliminar conexiones (con sus requisitos previos), liberación, caducidad, ampliación; con un hAP ax lite detrás: bloqueo y desconexión de un cliente Wi-Fi mediante CAPsMAN | **Validado** para estas; no probado: desactivar un puerto, IPv6 ([configuración](nac/mikrotik.md#configuración-rápida-unos-10-minutos)) |
| Palo Alto PA-220 (PAN-OS 10.1.14-h9) | prueba de conexión, bloqueo de dispositivo mediante el grupo dinámico de direcciones (sin commit, en efecto en 10 s, liberado en 8 s), bloqueo de un flujo con la regla de denegación estática y un commit (liberación antes de tiempo en unos 2,5 minutos), caducidad automática, ampliación, finalizar sesiones (una sesión SSH abierta cortada, Hecha en 3 s), cuarentena mediante el grupo dinámico (entrada y salida en unos 10 s), la etiqueta sobreviviendo a un reinicio del cortafuegos con un bloqueo activo | **Validado** para estas acciones; no probado: bloqueo mediante el grupo de direcciones estático, cuarentena mediante el grupo estático, volver a registrar una etiqueta perdida, HA, IPv6 ([configuración](nac/paloalto.md)) |
| Ubiquiti UniFi Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106), clave de API | bloqueo de dispositivo (política de cortafuegos), bloquear un flujo, liberación a mano, anticipada y al caducar; con un punto de acceso nanoHD en el laboratorio del propietario, 29 de octubre de 2026, solo para **clientes inalámbricos**: bloqueo por MAC del cliente (el teléfono no pudo volver a unirse; liberado a mano; caducidad automática tras 5 minutos) y desconexión del cliente inalámbrico | **Validado** para estas acciones; no validado: el bloqueo por MAC de un cliente por cable, las acciones de puerto ([configuración](nac/unifi.md)) |
| Cisco Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) y C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3), entorno de pruebas DevNet de Cisco, 29 de octubre de 2026 | lectura, prueba de escritura, desactivar puerto y liberarlo, VLAN de cuarentena y liberación, cada una confirmada releyendo el switch; no había ningún cliente conectado al puerto de prueba | **Verificado en el entorno de pruebas** (los mismos métodos están Validados en el 2960-X); no probado: tráfico de clientes, pilas, rechazos por LAG y troncal, LLDP |
| Cisco FTD 7.0.1-84 mediante FDM, entorno de pruebas DevNet de Cisco, 29 de octubre de 2026 (virtual) | prueba de conexión, bloqueo de dispositivo mediante el grupo de red con su despliegue, liberación, limpieza | **Verificado en el entorno de pruebas**, dispositivo virtual, no equipo real; toda otra acción de FDM es Experimental ([configuración](nac/ftd_fdm.md)) |
| Cisco Secure Firewall Management Center 7.7.12 mediante FMC, entorno de pruebas DevNet de Cisco, 29 de octubre de 2026 (virtual) | inicio de sesión, listados, objetos dinámicos, bloqueo de dispositivo mediante el objeto dinámico y liberación (vea la página del conector) | **Verificado en el entorno de pruebas**, dispositivo virtual, no equipo real; toda otra acción de FMC es Experimental ([configuración](nac/ftd_fmc.md)) |
| Amazon Web Services, cuenta de laboratorio (eu-central-1), 3 de noviembre de 2026 | bloquear un servidor mediante el grupo de aislamiento, cuarentena cambiando sus grupos de seguridad, liberación al caducar, rechazo de una dirección sin servidor y de servidores y redes protegidos | **Validado** para estas acciones, en un laboratorio en la nube ([configuración](nac/aws.md)) |
| Controlador TP-Link Omada 5.15.24.19 con un ER605 y un EAP110 | lectura, y el bloqueo de cliente propio del controlador; **el bloqueo y la liberación mediante DENIS todavía no se han probado** | El bloqueo de cliente no necesita ningún ajuste de laboratorio; lo que se probó está en [su página](nac/omada.md) |

La matriz siguiente dice, acción por acción, qué está *Built* y qué es *Experimental*.

**La validación es por acción** (4.2). Una acción validada en equipo real no muestra ninguna marca *Experimental* y no necesita ni
*Permitir conectores experimentales (uso de laboratorio)* ni *Permitir acciones experimentales (uso de laboratorio)*, por decisión
del propietario. Las demás acciones del mismo conector conservan la marca y los ajustes de laboratorio: en UniFi, el bloqueo por MAC de
un cliente que no es inalámbrico y las acciones de puerto; FortiGate no tiene ninguna pendiente; en Palo Alto, el bloqueo
mediante el grupo de direcciones estático, el grupo de cuarentena estático y el bloqueo de dominio; en MikroTik, desactivar un
puerto y el bloqueo de dominio. La marca *Experimental* aparece en el cuadro Responder como una píldora en el título, en el valor
*Mediante* y en el método que es Experimental en la lista *Mediante*, y solo donde se aplica.

## Matriz de capacidades

*Escrita a partir de las tablas de capacidades del código (`CAPS` en cada `src/nac_*.rs`) por `tools/gen-enforcement-matrix.py`; una prueba falla cuando la tabla siguiente difiere de lo que escribe el generador.* Los estados:

* **Built**: el código existe y se ha validado en equipo real. Un método marcado *(sandbox only)* se verificó en el entorno de
  pruebas del fabricante en un dispositivo virtual, no en uno físico: ya no es Experimental y no necesita interruptor de
  laboratorio, pero no se afirma para hardware.
* **Experimental**: el código existe y no se ha validado en equipo real. Necesita los interruptores de laboratorio.
* **Not built**: el conector todavía no lo hace en esta versión.
* **Unsupported**: el dispositivo o su interfaz no puede hacerlo de forma honrada, así que DENIS no lo ofrece. Se muestra como no
  disponible y nunca se finge.

Cada celda nombra además el método, el nombre que DENIS da a la forma en que se hace la acción. Cuando un conector tiene dos
métodos para una acción (por ejemplo, la cuarentena de MikroTik, Meraki y Palo Alto), se enumeran ambos con su propio estado.
«Built» y «Experimental» significan que el código existe; todos los conectores ofrecen sus acciones por la
vía de plan y aplicación (vea *Qué está disponible hoy*).

<!-- matrix:begin -->

| Conector | Bloquear dispositivo | Bloquear flujo | Bloquear dominio | Cuarentena | Desactivar puerto | Finalizar sesiones |
|---|---|---|---|---|---|---|
| [SNMP v2c & v3 (port shutdown & quarantine VLAN)](nac/snmp.md) | Unsupported | Unsupported | Unsupported | Built: `access_vlan` | Built: `if_admin_status` | Unsupported |
| [Fortinet FortiGate](nac/fortigate.md) | Built: `address_group` | Built: `deny_rule` | Experimental: `fqdn_group` | Built: `quarantine_group` | Unsupported | Built: `session_clear` |
| [Palo Alto PAN-OS](nac/paloalto.md) | Built: `dynamic_group`; Experimental: `address_group` | Built: `deny_rule` | Experimental: `url_category` | Built: `quarantine_dynamic_group`; Experimental: `quarantine_group` | Unsupported | Built: `session_clear` |
| [OPNsense](nac/opnsense.md) | Experimental: `alias` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_alias` | Unsupported | Experimental: `state_kill` |
| [SonicWall](nac/sonicwall.md) | Experimental: `address_group` | Unsupported | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Check Point](nac/checkpoint.md) | Experimental: `group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Juniper SRX](nac/juniper.md) | Experimental: `address_set` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_set` | Unsupported | Experimental: `session_clear` |
| [WatchGuard Firebox](nac/watchguard.md) | Experimental: `blocked_sites` | Unsupported | Not built: `name_block` | Unsupported | Unsupported | Unsupported |
| [MikroTik RouterOS](nac/mikrotik.md) | Built: `address_list`, `block_client_mac` | Built: `deny_rule` | Experimental: `dns_static` | Built: `quarantine_list`; Not built: `access_vlan` | Experimental: `ethernet_disable` | Built: `disconnect_client`, `conntrack_remove` |
| [Ubiquiti UniFi](nac/unifi.md) | Built: `fw_policy`, `block_sta` | Built: `fw_flow` | Unsupported | Experimental: `port_profile` | Experimental: `port_disable` | Built: `kick_sta` |
| [Cisco Meraki](nac/meraki.md) | Experimental: `client_policy_blocked` | Unsupported | Unsupported | Experimental: `group_policy`; Not built: `access_vlan` | Experimental: `port_disable` | Unsupported |
| [TP-Link Omada](nac/omada.md) | Built: `client_block` | Unsupported | Unsupported | Not built: `client_vlan` | Not built: `port_disable` | Unsupported |
| [Cisco Catalyst 9800 wireless controller (WLC)](nac/ciscowlc.md) | Unsupported | Unsupported | Unsupported | Unsupported | Unsupported | Experimental: `client_delete` |
| [Cisco Adaptive Security Appliance (ASA)](nac/asa.md) | Experimental: `object_group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Experimental: `clear_conn` |
| [Cisco Secure Firewall Device Manager (FDM)](nac/ftd_fdm.md) | Built: `network_group (sandbox only)` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Cisco Secure Firewall Management Center (FMC)](nac/ftd_fmc.md) | Built: `dynamic_object (sandbox only)`; Experimental: `network_group` | Experimental: `deny_rule` | Not built: `name_block` | Experimental: `quarantine_dynamic_object`, `quarantine_network_group` | Unsupported | Unsupported |
| [VMware NSX-T Data Center (NSX-T)](nac/nsx.md) | Experimental: `dfw_group` | Experimental: `deny_rule` | Unsupported | Experimental: `quarantine_group` | Unsupported | Unsupported |
| [Amazon Web Services security groups (AWS)](nac/aws.md) | Built: `isolation_sg` | Unsupported | Unsupported | Built: `security_group_swap` | Unsupported | Unsupported |
| [Microsoft Azure network security groups (NSG)](nac/azure.md) | Experimental: `isolation_nsg` | Experimental: `deny_rule` | Unsupported | Experimental: `nsg_swap` | Unsupported | Unsupported |
| [Microsoft Hyper-V](nac/hyperv.md) | Experimental: `port_acl_deny_all` | Experimental: `deny_rule` | Unsupported | Experimental: `access_vlan` | Experimental: `vnic_disconnect` | Unsupported |
| [Proxmox Virtual Environment (VE)](nac/proxmox.md) | Experimental: `vm_firewall_drop` | Experimental: `deny_rule` | Unsupported | Experimental: `quarantine_ipset` | Experimental: `link_down` | Unsupported |
| [RADIUS Change of Authorization (CoA)](nac/radius_coa.md) | Unsupported | Unsupported | Unsupported | Unsupported | Unsupported | Experimental: `radius_disconnect`, `radius_disconnect_session` |

De las 132 celdas (22 conectores, 6 acciones; una celda con dos métodos cuenta por el mejor): 22 son Built, 47 Experimental, 10 Not built y 53 Unsupported.
22 de los 22 conectores tienen código para al menos una acción.

<!-- matrix:end -->

Los métodos `block_client_mac` y `disconnect_client` de MikroTik están verificados en la nueva pila `wifi` (un punto de acceso bajo
un gestor CAPsMAN, 4.5). Un cliente del antiguo paquete `wireless` o del antiguo CAPsMAN no está admitido y se rechaza salvo que
los dos interruptores de laboratorio estén activados ([MikroTik](nac/mikrotik.md)).

Por qué una celda dice Unsupported, en resumen:

* **Un cortafuegos, un SRX, NSX-T o un servicio en la nube no tiene puerto de acceso**, así que no se ofrece *Desactivar puerto*. Una
  instancia en la nube tampoco tiene un puerto de switch.
* **Un switch** no puede bloquear un solo dispositivo en un puerto y no expone ningún filtrado de tráfico mediante las tablas
  estándar que usa DENIS; apagar y encender un puerto no finaliza las sesiones de un dispositivo.
* Los grupos de seguridad de **AWS** solo permiten tráfico, así que no pueden contener una regla de denegación.
* **Meraki** sustituye toda la lista de reglas del cortafuegos MX en una sola llamada, y DENIS no reescribe reglas que no le
  pertenecen. Meraki no documenta ninguna forma de finalizar una sesión.
* **Bloquear dominio**: un switch, un grupo de seguridad en la nube, un hipervisor y RADIUS no conocen nombres de host; UniFi y Omada
  no se ofrecen porque DENIS no encontró ninguna interfaz documentada para crear una regla por nombre (vea *Bloqueo por nombre de
  dominio*); los demás cortafuegos aún no están construidos.
* **WatchGuard** Blocked Sites funciona solo por dirección y no ofrece ningún grupo al que un administrador pueda hacer referencia
  mediante la interfaz que usa DENIS.
* **RADIUS** Disconnect finaliza una sesión y no es un bloqueo, RADIUS no puede filtrar tráfico, y una cuarentena por CoA la vuelve a
  aplicar el servidor RADIUS en el siguiente inicio de sesión, así que la cuarentena de verdad corresponde a su servidor de
  políticas.
* Donde la interfaz no ofrece finalizar sesiones (SonicWall, Check Point, FDM, FMC, NSX-T, Hyper-V, Proxmox, AWS, Azure), no se
  ofrece *Finalizar sesiones*.

## Bloqueo por nombre de dominio (4.5, Experimental)

*Bloquear dominio* (`block_domain`) impide que todos los dispositivos detrás de un cortafuegos o router lleguen a un **nombre**
(`example.com`, opcionalmente «y lo que hay debajo»: `www.example.com`, `cdn.example.com` ...). Sirve para nombres de una de sus
propias listas de amenazas (*Alertar y preparar un bloqueo*, vea [Listas de amenazas](threat-lists.md)) y para un nombre que
usted escriba o elija en Responder. **Todo lo de aquí es Experimental: el bloqueo por nombre de ningún conector se ha probado en
equipo real** (solo en los dispositivos simulados de DENIS), así que cada uno necesita los dos interruptores de laboratorio, y
ninguna fila de la tabla validada lo nombra.

**Es una política de toda la red, no un bloqueo de un dispositivo.** El plan lo dice con palabras sencillas («All devices behind this
firewall»): el bloqueo no depende de qué dispositivo visitó el nombre. Aplicarlo necesita el permiso para **bloquear conexiones** (un
bloqueo por nombre es una regla del mismo tipo que un bloqueo de conexión; no hay un permiso aparte), de nuevo la contraseña, el
motivo, el límite de tiempo, el interruptor de emergencia, el límite por hora y los interruptores de laboratorio, exactamente como
cualquier otra acción. La liberación, la caducidad y la limpieza de restos funcionan como en las demás: los objetos llevan el nombre
`denis-<tag>-<id>` y una marca en su comentario o descripción, y se vuelven a encontrar como huérfanos.

| Conector | Cómo (método) | Evidencia |
|---|---|---|
| FortiGate | `fqdn_group`: un objeto de dirección de tipo `fqdn` (y con «y lo que hay debajo», un objeto `wildcard-fqdn` `*.name`) en un grupo de direcciones que **usted** creó y usa como destino de su propia política de denegación. Necesita el ajuste *Domain block address group*. | documentado (tipos de dirección de FortiOS); no verificado |
| Palo Alto PAN-OS | `url_category`: una categoría URL personalizada `denis-<tag>-<id>` y una regla de seguridad de denegación arriba que la usa, y después un commit (las mismas reglas de commit acotado que el bloqueo de flujo; necesita *Permitir que DENIS cree reglas de denegación*). | mejor estimación (entradas de categoría URL personalizada y `*.` para subdominios); no verificado |
| MikroTik RouterOS | `dns_static`: una entrada DNS estática (`type=FWD`, `match-subdomain`, `address-list` = la lista de nombres propia de DENIS `<block list>-names`) para que las direcciones que el router aprende para el nombre vayan a esa lista; la cadena de DENIS con el mismo nombre descarta el tráfico **hacia** ellas, salvo hacia direcciones privadas, internas y protegidas y resolutores DNS. Necesita *Permitir que DENIS cree reglas de denegación*. | mejor estimación (`address-list` en una entrada DNS estática); no verificado |
| UniFi | **No ofrecido.** La consola tiene una coincidencia de dominio en las políticas de cortafuegos, pero DENIS no encontró documentación de ese campo en la interfaz que usa; los nombres de campo serían una mejor estimación. | documentado que la consola puede; la interfaz no está documentada |
| TP-Link Omada | **No ofrecido.** El filtrado de URL es un ajuste del controlador; DENIS no encontró ninguna llamada documentada de la interfaz que cree una regla así. | mejor estimación de que no hay ninguna documentada |
| Cualquier otro conector | No ofrecido (OPNsense, Check Point, Juniper, SonicWall, WatchGuard, ASA, FTD: *no construido*; switches, nubes, hipervisores, RADIUS: sin concepto de nombre en esa capa). | |

**FortiGate y MikroTik bloquean un nombre por sus direcciones.** Ambos convierten el nombre en las direcciones a las que resuelve, así
que el plan resuelve el nombre ahora y rechaza el bloqueo cuando alguna respuesta es una dirección que DENIS nunca bloquea (privada,
interna o especial, una dirección protegida, la de DENIS, la del administrador o la del propio equipo, un resolutor DNS), nombrando
las direcciones. El plan dice que las direcciones pueden cambiar después de aplicar el bloqueo. En MikroTik la cadena de DENIS tampoco
descarta nunca esas direcciones más tarde; en FortiGate una respuesta posterior es cosa de FortiOS (vea
[FortiGate](nac/fortigate.md)). PAN-OS compara el nombre en una categoría URL y no se ve afectado.
Mientras un bloqueo así está en vigor, la comprobación horaria de las acciones resuelve de nuevo el nombre (un resolutor que no
responde en unos segundos es «no determinable» en esa hora; una comprobación que dura mucho continúa con los nombres siguientes en la
hora siguiente). Cuando el nombre resuelve ahora a una dirección que DENIS nunca bloquea, DENIS lo dice en un aviso, una vez por cada
conjunto de direcciones. El bloqueo sigue en vigor hasta que una persona lo libera (el aviso lo dice), lo haya hecho quien lo haya
hecho: una persona, una regla o el autopilot. DENIS nunca lo levanta por su cuenta por esto; una liberación a mano siempre es posible,
y un bloqueo temporizado sigue terminando cuando se acaba su tiempo.

Lo que un bloqueo por nombre **no** hace: actúa sobre el nombre que pide el dispositivo. Un dispositivo que resuelve nombres en otro
sitio (DoH, DoT), usa una respuesta en caché, se conecta por dirección u oculta el nombre del servidor (ECH) aún puede pasar. Bloquea
el **sitio, nunca una ruta**: una dirección web con ruta en **HTTPS** no se puede bloquear (DENIS y el cortafuegos ven solo el nombre),
así que se rechaza con esa frase; una dirección web con ruta en **HTTP** sin cifrar solo puede convertirse en un bloqueo en un
conector con un objeto URL (PAN-OS arriba).

**Nombres que DENIS nunca bloquea** (cada rechazo dice cuál): los puntos de conexión de actualización, licencia e IA del propio DENIS,
los nombres de resolutores DNS públicos conocidos, el nombre de gestión del propio conector, los nombres locales (`localhost`,
`home.arpa` ...) y sus **nombres protegidos** (`protected_names` en `GET /api/nac` y `PUT /api/nac/settings`). Un bloqueo de
«example.com y lo que hay debajo» también se rechaza cuando cubriría un nombre protegido. Se rechazan un sufijo público (`com`,
`co.uk`) o una sola etiqueta.

**La alternativa que siempre existe: bloquear las direcciones.** DENIS resuelve ahora el nombre y ofrece el bloqueo existente por
direcciones para las que obtuvo. Se etiqueta como **solo direcciones, pueden cambiar** e indica cuántos otros nombres vio el DNS
pasivo en las mismas direcciones (una red de distribución de contenidos comparte una dirección entre muchos sitios). El plan lleva
dos advertencias que usted marca: que las direcciones pueden cambiar y (si hay otros nombres) que esos sitios también pueden quedar
bloqueados. Desde una lista, cuando ningún conector puede bloquear el nombre, el bloqueo preparado es un bloqueo de conexión desde el
dispositivo que preguntó hacia la primera dirección resuelta.

**Desde una lista.** Una lista puesta en *Alertar y preparar un bloqueo* crea un bloqueo preparado por (lista, entrada) en *Esperando
su aprobación*, como máximo 50 a la vez (una lista envenenada no puede inundar la cola). Nunca se ejecuta: usted lo abre en Responder,
lee el plan y da su contraseña. Una lista puesta en *Bloqueo automático* (**Experimental, desactivado de forma predeterminada**)
aplica un bloqueo por nombre por sí sola solo mientras la *aplicación automática* está activada con los dos interruptores de
laboratorio, solo en un conector que ofrezca el bloqueo por nombre, durante como máximo la duración automática, dentro del límite
horario de acciones automáticas, una vez por nombre y día, y nunca cuando el plan tiene una advertencia o un rechazo (así que nunca
la alternativa por direcciones). Desde la 4.10.1 un plan advierte cuando **5 o más dispositivos usaron el nombre en los últimos 7 días**, así que la automatización deja un nombre así a una
persona: puede ser uno con el que trabaja su red, o la lista puede haber sido manipulada. DENIS cuenta los dispositivos a partir del
[DNS pasivo](passive-dns.md); mientras está desactivado, o todavía no ha recogido nada, DENIS no puede saberlo y la automatización deja todos los nombres a una persona (una persona lo lee como una nota del plan). Todo bloqueo automático se audita (`nac.automation.lists.run`) y se anuncia con un enlace para
deshacerlo.

## Ajustes para bloqueos de flujo en un conector

Un conector que puede bloquear un flujo con una regla de denegación tiene dos ajustes más en su formulario (en Safety):

* **Como máximo este número de reglas de denegación de DENIS** (`max_managed_rules`, 50 de forma predeterminada, de 1 a 1000). DENIS rechaza un bloqueo de flujo nuevo (código `max_rules`) cuando ya gestiona ese número de reglas en este conector. Liberar un bloqueo libera un hueco.
* **Redes entre las que enruta este cortafuegos** (`routed_networks`, una lista de redes como `10.0.0.0/24`; solo en cortafuegos que están en el camino del tráfico: MikroTik, FortiGate, PAN-OS, OPNsense, Check Point, Juniper SRX, ASA, FDM y FMC, y desde 4.2 UniFi, SonicWall y WatchGuard). Cuando está fijado y un dispositivo del flujo no está en ninguna de las redes enumeradas, el plan muestra una advertencia de que la regla puede no ver nunca ese tráfico. Vacío significa que DENIS no puede saber si el cortafuegos está en el camino: sus acciones se enumeran en *Otros equipos* en el cuadro Responder, nunca se recomiendan y la automatización nunca las usa. Hyper-V, Proxmox, Azure, AWS, NSX-T, Meraki, TP-Link Omada, el Cisco Catalyst 9800 y RADIUS no lo tienen: actúan sobre el propio dispositivo o grupo, y solo sobre sus propios invitados o clientes, que DENIS no conoce en 4.2, así que también se enumeran en *Otros equipos* («no conoce este dispositivo»).

Dónde va la regla no es un ajuste: cada conector pone su regla primera (arriba de la política, la capa o la lista de acceso que usted nombre en su formulario, o con la prioridad más alta que permita el dispositivo), porque una regla de denegación bajo una de permiso no hace nada.

## Solución de problemas

Cuando DENIS rechaza, el plan enumera cada rechazo con un código, y el cuadro muestra solo el rechazo: no se puede aplicar nada mientras siga.

![El cuadro Responder cuando DENIS rechaza: la dirección es la puerta de enlace de la red, y un rechazo no se puede anular](../../docs/img/respond-refused.png)

Los habituales:

| Código | Qué significa y qué hacer |
|---|---|
| `enforcement_unreadable` | DENIS no pudo leer si la aplicación está activada, así que no bloquea nada. Inténtelo de nuevo; si se repite, compruebe la base de datos. |
| `connectors_unreadable` | DENIS no pudo leer los ajustes de sus conectores, así que no cambió nada. Inténtelo de nuevo; si se repite, compruebe la base de datos. |
| `enforcement_off` | El interruptor de emergencia está apagado. Un administrador lo enciende en *Ajustes → Política de respuesta*. |
| `needs_lab` | Falta un interruptor de laboratorio. El texto dice cuál. |
| `needs_config` | El conector necesita antes un ajuste, por ejemplo el grupo o la VLAN de cuarentena. Fíjelo en los ajustes del conector. |
| `needs_rule_opt_in` | Los bloqueos de flujo necesitan *Permitir que DENIS cree reglas de denegación* en este conector. |
| `paused`, `not_wired` | El conector está en pausa (reanúdelo en *Ajustes → Política de respuesta*) o todavía no puede actuar en esta versión. Un conector en pausa no hace cambios nuevos, pero una liberación y una caducidad siguen pasando por él (4.5). |
| `not_built`, `unsupported` | Vea la matriz. El texto de `unsupported` dice por qué. |
| `not_orchestrated` | El conector no está en la vía de plan y aplicación. Ningún conector de esta versión lo responde ya; se mantiene para un conector que se añada más adelante. |
| `nac_permission` (HTTP 403) | Su cuenta no tiene el permiso de esta acción. Un administrador lo concede en *Usuarios*. |
| `unknown_capability` | El conector no tiene ese método para esta acción. |
| `reason`, `duration` | El motivo debe tener de 3 a 200 caracteres. La duración debe ser de 5 minutos a 365 días, en minutos enteros, o permanente. |
| `target_kind`, `target` | La acción no encaja con el destino (un dispositivo, un flujo o un puerto), o la petición no nombra una dirección utilizable. |
| `target_pair` | La dirección y la dirección de hardware del destino no van juntas. Desde 4.2.1 el texto dice qué caso es: la dirección no es una que el dispositivo tenga ahora (el texto nombra su dirección actual; elija el dispositivo del inventario), otra dirección de hardware se vio con la dirección después de esta (el texto la nombra), DENIS no puede saber qué dirección tiene ahora el dispositivo, porque la última con la que se vio pertenece también a otro dispositivo (4.11.0), el dispositivo elegido ya no tiene esa dirección de hardware, o DENIS no pudo leer el inventario. Una fila antigua de otro dispositivo, o una dirección que el dispositivo tenía antes de moverse, ya no rechaza. |
| `own_session`, `protected_self`, `protected_gateway`, `protected_infra` | El destino es su propia dirección (en un puerto de switch: el dispositivo que usa está detrás de él), o el propio DENIS, la puerta de enlace (también una confirmada por una persona) o un servidor DNS o de directorio: un dispositivo al que una persona puso ese tipo. Esto nunca cambia. En AWS y Azure, `protected_infra` rechaza también un servidor que solo lo parece (vea `protected_infra_unconfirmed`), porque esas acciones no hacen esa pregunta. |
| `protected_infra_unconfirmed` (una advertencia que marcar) | El dispositivo parece un servidor DNS o de directorio solo por un puerto abierto (53, 88 con 389, 636, 3268, 3269) o por el tipo que dedujo DENIS (4.10.1; antes se rechazaba). Cualquier dispositivo puede abrir un puerto así, por lo que un administrador puede seguir adelante después de comprobar que la red no depende de él: bloquear uno real deja sin resolución de nombres o sin inicio de sesión. La automatización nunca actúa en ese caso. Ponga el tipo *DNS server* o *Domain controller* a sus servidores reales y DENIS los rechaza siempre. |
| `server_behind_port` (una advertencia que marcar) | Hay un servidor DNS o de directorio detrás del puerto de switch que quiere apagar o mover con SNMP: uno cuyo tipo puso una persona, o uno que lo parece por un puerto abierto o un tipo deducido (4.10.1; antes el plan no lo mencionaba). Cuenta cada registro del dispositivo. La automatización nunca actúa en ese caso. Cuando el servidor se conoció solo después de hacer el plan, la aplicación se rechaza y un plan nuevo muestra la advertencia. Las acciones de puerto de un controlador conservan su propia respuesta para un servidor cuyo tipo puso una persona: lo rechazan (`protected_infra`). |
| `protected_net` | La dirección está en una red que este conector tiene configurada para no bloquear nunca (su ajuste *protected networks*). Puede cambiar ese ajuste. Cuando el dispositivo se nombra por su dirección de hardware (una cuarentena desde la página del dispositivo), el texto nombra la dirección que coincidió y cuándo se vio por última vez: su dirección más reciente, o una vista en el día anterior a su avistamiento más reciente (siete días en IPv6). |
| `protected_net_earlier` (una advertencia que marcar) | El dispositivo, nombrado por su dirección de hardware, estuvo antes en una red protegida y desde entonces se ha visto en otra dirección, hoy, dentro de una red que el conector enruta (cuando sus *redes enrutadas* están fijadas). La advertencia nombra ambas direcciones y sus horas; márquela solo si el dispositivo ya no usa la antigua. Sin ese avistamiento reciente la acción se rechaza en su lugar. |
| `protected_earlier` (una advertencia que marcar) | El propio DENIS, una puerta de enlace o un servidor DNS o de directorio se vio con la dirección solo más de un día antes de su propio avistamiento más reciente, y desde entonces se ha visto con ella otro dispositivo del mismo sitio (4.2.1). Márquela tras comprobar que el dispositivo protegido ya no usa la dirección. La automatización nunca actúa sobre ella. |
| `address_in_two_spaces` | La dirección la usan dispositivos en dos espacios de direcciones distintos del sitio (Ajustes → Captura → *Espacios de direcciones*, 4.4), así que un bloqueo podría alcanzar el equivocado. Nombre el dispositivo por su dirección de hardware, o actúe sobre un puerto de switch. Solo se juzga un sitio que declaró espacios de direcciones. |
| `protected_connector` | El destino está en la lista propia de «nunca bloquear» de este conector, o es una dirección de router virtual. |
| `protected_list` | El destino está en su lista de no tocar (*Red → Preparación → Dispositivos «No tocar»*). Quítelo de la lista allí, con su contraseña, si la acción es intencionada. |
| `site`, `egress` | El destino pertenece a otro sitio que el conector, o el inquilino no puede llegar a esta dirección. |
| `port_class` | Un conector que informa de sus propios tipos de puerto (Meraki, UniFi, MikroTik, Proxmox, Hyper-V) solo actúa sobre un puerto de acceso. Rechaza un troncal, un enlace ascendente, un miembro de un port-channel, un puerto de gestión o un puerto cuyo tipo no puede saber. |
| `port_list_missing` | El controlador UniFi no devolvió la lista de los ajustes de los puertos individuales (4.11.0; antes, una advertencia que marcar). DENIS vuelve a escribir esa lista entera, así que podrían perderse los ajustes de los demás puertos. Inténtelo de nuevo, o cambie el puerto en el controlador. Vea [UniFi](nac/unifi.md). |
| `self`, `gateway`, `own_switch`, `management_port`, `mirror_port` | Una acción de puerto de switch que dejaría fuera a DENIS: el puerto detrás del que está el propio DENIS, la puerta de enlace o el camino al switch, el puerto de gestión del switch o un puerto espejo (SPAN), que lleva la copia del tráfico que lee DENIS (apagarlo lo dejaría ciego). Esto nunca cambia. |
| `denis_path` | Un puerto de switch hacia otro switch que DENIS lee, o hacia la raíz de spanning-tree, donde DENIS no puede mostrar que su propio camino al switch pasa por otro puerto (su propia dirección de hardware, o la de la puerta de enlace cuando DENIS está en otra red, aprendida en otro puerto de ese switch). Rechazado, no una advertencia (4.2). Vea [Switches](switches.md#lo-que-denis-rechaza-confirme-lo-que-confirme). |
| `snapshot_truncated`, `unreadable` | La tabla de reenvío del switch se leyó solo en parte, o no se pudo leer una lista con la que DENIS juzga el puerto. Vuelva a leer el switch; si persiste, vea *Estado*. |
| `multiple_ports`, `arp_conflict`, `already_down`, `already_disabled`, `no_fdb`, `fdb_unmapped` y los demás códigos de switch | Desde 4.2 cada rechazo de switch tiene su propio código (antes llegaban como un solo `observe`). El texto dice qué hacer. |
| `uplink`, `switch_behind`, `trunk`, `trunk_port`, `lag_member`, `cdp_neighbour`, `class_unknown`, `behind_port` (advertencias que marcar) | Un puerto de switch que no es un puerto de acceso normal: un enlace ascendente a otro switch que DENIS lee, un troncal, un miembro de agregación, un vecino CDP, un puerto Cisco de tipo desconocido o equipo aprendido detrás de él. Desde 4.2 ya no se rechazan: un administrador puede apagar un puerto así **solo a mano**, después de marcar cada advertencia en el plan y de nuevo al aplicar, con el motivo, la contraseña y el nombre del puerto tecleado. Cada advertencia dice qué hay detrás del puerto y qué corta. DENIS nunca propone un puerto así, y la automatización y Autopilot nunca actúan sobre él. Vea [Switches](switches.md#puertos-que-no-son-puertos-de-acceso-normales-solo-a-mano-con-advertencias-que-marcar). |
| `conflict` | Ya hay otra acción de DENIS activa sobre este destino. Libérela o amplíela. Desde 4.5 un switch nombrado por su dirección de hardware es un solo destino se escriba como se escriba la dirección, y un cliente bloqueado por su dirección de hardware (UniFi, Meraki, Omada, MikroTik Wi-Fi) es un solo destino se haya planificado la acción desde su dirección o desde su dirección de hardware. |
| `max_rules` | El conector ya contiene el máximo de reglas de DENIS permitidas (50 de forma predeterminada). |
| `cap_reached` | El límite por hora está agotado. Espere, o súbalo en *Ajustes → Política de respuesta*. |
| `same_subnet`, `no_endpoint_here` | Rechazos de flujo, explicados en *Bloquear una conexión*. |
| `no_effect`, `effect`, `observe` | El conector no pudo decir qué cambiaría o con qué desharía, así que DENIS no actúa. |

Cada lugar que pregunta «¿es un dispositivo protegido?» lo pregunta por el dispositivo entero (4.10.1): por todas las
filas que DENIS tiene para su dirección de hardware, en todos los sitios, y por las demás interfaces vinculadas a él.
Una sola fila que diga puerta de enlace, el propio DENIS, no tocar o industrial las protege todas, para un
dispositivo, para el puerto en el que está y para cada conector.

Otras situaciones:

* **`unconfirmed`.** DENIS no obtuvo una respuesta clara. Use el *Comprobar* de la acción (o *Comprobar ahora* en un puerto de switch)
  para releer el dispositivo. Un cambio confirmado sigue activo; uno que ha desaparecido pasa a `restored_elsewhere` (desde 4.6.1 solo
  tras una segunda lectura que coincida, vea *Desviaciones*).
* **El dispositivo no pudo decirlo (4.6.1).** Una respuesta que DENIS no puede leer (una respuesta vacía o que no se puede analizar a
  una lectura), o un grupo que ya no se encuentra con el nombre que anotó la acción (renombrado o borrado en PAN-OS o FortiGate, o un
  grupo de NSX fuera del dominio en que se hizo la acción), es «no determinable», nunca «liberado»: la liberación no quita nada y la
  acción sigue abierta (*The firewall has no group … any more*). Compruebe el dispositivo; si la dirección ya no está bloqueada, marque
  la acción como resuelta a mano. DENIS tampoco escribe nunca un grupo a partir de una respuesta así.
* **Más tipos que distinguen «no determinable» de «liberado» (4.6.2).** La misma regla vale ahora para Cisco ASA (un grupo de bloqueo o
  una lista de acceso que no se encuentra por su nombre, o se lee vacía, mientras los objetos de DENIS siguen ahí), FDM, Check Point,
  Juniper SRX y SonicWall (un grupo o conjunto de direcciones que no se encuentra por su nombre mientras el objeto de DENIS está ahí),
  FMC (un grupo u objeto dinámico se busca por su nombre y luego por el identificador que anotó la acción, así que se sigue un cambio
  de nombre en FMC; uno que no se encuentra con ninguno es «no determinable») y MikroTik (una lectura de tabla respondida con algo que
  no es una lista). Una respuesta de FMC que no se puede leer, o un mapeo cuya dirección DENIS no puede leer, nunca es «sin mapeo»
  (documentado por el código).
* **Presente pero cambiado es una desviación (4.6.2).** Un objeto que sigue en vigor pero se editó en el dispositivo mantiene la acción
  abierta como desviación; nunca se lee como desaparecido, y la segunda lectura no la cierra: el objeto de DENIS que sigue en el grupo
  de bloqueo con otra dirección o una descripción o comentario editados (Check Point, Juniper SRX, SonicWall, FDM, FMC), una entrada de
  lista o regla de flujo de MikroTik cuyo comentario ya no lleva la marca de DENIS, una entrada de lista de MikroTik deshabilitada y una
  regla de descarte de MikroTik estrechada por otro comparador (una interfaz, un puerto). La liberación no quita una entrada o regla de
  MikroTik que perdió la marca; lo dice y sigue abierta: compruébela en el router. En el Juniper SRX la liberación saca del conjunto de
  direcciones un objeto cuya descripción se editó y deja el objeto (listado como dejado); antes de 4.6.2 esa liberación se rechazaba
  para siempre.
* **Una regla estrechada es una desviación (4.10.1).** Una regla de DENIS que alguien invirtió, puso en un horario o
  limitó a usuarios, servicios o lugares ya no bloquea lo que dice la acción, así que se muestra como desviación
  (OPNsense, FortiGate, Palo Alto, Check Point, FDM; FMC, UniFi y WatchGuard ya lo hacían antes). No se compara: el
  contenido de los objetos de dirección dentro de un grupo suyo. Probado con respuestas simuladas, no en los
  dispositivos.
* **Los controladores y las nubes leen del mismo modo (4.6.2).** Una liberación que no puede encontrar lo que tiene que deshacer es «no
  determinable» también en estos tipos: un controlador TP-Link Omada o el Meraki Dashboard que ya no conoce el cliente (a Meraki además
  se le pregunta en la red en que se hizo el bloqueo, no en la del ajuste de hoy), una respuesta de AWS que no enumera una interfaz
  anotada (solo el «not found» propio de EC2 demuestra que ha desaparecido), una interfaz o NSG de Azure que no se encuentra mientras
  el conector usa ahora otra dirección de Resource Manager u otro directorio que aquel con el que se hizo la acción, y un conjunto de IP
  de cuarentena de Proxmox que no figura con su nombre. La acción sigue abierta; compruebe el dispositivo y márquela como resuelta a
  mano. Una respuesta que DENIS no puede leer nunca es una lista vacía: la lista de ACL de puerto de Hyper-V (leída con sus dos campos
  como texto), los conjuntos de IP de Proxmox, las listas del controlador Cisco 9800 y las agregaciones de enlaces de Meraki (el puerto
  se rechaza entonces). Un bloqueo de Meraki de un cliente cuya política DENIS no puede volver a escribir tal como está (una política
  por SSID) se rechaza en el plan. Una opción de invitado de Proxmox que no estaba fijada antes del aislamiento se devuelve como no
  fijada, nunca como ACCEPT. Documentado por el código; los puntos de Hyper-V y Proxmox esperan una ejecución de laboratorio.
* **WatchGuard lee toda su lista (4.7.0, Experimental).** El conector de WatchGuard lee la lista Blocked Sites página a página hasta el
  final, y dice que una dirección no está en ella solo cuando se leyeron todas las páginas y todas las demás entradas se refieren
  claramente a otra cosa; una marca de paginación ausente o errónea, una entrada sin su id, dispositivo, dirección o descripción, o más
  páginas de las que lee DENIS es «no determinable». Una liberación quita la entrada de DENIS solo tras leer que sigue ahí y sigue
  llevando la marca de la acción, esté donde esté en la lista (mediante la lista, o la entrada leída por su id anotado); cuando no puede
  saberlo, no quita nada, la acción sigue abierta y la liberación dice qué hacer. Una liberación se confirma con un despliegue
  completado que empezó después de la hora propia de WatchGuard Cloud de su respuesta a la eliminación, donde la dio, y dice desde
  cuándo cuenta un despliegue. Vea [WatchGuard Firebox](nac/watchguard.md). Documentado por el código y la documentación del
  fabricante; no ejecutado contra una cuenta real.
* **Solo un cambio que de verdad ha desaparecido cierra una acción (4.10.1).** Cada capacidad dice exactamente qué hay
  en el dispositivo: en vigor, cambiado allí, configurado pero sin desplegar, o desaparecido. Una respuesta que dice
  solo «no como lo puso DENIS» es «no determinable» y mantiene la acción abierta. «No está» por sí solo significa
  «desaparecido» únicamente cuando el cambio es un solo valor en el dispositivo (un cliente está bloqueado o no, un
  puerto está encendido o apagado).
* **La mitad de un bloqueo es una desviación (4.6.2).** Un bloqueo hecho de varias partes de las que algunas siguen ahí es una
  desviación, nunca «desaparecido»: un bloqueo de flujo de Azure con una regla ausente, editada o superada por una regla de permiso,
  la mitad de un aislamiento o bloqueo de flujo de Hyper-V, un bloqueo de flujo de Proxmox con una regla ausente o empujada hacia
  abajo, y un aislamiento de Proxmox con una sola política DROP cuando el cortafuegos está activado. Una entrada de lista de acceso
  Wi-Fi o una entrada DNS estática de MikroTik cuyo comentario perdió la marca de DENIS, y una regla de denegación de FDM o FMC
  renombrada en el dispositivo (que sigue nombrando los objetos propios de la acción), se leen igual; la regla renombrada la quita la
  liberación, y las entradas de MikroTik se dejan para que las compruebe una persona.
* **Despliegues de FDM y FMC (4.6.2).** La liberación de un bloqueo de FDM se confirma con el despliegue de la propia liberación, o
  con una lista de pendientes que no contiene nada de DENIS; el despliegue del propio bloqueo ya no cuenta como prueba. Cuando los
  pasos propios de DENIS no registran ningún despliegue pero el despliegue de otra persona publicó el bloqueo (en FDM la lista de
  pendientes contiene entonces la eliminación del objeto de DENIS), la liberación o la anulación de un bloqueo fallido despliega la
  eliminación, tras la comprobación habitual de cambios de otras personas, y la liberación se confirma solo cuando no queda nada de la
  acción pendiente.
* **Un switch que sigue ocupado (4.6.1).** DENIS hace un cambio cada vez en cada switch. Un bloqueo o una liberación que todavía
  encuentra otro cambio de DENIS en curso allí tras una espera de 30 segundos se rechaza antes de enviar nada (*Another DENIS change is
  still running on this switch*); vuelva a intentarlo. Antes de 4.6.1 seguía adelante tras la espera.
* **No se pudo escribir el registro (4.6.1).** Un cambio que llegó al dispositivo pero cuyo resultado la base de datos no aceptó se
  responde como *sin confirmar*, nunca como hecho. Una acción automática (una regla, Autopilot, una lista) vuelve a preguntar justo
  antes de escribir si su origen todavía puede actuar (automatización activada, la regla sin cambios y aún automática, su
  administrador o enlace MSP aún permitido), y no envía nada si no. Si no se puede leer la etiqueta que marca los objetos de DENIS en
  los dispositivos, la acción se rechaza (`owner_tag`); nunca se crea una etiqueta nueva en su lugar.
* **Un puerto de switch apagado por el primer control de puertos (antes de 4.2).** Un registro así no tiene hora de fin: la
  caducidad y la tarea de conciliación lo dejan, y *Estado* lo cuenta en la nota de las acciones sin fin (vea *Acciones sin hora de
  fin*). *Activar* (o *Liberar*) vuelve a encender el puerto y lo relee. DENIS lo rechaza cuando el switch se quitó, no tiene
  credencial de escritura o tiene otra dirección, o el puerto de ese índice tiene ahora otro nombre; el registro se queda entonces.
  Encienda usted el puerto en el switch y cierre el registro con *Resuelto a mano* (hace falta la contraseña; 4.7.0). DENIS lee antes
  el puerto: si sigue apagado, no se cierra nada (`still_present`); si está encendido, el registro se cierra como comprobado; si DENIS
  no puede leerlo, solo su marca lo cierra, «bajo su palabra». No escribe nada en el switch. El registro de estados da el motivo
  `resolved_by_hand`; una liberación por el propio DENIS es `legacy_port_release` (antes de 4.7.0 también decía `resolved_by_hand`).
* **`rollback_failed`.** DENIS no pudo deshacerlo, y sigue en vigor. DENIS reintenta por su cuenta; usted puede
  reintentar ahora o, si lo quitó usted en el dispositivo, marcarlo como resuelto a mano (hace falta la contraseña).
  Mire el dispositivo y los pasos de la acción antes de hacer cualquiera de las dos cosas. *Resuelto a mano* lee antes
  el dispositivo y se rechaza (`still_present`) mientras siga habiendo algo del cambio de DENIS: en vigor, cambiado
  por alguien (una desviación), configurado y aún sin desplegar, o una etiqueta de PAN-OS todavía registrada mientras
  el grupo no lista la dirección (4.7.0; antes, un cambio modificado o sin desplegar se respondía como *no
  determinable* y la marca cerraba el registro). Libérelo en su lugar: la liberación lo quita y lo relee. Desde la
  4.10.1 un caso tiene salida: cuando alguien editó lo que hizo DENIS y por eso la liberación lo deja (una regla de
  Check Point, algunas de las opciones de cortafuegos de un invitado de Proxmox), la petición responde
  `edited_on_device`, y usted puede confirmar que lo asume. El registro se cierra entonces como *Cambiado fuera de
  DENIS* (motivo `taken_over` en el registro de estados, una entrada de auditoría propia); no se envía nada al
  dispositivo, y DENIS ya no vigila ni termina lo que queda allí. Una eliminación que espera porque otra persona tiene
  cambios pendientes en el dispositivo (PAN-OS sin commits acotados, Check Point, FDM, grupos de red de FMC, Juniper,
  SonicWall: el commit o despliegue que necesita DENIS publicaría su trabajo) lo dice (*The removal waits: …*, código
  `held_by_pending` en la verificación de la fila) y se reintenta cada 5 minutos en lugar de la espera creciente; el
  plan de una acción así lo dice por adelantado.
* **`restored_elsewhere` tras un reinicio.** Un switch que se reinició desde la acción perdió el cambio de DENIS (está solo en la
  configuración en ejecución). Cuando el tiempo de actividad del switch es menor que en la aplicación, la fila lo dice y el registro de
  estados lleva el motivo `device_restarted` en lugar de `drift`.
* **Se lista un huérfano.** Un objeto llamado `denis-...` en un dispositivo no está justificado. Compruebe que de verdad es de DENIS y
  después quítelo mediante la API.
* **Desviación (`restored_elsewhere`).** Alguien cambió el dispositivo a mano, o se reinició. DENIS no vuelve a aplicar. Inicie una
  acción nueva si todavía la quiere. Desde 4.6.1 una sola lectura sin el cambio no cierra la acción: la fila se queda como está y lo
  dice (*The device did not show DENIS's change this time*, `absent_once` en su verificación), y la siguiente comprobación (al menos
  un minuto después, normalmente la siguiente pasada horaria) la cierra solo si el cambio sigue sin estar. Una lectura que muestre el
  cambio entre medias empieza de nuevo. La liberación sigue siendo posible todo el tiempo.
* **Una petición repetida.** Una petición enviada dos veces devuelve la primera respuesta con `"replayed": true` y no toca el
  dispositivo una segunda vez. Una aplicación que se rechazó antes de escribir nada (falta una marca, un motivo demasiado corto, el
  límite por hora) no gasta su plan: enviarla de nuevo responde el mismo rechazo, o sigue adelante cuando desaparece la causa (4.5).
* **DENIS se detuvo a medias (una actualización, un reinicio, una pérdida del arrendamiento de HA)** (4.5). Una acción
  conserva el final que debía tener desde el momento en que se escribe, así que una que quedó cortada sigue terminando
  a tiempo (con retraso en el peor caso, y se dice). Una acción en *Iniciando* o *Retirándose* que no avanza durante
  dos minutos dice que está tardando más de lo habitual y cuándo la vuelve a mirar DENIS (`stalled_until` en la API):
  diez minutos después de que se detuviera cuando la dejó otro arranque de DENIS, 45 minutos cuando este puede seguir
  en ello (un commit o un despliegue de cortafuegos puede tardar tanto). Cuando la hora escrita en la acción está en el futuro (un reloj que iba adelantado), los diez minutos se cuentan desde que este DENIS miró por primera vez una acción así, y en un par de HA no antes de que este nodo pasara a ser el líder (4.10.1). Una aplicación cortada que había hecho
  algunos de sus pasos pasa a *Hecho en parte*, se libera al llegar su fin y se puede liberar ahora; una sin ningún
  paso registrado pasa a *Sin confirmar*, conserva su fin y pasa a *Fallida* solo cuando una segunda lectura, en una
  comprobación posterior, tampoco encuentra el cambio (4.10.1: un dispositivo lento aún puede haberlo hecho; una
  etiqueta de Palo Alto se cierra en la primera). *Resuelto a mano* sobre una acción *Hecha en parte* se acepta solo
  bajo su palabra (la marca), porque leer el dispositivo no puede mostrar la parte que se hizo. Unas *Finalizar
  sesiones* cortadas, o sin confirmar, salen solas de la lista activa (no tienen nada que deshacer).
* **Durante una actualización** (4.6.0). Todo cambio que DENIS hace en un dispositivo empieza por una misma puerta. Mientras DENIS
  sustituye su programa (segundos), toda aplicación, liberación, ampliación, eliminación de un objeto sobrante, prueba de escritura y
  encendido de puerto se rechaza con `updating` y no se envía nada: vuelva a intentarlo un minuto después; la tarea de caducidad y las
  comprobaciones horarias reintentan solas. Mientras una versión recién instalada no está confirmada (unos minutos), solo espera lo
  que DENIS empezaría por sí mismo: no se hace un bloqueo automático por una regla, una lista o Autopilot (`update_unconfirmed`, la
  sugerencia queda para una persona, no se pone nada en cola), y el nuevo registro de una etiqueta de Palo Alto perdida y la
  reparación de una cadena de nombres de MikroTik esperan a la siguiente comprobación tras la confirmación. Las liberaciones, las
  caducidades y lo que pide una persona se ejecutan, con una excepción desde 4.6.1: mientras volver atrás de esa actualización
  devolvería la base de datos a partir de su copia, también se rechaza un bloqueo, cuarentena o puerto apagado nuevo de una persona
  (`update_unconfirmed_restore`, no se envía ni se registra nada; la copia restaurada no lo conocería mientras el dispositivo lo
  conserva; vea docs/updates.md). Una prueba de escritura de un switch y la eliminación de un objeto sobrante se rechazan en un nodo de
  clúster que no es el líder (`not_leader`), y una ampliación se rechaza cuando la aplicación se apagó después de abrir el cuadro de
  diálogo.
* **Una eliminación que responde con un error.** Antes de dar una eliminación por fallida, DENIS relee el dispositivo: cuando el
  cambio ha desaparecido (ya se había quitado, o el dispositivo respondió «not found»), la acción es *Liberada* y se cita la respuesta
  del dispositivo (4.5).
* **Cambiar el objeto en el que escribe un conector mientras tiene acciones activas** (4.6.2). Un cambio de un ajuste de objeto (el
  alias, el grupo de direcciones, la lista de direcciones, la etiqueta o el grupo de seguridad donde el conector pone los bloqueos) se
  rechaza del mismo modo (`409 live_actions`, las claves cambiadas en `settings`) mientras el conector tiene acciones activas.
  Mientras haya en vigor bloqueos hechos por la antigua vía *Bloquear…* se rechaza con `409 legacy_object_in_use`, que no se puede
  confirmar para saltárselo: esos registros no nombran su objeto, así que su liberación buscaría en el nuevo. Libérelos primero y
  después cambie el ajuste.
* **Quitar un conector, o cambiar su dirección, mientras tiene acciones activas** (4.5). Se rechaza con `409` (`code: live_actions`,
  los identificadores de las acciones en `actions`): libérelas primero, para que DENIS quite lo que puso en el dispositivo. Para
  seguir de todos modos y dejar esos cambios en el dispositivo, confírmelo:
  `DELETE /api/nac/connectors/{id}?acknowledge=live_actions`, o `"acknowledged": ["live_actions_elsewhere"]` en la
  actualización. Envíe con ello los identificadores de las acciones que se le mostraron (`&actions=4,5`, o
  `"acknowledged_actions": [4, 5]`): cuando entretanto empezó otra acción, DENIS vuelve a rechazarlo y las nombra
  todas (4.11.0). Una
  acción hecha mediante un conector que ahora apunta a otro dispositivo nunca se libera, se relee ni se amplía allí: su liberación
  termina en *Falló la retirada* con el motivo, y usted quita el cambio en el dispositivo antiguo y lo marca como resuelto a mano. El
  lugar sobre el que actúa un conector cuenta igual que su dirección: un cambio de inquilino, suscripción o grupo de recursos (Azure)
  es también «otro dispositivo», y lo mismo un cambio de sitio de un controlador UniFi (4.9.0; una acción registrada antes se juzga
  por el sitio que nombra su registro; Omada registra el sitio del bloqueo y libera allí). Un conector que registra su propio lugar
  con la acción (una región de AWS, un VDOM de FortiGate, un sistema virtual de PAN-OS) libera allí incluso después de que cambiara el
  ajuste. Una acción registrada antes de que se guardaran estos datos se juzga solo por la dirección.
* **Restos tras un cambio de ajustes** (4.10.1): en FortiGate, Palo Alto, Check Point, NSX, Proxmox, UniFi (políticas
  de cortafuegos) y WatchGuard Cloud, la búsqueda de objetos sobrantes también mira en los lugares (VDOM, vsys, capa,
  política, conjunto de IP, sitio, Firebox) que registraron acciones anteriores del conector, no solo en los que
  nombran ahora sus ajustes.
* **Quitar un huérfano** (un objeto con la marca de DENIS y un identificador de acción) se rechaza cuando no se puede leer la fila del
  libro de acciones de esa acción: DENIS no puede saber entonces que el objeto no pertenece a ninguna acción activa.
* **Una sugerencia cerrada entretanto.** Una sugerencia de bloqueo que alguien aprobó, descartó o que caducó ya no se puede planificar
  ni aplicar (`prompt_closed`, `409`). Planifique la acción desde el dispositivo (4.5).
* **Un cambio configurado pero no desplegado** (4.5). Un conector que pueda saberlo (ninguno todavía; los paquetes de fabricante lo
  añaden) dice cuándo el cambio de DENIS está configurado en el dispositivo pero aún no está en vigor, o sigue ahí pero debilitado (ya
  no es el primero, está deshabilitado, cambiado). La acción queda entonces activa (*Sin confirmar*, o en vigor con la diferencia
  indicada) y nunca se cierra como *Cambiado fuera de DENIS*.
* **Un camino hacia una cuenta que puede más** (4.10.1). Nadie da permisos que no tiene, y nadie toma tampoco el
  control de una cuenta que los tiene: volver a hacerla administradora habilitada, restablecer su contraseña o
  vincularle una identidad de inicio de sesión único necesita un llamante que tenga todos los permisos guardados para
  ella (`nac_holder_protected`, `403`). Si no, quite primero los permisos (queda en la auditoría) o use `denis user
  reset` y `denis user enable` en el servidor.
* **La última persona que puede liberar.** Se rechaza deshabilitar, degradar o borrar al último administrador que
  puede liberar acciones de un tipo que siguen activas, igual que quitar el permiso (`nac_last_holder`, `409`) (4.5).
  Un administrador limitado a algunos sitios cuenta solo para las acciones que puede liberar (equipos vinculados a un
  sitio que puede cambiar), y limitar una cuenta a algunos sitios se rechaza del mismo modo (4.10.1). Quitar un límite
  así siempre es posible.

Hay ayuda más general en la página [Solución de problemas](troubleshooting.md).

## Automatización

**Muy experimental. Desactivada de forma predeterminada.** Automatización significa que DENIS bloquea o pone en cuarentena un
dispositivo sin preguntar a nadie. Hay tres niveles:

* **Nivel (a), nada.** Así funciona DENIS hasta que usted lo cambie. Una persona planifica, confirma y aplica cada acción.
* **Nivel (b), aplicación automática por reglas.** Una política que usted marque para ello puede bloquear o poner en cuarentena un
  dispositivo por sí sola cuando el dispositivo sigue incumpliendo esa política. No interviene ninguna IA: la regla es la que usted
  escribió.
* **Nivel (c), Autopilot puede bloquear.** Todavía más experimental, y un interruptor aparte dentro del nivel (b): necesita el nivel
  (b) activado, su propia advertencia, la frase tecleada **LET AUTOPILOT BLOCK**, su contraseña, Autopilot activo tras su periodo en
  la sombra, al menos 7 días de registros de «habría bloqueado» de los que al menos 10 hayan sido juzgados por una persona y
  coincidan en un 95 %. Autopilot puede entonces poner en cuarentena (o bloquear) un dispositivo corriente durante un máximo de 24
  horas cuando una regla o un detector informa de un hallazgo de gravedad alta. Nunca actúa solo por la opinión del modelo, nunca
  sobre dispositivos OT o de infraestructura, y todo pasa por la misma vía, límites, interruptor de emergencia y auditoría que
  cualquier acción. Vea [Autopilot puede bloquear](autopilot.md#autopilot-puede-bloquear-experimental).

### Activar el nivel (b)

*Ajustes → Política de respuesta → Automatización (Experimental)* tiene un interruptor. Activarlo necesita, todo a la vez:

* un administrador con sesión iniciada que pueda actuar sobre la red (no un token de API, no `--insecure-no-auth`, no una cuenta
  limitada a algunos sitios) y que tenga los permisos para bloquear un dispositivo **y** para poner en cuarentena;
* la contraseña del administrador otra vez;
* la frase tecleada **AUTOMATIC ENFORCEMENT** (no importan las mayúsculas, no importan los espacios alrededor, cualquier otra cosa se
  rechaza);
* los dos interruptores de laboratorio (conectores experimentales y acciones experimentales) y el interruptor de aplicación
  activados.

**Desactivarlo** es un clic para cualquier administrador, sin contraseña. También desactiva el nivel (c). Las acciones que ya se
están ejecutando conservan su hora de fin y se pueden liberar en cualquier momento.

### Qué reglas participan

Activar la automatización no hace nada por sí solo. Una regla participa solo cuando usted elige **Responder automáticamente** en la
regla («Cuando esta regla coincide», vea [Responder automáticamente](#responder-automáticamente)): la acción, el conector y su método,
cuánto tiempo, y un periodo de prueba de al menos 7 días antes de que actúe. El botón *Mark a policy...* de 4.1 desaparece en 4.2, y
la API de políticas ya no pone ninguna marca (hacía que una política actuara de inmediato, sin el periodo de prueba).
**Cada edición de la política borra la marca**, y la regla vuelve a «preparar», porque lo que usted aprobó era la política tal como
estaba. Una marca actúa solo junto al ajuste automático propio de la regla, activado de verdad, que nombre la misma acción, conector y
método.

### Qué hace DENIS por sí mismo y qué nunca hace

Cuando una política marcada produce una sugerencia de bloqueo, DENIS construye el mismo plan que vería una persona y lo aplica por la
misma vía, con la regla como actor:

* **Siempre limitado en el tiempo.** La acción dura lo más corto entre el tiempo de la política, el tiempo automático máximo que usted
  fije y 7 días. Lo predeterminado es 1 hora. Una acción automática nunca es permanente.
* **Sin advertencias.** Si el plan tiene algún rechazo o alguna advertencia, no se hace nada y la sugerencia queda abierta para una
  persona. DENIS le dice «Automatic enforcement skipped» y por qué.
* **Límites.** Las acciones automáticas cuentan para el límite por hora de toda la aplicación y para su propio límite (de 1 a 10 por
  hora, 3 de forma predeterminada). Una política puede causar como máximo 2 por hora. Un dispositivo recibe como máximo una acción
  automática en 24 horas, incluso si usted deshizo la primera. Una avalancha de alertas no puede superar estos límites.
* **Reciente y posterior a la marca.** Solo puede desencadenarla una infracción vista en los últimos 15 minutos y después de marcar la
  política.
* **Solo con pruebas que DENIS ha visto enteras** (4.8.0). La automatización espera, y deja la sugerencia a una persona, mientras el
  análisis de la propia captura de esta instalación va más de 60 segundos por detrás de la red (código `analysis_behind`; actúa cuando
  el análisis se ha puesto al día); cuando un hueco en la cobertura de la interfaz principal (tramas perdidas, la captura detenida o
  sin funcionar), o una ventana de tráfico que no se juzgó, se solapa con la ventana de diez segundos de la última infracción (para
  una regla de vigilancia IT u OT, desde la más temprana de sus dos coincidencias), o hay un hueco así abierto ahora (código
  `analysis_behind`; cualquier trama perdida allí cuenta, porque podría ser la que habría mostrado lo contrario; vea
  [Visibilidad](visibility.md)); y cuando la dirección del dispositivo ahora se vio por primera vez después de la infracción (IPv4;
  para un dispositivo con solo direcciones IPv6, cuando todas son posteriores a la infracción; se lee del dispositivo almacenado, que
  sigue al inventario en vivo en unos dos segundos; código `target_changed_since_evidence`). Una infracción de más de 15 minutos lleva
  el código `evidence_stale`. El código está en la entrada de auditoría `nac.automation.rules.skipped` y, junto a la frase, en la
  respuesta en espera (`auto_skipped_code`). Estas comprobaciones no frenan la acción propia de una persona. Un espejo desenchufado,
  quitado o apagado no detiene la automatización. El bloqueo de Autopilot (nivel (c), Experimental) pasa las mismas comprobaciones,
  sobre la ventana del hallazgo en que actúa. La comprobación de 60 segundos mide el retraso del recolector, no un carril de detección
  que va atrasado: una infracción encontrada en una ventana juzgada tarde la frena solo la regla de frescura de 15 minutos.
* **No durante una actualización.** Mientras DENIS instala una actualización, y hasta que se confirma la nueva versión (unos
  minutos), no inicia ninguna acción automática; la sugerencia queda abierta para una persona y no se pone nada en cola (4.6.0).
* **Nunca sobre** el propio DENIS, la puerta de enlace, los dispositivos industriales (OT) ni la infraestructura de red y servidores
  (routers, switches, cortafuegos, puntos de acceso, servidores). Las protecciones que valen para todos valen también aquí: los
  puertos de gestión, el puerto detrás del que están DENIS o la puerta de enlace, y las direcciones de sus listas de «nunca
  bloquear». Un enlace ascendente, un troncal u otro puerto que no sea un puerto de acceso normal siempre lleva una advertencia, así
  que la automatización nunca actúa sobre él (una persona sí puede, a mano).
* **No en un dispositivo que otra persona acaba de mover bajo la regla** (4.10.1). Las etiquetas, el tipo, la zona, el
  nivel Purdue y el perfil de silencio de un dispositivo deciden qué reglas se le aplican, y un editor o un token de API
  puede cambiarlos. DENIS registra quién cambió por última vez uno de estos campos. Cuando fue cualquiera que no sea
  un administrador completo (un editor, un administrador limitado a algunos sitios, un token de API, un enlace de
  dispositivo previsto, una aprobación por teléfono, un cliente retransmitido), la automatización deja el dispositivo
  a una persona durante 24 horas y hasta que la regla se marque de nuevo después del cambio (código
  `placement_changed`, en los mismos lugares que los códigos de arriba). Para marcar de nuevo una regla, ábrala,
  escriba su contraseña en *Responder automáticamente* y guarde sin cambios: la prueba y el estado activo se
  conservan. Para el bloqueo de Autopilot, desactívelo y vuelva a activarlo. Marcar confirma todos los dispositivos
  cambiados hasta entonces, así que mírelos primero (el historial de un dispositivo dice quién cambió qué). La acción
  propia de una persona no se retiene, y un dispositivo cambiado por última vez antes de la 4.10.1 tampoco.
* **Se comprueba cada vez.** El administrador que activó la automatización debe seguir existiendo, seguir siendo un administrador
  habilitado sin limitación de sitios y seguir teniendo el permiso. Si no, la automatización se detiene sola, lo dice en todos los
  canales de notificación y escribe `nac.automation.suspended` en el registro de auditoría. Una lectura de base de datos que falle
  durante esta comprobación no detiene nada: esa pasada no hace nada y la siguiente vuelve a comprobar. Un interruptor de laboratorio
  apagado hace lo mismo. El interruptor de aplicación apagado la detiene sin suspenderla. También se comprueba al administrador que
  activó de verdad la respuesta automática de una regla: si perdió el permiso o se le deshabilitó, esa regla vuelve a «preparar», con
  un aviso. Una regla que aún está en prueba solo anota lo que habría hecho, así que nunca suspende la automatización.
* **Solo el líder.** En un clúster solo actúa el líder. La base de datos rechaza las escrituras de un líder que perdió su
  arrendamiento (la barrera de escritura, Experimental como todo el par), pero un cambio que ya va camino de un dispositivo no se puede
  revocar. Desde 4.6.2 cada petición de la aplicación automática que cambia algo vuelve a pedir el arrendamiento justo antes de salir
  (vea [Respuestas activas](#respuestas-activas)). Trate la automatización en un clúster con especial cuidado.

### Deshacer

Cada acción automática se anuncia en todos los canales de notificación (gravedad alta, nunca filtrada) con el dispositivo, la
política, la hora de fin y un enlace **Deshacer**: `<public address>/#/enforcement/action/<id>?undo=1`. El enlace solo abre la
consola. No cambia nada hasta que usted pulse **Deshacer** allí, con sesión iniciada, así que una vista previa de enlaces de correo o
chat no puede deshacer nada. Deshacer es una liberación corriente por la misma vía (funciona con la aplicación apagada y necesita el
permiso de la acción). Un enlace nombra una acción y funciona una vez.

### Nivel (c): permitir que Autopilot bloquee

Bajo «Dejar que Autopilot bloquee», en el mismo cuadro. El interruptor está atenuado hasta que todas las líneas de encima dicen *Sí*.
Se audita como `nac.automation.autopilot` (activado, desactivado, quién, la frase tecleada, las cifras de coincidencia),
`nac.automation.autopilot.run` por cada bloqueo, `nac.automation.autopilot.refused` por cada rechazo (incluida una sugerencia del
modelo rechazada) y `nac.automation.suspended` cuando se detiene sola. Los bloqueos de Autopilot están en el libro de acciones con el
actor `autopilot`, con la decisión como origen. Cuentan para el límite por hora de toda la aplicación y para el límite automático del
nivel (b); además, Autopilot puede hacer 2 por hora, 6 al día y una por dispositivo en 3 días, y nunca durante más de 24 horas.
Desactivar el nivel (b) desactiva el nivel (c) en la misma escritura. El nivel (c) actúa solo sobre un hallazgo visto en los últimos
15 minutos, y después de que Autopilot se desactivara o pasara a modo sombra y volviera, espera hasta que se vuelva a activar el
nivel (c); el cuadro muestra «On, but not blocking right now» con el motivo. Cada cambio de interruptor y de límite se escribe como un
solo paso sobre el ajuste almacenado, así que un «Desactivar ahora» nunca queda deshecho por un cambio que otra persona guardó en el
mismo momento. Un límite alcanzado se escribe en el registro de auditoría una vez por respuesta en espera y hora.

### Auditoría

La activación o desactivación, cada cambio de límite, cada sugerencia omitida y cada acción automática están en el registro de
auditoría: `nac.automation.rules`, `nac.automation.rules.run` (con el identificador y la revisión de la política),
`nac.automation.rules.skipped`, `nac.automation.suspended`, `policies.auto_enforce`, y la propia acción como
`nac.<connector>.<action>` por `rule:<policy id>`.

Cada cambio de las opciones de seguridad de un conector está también en el registro de auditoría, como
`nac.connector.safety_options`, con quién lo hizo y, para cada opción, su valor antiguo y el nuevo: *Permitir que DENIS cree reglas de
denegación*, las direcciones y redes protegidas, las redes enrutadas, el máximo de reglas que DENIS puede tener, las listas, grupos y
VLAN en que trabaja, la verificación de TLS y de clave de host, un certificado fijado (nombrado por una huella corta) y si el conector
está en uso. Las contraseñas y los tokens nunca se escriben ahí. El interruptor de emergencia y el límite por hora (`nac.settings`) y
los interruptores de laboratorio (`nac.lab`) se registran también con su valor anterior. Con la opción de reglas de denegación
apagada, o guardada como cualquier cosa que no sea un «on» de verdad, DENIS rechaza un bloqueo de flujo en el plan y otra vez al
aplicar.

## Dispositivos «No tocar»

DENIS nunca actúa sobre algunos dispositivos, le pida lo que le pida: su propia dirección, la puerta de enlace, un servidor DNS o de directorio (por el tipo que usted le dio) y los switches que lee. Cada conector tiene además sus propias listas de «nunca bloquear» (direcciones, redes, direcciones de hardware, nombres de máquinas virtuales). Esas se quedan exactamente como están.

Encima de ellas hay una lista para toda la instalación, la **Lista «No tocar»**, en la sección *Dispositivos «No tocar»* de **Red → Preparación**: dispositivos sobre los que DENIS nunca actúa. Un dispositivo que esté en ella lo rechazan todos los conectores y toda acción de puerto de switch («nunca toques mi PLC de seguridad», dicho una vez). Una entrada es un dispositivo del registro, una dirección IP, una dirección MAC o una red. La misma pantalla muestra además, solo de lectura, las reglas incorporadas de DENIS y las listas de los conectores, así que la respuesta a «¿está protegido este dispositivo, y por qué?» está en un solo lugar.

Una acción en un puerto de switch pregunta también por los dispositivos **detrás del puerto**. Donde el equipo los nombra (puertos de UniFi, Meraki y MikroTik, el adaptador de red de un invitado de Proxmox o de una máquina de Hyper-V), DENIS rechaza el puerto cuando uno de ellos está en la lista «No tocar», es DENIS, la puerta de enlace o infraestructura, está en la lista de «nunca bloquear» propia del conector, o es el dispositivo desde el que ha iniciado sesión. El plan nombra los dispositivos que quedan aislados. Se vuelven a leer justo antes de escribir, así que también se ve un dispositivo que se puso en la lista, o se enchufó, después del plan; una lista que no se puede leer rechaza el puerto. Cuando el equipo no nombra ningún dispositivo, o más de 100, el plan tiene una advertencia que usted marca, y la automatización deja el puerto a una persona. Esto nunca retiene una liberación.

Una entrada de dispositivo sigue al dispositivo: cuando se fusionan dos copias de un mismo dispositivo (la copia de un sitio unido en la local) o se vuelve a juntar una dirección de hardware dividida, la entrada nombra entonces al dispositivo que queda, como hacen las excepciones de reglas y las vigilancias. Desde 4.6.2 lo mismo vale para un miembro de zona y para los sujetos, los sujetos exceptuados y los pares de una lista de permitidos que eligen el dispositivo (cada cambio con su propia fila de historial), y para los registros de prueba de una regla y un plan preparado. Esto se hace a partir del registro de la fusión, así que también ocurre tras un reinicio intermedio.

La lista solo puede añadir rechazos. Añadir una entrada no necesita contraseña, porque hace que DENIS sea más cuidadoso. Quitar una necesita su contraseña, porque vuelve a hacer posible el bloqueo; la persona que añadió una entrada puede retirarla sin la contraseña en los primeros diez minutos. Ambas cosas se auditan (`nac.hands_off.add`, `nac.hands_off.remove`). La API está en `/api/network/hands-off` (vea la referencia de la API).

## Responder

En el panel de un dispositivo, en un incidente, en el mapa y en un puerto de switch, **Responder…** abre un único cuadro de diálogo.
No le pide que elija de una lista: se abre con la respuesta ya puesta, dibujada como tres filas etiquetadas que parecen controles de
selección. Bajo el título, una línea de solo lectura dice de qué dispositivo se trata, su dirección y dónde está.

* **Qué hace DENIS**: la respuesta, por ejemplo *Bloquear el dispositivo*. La nota de debajo dice *Recomendado.* o *elegido por
  usted.*
* **Mediante**: el equipo y cómo lo hace, por ejemplo *UniFi Gateway · blocks the Wi-Fi client by its MAC address*. El método siempre
  se muestra, también cuando el equipo tiene solo uno. La nota de debajo dice por qué: *Recommended: the controller shows it
  connected on Wi-Fi at Office AP, and UniFi Gateway routes its network (checked).* Los métodos experimentales llevan la marca
  *Experimental* en el valor y en el título.
* **Cuánto tiempo**: cinco valores predefinidos y **Más** (Custom…, Permanente), con la hora en que termina. Para *Terminar sus
  sesiones* la fila dice que no hace falta duración.

Bajo las filas, **Qué cambia** dice en un bloque corto lo que cambia el plan, lo que abarca y su primer límite; la línea
**Detalles** lo abre todo (las líneas exactas, lo que corta, los límites, los efectos secundarios). Las advertencias que necesitan una
marca están justo debajo, antes del motivo. El caso habitual requiere cuatro gestos: leer las filas, cambiar la duración si quiere,
escribir su motivo, teclear su contraseña y pulsar **Aplicar**. Hasta entonces no cambia nada.

![El cuadro Responder para un portátil por Wi-Fi: las tres filas, qué cambia, el motivo y la contraseña](../../docs/img/respond-plan.png)

Cambiar una fila vuelve a derivar lo que depende de ella y lo dice. Cuando usted cambia la respuesta, el equipo se mantiene cuando
puede hacer la nueva respuesta (con su método preferido); si no, se toma la recomendación para la nueva respuesta, y la nota bajo
*Mediante* empieza con *Adaptado a esta respuesta.* Cuando nada puede hacerlo y no se recomienda nada, *Mediante* pasa a ser
**Elegir el equipo** y se abre su lista.

**Qué recomienda DENIS y qué nunca hace por usted.** El equipo recomendado se elige solo entre el equipo que se sabe que está en la
ruta del dispositivo: un cortafuegos o puerta de enlace cuyas *redes enrutadas* contengan la dirección del dispositivo (comprobadas o
según sus ajustes), o el puerto de switch que DENIS conoce con certeza. Un controlador que muestre el dispositivo como conectado no es
prueba de una ruta. Para un dispositivo que el controlador muestra conectado por Wi-Fi, se elige el bloqueo de cliente de ese
controlador cuando su método está validado (UniFi: validado en un nanoHD detrás de un Cloud Gateway Ultra); para un cliente por cable
o desconocido se elige la política propia de la puerta de enlace, y el bloqueo de cliente necesita el interruptor de laboratorio, como
antes. Cuando dos equipos tienen la misma prueba («Two gateways can stop this device»), cuando no se sabe que haya nada en la ruta, o
cuando el dispositivo solo se ve detrás de un puerto compartido, **no se elige nada**: la fila *Mediante* dice **Elegir el equipo** y
su lista se abre de inmediato. Un cortafuegos que no se sabe que esté en la ruta, un puerto compartido o que no sea de acceso, una
duración permanente y un método experimental siempre se pueden elegir a mano, nunca por usted: cada uno pide su propia marca, con las
palabras de siempre. La automatización nunca actúa sobre un plan con una advertencia.

**Las listas.** Al pulsar el valor de una fila se abre una lista justo debajo de esa fila; solo hay una lista abierta a la vez y el
resto del cuadro se queda donde está. La cabecera de la lista es corta (*Flechas mueven, Intro elige*) para que el botón de cerrar
siga en su línea.

* *Qué hace DENIS*: las respuestas que el servidor ofrece para este destino (bloquear el dispositivo, apagar su puerto, terminar sus
  sesiones, poner el dispositivo en cuarentena, **Bloquear una conexión…**), cada una con el equipo por el que pasa y una marca
  *Recomendado* donde corresponde.
* *Mediante*: una entrada por equipo. Un equipo con un método es una opción con el método bajo su nombre; un equipo con dos o más
  métodos es un encabezado con una opción por método, así que elegir un método elige el equipo con él. Cada entrada dice cómo sabe
  DENIS que está en la ruta del dispositivo (o por qué no). *En la ruta de este dispositivo* está abierta; **Otros equipos (n)** (los
  nombres aparecen al abrirla), **solo a mano (n)** (el puerto compartido o que no es de acceso detrás del que se ve el dispositivo,
  con el recuento) y **No disponible aquí (n)** son líneas cerradas con recuentos. Con más de diez equipos aparece un campo de filtro.

Las teclas de flecha se mueven por las opciones de la lista abierta (también las de dentro de un grupo), Intro elige, Esc cierra
primero la lista y después el cuadro. En una pantalla estrecha las etiquetas van encima de sus valores, la lista ocupa todo el ancho y
el pie se apila en el orden Contraseña, Aplicar, Cancelar.

Cuando DENIS rechaza, el rechazo está dentro de **Qué cambia** con su motivo, y los campos **Motivo** y **Contraseña** se apagan: un
rechazo no se puede anular, así que la salida está arriba, en las filas (cambiar lo que hace DENIS o el equipo), o cerrar el cuadro.

![El cuadro Responder cuando DENIS no sabe qué equipo lleva el tráfico](../../docs/img/enforcement-respond-hand.png)

Cuando nada es posible, el cuadro no muestra filas, solo el primer paso que lo cambiaría («Activar la aplicación de acciones», «Añadir un conector de cortafuegos», «Tell DENIS which networks … routes», «Abrir la credencial de escritura», «Colocarlo a mano en un puerto de switch…») y todas las
causas bajo **No disponible aquí**. Un dispositivo que está en **No tocar** lo dice, con la forma de quitarlo de la lista.

Lo que no está disponible se pliega en **No disponible aquí (n)**, con **una fila por causa**, no una por respuesta: una etiqueta que
dice con palabras qué clase de causa es, una frase sencilla y un enlace **Solución:** al control exacto que lo cambia. Las etiquetas:

| Etiqueta | Significado |
|---|---|
| Hardware | El equipo no puede hacerlo (un switch no puede bloquear un solo dispositivo). Nunca cambia. |
| Versión | No está construido en esta versión de DENIS. |
| Configuración | Puede cambiarlo: un conector en pausa, un ajuste que falta, un switch sin credencial de escritura, la aplicación apagada. |
| Solo laboratorio | Un interruptor de laboratorio en *Ajustes → Política de respuesta* está apagado. |
| Permiso | Su cuenta no tiene el permiso; otro administrador lo concede en *Usuarios*. |
| Seguridad | DENIS rechaza a propósito, por ejemplo porque el dispositivo está en No tocar. |
| Datos | A DENIS le falta información, por ejemplo no ha visto el dispositivo en un puerto de switch. |

**Las direcciones que un dispositivo tiene ahora (4.2.1).** Se usa una sola regla en todos los sitios donde DENIS pregunta dónde está
ahora un dispositivo: qué cortafuegos está en su ruta, sobre qué dirección actúan el cuadro Responder y la automatización, y la
comprobación de que la dirección y la dirección de hardware de un destino van juntas. Decide el avistamiento más reciente. La
dirección IPv4 actual de un dispositivo es la más nueva; otra dirección IPv4 cuenta como actual solo cuando se vio dentro de los dos
minutos de ella (una interfaz que de verdad tiene dos direcciones se ve en ambas todo el tiempo). Toda dirección más antigua es
historia: un portátil que se mueve de puerto en puerto o de red en red se juzga por dónde está ahora. Para IPv6 cuenta su dirección
más nueva cuando se vio dentro de un día del avistamiento más reciente del dispositivo, y cada otra vista dentro de los 15 minutos del
avistamiento más reciente. El equipo de red (una puerta de enlace, router, cortafuegos, switch, punto de acceso o controlador)
conserva todas las direcciones del último día, porque sus direcciones de interfaz se ven raras veces y en momentos distintos. Cuando
DENIS conoce el dispositivo a través de varios sensores de un mismo sitio, todos sus avistamientos cuentan como un solo dispositivo;
un sensor de otro sitio nunca añade una dirección (dos sitios pueden usar las mismas direcciones privadas). Una dirección vista con
dos direcciones de hardware pertenece a la última con la que se vio; dos dispositivos vistos con ella al mismo tiempo son una
contradicción, y el plan rechaza. La protección contra conflictos de direcciones (4.7.0: dos dispositivos que tienen ahora la
dirección del destino, solo según el inventario) usa la misma regla: una fila vista con la dirección antes de que otro dispositivo la
tomara es historia y nunca un segundo poseedor; dos dispositivos son poseedores ahora solo cuando ambos se vieron con la dirección
dentro de dos minutos entre sí para IPv4, quince minutos para IPv6. Una alerta abierta de conflicto de direcciones
rechaza un bloqueo de la dirección de la que trata, y un bloqueo por dirección de hardware de un dispositivo que
nombra; una sobre otra dirección del dispositivo no lo hace, y tampoco un conflicto que solo se registró (4.11.0). Un
dispositivo con una interfaz por cable y otra Wi-Fi tiene dos
direcciones de hardware, así que dos direcciones actuales: el plan enumera la otra interfaz bajo lo que la acción no abarca. Cuando
usted responde a un dispositivo, la acción toma su dirección actual más nueva en una red que el cortafuegos enruta; si no, su dirección
IPv4 actual más nueva; el plan muestra la dirección sobre la que actúa. Cuando otro dispositivo se vio con la dirección más nueva
hasta 15 minutos antes que este, o después, DENIS no puede saber si este dispositivo se pasó a ella o solo respondió con ella una vez:
entonces no tiene ninguna dirección IPv4 para el dispositivo, y no toma ni esa dirección ni una más antigua (4.11.0). Vuelva a
intentarlo cuando el dispositivo se haya visto en una dirección propia. Una dirección que comparten dos interfaces vinculadas de un
mismo dispositivo es propia del dispositivo y no un conflicto entre dos dispositivos, y la acción se refiere a la interfaz que se vio
con ella por última vez; un método que actúa por la dirección de hardware abarca solo esa interfaz. Cuando no se pueden leer los
vínculos entre interfaces, el plan rechaza o pregunta como con dos dispositivos. El plan juzga la ruta sobre todas las direcciones actuales del
dispositivo, no solo sobre esa: un cortafuegos que solo enruta una más antigua no está en la ruta, y el plan le pide marcar su
advertencia. Mientras un dispositivo usa dos direcciones IPv4 a la vez (vistas con menos de dos minutos de diferencia), todo cortafuegos que enruta solo una de ellas lleva esa advertencia, sea cual sea la dirección vista en último lugar (4.10.1), así que la automatización no actúa entonces. Cuando no se puede leer la lista de dispositivos, DENIS no recurre a una sola fila: la ruta no se conoce.

Los rechazos por el propio DENIS, la puerta de enlace y los servidores DNS o de directorio (desde la 4.10.1 una
advertencia cuando solo lo dice un puerto abierto o un tipo deducido) siguen mirando todas las direcciones que un
dispositivo así haya tenido. Una dirección con la que se vio solo más de un día antes de su propio avistamiento más
reciente, y con la que desde entonces se ha visto otro dispositivo del mismo sitio, ya no rechaza: el plan lleva en su
lugar la advertencia `protected_earlier`, que una persona marca tras comprobar que el dispositivo protegido ya no la
usa; la automatización nunca actúa sobre ella. Una dirección IPv6 de enlace local (`fe80::`) nunca pierde su
protección de este modo. La dirección de una puerta de enlace que DENIS encontró (manual, segura o probable) siempre
rechaza, se haya visto con quien se haya visto la última vez, cuando algo además de las respuestas DHCP la muestra
(una persona la confirmó, el equipo que captura enruta a través de ella, lleva tráfico de Internet, o un switch
consultado enruta allí). Una dirección que solo las respuestas DHCP nombran como router (en las dos últimas semanas)
lleva en su lugar la advertencia `protected_dhcp_router`: una persona la marca tras comprobar que no es la puerta de
enlace; la automatización nunca actúa sobre ella. Cuando no se pueden leer los datos de la puerta de enlace, la acción
se rechaza (4.2.2).

**El propio dispositivo del conector (4.2.1).** Un conector nunca actúa sobre el dispositivo que gestiona: la dirección que está
configurado para alcanzar, toda dirección que su dispositivo liste él mismo por una conexión autenticada, toda dirección de hardware
del dispositivo, y toda dirección que cualquier fila de una de esas direcciones de hardware (de cada sensor) haya tenido dentro de un
día del avistamiento más reciente de esa fila, incluidas las de enlace local. Una dirección así deja de ser propia del dispositivo
solo cuando otro dispositivo del sitio del conector la tiene ahora y se vio con ella más de una hora (la mayor diferencia de reloj que
DENIS acepta entre sensores) después que el dispositivo del conector; cualquier cosa menor rechaza. Una dirección que el dispositivo
tuvo solo brevemente hace mucho no es suya.

**Qué conector está en la ruta del dispositivo (4.2).** Los grupos principales contienen solo lo que DENIS sabe que actúa sobre el
dispositivo: un cortafuegos cuyas *redes enrutadas* contengan una de las direcciones actuales del dispositivo, y el puerto de switch
que DENIS conoce con certeza. Decide dónde está el dispositivo **ahora**: cuando un dispositivo pasó de la red de un cortafuegos a la
de otro, el cortafuegos que enruta solo su dirección antigua se lista bajo *Otros equipos* (una dirección de la otra familia solo
pierde cuando se vio por última vez una hora o más antes). Las comprobaciones que no deben pasar por alto una dirección que el
dispositivo tuvo hace poco (un conflicto ARP abierto, una red protegida en la que el dispositivo estuvo antes) conservan su mirada
atrás más larga. Todo lo demás sigue listado, nunca oculto, cada cosa en su línea con su motivo, y la automatización nunca lo
recomienda ni lo usa; el plan le pide marcar su advertencia:

* **Otra puerta de enlace enruta el dispositivo** («192.168.12.10 is routed by Palo Alto PA-220, not by FortiGate 40F»).
* **No lista la red de este dispositivo / no tiene ninguna red configurada**: DENIS no puede saberlo, porque el cortafuegos no tiene
  redes enrutadas que contengan la dirección, o ninguna en absoluto.
* **No conoce este dispositivo**: el conector actúa sobre el propio dispositivo (un hipervisor, un grupo en la nube, NSX, Meraki,
  RADIUS) y DENIS no tiene nada que diga que el dispositivo es uno de los suyos.

Cada uno es una entrada bajo **Otros equipos**, con ese motivo; elegir uno es una elección a mano.

UniFi (la política de cortafuegos por zonas de la puerta de enlace y el bloqueo de cliente), SonicWall y WatchGuard cuentan como
cortafuegos en la ruta, con redes enrutadas propias, como FortiGate o Palo Alto: fíjelas en el conector, o se quedan bajo *Otros
equipos*. **Apagar puerto** y **Mover el puerto a la VLAN de cuarentena** para un dispositivo pasan solo por el switch en el que DENIS
sabe que está enchufado el dispositivo: la acción de puerto propia de un router, un controlador o un hipervisor nunca actúa sobre el
switch de otro fabricante, y la lista de capacidades la marca *No es el switch de este dispositivo*.

**Ubicación.** El cuadro dice dónde está enchufado el dispositivo (en la línea bajo el título y en la lista de equipos), cómo lo sabe
DENIS (*anunciado por el propio dispositivo* por LLDP, o *aprendido del switch*, de su tabla de reenvío) y qué antigüedad tiene la
lectura («switch read 3 minutes ago»). Un anuncio LLDP en un puerto donde la tabla de reenvío del mismo switch ya no aprende el
dispositivo, mientras lo aprende en otro puerto, es donde estaba el dispositivo, no donde está: manda la tabla de reenvío. Una
ubicación en otro puerto en las dos últimas lecturas hace incierta la ubicación hasta que las lecturas coincidan, así que entretanto
no se propone ninguna acción de puerto. Desde 4.6.2 una acción de puerto necesita además que el dispositivo sea el único que el switch
ubicó en ese puerto en los últimos 7 días (su historial de ubicaciones): un punto de acceso silencioso o un switch pequeño sin
gestionar muestra por la noche un cliente que habla durante unas pocas lecturas, y apagar el puerto se llevaría también todo lo que
hay detrás. Ese puerto es *compartido*, con la frase «The switch also placed n other devices on … in the last 7 days», y no se propone
ninguna acción de puerto; no cuenta un teléfono que se anuncia en el puerto, y sí un dispositivo que el switch ubicó *detrás* del
puerto (el día en que el puerto parecía un switch de mesa o un puerto concurrido). El historial propio del dispositivo en ese puerto
debe remontarse 7 días: en un switch añadido hace poco o un puerto leído por primera vez el historial del puerto es más corto de 7
días, el cuadro lo dice y no se propone ninguna acción de puerto hasta que deje de serlo. Cuando no se puede leer el historial,
tampoco se propone ninguna acción de puerto. Probado con los datos de switch simulados de las pruebas; no comprobado en equipo real.

**Métodos lentos.** Un método que necesita un commit en el cortafuegos (PAN-OS: la regla de denegación de *Bloquear una conexión*,
los grupos estáticos de bloqueo y cuarentena) lo dice en su fila y en el cuadro del plan: el commit tarda minutos en un PA-220. Para
una contención rápida use *Bloquear dispositivo* con el grupo dinámico de direcciones, que no necesita commit y actúa
en segundos. Si para un método así se eligen menos de 10 minutos, el plan dice que el tiempo es corto (4.11.0): un
commit puede tardar 3 minutos, y otro tanto la liberación.

Un dispositivo en **No tocar** no recibe más que esa declaración. Cada rechazo y advertencia que muestra el plan lleva la misma
etiqueta y el mismo enlace **Solución:** que las filas de *No disponible aquí*.

## Switches que no pueden decir dónde está un dispositivo

Un switch que no da ninguna tabla de reenvío (el D-Link DGS-1100-08V2 es uno) no puede decirle a DENIS en qué puerto está un dispositivo, así que se rechazan las acciones de puerto sobre él. Un administrador puede ubicar un dispositivo en un puerto a mano (**Experimental**, vea la [configuración rápida de D-Link](nac/snmp.md#configuración-rápida-d-link-dgs-1100) y la guía de switches): el rechazo pasa entonces a ser una advertencia que marcar, solo es posible apagar el puerto, y la ubicación termina a los 30 días o cuando cambia el enlace del puerto.

## El cuadro del plan

Toda acción empieza como un plan. El cuadro muestra lo que DENIS haría en tres filas, le deja elegir el conector y la duración,
enumera lo que cortaría, muestra cada rechazo y advertencia, y le pide su motivo y su contraseña. Nada cambia en un dispositivo hasta
que pulse Aplicar.

**Qué abarca.** El plan dice exactamente lo que alcanza la acción. Una acción sobre una dirección (bloquear un dispositivo en un
cortafuegos, una lista de direcciones en cuarentena, terminar sesiones por dirección) abarca **esa única dirección**, IPv4 o IPv6 como
se nombre: las demás direcciones del dispositivo (una segunda interfaz, su dirección IPv6 junto a la IPv4, una dirección en otra red)
no quedan cubiertas, y el plan enumera las que DENIS vio en los últimos siete días con cuánto hace, para que pueda actuar sobre ellas
por separado; se omite una dirección que ahora tiene otro dispositivo, el propio DENIS o la puerta de enlace. En un dispositivo de
varias interfaces (4.11.0), una acción que nombra el dispositivo actúa sobre la interfaz que está activa: cuando su propia fila se vio
por última vez más de 15 minutos antes que otra interfaz suya, el plan nombra la dirección de hardware, la dirección y el puerto de
switch de esa interfaz. Una acción automática no cambia de interfaz: espera a una persona. Un conector que actúa sobre la dirección de hardware dice que abarca el dispositivo por esa dirección. Un bloqueo de
flujo nombra su protocolo y puerto, o dice que abarca cualquier protocolo y cualquier puerto cuando el flujo no nombra ninguno, y si
el sentido inverso queda cubierto. Las mismas frases se guardan con la acción (*Respuestas activas* y los detalles de la acción), en el
registro de auditoría y en la notificación.

En el cuadro el plan es un bloque corto, **Qué cambia** (lo que hace, lo que abarca, su primer límite), con **Detalles** debajo: las líneas exactas, lo que abarca y lo que no, lo que corta, cada límite, si sobrevive a un reinicio, cómo se deshace, notas y si el método se probó en equipo real o en el entorno de pruebas del fabricante. Siguen las advertencias, solo cuando las hay, con primero las casillas que solo una persona puede marcar. Con **una** advertencia su marca es la confirmación; con dos o más, las sigue una línea más, *I have read these n warnings*. El **motivo** es obligatorio (de 5 a 200 caracteres, con sus propias palabras, porque va al registro de auditoría; crece hasta cuatro líneas y nunca se recorta) y empieza vacío. El pie es una fila: *No cambia nada hasta que aplique*, cuántas del límite por hora se han usado, *Comprobar de nuevo*, su contraseña, **Cancelar** y **Aplicar** (en un teléfono el pie se apila con **Aplicar** primero). **Bloquear una conexión…** conserva sus campos (la conexión registrada, protocolo, puerto, ambos sentidos) en una fila compacta, cada uno con una etiqueta que dice de dónde salió el valor.

## Respuestas activas

*Red → Respuesta* enumera lo que está en vigor, con las retiradas fallidas primero. Cada fila tiene **Liberar** (sin contraseña),
**Ampliar** (contraseña; no para *Finalizar sesiones*, que no deja nada que dure, ni para un registro anterior a 4.1) y, cuando DENIS
no pudo confirmar un cambio, **Comprobar ahora**. La ventana de un dispositivo muestra lo mismo para ese dispositivo
(desde la 4.11.0, también una conexión bloqueada del dispositivo), y *Mostrar en la página Respuesta* lleva a la fila
aquí. Desde la 4.11.0 la lista de dispositivos marca cada uno de ellos con *Respuesta activa*, para quienes pueden ver
las acciones; la marca también lleva aquí. Un
*Finalizar sesiones* que DENIS no pudo confirmar permanece en la lista diez minutos, sin hora de fin y sin Liberar: ocurre una vez y no
deja nada en vigor.

El plazo de una acción cuenta desde el momento en que el cambio está en vigor, no desde el clic: mientras una acción se inicia (un
commit o un despliegue puede tardar minutos) la lista no muestra cuenta atrás. Si DENIS deja de esperar antes de que el equipo haya
respondido, la acción queda *no confirmada* y su plazo cuenta desde entonces.

**Ampliar** ofrece dos maneras y muestra el nuevo final como una hora de reloj antes de que dé su contraseña:

* **Añadir al tiempo restante** (lo predeterminado): si quedan 4 minutos, añadir 15 minutos hace que termine en 19 minutos.
* **Terminar dentro de este tiempo a partir de ahora**: la acción termina dentro de 15 minutos. Esto nunca puede hacer que termine
  antes de lo previsto; DENIS lo dice y rechaza.

Elija *Permanente* para mantenerla hasta que alguien la libere (marque la casilla). El registro de auditoría anota qué manera se usó y
la hora de fin antigua y la nueva. El tiempo restante se guarda en minutos enteros (redondeados hacia arriba), así que una acción
perdida en el dispositivo se puede volver a poner con él, y cuando dos personas amplían la misma acción en el mismo momento solo se
escribe la primera: a la segunda se le dice que la acción ha cambiado y puede volver a intentarlo sobre el nuevo final.

**Comprobar ahora solo lee** (4.6.0). Una comprobación de una acción, la relectura de la comprobación horaria y el plan nunca cambian
el dispositivo. Donde DENIS vuelve a poner por sí mismo una parte que falta de su propio cambio (la cadena de nombres de MikroTik, una
etiqueta de Palo Alto perdida), es un paso propio de la comprobación horaria, registrado con la acción y auditado, y espera a que la
aplicación esté activada y a que se confirme una actualización. Es una escritura nueva de la acción, así que también sigue lo que
sigue un bloqueo nuevo (4.6.2): mientras el conector está en pausa, o los interruptores de laboratorio que necesita la acción están
apagados, no se vuelve a poner nada; la acción registra por qué (`repair_held` en su verificación) y el aviso de desviación dice que
DENIS no lo cambió. Una liberación sigue funcionando.

**Ampliar vuelve a consultar las protecciones (4.10.1).** Una ampliación se rechaza (`409 not_extendable`)
mientras el conector está en pausa, y cuando el dispositivo se ha convertido entretanto en uno que DENIS nunca bloquea
(«No tocar», la puerta de enlace, el propio DENIS). Una liberación sigue funcionando.

**Ampliar lee antes el dispositivo.** Antes de mover el final, DENIS relee el bloqueo en el equipo (salvo cuando el conector renueva
el final en el propio dispositivo, como hace Palo Alto para una etiqueta temporizada). En vigor, o cambiado pero todavía ahí: la
ampliación sigue. Ya no está en el dispositivo (quitado a mano, por ejemplo), o está configurado pero aún no en vigor: la ampliación se
rechaza, el final se mantiene y la respuesta lo dice (`409`, código `block_not_on_device` para un bloqueo que ha desaparecido, con el
destino, la acción y el equipo bajo `respond`). Sin respuesta del dispositivo: se rechaza como sin confirmar (`extend_unconfirmed`),
el final se mantiene.

**Una ampliación se anota antes (4.5.2).** Antes de preguntar al dispositivo, DENIS registra la intención (el nuevo final, quién lo
pidió, qué proceso) como un paso `extend_intent` abierto de la acción, en la misma transacción que comprueba el estado y el final de
la acción; solo puede haber una ampliación abierta de una acción, así que las escrituras en el dispositivo de una misma acción nunca se
intercalan (`409 extend_in_progress`). Cuando la parte del dispositivo termina, una sola transacción cierra la intención y mueve el
final, solo si la intención sigue abierta y la acción tiene todavía el final a partir del cual se calculó la petición. Por tanto, el
final del libro de acciones nunca supera al del dispositivo: si el dispositivo tomó el nuevo final pero no se pudo escribir en el
libro, o el proceso se detuvo entre medias, la respuesta es «incierta», el final se mantiene y la intención se cierra sin volver a
enviar la ampliación. Desde 4.6.2 una ampliación cuya llamada al dispositivo ha regresado cierra siempre su intención antes de
responder: se resuelve leyendo el dispositivo o, cuando el dispositivo no responde o no se puede guardar el final, se cierra
conservando el final anterior. Así, una ampliación terminada nunca frena una liberación ni el fin del bloqueo. Solo una intención que
dejó un proceso detenido (o una llamada al dispositivo que nunca regresa) queda abierta, y se cierra *leyendo* el dispositivo (la
siguiente ampliación tras una espera, o la tarea de conciliación). A un cortafuegos que no muestra el tiempo restante solo se le puede
preguntar si el bloqueo está ahí; DENIS conserva el final anterior y libera entonces.

**Una ampliación y una liberación nunca escriben a la vez (4.5.2, tercera revisión).** La reclamación de la acción por parte de la
liberación es una operación de comparar y fijar en la base de datos que se rechaza mientras hay una ampliación de la acción abierta
(`extend_open`: "Another extend of this action is still running ..."), así que una liberación no puede empezar entre el registro de una
ampliación y su cierre. La última comprobación de la ampliación antes de la petición (estado y final de la acción, y que su propia
entrada siga abierta) se hace inmediatamente antes de preguntar al dispositivo; una liberación que empezó antes, o una entrada que una
resolución cerró porque se consideró que su proceso había desaparecido, detiene la ampliación antes de enviar nada. Una entrada abierta
cuyo proceso ha desaparecido se cierra leyendo el dispositivo (un bloqueo desaparecido o todavía ahí; el final anterior se mantiene) y
la liberación sigue. El resultado de una liberación lo registra solo la reclamación que la envió (la reclamación lleva una generación
en la verificación de la acción): no se sobrescribe una toma de control que reemplazó la reclamación mientras se preguntaba al
dispositivo. Lo que la base de datos no puede decidir es el tiempo entre la última comprobación y la propia petición del conector, y un
efecto de una petición ya enviada que un dispositivo aplica tarde: para eso el libro conserva el final anterior y lo dice («DENIS keeps
the earlier end»), sin afirmar nunca uno posterior que no haya confirmado.

**La ampliación nativa vuelve a preguntar por su propia operación después de cada espera (4.5.3, cuarta revisión).** El permiso para
una ampliación que renueva el final en el propio dispositivo (el registro temporizado de Palo Alto) lleva la entrada de diario de la
ampliación y la generación de reclamación de la acción tal como eran cuando se hizo la comprobación en la base de datos. Tras el
bloqueo del proceso y la lectura de las etiquetas registradas (cualquiera de los dos puede tardar lo que necesite el cortafuegos) y
justo antes de la única petición, el conector vuelve a preguntar a la base de datos: la entrada debe seguir siendo la ampliación
abierta de la acción y la generación de reclamación la misma. Una entrada resuelta o reemplazada, o una liberación que reclamó la
acción, no envía nada. Una petición que ya había salido no se puede retirar: el resultado dice entonces que el cortafuegos aceptó el
nuevo plazo mientras la acción avanzaba, el libro conserva el final anterior y DENIS libera la dirección en él (el cortafuegos puede
mantenerla más tiempo hasta entonces).

**«No se envió nada» se demuestra, no se supone (4.5.3, cuarta revisión).** El transporte de un conector que pide el arrendamiento en el
último momento (ASA, FMC, FDM, Check Point, UniFi, FortiGate, desde 4.5.3 Palo Alto y desde 4.6.0 MikroTik y RADIUS CoA) distingue:
la puerta rechazó antes de la primera petición de la vía de escritura (`NotSent` tipado: «DENIS sent nothing to the device, so nothing
was changed»), una petición que el dispositivo respondió con un rechazo (no cambió nada, así que un arrendamiento perdido en su
reintento sigue siendo «no enviado»), una conexión que falló antes de transmitir la petición (DNS, conexión, protocolo o política de
TLS: también «no enviado», visto mediante una sonda alrededor del transporte del agente HTTP, `nac_kit::wire`) y todo lo demás, que
sigue siendo «desconocido» y se relee (una petición cuyo primer byte salió, una petición anterior que puede estar en su sitio, un
transporte sin sonda). El posible efecto anterior es una señal propia, así que un reintento rechazado nunca oculta una petición
anterior que pudo haberse aplicado. Un guardado que el ASA no aceptó (`write memory`) deja el cambio en la configuración en ejecución;
el resultado lo dice ahora con palabras, no solo como un paso omitido.

**La puerta entre los pasos de un cambio (4.6.2).** Desde 4.6.2 todos los conectores toman un boleto por petición (los nueve de arriba
desde 4.6.0, los otros trece en 4.6.2). El boleto de una petición que aplica o amplía pregunta tres cosas justo antes de que la
petición salga: el arrendamiento, el interruptor de emergencia y la retención por actualización. Así, el interruptor de emergencia
apagado, una actualización que empieza a retener cambios o un arrendamiento que se pierde en mitad de un cambio de varios pasos lo
detienen antes del siguiente paso. No se envía nada más; lo que hicieron los pasos anteriores se queda en el dispositivo, DENIS relee
el dispositivo y la acción queda «sin confirmar» (o «en parte» cuando un paso que debió deshacerse sigue en vigor), nunca «en vigor» y
nunca «liberada», también cuando el dispositivo devuelve el cambio entero (incluido un paso omitido que solo era de mejor esfuerzo,
como finalizar las conexiones abiertas). La respuesta dice por qué («Enforcement was switched off while this action was under way, so
DENIS stopped before the next step»). Una liberación, una caducidad, la eliminación de un huérfano y la anulación de un paso fallido
nunca se detienen por el interruptor de emergencia, el límite por hora ni los interruptores de laboratorio (una liberación siempre es
posible); se detienen solo cuando se pierde el arrendamiento, porque un nodo que no es el líder no debe escribir. En un switch SNMP, el
rebote de una cuarentena (el puerto apagado y encendido otra vez) pide su «apagar» como una aplicación y su «encender» como una
liberación: el interruptor de emergencia fijado entre ambos nunca deja el puerto apagado. Documentado y comprobado por pruebas contra
dispositivos simulados (el escenario 4 del banco de pruebas de aplicación y el dispositivo simulado de cada conector); aún no ejecutado
en equipo real.

Lo que cada conector cuenta como una petición, por conector (documentado a partir del código, 4.6.2):

| Conector | Una petición que toma un boleto | Qué ocurre cuando la puerta lo detiene entre pasos |
|---|---|---|
| ASA, Check Point, FMC, FDM, FortiGate, MikroTik, Palo Alto, RADIUS CoA, UniFi | toda petición que cambia algo, y cada repetición | se relee; sin confirmar |
| Switches SNMP | cada SET (el puerto, la VLAN, las dos mitades de un rebote) | el «encender» de un rebote nunca lo detiene el interruptor de emergencia |
| OPNsense, NSX-T | toda petición que cambia algo, y cada repetición tras un límite de frecuencia | se relee; sin confirmar |
| Cisco Catalyst 9800 (WLC), Meraki, TP-Link Omada, WatchGuard | la única escritura de una acción, y cada repetición (un límite de frecuencia, un inicio de sesión nuevo) | no se envió nada |
| SonicWall | el objeto de dirección, el grupo, el commit | las ediciones aún sin commit se descartan (el descarte nunca lo detiene el interruptor de emergencia) |
| AWS | toda llamada que no sea una lectura o una ejecución en vacío (el cambio de grupo, las marcas) | se relee; una interfaz cambiada sin sus marcas se sigue liberando a partir del registro |
| Azure, Proxmox | cada `PUT`, `POST` y `DELETE` | se relee; sin confirmar |
| Hyper-V | el arranque de cada script que cambia algo | se relee; sin confirmar |
| Juniper SRX | la edición, el commit, el commit de confirmación, cada borrado de sesiones | antes del commit: se descarta la edición; antes de la confirmación: el SRX retira el cambio por sí solo cuando se agota su tiempo de confirmación, y nunca se cuenta como en vigor |

La retención de dispositivo de SonicWall, OPNsense y NSX-T vuelve a pedir el arrendamiento y, para una aplicación, el interruptor de
emergencia una vez que retiene el dispositivo.

**Las antiguas vías SNMP también toman un boleto por cada SET (4.7.0).** Volver a encender un puerto a partir de una fila escrita antes
de 4.2 (la restauración de puerto), la prueba de escritura del switch, la «Probar la escritura en la VLAN de cuarentena» y la prueba de
escritura genérica experimental preguntaban a la puerta una sola vez, al empezar. Desde 4.7.0 cada uno de sus SET toma un boleto
propio justo antes de salir, como hacen los SET del conector de switch. El boleto de una prueba de escritura pide el arrendamiento, el
interruptor de emergencia y la retención por actualización: el interruptor de emergencia fijado, una actualización que empieza a
retener cambios o un arrendamiento perdido después de empezar la prueba la detienen antes de su siguiente SET, no se escribe nada más
y la respuesta lo dice (la escritura de VLAN de «Probar la escritura en la VLAN de cuarentena» queda entonces «omitida»; la prueba de
escritura genérica dice «omitido» para el paso que no escribió y cierra el registro de ese paso). El SET que devuelve lo que una prueba
de escritura cambió un momento antes (el «encender» del rebote de la prueba genérica, la VLAN repuesta) y la restauración de puerto
piden solo el arrendamiento: el interruptor de emergencia nunca los detiene (una liberación siempre es posible). Un nodo que perdió el
arrendamiento no envía nada y deja el registro como estaba. Documentado y comprobado por pruebas contra un switch simulado en el
bucle local; aún no ejecutado en equipo real.

Desde 4.6.0 los nueve conectores que piden el arrendamiento en el último momento no pueden enviar un cambio de ninguna otra manera
(desde 4.6.2 todos los conectores): una petición que cambia algo necesita un boleto que solo entrega el permiso de la puerta para esa
acción, y una petición que llega sin él se rechaza antes de enviar nada (documentado; comprobado mediante análisis del código fuente y
pruebas contra dispositivos simulados, no en equipo real). Así se encontraron dos escrituras que ahora pasan por la puerta: la
comprobación horaria de Palo Alto terminaba las sesiones abiertas de un bloqueo por etiqueta sin confirmar sin preguntar a las
retenciones por actualización, al arrendamiento ni al interruptor de emergencia (ahora pregunta a los tres; mientras alguno rechaza,
las sesiones no se terminan y la fila se confirma como antes de 4.6.0, porque el cortafuegos aplica el bloqueo), y MikroTik pide ahora
el arrendamiento antes de cada petición y no solo entre pasos.

**Cuándo termina una acción (4.7.0).** Una acción vence 30 segundos después del final que muestra (con retraso, nunca antes: el margen
cubre una conmutación por error a un nodo cuyo reloj va adelantado). La tarea de caducidad ya no mira cada 10 segundos. Lee el primer
vencimiento de la base de datos cuando DENIS arranca, después de cada una de sus pasadas y cada vez que este DENIS escribe una acción
que recibe un final, un final anterior, un estado nuevo o una hora de reintento nueva; entonces duerme hasta ese momento, pero una
pasada nunca empieza antes de 10 segundos después de la anterior (20 segundos tras un arranque), así que una acción termina dentro de
los 10 segundos siguientes a su vencimiento, como máximo 30. Como respaldo ejecuta una pasada completa al menos cada 30 segundos, así
que también un final escrito por otro nodo o un aviso de despertar perdido se atiende como máximo 30 segundos después de que la acción
venza. Una retirada que falló o fue rechazada se vuelve a intentar según su propio calendario (un minuto, cinco minutos, un cuarto de
hora y después cada hora); una acción que una pasada no pudo tomar (una ampliación que sigue abierta) se ofrece otra vez 10 segundos
después. La primera pasada tras un arranque espera 20 segundos, como antes. Documentado y comprobado por pruebas con un reloj de prueba
(`nac_jobs_tests`); no medido en equipo real.

**Un dispositivo lento no retiene a los demás (4.10.1).** El trabajo de caducidad libera en hasta cuatro dispositivos
a la vez; las liberaciones en un mismo dispositivo siguen yendo una tras otra. Mientras espera a un dispositivo lento
(un despliegue en un cortafuegos Cisco tarda minutos), vuelve a leer el libro cada 10 segundos y libera lo que ha
vencido en los demás dispositivos. La comprobación horaria deja un dispositivo que no dijo nada durante un minuto
hasta su siguiente pasada y sigue con los demás. Tras el reinicio de un cortafuegos Palo Alto que perdió sus
etiquetas, DENIS marca primero cada bloqueo afectado como sin confirmar y después vuelve a registrar las etiquetas,
durante dos minutos como máximo en una pasada; la siguiente pasada continúa. Límites: más de cuatro dispositivos que
no responden a la vez siguen haciendo esperar a los demás, y varias liberaciones en un mismo Cisco FTD se despliegan
una tras otra.

**Las tareas recorren todo el conjunto a lo largo de los ciclos (4.5.3, cuarta revisión).** Una pasada de la tarea de caducidad lee como
máximo 40 páginas de 50 filas. Una pasada que se detiene ahí guarda su posición (`nac.expiry_cursor`, un ajuste del almacén, así que
sobrevive a un reinicio y a una conmutación por error); la siguiente continúa detrás de ella y, cuando llega al final del conjunto,
sigue desde el principio hasta el lugar donde empezó y borra la posición. Por tanto, las filas que siguen vencidas tras su intento (una
ampliación abierta, un registro que esta versión no entiende) no pueden impedir que las filas de detrás lleguen a ofrecerse: toda fila
vencida se ofrece en (filas / 2,000) + 1 pasadas. `more` en el resumen de la pasada significa exactamente «no se abarcó todo el
conjunto». El relleno de finales que faltan (`nac.backfill_cursor`), la resolución de ampliaciones abiertas (`nac.settle_cursor`) y el
barrido de arranque de la tarea de conciliación (`nac.sweep_cursor`, bajo el identificador del arranque del proceso) guardan sus
posiciones del mismo modo. Si una acción en retirada está vencida depende de quién la reclamó; eso lo lee del JSON de la fila la única
función que usa todo lo demás de DENIS (una cadena `claimed_by` de nivel superior), en Rust, después de un prefiltro SQL acotado, así
que SQLite y PostgreSQL no pueden diferir sobre una grafía heredada, y los umbrales de reloj se calculan en Rust (un reloj extremo ya
no desborda el `bigint` de PostgreSQL). El recorrido horario de la tarea de conciliación sigue apoyándose en el `last_checked_at` de
cada fila para avanzar (una fila cuya comprobación no se puede guardar vuelve al frente del recorrido de la hora siguiente) y lee como
máximo 100,000 filas por pasada.

**Detalles de recuperación (4.5.2).** Un resultado que la base de datos rechaza nunca se comunica como el éxito que no confirmó: una
aplicación responde `unconfirmed` (código `not_recorded`) y la fila sigue `pending` con su final hasta que la tarea de conciliación lee
el dispositivo; una retirada responde `rollback_failed` (código `not_recorded`) y sigue `rolling_back` hasta el siguiente intento. Una
acción temporal que una versión anterior dejó activa con una duración pero sin final recibe el final que debía tener (la hora del efecto
más la duración; cuando eso es muy del pasado, una hora a partir de ahora para que aún se pueda ampliar), una vez, auditado como
`nac.end_backfilled`. La consulta de la tarea de caducidad aplica la misma espera que su regla de toma de control (10 minutos para una
retirada que dejó otro arranque del proceso, 45 para la de este) antes de su límite, así que las retiradas que no están vencidas no
pueden ocultar las que sí lo están. La tarea de conciliación lee como máximo 200 dispositivos por pasada, primero las filas en duda y
después las leídas hace más tiempo; la primera pasada tras un arranque continúa en los siguientes ciclos de cinco minutos hasta haber
leído todas las filas. Cuando el bloqueo ha desaparecido, la consola pregunta *Bloquear de nuevo…*: si responde que sí, se abre el
cuadro **Responder** normal para el mismo destino, acción y equipo con la duración que eligió para la ampliación (si no, la original),
así que el plan, las advertencias, las confirmaciones, la contraseña, el interruptor de emergencia, los límites y los interruptores de
laboratorio se aplican como para cualquier bloqueo nuevo; con *Cancelar* no cambia nada. DENIS nunca hace el bloqueo nuevo por su
cuenta. La acción antigua se queda como está hasta que la siguiente relectura la cierra como cambiada fuera de DENIS, o usted la
libera.

Cuando un plan del cuadro caduca y se hace de nuevo, una advertencia que marcó sigue marcada solo cuando vuelve a decir las mismas
palabras; *He leído las advertencias* se pide otra vez siempre que las advertencias cambiaron.

![La lista de respuestas activas](../../docs/img/enforcement-active.png)

### Acciones sin hora de fin (4.7.0)

Dos tipos de acción se hicieron por una vía que DENIS ya no usa, y ambos no tienen hora de fin, y uno tampoco tiene tipo de acción
(una fila de puerto del primer control de puertos con un tipo de acción pero sin clave de destino se cierra del mismo modo): siguen en
vigor hasta que una persona las libera, y DENIS nunca libera una por su cuenta (a ellas no se les aplica ningún tiempo de espera).
Estado muestra **una** nota para ambos (código `nac_no_end`), "N actions made by DENIS through a route it no longer uses have no end
time", con el total y el recuento por tipo de conector; `GET /api/nac` lleva los recuentos como `without_end`, sobre los sitios que el
lector puede ver (la nota cuenta todos los sitios) (`snmp_port`, `old_block`). La nota desaparece cuando se libera o se cierra la última
acción así. Las acciones de puerto se liberan desde la lista de *Red, Respuesta, Bloqueado actualmente por DENIS*; los bloqueos de la
antigua petición Block se liberan en el dispositivo a mano (desde 4.9.0, vea abajo). Ambos se pueden cerrar con *Resuelto a mano…*
cuando DENIS no puede liberarlos (la contraseña, un motivo y la marca donde DENIS no puede leer el dispositivo; la misma petición,
`POST /api/nac/actions/{id}/resolved-by-hand`).

**Bloqueos de la antigua petición Block al actualizar a 4.9.0.** En cada arranque, DENIS 4.9.0 mira en cada base de datos (SQLite y
PostgreSQL, todos los inquilinos) los bloqueos de la propia petición Block de un conector (hasta 4.6) que siguen en vigor. Nunca toca un
dispositivo para esto, nunca cierra un registro y nunca borra ninguno:

* **Los bloqueos de cliente de UniFi** se convierten en acciones corrientes del menú Responder (*Bloquear dispositivo*, método
  `block_sta`, sin hora de fin), cuando el registro nombra el controlador y el sitio a los que el conector apunta ahora. Su *Liberar*
  pasa entonces por la misma vía que cualquier otra acción: el mismo `unblock-sta` en el controlador que antes, y se relee el
  controlador antes de que el registro diga *restaurado*. El registro conserva su número y sus detalles antiguos y gana el controlador y
  el sitio (como los registra toda acción nueva), así que una liberación después de apuntar el conector a otro controlador o sitio se
  rechaza (*Falló la retirada*) y nunca se envía allí; el registro de auditoría tiene una entrada `nac.unifi.legacy_converted` por
  registro. Un registro que nombra otro controlador o sitio, o que no dice cuál, no se convierte en una acción: se marca como *Requiere
  atención* (`nac_old_row_other_destination`, abajo). A un registro convertido en acción por una compilación 4.9.0 anterior a esta
  comprobación se le da el controlador y el sitio que nombran sus propios detalles (`nac.unifi.legacy_destination` en el registro de
  auditoría).
* **Todos los demás registros** se marcan como *Requiere atención*, y Estado nombra cada uno con el número de registro, lo que bloquea,
  el conector y el paso manual: libere usted el bloqueo en el dispositivo (el nombre o comentario de la entrada empieza por `DENIS`;
  vea la página del conector) y después cierre el registro con *Resuelto a mano*. El código dice por qué:
  `nac_old_row_manual_release` para un registro de cualquier otro tipo (FortiGate, PAN-OS, SonicWall, OPNsense, Check Point, Juniper,
  NSX, MikroTik, WatchGuard, Meraki, AWS, Azure, Hyper-V, Proxmox, RADIUS CoA), y para un registro UniFi cuyo cliente ya retiene otra
  acción en vigor o cuya dirección no es una dirección de hardware; `nac_old_row_other_destination` para un registro UniFi que nombra
  otro controlador o sitio que el del conector ahora, o que no dice cuál (quite el bloqueo en el controlador y sitio donde se hizo);
  `nac_old_row_connector_gone` cuando su conector se quitó o es de un tipo que esta versión no conoce; `nac_old_row_no_target` cuando el
  registro no dice qué se bloqueó. Desde 4.9.0 DENIS ya no libera él mismo un bloqueo así: la liberación de la antigua petición Block
  se quitó (decisión del 2026-12-15, ADR 0023), porque ninguna instalación tenía uno abierto y la vía de acciones liberaría mal varios
  tipos.

Cuando a una base de datos no le queda ningún registro así, DENIS lo anota una vez (clave de ajuste `nac.legacy_rows.none_left`). Volver
a 4.8 tras la actualización es seguro: 4.8 lee un registro UniFi convertido como una acción y lo libera con la misma llamada al
controlador (leído en el código, no probado en un controlador).

**Acciones de puerto hechas antes de 4.2.** El primer control de puertos (4.0 y 4.1) apagaba puertos de switch. *Activar* (o *Liberar*)
vuelve a encender el puerto y lo relee. Donde DENIS no puede hacerlo (vea *Un puerto de switch apagado por el primer control de puertos*
arriba), *Resuelto a mano* lee antes el puerto: si sigue apagado, no se cierra nada (`still_present`); si está encendido, el registro se
cierra como comprobado; si no se puede leer, solo su marca lo cierra. No se escribe nada en el switch. Mientras otra acción retiene el
switch (por ejemplo, se está ejecutando el *Activar* del mismo registro) no se cierra nada, marcado o no: la respuesta es `switch_busy`;
vuelva a intentarlo dentro de un momento. El registro del cierre (su entrada en el registro de estados y la entrada de auditoría) dice
si DENIS leyó el puerto (`device_checked: true`) o el cierre fue bajo su palabra (`device_checked: false`).

*Límite conocido (mejor estimación a partir del código, no probada en un switch).* Un registro escrito por 4.0.x no guarda ninguna
dirección del switch, solo su identificador, así que DENIS no puede saber que ese identificador nombra ahora otro dispositivo. Si una
entrada de switch conservó su identificador pero se le asignó otro dispositivo, y allí se enciende un puerto con el mismo nombre en el
mismo índice, *Resuelto a mano* cierra el registro antiguo como comprobado (`device_checked: true`), y *Activar* encendería ese puerto.
Los registros desde 4.1.0 guardan la dirección y en ese caso se rechazan (`switch_changed`, `cannot_tell`). El código de 4.0.x está
congelado y sin cambios; si sustituyó un switch bajo el mismo identificador, mire el switch y el puerto del registro antes de cerrarlo.

**Bloqueos hechos mediante la antigua petición Block.** Hasta 4.6 también se podía hacer un bloqueo con la propia petición *Bloquear…*
del conector (retirada en 4.7.0). La lista marca cada uno como «Antigua solicitud Block» (`legacy: true` en
`GET /api/nac/connectors/blocked` y en `GET /api/nac/actions`). Desde 4.9.0 DENIS no los libera (salvo los bloqueos de cliente de
UniFi, que la comprobación del arranque convierte en acciones corrientes): *Liberar* sobre un registro así responde `409` con
`code: legacy_row` y la frase de que el registro necesita una liberación manual, y no se envía nada a ningún dispositivo.
`POST /api/nac/connectors/{id}/plan` y `/apply` con `action: unblock` responden `410` con `code: retired`, como lo hace un bloqueo desde
4.7.0. Libere usted el bloqueo en el dispositivo y después cierre el registro con *Resuelto a mano…*: un motivo, su contraseña y la
marca que dice que lo quitó. DENIS no envía nada ni comprueba nada; cierra el registro como *Cambiado fuera de DENIS*, no como
liberado, y lo audita (`nac.<kind>.closed_by_hand`).

### Los estados de una acción

Toda acción tiene un estado. Los scripts lo leen como `state` en `GET /api/nac/actions` (las palabras de abajo están en `state_info`
junto a él). `disabled` es el nombre histórico de «en vigor y confirmada». Los estados *activos* pueden seguir teniendo efecto en un
dispositivo, y un destino tiene una sola acción activa a la vez; los demás son historia. La columna *Se puede* es lo que aceptan los
botones y la API en ese estado, y *Pasa a* es cada cambio que hace el código desde él. La tabla se escribe a partir del código
(`src/nac_state.rs`) y una prueba falla cuando difiere. Desde 4.6.0 DENIS comprueba cada cambio de estado contra esta tabla: un cambio
que no figure en ella todavía se registra en esta versión, y queda marcado en el historial de estados de la acción (`unlisted_move`,
motivo `unlisted`) y en el registro, para que se pueda encontrar; Estado cuenta los de los últimos 30 días; las propias pruebas de DENIS
fallan con él.

<!-- states:begin -->

| Estado (`state`) | Palabras | Activo | Color | Palabra de resultado | Se puede | Pasa a |
|---|---|---|---|---|---|---|
| `pending` | Iniciando | sí | warn | `pending` | ninguno | `disabled`, `unconfirmed`, `partial`, `failed`, `completed` |
| `disabled` | En vigor | sí | neutral | `enforced` | `check`, `release`, `extend`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `unconfirmed` | Sin confirmar | sí | warn | `unconfirmed` | `check`, `release`, `extend`, `resolve_by_hand` | `disabled`, `partial`, `rolling_back`, `restored`, `restored_elsewhere`, `failed`, `completed` |
| `partial` | Hecho en parte | sí | warn | `partial` | `check`, `release`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `rolling_back` | Retirándose | sí | warn | `rolling_back` | ninguno | `disabled`, `unconfirmed`, `partial`, `rolling_back`, `rollback_failed`, `restored`, `completed` |
| `rollback_failed` | Falló la retirada | sí | bad | `rollback_failed` | `release`, `retry`, `resolve_by_hand` | `rolling_back`, `restored`, `restored_elsewhere` |
| `restored` | Liberada | no (historial) | ok | `restored` | ninguno | ninguno |
| `restored_elsewhere` | Cambiado fuera de DENIS | no (historial) | neutral | `restored` | ninguno | ninguno |
| `failed` | Fallida | no (historial) | bad | `failed` | ninguno | `unconfirmed` |
| `completed` | Hecha | no (historial) | ok | `completed` | ninguno | ninguno |

<!-- states:end -->

La ventana de detalle de la acción se lee en palabras sencillas: la cronología dice «Iniciando → En vigor» y cada paso en el
dispositivo dice *Hecha*, *Rechazado por el dispositivo*, *No hace falta* o *Sin una respuesta clara*. Pase el ratón por encima de una
palabra para ver el valor en bruto que el soporte puede pedirle. Una retirada que encuentra que la cosa ya no está (un cliente Wi-Fi
que se fue antes de que se borrara su fila) cuenta como *No hace falta*, no como un rechazo.

En SQLite cada escritura del registro de la acción (la intención escrita antes de cambiar el dispositivo, cada paso, cada cambio de
estado, un plan tomado) se sincroniza en disco antes de que DENIS responda o siga (4.6.0): un corte de energía no deshace una acción
sobre la que DENIS ya actuó. El resto de la base de datos (dispositivos, tráfico, métricas) se sincroniza con menos frecuencia, como
antes, así que un corte de energía puede perder sus últimos momentos. PostgreSQL sincroniza cada commit según sus propios ajustes.

## Acciones de reglas

**Nuevo en 4.2.** «Preparar una respuesta para que yo la apruebe» no hace nada por sí solo. «Responder automáticamente» es
**Experimental**: se probó solo contra conectores simulados, no en equipo real. La API está en
[API: acciones de reglas](api.md#acciones-de-reglas).

Cada regla propia (una regla IT o una regla OT en la página Reglas) y cada política de zona y lista de permitidos tiene un ajuste,
**Cuando esta regla coincide**, con tres opciones. Aparece una vez guardada la regla.

* **Solo avisarme** (lo predeterminado). Recibe una alerta. DENIS no cambia nada en su red.
* **Preparar una respuesta para que yo la apruebe.** DENIS deja listo un bloqueo; no pasa nada hasta que usted lo apruebe con su
  contraseña.
* **Responder automáticamente** (*Experimental*). DENIS bloquea por sí mismo, por un tiempo limitado, y se lo dice; puede deshacerlo.

Bajo la opción, **Qué haría esto** muestra con qué frecuencia habría coincidido la regla en los últimos 7 días, en qué dispositivos,
qué le habría pasado a cada uno y mediante qué conector, y aproximadamente cuántas respuestas al día esperarían por usted. Para una
regla guardada cuenta las alertas propias de la regla; para una regla IT u OT que está editando es una estimación a partir de lo que
DENIS ha aprendido (las mismas cifras que el ensayo propio de la regla). Un dispositivo para el que DENIS nunca prepara una respuesta
figura como *Nunca*, con el motivo: los dispositivos industriales (salvo el remitente que nombra una regla OT), el propio DENIS, la
puerta de enlace, el equipo de red y los servidores, y la lista «No tocar». Una regla que prepararía más de 20 respuestas al día le pide
antes marcar una casilla.

**Qué regla puede hacer qué.**

| Regla | Actúa sobre | Preparar para aprobación | Automática |
|---|---|---|---|
| Política de zona (denegar) | el dispositivo que la incumplió | bloquear el dispositivo, cuarentena | bloquear el dispositivo, cuarentena |
| Lista de permitidos | el dispositivo que la incumplió | bloquear el dispositivo, cuarentena | bloquear el dispositivo, cuarentena |
| Regla IT | el dispositivo, o solo su conexión a esa dirección y puerto | bloquear la conexión (predeterminado), bloquear el dispositivo, cuarentena | bloquear la conexión, bloquear el dispositivo |
| Regla OT | el **remitente** de la orden, nunca el destino (el PLC) | bloquear la conexión del remitente al destino (predeterminado), poner en cuarentena al remitente | nunca |

Las reglas incorporadas siguen siendo «solo avisar» en 4.2.

**Tras una actualización.** Una política que ofrecía bloquear dispositivos (el ajuste de 4.1) pasa a «preparar», mediante el mejor
conector de la ruta del dispositivo. Una política marcada para la aplicación automática en 4.1 sigue siendo automática y activa: una
actualización no deshace una marca deliberada.

### Esperando su aprobación

Una regla puesta en «preparar» convierte una coincidencia en una respuesta que le espera: en **Red → Respuesta** (primera sección), en
la página de Alertas, en el panel del dispositivo y detrás de la campana («Laptop-17 broke 'Cameras: no internet'. A response is ready
for your approval.»). Una política de zona o una lista de permitidos prepara una tras 3 minutos distintos dentro de 10 minutos; una
regla IT u OT en su primera coincidencia. Cada fila dice qué regla coincidió, cuántas veces y cuándo por última vez, y qué está listo:
la respuesta, cuánto tiempo (1 hora salvo que la regla diga otra cosa) y mediante qué conector, con el motivo por el que DENIS lo eligió:

1. un cortafuegos en la ruta del dispositivo (*verificado*: enruta la red del dispositivo y es su puerta de enlace), la red más
   específica primero. La dirección que un controlador informa para el dispositivo (UniFi, Meraki, Omada y los demás que leen clientes)
   cuenta como el lugar donde está ahora, así que un dispositivo que pasó detrás de un router que DENIS no puede ver se sigue ubicando;
   la tarjeta dice cómo y dónde lo ve el controlador;
2. un conector que *controla este dispositivo directamente* (un controlador o un hipervisor), solo cuando ahora mismo lista el
   dispositivo como uno de sus propios clientes: DENIS lee los clientes de los conectores que lo ofrecen (activado en *Leer los
   clientes*), los empareja por dirección de hardware y se fía de una lectura que no esté obsoleta y de un cliente que esté conectado y
   que el controlador haya visto dentro de tres intervalos de lectura. Un conector no vinculado a un sitio cuenta solo cuando la
   dirección de hardware pertenece a dispositivos de un solo sitio: un dispositivo conocido en dos sitios lo lista solo un conector
   vinculado al sitio correcto. La tarjeta dice cómo lo ve el controlador (por Wi-Fi en un punto de acceso, o por cable detrás de un
   switch). Eso es un indicio, no una prueba de que el tráfico se detenga: el resultado de la acción es la propia relectura del
   controlador. Un conector que no lista el dispositivo nunca se elige por usted; todavía puede elegirlo cuando revise la respuesta,
   con su advertencia;
3. un cortafuegos *configurado para enrutar esta red (sin comprobar)*;
4. para una cuarentena, *el puerto del switch donde está el dispositivo*, solo cuando DENIS conoce ese puerto con certeza y no hay nada
   más detrás de él.

Cuando DENIS no puede saber qué cortafuegos está en la ruta del dispositivo, la respuesta se prepara de todos modos y usted elige el
cortafuegos al revisarla; el cuadro del plan le pide entonces marcar la advertencia de ruta. Un conector elegido en la regla se usa
cuando puede actuar, y la fila lo dice cuando no puede.

* **Revisar...** abre el cuadro del plan normal, ya relleno. Su propio motivo, cada marca de advertencia y su contraseña siguen siendo
  obligatorios: un clic abre un cuadro listo, nunca bloquea por sí solo.
* **Ahora no** la oculta durante 4 horas, 1 día o 3 días. Vuelve solo si la regla coincide otra vez después. Mientras tanto, una regla
  puesta en responder automáticamente tampoco actúa sobre ella.
* **Rechazar**: *Esto es normal para este dispositivo* o *La regla se equivoca aquí*. No hay ninguna respuesta nueva para este
  dispositivo y regla hasta que la regla cambie; la segunda ofrece añadir una excepción.

Un dispositivo y una regla tienen como máximo una respuesta en espera. Una regla tiene como máximo 20 en espera a la vez y 10 nuevas
por hora; más allá la lista dice que la regla puede ser demasiado amplia y ofrece **Cambiar la regla a solo avisar**. No se prepara
ninguna respuesta para un dispositivo de la lista «No tocar», para el dispositivo de un conector o switch, ni mientras DENIS tiene una
acción sobre el dispositivo y durante una hora después de que terminara. DENIS vuelve a comprobar una respuesta en espera cada 5
minutos: se cierra cuando la regla se desactiva, se borra o se pone en solo avisar, cuando el dispositivo pasa a No tocar o cuando el
dispositivo ya está bloqueado. Una respuesta no aprobada caduca 3 días después de prepararse, incluso mientras el dispositivo sigue
coincidiendo; la siguiente coincidencia prepara una nueva. Cada respuesta preparada genera su propio aviso, que nombra su dispositivo y
abre esa respuesta, y como máximo 6 de ellos por hora llegan a sus canales de notificación. No se aprueba nada desde una notificación,
un enlace o un teléfono: los enlaces solo abren la consola.

### Responder automáticamente

**Experimental.** La opción automática sigue atenuada, con una línea por motivo y un enlace **Solución:**, hasta que todo esto sea
cierto: la aplicación está activada, los dos interruptores de laboratorio están activados, la automatización por reglas está activada
(vea [Automatización](#automatización)), su cuenta puede usar la respuesta, se ha elegido un conector y método fijos (nunca «el mejor de
la ruta») y el tipo de regla lo permite.

* **Primero un periodo de prueba.** Elegirla necesita su contraseña e inicia un periodo de prueba de al menos 7 días. Durante la prueba
  DENIS sigue preparando respuestas para su aprobación y ejecuta toda la decisión automática sin aplicarla: anota lo que habría hecho
  (o por qué no habría actuado). **Registros del período de prueba…**, bajo la opción, los enumera; juzgue cada uno como *Correcto*,
  *No debería haber actuado* o *Dispositivo equivocado*. Aprobar la respuesta correspondiente cuenta como correcto, rechazarla como
  erróneo (una aprobación o un rechazo juzga un registro, y una aprobación cuenta como correcto solo cuando usted aplicó lo que la regla
  habría hecho: la misma respuesta, conector y dispositivo). Una respuesta que sigue coincidiendo es un registro al día. Puede actuar por
  sí sola solo después de la prueba, cuando habría actuado al menos 3 veces (los registros de un dispositivo de un mismo día cuentan una
  vez), al menos el 90 % de lo que juzgó coincide y no marcó ningún «dispositivo equivocado» en los últimos 7 días. Activarla de verdad
  (en la misma lista) necesita su contraseña y la frase tecleada **AUTOMATIC ENFORCEMENT**. La lista sigue legible durante 90 días
  después, para comparar.
* **Dos coincidencias.** Una regla IT actúa por sí sola solo tras 2 coincidencias separadas por al menos 10 minutos. Un bloqueo de
  conexión necesita además que el administrador que activó la automatización tenga el permiso para bloquear conexiones.
* **Solo lo que el dispositivo abrió por sí mismo.** Una conexión con una dirección exterior se registra en el
  dispositivo local, la abriera quien la abriera. Por eso, una política de zona, una regla IT y Autopilot ante una
  sugerencia de bloqueo actúan por sí solos únicamente cuando DENIS vio los apretones de manos TCP y el dispositivo
  abrió suficientes de las conexiones que motivan la respuesta: tantas como hacen una sugerencia de bloqueo (3 por
  defecto) para una política de zona, 2 coincidencias con al menos 10 minutos de diferencia para una regla IT. Cuando
  las abrió el otro lado, cuando DENIS no vio el inicio (una conexión abierta desde hace mucho, un agente antiguo), o
  con UDP y otros protocolos sin apretón de manos, la respuesta queda preparada y le espera a usted (código
  `opener_not_confirmed`).
* **Conexiones de una regla IT.** Los registros de flujo de DENIS no guardan ningún sentido (el puerto es el menor de los dos), así que
  un bloqueo de conexión que prepara una regla IT dice que el sentido es una suposición de DENIS. El plan advierte de ello, así que un
  bloqueo así siempre le espera a usted; bloquee el dispositivo si debe ocurrir por sí solo. Una conexión a una dirección IPv6 se
  bloquea desde la dirección IPv6 del dispositivo.
* **Límites.** Como máximo 1 o 2 respuestas automáticas por regla y hora (predeterminado 1), dentro de los límites de
  [Qué hace DENIS por sí mismo](#qué-hace-denis-por-sí-mismo-y-qué-nunca-hace). Nunca más de 7 días. Nunca cuando el plan tiene una
  advertencia: entonces la respuesta le espera a usted, y la fila dice por qué DENIS no actuó.
* **Cada edición de la regla** o de cualquier zona (todo tipo de regla puede nombrar zonas) devuelve «automática» a «preparar», con un
  aviso que dice por qué. También ocurre si desaparece su conector. Una regla editada en las últimas 24 horas no actúa por sí sola.
* **Liberar lo que hizo** también puede pausar la regla: *Pausar también...* en el cuadro de liberación la devuelve a «preparar» (la
  misma respuesta), sin contraseña.
* **Desactivar la automatización** pausa todas las reglas automáticas: en su lugar preparan respuestas para aprobar.
* **Desde una consola MSP**, «preparar» es un cambio de Configuración; «automática» y activarla de verdad son cambios de Aplicación.
  Una respuesta automática que eligió un técnico, o que activó de verdad, vuelve a «preparar» cuando termina el enlace MSP.

Cada cambio del ajuste está en el registro de auditoría con el valor antiguo y el nuevo (`policies.response`, por `denis` en los cambios
automáticos), y también `policies.response.live`, `nac.prompt.dismissed`, `nac.prompt.reviewed`, `nac.rule_trial.would` y
`nac.rule_trial.judged`. La propia acción es `nac.<connector>.<action>`, por usted (aprobada) o por `rule:<policy id>` (automática), como
cualquier otra acción.

**Una lista de amenazas puesta en bloquear por sí sola** pasa el mismo periodo de prueba desde 4.7.0 (al menos 7 días, al menos 3
registros de «habría bloqueado», el 90 % de los juzgados correctos, ningún «dispositivo equivocado» en los últimos 7 días, y después la
contraseña y **AUTOMATIC ENFORCEMENT**), con dos diferencias: usted juzga sus registros en el cuadro de prueba propio de la lista
(aprobar o rechazar un bloqueo preparado no juzga ninguno), y una vez activa solo bloquea lo que coincidió después de activarse. Una
lista que ya bloqueaba por sí sola antes de 4.7.0 sigue haciéndolo desde el principio, sin periodo de prueba (activada o desactivada en la
actualización). Vea [Listas de amenazas](threat-lists.md#el-periodo-de-prueba-de-una-lista-que-bloquea-por-sí-sola).

![Una respuesta esperando aprobación en la página de Alertas](../../docs/img/enforcement-prompts.png)

## Aún no disponible

* **Acciones de reglas** para las reglas incorporadas, la aprobación desde un teléfono y una línea en la propia alerta que diga que hay
  una respuesta preparada.

* **La aplicación desde una consola MSP** en el maestro local de un cliente no está construida para acciones sobre dispositivos más allá
  de lo que permiten el nivel y las casillas de [Gestión MSP](msp-management.md).

## Probar un conector y qué significa el resultado (4.5)

* **Probar conexión lee el dispositivo**, también mientras la aplicación está apagada y cuando se alcanza el límite por hora: esas dos
  cosas protegen los cambios, y una prueba no cambia nada. Un token erróneo, una contraseña errónea o un dispositivo inaccesible hacen
  fallar la prueba (antes de 4.5 la prueba de FortiGate y de los tipos probados con un bloqueo de ensayo pasaba sin contactar con el
  dispositivo mientras la aplicación estaba apagada, y un inicio de sesión de FortiGate o UniFi que fallaba aún podía mostrar ✓).
* **DENIS conserva el resultado, no la consola.** Un guardado que no cambia ni los ajustes ni una credencial (un cambio de nombre, una
  pausa, una reanudación) conserva el resultado; cualquier otro guardado lo borra a *Sin probar*, porque ya no describe lo que está
  almacenado. No se registra una prueba cuyo conector se editó mientras se ejecutaba. Cuando añade un conector, se conserva el resultado
  de una prueba de exactamente esos ajustes hecha en la última media hora.
* **Añadir equipo guarda en pausa una conexión sin probar o fallida** (la casilla *Guardarlo en pausa* está marcada hasta que pasa la
  prueba de exactamente esos valores; desmárquela para guardarlo activo de todos modos). Cambie un valor después de una prueba y el
  resultado se borra.
* RADIUS CoA no tiene ninguna sonda inofensiva: su prueba solo comprueba los ajustes y lo dice; DENIS contacta con el dispositivo de
  acceso en la primera acción real.
* Un inicio de sesión SSH que falla dice por qué cuando ssh lo dice: el nombre de usuario o la contraseña rechazados, la clave de host
  cambiada o aún no conocida, el dispositivo no accesible.

## Dónde encontrarlo en la consola

**Red** es un grupo del menú izquierdo, como Ajustes, con siete páginas: Mapa, Equipos, Comprobaciones de servicio, Inicios de sesión, Cambios de configuración, Respuesta y Configuración de red (las tres páginas de 4.6.0 se describen en [Comprobaciones de servicio](service-checks.md), [Contabilidad RADIUS](radius-accounting.md) y [Cambios de configuración](config-changes.md)). Las de equipos y respuestas:

* *Red → Mapa* (antes *Topología*): la puerta de enlace que DENIS conoce, sus switches y los cables entre ellos; pulse un switch para ver sus puertos con un papel y su motivo (enlace ascendente, troncal, agregación de enlaces, gestión, infraestructura, acceso). **Leer ahora** está en cada switch (en *Equipos*).
* *Red → Equipos*: cada switch que lee DENIS y cada cortafuegos, controlador o plataforma en la nube a través de los que actúa, en una sola tabla (antes eran *Ajustes → Switches* y *Ajustes → Conectores*). Añada un switch o un conector, lea o pruebe uno y la **prueba de escritura** de un switch. Cuando DENIS reconoce su puerta de enlace como un cortafuegos, ofrece configurar ese conector.
  Una fila por dispositivo físico: un switch que DENIS lee y un conector a través del que actúa son una sola fila con dos papeles (*Ports · SNMP*, *Enforcement · kind*) cuando la capa de identidad dice que son un mismo dispositivo, o cuando ambos están configurados en la misma dirección (la fila dice cuál: *misma dirección*, *indicado por el dispositivo*, *unido por el administrador*); la fila toma el nombre del conector, y los ajustes, las credenciales, Editar y Eliminar siguen siendo por papel. La fila muestra el estado en pocas palabras (*read 2m ago*, *Tested 1d ago*, *sin tabla de reenvío*, *Simulator only*); la flecha abre el detalle con las frases completas, lo que puede hacer, la última acción, el sitio y dónde está cableado. *Leer ahora*, *Probar* y *Editar* siguen visibles, el resto (*Probar la escritura*, *Bloquear…*, *Ubicados a mano…*, *Eliminar…*) está en el menú **⋯**.
* *Red → Respuesta*: una franja que dice si la aplicación está activada, el límite por hora y lo que su cuenta puede y no puede hacer, *Bloqueado actualmente por DENIS* (cada respuesta en vigor con su origen: una persona, una política de automatización por su nombre, Autopilot; liberar una automática también puede pausar su política), las respuestas que esperan su aprobación y *Dispositivos «No tocar»* (agrupados: incorporados, su lista, listas de conectores). Lo que puede hacer cada equipo está en *Red → Equipos*.
* *Red → Configuración de red*: una configuración guiada en siete pasos (descubrir, confirmar la puerta de enlace, añadir equipo, ¿mismo dispositivo?, cables de los que DENIS no está seguro, credenciales de escritura, ensayo).

![Red → Respuesta: la franja, las respuestas en vigor y los dispositivos «No tocar»](../../docs/img/network-response.png)

![Red → Equipos con dos conectores de cortafuegos configurados](../../docs/img/enforcement.png)

Ambas imágenes proceden de los datos de demostración; las respuestas y los dos conectores que salen en ellas son simulados, porque una consola de demostración nunca activa la aplicación.

*Ajustes → Política de respuesta* conserva lo que DENIS tiene **permitido** hacer: el interruptor de emergencia y el límite por hora, los interruptores de laboratorio y *Automatización*, bajo una franja de estado. El panel de un dispositivo tiene el bloque **Ubicación y respuesta** y el menú **Responder…**. *Usuarios* muestra los permisos de aplicación de cada administrador.

Las direcciones antiguas siguen funcionando: `#topology` abre *Red → Mapa*, `#settings/switches` y `#settings/connectors` (y sus formas `/<id>/<field>`) abren *Red → Equipos*, y `#settings/enforcement`, `#settings/nac` y `#settings/automation` abren *Ajustes → Política de respuesta*.

## Detalles de la consola

Campos que comparten todos los conectores de cortafuegos. La consola muestra una línea corta bajo cada campo y una nota corta detrás de su (i); la explicación completa está aquí. Los campos propios de un conector se explican en la página de ese conector.

- **Como máximo este número de reglas de denegación de DENIS**: DENIS rechaza un bloqueo de flujo nuevo cuando ya gestiona ese número de reglas de denegación en este conector (50 de forma predeterminada, de 1 a 1000). Liberar un bloqueo libera un hueco.
- **Redes entre las que enruta este cortafuegos (CIDR, p. ej. 10.0.0.0/24)**: opcional. Cuando está fijado, DENIS advierte antes de bloquear un flujo en el que un dispositivo no está en ninguna de estas redes, porque el tráfico puede no pasar nunca por este cortafuegos. Vacío significa que DENIS no puede saber si el cortafuegos está en el camino: sus acciones aparecen entonces en *Otros equipos*, nunca se recomiendan y la automatización nunca las usa.

## Las páginas de los conectores

[SNMP v2c & v3 (port shutdown & quarantine VLAN)](nac/snmp.md), [Fortinet FortiGate](nac/fortigate.md), [Palo Alto PAN-OS](nac/paloalto.md),
[OPNsense](nac/opnsense.md), [SonicWall](nac/sonicwall.md), [Check Point](nac/checkpoint.md),
[Juniper SRX](nac/juniper.md), [WatchGuard Firebox](nac/watchguard.md), [MikroTik RouterOS](nac/mikrotik.md),
[Ubiquiti UniFi](nac/unifi.md), [Cisco Meraki](nac/meraki.md), [TP-Link Omada](nac/omada.md), [Cisco Catalyst 9800 wireless controller](nac/ciscowlc.md), [VMware NSX-T Data Center (NSX-T)](nac/nsx.md),
[Amazon Web Services security groups (AWS)](nac/aws.md), [Microsoft Azure network security groups (NSG)](nac/azure.md), [Microsoft Hyper-V](nac/hyperv.md),
[Proxmox Virtual Environment (VE)](nac/proxmox.md) y [RADIUS Change of Authorization (CoA)](nac/radius_coa.md). Qué está probado a qué nivel, y la lista de
comprobación del laboratorio del propietario, está en [Validación de la aplicación](nac/validation.md). La visión general de los conectores está en
[Zonas y políticas](segmentation.md#conectores-de-aplicación); la API de acciones está en [API](api.md).

<!-- source-sha256: b661a68af809d5481c86a2348b3ef9c91853bac746609a2dffb3a6526e41da1d -->
