# Documentación de DENIS

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/index.md).*

**DENIS** (*Device Enumeration & Network Inventory Security*) encuentra todos los dispositivos de su red, mantiene un
inventario que puede editar y exportar, aprende qué es normal para cada dispositivo y le avisa cuando algo no lo es.
Funciona en redes de oficina y domésticas (TI) y en redes industriales (OT).

**Cómo encontrar cosas:** el cuadro de búsqueda de la parte superior de cada página de documentación busca en todas las páginas,
incluidas las páginas de configuración de cada conector de control de puertos (enumeradas en el menú en *Zonas y políticas*).
Escriba una o más palabras y pulse Intro; cada palabra debe aparecer en la misma sección. Las mayúsculas y los acentos no importan,
y una palabra coincide también con palabras más largas que la contienen («switch» encuentra «switches»). Cada resultado muestra la
página, la sección y las palabras coincidentes, y enlaza directamente con esa sección. Pulse `/` en cualquier parte de una página de
documentación para saltar al cuadro de búsqueda (también funciona sin JavaScript como un formulario corriente:
`/docs/search?q=your+words`).

| Quiero… | Leer |
|---|---|
| Instalarlo y ver mi red | [Inicio rápido](quickstart.md) |
| Orientarme en la consola, pestaña por pestaña | [Recorrido por la consola](tour.md) |
| Entender qué significan las cifras y las alertas | [Conceptos](concepts.md) |
| Llevar un registro de activos (responsables, números de serie, garantías, iconos) | [Gestión de activos](asset-management.md) |
| Ver cuáles fueron las conexiones de un dispositivo y lo seguro que está DENIS (confirmado por el contenido, deducido del puerto, sin decidir) | [Qué fue una conexión](connection-protocols.md) |
| Ver qué nombres consultó cada dispositivo (DNS pasivo) | [DNS pasivo](passive-dns.md) |
| Buscar en una sola lista con qué hablaron todos los dispositivos: por dirección, puerto, transporte, sentido o nombre consultado | [Tráfico](traffic.md) |
| Ver con qué servicios de IA habla mi red, decidir cuáles se permiten, verlo en informes guardados y ver qué dispositivos ejecutan un servidor de IA (solo nombres y recuentos de bytes, nunca el contenido) | [Visibilidad de IA](ai-visibility.md) |
| Ver qué arreglar primero (servicios expuestos, dispositivos retirados en línea, responsables que faltan…) | [Orden de trabajo](concepts.md#orden-de-trabajo), [Reglas de detección › Hallazgos](detection-rules.md#hallazgos-problemas-permanentes-con-una-solución) |
| Saber exactamente qué detecciones existen y cómo ajustarlas | [Reglas de detección](detection-rules.md) |
| Trabajar un incidente agrupado en lugar de una docena de alertas separadas, con una prioridad que diga qué hacer primero | [Incidentes](incidents.md) |
| Describir cómo se supone que está dividida mi red y que se me avise cuando el tráfico cruce una línea que no debe | [Zonas y políticas](segmentation.md) |
| Bloquear o poner en cuarentena un dispositivo, bloquear un flujo o apagar un puerto de switch a través de un conector de cortafuegos, controlador, nube o switch; los niveles de automatización experimentales | [Aplicación](enforcement.md) |
| Ver a qué dispositivos no llegan mis herramientas de gestión, directorio, escaneo y protección de endpoints, y si las cifras mejoran | [Cobertura de controles e historial de postura](coverage.md) |
| Usarlo en una red industrial (OT/ICS) | [Guía de OT](ot-guide.md) |
| Ejecutarlo para un cliente: usuarios, agentes, TLS, copias de seguridad | [Implementación y administración](deployment.md) |
| Ejecutar dos nodos en PostgreSQL con conmutación por error automática | [Alta disponibilidad](high-availability.md) |
| Ejecutarlo para varios clientes en una instalación, con cuentas de técnico de MSP | [Multiinquilino](multi-tenancy.md) |
| Gestionar de forma remota desde una consola de MSP las instalaciones propias de DENIS de los clientes, y enviar un conjunto de reglas que ellos acepten | [Gestión de MSP](msp-management.md) |
| Enviar alertas a Slack, Teams, correo electrónico, PagerDuty, Pushover, ntfy, Jira, ServiceNow o un webhook; modo de mantenimiento | [Alertas externas](alerting.md) |
| Dejar que DENIS clasifique y explique las alertas y le haga una pregunta cada vez (Experimental); modo sombra, aprobación por teléfono, opciones de IA | [Autopilot](autopilot.md) |
| Enviar sucesos, registro de auditoría e inventario a OpenObserve, sucesos/hallazgos/auditoría a un SIEM (syslog: CEF/LEEF/JSON) o documentos ECS a Elasticsearch/OpenSearch | [Exportar](export.md) |
| Ver a qué puerto de switch está conectado cada dispositivo (SNMP) | [Switches](switches.md) |
| Comprobar desde el servidor de DENIS que un servicio responde: un ping, un puerto TCP, una consulta DNS o una página web, y cuándo termina su certificado (Experimental) | [Comprobaciones de servicio](service-checks.md) |
| Ser avisado cuando cambió la configuración de un switch Cisco y si se guardó, o, en parte, de un FortiGate, Palo Alto, MikroTik, UniFi u Omada (no qué cambió ni quién; Experimental) | [Cambios de configuración](config-changes.md) |
| Ser avisado cuando alguien pregunta por una dirección que nada debería usar (Experimental) | [Objetivos silenciosos](quiet-targets.md) |
| Guardar archivos de configuración de switches, cortafuegos y controladores junto al equipo, cifrados | [Archivos de configuración](config-files.md) |
| Ver quién tiene sesión en qué dispositivo a partir de los registros de contabilidad de sus switches o servidor RADIUS (802.1X, Experimental) | [Contabilidad RADIUS](radius-accounting.md) |
| Recibir las líneas de registro (syslog) de switches, cortafuegos y hosts Linux, verlas como lo que notificó el remitente y ser avisado de inicios de sesión fallidos repetidos o de un cambio de configuración (Experimental, desactivado de forma predeterminada) | [Entrada de syslog](syslog-input.md) |
| Ver lo ocupados que están los puertos de mis switches, sus errores y reinicios, y ser avisado cuando cae un enlace elegido (Experimental) | [Switches › Estado de los puertos](switches.md#salud-de-puertos-tráfico-errores-y-reinicios-experimental-460) |
| Leer la lista «Requiere atención» del Panel | [Inicio rápido › Requiere atención](quickstart.md#2a-la-guía-de-configuración-su-primer-vistazo-a-la-red), [Switches](switches.md#en-el-panel-y-en-la-página-estado) |
| Alimentar a DENIS con un espejo por RSPAN, ERSPAN, VXLAN u otro túnel | [Espejo por túnel](tunnel-mirroring.md) |
| Ver lo que DENIS no puede ver y dónde poner el sensor | [Lo que DENIS no puede ver](visibility.md) |
| Entender por qué un IDS, un IPS o un producto de endpoint marca a DENIS como escaneo de puertos y qué hacer | [Herramientas de seguridad que pueden marcar a DENIS](security-tools.md) |
| Dejar que un asistente de IA lea DENIS (qué incidentes están abiertos, qué se sabe de un dispositivo) a través de MCP y ver el registro de cada llamada (Experimental, desactivado de forma predeterminada) | [Asistentes de IA (MCP)](mcp.md) |
| Ejecutarlo en Docker | [Docker](docker.md) |
| Hacer copias de seguridad y restaurar, cargar datos de demostración, supervisar el propio DENIS, dimensionar una instalación | [Operaciones](operations.md) |
| Poner en el portal el logotipo, los colores y el modo día/noche del cliente | [Marca](branding.md) |
| Mantener DENIS al día (registro de cambios, instalar ahora o más tarde, copia automática, agentes remotos, si GitHub no está accesible) | [Actualizaciones](updates.md) |
| Actualizar a la 4.11 (la base de datos, el orden de las actualizaciones del MSP y las invitaciones, la segunda firma) | [Actualizar a la 4.11](updates.md#actualizar-a-la-411) |
| Actualizar a la 4.6 (la copia antes de cambiar la base de datos, las respuestas automáticas retenidas hasta que se confirme la actualización, volver atrás sin restaurar) | [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460), [Nunca en mitad de una acción de aplicación](updates.md#nunca-en-mitad-de-una-acción-de-aplicación) |
| Actualizar a la 4.4 (el cambio sin retorno de los secretos almacenados, el camino de vuelta, reglas nuevas que llegan desactivadas) y ver lo que no hace la 4.4.0 | [Actualizar a la 4.4](updates.md#actualizar-a-la-44), [Límites conocidos en la 4.4.0](updates.md#límites-conocidos-en-la-440) |
| Actualizar a la 4.3 (qué cambia para los administradores, la clave de abuse.ch) y ver lo que no hace la 4.3.0 | [Actualizar a la 4.3](updates.md#actualizar-a-la-43), [Límites conocidos en la 4.3.0](updates.md#límites-conocidos-en-la-430) |
| Ver qué se probó en equipo real y qué solo en un simulador | [Validación de la aplicación](nac/validation.md) |
| Evaluar o reforzar su seguridad | [Seguridad](security.md) |
| Cambiar las claves que protegen los secretos almacenados, conservar una copia de la clave maestra protegida con contraseña, mover un inquilino con sus secretos | [Gestión de claves](key-management.md) |
| Obtener la lista de materiales de software o ver cómo se está preparando DENIS para el Reglamento de Ciberresiliencia (Cyber Resilience Act) de la UE (sin certificación) | [SBOM](https://github.com/stefanmesaros/denis/blob/main/docs/compliance/SBOM.md), [Preparación para el CRA](https://github.com/stefanmesaros/denis/blob/main/docs/compliance/CRA.md) |
| Ayudar a probar DENIS y comunicar lo que encuentre | [Probar DENIS](community-testing.md) |
| Saber qué cubre la edición Community y cómo funciona una licencia comercial | [Licencias](licensing.md) |
| Automatizar o integrar | [Referencia de la API](api.md) |
| Algo no funciona | [Solución de problemas](troubleshooting.md) |

## Qué hace DENIS

1. **Descubre** dispositivos de forma pasiva (escucha: ARP, DHCP, mDNS, SSDP, LLDP/CDP, protocolos industriales) y,
   opcionalmente, activa (un barrido ARP discreto, ping y un escaneo de puertos ligero de los dispositivos corrientes).
2. **Identifica** cada uno: fabricante, tipo de dispositivo, sistema operativo, servicios abiertos, con una explicación
   de *por qué* lo cree así.
3. **Hace el seguimiento**: un nombre, responsable, ubicación, número de serie, etiqueta de activo, fecha de garantía,
   criticidad e icono que *usted* mantiene, con un historial de cambios completo.
4. **Aprende** el comportamiento normal de cada dispositivo y genera **alertas puntuadas** (0–100) cuando cambia.
5. **Informa**: lista de dispositivos ordenada por riesgo, alertas, hallazgos persistentes, evidencias de cumplimiento,
   tendencias, exportaciones CSV e informes guardados o imprimibles.

## Qué no es DENIS

* No es un sistema de *prevención* de intrusiones: no se sitúa en línea, y de forma predeterminada observa y alerta y no
  bloquea nada por su cuenta. Cuando un administrador activa la aplicación, DENIS puede bloquear o poner en cuarentena un
  dispositivo, bloquear un flujo, terminar sus sesiones o apagar un puerto de switch a través de 22 tipos de conectores,
  con cada acción confirmada por un administrador ([Aplicación](enforcement.md),
  [Desactivar un puerto](switches.md#desactivar-un-puerto)). La aplicación automática por reglas (nivel (b)) y dejar que
  Autopilot bloquee (nivel (c)) son experimentales y están desactivadas de forma predeterminada.
* No es un escáner de vulnerabilidades: no prueba contraseñas ni explota nada. Señala los servicios expuestos de riesgo
  (Telnet, RDP, …) y el comportamiento inusual.
* Solo ve lo que le llega. En una red conmutada normal, un recolector ve el tráfico de difusión y el suyo propio. Para el
  análisis del tráfico de toda la red, póngalo en un **puerto espejo/SPAN** o en la pasarela
  (consulte [Conceptos › Visibilidad](concepts.md#visibilidad-qué-se-puede-ver-desde-dónde)).

<!-- source-sha256: 9cf29d3a258c0402bb09c926af7bad9278588c577b74f820a56f203945fb317b -->
