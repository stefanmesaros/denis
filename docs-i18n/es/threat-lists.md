# Listas de amenazas

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/threat-lists.md).*

Las listas de amenazas son listas de direcciones, redes, nombres de dominio y direcciones web que usted mismo añade, junto a
las fuentes de *Ajustes → Datos → Fuentes de listas de amenazas*, leídas de un archivo que pega o sube, de una
dirección web, de un servidor TAXII 2.1 o de un feed MISP. DENIS no trae ninguna lista y no descarga nada de una lista que
usted no haya creado. Las listas que añada son responsabilidad suya. Esta página describe lo que existe en esta versión: las
listas, sus límites y su API de ajustes, la pantalla donde se gestionan, los formatos y las reglas de descarga, las reglas de
detección que las usan, el bloqueo a partir de una lista y lo que cuesta.

## Listas, límites y la API de ajustes

**Una lista** tiene un nombre (de 1 a 60 caracteres, único sin distinguir mayúsculas), un origen, una acción y unos pocos
ajustes.

| Ajuste | Significado | Valor predeterminado |
|---|---|---|
| Origen | `paste`, `file`, `url`, `taxii` o `misp`: de dónde salen las entradas | ninguno, lo elige usted |
| Acción | `alert`; `prepare_block` (alertar y preparar un bloqueo que espera aprobación); `auto_block` (bloqueo automático, **Experimental**; desde la 4.7.0, elegirla requiere un administrador que pueda bloquear un nombre y la contraseña, vea más abajo) | `alert` |
| Intervalo de actualización | de 15 minutos a 30 días, para los orígenes que se descargan | diario |
| Límite de antigüedad | días tras los cuales una entrada que no vuelve a verse y no tiene caducidad propia deja de contar; 0 nunca | 30 |
| Tipos de entrada | cuáles de dirección, dominio y url puede contener la lista | todos |
| Columna CSV | para el formato `csv`: la columna que contiene las entradas, un nombre de cabecera o una posición desde 0 | la primera |
| Permitir dirección interna | la dirección de la que se descarga la lista puede estar dentro de su red | desactivado |
| Permitir http simple | la dirección de la que se descarga la lista puede ser `http` | desactivado |
| Una dirección HTTPS cuenta como su host | vea «Lo que un sensor puede ver» | desactivado |
| Un dominio simple también cubre lo que hay debajo | vea «Entradas» | desactivado |
| Puntuación | la puntuación de una alerta de la lista | 80 |

Desde la 4.7.0, elegir `auto_block` pide a la persona lo mismo que la elección automática de una regla: un administrador que
pueda actuar y tenga el permiso de bloquear un nombre, y la contraseña (`password` en la petición; `400 password_required`
sin ella). Lo mismo vale para un cambio de una lista que ya bloquea por sí sola que cambie lo que bloquea: su origen (tipo,
dirección, archivo, colección), cómo se lee (formato, columna CSV, tipos de entrada, las casillas) o volver a activarla, y
para volver a activar *Usar mis propias listas* mientras esté habilitada una lista así (todas las listas estaban
desactivadas, así que empieza a bloquear de nuevo). Su nombre, su puntuación, su intervalo o desactivarla no piden nada
más. En la consola, un cambio o un interruptor que necesite la contraseña la pide en un pequeño cuadro de diálogo. Las
entradas de una lista pegada o de archivo que bloquee por sí sola solo las envía un administrador que pueda bloquear un
nombre. La entrada de auditoría `threat_list.update` registra la acción antes y después.

### El periodo de prueba de una lista que bloquea por sí sola

Desde la 4.7.0, una lista puesta en `auto_block` pasa el mismo periodo de prueba que una regla puesta a responder
automáticamente. Durante la prueba la lista no bloquea nada por sí sola: cuando la automatización habría bloqueado un nombre
de la lista, DENIS anota lo que habría hecho (mediante qué conector, durante cuánto tiempo, o por qué no habría actuado),
como máximo una vez por bloqueo preparado y día, y el bloqueo preparado sigue esperando a una persona, como con
`prepare_block`. La prueba se supera tras al menos 7 días, al menos 3 registros «habría bloqueado» (los registros de un
dispositivo de un mismo día cuentan una vez), al menos un registro juzgado y al menos el 90 % de los juzgados correctos, y
ningún juicio de «dispositivo equivocado» en los últimos 7 días. Entonces un administrador que pueda actuar y tenga el
permiso de bloquear un nombre la activa de verdad con la contraseña y la frase escrita AUTOMATIC ENFORCEMENT, mientras la
aplicación de medidas, los dos interruptores de laboratorio y la automatización por reglas están activados. A partir de
entonces la lista bloquea por sí sola, detrás de todas las barreras de la automatización, lo que coincida a partir de ese
momento; un bloqueo preparado durante la prueba sigue esperando a una persona, también cuando el dispositivo vuelve a
coincidir con la lista después de que esta se activara (desde la 4.7.0 DENIS compara el momento en que se preparó el
bloqueo, no la última coincidencia; un bloqueo preparado en el mismo segundo en que se activó la lista también espera a una
persona). Una vez que una persona lo ha decidido, una coincidencia nueva prepara un bloqueo nuevo, que la lista aplica por
sí sola. Justo antes de la primera escritura, DENIS vuelve a leer la lista: una lista que entretanto se haya desactivado,
eliminado, puesto en otra acción o en un nuevo periodo de prueba no envía nada (desde la 4.7.0).

* **Qué inicia una nueva prueba:** elegir `auto_block`, y un cambio de lo que una lista así bloquea: su origen (tipo,
  dirección, archivo, colección), cómo se lee (formato, columna CSV, tipos de entrada, las casillas), desde la 4.7.0 un
  límite de antigüedad que conserve las entradas más tiempo (aumentado, o puesto a nunca) e introducir o sustituir su
  credencial (otra cuenta de un feed puede ver otras entradas; DENIS no puede distinguir una clave renovada de otra cuenta).
  Su nombre, puntuación, intervalo, un límite de antigüedad menor, quitar la credencial o desactivarla o volverla a activar
  conservan la prueba (o el estado activo). Elegir otra acción la termina.
* **Volver a una versión anterior mientras una lista está en prueba:** un DENIS más antiguo no conoce la prueba y bloquearía
  por sí solo cada coincidencia de una lista así. Por eso, desde la 4.7.0, el primer guardado que pone una lista en prueba
  eleva el mínimo de compatibilidad de la base de datos a 4.7.0 ([Operación](operations.md), «Rolling back V76»): la 4.6.x
  rechaza entonces la base de datos, y el actualizador integrado restaura la copia hecha antes de la actualización cuando
  vuelve atrás. Una lista activada (por una persona, o por la actualización) no lo eleva, y una base de datos sin ninguna
  lista en prueba conserva su mínimo. Para volver atrás sin restaurar, detenga DENIS y ejecute `denis secrets undo-v77`:
  devuelve a `prepare_block` cada lista que bloquea por sí sola (cada bloqueo espera a una persona) salvo que su prueba
  guardada se pueda leer y nombre un momento de activación (una lista en prueba, una sin texto de prueba y una cuyo texto no
  se puede leer vuelven todas), y baja el mínimo en una sola transacción.
* **Una lista sin prueba** (una escrita por una versión anterior de DENIS en la misma base de datos) no bloquea por sí sola;
  al guardarla empieza su prueba.
* **Las listas que bloqueaban por sí solas antes de la 4.7.0** siguen bloqueando por sí solas desde el principio, sin prueba:
  la actualización pone como activa cada lista puesta en `auto_block`, esté activada o desactivada, y actúa sobre cada
  coincidencia, también una que hubiera visto antes de la actualización, como antes. La consola dice «Bloquea por sí misma,
  como antes de DENIS 4.7.0.» Una lista puesta en `auto_block` después de la actualización, o un cambio de lo que bloquea una
  lista así, inicia una prueba como se ha dicho.
* **Liberar** un bloqueo hecho por una lista siempre es posible, pase lo que pase con su estado de prueba.

En la consola, la lista muestra su estado de prueba junto a la acción; **Prueba** abre los registros, donde se juzga cada uno
(correcto, no debería haber actuado, dispositivo equivocado) y, una vez superada la prueba, el formulario para activarla de
verdad. Aprobar o rechazar un bloqueo preparado de la lista no juzga un registro, a diferencia de lo que pasa con una regla.
La API: `GET /api/threat-lists/{id}/trial` y `POST /api/threat-lists/{id}/trial/go-live` ([API](api.md)); un
registro se juzga con `POST /api/nac/rule-trials/{id}/judge`. Los registros se conservan 90 días. Entradas de auditoría:
`nac.list_trial.would` (cada registro), `nac.rule_trial.judged` (con `list_id`) y `threat_list.trial.live`.

