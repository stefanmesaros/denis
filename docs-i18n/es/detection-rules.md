# Reglas de detección

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/detection-rules.md).*

**Verlas y cambiarlas en la consola:** la pestaña **Reglas** es una sola lista con un solo modelo. Arriba: la barra de
herramientas (un resumen, un buscador que encuentra una regla por nombre, id o palabras con la tecla `/`, los filtros *Todos*,
*Activado*, *Desactivado*, *Nuevo en 4.11.0* (la versión que usted instaló; solo mientras alguna regla lleve todavía
esa marca), *Con alerta en 7 días*,
*Cambiadas*, *Sin datos*, y un menú **+ Nueva regla**), después **Ajustes para todas las reglas** plegados en una línea
(puntuación mínima, modo de aprendizaje, Protección del rendimiento, perfiles de silencio; dentro están también el ajuste para
las reglas recomendadas de una versión nueva y *Secuencias y recuentos (experimental)*). A continuación viene **una sola
tarjeta, Sus reglas**: todo lo que ha escrito usted (reglas de TI, reglas de OT, reglas con varias condiciones) y, en un grupo
*Enviadas por <MSP>*, las reglas que entregó su MSP, cada una con una marca que dice de qué tipo es. Debajo están las reglas
integradas, según lo que detectan: **IT · red** (*Dispositivos y presencia*, *Tráfico hacia el exterior*, *Dentro de la red*,
*DHCP y DNS*, *Switches*) y **OT · industrial** (*Comandos a controladores*, *Rutas y límites*). Un grupo está cerrado salvo
que una de sus reglas haya generado una alerta en los últimos 7 días; su encabezado cuenta las reglas, cuántas están
activadas, las alertas, las cambiadas, las nuevas y las que necesitan datos. Al final de la página están los desplegables
*Aceptadas como normales por Autopilot*, *Suprimidas por «Esto es normal»* y *Qué tan útil es cada regla*.

**Cada regla es una fila y cada fila tiene el mismo interruptor con el mismo significado: activado = la regla juzga y genera
alertas; desactivado = no hace nada** (no se ejecuta y no se cuenta). La fila muestra el interruptor, el nombre, el id,
pequeñas marcas (*Nuevo en 4.11.0*, *Recomendado*, *Experimental*, *En pausa: demasiado lenta*, *cambiado*, *ruidosa*,
*necesita análisis de tráfico*, excepciones, *n sin generar*), el [impacto de procesamiento](#impacto-de-procesamiento) de la regla,
**Más silenciosa / Normal / Más fuerte** (la mitad, una vez y el doble de su peso predeterminado; cualquier otro peso se
muestra como `×1.5`; en un teléfono, una sola elección) y **n alertas / 7 d**, que abre esas alertas en la página de Alertas.
La flecha abre los detalles: qué necesita la regla, una línea *Alerta siempre.* cuando la regla nunca puede mantenerse en
silencio, *En pausa: demasiado lenta* con el botón **Ejecutar de nuevo** cuando la protección contra sobrecarga la pausó, el
peso (`0` = desactivada, `0.5` = la mitad de fuerte, `2` = el doble; las puntuaciones tienen un tope de 100), *Alertar solo
desde la puntuación*, los umbrales (por ejemplo, cuántas desviaciones estándar cuentan como una transferencia inusual, o
cuánto tiempo debe callar un dispositivo), *Por qué no generó nada* y las excepciones. **El interruptor guarda de inmediato**
(una entrada en el registro de auditoría cada vez, con Deshacer en el aviso, para todo tipo de regla; al volver a activarla
se recupera el peso predeterminado). Los pesos y los umbrales se acumulan en una barra al final, «n cambios sin guardar ·
Descartar · Guardar cambios». Cuando el análisis de tráfico (`--flows`) está desactivado, una franja arriba dice cuántas
reglas no pueden dispararse. Los cambios se aplican en segundos, sobreviven a los reinicios, se limitan en el servidor a
intervalos razonables y se escriben en el registro de auditoría; *Restablecer todo* vuelve a los valores predeterminados. Las
opciones de línea de comandos (`--min-score`, `--rule-weight`, `--silent-minutes`, …) fijan los valores iniciales; un valor
guardado en la consola prevalece sobre ellas. La consola ajusta las reglas revisadas de más abajo y añade tres cosas suyas,
descritas en [Adaptar las reglas a su red](#adaptar-las-reglas-a-su-red). API: `GET/PUT/DELETE /api/rules`.

Todas las reglas son **basadas en reglas y explicables**: cada alerta muestra los factores que produjeron su puntuación. Las
puntuaciones van de 0 a 100; por debajo de `--min-score` (30 de forma predeterminada) un evento solo se registra. Cada regla
se puede escalar o desactivar: `--rule-weight <rule>=<weight>` (`0` desactiva, `0.5` reduce a la mitad, hasta `5`).
Una regla con peso `0` no genera nada. A partir de la 4.6.2, una regla que no aprende nada mientras observa (`mining_pool`,
`anonymizer_contact`, `dns_threat_domain`, `inbound_then_fetch`, `gateway_changed`, `lifecycle_device_seen`, `mac_flood`,
`ot_cross_cell`, `ot_offhours_command`, `ot_remote_access_path`) no se ejecuta en absoluto con peso `0`, así que no cuesta nada
y no guarda ningún intervalo entre alertas: al activarla de nuevo, alerta en la siguiente coincidencia. Todas las demás reglas
siguen aprendiendo en silencio con peso `0` (con qué suele comunicarse un dispositivo, qué herramientas y protocolos usa), de
modo que volver a activarla no empieza con una ráfaga de alertas de «primera vez». `anonymizer_contact` sigue el peso de
`threat_list_match` hasta que tenga el suyo.

Nombres de regla para `--rule-weight`: `new_device`, `new_destination`, `volume_anomaly`, `new_port`,
`unusual_hours`, `arp_conflict`, `device_silent`, `rogue_dhcp`, `new_device_burst`, `threat_list_match`,
`lan_scan`, `lan_sweep`, `outbound_fanout`, `dhcp_options_changed`, `dhcp_starvation`, `new_destination_v6`, `ot_new_conversation`, `ot_control_command`, `ot_internet_exposure`,
`ot_purdue_skip`, `ot_unexpected_writer`, `ot_command_watch`, `ot_write_escalation`, `ot_goose_conflict`, `it_watch`, `segmentation_violation`, `inbound_from_public`,
`dns_resolver_changed`, `port_move`, `new_on_port`, `vlan_change`, `fingerprint_changed`, `ot_new_function`, `ot_program_upload`,
`ot_concurrent_masters`, `ot_identity_changed`, `iot_initiates_admin`, `admin_into_critical`, `dns_threat_domain`,
`remote_access_tool`, `ot_recon`, `ot_cross_cell`, `ot_new_protocol`, `ot_remote_access_path`,
`ot_write_rate`, `ot_offhours_command`, `ot_exception_burst`, `inbound_bruteforce`, `inbound_then_fetch`,
`dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `anonymizer_contact`, `admin_spread`, `new_admin_listener`,
`daily_upload_new_owner`, `gateway_changed`, `rogue_dhcpv6`, `lifecycle_device_seen`, `mac_flood`, `hostname_clone`,
`rogue_network_device`, `dynamic_dns_first_use`, `new_domain_for_server`, `upload_to_file_share`,
`inbound_new_country`, `slow_scan`, `cleartext_admin_use`, `llmnr_nbns_responder`, `ot_time_source_changed`,
`ot_register_range`, `threat_list_domain`, `threat_list_url`, `threat_list_address`, `custom_rule`,
`protocol_on_unusual_port`, `cleartext_protocol_in_use`, `risky_protocol_to_internet`, `syslog_login_failures`,
`syslog_config_change`, `ai_service_first_use`, `upload_to_ai_service`, `ai_service_from_unusual_device`,
`quiet_target_touched`, `bittorrent_use`.

Cada alerta lleva **consejos**: haga clic en una alerta (pestaña Alertas o Eventos) para ver su resumen, *por qué* obtuvo esa
puntuación y *qué hacer a continuación*. Los mismos consejos están en `GET /api/meta/options` (`advice`).

## Las reglas añadidas en la 4.3, de un vistazo

DENIS 4.3 añade más de 40 detecciones. Cada una tiene más abajo su propia sección con lo que necesita, cómo puntúa y qué la
convierte en una falsa alarma; esta es la versión sencilla, una frase para cada una. Solo están desactivadas si usted les pone
el peso en `0`.

**Redes industriales** (vea la [guía de OT](ot-guide.md)):

* `ot_new_function`: un dispositivo usa en un controlador una función que nunca había usado.
* `ot_program_upload`: alguien copia el programa fuera de un controlador. Nunca se mantiene en silencio.
* `ot_concurrent_masters`: dos máquinas distintas escriben en el mismo controlador en un plazo de diez minutos. Nunca se mantiene en silencio.
* `ot_identity_changed`: un controlador anuncia otro firmware, número de serie, producto o fabricante. Nunca se mantiene en silencio. Por debajo de la puntuación mínima (un periodo de aprendizaje reiniciado) se comunica una sola vez, así que se almacena como evento informativo.
* `ot_recon`: un dispositivo pregunta a muchos dispositivos industriales quiénes son, como hace un escáner. Por debajo de la
  puntuación mínima (un periodo de aprendizaje reiniciado), una primera petición y un barrido mayor se comunican una sola vez,
  así que se almacenan como eventos informativos.
* `ot_cross_cell`: una escritura o un comando pasa entre dos dispositivos cuya «Zona / celda» en el registro es distinta, y ninguna política de zonas lo decide.
* `ot_new_protocol`: un dispositivo industrial empieza a usar un protocolo o servicio que nunca había usado. Por debajo de la puntuación mínima (un periodo de aprendizaje reiniciado) se comunica una sola vez, así que se almacena como evento informativo.
* `ot_remote_access_path`: una herramienta de escritorio remoto o de soporte remoto llega a un dispositivo de una celda de control.
* `ot_write_rate`: una ruta escribe con mucha más frecuencia que en cualquier momento de los últimos 14 días.
* `ot_offhours_command`: llega una escritura o un comando fuera del horario laboral que usted declaró para el sitio. No hace
  nada hasta que se configura un horario.
* `ot_exception_burst`: un dispositivo rechaza muchas peticiones en pocos minutos, como ocurre al sondear registros.

**Redes de oficina y de TI:**

* `inbound_bruteforce`: una red externa prueba una y otra vez un puerto de inicio de sesión de un dispositivo.
* `inbound_then_fetch`: un dispositivo al que se llegó desde internet después descarga de un sitio que nunca había usado.
  Nunca se mantiene en silencio.
* `dns_threat_domain`: un dispositivo consulta un dominio que una lista de amenazas nombra como infraestructura de software malicioso. Nunca se mantiene en silencio.
  La lista necesita una clave gratuita de abuse.ch (vea [`threat_list_match`](#threat_list_match-contacto-con-una-dirección-maliciosa-conocida-necesita---flows-y-una-lista-de-amenazas)).
* `dns_nxdomain_burst`: un dispositivo recibe respuestas fallidas para muchos dominios de aspecto aleatorio, como hace el software malicioso que busca su servidor. Por debajo de la puntuación mínima (un periodo de aprendizaje reiniciado) la ráfaga se almacena como evento informativo, como máximo uno por dispositivo cada 6 horas (4.7.0: el evento informativo tiene su propio intervalo, aparte del de la alerta).
* `mining_pool`: un dispositivo contacta con un grupo de minería de criptomonedas.
* `vpn_tunnel_start`: un dispositivo abre por primera vez un túnel VPN hacia internet.
* `anonymizer_contact`: un dispositivo contacta con un relé de salida de Tor.
* `remote_access_tool`: un dispositivo usa por primera vez una herramienta de acceso remoto (AnyDesk, TeamViewer y otras).
* `iot_initiates_admin`: una cámara, impresora u otro dispositivo IoT abre una sesión de administración hacia otro dispositivo.
* `admin_into_critical`: un dispositivo que nunca lo había hecho abre una sesión de administración hacia un dispositivo que usted calificó como alto o crítico.
* `admin_spread`: un dispositivo abre sesiones de administración hacia muchos dispositivos en un día.
* `new_admin_listener`: un dispositivo IoT o de campo empieza a ofrecer administración remota.
* `daily_upload_new_owner`: un dispositivo que no es un servidor envía 500 MB o más en un día a un proveedor que no había usado antes.
* `gateway_changed`: la dirección de hardware de la puerta de enlace predeterminada cambió de forma definitiva. Nunca se mantiene en silencio. Por debajo de la puntuación mínima (un periodo de aprendizaje reiniciado) el cambio se almacena como evento informativo, como máximo uno por cada dispositivo nuevo de puerta de enlace cada 7 días (4.7.0: el evento informativo tiene su propio intervalo, aparte del de la alerta).
* `rogue_dhcpv6`: un dispositivo nuevo responde como servidor DHCPv6 (necesita `--ipv6`). Nunca se mantiene en silencio.
* `lifecycle_device_seen`: un dispositivo que usted marcó como perdido, robado o retirado está en la red. Nunca se mantiene en silencio si está perdido o robado.

Algunas de estas necesitan algo además de la propia regla: contabilidad de tráfico (`--flows`), DNS pasivo, un puerto espejo o
contabilidad este-oeste. La sección de cada regla dice cuál, y la página de Reglas dice cuántas reglas no pueden dispararse
por falta de análisis de tráfico. La lista de herramientas de acceso remoto y de grupos de minería se entrega con DENIS y se
revisa en cada versión; la lista de puertos de las herramientas de acceso remoto no se ha contrastado con la documentación de
los fabricantes.

## Las reglas añadidas en la 4.4, de un vistazo

DENIS 4.4 añade doce detecciones. Cada una tiene su propia sección más abajo. **En una instalación que ya existía, todas llegan
desactivadas**: nada juzga y nada se ejecuta hasta que usted las active. En la página de Reglas, cada una lleva la marca
**Nueva en la 4.4.0** entre las demás reglas de su grupo, y el filtro *Nuevas en la 4.4.0* con su franja las reúne
([cómo funciona](#reglas-nuevas-en-una-versión)). Una instalación nueva recibe activadas las **recomendadas**. *Ruido* es la
frecuencia con la que se espera que una regla alerte en una red tranquila y corriente. Cuánto de su presupuesto de tiempo usa
una regla en su máquina es su [impacto de procesamiento](#impacto-de-procesamiento).

| Regla | Qué detecta | ¿Recomendada? | Necesita | Ruido | Nunca en silencio |
|---|---|---|---|---|---|
| [`mac_flood`](#mac_flood-una-avalancha-de-nuevas-direcciones-de-hardware-no-necesita-nada-más) | más de 200 direcciones de hardware nuevas en una fuente de captura en un minuto (se está inundando la tabla de direcciones de un switch) | sí | nada más | bajo | **sí** |
| [`hostname_clone`](#hostname_clone-dos-dispositivos-reclaman-un-mismo-nombre-no-necesita-nada-más) | dos dispositivos con direcciones de hardware de fabricante reclaman un mismo nombre a la vez | no | nada más | medio | no |
| [`rogue_network_device`](#rogue_network_device-un-switch-router-o-punto-de-acceso-nuevo-no-necesita-nada-más-los-switches-añadidos-por-snmp-muestran-el-puerto) | aparece un switch, router o punto de acceso donde se esperaba un dispositivo final | no | nada más; los switches consultados muestran el puerto | medio | no |
| [`dynamic_dns_first_use`](#dynamic_dns_first_use-un-nombre-de-dns-dinámico-usado-por-primera-vez-necesita-dns-pasivo) | un servidor, NAS, dispositivo industrial o estación de trabajo consulta por primera vez un nombre de DNS dinámico | no | DNS pasivo | medio | no |
| [`new_domain_for_server`](#new_domain_for_server-un-dispositivo-tranquilo-consulta-un-dominio-nuevo-necesita-dns-pasivo) | un dispositivo tranquilo consulta un dominio que nadie en el sitio había consultado | no | DNS pasivo | medio | no |
| [`upload_to_file_share`](#upload_to_file_share-una-gran-subida-a-un-servicio-de-intercambio-de-archivos-necesita---flows-y-dns-pasivo) | 50 MB o más en un día hacia un servicio público de intercambio de archivos | no | `--flows`, DNS pasivo | medio | no |
| [`inbound_new_country`](#inbound_new_country-un-puerto-de-administración-alcanzado-desde-un-país-nuevo-necesita---flows-en-el-enlace-a-internet) | un puerto de administración o VPN alcanzado desde un país que nunca se había conectado | no | `--flows` en el enlace a internet | medio | no |
| [`slow_scan`](#slow_scan-un-escaneo-lento-de-la-red-interna-necesita-contabilidad-este-oeste-o-un-puerto-espejo) | un dispositivo llega a 50 o más en un día, cuando nunca había llegado a más de 10 | no | contabilidad este-oeste o un puerto espejo | mayor en servidores (se excluyen) | no |
| [`cleartext_admin_use`](#cleartext_admin_use-se-ha-usado-un-protocolo-de-administración-sin-cifrar-necesita-contabilidad-este-oeste-o-un-puerto-espejo) | Telnet, FTP, rlogin o VNC sin cifrar usado por primera vez | no | contabilidad este-oeste o un puerto espejo | medio (equipos antiguos) | no |
| [`llmnr_nbns_responder`](#llmnr_nbns_responder-un-dispositivo-responde-consultas-de-nombres-que-no-son-suyos-necesita---flows-solo-ipv4-experimental) | un dispositivo responde consultas de cinco o más nombres que no son suyos (una herramienta que roba contraseñas) | sí | `--flows` en un enlace que transporte las consultas | bajo | **sí** |
| [`ot_time_source_changed`](#ot_time_source_changed-un-dispositivo-industrial-toma-la-hora-de-una-fuente-nueva-necesita-contabilidad-este-oeste---flows-o-el-decodificador-iec-104-experimental) | un dispositivo industrial toma la hora de una fuente nueva | no | contabilidad este-oeste, `--flows` o el decodificador IEC 104 | de bajo a medio | no |
| [`ot_register_range`](#ot_register_range-una-escritura-modbus-fuera-de-los-registros-habituales-necesita-los-decodificadores-industriales-experimental) | una escritura Modbus en registros en los que la ruta nunca había escrito | no | los decodificadores industriales | medio | no |

**Nunca en silencio** significa que ninguna decisión «Esto es normal» ni perfil de silencio oculta las alertas de la regla y
que la protección contra sobrecarga nunca la pausa. Solo están en la lista las dos reglas cuya evidencia no tiene ninguna
causa cotidiana: una tabla de direcciones de switch inundada y un respondedor envenenador. Las otras diez son aquellas que un
sitio tiene razones corrientes para ver (un switch de mesa, una máquina virtual clonada, una persona que viaja, un dispositivo
Telnet antiguo), así que puede decirle a DENIS que son normales para un dispositivo. `llmnr_nbns_responder`,
`ot_time_source_changed` y `ot_register_range` son **Experimental**. Los datos que necesitan las tres industriales se enumeran
en la [guía de OT](ot-guide.md#las-reglas-de-la-44-y-los-datos-que-necesita-cada-una).

## Las reglas añadidas en la 4.5, de un vistazo

DENIS 4.5 añade tres detecciones para las [listas de amenazas](threat-lists.md) que añada usted. Son reglas separadas, con su
propio interruptor, peso y excepciones: `threat_list_match` y `dns_threat_domain` siguen juzgando las listas que vienen con el
producto y el archivo indicado con `--threat-list`, exactamente como antes. **En una instalación que ya existía llegan
desactivadas** y llevan la marca **Nueva en la 4.5.0**, como toda regla nueva ([cómo funciona](#reglas-nuevas-en-una-versión));
ninguna se recomienda, porque cada una tiene causas corrientes (un nombre compartido con una red de contenidos, una entrada
que para usted es errónea), y ninguna hace nada hasta que usted haya añadido una lista.

| Regla | Qué detecta | Necesita | Nunca en silencio |
|---|---|---|---|
| [`threat_list_domain`](#threat_list_domain-se-ha-consultado-o-contactado-un-nombre-de-su-lista-de-amenazas-necesita-dns-pasivo-o-la-captura-de-nombres-de-servidor-y-una-lista-con-nombres) | un dispositivo consulta o contacta un nombre que figura en una de sus listas (y los inferiores, cuando la entrada lo indica) | DNS pasivo o captura de nombres | **sí** |
| [`threat_list_url`](#threat_list_url-se-ha-solicitado-por-http-sin-cifrar-una-dirección-web-de-su-lista-de-amenazas) | un dispositivo solicita, por HTTP sin cifrar, una dirección web (host y ruta) que figura en una de sus listas | captura de peticiones HTTP sin cifrar | **sí** |
| [`threat_list_address`](#threat_list_address-se-ha-contactado-una-dirección-de-su-lista-de-amenazas-necesita---flows-y-una-lista-con-direcciones) | un dispositivo contacta una dirección o red que figura en una de sus listas | `--flows` | **sí** |

**Lo que un sensor puede y no puede ver** decide lo que cada una puede encontrar. DENIS ve el nombre en una respuesta DNS *sin
cifrar*; DNS sobre HTTPS y DNS sobre TLS lo ocultan, y también un resolutor que el dispositivo use en un enlace que DENIS no
capture. Ve el nombre de servidor TLS y el host y la ruta de una petición HTTP sin cifrar cuando la captura de esos nombres
está activada (está desactivada de forma predeterminada). **No puede ver la ruta de una petición
HTTPS**: una entrada de lista con ruta solo coincide con HTTP sin cifrar, una entrada `https` no coincide con nada (la lista
dice cuántas contiene), y para HTTPS solo puede coincidir el host, que es una regla de nombres. Encrypted Client Hello y QUIC
ocultan también el nombre del servidor. Una coincidencia dice que un dispositivo pidió el nombre o la dirección, nunca que lo
que recibió fuera malicioso.

## Las reglas añadidas en la 4.8, de un vistazo

DENIS 4.8 añade ocho detecciones: tres leen el **protocolo reconocido por el contenido** (vea
[Reconocimiento de protocolos por contenido](deployment.md#reconocimiento-de-protocolos-por-contenido)), dos leen lo que informa un emisor de syslog y tres
miran el uso de servicios de IA. Cada una de las tres primeras juzga solo un flujo cuyo
protocolo se decidió a partir de los primeros paquetes; un flujo sin decisión (una conexión cuyo inicio DENIS no vio, un túnel
dentro de TLS, el reconocimiento desactivado o en pausa) nunca se juzga, y ninguna de ellas lee un puerto para adivinar un
protocolo. **En una instalación que ya existía llegan desactivadas** y llevan la marca **Nueva en la 4.8.0**
([cómo funciona](#reglas-nuevas-en-una-versión)); ninguna se recomienda, porque cada una tiene causas corrientes. Las tres primeras necesitan
`--flows` en el enlace a internet: el reconocimiento trabaja sobre el tráfico entre un dispositivo e internet, y **en esta
versión no se juzgan los flujos entre dos dispositivos locales**.

| Regla | Qué detecta | Necesita | Nunca en silencio |
|---|---|---|---|
| [`protocol_on_unusual_port`](#protocol_on_unusual_port-un-servicio-conocido-en-un-puerto-inusual-necesita---flows) | SSH, RDP, SMB, Telnet, FTP, MSSQL, Kerberos, LDAP o NFS reconocido en un puerto que no es el habitual, la primera vez por dispositivo y protocolo | `--flows` | no |
| [`cleartext_protocol_in_use`](#cleartext_protocol_in_use-un-protocolo-sin-cifrar-en-uso-necesita---flows) | Telnet, FTP, POP3, IMAP o SMTP reconocido, como un hallazgo por dispositivo con un recuento y la primera y la última vez | `--flows` | no |
| [`risky_protocol_to_internet`](#risky_protocol_to_internet-un-protocolo-arriesgado-con-internet-necesita---flows) | SMB, NFS, MSSQL, Kerberos, LDAP, RDP, SSH, Telnet o SNMP con una dirección de internet (también NTP para un dispositivo industrial), la primera vez por dispositivo y protocolo | `--flows` | no |
| [`syslog_login_failures`](#syslog_login_failures-fallos-de-inicio-de-sesión-comunicados-por-syslog-necesita-la-entrada-syslog-experimental) | 10 o más fallos de inicio de sesión que un emisor syslog de la lista comunicó de un dispositivo en 5 minutos | la entrada syslog | no |
| [`syslog_config_change`](#syslog_config_change-un-cambio-de-configuración-comunicado-por-syslog-necesita-la-entrada-syslog-experimental) | un cambio de configuración que un emisor syslog de la lista comunicó de un dispositivo | la entrada syslog | no |
| [`ai_service_first_use`](#ai_service_first_use-un-servicio-de-ia-usado-por-primera-vez-necesita-dns-pasivo-o-la-captura-de-nombres-de-servidor) | un dispositivo usa un servicio de IA de la [lista de servicios de IA](ai-visibility.md), juzgado según su política por servicio | DNS pasivo o la captura de nombres de servidor | no |
| [`upload_to_ai_service`](#upload_to_ai_service-una-gran-subida-a-un-servicio-de-ia-necesita---flows-y-dns-pasivo) | 20 MB o más en un día de un dispositivo a un servicio de IA (200 MB para un servicio marcado como Permitido) | `--flows`, DNS pasivo | no |
| [`ai_service_from_unusual_device`](#ai_service_from_unusual_device-un-servicio-de-ia-usado-por-un-servidor-o-un-dispositivo-industrial-necesita-dns-pasivo-o-la-captura-de-nombres-de-servidor) | un servidor, NAS, hipervisor, sistema de almacenamiento, cámara, impresora, dispositivo industrial o un dispositivo de nivel Purdue 3 o inferior usa un servicio de IA | DNS pasivo o la captura de nombres de servidor | para los dispositivos industriales |
| [`quiet_target_touched`](#quiet_target_touched-una-solicitud-de-un-objetivo-silencioso-experimental) | una solicitud de una dirección, o una conexión a un puerto, que usted nombró porque nada debería usarlos | objetivos silenciosos activados; para los puertos, la contabilidad este-oeste | no |
| [`bittorrent_use`](#bittorrent_use-se-usa-bittorrent-en-la-red-necesita---flows) | un dispositivo intercambia tráfico BitTorrent con internet, reconocido por el contenido; desactivada hasta que usted la active | `--flows` | no |

**Lo que el registro de flujo no puede decir.** Tiene los dos extremos, el puerto de servicio, los bytes en cada sentido y el
protocolo, no qué lado abrió la conexión. Por eso las alertas dicen «entre el dispositivo y» y dan los bytes en cada sentido;
nunca dicen «abierta por». **Las puntuaciones y las retenciones son bajas a propósito** (nada por encima de medio, nada
crítico): cada regla es una pregunta que hacer, no una prueba de un ataque.

## Reglas de red

### `new_device`: se ha incorporado un dispositivo
Se dispara cuando un activo aparece por primera vez **después** del periodo de aprendizaje (unos 60 segundos más tarde, una vez
que la identificación por huella digital ha tenido tiempo de trabajar). Puntuación 50, +15 si el tipo no está identificado, +10
si el fabricante es desconocido, −15 para una MAC privada (aleatoria), **+20 cuando se incorpora a una celda industrial**: una
subred (IPv4 /24 o IPv6 /64, excluidas las direcciones de enlace local) en la que, dejando fuera al recién llegado, al menos
dos dispositivos son industriales y son como mínimo la mitad de los dispositivos de la subred, o en la que usted colocó un
dispositivo de nivel Purdue 2 o inferior. Un portátil conectado a una celda de control es el primer paso de la mayoría de los
incidentes en planta; una red plana de oficina o de casa con un PLC o un inversor solar no es una celda y no recibe puntos
extra. Las subredes se leen del registro como máximo una vez por minuto. Los dispositivos que usted registró a mano nunca la
disparan.
*Falso positivo típico:* el teléfono de una visita. Ajuste: baje el peso o use una VLAN de invitados.

### `new_destination`: primer contacto con una dirección *(necesita `--flows`)*
Un dispositivo observado durante el tiempo suficiente contacta una IP que nunca había usado. Puntuación 35, +15 si ningún otro
dispositivo usa esa dirección, −10 si está en el mismo /24 que una que el dispositivo ya usa (vecinos de CDN), +15 para un
puerto inusual, +10/+20 para ≥1 MB/≥50 MB enviados en la primera ventana, −10/−20 para dispositivos que ya hablan con
≥100/≥500 hosts (los portátiles y teléfonos lo hacen de forma natural), **+20 para una estación de ingeniería** (4.3): un
dispositivo que envió un comando de control industrial (parada/arranque, descarga de programa) en los últimos 30 días, porque
los contactos de una estación de ingeniería con el exterior importan más. El mismo +20 se aplica a `new_destination_v6` y a
`new_port`. La lista de esas estaciones se reconstruye a partir de las conversaciones industriales almacenadas después de un
reinicio. Una alerta por dispositivo y ventana.
*Ideal para:* NAS, cámaras, impresoras, servidores. *Ruidosa para:* portátiles y teléfonos; póngale un peso menor.

*Supresión por rotación:* tres destinos nuevos en el mismo puerto en menos de una hora hacen que ese puerto pase a ser
«rotatorio» para ese dispositivo (un borde de CDN que entrega una dirección nueva en cada sesión, no varios servicios
realmente distintos), y los contactos posteriores en él se silencian. Sin embargo, la supresión solo absorbe los contactos de
poca señal: un destino nuevo en un puerto rotatorio sigue alertando cuando nadie más en la red lo ha contactado *y* se envió
al menos 1 MB, o el puerto es uno de los de administración remota, compartición de archivos o bases de datos que `new_port`
también marca (22, 23, 25, 445, 3389, …); esos nunca se promueven automáticamente a rotatorios, ya que una ráfaga de destinos
nuevos en ellos es la propia señal (propagación de gusanos SSH/SMB/RDP, difusión de spam), no ruido.
Un puerto promovido no caduca. DENIS conserva como máximo 128 de ellos
por dispositivo y familia de direcciones; pasado ese número, se olvidan los que el dispositivo usa menos y vuelven a alertar.

### `new_port`: un puerto de servicio nunca usado antes *(necesita `--flows`)*
Se muestra como **Nuevo puerto de servicio en uso**. Un dispositivo con un conjunto de puertos establecido usa un **puerto de
servicio TCP o UDP nuevo** (por debajo de 32768, que no sea 53/80/123/443) hacia un destino conocido («First time this device
uses UDP port 137 towards …»). Es comunicación observada, no una prueba de que haya un servicio abierto. Puntuación 40, +15 para
puertos de administración remota, compartición de archivos o bases de datos (22, 23, 445, 3389, 3306, …; por UDP solo cuando
los primeros paquetes son el protocolo propio del puerto, como SNMP en el 161, desde la 4.10.0: el flujo multimedia de una
cámara puede usar cualquier número), +10 para ≥1 MB; un puerto UDP que obtuvo respuesta lo dice en los motivos. DENIS recuerda
hasta 1.024 puertos por dispositivo; pasado ese número (un dispositivo que escanea puertos, por ejemplo) se olvidan los menos
usados, así que volver a usar uno cuenta como nuevo y puede alertar otra vez; los puertos de uso habitual siguen siendo
conocidos.
Los protocolos sin puertos (ICMP, ICMPv6, GRE, ESP, …) nunca se juzgan aquí: un primer ping a una dirección nueva corresponde a
`new_destination`.

*Propietarios, no direcciones (lo que DENIS mantiene en silencio):* la unidad de novedad para `new_destination` y `new_port` es
el **propietario** de la dirección remota: su operador de red (ASN) cuando está instalada la base de datos ASN; en su defecto,
el nombre de dominio a partir del cual el dispositivo la resolvió; en su defecto, el /24. Los grandes operadores de nube y
alojamiento se estrechan al /16, porque «este dispositivo ya habla con una nube» no debe excusar todas las direcciones que hay
en ella. Una dirección nueva de un propietario que el dispositivo ha usado durante al menos seis horas (o durante su periodo de
aprendizaje) en los últimos 30 días **no es noticia**; tampoco lo es un puerto UDP alto aleatorio (1024 en adelante, que no sea
un puerto de servicio conocido: el tráfico entre pares y de relé elige uno nuevo en cada sesión) hacia un destino que el
dispositivo ya conoce. DENIS no los descarta: se almacenan como eventos `info` con un código de motivo (`known_owner`,
`p2p_udp`, `learning_digest`, `off_scope_private`), se cuentan y se muestran en «Mostrar silenciosas». Un propietario que el
dispositivo nunca ha usado sigue generando una alerta por dispositivo y día; las demás direcciones suyas de ese día son
silenciosas. El presupuesto de rotación de `new_port` (3) es ahora por propietario, no por dirección. Nada de estos tipos que
nunca se silencian se silencia jamás: coincidencias con listas de amenazas, DHCP/RA no autorizados, cambios de opciones DHCP y
agotamiento, cambios de resolutor, difusión saliente, barridos ARP, comandos de control y escritura industriales, infracciones
de segmentación, llegadas a puertos vigilados, cambios de huella, conflictos ARP/NDP con la puerta de enlace, una avalancha de
direcciones de hardware nuevas (`mac_flood`), un dispositivo que responde consultas de nombres ajenos (`llmnr_nbns_responder`)
y un dispositivo nuevo (salvo un regreso reconocido con MAC privada). Un flujo que use un puerto de administración remota o de
base de datos, que coincida con la lista de amenazas o que envíe ≥10 MB en su primera ventana a un propietario que el
dispositivo nunca había usado sigue generando alerta, sea quien sea el propietario. Un solo interruptor lo apaga todo:
«Alertas rutinarias silenciosas» (ajuste `noise`, `enabled`, activado de forma predeterminada).

*Perfiles de silencio:* cada dispositivo tiene un perfil que dice cuánto ruido rutinario produce su función, sugerido a partir
de su tipo y modificable por dispositivo: **dispositivo IoT en la nube** (cámaras, televisores, altavoces, aparatos: un
contacto nuevo de puntuación baja, MQTT/CoAP y volúmenes inferiores a 25 MB se registran en silencio), **dispositivo
personal** (teléfonos, tabletas, ponibles y un portátil u ordenador con MAC privada: se registran en silencio los contactos que
puntúan menos de 50, las horas inusuales, estar ausente y los volúmenes inferiores a 50 MB), **infraestructura** (routers, NAS,
servidores, impresoras: no se silencia nada de más, un NAS que llega a un proveedor nuevo es noticia), **industrial** (nunca
silencia una regla industrial) y **estándar**. Un perfil solo mueve eventos al flujo silencioso, registrado y contado: los tipos
que nunca se silencian y las vías de escape no dependen de él. Un recién llegado con MAC privada cuyo nombre de host coincide
con un dispositivo con MAC privada visto en los últimos 30 días puntúa 25 como «probablemente <name> con una nueva dirección
privada», y se silencia para un dispositivo personal; un recién llegado con MAC de fabricante nunca se trata así.

*Desde la 4.10.1* esto solo vale cuando el dispositivo anterior ya se había ido antes de que llegara el nuevo. Mientras siga en la red, el nuevo
es un dispositivo nuevo corriente: un nombre de host es fácil de copiar.

### `volume_anomaly`: volumen de salida inusual *(necesita `--flows`)*
Los bytes enviados al exterior en una ventana de 5 minutos superan la media propia del dispositivo en ≥3 desviaciones estándar
(la desviación tiene un suelo para que los dispositivos muy regulares no alerten por cambios triviales; se ignoran los tramos
de menos de 5 MB).
Puntuación 40 + 10 por cada desviación adicional. Un incidente no se aprende como la nueva normalidad. Una alerta por
dispositivo y hora.
Una alerta que no se pudo almacenar se genera de nuevo en el siguiente ciclo (hasta tres veces).

*Memoria y suelos:* la media solo recuerda alrededor de un día, así que tras un día tranquilo una subida corriente parecía
enorme. Por eso DENIS conserva también el **pico diario propio del dispositivo durante 14 días**: una vez que conoce tres días,
una transferencia de hasta 1,5 veces ese pico se registra en silencio (`within_peak`, «within this device's own 14-day peak
(119 MB)») en lugar de generarse. Un dispositivo que casi no mueve nada (menos de 24 tramos de 100 kB en el último día, y una
media inferior a 1 MB) no tiene línea base con la que comparar: solo cuenta el tamaño, 40 en el suelo y +10 por cada vez que se
duplica. El suelo es de 5 MB, 25 MB para un dispositivo IoT en la nube hacia un proveedor que usa (5 MB hacia uno que nunca ha
usado) y 50 MB para un dispositivo personal; las transferencias menores que habrían alertado se registran en silencio
(`profile_floor`). Nunca en silencio: que la mayoría de los bytes vaya a un proveedor que el dispositivo nunca había usado
(+15), y 200 MB o más en un tramo desde un dispositivo que no sea un servidor o un NAS.

*Una transferencia avisada todavía no es habitual (4.10.1):* el pico de un día cuenta a partir del mediodía del día siguiente. Hasta entonces
la misma cantidad se vuelve a avisar, como máximo una vez por hora.

### `unusual_hours`: activo cuando nunca lo está *(necesita `--flows`)*
Tras una semana de historial, actividad (≥ 50 kB) en una hora del día en la que el dispositivo estuvo activo en **menos de 3**
de sus últimos días activos. Hora local. Puntuación 40 (dos días), 50 (uno) o 60 (ninguno). Enfriamiento de seis horas. Una
alerta que no se pudo almacenar se genera de nuevo en el siguiente ciclo (hasta tres veces).

*Días, no cantidades (4.10.0):* hasta entonces la hora tenía que reunir el 2 % de la actividad del dispositivo, así que un
descodificador de TV o un vigilabebés con un uso ligero pero regular en una hora alertaba una y otra vez. Ahora DENIS cuenta
los días en los que el dispositivo estuvo activo en esa hora, entre sus últimos días activos (como máximo 31; un día sin
actividad no cuenta, así que unas vacaciones no borran nada). A partir del tercer día la hora es habitual, y vuelve a ser
inusual cuando esos días quedan a más de 31 días activos. El ajuste sube esos tres días para un dispositivo con un historial
largo: al 20 % la hora es habitual a partir de 7 de 31 días. *Límite:* algo que se ejecute en la misma hora rara durante tres
días no se comunica en el cuarto.

*Después de actualizar a la 4.10.0:* el historial almacenado tiene cantidades, no días. Una hora que antes era habitual sigue
siéndolo; cualquier otra hora cuenta el menor número de días del que puede proceder su actividad. Así, la actualización no
genera ninguna alerta que la regla anterior no habría generado, y lo heredado se sustituye por días reales en 31 días activos.

### `arp_conflict` / `arp_mismatch`: secuestro de direcciones
Dos dispositivos reclaman una misma dirección IP con menos de 5 minutos de diferencia, o un mensaje ARP tiene una dirección de
emisor incoherente. Puntuación 70 (mismatch 45), +25 si la dirección disputada es la **puerta de enlace predeterminada**, +15 si
el reclamante toma ≥3 direcciones en 10 minutos. No está sujeta al aprendizaje. Como máximo 5 alertas por reclamante cada 10
minutos.
*Investigar:* la MAC del reclamante, en qué puerto del switch está, si un servidor DHCP entrega duplicados.

*La dirección propia del host de captura (4.8.0):* cuando las dos direcciones de hardware responden por una IP y una de ellas es
la del propio host de captura, la evidencia añade la pregunta «¿dos direcciones de hardware de una sola máquina?» (una segunda
interfaz de red de ese host que responde por la misma dirección). Es solo un indicio: la alerta no se suprime y la puntuación
es la misma.
*La propia dirección de DENIS (4.10.1):* una reclamación de la dirección que usa DENIS se lee como cualquier otra, y también una reclamación o un anuncio de router
IPv6 que lleva la dirección de hardware propia de esta máquina como origen Ethernet pero nombra otra. La dirección de DENIS sigue siendo de
esta máquina por mucho tiempo que pase sin oírla, así que otro dispositivo que la reclame es siempre un conflicto. Otra interfaz de red de la
misma máquina que responda por ella no genera nada. DENIS lee la dirección de la máquina al arrancar: después de que cambie su dirección DHCP,
un dispositivo que reciba la antigua no es un conflicto.

*Interfaces hermanas:* un router o punto de acceso suele responder por la misma IP desde varias radios o interfaces cuyas
direcciones de hardware solo difieren en el último byte (visto en equipos mesh de ASUS). Un par así puntúa 50 menos, de modo
que solo se registra. Un conflicto sobre la dirección de la puerta de enlace no recibe ese descuento, ni en IPv4 (desde la 4.10.1) ni en
IPv6, y tampoco uno sobre la dirección de un servidor, un NAS, un dispositivo industrial o un dispositivo que usted calificó
de importancia alta o crítica (desde la 4.10.1). (Por tanto, un falsificador que elija una dirección hermana de cualquier otro
dispositivo solo queda registrado.)

*Mismo dispositivo y pares conocidos:* cuando los dos reclamantes comparten un nombre de host o el nombre de su registro, las
dos direcciones pertenecen a un solo dispositivo (una segunda interfaz de red, o una nueva dirección privada): −40, y el evento
se mantiene en silencio (`same_device`). Un nombre que usted puso en el registro cuenta siempre. Un nombre de host,
que anuncia el propio dispositivo, cuenta solo cuando el reclamante se conoce desde hace más que el tiempo de aprendizaje, y nunca para
la dirección de un servidor, un NAS, un dispositivo industrial o uno que usted calificó de importancia alta o crítica (desde la 4.10.1):
por eso un servidor con dos interfaces en una red genera alertas hasta que el par es conocido; ponga a ambos el mismo nombre en el
registro para silenciarlo enseguida. Un par (reclamante, titular, dirección) que usted confirmó como comportamiento esperado
o falso positivo, o que se repitió al menos tres veces a lo largo de un día mientras ambos dispositivos seguían en servicio
(típico de un host con dos interfaces en una red), queda en silencio a partir de entonces (`known_pair`); la primera vez siempre
se genera. Un administrador ve estos pares en los detalles de la regla, en *Pares de dispositivos silenciados*, y puede **olvidar** uno
(4.10.1): el siguiente conflicto se juzga de nuevo, se haya confirmado lo que se haya confirmado antes. Un par
pertenece al sitio en el que se vio (4.11.0); uno guardado por una versión anterior cuenta solo para la red propia de
este servidor, así que en un sitio remoto se genera una vez más. Un dispositivo que usa una MAC privada (administrada
localmente) y toma una dirección una vez es un relevo, no un
conflicto; solo pasa a serlo si el titular anterior reclama la dirección de inmediato. La puerta de enlace, y un reclamante que
toma tres o más direcciones, nunca se silencian.

*Tráfico enrutado y relevos falsificados (4.0.3):* un router, cortafuegos o switch de capa 3 transporta paquetes de otros
hosts, así que su dirección Ethernet se ve junto a muchas direcciones IP que no son suyas. A un dispositivo que sea la puerta de
enlace, que haya enviado un Router Advertisement, que esté tipificado como router o cortafuegos, o que se haya visto en tres o
más redes /24, no se le achacan las direcciones de los hosts que hay detrás (sus propias direcciones conocidas sí cuentan), así
que dos routers que transportan un mismo host remoto ya no generan un conflicto. Solo se excusan de esta forma los avistamientos
inferidos: una reclamación ARP, DHCP, mDNS o LLDP, que es la que tiene que fabricar un envenenador, se juzga como antes. La
puerta de enlace establecida conserva además su dirección durante una hora después de haberse visto por última vez, de modo que
un suplantador ARP que espere a que pase la ventana de cinco minutos ya no puede quedarse con la dirección y convertir al router
real en el reclamante acusado. Una concesión DHCP para una dirección en la que se vio a su titular en el último minuto genera
`arp_conflict` y deja la dirección al titular, así que un acuse DHCP falsificado no puede mover en silencio la dirección de un
dispositivo activo. Las direcciones de gestión de switch anunciadas por LLDP no se reclaman por la dirección de origen propia de
cada puerto.

*IPv6 (opcional, `--ipv6`):* dos dispositivos que reclaman una misma dirección IPv6 generan exactamente la misma alerta
`arp_conflict` (mismo peso, enfriamiento, excepciones y tratamiento de la puerta de enlace; los detalles de la alerta dicen
`family: ipv6`). IPv6 es más silencioso por diseño, porque la detección de direcciones duplicadas propia de SLAAC ya impide la
mayoría de los choques, así que solo se comunica una disputa clara: un Neighbor Advertisement exclusivo (indicador Override
activado; los anuncios anycast y de proxy nunca son una reclamación) para una dirección que otro dispositivo estaba usando en
ese momento, y solo cuando los dos dispositivos se la intercambian una y otra vez en 5 minutos. Un solo relevo no es un
conflicto, así que un dispositivo con dirección de privacidad que cambió su dirección de hardware y no vuelve permanece en
silencio. Un aspirante a la dirección del **router IPv6** (un dispositivo que envía Router Advertisements con un tiempo de vida
distinto de cero; se retiene una hora, como la puerta de enlace IPv4) se comunica de inmediato, con el extra de +25 de puerta de
enlace, y nunca se queda con la dirección. Un router que responde por un host (proxy ND) y el mismo `fe80::1` reutilizado en
varias VLAN de un troncal en espejo no son conflictos. Una dirección construida a partir de una dirección de hardware (EUI-64)
puntúa 20 menos para el dispositivo del que se construyó y 10 más contra cualquier otro reclamante.

*Evidencia (4.4.2):* la alerta nombra lo que vio. El cuadro de diálogo de la alerta muestra una línea en «Evidencia» (antes de
la 4.6.0 en «Por qué esta puntuación»), por ejemplo
«Seen as: an ARP reply on enx020000000001, VLAN 150», y `raw_details.evidence` de la alerta guarda los mismos datos:

```json
"evidence": {
  "via": "arp_reply",
  "interface": "enx020000000001",
  "vlan": 150,
  "ethernet_source": "aa:bb:cc:00:00:01",
  "agent": "site-b",
  "holder": { "via": "arp_request", "interface": "eth0", "vlan": 150, "ethernet_source": "aa:bb:cc:00:00:02" }
}
```

`via` es el tipo de observación que hizo la reclamación: `arp_reply`, `arp_request` (los campos del emisor de una petición
reclaman igual que los de una respuesta), `arp_announce` (ARP gratuito), `dhcp_ack` (el acuse de un servidor), `dhcp_renew` (un
cliente que lleva la dirección que ya tiene), `mdns`, `ssdp`, `neighbor_advert`, `neighbor_echo`, y las reclamaciones inferidas
`tcp_source`, `icmp_source` y `flow` (el origen IP de un paquete o flujo; evidencia débil). `interface` es la interfaz de captura
(la principal o una interfaz espejo) en la que se vio la trama; `vlan` solo está presente cuando la captura vio una etiqueta;
`ethernet_source` es el origen Ethernet de la trama (en un acuse DHCP es el del servidor, no el del cliente); `agent` es el
agente que la notificó (lo pone el maestro). `holder` son los mismos datos de la última reclamación del titular de esa dirección
tal como la recuerda el recolector (solo `arp_conflict` en IPv4; un titular cuya reclamación no se recordó, por ejemplo después
de un reinicio, simplemente no tiene `holder`; para `ndp_conflict` en IPv6 solo se registra el lado del reclamante). Cada clave
es opcional y una alerta almacenada antes de la 4.4.2 no tiene objeto `evidence`; nunca contiene carga útil, y el nombre de la
interfaz y el id del agente se cortan a 64 caracteres. `arp_mismatch` y `ndp_mismatch` llevan el mismo objeto. Las puntuaciones
y los demás textos no cambian.

*Un nombre no siempre es una prueba (4.10.1):* un dispositivo anuncia él mismo su nombre de host. Por eso un nombre de host compartido solo cuenta
cuando el reclamante se conoce desde hace más tiempo que el periodo de aprendizaje, y nunca para la dirección de un servidor o NAS, de un
dispositivo industrial o de un dispositivo que usted valoró como alto o crítico. El mismo nombre de registro en ambos, que puso una persona,
cuenta siempre. La puntuación más baja de las interfaces hermanas tampoco se aplica a esas direcciones.

### `lan_scan`: escaneo de la red interna *(necesita análisis de tráfico en un puerto espejo)*
Un dispositivo **ya conocido** toca de pronto muchos hosts locales distintos, o muchos puertos distintos de un mismo host local,
en una ventana móvil corta: la firma de un dispositivo comprometido que escanea la LAN, que `new_device_burst` (muchos
dispositivos *nuevos* a la vez) no cubre. Se basa en la amplitud, no en el estado de las conexiones, como el resto del motor de
reglas: de forma predeterminada, 8 direcciones locales distintas, u 8 puertos distintos en una dirección local, en 2 minutos.
Puntuación 55, +3 por cada dirección o puerto por encima del umbral. Una alerta por dispositivo y hora (ajustable); después la
ventana empieza de nuevo. Como juzga el tráfico entre dispositivos, solo ve lo que cruza un puerto espejo/SPAN; en un puerto
corriente solo ve el tráfico hacia y desde el propio recolector. Con los flujos IPv6 activados (`--ipv6`), las direcciones IPv6
locales únicas (`fc00::/7`) cuentan también como hosts locales, juzgadas con los mismos umbrales en la misma ventana: un barrido
repartido entre las dos familias de direcciones sigue siendo un solo barrido. Una vez que el número de direcciones parece un
barrido, las direcciones se agrupan primero en dispositivos (las direcciones IPv4, de enlace local, locales únicas y globales de
un dispositivo son un solo host), así que un dispositivo de doble pila que habla con sus vecinos no se cuenta varias veces; los
detalles de la alerta enumeran las `addresses`.
Solo las direcciones realmente locales cuentan para esos umbrales: las redes que el sitio supervisa (el /24 propio del
dispositivo cuando no se conoce ninguna) y todas las direcciones que el registro conoce como dispositivo del sitio. Las demás
direcciones privadas, incluidas las de NAT de operador (`100.64.0.0/10`, por ejemplo el `100.100.100.100` de una VPN mesh) y las
direcciones LAN que expone un par de una red entre pares, se juzgan en una ventana aparte con umbrales **duplicados**, así que
un barrido real de una red enrutada sigue disparándose y la red de un desconocido no (la alerta lo dice). En un host, el conjunto
de compartición de archivos de Windows (puertos 135, 137, 138, 139, 445) cuenta como un solo puerto, y los puertos UDP desde el
1024 solo cuentan cuando hay al menos 20. Los puertos TCP del rango dinámico (49152-65535) cuentan como **un** puerto cuando son
la mayoría de los puertos contados en ese host (4.6.0): los registros de tráfico de DENIS guardan el menor de los dos puertos de
una conexión y no qué lado la abrió, así que una ráfaga de conexiones cortas a un dispositivo que sirve en un puerto dinámico
muestra los puertos de origen propios del cliente, casi consecutivos. Un escaneo de puertos de servicio sigue contando todos los
puertos, también con puertos dinámicos mezclados; un escaneo que solo toque el rango dinámico no se comunica como escaneo de
puertos (mejor estimación: es raro, un escáner prueba primero los puertos de servicio). El barrido de hosts (muchas direcciones)
no cambia. Los dos umbrales no se pueden fijar por debajo de 5; un valor guardado inferior se sube a 5 una vez, con una entrada
de auditoría y una nota de Estado.
Una conexión cuyos primeros paquetes muestran que la abrió el otro lado no cuenta (4.10.1): un servidor al que llegan muchos clientes no es
un escáner. Cuando el registro no dice quién la abrió, cuenta como antes. También cuenta una conexión de la que solo se vio la respuesta del
dispositivo (SYN+ACK): por eso una captura que ve una sola dirección (un puerto espejo de lo que el switch envía al dispositivo o desde él)
puede contar las respuestas de un servidor muy usado a sus clientes. Duplique las dos direcciones.
*Falso positivo típico:* un escáner de vulnerabilidades o un servidor de supervisión que barre legítimamente la LAN: añádalo como
excepción.

### `lan_sweep`: barrido ARP interno
Un emisor solicita por ARP al menos 20 direcciones locales distintas en dos minutos: la firma de `nmap -sn`, `arp-scan`,
Metasploit o un gusano que dibuja la subred antes de propagarse. A diferencia de `lan_scan`, no necesita un puerto espejo: las
peticiones ARP son de difusión, así que se ven desde cualquier puerto del switch. Puntuación 70, +1 por cada dirección por encima
del umbral (con un tope de +20). La puerta de enlace queda exenta sin más (vuelve a hacer ARP de toda su tabla de clientes de
forma rutinaria); una herramienta de descubrimiento (Fing, la función de «mapa de red» propia de un router, Home Assistant, un
controlador UniFi) vista barriendo durante el periodo de aprendizaje se recuerda y no vuelve a juzgarse. También se ve un barrido
que acaba en pocos segundos: la captura pasa cada dirección distinta que pide un emisor (hasta 128 por emisor cada 5 segundos
desde la 4.10.0; un sensor remoto más antiguo pasa 32, así que allí un barrido que termine en 5 segundos cuenta como 32
direcciones como máximo).
La alerta se genera en la primera dirección por encima del límite, así que el número que contiene es el límite, no el tamaño del
barrido.

*Puntos de acceso (4.10.0):* un punto de acceso pregunta por sus clientes como lo hace un router. Un dispositivo cuyo **tipo lo
fijó una persona** como *access point* o *mesh node* en el registro solo se comunica a partir de **100** direcciones distintas en
dos minutos. Solo cuenta el tipo que usted fija: el tipo que DENIS adivina se apoya en lo que el dispositivo dice de sí mismo (un
nombre, mDNS, LLDP), que cualquiera puede imitar, así que un punto de acceso adivinado se juzga como cualquier otro dispositivo.
Un barrido de un /24 completo se sigue comunicando para un punto de acceso. *Límite:* quien se apodere de la dirección de
hardware de un punto de acceso nombrado obtiene su límite más alto.

*Barridos habituales (4.10.0):* un dispositivo cuyo barrido se comunicó en **cuatro días** (separados al menos 20 horas, sin
ningún hueco de más de 14 días) solo se comunica entonces a partir de una vez y media su tamaño habitual. El tamaño habitual es
el menor de los cuatro últimos comunicados, medido hasta el final del barrido. El límite nunca supera las **64** direcciones, así
que un barrido de un /24 completo, o de 64 direcciones o más, se comunica siempre, por muchas veces que haya ocurrido antes. Un
escáner no puede entrenar la regla en silencio: solo cuentan las alertas que de verdad se generaron (no una que una excepción
descartó, que se quedó por debajo de la puntuación mínima o que no se pudo almacenar), varias en un día cuentan como una, y un
barrido que permaneció en silencio nunca sube el límite. Tras 14 días sin barridos, el dispositivo vuelve a empezar. Lo que se
recuerda (como máximo 1.000 dispositivos; el que barrió hace más tiempo sale primero) se almacena y sobrevive a un reinicio;
*Olvidar todos los datos de referencia aprendidos* lo borra. Un barrido que no se comunicó figura en *Por qué no generó nada*
como *habitual en este dispositivo* o *tipo de dispositivo excluido*. *Límite:* un escáner que se mantenga pequeño y acepte que
se le comunique en cuatro días queda después en silencio, por debajo de su límite. Los números 100, 4 y 64 son una mejor
estimación, no medidos en muchas redes.

*Después de un reinicio (4.8.0):* un punto de acceso, un teléfono o cualquier dispositivo que se reinicia pregunta por sus
vecinos justo después de arrancar. Cuando este DENIS había oído al dispositivo, este calló al menos 90 segundos y vuelve a oírse,
sus peticiones ARP de los 5 minutos siguientes se marcan como «tras su propio regreso», y en ese tiempo solo una ráfaga de al
menos 40 direcciones distintas (el doble de las 20 habituales) genera la alerta, con la misma puntuación. Un dispositivo visto
ahora por primera vez, uno visto por última vez antes de que DENIS arrancara (nada demuestra que estuviera ausente) y un
dispositivo que lleva mucho tiempo encendido alertan desde 20 direcciones.
*Límite (mejor estimación, sin medir):* un dispositivo que calle 90 segundos y luego barra menos de 40 direcciones en 5 minutos
parece un reinicio a esta regla; un barrido de un /24 completo o mayor se sigue comunicando.

### `iot_initiates_admin`: un dispositivo IoT abre una sesión de administración *(necesita contabilidad este-oeste o un puerto espejo)*
Una cámara, impresora, televisor, aparato de hogar inteligente, teléfono, tableta o dispositivo industrial de campo (PLC, RTU,
variador, sensor, controlador de seguridad o de edificio, robot y similares; no un HMI, servidor SCADA, historiador ni estación de ingeniería) **abre** SSH (22),
Telnet (23), SMB (445, 139), RDP (3389), VNC (5900-5903), WinRM (5985, 5986) o ADB (5555) hacia otro dispositivo de su red. Esos
dispositivos casi nunca administran otros; una cámara comprometida que se propaga hacia dentro (al estilo Mirai) sí. Solo cuentan
las conexiones cuyo iniciador demostró la captura mediante el protocolo de enlace TCP (registros este-oeste con un iniciador
confirmado), nunca uno adivinado por los números de puerto; UDP nunca cuenta. El tipo es el del registro, con su corrección
aplicada: un PC tipificado como cámara se arregla corrigiendo su tipo. IPv4 e IPv6.

*Intentos (4.6.0):* un SYN al que el otro extremo no respondió con un SYN-ACK (rechazado, descartado o filtrado) es un intento,
no una sesión: la alerta dice entonces que el dispositivo **intentó abrir** el servicio, la evidencia dice que no se aceptó
ninguna conexión (`accepted: false` en la alerta, también por cada par), y un intento nunca se aprende como par habitual. La
puntuación es la misma: un dispositivo de campo que prueba puertos de administración en sus vecinos es lo que hace una infección
que se propaga, respondan o no. Una conexión heredada de una ventana de captura anterior, y un registro de un agente anterior a
la 4.6.0, cuentan como abiertas, como antes.

*Aprendizaje:* los pares hacia los que un dispositivo abre sesiones de administración se aprenden mientras el sitio está en su
periodo de aprendizaje **y** durante el primer periodo de aprendizaje después de que esta regla vea por primera vez datos
este-oeste del sitio (así que activar más tarde la contabilidad este-oeste empieza con un día de aprendizaje, no con una ráfaga
de alertas); el reloj de aprendizaje se guarda y sobrevive a un reinicio.
Después, un par nuevo se comunica y se aprende; se conservan como máximo 8 pares por dispositivo y sentido (sale el visto hace
más tiempo; una línea base guardada con más se recorta a las ocho más recientes al leerla).

*Puntuación:* 70 (alta); +10 para un dispositivo industrial de campo; +10 cuando llegó a tres o más dispositivos en una ventana;
20 menos para un teléfono o tableta que solo abrió recursos compartidos (SMB), que es lo que hacen las aplicaciones de gestión de
archivos, y 20 menos para una impresora o un escáner que solo abrió recursos compartidos (SMB), que es lo que hace el escaneo a
carpeta. *Enfriamiento:* una alerta por dispositivo y hora, que nombra todos los pares nuevos de la ventana; un par nuevo visto
durante esa hora no se aprende y se comunica cuando pasa la hora. No está en la lista de reglas que nunca se silencian. Use
`--rule-weight iot_initiates_admin=<weight>`.

### `admin_into_critical`: nuevo acceso de administración a un dispositivo crítico *(necesita contabilidad este-oeste o un puerto espejo)*
Un dispositivo que nunca lo había hecho abre una sesión de administración remota (RDP, SSH, WinRM, VNC o Telnet) hacia un
dispositivo que usted calificó como **alto** o **crítico** en el registro (la criticidad del panel del dispositivo): movimiento
lateral hacia un controlador de dominio, un servidor de archivos o un servidor SCADA. La compartición de archivos (SMB) no se
juzga: la mayoría de los clientes montan recursos compartidos, y un recurso administrativo no se distingue de uno de archivos sin
leer la carga útil. La misma evidencia de protocolo de enlace que `iot_initiates_admin`; IPv4 e IPv6.

*Intentos (4.6.0):* cuando el destino no respondió a ningún SYN del origen con un SYN-ACK (lo rechazó, descartó o filtró), la
alerta dice que el origen **intentó abrir** el servicio, no que lo abrió, la evidencia dice que la conexión no se aceptó
(`accepted: false`) y la puntuación es 20 menor: un intento contra un dispositivo alto o crítico sigue mereciendo una mirada,
pero no se llegó a nada. Un intento nunca se aprende como administrador habitual, así que una sesión posterior desde el mismo
origen se sigue juzgando; el enfriamiento de un intento solo retiene otros intentos (4.10.1). Límite conocido: un SYN en el último momento de una ventana de captura
cuyo SYN-ACK cae en la ventana siguiente se lee como intento (mejor estimación: es raro, los dos están separados por
milisegundos).

*Aprendizaje:* los orígenes de sesiones de administración se aprenden para **todos** los dispositivos, calificados o no, de modo
que calificar más tarde un servidor como crítico no comunique sus administradores habituales. Se aprende como
`iot_initiates_admin` (periodo de aprendizaje del sitio más el primer periodo de aprendizaje de datos este-oeste); después, un
origen nuevo hacia un dispositivo alto o crítico se comunica y se aprende, y hacia cualquier otro dispositivo solo se aprende. Un
origen etiquetado como **admin-workstation** (panel del dispositivo, etiquetas) se aprende sin alerta. Se conservan como máximo 8
orígenes por dispositivo (vea la nota de aprendizaje de `iot_initiates_admin`). Para un dispositivo que tuvo
más, la alerta dice que el origen no está entre los habituales más recientes, no que nunca se conectara antes, y la
puntuación es 20 puntos menor (4.10.1); etiquete a los administradores conocidos como **admin-workstation**.

*Puntuación:* 60 (media); +10 cuando el destino está calificado como crítico; +10 cuando el origen no es un ordenador, portátil,
servidor, máquina virtual, cliente ligero, hipervisor o estación de ingeniería; 20 menos para un intento que el destino no
aceptó. *Enfriamiento:* una vez por origen y destino cada 24 horas. No está en la lista de reglas que nunca se silencian. La
alerta se archiva bajo el dispositivo crítico; los incidentes nombran al origen como actor. Use
`--rule-weight admin_into_critical=<weight>`.

### `outbound_fanout`: difusión de gusano o spam *(necesita `--flows`)*
Un dispositivo ya conocido contacta al menos 10 direcciones **públicas** distintas en un puerto de administración remota,
compartición de archivos, base de datos o firma de gusano/spam (los mismos puertos que marca `new_port`, más 2323/5555/7547: el
puerto Telnet alternativo de Mirai, ADB, TR-069) en cinco minutos: la firma de propagación de las redes de bots de la familia
Mirai y de los bots de spam. A diferencia de `lan_scan` (que ignora las direcciones públicas por diseño) y de `new_destination`
(cuya supresión de ráfagas por rotación oculta activamente una difusión a partir de las primeras), esto se juzga de nuevo cada
vez: el puerto nunca se aprende como normal ni se promueve a «rotatorio». Puntuación 75, +1 por cada dirección por encima del
umbral. Los dispositivos tipificados como `server`, o cuyo tipo contiene «mail», están exentos (un servidor de correo se difunde
legítimamente en el 25). Las conexiones que abrió la dirección exterior, hacia un servicio que ofrece este dispositivo, no cuentan (4.10.1); un registro que
no dice quién la abrió sí cuenta. Las direcciones IPv6 públicas también cuentan cuando los flujos IPv6 están activados, en la misma ventana
por puerto que las IPv4.

### `new_destination_v6` / `ndp_mismatch`: las contrapartes de IPv6
*Opcional (`--ipv6`); vea [IPv6](concepts.md#ipv6-opcional).*
`new_destination_v6` es el gemelo IPv6 de `new_destination` *(necesita `--flows`, `--ipv6-subnet`)*: un dispositivo contacta una
dirección IPv6 externa que nunca había usado. Se puntúa exactamente como `new_destination` (35 para un primer contacto, +15
cuando ningún otro dispositivo de aquí ha contactado la dirección, +15 para un puerto que el dispositivo nunca ha usado, +10/+20
para 1 MB/50 MB enviados, -10/-20 para un dispositivo que ya habla con 100/500 hosts IPv6), con una adaptación: una dirección en
el mismo /64 que una que el dispositivo ya usa es el «vecino» (-10), donde IPv4 usa el mismo /24. Tiene su propio peso y la misma
supresión por rotación: NTP/STUN, y cualquier puerto en el que una ráfaga de direcciones IPv6 nuevas muestre un servicio
rotatorio, dejan de repetirse tras unas pocas alertas salvo que el contacto sea una señal fuerte (un puerto arriesgado, o 1 MB o
más enviado a una dirección que nadie más usa). Ese estado se mantiene aparte del de IPv4, así que una ráfaga IPv6 nunca silencia
las alertas IPv4 en el mismo puerto, y los destinos IPv6 se aprenden en su propia lista, así que nunca cuentan para el descuento
de IPv4 por «ya habla con muchos hosts». Con los flujos IPv6 activados, la lista de amenazas, `lan_scan`, `outbound_fanout`,
`ot_internet_exposure` y `segmentation_violation` juzgan el tráfico IPv6 exactamente como el IPv4, y cada conversación IPv6 se
registra como una relación. Las reglas de TI (`it_watch`, que aceptan redes IPv6), `new_port` (un solo conjunto aprendido de
puertos para ambas familias) y `dns_resolver_changed` (un resolutor IPv6 juzgado frente a los propios resolutores IPv6 del
dispositivo, aprendidos con su propio reloj) cubren también IPv6. Las conversaciones industriales entre dos dispositivos IPv6 se
decodifican como las IPv4 (se aplican todas las reglas de OT de más abajo), la lista de amenazas también coincide con una entrada
IPv4 alcanzada a través de una dirección NAT64 (`64:ff9b::/96`, `64:ff9b:1::/48`) y, cuando la contabilidad este-oeste está
activada, el tráfico IPv6 entre dos dispositivos locales se convierte en relaciones y lo juzga `segmentation_violation` como en
IPv4. `ndp_mismatch` es el gemelo IPv6 de `arp_mismatch`: un Neighbor Advertisement (la respuesta ARP de IPv6) lleva una
dirección de hardware que no coincide con su propio origen Ethernet. Puntuación 45, incluida en el peso propio de `arp_conflict`
(su gemelo IPv4, no `new_destination_v6`; no tiene entrada propia en `--rule-weight`, el mismo atajo que toma `arp_mismatch` con
el peso de `arp_conflict`, de modo que bajar el ruido de rotación de IPv6 nunca desactive en silencio también esta señal de
suplantación de capa 2).
Como máximo una alerta por par reclamante/dirección y ventana de enfriamiento. Un hipervisor, un portátil que acopla una máquina
virtual o un repetidor Wi-Fi que traduce las direcciones de sus invitados envía esos anuncios de muchas direcciones bajo su
propia dirección de hardware: a partir de la **tercera** dirección distinta para la que una dirección de hardware no coincide en
el plazo de una hora, se trata como un puente, la puntuación baja de 45 a 15 (la alerta explica por qué, con el número
de direcciones y de direcciones de hardware distintas que contienen) y hay una alerta por
dirección de hardware y enfriamiento en lugar de una por invitado. Las dos primeras se mantienen con toda su fuerza, y una falta
de coincidencia en la dirección del router IPv6 nunca se rebaja.

### `rogue_ra`: un router IPv6 no reconocido
*Opcional (`--ipv6`); vea [IPv6](concepts.md#ipv6-opcional).*
El gemelo IPv6 de `rogue_dhcp`, con la misma forma: un dispositivo que no enviaba Router Advertisements IPv6 durante el periodo
de aprendizaje empieza a enviarlos; un router no autorizado puede redirigir a través de sí mismo el tráfico de todos los
dispositivos capaces de IPv6. Puntuación 70, incluida en el peso propio de `rogue_dhcp`. Se comunica una vez por cada router
nuevo y se recuerda entre reinicios (`router_advertisers_v6`). Un aspirante a la dirección del router es tarea de `arp_conflict`,
vea más arriba.

### `device_silent` / `agent_offline`: ha desaparecido un dispositivo fiable
Un dispositivo que estuvo en línea en ≥90 % de las horas de la última semana (y observado ≥48 h) no se ha visto durante
`--silent-minutes` (120 de forma predeterminada). Puntuación 45, +15 para routers/NAS/servidores/cámaras, +10 si prácticamente
nunca estuvo desconectado, −10 para dispositivos con MAC privada. Una alerta por corte; un evento informativo cuando vuelve. Si un
agente remoto deja de informar, se genera **una** alerta `agent_offline` en lugar de una por dispositivo; su puntuación se pondera con
`device_silent`, así que un peso 0 ahí convierte también la alerta sobre un agente en un evento informativo (el mensaje propio de los canales de
notificación sobre un agente desconectado no depende de ello). Cualquiera de las dos
alertas se genera de nuevo en la siguiente comprobación cuando no se pudo almacenar. Mientras el barrido ARP está desactivado (*Ajustes → Captura → Sondeo activo*) no se juzgan los dispositivos que DENIS
vigila por sí mismo, porque un dispositivo callado se ve entonces igual que uno que ha desaparecido: tampoco se comunica un servidor que de verdad
se detiene. Después de volver a activar el barrido se juzgan cuando ha terminado un barrido y han pasado 15 minutos. Los dispositivos
comunicados por un agente se juzgan como antes.
*Necesita barridos activos:* con `--passive-only` no se juzgan los dispositivos que DENIS vigila por sí mismo; los agentes remotos y sus dispositivos sí.

*Tras la caída de un agente (4.10.1):* nadie observaba el sitio mientras su agente no estaba, así que el silencio de sus dispositivos cuenta
desde el regreso del agente.

### `rogue_dhcp`: un servidor DHCP nuevo
Un dispositivo que no había respondido antes a peticiones DHCP empieza a repartir direcciones (OFFER/ACK vistos en el cable).
Los servidores vistos durante el periodo de aprendizaje son los normales y se recuerdan entre reinicios. Puntuación 70; 40 si es
la puerta de enlace predeterminada (un router que acaba de activar DHCP). También se juzga una respuesta que lleva como origen la propia dirección de DENIS,
salvo que la haya enviado otra interfaz de esta máquina (4.10.1). Se comunica una vez por dispositivo. Un servidor DHCP
no autorizado puede dar a todos los clientes una puerta de enlace o un servidor DNS erróneos, así que conviene saberlo desde el
primer día.
*Investigar:* la MAC y el puerto del switch en la alerta; active DHCP snooping en los switches gestionados.

### `dhcp_options_changed`: el router o el DNS de un servidor conocido ha cambiado
Un servidor DHCP que DENIS ya conoce empieza a repartir un router (opción 3) o un servidor DNS (opción 6) distintos de los de
antes: el patrón DNSChanger/GhostDNS, invisible para `rogue_dhcp` porque la MAC del servidor no cambia nunca.
Puntuación 60, o 75 cuando el nuevo servidor DNS es una dirección pública que ningún dispositivo de la red usa ya. Se aprende de
nuevo por cada servidor y, desde la 4.10.1, por cada red para la que responde (un mismo servidor o relay ofrece a cada VLAN su propio router),
haya o no periodo de aprendizaje, y se conserva entre reinicios; una alerta por servidor cada seis horas.
Cuando la alerta no se puede almacenar, se conservan como línea base el router y el servidor DNS anteriores, de modo que la
siguiente respuesta la genera de nuevo.
*Falso positivo típico:* en realidad ninguno: un administrador que cambia de proveedor DNS o sustituye un router es exactamente lo
que esto pretende mostrar, y es una sola alerta que se puede confirmar.

### `dns_resolver_changed`: un dispositivo ha empezado a usar un resolutor que nunca había usado *(necesita DNS pasivo — vea [DNS pasivo](passive-dns.md))*
Un dispositivo recibe una respuesta DNS de una dirección de resolutor de la que no había recibido ninguna antes, después de que su
propio conjunto de resolutores haya tenido tiempo de asentarse (se aprende en silencio durante el periodo de aprendizaje habitual
desde que el DNS pasivo ve por primera vez el dispositivo, así que activar la función no juzga al instante el resolutor que ya
usaba cada dispositivo). Solo juzga el *cambio*, nunca qué resolutor usa un dispositivo por su cuenta: un Chromecast que siempre
pregunta a `8.8.8.8` aprende `8.8.8.8` una vez y no vuelve a alertar por ello. Puntuación base 40, +25 si el nuevo resolutor es
una dirección pública que ningún otro dispositivo de esta red usa, +15 si es un dispositivo local que no es ni la puerta de enlace
ni un servidor DNS que reparta su DHCP, −10 para un resolutor público conocido (Google, Cloudflare, Quad9, OpenDNS, …), −30 si es
el servidor DNS que su propio servidor DHCP reparte actualmente (lo más probable es una renovación de concesión), −20 si al menos
otros 3 dispositivos de aquí ya lo usan (un resolutor establecido). Una alerta por dispositivo cada seis horas; otro resolutor nuevo usado dentro de ellas se comunica
cuando vuelve a usarse después (desde la 4.10.1), cada resolutor una vez. Si tres o más
dispositivos cambian al *mismo* resolutor nuevo en una hora, se registran, pero solo los tres primeros generan alerta, con una
nota de que parece un cambio deliberado en toda la red. Si se dispara aquí, se suprime durante diez minutos el `new_destination`
correspondiente en el puerto 53, así que un cambio de resolutor es una alerta, no dos. *Rotación de prefijo IPv6:* un nuevo
resolutor IPv6 global con el mismo identificador de interfaz (los últimos 64 bits, distintos de cero) que uno que el dispositivo ya
tiene, bajo otro prefijo, es el mismo resolutor después de que un proveedor de internet cambiara el prefijo: su historial pasa a la
nueva dirección, no se genera ninguna alerta, y se guarda una nota informativa (puntuación 0, `prefix_rotation`) por sitio,
identificador y día.
*Falso positivo típico:* cambió de proveedor DNS, activó un cliente VPN o sustituyó el router; la alerta lo dice claramente, y no
hace falta hacer nada cuando eso es lo que ha ocurrido.
*Investigar:* la configuración de red y el software instalado del dispositivo; si cambiaron muchos dispositivos a la vez, revise
primero el router y el servidor DHCP. Los nombres consultados nunca se incluyen en esta alerta, solo la dirección del resolutor,
ya que exportarían datos de navegación sin ningún valor para la detección.

### `port_move`: un dispositivo se ha cambiado a otro puerto de switch *(necesita switches leídos por SNMP — vea [Switches](switches.md))*
Un dispositivo registrado que había estado conectado a un puerto durante **al menos 7 días** (y visto allí en al menos 3
consultas) aparece en otro puerto, del mismo switch o de otro switch del mismo sitio, confirmado por dos consultas consecutivas. Puntuación base 30, +25 para un dispositivo que
normalmente no se mueve (equipo industrial, un servidor, impresora, cámara, punto de acceso, cortafuegos, punto de venta, …),
+15 si usted calificó su criticidad como alta o crítica, +15 si el nuevo puerto o VLAN es uno que vigila, +10 si se cambió a otro
switch, −40 para un dispositivo móvil (portátil, teléfono, tableta o una dirección aleatoria), −10 si el nombre del nuevo puerto es
una conjetura porque el switch no dio ningún mapa de puertos del puente. Así, un PLC que se mueve tras meses es **alto**, un PC de
oficina **bajo** y un portátil que se acopla en otra mesa **info**. Cinco o más dispositivos que se mueven juntos entre los mismos
dos puertos en una consulta son una sola alerta (se recableó un switch de mesa o un enlace ascendente, no cinco dispositivos). Una
alerta por dispositivo cada 24 horas. Un movimiento por sí solo nunca abre un incidente.
*Falso positivo típico:* alguien cambió de mesa o repatcheó un cable. *Investigar:* pregunte a quien trabaje allí; en un
dispositivo fijo o crítico, compruebe si la máquina que ahora está en el puerto es de verdad la misma (una dirección de confianza
en un puerto nuevo con otra máquina detrás es el patrón clásico de clonación de MAC; `fingerprint_changed`, más abajo, busca
exactamente eso). DENIS solo lo comunica; no se cambia nada en el switch. No se juzga hasta que se haya seguido un switch durante
el periodo de aprendizaje, y una MAC no registrada nunca se juzga.

### `new_on_port`: un dispositivo nuevo en un puerto o VLAN que vigila *(necesita switches leídos por SNMP)*
Solo se dispara en los puertos y VLAN que usted eligió vigilar (la casilla *Vigilar* de la tarjeta de un puerto en *Red* →
*Equipos*; si no se vigila nada, esta regla nunca se dispara). Aparece allí una MAC que no ha estado en ese puerto en los últimos
30 días: base 55, +20 si la dirección no está en el registro (se crea una entrada mínima para ella, el único caso en que una regla de
switch lo hace, para que la alerta tenga un dispositivo del que tratar), +10 si se desconoce el tipo de dispositivo, −20 si se vio
allí hace más de 30 días, +5 si se cambió a él desde otro puerto en la última hora. Su gravedad es la gravedad de *vigilancia*:
vigilar un puerto es una petición explícita, así que nunca se rebaja por debajo de su mínimo. Está exenta del periodo de
aprendizaje de los switches, así que un puerto vigilado antes de que exista historial alguno comunica cada primera MAC una vez. Más
de 10 MAC nuevas en un puerto vigilado en una sola consulta (un concentrador, un punto de acceso o un bucle) son una sola alerta.
Se une al paso de *llegada* del incidente `hostile_newcomer`, junto a `new_device`.
*Investigar:* quién o qué es. Si no se esperaba, trátelo como un dispositivo nuevo en una parte sensible de la red.

### `vlan_change`: un dispositivo ha cambiado de VLAN *(necesita switches leídos por SNMP)*
Un dispositivo registrado cuya VLAN había permanecido estable al menos 7 días aparece en otra VLAN (confirmado por dos
consultas).
Base 40, +20 si la nueva VLAN está vigilada, +15 para un dispositivo fijo o crítico, −15 si la VLAN de acceso del propio puerto
cambió en la misma consulta (se reconfiguró el puerto), −10 si el número de VLAN procede de la numeración de la tabla de reenvío del
switch y no de una correspondencia confirmada, −25 para un dispositivo móvil. Una alerta por dispositivo cada 24 horas; ningún patrón
de incidente. Un cambio de configuración propio de un puerto se registra y se muestra en la tarjeta del puerto, pero no genera
ninguna alerta por sí mismo.
*Falso positivo típico:* reconfiguró un puerto a propósito. *Investigar:* la configuración del switch; un dispositivo trasladado a
una VLAN más (o menos) de confianza sin que nadie lo planeara es un error de configuración o una intrusión.

### `fingerprint_changed`: un dispositivo ahora parece otra máquina *(no necesita nada más)*
DENIS recuerda, por dispositivo, lo que aprende de forma pasiva sobre el sistema operativo desde tres bases separadas: el TTL inicial
de sus respuestas ICMP, el TTL inicial de sus SYN TCP y su clase de fabricante DHCP (Windows, Android, Linux, Apple, o la primera
palabra de cualquier otra cosa). Las bases nunca se comparan entre sí: ICMP 255 y TCP 64 en un mismo dispositivo nunca cuentan como
un cambio. Cuando una base muestra una familia distinta en un dispositivo que lleva al menos 7 días en el registro, y la familia a la
que sustituye había estado estable al menos 7 días, es un cambio: base 55, +15 si una segunda base cambió en el mismo lote, +20 si la
dirección además se cambió de puerto de switch en la última hora (el patrón de clonación de MAC), −20 para máquinas virtuales,
hipervisores y ordenadores de placa única, que se reinstalan a menudo. Una memoria más reciente simplemente se sustituye, en silencio.
Cuando la alerta no se puede almacenar, se restaura la memoria anterior, de modo que la siguiente observación la genera de nuevo.
Una alerta por dispositivo cada 24 horas, y se une al paso de *llegada* del incidente `hostile_newcomer`: una identidad clonada que
después sondea es la misma historia que un desconocido que sondea. JA3 y la lista de parámetros DHCP no se usan a propósito (son
demasiado volátiles).
*Falso positivo típico:* una máquina reinstalada, un arranque dual, un dispositivo detrás de otra NAT o VPN. *Investigar:* qué cambió
en ese dispositivo y si además cambió de puerto.

### `inbound_from_public`: se ha conectado una dirección pública *(necesita `--flows`)*
Una dirección pública (ni privada ni reservada) abre una conexión TCP hacia un dispositivo local, por ejemplo a través de una
redirección de puertos o un mapeo UPnP hacia un inversor solar, una cámara o un NAS, y el dispositivo la acepta. La captura
sigue el protocolo de enlace TCP (el SYN del origen, el SYN+ACK del dispositivo, el ACK del origen), así que el sentido está
**confirmado**, nunca adivinado por los números de puerto, y un SYN suelto, una conexión que el router rechazó con un reinicio,
UDP e ICMP nunca cuentan. Las llamadas salientes del propio dispositivo a la nube de su fabricante no son entrantes y nunca
alertan. Los orígenes IPv6 cuentan cuando `--ipv6` está activado.

*Qué es normal:* durante su periodo de aprendizaje, un dispositivo aprende los puertos en los que acepta conexiones desde
internet. Después, una conexión completada en un puerto que nunca había servido a internet alerta; una en un puerto aprendido,
no. La regla tiene su propio reloj de aprendizaje por sitio, iniciado la primera vez que se ejecuta, así que una actualización no
convierte cada redirección de puerto existente en una alerta (las primeras 24 horas solo aprenden).

*Puntuación:* 50 para un dispositivo que nunca sirvió a internet (35 cuando sirve otros puertos), +20 para un puerto de
administración remota, base de datos o compartición de archivos, +25 para un puerto industrial, +10 / +20 para una red de origen
que llegó a 5 / 20 dispositivos en diez minutos. Use `--rule-weight inbound_from_public=<weight>`, o el peso y la puntuación
mínima de la página de Reglas.

*La alerta dice quién:* la dirección de origen, el país según la caché GeoIP, la red (ASN) y el nombre de DNS inverso cuando el
enriquecimiento de direcciones existente ya los tiene (si no, «unknown»; no se consulta nada para la alerta), si la dirección está
en su lista de amenazas, el dispositivo de destino, el protocolo y el puerto (con el nombre del servicio para los puertos
conocidos), la primera y la última vez, intentos de conexión y protocolos de enlace completados, bytes de entrada y salida, y los
demás dispositivos a los que llegó la misma red de origen (un indicador de escaneo). El resumen, que es también el texto de la
notificación, nombra el origen y el puerto. En el cuadro de diálogo de la alerta, los mismos datos tienen su propia sección
**Conexión desde internet** (un bloque por origen: dirección, nombre, país, red, lista de amenazas, servicio y puerto, intentos,
protocolos de enlace completados, primera y última vez, bytes en cada sentido, los dispositivos a los que llegó, más la evidencia
del protocolo de enlace), no solo los detalles sin procesar.

*Quién la abrió:* las flechas **Investigar** del cuadro de diálogo de la alerta y las **Conexiones recientes** de la ventana del
dispositivo (sección Tráfico; *Destinos recientes* antes de la 4.8.0, que ahora también dice [qué era cada conexión](connection-protocols.md))
llevan una etiqueta **Iniciada por**: *este dispositivo*, *el otro lado* o *desconocido*, cada una *confirmada* (un protocolo de
enlace TCP visto o una petición decodificada) o *supuesta* (a partir de los números de puerto), con una descripción emergente. Una
dirección que completó un protocolo de enlace hacia el dispositivo es *el otro lado (confirmado)* para el puerto al que se conectó;
todos los demás flujos de internet dicen *desconocido*, porque la contabilidad de tráfico guarda los bytes en cada sentido, pero no
quién inició la conexión, y su flecha apunta en ambos sentidos en lugar de hacia fuera.

*Control del ruido:* los impactos desde una red de origen (IPv4 /24, IPv6 /48) son una alerta por hora para todos los dispositivos
(un escáner que golpea 50 dispositivos da una alerta que los enumera; los impactos posteriores se cuentan en los contadores
silenciosos como `grouped_source`), y una alerta por dispositivo cada 6 horas. Un origen con el que el dispositivo ya habla, o uno
que usted marcó con **Permitir este proveedor** en el cuadro de diálogo de la alerta, se almacena en silencio (`known_owner`) salvo
que el puerto sea arriesgado o industrial. El interruptor general del flujo silencioso, las excepciones de regla y la puntuación
mínima por regla se aplican como en todas las reglas.

*Marcar cosas como esperadas:* un origen con **Source <owner> is expected for <device>** en la sección propia de la alerta
(administradores; es la misma acción que **Permitir este proveedor** con la propia clave de propietario del origen,
`POST /api/owners/allow`, así que se limita a los sitios que usted puede cambiar, se audita y mantiene en silencio los contactos
posteriores de ese propietario en lugar de silenciarlos), la red de origen con **Permitir este proveedor** (para este dispositivo o
para todos los dispositivos de un perfil de silencio); un puerto con **tcp/<port> on <device> is expected** en la sección propia de
la alerta (administradores; registra el puerto como uno que el dispositivo sirve normalmente a internet,
`POST /api/assets/{id}/public-inbound/allow`, y se escribe en el registro de auditoría). **Más → Silenciar esta regla para este
dispositivo…** en el cuadro de diálogo de la alerta (llamado *No volver a alertar por esto* antes de la 4.6.0) sigue añadiendo una
excepción para el dispositivo; termina pasado el tiempo que elija allí (90 días salvo que lo cambie, o sin caducidad). Para juzgar
un dispositivo con rigor, sin ningún aprendizaje (toda conexión entrante completada alerta, hiciera lo que hiciera durante el
aprendizaje), active **Avisar en cada conexión desde internet** en el Resumen de la ventana del dispositivo (añade la etiqueta
`alert-on-inbound`; editores).

*Estado:* si una ráfaga de escaneos llena los límites por ventana de la captura (`flow::MAX_INBOUND_KEYS` orígenes por ventana,
`flow::MAX_INBOUND_TRACK` protocolos de enlace seguidos a la vez), los paquetes omitidos se cuentan en la página de Estado
(**Vigilancia de conexiones de internet**, y una advertencia informativa durante una hora después de alcanzar un límite). Esto
cuenta la captura de la propia consola y, desde la 4.1.0, las omisiones que un agente remoto comunica en sus propios informes
(`inbound_dropped`, omitido cuando es 0, así que un maestro o agente más antiguo no se ve afectado): una segunda tarjeta,
**Vigilancia de conexiones de internet, sitios remotos**, nombra los sitios más afectados. **UDP queda fuera de alcance:** la regla
sigue solo protocolos de enlace TCP, así que no hay ningún origen UDP que marcar como esperado.

*Importa dónde esté la captura:* la regla necesita el lado LAN del router (un puerto espejo en el switch LAN, o un recolector en la
LAN), donde la dirección de origen pública sigue siendo visible. En el lado WAN, el dispositivo no es visible en absoluto. Detrás de
un doble NAT o un proxy inverso, el origen es la dirección del proxy.
*Falso positivo típico:* la nube del fabricante que se conecta a través de una redirección de puerto que usted abrió a propósito:
marque su red como esperada. *Investigar:* la redirección de puerto o la regla UPnP del router y las contraseñas del dispositivo.

*Un segundo puerto (4.10.1):* un dispositivo se avisa como máximo una vez cada seis horas por el mismo puerto. Un puerto que ninguna alerta ha
nombrado todavía también se avisa una vez en ese tiempo, salvo que la misma red de origen se haya avisado en la última hora.

Mientras no se pueda leer el reloj de aprendizaje de la regla, la regla ni aprende ni juzga.

### `inbound_bruteforce`: adivinación de contraseñas desde internet *(necesita `--flows` en el enlace a internet)*
Una red de origen (un /24 IPv4 o un /48 IPv6) completa **30 o más protocolos de enlace TCP en diez minutos** contra un puerto de
inicio de sesión o de administración remota de un dispositivo: FTP 21, SSH 22, Telnet 23, SMB 445, OpenVPN sobre TCP 1194, MS SQL
1433, PPTP 1723, MySQL 3306, RDP 3389, Synology DSM 5000/5001, PostgreSQL 5432, VNC 5900-5903, MikroTik Winbox 8291 y RouterOS API
8728/8729. Eso es adivinación de contraseñas sobre una redirección de puerto, la forma clásica de entrar en una red pequeña.

*Evidencia:* los mismos registros de protocolo de enlace entrante que `inbound_from_public`: solo cuentan los protocolos de enlace
completados (nunca un SYN suelto, un reinicio ni UDP). Los puertos web (80, 443, 8080) no se juzgan: un navegador abre muchas
conexiones cortas.
*Aprendizaje:* mientras el sitio aprende (su periodo de aprendizaje, y un periodo de aprendizaje después de que esta regla vea por
primera vez los protocolos de enlace entrantes del sitio), un par de puerto y red de origen que alcanza el umbral se aprende en el
dispositivo (uno por dispositivo): una copia de seguridad o una tarea de supervisión que se reconecta todo el día. Después, solo se
juzgan los pares no aprendidos.
*Exento:* un origen cuyo proveedor usted permitió para el perfil del dispositivo (**Permitir este proveedor**); las excepciones y
«Esto es normal» se aplican como en todas las reglas.
*Puntuación:* 70 (alta). *Enfriamiento:* una alerta por red de origen y hora en un sitio, que nombra los demás dispositivos y puertos
a los que golpeó en la misma ventana. No está en la lista de reglas que nunca se silencian; puede pausarse por sobrecarga. Use
`--rule-weight inbound_bruteforce=<weight>`.
*Falso positivo típico:* una oficina remota o un script que se reconecta en cada petición: permita su proveedor o añada una
excepción. *Investigar:* el registro de inicios de sesión del dispositivo en busca de un acierto tras los fallos; cierre la
redirección de puerto si nadie la necesita, o límitela a direcciones conocidas y active el bloqueo de cuentas.

### `inbound_then_fetch`: un dispositivo expuesto descarga de un sitio nuevo *(necesita `--flows` en el enlace a internet)*
Un dispositivo **aceptó una conexión desde internet** (una alerta `inbound_from_public` o `inbound_bruteforce` que se generó, no se
silenció) y **en menos de 60 minutos contactó un proveedor que nunca había usado** (`new_destination`, `new_destination_v6`, salvo
que fuera solo una dirección nueva de un proveedor que ya conoce), **una dirección de una lista de amenazas** (`threat_list_match`,
`anonymizer_contact`) **o un nombre listado** (`dns_threat_domain`). Así es como se explota un servicio expuesto: el atacante entra y
luego el dispositivo descarga la carga útil.

Correlaciona dos alertas poco frecuentes: lee las alertas que construyeron las otras reglas, nunca el propio tráfico. También cuenta
una descarga juzgada un instante antes de la alerta entrante de la misma ventana (el DNS y los flujos se juzgan antes que los
protocolos de enlace entrantes).
*Aprendizaje:* ninguno propio: las dos alertas que necesita ya siguen el aprendizaje de sus reglas. *Puntuación:* 80 (alta); puede
abrir un incidente por sí sola. *Enfriamiento:* una alerta por dispositivo cada seis horas. **Nunca se silencia ni se pausa** por
sobrecarga (es un signo de compromiso, y barata); las reglas de las que se construye tampoco se pausan. Use
`--rule-weight inbound_then_fetch=<weight>`.
*Falso positivo típico:* un usuario remoto se conecta y en la misma hora se ejecuta una actualización. *Investigar:* la conexión
entrante y el destino nuevo de la alerta; si ninguno tiene explicación, aísle el dispositivo y cierre la redirección de puerto.

### `dhcp_starvation`: agotamiento del conjunto de direcciones DHCP
Un emisor real inunda con mensajes DHCP DISCOVER/REQUEST que declaran al menos 20 direcciones de hardware de cliente distintas, casi
con seguridad inventadas, en cinco minutos: el tipo de ataque de Yersinia/dhcpstarv, y la primera mitad de manual de «agotar el
servidor real y luego responder como no autorizado» (se empareja de forma natural con `rogue_dhcp`). Cada sitio se
cuenta por separado (4.11.0). No está sujeta al aprendizaje ni
a la exención de la puerta de enlace. Puntuación 85, +1 por cada identidad por encima del umbral. Las direcciones declaradas (falsas)
nunca se convierten en activos: solo se consulta y juzga al emisor real. También se ve una ráfaga que termina en segundos: la captura
pasa cada dirección declarada distinta de un emisor (hasta 32 por emisor cada 5 segundos).
*Falso positivo típico:* un extensor Wi-Fi con MAC-NAT que retransmite DHCP para su puñado de clientes nunca llega al umbral de 20
identidades en cinco minutos.

### `new_device_burst`: muchos dispositivos a la vez
Cinco o más dispositivos nuevos en diez minutos (tras el periodo de aprendizaje). Puntuación 50, +4 por cada dispositivo de más,
hasta 80. Una alerta cada media hora; cada dispositivo sigue teniendo su propia entrada `new_device`. Encaja con un escaneo, una inundación
ARP o una red puenteada, pero también con una reunión o la entrega de equipos nuevos.

### `threat_list_match`: contacto con una dirección maliciosa conocida *(necesita `--flows` y una lista de amenazas)*
```bash
denis run --flows --threat-list /var/lib/denis/bad-ips.txt
```
Comprueba cada dirección externa que contacta un dispositivo contra una lista de direcciones y redes IPv4 e IPv6 maliciosas conocidas
(los destinos IPv6 se comprueban cuando los flujos IPv6 están activados, `--ipv6`). Dos fuentes, unidas: cuenta una coincidencia en
cualquiera de ellas:

* **Su propio archivo**, indicado con `--threat-list`: una entrada por línea (`203.0.113.9`, `198.51.100.0/24`,
  `2001:db8::9`, `2001:db8:bad::/48`; se permiten comentarios con `#`); es el formato de las listas gratuitas de abuse.ch (Feodo
  Tracker), Spamhaus DROP y similares. DENIS nunca
  lo descarga por sí mismo: actualice usted el archivo (por ejemplo con cron, escribiendo en un nombre temporal y
  renombrándolo para que DENIS nunca lea un archivo a medias); DENIS detecta que ha cambiado y lo vuelve a cargar, y conserva la
  lista antigua si el archivo nuevo está roto.
* **Fuentes descargadas automáticamente**, en *Ajustes* → **Datos** → **Fuentes de listas de amenazas**, cada una desactivada de forma
  predeterminada y activada por separado, cada una con su propia frecuencia de actualización (diaria / semanal / mensual):
  * **abuse.ch Feodo Tracker**: direcciones de mando y control de redes de bots.
  * **abuse.ch ThreatFox**: direcciones de mando y control de software malicioso (indicadores `ip:port` de las últimas 48 horas;
    el puerto se descarta). Desde la 4.3 vienen con ellas sus **indicadores de dominio** de las últimas 48 horas (desde la 4.4 en la
    misma respuesta de la API de ThreatFox, `threatfox-api.abuse.ch/api/v1/`, `get_iocs`, bajo el mismo interruptor) y
    [`dns_threat_domain`](#dns_threat_domain-se-ha-consultado-un-dominio-malicioso-conocido-necesita-dns-pasivo) los compara con los nombres que
    consultan los dispositivos, cada nombre con sus subdominios. **ThreatFox necesita una Auth-Key gratuita de abuse.ch** (del portal
    de autenticación de abuse.ch, <https://auth.abuse.ch/>; abuse.ch documenta la API en <https://threatfox.abuse.ch/api/>).
    abuse.ch desactivó en 2026 sus antiguas direcciones de exportación CSV (responden «410 gone»); un DENIS anterior a la 4.4 lo
    muestra como una actualización fallida, y la solución es actualizar DENIS. Desde la 4.3.0 un administrador la introduce allí
    mismo, bajo la línea de ThreatFox: **Guardar la clave**, **Sustituir la clave** y **Borrar la clave**. Se almacena cifrada como
    cualquier otro secreto, no se vuelve a mostrar nunca (la consola y la API solo dicen si hay una clave configurada), no se puede
    configurar con un token de API ni por el canal de MSP, y su entrada de auditoría (`threat.abusech_key`) solo dice que se
    estableció, sustituyó o borró. La variable de entorno `DENIS_ABUSECH_AUTH_KEY` del servicio DENIS sigue funcionando como reserva
    cuando no hay ninguna clave guardada en la consola (solo la consola propia de la instalación: en un servidor con inquilinos, cada
    inquilino introduce su propia clave). La clave solo se envía a `threatfox-api.abuse.ch` y `urlhaus-api.abuse.ch` (exactamente
    estos dos nombres) por HTTPS, como la cabecera `Auth-Key`, nunca siguiendo una redirección, y nunca se registra, se audita ni se
    muestra.
    Sin clave, o cuando el servidor la rechaza, no se descarga nada, se conservan las listas anteriores, la página de Estado dice cuál
    de las dos cosas es (y cuándo se vuelve antigua la lista conservada), una lista de ThreatFox descargada hace más de 7 días deja de
    compararse por completo hasta la siguiente actualización correcta (la página de Estado lo dice), y `dns_threat_domain` sigue
    juzgando con las demás listas (hosts de URLhaus, su propia lista). Una dirección rechazada o cambiada se muestra como una
    actualización fallida, nunca como una lista vacía. *Experimental:* la petición y la respuesta de la 4.4 siguen la descripción de la
    API publicada por abuse.ch; no se pudo probar con una clave real antes del lanzamiento.
  * **abuse.ch URLhaus**: direcciones que sirven actualmente descargas de software malicioso (URL cuyo host es una dirección IP);
    desde la 4.3 los nombres de host de las demás URL alimentan `dns_threat_domain` (solo ese host exacto). Desde la 4.4 procede de la
    API de URLhaus (`urlhaus-api.abuse.ch/v1/urls/recent/`: las 1000 URL más recientes de los últimos 3 días, solo las que abuse.ch
    marca como `online`) y **necesita la misma Auth-Key gratuita de abuse.ch** que ThreatFox (una clave para ambas); las antiguas
    listas de descarga de texto sin formato ya no existen («410 gone»). Por eso la lista es más corta que la antigua lista de «todas
    las URL en línea». Sin clave, o cuando se rechaza, se aplican las mismas advertencias de Estado y la misma regla de 7 días que
    para ThreatFox.
  * **Spamhaus DROP**: redes secuestradas y de spam.
  * **Spamhaus ASN-DROP**: sistemas autónomos enteros gestionados por delincuentes o para ellos. La lista nombra números de AS, no
    direcciones, así que DENIS la convierte en redes con la base de datos ASN de GeoIP que ya se usa para el enriquecimiento de IP
    (*Ajustes* → **IP enrichment**), sin conexión: no se consulta nada en línea. Sin una base de datos ASN instalada, esta fuente no
    se puede descargar (la actualización lo dice); las redes están tan actualizadas como la más antigua de las dos descargas.
  * **La lista de nodos de salida del proyecto Tor**: los relés de salida de Tor actuales. No es software malicioso: una coincidencia
    significa que un dispositivo habló con una salida de Tor, lo que la mayoría de las redes trata como una cuestión de política.
    **Desde la 4.3, una coincidencia solo en esta lista es
    [`anonymizer_contact`](#anonymizer_contact-se-ha-contactado-un-relé-de-salida-de-tor-necesita---flows-y-la-lista-de-salidas-de-tor)
    (50, media), ya no un `threat_list_match`** (85, alta, nunca silenciado); una dirección que además esté en otra lista sigue siendo
    un `threat_list_match`.

  Un indicador de dominio se comprueba cuando se descarga: debe ser un nombre DNS válido de al menos dos etiquetas, no una dirección,
  no un sufijo público (`co.uk`, `duckdns.org`, `github.io`, ...: coincidirían con todos los nombres que hay debajo) y no una
  plataforma compartida en la que cualquiera puede alojar un archivo (`raw.githubusercontent.com`, `docs.google.com`,
  `cdn.discordapp.com`, ...: URLhaus los incluye porque un archivo malicioso estuvo allí una vez). Se conservan como máximo 50.000
  indicadores de dominio por fuente; la lista almacenada dice cuántos se rechazaron o superaban el tope.

  Cada coincidencia nombra la lista que la marcó, la más específica primero (su propio archivo, luego las listas de abuse.ch, luego
  Spamhaus y luego Tor). **Actualizar ahora** descarga una de inmediato; el proveedor, el número de entradas y la hora de la última
  descarga se muestran en vivo. Una respuesta que no se interpreta como una lista real (un portal cautivo, una descarga rota) se
  rechaza y la descarga anterior, si la hay, sigue en vigor, exactamente como con un archivo local roto.

Activar una fuente descargada solo puede añadir cobertura: se une a su propio archivo, nunca lo sustituye, y una fuente que vuelva a
desactivar deja de usarse de inmediato aunque su última descarga siga en caché. Un dispositivo que contacta una dirección listada
puntúa 85 (+10 si envió ≥100 kB), desde el primer día (sin periodo de aprendizaje), una vez por dispositivo y dirección cada seis
horas. Una coincidencia solo en la lista de salidas de Tor es `anonymizer_contact` desde la 4.3 (más abajo); el peso, la puntuación
mínima y las excepciones que guardó para `threat_list_match` siguen aplicándose a todas las demás coincidencias. El tráfico solo se ve
cuando cruza la interfaz en la que escucha DENIS (vea
[Conceptos](concepts.md#visibilidad-qué-se-puede-ver-desde-dónde)).

**Cómo coincidió la lista (4.5.0).** Una coincidencia dice cuál de tres cosas nombraba la lista, en su resumen, en su primer motivo y en
`raw_details.match_kind`:

| Tipo de coincidencia | Cuándo | Qué significa |
|---|---|---|
| `exact` | la lista nombra esta dirección (una dirección sola, `/32` o `/128`; una lista formada solo por direcciones individuales cuenta siempre como exacta, también donde se fusionaron direcciones contiguas) | el significado de hoy: la lista dice que este servidor es infraestructura de software malicioso, de redes de bots o de escáneres |
| `range` | la dirección está dentro de una red que la lista nombra en su conjunto (Spamhaus DROP, una red de su propio archivo) | la reputación de esa red; la dirección en sí no se nombra |
| `asn` | Spamhaus ASN-DROP: la dirección pertenece a un sistema autónomo que nombra la lista; la alerta da el número de AS y su red cuando la base de datos ASN los conoce | la reputación de todo el operador de red, **no una prueba sobre esta dirección ni sobre este dispositivo** |

La puntuación (85, +10 a partir de 100 kB), el enfriamiento de seis horas, la gravedad y el «nunca en silencio» son iguales en las tres.
Lo que cambia es la redacción: una coincidencia `exact` conserva el consejo de hoy (averigüe qué hizo la conexión; si nada lo explica,
aísle el dispositivo y cambie sus credenciales); una coincidencia `range` o `asn` dice primero qué comprobar (qué estaba haciendo el
dispositivo, qué nombre intervino, si conoce el destino) y que aísle el dispositivo o cambie las credenciales solo si hay más pruebas
que apunten a software malicioso. El «si se ignora» de una coincidencia a nivel de ASN ya no dice que el dispositivo probablemente esté
comprometido. Un incidente formado solo por coincidencias a nivel de ASN tiene confianza **media** en lugar de alta (su puntuación no
cambia). A la evaluación por IA se le dice el tipo de coincidencia y, para una coincidencia de rango o de ASN, que no califique el
dispositivo de comprometido solo por ella. Una lista mixta (una dirección individual dentro de una red que también lista) comunica la
red: nunca se afirma una precisión que la lista compilada no puede mostrar.

**Pruebas de la conexión (4.5.0).** La alerta lleva una instantánea de la ventana de flujo que la generó (`raw_details.connection`): el
dispositivo y su dirección, la dirección remota, el puerto de servicio y el protocolo, los bytes enviados y recibidos, el total de
paquetes, la ventana y el sensor, la lista, el tipo de coincidencia y la entrada, y los nombres que acompañan a la dirección, cada uno
etiquetado por su origen: *Observed TLS SNI* y *Observed HTTP Host* (solo con la captura de nombres activada en ese recolector) y
*DNS correlated (inferred)* (solo con el DNS pasivo activado; se conservan varios candidatos y la alerta dice que es ambiguo; un nombre
del DNS nunca significa que el dispositivo visitara ese sitio). Lo que esta versión no registra (el puerto de origen, los paquetes por
sentido, el primer y el último paquete dentro de la ventana, si se completó un protocolo de enlace TCP, la interfaz de captura, el TTL
del DNS, la cadena CNAME) figura como tal, y la consola dice que desde la red no se puede saber qué programa hizo la conexión.
La instantánea vive mientras viva la alerta. Vea [Listas de amenazas](threat-lists.md#pruebas-de-la-conexión-450).

*Spamhaus ASN-DROP, texto más claro (4.8.0).* Cuando la lista nombra un sistema autónomo entero, la alerta lo dice en su propio texto:
qué dispositivo contactó qué dirección (protocolo, puerto, bytes enviados y recibidos en la ventana), que esta dirección no está listada
por sí misma, sino que está en un sistema autónomo (número y, cuando el enriquecimiento de IP lo conoce, el nombre) que la lista nombra
en su conjunto, y qué hacer a continuación. Las líneas de evidencia añaden en cuántas ventanas de captura del lote aparece el contacto
(otro contacto en 6 horas no genera una alerta nueva) y el siguiente paso; las pruebas de la conexión muestran la hora. La puntuación, la
gravedad y el momento en que se dispara la alerta son los mismos que antes.

### `dns_threat_domain`: se ha consultado un dominio malicioso conocido *(necesita DNS pasivo)*
Un dispositivo consulta un nombre que una fuente de amenazas lista como infraestructura de software malicioso (indicadores de dominio de
abuse.ch ThreatFox, los hosts de las URL maliciosas de URLhaus, vea más arriba) o un nombre de **su propia lista de dominios**. El
software malicioso encuentra su servidor de control por el nombre, así que un nombre sigue coincidiendo cuando cambia la dirección que hay
detrás. Se comprueban el nombre de la pregunta y el último destino CNAME de cada respuesta de DNS pasivo, sobre IPv4 e IPv6.

*Su propia lista de dominios:* en la página de Reglas, en los detalles de esta regla (administradores): un nombre por línea, cada uno
coincide con todo lo que cuelga de él (`evil.example` coincide también con `cdn.evil.example`; se acepta un `*.` inicial y significa lo
mismo). Como máximo 5.000 nombres. La lista se comprueba en su conjunto al guardarla: una entrada que no sea un nombre DNS válido de al
menos dos etiquetas, una dirección o un sufijo público como `co.uk` se rechaza con su motivo y no se guarda nada. Su lista puede nombrar a
propósito una plataforma compartida (una política, por ejemplo un sitio de pegado de texto). Forma parte de la exportación de reglas.

*Coincidencia:* solo nombres exactos y sus nombres padre en los límites de etiqueta (`notevil.example` nunca coincide con `evil.example`),
a partir de conjuntos compilados cuando se descarga una fuente o se guarda su lista; sin expresiones regulares.

La clave se introduce en la consola, en *Ajustes → Datos → Fuentes de listas de amenazas*; la casilla no muestra ninguna clave hasta que
guarde una:

![La casilla de la clave de abuse.ch sin ninguna clave](../../docs/img/settings-abusech.png)

*Aprendizaje:* ninguno. Como `threat_list_match`, juzga desde la primera consulta, también durante el periodo de aprendizaje: las listas
están seleccionadas, y un dispositivo infectado antes de instalar DENIS no debe aprenderse como normal. Un periodo de aprendizaje
reiniciado a mano la mantiene por debajo del umbral de alerta, como a todas las reglas.

*Puntuación:* 80 (alta); 20 menos cuando el dispositivo resuelve nombres para otros dispositivos (un servidor o reenviador DNS local: el
dispositivo que preguntó está detrás de él). *Enfriamiento:* una vez por dispositivo y entrada listada cada seis horas. **Nunca se silencia
ni se pausa**, como `threat_list_match`: «Esto es normal» no puede ocultarla. Use `--rule-weight dns_threat_domain=<weight>`.
*Incidente:* una alerta de gravedad alta abre por sí sola un incidente (4.10.1), igual que un nombre de una lista que usted añadió; una
de un servidor DNS local puntúa menos y no abre ninguno.

*Falso positivo típico:* una fuente que lista un host que usted usa a propósito (un sitio legítimo comprometido): comuníquelo al editor (la
siguiente descarga lo retira), añada una excepción de regla para los dispositivos que lo usan, desactive esa fuente o baje el peso de la
regla. No hay una lista de permitidos por dominio y no se puede marcar como normal. *Investigar:* el dispositivo nombrado en la alerta y
qué ejecuta; la alerta enumera cada nombre listado, la lista, si llegó a través de un CNAME y las direcciones que respondieron.

### `threat_list_domain`: se ha consultado o contactado un nombre de su lista de amenazas *(necesita DNS pasivo o la captura de nombres de servidor, y una lista con nombres)*
Un dispositivo consulta, o conecta por nombre a, un nombre que figura en una de sus [listas de amenazas](threat-lists.md). **Nueva en la 4.5,
desactivada hasta que usted la active.** Se comprueban el nombre de la pregunta y el último destino CNAME de cada respuesta de DNS pasivo,
sobre IPv4 e IPv6; el mismo comparador juzga el nombre de servidor TLS (SNI) de una conexión y el host de una petición HTTP sin cifrar
cuando un administrador activó *Nombres de servidor y direcciones web* en el recolector (`--capture-names` en un agente; solo IPv4, no se
almacena nada, vea [Listas de amenazas](threat-lists.md#leer-nombres-de-servidor-y-direcciones-web-opcional)), y la alerta dice cuál de las tres
cosas vio (*una consulta DNS*, *el nombre de servidor TLS*, *el host y la ruta de una petición HTTP sin cifrar*). Encrypted Client Hello,
QUIC, DoH y DoT ocultan los nombres.

*Coincidencia:* en los límites de etiqueta (`notevil.example` nunca coincide con `evil.example`), contra el índice de sus listas activadas.
Una entrada escrita `evil.example` coincide solo con ese nombre, salvo que su lista marque «a bare domain also covers below»;
`*.evil.example` y `.evil.example` coinciden con el nombre y con todo lo que cuelga de él. Las mayúsculas no importan, los nombres
internacionales se comparan en Punycode, y nunca se listan una sola etiqueta ni un sufijo público. **Un CNAME hacia un nombre listado
cuenta**: una consulta de un nombre inocente que se responde a través de `edge.bad.example` alerta, y la alerta dice que llegó a través de
un CNAME y nombra el destino. Gana la entrada más específica; con el mismo nombre, la lista que se creó primero.

*La alerta* nombra la lista («en su lista Acme ISAC»), la entrada coincidente (y si coincidió con el propio nombre o con un nombre padre «y
los inferiores»), el dispositivo, el nombre pedido, qué respondió (las direcciones), el resolutor y la hora. `raw_details` tiene la misma
forma que el de `dns_threat_domain` (`summary`, `reasons`, `mac`, `client_ip`, `listed`, `listed_all`, `source`, `names[]`) más `list`
(`id`, `name`, `action`), `seen_as` y `response`.

*El indicio* (una estimación): un flujo solo lleva direcciones, así que un flujo nunca genera por sí solo una coincidencia de nombre. DENIS
guarda durante un tiempo breve, por dispositivo, las direcciones con las que se le respondió (diez minutos: el DNS pasivo no registra el
tiempo de vida de la propia respuesta, así que se suponen cinco minutos más cinco de margen; como máximo 128 direcciones por dispositivo y
50.000 en total). Cuando coincide un nombre listado, la alerta añade, **etiquetado como *estimación***, para cuántos *otros* nombres el
mismo dispositivo obtuvo la misma dirección: una dirección compartida (una red de contenidos) es una señal débil, y un bloqueo por dirección
podría afectar también a esos nombres. El indicio nunca genera una alerta ni prepara un bloqueo por sí solo. Con el DNS pasivo desactivado
no hay indicio, y un flujo solo nunca es una coincidencia de nombre. Una conexión a la dirección respondida se anota, y se comunica como «y
luego conectó» en la alerta de `threat_list_address` de esa dirección, y en una alerta de nombre cuando una ventana anterior ya la mostró;
una alerta almacenada no se modifica después.

*Aprendizaje:* ninguno, desde la primera consulta, también durante el periodo de aprendizaje. *Puntuación:* la puntuación de la lista (80 de
forma predeterminada, alta); 20 menos en una consulta a través de un dispositivo que resuelve nombres para otros. *Enfriamiento:* una vez por
dispositivo y entrada listada cada seis horas. **Nunca se silencia ni se pausa.** Use `--rule-weight threat_list_domain=<weight>`.

*La acción de la lista* (`alert`, `prepare_block`, `auto_block`, un ajuste de la lista) se almacena con la lista. Esta regla crea la alerta;
para las otras dos también pone en cola un bloqueo preparado (con un tope de 50, uno por lista y entrada), que se convierte en una propuesta
en *Esperando su aprobación* (un bloqueo por nombre en equipos que pueden bloquear por nombre; si no, las direcciones a las que se
resuelve, etiquetadas como «solo direcciones, pueden cambiar»; vea Listas de amenazas, «What a block from a list does»). La alerta dice en
`response` si existe una vía (`offered`). El bloqueo automático es Experimental y está desactivado de forma predeterminada.

*Falso positivo típico:* una entrada que para usted es errónea, o un nombre que usa a propósito (un servicio compartido). Retírelo de la
lista, comuníquelo al editor, añada una excepción de regla para los dispositivos afectados o baje el peso. *Investigar:* el dispositivo y qué
se ejecuta en él; la alerta enumera cada nombre listado, la lista, si llegó a través de un CNAME y las direcciones que respondieron. Las
listas son por instalación (por cliente en un servidor multiinquilino): un nombre de la lista de un cliente nunca se juzga para otro.

### `threat_list_url`: se ha solicitado por HTTP sin cifrar una dirección web de su lista de amenazas
Un dispositivo solicita, en HTTP sin cifrar, una dirección web que figura en una de sus listas: el host y un prefijo de ruta
(`http://bad.example/malware` coincide también con `/malware/x.exe`, no con `/malwarex`), o una ruta con consulta, que coincide solo con
esa consulta exacta. **Nueva en la 4.5, desactivada hasta que usted la active.** La petición se normaliza como se normalizaron las entradas
(host en minúsculas, se descartan el puerto predeterminado, el fragmento y el nombre de usuario, la ruta normalizada) y gana el prefijo
listado más largo.

**Las rutas HTTPS son invisibles.** Un sensor no puede ver la ruta de una petición HTTPS, así que esta regla nunca puede coincidir con una;
una entrada `https` de una lista no coincide con nada (salvo que la lista marque «an HTTPS address counts as its host», que la convierte en
una entrada de nombre para `threat_list_domain`), y la lista muestra cuántas entradas así contiene. Solo se ve la primera petición de una
conexión HTTP sin cifrar. La alerta guarda la entrada listada, nunca la dirección visitada (una dirección visitada puede contener datos
personales).

Esta regla necesita la captura de peticiones HTTP sin cifrar: *Settings -> Capture -> Network interface -> Advanced -> Server names and web
addresses* (desactivada de forma predeterminada; `--capture-names` en un agente). Solo se leen el host y la ruta de la primera petición de
una conexión en el puerto 80, 8000, 8008, 8080, 8081 u 8888; **la cadena de consulta se corta al leer la petición** (un token en una URL
nunca se conserva) salvo que un administrador marque además conservarla en memoria para la comparación, y no se lee ninguna cabecera salvo
`Host`. No se almacena nada. Comparte el comparador, la evidencia y el enfriamiento con `threat_list_domain`. *Puntuación:* la puntuación de
la lista (80 de forma predeterminada).
*Enfriamiento:* una vez por dispositivo y entrada cada seis horas. **Nunca se silencia ni se pausa.**

### `threat_list_address`: se ha contactado una dirección de su lista de amenazas *(necesita `--flows` y una lista con direcciones)*
Un dispositivo contacta una dirección o red que figura en una de sus listas (una dirección, una red en notación CIDR, IPv4 o IPv6; una
dirección IPv6 con IPv4 mapeada y una dirección NAT64 cuentan como la dirección IPv4 que llevan). **Nueva en la 4.5, desactivada hasta que
usted la active.** Es la gemela de [`threat_list_match`](#threat_list_match-contacto-con-una-dirección-maliciosa-conocida-necesita---flows-y-una-lista-de-amenazas)
para las listas que añada usted: `threat_list_match` sigue juzgando las listas del producto y el archivo de `--threat-list` y no cambia.

La alerta nombra la lista, la **entrada listada** (el rango almacenado: los rangos que se tocan se fusionan al compilar una lista, así que una
red puede mostrarse como la fusionada más amplia), la dirección, el puerto, el protocolo y los bytes; cuando el DNS pasivo consultó la
dirección recientemente para ese dispositivo, la alerta tiene `names` como las demás alertas de flujo, y cuando el dispositivo obtuvo esa
dirección como respuesta a un nombre listado, añade el indicio, **etiquetado como *estimación***: «este dispositivo preguntó por *nombre*
(lista *L*) y luego conectó a *dirección*; obtuvo esa dirección para otros *n* nombres». *Puntuación:* la puntuación de la lista (80 de forma
predeterminada), +10 cuando el dispositivo envió 100 kB o más en una ventana. Sin aprendizaje. *Enfriamiento:* una vez por dispositivo y
entrada listada cada seis horas. **Nunca se silencia ni se pausa.**

### `remote_access_tool`: una herramienta de acceso remoto usada por primera vez *(necesita DNS pasivo o `--flows`)*
Un dispositivo usa por primera vez un servicio de acceso remoto: AnyDesk, TeamViewer, ConnectWise ScreenConnect, Splashtop, RustDesk, Atera,
LogMeIn, GoTo Assist, BeyondTrust (Bomgar), NinjaOne, Kaseya VSA, Zoho Assist, RemotePC, Supremo, NetSupport Manager, Ammyy Admin,
UltraViewer, Remote Utilities, Action1, MeshCentral (servidor público), Chrome Remote Desktop, Parsec, DWService, Pulseway, AeroAdmin y (desde
la 4.10) VNC. Los estafadores convencen a los usuarios de que instalen estas herramientas, y las bandas de ransomware mantienen con ellas el
acceso de vuelta.

*Evidencia:* los nombres que consulta (DNS pasivo: `anydesk.com` y todo lo que cuelga de él), o el puerto del protocolo propio del servicio
hacia una dirección pública (TeamViewer tcp/udp 5938, AnyDesk tcp/6568, el relé de ScreenConnect tcp/8041, RustDesk tcp/21115-21117 y
udp/21116, NetSupport tcp/5405, Remote Utilities tcp/5650, VNC tcp/5900), o (4.10) el contenido de los primeros paquetes de una conexión a
una dirección pública, **en cualquier puerto**: VNC (el banner RFB del servidor, RFC 6143: documentado), TeamViewer (solo en su puerto 5938),
RustDesk y el transporte HTTP de NetSupport (estos tres: mejor estimación, construida a partir de descripciones públicas y todavía sin
comprobar en tráfico real). VNC no tiene ningún nombre en el catálogo: a los servidores VNC se llega por dirección. Los servicios que solo
usan HTTPS se ven solo por el nombre. Un dispositivo que resuelve nombres para otros no se juzga por el nombre (las consultas son de sus
clientes). El catálogo se entrega con DENIS y se revisa en cada versión; no se descarga nada para él.

*En qué se apoya la alerta (4.10.0):* cada alerta lo dice, en el resumen, el primer motivo y cada línea de evidencia, y en el campo `basis`
(con `tool_basis` por herramienta y `recognition`, una entrada por herramienta): `name` (el dispositivo consultó un nombre de la herramienta:
«recognised by name»), `content` (los primeros paquetes de la conexión son del protocolo de la herramienta: «recognised by content»; VNC),
`content_best_guess` (los primeros paquetes coinciden con una firma de mejor estimación: TeamViewer, RustDesk o NetSupport, redactado
«recognised by content, mejor estimación», y puntuado y aprendido como una conjetura de puerto hasta que una captura real confirme la firma), o
`port` (solo el número de puerto: una **conjetura por el puerto**). Una conjetura por el puerto dice «port guess, content not seen» y por qué
no se vio el contenido (reconocimiento desactivado o en pausa, la conexión empezó antes de que DENIS la viera, o no se leyó ningún paquete
con contenido); cuando los primeros paquetes se leyeron y no coinciden con ningún protocolo que DENIS conozca, dice eso en su lugar («port
guess: the content matches no protocol DENIS knows»). Ya no dice que el dispositivo «usó» la herramienta, ni quién abrió la conexión (el
puerto puede ser el propio del dispositivo, un servidor VNC alcanzado desde internet): su resumen dice «*dispositivo* had traffic on udp/5938
with the internet, the port TeamViewer uses (port guess, content not seen)». Cuando DENIS leyó los primeros paquetes de esa conexión y son
**otro protocolo** (QUIC, TLS, SSH ...), el puerto no decía nada y **no se genera ninguna alerta** ni se aprende nada. En el puerto 5900 de
VNC vale lo mismo cuando DENIS vio empezar la conexión, leyó sus primeros paquetes y no encontró ningún banner RFB (el servidor VNC siempre
habla primero). En el puerto de una herramienta cuya firma es una mejor estimación (TeamViewer 5938, RustDesk 21115 a 21117, NetSupport 5405)
**tampoco se genera ninguna alerta cuando los primeros paquetes se leyeron y no son de la herramienta**, tanto en TCP como en UDP: DENIS no
genera ninguna alerta de TeamViewer hasta que reconoce TeamViewer (decisión del propietario de la 4.10.0). El precio, dicho claramente: la
firma de TeamViewer es una mejor estimación (construida a partir de descripciones públicas, una captura pública concuerda), así que un
TeamViewer real cuyos primeros paquetes tengan otro aspecto **se pierde** hasta que una captura en un laboratorio confirme o corrija la firma;
lo mismo vale para RustDesk y NetSupport. Una conjetura por el puerto se mantiene cuando no se leyó ningún contenido. «No coincide» cuenta
solo cuando el programa que leyó los paquetes lleva la firma: un agente anterior a la 4.10.0 no lleva las firmas de la 4.10.0, así que su «no
coincide» en estos puertos (y en el de VNC) es una conjetura por el puerto, nunca una alerta descartada; **actualice los agentes** para las
comprobaciones de contenido de los protocolos nuevos. AnyDesk ejecuta TLS en sus propios puertos (documentación del fabricante): TLS allí
sigue siendo una conjetura por el puerto, redactada «the content is TLS, as AnyDesk uses; TLS does not name the tool», y su entrada
`recognition` lleva `protocol` `tls` (con `basis` `port`). *Qué puede y no puede decir otro protocolo:* DENIS lee juntos los primeros
paquetes de las conexiones entre las mismas dos direcciones en el mismo puerto, así que «otro protocolo» (o «no es la herramienta») elimina la
conjetura por el puerto solo cuando el registro contiene **una** conexión. Cuando el dispositivo tuvo varias conexiones a esa dirección y
Dos conexiones se distinguen por el puerto del cliente o, cuando es el mismo, por el protocolo de enlace TCP (4.10.1).
puerto en la ventana de 10 segundos, o el registro procede de un agente que no lo dice (anterior a la 4.10.0), la alerta se genera como
conjetura por el puerto, como antes de la 4.10.0, y redactada «port guess: perhaps not every connection was read» (`partly_read` `true` en la
entrada `recognition`). La pasarela de NetSupport habla HTTP en el 5405 (mejor estimación); una petición cuyo User-Agent queda más allá de los
primeros 64 bytes sigue siendo HTTP sin más, que es una conjetura por el puerto redactada «the content is HTTP, as NetSupport Manager uses;
HTTP does not name the tool» (`protocol` `http` en la entrada). El reconocimiento por contenido dice qué eran los primeros paquetes, no quién
está al otro lado; y la ausencia de alerta no significa que no haya acceso remoto (una herramienta dentro de TLS en el puerto 443 se ve solo
por el nombre).

*Herramientas permitidas:* en la página de Reglas, en los detalles de esta regla (administradores), marque las herramientas que usa su
organización: su uso no se comunica nunca, en ningún sitio. Forma parte de la exportación de reglas. La lista de herramientas de allí dice, por
herramienta, cómo puede verla DENIS (4.10: `recognised_by`, cualquiera de `content`, `name` y `port`) y, para una herramienta con firma de
contenido, lo segura que es esa firma (`content_evidence`: documentado o mejor estimación).

*Aprendizaje:* cada dispositivo aprende las herramientas que usa. Mientras el sitio está en su periodo de aprendizaje, y durante el primer
periodo de aprendizaje después de que esta regla vea por primera vez el DNS pasivo (para los nombres) o los flujos (para los puertos) del
sitio, todo uso se aprende sin alerta, así que una actualización o activar el DNS pasivo no comunica cada herramienta de asistencia existente.
Después, el primer uso de una herramienta por un dispositivo se comunica una vez y se aprende. Una conjetura por el puerto se aprende aparte
(4.10.0): no consume el primer uso, así que un uso posterior de la misma herramienta visto por nombre (o contenido) se sigue comunicando una
vez, con su puntuación completa, con «earlier seen as a port guess» en su primer motivo. Una herramienta aprendida por nombre nunca se
comunica después como conjetura por el puerto. Sus herramientas permitidas se aplican a todas las bases.

*Puntuación:* 45 (baja) para una estación de trabajo, teléfono u otro dispositivo; 70 (alta) para un servidor, NAS, dispositivo industrial o un
dispositivo que usted colocó en nivel Purdue 3 o inferior. Una conjetura por el puerto puntúa en cambio 30 (baja) y 55 (media), y nunca es alta
por sí misma: con los puntos de estación de ingeniería o un peso de regla superior a 1 se queda en 69. *Enfriamiento:* una alerta por dispositivo y hora; una herramienta
vista por primera vez durante esa hora no se aprende y se comunica cuando pasa la hora. No está en la lista de reglas que nunca se silencian.
Use `--rule-weight remote_access_tool=<weight>`.

Una alerta cuyo otro extremo está en un puerto de riesgo (VNC, tcp/5900) nunca se silencia: no se puede marcar como normal,
y una marca anterior «Esto es normal» para ese destino no la cubre. Si su organización usa la herramienta, permítala en su
lugar.

*Falso positivo típico:* la propia herramienta de su servicio de asistencia en un portátil nuevo: permita la herramienta. *Investigar:*
pregunte al usuario del dispositivo; si nadie la instaló, elimínela y cierre sus sesiones.

### `dns_nxdomain_burst`: una ráfaga de consultas aleatorias fallidas *(necesita DNS pasivo)*
Un dispositivo recibe respuestas fallidas para **50 o más dominios distintos de aspecto aleatorio en diez minutos**: el software malicioso con
un algoritmo de generación de dominios (DGA) prueba nombre tras nombre hasta que uno responde.

*Qué cuenta:* solo las consultas que fallaron y no devolvieron ninguna dirección. La etiqueta registrable del dominio (`kq3hd8fjs` en
`a.kq3hd8fjs.com`, la etiqueta a la izquierda de `co.uk` y similares) debe parecer generada por una máquina: de 8 a 63 letras y dígitos, sin
guion, una entropía de caracteres alta (al menos 0,8 x log2 de su longitud, con un tope de 3,2 bits) y pocas vocales (como máximo el 30 % de las
letras) o letras mezcladas con al menos dos dígitos. Cada dominio registrable cuenta una vez, así que un antivirus o un servicio de telemetría que
pregunta nombres tipo hash bajo su propio dominio es un solo dominio; una consulta con sufijo de búsqueda (`wpad.corp.example.com`) se juzga por
`example`. Las etiquetas sueltas (las pruebas aleatorias de intranet de Chrome), `.arpa`, `.local` y otros sufijos solo locales nunca se
juzgan, ni tampoco un dispositivo que resuelve nombres para otros.
*Aprendizaje:* mientras el sitio aprende, cada dispositivo aprende su propio pico; después su umbral es el doble de ese pico cuando eso supera 50
(como máximo 56; un dispositivo cuyo pico aprendido es 56 o más no se juzga). *Puntuación:* 55 (media). *Enfriamiento:* una alerta por dispositivo cada seis horas. No está en la lista de reglas que nunca
se silencian; puede pausarse por sobrecarga. Use `--rule-weight dns_nxdomain_burst=<weight>`.
*Falso positivo típico:* un producto de seguridad que comprueba reputaciones por DNS bajo muchos dominios, o un servidor DNS que
falla: una consulta fallida dice que no volvió ninguna dirección, no que el nombre no exista. *Investigar:* los ejemplos de la
alerta y qué se ejecuta en el dispositivo.

### `mining_pool`: minería de criptomonedas *(necesita DNS pasivo, o `--flows` para los puertos)*
Un dispositivo **consulta un grupo de minería conocido** o un sitio de descarga de mineros (2Miners, Nanopool, F2Pool, Ethermine,
SupportXMR, MoneroOcean, NiceHash, unMineable, MineXMR, HeroMiners y unos treinta más, cada uno con sus subdominios; la lista se entrega con
DENIS y se revisa en cada versión, no se descarga nada para ella), o **habla el protocolo de minería Stratum** en TCP 3333, 14433 o 14444
hacia un proveedor que nunca había usado (el 4444 se comparte con demasiadas otras cosas). El cryptojacking en servidores, NAS y ordenadores
de oficina suele venir después de una intrusión.

*Nombres:* el nombre de la pregunta o el último CNAME, comparados en los límites de etiqueta; se juzgan desde la primera consulta, también
durante el periodo de aprendizaje (un dispositivo que minaba antes de instalar DENIS no debe aprenderse como normal). Un dispositivo que
resuelve nombres para otros no se juzga por el nombre. Puntuación 70 (alta).
*Puertos:* se juzgan una vez que estas reglas han visto los flujos del sitio durante un periodo de aprendizaje; no se comunica un proveedor
que el dispositivo ya usa. Puntuación 55 (media): un puerto es una prueba más débil que un nombre.
*Enfriamiento:* una alerta por dispositivo cada seis horas. No está en la lista de reglas que nunca se silencian; puede pausarse por
sobrecarga. Use `--rule-weight mining_pool=<weight>`. *Falso positivo típico:* usted mina a propósito: márquelo como normal para ese
dispositivo. *Investigar:* el proceso que hizo la conexión y cómo llegó allí.

### `vpn_tunnel_start`: un nuevo túnel VPN a internet *(necesita `--flows`)*
Un dispositivo abre **por primera vez** un túnel VPN hacia una dirección pública: WireGuard (UDP 51820), OpenVPN (UDP o TCP 1194), IPsec
(IKE UDP 500, NAT-T UDP 4500, ESP), L2TP (UDP 1701) o PPTP (TCP 1723, GRE). El tráfico dentro del túnel queda oculto para DENIS y para su
cortafuegos. Un flujo registra el menor de sus dos puertos, con una regla para los puertos de túnel: un puerto de túnel cuenta solo como el
puerto del **remoto**. Que el puerto de origen propio de un dispositivo resulte ser 1194 (las cámaras y otros aparatos envían desde puertos
bajos aleatorios) no es un túnel, como tampoco lo es un servicio que el dispositivo aloja en un puerto de túnel. Así, WireGuard se ve cuando
el puerto del remoto es 51820 o ambos lados lo usan, y ya no cuando solo el puerto del dispositivo es 51820. Cuando ambos puertos están
entre 1024 y 32767, el del remoto se toma como puerto de servicio, salvo que el protocolo de enlace TCP muestre que el dispositivo es el
lado que escucha: un SYN del remoto, o el SYN+ACK del dispositivo. Un puerto en el que el dispositivo respondió a un SYN sigue siendo su
puerto de servicio también para paquetes posteriores, así que un cliente detrás de NAT de operador que llega a RDP en 3389 desde el puerto de
origen 20417 genera un solo flujo en 3389, no uno por puerto de origen (verificado con pruebas). UDP no tiene protocolo de enlace: un servicio
UDP que un dispositivo aloja en 1024..32767, alcanzado desde un puerto de cliente inferior a 32768, se sigue registrando en el puerto del
cliente, y lo mismo una conexión TCP cuyo protocolo de enlace DENIS no vio en un puerto en el que no ha visto responder al dispositivo (el
puerto de túnel propio de un dispositivo nunca se toma). GRE y ESP se reconocen **por su número de protocolo IP**, que fija el tipo.
WireGuard, OpenVPN e IKE (IPsec), y desde la 4.10.0 L2TP (su petición de conexión de control) y PPTP (su petición o respuesta de conexión de
control), se reconocen **por el contenido** de sus primeros paquetes, en cualquier puerto (4.10.0: el registro de flujo lleva el protocolo que
DENIS reconoció, vea [protocolos de conexión](connection-protocols.md)); un túnel WireGuard en UDP 443 es un túnel. Una coincidencia por
contenido puntúa 55 / 70, como un túnel por número de protocolo IP. Un punto débil, dicho claramente: el mensaje de datos de WireGuard (tipo 4)
se reconoce por cuatro bytes y una regla de longitud (documentado, desde la 4.8.0), así que otro protocolo cuyos paquetes empiecen por
`04 00 00 00` con una longitud múltiplo de 16 se tomaría por WireGuard en cualquier puerto y generaría esta alerta con 55 / 70 (no medido en
tráfico real; ninguna de las capturas públicas del corpus lo hace). Cualquier otra coincidencia es **solo por su puerto**, una conjetura por el
puerto. El resumen de la alerta, su primer motivo y cada línea de evidencia dicen cuál, para cada tipo («WireGuard (by content)», «WireGuard
(by port, content not seen)», «IPsec (by IP protocol number)»; una coincidencia de puerto cuyos primeros paquetes se leyeron y no coinciden
con ningún protocolo que DENIS conozca dice «by port, the content matches no protocol DENIS knows»), y el campo `tunnel_basis` lo da por túnel
(`content`, `protocol_number` o `port`), con `basis` (el más fuerte), `content_seen` y `recognition` (una entrada por tipo; `protocol_why` dice
por qué no se vio el contenido) al lado. Un tipo visto de dos maneras en una ventana recibe el nombre del más fuerte (contenido, luego número de
protocolo, luego puerto) en los tres lugares, incluida su línea de evidencia; la evidencia tiene una línea por tipo, en un orden fijo, así que el
mismo tráfico da siempre el mismo texto. Cuando DENIS leyó los primeros paquetes en un puerto de túnel y dicen que no es ese túnel, **no se
genera ninguna alerta** ni se aprende nada: otro protocolo reconocido en cualquier puerto de túnel, primeros paquetes que no coinciden con nada en
el puerto de WireGuard (todos los paquetes de WireGuard estándar son reconocibles), en el UDP 1701 de L2TP (4.10.1: en su puerto se
reconocen todos los mensajes de L2TP versión 2, y de la versión 3 sobre UDP, también en mitad de un túnel), o en TCP 1194 de OpenVPN o TCP 1723 de PPTP tras un protocolo
de enlace visto. Esto vale cuando el registro es de una sola conexión (un solo puerto de cliente y, desde la 4.10.1, sin una segunda conexión abierta desde él); con varias en la misma ventana, o de un agente que no lo dice, la alerta
queda como conjetura por el puerto, redactada «by port, perhaps not every connection was read» (`partly_read`). Solo WireGuard estándar: una
variante que escribe en los tres bytes reservados que siguen al tipo (mejor estimación: Cloudflare WARP lo hace) o usa otras longitudes de
protocolo de enlace no coincide, así que en UDP 51820 no genera nada; DENIS no puede distinguir esa variante de otro tráfico. Un mensaje DNS bien formado nunca se toma por un túnel, sea cual sea su id de transacción (4.10.1;
antes, una consulta corriente podía generar por casualidad «OpenVPN (by content)»); un protocolo de enlace real de OpenVPN o WireGuard en el puerto 53 sigue siéndolo. Un flujo de datos
OpenVPN en UDP 1194 y ESP dentro de UDP 4500 no son reconocibles, así que allí «no coincide» sigue
siendo una conjetura por el puerto. «No coincide» cuenta solo cuando el programa que leyó los paquetes lleva la firma: un agente anterior a la
4.10.0 no tiene firma de L2TP ni de PPTP (uno de la 4.10.0 solo conoce el primer mensaje de L2TP), así que su «no coincide» en 1723 o 1701 es una conjetura por el puerto (actualice los agentes). Un tipo visto
solo por el puerto puntúa 40 en lugar de 55 (todos los tipos desde la 4.10.0; antes solo OpenVPN).

*Aprendizaje:* cada dispositivo aprende los tipos de túnel que usa: en silencio mientras el sitio aprende y durante un periodo de aprendizaje
después de que estas reglas vean por primera vez los flujos del sitio. Después, el primer uso de un tipo por un dispositivo se comunica una vez y
se aprende. Una conjetura por el puerto se aprende aparte (4.10.0): un uso posterior del tipo visto por contenido o número de protocolo se sigue
comunicando una vez, con «earlier seen as a port guess» en su primer motivo. *Puntuación:* 55 (media), 40 (baja) cuando todos los tipos nuevos de
la alerta son conjeturas por el puerto; +15 (70, alta; 55, media, para una conjetura por el puerto) para un servidor, NAS, aparato IoT,
dispositivo industrial o un dispositivo que usted colocó en nivel Purdue 3 o inferior. El extra de 15 usa lo que DENIS sabe del dispositivo cuando
se juzga la ventana con el túnel nuevo: un dispositivo visto por primera vez, cuyo tipo aún no se conoce, puntúa 55, y DENIS suele averiguar el
tipo de un dispositivo nuevo un poco después de sus primeras tramas. Cuando el tipo se conoce después de generarse la alerta (en las 24 horas
siguientes, sea cual sea el enfriamiento), la **gravedad de esa alerta se eleva** a la que habría tenido de haberse conocido el tipo primero: una
vez, nunca se rebaja, solo mientras la alerta está abierta (sin confirmar), con la línea de motivo «+15 it is a server, IoT or industrial device
...» añadida y una entrada «raised» en el historial de la alerta (actor `system`; nombra al dispositivo por su id interno, no por su dirección de
hardware; verificado con pruebas internas del proceso). Todo lector que saca alertas de DENIS sigue también estas entradas (4.9.0; verificado con
pruebas internas del proceso): un canal cuya puntuación mínima (o *solo importantes*) dejó fuera la alerta a 55 la recibe una vez a 70, a un canal
que ya envió la alerta no se le vuelve a avisar, y las copias de OpenObserve, SIEM/syslog y MSP reciben un registro de actualización con la nueva
gravedad y puntuación (vea [alertas](alerting.md) y [exportación](export.md)). La gravedad elevada está también en la consola, la API y el
historial de la alerta. Las alertas en espera se guardan en memoria, así que un reinicio en esas 24 horas las olvida. Un dispositivo con el perfil
de silencio **personal** (los teléfonos abren IPsec para las llamadas por Wi-Fi) se registra en el flujo silencioso. Un límite (documentado, sin
cambios en la 4.9.0): cuando la puntuación sin el extra de 15 está por debajo de la puntuación mínima, no se registra nada, el tipo se aprende
igualmente y nada espera al tipo de dispositivo, así que un tipo conocido más tarde no trae una alerta. Con los valores predeterminados esto no
ocurre (55, o 40 para una conjetura por el puerto, frente al mínimo de 30); sí ocurre con un peso rebajado o un mínimo elevado, por ejemplo peso
0.5 (28 sin tipo frente a 35 con tipo) o un mínimo entre 55 y 70.
*Enfriamiento:* una alerta por dispositivo y hora; un tipo visto por primera vez durante esa hora se comunica después de ella. No está en la lista
de reglas que nunca se silencian; puede pausarse por sobrecarga. Use `--rule-weight vpn_tunnel_start=<weight>`.
*Falso positivo típico:* un portátil con una VPN de empresa nueva. *Investigar:* pregunte a quien cuida el dispositivo; elimine el programa o la
configuración que abrió el túnel si nadie lo hizo a propósito.

### `anonymizer_contact`: se ha contactado un relé de salida de Tor *(necesita `--flows` y la lista de salidas de Tor)*
Un dispositivo habla con una dirección de **la lista de nodos de salida del proyecto Tor** (*Ajustes* → **Datos** → **Fuentes de listas de
amenazas**). Tor es una cuestión de política, no una prueba de software malicioso: alguien puede estar eludiendo el filtrado web, o un programa
puede estar ocultando adónde habla. **Hasta la 4.3 estas coincidencias eran alertas `threat_list_match` (85, alta, nunca silenciada).**

*Puntuación:* 50 (media), +10 si el dispositivo envió 100 kB o más en una ventana; se juzga desde el primer día, como la lista de amenazas. Una
dirección que además esté en otra lista sigue siendo un `threat_list_match`. *Enfriamiento:* una alerta por dispositivo cada seis horas, que
nombra hasta cinco relés (un cliente Tor, y un servicio público visitado a través de Tor, tocan muchos). No está en la lista de reglas que nunca se
silencian; puede pausarse por sobrecarga. Use `--rule-weight anonymizer_contact=<weight>` (`1.7` devuelve los antiguos 85).
*Al actualizar:* hasta que dé a esta regla un peso, una puntuación mínima o una excepción propios, se le aplican los que guardó para
`threat_list_match`, así que una instalación que había bajado las coincidencias de Tor o exceptuado un dispositivo lo conserva.
*Falso positivo típico:* un dispositivo que ofrece un servicio público que visitan usuarios de Tor. *Investigar:* si Tor está permitido en el
dispositivo; si no, elimínelo y bloquee Tor en el cortafuegos.

### `admin_spread`: sesiones de administración que se extienden a muchos dispositivos *(necesita contabilidad este-oeste o un puerto espejo)*
Un dispositivo abre sesiones de administración remota (SSH, Telnet, RDP, VNC, WinRM, ADB y SMB) hacia muchos dispositivos distintos en un día,
más de lo que nunca había hecho. `lan_scan` juzga dos minutos; los operadores de ransomware y las oleadas al estilo PsExec se mueven lo bastante
despacio para colarse por debajo y son visibles a lo largo de un día. La misma evidencia de protocolo de enlace que `iot_initiates_admin` (solo
conexiones cuyo iniciador demostró la captura); IPv4 e IPv6.

*Cuándo se dispara:* el recuento del día (día UTC) de **dispositivos distintos con protocolos que no sean SMB llega a 5**, o **a 10 contando
SMB** (compartir archivos es corriente para los clientes; una oleada SMB toca muchos dispositivos deprisa), **y** supera en más de una cuarta
parte el mayor recuento de los 13 días anteriores (un dispositivo que siempre administra otros 20 necesita más de 25).
*Aprendizaje:* los recuentos diarios se registran en silencio mientras el sitio aprende y durante un periodo de aprendizaje después de que estas
reglas vean por primera vez datos este-oeste del sitio, y siempre después; antes no se juzga nada. Un día que se disparó se registra como
cualquier otro: mañana el mismo comportamiento es la nueva normalidad. Solo se almacenan los días que llegaron a 5 (un byte por día, 14 días, en
la línea base del dispositivo); los pares del día se guardan solo en memoria (como máximo 160 por dispositivo, 4.000 dispositivos).
*Límite:* un dispositivo que administró 128 o más dispositivos en uno de los 13 días anteriores no se juzga, porque el
conjunto del día termina antes de que se alcance un cuarto más (antes de la 4.10.1 esto empezaba en 32).
*Puntuación:* 60 (media); +10 con 20 dispositivos o más; 20 menos para un servidor, hipervisor, NAS, cabina de almacenamiento o máquina virtual, o
un dispositivo etiquetado como `admin-workstation`, `monitoring` o `backup` (las herramientas de despliegue, copia de seguridad y supervisión
hacen esto por diseño). *Enfriamiento:* una alerta por dispositivo cada 24 horas. No está en la lista de reglas que nunca se silencian; puede
pausarse por sobrecarga. Use `--rule-weight admin_spread=<weight>`. *Falso positivo típico:* un despliegue de software desde una estación de
trabajo. *Investigar:* pregunte a quien use el dispositivo; si nadie puede explicarlo, aíslelo y revise los dispositivos a los que llegó
(nombrados en la alerta).

### `new_admin_listener`: un dispositivo empieza a ofrecer administración remota *(necesita contabilidad este-oeste o un puerto espejo)*
Una cámara, impresora, televisor, aparato de hogar inteligente o dispositivo industrial de campo (PLC, RTU, variador, sensor, controlador de
seguridad o de edificio, robot y similares) empieza a **servir** SSH, Telnet, SMB, RDP, VNC, WinRM o ADB a otros dispositivos: una puerta trasera, o un acceso remoto que alguien
activó. El dispositivo tiene que haber respondido con datos en una conexión cuyo iniciador demostró el protocolo de enlace, así que una conexión a
un puerto cerrado que solo obtuvo un reinicio nunca cuenta. Los teléfonos y tabletas (las aplicaciones de gestión de archivos comparten archivos)
y los ordenadores, servidores y NAS (servir es su trabajo) no se juzgan. IPv4 e IPv6.

*Aprendizaje:* los protocolos que sirve un dispositivo se aprenden (un bit cada uno, en su línea base) en silencio mientras el sitio aprende y
durante un periodo de aprendizaje después de ver por primera vez datos este-oeste; después, la primera aparición de un protocolo se comunica y se
aprende (se retira cuando la alerta se pierde). *Puntuación:* 55 (media); +10 para un dispositivo industrial de campo; +10 para Telnet
(contraseñas en texto claro). *Enfriamiento:* una alerta por dispositivo cada 24 horas, archivada bajo el dispositivo que sirve. No está en la
lista de reglas que nunca se silencian; puede pausarse por sobrecarga. Use `--rule-weight new_admin_listener=<weight>`. *Falso positivo típico:*
una impresora cuyo escaneo a carpeta o administración web se activó a propósito. *Investigar:* quién abrió la conexión (nombrado en la alerta) y
si se cambiaron la configuración o el firmware del dispositivo.

### `daily_upload_new_owner`: una gran subida diaria a un proveedor nuevo *(necesita `--flows`)*
Un dispositivo que no es un servidor envía **500 MB o más en un día** a un proveedor (el propietario de la dirección: su sistema autónomo; en su
defecto, su dominio; en su defecto, su red) que no había usado antes. El `volume_anomaly` de 5 minutos nunca ve los datos que salen gota a gota
en ventanas pequeñas; la suma de todas ellas a lo largo de un día sí. El proveedor es el que la pasada de flujos ya resolvió (no se consulta dos
veces). IPv4 e IPv6.

*Qué proveedores:* uno público que el dispositivo no tenga establecido (primer contacto hace menos de seis horas, o sin usar en 30 días, y no
permitido para el perfil del dispositivo ni con *Permitir este proveedor*). Un total diario empieza en la primera ventana de al menos 8 kB hacia
un proveedor así y dura 24 horas; sigue contando cuando entretanto el proveedor se establece. Un dispositivo que aún está en su propio periodo de
aprendizaje no se juzga. *Qué dispositivos:* todos salvo servidores, hipervisores, almacenamiento, NAS, infraestructura de red (router,
cortafuegos, punto de acceso, pasarela VPN y similares), el host de DENIS y la puerta de enlace predeterminada.
*Puntuación:* 60 (media); +10 a partir de 2 GB; +10 para un dispositivo IoT o industrial; 10 menos para un dispositivo del perfil de silencio
personal. *Enfriamiento:* una alerta por dispositivo y proveedor cada 24 horas. Los totales del día están en memoria (como máximo 20.000 pares
(dispositivo, proveedor); un reinicio olvida el día hasta ese momento). No está en la lista de reglas que nunca se silencian; puede pausarse por
sobrecarga. Use `--rule-weight daily_upload_new_owner=<weight>`. *Falso positivo típico:* una copia de seguridad o sincronización en la nube
nueva; *Permitir este proveedor* en la alerta lo resuelve. *Investigar:* pregunte al usuario del dispositivo; busque el programa que lo hace.

### `gateway_changed`: la puerta de enlace predeterminada ha cambiado *(no necesita nada más)*
La dirección de hardware de la puerta de enlace predeterminada cambió, definitivamente y sin disputa. `arp_conflict` y la retención de una hora del
inventario impiden que un suplantador tome la dirección de la puerta de enlace mientras el router real está vivo; un router que lleva **desaparecido
más de una hora** entrega la dirección en silencio, y también un atacante que esperó a que pasara ese tiempo o que primero sacó al router de la red.
Hasta la 4.3 nada avisaba a nadie.

*Evidencia y qué se deja fuera:* el inventario genera una señal `gateway_changed` cuando una reclamación sin disputa de la dirección de la puerta de
enlace le quita la marca de puerta de enlace a un dispositivo que la tenía, habiéndose visto al titular anterior en los últimos 14 días y callado
desde hace más de una hora. No se comunica nada cuando alguna de las dos direcciones de hardware es la dirección de un router virtual (VRRP, HSRP,
GLBP), cuando alguno de los dos dispositivos no está en el registro o están en sitios distintos, o cuando el DHCP les dice a los clientes que usen
una dirección de router completamente distinta (la dirección por la que enruta el recolector puede no ser entonces la puerta de enlace de la red). La
marca se mueve como siempre; esto solo dice que ocurrió. *Puntuación:* 65 (media); +10 cuando las ofertas DHCP nombran esta dirección como router
(al menos 3 ofertas); +10 cuando el dispositivo nuevo no es un equipo de red; 15 menos para el mismo prefijo de fabricante que el anterior (una
sustitución por un equivalente). *Enfriamiento:* una alerta por dispositivo nuevo cada 7 días, archivada bajo el dispositivo nuevo. **Nunca se
silencia ni se pausa.** Use `--rule-weight gateway_changed=<weight>`. *IPv6:* esta es la puerta de enlace predeterminada IPv4; el router IPv6 lo
cubren `rogue_ra` (un router nuevo) y el conflicto de direcciones IPv6 (un aspirante a su dirección). *Falso positivo típico:* usted sustituyó el
router. *Investigar:* localice el puerto de switch o el punto de acceso del dispositivo nuevo; desconéctelo si no es suyo.

### `rogue_dhcpv6`: un servidor DHCPv6 nuevo *(opcional, `--ipv6`)*
El gemelo DHCPv6 de `rogue_dhcp`, para el ataque **mitm6**: un dispositivo responde a peticiones DHCPv6 (Advertise o Reply desde el puerto UDP 547)
y entrega a cada ordenador Windows el servidor DNS de un atacante, y luego retransmite los inicios de sesión. Un dispositivo que no era servidor
DHCPv6 durante el periodo de aprendizaje empieza a hacerlo. *Aprendizaje:* los servidores vistos mientras el sitio aprende son los normales, se
guardan por sitio (`dhcpv6_servers`) y se recuerdan entre reinicios; uno nuevo después se comunica una vez y se aprende (se retira cuando la alerta
se pierde). Donde mejor funciona es en un sitio sin ningún servidor DHCPv6: se comunica el primero que aparezca. Del paquete solo se lee el hecho de
que el emisor actúa como servidor; nada de lo que diga sobre un cliente se aprende nunca (una Reply falsificada plantaría una dirección en una
víctima). *Puntuación:* 75 (alta); 30 menos para la puerta de enlace predeterminada (un router que acaba de activar DHCPv6). **Nunca se silencia ni
se pausa.** Use `--rule-weight rogue_dhcpv6=<weight>`. *Investigar:* la MAC y el puerto del switch en la alerta; bloquee las respuestas DHCPv6 desde
los puertos que no deban tener un servidor (DHCPv6 guard en switches gestionados), o desactive IPv6 en los ordenadores que no lo necesiten.

### `lifecycle_device_seen`: un dispositivo perdido, robado o retirado está en la red *(no necesita nada más)*
Se ve en la red un dispositivo que usted marcó como **perdido**, **robado** o **retirado** en el registro (el estado del panel del dispositivo).
Hasta la 4.3 aquello era solo un *hallazgo* (`lost_device_online`, `retired_device_online`, encontrado cuando alguien abría la página); un portátil
robado que se une al Wi-Fi es el momento de actuar, así que ahora es una alerta. Los hallazgos se mantienen: enumeran el estado hasta que se
resuelve. *Evidencia:* el registro y la presencia, no hace falta tráfico. El detector mantiene el pequeño conjunto de dispositivos marcados
(reconstruido a partir del registro como máximo una vez por minuto: una edición se ve en un minuto) y, en su ciclo de 5 segundos, mira los
dispositivos marcados entre los que el registro de cambios dice que se han escrito (un dispositivo que el inventario volcó porque se vio), y de
inmediato un dispositivo que acaba de marcarse. Un dispositivo se considera **visto** cuando su última vez vista está dentro de los últimos 15
minutos y es posterior a la última consulta del registro antes de que usted lo marcara, así que un dispositivo marcado justo después de irse se comunica cuando
vuelve; una edición en la consola de un dispositivo marcado no es un avistamiento. Una interfaz fusionada se juzga por el estado
del dispositivo al que pertenece: la alerta se archiva bajo la interfaz que se vio y lo dice. *Aprendizaje:* ninguno, se juzga desde el primer minuto. *Puntuación:* 70 (alta) para perdido
y robado, 45 para retirado. *Enfriamiento:* una alerta por dispositivo cada 24 horas (perdido, robado) o cada 7 días (retirado), con el propietario y
la ubicación del registro. Un dispositivo perdido o robado **nunca se silencia** y la regla **nunca se pausa**; una alerta de un dispositivo retirado
se puede bajar o silenciar como cualquier otra. Use `--rule-weight lifecycle_device_seen=<weight>`.
*Investigar:* si está perdido o robado, averigüe dónde está conectado, bloquéelo en el switch o en el punto de acceso y cambie las contraseñas y
claves que contenía; si está retirado, desconéctelo y bórrelo o cambie su estado.

### `mac_flood`: una avalancha de nuevas direcciones de hardware *(no necesita nada más)*
*Añadida en la 4.4. Recomendada: activada en una instalación nueva; en una instalación actualizada llega desactivada hasta que usted la active (página
de Reglas, la marca «Nueva en la 4.4.0»).*

**Qué detecta.** Más de 200 direcciones de hardware (MAC) nuevas que aparecen en una fuente de captura en un minuto. Una herramienta como macof
hace esto para llenar la tabla de direcciones de un switch: el switch envía entonces cada trama por todos los puertos, y el atacante puede leer
tráfico que nunca iba dirigido a él. **Qué necesita.** Nada más que la propia captura: el inventario ya crea un dispositivo por cada dirección nueva
(como máximo 2.000 por minuto). **Qué no hace.** No ve el puerto del switch (la captura no sabe por qué puerto llegó una trama): el recuento es por
fuente de captura, así que en un puerto espejo que lleva un switch entero cuenta el switch entero. Menos de 200 en un minuto no es una avalancha: 150
teléfonos que se unen al Wi-Fi de un local en diez minutos no los comunica esta regla (`new_device_burst` cuenta esa historia). Calla mientras el
sitio aprende, así que una primera sincronización de cientos de dispositivos no genera nada, y solo cuentan los dispositivos creados en los dos
últimos minutos.
*Puntuación:* 70 (alta). *Enfriamiento:* una alerta por sitio y fuente de captura por hora, archivada bajo el dispositivo que cruzó el límite; la
alerta dice cuántas direcciones nuevas habían aparecido. **Nunca se silencia ni se pausa**: ninguna decisión «Esto es normal» ni perfil de silencio
la oculta, y la protección contra sobrecarga nunca la pausa (desactivar la regla o bajar su peso sigue siendo decisión suya; un laboratorio que
arranca cientos de máquinas virtuales a la vez debería hacerlo).
Use `--rule-weight mac_flood=<weight>`. *Falso positivo típico:* un gran grupo de dispositivos que se une a la vez (se enciende un laboratorio o un
sitio, un host de máquinas virtuales que arranca cientos de invitados). *Investigar:* busque en su switch el puerto con más direcciones aprendidas,
desconecte el dispositivo que hay detrás y active la seguridad de puertos (un límite de direcciones aprendidas por puerto).

### `hostname_clone`: dos dispositivos reclaman un mismo nombre *(no necesita nada más)*
*Añadida en la 4.4. No recomendada de forma predeterminada (puede dispararse en un ordenador con dos adaptadores de red): en una instalación
actualizada llega desactivada, y en una nueva también está desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un dispositivo nuevo anuncia, por DHCP, DHCPv6 o mDNS, el mismo nombre de host que un dispositivo que ya está en la red, y ambos
tienen direcciones de hardware de fabricante (administradas globalmente). Alguien que copia el nombre de una máquina para hacerse pasar por ella
(para capturar conexiones destinadas a un servidor de archivos o una impresora), o una máquina clonada y no renombrada, se ve así.
**Qué necesita.** Nada más que la captura: el inventario anota los nombres que anuncian los dispositivos y pone uno en cola cada vez que cambia el
nombre de un dispositivo. **Qué no hace.** No juzga direcciones privadas (aleatorias), máquinas virtuales (el rango de direcciones de un
hipervisor, o los tipos máquina virtual e hipervisor, donde los clones son normales), equipos de red (un switch usa un solo nombre en todos los
puertos), un nombre predeterminado con el que salen de fábrica muchos dispositivos (`localhost`, `raspberrypi`, `android`, ...) ni un par de
dispositivos que exista desde hace más de tres días o desde el periodo de aprendizaje: un par que la red aprendió sigue aprendido, también después de
un reinicio. El nombre se compara por su primera etiqueta, así que `PC-01.corp.example` y `pc-01.local` son el mismo nombre.
El dispositivo establecido debe haberse visto en la última hora, y las últimas apariciones de los dos deben estar separadas por menos de 15 minutos
(las dos reclamaciones son a la vez: dos adaptadores usados en ventanas que no se solaparon no cuentan). No ve las reclamaciones de los
dispositivos cuyo nombre nunca cambia después de un reinicio hasta que lo vuelven a anunciar (la siguiente renovación de concesión).
*Puntuación:* 45; 15 más cuando el dispositivo establecido es un servidor, un NAS, una impresora o está calificado como alto o crítico.
*Enfriamiento:* una alerta por dispositivo más reciente y nombre cada 7 días, archivada bajo el dispositivo más reciente. No es de las que nunca se
silencian; la protección contra sobrecarga puede pausarla. Use `--rule-weight hostname_clone=<weight>`. *Falsa alarma conocida:* un portátil en
una base (cable) y con Wi-Fi a la vez anuncia un solo nombre desde dos direcciones de hardware de fabricante y parece exactamente un clon cuando el
segundo adaptador entró en el registro en los últimos tres días: márquelo con «Esto es normal». *Investigar:* compare las dos direcciones de
hardware y los puertos de switch; pregunte a quien tenga el nombre original.

### `rogue_network_device`: un switch, router o punto de acceso nuevo *(no necesita nada más; los switches añadidos por SNMP muestran el puerto)*
*Añadida en la 4.4. No recomendada de forma predeterminada (los switches de mesa y los puntos de acceso son comunes): en una instalación actualizada
llega desactivada, y en una nueva también está desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un dispositivo que anuncia capacidad de puente, router o punto de acceso inalámbrico (LLDP o CDP) aparece donde se esperaba un
dispositivo final: alguien ha conectado un switch de mesa o un router barato, o un punto de acceso, que puede puentear su red con una no
gestionada o externa. **Qué necesita.** Nada más para la primera clase de evidencia: la propia captura, donde se vean las tramas LLDP y CDP (un
puerto espejo o el segmento del ordenador de DENIS). Para la segunda, switches añadidos para consulta SNMP (Red,
Equipos): un vecino LLDP
nuevo en un puerto de un switch consultado. **Qué no hace.** No juzga un switch que siempre ha estado allí (la evidencia de captura se aplica solo a
un dispositivo que entró en el registro después del periodo de aprendizaje y en los últimos tres días), un enlace ascendente a otro de sus switches,
un puerto hacia la raíz de spanning tree, un miembro de agregación de enlaces, un troncal o un puerto de gestión, un teléfono (normalmente lleva un
PC conectado; un teléfono de mesa que anuncia puente junto con teléfono, como hacen los de Cisco y Polycom, es un teléfono con puerto de PC, no un
switch, salvo que además anuncie capacidad de router o de punto de acceso) ni un host final.
Un switch seguido durante menos que el periodo de aprendizaje no se juzga (su primera consulta enumera todos los vecinos). **Alerta o solo
registro.** Genera alerta en un puerto que usted marcó como **vigilado** (página de Switches) o cuando el dispositivo anuncia capacidad de
**router**; en caso contrario, la alerta se almacena con gravedad *info* y aparece en el registro de eventos, no en la lista de alertas. Un vecino
en un puerto no vigilado no recibe una entrada propia en el registro: cuando no está en el registro, la alerta se archiva bajo el propio
dispositivo del switch con la dirección de hardware del vecino en ella y `filed_under_switch` en sus detalles, y la consola no ofrece ninguna acción desde ella
(cuando el switch tampoco está en el registro, el registro lo dice).
*Puntuación:* 55; 15 más en un puerto vigilado; 10 más por capacidad de router; 10 más cuando antes se aprendieron dispositivos finales en ese
puerto. *Enfriamiento:* una alerta por dispositivo (captura) o chasis (switch) cada 7 días; un registro que no generó alerta tiene sus propios 7 días y no retiene una alerta posterior. No es de las que nunca se silencian; la protección
contra sobrecarga puede pausarla. Use `--rule-weight rogue_network_device=<weight>`. *Falso positivo típico:* un switch de mesa o punto de acceso
aprobado.
*Investigar:* el puerto de la alerta; qué está conectado; desconéctelo si no es suyo.

### `dynamic_dns_first_use`: un nombre de DNS dinámico usado por primera vez *(necesita DNS pasivo)*
*Añadida en la 4.4. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada, y en una nueva también está
desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un servidor, NAS, hipervisor, máquina virtual, dispositivo industrial o estación de trabajo consulta por primera vez un nombre
bajo un servicio de DNS dinámico (`my-box.duckdns.org`). El DNS dinámico permite a cualquiera dar un nombre gratuito a una dirección cambiante; es
un lugar habitual para servidores de control de software malicioso y puertas traseras de acceso remoto, y un servidor de empresa rara vez lo
necesita.
**Qué necesita.** DNS pasivo (Ajustes, Captura, Interfaz de red, Avanzado). **La lista.** Los proveedores proceden de una lista que se entrega con
DENIS (`data/ddns_suffixes.json`: un pequeño archivo versionado con `version`, `updated` y `suffixes`; unos 120 proveedores conocidos, actualizado en
cada versión y, solo si usted lo activa, automáticamente entre ellas: vea [Actualizar las listas incluidas](#actualizar-las-listas-incluidas);
evidencia: *mejor estimación*, no está completa). Coincide un nombre *bajo* un sufijo listado; el sitio propio del proveedor no, y tampoco sus
**hosts de servicio** (4.6.0): la comprobación de «cuál es mi dirección» y los servidores de actualización que un NAS o un router consultan como
cliente del proveedor (`checkip.dyndns.org`, `members.dyndns.org`, `dynupdate.no-ip.com`, `www.duckdns.org`, `api.dynu.com` y 17 más, la clave
`service_hosts` del mismo archivo, como máximo 64; cada uno está nombrado en la documentación propia del proveedor o, marcado como *mejor
estimación* en el origen, en un cliente de actualización muy usado). Una consulta cuyo nombre de pregunta o destino CNAME sea un host así no se
comunica ni se aprende; un nombre suyo bajo el proveedor (`my-box.dyndns.org`) sí. Una lista descargada entre versiones no puede quitar estos hosts:
los que venían se mantienen. La alerta se genera una vez por dispositivo: el uso de DNS dinámico por el dispositivo se aprende con su línea base, que
se guarda entre reinicios, así que el mismo dispositivo que consulta el mismo nombre cada noche es una alerta, no una por noche (comprobado en la
4.8.0 con 15 noches y un reinicio cada noche). Los nombres que un fabricante de NAS da a sus propios dispositivos (`synology.me`,
`myqnapcloud.com`) no están en la lista. **Qué no hace.** No juzga cámaras, impresoras, televisores ni otros dispositivos IoT, teléfonos,
ordenadores con dirección privada, ni un dispositivo que resuelve nombres para otros (un servidor DNS local: sus consultas son las de sus
clientes). Un dispositivo que usó DNS dinámico mientras la red aprendía (los primeros `learning_secs` después de que el DNS pasivo llegara por
primera vez a DENIS) lo ha aprendido: el primer uso posterior se comunica una vez y se aprende. Lo que aprendió un dispositivo se guarda con su
línea base y se conserva tras un reinicio (antes de la 4.6.0, un dispositivo cuyo único dato aprendido era su uso de DNS dinámico lo perdía en cada
reinicio, y su siguiente uso se comunicaba de nuevo). Como máximo se juzgan 16 dispositivos por ventana de 10 segundos (un dispositivo que resuelve
un nombre así lo vuelve a hacer en minutos, así que los demás llegan después); un dispositivo que no se juzga por su tipo se recuerda durante una
hora para que no cueste nada. *Puntuación:* 45; 15 más en un servidor, un NAS o un dispositivo industrial.
*Enfriamiento:* una alerta por dispositivo (el primer uso es el único). No es de las que nunca se silencian; la protección contra sobrecarga puede
pausarla. Use `--rule-weight dynamic_dns_first_use=<weight>`. *Falso positivo típico:* un nombre de acceso remoto que alguien configuró a
propósito.
*Investigar:* qué del dispositivo pidió el nombre; bloquéelo en su servidor DNS si no se quiere.

### `new_domain_for_server`: un dispositivo tranquilo consulta un dominio nuevo *(necesita DNS pasivo)*
*Añadida en la 4.4. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada, y en una nueva también está
desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un dispositivo tranquilo (un servidor, NAS, hipervisor, máquina virtual, servidor de almacenamiento o de base de datos, o un
dispositivo industrial) consulta un dominio registrado (`vendor.co.uk`, no `update.vendor.co.uk`) que ningún dispositivo del sitio había
consultado antes. Esos dispositivos hablan con los mismos pocos servicios durante años; un nombre nuevo para todo el sitio es el aspecto que tiene,
desde el DNS, la primera llamada de un software malicioso o el primer paso de una transferencia de datos. **Qué necesita.** DNS pasivo. **Cómo sabe
qué es nuevo.** DENIS mantiene un conjunto acotado (40.000) de los dominios registrados que ha consultado cualquier dispositivo; todo lo que se
consultó mientras la red aprendía está en él. El conjunto vive en memoria, así que después de un reinicio un candidato se comprueba primero contra
los nombres de DNS pasivo registrados en la base de datos (unas pocas comprobaciones por ventana): un dominio que el sitio ya había resuelto nunca
se comunica. **Qué no hace.** No juzga un dispositivo que consultó muchos dominios nuevos mientras la red aprendía (más de 24: un servidor de
correo, un rastreador: es «parlanchín» y nunca se juzga), un dispositivo más reciente en el registro que el periodo de aprendizaje, un dispositivo
que resuelve nombres para otros, nombres solo locales (`.local`, `.lan`, `.arpa`), nombres de DNS dinámico (tienen su propia regla) ni consultas
fallidas. Los sufijos de país como `co.uk` y `or.jp` proceden de una lista incluida de los más comunes; bajo un sufijo que no está en ella, y en
una plataforma en la nube donde cada cliente tiene un nombre bajo un mismo dominio (`amazonaws.com`, `azurewebsites.net`), todo el sufijo cuenta como un solo dominio. **Fuentes de hora (4.6.2).** A un dispositivo que toma la hora del NTP Pool (`pool.ntp.org`, también las zonas de fabricante como
`0.synology.pool.ntp.org`) se le entrega cada vez un servidor voluntario distinto, y algunos dispositivos consultan después el nombre propio de ese
servidor (a menudo un nombre inverso de un proveedor de internet o de un alojamiento de aficionados), que es nuevo para el sitio cada vez. Un nombre
así no se juzga cuando el dispositivo habla NTP (el puerto UDP 123 está entre los puertos que se aprendió que usa, a partir del análisis de
tráfico) y una de las direcciones del nombre es una que el mismo dispositivo recibió para un nombre del pool en las últimas 24 horas, de un
resolutor que también responde a otros dispositivos del sitio (visto en el tráfico DNS del sitio). Tampoco se añade al conjunto de dominios
conocidos. Los propios nombres del pool se juzgan como antes, un dispositivo que no habla NTP se juzga como antes, y también un dominio nuevo de un
dispositivo NTP en una dirección que ninguna respuesta del pool dio. Después de reiniciar DENIS, las respuestas del pool se olvidan hasta que el
dispositivo vuelve a consultar un nombre del pool (*mejor estimación:* los clientes NTP lo hacen al elegir un servidor nuevo). Encontrado en un NAS
Synology (*verificado:* el nombre consultado era un miembro del NTP Pool). *Puntuación:* 45; 10 más en un dispositivo industrial. *Enfriamiento:*
una alerta por dispositivo cada 24 horas; a partir de entonces el dominio es conocido. No es de las que nunca se silencian; la protección contra
sobrecarga puede pausarla. Use `--rule-weight new_domain_for_server=<weight>`. *Falso positivo típico:* un proveedor de software o un servicio en
la nube añadido a un servidor. *Investigar:* qué se ejecuta en el dispositivo que pueda haberlo pedido; consulte el dominio (quién lo registró y
cuándo).

### `upload_to_file_share`: una gran subida a un servicio de intercambio de archivos *(necesita `--flows` y DNS pasivo)*
*Añadida en la 4.4. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada, y en una nueva también está
desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un dispositivo envía 50 MB o más en un día a un servicio público de intercambio de archivos (Dropbox, WeTransfer, Mega y otros):
la forma en que se sacan datos a mano o con software malicioso. **Qué necesita.** Análisis de tráfico (`--flows`) para el volumen y DNS pasivo para
el servicio. **Cómo encuentra el servicio.** Las propias respuestas DNS del dispositivo nombran la dirección (los tres últimos nombres que se le
dijeron para cada dirección), y el nombre se comprueba contra una lista que se entrega con DENIS (`data/file_share_domains.json`: un pequeño archivo
versionado con `version`, `updated` y `domains`; unos 45 servicios, actualizado en cada versión y, si usted lo activa, automáticamente entre ellas;
evidencia: *mejor estimación*, no está completa; las grandes suites ofimáticas no están en ella). Un flujo a una dirección que el dispositivo nunca
consultó no tiene nombre y no se juzga; no se almacena nada nuevo para unirlos. **Qué no hace.** No juzga servidores, hipervisores,
almacenamiento, NAS ni equipos de red, el host de DENIS ni la puerta de enlace predeterminada, ni un dispositivo que envió 50 MB o más en un día a
un servicio así mientras la red aprendía (un usuario habitual), ni nada mientras el sitio aprende. El total diario (24 horas desde el primer
registro) vive en la misma tabla acotada que `daily_upload_new_owner`. *Puntuación:* 45; 10 más a partir de 500 MB; 15 más en un dispositivo IoT o
industrial. *Enfriamiento:* una alerta por dispositivo y servicio cada 24 horas. No es de las que nunca se silencian; la protección contra
sobrecarga puede pausarla. Use `--rule-weight upload_to_file_share=<weight>`. *Falso positivo típico:* un archivo grande compartido con un
cliente. *Investigar:* pregunte al usuario del dispositivo qué se compartió.

### `inbound_new_country`: un puerto de administración alcanzado desde un país nuevo *(necesita `--flows` en el enlace a internet)*
*Añadida en la 4.4. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada, y en una nueva también está
desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un ordenador de un país que no se ha conectado al dispositivo en 180 días (la lista de 30 días muestra los países habituales)
completa un protocolo de enlace con un puerto de inicio de sesión, de administración remota o de VPN que un dispositivo ofrece a internet (los
puertos de `inbound_bruteforce`): así se ven las credenciales robadas de VPN o de escritorio remoto cuando se usan desde el extranjero. **De dónde
sale el país.** De la caché de enriquecimiento de direcciones que la consola ya rellena; la regla solo lee esa caché y **no hace ninguna consulta
propia**. Una dirección que la caché no puede situar (o sin caché) no se juzga ni se aprende. Se leen como máximo 64 pares (dispositivo, dirección)
distintos por ventana. **Aprendizaje.** Cada dispositivo guarda hasta 6 países con el día en que se vieron por última vez (en su línea base, así que
un reinicio no olvida nada); cada avistamiento actualiza el día, y un país no visto en 30 días sale de esa lista. Detrás hay una memoria más larga
de hasta 8 códigos de país con el día en que se vieron por última vez (180 días): un país que salió de los seis (ruido de escáneres de muchos
países) o que vuelve tras una pausa no es nuevo mientras esté en la memoria larga, y un dispositivo cuya lista de seis países ha caducado no se
trata como una exposición nueva mientras la memoria larga contenga algo. Una red cuyo país ya se conoce no cuesta más lecturas de la caché de
direcciones, así que las direcciones de escáneres conocidas no pueden agotar las 64 lecturas que permite una ventana. Se aprenden en silencio
mientras el sitio aprende, y siempre para un dispositivo que aún no tiene ningún país (una exposición nueva es asunto de `inbound_from_public`).
Después, el primer avistamiento de un país se comunica y se aprende (se retira cuando la alerta se pierde). Los puertos permitidos con «Permitir
este proveedor» están exentos. *Puntuación:* 60. *Enfriamiento:* una alerta por dispositivo y país cada 24 horas. No es de las que nunca se
silencian; la protección contra sobrecarga puede pausarla. Use `--rule-weight inbound_new_country=<weight>`. *Falso positivo típico:* un compañero
de viaje. *Investigar:* quién se supone que usa el servicio; el registro de inicios de sesión de la cuenta.

### `slow_scan`: un escaneo lento de la red interna *(necesita contabilidad este-oeste o un puerto espejo)*
*Añadida en la 4.4. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada, y en una nueva también está
desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un dispositivo abre conexiones TCP a 50 o más dispositivos distintos en un día UTC, cuando en los últimos 14 días nunca había
llegado a más de 10: la versión lenta de un escaneo que `lan_scan` (dos minutos) no ve. **Qué necesita.** Contabilidad este-oeste o un puerto
espejo; solo cuentan las conexiones cuyo iniciador demostró el protocolo de enlace TCP. **Cómo cuenta.** Por origen y día, un conjunto de hasta
64 huellas de 16 bits de los pares (exacto por debajo de 64, «64 o más» por encima), en memoria, como máximo 4.000 orígenes. El primer día en que un
dispositivo llega a 11 pares se escribe en su línea base (dos bytes); un dispositivo con un día así entre los 14 anteriores es activo por
naturaleza y no se juzga, así que una herramienta de descubrimiento que se ejecutó mientras la red aprendía queda aprendida, y un dispositivo que
escanea cada día se comunica una vez. **Qué no hace.** No juzga servidores, hipervisores, almacenamiento, NAS, máquinas virtuales, equipos de red,
el host de DENIS, la puerta de enlace predeterminada ni dispositivos etiquetados como `admin-workstation`, `monitoring` o `backup` (cada omisión se
registra en «por qué no alertó» como tipo excluido), ni nada mientras el sitio aprende. *Puntuación:* 55; 10 más con 64 dispositivos o más; 10 más
en un dispositivo IoT o industrial. *Enfriamiento:* una alerta por dispositivo cada 24 horas. No es de las que nunca se silencian; la protección
contra sobrecarga puede pausarla. Use `--rule-weight slow_scan=<weight>`. *Falso positivo típico:* una herramienta nueva de inventario o de copia
de seguridad.
*Investigar:* qué se ejecuta en el dispositivo.

### `cleartext_admin_use`: se ha usado un protocolo de administración sin cifrar *(necesita contabilidad este-oeste o un puerto espejo)*
*Añadida en la 4.4. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada, y en una nueva también está
desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un dispositivo abre una sesión de Telnet (23), FTP (21), rlogin/rsh/rexec (512 a 514) o VNC (5900 a 5903) hacia otro dispositivo,
y el servidor responde con datos, por primera vez desde que se aprendió la red. Estos protocolos envían contraseñas y datos sin cifrar. Los puertos
no distinguen VNC sin cifrar de VNC sobre un canal cifrado, así que la regla dice «VNC» y nunca afirma que se viera una contraseña.
**Aprendizaje.** Cuál de los cuatro usó un dispositivo como cliente se aprende por dispositivo (un bit cada uno, en su línea base), en silencio
mientras el sitio aprende; después, el primer uso de un protocolo se comunica y se aprende (se retira cuando la alerta se pierde). Una conexión a la
que el servidor no respondió, o cuyo cliente no demostró el protocolo de enlace, no es un uso. *Puntuación:* 40; 10 menos cuando el cliente es un
servidor o un dispositivo IoT o industrial, o el servidor es industrial (los equipos antiguos se gestionan así: se puntúa menos, no se omite).
*Enfriamiento:* una alerta por dispositivo y protocolo cada 24 horas. No es de las que nunca se silencian; la protección contra sobrecarga puede
pausarla. Use `--rule-weight cleartext_admin_use=<weight>`. *Falso positivo típico:* un dispositivo antiguo que solo habla Telnet. *Investigar:* el
programa que abrió la conexión; pase a SSH, SFTP o un VNC cifrado cuando sea posible.

### `protocol_on_unusual_port`: un servicio conocido en un puerto inusual *(necesita `--flows`)*
*Añadida en la 4.8. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada (la marca «Nueva en la 4.8.0» en la
página de Reglas).*

**Qué detecta.** Un flujo cuyo protocolo DENIS reconoció **por contenido** como SSH, RDP, SMB, Telnet, FTP, MSSQL, Kerberos, LDAP o NFS, en un
puerto que no es el habitual de ese protocolo: SSH en 2222, RDP en 4489, Telnet en 2323. Los puertos habituales son los registrados
(documentado): SSH 22 y 830, RDP 3389, SMB 445 y 139, Telnet 23, FTP 21, MSSQL 1433, Kerberos 88 y 464, LDAP 389 y 3268, NFS 2049. El puerto es el
puerto de servicio del flujo, el menor de sus dos puertos, o el del remoto, o el del dispositivo cuando el protocolo de enlace TCP muestra que el
dispositivo escucha en él (vea `vpn_tunnel_start`), así que una conexión entre dos puertos altos sin protocolo de enlace visto nombra uno de ellos.
NFS en un puerto inferior a 1024 nunca se juzga: un cliente NFS de Linux enlaza de forma predeterminada un puerto de origen reservado (`resvport`,
documentado en nfs(5)), así que ese puerto es muy probablemente el del propio cliente, y el registro de flujo no conserva el otro (por tanto, un
servidor NFS en otro puerto reservado no se comunica). **Aprendizaje.** Cada dispositivo aprende, por protocolo (un bit cada uno, en su línea
base), que se vio en un puerto inusual: en silencio mientras el sitio aprende y durante un periodo de aprendizaje después de que estas reglas vean
por primera vez sus flujos. Después, la primera vez que se ve un protocolo en un puerto inusual de un dispositivo se comunica una vez y se aprende
(se retira cuando la alerta se pierde); no se vuelve a comunicar para ese dispositivo y protocolo, sea cual sea el puerto. *Puntuación:* 35 (baja);
+10 cuando el otro extremo está en internet; +10 en un servidor, NAS, dispositivo industrial o un dispositivo de nivel Purdue 3 o inferior; como
máximo 55 (media).
*Enfriamiento:* una alerta por dispositivo y hora; un protocolo visto por primera vez durante esa hora se comunica después de ella. No es de las
que nunca se silencian; la protección contra sobrecarga puede pausarla. Use `--rule-weight protocol_on_unusual_port=<weight>`. La alerta nombra el
dispositivo, el protocolo, el puerto y el habitual, el otro extremo, el sentido como bytes en cada dirección, y dice «recognised by content».
*Falso positivo típico:* un servicio que un administrador movió a propósito, y un servidor de base de datos con una instancia con nombre (MSSQL
elige su propio puerto); la primera vez es la única alerta. *Investigar:* el programa del dispositivo que escucha o se conecta en ese puerto.

### `cleartext_protocol_in_use`: un protocolo sin cifrar en uso *(necesita `--flows`)*
*Añadida en la 4.8. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada.*

**Qué detecta.** Un flujo reconocido **por contenido** como Telnet, FTP, POP3, IMAP o SMTP: sesiones que empiezan en claro, así que cualquiera en
el camino puede leer un nombre, una contraseña o un correo. Es un hallazgo por dispositivo, no una alerta por flujo: DENIS guarda, por dispositivo y
protocolo, un pequeño recuento (el número de ventanas de flujo, la primera y la última vez, y una dirección y un puerto de ejemplo, como máximo
20.000 recuentos en todo el sitio; se descartan primero los más antiguos), y una alerta por dispositivo cada 24 horas da todos los protocolos en
claro que usó el dispositivo desde su última alerta; el recuento vuelve entonces a empezar. El recuento está en memoria: después de un reinicio
empieza de nuevo. Se cuenta mientras el sitio aprende, pero no se genera nada hasta que termina el periodo de aprendizaje. *Puntuación:* 35 (baja);
+10 cuando una sesión fue con una dirección de internet; 5 menos en un dispositivo industrial o IoT (los equipos antiguos suelen limitarse a estos
protocolos; se puntúa menos, no se oculta); como máximo 45. **SMTP solo** puntúa 15 (25 con una dirección de internet), por debajo de la puntuación
mínima de 30 (cambiado en la 4.8.0): el correo entre servidores en el puerto 25 y el envío en el 587 empiezan en claro y normalmente se cifran con
STARTTLS, que DENIS no puede ver, así que un servidor de correo o una impresora que envía escaneos por correo recibiría de otro modo una alerta
cada día. SMTP se sigue contando en el recuento y se nombra, con su número, en la alerta cuando el dispositivo usó además otro protocolo en claro;
un administrador que baje la puntuación mínima vuelve a ver SMTP solo. *Enfriamiento:* 24 horas por dispositivo. No es de las que nunca se
silencian; la protección contra sobrecarga puede pausarla. Use `--rule-weight cleartext_protocol_in_use=<weight>`.
**Lo que no puede decir.** «Sin TLS» significa que el *comienzo* de la sesión fue en claro: un flujo que DENIS reconoció como FTP, POP3, IMAP o
SMTP empezó con el saludo propio de ese protocolo, no con un hello de TLS. Una sesión que se cifra después (STARTTLS, AUTH TLS) se ve igual al
principio, y DENIS no puede ver el cambio; la alerta lo dice. **Queda fuera por ahora:** SNMP v1 y v2c con una comunidad en claro: el registro de
flujo lleva el protocolo, no la versión de SNMP, así que aún no se puede distinguir una sesión v3 de una comunidad en claro. *Falso positivo
típico:* un servidor de correo que siempre cifra con STARTTLS, y un dispositivo antiguo que solo habla Telnet. *Investigar:* el programa que abrió
la conexión; pase a SSH, SFTP o la forma cifrada de los protocolos de correo.
La regla `cleartext_admin_use` es la regla más antigua para Telnet, FTP, rlogin y VNC **entre dos dispositivos locales**, por puerto; las dos no
leen el mismo tráfico.

### `risky_protocol_to_internet`: un protocolo arriesgado con internet *(necesita `--flows`)*
*Añadida en la 4.8. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada.*

**Qué detecta.** Un flujo reconocido **por contenido** como SMB, NFS, MSSQL, Kerberos, LDAP, RDP, SSH, Telnet o SNMP entre un dispositivo y una
dirección pública. Los cinco primeros están hechos para la red local y no deberían cruzar internet; RDP y SSH son protocolos de administración que
la gente sí usa desde fuera, así que puntúan menos. **NTP** solo se juzga para un dispositivo industrial o un dispositivo de nivel Purdue 3 o
inferior, cuya hora debería venir de dentro; el NTP de una estación de trabajo es normal y nunca se juzga.
**Aprendizaje.** Solo la primera vez por dispositivo y protocolo (un bit cada uno, en la línea base), que se aprende en silencio mientras el sitio
aprende; después, el primer uso se comunica y se aprende (se retira cuando la alerta se pierde); una alerta por dispositivo cada seis horas nombra
todos los protocolos nuevos. *Puntuación:* 50 para SMB, NFS, MSSQL, Kerberos, LDAP, Telnet y SNMP; 40 para RDP y SSH; 45 para NTP de un
dispositivo industrial; +10 en un servidor, NAS, dispositivo industrial o un dispositivo de nivel Purdue 3 o inferior; como máximo 60 (media). Un
dispositivo con el perfil de silencio **personal** que solo usó SSH o RDP se registra en el flujo silencioso y no genera alerta. No es de las que
nunca se silencian; la protección contra sobrecarga puede pausarla. Use `--rule-weight risky_protocol_to_internet=<weight>`.
**SNMP entre DENIS y los equipos que gestiona nunca es un hallazgo.** El dispositivo es el host de DENIS (su consultor), o el otro extremo es la
dirección de un switch de su lista SNMP (*Ajustes* → switches, con o sin puerto). Cuando no se puede leer esa lista, un flujo SNMP no se juzga en
ese momento (no se puede saber; nunca «no gestionado»). **Lo que el registro no puede decir:** qué lado abrió la conexión. Un cliente de internet que
llega a un servicio que usted expuso a propósito se ve igual que el dispositivo conectando hacia fuera, así que esta regla puede nombrar una vez un
servidor SSH o RDP expuesto; `inbound_from_public` es la regla para el lado entrante. **Queda fuera por ahora:** DNS
(reconocido por el contenido desde la 4.11.0, pero no se juzga) y el NTP de dispositivos que no sean industriales:
ninguna señal clara dice qué otros
dispositivos no deberían usar los servidores de hora o de nombres de internet, y la regla no adivina.
*Falso positivo típico:* una persona que trabaja en remoto por RDP o SSH, un proveedor que gestiona un dispositivo. *Investigar:* si la conexión
está prevista; si no, cierre el puerto en el cortafuegos y examine el dispositivo.

### `syslog_login_failures`: fallos de inicio de sesión comunicados por syslog *(necesita la entrada syslog; Experimental)*
*Añadida en la 4.8. Recomendada: no hace nada hasta que se active la entrada syslog y el dispositivo figure como emisor.*

**Qué detecta.** Al menos 10 fallos de inicio de sesión (`syslog_login_failures_count`, como máximo 64) que los reconocedores de la entrada syslog leyeron de un
dispositivo en 5 minutos (`syslog_login_failures_window_min`), según la hora de recepción de DENIS. *Puntuación:* 55 (media); 75 (alta) cuando se
comunica un inicio de sesión correcto desde una de las direcciones remotas que fallaban dentro de la ventana (la alerta lo dice): antes de él hubo al menos 3
fallos de esa misma dirección o, cuando ninguna dirección falló 3 veces, tantos como la más activa, o (4.10.1)
un fallo desde ella cuando el nombre que inició sesión es uno que también habían probado otras direcciones. Una línea «message repeated N times»
cuenta como N fallos, como máximo tantos como necesite la alerta.
*Enfriamiento:* 30 minutos por dispositivo. Un inicio de sesión correcto desde una de las direcciones que fallaban, comunicado después de la
alerta media y todavía dentro de la ventana de los fallos, genera una vez la alerta alta (`follows_earlier_alert: true`), incluso dentro del
enfriamiento. La evidencia contiene los id de los mensajes (como máximo 20), el recuento, la primera y la última hora de recepción, las
direcciones remotas (como máximo 8), cuántos nombres de usuario (`user_count`; los nombres en sí nunca van a una alerta, sus líneas los muestran,
ocultos a los tokens, al técnico del MSP y a los roles por debajo del ajuste, como en RADIUS accounting), el transporte y la entrada del emisor, y
`reported: true`. **Comunicado, no observado:** el emisor lo afirmó y DENIS no lo vio, así que una línea falsificada o errónea puede generarla;
**nunca es origen de una acción automática** (las respuestas de regla, la aplicación automática y Autopilot la rechazan con el código
`reported_evidence`; nunca da a un incidente confianza alta, así que nunca «actúe ahora», sea cual sea su peso), sea cual sea el transporte,
incluido un certificado de cliente. Una persona puede actuar a mano desde la alerta. Nunca por un solo inicio de sesión fallido, una línea no
reconocida, la gravedad syslog o una línea no vinculada a ningún dispositivo.

### `syslog_config_change`: un cambio de configuración comunicado por syslog *(necesita la entrada syslog; Experimental)*
*Añadida en la 4.8. No recomendada de forma predeterminada: se retiene hasta que un administrador la acepta (los trabajos de configuración suelen
estar previstos).*

**Qué detecta.** Un cambio de configuración que los reconocedores de la entrada syslog leyeron de un dispositivo (`CONFIG_I` de Cisco IOS y la
línea de comando registrada, MikroTik, FortiGate). *Puntuación:* 35 (baja). *Enfriamiento:* 30 minutos por dispositivo. La alerta dice «un usuario
con nombre» y por qué vía cuando la línea lo dice, nunca el nombre (sus líneas lo muestran, con la misma regla) y nunca el comando (no se
almacena). Comunicado, no observado, y nunca origen de una acción automática, como arriba.

### `ai_service_first_use`: un servicio de IA usado por primera vez *(necesita DNS pasivo o la captura de nombres de servidor)*
*Añadida en la 4.8. No recomendada de forma predeterminada: qué dispositivo usa qué servicio de IA es una vigilancia de las personas en el trabajo,
así que la regla se retiene en una actualización y está desactivada en una instalación nueva hasta que un administrador la acepte. Vea
[Visibilidad de la IA](ai-visibility.md).*

**Qué detecta.** Un dispositivo consulta un nombre de un servicio de IA de la [lista de servicios de IA](ai-visibility.md#el-catálogo)
(ChatGPT, Claude, Gemini, las API de IA y otros), o lo envía como nombre de servidor TLS cuando la captura de nombres en el cable está activada.
Solo cuentan las filas de la lista que llevan únicamente IA: un nombre compartido con otros usos (`ai_only: false`, como el host común de una
suite) nunca se toma como uso de IA; añada una fila propia si quiere que se juzgue un nombre así. El host de DENIS nunca se juzga, ni tampoco las
consultas de un servidor DNS local (son las de sus clientes). **Lo que ocurre depende de su política de servicios de IA** (por servicio, y
opcionalmente por sitio, `PUT /api/ai-services/policy`):

| Decisión | Qué hace la regla | Puntuación |
|---|---|---|
| **Permitido** | se cuenta (se aprende), nunca se comunica | ninguna |
| **No permitido** | se comunica una vez por dispositivo y servicio y día, en cada día de uso, también mientras el sitio aprende | 55 (media) |
| **Sin revisar** (la predeterminada) | se aprende en silencio mientras el sitio aprende (y durante el tiempo de aprendizaje después de que el DNS pasivo o los nombres en el cable se vieran por primera vez); después, el primer uso por dispositivo se comunica una vez y se aprende | 40 (baja) |

*Enfriamiento:* 24 horas por dispositivo y servicio. El dispositivo conserva como máximo 32 servicios aprendidos (el más antiguo sale primero).
**Evidencia:** el dispositivo, el servicio con su proveedor y su tipo, los nombres vistos (como máximo cinco), cómo se vio cada uno (*nombre de la
respuesta DNS del propio dispositivo*, *nombre de servidor TLS*), la primera y la última vez y el recuento, los bytes enviados hoy al servicio
cuando `upload_to_ai_service` los contó, la decisión y el sitio, y lo que DENIS no puede ver. **No se pone ningún nombre de usuario** en la
alerta: las alertas llegan a los tokens de API y al técnico del MSP, a quienes el ajuste de identidad no deja ver los nombres; la ventana del
dispositivo muestra el usuario según ese ajuste. No es de las que nunca se silencian; la protección contra sobrecarga puede pausarla. Use
`--rule-weight ai_service_first_use=<weight>`.
*Falso positivo típico:* ninguno en el sentido habitual: el uso es real; la cuestión es si está aprobado. *Investigar:* pregunte al usuario del
dispositivo; marque el servicio como Permitido o No permitido en la política.

### `upload_to_ai_service`: una gran subida a un servicio de IA *(necesita `--flows` y DNS pasivo)*
*Añadida en la 4.8. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada.*

**Qué detecta.** Un dispositivo envía **20 MB** o más (`ai_upload_mb`) en un día a un servicio de IA de la
[lista de servicios de IA](ai-visibility.md). El servicio se encuentra como en `upload_to_file_share`: las propias respuestas de DNS pasivo del
dispositivo nombran la dirección a la que fue el flujo, y ese nombre está en la lista (las filas con `ai_only: false` nunca cuentan). Un flujo a
una dirección que el dispositivo nunca consultó no se juzga. Cuando la misma dirección sirve varios nombres, decide el **nombre más reciente** que
se le dijo al dispositivo para la dirección: si no es un servicio de IA (por ejemplo `www.googleapis.com` después de
`generativelanguage.googleapis.com`), los bytes no se cuentan para el servicio de IA; si lo es, los bytes pueden pertenecer todavía a otro sitio
que el dispositivo también usó (mejor estimación; la alerta muestra los nombres). El día dura 24 horas desde el primer registro contado, en la
misma tabla diaria acotada que `daily_upload_new_owner`. **Su política de servicios de IA:** un servicio marcado como **Permitido** solo se
comunica a partir del umbral mayor, **200 MB** (`ai_upload_big_mb`), porque un servicio de chat aprobado sigue sin ser motivo para enviarle
cientos de megabytes; ponga `quiet_allowed_uploads` en la política para no comunicar nunca las subidas a servicios permitidos. Los umbrales son
una **mejor estimación**: mida el uso normal de su red y cámbielos. **Qué dispositivos:** los mismos que `daily_upload_new_owner` (ni
servidores, hipervisores, almacenamiento, NAS, equipos de red, el host de DENIS ni la puerta de enlace predeterminada; un servidor que llama a un
servicio de IA es de `ai_service_from_unusual_device`). **Aprendizaje:** un dispositivo que envió el umbral o más a un servicio de IA mientras el
sitio aprendía es un usuario habitual intensivo y esta regla no lo juzga, **salvo** en un servicio que su política marca como **No permitido**:
ese se juzga siempre, para todo dispositivo y también mientras el sitio aprende (4.10.1). *Puntuación:* 45 (baja); +10 a partir de 200 MB; +10 para un servicio
marcado como No permitido; +15 en un dispositivo IoT o industrial. *Enfriamiento:* 24 horas por dispositivo y servicio. La alerta da el servicio,
los bytes, cuándo empezó el día, el umbral, los nombres y lo que DENIS no puede ver (qué se envió). No es de las que nunca se silencian; la
protección contra sobrecarga puede pausarla. Use `--rule-weight upload_to_ai_service=<weight>`.
*Falso positivo típico:* una persona que sube un documento largo o una grabación con un fin aprobado. *Investigar:* pregunte qué se subió.

### `ai_service_from_unusual_device`: un servicio de IA usado por un servidor o un dispositivo industrial *(necesita DNS pasivo o la captura de nombres de servidor)*
*Añadida en la 4.8. Recomendada: juzga dispositivos, no personas, y es poco frecuente.*

**Qué detecta.** Un dispositivo de un tipo que rara vez tiene motivo para llamar a un servicio de IA usa uno: un servidor, servidor de base de
datos, hipervisor, sistema de almacenamiento o NAS, una cámara, una impresora, un dispositivo industrial o un dispositivo que usted colocó en
nivel Purdue 3 o inferior. El software malicioso ha usado servicios de IA como canal de órdenes (un modelo de IA al que se le pide que escriba las
siguientes órdenes; un servicio de asistente de IA usado para pasar mensajes). Los mismos nombres y exclusiones que `ai_service_first_use`.
**Aprendizaje:** por dispositivo y servicio, se aprende en silencio mientras el sitio aprende (una integración que ya estaba no se comunica);
después, el primer uso se comunica una vez y se aprende (como máximo 32 servicios por dispositivo). **Su política de servicios de IA no la
silencia:** Permitido es una decisión sobre personas que usan un servicio, no sobre un servidor o un controlador que lo llama. Mientras esta regla
funciona, `ai_service_first_use` le deja a ella un servicio sin revisar de un dispositivo así (una alerta, no dos). *Puntuación:* 60 (media); +15
(alta) para un dispositivo industrial o un dispositivo de nivel Purdue 3 o inferior. **Nunca en silencio para los dispositivos industriales:**
«Esto es normal» y los perfiles de silencio nunca la ocultan allí. *Enfriamiento:* 24 horas por dispositivo y servicio. Use
`--rule-weight ai_service_from_unusual_device=<weight>`.
**Un proxy web explícito (4.9, mejor estimación, mida en un sitio real).** Una dirección que presentó **20 o más nombres de servidor TLS distintos
en 10 minutos** (contados desde el primer nombre hasta el último, ambos incluidos) se toma por un proxy web explícito durante la hora siguiente:
envía los ClientHello de sus usuarios, así que los nombres son de ellos. Para una dirección así la alerta se genera como antes, una vez por nombre
de servicio de IA (no una vez por usuario), y lo dice: `explicit_proxy: true` en los detalles y «looks like an explicit web proxy» en el resumen;
la puntuación no cambia. El recuento se guarda solo en memoria (como máximo 2.000 direcciones de 20 nombres cada una, unos 0,5 MB), así que un
reinicio cuenta de nuevo, y una dirección ya comunicada sigue aprendida. Solo cuentan los nombres de servidor TLS (una consulta DNS de un
resolutor local queda excluida por su propia regla).
*Falso positivo típico:* una función de producto que usted aprobó (un servidor de documentos que resume, una cámara con un asistente en la nube).
*Investigar:* qué programa del dispositivo hizo la conexión.

### `bittorrent_use`: se usa BitTorrent en la red *(necesita `--flows`)*
*Añadida en la 4.11. Desactivada, también en una instalación nueva, hasta que usted la active en Reglas.*

**Qué ve.** Un flujo entre un dispositivo y una dirección de internet cuyos primeros paquetes son BitTorrent: el
saludo entre pares, un mensaje de la DHT o la primera solicitud a un tracker UDP ([cómo se
reconoce](connection-protocols.md#bittorrent-4110)). Solo cuenta el contenido, en cualquier puerto; un número de
puerto habitual de BitTorrent por sí solo nunca la genera. El propio dispositivo debe haber enviado BitTorrent: el
saludo de un extraño no cuenta, tampoco cuando le respondió el TCP del dispositivo o el mensaje de error de un
servidor web. La página Tráfico muestra igualmente una conexión así como BitTorrent. Un agente debe estar en la 4.11.0
para decir quién lo envió.

**Qué no puede ver.** El BitTorrent cifrado, que la mayoría de los programas usan entre pares cuando pueden, parece
bytes aleatorios y nunca se adivina. La DHT y los trackers no van cifrados, así que un programa que los usa se suele
ver igualmente (mejor estimación). Que no haya alerta no significa que nadie use BitTorrent. El tráfico entre dos de
sus propios dispositivos no se juzga.

**Alerta.** Una por dispositivo en 24 horas, sea cual sea el número de pares, también tras un reinicio de DENIS.
*Puntuación:* 40 (bajo). No aprende nada. «Esto es normal» la silencia para un dispositivo, y el disyuntor puede
pausarla. Use `--rule-weight bittorrent_use=<weight>`.

**Ninguna acción automática.** Si BitTorrent está permitido es cuestión de las normas de su casa. Ninguna respuesta de
regla y ningún nivel de Autopilot actúa por esta alerta (el rechazo tiene el código `house_rule`), sea cual sea su
peso, y nunca pasa a formar parte de un incidente. Una persona puede seguir usando *Responder* en el dispositivo.

*Falso positivo típico:* un programa que usa BitTorrent para sus propias descargas (imágenes de Linux, algunos juegos
y actualizadores). *Investigar:* qué programa es y si sus normas lo permiten.

### `quiet_target_touched`: una solicitud de un objetivo silencioso *(Experimental)*
*Añadida en la 4.11. No recomendada de forma predeterminada: queda retenida hasta que un administrador la acepta, y no
hace nada antes de que alguien active los objetivos silenciosos y nombre uno.*

[Objetivos silenciosos](quiet-targets.md) explica toda la función.

**Qué detecta.** Usted nombra una dirección que ningún dispositivo tiene, o un puerto de un dispositivo que nada
debería usar. DENIS no responde nada ni cambia nada por ello; se da cuenta de una solicitud. Se pueden ver tres cosas:
se **preguntó** por la dirección (una solicitud ARP o una solicitud de vecino IPv6, 40, bajo), se **intentó** una
conexión al puerto (50, medio), se **aceptó** una conexión al puerto (60, medio). La puntuación nunca llega a alto,
sea cual sea el peso que dé a la regla. *Enfriamiento:* como máximo cinco alertas por objetivo y hora, una por
remitente, y como máximo veinte por hora en total; las demás solicitudes se cuentan. **Quién la envió no se sabe con
certeza:** una dirección de remitente la puede poner quien envía la trama, así que la alerta dice qué dispositivo
nombró la solicitud, nunca que lo hizo ese dispositivo. Por eso **nunca es origen de una acción automática** (las
respuestas de regla y Autopilot la rechazan con el código `unattributed_evidence`), y nunca es miembro de un
incidente: un incidente del mismo dispositivo la muestra en *También visto*, no cambia la calificación, y cerrar el
incidente no cierra la alerta. Aun así se avisa de ella enseguida: un canal que solo envía alertas importantes la
envía. Use `--rule-weight quiet_target_touched=<weight>`. *Falso positivo típico:* una herramienta de inventario o
supervisión que busca dispositivos, o una dirección mal escrita. *Investigar:* qué hacía el dispositivo nombrado en
ese momento y de qué puerto de switch vino la solicitud.

### `llmnr_nbns_responder`: un dispositivo responde consultas de nombres que no son suyos *(necesita `--flows`; solo IPv4; Experimental)*
*Añadida en la 4.4. Recomendada: en una instalación actualizada llega desactivada con la marca «Nueva en la 4.4.0» y usted la activa con su
interruptor; una instalación nueva la tiene activada.*

**Qué detecta.** Un dispositivo responde a consultas de nombres LLMNR (UDP 5355) o del servicio de nombres NetBIOS (UDP 137) de cinco o más
nombres distintos en cinco minutos, ninguno de ellos suyo. Los ordenadores Windows que no pueden resolver un nombre por DNS preguntan a todo el
enlace y creen la primera respuesta; una herramienta como Responder contesta todas las preguntas con su propia dirección, así que el ordenador que
pregunta le envía su nombre de usuario y el hash de su contraseña. Un ordenador de verdad responde solo por sí mismo. **Qué necesita.** Análisis
de tráfico (`--flows`) en un enlace que transporte las consultas (un puerto espejo, o el propio segmento); una captura de descubrimiento simple no
ve estos puertos. Solo IPv4: la forma IPv6 de LLMNR (`ff02::1:3`) no se lee. **Cómo funciona.** El hilo de captura lee solo la *respuesta* de una
consulta de nombres y el nombre por el que responde (no se guarda ninguna dirección ni carga útil) y conserva como máximo 32 nombres por
dispositivo cada 5 segundos; el inventario lo pone en cola como una reclamación cuando cambia el nombre. El detector guarda, por cada dispositivo
que responde, hasta 8 huellas de los nombres respondidos en la ventana de 5 minutos, como máximo 4.000 dispositivos. Los nombres con los que el
dispositivo está registrado no cuentan. **Qué no hace.** No juzga el host de DENIS, los dispositivos tipificados como controlador de dominio,
servidor DNS, servidor DHCP o servidor WINS (un servidor de nombres responde por diseño), un dispositivo que ya respondía por esa cantidad de
nombres mientras el sitio aprendía (registrado en su línea base), ni nada mientras el sitio aprende (cada omisión se registra en «por qué no
alertó»). *Puntuación:* 75; 10 más cuando entre los nombres está `wpad` o `isatap`.
*Enfriamiento:* una alerta por dispositivo cada 24 horas. **Nunca se silencia ni se pausa**: solo desactivar la regla la oculta, y un dispositivo
que deba responder por muchos nombres (un servidor WINS) se trata dándole el tipo «WINS server». Use `--rule-weight llmnr_nbns_responder=<weight>`.
*Falso positivo típico:* un WINS o un servidor de archivos antiguo que responde por muchos nombres y no estaba en la red mientras DENIS aprendía;
dele el tipo «WINS server» o use «Esto es normal». *Investigar:* el dispositivo de la alerta: desconéctelo, busque el programa, luego cambie las
contraseñas de los usuarios activos en las últimas horas y desactive la resolución de nombres LLMNR y NetBIOS en sus ordenadores (directiva de
grupo). *Evidencia:* los formatos de mensaje están documentados (RFC 4795, RFC 1002); los paquetes de la herramienta Responder se reprodujeron a
partir de su comportamiento publicado, no capturados de una herramienta en ejecución (mejor estimación).

### `ot_time_source_changed`: un dispositivo industrial toma la hora de una fuente nueva *(necesita contabilidad este-oeste, `--flows` o el decodificador IEC 104; Experimental)*
*Añadida en la 4.4. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada, y en una nueva también está
desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Un dispositivo industrial (tipificado como tal, o reconocido por su fabricante y sus protocolos) toma la hora de una fuente que no
usaba antes. Un reloj desplazado rompe la correlación de los registros y el sentido de los registros de secuencia de eventos. **Evidencia.** Tres
tipos: un intercambio NTP (puerto UDP 123) entre el dispositivo y otro dispositivo en los registros este-oeste (la fuente es el otro dispositivo;
qué lado preguntó es una conjetura a partir de los puertos, porque UDP no tiene protocolo de enlace, así que la regla juzga el lado cliente del
registro cuando ese lado es industrial: mejor estimación); un flujo NTP del dispositivo a una dirección fuera de su red (IPv4, una fuente por /24;
el NTP Pool es una sola fuente, responda el servidor que responda, cuando DENIS vio en las últimas 24 horas la consulta del nombre del pool
por el dispositivo; si no, cada /24 nueva es una fuente nueva; a partir de los registros de flujo); y un
comando de sincronización de reloj IEC 60870-5-104 (tipo 103) hacia una estación remota (la estación controladora que lo envió es la fuente).
**Aprendizaje.** Por dispositivo, hasta cuatro huellas de fuente (4 bytes cada una) en su línea base, aprendidas en silencio mientras el sitio
aprende y durante el periodo de gracia del decodificador del protocolo; un dispositivo sin ninguna fuente aprendida aprende también después la
primera en silencio, porque no hay con qué comparar. Después, una fuente que no está en la lista se comunica y se aprende (se retira cuando la
alerta se pierde); una quinta fuente expulsa la que lleva más tiempo sin usarse. *Puntuación:* 45; 15 más para una fuente fuera de su red; 10 más para un dispositivo
calificado como alto o crítico. *Enfriamiento:* una alerta por dispositivo cada 24 horas. Por debajo de la puntuación mínima (un periodo de
aprendizaje reiniciado), la fuente nueva se aprende y se comunica una sola vez, así que se almacena como evento informativo, sin enfriamiento. No
es de las que nunca se silencian; la protección contra sobrecarga puede pausarla con la inclusión industrial. Use
`--rule-weight ot_time_source_changed=<weight>`. *Falso positivo típico:* un servidor de hora sustituido o un maestro SCADA nuevo. *Investigar:*
quién cambió el servidor de hora; mantenga la fuente de hora en su propia red.

### `ot_register_range`: una escritura Modbus fuera de los registros habituales *(necesita los decodificadores industriales; Experimental)*
*Añadida en la 4.4. No recomendada de forma predeterminada: en una instalación actualizada llega desactivada, y en una nueva también está
desactivada (la marca «Nueva en la 4.4.0» en la página de Reglas).*

**Qué detecta.** Una petición de escritura Modbus/TCP se dirige a registros en los que la ruta (cliente, servidor, puerto) nunca escribió mientras
DENIS la aprendía. **Qué cambió en el decodificador.** El decodificador Modbus lee ahora la dirección inicial y el número de una petición de
escritura (funciones 5, 6, 15, 16, 22 y 23), y la ventana de conversación los lleva como máximo como cuatro intervalos fusionados (un campo de
clasificación del registro de conversación; no se guarda nada más de la petición, y una lectura no lleva ninguno). **Aprendizaje.** Por ruta, hasta
cuatro intervalos (16 bytes) en memoria y en el almacén de ajustes (hasta 10.000 rutas; cuando el mapa está lleno, la ruta que lleva más tiempo
inactiva sale pasado un día; si no, no se sigue una ruta nueva y el rechazo se cuenta), fusionados en silencio mientras la ruta no está madura. Una
ruta que nunca escribió mientras el sitio aprendía aprende su primer intervalo en silencio (una ruta de solo lectura que empieza a escribir es de
`ot_write_escalation`). Una escritura que se solapa con un intervalo aprendido está dentro, aunque se salga de él; un intervalo que no cabía se
fusionó con su vecino más cercano, lo que solo puede ocultar una escritura. El intervalo se aprende cuando se genera la alerta (se retira cuando la
alerta se pierde). *Puntuación:* 55; 10 más cuando la escritura está 100 registros o más más allá del aprendido más cercano; 10 más cuando quien
escribe no es una estación de ingeniería o de operador. *Enfriamiento:* una alerta por ruta cada 24 horas. No es de las que nunca se silencian;
la protección contra sobrecarga puede pausarla con la inclusión industrial. Use `--rule-weight ot_register_range=<weight>`. Solo Modbus: aquí las
bobinas y los registros comparten un mismo espacio de números, y otros protocolos direccionan la memoria de formas que necesitan sus propios
lectores. *Falso positivo típico:* una consigna nueva tras un cambio de programa.
*Investigar:* pregunte al integrador; mire los valores del controlador.

### Sus propias reglas: reglas de TI y reglas de OT

Además de las reglas integradas, los administradores escriben **sus propias reglas** en la página de Reglas, en la única tarjeta **Sus reglas**
(la primera de la página, con un solo menú **+ Nueva regla**; cuando aún no hay ninguna, ofrece las plantillas comunes; cada regla lleva una marca
*regla de TI*, *regla de OT* o *Varias condiciones*, y se guarda **activada** salvo que la desactive con **La regla está activada** en el
editor). Hay dos tipos. Una **regla de TI** (id `it_watch`) vigila cuándo un dispositivo habla con una dirección fuera de sus redes. Una
**regla de OT** (id `ot_command_watch`) vigila comandos industriales como parada, arranque o escritura. (Antes de la 4.1 se llamaban vigilancias
de red y vigilancias de comandos OT. Solo cambiaron las palabras: los id, los ajustes, los campos de la API y lo que se envía a otras
herramientas son iguales, y una alerta generada antes de la actualización conserva su redacción antigua.)

**+ Nueva regla IT**, **+ Nueva regla OT** y el menú **+ Nueva regla** abren un mismo cuadro de diálogo, que también edita una regla guardada. Se
lee como una frase:

* **Primero las plantillas.** Una regla nueva empieza en una pantalla con las cinco plantillas más comunes (un enlace muestra las demás),
  *Empezar desde cero* y, para las reglas de TI cuando el asistente de reglas con IA está activado, *Descríbala y la IA redacta un borrador*. Una
  plantilla solo rellena la frase; se puede cambiar cualquier parte antes de guardar.
* **Una frase que se reescribe sola.** «Alertar cuando cualquier dispositivo hable con internet en los puertos 3389, 22 con cualquier protocolo,
  con puntuación 60, como máximo una vez por dispositivo y dirección cada 30 min.» Permanece a la vista mientras se desplaza, y lo que aún falta
  se marca en rojo.
* **Tres secciones numeradas:** qué dispositivos (o qué objetivo), qué ocurre (o qué comando), y después la puntuación, cada cuánto repetir y el
  nombre. El nombre se sugiere a partir de la frase. Los campos que la mayoría de las reglas no necesitan (dispositivos a los que la regla nunca se
  aplica, una cantidad de datos, empezar en pausa) están tras *más*. En un teléfono se abre una sola sección cada vez.
* **Lo que esta regla habría hecho.** Los dispositivos que la regla cubre ahora mismo y lo que habría generado en los últimos 7 días. Para una
  regla de TI ese número es una **estimación**: DENIS no guarda un historial de cada flujo, solo los destinos y puertos que ha aprendido cada
  dispositivo, así que un destino con el que el dispositivo habló cuenta una vez. Para una regla de OT se cuenta a partir de las rutas industriales
  que DENIS ha decodificado, los comandos tal como se registraron. Una regla guardada hoy solo cuenta a partir de ahora.
* **Errores junto al campo.** Un puerto que no es un número de 1 a 65535, una dirección que no es una dirección ni una red, un nombre vacío, una
  regla que coincidiría con todos los flujos: cada uno se marca donde está, y *Guardar la regla* permanece desactivado (su descripción emergente
  dice por qué) hasta que se corrijan.
* **Deshacer.** Después de guardar, un mensaje con **Deshacer** permanece 20 segundos: una regla nueva se quita, una regla editada vuelve a como
  estaba. La respuesta de la regla es un ajuste aparte: cuando se cambió en el mismo guardado se queda como se puso, y el mensaje lo dice
  (4.10.1).

Los dos tipos se describen a continuación, con sus id.

<a id="it_watch-your-own-network-watches-needs---flows"></a>
### `it_watch`: sus reglas de TI *(necesita `--flows`)*

*Reglas* → **Sus reglas** (administradores): que le avisen cuando los dispositivos que usted elija hablen con direcciones o puertos que usted no
haya permitido. Una regla de TI es un conjunto de condiciones; el tráfico coincide cuando cumple **todas** las condiciones establecidas:

* **Dispositivos**: para estos dispositivos (un dispositivo, un tipo de dispositivo, una etiqueta, una red, un nivel Purdue, un valor «Zona /
  celda» del registro o un sitio; vacío significa cualquier dispositivo), y **nunca para** los que enumere (un grabador que habla legítimamente
  con todo). Las mismas opciones que ofrecen los miembros de una zona, con el mismo significado. Una *red* es aquí la dirección que el dispositivo
  tiene **ahora** (solo IPv4): si se le cambia la dirección, la regla sigue al dispositivo, no a la dirección antigua.
  Las excepciones («silenciar») ofrecen solo un dispositivo, un tipo, una etiqueta o una red.
  Una lista de dispositivos también puede nombrar una **zona** (una que haya creado en la pestaña Zonas). Es un tipo de sujeto distinto de los
  demás: la regla **sigue a la zona**, así que un dispositivo que se une a la zona (cambia su etiqueta, campo del registro, nivel Purdue,
  dirección o tipo detectado) queda cubierto a partir de entonces, y uno que la abandona deja de estarlo, sin editar la regla. Los dispositivos
  que están en la zona solo por su dirección o por un tipo de dispositivo detectado también cuentan; la vista previa marca cuántos. Como una
  regla de TI solo ve el tráfico de un dispositivo hacia direcciones **fuera** de sus redes, una zona significa aquí «el tráfico de estos
  dispositivos hacia el exterior», nunca el tráfico dentro de la zona (para eso use una política de zonas). Si la zona se elimina (la consola se
  niega a eliminar una que una regla sigue, pero una copia de seguridad restaurada o una base de datos editada pueden hacerlo), la regla se
  **suspende**: no coincide con nada, ni siquiera con los dispositivos que nombra de otra forma, y su tarjeta lo dice, hasta que quite la zona de
  ella o restaure la zona. Una regla de TI nunca se amplía por una zona que falta. Vea
  [Zonas y políticas](segmentation.md#una-zona-como-sujeto-de-una-regla).
* **Protocolo**: cualquiera, TCP, UDP o ICMP.
* **Puertos**: cualquiera, *solo estos* o *cualquiera salvo estos*.
* **Direcciones**: cualquiera, *solo estos* o *cualquiera salvo estos*. Una entrada es una red como `10.0.5.0/24`, una dirección individual o una
  de dos palabras: `public` (internet) y `private` (la red local: 10/8, 172.16/12, 192.168/16, enlace local y 100.64/10). Ni la multidifusión ni la
  difusión son ninguna de las dos.
* **Cantidad de datos**: solo cuando al menos estos kB se movieron en una ventana de 10 segundos.

*Solo estos* crea una lista de bloqueo («alertar de RDP o SSH hacia internet»); *salvo estos* crea una lista de permitidos para el tráfico hacia
direcciones **fuera** de las redes que supervisa DENIS («un dispositivo solo puede llegar a internet por el puerto 443, cualquier otra cosa
alerta»). Una regla de TI solo ve un flujo (un dispositivo que habla con una dirección fuera de las subredes supervisadas), así que «las cámaras
pueden hablar con el grabador y nada más» **no** es esto; cuando el grabador es además uno de los dispositivos de DENIS, ese tráfico es de local a
local y una regla de TI no lo ve en absoluto. Para ese caso use una **zona o política** (pestaña Zonas → *política de lista de permitidos*), que se
juzga sobre todo el tráfico observado, también entre sus propios dispositivos. La vista **Políticas** de la pestaña Zonas enumera sus reglas de TI
y de OT junto a esas políticas (de solo lectura, con un enlace de vuelta a esta página).
El formulario ofrece puntos de partida listos (dispositivos que hablan con internet, acceso remoto que cruza la frontera, cualquier cosa que no sea
DNS/web/hora hacia internet, correo enviado directamente desde un dispositivo, grandes transferencias, dispositivos que llegan a la red local). La
alerta nombra la regla, el dispositivo, el destino, el puerto y la cantidad, y lleva la puntuación que usted eligió (1–100). Una alerta por
dispositivo, dirección y puerto en cada enfriamiento (1–1440 minutos). Como las reglas de OT, las reglas de TI **también se disparan durante el
periodo de aprendizaje** (usted las pidió), y el **peso** de la regla las escala todas o, en 0, las desactiva. Solo se ve lo que sale o entra por
la interfaz supervisada, así que coloque el recolector donde está el tráfico. Hasta 500 reglas de TI.

**¿A quién cubre esta regla?** El botón **Mostrar a quién cubre** del formulario de la regla, y **¿A quién cubre?** en cada regla guardada
(administradores), enumeran los dispositivos de los que trata la regla *ahora mismo*, divididos en los cubiertos por una zona y los cubiertos por
los demás sujetos, con las zonas que nombra y cuántos dispositivos contiene cada una; no se escribe nada. Usa la misma comparación que la vía de
alerta, así que no puede discrepar de lo que alertará. Es una instantánea: vuelva a mirar después de cambiar una zona. La alerta de una regla que
coincidió por una zona registra cómo se resolvió la zona en ese momento (zona, revisión, cómo se colocó el dispositivo, la instantánea de
segmentación), que se muestra en la alerta como **Zona en el momento de la alerta**.

#### Cinco ejemplos resueltos

Cada uno es una regla de TI, añadida desde *Reglas* → **Sus reglas** → **+ Nueva regla** → **regla de TI**. Todos necesitan que `--flows` (análisis
de tráfico) esté realmente funcionando; la página se lo dice claramente cuando no lo está.

1. **«¿Este dispositivo habla con otros dispositivos de la red cuando no debería?»** Un aparato IoT, un televisor inteligente, un lector de
   tarjetas: asígnele un dispositivo o etiqueta, ponga **Direcciones** en *cualquiera salvo estos* e incluya `private` (la red local). Todo lo que
   diga a internet se ignora; cualquier dispositivo local al que llegue (un portátil, un servidor, otro aparato con el que no tiene nada que hacer)
   alerta. Para marcar también que llegue a internet, añada una segunda regla de TI con **Direcciones** en *solo estos* → `public`.
2. **Una impresora o un NAS que solo debería hablar con una cosa.** Ponga **Dispositivos** en la impresora, **Direcciones** en *cualquiera salvo
   estos* y enumere el único servidor con el que habla legítimamente (digamos, `10.0.5.10`) más `private` si además necesita la red local para el
   descubrimiento. Cualquier otra cosa a la que llegue alerta: exactamente el patrón de «lista de permitidos», ajustado a una sola dirección en
   lugar de toda la LAN.
3. **Las cámaras nunca deben llegar a internet.** **Dispositivos**: el tipo `camera` (o una etiqueta si usa una). **Direcciones**: *solo estos* →
   `public`. Es uno de los ajustes predefinidos, sin cambios.
4. **La red de invitados no debe llegar a servidores internos.** **Dispositivos**: la subred de invitados como red (`10.30.0.0/24`).
   **Direcciones**: *solo estos* → `private`. Combínelo con **Puertos** *solo estos* de `139, 445, 3389` (SMB/RDP) si «llegar a la red interna en
   absoluto» es demasiado amplio y solo le importan servicios concretos.
5. **Una estación de administración no debería hacer ella misma administración remota hacia fuera.** **Dispositivos**: esa estación (o una
   etiqueta como `no-outbound-admin`). **Puertos**: *solo estos* → `22, 3389, 5900`. **Direcciones**: déjelas en *cualquiera* (o restrinja a
   `public` si se espera RDP/SSH interno desde ella y solo importa la salida). Detecta que la propia estación se use para llegar a un sitio al que
   normalmente no llegaría, no solo que la alcancen a ella.

Las reglas de estilo **salvo** (1, 2) son las que conviene aprender primero: en lugar de enumerar cada destino malo (que no puede saber de
antemano), se enumeran los *pocos buenos* y se deja que la regla atrape todo lo demás.

<a id="custom_rule-your-rules-with-several-conditions"></a>
### `custom_rule`: sus reglas con varias condiciones

Una regla de TI mira el tráfico hacia internet y una regla de OT los comandos industriales, y cada una es una lista plana de condiciones que
deben cumplirse todas. Una **regla** del segundo modelo (formato `denis.rule/1`) puede decir más, sobre cinco tipos de evidencia, y se juzga
igual que las reglas integradas: su efecto sobre alertas pasadas puede calcularse antes de cambiarla (*¿Qué cambiaría esto?*), y *Por qué generó
la alerta y por qué no* lo explica.
Las reglas de este tipo se escriben en la página de Reglas (**+ Nueva regla** y luego **Regla con varias condiciones**, administradores) o a
través de la API y del archivo de reglas (abajo); sus alertas aparecen como cualquier otra alerta.
El editor es una frase que es también el formulario: usted elige qué vigilar, añade condiciones (cada una válida solo para ese tipo de evidencia)
en grupos de *todos de*, *cualquiera de*, *ninguno de* o *no todos de* (un nivel de grupo dentro de la regla, como máximo 12 condiciones) y dice
lo grave que es una coincidencia, cada cuánto puede repetirse y si cuenta solo la primera vez. Mientras escribe, DENIS comprueba la regla, muestra
su coste (barata, moderada o cara, en palabras) y lo que habría hecho en los últimos 7 días (contado para las reglas industriales, este-oeste y de
nombres, estimado para los flujos y para toda regla con una condición sobre una cantidad o sobre comandos industriales; para las conexiones entrantes y para las reglas con un recuento o una secuencia no hay vista previa). Guardar
permanece desactivado hasta que la regla es válida, y un rechazo se dice en una frase. Una regla nueva se **guarda activada**; el interruptor **La
regla está activada** de la sección *Entonces* del editor la guarda desactivada (figura en la lista y no juzga nada hasta que la active). Las
reglas de TI y de OT antiguas se pueden ver en la forma nueva, de solo lectura: *Mostrar en la forma nueva* en los detalles de su fila.
Las alertas de todas estas reglas son de un único tipo, `custom_rule`; cada alerta nombra su regla, y los recuentos y juicios se llevan por regla
como `custom_rule:<id>`. Las reglas de TI y de OT anteriores no cambian y siguen funcionando como antes; se pueden leer en el mismo modelo
(`GET /api/rules/v2` las muestra, de solo lectura), y su conversión es exacta.

![El editor de reglas: la regla en una sola frase, las condiciones y lo que la regla habría hecho en los últimos siete días](../../docs/img/rule-editor.png)

**Qué lee una regla (`source`):**

| Origen | Evidencia | El dispositivo del que trata la alerta (`subject`) | El otro lado (`peer`) |
| --- | --- | --- | --- |
| `flow` | tráfico de un dispositivo supervisado hacia una dirección fuera de sus redes (`--flows`) | el dispositivo | la dirección remota |
| `edge` | una conexión entre dos dispositivos supervisados cuyo cliente demostró el protocolo de enlace (contabilidad este-oeste o un puerto espejo) | el dispositivo que la abrió | el dispositivo que respondió |
| `ot` | conversaciones industriales decodificadas | el dispositivo que recibe los comandos | el emisor |
| `dns` | nombres que consultó un dispositivo (DNS pasivo) | el dispositivo que preguntó | (ninguno) |
| `inbound` | conexiones completadas desde una dirección pública hacia un dispositivo supervisado (`--flows` en el enlace a internet) | el dispositivo que respondió | la dirección remota |

Las **condiciones** se agrupan como *todos de* / *cualquiera de* con *no*, un nivel de anidamiento, como máximo 12 condiciones y 200 entradas en
una lista. Una condición es un campo y sus valores:

* el dispositivo: `subject` (dispositivos, tipos, etiquetas, redes, zonas, niveles Purdue), `subject_type`, `subject_vendor`, `criticality`; y para
  `edge` y `ot` el otro dispositivo: `peer`, `peer_type`, `peer_vendor`, `peer_criticality`. Un dispositivo cuyo fabricante DENIS no conoce no tiene ninguna de las
  palabras de una condición de fabricante, así que *el fabricante no es Siemens* también se cumple para él: añada una condición sobre el tipo
  cuando esos dispositivos deban quedar fuera;
* el tráfico: `proto` (tcp, udp, icmp), `port`, `bytes_kb` (al menos), y para `flow` e `inbound` la dirección: `remote` (`private`, `public`, una
  dirección o una red), `peer_country`, `peer_asn`;
* el nombre: `name_suffix` (un dominio y sus subdominios);
* sus listas de amenazas (nuevo en la 4.5): `list`, para las reglas `flow` y `dns`: **el destino está en una de estas listas**. Vea más abajo;
* la hora, según el reloj del sitio: `days` (0 es lunes) y `hours` (intervalos como `08:00-17:00`, que pueden pasar de medianoche);
* industriales: `ot_proto`, `ot_writes`, `ot_controls`, `ot_any_traffic`, `ot_command` (palabras en un nombre de función).

**La condición `list`** (4.5). Nombra listas que usted añadió en Ajustes, Datos, Fuentes de listas de amenazas, por su
**id** (el editor muestra los nombres;
cambiar el nombre de una lista no cambia nada de una regla). En una regla `flow` pregunta si la dirección de fuera de sus redes está en una de las
listas (sus direcciones y redes); en una regla `dns`, si el nombre consultado está en una de ellas (el propio nombre, o por debajo de un nombre
listado con *y los inferiores*). Se combina con todas las demás condiciones: *el dispositivo es una cámara y el puerto es 443 y la dirección está
en la lista «Acme ISAC»*, o *el nombre está en la lista en horario de oficina*. *No está en ninguna de* es lo contrario. La consulta es la misma que
usan las reglas de listas: sin asignación por registro, y una ventana genera como máximo 25 alertas por regla, como para toda regla propia. La
alerta dice en qué lista está el destino.
Una lista **eliminada o desactivada** (o las listas en su conjunto desactivadas) ya no puede contener nada, así que la condición **nunca se
cumple, y tampoco su negación**: eliminar una lista nunca convierte «en la lista» en «no en la lista» ni amplía una regla. El editor y la página de
Reglas lo dicen con palabras (*la lista ya no existe*, *está desactivada*), también cuando la lista no está configurada para contener lo que la
regla mira (una lista de nombres consultada sobre una dirección). Una lista es la de las listas de **su instalación**: en un servidor con
inquilinos, una regla lee las listas de su propio inquilino y ninguna otra, y el mismo id de lista en dos inquilinos son dos listas distintas.
Una regla que usa la condición se escribe en el formato `denis.rule/2`; las demás siguen en `denis.rule/1`, así que un archivo sin la condición
todavía puede leerlo la 4.4. (API: `GET /api/rules/v2` responde también `lists`, las listas que puede nombrar una regla con su estado, y
`list_notes` en una regla cuyas listas no pueden funcionar; `POST /api/rules/v2/validate` responde `list_notes` y las mismas frases en
`warnings`; los códigos son `list_missing`, `list_off` y `list_wrong_kind`.)
Y una consola 4.4 que encuentra una regla con la condición la rechaza con su frase «made by a newer DENIS» en lugar de quitar la condición. Los id
difieren entre instalaciones: un MSP no puede enviar una regla con esta condición (envíe la lista como
[lista gestionada](msp-management.md#enviar-listas-de-amenazas-a-los-clientes) y deje que el cliente la elija), y una regla importada se importa con una
nota de que hay que revisar sus listas.

`first_seen` hace que una regla genere solo la primera vez por cada dispositivo (`device`), dispositivo y par (`peer`), dispositivo y puerto
(`port`) o dispositivo y nombre (`name`). La memoria está en el programa en ejecución: después de un reinicio cada una puede generar una vez más.
Un país o una red se leen de la caché de direcciones que la consola ya rellena; una dirección que la caché no conoce no se juzga (un fallo nunca
genera, tampoco dentro de *no*), y nunca se envía ninguna consulta por una regla. Una regla que nombra una zona que ya no existe se suspende, no se
amplía. Como máximo se generan 25 alertas por regla y 200 en total a partir de una ventana de evidencia; las demás se anotan como retenidas.

Una regla tiene una puntuación (1 a 100, escalada por el peso de `custom_rule` en la página de Reglas) y un intervalo (1 a 1440 minutos: como
máximo una alerta por dispositivo, par, puerto y nombre en ese tiempo). Su coste se comunica como barata, moderada o cara según lo que pide; todas
estas reglas juntas son una fila del medidor de detección, con un presupuesto como el de las reglas de TI y de OT (50 ms por ventana), y se pausan
con el ajuste *Sus propias reglas de TI* cuando sobrecargan la detección. Como aquellas, una alerta de una regla propia no se puede ocultar con
*Esto es normal*, y sobre ella se abre un incidente.

**Lo que recuerda una regla.** Una regla con *solo la primera vez* recuerda lo que generó (90 días); el intervalo también se recuerda. Una
coincidencia retenida después de generarse (una excepción, una puntuación mínima) **no** consume la primera vez, así que la regla sigue generando
cuando está Activada. Lo que recuerda una regla está ligado a la regla y a su revisión: editar, eliminar y volver a crear una regla la inicia con
una memoria limpia. Una regla *follows* solo se alimenta de alertas que de verdad se generaron.

**Excepciones de sus propias reglas.** Todas las reglas de este tipo comparten el tipo de alerta `custom_rule`, así que una excepción se hace para
**una** regla como `custom_rule:<id>` (lo hacen *Añadir excepción* en la alerta y la página de Reglas): silencia esa regla y ninguna otra. Una
excepción hecha antes sobre el propio tipo `custom_rule` sigue funcionando y cubre **todas sus propias reglas** (la lista de Excepciones la nombra
por el tipo).

**Recuentos y secuencias (experimental, desactivados de forma predeterminada, usan más memoria).** Una regla puede esperar más de una
coincidencia:

* un **recuento** (`count: {what, min, window_minutes}`): genera solo cuando el dispositivo coincidió con la regla con al menos `min` pares,
  puertos o nombres distintos (`what` es `peers`, `ports`, `names` para las reglas de nombres, o `events` para contar las propias coincidencias;
  de 2 a 50 distintos, hasta 1.000 eventos) en `window_minutes` (1 a 1440). La ventana empieza en la primera coincidencia; el recuento vuelve a
  empezar después de que la regla genere y cuando termina una ventana. Los elementos distintos se diferencian con una huella de 16 bits, así que
  dos elementos pueden tomarse por uno (un recuento puede quedarse corto en uno, nunca pasarse en uno);
* una **secuencia** (`follows: {alert, within_minutes}`): genera solo cuando el mismo dispositivo ya tenía la alerta nombrada por `alert` (un tipo
  integrado como `lan_scan`, o una de sus reglas como `custom_rule:<id>`, `it_watch:<id>` u `ot_command_watch:<id>`) como máximo
  `within_minutes` (1 a 1440) antes. Solo se recuerdan las alertas generadas por el detector, y solo las que nombra alguna secuencia; una alerta se
  recuerda desde el final del paso de procesamiento que la generó, así que la evidencia coincidente tiene que llegar en un paso posterior.

Ambas son **Experimental** y necesitan el ajuste **Secuencias y recuentos (experimental)** (`rule_sequences` en `PUT /api/rules`,
administradores; desactivado de forma predeterminada y no forma parte de un archivo de reglas exportado). Por qué un ajuste: guardan en memoria un
pequeño registro por cada dispositivo que siguen. Con el ajuste **desactivado** no se asigna nada y las reglas que los usan no hacen nada (*Por
qué no alertó* dice «Necesita Secuencias y recuentos (experimental), que no está activado»); las reglas se siguen guardando y exportando. Con él
**activado**, DENIS usa como máximo unos 4,4 MB más: 896 dispositivos por regla con recuento, 25 de esas reglas como máximo y 1.792 alertas
recordadas; cuando una tabla está llena se descartan las entradas que terminan antes, así que una avalancha de dispositivos distintos no puede
hacerla crecer ni llenar la tabla de otra regla. Desactivar el ajuste libera la memoria de inmediato.
Una regla con un recuento o una secuencia no admite vista previa y cuesta más puntos en el indicador de coste.

**Almacenamiento y API.** Cada regla es un elemento guardado con una revisión y un historial. `GET /api/rules/v2` (todos los que hayan iniciado
sesión) enumera las reglas con su estado, su coste y las alertas de los últimos 7 días, y describe los campos y los límites;
`POST /api/rules/v2/validate` comprueba una regla y devuelve su forma canónica, su coste y las advertencias; `POST /api/rules/v2/preview` dice lo
que una regla habría hecho sobre los últimos 7 días de datos almacenados (contado para `ot`, `edge` y `dns` salvo que la regla tenga una condición sobre una cantidad o sobre comandos, estimado para `flow`, no disponible
para `inbound`, cuyas conexiones no se almacenan); `PUT` y `DELETE` `/api/rules/v2/{id}` (administradores) crean, sustituyen y eliminan. Las
reglas están también en el archivo de reglas (`rules_v2`), e importar un archivo comprueba cada regla y rechaza un formato más nuevo. Un id es un
solo nombre en las reglas de TI, las de OT y estas.

**Exportación, importación y plantillas.** La unidad es una regla. *Exportar reglas* (o *Exportar* en una fila) escribe un archivo
`denis.rules/1` que contiene las reglas y nada más: ni ajustes, ni excepciones, ni token ni contraseña; una zona que nombra una regla viaja con su
nombre. *Importar reglas* lee un archivo así (o un archivo de reglas completo de una versión anterior, del que solo se leen las reglas) y muestra
primero un **plan** con una fila por regla: *Nuevo*, *Ya existe, igual*, *Ya existe, distinta* (con la revisión que sustituiría), *Conflicto* (el
id pertenece a una de sus reglas de TI o de OT) o *No se puede importar*, cada rechazo con su motivo: más de 12 condiciones, una lista con más de
200 entradas, una zona o un dispositivo que aquí no existen (o un número de zona que aquí es otra zona), más de 25 reglas con un recuento o una
secuencia, más de 500 reglas. No se cambia nada hasta que elija Importar. Todas estas reglas juntas pueden enumerar 20.000 valores
(direcciones, puertos, nombres; 4.10.1): un guardado que añadiera más se rechaza, un conjunto mayor guardado antes se queda como está y solo
puede reducirse. Una regla que ya está aquí **nunca se sustituye salvo que usted lo
elija** (sustituirla, importarla como copia o dejarla fuera); una importación nunca activa ni desactiva una regla existente y nunca activa
*Secuencias y recuentos (experimental)* (una regla que lo necesite se importa y lo dice). **Toda regla importada llega desactivada** y nada se
activa solo: usted la activa cuando esté listo. Una regla que sustituye a una suya **conserva el estado de la regla que sustituye** (una regla
activada sigue activada, así que una importación nunca pierde una detección); el plan lo dice en cada fila (*Llega desactivada*, *Sigue activada*)
y en una frase bajo las filas. Una regla de un archivo cuya condición este DENIS no conoce (un DENIS más nuevo, o un archivo editado a mano) se
muestra como *Esta entrada no es una regla.* **con el motivo en lenguaje claro**, por ejemplo el nombre de la condición que no conoce. Las
condiciones de dispositivo nombran un dispositivo por su número, que es distinto en otra instalación, así que el plan avisa de ellas y rechaza un
número que no exista aquí. *Plantillas* es una biblioteca de reglas listas (con versiones `name@n`, por ejemplo *Escritorio remoto hacia
internet*, *Un controlador se comunica con internet*, *Escritura industrial por la noche* y, Experimental, *Las sesiones de administración se
extienden y luego una subida grande*): cada una abre el editor relleno, con un borrador que tiene condiciones y aún no tiene nombre propio. Las
importaciones y exportaciones se auditan (`rules.import`, `rules.export`, solo los id; la misma selección como máximo una vez por cuenta y hora),
y sobre un enlace de gestión son de la misma clase que los demás cambios de reglas (Configure; también una ejecución de prueba).

**Un archivo que además contiene ajustes (4.10.1).** *Importar desde archivo…*, al final de la página Reglas, lee también un archivo con pesos,
umbrales y excepciones. Cuando el archivo además lleva reglas propias de usted, esos ajustes se aplican solo si marca *Also apply the other
settings of this file*; la casilla está desactivada y el plan dice cuántas reglas reciben el peso 0, cuántas excepciones entran y cuántas
herramientas de acceso remoto quedarían permitidas. Hasta la 4.10.0 se aplicaban junto con las reglas.

![Las plantillas: reglas listas, cada una abre el editor relleno](../../docs/img/rule-templates.png)

![El plan de importación: tres reglas que se pueden importar y una que no, y la frase de que toda regla importada llega desactivada](../../docs/img/rule-import.png)

**Reglas que envía su MSP.** Un MSP que gestiona esta instalación puede enviar un archivo `denis.rules/1` (4.4; vea
[Gestión de MSP](msp-management.md#enviar-reglas-a-los-clientes)). Está **desactivado de forma predeterminada**: en Ajustes, MSP, usted elige *No
permitido*, *Preguntarme* (cada conjunto espera a un administrador de aquí, con el plan de la importación) o *Aceptar las reglas nuevas
enseguida; llegan desactivadas* (solo reglas nuevas; lo que sustituiría una regla o esté en conflicto sigue esperando). Las reglas llegan en un
**grupo «Enviadas por <MSP>» dentro de la tarjeta Sus reglas**, aparte de las suyas, cada una marcada con quién la envió. Llegan
**desactivadas** y nunca se activan solas. Puede activar o desactivar cada una, mirarla y eliminarla, y **Retirar todas** elimina todo lo de una
entrega; se conserva el historial de cada regla. No se pueden editar en el sitio (exporte una e impórtela como copia para hacerla suya). Una regla
entregada nunca lleva una respuesta ni una acción de aplicación, nunca nombra un dispositivo ni un sitio por número, y nombra sus zonas por nombre
(se usa la zona de ese nombre de aquí; que no haya ninguna o haya dos con ese nombre es un rechazo). El registro de auditoría nombra al técnico
(`rules.import` por `msp:<MSP>:<technician>`, o el administrador que aceptó una oferta).

### `segmentation_violation`: tráfico que sus zonas y políticas no permiten

El detalle completo, incluido cómo se coloca un dispositivo en una zona, está en [Zonas y políticas](segmentation.md); en resumen:

* Necesita **zonas y políticas** configuradas en la pestaña *Zonas*, y (para el tráfico entre sus propios dispositivos) la
  **contabilidad este-oeste** activada, ya que de ahí procede la mayor parte del tráfico de esta regla. Juzga cada arista observada: registros
  este-oeste, flujos (local ↔ exterior) y conversaciones industriales decodificadas por igual, a diferencia de `it_watch`, que solo ve las
  últimas de esas.
* Tres causas, cada una con su puntuación: coincidió una política de zonas de **denegar** explícita (+70); una política de **lista de permitidos**
  no permitió el tráfico (+ la puntuación propia de la política, 60 de forma predeterminada); se cruzó el **denegar** predeterminado de la
  frontera de una zona sin nada que lo aprobara (+55). +15 más cuando el tráfico era un comando de escritura o control decodificado; +10 cuando la
  zona del otro extremo está calificada como *restringida*; +10 cuando la zona del extremo cercano está calificada como *no confiable*.
* Una política o frontera de zona en **modo de registro** produce el mismo evento con gravedad `info`: se almacena, es visible en Eventos y en el
  propio recuento de infracciones de la política, y nunca se notifica; así se prueba una política recién congelada antes de que pueda avisar a
  alguien.
* No la suprime el aprendizaje (el juicio trata de las zonas del par, no de su historial; el mismo razonamiento que `ot_purdue_skip`).
  Enfriamiento de seis horas por (cliente, par, protocolo, puerto, causa); una ráfaga contra el mismo cliente y causa en un lote se convierte en
  una alerta («y N más»); después de seis en una hora para un cliente, las siguientes de esa hora se almacenan como `info`.
* Se une al patrón de incidente `ot_intrusion` e inicia su propio patrón `lateral_movement` junto con un escaneo de red (`lan_scan`/`lan_sweep`)
  en el mismo dispositivo; vea [Incidentes](incidents.md).
* `ot_purdue_skip` se deja exactamente como está: una vez que existen zonas por nivel Purdue, una conversación OT fuera de nivel puede generar las
  dos reglas. Es lo esperado, no un error de duplicado.

## Reglas industriales (OT)
Los detalles y ejemplos están en la [guía de OT](ot-guide.md). En resumen:

* `ot_new_conversation`: una ruta de comunicación que no existía durante el aprendizaje.
* `ot_control_command`: parada/arranque, descarga de programa, reinicio. Nunca la suprime el aprendizaje.
* `ot_internet_exposure`: un **puerto que normalmente usa un protocolo industrial** cruza la frontera de la red. Es una comprobación por número de
  puerto (algunos de esos puertos no permiten confirmar la carga útil desde fuera), así que la redacción dice «port X (normally Y)» en lugar de
  afirmar que el tráfico es ese protocolo. «Cruzar la frontera» significa salir de las subredes supervisadas, no necesariamente a la internet
  pública: un remoto público puntúa 90 («must never cross the network boundary»), otra red privada (una VLAN enrutada que no cubre
  `--mirror-subnet`, por ejemplo) puntúa 50 («crosses into another internal network»). MQTT y CoAP son por diseño protocolos IoT en la nube y
  puntúan 45 con su propia redacción («a cloud IoT protocol, often unencrypted»), no tratados como control industrial. Un flujo UDP en un puerto
  industrial solo TCP (Modbus, S7, OPC UA, IEC 104, MQTT) se ignora, ya que es mucho más probable que sea tráfico DHT/entre pares de BitTorrent que
  cae por casualidad en ese número de puerto que el protocolo en sí. CoAP (UDP 5683) hacia una dirección IPv6 no pública se ignora, ya que los
  dispositivos Matter y Thread lo hablan localmente; un par público se juzga como antes. Los flujos IPv6 (`--ipv6`) se juzgan igual (un remoto IPv6
  público puntúa 90, uno local único 50) y comparten el mismo enfriamiento de seis horas por dispositivo.
  *Niveles de confirmación:* un flujo UDP en un número de puerto industrial es solo una **coincidencia** (un puerto aleatorio entre pares de una
  cámara que cae en 3671 o 5007), salvo que el dispositivo sea industrial (PLC, HMI, RTU, un fabricante de ICS, o tipificado así por usted) o el
  decodificador haya visto ese protocolo para él. Un flujo así puntúa 35 (baja) y se registra como evento silencioso (`port_coincidence`) para un
  puerto alto aleatorio o un proveedor que el dispositivo usa; una primera transferencia grande, una coincidencia con la lista de amenazas o un
  puerto arriesgado lo mantienen como alerta. Los flujos TCP y los dispositivos industriales mantienen 90 / 50. Las direcciones reservadas que usan
  los programas de VPN y proxy (`240.0.0.0/4`, `198.18.0.0/15`, `192.0.0.0/24`) nunca son «internet»: se juzgan como otra red interna (50).
  GE-SRTP (18245), PC Worx (1962) y Niagara Fox (1911) son solo TCP, como Modbus y S7.
  *Puertos añadidos en la 4.3:* Unitronics PCOM (TCP 20256: los PLC desfigurados en empresas de agua en 2023), Red Lion Crimson (TCP 789), Niagara
  Fox sobre TLS (TCP 4911), MELSEC (TCP 5006) y la mensajería de E/S de EtherNet/IP (solo **UDP** 2222: TCP 2222 es un puerto SSH alternativo común y
  no se juzga). Cada uno se juzga solo en su propio transporte, y solo para este hallazgo y el factor industrial de `inbound_from_public` (+25):
  DENIS no decodifica estos protocolos y nunca da su nombre a una conversación local. Los UDP 34962-34964 de PROFINET no figuran: están en el rango
  de Linux de puertos de cliente aleatorios, así que un hallazgo basado solo en el puerto sería casi siempre erróneo.
  *Contenido (4.10.1):* cuando DENIS leyó los primeros paquetes y son claramente otro protocolo (SSH, HTTP y cualquier otro que
  reconoce por una firma documentada), el hallazgo puntúa 35 (bajo) sea cual sea el nivel de arriba, su texto dice cuál es el
  contenido, y `tier` es `content_other` con el protocolo en `content`. Los protocolos industriales no lo bajan, ni tampoco TLS
  y DTLS (lo que va dentro no es visible), un registro de varias conexiones, ni un contenido que no coincide con ningún
  protocolo que DENIS conozca.
* `ot_purdue_skip`: dos dispositivos industriales hablan a través de **más de un nivel Purdue** (un controlador directamente con un PC de oficina;
  L1 ↔ L4, L2 ↔ L4, L3.5 ↔ L1…). Necesita el nivel Purdue en ambos dispositivos en el registro. Puntuación 50, +15 con comandos de
  escritura/control. Los niveles adyacentes y la DMZ (3.5) junto a 3 o 4 son correctos. Una vez por par cada seis horas.
* `ot_unexpected_writer`: un **teléfono, impresora, cámara, aparato IoT o similar** (por tipo de dispositivo, incluida su corrección) envía comandos
  de escritura o control a un dispositivo industrial. Puntuación 65, +15 para los comandos de control. Los portátiles de ingeniería tipificados
  como *computer* no se juzgan a propósito con esta regla.
* `ot_write_escalation`: una ruta que **solo había leído** de un dispositivo industrial empieza a **escribir** en él: así es como una conexión de
  supervisión pasa a ser de control. Puntuación 60, +10 para un objetivo industrial, +15 con comandos de control. Nunca durante el periodo de
  aprendizaje; una vez por par cada seis horas (ajustable). Cuando la alerta no se puede almacenar, sus escrituras se retiran, así que la siguiente
  escritura la genera de nuevo. Por debajo de la puntuación mínima (un periodo de aprendizaje reiniciado) la primera escritura se comunica una sola
  vez, así que se almacena como evento informativo.
* `ot_goose_conflict`: el mismo **bloque de control GOOSE** de IEC 61850 (su nombre `gocbRef`) se publica desde **dos direcciones MAC de origen
  distintas** a la vez: un publicador suplantado o inyectado (GOOSE no tiene autenticación sin IEC 62351) o un dispositivo duplicado. Puntuación 60,
  +15 cuando una dirección es administrada localmente (inventada), +10 cuando las dos pertenecen a fabricantes distintos, +10 cuando el publicador
  más reciente apareció en la última hora. La alerta se archiva bajo el publicador **más reciente** y muestra ambas direcciones, sus fabricantes,
  los dos APPID y el bloque de control. La identidad es el *nombre* del bloque de control, no el APPID: APPID como 0x0000 o 0x0001 son
  predeterminados de fabricante que comparten muchos IED. Un **duplicado PRP** (la misma trama por dos LAN) lleva una sola dirección de origen y es
  un solo publicador; las tramas HSR no se decodifican. Los dos publicadores deben haberse oído en los últimos ~50 minutos, así que un IED
  sustituido por hardware nuevo no entra en conflicto una vez apagado el antiguo. Un bloque que las dos direcciones ya publicaban durante el periodo
  de aprendizaje (y el periodo de gracia de actualización del decodificador) es la línea base del sitio y nunca alerta; un reinicio de DENIS olvida
  esa línea base, así que un duplicado permanente puede alertar una vez más (una excepción en la alerta, o un peso menor, lo silencia). La revisión
  de configuración y el indicador de simulación se muestran como evidencia y no se puntúan. Una vez por publicador más reciente cada seis horas
  (ajustable, compartido con `ot_write_escalation`). Necesita tramas GOOSE en el espejo (vea la
  [guía de OT](ot-guide.md#tráfico-de-capa-2-goose-sampled-values-profinet)).
* `ot_new_function` *(4.3)*: una ruta que DENIS ha **aprendido** (cliente, controlador, protocolo) usa una **función industrial que nunca había
  usado**: un «write multiple registers» de Modbus en una ruta que solo leía y escribía registros individuales, un servicio S7 o CIP nuevo.
  Puntuación 30 (baja), +25 cuando la ventana que la trajo llevaba también comandos de escritura o control (55, media). *Aprendizaje:* una ruta se
  juzga solo una vez que el sitio ha pasado su periodo de aprendizaje, el decodificador del protocolo ha pasado su periodo de gracia de
  actualización **y la propia ruta tiene al menos un periodo de aprendizaje de antigüedad** (24 h de forma predeterminada): una ruta que aparece más
  tarde aprende sus propias funciones durante su primer día, en silencio. No se juzga una ruta que aún no ha registrado ninguna función, una ruta
  cifrada ni una ruta cuya lista de funciones está llena (32 nombres). Un comando de control y una subida de programa en una ruta quedan para
  `ot_control_command` y `ot_program_upload`. Como máximo una alerta por ruta y hora; una función usada por primera vez en esa hora se aprende.
  *Falsos positivos:* funciones de mantenimiento poco frecuentes (una descarga anual de recetas como escrituras de registros). Cada función alerta
  una vez y después queda aprendida.
* `ot_program_upload` *(4.3, nunca en silencio)*: un cliente **copia el programa fuera de un controlador**: subida de S7comm (funciones 0x1d-0x1f) o
  subida de dominio MMS de IEC 61850 (29-31). Robo de lógica, o el primer paso de «subir, cambiar, volver a descargar». Puntuación 70 (alta) la
  primera vez que este cliente sube desde este controlador, 45 cuando ya lo había hecho antes o durante el periodo de aprendizaje. Una vez por
  cliente, controlador y protocolo por hora. *Falsos positivos:* software de ingeniería que compara el programa en línea y fuera de línea
  («comparar», «subir al proyecto») o una herramienta de copia de seguridad; después de la primera alerta, una estación así puntúa 45. Las subidas
  de S7comm-plus (S7-1200/1500 con TIA Portal) no se ven: en ese protocolo la subida no se distingue de las lecturas.
* `ot_concurrent_masters` *(4.3, nunca en silencio)*: **dos clientes distintos escriben (o controlan) el mismo dispositivo industrial en un plazo de
  diez minutos**, y al menos uno de ellos no es un **escritor establecido** de él (un cliente cuya ruta al dispositivo ya había escrito antes y
  tiene al menos un periodo de aprendizaje de antigüedad). Un maestro no autorizado que escribe junto al SCADA real se ve exactamente así.
  Puntuación 65, +15 con comandos de control. Dos escritores establecidos (un par SCADA redundante, dos puestos de operador) nunca alertan; no se
  genera nada mientras el sitio aprende. Una vez por dispositivo y par de escritores cada seis horas. Se recuerdan como máximo 20.000 dispositivos y
  4 escritores recientes por dispositivo. *Falsos positivos:* un segundo puesto de operador o un portátil de ingeniería añadido a propósito:
  alerta durante su primer día y después está establecido.
* `ot_identity_changed` *(4.3, nunca en silencio)*: un dispositivo industrial **anuncia una revisión de firmware, número de serie, producto o
  fabricante distintos** de los de antes, en su propia respuesta de identificación: ListIdentity de EtherNet/IP, Identify de MMS de IEC 61850, I&M0
  de PROFINET, identificación de dispositivo Modbus (función 43/14, que se guarda por unit id para que una pasarela que responde por varios
  dispositivos serie nunca sea «un dispositivo que cambia»). Puntuación 65 para una revisión nueva, 75 para otro número de serie, producto, número
  de pedido o fabricante (responde otro dispositivo físico), +10 cuando cambió más de un campo. Solo cuenta una respuesta en una trama que no haya
  cruzado un router (una trama enrutada lleva la MAC del router). La primera respuesta que da un dispositivo se aprende, no se juzga; no se genera
  nada mientras el sitio aprende o el decodificador está en su periodo de gracia. Una vez por dispositivo y campo al día; un dispositivo que
  responde con dos valores alternos lo comunica el recolector como máximo una vez cada cinco minutos. *Falsos positivos:* actualizaciones de
  firmware previstas y sustituciones de dispositivos. Las identidades S7comm (SZL) y BACnet no se juzgan.
* `ot_recon` *(4.3)*: un dispositivo **pregunta a dispositivos industriales quiénes son**: Modbus read device identification (43) o report server id
  (17), la petición ListIdentity de EtherNet/IP, Who-Is o Who-Has de BACnet, la petición Identify de MMS, el descubrimiento OPC UA o una lectura de
  la lista de estado del sistema (SZL) de Siemens S7. Puntuación 65 cuando pregunta a **cinco o más dispositivos industriales en diez minutos**, +10
  cuando empezó a identificar dispositivos en la última hora; 45 para la **primera petición de identificación** de un dispositivo que nunca había
  enviado ninguna. *Aprendizaje:* los dispositivos que identificaron a otros durante el periodo de aprendizaje (y un dispositivo que empezó a hacerlo
  mientras el decodificador de su protocolo estaba en su periodo de gracia) son descubridores aprendidos durante su primer periodo de aprendizaje,
  con el mayor número de dispositivos a los que preguntaron en diez minutos; después, un descubridor aprendido alerta solo cuando pregunta a más
  dispositivos que eso (un servidor SCADA o una herramienta de inventario de activos mantiene en silencio sus barridos rutinarios). Un dispositivo
  que empieza a identificar después del periodo de aprendizaje se juzga de inmediato. Se archiva en el dispositivo que pregunta. Una vez por
  dispositivo y hora. *Límites:* una petición de difusión (Who-Is de BACnet a todo el segmento, una difusión ListIdentity) no es una conversación y
  no se ve; se recuerdan como máximo 16 dispositivos por cliente y diez minutos, 10.000 clientes y 10.000 descubridores. *Falsos positivos:* una
  herramienta de inventario o un servidor SCADA nuevo: añada una excepción de regla para él.
* `ot_cross_cell` *(4.3)*: un **comando de escritura o control entre dos dispositivos cuyos valores «Zona / celda» del registro difieren** (comparados
  sin espacios sobrantes y sin distinguir mayúsculas), cuando ninguna política de zonas decide el par: un par que una regla de zona permite o deniega
  queda para `segmentation_violation`. Puntuación 55, +15 con comandos de control. *Aprendizaje:* no se genera nada mientras el sitio aprende, y una
  ruta que ya había escrito y tiene al menos un periodo de aprendizaje de antigüedad queda aprendida (un HMI central que da servicio a dos líneas),
  así que solo alerta un nuevo escritor entre celdas. Necesita la celda rellenada en ambos dispositivos. Una vez por par cada seis horas.
* `ot_new_protocol` *(4.3)*: un dispositivo industrial **sirve o habla un protocolo que nunca había usado**: un protocolo industrial nuevo en sus
  conversaciones decodificadas (un PLC que empieza a responder Modbus además de S7) o un servicio de TI en el tráfico este-oeste (FTP, SSH, Telnet,
  HTTP(S), SMB, RDP, VNC, SNMP, TFTP, WinRM, MS-RPC, TeamViewer, AnyDesk, RustDesk; necesita contabilidad este-oeste o un espejo). Puntuación 50,
  +15 cuando el servicio nuevo que sirve es de administración remota. *Aprendizaje:* por dispositivo, los protocolos industriales se aprenden
  durante un periodo de aprendizaje desde la primera conversación que ve esta regla (las conversaciones almacenadas antes de una actualización
  cuentan como aprendidas), los servicios de TI durante un periodo de aprendizaje desde el primer registro este-oeste; el sitio y el decodificador
  del protocolo deben haber pasado sus periodos de aprendizaje y de gracia. Cada (dispositivo, servido o hablado, protocolo) alerta una vez y después
  queda aprendido. Se archiva en el dispositivo. *Falsos positivos:* una actualización de firmware que añade una interfaz web. Como máximo 20.000
  dispositivos.
* `ot_remote_access_path` *(4.3)*: **RDP, VNC, TeamViewer, AnyDesk o RustDesk llega a un dispositivo de una celda de control**: en este-oeste, desde
  un dispositivo de nivel Purdue 4 o superior a uno de nivel 2 o inferior (puntuación 70; ambos niveles deben estar en el registro), o una conexión
  desde internet cuyo protocolo de enlace se completó hacia un dispositivo de nivel 2 o inferior, o hacia un dispositivo industrial sin nivel
  (puntuación 80). Cualquiera de las dos familias de direcciones. Sin aprendizaje (trata del par y de los niveles, como `ot_purdue_skip`); una vez por
  destino, origen (un /24 IPv4, un /48 IPv6 o el cliente) y puerto cada seis horas. *En qué se apoya (4.10.0):* lo dicen el campo `basis` y el
  resumen. Una conexión desde internet se juzga con el registro de flujo de la misma conexión: RDP o VNC cuyos primeros paquetes son RDP o VNC es
  «recognised by content» (`basis` `content`, `protocol` `rdp` o `vnc`; TeamViewer y RustDesk por sus firmas de mejor estimación:
  `content_best_guess`). Una conexión cuyo contenido es RDP o VNC cuenta **en cualquier puerto**, no solo en el propio de la herramienta, y el
  contenido nombra la herramienta antes que el puerto (VNC en el puerto 3389 se comunica como VNC); `port` es entonces el puerto que usó la conexión.
  Una firma de mejor estimación (TeamViewer, RustDesk) cuenta solo en el puerto propio de esa herramienta: una mejor estimación sola nunca genera
  esta alerta alta. Cuando los primeros paquetes de esa única conexión se leyeron y son otro protocolo, **no se genera ninguna alerta**
  (`inbound_from_public` sigue comunicando la conexión); lo mismo cuando los primeros paquetes en el puerto de TeamViewer o de RustDesk se leyeron y
  no son de la herramienta (DENIS no genera ninguna alerta de TeamViewer hasta que reconoce TeamViewer; un TeamViewer real cuyos primeros paquetes
  tengan otro aspecto que la firma de mejor estimación se pierde hasta que una captura de laboratorio la confirme). TLS en el 3389 de RDP (RDP con
  seguridad TLS, o una ventana posterior de una conexión así) y en los puertos de AnyDesk, y HTTP en el puerto WebSocket 21118 de RustDesk, son
  conjeturas por el puerto que dicen que el contenido es TLS o HTTP (`protocol` `tls` o `http`). En los demás casos, también cuando el registro puede
  contener más de una conexión (`partly_read`), cuando los primeros paquetes en 3389 o 5900 se leyeron y no coinciden con nada (la petición de
  conexión vacía de un escáner no se decide como RDP y sigue pareciendo un intento de RDP), cuando el programa que los leyó no lleva la firma (un
  agente anterior a la 4.10.0: actualice los agentes) y siempre para el tráfico este-oeste (DENIS no lee su contenido), la alerta es una conjetura
  por el puerto: la puntuación se mantiene en 70 / 80 y el resumen termina en «(port guess)». *Falsos positivos:* la sesión de soporte de un
  fabricante por una vía aprobada: añada una excepción de regla.
* `ot_write_rate` *(4.3)*: una ruta **escribe más de cinco veces su mayor hora de los últimos 14 días**, y al menos 100 veces en la hora de reloj.
  Puntuación 55, +10 con más de 20 veces (y al menos 500). *Aprendizaje:* por ruta, el mayor número de escrituras en una hora de reloj de cada uno de
  los últimos 14 días; una ruta se juzga una vez que esta regla la conoce desde hace un periodo de aprendizaje, el sitio y el decodificador están
  maduros. Una ruta conocida que no escribió nada en los últimos 14 días (un lote mensual) no tiene ninguna hora con la que compararse y alerta a partir de 500 escrituras en la hora. La hora que alertó también se aprende: un nuevo ritmo estable (un cambio de receta que se queda) alerta una
  vez. Los ritmos aprendidos se guardan cada diez minutos y se vuelven a leer tras un reinicio. Una vez por ruta cada seis horas. Como máximo 20.000
  rutas.
* `ot_offhours_command` *(4.3)*: un **comando de escritura o control a un dispositivo industrial fuera del horario de operación declarado para su
  sitio** (página de Reglas, los detalles de la regla: días, inicio y fin en la hora del sitio; un fin anterior al inicio pasa de medianoche, el
  mismo inicio y fin significan todo el día). La hora del sitio es la zona horaria del sitio (página de Sitios); en su defecto, la de este servidor.
  Puntuación 60, +15 con comandos de control. **No hace nada para un sitio sin horario.** No hay nada que aprender, así que también se dispara durante
  el periodo de aprendizaje. Una vez por par y hora. *Falsos positivos:* trabajo nocturno previsto o una tarea nocturna automática: añada una
  excepción de regla para el emisor. No se conocen los días festivos.
* `ot_exception_burst` *(4.3)*: un dispositivo **rechaza 20 o más peticiones en una ruta en diez minutos** (respuestas de excepción Modbus), más del
  triple de lo máximo que esa ruta produjo en un tramo de diez minutos de los últimos 14 días. Puntuación 45, +10 a partir de 200. El sondeo de
  registros y el fuzzing se ven así; también un HMI mal configurado, que se aprende tras su primera alerta. Se juzga una vez que esta regla conoce la
  ruta desde hace un periodo de aprendizaje. Una vez por ruta y hora. Necesita un recolector de la 4.3 o posterior (los agentes más antiguos no
  comunican las peticiones rechazadas).
* La **escritura o borrado del área de programa Omron FINS** *(4.3)* es un comando de control: llega a `ot_control_command` como una descarga de
  programa S7.
* `ot_command_watch`: **sus propias reglas de OT** para comandos concretos, o para **cualquier comunicación** de un dispositivo que no tenga permiso
  para hablar con un controlador (también cuando va cifrada): vea la [guía de OT](ot-guide.md#reglas-de-ot) y
  [Tráfico cifrado](ot-guide.md#tráfico-cifrado-quién-habla-con-quién-sigue-siendo-visible).

## Hallazgos: problemas permanentes, con una solución

Las alertas son eventos; los **hallazgos** (la pestaña *Hallazgos*, `GET /api/findings`) son condiciones que siguen siendo ciertas hasta que usted
las corrige, así que desaparecen solas una vez corregidas. Los dispositivos con el mismo problema se agrupan en un hallazgo, cada uno con por qué
importa y qué hacer.

| Hallazgo | Gravedad | Significado |
|---|---|---|
| `lost_device_online` | alta | un dispositivo que usted marcó como *perdido* o *robado* se vio en los últimos 7 días (el momento en que aparece es también la alerta `lifecycle_device_seen`) |
| `kev_software` | alta | un servicio anuncia una versión de software que está en el rango de una vulnerabilidad de la lista de explotadas conocidas de CISA ([más abajo](#versiones-de-software-fin-de-soporte-y-exploits-conocidos)) |
| `telnet_open` | alta | Telnet abierto |
| `ai_server_open` | medio | un servidor de IA del dispositivo dijo qué es y respondió a una petición de su página de inicio sin pedir inicio de sesión ([abajo](#servidores-de-ia-como-hallazgos)) |
| `rdp_open`, `vnc_open`, `ftp_open`, `mysql_open`, `winbox_open` | media | servicios arriesgados de acceso remoto / datos accesibles |
| `eol_software` | media | un servicio anuncia una versión cuyo soporte ha terminado |
| `retired_device_online` | media | un dispositivo *retirado* sigue en la red |
| `critical_no_owner` | media | criticidad alta/crítica pero sin responsable introducido |
| `smb_open`, `mqtt_open` | baja | compartición de archivos en algo que no es un ordenador; broker MQTT abierto |
| `eol_soon` | baja | un servicio anuncia una versión cuyo soporte termina en 90 días |
| `ai_server_present` | bajo | un servidor de IA del dispositivo dijo qué es |
| `ot_no_purdue_level` | baja | dispositivo industrial sin nivel Purdue |
| `unidentified` | baja | tipo desconocido y sin nombre introducido |
| `warranty_expired` / `warranty_expiring` | baja / info | a partir de la fecha de garantía que usted introdujo |
| `cert_expired` / `cert_expiring` | media / baja | un certificado TLS ha caducado, o caduca en 30 días ([sonda de servicios](#certificados-y-páginas-web-opcional), desactivada de forma predeterminada) |
| `weak_tls` | media | un puerto TLS todavía acepta TLS 1.0/1.1, o cifrados RC4, 3DES, NULL, de grado de exportación o anónimos (sonda de servicios) |
| `cert_self_signed` | info | un puerto TLS presenta un certificado autofirmado (sonda de servicios) |
| `critical_unmanaged` | media | un dispositivo calificado como alto o crítico está *no gestionado* o *con fallos* en su herramienta MDM o de protección de endpoints (cobertura de controles; nunca a partir de *sin coincidencia*, *ambiguo*, *desconocido* o *desactivado*) |
| `not_vulnerability_scanned` | baja | el escáner de vulnerabilidades no tiene ningún análisis del dispositivo, o su último análisis es más antiguo que el límite (cobertura de controles) |
| `coverage_unmatched` | info | DENIS no puede buscar el dispositivo en sus herramientas: no hay un nombre utilizable, o es un nombre compartido con otro dispositivo o registro. Es mantenimiento, no una carencia |

Solo se consideran los dispositivos vistos en los últimos 7 días, y a los dispositivos cuyo estado es *de repuesto*, *retirado*, *perdido* o
*robado* no se les insiste por los servicios expuestos. Los hallazgos de exposición proceden del escaneo de puertos, así que aparecen solo para
dispositivos que se han escaneado (nunca para dispositivos industriales).

### Servidores de IA como hallazgos

Desde la 4.11.0 un servidor de IA que **dijo él mismo qué es** es un hallazgo permanente, de modo que «qué servidores
de IA funcionan en mi red» es una sola lista. Hoy es **Ollama**, que responde a una petición simple en el puerto 11434
con su nombre y no tiene inicio de sesión: `ai_server_present`, y `ai_server_open` porque el puerto responde sin uno.
DENIS pide solo la página de inicio: no se sabe si los modelos que hay detrás se pueden usar sin iniciar sesión (un
proxy puede dejar pasar la página de inicio y proteger el resto). Un número de puerto habitual de un servidor de IA, o
el título de una página, no crea ningún hallazgo; se queda en una línea de la ventana del dispositivo. Los
dispositivos industriales no reciben ninguno.

Un escaneo que no obtiene respuesta mientras el puerto está abierto no prueba nada: el hallazgo se queda, dice «no
visto en el último escaneo», y un elemento de trabajo sobre él sigue abierto. Desaparece cuando un escaneo encuentra
el puerto cerrado u obtiene allí otra respuesta, por ejemplo de un proxy que pide iniciar sesión. Un agente anterior a
la 4.11.0 no puede distinguir otra respuesta de ninguna, así que detrás de él el hallazgo desaparece solo cuando el
puerto está cerrado. Un servidor de IA que debe estar ahí se acepta para ese dispositivo como cualquier otro hallazgo.

## Certificados y páginas web (opcional)

En *Ajustes* → **Captura** → **Certificados y páginas web** un administrador puede activar la **sonda de servicios**
(desactivada de forma
predeterminada; diaria o semanal). Solo se conecta a puertos que el escaneo de puertos **ya encontró abiertos** (nunca busca nuevos), en
dispositivos locales que el escaneo tiene permiso para tocar: nunca un dispositivo industrial, un rango excluido, un dispositivo visto solo a
través de un agente remoto, ni nada en absoluto cuando DENIS se ejecuta con `--passive-only` o su barrido
ARP está desactivado (*solo escuchar*).

* **Puertos TLS** (443, 465, 636, 993, 995, 2376, 5001, 5986, 6443, 8006, 8443, 9443, 10250): un protocolo de enlace TLS 1.2/1.3 corriente lee el
  certificado (sujeto, emisor, caducidad, si se firmó a sí mismo) y el protocolo y el cifrado; dos protocolos de enlace cortos adicionales preguntan
  si el servicio todavía aceptaría TLS 1.0/1.1, o cifrados RC4, 3DES, NULL, de grado de exportación o anónimos, y se cierran en cuanto responde. A un
  dispositivo que solo habla TLS 1.0 se le lee igualmente el certificado (antes de TLS 1.3 se envía sin cifrar); cuando ninguno de estos dio un certificado, un protocolo de enlace más pregunta
  con los cifrados antiguos de TLS 1.2 (4.10.1).
* **Puertos web** (80, 3000, 8000, 8080, 8888, y 443, 5001, 8006, 8443, 9443 sobre TLS): un `GET /`, como máximo 64 kB leídos, y se conserva el
  `<title>` de la página. Nunca se siguen redirecciones.

Cada conexión tiene un tiempo de espera corto, como máximo se sondean ocho dispositivos a la vez con una pausa entre las conexiones de un
dispositivo, y como máximo 1.024 dispositivos por ejecución; cuando hay más, la ejecución siguiente empieza después del último dispositivo que
sondeó la anterior, así que a todos se llega por turnos, y un dispositivo que no cupo en una ejecución conserva su resultado anterior. Lo que
vuelve se guarda como texto sin formato en el panel del dispositivo (*Certificados y páginas web*) y alimenta los cuatro hallazgos de arriba.
Desactivar la sonda elimina lo que encontró, y un puerto que se cierra pierde su resultado en la siguiente ejecución. Un dispositivo en el que
ningún puerto respondió (ocupado, reiniciándose) conserva su resultado anterior hasta que vuelva a responder. El certificado solo se lee, nunca se
confía en él: no se envía nada por estas conexiones salvo el `GET /`.

## Versiones de software: fin de soporte y exploits conocidos

Cuando DENIS escanea los puertos de un dispositivo, lee también lo que los servicios dicen de sí mismos: el **banner** que un servidor SSH (22),
FTP (21) o SMTP (25) envía al conectarse, y las **cabeceras `Server` / `X-Powered-By`** de un servidor web en 80, 8000, 8080 u 8888. Es una
conexión corriente adicional por cada puerto abierto de esos tipos (una petición `HEAD /` para los servidores web); nunca ocurre en dispositivos
industriales ni en rangos excluidos, que no se escanean en absoluto. Los banners se guardan como texto sin formato (sin caracteres de control,
200 caracteres como máximo) y se muestran en el panel del dispositivo.

Los **banners ampliados** (Telnet 23, MySQL/MariaDB 3306, SMB 445, MSSQL 1433) se leen igual, con una o dos conexiones más cada uno, solo para un
puerto que el escaneo ya encontró abierto; están activados de forma predeterminada, y `--no-extended-banners` los desactiva para un administrador
que prefiera no conectar en absoluto a esos puertos concretos. El banner de Telnet, la compilación de Windows de SMB (leída del desafío NTLMSSP
de un SMB2 Session Setup, la misma técnica que `smbclient`/`smb-os-discovery` de nmap) y la compilación de SQL Server de MSSQL (de un intercambio
PRELOGIN de TDS) se conservan como evidencia en el panel del dispositivo; el saludo de MySQL/MariaDB da un producto y una versión reales como los
demás de abajo. Los números de compilación de Windows/SQL Server (todavía) no se comparan con datos de fechas de soporte ni de CVE: eso necesita un
tipo de correspondencia distinto del de los productos con versiones semánticas de abajo.

De un banner DENIS toma un **producto y una versión** (OpenSSH, Dropbear, nginx, Apache HTTP Server, PHP, OpenSSL, lighttpd, IIS, Exim, ProFTPD,
vsftpd, MySQL, MariaDB) y le hace dos preguntas. **Si no hay versión en el banner, no se afirma nada.**

* **¿Todavía tiene soporte esta versión?** (`eol_software`, `eol_soon`.) De [endoflife.date](https://endoflife.date): fechas de soporte de nginx,
  Apache HTTP Server, PHP, OpenSSL, Exim y ProFTPD, actualizadas semanalmente de forma predeterminada (Ajustes → Datos → Versiones de software).
  Una versión cuya fecha ha pasado es un hallazgo; una que termina en 90 días es uno de gravedad baja. OpenSSH, lighttpd, vsftpd, Dropbear, MySQL
  y MariaDB no tienen fechas de soporte publicadas incorporadas, así que nunca se juzgan así.
* **¿Está en el rango de una vulnerabilidad que se está explotando?** (`kev_software`.) Del catálogo *Known Exploited Vulnerabilities* de CISA, con
  los rangos de versiones afectadas de NVD y una puntuación de probabilidad de explotación de EPSS de FIRST.org una
  vez descargado su archivo; solo se incluyen
  las CVE cuyos rangos de NVD son limpios y de un solo producto. Se entrega como una lista **corta y de alta confianza**, no como las mil CVE de un
  escáner, y se puede ampliar de dos maneras desde Ajustes → Datos → Versiones de software:
  * **Actualizar ahora** descarga el catálogo actual de CISA en directo, busca los rangos en NVD y descarga las
    puntuaciones EPSS, para los mismos productos
    reconocidos de arriba; a su lado hay una actualización automática, activada de forma predeterminada como la
    actualización de fechas de
    soporte (puede tardar uno o dos minutos, porque NVD limita la frecuencia por CVE; desactívela allí si prefiere no contactar con esos tres
    sitios). Desde la 4.11.0 se ejecuta **a diario** donde estos ajustes nunca se guardaron; una instalación que
    alguna vez los guardó conserva su intervalo, también uno semanal, hasta que usted elija allí *Diaria*. A NVD solo
    se le pregunta por una CVE nueva en la lista, cuya fila cambió CISA o cuya última respuesta tiene un mes. Una
    actualización se fusiona con la lista anterior: una CVE cuya consulta a NVD falló esta vez (un tiempo de espera
    agotado o una
    petición rechazada) conserva su entrada anterior, y una actualización que vaciaría la lista, o la reduciría a menos de la mitad mientras
    fallaban consultas, se rechaza y la lista anterior sigue en uso. Se ejecuta una actualización cada vez; pulsar **Actualizar ahora** mientras
    se ejecuta una lo dice. Una entrada en vivo que la lista entregada ya tiene (la misma CVE y producto) se cuenta una vez.
  * **CVE personalizadas**: añada una a mano (id de CVE, producto, nombre, fecha, una versión exacta o un rango) para software del que DENIS todavía
    no entrega datos, o una que quiera marcar antes de la siguiente versión. Se compara exactamente como la lista de
    arriba. Una coincidencia con su propia entrada dice «en su propia lista» y no «en la lista de CISA» (4.11.0).

Una fila de un resultado de escáner importado con una CVE se compara con **todo** el catálogo de CISA, también con las
entradas para las que DENIS no tiene rango de versiones (4.11.0; antes, solo con la lista corta). El catálogo se
entrega con DENIS, así que esto funciona también en una instalación que nunca se conecta fuera; cuenta el más reciente
entre el entregado y el actualizado. Hay tres respuestas para una CVE: *en la lista* (de CISA, con el día en que se
añadió, el día que CISA fijó para actuar y lo que pide; o de su propia lista), *no está en la lista*, según la fecha
de los datos, que se muestra, y *no se puede determinar* cuando no se pudo leer una lista guardada. Una entrada de su
propia lista nunca se atribuye a CISA. En la consola de un cliente que usted aloja dice «la lista de su proveedor»,
sin el nombre que usted dio a la entrada; el cliente no ve la lista ni sus notas y no puede cambiarla.

Cuando una actualización trae CVE que ya nombran hallazgos guardados antes, DENIS genera **un solo aviso** con las
vulnerabilidades y los dispositivos (administradores, una vez por cada versión del catálogo).

**EPSS** (FIRST.org) dice qué probabilidad hay de que una vulnerabilidad se explote en los próximos 30 días. DENIS
descarga **un archivo con las puntuaciones de todas las CVE** (unos 3 MB, de `epss.empiricalsecurity.com`, que FIRST
señala como su lugar), con el mismo intervalo que la lista de arriba y nunca más a menudo; nunca pregunta por una CVE
concreta, así que nadie se entera de cuáles tiene usted. Las puntuaciones no se entregan con DENIS: hasta la primera
descarga no hay ninguna. Tienen un interruptor propio (4.11.0), que sigue al de la lista hasta que usted lo fija. Una
descarga cortada, demasiado grande o con otra forma no cambia nada y cuenta como ejecución fallida en la página
Estado. La puntuación se muestra con el día del archivo. Es contexto: no crea ningún hallazgo, y una baja nunca rebaja
un hallazgo que está en la lista de CISA.

Cada hallazgo enumera, por dispositivo, qué se leyó y qué significa (producto, versión, la serie de la versión y su fecha de fin, o la CVE y su
nombre; «used in ransomware campaigns» cuando CISA lo dice).

**Lea una coincidencia como «compruébelo», no como un veredicto.** Una distribución (Ubuntu, Debian, Red Hat…) suele corregir un fallo sin cambiar
el número de versión original, así que un banner que nombra una distribución se redacta en consecuencia («may have been fixed»). Un servicio
también puede anunciar una versión que no es la que está realmente instalada. *Comprobar de nuevo* vuelve a escanear
el dispositivo, vuelve a
leer el banner y dice si sigue anunciando esa versión; *Aceptar este riesgo…* funciona como con cualquier hallazgo.

**De dónde vienen los datos y cómo se guardan.** `data/vulndata.json` se entrega dentro de DENIS (su fecha se muestra en *Ajustes* → *Datos* →
**Versiones de software**). Lo construye `tools/build-vulndata.py` (necesita `curl`), que puede ejecutar usted mismo: descarga las tres fuentes,
conserva una CVE solo cuando sus rangos de versiones son inequívocos y escribe el archivo para que usted lo lea y lo confirme. El canal de CISA de
avisos de fabricantes solo contiene los más recientes, así que una reconstrucción conserva los más antiguos del archivo anterior (hasta 2000; los más viejos salen primero). La consola también
puede **actualizar** las fechas de soporte desde endoflife.date, semanalmente (activado de forma predeterminada; un administrador puede
desactivarlo) o a petición; la lista de explotadas conocidas se actualiza desde CISA, NVD y FIRST.org, a diario o como
usted lo fijó (arriba). Eso contacta con cuatro
sitios públicos y no envía nada sobre su red.
DENIS nunca envía una versión ni un nombre de dispositivo a ningún sitio para consultarlo.

## Adaptar las reglas a su red

En la página de **Reglas** (administradores):

* **Peso, puntuación mínima y umbrales**, como antes. Cada regla tiene además **Alertar solo desde la puntuación**: por debajo de ella esa regla solo
  se registra, sea cual sea el mínimo global. Entre los ajustes nuevos están el tamaño y la ventana de la ráfaga de `new_device_burst`, los
  intervalos de repetición de las reglas de OT y a cuántos niveles Purdue de distancia se considera un salto. Las reglas de servicios de IA tienen
  dos (4.8.0, ambos una **mejor estimación**): `ai_upload_mb` (de forma predeterminada 20 MB enviados a un servicio de IA por un dispositivo en un
  día) y `ai_upload_big_mb` (de forma predeterminada 200 MB: el umbral mayor, que se aplica también a un servicio marcado como Permitido); vea
  [`upload_to_ai_service`](#upload_to_ai_service-una-gran-subida-a-un-servicio-de-ia-necesita---flows-y-dns-pasivo). Las decisiones por servicio de IA
  no son un ajuste de la regla: son [su política](ai-visibility.md#su-política-por-servicio-de-ia).
* **Excepciones**, por regla: vea [Excepciones](#excepciones) más abajo.
* **Silenciar esta regla para este dispositivo…**, en la propia alerta (su cuadro de diálogo de detalles, en **Más**; administradores; llamado *No
  volver a alertar por esto* antes de la 4.6.0, y *Añadir excepción* en notas más antiguas): añade la excepción correcta para esa alerta exacta,
  sin ir a la página de Reglas, y confirma la alerta en el mismo paso. Pregunta primero: el formulario dice que las alertas posteriores de la regla
  para ese dispositivo **no se almacenan ni se cuentan** (a diferencia de *Esto es normal*, que las conserva, silenciosas), pide un motivo
  (rellenado con la propia alerta) y una marca de verificación. Lo que añade depende de la regla: una excepción de ámbito de dispositivo para una
  regla corriente, que termina pasado el tiempo elegido en el formulario (**30 días**, **90 días**, preseleccionado, **1 año** o **sin caducidad**);
  el dispositivo que alerta añadido a las excepciones propias de esa regla de TI (`it_watch`); o el **emisor** (quien
  envió el comando, no necesariamente el dispositivo bajo el que se archiva la alerta; el formulario lo nombra)
  añadido a los emisores permitidos de esa regla de OT
  (`ot_command_watch`). Cuando el emisor no se puede determinar con seguridad, por ejemplo después de que su dirección
  de hardware se dividiera en dos dispositivos, no se añade nada y el formulario lo dice. Las excepciones propias de
  una regla de TI o de OT **no tienen caducidad** (verificado en el código: esas listas no se
  juzgan por una fecha de fin), y el formulario lo dice en lugar de ofrecer una elección. Antes de la 4.6.0 la confirmación llamaba permanente a la
  excepción aunque la de una regla corriente terminaba a los 90 días.
* **Reglas de OT** ([guía de OT](ot-guide.md#reglas-de-ot)): diga a DENIS sobre qué comandos alertar, para qué objetivos y de qué emisores nunca.

*Restablecer todo a los valores predeterminados* devuelve pesos, umbrales y puntuaciones mínimas a sus valores predeterminados y **conserva** sus
excepciones y reglas (son su contenido, no un ajuste fino). Desde la 4.5.0 mantiene también desactivada una regla que usted marcó como revisada entre
las reglas nuevas, y una regla que la actualización 4.4.1 desactivó al terminar su prueba («N reglas que usted mantenía desactivadas siguen
desactivadas»): antes, un restablecimiento las activaba. `DELETE /api/rules` de la API hace lo mismo (antes de la 4.5.0 quitaba además las
excepciones, los horarios y los demás ajustes).

Eliminar una de sus reglas quita también sus excepciones, así que una regla posterior con el mismo id empieza limpia y la exportación de reglas de
esta instalación siempre se puede volver a importar (un archivo más antiguo que aún nombre una regla así se importa, con la clave listada como
ignorada). Cuando dos personas editan la misma regla, el segundo guardado se rechaza con «this rule was changed since you opened it» en lugar de
sobrescribir el primero; una regla eliminada entretanto no la recupera un editor que se quedó abierto.

**Una regla creada por un DENIS más nuevo** (después de volver a una versión anterior, por ejemplo una regla `denis.rule/2` en 4.4) figura en la
parte superior de la página de Reglas y **se conserva intacta**: ningún guardado la elimina ni la cambia, y una regla nueva no puede tomar su id.
Cuando los propios ajustes de reglas guardados fueron escritos por un DENIS más nuevo y no se pueden leer, la detección funciona con los valores
predeterminados, la página lo dice y DENIS se niega a guardar sobre ellos hasta que se vuelva a actualizar.

## Excepciones

Una excepción dice a una regla que guarde silencio sobre algo. Desde la 4.4 cada excepción tiene caducidad, motivo, ámbito y una cifra de «última
coincidencia», y todas están en una sola lista (**Reglas → Excepciones**, con filtros).

![La lista de excepciones: una que termina pronto, una que ha caducado y se muestra atenuada, y una sin fecha de fin](../../docs/img/rule-exceptions.png)

* **Ámbito.** Un **dispositivo** (por nombre), un **tipo de dispositivo**, una **etiqueta**, una **red** (`10.0.5.0/24`) o un **sitio** (todos los
  dispositivos de un sitio; la red local cuenta como sitio). Cualquiera de los cuatro primeros también se puede **limitar a un sitio**, así que
  «cámaras» puede significar las cámaras de una sucursal. En las alertas industriales cuenta también el dispositivo **emisor**, así que exceptuar la
  estación de ingeniería silencia sus comandos de control. Una alerta exceptuada no se almacena en absoluto.
* **Motivo.** Obligatorio en toda excepción nueva, hasta 200 caracteres (¿qué hace que esto sea normal?). La vía rápida desde una alerta lo rellena
  con la propia alerta.
* **Caducidad.** El formulario ofrece **30 días**, **90 días** (el predeterminado), **1 año** o **sin caducidad**. Una excepción deja de aplicarse
  **en** su segundo de caducidad. Entonces se **muestra, atenuada, como «expired on ...»**, y **DENIS nunca la elimina**: usted la renueva (una nueva
  caducidad contada desde ahora, una entrada de auditoría) o la elimina (la única forma de que desaparezca, una entrada de auditoría). Mientras está
  caducada, una alerta que habría cubierto se genera como de costumbre y los juicios dicen **excepción caducada**, nombrándola, en lugar de no decir
  nada. La página de Reglas muestra una pequeña línea cuando hay excepciones que terminan en 14 días o que han terminado.
* **Quién y cuándo.** La excepción registra quién la hizo y cuándo. DENIS lo rellena por sí mismo, a partir de la cuenta que la guarda, en todas las
  formas de crear una excepción (el formulario, `PUT /api/rules`, una importación con motivo, un borrador de Ask DENIS); una petición no puede nombrar
  a otro autor ni subir las cifras de última coincidencia, y una lista que se devuelve conserva lo almacenado. Crear una mantiene la autorización que
  siempre tuvo (el administrador; un enlace remoto necesita la clase Configure); las opciones de caducidad no añaden ningún paso. Un administrador
  limitado a algunos sitios puede añadir, renovar y eliminar solo excepciones de los sitios que puede cambiar (una excepción de sitio, o un
  dispositivo de un sitio así) y ve solo las de los sitios que puede leer; una que no nombra ningún sitio es para quien lee todos los sitios.
* **Última coincidencia.** Cada excepción muestra cuándo silenció una alerta por última vez y cuántas ha silenciado. DENIS cuenta en memoria y
  escribe las cifras en la base de datos **como máximo una vez por minuto**, en una sola fila para todas las excepciones (nunca una escritura por
  alerta y nunca en las propias reglas), así que un reinicio puede perder como mucho el último minuto de recuento.
* **Lo que una excepción no cambia.** La excepción de un administrador sigue descartando las alertas de su regla, como siempre.
  «Esto es normal» ([más abajo](#esto-es-normal-y-qué-tan-útil-es-cada-regla)) sigue sin poder silenciar nunca las reglas que nunca deben estar en
  silencio, sea cual sea el ámbito o la caducidad. Esas decisiones figuran junto a las excepciones, de solo lectura.
* **Archivos antiguos.** Un archivo de reglas, una exportación o un ajuste almacenado anterior a la 4.4 se importa sin cambios: sus excepciones no
  tienen caducidad ni motivo, se muestran como **sin caducidad** y se aplican exactamente como antes. La importación no pide un motivo de una
  excepción de la forma antigua (un archivo que lleva un `format_version` que este DENIS lee es una importación, y una excepción en él con solo un
  tipo, un valor y una nota se conserva tal como está; una con motivo propio conserva su motivo y caducidad, pero su autor es la cuenta que la
  importa y sus cifras de última coincidencia empiezan en cero); cualquier otra excepción *nueva* enviada a `PUT /api/rules` sin motivo se rechaza,
  y sin `expires_at` recibe los 90 días. Una exportación lleva todos los campos nuevos, incluidas las cifras de última coincidencia; desde la 4.6.2
  una importación mediante `PUT /api/rules` no toma el autor ni las cifras del archivo.
* **API.** `GET /api/rules/exceptions?rule=&kind=&site=&state=&text=` (`state` es `active`, `expiring` para los próximos 14 días, `expired` o
  `no_expiry`; `site=local` es la red local; una excepción que no nombra ningún sitio se aplica a todos y se lista para cada uno) enumera todas las
  excepciones que quien llama puede leer, con `id`, `rule`, `kind`, `value`, `site`, `reason`, `expires_at`, `state`, `created_by`, `created_at`,
  `last_matched_at` y `match_count`, y un `summary` de cuántas están por terminar o caducadas. `POST /api/rules/exceptions` crea una (`rule`,
  `kind`, `value`, opcionalmente `site` y `note`, `reason` obligatorio y `expires_in_days`, `expires_at` o `no_expiry: true`);
  `POST /api/rules/exceptions/{id}/renew` renueva; `DELETE /api/rules/exceptions/{id}` elimina. Cada una escribe la entrada de auditoría
  `rules.exception_add`, `rules.exception_renew` o `rules.exception_delete`.

## Verificar una corrección y aceptar un riesgo

Cada hallazgo de la página de **Hallazgos** tiene dos botones.

**Comprobar de nuevo** (editores y administradores) vuelve a mirar y responde por dispositivo:

| Respuesta | Significado |
|---|---|
| **Corregido** | para un puerto abierto: DENIS acaba de escanear el dispositivo y el puerto está cerrado. Para un hallazgo del registro (sin responsable, sin revisar, garantía…): el registro ya no lo muestra. |
| **Sigue presente** | se escaneó ahora mismo y el puerto sigue abierto, o el registro todavía lo muestra |
| **Sin respuesta** | el dispositivo no respondió al escaneo (puede estar apagado), así que *no se confirma nada*: un dispositivo que calla no se trata como «corregido» |
| **Excluido de los escaneos** | la dirección está dentro de un rango `--exclude`: DENIS nunca lo sondea |
| **No escaneado** | los dispositivos industriales **nunca** se escanean (compruebe el dispositivo y actualice sus puertos a mano); o este DENIS no puede sondear (modo de lector `denis serve`, o `--passive-only`), y en ese caso lo dice |

La lista de puertos nueva se escribe también en el registro. Puede verificar un dispositivo (el botón *Verificar* de la lista de aceptados) o todos
los dispositivos de un hallazgo.

Un hallazgo muestra además **Seen in incident #12** por cada [incidente](incidents.md#hallazgos-relacionados) en el que apareció uno de sus dispositivos
(todavía abierto, o activo en los últimos 30 días). Es un enlace, no un estado: resolver el incidente no cierra el hallazgo, y corregir el hallazgo
no cierra el incidente.

**Aceptar este riesgo…** (solo administradores, porque es una decisión sobre el riesgo) quita de un hallazgo los
dispositivos elegidos y registra
quién lo aceptó, cuándo, **por qué** (obligatorio: es lo que lee un auditor) y por cuánto tiempo (30, 90, 180 días, un año o hasta que se retire).
Los riesgos aceptados figuran bajo los hallazgos con su fecha de fin (destacada cuando está a menos de dos semanas) y se pueden **retirar** en
cualquier momento. Cuando se agota el plazo, el hallazgo vuelve a contar por sí solo. Una decisión solo existe mientras existe el problema: si el
dispositivo se corrige, la entrada dice *the problem is gone*.

**Los riesgos aceptados se vigilan** (una vez por hora, en segundo plano):

* **Avisos antes del final**: un evento `risk_expiring` (gravedad baja, para que pueda ir a sus canales de notificación) 14 días y otra vez 3 días
  antes de que termine una decisión, y `risk_expired` cuando ha terminado y vuelve a contar.
* **Algo nuevo bajo una decisión antigua**: una decisión cubre todo el hallazgo en ese dispositivo, también una vulnerabilidad o un
  producto que aparezca allí más tarde. Cuando eso ocurre, un evento `risk_changed` (gravedad media) y una entrada de auditoría
  (`risk.changed`, por *system*) nombran una vez lo que es nuevo; la decisión en sí permanece hasta que una persona la cambie.
* **Nuevas comprobaciones**: una vez al día, DENIS vuelve a escanear los hallazgos de *puerto abierto* aceptados (solo esos dispositivos, nunca los
  industriales, y solo cuando la consola puede escanear), así que una corrección se detecta sin que nadie pulse *Verificar*.
* **Problema desaparecido**: un evento `info` `risk_gone` y una entrada de auditoría (`risk.gone`, por *system*) cuando el problema ya no está. La
  decisión nunca se retira automáticamente: eso sigue siendo decisión de una persona. Si el problema vuelve y desaparece otra vez, se vuelve a
  anotar.
La aceptación se escribe en el [registro de auditoría](tour.md#registro-de-auditoría-administradores) (`risk.accept` / `risk.revoke`, con el motivo), y los
riesgos aceptados aparecen en los **informes guardados** y como `denis_accepted_risks` en `/metrics`. API: `GET/POST /api/risk-acceptances`,
`DELETE /api/risk-acceptances/{id}`, `POST /api/findings/{id}/verify` (vea la [referencia de la API](api.md)). Eliminar un dispositivo, o *borrar
todos los datos*, quita sus riesgos aceptados.

## Cuando la detección está sobrecargada

Cada regla se cronometra. Cuando una regla es mucho más lenta que su presupuesto (más de cuatro veces, en tres de sus últimas seis ejecuciones),
retrasa toda la detección, y después la captura puede perder paquetes. Lo que DENIS hace entonces es **elección suya** (página de Reglas, **Ajustes
para todas las reglas**, **Protección del rendimiento**; los administradores lo cambian y se audita):

* **Pausar la regla que sobrecarga la detección** (el predeterminado para las reglas de TI integradas más nuevas y para sus propias reglas de TI):
  se omite la única regla lenta, todas las demás siguen funcionando y nada es silencioso: la página de Estado dice qué regla se pausó y por qué, la
  página de Reglas la marca como **En pausa: demasiado lenta**, los administradores reciben un aviso (como máximo uno por regla cada seis horas) y
  el registro de auditoría lo anota. A los 30 minutos DENIS vuelve a probar la regla con un poco de trabajo, y cuando tres ejecuciones seguidas son
  lo bastante rápidas **se reanuda sola** (también auditado); una regla que vuelve a ser lenta espera más, también tras un reinicio. Un
  administrador puede volver a activarla en cualquier momento con **Ejecutar de nuevo** en los detalles de la regla, o en Estado, Reglas de
  detección.
* **Mantener todas las reglas en marcha y aceptar que se puedan perder paquetes:** no se pausa nada, solo se advierte sobre la regla, y la pérdida
  de paquetes se comunica en la página de Estado y mediante un aviso.

Las **reglas industriales** tienen su propio ajuste, cuyo valor predeterminado es *solo advertir*: una regla industrial pausada deja de vigilar su
red industrial, así que DENIS pausa una solo si usted lo elige, tras una advertencia fuerte.

**Algunas reglas nunca se pausan**, elija lo que elija, solo se advierte sobre ellas: todas las reglas que nunca se silencian (lista de amenazas,
DHCP y anuncios de router no autorizados, cambios de DHCP, barridos, segmentación, cambios de huella, una puerta de enlace cambiada, y las reglas
industriales de comandos y escrituras), las reglas industriales críticas para la seguridad (`ot_program_upload`, `ot_concurrent_masters`,
`ot_identity_changed`), `dns_threat_domain`, `threat_list_domain`, `threat_list_url`, `threat_list_address`, `inbound_then_fetch`, `mac_flood`,
`llmnr_nbns_responder` y las reglas de las que se construyen, y todas las reglas integradas de la 4.2 y anteriores. La lista completa, los números y
las métricas están en [Operaciones](operations.md#cuando-una-regla-se-pausa-o-la-detección-está-sobrecargada). La pérdida de paquetes por sobrecarga se
comunica: la página de Estado la muestra y se envía un aviso de gravedad alta cuando se perdió tráfico mientras la detección iba muy retrasada.

## Confirmaciones y falsos positivos

**Confirme** una alerta una vez atendida, opcionalmente con un motivo (*resolved*, *false positive*, *expected behaviour*). Deja de contar para el
riesgo del dispositivo (y puede *Deshacer*). Elegir *false positive* o *expected behaviour* ofrece añadir en el mismo paso la excepción
correspondiente. Se pueden marcar varias alertas y confirmarlas juntas, y el mismo tipo de alerta repetido para el mismo dispositivo se pliega en una
fila que se puede desplegar.
Para un patrón inofensivo recurrente, prefiera bajar el peso de esa regla o subir `--min-score` antes que ignorar las alertas. Las repeticiones se
suprimen con enfriamientos, así que una alerta no es una avalancha.

## Esto es normal, y qué tan útil es cada regla

En el cuadro de diálogo de una alerta, **Esto es normal…** (editores y administradores) cierra la alerta como comportamiento esperado y deja fuera de
la lista las alertas posteriores parecidas. Usted elige la amplitud (*esta regla en este dispositivo*; *este dispositivo y este destino*; *todo lo
corriente en este dispositivo*) y la duración (90 días de forma predeterminada, de 1 a 365), con una nota opcional. Un administrador de toda la
instalación (no un administrador de sitio ni un token de API) también puede elegir **Sin caducidad (solo administradores)** (4.6.2): la consola
advierte entonces de que una excepción así oculta para siempre las alertas posteriores del mismo tipo, hasta que alguien la quite en *Reglas →
Suprimidas por «Esto es normal»*, donde figura como *Sin caducidad*. No se elimina nada: las alertas cubiertas se almacenan como entradas
silenciosas con el motivo y quién hizo la excepción, **Mostrar silenciosas** las enumera, y el resumen diario y los contadores las cuentan. Nunca
cubre lo que siempre debe verse: las alertas de reclamación de dirección y de dispositivo nuevo, un puerto arriesgado, una dirección de la lista de
amenazas, una gran transferencia, sus propias reglas (tienen sus propias excepciones) y las alertas industriales de gravedad alta; la elección de todo
el dispositivo nunca cubre ninguna alerta industrial ni de gravedad alta. Un administrador quita una excepción en *Reglas → Suprimidas por «Esto es
normal»*, y una caducada deja de aplicarse por sí sola.

![Esto es normal: con qué amplitud, durante cuánto tiempo](../../docs/img/this-is-normal.png)

DENIS cuenta además, por regla y por día, qué fue de cada alerta: cuántas se generaron, se mantuvieron en silencio, se atendieron (*resolved*, *false
positive*, *expected*), se cerraron automáticamente o se pusieron en un incidente, y cuántas nadie revisó pasada una semana. **Reglas → Qué tan útil
es cada regla** muestra los últimos 30 o 90 días con un enlace CSV. Solo se guardan recuentos (ninguna dirección), durante 400 días, en este sistema;
no se envía nada a ninguna parte. Una regla de la que se generaron al menos 20 alertas y sobre menos de una décima parte se actuó recibe una
sugerencia: suba su umbral, límitela a un perfil o pásela al resumen. «Se actuó» significa cerrada como resuelta; una alerta que nadie miró no se
cuenta como falsa alarma.

![Qué tan útil es cada regla](../../docs/img/rule-outcomes.png)

API: `POST /api/alerts/{id}/normal`, `GET /api/rules/normal/suppressed`, `GET /api/rules/outcomes` (y `.csv`); vea la
[referencia de la API](api.md). Los ajustes que mantienen las alertas rutinarias en silencio por sí solos están en
[Alertas](alerting.md#lo-que-denis-mantiene-en-silencio).

## Pruebas (eliminadas en la 4.4.1)

DENIS 4.4.0 podía poner una regla en *prueba*: se juzgaba como de costumbre y sus alertas solo se contaban. Desde la 4.4.1 **no hay prueba**: una
regla está activada o desactivada, con un interruptor en cada fila, y lo que está activado juzga y genera alertas. Así el interruptor tiene un solo
significado.

* **Una regla que estaba en prueba cuando arrancó la 4.4.1 se desactiva** (una regla integrada recibe peso 0, una regla propia se guarda
  desactivada), una sola vez, con una entrada en el registro de auditoría (`rules.trial_ended_by_update`) y **un aviso en el centro de
  notificaciones que nombra las reglas**. Queda desactivada, no activada, porque una regla en prueba nunca envió una alerta: activarla en silencio
  iniciaría notificaciones, incidentes y respuestas que nadie aceptó. Actívela con su interruptor cuando quiera. No se pierde nada: los registros de
  lo que se habría generado siguen almacenados como registros corrientes y los recuentos por día siguen en los recuentos de *Qué tan útil es cada
  regla* (la columna `trial` de su CSV se mantiene, con los valores de los días anteriores a la 4.4.1).
* **La API.** `PUT /api/rules/trial/{rule}` y `PUT /api/rules/trial-default` responden `410 Gone` (*Trials were removed in 4.4.1; turn the rule on
  or off instead.*); `GET /api/rules/trial` responde una lista vacía. Las claves `trial` y `trial_default` de `PUT /api/rules` se aceptan y se
  **ignoran** (la respuesta las enumera como `ignored`), así que un archivo de reglas exportado por la 4.4.0 todavía se importa. El motivo juzgado
  `trial` se mantiene como palabra para el historial de datos antiguos (*prueba (antes de la 4.4.1)*).

## Reglas nuevas en una versión

Una versión puede traer reglas nuevas. En una instalación que ya existía, **una regla nueva en una versión llega desactivada**: no juzga nada y no se
cuenta como detección activada hasta que usted la active. Es así a propósito: una regla nueva nunca empieza a generar alertas por sorpresa. Una regla
nueva no tiene sección propia ni estado de espera: está en su grupo entre las demás reglas, **desactivada**, y lleva una pequeña marca.

![El filtro Nuevas en la 4.4.0 con su franja: Activar todas, Activar las recomendadas, Marcar todas como revisadas, y la marca en cada regla nueva entre las demás de su grupo](../../docs/img/rules-new.png)

* **La marca.** **Nueva en la 4.4.0** (la versión que instaló, tal como la dice el registro de cambios) después del nombre de la regla, con
  **Recomendado** al lado cuando la regla tiene pocas falsas alarmas. La marca desaparece cuando usted **activa la regla** (su interruptor, o
  *Activar todas*) o **la marca como revisada** (*Marcar como revisada* en sus detalles, o *Marcar todas como revisadas*), y nunca vuelve; una
  regla que vuelva a desactivar no la recibe de nuevo. Una regla que llegue en una versión posterior lleva la marca de esa versión.
* **El filtro y la franja.** El filtro **Nuevas en la 4.4.0 (n)** muestra solo las reglas que todavía llevan la marca, y una línea encima de la
  lista dice **n reglas nuevas llegaron con la 4.4.0 y están desactivadas** con tres botones: **Activar todas n**, **Activar las m recomendadas** y
  **Marcar todas como revisadas** (esto solo quita las marcas; no se activa nada). Cada uno responde con un aviso que tiene **Deshacer**. La
  etiqueta y la franja desaparecen con la última marca. Un lector ve la frase sin los botones. En una instalación nueva la franja dice *Las 2 reglas
  recomendadas de la 4.4.0 están activadas. Otras 10 están desactivadas.*
* **El interruptor decide.** Activar una regla nueva con su interruptor la activa y además registra la decisión (auditada como `rules.new_accept` con
  `mode: "switch"`); en la 4.4.0 el interruptor de una regla que todavía esperaba respondía *activada* y no cambiaba nada, lo que corrige la 4.4.1.
* **El aviso.** La vista general muestra *4.4.0 trajo n reglas nuevas. Están desactivadas.* con el enlace *Revisarlas* (al filtro, también
  `#rules/new`), y el resumen diario dice *n reglas nuevas de la 4.4.0 están desactivadas hasta que las active.* Ambos desaparecen con la última
  marca.
* **Una instalación nueva** recibe activadas las reglas nuevas *recomendadas*; las demás están desactivadas como en una actualización. Una base de
  datos cuenta como nueva cuando la creó una compilación que conoce este conjunto de reglas (su registro de instalación lleva `rule_set` 4.4 o
  posterior, también en una compilación preliminar que todavía tiene la versión 4.3.0); cualquier otra base de datos es una actualización. El primer
  arranque escribe esa decisión una sola vez (ajuste `rules.intake`), así que no puede cambiar después.
* **Activar por sí solas las reglas recomendadas de una versión nueva** (*Ajustes para todas las reglas*, **desactivado de forma
  predeterminada**). Cuando está activado, las reglas recomendadas que trae una versión se activan solas, una vez, con una entrada de auditoría
  (`rules.new_auto`); las demás siguen desactivadas. Sin este ajuste **no se activa nada por usted**.

Por dentro, una regla nueva sobre la que nadie ha decidido tiene el peso 0 (lo mismo que desactivarla), y la regla no se ejecuta en absoluto cuando
tiene una fila de impacto de procesamiento propia (no se mide y no se muestra como en ejecución en Estado). Decidir solo registra la decisión
(ajuste `rules.intake`, y `rules.accepted_version` una vez que nada lleva la marca); la regla arranca en la siguiente recarga de las reglas, en
segundos. Una regla que usted ya había puesto en peso 0 sigue desactivada. Las reglas que no son nuevas no se tocan de ninguna forma.

API: `GET /api/rules` lleva `since`, `recommended`, `new`, `never_quiet`, `paused` e `impact` para cada regla y `new_rules` (`{version, release,
total, off, recommended_off, origin}`) arriba; `GET /api/rules/new` (cualquier lector con sesión iniciada) enumera las reglas nuevas con su estado
(`waiting`, `on`, `off`); `POST /api/rules/new/accept` con `{mode: all|recommended|ids|reviewed|undo, ids?}` (`all` activa todas las reglas nuevas,
`recommended` las recomendadas, `ids` las nombradas, `reviewed` quita las marcas y no activa nada, `undo` deshace una decisión: las reglas son
nuevas y vuelven a estar desactivadas; `trial` se rechaza con 400 *trials are no longer offered*, `off` es el nombre antiguo de `reviewed`) y
`PUT /api/rules/new/auto` con `{enabled}` (administrador; clase Configure en un maestro remoto). Se audita como `rules.new_accept`,
`rules.new_reviewed` y `rules.new_auto_setting`. Vea la [referencia de la API](api.md).

## Impacto de procesamiento

![Filas de la página de Reglas: una regla pausada por la protección contra sobrecarga con Ejecutar de nuevo, una regla que siempre alerta y una regla nueva con su marca y sus detalles](../../docs/img/rules-row.png)

El **impacto de procesamiento** es cuánto de su presupuesto de tiempo usó una regla en sus últimas comprobaciones en esta máquina. Cada regla tiene
un presupuesto por comprobación (una ventana de tráfico o un volcado del inventario): *Bajo* significa menos de una décima parte, *Medio* menos de la
mitad, *Alto* la mitad o más. *Aún sin medir* significa que la regla no se ha ejecutado desde que arrancó DENIS (una regla desactivada no se
ejecuta); *Sin cronometrar* es una regla que funciona con un temporizador cada pocos segundos, no con el tráfico, y no cuesta casi nada. La palabra
está en **cada** fila de regla, con una descripción emergente que da las cifras (*0,4 ms de 1 ms por comprobación*) y dice cuándo la regla se
cronometra junto con otras de la misma pasada (una regla de la 4.2 o anterior comparte una pasada con sus vecinas, y sus propias reglas de un mismo
tipo comparten una cifra). Sustituye a la columna *Coste* de la 4.4.0, que era la *clase* de coste para la que se construyó una regla y solo se
mostraba para las reglas nuevas; ahora la cifra se mide y es la misma para todas.

Una regla que supera con mucho su presupuesto retrasa toda la detección; lo que DENIS hace entonces se configura en *Protección del rendimiento* en
*Ajustes para todas las reglas* (vea [Cuando la detección está sobrecargada](#cuando-la-detección-está-sobrecargada)). Una regla que la protección pausó sigue
**activada** en sus ajustes, muestra la marca **En pausa: demasiado lenta** y, en sus detalles, el botón **Ejecutar de nuevo**. Las mismas cifras, en
milisegundos, están en Estado, en *Reglas de detección*; el servidor calcula la palabra (`impact` de `GET /api/rules`:
`{word: low|medium|high|not_measured|not_timed, budget_micros, measured_micros, shared_with}`).

## ¿Qué cambiaría esto?

Antes de guardar un **peso**, una **puntuación mínima**, una **excepción** o el **estado** de una regla (activada, desactivada), DENIS puede decir lo
que el mismo cambio habría hecho a las alertas de los últimos 30 días, por ejemplo: *Over the last 30 days this would have raised 12 alerts instead of
40 alerts (28 fewer, 2 of them ones you acted on).* Es una lectura: no cambia nada y nunca impide guardar.

* **Dónde aparece.** Un pequeño recuadro *¿Qué cambiaría esto?* bajo el peso y *Alertar solo desde la puntuación* de una regla (también cuando usa
  los botones *Más silenciosa / Normal / Más fuerte*), bajo la puntuación mínima general, bajo el formulario que añade una excepción (en cuanto elige
  qué exceptuar, antes de pulsar *Añadir*) y en el cuadro de diálogo de una regla suya guardada cuando la desactiva. Espera un momento tras la
  última pulsación, hace una pregunta cada vez, muestra *Comprobando los últimos 30 días…* mientras trabaja y dice *Could not check what this would
  change* si falla.
* **Qué cuenta.** Las alertas generadas en la ventana y las alertas que habría habido, la diferencia, cuántas de las eliminadas **usted atendió**
  (confirmadas por una persona, parte de un incidente, o parte de un incidente que recibió una respuesta; una alerta cerrada por el tiempo no cuenta
  como atendida), los tres dispositivos que más cambian y una cifra por día.
* **Por qué es exacto.** Una alerta se almacena con su regla, su dispositivo, su hora y su puntuación después del peso de la regla, y las
  puntuaciones mínimas y las excepciones se aplican en el único lugar donde se almacena una alerta. Así, la puntuación almacenada, escalada por el
  peso nuevo dividido por el peso vigente y juzgada contra el nuevo mínimo o excepción exactamente como lo hace la vía de alertas, da lo que se habría
  generado. Dos salvedades, que dice la consola: se supone que el peso vigente en el momento de una alerta antigua es el peso guardado hoy (los
  ajustes no guardan historial), así que una puntuación puede variar en un punto en un límite; y un evento almacenado que los ajustes de hoy no
  explican (por ejemplo, porque el mínimo general cambió después) se **cuenta como fue** y se comunica como *do not fit today's settings*, así que un
  cambio que no cambia nada siempre da los recuentos almacenados.
* **Lo que no afirma.** No puede ver lo que nunca se almacenó. Un cambio que **aumenta** las alertas (un peso mayor, un mínimo menor, quitar una
  excepción, activar una regla) solo puede contar eventos que se almacenaron, así que dice *al menos* y que es un límite inferior. **Quitar una
  excepción** no se puede simular en absoluto (lo que ocultó nunca se almacenó), y tampoco un **parámetro** de un detector (un umbral, una ventana):
  depende de lo que DENIS ha aprendido sobre cada dispositivo, que no se guarda con cada alerta. Para esos la respuesta lo dice claramente y **no da
  ningún número**. Una regla desactivada que no tiene nada en el historial lo dice en lugar de mostrar 0.
* **Límites.** Se leen como máximo 30 días y 50.000 eventos almacenados, los más recientes primero, por páginas; si el tope detiene la lectura, el
  recuadro dice hasta dónde llegan los números. Solo se cuentan las alertas de los sitios que usted puede leer (un lector limitado a algunos sitios ve
  solo esas), y la llamada no escribe nada (una prueba la ejecuta sobre una base de datos abierta de solo lectura).

API: `POST /api/rules/what-if` con `{change, days?, site?}`, donde `change` es uno de `{kind: "weight", rule, value}`,
`{kind: "min_score", rule?, value}` (sin `rule`: el mínimo general; `value: null` quita el mínimo propio de una regla),
`{kind: "exception", rule, scope: {kind, value}}`, `{kind: "exception_remove", rule}`, `{kind: "mode", rule, state: "on"|"off"}` (`"trial"` ya no se
ofrece) o `{kind: "param"}`. Cualquier lector con sesión iniciada puede llamarla (rol de lector; tokens de API en el área *alerts*; la clase
Configure en un maestro remoto, como la ejecución de prueba). Vea la [referencia de la API](api.md).

## Por qué generó la alerta y por qué no

Dos preguntas que se hacen sobre una regla: *¿por qué recibí esto?* y *¿por qué esto no alertó?* DENIS responde a ambas a partir de lo que decidió,
sin añadir trabajo por cada paquete. El trabajo se hace donde se toma una decisión, nunca por paquete ni por registro.

![Un cuadro de diálogo de alerta con Por qué recibió esto abierto, y el bloque de Notificaciones con una línea por canal (una imagen anterior a la 4.6.0, cuando la sección se llamaba Por qué recibió esto)](../../docs/img/alert-why.png)

* **Por qué recibió esto.** Una alerta generada en la 4.4 o posterior lleva, en sus detalles, los ajustes que se le aplicaron: el peso de la regla,
  la puntuación mínima y de dónde venía (la propia de la regla, la de todas las reglas o la estándar), si las alertas silenciosas estaban activadas y
  el perfil de silencio del dispositivo, las excepciones que se comprobaron (nombradas, como máximo ocho, con el recuento del resto) y cuántas
  decisiones *Esto es normal* se comprobaron. Desde la 4.6.0 la ventana de la alerta las muestra en la sección cerrada **Puntuación y detalles de la
  regla** (hasta la 4.6.0 **Por qué recibió esto**, junto a **Por qué esta puntuación**), bajo *Cómo la juzgó la regla*, después de los motivos
  puntuados y con un enlace a la regla; un dispositivo de la lista de excepciones comprobadas se nombra, no se muestra como `device:20`. El
  encabezado de la sección dice la puntuación, el número de motivos, el mínimo y que no se aplicó ninguna excepción. Una alerta almacenada antes de la
  4.4 no tiene ese bloque y muestra allí solo sus motivos puntuados. Se escribe donde se almacena una alerta, y solo para una alerta que se genera;
  las propias reglas no cambian.
* **Por qué no alertó.** Cuando una regla decide no generar algo que iba a generar, DENIS lo anota: la regla, el dispositivo, la hora y el motivo. Se
  conservan las últimas 64 decisiones de este tipo de cada regla y un recuento por motivo. La misma decisión sobre el mismo dispositivo se fusiona en
  una línea con un recuento, así que un dispositivo retenido por un enfriamiento no expulsa a los demás. La lista **se guarda solo en memoria**:
  empieza vacía tras un reinicio, y la consola dice *since the last restart*. Nunca contiene más de 64 líneas de una regla ni líneas de más de 96
  reglas a la vez (la regla usada hace más tiempo sale primero); su memoria está declarada en el mismo presupuesto que las reglas nuevas (unos 0,7 MB
  como máximo).
* **Los motivos.** `learning` (el dispositivo, o toda la red tras *Restart learning mode*, todavía está aprendiendo; con los días que quedan),
  `below_min_score` (la puntuación estaba por debajo del mínimo), `exception` (una excepción que usted puso cubre el dispositivo; cuál y cuándo
  termina), `expired` (una excepción que usted puso cubriría el dispositivo, pero ha caducado, así que la alerta se generó), `cooldown` (la misma
  alerta se generó hace poco), `quiet` (registrada como entrada silenciosa; qué motivo silencioso), `normal` (usted la marcó como normal), `trial`
  (solo en registros de la 4.4.0: la regla estaba en una prueba), `held` (*regla nueva, desactivada*: una regla nueva que está desactivada hasta que
  usted la active), `paused_by_meter` (*en pausa: demasiado lenta*: la regla tardaba demasiado y la protección contra sobrecarga la pausó),
  `needs_traffic_analysis` (la regla necesita una fuente que no está activada), `excluded_type` (la regla deja fuera este tipo de dispositivo), `off`
  (la regla está desactivada), `waiting` (una regla con un recuento o una secuencia que aún no lo ha alcanzado) y, desde la 4.5, `needs_sequences`
  (*necesita Secuencias y recuentos*: una regla propia con un recuento o una secuencia mientras *Secuencias y recuentos* está desactivado; antes de la
  4.5 se comunicaba como `needs_traffic_analysis`), y desde la 4.10.0 `usual` (*habitual en este dispositivo*: el dispositivo hace esto varios días y
  esta vez no fue mayor de lo habitual; `lan_sweep`). `off`, `held`, `paused_by_meter`, `trial`, `needs_traffic_analysis`, `needs_sequences` y
  `learning` para un dispositivo son estados más que eventos: se calculan cuando usted pregunta, no se registran mientras funciona la detección.
  `excluded_type` lo anota `lan_sweep` para un punto de acceso (desde la 4.10.0).
* **Dónde aparece.** En la fila de una regla, una pequeña etiqueta *N sin generar* (con los recuentos por motivo al pasar el ratón), y en sus
  detalles una sección **Por qué no generó nada** con los estados que le impiden generar ahora y sus últimas decisiones. En un dispositivo, la lista
  **Reglas que examinaron este dispositivo** (la última decisión de cada regla, por ejemplo *Enfriamiento, 10:42, no generada*), si el dispositivo
  sigue aprendiendo y las reglas que no están juzgando en absoluto (desactivadas, en espera, en pausa, sin una fuente).
* **Lo que no afirma.** No enumera cada candidato que miró una regla: una regla que no encuentra nada inusual no decide nada y no deja ninguna línea.
  Algunas reglas integradas anotan un enfriamiento cuando retienen una; las demás muestran los motivos que se deciden en el único lugar donde se
  almacenan las alertas (puntuación mínima, excepciones, silencio, *Esto es normal*, aprendizaje reiniciado a mano). Los contadores y las listas son de
  toda la instalación; una persona limitada a algunos sitios ve solo los dispositivos de sus sitios y su parte de los recuentos.

API: `GET /api/rules/{rule}/judgements?asset=` (las últimas decisiones de la regla, los recuentos, los estados y, con `asset`, el aprendizaje de ese
dispositivo) y `GET /api/assets/{id}/judgements` (el panel del dispositivo). Cualquier lector con sesión iniciada puede llamarlas (rol de lector;
tokens de API en las áreas *alerts* e *inventory*; clase de lectura en un maestro remoto). Vea la [referencia de la API](api.md).

## Modo de aprendizaje y olvidar una línea base

Además del periodo de aprendizaje inicial, un administrador puede **continuar el modo de aprendizaje** para toda la red de 1 a 7 días (*Reglas* →
*Continuar el modo de aprendizaje*), para después de un cambio lo bastante grande como para que las líneas base existentes ya no sean una comparación
justa (un switch nuevo, una subred redireccionada, un lote de dispositivos nuevos). Solo pausa las alertas; cada dispositivo sigue aprendiendo por
debajo. **Olvidar todos los datos de referencia aprendidos** (mismo lugar, confirmación escrita) es el verdadero restablecimiento: los destinos,
puertos, volumen y horas activas de cada dispositivo empiezan de cero.
Se puede quitar un destino cada vez de la línea base de un dispositivo en su panel, o en *Reglas* → *Excepciones, riesgos aceptados y línea base*.

**Una alerta perdida no le enseña a DENIS el comportamiento.** Cuando una alerta no se pudo guardar (la base de datos no estaba disponible
brevemente), lo que la regla había aprendido para ella (los destinos y puertos de `new_destination` y `new_port`, un servidor DHCP, DHCPv6 o de
anuncios de router, un resolutor DNS, una conversación industrial, un protocolo de administración que sirve un dispositivo) se retira, así que la
siguiente aparición vuelve a alertar. El estado aprendido que pertenece a una alerta se escribe en disco solo después de que la propia alerta esté
almacenada, así que esto también se mantiene tras un reinicio. El retraso es de unos milisegundos; si la confirmación nunca llega, el guardado se
reanuda a los dos minutos. Lo mismo vale para los límites de repetición que activó una alerta perdida: el límite de seis horas por conexión de
`segmentation_violation`, el día de `new_on_port`, la hora por red de origen de `inbound_from_public` (para todos los dispositivos que nombraba la
alerta) y la media hora de `new_device_burst` se levantan, así que la siguiente aparición alerta. Una regla que falla con algunos datos (un fallo de
DENIS, contado en *errores* en Estado) devuelve lo que había aprendido de esos datos en el siguiente guardado, así que esos datos alertan cuando se
vuelven a ver. Un dispositivo cuya línea base no se pudo guardar se vuelve a intentar en los guardados siguientes (tres en total).

**Un dispositivo que no se puede leer un momento no cuesta su alerta.** Una regla nombra el dispositivo en su alerta, así que lee la fila del
dispositivo; esa lectura puede fallar un momento (una base de datos ocupada, una conexión PostgreSQL perdida, un cambio de servidor). Desde la 4.6.2
las reglas que recuerdan algo leen primero el dispositivo: `rogue_dhcp`, `rogue_ra`, `threat_list_match`, `arp_conflict`, `arp_mismatch`,
`ndp_mismatch`, el conflicto de direcciones IPv6, `segmentation_violation`, `dns_resolver_changed` e `inbound_from_public` entonces no generan nada,
no aprenden nada y no activan ningún límite de repetición, así que la siguiente aparición alerta (dos excepciones: el recuento de avisos de
`segmentation_violation` se cuenta antes de la lectura, y la nota de un resolutor que se movió con un cambio de prefijo se fija antes, así que la
dice el siguiente dispositivo de ese resolutor) (un puerto arriesgado de `inbound_from_public` que no se genera por la puntuación mínima también
conserva su paso por las retenciones). `new_destination`, `new_destination_v6`, `new_port` y `ot_internet_exposure` devuelven lo que les enseñó la
ventana de flujo, como para una alerta que no se pudo almacenar. Un hallazgo de `volume_anomaly` o `unusual_hours` espera al dispositivo y se genera
en una comprobación posterior una vez que se puede leer el dispositivo; tras 15 minutos sin lectura (o cuando esperan más de 1.024 hallazgos) se
abandona sin alerta y se levanta su límite de repetición, así que la hora siguiente puede generarlo de nuevo. Una lectura fallida se registra, como
máximo una línea cada cinco minutos, que dice cuántas fallaron desde la última línea y qué pasa con el hallazgo; un hallazgo que se abandona tiene su
propia línea de registro (como máximo una cada cinco minutos, con la regla, el dispositivo y cuántos se abandonaron desde la última línea).

**Qué conserva un reinicio.** Las líneas base, los periodos de aprendizaje y los relojes de aprendizaje de las reglas, los servidores DHCP, DHCPv6 y
de anuncios de router conocidos, los barredores y pares de direcciones conocidos, las conversaciones industriales, los dispositivos que esperan su
alerta `new_device` (guardados en 5 segundos) y las reglas pausadas vuelven tras un reinicio o en el otro servidor de un par de alta disponibilidad.
Los límites de repetición (enfriamientos), las marcas de «primera vez» de sus propias reglas y los contadores de las reglas que cuentan repeticiones
viven solo en memoria: tras un arranque, una condición que continúa (un escáner, un contacto con una dirección listada, una infracción de
segmentación) se comunica una vez más, y una regla propia con *solo la primera vez* vuelve a comunicar sus primeras veces. El aprendizaje guardado en
los últimos 30 segundos antes de un final no limpio (un fallo, un corte de luz) se pierde y se vuelve a aprender.

**Cuando el reloj salta.** DENIS compara cada 5 segundos el reloj del sistema con un reloj que no se puede fijar. Cuando el reloj del sistema se mueve
más de cinco minutos más allá del tiempo transcurrido (un equipo que arrancó con un reloj atrasado y luego NTP lo corrige, o alguien que ajusta el
reloj), un periodo de aprendizaje que seguía en curso conserva el tiempo restante en lugar de terminar de inmediato (hacia delante) o durar más
(hacia atrás), y el inicio desplazado hacia delante se guarda, así que un reinicio lo conserva. Un reloj retrasado mueve con él hacia atrás los
límites de repetición, para que duren lo que deben; un reloj adelantado descarta sin juzgar las ventanas de volumen abiertas (se cerrarían de
inmediato con un recuento parcial).

Los ajustes de las reglas se pueden **exportar como archivo e importar** en otra instalación (*Reglas* → *Exportar como archivo* /
*Importar desde archivo…*); el archivo tiene la misma forma que acepta `PUT /api/rules`.

## Detalles desde la consola

Explicaciones que antes se imprimían en las pantallas de la consola. La consola muestra una versión corta detrás del pequeño botón (i) después de la
etiqueta que explica; «Más en la documentación» allí lleva hasta aquí.

* Desactivado de forma predeterminada. Cuando está activado, el tráfico entre dos de sus propios dispositivos (un portátil y el servidor de
  archivos, un HMI y un PLC) se registra como relaciones: quién habla con quién, sobre qué servicio y desde cuándo. Es un comportamiento interno que
  DENIS no ve de otro modo, así que actívelo solo donde sea aceptable. Surte efecto de inmediato, sin reiniciar. Necesita contabilidad de tráfico
  (--flows) o una interfaz espejo; los agentes remotos se activan con --east-west. Los límites y lo que cortaron están en la página de Estado.

## Actualizar las listas incluidas

Dos reglas, `dynamic_dns_first_use` y `upload_to_file_share`, leen listas que se entregan con DENIS (`data/ddns_suffixes.json`,
`data/file_share_domains.json`). Se actualizan con cada versión. **Ajustes, Datos, «Actualizar automáticamente las listas incluidas»** (4.4) permite que
DENIS obtenga además una copia más nueva entre versiones. Está **desactivado de forma predeterminada, y mientras esté desactivado DENIS no hace
ninguna llamada para esto**: las listas en uso son las que venían con la versión, se haya descargado lo que se haya descargado antes.

* **De dónde.** Del lugar del que DENIS obtiene sus propias actualizaciones: la última versión del repositorio (`lists.json`), y `usedenis.com` solo
  cuando no se puede llegar a GitHub y usted permite el host alternativo en las actualizaciones de software. Una compilación iniciada con
  `--no-update-check` nunca descarga. No se envía nada sobre su red, y la petición pasa por la política de salida como la actualización del propio
  programa.
* **Cuándo.** De inmediato al activarlo, una vez después de que se actualice el propio DENIS y después una vez por semana; un intento fallido espera
  seis horas. *Actualizar ahora* solo está disponible mientras está activado.
* **Firmado.** El archivo está firmado con la clave de la versión, como el programa; una copia cuya firma no se verifica no se lee.
* **La lista anterior se mantiene.** Una copia más antigua que la lista en uso, mucho más pequeña (menos de la mitad), con demasiados nombres no
  válidos o que no se lee se rechaza entera, y se muestra el motivo. Solo se usa una lista más nueva y válida.
* **La lista de servicios de IA es la única excepción (4.8.0).** Cuando la firma y el formato del archivo son correctos y solo su catálogo de
  servicios de IA falla su comprobación (un formato de catálogo que esta versión no lee, una fila sin fuente o sin fecha de lectura, mucho más
  pequeño, demasiados nombres), las listas de DNS dinámico y de intercambio de archivos que contiene se aceptan igualmente. La lista de servicios de
  IA que estaba en uso antes sigue en uso (la que venía con su versión si no se había tomado ninguna antes), la página nombra la parte rechazada y
  Estado advierte con el código `ai_catalogue_refused` y el motivo. La siguiente actualización que lleve una lista de IA válida lo borra. Una firma
  incorrecta, un formato de archivo que esta versión no lee, o una lista de DNS dinámico o de intercambio de archivos que falle, sigue rechazando el
  archivo entero.
* **Que aún no se haya publicado no es un fallo (4.6.2).** Una versión que no lleva `lists.json` (la 4.6.0 y la 4.6.1 no lo llevaban; desde la 4.6.2
  cada versión lo lleva) hace que los hosts respondan «not found» (HTTP 404). Cuando todos los hosts a los que pregunta DENIS responden eso, la página
  dice *Todavía no se ha publicado ninguna lista más reciente.* con la hora de la última comprobación, en texto normal y no como advertencia; las
  listas anteriores siguen en uso y la siguiente comprobación es la semanal (o la posterior a una actualización de DENIS). Un «not found» de un host
  mientras el otro falla de otra forma (sin conexión, un error del servidor) sigue siendo un fallo, como lo son una copia que no se verifica y una
  copia más antigua.
* **Estado** muestra la última actualización correcta y el último fallo, y advierte cuando no ha funcionado en dos semanas. Una lista que nunca se
  publicó no cuenta como «no ha funcionado».
* No cambia las **fuentes de listas de amenazas** (abuse.ch, Spamhaus, la lista de salidas de Tor), que siguen desactivadas hasta que se activen una a
  una, y no toca la Auth-Key de abuse.ch (que se guarda solo para ThreatFox y URLhaus y se muestra en Ajustes, Datos, Fuentes de listas de
  amenazas).

<!-- source-sha256: 92a19574fee531d01390f0d1379d3abc9ff14ae582dce351a285a5ccc89f58b9 -->
