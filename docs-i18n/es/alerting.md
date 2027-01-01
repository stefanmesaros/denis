# Alertas externas: hacer llegar las alertas a su equipo

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/alerting.md).*

Las alertas aparecen siempre en la consola. **Alertas externas** (*Ajustes → Notificaciones*, administradores) además las
envía fuera, para que nadie tenga que estar vigilando la consola. Añada tantos canales como quiera; cada uno tiene su propia
puntuación mínima.

| Canal | Qué necesita | Notas |
|---|---|---|
| **Slack** | una URL de *Incoming Webhook* | un mensaje por alerta con el dispositivo, por qué obtuvo esa puntuación y qué hacer |
| **Microsoft Teams** | una URL de webhook de **Workflows** («Send webhook alerts to a channel», o un flujo activado por *When a Teams webhook request is received*) | se envía como Adaptive Card. Microsoft retiró los antiguos Office 365 Connectors, así que use Workflows |
| **Discord** | una URL de webhook de canal | las menciones están desactivadas, así que un dispositivo llamado `@everyone` no puede avisar a nadie |
| **PagerDuty** | una clave de integración de *Events API v2* | para avisar de guardia. La puntuación mínima predeterminada es 70; las repeticiones sobre el mismo dispositivo se agrupan en un incidente; la gravedad se asigna a critical / error / warning / info |
| **Pushover** | un token de aplicación (pushover.net/apps) y su clave de usuario o de grupo | notificaciones push a teléfonos. Las alertas *altas* van con prioridad alta (se saltan las horas de silencio), las medias como normales y las bajas como bajas; nada pide confirmación |
| **ntfy** | la dirección de su tema, como `https://ntfy.sh/your-topic` (o un tema en su propio servidor ntfy); un token de acceso si el tema está protegido | notificaciones push sin cuenta. La prioridad sigue a la gravedad (urgente para una puntuación de 90 o más). En el servidor público el nombre del tema es el único secreto: hágalo largo y aleatorio. Un token nunca se envía por `http://` sin cifrar |
| **Correo electrónico** | un servidor SMTP (STARTTLS o TLS), direcciones de remitente y destinatario | correo en texto sin formato con el mismo contenido |
| **Jira** | la dirección de su sitio Jira, el correo de la cuenta, un token de API y una clave de proyecto | crea una incidencia real por alerta mediante la API REST de la nube. DENIS nunca la actualiza ni la cierra después: eso se hace en Jira como con cualquier otro ticket |
| **ServiceNow** | la dirección de su instancia, un nombre de usuario y una contraseña | crea un incidente real por mensaje mediante la Table API. La gravedad se asigna a urgencia/impacto. DENIS no busca ni actualiza un incidente que creó antes: cada mensaje es un incidente nuevo, y las repeticiones sobre el mismo dispositivo o la misma acción llevan el mismo `correlation_id` (la misma clave que la de PagerDuty), así que una regla de negocio o un filtro sobre ese campo en ServiceNow puede agruparlas |
| **Webhook genérico** | cualquier URL que acepte un POST JSON | Mattermost, Zapier, su propio código. Secreto de firma opcional |

Pulse **Probar** en un canal para enviar un mensaje de prueba y ver enseguida si funciona.

## Individualmente o agrupadas en incidentes

Cada canal tiene además su propia opción de **Entrega**:

* **Cada alerta, individualmente** (predeterminado): un mensaje por alerta, como se describe más abajo.
* **Agrupar alertas relacionadas en incidentes**: un mensaje en el momento en que un [incidente](incidents.md) se abre,
  escala o se reabre, más cualquier alerta que nunca se incorporó a ninguno. Una alerta ya absorbida en un incidente que ya se
  notificó a ese canal nunca envía un segundo mensaje por ella. Una alerta que se incorpora a un incidente del que el canal
  nunca oyó hablar (el incidente se abrió por debajo de la puntuación mínima del canal, o su mensaje se abandonó o se canceló)
  se envía por sí sola, de modo que un incidente leve nunca se traga una alerta grave (4.5). PagerDuty actualiza el mismo
  incidente al escalar en lugar de abrir uno nuevo, la misma idea que su propia agrupación de repeticiones de más abajo; un
  incidente de ServiceNow creado por una escalada lleva el mismo `correlation_id` que el primero.

Desactivar por completo los incidentes (**Agrupar alertas relacionadas en incidentes**, arriba en *Ajustes →
Notificaciones*, activado de forma predeterminada) no toca la entrega: solo significa que nunca hay nada que agrupar para un
canal configurado como «agrupado», así que ese canal se comporta discretamente como «individualmente» hasta que se vuelvan a
activar los incidentes.

## Qué se envía y cuándo

* Solo las alertas reales (no los sucesos de bajo nivel `info`) con la **puntuación mínima** del canal o más. Dos mensajes de
  mantenimiento se deciden solo por el ajuste *Qué alertas* del canal, sea cual sea su puntuación mínima (4.5): el resumen
  diario (solo en un canal «solo importantes», cuando nombra un proveedor nuevo de un dispositivo de infraestructura o
  industrial) y los avisos de licencia (*la licencia caduca pronto*, *periodo de gracia*). Sus puntuaciones (10 a 55) no
  dicen nada sobre el peligro, y un canal predeterminado (mínimo 50, PagerDuty 70) de otro modo no los recibiría nunca. El
  webhook de línea de órdenes conserva su `--webhook-min-score`.
* **Un mensaje por alerta**, salvo que haya más de cinco esperando para un canal; entonces salen como **un resumen** con las
  más graves. Una tormenta de alertas nunca inunda una sala de chat. (Este es el comportamiento de alerta individual; un
  canal configurado para entregar incidentes agrupados sigue en su lugar la regla anterior.)
* Un canal caído no pierde alertas: reintenta con una pausa creciente (hasta 15 minutos) y se pone al día cuando vuelve,
  también después de que DENIS se reiniciara o de que otro nodo tomara el relevo. Las alertas de más de 24 horas no se envían
  con retraso: se marcan como no entregadas, se cuentan y se enumeran en *Envíos* (abajo). **La entrega es al menos una vez,
  nunca exactamente una vez.**
* Un canal nuevo empieza desde *ahora*; no reproduce el historial.
* **Los datos de demostración nunca se envían.** Las alertas de *Cargar datos de demostración* (Ajustes → Datos) son
  ficticias: ningún canal, ninguna exportación a SIEM o syslog ni ningún enlace de MSP las recibe, tampoco en una instalación
  que solo tenga la demostración (4.9.0; verificado con pruebas en proceso). Se siguen mostrando en la consola y en el resumen
  diario, como se describe abajo.