La acción se guarda y se muestra. Las reglas de detección crean la alerta y, para `prepare_block` y `auto_block`, ponen en
cola un bloqueo preparado (vea «Reglas» y «Qué hace un bloqueo de una lista»). El estado de la lista muestra cuándo se
descargó por última vez, el último error, cuántas entradas de cada tipo contiene y cuánta memoria usa el índice compilado.

La API da a cada lista un `state` con un `reason` y unas `next_actions` (4.5): `all_off` (el interruptor global está apagado;
siguiente acción `enable_lists`), `off` (`enable`), `fetching`, `problem` (`refresh` o `send_entries`, y `edit`),
`waiting_first_fetch` (`refresh`), `no_entries` (`send_entries`), `rule_off`, `rule_unknown` (4.10.1), `stale` y `working`. `rule_off` se dice en lugar
de `working` cuando no se ejecuta ninguna regla de detección que use los tipos de entrada de la lista: motivo
`rule_not_switched_on` para una regla que es nueva en esta versión y que nadie ha activado todavía (en una actualización las
tres reglas de listas llegan desactivadas), `rule_switched_off` para una desactivada; siguiente acción `open_rules`. Basta con
que se ejecute una regla (una lista de nombres y direcciones con la regla de direcciones activada no está en `rule_off`). `rule_unknown` (motivo `rules_unreadable`) se dice ahí cuando no se pudieron leer los ajustes
de las reglas, así que DENIS no puede saber si alguna regla usa la lista. `stale` se dice en lugar de `working` para una lista descargada cuya última descarga correcta tiene más de tres intervalos y
una hora (motivo `no_recent_success`, siguiente acción `refresh`); una lista pegada o subida nunca está obsoleta.

**Límites** (puede bajar el total, no puede subir ninguno): 100 listas; 500 000 entradas en una lista; 2 000 000 de entradas en
todas las listas; 64 MiB de texto de entradas en una lista; una descarga baja como máximo 32 MiB. Una escritura que
sobrepasaría un límite se rechaza entera y las entradas antiguas se quedan. Sobre memoria y velocidad vea «Qué cuesta».

**Credencial.** Una lista que la necesite (un token, una clave de API o `user:password`) guarda solo el *nombre* de un secreto
sellado, `threat_list.credential.<id>`. El secreto se sella como todo secreto de conector, se omite de una copia de seguridad
de forma predeterminada (el aviso de restauración lo vuelve a pedir), la API nunca lo devuelve y nunca se escribe en una línea
de registro ni en una entrada de auditoría. Lo fija un administrador en la consola, no con un token de API, y nunca por el
canal de gestión del MSP. La dirección de la que se descarga una lista se muestra sin su cadena de consulta, porque a menudo
hay un token ahí, y no puede contener un nombre de usuario ni una contraseña; por el canal de gestión del MSP, un segmento de
la ruta que parezca un token (largo, con letras mezcladas con cifras) se muestra además como `***`. Desde la 4.8.0 la fila de
la lista guarda la dirección sin su consulta ni su nombre de usuario; la dirección completa se sella como la credencial
(`threat_list.url.<id>`) y se omite de una copia hecha sin secretos: tras una restauración así, el aviso de restauración la
lista y la lista no se descarga, diciendo «enter the address again», hasta que la dirección se introduzca de nuevo (desde la
4.9.0; la 4.8.0 descargaba la dirección sin su consulta y fallaba). Tras volver a la 4.7.x sobre la misma base de datos, una
lista cuya dirección tenía una consulta descarga la dirección sin ella y falla en Estado hasta que se introduzca allí otra vez
la dirección. **Una credencial solo se envía por https**: una lista con una dirección `http` sin cifrar no puede tener una
(crearla con una, fijar una o una llamada «Cargar colecciones» con una se rechaza con una frase que lo dice, y una lista que
todavía tenga una de una versión anterior no se descarga hasta que la dirección sea https o se quite la credencial). Antes de
la 4.5.0, la credencial de una lista con la casilla «permitir http simple» se enviaba por http sin cifrar. La dirección de un
servidor TAXII o de un feed MISP (no de un evento `.json` exportado) no tiene parte de consulta, porque las peticiones
siguientes se construyen a partir de ella sin la consulta: ponga una clave en el campo de la credencial.

**Entradas.** Cada entrada se guarda en una única forma canónica, así que lo mismo escrito de dos formas es una sola entrada:

* *Dirección y red*: `203.0.113.9`, `198.51.100.0/24`, `2001:db8::/48`. Los bits de equipo de una red se ponen a cero, `/32` y
  `/128` son direcciones únicas, una dirección IPv4 mapeada es la dirección IPv4, `/0` se rechaza, una red más ancha que un
  `/8` (IPv4) o un `/16` (IPv6) se rechaza como «demasiado amplia» (una línea mala cubriría una gran parte de internet), y
  también las direcciones sin especificar, de bucle local, multidifusión y difusión.
* *Dominio*: en minúsculas, sin punto final, los nombres internacionales en Punycode (`bücher.de` es `xn--bcher-kva.de`).
  `*.example.com` y `.example.com` significan el nombre y todo lo que hay debajo; un nombre simple significa solo el nombre,
  salvo que la lista marque «un dominio simple también cubre lo que hay debajo». Un nombre listado a la vez simple y con `*.`
  es una sola entrada que cubre lo que hay debajo, llegue antes cualquiera de los dos, tanto en una actualización como en una
  descarga incremental. Una sola etiqueta (`com`) y un sufijo público (`co.uk`) se rechazan, para que una línea mala no pueda
  coincidir con todos los nombres. La correspondencia de nombres internacionales está simplificada (sin la tabla UTS 46
  completa): los nombres que no sabe convertir se rechazan o se conservan como se escribieron, nunca se hacen coincidir como
  otro nombre.
* *Dirección web*: solo `http` y `https`. El host en minúsculas, se quitan el puerto predeterminado y el fragmento, se quitan
  el nombre de usuario y la contraseña, la ruta se normaliza y se quita la barra final. Sin consulta, una entrada cubre su ruta
  y todo lo que hay debajo; con consulta, solo esa consulta exacta.

Las entradas que se puedan rechazar se cuentan por motivo, nunca se descartan en silencio.

**Lo que un sensor puede ver.** Un sensor ve el nombre de una respuesta DNS, el nombre de servidor de una conexión TLS cuando
no está oculto, y el host y la ruta de una petición HTTP sin cifrar. No puede ver la ruta de una petición HTTPS. Por eso una
dirección web `https` no coincide con nada, y la lista muestra cuántas contiene. Marcar «una dirección HTTPS cuenta como su
host» hace que el host de una entrada así sea un nombre exacto (o una dirección).

**Comparación.** Las listas habilitadas se compilan en un único índice de solo lectura que se sustituye entero cuando se
reconstruye, así que una consulta nunca ve una lista a medio construir. Un nombre coincide en los límites de las etiquetas
(`notevil.com` nunca coincide con `evil.com`); gana la entrada más específica y, con el mismo nombre, la lista que se creó
primero.

**API de ajustes.** Vea [la página de la API](api.md): `GET/PUT /api/threat-lists` (los interruptores, los límites y
cada lista), `POST /api/threat-lists`, `GET/PUT/DELETE /api/threat-lists/{id}` y
`PUT/DELETE /api/threat-lists/{id}/credential`, `POST /api/threat-lists/{id}/test` y `.../refresh` (vea «Actualizar y
envejecer»), `POST /api/threat-lists/{id}/entries` (vea «Listas pegadas y subidas») y `POST /api/threat-lists/collections` (vea
«Elegir colecciones TAXII»). Son del administrador, lecturas incluidas; un token de API no llega a ninguna; crear o cambiar una
lista, y toda credencial, se rechazan por el canal de gestión del MSP.

## Formatos

Todo formato se lee del mismo modo: la lista se comprueba contra sus límites, cada entrada se conserva como la dio la lista
(recortada, desarmada, acotada) y se entrega al normalizador, y lo que no se puede usar se **cuenta por motivo** y se muestra
tras una descarga («12 líneas: no es una dirección, red, nombre ni URL»). Una línea mala nunca hace fallar la lista. Una lista
que no se puede leer en su conjunto (no es el JSON que necesita el formato, está cortada a medias, anidada demasiado, por
encima del límite de tamaño) falla, y el conjunto anterior sigue en uso.

Límites que se aplican a todos los formatos (la consola puede bajarlos por lista, nunca subirlos):

| Límite | Valor |
|---|---|
| Tamaño de descarga o de archivo (tras descomprimir) | 32 MiB |
| Entradas por lista | 500 000 (las demás se descartan y la lista se marca como cortada) |
| Un valor | 4 KiB |
| Una línea de texto | 8 KiB (las líneas más largas se saltan sin leerlas) |
| Anidamiento JSON | 16 niveles |
| Columnas CSV examinadas | 64 |
| Páginas TAXII por descarga | 100 |
| Eventos MISP por descarga | 1000, cada uno de 5 MiB como máximo |

