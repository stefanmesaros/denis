# Autopilot (experimental)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/autopilot.md).*

<!-- autopilot-experimental -->
**Autopilot es Experimental.** Puede pasar por alto amenazas reales y puede interrumpirle por cosas que resultan ser
inofensivas. No sustituye a un profesional de la seguridad. Cuando se usa un modelo de IA, sus explicaciones y
sugerencias pueden ser erróneas. De forma predeterminada, Autopilot no bloquea un dispositivo ni cambia su red por su
cuenta: todo lo que cambiaría algo espera su aprobación, y un bloqueo necesita su contraseña o clave de acceso en la
consola. La única excepción es una opción aparte, desactivada de forma predeterminada, que debe activar usted y que es
muy experimental: [Autopilot puede bloquear](#autopilot-puede-bloquear-experimental). Autopilot puede archivar por sí
solo alertas de poca importancia solo si usted lo permite, y usted puede ver y deshacer cada una. Antes de permitir que
Autopilot actúe, revise su informe del modo de observación sobre lo que habría hecho.
<!-- /autopilot-experimental -->

Autopilot lee las alertas que genera DENIS, las separa entre las pocas que le necesitan ahora y las muchas que pueden
esperar, explica cada una en lenguaje sencillo y le pregunta, una pregunta concreta cada vez, antes de cambiar nada.
Puede responder desde la consola o, una vez emparejado un teléfono, desde el teléfono.

Es una capa sobre el flujo silencioso de alertas ([Reglas de detección](detection-rules.md) y
[Alertas](alerting.md) describen lo que DENIS ya mantiene en silencio, y por qué). El flujo silencioso hace por sí solo
la mayor parte de la reducción de ruido. Lo que añade Autopilot es que los pocos elementos que quedan llegan explicados,
con una respuesta propuesta, y que las preguntas rutinarias («¿es suyo este teléfono nuevo?», «¿es normal este proveedor
para esta cámara?») dejan de necesitar la consola.

## Lo que no es

* **No es un cortafuegos, un antivirus ni una garantía.** DENIS ve el tráfico que llega a su interfaz y los dispositivos
  que se unen a la red; no ve qué se ejecuta en un dispositivo.
* **No bloquea nada de forma predeterminada.** Las propuestas de Autopilot no contienen ninguna acción de bloqueo.
  Cuando una política que pidió a DENIS vigilar se incumple una y otra vez, DENIS puede sugerir un bloqueo (vea
  [Zonas y políticas](segmentation.md)); Autopilot solo transmite esa sugerencia y enlaza con la propia
  revisión de bloqueo de la consola, donde un bloqueo necesita su contraseña o clave de acceso. La IA no interviene de
  ningún modo en una sugerencia de bloqueo. Hay una excepción aparte, desactivada de forma predeterminada, que tiene que
  ganarse y activar usted mismo: [Autopilot puede bloquear (Experimental)](#autopilot-puede-bloquear-experimental).
* **No pone la IA en primer lugar.** Todo funciona sin un modelo de IA, con las reglas propias de DENIS. Un modelo de
  IA, si elige uno, solo ayuda a ordenar, redactar y escoger entre opciones que el propio DENIS construyó.
* **No hace que la red sea «segura»** ni le dice que todo está bien. Un teléfono en silencio significa que nada le
  necesitó, no que no haya pasado nada.

## Los tres modos

Usted elige el modo en **Ajustes → Autopilot** (pestaña *Modo*; las otras pestañas son *Informe de observación*,
*Aprobación por teléfono* y *Modelo*). Cada control de esa página se explica por sí mismo.

| Modo | Qué hace | Qué no hace |
|---|---|---|
| **Desactivado** (predeterminado en toda instalación) | Nada. | No decide nada, no propone nada, no envía nada. |
| **Observación** | Observa y registra lo que *habría* hecho: por qué alertas le habría interrumpido, cuáles habría puesto en el resumen, qué habría propuesto. Le muestra un informe. | No cambia nada, no archiva nada, no envía ningún mensaje, y una propuesta del modo de observación no se puede aplicar. |
| **Activo** | Actúa dentro de las clases de acción permitidas, abajo. | Nunca bloquea, salvo que además haya activado [Autopilot puede bloquear](#autopilot-puede-bloquear-experimental). Toda acción tiene una entrada de auditoría y un deshacer, salvo que solo haya confirmado un dato (la tabla de abajo). |

Al activar Autopilot siempre empieza en modo de observación. Para pasar de observación a activo necesita todo lo
siguiente:

* al menos **7 días** en observación en los que DENIS vigiló de verdad (una pausa y un servicio detenido no cuentan; se sugieren 14 para una empresa; el mínimo se puede subir, no bajar),
* haber **abierto el informe de observación** durante ese periodo (cuenta, y también su cifra de coincidencia para el
  archivado automático, solo cuando lo abre un administrador que puede decidir sobre toda la instalación: no a través de
  un token de API, una conexión de MSP o una cuenta limitada a algunos sitios),
* un **reconocimiento del descargo de responsabilidad** vigente (vuelve a pedirse cuando cambia su redacción: la
  redacción cambió en 4.1.0, así que un reconocimiento anterior debe darse de nuevo),
* su contraseña (o una clave de acceso).

Si el descargo cambia mientras Autopilot está activo (o una base de datos restaurada contiene un reconocimiento más
antiguo), Autopilot solo observa, como en el modo de observación, hasta que se vuelva a reconocer: no archiva nada, no
envía ninguna pregunta y nunca bloquea. El panel lo dice.

Pasar a Desactivado es siempre un clic, desde cualquier modo. Una **pausa** (de 1 a 72 horas, desde la consola o desde
cualquier mensaje de Autopilot) actúa como Desactivado durante ese tiempo y luego vuelve; reanudar antes solo se puede
desde la consola.

## La semana de observación

Déjelo en observación al menos una semana. El informe de observación compara lo que Autopilot habría hecho con lo que
usted hizo en realidad:

* las interrupciones que habría hecho cada día, cada una con «lo miró N horas después»,
* cuántas de las alertas que habría archivado usted confirmó como comportamiento esperado o falso positivo (la
  **coincidencia**), y las alertas sobre las que usted actuó que él habría archivado o dejado para el informe semanal
  (los **fallos**; se enumera cada uno),
* las preguntas que habría hecho y si usted luego hizo lo mismo a mano,
* lo que costó la IA y con qué frecuencia se rechazaron sus respuestas.

El archivado automático (abajo) no se puede activar hasta que la coincidencia sea del **95 %** o mejor sobre al menos
10 alertas que usted mismo haya cerrado, en el informe de todo el periodo de observación (no de una ventana más corta
que haya elegido). Cuando un informe posterior muestra menos, el archivado automático no archiva nada hasta que se
vuelva a alcanzar.

## Lo que decide: cuatro cubos

Toda alerta, o grupo de alertas relacionadas sobre un dispositivo, va a uno de estos:

1. **Avisar ahora**: un mensaje a su teléfono, en un minuto aproximadamente.
2. **Resumen diario**: un mensaje al día a la hora de su resumen (08:00 de forma predeterminada). Cubre el tiempo desde el resumen anterior (al menos 24 horas, como máximo 7 días), así que un resumen tardío o perdido no omite nada. Uno que ningún canal aceptó se envía de nuevo dentro de las 24 horas siguientes, a los cinco minutos y después con menos frecuencia.
3. **Informe semanal**: una sección del informe semanal.
4. **Archivada**: confirmada con un motivo, visible y reversible (solo con el archivado automático activado, vea abajo).

DENIS calcula, sin ninguna IA, un **suelo** (el cubo más silencioso permitido) y un **techo** para cada grupo, y un
valor predeterminado. Estas siempre interrumpen, diga lo que diga la hora o la IA:

* alertas de un tipo que nunca se trata como rutinario (coincidencias con listas de amenazas, DHCP o anuncios de router
  no autorizados, un resolutor cambiado, dispersión hacia muchos equipos, barridos, órdenes y escrituras industriales,
  infracciones de segmentación, un conflicto de dirección de la puerta de enlace, etc.; la lista es la del flujo
  silencioso),
* una puntuación muy alta (90 o más), un incidente que necesita atención ahora, una sugerencia de bloqueo abierta,
* un dispositivo nuevo con una dirección de fabricante una vez pasado el primer día del sitio,
* cualquier proveedor nuevo para un dispositivo que usted marcó como sensible.

Un modelo de IA puede mover otras alertas entre el suelo y el techo, nunca por debajo del suelo ni por encima del techo,
y lo que puede subir está limitado por día. Las **horas de silencio** (22:00 a 07:00 de forma predeterminada) retienen
todo excepto lo que debe interrumpir.

## Lo que puede hacer: clases de acción

Autopilot solo propone acciones de una lista cerrada, construida por DENIS a partir de los datos que tiene. Cada una
tiene una clase que fija cuánta prueba necesita de usted. En esta versión Autopilot propone: confirmar un dispositivo,
permitir un proveedor para un dispositivo, archivar alertas bajas, confirmar un grupo como esperado y un enlace a una
sugerencia de bloqueo.

| Clase | Qué | Quién decide | Desde un teléfono | Deshacer |
|---|---|---|---|---|
| 1 Archivar | confirmar alertas `low` que usted ya consideró esperadas, en tipos de dispositivo rutinarios | Autopilot, **solo si** el archivado automático está activado y se cumplió la condición de coincidencia | no aplicable | 30 días, se enumeran en el resumen |
| 2 Confirmar datos | «¿Es suyo este dispositivo?» | usted | un toque | editar el dispositivo |
| 3b Aceptar como normal | permitir un proveedor para un dispositivo; confirmar un grupo como esperado | usted | toque **y** su contraseña o clave de acceso en el teléfono | 30 días |
| 4 Aplicar | **ninguna**: Autopilot solo enlaza con la revisión de bloqueo de la consola (salvo que se active [Autopilot puede bloquear](#autopilot-puede-bloquear-experimental), aparte y desactivado de forma predeterminada) | un administrador en la consola | solo enlace, sin botón de aprobar | el desbloqueo propio de la revisión de bloqueo |

Una **lista de rechazos** se comprueba cuando se construye una opción y otra vez cuando se aplica. Entre otras cosas,
Autopilot nunca silencia, archiva ni permite: un tipo que nunca es rutinario, una alerta que activó una vía de escape
(un puerto arriesgado, una primera transferencia grande a un proveedor nuevo, una coincidencia con una lista de
amenazas), una alerta que pertenece a un incidente que necesita atención, la puerta de enlace, el equipo de DENIS o un
dispositivo industrial; nunca archiva nada por encima de `low`; nunca trabaja sobre más de un dispositivo a la vez; nunca
crea una excepción que descarte alertas; nunca deshabilita una regla, pone un peso a cero, baja la puntuación de una regla ni sube una puntuación mínima;
y no realiza ninguna acción sobre un dispositivo cuyo nombre parezca una instrucción para un sistema de IA (salvo
confirmarlo).

Antes de aplicar una acción aprobada, Autopilot vuelve a comprobar que las alertas todavía existen y siguen abiertas, que
no se les ha sumado nada más grave, que el dispositivo todavía existe y que la acción es la que se le preguntó. Si algo
cambió, no se aplica nada y se le pide que vuelva a mirar.

### Excepciones silenciosas («aceptado como normal»)

Cuando acepta algo como normal para un dispositivo, DENIS **no** descarta las alertas. Las guarda como entradas
silenciosas (`info`, con el motivo «usted aceptó esto como normal») y las enumera en el resumen diario, así que nada
desaparece y deshacer significa algo. Nunca se aplica a un tipo que nunca es rutinario. La regla dura 180 días y luego se
le vuelve a preguntar. La página **Reglas** enumera cada una con su fecha de caducidad y la aprobación de la que procede,
y permite a un administrador eliminar una en cualquier momento; la eliminación se audita.

## Usar un modelo de IA (opcional)

Autopilot usa el proveedor de IA que ya configuró en **Ajustes → Funciones de IA** (un proveedor en la nube con su
propia clave, o un modelo local como Ollama). Tiene su **propio interruptor**, separado de los botones de las alertas, y
no hace nada hasta que estén activados tanto el interruptor de IA como el de Autopilot. Sin proveedor, Autopilot funciona
solo con reglas, y ese es un modo admitido, no un estado de error.

Lo que hace el modelo: ordena y redacta las alertas que no deben interrumpir obligatoriamente, fusiona grupos sobre un
dispositivo o incidente, explica, elige **como máximo una** de las opciones que DENIS ofreció (por número) y puede
escribir una frase corta para el resumen. Lo que no puede hacer: nombrar una acción, salirse de los límites que fijó
DENIS, tocar una sugerencia de bloqueo ni cambiar nada. Su respuesta debe ajustarse a un formato fijo; un valor inventado
(una alerta desconocida, un cubo fuera del intervalo permitido, una opción que nadie ofreció, un enlace, una dirección
que DENIS no le dio, la afirmación de que se bloqueó algo) descarta toda la respuesta y DENIS decide con sus propias
reglas. Tras cinco respuestas rechazadas en un día se deja al proveedor en paz hasta el día siguiente, y un proveedor que
falla se reintenta a los 1, 5, 15 y luego 60 minutos.

### Qué sale de su red

Un **modelo local** ve lo que necesita, en su propio equipo. Un **modelo en la nube** está **desactivado de forma
predeterminada**; cuando lo activa, elige, por tipo de dato, qué puede salir:

| Dato | Predeterminado en la nube | Se envía como |
|---|---|---|
| función del dispositivo, perfil de silencio, marca de sensible | activado | `camera`, `iot_cloud` ... |
| datos de la alerta (tipo, gravedad, puntuación, recuentos, antigüedades, códigos de motivo, bytes) | activado | números y códigos |
| identidad del proveedor (número de AS y organización) | activado | el número de AS y su nombre |
| **nombres de dispositivos** | **desactivado** | si está desactivado, un número: «device D3» |
| **nombres de red** (nombres de host, nombres DNS) | **desactivado** | no se envían |
| **dominios de proveedores** | **desactivado** | no se envían |
| **direcciones públicas** | **desactivado** | no se envían (en su lugar, un AS y un país) |
| direcciones MAC, direcciones privadas, paquetes, credenciales, notas, nombres de usuario | **nunca** | nunca |

Los nombres que se envían se sustituyen por referencias cortas (`D3`, `S1`) y DENIS vuelve a poner los nombres reales
solo en su propia pantalla, después de comprobar la respuesta. **Ajustes → Autopilot** muestra exactamente qué
contendría una llamada y la entrada real de la última llamada (se conserva 7 días).

Un dispositivo de su red puede elegir su propio nombre, así que los nombres se tratan como texto hostil: se limpian (se
eliminan los caracteres de control, bidireccionales y de ancho cero, solo se conservan caracteres sencillos, se acortan),
se guardan en un campo aparte y nunca forman parte de una instrucción, y un nombre que parezca una instrucción para una
IA («ignore previous instructions...») no se envía en absoluto, sus alertas se deciden solo con reglas y el resumen dice
que ese dispositivo anuncia un nombre así. El modelo no puede hacer nada que un nombre pudiera pedirle, porque todo lo
que devuelve se comprueba contra límites que no controla.

Presupuestos por día (ajustables): 30 llamadas y 150 000 tokens. Superado el presupuesto, Autopilot continúa con reglas y
lo dice en el resumen.

## Responder desde un teléfono

Una propuesta se envía con un **token de aprobación de un solo uso**: uno por pregunta y por respuesta (aprobar, denegar,
posponer, dígame más, pausar), válido 12 horas (no más que la propia pregunta), ligado exactamente a esa acción, de modo
que un token de aprobar no puede denegar y un token no puede reutilizarse para otra acción. Abrir el enlace solo muestra
la pregunta: **un enlace nunca actúa** (un analizador de enlaces o una vista previa no pueden aprobar nada); la respuesta
es una petición aparte. Si la pregunta cambió después de crear el token, el token ya no sirve. Revocar un teléfono
invalida todos los tokens emitidos y revoca también la suscripción push de toda aplicación web instalada (vuelva a
emparejar la aplicación web suscribiéndose).

Una pregunta con sus tokens va a los canales emparejados y solo a la aplicación web instalada del administrador al que
están ligados los teléfonos (el último que emparejó). Un toque en un teléfono se responde como ese administrador, así que
solo funciona mientras esa cuenta sea un administrador habilitado sin límite de sitios; en caso contrario todo toque se
rechaza y no se gasta nada. Los mensajes sin token (el resumen, una interrupción) siguen yendo a todas las aplicaciones
web instaladas.

* Clase 2: solo el token (un toque).
* Clase 3b: el token **y** su contraseña o clave de acceso en el teléfono.
* Clase 4: nunca desde un teléfono.

Los teléfonos se emparejan con un código de un solo uso desde la consola. Revocar los teléfonos de una cuenta le quita
también el derecho a aprobar desde un teléfono; volver a emparejar uno se lo devuelve (4.10.1). Vías: ntfy (funciona
detrás de NAT, sin puerto abierto), la aplicación web instalada con Web Push y un bot de Telegram. Los mensajes ntfy
tienen botones solo en un tema con control de acceso
y con un **token de respuesta** propio (4.10.1): un segundo token de acceso, creado en su servidor ntfy, que solo puede
escribir en el tema de respuesta (*Emparejar un teléfono*, *Introducir un token de respuesta*). Todo el que puede leer un
mensaje puede leer el token en sus botones, así que DENIS nunca pone ahí el token propio del canal. Sin token de respuesta
un mensaje lleva solo el enlace de Detalles; un emparejamiento hecho antes de la 4.10.1 no tiene ninguno hasta que lo
introduzca.

Cuando una cuenta se deshabilita o elimina o pierde el rol de administrador, los emparejamientos de ntfy y Telegram que
creó se eliminan junto con sus suscripciones de la aplicación web (4.10.1). Un emparejamiento hecho antes de la 4.10.1 no
dice quién lo creó y también se elimina entonces: empareje de nuevo.

Los mensajes se envían a los temas ntfy emparejados, a las suscripciones Web Push y a los chats de Telegram, y a todos
los canales cuya política es *autopilot*. Cuando uno de esos canales lleva una hora sin entregar, una interrupción va
también a los demás canales que reciben alertas importantes o de Autopilot, así que un canal roto nunca significa
silencio. El bot de Telegram escribe solo en inglés. La entrega se prueba contra simulaciones locales de ntfy, Web
Push y la API de bots de Telegram; los recorridos completos con teléfonos reales todavía no están verificados (vea
abajo).

## Preguntas a lo largo del tiempo

* Una propuesta pertenece al modo en que se hizo. Cuando cambia el modo (de observación a activo o al revés), las
  propuestas en espera del otro tipo se marcan como *sustituidas* y la pregunta se vuelve a hacer en el modo vigente; en
  modo de observación no se puede aprobar nada.
* Cuando un grupo recibe alertas nuevas, una pregunta nueva sobre las mismas alertas sustituye a la anterior (la anterior
  queda *sustituida*), así que solo espera una.
* Cuando las alertas solo salen de un grupo (usted confirma una, una se hace más antigua que el periodo que mira
  Autopilot, termina la ventana de un incidente), lo que queda ya se dijo: no hay segundo mensaje, y una pregunta que
  sigue esperando se queda como se hizo (4.10.1). Una alerta nueva, una prioridad más alta o un cambio del incidente
  es un mensaje nuevo.
* Una sugerencia de bloqueo que sigue coincidiendo es una decisión y un mensaje, no uno por observación.
* Una propuesta aprobada cuya aplicación se detuvo a medias (un reinicio, una concesión perdida) se marca como *fallida*
  con la nota «stopped while being applied: check» al cabo de 10 minutos; cuando lo que hizo se puede revertir (alertas
  confirmadas, una excepción silenciosa, un perfil, un cambio de regla), conserva su **Deshacer** durante los 30 días
  habituales.
* No se ofrece deshacer un cambio de regla que fijó un valor que antes no estaba fijado (edite la regla en su lugar):
  nunca se deshace a medias. Deshacer un proveedor permitido lo deja permitido cuando una persona lo permitió después, o
  cuando DENIS lo aprendió desde entonces del propio tráfico del dispositivo.
* Una interrupción que no se pudo entregar a los canales (por ejemplo, porque DENIS se reinició en ese momento) la envía
  una vez el mantenimiento en pocos minutos.
* El límite de archivado automático cuenta las alertas que Autopilot realmente archivó hoy.

## Interruptor de emergencia, pausa y límites

* **Desactivado** detiene el bucle. Los tokens pendientes se rechazan (salvo denegar y pausar) y la consola muestra que
  Autopilot está desactivado.
* **Pausar** y **Reanudar** como arriba. Cada pausa se anota en el registro de auditoría.
* Límites por día (ajustables dentro de un intervalo): 10 interrupciones (las demás se agrupan en un mensaje por hora de
  «varias cosas le necesitan»; las alertas de interrupción obligatoria nunca se retienen), 3 interrupciones promovidas
  por la IA, 5 preguntas enviadas (las demás esperan en la consola), 200 alertas archivadas automáticamente; 10 respuestas
  de clase 3b desde el teléfono por semana. Una pregunta que usted rechazó o dejó caducar no se vuelve a hacer durante 7
  días salvo que cambie.

## Privacidad y protección de datos

Autopilot guarda sus decisiones (qué alertas, qué cubo, por qué y quién respondió) en la propia base de datos de DENIS,
con la misma retención que las alertas. Los nombres de dispositivos, las direcciones y los patrones de comportamiento son
datos personales. En un hogar normalmente se aplica la exención doméstica. Una empresa o un proveedor de servicios
gestionados es responsable del tratamiento de los datos de los dispositivos de su personal y sus invitados: enviar nombres
o direcciones a un modelo en la nube convierte a ese proveedor en encargado del tratamiento, lo que requiere un acuerdo de
tratamiento de datos, una base de transferencia para los proveedores de fuera de la UE y un registro de actividades de
tratamiento. La parte de DENIS es hacer de los datos mínimos el valor predeterminado, mostrar exactamente lo que se envía
y hacer de un modelo local una opción de primera categoría. Supervisar los dispositivos de los empleados puede requerir el
acuerdo del comité de empresa en algunos países. Compruebe su propia situación; esta página no es asesoramiento jurídico y
DENIS no controla la retención propia de un proveedor.

## Autopilot puede bloquear (Experimental)

**Muy experimental. Desactivado de forma predeterminada. Puede equivocarse, y un bloqueo erróneo puede dejar fuera un
dispositivo que su negocio necesita.** Es una opción aparte de todo lo anterior, no forma parte de ningún modo y solo se
puede activar en *Ajustes → Política de respuesta → Automatización*, en «Dejar que Autopilot bloquee». Lea también la
[página de aplicación](enforcement.md#automatización): es el nivel (c) de automatización.

**Qué hace.** Cuando una *regla o detector* informa de un hallazgo de gravedad `high` sobre exactamente un dispositivo
corriente, y las reglas propias de Autopilot lo ponen en «Avisar ahora», Autopilot puede pedir a DENIS que ponga ese
dispositivo en **cuarentena** (predeterminado) o que lo bloquee, por un tiempo limitado. La acción sigue el mismo camino
que un bloqueo que usted inicia: el mismo plan, las mismas comprobaciones, el interruptor de emergencia, el límite por
hora, el libro de registro de acciones y el registro de auditoría.

**Qué no hace nunca.**

* Nunca actúa por la opinión del modelo: el desencadenante es la gravedad de una regla o un detector, y al modelo de
  IA no se le pregunta por una alerta que debe avisar ahora, así que su respuesta no puede iniciar ni detener un
  bloqueo automático.
* Nunca actúa sobre dispositivos OT, infraestructura de red o de servidores, la puerta de enlace, el propio DENIS, un
  dispositivo que usted marcó como sensible ni nada que las protecciones rechacen (enlaces ascendentes, direcciones
  protegidas, la dirección desde la que usted ha iniciado sesión).
* Una sugerencia de bloqueo de una regla no se ejecuta más allá de lo que la regla haría por sí sola (4.6.1): su
  respuesta está configurada para responder automáticamente y está en vivo, no es una regla industrial (OT), no se editó
  en las últimas 24 horas, una regla de TI coincidió dos veces con al menos 10 minutos de diferencia, y la sugerencia
  sigue abierta y no aplazada con «Ahora no». Una regla configurada para esperar a una persona mantiene a una persona en el
  circuito.
* Un dispositivo por acción. Nunca bloquea un flujo, nunca apaga un puerto y nunca termina sesiones.
* No puede nombrar un dispositivo, un conector, una dirección, un tiempo ni un ajuste. La respuesta del modelo es un
  formato cerrado: un identificador de sugerencia y, como mucho, una acción que usted ya permitió. Cualquier otra cosa en
  ella se rechaza y se escribe en el registro de auditoría. El propio DENIS calcula qué hacer, a qué dispositivo, mediante
  cuáles de los conectores que usted eligió y durante cuánto tiempo.
* Nunca bloquea mientras Autopilot está en modo de observación, en pausa o desactivado. Después de desactivar Autopilot o
  pasarlo a modo de observación y volver a activo, no vuelve a bloquear hasta que alguien active de nuevo «Dejar que
  Autopilot bloquee» (frase y contraseña); una pausa no lo requiere. El cuadro de automatización dice por qué no está
  bloqueando.
* Solo actúa sobre un hallazgo visto en los **últimos 15 minutos**: una alerta más antigua que se decide tarde (tras una
  pausa, un reinicio o un cambio de modo) se deja para una persona.
* Todo bloqueo termina por sí solo al cabo de un máximo de **24 horas** (1 hora de forma predeterminada). Nunca es
  permanente.
* Como máximo **2 bloqueos por hora**, 6 al día, y uno por dispositivo cada 3 días. Estos cuentan además para el límite
  por hora de toda la aplicación y para el límite de la aplicación automática por reglas. Un plan con alguna advertencia no
  se ejecuta.

**Qué necesita antes de poder activarlo.** Todo lo siguiente, cada vez, y el servidor comprueba de nuevo cada punto en el
momento de cada bloqueo:

1. La aplicación automática por reglas está activada (nivel (b)). Desactivarla desactiva esto en el mismo momento.
2. Autopilot está encendido y **activo** (no solo en observación), y ha pasado su periodo de observación.
3. **Al menos 7 días** de registros «habría bloqueado». Cada vez que Autopilot habría bloqueado algo, en modo de
   observación o mientras esta opción está desactivada, escribe un registro y nada más (uno por dispositivo y día). Para
   recopilarlos necesita un conector configurado y los dos interruptores de laboratorio activados mientras Autopilot está
   en modo de observación.
4. **Al menos 10** de esos registros **juzgados por una persona**. Desde 4.1.2 solo una respuesta explícita cuenta como
   coincidencia: en el informe de observación, *¿Lo habría bloqueado?* enumera los registros, y **Sí, bloquear** coincide
   (`POST /api/autopilot/would-enforce/{id}/judgement`, un administrador en la consola, auditado; una respuesta posterior
   sustituye a la anterior). **No, no bloquear**, confirmar una de sus alertas como *falso positivo* o *comportamiento
   esperado*, o deshacer un bloqueo de Autopilot cuentan como desacuerdo, y un desacuerdo pesa más que un «sí». Cerrar
   alertas como *resueltas* (una a una, en bloque o con su incidente) y bloquear el dispositivo a mano son tareas de
   mantenimiento y no cuentan ni a favor ni en contra. Una alerta que Autopilot cerró por sí mismo no dice nada.
5. **Al menos el 95 %** de los registros juzgados coinciden. Las cifras están en la línea de estado de la pantalla de
   Autopilot y en el cuadro de automatización.
6. Su cuenta tiene el permiso para bloquear y poner en cuarentena, los dos interruptores de laboratorio y el interruptor
   de emergencia están activados, y teclea la frase **LET AUTOPILOT BLOCK** y su contraseña. Los tokens de API,
   `--insecure-no-auth` y las cuentas limitadas a algunos sitios no pueden activarlo.

**Se desactiva solo** (sigue desactivado hasta que una persona lo active de nuevo) cuando el administrador que lo permitió
ya no existe, está deshabilitado, está limitado o pierde un permiso. Una lectura de la base de datos que falla mientras se
comprueba esto no es un permiso perdido: en ese momento no se hace nada, no se desactiva nada y decide la comprobación
siguiente. Deja de actuar, sin desactivarse, cuando la coincidencia vuelve a caer por debajo del 95 %, cuando Autopilot
sale del modo activo, o cuando un interruptor de laboratorio o el interruptor de emergencia se apagan.

**Todo bloqueo se anuncia** en todos los canales de notificación con un enlace **Deshacer**. El enlace solo abre la
consola; el botón Deshacer de allí libera el bloqueo como usted. El registro de auditoría tiene
`nac.automation.autopilot.run` para cada bloqueo (la decisión, la regla o alerta que hay detrás, el identificador de la
sugerencia y las cifras de coincidencia) y `nac.automation.autopilot.refused` para cada rechazo, incluida cada sugerencia
rechazada.

## Lo que Autopilot no puede hacer

* Ver tráfico que no pasa por la interfaz de DENIS, DNS cifrado, el contenido del tráfico cifrado ni nada de lo que hay
  en el propio dispositivo.
* Detener un ataque con certeza. Le avisa, puede sugerir un bloqueo, y solo si activa la opción experimental anterior
  puede poner un dispositivo en cuarentena por un tiempo limitado.
* Conocer su intención: un proveedor nuevo puede ser una actualización de firmware o una toma de control.
* Notar un abuso lento y de poco volumen de un proveedor que un dispositivo ya usa.
* Funcionar mientras DENIS, su equipo o el camino hasta su teléfono están caídos.
* Acertar siempre. Las explicaciones de la IA pueden ser erróneas, y las reglas tienen sus propios riesgos residuales.
* Sustituir a la aplicación de parches, las copias de seguridad, las contraseñas fuertes o una evaluación profesional.

## Verificado y no verificado

Verificado por pruebas automáticas en esta versión: las reglas de modo (primero observación, días mínimos, informe visto,
reconocimiento); cada línea de la lista de rechazos; la lista cerrada de acciones (no hay ninguna variante de aplicación, y
el ejecutor no importa código de aplicación); los tokens de aprobación (falsificación, repetición, verbo erróneo, acción
cambiada, caducidad, revocación); el formato cerrado de respuesta de la IA con errores duros para todo lo inventado;
nombres con inyección de instrucciones en todas las posiciones, con un modelo que las obedece; los interruptores por clase
de dato (lo que se envía está fijado en archivos revisados); presupuestos, espera creciente y alternativas; el modo de
observación sin cambiar nada; deshacer para cada acción; una red doméstica sintética de 14 días con 14 ataques inyectados,
en la que Autopilot no pasó por alto ninguno, interrumpió por todos los ataques de interrupción obligatoria en un ciclo y
tuvo de media como máximo una interrupción al día en días tranquilos; la migración de base de datos en SQLite y
PostgreSQL 16.

**Todavía no verificado**: una semana de observación en una red real (las cifras anteriores son de una sintética);
recorridos completos con teléfonos reales en Android e iOS; el conjunto de casos de inyección de instrucciones contra cada
proveedor de IA real y modelo local; una revisión externa del protocolo de aprobación y de las defensas contra inyección;
la entrega a través de los servicios reales de ntfy, Web Push y Telegram (solo se prueba contra simulaciones locales);
[Autopilot puede bloquear](#autopilot-puede-bloquear-experimental) en equipo real. Por eso la etiqueta sigue siendo
«Experimental».

## Medirlo usted mismo: la herramienta de repetición

`denis autopilot-replay export.jsonl` ejecuta el bucle de decisión real sobre una exportación anonimizada de alertas con un
reloj simulado y un propietario simulado, y muestra las interrupciones al día, los ataques sembrados que se pasaron por
alto, las preguntas hechas y la parte que usted habría deshecho. Es de solo lectura: usa una base de datos en memoria que
se desecha e imprime en pantalla. Opciones: `--provider none|fake|obedient|local` (solo reglas; un modelo falso que se
comporta bien; uno falso que obedece nombres hostiles; un servidor local real con `--local-url` y `--local-model`),
`--owner never|approve|deny|approve-undo`, `--mode shadow|active`, `--auto-file`, `--quiet-hours`, `--json`.

Cada línea de la exportación es una alerta: `{"ts": 1800000000, "type": "new_destination", "severity": "medium",
"score": 55, "asset": {"id": 3, "type": "camera", "name": "cam-3"}, "site": null, "details": {},
"seed": {"name": "camera exfiltrates", "must": false}}`. Una línea con `seed` es un ataque inyectado que la repetición no
debe pasar por alto. Nunca comparta una exportación real tal cual: quite antes los nombres y las direcciones.

## Vea también

[Alertas](alerting.md) para los canales y la política «solo importantes», [Seguridad](security.md) para el protocolo de
aprobación, [API](api.md) para las rutas `/api/autopilot`, [Reglas de detección](detection-rules.md)
para las excepciones y las reglas que generan las alertas.

<!-- source-sha256: 8469d80c4a6d2d5ef0e87f4c0feb91fe427003cf6a6b369a7e5e3adc08e59086 -->
