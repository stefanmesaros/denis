# Visibilidad de la IA

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/ai-visibility.md).*

DENIS puede decirle qué dispositivos de su red hablan con qué servicios de IA, y qué dispositivos ejecutan un servidor de
IA propio. Lo hace solo a partir de **metadatos**: los nombres que busca un dispositivo, el nombre de servidor de una
conexión segura y cuántos bytes salieron y volvieron. Nunca lee, guarda ni muestra lo que se dijo.

Esta página cubre el **catálogo de servicios de IA** (la lista de nombres que DENIS conoce como servicios de IA), su
**política por servicio de IA** (la decisión para cada servicio, «Su decisión» en la consola) y las **alertas** que usan
ambos, el **resumen de uso de IA**, opcional (qué dispositivo usó qué servicio de IA en qué día; desactivado de forma
predeterminada), con su página, sus ajustes y su sección en los informes guardados, y los **servidores de IA locales**.
La frase que lleva cada una de sus pantallas: **DENIS ve que un dispositivo habló con un servicio de IA, nunca lo que se
dijo.**

Dónde está en la consola: **Gobernanza, Servicios de IA** (`#ai-services`); el interruptor y la retención en
**Ajustes, Datos, Resumen de uso de IA** (`#settings/data/ai-use`); una línea en la ventana del dispositivo, una tarjeta
en el Panel, una fila en Estado y la sección «uso de IA» de cada informe que guarde. La IA que usa el propio DENIS
(Ajustes, Funciones de IA) es otra cosa: vea «Las llamadas propias de DENIS» más abajo.

## Qué se ve y qué no

| Se ve | No se ve |
|---|---|
| Qué dispositivo buscó un nombre que está en el catálogo (necesita [DNS pasivo](passive-dns.md)) | Qué se envió: la pregunta, la respuesta, un archivo, una imagen, una voz |
| El nombre de servidor de una conexión segura, cuando está activado el ajuste de captura de nombres en el cable | Qué modelo respondió |
| Cuánto envió un dispositivo a una dirección que buscó y cuánto recibió de ella (necesita `--flows`) | Qué cuenta: una cuenta de empresa y una personal usan los mismos nombres |
| Qué dispositivos de su red ejecutan un servidor de IA (escaneo de puertos), y si internet llegó a él | Si un nombre compartido con otros usos (una suite, un sitio de empresa) era la parte de IA: DENIS dice «puede incluir IA» y no puede determinarlo |
| | Nombres ocultos por DNS sobre HTTPS, Encrypted Client Hello o una VPN |
| | Un asistente que se ejecuta dentro de una aplicación del dispositivo (sin tráfico de red) |
| | Lo que hizo después un agente: conexiones separadas son filas separadas |

Todo lo que va a un servicio de IA en la nube está cifrado, y DENIS no rompe el cifrado. No promete ver «qué se envía a»
ningún servicio. Ve que algo se envió, cuánto y desde qué dispositivo.

## El catálogo

El catálogo es una lista corta y con fuentes: `data/ai_services.json`, generado por `tools/ai-services/gen.py` a partir de
`tools/ai-services/services.tsv`. Cada servicio tiene:

* `names`: nombres de dominio. Un nombre cubre todo lo que cuelga de él (`chatgpt.com` cubre `files.chatgpt.com`); gana
  el nombre listado más específico, así que un host de API bajo un nombre de empresa compartido se distingue. La
  coincidencia es por etiquetas completas, nunca por parte de una palabra.
* `kind`: `chat`, `api`, `coding`, `media`, `agent`, `suite`, `device` o `router`.
* `ai_only`: `true` cuando los nombres solo llevan uso de IA. `false` marca un nombre compartido con otros usos. Se
  muestra como «puede incluir IA» y nunca se cuenta como uso de IA.
* `basis`, `source`, `read`: lo segura que es la fila, la dirección de donde procede y la fecha en que se leyó.
  **documentado** significa que lo dice un documento del fabricante o una norma; **mejor estimación** significa la
  práctica, una fuente de terceros o una inferencia; **verificado** significa visto en tráfico o equipos reales. Todavía
  no hay nada verificado en el catálogo. Una fila es tan segura como su nombre más débil. El generador rechaza una fila
  sin dirección de origen o sin fecha de lectura.