El texto debe ser UTF-8; una línea que no lo sea se salta. Una marca de orden de bytes y los finales de línea de Windows no
son problema.

### Texto sin formato

Una entrada por línea. Se admiten: una dirección IPv4 o IPv6, una red en notación CIDR (`203.0.113.0/24`), un nombre DNS, una URL con esquema (`http`, `https`) o sin él (`bad.example/path`, leída como `http`), `address:port` y `name:port` (se descarta el puerto),
`*.example.com` y `.example.com` (el nombre y todo lo que hay debajo), y líneas de archivo hosts (`0.0.0.0 bad.example`, se toma
cada nombre después de la dirección; `localhost` y similares se saltan). Las formas desarmadas se leen como la real:
`hxxp://`, `hxxps://`, `evil[.]example`, `evil(.)example`, `evil[dot]example`, `[:]`, `[://]`.

Las líneas de comentario empiezan por `#`, `;` o `//`; un ` # note` o ` ; note` después de una entrada se corta. De una línea
corriente solo se usa el primer elemento. Se saltan y se cuentan: las líneas demasiado largas o que no sean UTF-8, los nombres
de una sola palabra (`localhost`, hashes), las direcciones no válidas (`999.1.1.1`) y otros esquemas de URL (`ftp:`, `javascript:`, `file:`).

### CSV y otros textos delimitados

Elija la columna que contiene el indicador por el **nombre de la cabecera** (con mayúsculas o minúsculas) o por **posición**
(desde 0); opcionalmente una columna para una etiqueta y otra para una hora de caducidad (RFC 3339 como
`2030-01-01T00:00:00Z`, `2030-01-01 10:00:00`, o segundos Unix). El delimitador (coma, tabulador, punto y coma, barra vertical)
se detecta salvo que lo fije. La fila de cabecera se detecta cuando elige por nombre, o cuando la celda de la primera fila no
es un indicador; también puede decir si hay una o no. Una cabecera escrita como comentario justo encima de los datos
(`# first_seen,dst_ip,...`, como hacen algunos feeds públicos) se entiende cuando elige por nombre. Puede restringir la lista a
un solo tipo (entonces se saltan todos los valores de otros tipos).

Los campos pueden ir entre comillas (`"a,b"`, `""` para una comilla). Un registro es una línea: no se admite un campo entre
comillas que pase de un salto de línea. Las celdas son texto, nunca se evalúan: una celda que empiece por `=` o `@` es solo un
valor que no es un indicador y se salta. Las filas con muy pocas columnas se saltan y se cuentan.

### STIX 2.1

Un paquete (`{"type":"bundle","objects":[...]}`), los `objects` de una respuesta TAXII, o una matriz de objetos. Solo se usan los
objetos `indicator`, y solo los indicadores de red. El patrón lo lee un pequeño lector que conoce:

* `[ipv4-addr:value = '198.51.100.1']`, también con una red (`'198.51.100.0/24'`) o `ISSUBSET '...'`,
* `ipv6-addr:value`, `domain-name:value`, `url:value`,
* `IN ('a.example','b.example')`,
* `OR` entre comparaciones dentro de un corchete o entre expresiones entre corchetes. Una rama que sea otra cosa (un hash de
  archivo) se cuenta y se conservan las ramas legibles.

Los patrones que el lector no puede leer **se saltan y se cuentan, nunca se adivinan**: `AND` y `FOLLOWEDBY` (una combinación no
es por sí sola un indicador), `NOT`, `!=`, `LIKE`, `MATCHES`, paréntesis, calificadores de tiempo (`START ... STOP`), hashes de
archivo, procesos, claves del registro y valores que no encajan con su tipo. También se saltan y se cuentan: los indicadores
`revoked`, los obsoletos (`x_mitre_deprecated`, `deprecated` en verdadero o la etiqueta `deprecated`), un `pattern_type` distinto
de `stix` (Snort, YARA, ...), los caducados (`valid_until` en el pasado) y, si fija un mínimo, los de `confidence` menor (los
indicadores sin ella se conservan). Se llevan consigo `valid_from`, `valid_until`, `modified`, `confidence`, `name` y el
identificador del objeto.

### TAXII 2.1

Indique la dirección de descubrimiento (`https://taxii.example/taxii2/`) o directamente la raíz de la API, y opcionalmente la
colección (identificador o título; si el servidor tiene exactamente una colección legible, se usa esa). DENIS pregunta con
`Accept: application/taxii+json;version=2.1`, sigue `more` / `next` página a página y envía `added_after` después de la primera
descarga completa, para que solo bajen los objetos nuevos. Una colección mayor que una descarga (100 páginas, 32 MiB o 120 s)
se carga por partes: lo que leyó una descarga se guarda, la respuesta y el registro del trabajo dicen que la lista está **solo
parcialmente cargada**, y la siguiente descarga continúa después de la última página leída (`added_after` de esa página), hasta
que se lee la colección entera. Una descarga cortada así sin una fecha desde la que continuar no cambia nada y dice por qué. Se
detiene en cuanto se alcanza el límite de entradas en lugar de leer las páginas restantes. Credenciales: básica, token de
portador o una cabecera de clave de API. Se envían solo al host que usted indicó; una raíz de API en otro host se consulta sin
ellas.

### Feed MISP

Dos disposiciones. La **disposición de feed** es `manifest.json` más un `<uuid>.json` por evento (indique la dirección del
manifiesto o de su carpeta); los eventos se leen del más nuevo al más antiguo, y una descarga posterior lee solo los eventos
cambiados desde la última. Una descarga lee como máximo los 1000 eventos más recientes: un feed que liste más se guarda con
esos, la respuesta y el registro del trabajo dicen que está **solo parcialmente cargado**, y las descargas posteriores leen los
eventos cambiados desde el más reciente leído (los eventos más antiguos no se leen, como con el límite de entradas). La
**exportación de un solo evento o atributo** se lee directamente: `{"Event":{...}}`, `{"response":[{"Event":...}]}`,
`{"Attribute":[...]}`, `{"response":{"Attribute":[...]}}` o una matriz simple de atributos. Un solo elemento del documento (un
envoltorio de evento en una matriz simple, por ejemplo) puede contener como máximo 200 000 atributos, objetos y eventos
anidados; un documento que lo supere se rechaza («a MISP event holds more nested elements than the limit») y, en un feed, ese
archivo de evento cuenta como uno que no se pudo leer.

Tipos de atributo usados: `ip-src`, `ip-dst`, `domain`, `hostname`, `url`, y los compuestos `ip-src|port`, `ip-dst|port`,
`hostname|port` por su primera parte, y `domain|ip` por las dos partes (el nombre y la dirección). Se incluyen los atributos que
están dentro de objetos de evento. Solo se usan los atributos con `to_ids` activado salvo que usted lo desactive para la lista;
los atributos eliminados se saltan. Los demás tipos (hashes, correo, ...) se cuentan como «tipo de atributo no admitido». El
`timestamp` del atributo se guarda para el límite de antigüedad. La búsqueda REST de MISP, OpenIOC, los archivos de zona RPZ,
las reglas de Suricata/Snort y los hashes no se leen en esta versión.

## Listas pegadas y subidas

Una lista con el origen `paste` o `file` no tiene dirección: un administrador envía sus entradas, como texto pegado en la
consola o un archivo elegido en el equipo (`POST /api/threat-lists/{id}/entries`, el cuerpo de la petición es el texto o el
archivo; el `path` de una lista `file` es solo el nombre que muestra la consola, DENIS no lee ningún archivo de la máquina). Las
entradas pasan por el lector del formato elegido (`?format=`, de forma predeterminada el de la propia lista: `auto` detecta texto
sin formato, STIX o MISP; una lista CSV usa su `csv_column`), el normalizador, los tipos de entrada y el límite de antigüedad de
la lista, y después la misma escritura en una sola transacción y el mismo intercambio de índice que una actualización.
`?mode=replace` (el predeterminado) convierte el cuerpo en la lista entera, `?mode=add` añade a lo que la lista tiene, `?column=`
nombra la columna CSV solo para esta llamada, `?dry_run=true` lee y cuenta y no cambia nada. Los límites son los de una lista
descargada: 32 MiB por cuerpo (`413` por encima), 500 000 entradas en una lista, 2 000 000 en todas las listas. Un cuerpo que no
se pueda leer, que no tenga ninguna entrada utilizable o que sobrepasaría un límite no cambia nada: las entradas antiguas se
quedan, la respuesta dice por qué (`ok: false`) y la lista muestra el error. Como máximo diez llamadas manuales (probar,
actualizar, entradas, colecciones) por minuto. La entrada de auditoría (`threat_list.entries`) contiene el identificador de la
lista, el modo, el tamaño, sí o no y los recuentos, nunca un byte del contenido. Solo se acepta un cuerpo sin formulario (`415`
para `multipart`): la consola envía el propio archivo.

## Elegir colecciones TAXII

