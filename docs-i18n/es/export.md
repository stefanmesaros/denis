# Exportar datos: OpenObserve, SIEM (syslog) y Elasticsearch/OpenSearch

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/export.md).*

DENIS puede enviar sus datos a [OpenObserve](https://openobserve.ai) para que un cliente que ya lo usa (para registros,
salidas de inspección profunda de paquetes, etc.) pueda ver el inventario de red, las alertas y las tendencias en la
misma consola.

## Activarlo

```bash
export DENIS_OPENOBSERVE_USER='root@example.com'
export DENIS_OPENOBSERVE_PASSWORD='…'          # environment only, never a command-line flag
denis run --openobserve-url https://openobserve.example.com
```

| Opción | Predeterminado | Significado |
|---|---|---|
| `--openobserve-url` / `DENIS_OPENOBSERVE_URL` | desactivado | solo la dirección del servidor (sin ruta, nombre de usuario ni consulta) |
| `--openobserve-org` / `DENIS_OPENOBSERVE_ORG` | `default` | organización |
| `--openobserve-prefix` | `denis` | prefijo del nombre de los flujos |
| `--openobserve-interval` | `15` | segundos entre ciclos de exportación (5–3600) |

Con systemd, ponga las dos credenciales en un `EnvironmentFile=` que solo pueda leer el usuario del servicio.

## Qué se envía

| Flujo | Contenido | Cuándo |
|---|---|---|
| `denis_events` | todos los eventos y alertas: tipo, gravedad, puntuación, resumen, detalles y el nombre/IP/MAC del dispositivo | según ocurren |
| `denis_audit` | quién cambió qué (inicios de sesión, ediciones, administración de usuarios y tokens) | según ocurre |
| `denis_metrics` | muestras de tendencia de 5 minutos: dispositivos, en línea, bytes de entrada y salida, alertas, por sitio | cuando una muestra tiene 10 minutos |
| `denis_assets` | el inventario, incluidos los campos que usted mantiene (propietario, ubicación, número de serie, criticidad, zona, nivel Purdue…) | cuando cambia un dispositivo, y una instantánea completa cada 6 horas |

Las marcas de tiempo van en `_timestamp` (microsegundos), el campo que OpenObserve indexa. El historial que ya existe se
envía la primera vez que activa la exportación.

Los datos de demostración (*Cargar datos de demostración*, Ajustes → Datos) son ficticios y nunca se exportan: ni sus
alertas, ni sus dispositivos, ni las muestras de tendencia de sus sitios (4.9.0; verificado con pruebas internas en
proceso).

**Alertas elevadas (4.9.0).** Cuando DENIS eleva la gravedad de una alerta que ya se había exportado (la regla de
túneles, vea las [reglas de detección](detection-rules.md)), envía un documento más a `denis_events`: el mismo
`id`, la nueva `severity` y `score`, los detalles con la razón añadida y dos campos añadidos, `"update": "raised"` y
`raised_at` (cuándo se elevó, en segundos Unix). `_timestamp` sigue siendo la hora propia de la alerta. Conserve el
documento más reciente por `id` para corregir su copia (al menos una vez, como todo aquí: rara vez llega dos veces la
misma actualización). Una alerta elevada antes de exportarse se exporta una sola vez, ya elevada, sin estos campos
(verificado con pruebas internas en proceso contra un punto de destino simulado).

## Comportamiento en el que puede confiar

* **DENIS nunca espera a OpenObserve.** Un servidor lento o caído no afecta a la detección ni a la interfaz; el
  exportador simplemente se pone al día más tarde desde su posición guardada (que se conserva en la base de datos, así
  que los reinicios continúan donde estaban).
* **Al menos una vez.** Tras un fallo un lote puede llegar dos veces. Los eventos y las entradas de auditoría llevan su
  `id`; elimine duplicados por él si le importa para sus paneles.
* **Solo cuenta un lote confirmado** (4.11.0): cuando la respuesta no dice cuántos documentos se guardaron y cuántos
  se rechazaron (se cortó, o un proxy respondió con una página propia), la exportación se muestra como fallida y se
  vuelve a enviar el mismo lote.