La lista **no es completa, ni puede serlo**: los nombres cambian, aparecen servicios nuevos y algunos usan nombres
compartidos. El catálogo contiene los grandes servicios y los que publican sus nombres de red; los servicios de imagen,
voz y vídeo, la mayoría de las herramientas de programación, los asistentes de escritura, los asistentes del navegador,
los asistentes de altavoces inteligentes y las plataformas de agentes alojadas **todavía no están** porque no se han leído
sus nombres de cada fabricante. Añádalos como filas propias (abajo).

El catálogo se distribuye con el programa. DENIS nunca descarga una lista de terceros. Mientras tenga activado
**Ajustes, Datos, «Actualizar automáticamente las listas incluidas»**, un catálogo más nuevo llega a través del mismo
archivo firmado que las demás listas incluidas (`lists.json`, comprobado contra la clave de publicación; un archivo más
antiguo o mucho más pequeño se rechaza y se conserva la lista anterior). Cuando solo la parte de IA de ese archivo no
supera la comprobación, las demás listas se siguen aplicando, se conserva la lista de servicios de IA que estaba en uso
(la incluida si no se había tomado ninguna antes) y Estado nombra la parte rechazada (código `ai_catalogue_refused`) con
el motivo. Con ese interruptor desactivado, el catálogo es el que venía con su versión.

### Sus propias filas, y desactivar una fila incluida

`GET /api/ai-services` muestra el catálogo en uso. `PUT /api/ai-services` (un administrador con sesión en la consola,
nunca un token de API) sustituye sus filas propias y la lista de servicios incluidos que están desactivados:

```json
{"own": [{"name": "Our model server", "names": ["models.example.org"], "kind": "api", "ai_only": true}],
 "off": ["poe"]}
```

Si alguna parte está mal, se rechaza todo el cambio. La respuesta es `400` con `{error, code, detail}`:

| Código | Significado |
|---|---|
| `ai_catalogue_name_invalid` | Un nombre no es un dominio que DENIS pueda comparar: una dirección, una sola palabra o un sufijo público como `co.uk`. `detail` lo nombra. |
| `ai_catalogue_row_invalid` | Una fila no tiene nombre, no tiene dominio o tiene un tipo que no es uno de los ocho. |
| `ai_catalogue_too_many` | Más de 40 filas propias o 400 nombres propios. |
| `ai_catalogue_duplicate` | Un nombre o una fila aparece dos veces. |
| `ai_catalogue_unknown_service` | Un id desactivado no está en la lista incluida. |

Un cambio se escribe en el registro de auditoría como `ai_catalogue.change` solo con recuentos, sin nombres. El catálogo
es uno por instalación: la consola de un inquilino no puede cambiarlo.

En la consola es la tarjeta **Lista de servicios de IA** de Ajustes → Datos (`#settings/data/ai-list`; la página
Servicios de IA enlaza con ella con «Cambiar la lista»). Muestra la fecha de la lista y de dónde proceden las filas
incluidas, sus filas propias (nombre, fabricante, tipo, nombres de dominio) y las filas incluidas que ha desactivado. Un
administrador de toda la instalación añade, edita y quita filas propias, y desactiva y vuelve a activar una fila
incluida; cada edición se queda en la tarjeta hasta que **Guardar la lista** la envía como un solo cambio, así que un
rechazo deja todo como lo escribió y nombra el fallo en su propia frase. Los límites (40 filas propias, 400 nombres) son
los que indica el servidor. Todos los demás, incluidos un administrador de sitio y un técnico de un MSP, leen la tarjeta
pero no pueden cambiarla. No se guarda nada en el navegador.

### Las llamadas propias de DENIS

Cuando pone una clave para «Explicar con IA», el equipo en el que se ejecuta DENIS llama a un proveedor de IA. Eso es
DENIS trabajando para usted, no un servicio de IA en uso en su red. El equipo de DENIS se excluye por sus propias
direcciones: un nombre que busque nunca se juzga como uso de IA, sea el nombre que sea.

### Cuando la lista es antigua