`POST /api/threat-lists/collections` pregunta a un servidor TAXII 2.1 qué colecciones tiene, para el botón «Cargar colecciones».
El cuerpo es `{"url", "credential"?, "allow_http"?, "allow_internal"?}`; la respuesta lista `id`, `title`, `description` y si la
cuenta puede leerla. No se guarda nada (ni lista, ni ajuste, ni secreto), la dirección y la credencial no están en ninguna
respuesta ni entrada de auditoría, y la llamada usa el mismo descargador y las mismas reglas de direcciones que una lista, con
las dos casillas dadas para esta llamada. La consola añade después cada colección marcada como una lista propia, con la
credencial sellada una vez por lista.

## Usar la pantalla

*Ajustes → Datos → Fuentes de listas de amenazas*, debajo de las fuentes integradas (abuse.ch, Spamhaus, Tor), el
grupo **Sus propias listas**. Solo administradores; un editor o un lector ven en su lugar una nota breve.

**La parte superior.** *Usar mis propias listas* es el interruptor de todas sus listas (apagado: no se compara ni se descarga
nada, las listas y sus entradas se quedan). Debajo, una línea dice lo que cuesta el interruptor: la memoria en uso en este
momento, tomada de la tabla de comparación (`index.memory_bytes`), y las cifras medidas de «Qué cuesta» más abajo. Luego *{n} de
{max} entradas usadas* respecto al techo, una barra, la memoria para la comparación y cuántas de las 100 listas existen. Una nota
dice que una lista solo hace algo cuando una regla de detección la usa, con un botón a la página Reglas, donde las reglas de
listas esperan, desactivadas, hasta que usted las active.

**La tabla.** Una fila por lista: *Nombre* (con su dirección sin la consulta, o el identificador de la colección), *Fuente*,
*Estado* (*Funciona*, *Desactivado*, *Descargando ahora*, *Esperando la primera descarga*, *Aún no hay entradas*, *Problema en la
última descarga* con el error breve, *No se usa: la regla de detección de esta lista está desactivada* con un botón a la página
Reglas, o *Ninguna descarga correcta desde hace mucho tiempo*; la casilla *Activado* a su lado activa y desactiva la lista),
*Última descarga*, *Entradas* (por tipo; las direcciones `https` se cuentan porque un sensor no puede comparar su ruta), *Acción*
(*Solo alertar*, *Alertar y preparar un bloqueo*, *Bloqueo automático* con la marca Experimental), *Próxima descarga* y *Memoria*
(la parte de la tabla que ocupa la lista, una estimación). Una pantalla estrecha muestra cada lista como una tarjeta. Botones por
lista:

* **Probar** descarga y lee la lista y muestra lo que conservaría y lo que saltaría, por tipo y por motivo, con unas pocas
  muestras sin partes de consulta. No cambia nada. Para una lista pegada o subida abre el cuadro de entradas, cuyo *Probar (no
  cambiar nada)* hace lo mismo con el texto o el archivo que usted dé.
* **Actualizar ahora** descarga de inmediato (dirección web, TAXII, MISP). **Enviar entradas** (listas pegadas y subidas)
  sustituye las entradas o añade a ellas.
* **Editar** cambia todo salvo el tipo de origen. La dirección y la credencial son de solo escritura: el cuadro muestra la
  dirección sin su consulta y nunca la credencial; *Conservar la credencial guardada* es el valor predeterminado, *Quitar* y
  *Usuario y contraseña* / *Clave o token* la cambian. Una credencial pertenece a un servidor: cuando una edición apunta la lista
  a otro servidor (otro esquema, host o puerto en la dirección) u otro tipo de origen, la credencial guardada se elimina y la
  lista se desactiva (`credential_cleared: true` en la respuesta); introduzca la credencial del nuevo servidor y vuelva a activar
  la lista. Un cambio de la dirección, del tipo, de la colección, del formato, de la columna CSV, de los tipos de entrada o de las
  dos opciones de lectura hace que la lista toque de inmediato y que su siguiente descarga sea completa, sin validadores ni cursor
  (`source_changed: true`); cuando cambia el origen en sí (dirección, tipo o colección), se eliminan las entradas del origen
  antiguo.
* **Eliminar** pregunta primero y dice qué desaparece: la lista, sus entradas y su credencial.

**Añadir lista.** Elija de dónde salen las entradas:

* *Dirección web*: la dirección de un archivo, opcionalmente con usuario y contraseña o una clave; el formato (detectado, texto sin
  formato, CSV con la columna, STIX, MISP).
* *Servidor TAXII 2.1*: la dirección del servidor, opcionalmente el inicio de sesión, y después **Cargar colecciones**. Las
  colecciones del servidor aparecen con una casilla cada una (*Marcar todas*; una que la cuenta no puede leer aparece en gris);
  cada colección marcada se convierte en una lista propia, llamada *nombre del servidor – título de la colección*. Si el servidor
  no quiere listar sus colecciones, se puede escribir un identificador de colección.
* *Feed MISP*: la dirección del feed o de un evento exportado, opcionalmente la clave.
* *Texto pegado* y *Archivo subido*: las entradas; si no se puede leer nada de ellas, la lista no se crea.

Para toda lista: el nombre; qué entradas puede contener (direcciones y redes, nombres de dominio, direcciones web); **qué hace una
coincidencia** (*Solo alertar*, el predeterminado; *Alertar y preparar un bloqueo*, que espera aprobación; *Bloqueo automático*,
Experimental, con una advertencia, desactivado salvo que se elija); cada cuánto descargar (de 15 minutos a 30 días); el límite de
antigüedad en días; **Permitir una dirección dentro de mi propia red** (desactivado, y el cuadro dice por qué: DENIS rechaza las
direcciones que llevan a su propia red para que no se pueda usar la dirección de una lista para hacer que DENIS llegue a sus otros
dispositivos; actívelo solo para un servidor que usted ejecute dentro, como un servidor MISP); **Permitir http simple**
(desactivado, con la advertencia de que una lista descargada sin cifrar se puede cambiar por el camino). En *Más opciones*: un
dominio simple también cubre todo lo que hay debajo, y una dirección https cuenta como su host. Junto a cada interruptor, una
línea gris dice lo que cuesta; las cifras vienen de «Qué cuesta» y de los números en vivo de la API, la pantalla no estima
ninguna. Las alertas vienen de las reglas de listas en la página Reglas; lo que hace un bloqueo preparado se describe en «Qué hace
un bloqueo de una lista».

## Qué hace un bloqueo de una lista (4.5, Experimental)

Una lista cuya acción es *Alertar y preparar un bloqueo* convierte cada entrada coincidente en **un bloqueo
preparado** en *Esperando su aprobación* (Responder; como máximo 50 en espera, y desde la 4.10.1 como máximo 10 para
un mismo dispositivo; se cierran tras los días habituales sin aprobación). Nunca se ejecuta por sí solo: usted lo
abre, lee el plan y da su contraseña.

* Un **nombre** listado: *Bloquear dominio* en el cortafuegos o router que pueda bloquear por nombre (FortiGate, Palo Alto,
  MikroTik; UniFi y Omada no pueden, vea [Medidas de aplicación](enforcement.md)). Es un bloqueo **para toda la red**: todos los
  dispositivos detrás de ese equipo, no solo el dispositivo que visitó el nombre. Cuando ningún equipo puede bloquear el nombre, el
  bloqueo preparado son las **direcciones** a las que se resuelve, como un bloqueo de conexión desde el dispositivo que preguntó,
  etiquetado **solo direcciones, pueden cambiar**, con cuántos otros nombres vio el DNS pasivo en las mismas direcciones; el plan
  lleva las advertencias que usted marca.
* Una **dirección HTTP sin cifrar** listada: un bloqueo de nombre con la ruta, solo en equipos con un objeto URL (PAN-OS), solo
  para HTTP. No se prepara nada cuando no existe ninguno. Una dirección HTTPS con ruta no coincide con nada y no bloquea nada: el
  sitio se puede bloquear por su nombre.
* Una **dirección** listada: el bloqueo de conexión existente desde el dispositivo hacia ella.
* DENIS nunca prepara un bloqueo de un nombre que protege (sus propios puntos de conexión, los resolutores públicos, el nombre
  propio del conector, sus nombres protegidos).

Una lista puesta en *Bloqueo automático* aplica por sí sola un bloqueo de **nombre**, **Experimental y desactivado de
forma predeterminada**: solo mientras la aplicación automática de medidas está activada con los dos interruptores de
laboratorio, en un equipo que ofrezca el bloqueo por nombre, durante un tiempo limitado, dentro del límite por hora de
acciones automáticas, como máximo una vez por nombre y día, y nunca cuando el plan tiene una advertencia o un rechazo
(por tanto, nunca el recurso a las direcciones). Cada uno se audita (`nac.automation.lists.run`) y se anuncia con un
enlace para deshacer. Un motivo que puede pasar (el cortafuegos no responde, el límite por hora está agotado) se
vuelve a intentar hasta cinco veces, cada vez tras una espera más larga (4.10.1). Cuando DENIS desiste, escribe
`nac.automation.lists.skipped` en el registro de auditoría y envía un mensaje, y el bloqueo preparado queda para una
persona. Un bloqueo que DENIS envió pero no pudo confirmar en el equipo tampoco cierra el bloqueo preparado (4.11.0):
queda para una persona, la automatización no vuelve a actuar por él, y se cierra cuando la acción se confirma.

