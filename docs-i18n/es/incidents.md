# Incidentes

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/incidents.md).*

Una red concurrida puede generar una docena de alertas por un solo suceso real: un dispositivo comprometido podría
activar una alerta de destino nuevo, después una de puerto nuevo y después una anomalía de volumen, cada una en una fila
separada de la página Alertas si nadie las agrupa. **Incidentes** (su propia página en el menú, justo después de Alertas)
hace esa agrupación por usted: las alertas relacionadas se convierten en un solo incidente con su propia prioridad, así
que usted trabaja sobre el incidente en lugar de adivinar qué alertas van juntas. Las alertas en sí no cambian: siguen
apareciendo en la página Alertas, siguen activando las notificaciones del mismo modo y siguen contando para la puntuación
de riesgo de un dispositivo; un incidente es una segunda vista, de nivel superior, sobre los mismos datos, no un
sustituto. Una alerta que se queda sola permanece sin más en la página Alertas; vea la versión breve en el mensaje de una
página de Incidentes vacía: **Sin incidentes. DENIS agrupa las alertas relacionadas en un incidente cuando aparece un
patrón reconocido (o varias señales no relacionadas sobre el mismo dispositivo)**.

Esto funciona íntegramente con las reglas propias de DENIS: ninguna IA interviene al abrir, ampliar o priorizar un
incidente. Un proveedor de IA puede añadir opcionalmente una segunda opinión sobre uno que ya esté mirando (vea
[Evaluar las consecuencias con IA](#evaluar-las-consecuencias-con-ia) más abajo), pero el veredicto propio de DENIS es lo que
ve primero y lo que genera cualquier notificación.

## Qué abre un incidente

Tres cosas distintas pueden iniciar uno, y DENIS le dice cuál por lo que contiene el incidente:

* **Un patrón reconocido de varias fases.** Ciertas secuencias de alertas, del mismo dispositivo (o del mismo sitio, en
  problemas de toda la red) dentro de una ventana de tiempo coincidente, son lo bastante específicas para tener nombre:
  * *Alguien está intentando convertirse en la puerta de enlace o el servidor DNS de la red*: actividad de DHCP/RA no autorizada que
    escala, ahora acompañada también de dispositivos que realmente cambian a un nuevo servidor DNS
    (`dns_resolver_changed`, vea [DNS pasivo](passive-dns.md)), que es lo que convierte un anuncio no autorizado en una
    redirección real.
  * *Una estación no autorizada se comunica con un controlador industrial y luego lo modifica.*
  * *Un dispositivo está mapeando la red y propagando un puerto característico de gusano hacia afuera.*
  * *Un dispositivo escaneó la red y luego usó algo nuevo por primera vez.*
  * *Un dispositivo escaneó la red y luego cruzó a una zona que no le está permitida*
    (`lateral_movement`: un escaneo o un barrido ARP seguido de una `segmentation_violation` en el mismo dispositivo, vea
    [Zonas y políticas](segmentation.md)).
  * *Un dispositivo contactó infraestructura conocida como maliciosa y muestra otros signos de compromiso.*
  * *Un dispositivo recién conectado sondeó o suplantó la red de inmediato.*
  * *Varios dispositivos habitualmente conectados dejaron de responder al mismo tiempo.*

  Una alerta puede ser un paso de varios de ellos (un escaneo pertenece a cuatro): desde la 4.10.1 cada patrón se
  juzga por separado, con su propio límite de tiempo, y una alerta cuenta solo como un paso.

  Cada uno lleva su propia lógica de prioridad (abajo); el título en la página Incidentes es exactamente la descripción
  en lenguaje llano de arriba: no hay nada que descifrar.
* **Una sola alerta de gravedad alta**, para un tipo de alerta lo bastante grave para no necesitar nunca una segunda
  alerta que justifique su propio incidente (contacto con una dirección conocida como maliciosa, un servidor DHCP no
  autorizado, un conflicto ARP en la pasarela…). También lo hace cuando el mismo dispositivo ya tenía una señal
  anterior, sin relación, que aún esperaba una segunda (4.10.1): el incidente contiene entonces las dos.
* **Varios tipos de alerta no relacionados sobre el mismo dispositivo, muy próximos en el tiempo**: aunque ninguno de
  ellos coincida por sí solo con un patrón con nombre de los de arriba, dos o más tipos de alerta realmente distintos
  sobre un mismo dispositivo en una ventana corta ya merecen una mirada, así que DENIS abre para ellos un incidente
  simple de «alertas relacionadas».

Dos tipos de alerta nunca abren un incidente ni se unen a uno (4.11.0): las de un [objetivo
silencioso](quiet-targets.md), cuya dirección de remitente se puede falsificar, y
[`bittorrent_use`](detection-rules.md), una norma de la casa. Un objetivo silencioso tocado se muestra junto al
incidente.

Un incidente sigue absorbiendo las alertas que coinciden (y puede escalar de un patrón de menor precedencia a uno de
mayor) mientras sigan llegando; deja de crecer cuando no se ha incorporado nada nuevo desde hace un tiempo. Si una alerta
nueva se incorpora a un incidente que alguien ya había confirmado o resuelto, el incidente vuelve a **Abierto** por sí
solo y dice por qué; la alerta nueva también está abierta, y las alertas que se cerraron siguen cerradas.

## Trabajar un incidente: confirmar, resolver, reabrir

Un incidente tiene tres estados, mostrados como una barra en la parte superior de su página de detalle, con quién dio
cada paso y cuándo:

| Estado | Significado | Cómo se llega |
|---|---|---|
| **Abierto** | nadie se ha hecho cargo | DENIS lo abrió, o se le incorporó una alerta nueva, o una persona lo reabrió |
| **Confirmado** | alguien se ocupa de él | **Confirmar incidente** (no hace falta motivo) |
| **Resuelto** | se tomó una decisión | **Resolver…**: usted elige *Resuelto*, *Falso positivo* o *Comportamiento esperado* (obligatorio) y puede añadir una nota |

Los botones dicen exactamente lo que harán, porque la misma frase es la que registra el historial: *Resolver…* se abre
con «12 open alerts will be closed with this decision; 3 already closed keep theirs». Las reglas:

* **Una decisión baja a las alertas del incidente y a ningún otro sitio.** Confirmar cierra como vistas sus alertas aún
  abiertas (sin motivo); resolver les da su resolución, incluidas las que este incidente cerró cuando solo se había
  confirmado. Nunca cambia un hallazgo, un elemento de trabajo ni otro incidente.
* **No se sobrescribe la decisión anterior de una persona.** Una alerta que alguien ya cerró con su propio motivo lo
  conserva; el cuadro de diálogo las cuenta («3 already closed keep theirs»).
* **Todo queda registrado.** Cada paso es una fila en un historial de solo adición (quién, cuándo, de qué a qué, el
  motivo, su nota y, para una alerta, que se cerró *mediante el incidente n.º 12*), mostrado en **Decisiones** dentro del
  incidente y en **Historial** en cada una de sus alertas (antes de la 4.6.0 también **Decisiones** allí), guardado en el
  registro de auditoría (`incident.ack`, `incident.resolve`, `incident.reopen`) y, si activó el flujo de Incidentes, cada
  decisión sobre un incidente se envía además a su SIEM. Una nota es texto libre y se muestra siempre como texto.
* **Deshacer un error es barato.** **Reabrir** devuelve el incidente a abierto con un clic (la nota es opcional) y deja
  una fila; las alertas que había cerrado siguen cerradas, porque esa fue su decisión. Anular la confirmación de una sola
  alerta funciona igual: la decisión anterior permanece en el historial.
* **Un estado que esta versión no conoce se deja como está.** Un incidente escrito por una versión más nueva de DENIS
  (tras volver a una versión anterior, por ejemplo) con un estado distinto de los tres anteriores no admite ninguna
  acción: confirmar, resolver y reabrir responden que el estado es desconocido y que DENIS debe actualizarse a la versión
  que lo escribió, y una alerta nueva que se le incorpore no lo reabre.

La lista de incidentes filtra por *Abierto*, *Confirmado*, *Resuelto* o *Todos*; la insignia de la barra lateral cuenta
solo los incidentes abiertos en *Actuar ahora* o *Investigar hoy*. Confirmar o resolver un incidente no quita sus alertas
del historial de la página Alertas: simplemente quedan confirmadas, con el incidente indicado.

## Hallazgos relacionados

Un incidente es un caso en el que alguien trabaja; un [hallazgo](detection-rules.md#hallazgos-problemas-permanentes-con-una-solución)
es una condición persistente que sigue siendo cierta hasta que desaparece su causa. Se enlazan, nunca se fusionan:
**cerrar un incidente nunca cierra un hallazgo, y corregir un hallazgo nunca cierra un incidente.**

Los enlaces se calculan cuando usted mira, a partir de los dispositivos de los que trata el incidente (el dispositivo que
está detrás de cada alerta, no el dispositivo sobre el que se actuó):

* Los **Hallazgos relacionados** del incidente enumeran los hallazgos abiertos en esos dispositivos (con su estado de
  riesgo aceptado y su elemento de trabajo, si los hay) y los que se corrigieron desde que empezó el incidente («ya no
  presente desde el 2 oct»): una invitación a volver a mirar el incidente, nada más. Un hallazgo que solo apareció después
  de la última alerta del incidente aparece en la lista e indica que es así.
* **Seguir la corrección…** junto a un hallazgo crea un [elemento de trabajo](operations.md#seguir-una-corrección-elementos-de-trabajo)
  que recuerda que se siguió desde este incidente («Del incidente n.º 12»), que es la respuesta a «qué hizo al respecto».
* Cuando resuelve un incidente mientras algunos hallazgos relacionados siguen abiertos sin elemento de trabajo, el cuadro
  de diálogo lo dice y ofrece **Seguir la corrección…**; nunca se lo impide.
* En el otro sentido, un hallazgo en la página **Hallazgos** o en el panel de un dispositivo muestra **Visto en el
  incidente n.º 12** para cada incidente en el que apareció ese dispositivo que siga abierto o que haya estado activo en
  los últimos 30 días.

Solo ve usted enlaces entre cosas que puede leer: un incidente de un sitio que no puede leer nunca aparece junto a un
hallazgo, y un dispositivo de ese sitio nunca figura en los hallazgos de un incidente.

## Prioridad: qué hacer primero

Cada incidente recibe una de cuatro prioridades, mostrada como una etiqueta de color, a partir de dos cosas que DENIS ya
sabe sobre él: la **confianza** (lo seguro que es el ajuste al patrón: alta/media/baja) y el **impacto** (lo que está en
juego: toda la red o un proceso físico/industrial en lo más alto, y hacia abajo un dispositivo crítico, elevado, normal o
de poca importancia). La combinación se asigna así:

| | Prioridad | Significado |
|---|---|---|
| 🔴 | **Actuar ahora** | confianza alta y mucho en juego (o una de las dos llevada al extremo): mírelo antes que cualquier otra cosa |
| 🟠 | **Investigar hoy** | todavía merece atención en el día, pero no es una emergencia |
| 🟡 | **Revisar** | merece una mirada cuando llegue a él |
| ⚪ | **Puede esperar** | poca confianza y poco en juego: probablemente ruido, pero registrado por si no lo es |

Desde la 4.10.1 el impacto es el más alto entre el del dispositivo que lo hizo **y el del dispositivo al que se lo
hizo**: un portátil que escribe en un controlador del nivel Purdue 1 es *Actuar ahora*, aunque el portátil en sí
importe poco. Un incidente anterior a la 4.10.1 se vuelve a valorar cuando se le une la siguiente alerta.

La lista de incidentes se ordena primero por prioridad, así que *Actuar ahora* e *Investigar hoy* quedan siempre arriba,
lleguen cuando lleguen; la insignia de la barra lateral en **Incidentes** solo cuenta esos dos. Haga clic en un incidente
para ver el cuadro completo: una cronología de cada alerta que lo compone, en orden, qué dispositivos están implicados y
los mismos factores de puntuación, confianza e impacto expresados en una frase.

## Evaluar las consecuencias con IA

Con un proveedor de IA configurado y **Ajustes → Funciones de IA → Consecuencias del incidente** activado, la página de
detalle de un incidente obtiene un botón **Evaluar consecuencias con IA**: al pulsarlo, envía las alertas propias del
incidente (tipos, puntuaciones, motivos, antigüedad) y los dispositivos implicados (tipo, criticidad, nivel Purdue y
zona, nunca el responsable, el número de serie, las etiquetas ni ningún otro dato de inventario que usted haya escrito)
al proveedor que eligió, y muestra de vuelta qué podría ocurrir de forma realista si se ignora, explicaciones inocentes
que harían que no fuera motivo de preocupación y el único dato que lo aclararía en un sentido u otro. Es una segunda
opinión, claramente etiquetada, junto a la prioridad propia de DENIS basada en reglas: nunca la sustituye y nunca es lo
que genera una notificación. Si la lectura de la IA y la prioridad de DENIS apuntan en sentidos distintos, la respuesta
lo dice de forma explícita en lugar de dejar ambas una al lado de la otra. Una alerta más reciente que se incorpore al
incidente después de escrita una evaluación la marca como desactualizada, con la posibilidad de volver a preguntar. Que
una persona confirme, resuelva o reabra no lo hace (desde la 4.5.0: antes, cualquiera de esos pasos mostraba la
evaluación como desactualizada).

**Ajustes → Funciones de IA → Consecuencias del incidente, automáticamente** (sin sentido si el botón anterior no está
también activado) escribe esa misma evaluación en segundo plano para los incidentes abiertos que ya estén en *Actuar
ahora* o *Investigar hoy*: una vez que un incidente lleva cinco minutos sin absorber alertas nuevas, como máximo una vez
por incidente y por cambio, con un tope de 50 llamadas al día entre todos los incidentes, de modo que ve la lectura de la
IA en el momento de abrir un incidente grave en lugar de esperar tras un clic.

## Desactivarlo y enviar incidentes fuera

**Ajustes → Notificaciones → Agrupar alertas relacionadas en incidentes** (activado de forma predeterminada) es el único
interruptor para todo lo anterior: desactivarlo detiene de inmediato la correlación nueva; las alertas en sí, y su propia
entrega a sus canales de notificación, no se ven afectadas en ningún caso; los incidentes existentes se quedan como
están.

Cada canal de notificación (Slack, Teams, correo electrónico, PagerDuty, …) elige, en su propio ajuste **Entrega**, entre
*Cada alerta, individualmente* (predeterminado) y *Agrupar alertas relacionadas en incidentes*: este último envía un
mensaje en el momento en que se abre o escala un incidente, más cualquier alerta que nunca se incorporó a ninguno, nunca
una repetición por cada alerta ya absorbida en un incidente ya notificado. Desde la 4.5.0 envía además un mensaje cuando
una alerta nueva reabre un incidente que una persona había resuelto (por debajo de la puntuación mínima propia del canal),
para que esa alerta no quede en silencio. Un incidente cuya alerta más reciente tiene más de un día cuando DENIS lo
correlaciona (la correlación vuelta a activar tras un tiempo, o una parada larga) se guarda pero no se envía, igual que
el límite propio del flujo por alerta. PagerDuty y ServiceNow actualizan el mismo incidente/ticket al escalar en lugar de
abrir uno nuevo. Consulte [Alertas externas](alerting.md) para los canales en sí.

La exportación a SIEM/registros tiene la misma idea: active el flujo **Incidentes** (Ajustes → Integraciones) para enviar
un registro por cada incidente abierto, escalado, confirmado, resuelto o reabierto (con su estado y, para uno resuelto,
cómo terminó), junto con el flujo de alertas individuales o en su lugar; consulte [Exportar](export.md).

## API

`GET /api/incidents` los enumera (filtrados por sitio como todo lo demás; por páginas con `?limit=`); `GET
/api/incidents/{id}` devuelve uno con su cronología completa y sus hallazgos relacionados; `POST
/api/incidents/{id}/ack`, `/resolve` (con un `reason` obligatorio) y `/reopen` toman las decisiones anteriores; `GET
/api/incidents/{id}/log` y `GET /api/events/{id}/log` leen el historial. El historial tiene su propia retención
(predeterminada de 3 años; los administradores pueden cambiarla o conservarlo para siempre en *Ajustes → Datos →
Retención de datos*) y sobrevive a las alertas e incidentes: cada fila de alerta registra el tipo, la gravedad, la
puntuación, el dispositivo y el sitio de la alerta, de modo que «quién cerró la alerta 123, cuándo y por qué» se puede
seguir respondiendo después de que haya caducado. `PUT /api/incidents/settings` cambia el interruptor de agrupación
anterior. Consulte la [referencia de la API](api.md).

## Detalles de la consola

Explicaciones que antes aparecían en las pantallas de la consola. La consola muestra una versión breve tras el pequeño botón (i) situado después de la etiqueta que explica; «Más en la documentación» dentro de él lleva aquí.

* DENIS correlaciona en segundo plano las alertas relacionadas en incidentes de patrones con nombre (la página Incidentes). Desactivarlo detiene la correlación de inmediato; las alertas y su propia entrega no se ven afectadas en ningún caso.

<!-- source-sha256: e497632b508c65a80282db3a404fd34bcd0a0408807d8e9c6ee03da769435532 -->