Si el catálogo en uso tiene más de 180 días, Estado muestra un aviso. Indica la antigüedad y qué hacer: actualizar DENIS
o activar la actualización automática de las listas incluidas. No dice que haya nada mal en su red.

## Su política por servicio de IA

Para cada servicio del catálogo usted decide una de tres cosas, para todo el inquilino y, donde lo necesite, por sitio:

| Decisión | Qué hace DENIS |
|---|---|
| **Permitido** | Cuenta el uso. Nunca hay alerta por usarlo. |
| **No permitido** | Una alerta (media) una vez por dispositivo y día, cada día en que un dispositivo lo usa, también mientras DENIS todavía está aprendiendo. |
| **Sin revisar** (lo predeterminado para todo servicio) | Aprende en silencio mientras DENIS aprende su red; después, una alerta (baja) la primera vez que cada dispositivo lo usa, y nunca más para ese dispositivo. |

`GET /api/ai-services/policy` (todo usuario con sesión, incluidos los tokens de API) muestra cada servicio del catálogo
con la decisión para todo el inquilino, las decisiones por sitio que usted puede ver y quién guardó la política y cuándo.
`PUT /api/ai-services/policy` (un administrador de todos los sitios, con sesión en la consola, nunca un token de API) la
sustituye:

```json
{"services": {"openai-chatgpt": "allowed", "deepseek": "not_allowed"},
 "sites": {"branch-office-agent-id": {"openai-chatgpt": "not_allowed"}},
 "quiet_allowed_uploads": false}
```

Un sitio se nombra por su id de agente; `""` es el sitio local. La decisión de un sitio prevalece sobre la del inquilino
para ese servicio. Si alguna parte está mal, se rechaza todo el cambio, con `400` y `{error, code, detail}`:

| Código | Significado |
|---|---|
| `ai_policy_decision_invalid` | Una decisión no es `allowed`, `not_allowed` ni `not_reviewed`. |
| `ai_policy_unknown_service` | Un id de servicio no está en el catálogo en uso (filas incluidas y sus propias filas). |
| `ai_policy_unknown_site` | Un sitio no es `""` ni el id de uno de sus agentes. |
| `ai_policy_too_many` | Más de 64 sitios, o más decisiones en un ámbito que servicios tiene el catálogo. |
| `ai_policy_changed` (`409`) | El cuerpo indicaba `if_at` (el `at` que leyó quien llama) y la política almacenada es más nueva: otra persona la cambió. Vuelva a leerla. Sin `if_at`, la política se sustituye como antes. |

Un cambio se escribe en el registro de auditoría como `ai_policy.change` solo con recuentos, sin nombres de servicio ni de
sitio, y se aplica a la detección en cuestión de segundos. La política pertenece a cada inquilino: en una instalación de
MSP cada cliente decide la suya, y el técnico del MSP puede leerla y nunca cambiarla.

## Alertas