* **Una alerta elevada llega a un canal que la había dejado fuera (4.9.0).** Cuando DENIS eleva la gravedad de una alerta
  porque después llegó un dato (la regla de túneles, [reglas de detección](detection-rules.md)), un canal cuya puntuación
  mínima o cuyo ajuste *solo importantes* dejó fuera la alerta con su primera puntuación la recibe una vez con la más alta,
  como un mensaje de alerta corriente con una línea «Raised from» (por ejemplo `Raised from: MEDIUM 55`). Se envía una sola
  vez: el mensaje se identifica por la alerta y el canal, así que una repetición, un reinicio u otro nodo que tome el relevo
  no vuelven a enviarlo. A un canal que ya envió la alerta (o que aún la tiene en espera) no se le vuelve a avisar: un segundo
  mensaje sobre la misma alerta solo la repetiría. Los demás filtros siguen aplicándose (modo de mantenimiento, la fecha de
  silencio de un dispositivo, la antigüedad de 24 horas, la agrupación en incidentes, los datos de demostración). Una
  elevación de una alerta que el canal todavía no ha leído no necesita nada más: el canal la lee tal como está ahora. Un canal
  añadido después de la elevación no la recibe (verificado con pruebas en proceso). En *Envíos* ese mensaje dice *Alert #n,
  raised*.
* **Modo de mantenimiento** (*Ajustes → Notificaciones*): silencia *todos* los canales entre 30 minutos y 7 días durante
  trabajos planificados. Mientras está activado, un aviso se muestra en todas las pantallas, y las alertas y avisos generados
  entretanto **no** se envían después. Los mensajes que ya estaban esperando cuando empezó (una alerta que se reintenta contra
  un receptor caído, un resumen semanal) se retienen, no se descartan, y salen cuando termina el mantenimiento, salvo que para
  entonces tengan más de 24 horas (4.5).
  Si DENIS no puede leer o entender el ajuste de mantenimiento (la base de datos no responde, o el valor guardado está
  dañado), no supone «desactivado»: esos mensajes esperan como en mantenimiento, se envían cuando se puede leer el ajuste, y
  Estado nombra *Ajuste de mantenimiento para las notificaciones* tras tres intentos fallidos seguidos. Los mensajes de
  aplicación y de MSP se envían durante el mantenimiento como antes, y también el flujo de **incidentes** del SIEM: es una
  exportación, como el flujo de sucesos del SIEM, que el modo de mantenimiento tampoco detiene.
* **Silenciar un dispositivo**: en el formulario de edición de un dispositivo, *Silenciar notificaciones hasta* una fecha
  (hasta el final de ese día en la zona horaria propia del sitio, o en la de la consola para la red propia de la consola; antes
  de la 4.5 el día terminaba a medianoche UTC). Las alertas del dispositivo se siguen mostrando en la consola.
* **Desactivar un canal** (y volver a activarlo) cancela sus alertas en espera (vuelven desde el puesto del canal en el flujo
  de alertas, que no avanza mientras está desactivado) pero **retiene** sus mensajes de aplicación y de MSP: se envían cuando
  el canal vuelve a estar activado, o se abandonan tras 24 horas (4.5; antes se cancelaban para siempre). **Eliminar** un
  canal cancela todo lo que esperaba para él.
* Editar la dirección de un canal envía lo que todavía esperaba para él a la dirección nueva.
* Cada cambio en los canales y en el modo de mantenimiento queda en el registro de auditoría.

## Qué pasó con una notificación

Cada mensaje a un canal (una alerta, un resumen, un incidente, un aviso de aplicación o del sistema) se escribe en una cola de
la base de datos y se envía desde ahí, así que puede ver en qué punto está.

![Ajustes, Notificaciones: cada canal con lo que está en espera y lo entregado en 24 horas, y la lista Envíos](../../docs/img/settings-notifications.png)

* **En una alerta o un incidente**, el cuadro de diálogo tiene un bloque **Notificaciones**: una línea por canal con el estado
  en palabras (*Delivered 12:03*, *Waiting, next try in 4 minutes*, *No entregada: era demasiado antigua cuando pudo enviarse*,
  *In a summary of 7 alerts, delivered 12:05*), el número de intentos y la clave del ticket cuando el receptor dio una. Un
  canal que no aparece no aceptó la alerta: su puntuación mínima, su ajuste *Qué alertas*, el modo de mantenimiento o un
  dispositivo silenciado la dejaron fuera. Todos los que pueden leer la alerta ven el canal y el estado; el texto de error del
  receptor es para administradores.
* **Ajustes → Notificaciones** muestra, para cada canal, cuántos mensajes esperan y desde hace cuánto, cuántos se entregaron y
  cuántos se abandonaron en las últimas 24 horas, el último éxito y el último error. Estas cifras proceden de la base de
  datos, así que sobreviven a un reinicio. **Enviar de nuevo las no entregadas** vuelve a intentar los mensajes abandonados de
  un canal (alertas de hasta 7 días). La lista **Envíos** de abajo muestra la cola, lo más reciente primero, filtrada por canal
  y estado, y cada fila en espera o abandonada tiene **Enviar de nuevo**. **Probar** sigue enviando un mensaje de inmediato y
  no está en la cola.
* **Reintentos:** un envío fallido se vuelve a intentar a los 15 segundos, y después con una pausa que se duplica hasta 15
  minutos. A un receptor que dice *try later* (HTTP 429 o 503 con `Retry-After`) se le obedece hasta 15 minutos. Un rechazo
  que más intentos no arreglarán (una clave o URL errónea: 400, 401, 403, 404, 413) se abandona tras tres intentos; editar el
  canal da a sus mensajes abandonados recientes otra oportunidad. Las respuestas de Telegram se leen igual (4.5): un bot
  bloqueado, un token revocado, un chat que no existe y un canal aún no emparejado son rechazos, y se obedece el propio
  *retry after N* de Telegram.
* **Editar un canal de correo electrónico:** un campo de contraseña vacío conserva la contraseña guardada (4.10.1; antes la
  consola enviaba una vacía, lo que la borraba: si el correo dejó de llegar tras editar el canal, vuelva a introducir la
  contraseña).
* **Telegram** (*Ajustes → Notificaciones*, 4.10.1): pegue el token de un bot creado con @BotFather. El canal no envía nada
  hasta que su chat se empareja en *Autopilot → Aprobación por teléfono*.
* **Resúmenes a PagerDuty:** cada resumen (una tormenta de alertas, un atraso) es su propio incidente de PagerDuty, y un
  resumen de atraso lleva la gravedad y la puntuación de la alerta más grave que contiene, no de la primera (4.5).
* **Probar** un canal de PagerDuty resuelve el incidente de prueba justo después de abrirlo; una prueba al webhook genérico
  lleva un `delivery_id` y una `Idempotency-Key` (`test-<time>`) como un mensaje real (4.5). Una prueba a Jira o ServiceNow
  crea un ticket real.
