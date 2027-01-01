# Tráfico

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/traffic.md).*

La página **Tráfico** (grupo de menú *Registros*; dirección `#traffic`) es una sola lista de aquello
con lo que han hablado los dispositivos de su red, lo más reciente primero, sobre **todos los dispositivos**. Es el mismo
registro que muestra la pestaña *Tráfico* propia de cada dispositivo, con filtros, para que pueda preguntar «qué
dispositivos hablaron con esta dirección», «quién usó el puerto 3389 en la última hora» o «a qué se resolvió un nombre»
sin abrir los dispositivos uno a uno.

![La página Tráfico con datos de demostración: una fila por dispositivo, dirección remota y servicio, con el protocolo, la dirección, el puerto remoto, el nombre consultado y notas como puerto de servicio estimado. Los dispositivos y las direcciones son ficticios.](../../docs/img/traffic.png)

**Quién puede abrirla.** Toda persona con sesión iniciada, sea cual sea su rol. Una persona limitada a algunos sitios ve
solo los dispositivos de esos sitios, y ninguna fila ni recuento de otra. Un **token de API no puede leerla** (un token es
la forma en que los registros salen en bloque): las rutas responden `403 token_refused`. Un técnico de un proveedor de
servicios gestionados puede buscar en un cliente cada vez; no hay búsqueda entre clientes, y un técnico **no puede
exportar**.

**Qué tan seguro.** Todo lo de esta página es comportamiento documentado del código de la 4.9.0. La velocidad de la
búsqueda en una base de datos grande todavía no se ha medido en una instalación real: las cifras de presupuesto de más
abajo son mejores estimaciones.

## Qué es una fila y qué no es

La página muestra tres tipos de fila (el menú **Registro** las elige: todos, *Conexiones*, *Relaciones*, *Consultas de
nombres*):