| Regla | Cuándo | Necesita |
|---|---|---|
| [`ai_service_first_use`](detection-rules.md#ai_service_first_use-un-servicio-de-ia-usado-por-primera-vez-necesita-dns-pasivo-o-la-captura-de-nombres-de-servidor) | Un dispositivo usa un servicio de IA, juzgado según su política (arriba). | DNS pasivo, o la captura de nombres de servidor |
| [`upload_to_ai_service`](detection-rules.md#upload_to_ai_service-una-gran-subida-a-un-servicio-de-ia-necesita---flows-y-dns-pasivo) | Un dispositivo envía 20 MB o más en un día a un servicio de IA; para un servicio marcado como Permitido, solo desde 200 MB, o nunca cuando se pone `quiet_allowed_uploads`. Los dos umbrales son una mejor estimación y se pueden cambiar en la página de Reglas. | `--flows` y DNS pasivo |
| [`ai_service_from_unusual_device`](detection-rules.md#ai_service_from_unusual_device-un-servicio-de-ia-usado-por-un-servidor-o-un-dispositivo-industrial-necesita-dns-pasivo-o-la-captura-de-nombres-de-servidor) | Un servidor, NAS, hipervisor, sistema de almacenamiento, cámara, impresora, dispositivo industrial o un dispositivo de nivel Purdue 3 o inferior usa un servicio de IA. Su política no la silencia. Nunca se silencia para los dispositivos industriales. | DNS pasivo, o la captura de nombres de servidor |

Lo segura que es una alerta: la correspondencia de un nombre con un servicio está **documentada** en las filas cuyo
fundamento lo dice, y es una **mejor estimación** en las demás (cada alerta da el fundamento de la fila). Que se vio un
nombre es lo que DENIS observó. Ninguna de estas reglas se ha **verificado** todavía en tráfico real.

Lo que cumple toda regla de IA:

* **Solo nombres.** Un nombre se compara con el catálogo en memoria y se olvida; un nombre que no está en él nunca se
  guarda. Las reglas solo usan nombres que DENIS ya lee (DNS pasivo, y el nombre de servidor TLS cuando está activada la
  captura de nombres en el cable); nunca amplían la captura.
* **Un nombre compartido nunca es prueba.** Una fila con `ai_only: false` («puede incluir IA») nunca genera una alerta.
  Si quiere que se juzgue ese nombre, añada una fila propia con `ai_only: true`.
* **Sin nombres de usuario en las alertas.** Una alerta viaja a tokens de API, al técnico del MSP, a notificaciones y a
  exportaciones. Qué usuario estaba detrás de un dispositivo se muestra en la ventana del dispositivo, según el ajuste de
  identidad (`identity_visible_to`), no en la alerta.
* **No se puntúa a las personas.** Las reglas juzgan un dispositivo y un servicio, nunca el carácter ni la productividad
  de una persona.
* **El equipo de DENIS nunca se juzga**, ni tampoco las búsquedas de un servidor DNS local (son las de sus clientes).
* **Las reglas nuevas se retienen.** En una instalación que ya existía llegan desactivadas con la marca *Nueva en la
  4.8.0*; en una instalación nueva, `ai_service_first_use` y `upload_to_ai_service` están desactivadas hasta que usted
  las acepte, porque son supervisión de personas en el trabajo. `ai_service_from_unusual_device` está activada en una
  instalación nueva: juzga servidores y dispositivos industriales, no personas.

## El resumen de uso de IA

Desactivado de forma predeterminada. Cuando un administrador lo activa, DENIS guarda **una línea por dispositivo, servicio
de IA y día**: conexiones, bytes salientes y entrantes, cómo se vieron los nombres, las horas del día en que se usó y la
primera y la última vez. No guarda ningún nombre que no esté en la lista de servicios de IA, ninguna dirección, ningún
nombre de usuario ni ningún contenido. Las alertas sobre servicios de IA funcionan sin él.

* **El día** es el día del sitio propio del dispositivo (su zona horaria), o el de este servidor cuando el sitio no tiene
  ninguna.
* **Visto y atribuido** se mantienen separados. Un servicio se *ve* cuando el dispositivo buscó un nombre de la lista
  (respuesta DNS) o lo envió como nombre de servidor TLS. Los bytes se *atribuyen*: se cuentan por la dirección que buscó
  el dispositivo, así que, cuando una dirección sirve varios nombres, algunos bytes pueden pertenecer a otro sitio (mejor
  estimación, `bytes_basis: "dns_answer_of_address"`). Mientras el seguimiento de conexiones está desactivado, no se
  cuentan los bytes (`null`, nunca 0).
* **Nunca se registran**: los nombres compartidos con otros usos (las filas «puede incluir IA»), el equipo de DENIS y las
  búsquedas de un servidor DNS local. Los servidores y los dispositivos industriales sí se registran.
* **Límites**: como máximo 32 servicios por dispositivo y día y 500 000 líneas por inquilino. En el límite, una línea que
  existe se sigue actualizando y una nueva no se registra; lo omitido se cuenta (`limits.dropped_24h`). Un dispositivo
  que oculta los nombres que busca (DNS sobre HTTPS, Encrypted Client Hello, una VPN) falta aquí, no es cero.
* **Cuánto tiempo**: 30 días de forma predeterminada, de 1 a 90, nunca más que la retención general. **Desactivar no
  borra nada**: no se registra nada nuevo y las líneas caducan. Solo «Eliminar todo» (`DELETE /api/ai-use`) las quita
  ya; vuelve a pedir su contraseña (o, en una cuenta sin contraseña, un inicio de sesión de los últimos diez minutos) y
  también descarta las líneas que todavía esperan a escribirse, así que ninguna vuelve después. Borrar un dispositivo, o
  quitar un sitio, elimina las líneas de esos dispositivos, incluidas las que esperan; combinar dos dispositivos suma las
  líneas tanto en SQLite como en PostgreSQL; «Borrar todos los datos» lo vacía.
* **Los nombres de usuario** nunca se almacenan. Se unen cuando usted lee, a partir de los inicios de sesión
  (contabilidad RADIUS) del dispositivo que se solapan con el día, y solo se muestran a una persona cuyo rol es al menos
  el fijado para los inicios de sesión (`identity_visible_to`; editores de forma predeterminada). Un token de API y el
  técnico del MSP nunca los ven (`identity: "hidden"`); sin fuente de inicios de sesión, la respuesta dice
  `identity: "none"`. El resumen del Panel nunca contiene un nombre de usuario.

**En la ventana del dispositivo y en el Panel.** Mientras el resumen está activado, la ventana de un dispositivo muestra
lo que ha usado ese dispositivo. En **Resumen**, una línea bajo la información del activo nombra hasta tres servicios de
IA, cada uno como enlace a su fila en la página Servicios de IA: **a diario** significa que se usó en 5 o más de los
últimos 7 días; en otro caso, el número de días en que se usó en el periodo (**3 días**, **1 día**); más de tres terminan
en «y 2 más». En **Tráfico**, encima de las conexiones, la tarjeta **Servicios de IA** enumera por servicio su decisión
(una marca, la palabra y una forma de borde, nunca solo el color), los días que se usó, las horas del día en que se usó
(siempre las palabras, por ejemplo «entre las 08:00 y las 19:00», con una tira de 24 celdas al lado; ninguna hora se
llama tardía ni inusual), la primera y la última vez, los bytes enviados y recibidos (marcados con **≈**: una mejor
estimación, contados por la dirección que buscó el dispositivo; «sin contar» mientras el seguimiento de conexiones está
desactivado), cómo vio DENIS el nombre y un enlace a la alerta abierta cuando el dispositivo envió 20 MB o más al
servicio en un día. Debajo de la tabla: quién había iniciado sesión en el dispositivo en ese tiempo (solo para una persona
a la que el ajuste de identidad lo permita; en otro caso, una línea dice que está oculto; nada cuando no hay fuente de
inicios de sesión), la frase de que DENIS ve que un dispositivo habló con un servicio de IA y nunca lo que se dijo, y un
enlace a todos los servicios de IA. Mientras el resumen está desactivado, la línea de Resumen dice «no registrado (el
resumen de uso de IA está desactivado)» con un enlace a *Ajustes, Datos*, y Tráfico no dibuja nada. La tarjeta **La IA en
su red** del **Panel** (la tercera de la última fila) solo existe mientras el resumen está activado: «4 dispositivos
usaron 6 servicios de IA esta semana», como máximo seis servicios con sus primeros dispositivos, y para cada uno *Está
bien* (un administrador de toda la instalación; pone Permitido para toda la red, con **Deshacer**), *Dijo que está bien*,
*Dijo que no* o, para cualquier otro, *Aún sin decidir*. Cuando un dispositivo tiene un propietario definido, **Mostrar
para** añade *Dispositivos de <owner>*, y cada servicio lleva entonces una línea objetiva («Usado en 5 de los últimos 7
días, la última vez ...»); no se compara, juzga ni bloquea nada. Estas pantallas son vistas de solo lectura del registro
descrito arriba. Lo seguro que está DENIS de las cifras: documentado para la lista, mejor estimación para los bytes; nada
está verificado todavía en tráfico real.

| Ruta | Quién | Qué |
|---|---|---|
| `GET /api/ai-use?days=&site=&department=&device_type=` | todo lector (tokens de API: área inventory) | una fila por servicio usado en el periodo, con su decisión, dispositivos, usuarios, sitios, días activos, bytes |
| `GET /api/ai-use/services/{id}` | todo lector | los dispositivos de un servicio |
| `GET /api/ai-use/summary?days=&owner=` | todo lector | la tarjeta del Panel (sin nombres de usuario) |
| `GET /api/ai-use/export.csv` | todo lector | una línea por dispositivo, servicio y día; como máximo 50 000 líneas (10 000 para un token) |
| `GET /api/assets/{id}/ai-use` | todo lector del sitio del dispositivo | la ventana del dispositivo |
| `GET /api/ai-use/settings` | todo lector (área settings) | el interruptor, la retención, lo que se registra ahora |
| `PUT /api/ai-use/settings` | un administrador de todos los sitios, con sesión (nunca un token, nunca el técnico del MSP) | `{enabled?, retention_days?}` |
| `DELETE /api/ai-use` | un administrador de todos los sitios, con la contraseña de nuevo (el técnico del MSP con el nivel Admin, con un segundo factor de los últimos diez minutos) | quita todas las líneas |

Activarlo o desactivarlo, la retención y el borrado total se escriben en el registro de auditoría (`ai_use.settings`,
`ai_use.purge`, la exportación como `ai_use.export`) solo con recuentos. **Informe a sus usuarios** antes de activarlo:
vea Privacidad más abajo. Nada sobre el tráfico de IA está verificado todavía en una red real: las cifras son lo que
contiene el registro, no una medición que DENIS haya comprobado.

### La página, los ajustes y Estado

* **La página** (Gobernanza, Servicios de IA; vea el [recorrido por la consola](tour.md)) tiene una fila por servicio
  usado en el periodo: su decisión, dispositivos, usuarios (solo donde usted pueda verlos), sitios, días de uso y bytes
  marcados como mejor estimación. Haga clic en un servicio para desplegar sus dispositivos. Un administrador de toda la
  instalación fija la decisión en la fila; la página sirve para las decisiones incluso mientras el resumen está
  desactivado. Los nombres compartidos («puede incluir IA») se listan y nunca se cuentan. **Exportar CSV** da una línea
  por dispositivo, servicio y día (columnas en la [API](api.md)).
* **Ajustes, Datos, Resumen de uso de IA** contiene el interruptor (desactivado de forma predeterminada; **activarlo**
  pregunta una vez, con la frase sobre la supervisión del personal), el tiempo que se guardan las líneas (de 1 a 90 días,
  30 de forma predeterminada, nunca más que la retención general), lo que se registra ahora, qué nombres lee DENIS (DNS
  pasivo, nombres de servidor en el cable, seguimiento de conexiones) y **Eliminar todos los registros de uso de IA**.
  Solo puede cambiarlo el administrador del propio cliente; un técnico de un MSP no.
* **Estado** tiene la fila «Resumen de uso de IA» (activado o desactivado, líneas y dispositivos registrados) y dos
  avisos, ninguno de los cuales dice que haya nada mal en la red: `ai_use_no_source` (el resumen está activado pero DENIS
  no lee ningún nombre, así que no registra nada: active el DNS pasivo o la captura de nombres de servidor) y
  `ai_use_at_limit` (se omitieron líneas en el límite de 500 000: acorte el tiempo que se guardan las líneas o
  elimínelas).

### En un informe guardado

Todo informe que guarde (a mano o según la programación) recibe la sección **uso de IA**, después de las Alertas. Se crea
cuando se guarda el informe y queda **congelada** como el resto de la página: una decisión que cambie más tarde, o unas
líneas que borre más tarde, no cambian un informe ya guardado. El informe en vivo («Abrir un informe en vivo sin
guardarlo») no la lleva.

* El periodo y «Las decisiones tal como estaban cuando se guardó este informe (guardadas por última vez por ... el ...)»,
  y la fecha de la lista de servicios de IA.
* «10 dispositivos usaron 6 servicios de IA. Decisiones: 2 permitidos, 1 no permitido, 3 sin revisar.» y una fila por
  servicio: tipo, decisión, dispositivos, días de uso, bytes enviados y recibidos (mejor estimación, o «sin contar»
  mientras el seguimiento de conexiones está desactivado) y lo segura que es la fila de la lista (documentado, mejor
  estimación o verificado).
* **Dispositivos por servicio**: como máximo diez nombres de dispositivo para cada uno, los de más días primero, con la
  sitio, y luego «y N más».
* **Subidas por encima del umbral**: las alertas `upload_to_ai_service` del periodo (día, dispositivo, servicio, bytes de
  ese día, umbral, número de alerta y si está reconocida).
* **Servidores de IA en la red**: los dispositivos en los que el escaneo de puertos encontró uno, con qué seguridad
  (confirmado por su respuesta, o estimación por puerto) y si internet llegó a él en el periodo.
* **Lo que esta sección no puede mostrar**: los cinco límites de abajo y la frase «Esto es un inventario, no una
  declaración sobre el cumplimiento de ninguna ley o norma.»

**Nunca un nombre de usuario**, porque un informe guardado se envía por correo y se comparte por enlace. Con el resumen
desactivado en ese momento, la parte de servicios es una sola frase que lo dice; las subidas y los servidores de IA se
mantienen (proceden de las alertas y del escaneo de puertos, que funcionan sin el resumen). Si no hay nada en absoluto que
decir, la sección se omite. Un informe tiene la antigüedad de su fecha: las decisiones y las cifras son las de aquel día.

### Con qué seguridad, en un solo sitio

En esta página y en la consola se usan las mismas tres palabras. **documentado**: lo dice un documento del fabricante o
una norma. **mejor estimación**: la práctica, una fuente de terceros o una inferencia (toda cifra de bytes lo es, porque
los bytes se cuentan por la dirección que buscó un dispositivo). **verificado**: visto en tráfico o equipos reales. Nada
sobre el tráfico de IA, las reglas de IA, el resumen o los servidores de IA locales está verificado todavía en una red
real. El resumen no lleva la etiqueta «Experimental»: es opcional y está desactivado de forma predeterminada.

### Límites, dichos claramente

* DENIS no ve qué se dijo, qué modelo respondió ni si se usó una cuenta de empresa o una personal.
* Un dispositivo que oculta los nombres que busca (DNS sobre HTTPS, Encrypted Client Hello, una VPN) falta, no es cero.
* La parte de IA de una suite no se cuenta; un asistente dentro de una aplicación no genera tráfico propio.
* La lista de servicios de IA es corta y con fuentes, no completa, y los bytes se cuentan por la dirección que buscó un
  dispositivo.
* El resumen es un inventario, no una declaración sobre el cumplimiento de ninguna ley o norma.

## Privacidad

El uso de IA es un dato personal. En una empresa, qué servicio de IA usa una persona y cuándo es supervisión del personal.
Muchos países exigen una base jurídica, una prueba de proporcionalidad antes de empezar e informar al personal; en algunos
países el comité de empresa tiene voz. **Esto no es asesoramiento jurídico**: consulte al suyo. Lo que hace DENIS para
mantenerlo pequeño:

* Está **desactivado de forma predeterminada**, y activarlo pregunta una vez y lo dice.
* Guarda **solo metadatos**: una línea por dispositivo, servicio y día, con recuentos y horas. Sin contenido, sin
  dirección, sin ningún nombre que no esté en la lista de servicios de IA y **sin nombre de usuario** (un usuario se une a
  partir de los inicios de sesión solo cuando usted lee, y solo para una persona cuyo rol puede verlos).
* Guarda las líneas durante **30 días** salvo que elija de 1 a 90, y puede borrarlas todas de golpe.
* Nunca clasifica ni puntúa a una persona: no hay ninguna lista de «usuarios principales».
* El catálogo no contiene datos de clientes, y DENIS no envía nombres ni recuentos a ningún servicio externo para
  clasificarlos.

## Servidores de IA en su propia red

Muchas personas ejecutan ellas mismas un servidor de IA (Ollama, LM Studio, ComfyUI, una base de datos vectorial, una
herramienta de automatización). Ese servidor suele ser accesible desde cualquier dispositivo de la red, y a veces desde
internet, sin contraseña. DENIS los encuentra de dos formas y le dice con qué seguridad:

| Redacción | Qué significa | Con qué seguridad |
|---|---|---|
| `Ollama (port guess)` | Un dispositivo tiene abierto el puerto que suele usar Ollama (11434). Los puertos se pueden cambiar, y un número de puerto nunca demuestra un servicio. | mejor estimación (IANA registra 11434 para Ollama, así que el puerto está documentado; que este dispositivo lo ejecute es una estimación) |
| `Ollama, confirmed by its answer` | El servicio respondió a un único `GET /` simple con `Ollama is running` en el último escaneo de puertos del dispositivo. DENIS guarda la hora del escaneo con la respuesta; tras un escaneo posterior en el que no se volvió a leer la respuesta (el puerto no contestó a tiempo, o ahora responde allí otro servicio), vuelve a ser una estimación por puerto hasta que Ollama responda otra vez. | documentado (es la respuesta que describe la propia documentación de Ollama); DENIS todavía no lo ha visto en equipos reales |

Los puertos son: 11434 (Ollama), 1234 (LM Studio), 7860 (Gradio, también text-generation-webui y Langflow), 8188
(ComfyUI), 6333 (Qdrant), 19530 (Milvus), 5678 (n8n), 9931 (servidor llama.cpp). Salvo Ollama, estos puertos son una
**mejor estimación**. Los puertos 3000, 8000, 8080 y 8888 no son puertos de IA (los usan muchas otras cosas): ahí solo
decide el título de la página, y solo mientras el sondeo de servicios (Ajustes, Captura, Certificados y páginas web)
está activado: «Open WebUI», «ComfyUI», «vLLM» y «Jupyter» se reconocen así. Un título cuenta mientras el sondeo lo
haya leído como máximo 14 días antes del último escaneo de puertos del dispositivo; uno más antiguo, o leído antes de
la 4.10.1 y no desde entonces, no cuenta nada hasta que el sondeo lo lea de nuevo. Jupyter es un servidor de
notebooks, no un servidor de IA: se le nombra igual, pero su rol es «notebook server» y la alerta dice **Servidor de
cuadernos accesible desde Internet, contraseña: no se puede saber**.

Cómo funciona y qué no hace:

* El escaneo de puertos comprueba estos puertos como cualquier otro. Nunca se ejecuta con `--passive-only`, nunca en
  dispositivos industriales ni en rangos que haya excluido, exactamente como antes.
* Para Ollama, DENIS hace una única petición `GET /` simple en el puerto 11434 de un dispositivo cuyo escaneo encontró ese
  puerto abierto. No pregunta nada más: ni lista de modelos, ni instrucción.
* Un dispositivo con un servidor de IA confirmado lleva el rol «Servidor de IA» en las razones de la suposición de su tipo
  («notebook server» para Jupyter). Su tipo no cambia. Una estimación por puerto nunca crea por sí sola un rol. En los
  detalles de la alerta, `ai_server.kind` es `ai` o `notebook`.
* La alerta «entrante desde una dirección pública» (una conexión abierta desde internet hacia un dispositivo) nombra el
  servidor en sus pruebas. Cuando la respuesta demuestra que no se pidió contraseña (Ollama no tiene inicio de sesión y
  respondió a una petición anónima), la alerta dice: **Servidor de IA sin contraseña, accesible desde Internet**. Cuando
  DENIS nombró el servidor por un título de página dice «contraseña: no se puede saber»; para una estimación por puerto no
  añade nada sobre contraseñas.
* Desde la 4.11.0 un servidor de IA confirmado es también un
  [hallazgo](detection-rules.md#servidores-de-ia-como-hallazgos) permanente en su dispositivo: `ai_server_present`
  (bajo) y `ai_server_open` (medio), porque su página de inicio responde sin iniciar sesión. Una suposición por el
  puerto o un título de página por sí solos no crean ningún hallazgo.
* La solución está del lado de quien gestiona el servidor: que escuche solo en la dirección local, o ponerlo detrás de un
  proxy que pida contraseña. DENIS no cambia el servidor.

<!-- source-sha256: 266a3be233c1d6874b80b1a2c7432280fae301472d073b480e05fa8c3da86f25 -->