* **Una avalancha:** cuando un canal ya tiene 50 mensajes esperando, las alertas nuevas para él se pliegan en un resumen que
  las cuenta; a 1.000 mensajes en espera para un canal (20.000 en total) los nuevos se rechazan y se cuentan. Los mensajes de
  aplicación y de MSP nunca se pliegan y se envían primero, en su propio carril, por delante del flujo de alertas.
* **Estado** avisa cuando algo se abandonó en la última hora, cuando el mensaje más antiguo de un canal ha esperado más de 15
  minutos y cuando se rechazaron mensajes porque había demasiados en espera.
* El flujo de **incidentes** del SIEM (consulte [Exportar a SIEM](export.md)) usa la misma cola como un canal llamado *Flujo de incidentes al SIEM*, que se muestra solo para lectura una vez que ha tenido un registro.

## Qué alertas recibe un canal: todas o solo las importantes

Cada canal tiene un ajuste **Qué alertas**:

* **Solo importantes** (el predeterminado para un canal nuevo) envía lo que merece interrumpir a alguien: una puntuación de 70
  o más, los tipos que nunca se mantienen en silencio (coincidencia con la lista de amenazas, servidor DHCP o anuncio de
  router no autorizado, cambio de opción DHCP, agotamiento de DHCP, cambio de servidor DNS, fan-out, conflicto de direcciones
  en la pasarela, infracciones de segmentación y similares) a nivel medio o superior, un conflicto de direcciones, comandos
  industriales de control y de escritura, y un dispositivo nuevo desconocido desde la puntuación 50. El resumen diario se
  envía solo cuando nombra un proveedor que un dispositivo de infraestructura o industrial nunca había usado. Los sucesos
  rutinarios nunca se envían: están en la consola y en el resumen diario.
* **Todas las alertas desde la puntuación mínima** es lo que un canal ha hecho siempre. Un canal que existía antes de este
  ajuste lo conserva; actualizar no cambia nada de lo que recibe un busca, hasta que usted lo cambie en el canal.

Un canal que recibe solo el resumen diario, o cuya política es *Autopilot*, no recibe mensajes sobre incidentes (4.10.1): el
resumen y los mensajes propios de Autopilot los incluyen. Un canal que recibe solo alertas importantes y está configurado
para incidentes recibe un incidente solo cuando al menos una de sus alertas es importante o su prioridad es *act now*
(4.10.1; antes, todo incidente a partir de la puntuación mínima del canal). Un incidente que pasa a *act now* más tarde se
envía entonces, y una alerta importante que se une a un incidente que el canal no recibió se envía por separado.

## Autopilot y sus canales

[Autopilot](autopilot.md) (Experimental, desactivado de forma predeterminada) clasifica las alertas en «interrumpir ahora», el
informe diario, el informe semanal y «archivado», y le pregunta antes de cambiar nada. No cambia lo que hacen sus canales: un
canal conserva la política que usted le dio (todas las alertas, o solo las importantes) exactamente como antes, y en modo
sombra no se envía nada en absoluto. Lo que Autopilot añade a los mensajes es una explicación de una línea, una respuesta
propuesta y el informe, y usa la misma prueba de «solo importantes» que la política propia de un canal, así que nunca
discrepan sobre lo que es importante.

Una alerta que usted le dijo a Autopilot que aceptara como normal para un dispositivo **no** se descarta: se guarda como una
entrada silenciosa y aparece en el resumen diario (vea «Lo que DENIS mantiene en silencio» más abajo), y la página Reglas
enumera cada una de esas aceptaciones con su caducidad y un botón para retirarla.

## Lo que DENIS mantiene en silencio

Un suceso rutinario (una dirección nueva de un proveedor que un dispositivo ya usa, puertos aleatorios entre pares, un
teléfono ausente, un volumen muy dentro de lo que un dispositivo envía normalmente y similares) no se elimina ni se oculta:
se **mantiene en silencio**. Se guarda como un suceso `info` con el registro del motivo (`raw_details.quiet`: el código del
motivo, el perfil de silencio del dispositivo, una frase sencilla y lo que habría sido), se cuenta y aparece en el **resumen
diario**. Nada silencioso se envía nunca a un canal.

* **Mostrar silenciosas** en la página Alertas enumera los sucesos silenciosos en la lista, en gris, cada uno con su motivo. La
  línea sobre la lista dice cuántas alertas requieren revisión y cuántas se mantuvieron en silencio hoy.
* **El resumen diario** es un informe guardado por sitio y día local (el Panel muestra el de ayer, y su cuadro de diálogo
  muestra cada dispositivo: lo que generó, lo que se mantuvo en silencio y por qué, qué proveedores alcanzó y cuáles eran
  nuevos). Son datos, no una alerta: no se cuenta como alerta abierta y no participa en incidentes.
* **Motivos**, que nunca cambian de código: `known_owner`, `p2p_udp`, `port_coincidence`, `off_scope_private`,
  `smb_fallback`, `within_peak`, `profile_floor`, `same_device`, `known_pair`, `mac_rotation`, `personal_presence`,
  `personal_hours`, `learning_digest`, `watch_quiet`.
* **Nunca se mantienen en silencio:** sea cual sea el perfil, el responsable o el ajuste, siempre se generan una coincidencia
  con la lista de amenazas, un servidor DHCP o anuncio de router no autorizado, un cambio de opción DHCP, el agotamiento de
  DHCP, un cambio de servidor DNS, el fan-out saliente, un barrido de su red, los comandos industriales de control y
  escritura, las infracciones de segmentación, un dispositivo nuevo en un puerto vigilado, un cambio de huella, un conflicto
  en la dirección de la pasarela y un dispositivo nuevo con una MAC de fabricante. También cualquier suceso con un puerto de
  riesgo, una dirección de la lista de amenazas, 10 MB o más a un proveedor nuevo o 200 MB o más en cinco minutos desde un
  dispositivo que no es un servidor.
* Los **Perfiles de silencio** (estándar, IoT en la nube, personal, infraestructura, industrial) deciden qué sucesos rutinarios se
  mantienen en silencio para un dispositivo. DENIS sugiere uno a partir del tipo de dispositivo; cámbielo en el panel del
  dispositivo. La página Reglas enumera cada perfil, cuántos dispositivos lo tienen y qué cambia.
* **Permitir este proveedor** (en el cuadro de diálogo de una alerta): registra un proveedor como uno que este dispositivo usa,
  de modo que lo que haga después se mantiene en silencio. No añade ninguna excepción y queda en el registro de auditoría. Un
  administrador puede permitirlo para todos los dispositivos de un perfil. **Confirmar todas las similares** cierra todas las
  alertas abiertas del mismo tipo sobre el mismo proveedor de los últimos 7 días (nunca para los tipos de arriba).