## Descarga segura

Toda lista que se descarga por la red pasa por un único descargador con reglas fijas:

* **https** salvo que marque http simple para esa lista (la consola avisa: un feed sin autenticar y sin cifrar puede alterarse por
  el camino). Ningún otro esquema; ninguna credencial dentro de la dirección.
* El nombre se resuelve una vez y DENIS se conecta a la dirección que comprobó, así que no se puede apuntar un nombre a una
  dirección interna entre la comprobación y la conexión. Las direcciones de bucle local, de enlace local (incluida la dirección de
  metadatos de la nube), privadas, multidifusión, sin especificar, reservadas, compartidas (NAT de operador) y locales únicas se
  rechazan, también cuando se escriben como IPv6 mapeada de IPv4 o NAT64 / 6to4, **salvo que marque «dirección interna» para esa
  lista** (un servidor MISP dentro de su red es un caso real). Si un nombre tiene varias direcciones y una se rechaza, se rechaza
  el nombre.
* Como máximo 3 redirecciones, cada destino comprobado de nuevo, nunca de https a http. Una credencial se envía solo al host con
  el que se configuró la lista, no a un destino de redirección, y solo por https.
* Una resolución de nombre tarda como máximo el plazo de conexión y nunca pasa del límite de tiempo total de la descarga.
* Un límite de tiempo total (120 s) y un límite de tamaño que se aplica mientras llega la respuesta; una respuesta comprimida
  (gzip) se limita tras descomprimirla, así que una «bomba zip» se detiene en el límite.
* La siguiente descarga pregunta «¿ha cambiado?» (`ETag`, `Last-Modified`) y una respuesta 304 deja la lista como está.
* Las credenciales nunca se imprimen, se registran ni se ponen en un mensaje de error o en una entrada de auditoría; los mensajes
  de error llevan una clase (`refused`, `timed out`, `server answered HTTP 503`) y nunca la dirección ni su cadena de consulta.
* No se usa ningún proxy del entorno para las descargas de listas, porque desviaría la conexión de la dirección que se comprobó.

## Actualizar y envejecer

**La programación.** DENIS mira las listas una vez por minuto (una mirada local; la red solo se toca para una lista a la que le
toca). A una lista que se descarga de la red le toca cuando ha pasado su intervalo de actualización desde el último intento; cada
lista se desplaza un desfase fijo de hasta el 5 por ciento de su intervalo, para que las listas con el mismo intervalo no se
descarguen todas en el mismo minuto. Tras una descarga fallida la espera es de 15 minutos, se duplica con cada fallo siguiente y
nunca supera el intervalo. Solo se ejecuta una descarga de una lista a la vez. En un par de alta disponibilidad solo descarga el
líder; el otro nodo no ejecuta nada, y un nodo que toma el relevo construye primero el índice de comparación a partir de las
entradas guardadas y después continúa. Una lista que usted haya desactivado, o todas las listas desactivadas, no se descarga. La
dirección, la credencial y la dirección interna o el http simple permitidos vienen solo de los ajustes propios de la lista.

**Una actualización.** DENIS descarga la lista, la lee según su formato (`auto` mira los primeros bytes: STIX, MISP o texto sin
formato; una lista TAXII se lee con el cliente TAXII y una lista MISP con el lector de feeds MISP, o como una exportación cuando la
dirección termina en un archivo `.json` distinto de `manifest.json`), normaliza cada entrada, conserva los tipos de entrada que la
lista permite, descarta lo que ha envejecido, corta la lista en 500 000 entradas y escribe el conjunto entero en **una sola
transacción**. El índice de comparación se reconstruye fuera del camino crítico y se sustituye entero. Registra la hora, el tamaño
y los validadores (`ETag`, `Last-Modified`). Una lista CSV se lee de su `csv_column` (un nombre de cabecera o una posición desde 0;
vacío: la primera columna). Una credencial `user:password` se envía como autenticación básica, cualquier otra como token de
portador; para una lista MISP la clave se envía como la cabecera `Authorization` de MISP. Una lista con el origen `paste` o `file`
no se descarga: sus entradas se envían (sección siguiente).

**Cuando algo va mal, el conjunto antiguo se queda.** Una descarga fallida, una respuesta que no se puede leer, un origen que no
da ninguna entrada válida, una descarga que se detiene en un límite de páginas, tiempo o tamaño sin nada desde lo que continuar (un
servidor TAXII que no da fecha; vea «TAXII 2.1» para el que sí la da), un conjunto que sobrepasaría un límite (100 listas, 500 000
en una lista, el techo total sobre todas las listas, 64 MiB de texto de entradas): no se cambia nada, la lista se sigue usando y la
lista registra un error breve, por ejemplo `fetch: server answered HTTP 503`, `fetch: timed out`, `parse: no valid entries` o
`limit: ...`. El error nunca contiene la dirección, una cadena de consulta ni la credencial. La lista muestra cuándo funcionó por
última vez (`last_ok_at`), el último error y cuándo le vuelve a tocar (`next_fetch_at`).

**Orígenes sin cambios.** La siguiente descarga de un solo archivo pregunta «¿ha cambiado desde este `ETag` /
`Last-Modified`?». Si la respuesta es «no», las entradas se quedan y, como siguen listadas, cuentan como vistas de
nuevo, así que un feed que no cambia nunca envejece. Una lista TAXII pide solo lo añadido después del cursor de su
última descarga completa; un feed MISP lee solo los eventos cambiados desde su última descarga completa. Estas
descargas incrementales **añaden**: una entrada que el origen marca como retirada (STIX `revoked`, MISP `deleted`)
sale de la lista con la siguiente descarga (desde la 4.10.1); una que el origen quitó sin decir nada sale por su
propio `valid_until` o, cuando no tiene, por el límite de antigüedad. (Fije un límite de antigüedad en esas listas.)
Desde la 4.10.1 DENIS lee un origen así desde el principio tres veces dentro del límite de antigüedad, de modo que una
entrada que el origen sigue listando no envejece; de un feed MISP son los 1000 eventos más recientes.

**El punto desde el que continuar.** El cursor que envía un origen (la fecha `X-TAXII-Date-Added-Last` de TAXII, la hora del evento
MISP más reciente) se comprueba antes de conservarlo: debe ser una hora válida (para TAXII `YYYY-MM-DDTHH:MM:SS[.fraction]Z`), no
más de un día por delante del reloj del servidor y no anterior al que ya se conserva. En otro caso se queda el cursor anterior, lo
leído se guarda como siempre y el estado de la lista dice «the source sent a point to continue from that is not usable ... the
previous point was kept»: la siguiente descarga vuelve a leer desde el punto antiguo, así que un origen roto o equivocado no puede
aparcar las descargas posteriores en el futuro.

**Envejecimiento.** Una entrada tiene una caducidad del origen (`valid_until` de STIX) o cuenta hasta que haya pasado su límite de
antigüedad desde que se vio por última vez. «Vista por última vez» es la última descarga que la listó (una respuesta 200 o una de
«no modificado» por igual); la hora propia del origen (un `modified` de STIX, el `timestamp` de un atributo MISP) se conserva como
cuándo se vio la entrada por primera vez, así que un indicador antiguo que un feed aún lista no envejece mientras esté listado. El
límite de antigüedad predeterminado es de 30 días, 0 nunca. El límite de antigüedad es para listas que se descargan; las entradas
de una lista `paste` o `file`, que ninguna descarga vuelve a ver, solo salen de ella por su propia caducidad o cuando la lista se
sustituye o se vacía. Las entradas que han envejecido no las guarda una actualización, se dejan fuera del índice de comparación y
las elimina el mismo trabajo una vez por hora.