* **El estado es visible**: la cabecera muestra `export ok 12s ago`, o `FAILING` con el motivo debajo.
* Los documentos que OpenObserve rechaza (por ejemplo, un campo cuyo tipo choca con un esquema anterior) se registran y
  se omiten en lugar de reintentarse para siempre.
* Las muestras de tendencia que un agente entrega *tarde* a un maestro (más antiguas que la muestra más reciente ya
  exportada) no se exportan.

## Seguridad

* Las credenciales viajan como autenticación HTTP Basic y nunca se registran ni se muestran. Use **https://**; DENIS
  registra un aviso si usa `http://` sin cifrar hacia otro equipo.
* Use un usuario de OpenObserve dedicado que solo pueda escribir en estos flujos.
* El registro de auditoría contiene nombres de usuario y los detalles de las ediciones; trate el destino como sensible.

## Sin verificar

El exportador está probado contra un punto de destino OpenObserve simulado (rutas, autenticación, lotes, reintento,
reanudación). **Todavía no se ha probado contra un servidor OpenObserve real**: hágalo antes de prometerlo.

---

# Exportación a SIEM (syslog: CEF, LEEF o JSON)

*Esto envía hacia fuera los eventos propios de DENIS. La otra dirección, DENIS recibiendo las líneas de registro de sus equipos, es la [Entrada de syslog](syslog-input.md).*

Se configura por completo desde la consola (**Ajustes → Integraciones → SIEM / Exportación de registros**) sin
reiniciar: actívelo, elija un formato y un transporte, escoja qué flujos enviar y use **Enviar un mensaje de prueba**
para comprobar un destino antes de guardarlo.

* **Formato**: **CEF** (ArcSight; Splunk, QRadar, Wazuh, Microsoft Sentinel, Graylog y otros lo interpretan de forma
  nativa), **LEEF** (el formato propio de IBM QRadar) o **JSON** simple (un objeto por mensaje, para cualquier otra cosa,
  como un colector propio). Los tres comparten el mismo sobre syslog RFC 5424; solo difiere el cuerpo. Para
  Elasticsearch/OpenSearch en concreto, use el transporte **Elasticsearch (API Bulk)** de más abajo en lugar de enviar
  JSON a través de un colector syslog.
* **Transporte**: **UDP** (un datagrama por mensaje, se envía y se olvida), **TCP** (delimitado por saltos de línea,
  con reintento tras un fallo para que lo acumulado llegue en orden) o **TLS** (TCP envuelto en cifrado; la opción
  habitual si cruza cualquier cosa que no sea una LAN de confianza o una VPN). DENIS comprueba el
  certificado del colector con su lista integrada de autoridades públicas, no con la lista del sistema operativo.
  Para un colector con un certificado de **su propia autoridad**, o uno que él mismo firmó, pegue ese certificado (PEM)
  en los ajustes (4.10.1): entonces solo se confía en él, y el nombre del certificado se sigue comprobando. No comprobar
  nada es el último recurso, una renuncia explícita. Ambas cosas son solo para syslog sobre TLS: el certificado de
  Elasticsearch se comprueba siempre.
* **Enviar la longitud delante de cada mensaje** (4.10.1, TCP y TLS): octet counting, el encuadre que pide la RFC 5425
  sobre TLS. Desactivado de forma predeterminada, así que un colector existente recibe lo mismo que antes. Actívelo
  para un colector que rechaza sobre TLS los mensajes que terminan con un salto de línea, por ejemplo la [entrada de
  syslog](syslog-input.md) de otro DENIS.