* **Esto es normal** (cuadro de diálogo de una alerta; editores y administradores): confirma la alerta como comportamiento
  esperado y guarda una excepción durante 90 días (de 1 a 365; un administrador de toda la instalación también puede elegir
  *Sin caducidad*, con una advertencia de que oculta las alertas posteriores del mismo tipo para siempre hasta que se quite,
  4.6.2). *Esta regla en este dispositivo*, *this rule, this device and this destination* o *everything ordinary on this
  device*. Una alerta posterior que cubra se mantiene en silencio (motivo `owner_exception`, con quién hizo la excepción),
  nunca se descarta: **Mostrar silenciosas** la enumera, el resumen diario y los contadores la cuentan y
  `GET /api/rules/normal/suppressed` las enumera por excepción. Quite una excepción en la página Reglas (administradores) y la
  regla vuelve a alertar; cuando caduca ocurre lo mismo. Nunca cubre los tipos anteriores que nunca se mantienen en silencio,
  las alertas de reclamación de dirección y de dispositivo nuevo, una alerta con un puerto de riesgo, una dirección de la
  lista de amenazas o una transferencia grande, sus propias reglas (tienen sus propias excepciones) ni una alerta industrial
  de gravedad alta; la opción de todo el dispositivo tampoco cubre nunca ninguna alerta industrial o de gravedad alta. Para
  una alerta que nunca puede cubrir, el cuadro de diálogo lo dice y explica por qué en cuanto se abre, sin formulario (4.10.1);
  un administrador recibe allí en su lugar el camino a *Silenciar esta regla para este dispositivo…*, cuyas alertas entonces
  no se guardan en absoluto.
* **Con qué frecuencia se actuó sobre cada regla**: DENIS guarda, por regla y día, cuántas alertas se generaron, se mantuvieron
  en silencio, se confirmaron como resueltas, falsas o esperadas, se cerraron automáticamente o se pusieron en un incidente, y
  cuántas nadie revisó tras una semana. Son solo recuentos (sin direcciones), guardados 400 días sea cual sea la retención de
  sucesos. Sus propias reglas se cuentan una a una. `GET /api/rules/outcomes` (y `.csv`) los lee.
