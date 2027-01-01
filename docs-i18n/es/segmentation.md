# Zonas y políticas

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/segmentation.md).*

DENIS observa y alerta; no cambia su red. **Las zonas y las políticas describen cómo se quiere que esté dividida su red.
DENIS comprueba contra ellas el tráfico que puede ver y le avisa cuando algo cruza una línea. No bloquea ese tráfico**
(vea [Seguridad](security.md) para saber qué puede y qué no puede hacer DENIS con la red en sí). Aquí, «política»
significa *aquello contra lo que DENIS comprueba el tráfico*, nunca una regla que DENIS imponga a la red.

Esta es la mitad de la segmentación dedicada a la visibilidad y la verificación: cuáles son las zonas, qué caminos existen
entre ellas, cuáles están aprobados y qué tráfico observado incumple la aprobación. La pestaña **Zonas** de la consola
(los administradores crean y editan; cualquiera con acceso a la consola puede ver) es donde está, entre *Red* y *OT*.

## Zonas: cada dispositivo y dirección pertenece exactamente a una

Una **zona** es un grupo con nombre de puntos finales que deben tratarse igual en un límite de red: una zona de IEC 62443,
las cámaras de una VLAN, «Office», «Servers», «Guest Wi-Fi», «Line 1 cell». La pertenencia se define con **selectores**, no
con una lista de miembros guardada, así que una cámara nueva con la etiqueta `cctv`, o una dirección nueva en
`10.0.20.0/24`, se une a su zona sin que nadie la edite:

| selector | coincide con |
|---|---|
| `device` | un dispositivo concreto |
| `tag` | un dispositivo cuyas etiquetas del registro la contienen |
| `meta_zone` | un dispositivo cuyo campo del registro «Zona / célula» es igual a él |
| `purdue` | un dispositivo cuyo nivel Purdue del registro es igual a él |
| `site` | todos los dispositivos de ese sitio |
| `type` | el tipo efectivo del dispositivo |
| `cidr` | un dispositivo cuya dirección IPv4 actual está en la red, o un par de dirección suelta dentro de ella; una red IPv6 (`2001:db8:5::/48`) solo sitúa pares de direcciones IPv6 |

Una zona tiene además una lista de **excepciones**, con las mismas formas de selector: «10.0.20.0/24 excepto la
impresora».

Cada dispositivo y cada par de dirección pertenece a **exactamente una** zona, así que la imagen sigue siendo una
partición y no un enredo de solapamientos: un dispositivo con una fijación `device` explícita gana directamente; en caso
contrario gana la primera zona (en el orden de visualización) con un selector que coincide y ninguna excepción que
coincida; un dispositivo que no coincide con nada cae en la pseudozona **Sin zona**. Una dirección que no es un
dispositivo conocido coincide con la primera zona que tenga un selector `cidr` que la contenga; en caso contrario, con la
pseudozona **Internet** (pública) u **Otras redes privadas** (privada), incluidos los pares IPv6 cuando los flujos IPv6
están activados: las direcciones locales únicas (`fc00::/7`) son privadas, las globales públicas. El propio equipo de
DENIS se asigna como cualquier dispositivo, pero nunca se juzga (abajo). El editor de zonas muestra los solapamientos en
lugar de prohibirlos («14 dispositivos coinciden con esta zona y con una anterior; se colocan en *Servers*»), porque
prohibirlos haría imposible usar juntas una zona basada en CIDR y otra basada en etiquetas.

Cada zona lleva además:

* **confianza** (`untrusted` / `internal` / `restricted`), solo contexto para mostrar y puntuar;
* **valor predeterminado de entrada/salida** (`observe`, el predeterminado, o `deny`); vea «Juzgar el tráfico» abajo;
* un **nivel** (opcional, para ordenar, por ejemplo al estilo Purdue), solo para mostrar, nunca se juzga;
* **notas**, texto libre.

No se crea ninguna zona automáticamente al actualizar: ni a partir de los valores de texto libre `zone` que ya haya en el
registro ni de los niveles Purdue; un administrador añade cada zona. Los asistentes de inicio que construirían un borrador
revisado a partir de esos valores todavía no están hechos. El campo «Zona / célula» del registro no se ve afectado y
conserva su etiqueta actual; el panel del dispositivo muestra aparte la zona de segmentación *resuelta* («Zona de
segmentación: *CCTV*, por la etiqueta `cctv`»), para que ambas no se confundan nunca.