**Probar, sin cambiar nada.** `POST /api/threat-lists/{id}/test` descarga y lee la lista exactamente como lo hace una
actualización, con una descarga acotada (como máximo 10 páginas TAXII o los 50 eventos MISP más recientes), y muestra cuántas
entradas de cada tipo conservaría, cuántas saltó y por qué, y unas pocas entradas de muestra (una dirección web se muestra sin su
consulta ni su nombre de usuario). No escribe nada: ni entrada, ni estado, ni validador, ni cursor.
`POST /api/threat-lists/{id}/refresh` ejecuta una actualización de inmediato. Las dos son del administrador, como máximo diez
descargas manuales por minuto en total, una descarga de una lista a la vez y acotadas por los límites del descargador (120 s,
32 MiB). Cada una se escribe en el registro de auditoría (`threat_list.test`, `threat_list.refresh`) con el identificador de la
lista, sí o no y los recuentos, nunca una dirección, una entrada ni una credencial; cuando la respuesta se rinde de esperar tras
180 s (`424`), la entrada dice `timed_out: true` (la descarga aún puede terminar en segundo plano y cambiar la lista). En un par de
alta disponibilidad, una actualización y el guardado de entradas se rechazan con `409` en el nodo que no es el activo; una prueba
se ejecuta en cualquiera. Una actualización de una lista (o de todas las listas) que esté desactivada no descarga nada y lo dice.
Para un servidor TAXII, la dirección se lee primero como documento de descubrimiento y como raíz de la API solo cuando ese paso dice
que no es un documento de descubrimiento; un error posterior a ese paso se muestra tal cual.

## Reglas

Tres reglas de detección juzgan sus listas. Son nuevas en la 4.5, así que en una instalación que existiera antes llegan
**desactivadas** y llevan la marca *Nuevo en 4.5.0* (ninguna está recomendada); nunca se silencian ni se pausan, y no tienen nada
que hacer hasta que exista una lista. Son independientes de `threat_list_match` y `dns_threat_domain`, que siguen juzgando las
listas que vienen con el producto y el archivo `--threat-list`, sin cambios. Cada alerta nombra la lista, la entrada coincidente, el
dispositivo y la evidencia. Los detalles, las puntuaciones y los falsos positivos están en
[Reglas de detección](detection-rules.md).

| Regla | Juzga | Evidencia que lleva una alerta |
|---|---|---|
| `threat_list_domain` | el nombre de una consulta DNS y su último destino CNAME; más adelante también el nombre de un servidor TLS y el host de una petición HTTP sin cifrar | la lista, la entrada y si coincidió «y lo que hay debajo», el nombre preguntado, si llegó a través de un CNAME, qué respondió, el resolutor, la hora |
| `threat_list_url` | una dirección HTTP sin cifrar: host y prefijo de ruta, o una ruta con su consulta exacta | la lista, la dirección listada (nunca la visitada), el servidor |
| `threat_list_address` | la dirección externa de cada ventana de flujos | la lista, el rango listado y si es una sola dirección (`match_kind` `exact` o `range`), la instantánea de la conexión (abajo), los bytes; la pista cuando la hay |

* **Un nombre coincide en los límites de las etiquetas**, primero la entrada más específica y, con el mismo nombre, la lista creada
  primero. Un CNAME que lleve a un nombre listado cuenta y la alerta lo dice. Un nombre que solo es una palabra más larga
  (`notevil.com`) nunca coincide.
* **Lo que no se puede ver.** Solo DNS sin cifrar: DNS sobre HTTPS o TLS, y un resolutor en un enlace que DENIS no captura, ocultan
  el nombre. Una dirección web `https` no coincide con nada, porque la ruta de una petición HTTPS es invisible; su host puede
  compararse como nombre.
* **Una alerta por dispositivo y entrada cada seis horas.** No se aprende nada: las reglas juzgan desde la primera vez que se ve,
  también durante el periodo de aprendizaje. Las seis horas empiezan solo una vez construida la alerta: un dispositivo que no se
  pueda leer en un momento dado se vuelve a juzgar la siguiente vez que se le vea.
* **La acción de la lista** decide qué más pasa. `alert`: nada. `prepare_block` y `auto_block` (Experimental, desactivado de forma
  predeterminada): la regla además pone en cola un bloqueo preparado, uno por lista y entrada y como máximo 50 en espera, para que
  una lista envenenada no pueda inundar la cola. La cola la lee el paso de bloqueo (abajo), que convierte una propuesta en un bloqueo
  preparado solo una vez que su alerta se ha guardado como generada: una coincidencia cuya alerta descartó una excepción, que se
  conservó como coincidencia de prueba o por debajo de la puntuación mínima propia de la regla, o cuya inserción falló, no prepara
  nada. Una propuesta espera a su alerta durante como máximo dos minutos. Una excepción añadida después de la alerta también impide
  que se prepare el bloqueo. La alerta dice en `response` si existe un camino (`offered`, y `path`: `name` o `addresses`). El bloqueo
  automático (solo para una lista cuya prueba se superó, o que ya bloqueaba por sí sola antes de la actualización a la 4.7.0, vea
  «El periodo de prueba de una lista que bloquea por sí sola»; una lista en prueba solo anota lo que habría bloqueado) intenta como
  máximo tres bloqueos preparados por pasada; un nombre que la automatización ya bloqueó en el último día, y los bloqueos preparados
  de una pasada que ha alcanzado el límite por hora, no gastan esos intentos.
* **Por cliente.** Las reglas leen las listas de su propia instalación (en un servidor con inquilinos, de su propio inquilino) y
  ninguna otra.