* Las **reglas que están desactivadas** no juzgan nada, así que no generan nada y ninguno de sus canales se entera de ellas:
  una regla nueva en una versión llega desactivada (vea [Reglas nuevas en una versión](detection-rules.md#reglas-nuevas-en-una-versión)).
  Las pruebas, que tenía la 4.4.0, se eliminaron en la 4.4.1
  ([Pruebas (eliminadas en la 4.4.1)](detection-rules.md#pruebas-eliminadas-en-la-441)).
* **Cerrar automáticamente las alertas bajas** (*Ajustes → Notificaciones → Alertas rutinarias silenciosas*, desactivado de
  forma predeterminada): una alerta baja que no ha vuelto a ocurrir (mismo dispositivo, tipo y proveedor) durante 3 a 30 días
  (7 de forma predeterminada) la confirma el sistema. El historial de la alerta lo dice, y se puede deshacer. Las alertas
  medias y altas, los tipos de arriba y las alertas de un incidente que nadie ha resuelto todavía (abierto o reconocido, por
  mucho tiempo que lleve) nunca se cierran así.
* **El interruptor de emergencia**: *Mantener en silencio los eventos rutinarios* en el mismo recuadro. Desactivado, cada
  suceso se genera como alerta, como antes. Se aplica en segundos.
* La lista Alertas se ordena por **prioridad** de forma predeterminada: primero las alertas de un incidente, después los tipos
  que nunca se mantienen en silencio, después la puntuación más alta y después las más recientes.
* `GET /api/quiet/counters`, `GET /api/digest` y `GET/PUT /api/noise` leen y cambian todo esto (vea la referencia de la API);
  `/metrics` tiene `denis_alerts_quieted_total{kind,reason}` y `denis_digest_devices` (el resumen más reciente de cada sitio, sumados).

Sin conexión, la herramienta propia del proyecto de reproducción de ruido reproduce esta capa de políticas sobre una
exportación CSV de alertas, y una segunda herramienta deja una exportación segura para compartir. Ninguna forma parte del
paquete de la versión.

## Mensajes sobre acciones de aplicación

Cuando DENIS bloquea, pone en cuarentena, libera o prorroga algo, o un bloqueo termina según lo programado, cada canal activado
recibe un mensaje, sea cual sea su puntuación mínima e incluso en modo de mantenimiento. El título dice lo que ocurrió
(`Blocked: laptop-anna`, `Released: …`, `Block extended: …`, `Block ended on schedule: …`,
`Block ended later than planned: …`, `Check: …` cuando no se pudo
confirmar el cambio). Las líneas indican:

* el dispositivo: su nombre, el nombre de host que DENIS aprendió en su red, su dirección IP y su dirección MAC;
* para un flujo o una dirección fuera de su red: la dirección, su nombre DNS inverso, su país (una bandera y el código de país en
  los mensajes de chat y push, el nombre del país en correo y tickets) y el propietario de la red. Proceden del enriquecimiento
  de IP que DENIS ya guarda (Ajustes → Captura → Inteligencia de red): el envío de un mensaje nunca espera una
  consulta, y una
  dirección interna nunca se consulta. Un nombre inverso que todavía no se conoce se pide en segundo plano (como máximo 30
  direcciones por minuto, solo cuando el DNS inverso está activado), así que puede faltar en el primer mensaje;
* el cortafuegos o switch, la hora de fin, quién lo hizo (una persona, una política de automatización, Autopilot o la
  programación) y el motivo que escribió esa persona.

Dos opciones por canal (**Editar…**): **Omitir el motivo y la persona** (para un canal que lee mucha gente) y **Mensajes más
cortos** (sin dirección MAC ni propietario de la red). Con Pushover el mensaje enlaza con la acción cuando DENIS conoce su propia
dirección (`--public-url`). PagerDuty pliega todos los mensajes sobre una acción en un solo incidente; ServiceNow archiva cada
mensaje como su propio incidente, con la clave de la acción como `correlation_id`. **Omitir el motivo y la persona** también los
quita de los detalles que recibe un webhook genérico (`by`, `reason` y similares), y los mensajes de puerto de switch nombran a
la persona solo en su propia línea *By*.

## El centro de notificaciones

La campana de la barra superior, entre el switch claro/oscuro y su cuenta, enumera lo que debería saber: acciones que DENIS
realizó o que no pudo confirmar, bloqueos liberados, prorrogados o terminados, lo que hizo la automatización o Autopilot, que se
alcanzó el límite de acciones por hora, un conector al que DENIS no pudo llegar, cambios en el interruptor de emergencia, los
interruptores de laboratorio y la lista «No tocar», un sitio cuyo agente dejó de informar, una copia de seguridad fallida, una
actualización disponible o instalada, la licencia y un MSP que abre una sesión remota. Una interfaz de captura que cae y vuelve
también aparecerá aquí.

* El número de la campana cuenta lo que no ha leído (rojo cuando algo requiere acción). Un aviso se lee cuando lo abre o elige
  **Marcar todo como leído**; abrir la campana no marca nada.
* **Mostrar todo** abre la lista completa con filtros por categoría, gravedad y no leídos. En **Mostrar en la campana** puede
  ocultar categorías de su propia campana (los canales siguen enviándolas). Una sesión remota de un MSP se muestra siempre.
* Cada persona ve lo que su rol permite en los sitios que puede leer. Los mensajes sobre aplicación y automatización (qué se
  bloqueó, quién y por qué, en qué cortafuegos o switch, el límite por hora) son para administradores, como las páginas de
  acciones; los editores ven además las interfaces de captura y los sitios que dejaron de informar; los administradores lo ven
  todo, incluidos los avisos de conector, licencia, copia de seguridad, actualización y MSP. Un aviso pertenece al sitio del
  dispositivo, switch o conector del que trata. Cada técnico de un MSP tiene su propio estado de lectura y sus preferencias de
  campana, y marcar como leído está permitido en el nivel *Lectura* del MSP.
* El mismo texto va a los canales. Las repeticiones se pliegan en una entrada con un recuento y no se vuelven a enviar. Un
  mensaje de aplicación se envía a todos los canales de inmediato; los demás avisos respetan la puntuación mínima y el modo de
  mantenimiento de un canal, y los puramente informativos (hay una actualización disponible) solo se muestran en la campana. Un
  canal recibe como máximo 30 avisos corrientes en diez minutos, y después un mensaje de que hay más en espera; los mensajes de
  aplicación y de MSP (incluida una sesión remota de MSP) y, desde la 4.5, todo aviso `high` (una copia de seguridad fallida, un
  conector al que DENIS no puede llegar) nunca se retienen por ese límite ni cuentan para él. El límite se cuenta en memoria y
  vuelve a empezar tras un reinicio. Cuando DENIS no puede leer la lista de canales (la base de datos no responde, o no se puede
  abrir el secreto sellado de un canal, por ejemplo tras una restauración con otra clave) o las ediciones de un dispositivo, un
  aviso no se toma como «para nadie»: se queda en *Esperando a ser enviada*, el registro dice por qué y se envía cuando se puede
  leer la lista (4.6.2).
* Cada aviso dice debajo si llegó a los canales (4.5): *Esperando a ser enviada*, *Enviado a los canales*, *No entregado a
  todos los canales*, *No se pudo entregar a ningún canal* o *No enviado: el modo de mantenimiento estaba activado*. Un aviso
  que solo se muestra en la campana, o que ningún canal acepta, no dice nada.
* PagerDuty: un aviso que no trata de una acción o un dispositivo (un conector al que DENIS no puede llegar, un sitio
  desconectado) usa su propia clave, `denis-notice-<key>`, y el aviso que pone fin a la situación (el sitio ha vuelto) resuelve
  el incidente. Una recuperación tan breve que DENIS la muestra solo en la campana no lo resuelve: resuélvalo en PagerDuty. Una
  situación que termina sin un mensaje propio (un conector que vuelve a responder, una interfaz de captura desactivada, un sitio
  que se elimina) resuelve su incidente de PagerDuty con la misma clave desde la 4.5; los demás canales no reciben nada.
* Una copia de seguridad fallida es un aviso al día. De un sitio que estaba desconectado cuando DENIS se reinició se sigue
  sabiendo que lo está; un sitio que se elimina tiene su aviso cerrado. Los sitios de los datos de demostración nunca informan y
  nunca se anuncian como desconectados (4.5), y el resumen diario deja fuera los dispositivos de demostración cuando hay
  dispositivos reales (una instalación solo con la demostración los muestra), igual que los informes.
* Los avisos se conservan 90 días (uno todavía en vigor, como un sitio desconectado, hasta que termine).

### Avisos de infraestructura (4.6.0)

*Infraestructura* es una categoría del centro de notificaciones (la campana y sus filtros), usada por el
[estado de los puertos](switches.md#salud-de-puertos-tráfico-errores-y-reinicios-experimental-460) (Experimental): un enlace vigilado
caído, un switch que se reinició, un switch que no se puede leer desde este servidor y las marcas *errores* y *muy cargado* de un
puerto. Son **avisos, no alertas**: no tienen puntuación, nunca abren un incidente, nunca inician una regla de detección, una
respuesta, una sugerencia de bloqueo o una propuesta de Autopilot, y nunca cambian nada en un switch. Qué aviso llega a qué
persona y a qué canal está en la tabla de
[lo que se anuncia](switches.md#salud-de-puertos-cómo-se-lee-un-switch-y-qué-se-anuncia-460). Como cualquier categoría, se puede
ocultar de su propia campana en *Mostrar en la campana*; los canales siguen enviándolo.

### El disco con los datos de DENIS ha desaparecido (4.10.0)

Solo cuando los datos se movieron a otro disco ([Guardar los datos en otro disco](operations.md#conservar-los-datos-en-otro-disco-denis-storage-4100-experimental), Experimental):
cuando ese disco desaparece mientras DENIS está en marcha, cada canal activado recibe un mensaje (`kind` `storage_lost`, gravedad alta) y DENIS se detiene. Se envía
digan lo que digan la puntuación mínima del canal, la política y el modo de mantenimiento, una vez y sin reintento, porque la lista de mensajes pendientes de envío también está en ese disco.

## El webhook genérico

El cuerpo es JSON:

```json
{
  "version": 1, "sent_at": 1789940568, "test": false,
  "event":  { "id": 42, "type": "new_port", "severity": "high", "score": 80, "timestamp": 1789940560,
              "summary": "…", "reasons": ["+40 …"], "details": { } },
  "device": { "id": 7, "name": "Reception printer", "ip": "10.0.0.5", "mac": "00:11:22:33:44:55", "site": null },
  "advice": "What to do about this kind of alert…"
}
```

Un mensaje sobre una acción de aplicación u otro aviso (vea más abajo) lleva además `subject` (`asset_id`, `name`,
`hostname`, `ip`, `mac`, `external`, `action_id`), `title`, `lines` (`label` y `value`) y, cuando se conoce la dirección de la
consola, `link`. Los campos anteriores no cambian.

Si establece un **secreto de firma** (16 caracteres o más), cada solicitud lleva `X-Denis-Signature: sha256=<hex>`, el
HMAC-SHA256 del cuerpo exacto de la solicitud. Verifíquelo con una comparación en tiempo constante antes de fiarse del
mensaje, y use `sent_at` para rechazar repeticiones antiguas.

Un mensaje que se reintenta (el receptor estaba caído, o DENIS se reinició antes de saber que el mensaje llegó) se envía de
nuevo con la misma cabecera **`Idempotency-Key`**, y su cuerpo lleva `delivery_id` (el mismo valor) y `event_id` (el id de la
alerta o del incidente del que trata), ambos dentro del cuerpo firmado. `sent_at` cambia en cada intento, así que para ignorar
una repetición recuerde `delivery_id` durante un día y descarte un mensaje cuyo `delivery_id` ya haya tratado; no compare
cuerpos.

### Tickets y correo en un reintento

* **Jira:** cada incidencia recibe una etiqueta `denis-` más 16 caracteres de la clave del envío. Cuando se reintenta un
  mensaje, DENIS busca primero en el proyecto una incidencia con esa etiqueta y, si encuentra una, no crea otra. La búsqueda
  necesita el permiso «Browse projects»; si se rechaza o no encuentra nada, se crea la incidencia. La búsqueda de Jira puede
  tardar unos segundos en reflejar una incidencia nueva, así que un reintento muy rápido todavía puede producir una segunda.
  Experimental hasta que se pruebe contra Jira Cloud.
* **ServiceNow:** la descripción termina con una línea `DENIS delivery: <key>`. En un reintento DENIS busca primero un
  incidente con el mismo id de correlación y esa línea, y no crea nada si encuentra uno. La cuenta necesita acceso de lectura a
  `incident`; sin él el incidente se vuelve a crear. Experimental hasta que se pruebe en una instancia real.
* **Correo electrónico:** el `Message-ID` es fijo para el mensaje, así que un reintento lleva el mismo; un sistema de correo que
  descarta identificadores repetidos descarta la repetición.
* Slack, Teams, Discord, Pushover, ntfy y Telegram no tienen forma de reconocer una repetición: tras un fallo entre el envío y
  su anotación, el mismo mensaje puede aparecer dos veces.

## Seguridad

* Las URL de webhook, las claves de integración, las contraseñas SMTP y los secretos de firma son **secretos**. Se guardan en la
  base de datos sellados con la clave de la instalación (desde la 4.5 también la dirección de un canal de Slack, Teams, Discord,
  webhook genérico o ntfy, cuya ruta o tema es lo que permite a cualquiera publicar; se sella en el primer arranque de la 4.5) y
  quedan fuera de las copias de seguridad (una copia restaurada los enumera entre los secretos que hay que volver a introducir),
  **no se vuelven a mostrar nunca** (la consola solo dice «set»), no aparecen nunca en los registros ni en los mensajes de error
  y no se escriben en el registro de auditoría. Use **Editar…** de un canal para cambiar uno: dejar en blanco un campo secreto al
  guardar conserva el ya guardado.
* Las URL de Slack, Teams y Discord deben ser `https://`. Se acepta `http://` sin cifrar para un webhook genérico hacia su propio
  sistema (y para pruebas locales). Se rechaza una contraseña por SMTP sin cifrado.
* El texto procedente de la red (nombres de dispositivos, nombres de host) se escapa para cada destino, de modo que no pueda
  inyectar menciones ni formato.
* Un mensaje va a la dirección del canal y a ningún otro sitio: desde la 4.6.1 no se sigue una redirección (HTTP 3xx) con la que
  responda un receptor. El intento cuenta como rechazado (no se reintenta) y el canal muestra el estado. Apunte el canal a la
  dirección final.

### Destinos locales

**Ajustes → Notificaciones → Destinos locales → Rechazar destinos locales** (4.6.1): mientras está activado, los canales de
notificación, las integraciones (CMDB, nube, escáneres, SIEM, IA) y los conectores de aplicación no se conectan con este propio
host (bucle local, las direcciones de sus propias interfaces), con direcciones de enlace local (como el servicio de metadatos de
la nube `169.254.169.254`) ni con `0.0.0.0/8`. Las redes privadas (10/8, 172.16/12, 192.168/16, fd00::/8) siguen permitidas: sus
switches, cortafuegos y receptores viven ahí. Una prueba rechazada responde con el código `outbound_local_refused` y dice dónde
cambiarlo.

* Una **instalación nueva** de la 4.6.1 o posterior empieza con él **activado**. Una instalación **actualizada** desde una
  versión anterior sigue conectándose como antes (el interruptor está desactivado) hasta que un administrador lo active.
* Un receptor o retransmisor en el propio host de DENIS (un relé de correo local en `localhost:25`, ntfy en la misma máquina)
  necesita el interruptor desactivado.
* Un DENIS arrancado con un proxy en su entorno (`HTTPS_PROXY`) sigue usando el proxy; el proxy hace entonces la conexión, así
  que para las solicitudes web a través de él no se puede aplicar la regla (límite documentado).
* Solo los administradores de la instalación pueden cambiarlo, nunca un MSP a través del enlace de gestión, y se aplica de
  inmediato. La consola de un cliente en una instalación multiinquilino sigue en cambio las reglas del MSP
  ([multiinquilino](multi-tenancy.md)).

## También disponible

* `--webhook <url>` en la línea de órdenes: un webhook de texto sencillo compatible con Slack/Discord (antiguo; los canales de
  arriba son más capaces y se pueden editar sin reiniciar). Desde la 4.4 se guarda en la base de datos como cualquier canal: las
  alertas sobreviven a un reinicio y a una caída de hasta 24 horas, y cada solicitud lleva una `Idempotency-Key` y una cabecera
  `X-Denis-Event-Id` (el cuerpo no cambia). Como los canales, calla durante el modo de mantenimiento y para un dispositivo
  silenciado. La opción `--webhook-volatile` (la cola en memoria de la 4.3)
  no hace nada desde la 4.10.1. La 4.11.0 todavía la acepta; una versión posterior la eliminará, así que quítela de
  las opciones del servicio.
* [Exportación a SIEM (CEF/LEEF/JSON) y OpenObserve](export.md) para SIEM y plataformas de registros: tiene su propio flujo
  de **Incidentes** aparte, junto a la agrupación por canal de arriba.
* [Incidentes](incidents.md): cómo se agrupan las alertas relacionadas en primer lugar, y qué significa la prioridad de un
  mensaje agrupado.

## Qué vio una alerta de conflicto de direcciones

Una alerta `arp_conflict`, `arp_mismatch` o `ndp_mismatch` nombra su evidencia: el cuadro de diálogo de la alerta muestra una línea como «Seen as: an ARP reply on enx020000000001, VLAN 150» en «Evidencia» (antes de la 4.6.0 en «Por qué esta puntuación»; el tipo de trama que hizo la reclamación, la interfaz de captura, la VLAN cuando la trama iba etiquetada, el origen Ethernet, el agente que la notificó y la última reclamación del titular cuando el recolector la recuerda). Los mismos datos se guardan en `raw_details.evidence` de la alerta, así que llegan a un webhook y a la API. Las alertas guardadas antes de la 4.4.2 no tienen esa línea. Los tipos y la forma exacta se enumeran bajo `arp_conflict` en [detection-rules.md](detection-rules.md).

## Las conexiones detrás de una alerta

Desde la 4.10.0 DENIS guarda, con cada alerta que nombra otra parte (una dirección u otro dispositivo), un registro de las
conexiones entre el dispositivo y esa parte en torno a la hora de la alerta. Las [líneas de conexión](operations.md#líneas-de-conexión)
y los nombres consultados con los que se construye se eliminan antes: por el periodo de retención, o por el límite de espacio una
vez confirmada la alerta. El registro vive tanto como la alerta, confirmada o no, y está en las copias de seguridad.

El cuadro de diálogo de la alerta lo muestra en **Evidencia** como **Conexiones detrás de esta alerta**; los scripts lo leen con
`GET /api/events/{id}/evidence` ([API](api.md)).

* **Qué se ve:** una tabla de las conexiones (hora y cómo terminó cada una, quién la abrió, servicio y puertos, la dirección de la
  otra parte, bytes y paquetes, notas), los nombres consultados con el origen de cada uno y, en palabras, lo que no se registró o no
  se puede saber. Un campo vacío dice «no registrado». Mientras el registro no se ha escrito, el cuadro de diálogo dice cuándo
  corresponde; una alerta sin registro dice por qué. Un registro que no se puede leer se muestra como tal, con **Intentar de
  nuevo**, nunca como una lista vacía.
* **Abrir en Tráfico** abre la página [Tráfico](traffic.md) filtrada por el dispositivo de la alerta y la dirección de la otra
  parte, sobre todo lo que todavía se conserva. Tráfico puede contener menos que el registro (las líneas se eliminan antes) o más.
  Una conexión que abrió el otro dispositivo aparece allí en ese dispositivo.
* **Descargar el registro (JSON)** guarda la respuesta de la API como archivo, creado en su navegador. Contiene nombres y
  direcciones (datos personales cuando un dispositivo pertenece a una persona) y sale de DENIS con quien lo descargue; la descarga
  no se escribe en el registro de auditoría.

* **Cuándo se escribe:** dos minutos después de la hora de la alerta, una vez. No se cambia después: una conexión que entonces
  seguía abierta lo dice (`open_when_written`), y sus contadores de bytes son los del momento en que se guardó la línea abierta.
* **Qué contiene:** las líneas de conexión que tocan el periodo desde 15 minutos antes hasta 1 minuto después de la alerta, como
  máximo **20** (primero las del propio puerto de la alerta y después las más próximas en el tiempo; `total` dice cuántas había),
  cada una con inicio, fin, dirección, transporte, protocolo, ambos puertos, bytes salientes y entrantes, los paquetes que el
  dispositivo envió y recibió y, para TCP, [hasta dónde se vio la negociación](traffic.md#paquetes-en-cada-sentido-y-el-apretón-de-manos-tcp);
  y como máximo **8** nombres que el dispositivo consultó para la dirección, los más recientes primero. Un nombre es una
  inferencia: al dispositivo se le dio esta dirección para ese nombre, lo que no demuestra para qué fue la conexión. Una conexión
  que abrió el otro dispositivo se distingue del dispositivo de la alerta.
* **Varios destinos:** cuando una alerta enumera varios, el registro trata del primero, y `other_destinations` está entre lo que
  no se registró.

**Se dice lo que falta.** `connections` y `names` tienen cada uno un `status`, y `why` enumera las causas por código:

| `status` | Significado |
|---|---|
| `recorded` | hay al menos uno en el registro |
| `none_found` | DENIS registró toda la ventana y no hay ninguno |
| `cannot_tell` | no se encontró ninguno, pero puede que se haya pasado por alto: el historial empieza más tarde (`history_starts_later`), no hay ninguna conexión guardada (`no_history`), se perdieron registros (`records_lost`, con las horas y los motivos), el dispositivo tenía más de 20.000 líneas y solo se buscó en las más recientes (`search_cut`), la alerta vino de un agente, cuya configuración de captura esta consola no conoce (`agent_capture_not_known`), o la alerta tiene fecha futura (`clock_ahead`) |
| `not_recorded` | no se estaba registrando nada cuando se creó el registro: las líneas de conexión están desactivadas, sin confirmar, sin decidir o en pausa (`lines_switched_off`, `lines_not_confirmed`, `lines_not_decided`, `lines_paused`), esta consola no cuenta flujos (`flows_off`), el DNS pasivo está desactivado (`passive_dns_off`) o la alerta no tiene dirección (`no_address`) |

Si el registro estaba activado se lee cuando se crea el registro, dos minutos después de la alerta; un cambio de interruptor
entretanto no se ve. Un campo que le falta a una línea de conexión está vacío y se nombra en el `missing` de esa línea. Lo que
DENIS no registra sobre ninguna conexión se enumera en `not_recorded`: la interfaz de captura.
Un nombre consultado dice durante cuánto puede guardarse su respuesta (el tiempo de vida DNS) y qué nombres CNAME llevaron a la
dirección, o que esto no se registró; vea [DNS pasivo](passive-dns.md#tiempo-de-vida-y-cadena-cname).

**Una alerta sin registro** dice por qué (`reason`): no nombra ninguna otra parte (`no_other_side`); es una entrada del registro,
un suceso silencioso o una prueba (`not_an_alert`); se generó antes de esta versión (`before_records`); se copió desde el DENIS de
un cliente, donde se registraron sus conexiones (`copied_alert`: el registro no se envía por el enlace MSP); o la tabla estaba
llena (`records_full`). Una alerta que todavía no tiene dos minutos está `waiting`.

**El límite.** Se guardan como máximo 50.000 registros, cada uno de 24 KB como máximo (mejor estimación: de 1 a 5 KB para la
mayoría). Mientras hay tantos, los guardados se quedan y una alerta nueva no recibe ninguno; Estado lo dice y los cuenta. Vuelve a
haber sitio cuando las alertas salen por el periodo de retención. Quién puede leer un registro está en
[Seguridad](security.md#nombres-en-la-red-privacidad).

## El cuadro de diálogo de la alerta

Desde la 4.6.0 una alerta se abre con una sola disposición, en este orden (verificado en las comprobaciones propias de la consola,
`tools/ui-smoke.mjs`):

* **La cabecera:** el nombre de la regla como título, la gravedad en palabras, la puntuación, la hora y el estado (*Abierta*,
  *Confirmado* o *Mantenida en silencio*), y **×** para cerrar. Un lector de pantalla anuncia el cuadro de diálogo por ese título.
* **La frase única** de la alerta y, para un suceso silencioso, por qué se mantuvo en silencio.
* **Datos:** el **dispositivo** (su nombre lo abre, su dirección de hardware, su perfil de silencio), el **destino** u **otra parte**
  cuando la alerta tiene uno (para un escaneo: una dirección privada de su red, o que no está en ninguna de sus redes
  supervisadas), lo que se **vio** (los puertos, las direcciones; para una regla sin datos propios, sus motivos puntuados) y
  **antes**: cuántas alertas de esta regla para este dispositivo hay en la lista que ha cargado la consola (no un recuento de todos
  los tiempos). Una dirección en una línea de datos se describe con palabras que DENIS puede sostener: *una dirección privada de su
  red*, *una dirección privada en ninguna de sus redes supervisadas* (la redacción propia de una regla de escaneo), *una dirección compartida (NAT del operador o una VPN), no una pública*, *una dirección pública*. La clase la calcula la consola a partir de la propia
  dirección (verificado en `ui/alert-dialog.js`); una lista larga se detiene tras unas pocas entradas y dice «and N more».
* **Orientación**, como máximo tres líneas: **Si es real**, **Normal si** y **Siguiente paso**, una frase escrita para la regla. Las
  15 reglas que se activan con más frecuencia tienen una (una mejor estimación sobre cuáles son: no se recogen cifras de campo);
  para las demás, la tercera línea es un enlace, *Qué hacer*, al consejo completo de la regla, que se guarda en *Investigar* para
  todas las reglas y sigue yendo sin cambios al correo y a los demás canales.
* **Evidencia**, cuando la regla tiene la suya (evidencia de conexión, una conexión desde Internet, contexto de red, segmentación,
  la zona en ese momento).
* Secciones cerradas, cada una con un resumen de una línea en su cabecera: **Investigar** (las demás alertas del dispositivo
  alrededor de esta, la otra parte, quién más contactó con ella, el incidente; se abre sola cuando la alerta pertenece a un
  incidente), **Opinión de la IA** (vea más abajo), **Puntuación y detalles de la regla** (cada motivo puntuado y cómo juzgó la
  regla la alerta) y **Notificaciones** (qué fue de cada mensaje; se abre sola cuando alguno se abandonó). **Historial** enumera
  quién decidió qué, cuando alguien lo hizo.
  Cuando la [contabilidad RADIUS](radius-accounting.md) está activada (Experimental) y un inicio de sesión de red registrado del
  dispositivo cubre la hora de la alerta, *Investigar* tiene una línea, *Signed in at the time of the alert: user, how, on which
  access device and port*; si el registro puede pertenecer al dispositivo sin certeza, la línea lo dice. Abre el bloque *Inicios de
  sesión en la red* del dispositivo. Con la contabilidad desactivada, o sin inicio de sesión en ese momento, no hay línea.
* **Los botones**, que permanecen a la vista: **Confirmar** (un menú con el motivo: resuelto, esperado, falso positivo o ninguno;
  después el botón dice *Deshacer la confirmación*), **Esto es normal…**, **Responder…** solo cuando DENIS puede hacer algo con este
  dispositivo ahora (si no, *Investigar* dice por qué), **Más** (Silenciar esta regla para este dispositivo…, Abrir la regla, Abrir
  dispositivo y las acciones de un proveedor nombrado) y **Cerrar**. Un lector solo tiene Cerrar. En un teléfono el cuadro de
  diálogo llena la pantalla y Confirmar ocupa todo el ancho.

Qué se movió, y dónde están ahora los caminos antiguos:

* *No volver a alertar por esto…* es **Más → Silenciar esta regla para este dispositivo…**, para administradores. El formulario dice
  ahora la caducidad que realmente aplica (90 días preseleccionados, o 30 días, 1 año, sin caducidad); antes decía «permanente»
  mientras que la excepción de una regla corriente terminaba a los 90 días. Detalles en [Excepciones](detection-rules.md#excepciones).
* Confirmar como *Esperado* o *Falso positivo* ya no abre por sí solo el formulario de excepción (en el cuadro de diálogo ni en la
  lista); el aviso ofrece *Mantener en silencio alertas como esta…*, que abre *Esto es normal*.
* *Por qué esta puntuación* y *Por qué recibió esto* son una sola sección, *Puntuación y detalles de la regla*. La línea «This alert
  scored N» es la puntuación de la cabecera. La propia fila de la alerta ya no se repite en su propia cronología de *Investigar*.
* Las acciones de proveedor (*Permitir este proveedor para este dispositivo*, *Permitir para todos los dispositivos de este perfil*,
  *Confirmar todas las similares*) son entradas de **Más**, con su explicación como segunda línea.
* *Evaluar y explicar con IA* es **Pedir la opinión de la IA**, en el cuerpo después de *Investigar*. Su respuesta es un panel
  cerrado cuya cabecera dice el riesgo en palabras, la clasificación de la IA y el proveedor («not DENIS's own severity»). Dentro:
  su breve razonamiento, lo que sugiere comprobar y *Hacer una pregunta sobre esta alerta…* para continuar. El «Qué significa esto»
  y el «Si se ignora» propios de la IA ya no se muestran, porque la orientación de arriba dice ambas cosas con las palabras
  revisadas de DENIS; la API (`POST /api/ai/assess`) sigue devolviendo `meaning` y `consequences`. La respuesta no se guarda con la
  alerta.
* La fila de la lista de alertas conserva su botón Confirmar y el selector de motivo.

## Detalles de la consola

Explicaciones que antes aparecían en las pantallas de la consola. La consola muestra una versión breve tras el pequeño botón (i) situado después de la etiqueta que explica; «Más en la documentación» dentro de él lleva aquí.

* Activado (recomendado): lo rutinario, como una dirección nueva de un proveedor que un dispositivo ya usa, se guarda como sucesos silenciosos, se cuenta en el resumen diario y nunca se envía, en lugar de convertirse en alertas. No se elimina nada, y los sucesos de riesgo (coincidencias con la lista de amenazas, DHCP no autorizado, escaneos de puertos, escrituras industriales y similares) nunca se mantienen en silencio. Desactivado: cada suceso se genera como alerta, como antes.
* Desactivado de forma predeterminada. Cuando está activado, una alerta baja sin confirmar que no ha vuelto a ocurrir (mismo dispositivo, mismo tipo, mismo proveedor) durante el número de días elegido la confirma el sistema, queda anotada en su historial como cerrada automáticamente y se puede deshacer. Las alertas medias y altas, los tipos de riesgo y las alertas de un incidente abierto nunca se cierran así.

<!-- source-sha256: f6859243ad444a968c09384459d6ab71ac66becf8ac7772d1aaa06535f820140 -->