## Políticas: políticas de zona, listas de permitidos y sus reglas de TI y OT

Una **política** es de uno de cuatro tipos, todos guardados en la misma tabla con revisiones de concurrencia optimista e
historial de solo anexado (así, «política 17 en la revisión 3» es una cita duradera, y toda edición o restauración se
puede revertir desde su historial; un borrado, con *Deshacer* en el mensaje que le sigue, 4.11.0, o más tarde con
`POST /api/zones/{id}/restore` o `/api/policies/{id}/restore`. Una política restaurada solo notifica hasta que usted
vuelva a fijar su respuesta). Desde 4.5 una zona no se puede borrar mientras alguna política la nombre, esté
activada o no (409):

* **`zone_rule`**: «el tráfico de la zona A a la zona B está permitido / denegado», opcionalmente solo para los servicios
  indicados (protocolo y puertos; `tcp` o `udp` sin puertos cubre también los protocolos industriales de ese
  transporte). Se permite `any` en un lado. `bidirectional: true` cubre ambos sentidos con una sola
  regla.
* **`allow_list`**: «estos dispositivos hablan **solo** con estos pares y servicios»: el caso de las cámaras hacia el
  grabador, y lo que genera [congelar el comportamiento de un
  dispositivo](#congelar-el-comportamiento-observado-de-un-dispositivo). Los pares pueden ser un dispositivo, tipo,
  etiqueta, CIDR, zona (incluida
  una pseudozona), `public`, `private` o `any`; cada entrada puede exigir además un **rol** (el sujeto abrió la conexión,
  la abrió el par, o cualquiera), que solo se comprueba cuando el sentido de la arista está confirmado.
* **`it_watch` / `ot_watch`**: sus reglas de TI y OT existentes, **trasladadas literalmente** con exactamente la misma
  coincidencia, byte a byte, con los límites subidos de 30 a 500 cada una. Siguen juzgando solo lo que siempre juzgaron:
  un flujo (de un dispositivo local a una dirección **fuera** de las redes que DENIS supervisa) para `it_watch`, una
  conversación industrial decodificada para `ot_watch`. Se editan en la página *Reglas* exactamente como antes. La vista
  **Políticas** de la pestaña Zonas también las enumera, en solo lectura, cada una con un distintivo «regla de TI» u «OT
  rule», lo que busca y a quién se refiere, y un botón **Editar en Reglas** que abre la página Reglas en esa regla; la
  página Reglas enlaza de vuelta (**Políticas de zona**), así que todo lo que puede alertar sobre tráfico está en una sola
  lista. Vea [Reglas de detección › sus propias reglas de TI](detection-rules.md#it_watch-sus-reglas-de-ti-necesita---flows)
  para saber por qué una regla de TI no es la solución para «estos dos dispositivos solo deben hablar entre sí» cuando
  ambos están en redes que DENIS supervisa: lo es una `zone_rule` o una `allow_list`.

Una regla de TI u OT y una política de zona solo se solapan en un caso estrecho: «este tipo de dispositivo no debe hablar
con ese tipo de lugar». Una regla de TI (cámaras hacia Internet) y una `zone_rule` (CCTV hacia Internet: denegar) pueden
existir a la vez y saltar las dos; generan alertas distintas (`it_watch`, `segmentation_violation`) con sus propios
tiempos de espera. Una regla suya es «avísame cuando pase esto» sobre un flujo o una orden; una política de zona es «este
camino (no) está aprobado» sobre los caminos que DENIS ha visto, puede probarse en modo `record` y se cita por revisión.
Silenciar una alerta para ciertos dispositivos es una tercera cosa, una **excepción**, en la página Reglas. El selector de
«qué dispositivos» es el mismo en ambas páginas: un dispositivo, un tipo, una etiqueta, una red y (para zonas y sus
reglas) un nivel Purdue, el campo «Zona / célula» del registro o un sitio.

<a id="a-zone-as-a-watchs-subject"></a>
### Una zona como sujeto de una regla

Una regla de TI u OT puede nombrar una **zona** en sus listas de dispositivos (en una regla de TI, *para estos
dispositivos* y *Nunca para*; en una regla de OT, *Destinos* y *Remitentes permitidos*; nunca una excepción). Se guarda
como `{"kind": "zone", "value": "z:<id>"}` y significa exactamente lo que significa la zona: los dispositivos que caen en
ella (la primera zona coincidente por posición, con una fijación de dispositivo por delante). Cosas que conviene saber
antes de usarla:

* **La regla sigue a la zona.** Editar la zona, editar otra zona que le quite dispositivos (gana la primera zona
  coincidente) o mover un dispositivo (etiqueta, campo del registro, nivel Purdue, dirección) cambia qué dispositivos
  cubre la regla, sin editar la regla. Los atributos propios del dispositivo se leen en el momento de la coincidencia,
  como en cualquier otro sujeto de regla; las definiciones de zona son las que el motor de segmentación compiló en su
  última recarga (a los pocos segundos de editar una zona). El detector en vivo además reconstruye sus zonas una vez
  por minuto, así que un dispositivo cuya etiqueta, tipo o dirección cambió, o un dispositivo nuevo en la red de una
  zona, se juzga en su nueva zona en menos de un minuto (hasta entonces, lo que hace un dispositivo nuevo no lo juzga
  ninguna política); una recarga que falla (la base de datos no estuvo disponible un momento) se vuelve a intentar 5
  segundos después.
* **Cuentan las colocaciones observadas.** Un dispositivo que está en una zona solo por su dirección (`cidr`) o por un
  tipo detectado se cubre como cualquier otro; la vista previa indica cuántos están en la zona solo por esa vía, ya que un
  dispositivo puede cambiarlas él mismo.
* **Las reglas de TI solo ven tráfico exterior.** Una zona en una regla de TI significa el tráfico de esos dispositivos
  hacia direcciones fuera de las redes que DENIS supervisa. La tarjeta, el formulario y la lista de Políticas llevan la
  etiqueta *solo tráfico exterior*. Las reglas de OT ven las conversaciones industriales decodificadas entre dispositivos,
  incluido el tráfico este-oeste.
* **Una zona que falta suspende la regla.** Una regla que nombra una zona que no existe (borrada, sin zonas compiladas
  todavía, o no encontrada tras una importación) no coincide con nada y se muestra como suspendida en la página Reglas;
  nunca se amplía. La consola se niega a borrar una zona que sigue una regla (`409`, nombrando las reglas) y un sujeto de
  zona *nuevo* debe nombrar una zona existente al guardarse. Las zonas no se pueden deshabilitar; solo los lugares
  integrados (Sin zona, Internet, Otras redes privadas) no se pueden nombrar.
* **El lado de la zona dice quién la sigue.** La lista de zonas, el editor de zonas y su historial nombran las reglas que
  siguen la zona, y después de editar, borrar o restaurar una zona la consola informa de cuántos dispositivos ganó o
  perdió cada zona seguida (también se anota en el registro de auditoría, `watches_following`), porque sacar un
  dispositivo de una zona puede meterlo en otra.
* **Por qué coincidió, más tarde.** Una alerta de regla no tiene revisión de política, así que una que coincidió a través
  de una zona anota en sus detalles el identificador, el nombre y la revisión de la zona, cómo se colocó el dispositivo y
  la instantánea de segmentación (`zone_subject`); el contenido de la revisión está en el historial de la zona.
* **Exportación e importación.** `GET /api/rules/export` escribe cada sujeto de zona con el nombre de la zona en `note`. Se
  rechaza importar un archivo cuyo identificador de zona exista aquí con otro nombre (los identificadores de zona difieren
  entre instalaciones), igual que uno que nombre una zona que no existe. Un DENIS más antiguo rechaza el nuevo tipo al
  importar con «unknown subject kind». Si DENIS se baja de versión con una regla así guardada, la versión anterior trata un
  sujeto de zona como si no coincidiera con ningún dispositivo: una regla cuya lista *para estos dispositivos* o
  *Destinos* solo nombre zonas no coincide entonces con nada, pero una zona en una lista *Nunca para* o *Remitentes
  permitidos* no excluye a nadie, así que esa regla alertaría sobre más cosas. Quite los sujetos de zona antes de bajar de
  versión.

Una `zone_rule` o `allow_list` tiene un **modo**: `alert` (el predeterminado una vez guardada a mano) o `record`. En
modo `record`, las mismas infracciones se guardan con gravedad `info` (visibles en Eventos y en el recuento de
infracciones de la propia política) y nunca se generan como alerta ni se envían a ninguna parte. Así se prueba una
política antes de que pueda avisar a nadie. Una política en modo `record` nunca se pone delante de otra (4.10.1):
cuando la misma conexión infringe también una política en modo `alert` o un valor predeterminado de frontera, esa
genera su alerta, y lo que solo se registra no gasta las alertas del cliente de la hora.

Límites (suben los que tenían antes sus reglas, no los eliminan): 500 `it_watch`, 500 `ot_watch`, 1000 `zone_rule`, 500
`allow_list` (cada una de hasta 200 entradas), 64 zonas.

## Juzgar el tráfico: `segmentation_violation`

DENIS juzga cada **arista** que observa (registros este-oeste, local ↔ local, desactivados de forma predeterminada y que
necesitan captura de flujos; flujos, local ↔ exterior; y conversaciones industriales decodificadas) contra las zonas y
políticas actuales, en vivo, en el detector, donde cada una ya se observa. Es una generalización de la forma de la regla
`ot_purdue_skip` (basada en pares, sin aprendizaje, con un tiempo de espera fijo), pero lee *zonas*, no solo niveles
Purdue, y lee todas las fuentes de aristas, no solo el tráfico industrial decodificado.

Para una arista con lado cliente C y lado servidor S:

1. **Comprobación de la lista de permitidos.** Para cada `allow_list` habilitada que nombre a C o a S como sujeto: si nada
   de su lista `allowed` coincide con el tráfico desde el punto de vista de ese sujeto, es una infracción.
2. **Comprobación de zonas** (solo cuando C y S pertenecen a zonas distintas):
   * una `zone_rule` habilitada de **denegar** que cubra el par y el servicio gana directamente (se comprueba antes que
     cualquier permiso, así que una denegación explícita nunca puede quedar anulada por un permiso más amplio);
   * en otro caso, una `zone_rule` habilitada de **permitir** que lo cubra deja libre el tráfico;
   * en otro caso, si el **valor predeterminado de entrada** de la zona de destino o el **valor predeterminado de salida**
     de la zona de origen es `deny`, el cruce es una infracción («un límite de zona sin nada que lo permita»);
   * en otro caso, el cruce está simplemente *sin revisar*: se describe y no se alerta.
   * Cuando el sentido de la arista no está confirmado (un flujo, o una coincidencia de puerto supuesta), se comprueban
     ambas orientaciones y **solo se genera una infracción cuando las dos lo dicen**: el beneficio de la duda es para el
     tráfico, así que un sentido supuesto nunca convierte un camino permitido en sentido contrario en «la zona X llegó a la
     zona Y».
3. El tráfico dentro de una zona nunca se juzga a nivel de zona (una `allow_list` sí puede cubrirlo). El tráfico propio de
   DENIS y las aristas sembradas por la línea base sin ninguna observación real detrás nunca se juzgan.

Cada infracción lleva una puntuación fija y documentada: **+70** por una denegación explícita, **+(la puntuación propia de
la política, 60 de forma predeterminada)** por algo que no está en la lista de permitidos, **+55** por un valor
predeterminado de límite sin nada que lo permita; **+15** más por una orden de escritura o control decodificada, **+10**
cuando la zona del lado lejano está calificada como *restringida*, **+10** cuando la zona del lado cercano está calificada
como *no confiable*. La alerta nombra los dispositivos, las zonas (con la forma en que se colocó cada lado: afirmada por
etiqueta, tipo, etc., o solo observada a partir de una dirección), la política y su revisión, y la confianza del sentido,
en la misma sección *Segmentación* del cuadro de diálogo de la alerta.

Control del ruido: un tiempo de espera de `segmentation_cooldown_hours` (6 de forma predeterminada) por (cliente, par,
protocolo, puerto, causa); todas las infracciones nuevas del mismo cliente y causa en un lote de ingesta pasan a ser
**una** alerta («y N más»); tras seis alertas de un cliente en una hora, las siguientes de esa hora se guardan solo como
`info`. `segmentation_violation` se une al patrón de incidentes `ot_intrusion` ya existente y forma su propio incidente
**`lateral_movement`** junto con un barrido de red (`lan_scan`/`lan_sweep`) en el mismo dispositivo (vea
[Incidentes](incidents.md)).

`ot_purdue_skip` se deja exactamente como está. Cuando existan zonas por nivel Purdue (el asistente Purdue), una
conversación OT fuera de nivel puede activar ambas reglas; es lo esperado, no un error, y `ot_purdue_skip` se puede apagar
en la página Reglas si queda redundante en un sitio.

## Modelo de seguridad

* **Juzgar el tráfico, generar alertas y resolver la pertenencia a zonas son automáticos**: son observación, el mismo
  criterio que DENIS aplica en todas partes.
* **Crear, editar, borrar o restaurar una zona o una política es siempre cosa de un administrador**, a través de la
  consola, con el cambio previsualizado antes de guardarlo y versionado después (`revision`, 409 ante una edición
  desfasada, historial y restauración). No hay que volver a confirmar la contraseña: esto cambia lo que DENIS *dice*,
  no la red, el mismo criterio que `PUT /api/rules`.
* **DENIS nunca aprende una política por sí solo.** Nada convierte por sí mismo el tráfico observado en «permitido»; solo
  el guardado de una persona crea o amplía una política.
* **De forma predeterminada nada de esto bloquea ni cambia nada en la red.** Ninguna zona, política o infracción causa por
  sí sola un bloqueo: los bloqueos los hace un administrador, de uno en uno, mediante los conectores de aplicación
  descritos abajo en [Conectores de aplicación](#conectores-de-aplicación). Lo que las zonas y políticas aportan a eso es
  solo una *sugerencia* (el punto siguiente). La única excepción es la aplicación automática por reglas (nivel (b),
  experimental, desactivada de forma predeterminada): una vez que un administrador la activa y marca una política para
  ella, esa política puede bloquear o poner en cuarentena un dispositivo que la incumple repetidamente (vea
  [Aplicación, automatización](enforcement.md#automatización)).
* **Cuando esta política coincide** (4.2, [Acciones de reglas](enforcement.md#acciones-de-reglas)). Una política de
  zona o lista de permitidos guardada tiene la elección en su formulario: *Solo avisarme* (predeterminado), *Preparar una
  respuesta para que yo la apruebe* o *Responder automáticamente* (Experimental). Con «preparar», DENIS cuenta con qué
  frecuencia un dispositivo sigue incumpliendo la política y, cuando lo ha hecho repetidamente (de forma predeterminada, en
  3 minutos separados por al menos 10 minutos entre sí, dentro de un día), prepara una respuesta: el dispositivo, la
  respuesta (bloquear el dispositivo o ponerlo en cuarentena), durante cuánto tiempo y el conector en el camino del
  dispositivo. Le espera en «Esperando su aprobación» (Red → Respuesta, la página Alertas, el panel del dispositivo y la
  campana). **Revisar...** solo abre el cuadro del plan, ya rellenado; no se bloquea nada hasta que usted escribe su motivo
  y confirma con su contraseña, exactamente como en cualquier otra acción. Un bloqueo hecho desde ella la cierra. Las
  respuestas solo se preparan mientras la aplicación está activada y un conector o un switch podría actuar sobre el
  dispositivo; nunca para el propio DENIS, la puerta de enlace, equipos de red y servidores, dispositivos industriales, un
  dispositivo con un conflicto de dirección abierto o en la lista de no tocar, ni mientras DENIS actúa sobre el
  dispositivo, ni para un dispositivo que cubra una excepción de la regla de segmentación (el dispositivo o el que
  alcanzó), ni mientras esa regla funciona a prueba (4.5: su alerta tampoco se genera), y una infracción puntuada por
  debajo del ajuste propio de la regla
*Alertar solo desde la puntuación* no cuenta para ella. Se cierran solas tras 3 días sin una nueva
  infracción. Solo una política habilitada y en modo `alert` (no `record`) prepara una. Los umbrales se guardan en el
  ajuste `nac_prompts`, y `GET /api/nac/prompts` muestra los valores vigentes. El ajuste de 4.1 «Offer to block devices
  that violate this» (`offer_block`) se lee como «preparar».

  *Verificado y no verificado:* el recuento, las condiciones, la elección del conector y el almacenamiento están cubiertos
  por pruebas con infracciones construidas a mano y conectores simulados y se ejecutan en SQLite y PostgreSQL; todavía no
  se ha visto nada en una red real.

## La matriz de zonas

La vista predeterminada de la pestaña Zonas: un trabajo en segundo plano de 5 minutos recorre `edges`, juzga cada fila con
el mismo `segmentation::judge` que usa el detector en vivo y agrupa el resultado por par de zonas. Una celda muestra
*infracción* (rojo), *sin revisar* (ámbar), *permitido* o *denegado, nada observado* (verde: la segunda es la celda de
evidencia de cumplimiento; una regla de denegación o un valor predeterminado de límite cubre el par y nada lo cruzó en la
ventana elegida), *nada observado* (vacía: sin regla y sin tráfico) o **sin cobertura** (gris rayado).

**Sin cobertura es el único estado que conviene leer con atención.** El tráfico local ↔ local distinto de los protocolos
industriales decodificados solo es visible donde está activada la contabilidad este-oeste (Ajustes → Captura →
Interfaz de red; desactivada de forma predeterminada). Un par de zonas del mismo sitio cuya única evidencia posible es
el tráfico
este-oeste, y cuyo sitio no la tiene activada, muestra *sin cobertura* (nunca *nada observado* ni *denegado, nada
observado*) porque DENIS realmente no tiene evidencia en ningún sentido. La cabecera de la matriz lo dice en palabras
claras siempre que algún sitio no esté cubierto. Una ventana cuenta como cubierta solo cuando ese tráfico se registró
durante toda ella: una contabilidad desactivada, o DENIS o un agente que no funcionó durante más de un día, la hace empezar de
nuevo, y una ventana más larga muestra *sin cobertura* hasta que hayan pasado días suficientes. Un par entre zonas que nunca podría observarse a través de un par de
dispositivos del mismo sitio (ningún sitio tiene miembros en ambas zonas) no está sujeto a esta condición: muestra su
estado ordinario, porque nunca hubo nada que ocultar.

Al pulsar una celda se abre un panel lateral con los pares de dispositivos y servicios que hay detrás (los más recientes
primero, limitados al sitio igual que las demás consultas de relaciones de un observador) y los botones
*Permitir…*/*Denegar…*, que abren el formulario de regla de zona rellenado con ese par y esa decisión: el mismo formulario
revisado por el que pasa cualquier otra política de zona, nunca aplicado automáticamente. La sección *Segmentación* propia
de una alerta `segmentation_violation` (zonas, causa, política, confianza del sentido) tiene el mismo botón *Permitir
esto…*, rellenado con la evidencia guardada en la propia alerta.

El selector de ventana (1/7/30 días) y el razonamiento anterior sobre cobertura y cumplimiento se aplican igual a la matriz
completa y al panel de una celda.

Desde 4.5 cada celda conserva las aristas **vistas más recientemente** (hasta 200), y de las infracciones y las aristas sin
revisar las 200 más recientes de cada una, desde la 4.11.0 para cada par de sitios por separado, de modo que el estado
de una celda en cualquier ventana, y para quien lee un solo sitio, es el que da el
recorrido completo: una arista antigua, de número bajo, que sigue activa hoy nunca queda desplazada por filas más nuevas.
La respuesta lleva `truncated: true` cuando el recorrido se detuvo en su límite (2 000 000 de aristas) y no se miraron las
aristas más antiguas.

## Congelar el comportamiento observado de un dispositivo

El bloque Segmentación de la ventana del dispositivo (sección Red) tiene *Congelar el comportamiento de este
dispositivo…* (administradores). Lee las `edges` propias de ese dispositivo de los últimos 1 a 30 días (14 de forma
predeterminada) y las convierte en un borrador de `allow_list` revisable: una entrada candidata por (par, protocolo,
puerto, rol), con su propia evidencia (primera y última vez visto, ventanas de captura, confianza del sentido, qué fuentes
la alimentaron). Una candidata vista en una sola ventana de captura aparece desmarcada de forma predeterminada («vista una
vez: a menudo ruido o algo puntual»), y más de cinco direcciones públicas distintas que comparten un mismo
protocolo y puerto se reducen a una sola entrada «cualquier dirección pública» (un servicio rotatorio, para que la lista
siga siendo revisable). **No se escribe nada al calcular un borrador.** Se muestra para revisarlo (cada entrada se puede
marcar o desmarcar, y el nombre, modo, puntuación y tiempo de espera editar) y solo se convierte en una política real
cuando un administrador lo envía, con *Guardar*, a la misma `POST /api/policies` por la que pasa cualquier política escrita
a mano. De forma predeterminada se guarda en modo `record`: las infracciones se guardan y se muestran, nunca se notifican,
hasta que un administrador lo cambie a `alert`.

Un sitio con la contabilidad este-oeste desactivada recibe una advertencia en el borrador: la lista congelada solo contiene
tráfico hacia direcciones exteriores y conversaciones industriales decodificadas, y empezaría a marcar tráfico entre
dispositivos locales en el momento en que se activara la contabilidad este-oeste.

«Congelar todos los {type} de este sitio» (el filtro de tipo propio de la lista de dispositivos, mismo cuadro) resuelve
todos los dispositivos que coinciden (excluyendo el propio equipo de DENIS y cualquier dispositivo retirado o perdido) y
nombra cada uno explícitamente como sujeto `device` (el vocabulario de selectores de hoy no tiene un único selector «tipo Y
sitio», así que una lista explícita es la forma de expresar un grupo acotado de dispositivos concretos). Se rechaza, sin
recortar en silencio, por encima de 50 dispositivos coincidentes («freeze a smaller group, or write a zone policy
instead») o de 200 pares o servicios distintos en todo el grupo.

## Conectores de aplicación

*Ajustes → Política de respuesta* es donde un administrador permite que DENIS bloquee un dispositivo. Es independiente de
las zonas y políticas: ninguna política bloquea nada por sí sola. Todo está apagado hasta que alguien lo enciende, y cada
bloqueo es la decisión de un administrador, tomada para un dispositivo cada vez.

* **El interruptor.** *Permitir que los administradores bloqueen dispositivos desde DENIS* está desactivado de forma
  predeterminada. Desactivarlo detiene de inmediato los bloqueos nuevos y no deshace ninguno. La misma página fija el
  máximo de bloqueos por hora (10 de forma predeterminada, como máximo 100, todos los administradores juntos). El
  interruptor y el tope se aplican a los puertos de switch y a todos los conectores de abajo.
* **Quién y cómo.** Solo un administrador con sesión iniciada (nunca un token de API, nunca `--insecure-no-auth`). Un
  bloqueo empieza con una **prueba en seco** que muestra lo que pasaría y cada advertencia o rechazo, y después necesita un
  **motivo** (de 3 a 200 caracteres) y de nuevo la **contraseña** del administrador. La comprobación de la contraseña
  cuenta para los [límites de inicio de sesión](security.md#límites-de-inicio-de-sesión-y-bloqueo) de la cuenta. Cada
  bloqueo se audita (`nac.<connector>.block…`), se guarda en un libro de registro de acciones y se anuncia en los canales
  de alerta.
* **La liberación** siempre es posible: **no** la detienen el interruptor ni el tope por hora, y las protecciones de abajo
  nunca la rechazan. Los bloqueos que DENIS hizo y no ha deshecho se enumeran en *Bloqueado actualmente por DENIS*, con un
  botón **Liberar**, y en el panel del dispositivo. Un bloqueo de un conector que desde entonces se ha eliminado o pausado
  sigue en la lista, sin el botón. Un bloqueo hecho con la antigua petición *Bloquear…* de un conector (hasta 4.6) no lo
  libera DENIS desde 4.9.0 (el antiguo *Unblock…* responde `410 retired`): libérelo en el dispositivo y cierre después el
  registro con *Resuelto a mano…* ([Aplicación](enforcement.md)).
* **Los conectores.** Los veintidós tipos que hay en el código están conectados: puertos de switch por SNMP,
  FortiGate, Palo Alto, Check Point, Juniper SRX, Cisco ASA, Cisco FTD por FDM y por FMC, SonicWall, WatchGuard,
  OPNsense, MikroTik RouterOS (una lista de direcciones y dos reglas de descarte en forward por la API REST), NSX-T, UniFi, TP-Link Omada, Meraki, Cisco Catalyst 9800, AWS,
  Azure, Hyper-V, Proxmox y RADIUS Disconnect. Cada uno tiene una página de configuración en `docs/nac/` (nombrada en
  las *Notas de configuración* del conector). Los cortafuegos bloquean una dirección cambiando un grupo o lista de su
  propiedad; UniFi, Omada y Meraki bloquean una MAC; AWS, Azure, Hyper-V y Proxmox mueven una máquina virtual a un
  grupo o cortafuegos de cuarentena; RADIUS y el Catalyst 9800 terminan una sesión. Qué acciones llevan la etiqueta *Experimental* y
  necesitan los interruptores de laboratorio, y cuáles no, está acción por acción en la [matriz de capacidades](enforcement.md#matriz-de-capacidades).
* **Listas protegidas.** Cada conector tiene su propia lista *No bloquear nunca estas…* (direcciones, MAC, nombres de
  máquinas virtuales, identificadores de instancia, invitados o destinos). Ponga en ella el propio DENIS, la puerta de
  enlace y sus equipos de gestión; en Hyper-V y Proxmox debe nombrar la máquina virtual o el invitado en el que se ejecuta
  DENIS.
* **Protecciones sin configuración.** Para todo conector que toma una dirección o una MAC, un bloqueo se rechaza antes de
  enviar nada para una dirección de loopback, no especificada, de difusión o de multidifusión, para el propio DENIS y para
  la puerta de enlace, y cuando no se puede leer la lista de direcciones contra la que DENIS comprueba. Para una dirección o
  MAC nombrada en una **alerta abierta de conflicto de direcciones (`arp_conflict`) de las últimas 24 horas**, y desde
  4.7.0 también para una dirección que **ahora tienen dos dispositivos según el inventario de dispositivos** en el sitio del
  conector, digan lo que digan las alertas (una alerta confirmada no cuenta, el inventario sí). «Ahora tienen» sigue la
  regla de [las direcciones que un dispositivo tiene ahora](enforcement.md): gana la afirmación más reciente, así
  que un dispositivo visto con la dirección hace días, antes de que otro dispositivo la tomara, no es un segundo titular;
  dos dispositivos cuentan solo cuando ambos se vieron con ella con menos de dos minutos de diferencia (quince minutos en
  IPv6). La prueba en seco muestra una advertencia y una casilla, **Entiendo que dos dispositivos reclaman esta dirección y
  que el bloqueo puede afectar al equivocado**, que el administrador debe marcar; si DENIS no puede leer sus alertas o
  dispositivos, el bloqueo se rechaza sin casilla. Marcarla queda anotado en el registro de auditoría. Los destinos de
  máquinas virtuales e instancias no son direcciones, así que solo se aplica su lista protegida.

**Acciones experimentales.** La consola marca una acción como *Experimental* allí donde lo es; qué se verificó, dónde y
cuándo está en [Validación](nac/validation.md). **Interruptores de laboratorio:** mientras *Permitir conectores experimentales (uso de laboratorio)* y
*Permitir acciones experimentales (uso de laboratorio)* (Ajustes → Política de respuesta, solo administradores, auditado) están
desactivados, que es el valor predeterminado en una instalación nueva, DENIS rechaza una acción experimental, en la vista previa y de
nuevo al aplicar; probar, leer y liberar siguen funcionando. **Una acción que no es experimental no consulta estos interruptores:** el que
detiene todo bloqueo nuevo es *Permitir que los administradores bloqueen dispositivos desde DENIS*. Una instalación que ya tenía un conector cuando se actualizó
recibe el interruptor activado una sola vez, con un aviso en la consola y una entrada de auditoría
(`nac.lab.auto_enabled`), para que nada deje de funcionar en silencio; un administrador puede desactivarlo. Trate el primer bloqueo mediante cada conector como una prueba en un dispositivo que pueda permitirse perder, y libérelo para comprobar el
camino de vuelta.

Para el modelo de seguridad, las cinco acciones, la cuarentena, las duraciones, los permisos y la tabla de lo que puede
hacer cada conector, vea [Aplicación](enforcement.md).

## Cómo alimentan el bloqueo las zonas y políticas

Las zonas y políticas no bloquean nada por sí solas. Alimentan el bloqueo de dos maneras:

* **El motivo que se muestra a una persona.** La sección de segmentación del panel del dispositivo
  (`GET /api/assets/{id}/segmentation`) muestra en qué zona está el dispositivo, sus infracciones abiertas (cada una con la
  política y su revisión) y qué políticas dependen de él como par aprobado, para que pueda ver *por qué* un bloqueo estaría
  respaldado por una política y si bloquear el dispositivo rompería también un flujo aprobado que depende de él
  («Cameras → recorder», 15 dispositivos).
* **La aplicación automática por reglas** (nivel (b), experimental, desactivada de forma predeterminada). Una política
  participa solo cuando está habilitada, en modo `alert`, ofrece bloquear los dispositivos que la incumplen y un
  administrador la ha marcado para la automatización con su contraseña; cualquier edición de la política borra esa marca.
  Guardar una política nunca la hace aplicable por sí sola. Un dispositivo nunca puede ganarse un bloqueo solo cambiando su
  propia dirección: DENIS nunca actúa sobre el propio DENIS, la puerta de enlace, dispositivos industriales (OT) ni la
  infraestructura de red, y toda acción automática tiene un límite de tiempo y se audita. Vea
  [Aplicación, automatización](enforcement.md#automatización).

<!-- source-sha256: f5497ccf9650d49c9b70fe2d9f50d59279d4cd9e8fa859fde3b53bbaeabb1573 -->