* Una **conexión** (desde la 4.9.0, una [línea de conexión](operations.md#líneas-de-conexión)): una conexión, o un tramo
  de actividad de un dispositivo con un servicio, situada en su **inicio**, con su duración y cómo terminó. Donde no se
  escribieron líneas, la página lo dice ([Registros perdidos](#registros-perdidos)). Las líneas de conexión no forman
  parte de las copias de seguridad: tras una restauración empiezan vacías.
* Una **relación**: un dispositivo, el otro extremo, un transporte y el puerto de servicio, con la primera y la última
  vez que se vio. Cincuenta conexiones al mismo servicio son una relación cuya hora se mueve. Las relaciones se conservan
  más tiempo que las líneas cuando el espacio para registros está lleno, así que «este dispositivo habló con esa
  dirección» se sigue pudiendo responder.
* Un **nombre consultado**: lo que un dispositivo preguntó al DNS y la dirección que respondió (solo cuando está activado
  el [DNS pasivo](passive-dns.md)).

Qué es una línea de conexión en la 4.9.0 (documentado): las líneas se construyen a partir de las ventanas de flujo de
diez segundos, una por tramo de actividad (termina tras 60 segundos de silencio y se corta pasada una hora; la fila
siguiente dice *continuación*). El **puerto de origen** de una línea es el puerto del cliente de su primer paquete (el
del propio dispositivo cuando él abrió la conexión, el del otro lado cuando la abrió el otro lado), con la nota *más
puertos de origen posibles*: un tramo de actividad puede contener muchas conexiones, y solo se registra el puerto del
primer paquete. La captura lee el switch una vez por ventana de diez segundos, así que la primera ventana después de
activar el registro (o después de que DENIS arranque) no lleva puertos de origen: una línea que se abre en ella toma el
puerto de su ventana siguiente, si llega antes de que se escriba la línea (30 segundos después de su inicio); una línea
que termina dentro de esa primera ventana, o que se escribe antes, no tiene ninguno. Las líneas registradas antes de que
DENIS anotara los puertos de origen, las líneas entre dos dispositivos y las líneas de agentes no tienen ninguno. Su
dirección solo se conoce para el tráfico entre dos dispositivos. Los campos de una sola conexión vista abierta (quién la
cerró, un restablecimiento, «abierta desde fuera») están en la respuesta y en la página, y están vacíos hasta que DENIS
registre conexiones individuales desde la captura; la página muestra `–` para ellos entretanto.

* **Los bytes** cuentan cada paquete por su longitud en la red. Un paquete dividido en fragmentos IP cuenta entero
  (desde la 4.10.1; antes, solo su primer fragmento): los demás fragmentos se suman a la conexión del primero. Cuando
  DENIS no vio el primer fragmento, o lo vio el último, los bytes de una conexión a Internet están en una fila propia
  con el puerto 0, y entre dos dispositivos suyos no se cuentan. Un espejo que entrega cada paquete dos veces cuenta
  los fragmentos dos veces (vea [duplicados](deployment.md)).
* **Visto por última vez** es, para una relación, el inicio de la última ventana de captura de diez segundos en la que se
  vio, no la hora de cada conexión; para una línea de conexión es el **inicio** de la línea (una línea no se mueve cuando
  continúa).
* **IP del dispositivo** es la dirección que el dispositivo tiene *ahora*, no la que tenía en el momento del registro.
* **Puerto remoto** es el puerto del *servicio*. Una consulta de nombre no tiene puerto registrado. La columna **Puerto de
  origen** (el puerto del lado que abrió una conexión; en el menú Columnas, desactivada de forma predeterminada) muestra
  el puerto de una línea de conexión que lo tiene, con un filtro y *Solo esto* / *Esto no*. Una relación abarca muchas
  conexiones, así que no lo tiene: muestra `–` y lo dice al pasar el puntero; una línea sin puerto muestra `–` con *no
  registrado* (una línea antigua, una línea entre dos dispositivos o de un agente, vea arriba).
* **Dirección.** En una conexión dentro de la red, DENIS a menudo sabe quién la abrió: `→ out · confirmed` (se vio un
  apretón de manos) o `→ out · guessed` (la regla del puerto). Para el tráfico hacia internet, la relación en sí no lo
  dice: `↔ not known`. Desde la 4.9.0 el servidor responde `in · guessed` para una relación TCP así cuando la línea base
  aprendida del dispositivo contiene un apretón de manos completado que esta dirección exterior abrió hacia este puerto
  (las pruebas que hay detrás de la regla
  [`inbound_from_public`](detection-rules.md#inbound_from_public-se-ha-conectado-una-dirección-pública-necesita---flows)).
  Es una estimación, nunca «confirmada»: el apretón de manos demuestra una conexión, y la fila representa muchas. Se leen
  las líneas base de como máximo 32 dispositivos por página (mejor estimación, por medir); las filas de otros
  dispositivos se quedan en «no se sabe». El filtro Dirección trabaja sobre lo que almacenan las filas: su **in** solo
  encuentra líneas de conexión (una línea almacena quién la abrió; el `in` de una relación es la estimación anterior,
  hecha después de la lectura). La dirección de una línea es *confirmada* para una conexión vista abierta o un puerto de
  servicio indicado por un apretón de manos; si no, *supuesta*.
* Se conservan **como máximo 512 relaciones por dispositivo** (256 con otros dispositivos, 256 con direcciones exteriores;
  las recientes y recurrentes) y **1024 nombres consultados por dispositivo**. Los destinos más antiguos de un
  dispositivo se quedan en su propia ventana. Además del periodo de retención de datos, el
  [espacio para los registros de conexiones](operations.md#espacio-para-los-registros-de-conexiones) limita cuánto disco
  pueden ocupar estas filas; cuando está lleno salen primero las más antiguas.
* **Protocolo** es el protocolo que DENIS leyó del contenido cuando lo hizo (desde la 4.9.0 se guarda con la relación;
  para un protocolo industrial, el nombre que dio su decodificador); si no, un nombre tomado solo del puerto, marcado
  `≈ port guess`; si no, el transporte. Una relación conserva un protocolo leído del contenido: una ventana posterior que
  no leyó ninguno (solo una estimación por puerto) no lo borra, y TLS tras un protocolo que se elevó a él (STARTTLS) no
  lo sustituye. Las relaciones escritas antes de la 4.9.0 no tienen ninguno hasta que se vuelven a ver (no se rellenan
  hacia atrás). La respuesta dice además por qué no se leyó ningún protocolo (`protocol_why`: se perdió el inicio de la
  conexión, el contenido no coincidió con nada de la lista, el reconocimiento estaba desactivado) y cómo se determinó el
  puerto de servicio (`port_basis`: `handshake` confirmado, `first_packet` o `ports` supuesto; se conserva el más fuerte
  que dio cualquier ventana). Apunte a `≈ port guess` (o abra el registro) para ver el motivo en palabras: *no se vio el
  inicio de la conexión*, *el contenido no coincidió con ningún protocolo de la lista*, *el reconocimiento de protocolos
  está desactivado* o *el contenido está cifrado*, y lo seguro que es el puerto de servicio: *confirmado por un apretón
  de manos*, o *estimado a partir del primer paquete que vio DENIS* o *a partir de los números de puerto*. Un puerto de
  servicio supuesto recibe además la nota *puerto de servicio estimado*, porque un nombre tomado de un puerto es más débil
  cuando el propio puerto es una suposición.

## Tablas anchas, anchos de columna

La tabla puede ser más ancha que su caja: entonces **se desplaza de lado** (la página Tráfico es la única lista de la
consola que lo hace; las demás listas caben en su caja). Por eso no se oculta ni se ajusta nada, y la fila de
encabezados y la de filtros se mantienen a la vista mientras se desplaza hacia abajo por las filas. Para cambiar el
ancho de una columna, arrastre el **borde derecho de su encabezado**: aparece ahí una línea fina mientras el puntero está
sobre el encabezado, y claramente en el propio borde o cuando tiene el foco del teclado (Tab llega a él; las flechas
izquierda y derecha lo mueven 10 píxeles, Mayús con una flecha 40). Haga **doble clic** en el borde (o pulse Intro sobre
él) para ajustar la columna a su contenido. La página nunca sobrescribe un ancho que usted haya fijado. Los anchos se
guardan **para usted en este navegador** (no en el servidor, ni en la dirección). **Restablecer el orden, las columnas y
los anchos**, en el menú Columnas, los borra.

## Abrir un registro

Un clic **en cualquier parte de una fila**, o Intro o Espacio en una fila con el foco del teclado (Tab llega a cada
fila), abre el registro en un cuadro de diálogo. Un enlace o un botón dentro de la fila conserva su propio significado
(un enlace de dispositivo abre el dispositivo, un valor abre el menú **Solo esto**) y no abre el cuadro; tampoco lo hace
un clic mientras selecciona texto. El cuadro muestra **todos los campos de la fila, también los de las columnas ocultas**:
el dispositivo (nombre, nombre de host, IP, MAC); la IP remota, puerto, nombre, país, ASN y organización; el nombre
consultado; la dirección; el protocolo con su base (*confirmado por el contenido* o *deducido del puerto*); las notas; el
tipo de registro; visto por primera y última vez y veces visto; inicio; fin con el motivo en palabras; bytes; paquetes,
y desde la 4.10.0 los paquetes enviados y recibidos y hasta dónde se vio el apretón de manos TCP; puerto de origen; y
cómo se vio. Cada valor tiene un botón **Copiar** (no se envía nada a ninguna parte). Escape o **Cerrar** cierra el
cuadro y el foco vuelve a la fila. El cuadro es una instantánea de la fila en el momento en que la abrió: una
actualización por debajo no la cambia.

### Paquetes en cada sentido y el apretón de manos TCP

Desde la 4.10.0, una línea de conexión registrada por la propia captura de DENIS, o por un agente de la 4.10.0 o
posterior, dice cuántos paquetes **envió** y **recibió** el dispositivo y, para TCP, hasta dónde llegó la conexión:

| Lo que dice el registro | Lo que vio DENIS |
|---|---|
| datos en ambos sentidos | segmentos con contenido de los dos lados |
| respondida, sin datos en ambos sentidos | la respuesta a un intento de conexión (SYN+ACK), pero ningún contenido de uno de los lados |
| rechazada con un restablecimiento | un intento de conexión (SYN) y un restablecimiento del lado al que iba |
| sin respuesta | un intento de conexión y ningún paquete del lado al que iba |
| ni el inicio ni datos en ambos sentidos | el registro empezó a mitad de una conexión, o solo se vio un lado |
| no se puede saber | un intento de conexión y paquetes del otro lado que no dicen en qué quedó |

También se nombra un restablecimiento por uno de los lados. El registro trata de un **tramo de actividad**, no de una
conexión TCP: con varias conexiones al mismo servicio a la vez, «respondida» significa que al menos una lo fue. «Sin
respuesta» significa que DENIS *no vio* ninguna: un puerto espejo que lleve un solo sentido se ve igual. **No
registrado** (nunca 0) aparece en las líneas entre dos de sus dispositivos, en las líneas de un agente antiguo y en las
líneas almacenadas antes de la 4.10.0.

## Columnas

De forma predeterminada: Visto por última vez, Nombre de host del dispositivo, Nombre del dispositivo, IP del
dispositivo, MAC del dispositivo, Dirección, Protocolo, Puerto remoto, IP remota, País remoto, ASN remoto, Nombre
consultado, Nombre remoto, Notas. En el menú **Columnas** puede ocultar una columna, subirla o bajarla (también con el
teclado: el menú es una lista de controles, Escape lo cierra) y restablecer el orden predeterminado. Desactivadas de
forma predeterminada: Puerto de origen, Registro (conexión, relación o consulta de nombre), Visto por primera vez, Veces
visto, Bytes, Paquetes, Cómo se vio. Abra un registro (vea [Abrir un registro](#abrir-un-registro)) para ver el inicio de
una línea, su fin con el motivo en palabras (*cerrada por el dispositivo*, *cerrada por el otro lado*, *restablecida por
...*, *terminada tras un silencio*, *cortada tras una hora, continúa en el siguiente registro*, *no seguida hasta su
final*, *abierta, o no se vio su final*) y sus bytes. Una línea cuyos bytes se compartieron con otras conexiones del
mismo servicio muestra `–` en Bytes y Paquetes (apunte: *vea la relación*), nunca 0. La elección se guarda **para usted
en este DENIS** (un pequeño ajuste por persona, así que le sigue a otro navegador) y también en este navegador, que es lo
que usa la página cuando no se puede preguntar al servidor. No está en la dirección. Un técnico de un proveedor de
servicios gestionados guarda la elección solo en el navegador.

*Nombre consultado* es lo que el dispositivo preguntó al DNS cuando abrió la conexión (DNS pasivo), que suele decir más
que el *Nombre remoto* (el nombre DNS inverso de la dirección, que se rellena cuando el DNS inverso está activado en
Ajustes).

Las **Notas** son pequeñas etiquetas con palabras: *protocolo deducido del puerto* (el servidor lo envía como
`port_guess` desde la 4.9.0), *puerto de servicio estimado* (`port_basis` es `first_packet` o `ports`), *dirección
supuesta*, *entre dos dispositivos*, *industrial*, *de la línea base aprendida*, *visto una vez*, *respondido por
<resolver>*, *CNAME <target>*; para una línea de conexión, además *bytes compartidos*, *continuación*, *más puertos de
origen posibles*, *no se vio respuesta*, *SYN repetido*, *de un agente*, *empezó antes de verse*.

## Filtros

Toda columna con filtro tiene un campo bajo su encabezado. Pulse Intro o salga del campo para buscar. **Solo esto** y
**Esto no** (haga clic en un valor de una celda) rellenan el campo desde la celda. La página guarda la búsqueda en su
dirección (`#traffic?t=24h&ip=203.0.113.0%2F24&port=443`), así que puede marcarla como favorito o pegarla; las columnas
no van en ella. La dirección se queda en el historial de su navegador; no se envía al servidor como dirección de página ni
se escribe en su registro.

Filtros que sirve el **servidor** (así que buscan en todo el intervalo de tiempo):

| Campo | Formas |
|---|---|
| Intervalo de tiempo | 15 minutos, 1 hora, 24 horas (predeterminado), 7 días, todo lo conservado |
| Registro | todos, conexiones (líneas), relaciones, consultas de nombres; la API admite una lista (`kind=line,lookup`) |
| Dispositivo | texto en cualquiera de las cuatro columnas del dispositivo, comparado con la lista de dispositivos que tiene la consola; hasta 500 dispositivos. Los ids de dispositivo (`dev=3,42`, desde un enlace) se envían tal cual, cada id válido una vez, tenga lo que tenga la lista de la consola; con más de 500 ids se le pide acotar el filtro. Los ids junto con un texto de nombre, dirección o hardware se juzgan en la lista de la consola: mientras esa lista se está cargando, o cuando no contiene alguno de los ids, la página lo dice y no envía nada (nunca omite un id en silencio) |
| IP remota | una dirección (`203.0.113.7`, también IPv6), un prefijo (`203.0.113.`), un rango (`203.0.113.0/24`, cualquier máscara; `2001:db8::/32`) |
| Puerto remoto | `443`, una lista `80,443`, un rango `8000-8100`, `!53` (no); relaciones y líneas |
| Puerto de origen (`sport`) | las mismas formas; solo líneas de conexión (una línea sin puerto de origen se conserva con `!`) |
| Cómo terminó una línea (`end`, solo API) | una lista de `open`, `closed`, `reset`, `idle`, `cut`, `not_followed`; solo líneas de conexión |
| Protocolo | el transporte: TCP, UDP, ICMP, otros |
| Protocolo por contenido (`proto_name`, 4.9.0) | un nombre de protocolo del catálogo (`tls`, `ssh`, `modbus`, ...: leído del contenido, o nombrado por un decodificador industrial), `port_guess` (no se leyó ningún protocolo, la tabla de puertos nombra uno: las filas marcadas `≈ port guess`), `none` (ninguno de los dos); relaciones y líneas; solo en la API hasta que la página tenga un campo para ello |
| Dirección | saliente (la abrió el dispositivo), entrante (la abrió el otro lado: solo líneas de conexión), no se sabe |
| Nombre consultado | `.example.org` (el nombre y todo lo que cuelga de él), `=example.org` (exactamente), cualquier otra cosa (contiene, sin distinguir mayúsculas) |
| País remoto | una parte del código de país (o del nombre del país cuando no se conoce código), sin distinguir mayúsculas; `!DE` (no) |
| ASN remoto | una parte de `AS15169 Google LLC`: el número (`15169`, `as15169`) o la organización; `!text` (no) |
| Nombre remoto | una parte del nombre DNS inverso, sin distinguir mayúsculas; `!text` (no) |

Un **filtro de nombre muestra solo consultas de nombres**: una fila de conexión no lleva ningún nombre consultado en la
base de datos, solo el que se une para mostrarlo.

**País, ASN y Nombre remoto** proceden de la caché de consultas de direcciones, no de una tabla. El servidor los comprueba
en las filas de cada porción, a partir de lo que la caché ya contiene: nunca espera una consulta ni pregunta a un
proveedor, y se mantiene dentro del mismo presupuesto que cualquier otro filtro. Por tanto:

* Una dirección que **todavía no se ha consultado** no coincide con ningún filtro de «contiene» (y sí con todos los
  filtros «no»). La línea de estado dice cuántos registros se omitieron por ese motivo («3 registros omitidos: sus
  direcciones todavía no se han consultado»); pueden coincidir una vez que se consulte la dirección. Una dirección local
  nunca se consulta y no se cuenta.
* Mostrar la página pide que las direcciones de las filas mostradas se consulten en segundo plano, como antes; el filtro
  en sí no.
* Desde la 4.9.0, una tarea en segundo plano pide además, cada 5 minutos, las direcciones exteriores más usadas en la
  última hora (como máximo 500, solo públicas, las que no estén recientes en la caché), así que la mayoría de las filas
  ya tienen su país, ASN y nombre cuando se abre la página. Usa la misma cola de consultas y los mismos ajustes que todo
  lo demás (*Ajustes → Captura → Inteligencia de red*; con el DNS inverso desactivado y sin base de datos GeoIP no hace
  nada) y nunca se ejecuta en la vía de captura.

**Cargando…** (4.9.0). Una celda de País remoto, ASN remoto o Nombre remoto cuya dirección todavía no tiene respuesta en
la caché dice *Cargando…*, no queda vacía: la dirección se entregó a la consulta en segundo plano cuando se leyó la
página, y la respuesta aparece en la siguiente lectura (**Actualizar**; **Actualización automática** vuelve a leer las
filas, sin su pregunta barata de «¿hay algo más nuevo?», mientras haya una celda cargando). Una dirección que se consultó
y no tiene respuesta (sin entrada en la base de datos, sin nombre inverso) muestra `–` y la nota *Consultado: sin
respuesta.* al apuntarla; nunca se queda en «Cargando…». Una dirección local muestra *dirección local*. La respuesta lleva
`ip_lookup: {geo, dns}` en una fila con una dirección remota pública (`false`: todavía sin respuesta; `true`:
consultada, también cuando no se encontró nada); una fila sin el campo (una entrada de la caché que no se pudo leer)
muestra `–`, nunca «Cargando…». El recuento de la línea de estado («registros omitidos») es otra cosa: cuenta las filas
que un filtro de país, ASN o nombre dejó fuera porque la caché *no tiene ningún valor* para la dirección, lo que incluye
una dirección que se consultó y no tiene ninguno.

Un filtro de dispositivo (nombre de host, nombre del dispositivo, dirección, dirección de hardware) es una parte del
texto, en mayúsculas o minúsculas; `=text` es exactamente ese texto. Un filtro de dispositivo escrito `!text` o
`!=text` («no este dispositivo») es el único que se aplica en el navegador, a las filas leídas. **Solo esto** y **Esto
no** de una celda de dispositivo usan las formas exactas (4.10.1).

Un valor erróneo (por ejemplo, `203.0.113.0/33`) se indica bajo el campo y no se envía nada.

## Registros perdidos

Cuando no se escribieron registros de conexión (la cola estaba llena, se alcanzó el límite de registros nuevos por
segundo, falló una escritura; vea [líneas de conexión](operations.md#líneas-de-conexión)), una línea bajo la línea de
estado lo dice en el intervalo de tiempo de la página, por ejemplo *No se escribieron 12 400 registros de conexión en
este intervalo, para todos los dispositivos (cola llena, límite de ritmo). La laguna más reciente terminó a las 12 Dec
22:11.* Las cifras son de toda la instalación, no de un dispositivo, y un filtro no las oculta (un registro perdido
podría haber coincidido). Cuando no se perdió nada, la línea no está. La respuesta lista como máximo 200 lagunas; si
llegó a ese número, la línea dice que el recuento es un mínimo. Las lagunas se leen en lotes de 1000 filas con un límite
de medio segundo; cuando se alcanza el límite, la respuesta lo dice (`lost_complete: false`, y la laguna que se estaba
sumando se marca `incomplete`): su recuento y el número de lagunas son entonces un mínimo. La línea viene con la lectura
completa de las filas; un registro perdido recién contado hace que la siguiente Actualización automática sea una lectura
completa. La captura y las alertas no se ven afectadas por un registro perdido.

## Leerlo rápido y sin riesgo

La página solo **lee** tres tablas indexadas por tiempo (las relaciones y los nombres por la última vez que se vieron,
las líneas de conexión por su inicio). Nunca ralentiza la captura: nada se ejecuta en un proceso de captura, en la vía de
flujos ni en el volcado de 30 segundos.

* Una búsqueda recorre las filas más nuevas en **porciones de 5000 filas** de una tabla y devuelve la conexión a la
  base de datos entre porción y porción. Un filtro sobre exactamente un dispositivo lee las líneas de ese dispositivo
  por su propio índice; los demás filtros de una línea (puertos, transporte, dirección, protocolo, fin, una dirección)
  se comprueban dentro de la porción, así que en una tabla grande un filtro que coincide con poco dice «Buscado hasta»
  antes en el tiempo que uno que coincide con mucho. Cuando la base de datos tiene una segunda conexión de lectura (lo
  predeterminado desde la 4.10.1), las porciones la usan.
* Una búsqueda tiene un **presupuesto** (40 porciones, 200 000 filas o 1,5 segundos; mejor estimación, por medir; los
  filtros de país, ASN y nombre inverso cuentan contra el mismo presupuesto). Cuando se agota, la página dice
  **«Buscado hasta 12 Dec 09:14.»** con **Buscar más atrás**, y nunca «no se encontró nada»: las filas más antiguas
  todavía no se han buscado. Una búsqueda que llega a la fila más antigua conservada dice **«Eso es todo lo
  conservado.»**
* **Actualizar** vuelve a leer. **Actualización automática** (desactivada, 5 s, 10 s, 30 s, 1 min, 5 min) pregunta primero
  si algo ha cambiado, lo que cuesta unas pocas consultas de índice, y solo lee cuando lo ha hecho: un registro más
  nuevo, un registro borrado (retención, un dispositivo borrado, borrado del historial de conexiones), un registro
  perdido contado, otros filtros, o un intervalo de tiempo cuyo inicio (o fin) móvil dejó atrás un registro, así que una
  fila que salió del intervalo nunca se queda en la página. Una línea de conexión que se escribió abierta y más tarde
  recibe su fin no cuenta como cambio: su duración aparece con el siguiente registro nuevo; tampoco una relación o un
  nombre vistos de nuevo con una hora más antigua que la del más nuevo (una subida retrasada de un agente). Se pausa
  mientras la pestaña del navegador está oculta, mientras escribe en un filtro, mientras hay un menú abierto y mientras
  se muestran registros antiguos. Una lectura que falla deja las últimas filas en la página, atenuadas, bajo un mensaje
  con su hora; nunca se muestra como una lista vacía. Una lectura sin respuesta tras 45 segundos (un portátil que se
  durmió, una VPN caída) se abandona igual (*No se puede contactar con el servidor*), así que la siguiente vuelta lee de nuevo.
  La marca nombra además quién pregunta (cuenta, rol y acceso a sitios), así que un cambio en su acceso siempre produce una
  lectura completa.
* Las filas se mueven: una relación vista de nuevo pasa arriba (una línea de conexión no: se queda en su inicio). Por eso
  **Buscar más atrás** puede perderse una fila que subió tras la primera lectura; la siguiente actualización la muestra
  arriba. No se guarda ninguna instantánea para usted.

## Exportar a CSV

**Exportar CSV**, en la barra de herramientas, descarga las filas de los filtros de la página (el mismo intervalo de
tiempo y los mismos filtros que la búsqueda, lo más reciente primero) como un archivo CSV, `denis-traffic.csv`. Se
ofrece a toda persona con sesión iniciada, nunca a un token de API y nunca por el canal del MSP. Las filas de sitios
que no puede leer no se escriben ni se cuentan. Mientras hay un filtro de dispositivo con `!`, el botón está
desactivado (4.10.1): ese filtro actúa solo en la página, así que el archivo contendría los dispositivos que deja
fuera.

* **Como máximo 50 000 líneas.** La exportación recorre las mismas porciones que la búsqueda, con un presupuesto mayor
  (400 porciones, 2 millones de filas o 30 segundos; mejor estimación, por medir) y una pausa mayor entre porciones,
  así que nunca retiene la base de datos mucho tiempo. Un archivo que no contiene todo lo que coincide termina con una
  línea de comentario que dice por qué: `# Incomplete: stopped at 50000 lines ...` o `# Incomplete: the search budget
  was spent; relations and names last seen before 2026-12-12T09:14:00Z, and connection lines started before it, were
  not searched ...` (una línea de conexión se sitúa por su inicio). Acote los filtros o el intervalo y exporte de
  nuevo. Los 30 segundos cuentan solo la lectura de la base de datos, no el tiempo que su navegador necesita para
  recibir el archivo (4.10.1); una transferencia de más de media hora termina con `# Incomplete: the transfer took too
  long ...`.
* Una relación o un nombre se sitúa por cuándo se **vio por última vez**. Lo que se vuelve a ver mientras se escribe
  el archivo, antes de que llegara su turno, pasa a un momento que la exportación ya ha dejado atrás y no está en el
  archivo; lo mismo vale para las páginas más antiguas de una búsqueda. Una nueva búsqueda o exportación lo muestra.
  Las líneas de conexión conservan su lugar, porque un inicio no cambia.
* Si la base de datos no se puede leer a medio camino, la descarga **falla** (el navegador muestra un error); nunca
  termina como un archivo más corto que parezca completo. Un fallo antes de la primera línea es una respuesta de error
  (`traffic_unavailable`).
* Las columnas son fijas y llevan nombres en inglés para los scripts (no su elección de columnas): `last_seen`, `record`,
  `device_id`, `device_hostname`, `device_name`, `device_ip`, `device_mac`, `direction`, `direction_basis`, `transport`,
  `protocol`, `port_guess`, `remote_port`, `remote_ip`, `remote_device_id`, `remote_country`, `remote_country_name`,
  `remote_asn`, `remote_as_org`, `looked_up_names`, `remote_name`, `resolver`, `first_seen`, `times_seen`, `bytes`,
  `packets`, `notes`, y (4.9.0, para una línea de conexión; vacías en las demás filas) `client_port`, `started_at`,
  `ended_at`, `end`. En una línea, `last_seen` y `first_seen` contienen su inicio y `record` es `line` (`conn` es una
  relación). Las horas son UTC (`2026-12-14T09:14:00Z`); las listas se separan con `;`. Una celda que una hoja de cálculo
  leería como fórmula empieza por `'`.
* Cada exportación se escribe dos veces en el registro de auditoría: `traffic.export.started` con los filtros antes de que
  salga la primera línea (si no se puede escribir esa entrada, no hay exportación) y `traffic.export` con los filtros, el
  número de líneas y si fue completa cuando termina. Una exportación que el navegador interrumpe, o que corta una
  detención de DENIS, solo tiene la primera entrada. Las filas nunca están en el registro.

## Registros que se guardan con una alerta

Desde la 4.10.0, una alerta que nombra a otro extremo conserva su propia copia de las líneas de conexión y los nombres
consultados en torno a su hora, mientras exista la alerta, se borre lo que se borre aquí:
[Las conexiones detrás de una alerta](alerting.md#las-conexiones-detrás-de-una-alerta). El cuadro de diálogo de la alerta
muestra esa copia, y su **Abrir en Tráfico** abre esta página con el dispositivo y la dirección rellenados y el intervalo
de tiempo **Todo lo conservado**.

## Privacidad

Los nombres consultados y las direcciones muestran lo que hace una persona. La página no muestra nombres de usuario. Lea
[DNS pasivo](passive-dns.md) antes de activarlo, y [Seguridad](security.md) para saber quién puede leer qué.

Lo que anota el registro de auditoría (se conserva para siempre, así que anota poco):

* Una búsqueda que **nombra un dispositivo, una dirección o un nombre** (un filtro de dispositivo, IP remota, Nombre
  consultado o Nombre remoto) escribe una entrada `traffic.search` con los filtros, **como máximo una vez por persona y
  conjunto de filtros por hora**: la Actualización automática, un intervalo de tiempo posterior, **Buscar más atrás** y
  la misma búsqueda un minuto después no la vuelven a escribir. Una búsqueda sin un filtro así (solo la hora, el tipo de
  registro, un puerto o puerto de origen, el transporte, la dirección, cómo terminó una línea, el país o el ASN) no se
  audita.
* Cada exportación escribe una entrada `traffic.export` (arriba).
* Ninguna de las dos entradas contiene una fila del resultado.

## La sección Tráfico de un dispositivo

La ventana grande de un dispositivo tiene su propia sección **Tráfico** para un solo dispositivo (vea
[Abrir un dispositivo](asset-management.md#abrir-un-dispositivo)). Muestra **Conexiones recientes**, los **Nombres
buscados**, los servicios de IA, la línea base y sus horas de actividad, una cosa bajo otra, a todo el ancho de la
ventana. A diferencia de esta página, se lee cuando la abre y cuando pulsa **Actualizar**; la **Actualización
automática** está desactivada hasta que la pulse (entonces lee cada 10 segundos) y vuelve a estar desactivada en cada
dispositivo. Esta página no cambia: su menú de Actualización automática funciona como se describe arriba.

En **Conexiones recientes**, la columna *Otro extremo* tiene tres líneas: la primera contiene la flecha de dirección, la
dirección, la bandera del país, la organización (por ejemplo, *Cloudflare, Inc.*) y el número de AS; debajo, los nombres
de la dirección, cada uno **una sola vez**, con una pequeña etiqueta: *rDNS* (el nombre que su propietario publica para
la dirección) o *consultado* (un nombre que este dispositivo preguntó al DNS y obtuvo esta dirección en la respuesta); un
nombre que es ambas cosas se muestra una vez con las dos etiquetas. La tercera línea contiene **Bloquear
esta conexión…** e *Iniciada por*. **Bloquear esta conexión…** abre el plan con el protocolo y el puerto de la fila
(4.11.0). Donde DENIS conoce un puerto pero no si es TCP o UDP, el plan dice que el puerto se omite y que se abarca
cualquier puerto hasta que usted elija uno de los dos. Las columnas de esta tabla tienen anchos ajustables, el mismo control que en esta página
(arrastre el borde derecho de un encabezado, doble clic para ajustar; se guardan para usted en este navegador).

## Datos de demostración

**Cargar datos de demostración** (Ajustes → Datos) rellena esta página **solo en una instalación sin dispositivos
reales** (su propio equipo de DENIS no cuenta como tal). En cuanto existe un dispositivo real, que es el estado normal de
una instalación que captura, la búsqueda y la exportación CSV dejan fuera las líneas, relaciones y nombres de los
dispositivos de demostración, como hacen los informes, la visión general de cumplimiento y el resumen diario; los
dispositivos y alertas de la demo siguen visibles en sus propias páginas. En una instalación solo con la demo, la página
muestra líneas de conexión, relaciones y nombres consultados de algunos dispositivos de demostración (portátiles, los
servidores de archivos y de ERP, una cámara, la impresora, el cortafuegos), repartidos en cinco días, con un túnel por
puerto (WireGuard en el 51820, contenido no visto) y por número de protocolo IP (ESP y GRE). Las filas tienen el aspecto
que escribe la 4.9.0 (sin puerto de origen, con dirección solo entre dos dispositivos). Las direcciones públicas son
rangos de documentación y los nombres terminan en `.example`: nunca se consultan; las direcciones privadas son las redes
inventadas propias de la demo (10.20.x.x y 10.30.x.x). De estas filas no se genera ninguna alerta (las alertas propias de
la demo vienen ya escritas, entre ellas un túnel por puerto y otro por número de protocolo IP, y una conexión abierta
desde fuera, y nunca se envían a un canal, un SIEM, syslog o un MSP). **Eliminar datos de demostración** las borra.

## No incluido en esta versión

Líneas de conexiones individuales vistas abiertas (una fila por conexión TCP con su puerto de origen exacto, quién la
cerró y «abierta desde fuera» confirmado): la página y la respuesta tienen los campos, y siguen vacíos hasta que la
captura las registre. Una línea de tramo de actividad tiene solo el puerto de origen de su primer paquete (vea arriba).
Faltan una columna de Duración y otra de Fin (el detalle del registro muestra ambas), un campo en la página para cómo
terminó una línea (la API tiene `end`) y para el protocolo por contenido (la API tiene `proto_name`), y las líneas de
conexión en la sección Tráfico propia de un dispositivo.

<!-- source-sha256: 40e3a2d1a11e5378259ba9c508b868f02e36bdcdbd9ad6390a6583925789c874 -->