* **Los nombres de servidor y las peticiones HTTP sin cifrar** se juzgan también donde su captura está activada: vea
  [Leer nombres de servidor y direcciones web](#leer-nombres-de-servidor-y-direcciones-web-opcional).

### Usar una lista en sus propias reglas

Además de las tres reglas anteriores, se puede usar una lista en una regla que escriba usted (Reglas, **+ Nueva regla**, **Regla con
varias condiciones**): la condición **La dirección con la que se habla está en una lista** (para reglas sobre el tráfico hacia
internet) o **El nombre consultado está en una lista** (para reglas sobre consultas). Las listas se eligen por nombre entre las que
usted añadió; la regla guarda sus identificadores. Se combina con las demás condiciones (un grupo de dispositivos, una hora del día,
un puerto), así que *las cámaras no pueden hablar con una dirección de «Acme ISAC» fuera del horario de oficina* es una sola regla.
La consulta es la que usan las reglas anteriores y cuesta lo mismo: ninguna asignación por registro. Una lista que usted elimine o
desactive ya no puede coincidir, y la regla lo dice en el editor y en la página Reglas (vea
[Reglas de detección](detection-rules.md#custom_rule-sus-reglas-con-varias-condiciones)). Una regla que escriba usted no
prepara un bloqueo; solo lo hace la acción de la lista, a través de las reglas anteriores.

### Listas de su MSP

Un MSP puede enviarle la **definición** de una lista (de dónde se descarga, cómo se lee, qué hace una coincidencia, cada cuánto),
nunca entradas ni nunca una credencial. Llega como una lista gestionada marcada *Enviada por <MSP>*, **desactivada**, solo si usted
permitió a su MSP enviar (el ajuste para las reglas, desactivado de forma predeterminada; con *Preguntarme* la lista espera como una
oferta en la parte superior de esta página). Puede activarla y desactivarla, fijar la credencial que necesite (a mano, solo en esta
instalación), actualizarla y eliminarla, pero no cambiar su origen. El MSP puede retirarla. Detalles:
[Gestión de MSP](msp-management.md#enviar-listas-de-amenazas-a-los-clientes).

### La pista de flujo a nombre

Un flujo solo lleva direcciones, así que un flujo nunca puede coincidir con un nombre. Para ayudar a leer una alerta, DENIS guarda en
memoria, por dispositivo, las direcciones con las que le respondieron por DNS, y para qué nombres, durante diez minutos (cinco minutos más cinco de gracia; el tiempo de vida propio de la respuesta no se usa aquí). Está acotado: como máximo
128 direcciones por dispositivo y 50 000 en total (un mapa lleno rechaza entradas nuevas y las cuenta), no se escribe nada en la base
de datos y un reinicio lo vacía.

* Solo **añade palabras a una alerta** que generó una coincidencia de nombre o una dirección listada, y dice que es una
  **estimación**. Nunca genera una alerta ni prepara un bloqueo por sí solo.
* Cuenta los **otros nombres** para los que el mismo dispositivo recibió esa dirección. Una dirección de una red de contenido
  compartida por muchos nombres es un indicio débil: la alerta muestra el recuento para que no bloquee una dirección que usan otros
  nombres.
* Cuando el dispositivo se conecta después a una dirección respondida para un nombre listado, se anota; la alerta de
  `threat_list_address` para esa dirección dice «este dispositivo preguntó por *nombre* (lista *L*) y después se conectó a
  *dirección*». Una alerta guardada no se modifica más tarde, y la alerta del nombre se genera cuando se juzga la consulta, antes de sus
  flujos, así que en una alerta de nombre la conexión solo aparece si una ventana anterior ya la mostró.
* Con el DNS pasivo desactivado no hay pista; la alerta no menciona ningún nombre.

## Lo que un sensor puede y no puede ver

Una lista puede contener direcciones, redes, nombres y URL, pero un sensor solo ve lo que cruza la interfaz en la que captura. Las
direcciones y redes se comparan con los flujos. Los nombres se comparan allí donde DENIS los lee, de tres formas:

| Cómo ve el sensor un nombre | Qué lee | Qué no ve |
|---|---|---|
| Una consulta DNS (DNS pasivo, [su propio interruptor](passive-dns.md)) | el nombre preguntado, el último CNAME, las respuestas, el dispositivo y el resolutor | DNS sobre HTTPS y sobre TLS, respuestas que un dispositivo tenía en caché, consultas que nunca cruzan el sensor |
| El nombre de servidor TLS (SNI), interruptor *Nombres de servidor y direcciones web* | el nombre que un dispositivo presenta en el primer paquete de una conexión cifrada, en claro | el nombre bajo Encrypted Client Hello (solo va en claro el nombre exterior del proveedor), QUIC y HTTP/3, un hello cuyo nombre de servidor quede más allá del primer segmento TCP (no hay reensamblado), conexiones a una dirección sin nombre, nada de dentro de la conexión |
| Una petición HTTP sin cifrar, el mismo interruptor | el host y la ruta de la **primera** petición de una conexión, en los puertos 80, 8000, 8008, 8080, 8081 y 8888 | la cadena de consulta (se corta al leerla), las cookies, `Authorization` y cualquier otra cabecera (nunca se leen), el cuerpo, las peticiones posteriores de una conexión persistente, HTTP en otros puertos |

**Un sensor no puede ver la ruta de una petición HTTPS.** Por tanto, una entrada URL con ruta coincide solo con HTTP sin cifrar; para
HTTPS solo se comparan la dirección y el nombre (el SNI, y el nombre de una consulta DNS). Una dirección web `https` no coincide con
nada; una lista puede marcar «una dirección HTTPS cuenta como su host» para comparar su host. Las conexiones IPv6 todavía no se leen en
busca de nombres de servidor (el DNS pasivo sí). Que un nombre coincida dice que un dispositivo lo consultó o lo contactó, no que el
contenido fuera malo.

### Leer nombres de servidor y direcciones web (opcional)

Desactivado de forma predeterminada; lo activa un administrador **por recolector**, como el DNS pasivo: *Ajustes -> Captura -> Interfaz
de red -> Avanzado -> Nombres de servidor y direcciones web* para la captura propia de esta consola (surte efecto de inmediato, se
guarda), `--capture-names` para un agente remoto (el ajuste de la consola no se envía a un agente; el agente decide por sí mismo). Solo
hace algo con la captura amplia de flujos (`--flows`, una interfaz espejo), y solo mientras al menos una lista contenga nombres (si no,
un nombre no se compara con nada y se descarta).

**Qué se guarda: nada.** El sensor lee un nombre, lo compara con sus listas y lo olvida. No hay ninguna tabla de nombres, ninguna
retención que fijar ni ningún botón de «borrar todo», porque no hay nada que borrar (desde la 4.5.0 con una excepción acotada, solo en
memoria: vea [Pruebas de la conexión](#pruebas-de-la-conexión-450)); es una decisión, no una omisión: los nombres dicen lo que hacen las
personas que están detrás de un dispositivo (vea la nota sobre datos personales en [DNS pasivo](passive-dns.md)), y las listas solo
necesitan saber si un nombre está en ellas. Lo que queda de una **coincidencia** es la alerta: la entrada listada, la lista, el nombre
(o, para una coincidencia HTTP sin cifrar, la dirección *listada* y el host, nunca la ruta visitada y nunca una consulta), el
dispositivo, la dirección del servidor y la hora. Vive tanto como las alertas (la retención general) y se borra con ellas. Un nombre que
no está en ninguna lista nunca se escribe en ningún sitio: ni en la base de datos, ni en una línea de registro, ni en el registro de
auditoría. Mientras viaja se mantiene solo en memoria: en un recolector durante una ventana de captura (10 segundos), en un agente remoto
además mientras no se pueda llegar al maestro (como máximo 20 000 registros, los más antiguos se descartan y se cuentan) y en el maestro
durante el tiempo que tarda en juzgar el informe.

**Qué se lee, exactamente.**

* *TLS:* la extensión `server_name` de un ClientHello que quede por completo dentro del primer segmento del hello; solo nombres de host
  (los demás tipos de nombre se saltan), solo letras, cifras, `-`, `_` y puntos, como máximo 253 bytes, al menos dos etiquetas y nunca
  una dirección disfrazada. Las mayúsculas, un punto final y los nombres internacionales (Punycode, como van por la línea) se normalizan
  cuando se compara el nombre, exactamente como las entradas de las listas.
* *HTTP sin cifrar:* la línea de petición (`GET`, `HEAD`, `POST`, `PUT`, `DELETE`, `OPTIONS`, `PATCH`; HTTP/1.0 o 1.1) y la cabecera
  `Host` dentro de los primeros 2048 bytes de la primera carga útil; un destino absoluto (un cliente que habla con un proxy) nombra su
  propio host. **La cadena de consulta y el fragmento se cortan de inmediato**, así que un token de una URL nunca se guarda; un
  administrador de la consola puede marcar *Conservar también en memoria la cadena de consulta de una solicitud HTTP sin cifrar para la
  comparación* para las entradas de lista que nombran una consulta exacta, y entonces se mantiene solo en memoria, para la comparación, y
  no está en la alerta. Un agente nunca envía una consulta, y un maestro corta cualquiera que reciba. No se lee una ruta de más de 512
  bytes. **`Authorization`, `Cookie`, `Set-Cookie` y cualquier otra cabecera nunca se interpretan**: el analizador solo busca el final de
  cada línea y `Host`.
* Un nombre que se vuelve a ver para el mismo dispositivo en 30 segundos no se notifica otra vez; una ventana contiene como máximo 4096
  nombres distintos (los demás se cuentan, no se guardan); un informe contiene como máximo 10 000.

**En la línea.** Una lista nueva y opcional `names` del informe del agente (`kind` `tls_name` o `http`, nombre, ruta para `http`, cliente,
dirección y puerto del servidor, recuento, ventana): ausente en los informes de agentes compilados antes de la 4.5 y no se envía cuando
está vacía, y un maestro compilado antes de ella ignora el campo. El maestro comprueba cada registro (un nombre que no sea un host
verosímil se descarta, la ruta se corta en `?` y `#`, un registro TLS no tiene ruta, los nombres se pasan a minúsculas) y lo entrega al
mismo comparador que una consulta.

**Lo que cuesta** está en la sección siguiente («Captura de nombres»), medido, y se muestra junto al interruptor.

## Pruebas de la conexión (4.5.0)

Las alertas de direcciones de las listas (`threat_list_match` para las listas incluidas y el archivo `--threat-list`,
`threat_list_address` para sus propias listas) llevan una sección **Evidencia de conexión** en el cuadro de la alerta, construida solo a
partir de lo que la alerta guardó (`raw_details.connection`, vea la [API](api.md#cambios-desde-la-40)), así que una alerta antigua se lee
igual más tarde:

* **Conexión**: el dispositivo y su dirección, la dirección remota, el puerto de servicio y el protocolo, los bytes enviados y recibidos en
  esa ventana de 10 segundos (como los ve el dispositivo), el total de paquetes (las dos direcciones juntas), la ventana y el agente (o la
  captura propia de este servidor) que la vio. No se registra en esta versión, y así se dice: el puerto de origen, los paquetes por
  dirección, el primer y el último paquete dentro de la ventana, si se completó un establecimiento de conexión TCP y la interfaz de captura.
  (El tiempo de vida de DNS y la cadena CNAME se registran desde la 4.10.0 con el propio nombre, vea [DNS pasivo](passive-dns.md#tiempo-de-vida-y-cadena-cname).)
* **Dominio o servicio**: cada nombre con su fuente. *SNI TLS observado* y *Host HTTP observado* son nombres que la captura de nombres leyó
  en una conexión de este dispositivo a esta dirección. *Correlacionado por DNS (inferido)* es un nombre para el que a este dispositivo le
  dieron la dirección mediante DNS pasivo: una inferencia, nunca «el dispositivo visitó este sitio»; cuando varios nombres apuntan a la
  dirección (habitual en las redes de contenido) se conservan todos y la sección dice que es ambiguo. *Desconocido* cuando no se vio nada,
  con por qué puede ser (la captura de nombres o el DNS pasivo están desactivados, Encrypted Client Hello, DNS sobre HTTPS o TLS). El
  propietario de una dirección es su red de alojamiento, no necesariamente el sitio web.
* **Lista de amenazas**: la lista, el tipo de coincidencia (dirección exacta, una red listada en su conjunto o un sistema autónomo listado
  en su conjunto, con su número de AS) y la entrada.
* **Actividad relacionada**: lo que DENIS registró entre el dispositivo y la dirección y qué otros dispositivos la contactaron (los mismos
  datos que *Investigar*). Un contacto visto en una sola ventana puede no conservarse allí; la instantánea sí.
* **Desconocido solo desde la red**: qué programa hizo la conexión (eso necesita software en el dispositivo) y qué sitio web estaba abierto
  (una dirección sirve muchos sitios; los nombres cifrados son invisibles).

**Qué se mantiene para ello, y cuándo.** Mientras esté cargada una lista de amenazas incluida o una de sus listas con direcciones, el
maestro conserva en memoria durante 15 minutos, por dispositivo y dirección, los nombres de servidor que llegan de la captura de nombres
(como máximo 3 por pareja y 8192 parejas, unos 2 MB; una tabla llena rechaza parejas nuevas y las cuenta). Nada de ello se guarda por sí
solo, se registra ni se muestra: un nombre se copia en una alerta solo cuando una de estas dos reglas genera una para esa misma
dirección, y entonces vive tanto como la alerta. Sin ninguna lista así cargada no se conserva nada, y con la captura de nombres desactivada
no llega nada. Los nombres DNS vienen de la etiqueta en memoria propia del DNS pasivo (los tres últimos nombres por dispositivo y
dirección), como hacía antes `names`.

## Qué cuesta

Medido con la prueba de rendimiento de `src/threat_lists/bench.rs` (`cargo test --release --lib -- --ignored --nocapture
threat_lists::bench`), en una máquina y con nombres sintéticos; sus cifras serán distintas.

Compilación de publicación, Apple M1 Pro, un hilo, nombres sintéticos de tres etiquetas, la mitad de ellos entradas «y lo que hay
debajo»; se comprobó que cada consulta respondiera como se construyó.

| | 500 000 nombres | 2 000 000 de nombres |
|---|---|---|
| Añadir las entradas al constructor | 162 ms | 564 ms |
| Compilar la tabla | 17 ms | 79 ms |
| Memoria que se queda (tablas) | 12 MiB (25,2 bytes por entrada) | 48 MiB (25,2 bytes por entrada) |
| Crecimiento del proceso mientras construye | 46 MiB | 216 MiB |
| Consulta de un nombre listado | 103 ns | 140 ns |
| Consulta de un nombre bajo un nombre listado | 130 ns | 219 ns |
| Consulta de un nombre que no está listado | 143 ns | 172 ns |

500 000 redes: construidas en 125 ms, una consulta tarda unos 3 ns en direcciones aleatorias (el 3 por ciento de ellas listadas). 200 000
direcciones HTTP sin cifrar: construidas en 174 ms, una consulta, incluida la normalización de la petición, tarda unos 1,2 microsegundos.
La construcción ocurre fuera del camino crítico y el índice nuevo se sustituye entero. El coste de leer las entradas de la base de datos y
de analizar los feeds no está en estas cifras; lo que cuesta a un sensor la captura de nombres está en «Captura de nombres» más abajo.

### Captura de nombres (nombres de servidor TLS y peticiones HTTP sin cifrar)

Medido con `cargo test --release --test names_seen_hot_path -- --ignored --nocapture` (`tests/names_seen_hot_path.rs`) en el mismo Apple M1
Pro, a través del camino de análisis real (`parse_frame_into`) con la captura apagada y encendida, 400 000 tramas de cada tipo; tramas
sintéticas, así que sus cifras serán distintas. La tabla se genera a partir de las constantes que la consola muestra junto al interruptor
(una prueba falla cuando difiere).

<!-- names-cost:begin -->
| Qué | Coste (Apple M1 Pro, un hilo, compilación de publicación) |
|---|---|
| Un paquete que no lleva ningún nombre (el análisis de una trama tarda unos 50 ns) | unos 5 ns más |
| Leer el nombre de servidor de un hello TLS, el nombre ya visto en los últimos 30 s | unos 55 ns más (la huella JA3 que ya se tomaba cuesta unos 1,7 microsegundos) |
| Leer el host y la ruta de una petición HTTP sin cifrar, el nombre ya visto en los últimos 30 s | unos 190 ns más |
| Memoria mientras hay una ventana abierta | como máximo 4 MB por recolector (4096 registros de 900 bytes como máximo), 16 KB para el filtro de nombres recientes |
| Disco | ninguno |
<!-- names-cost:end -->

Las mediciones en bruto, en nanosegundos por paquete con la captura apagada y encendida: un paquete sin nombre (datos de aplicación TLS,
una respuesta HTTP, binario en el puerto 80, mayúsculas en el puerto 8080) 49,7 y 54,2; una petición HTTP cuyo nombre se vio en los últimos
30 s 48,5 y 239,1; un ClientHello TLS cuyo nombre se vio en los últimos 30 s 1717 y 1773 (la huella JA3 es la parte mayor y ya se tomaba
antes). Los analizadores solos: el nombre de servidor de un hello de 0,7 KB y de 1,3 KB, 32 ns; una petición HTTP, 95 ns, también con 80
cabeceras de relleno (el bucle de cabeceras está acotado a 24 líneas y a los primeros 2048 bytes); 1,4 KB de bytes aleatorios, 1,6 ns
(TLS) y 3,8 ns (HTTP), porque decide el primer byte. Un nombre nuevo asigna memoria una vez (el nombre propio y, para HTTP, la ruta) y
toma el bloqueo del filtro de nombres recientes; eso es una vez por dispositivo, nombre y 30 segundos, no por paquete.

* **Ninguna asignación por paquete.** `tests/names_seen_hot_path.rs` cuenta las asignaciones con un asignador que las cuenta: 120 000
  tramas sin nombre (con la captura apagada y encendida, incluida la opción de consulta), 50 000 repeticiones de una petición y 600
  entradas hostiles y típicas (cada prefijo y mutación de un hello y de una petición) por los dos analizadores no asignan nada. `fuzz/`
  tiene los objetivos `tls_client_hello_sni` y `http_request_line` (sin pánico, un nombre verosímil dentro de la entrada, sin `#`, sin
  consulta salvo que se pida, y el resultado reescrito en una petición o un hello nuevos se lee como él mismo).
* **Memoria acotada.** Una ventana contiene como máximo 4096 claves distintas (dispositivo, tipo, nombre, ruta); las demás se cuentan
  (`dropped` en `GET /api/interfaces/capture-names`), nunca se encolan. Un agente remoto almacena como máximo 20 000 registros mientras el
  maestro no está (los más antiguos se descartan y se cuentan) y envía como máximo 5000 por informe; el maestro acepta como máximo 10 000
  por informe. El filtro de nombres recientes son 1024 ranuras de 16 bytes.
* **Pérdidas de captura.** En el entorno de compilación no hay captura en vivo, así que no se midió el efecto sobre los contadores de
  pérdidas de una interfaz cargada; lo que se mide es el tiempo añadido por paquete anterior (unos 5 ns donde el análisis tarda unos 50 ns,
  nada en el núcleo ni en la lectura del hilo de captura) y las pruebas de avalancha de `tests/flood_resilience.rs`, que ejecutan el camino
  entero de la trama con la captura activada (todos los bits). Vigile `capture_dropped` en la página Estado después de activarlo en un
  enlace cargado, y desactívelo si se mueve.

### Lo que cuestan las reglas

Medido con `cargo test --release --lib list_rules_cost -- --ignored --nocapture` (`src/detect/tests/list_rules.rs`) en el mismo Apple M1 Pro,
en el sitio de referencia de 1000 dispositivos, con una lista de 50 000 nombres y 50 000 redes, la peor de 20 ventanas:

| Regla | Ventana | Tiempo por ventana |
|---|---|---|
| `threat_list_domain`, con la pista activada | 5000 registros DNS, dos respuestas cada uno | 1,4 ms |
| `threat_list_address` | 20 000 flujos | 0,7 ms |

* **No se asigna nada por registro.** `tests/threat_list_hot_path.rs` cuenta las asignaciones con un asignador que las cuenta: 800 000
  consultas (listadas, bajo un nombre listado, no listadas, IPv4, IPv6, dirección web) no asignan nada, las asignaciones de una ventana no
  dependen de su número de registros, y 10 000 nombres distintos no listados cuestan unas pocas docenas (el crecimiento de la memorización
  por ventana). Una ventana sin ninguna lista que contenga nombres, o con la regla desactivada, cuesta una lectura de contador de
  referencias.
* **El mapa de pistas** es la única memoria que añaden las reglas: como máximo 50 000 direcciones respondidas (128 por dispositivo),
  declaradas a 160 bytes cada una, así que como máximo unos 8 MB, nada en disco. Solo se rellena mientras una lista contiene nombres y el
  DNS pasivo está activado; es el coste que figura junto al interruptor del DNS pasivo.
* Las reglas son baratas (presupuesto de 1 ms por ventana) y nunca se pausan; Estado informa, como para toda regla, de una ventana que
  supera cuatro veces su presupuesto en tres de seis ventanas. La asignación del mapa de pistas se suma al techo del estado de las reglas
  nuevas (`list_rules::STATE_ALLOWANCE_BYTES`).

<!-- source-sha256: 015fbfb6ffd712609183c3cb5dc32b77c9a3d740cc1cba13a4d91099f06da3f7 -->