* **Flujos**, cada uno activable o desactivable por separado:
  * **Eventos y alertas**: todo lo que generó el detector (lo mismo que enviaban todas las versiones de DENIS
    anteriores a esta); los eventos de nivel `info` se omiten por ser ruido para un SIEM.
  * **Hallazgos**: debilidades permanentes (software fuera de soporte, vulnerabilidades explotadas conocidas, puertos
    abiertos arriesgados, …). No tienen una secuencia natural, así que cada uno se envía una vez, la primera vez que
    se ve, y otra vez si desaparece y más tarde vuelve. Desde la 4.10.1 son los hallazgos abiertos de la página
    Hallazgos (se miran cada cinco minutos): un riesgo que alguien aceptó no se envía, y los hallazgos de cobertura de
    controles sí. Las filas sueltas de un escáner de vulnerabilidades importado no se envían.
  * **Registro de auditoría**: quién cambió qué en la consola. Desde la 4.10.1 cada registro tiene también el campo
    `detail`: los detalles del cambio como texto JSON, como máximo 1.024 caracteres. Pueden nombrar personas,
    dispositivos y direcciones, nunca una contraseña ni una clave.
  * **Incidentes**: un registro por cada [incidente](incidents.md) abierto, escalado, reconocido, resuelto o reabierto,
    cada uno con su `status` tras el cambio (y, al resolverse, su `disposition`); nunca se repite por cada alerta ya
    enviada arriba por **Eventos y alertas**. Desde la 4.4 este flujo pasa por la misma cola de entrega que los canales
    de notificación ([Alertas externas](alerting.md#qué-pasó-con-una-notificación)): un SIEM que está caído un tiempo
    recibe los registros cuando vuelve (durante un máximo de 24 horas), y un registro que no se puede enviar aparece en
    *Ajustes → Notificaciones → Envíos*. La entrega es al menos una vez: si hay un fallo entre el envío y la anotación,
    un registro puede llegar dos veces, así que elimine duplicados por `incidentId` junto con la acción y la hora.

Un mensaje CEF tiene este aspecto (LEEF y JSON llevan los mismos campos, en su propio formato):

```
<163>1 2026-09-20T21:42:48Z denis-host denis - arp_conflict - CEF:0|DENIS|DENIS|1.13.0|arp_conflict|192.0.2.10 claimed by two devices|8|rt=1789940568000 cs1Label=score cs1=85 src=192.0.2.130 smac=02:00:5e:10:00:01 shost=Laptop-42 msg=+60 claims the gateway address; +25 first seen 2 min ago eventId=7
```

* Facility `local4`; gravedad syslog error / warning / notice para alta / media / baja; gravedad CEF de 1 a 10.
* Campos: `src` (IP), `smac`, `shost` (el nombre del dispositivo), puntuación `cs1`, `eventId`, `site` (para agentes),
  `basis` (tres tipos de alerta, 4.10.0), `msg` con las razones de la puntuación o, para un hallazgo, qué hacer al
  respecto, y `rt`/`devTime` con la hora del evento.
* Como la exportación a OpenObserve, cada flujo funciona desde su propia posición guardada en la base de datos, así que
  un SIEM caído nunca afecta a la detección, y la entrega es al menos una vez (elimine duplicados por `eventId` en los
  eventos).
* **En qué se apoya una alerta (4.10.0):** una alerta de `remote_access_tool`, `vpn_tunnel_start` u
  `ot_remote_access_path` lleva `basis=<value>` (JSON: `"basis"`; ECS: `labels.basis`) con uno de estos valores:
  `content`, `content_best_guess`, `name`, `protocol_number` o `port`. `port` es una suposición: solo se vio el número de
  puerto. `content_best_guess` es una coincidencia con una firma que es una mejor estimación, todavía no comprobada en
  tráfico real. Las mismas palabras están en el resumen, por ejemplo «(port guess, content not seen)». Una alerta
  escrita antes de la 4.10.0 no tiene `basis`. `basis` no es un campo del diccionario CEF; un SIEM que interpreta CEF de
  forma estricta lo conserva como extensión. Los demás tipos de alerta no lo llevan.
* Las alertas de los datos de demostración nunca se envían (4.9.0).
* **Alertas elevadas (4.9.0):** una alerta enviada antes y elevada después se envía una vez más como registro de
  actualización: el mismo `eventId`, la nueva gravedad y puntuación (`cs1`), las razones con la línea añadida y el campo
  añadido `update=raised` (JSON: `"update": "raised"`; ECS: `labels.update`). Sustituya su copia por el registro que
  lleva la marca. Una alerta elevada antes de enviarse sale una sola vez, ya elevada, sin la marca (verificado con
  pruebas internas en proceso con un receptor UDP). Los registros de actualización siguen al flujo de eventos: solo se
  envían mientras esté activado.
* LEEF lleva la frase del registro como `summary` e indica su formato de hora como `devTimeFormat` (4.10.1).
* El texto procedente de la red (nombres de dispositivos, nombres de host) se escapa para que no pueda falsificar un
  campo CEF/LEEF ni un registro adicional, en ninguno de los tres formatos.
* El estado aparece en la cabecera (`syslog ok …` / `FAILING`). Desde la 4.5, un destino que falla muestra `FAILING`
  con el error (una conexión rechazada, un certificado caducado) y conserva la hora del último éxito; antes, la línea
  seguía diciendo `ok` con una hora cada vez más antigua. El número de registros enviados es desde que DENIS arrancó.
* La primera vez que se activa la exportación, cada flujo empieza desde el principio de lo almacenado: se envían todo el
  historial de eventos y el registro de auditoría, hasta 20 000 registros cada 15 segundos (documentado; no se ofrece la
  opción de «empezar desde ahora»).
* Los ajustes guardados por una versión anterior que una más nueva ya no acepta (una regla que se ha endurecido) hacen
  que la exportación siga funcionando como estaba configurada: la página de ajustes indica qué está mal (`invalid` en
  `GET /api/siem`) y la línea de la cabecera muestra `FAILING` con *The saved SIEM export settings are not valid any
  more* hasta que se corrijan y se guarden. Antes de la 4.5, esos ajustes desactivaban la exportación sin decir nada.
* En un par de alta disponibilidad solo exporta el líder (4.5): un nodo que ha perdido su concesión no envía nada ni
  mueve ninguna posición.
* **Enviar un mensaje de prueba** por UDP solo puede decir *enviado*: UDP no tiene respuesta, así que un puerto cerrado
  o un colector que lo descarta se ven igual (`unconfirmed: true` en la respuesta).

## La opción antigua `--syslog`

```bash
denis run --syslog udp://siem.example.com:514        # or tcp://…:6514, or tls://…:6514
```

Sigue funcionando, para una instalación sin interfaz o un script de gestión de configuración: solo CEF y solo el flujo
de eventos, exactamente como antes. Únicamente **inicializa** el ajuste propio de la consola, una vez, la primera vez
que allí todavía no se ha guardado nada; después, manda Ajustes → Integraciones → SIEM / Exportación de registros, y la
opción se ignora en todos los arranques posteriores.

---

# Exportación a Elasticsearch / OpenSearch (ECS a través de la Bulk API)

La misma página **Ajustes → Integraciones → SIEM / Exportación de registros**, transporte **Elasticsearch (API Bulk)**:
los documentos van directamente a un índice o flujo de datos mediante `POST .../_bulk`, con la forma de
[Elastic Common Schema](https://www.elastic.co/guide/en/ecs/current/index.html), sin Logstash ni Filebeat de por medio
y sin sobre syslog. Al seleccionar este transporte, el formato pasa automáticamente a `ecs`; es el único formato que
acepta este transporte.

* **URL de Elastic**: la dirección base completa, p. ej. `https://es.example.com:9200`. Debe ser `https://` (o una
  dirección de loopback, para pruebas locales). Desde la 4.5 se rechazan un nombre de usuario y una contraseña en la URL
  (`https://user:pass@…`): se almacenarían y se mostrarían en claro; use una clave de API. Una guardada antes nunca se
  vuelve a mostrar.
* **Índice o flujo de datos**: dónde se escriben los documentos, p. ej. `denis-events`.
* **Clave de API** (opcional): se envía como `Authorization: ApiKey <key>`. Como todos los demás secretos de DENIS, la
  consola nunca se la vuelve a mostrar; guardar de nuevo el formulario sin volver a escribirla conserva la ya
  almacenada, y un campo vacío de forma explícita la borra. Desde la 4.5 se almacena sellada en una fila propia
  (`siem.api_key`), como los demás secretos de integración, así que no está en una copia de seguridad: después de una
  restauración, vuelva a introducirla (el aviso de restauración la nombra). Una clave que una versión anterior guardaba
  en los ajustes de exportación se mueve allí en el primer arranque.
* Los **flujos** (eventos/hallazgos/auditoría/incidentes) funcionan exactamente igual que para syslog, se activan por
  separado, con la misma entrega al menos una vez basada en cursor y la misma línea de estado en la cabecera.

Los grupos de campos ECS de un documento son: `event.*` (kind, action, reason, severity 0–3, risk_score),
`source.ip`/`mac`, `host.name`, `observer.*` (el propio DENIS, más `observer.name` para el agente o sitio que informa),
`user.name` y `labels.*` para todo lo demás que lleva DENIS y no tiene un campo ECS dedicado (`eventId`, `assetId`, …):
el lugar propio de ECS para datos de extensión libres, en vez de inventar nuevos grupos de campos de primer nivel.

```json
{"@timestamp":"2026-09-20T21:42:48Z","ecs":{"version":"8.11"},"event":{"kind":"event","category":["network"],"action":"arp_conflict","reason":"192.0.2.10 claimed by two devices","severity":3,"risk_score":85},"message":"192.0.2.10 claimed by two devices","source":{"ip":"192.0.2.130","mac":"02:00:5e:10:00:01"},"host":{"name":"Laptop-42"},"observer":{"product":"DENIS","vendor":"DENIS","type":"network-monitor","version":"2.9.0","hostname":"denis-host"},"labels":{"eventId":"7"}}
```

La respuesta de la API Bulk se lee documento por documento (4.10.1; antes, una petición respondida con 200 contaba
como entregada, fuera lo que fuera de sus documentos). Un documento que Elasticsearch rechaza por sí mismo (400, por
ejemplo un campo que no encaja en el mapping del índice) se omite, se escribe en el registro de DENIS con el motivo y
se cuenta en la línea de estado de la exportación (`refused` en la API). Cuando algunos documentos no se aceptaron por
otro motivo (429 saturado, 401, 403, 5xx), cuando se rechazaron todos o cuando la respuesta no es de la API Bulk, la
exportación aparece como fallida y no se omite nada: los documentos se envían de nuevo. Cada uno tiene un
identificador hecho de su propio contenido (`create` con `_id`), así que uno que ya había llegado no se guarda dos
veces en un índice. El identificador de un hallazgo se forma con el hallazgo y el momento en que se abrió (4.11.0),
así que uno que se envía de nuevo más tarde es el mismo documento. Los hallazgos y los incidentes van en solicitudes
de 500 documentos como máximo, y lo que una solicitud entregó no se vuelve a enviar cuando falla la siguiente. El
número de respuestas debe ser el número de documentos enviados. En un data stream eso vale dentro de su índice de
respaldo actual. La clave de API necesita el
privilegio `create_doc` para el índice.

## Detalles de la consola

Explicaciones que antes se mostraban impresas en las pantallas de la consola. La consola muestra una versión breve detrás del pequeño botón (i) que hay después de la etiqueta que explica; «Más en la documentación» lleva aquí.

* Un informe es una instantánea de su red en un momento concreto: dispositivos, hallazgos, riesgos aceptados, alertas, tendencias, la visión general de cumplimiento y, desde la 4.8.0, la sección de uso de IA (vea [Visibilidad de la IA](ai-visibility.md#en-un-informe-guardado)). Los informes se guardan aquí, en el servidor de DENIS, así que puede abrir, descargar o imprimir de nuevo el del mes pasado, para un auditor o un cliente.

<!-- source-sha256: cfb4127cb448c39a55c023fe2823cada75356f0cf5bd72ea4e5c45e590580cef -->
