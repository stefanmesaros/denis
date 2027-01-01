# Gestión de activos

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/asset-management.md).*

DENIS guarda dos clases de información sobre un dispositivo, separadas a propósito:

* **Descubierta**: lo que muestra la red (MAC, IP, nombres de host, puertos, huellas). Se actualiza sola.
* **Introducida**: lo que usted sabe (nombre, responsable, número de serie…). DENIS **nunca la sobrescribe**, por muchas
  veces que se vuelva a escanear el dispositivo.

Cuando discrepan, *prevalece su valor*: un tipo de dispositivo o un sistema operativo corregidos se usan en la lista, la
puntuación de riesgo, las exportaciones y los informes (la suposición original sigue visible como «Discovery guessed…»).

## Abrir un dispositivo

Una sola regla: **un clic en un dispositivo abre la ventana grande del dispositivo**, se muestre donde se muestre (las
listas Dispositivos y Dispositivos OT, Principales exposiciones en el Panel, un enlace en una alerta, un incidente, un
hallazgo o el mapa). La ventana muestra todo sobre el dispositivo en cinco secciones a la izquierda (Resumen, Alertas e
incidentes, Red, Tráfico, Historial), con el nombre del dispositivo, las insignias y la barra de acciones encima.
**Evidencia** (por qué DENIS cree que el dispositivo es lo que es, puertos abiertos, huella) y **Fuentes** (qué
recolectores lo vieron, registros de directorio, gestión de dispositivos y escáner) son dos tarjetas al final de Resumen,
cada una con un resumen de una línea; están abiertas, y puede cerrar una pulsando su encabezado. Las direcciones
`#device/<id>/evidence` y `#device/<id>/sources` abren Resumen y llevan esa tarjeta a la vista. Escape, la **×** o el
botón Atrás del navegador la cierran.

* **Cómo se disponen las tarjetas.** En Resumen, Alertas e incidentes y Red, las tarjetas se colocan en dos columnas (una
  columna cuando la ventana tiene menos de unos 870 píxeles de ancho). Cada tarjeta va a la columna que hasta ese momento
  es más corta, así que una tarjeta corta nunca deja un hueco en blanco junto a una alta. El orden de las tarjetas es el
  mismo en todos los dispositivos: primero si es un problema (Prioridad, después Información del dispositivo, los motivos,
  Hallazgos), después el detalle y después los ajustes del dispositivo. Las tarjetas se colocan cuando se muestra una
  sección, una vez más cuando ha terminado de leerse y cuando se cambia el tamaño de la ventana; no se mueven cuando se
  actualiza una sección, cuando abre o cierra una tarjeta, ni mientras trabaja en una. La tarjeta **Alertas** es una sola
  tarjeta de ancho completo, porque cada alerta es una frase. **Tráfico** es una columna de tarjetas de ancho completo.
* **Tráfico y Red: la actualización automática está desactivada.** Estas dos secciones se leen al abrirlas y de nuevo
  cuando pulsa **Actualizar** (la línea de al lado indica cuándo se leyó, «Leído a las …»). En Red, **Actualizar** lee
  todas las tarjetas de la sección, incluida *Habla en esta red con*. Pulse **Actualización automática: Desactivado** para
  abrir el mismo menú que en la página Tráfico (Desactivado, 5 s, 10 s, 30 s, 1 min, 5 min); la sección se lee de
  inmediato y después de nuevo un intervalo después de que haya terminado cada lectura. Elija otro intervalo para
  cambiarlo, o **Desactivado** para detenerla. Mientras está desactivada, no se lee nada de la sección en segundo plano; se
  espera a una lectura aún pendiente (las lecturas nunca se solapan; una sin respuesta tras 45 segundos se abandona y la
  tarjeta dice *No se puede contactar con el servidor*), y no se lee nada mientras la pestaña del navegador está oculta,
  mientras se muestra otra sección o después de cerrada la ventana. La elección pertenece a la ventana abierta, una sola
  elección para ambas secciones (un temporizador, el que lee la sección que usted ve): vuelve a estar desactivada para
  cada dispositivo (también tras **Anterior** o **Siguiente**) y cuando se cierra la ventana. Mientras está activada, una
  tarjeta bajo el puntero o con texto seleccionado se deja como está hasta que usted se aparta. La tabla de **Conexiones
  recientes** conserva su orden, su insignia y «Mostrar más» cuando la sección se vuelve a leer. La cabecera, las
  insignias y la banda sobre las secciones (lo que está en vigor en el dispositivo) se siguen poniendo al día cada 10
  segundos, se muestre la sección que se muestre.
* **El icono al principio de una fila** (Dispositivos, Dispositivos OT y cada línea de Principales exposiciones) abre y
  cierra la **barra lateral rápida**: un resumen estrecho junto a la lista (prioridad, las alertas más recientes, los
  hallazgos abiertos, dónde está conectado el dispositivo, datos clave y la barra de acciones). El icono aparece pulsado
  mientras su barra lateral está abierta; púlselo de nuevo, o pulse Escape, para cerrarla. El icono de otra fila mueve la
  barra lateral a ese dispositivo. Un clic en una fila (no en el icono) abre en su lugar la ventana grande, y la barra
  lateral se cierra. La barra lateral también se cierra cuando sale de la página o cuando la fila sale de la lista (un
  filtro). No tiene dirección.
* **Mayús** con un clic en una fila (o Mayús+Intro en su nombre) hace lo mismo que el icono.
* **En un teléfono** (640 píxeles de ancho o menos) el icono no se muestra y no hay barra lateral rápida: un toque abre la
  ventana grande a pantalla completa.
* **La dirección.** Una ventana abierta tiene una dirección, `#device/<id>` o `#device/<id>/<section>`, donde la sección
  es `overview`, `activity` (Alertas e incidentes), `network`, `traffic`, `evidence`, `history` o `sources`. Sin sección,
  o con un nombre que DENIS no conoce, se abre en Resumen. Abrir una dirección, o recargar la página en ella, abre la
  ventana. Al cerrarla vuelve a la página de la que venía.
* **Anterior y siguiente.** Cuando la ventana se abrió desde una lista, **Anterior** y **Siguiente** (teclas **K** y
  **J**) muestran el dispositivo anterior y el posterior en esa lista, tal como estaba ordenada y filtrada cuando abrió la
  ventana, con su posición («3 of 40»). No dan la vuelta en los extremos. Una ventana abierta desde un enlace de una
  alerta, o desde una dirección pegada, no tiene lista ni esos botones.
* **Las acciones poco usadas están en Más.** La barra de acciones muestra **Editar dispositivo**, **Marcar como conocido**
  (cuando el dispositivo requiere revisión), **Responder…** y **Excepciones y línea base**. En **Más**: *Este es el mismo
  dispositivo que…*, las marcas y divisiones de una dirección de hardware usada por más de un dispositivo, *Desvincular* y
  **Eliminar**. Cuáles de ellas ve depende de su rol; una persona que no puede cambiar nada no ve ninguna. En la barra
  lateral rápida **Excepciones y línea base** también está en **Más**.
* La primera vez que se abre la ventana grande en un navegador, una línea bajo su cabecera explica el icono; **Entendido**
  la quita para siempre en ese navegador.

**Qué fue una conexión.** En la sección **Tráfico**, la lista *Conexiones recientes* (antes de la 4.8.0 *Destinos
recientes*) y, en **Red**, *Habla en esta red con* nombran el protocolo de cada conexión en uno de tres niveles que nunca
se mezclan: **confirmado por el contenido** (DENIS lo reconoció en los primeros paquetes, en cualquier puerto),
**deducido del puerto** (el número de puerto normalmente pertenece a un protocolo; una pista, nunca un protocolo) y **sin
decidir**. Las alertas que nombran un protocolo conocido solo por el puerto llevan la etiqueta *(estimación por puerto)*.
Los niveles, los motivos y los límites están en [Qué fue una conexión](connection-protocols.md).

## Un dispositivo, varias interfaces

Un portátil por Wi-Fi y en su base de conexión, o un servidor con dos tarjetas de red, tiene varias direcciones de
hardware. **Este es el mismo dispositivo que…** (en **Más**), una sugerencia que confirma un administrador, o el
propio informe del dispositivo las vincula en un solo dispositivo: una fila en la lista, un riesgo, un conjunto de
hallazgos. **Desvincular** (también en la ventana del dispositivo) vuelve a hacer de una dirección de hardware un
dispositivo propio.

**Qué devuelve una desvinculación** (desde la 4.11.0). Los hallazgos que la interfaz tenía cuando se vinculó vuelven a
ella, con el trabajo hecho en ellos: responsable, notas, fecha límite, estado y ticket, incluido lo que se hizo desde
entonces. Cuando ambos tenían el mismo hallazgo, las dos tareas se unieron al vincular; la desvinculación las separa:
el dispositivo conserva la suya, y la interfaz recibe la suya como estaba al vincular, con su ticket. Un hallazgo que
apareció en el dispositivo después de la vinculación se queda en el dispositivo, igual que el trabajo en él; si
pertenece a la interfaz, DENIS lo vuelve a encontrar allí por sí mismo. Las alertas nunca se mueven. En una
vinculación hecha antes de la 4.11.0, DENIS no registró de dónde venían los hallazgos, así que sus hallazgos y el
trabajo en ellos se quedan en el dispositivo, como antes. *Fusionar* dos registros de un dispositivo que cambió su
dirección de hardware es otra cosa y no se puede deshacer.

**«Pueden ser dos dispositivos»** (desde la 4.11.0). Cuando un dispositivo de varias interfaces estuvo en silencio al
menos 30 días y después aparece solo una de sus interfaces, con una dirección IPv4 que no recibió hasta entonces, su
ventana muestra una advertencia, con **Desvincular** para un administrador: otro dispositivo puede haber tomado la
dirección o el adaptador de red (un portátil que recibió la dirección de un servidor que se apagó). *Red →
Configuración de red*, paso *¿El mismo dispositivo?*, enumera los mismos dispositivos. DENIS solo avisa; nunca
desvincula por sí mismo. La advertencia termina cuando se vuelve a ver otra interfaz del dispositivo, cuando la activa
no se ve durante un día, cuando usted la desvincula o cuando vuelve a vincular las interfaces.

**Qué omite DENIS por lo que muestra el dispositivo** (desde la 4.11.0). A un dispositivo que parece un equipo
industrial (por su protocolo, fabricante o tipo) nunca se le hace ping, escaneo de puertos ni sondeo. De un
dispositivo que parece un router, DENIS no informa de que su dirección de hardware aparece en varias redes; se escanea
como cualquier otro dispositivo. Un dispositivo puede fingir ser cualquiera de las dos cosas, así que la ventana dice
cuándo se aplica una de ellas, y por qué. En un router el aviso no se muestra cuando el propio DENIS determinó que es
la puerta de enlace o una persona fijó su tipo. El aviso no cambia nada de lo que se escanea.

## Editar un dispositivo

Abra un dispositivo (haga clic en su fila) → **Editar dispositivo** (requiere el rol de *editor*).

| Campo | Finalidad |
|---|---|
| Nombre | se muestra en todas partes en lugar del nombre de host descubierto |
| Icono | más de 120 iconos en diez grupos (equipos, red, oficina, vídeo y audio, hogar inteligente, electrodomésticos y robots, energía, industrial…). El botón **Cambiar…** está justo al lado del icono y abre una ventana en la que puede buscar («robot» encuentra el robot aspirador, el cortacésped y el robot industrial); *Automático* elige el icono que corresponde al tipo de dispositivo. Elegir un icono también establece el tipo de dispositivo correspondiente |
| Tipo de dispositivo | una lista de más de 120 tipos, ordenada por nombre. La primera entrada, **Automático (detectado: …)**, sigue lo que encuentre el descubrimiento; elija otra para corregir una suposición errónea (el icono la sigue, salvo que haya elegido uno a mano). Al elegir un icono se rellena el tipo que le corresponde |
| Sistema operativo, fabricante | corregir una suposición errónea (texto libre) |
| Estado | `active`, `spare`, `retired`, `lost`, `stolen` |
| Criticidad | `low`, `normal`, `high`, `critical`: cuánto pesan las alertas de este dispositivo en su riesgo |
| Responsable, Departamento, Ubicación | quién responde de él y dónde está |
| Zona / celda, Nivel Purdue | zona de red; nivel Purdue (0–5, 3.5 = DMZ) para activos industriales |
| Etiqueta de activo, Número de serie, Modelo, Proveedor | identificadores de inventario |
| Fecha de compra, Precio, Garantía hasta | ciclo de vida |
| Silenciar notificaciones hasta | sin alertas por chat, correo electrónico o PagerDuty sobre este dispositivo hasta el final de esa fecha (las alertas se siguen mostrando en la consola) |
| Etiquetas | etiquetas libres (se guardan en minúsculas) |
| Notas | texto libre |
| Campos personalizados | los pares nombre/valor que necesite («Centro de coste», «VLAN»…) |

Borre un campo vaciándolo. Cada cambio se registra con **quién, cuándo, valor anterior → valor nuevo** y se muestra en la
pestaña **Historial** de la página del dispositivo (los administradores ven además la página global **Registro de
auditoría**).

## La cola de revisión

El descubrimiento encuentra dispositivos; solo una persona puede decir *«sí, eso pertenece aquí»*. Todo dispositivo
empieza como **sin revisar**. En la pestaña Dispositivos marque **requiere revisión** para verlos (el número entre
paréntesis es cuántos hay). Los recién llegados llevan además una pequeña etiqueta **nuevo** durante sus primeras dos
semanas.

* Abra un dispositivo y pulse **Marcar como conocido**, o **Editar dispositivo** y guarde (guardar lo marca como
  revisado).
* ¿Ha aceptado una lista entera? Filtre y después **Marcar todos los mostrados como conocidos**.
* Los dispositivos que añade a mano cuentan como revisados.

La pestaña **Hallazgos** enumera los dispositivos que siguen pendientes, y la pestaña **Cumplimiento** mide qué parte del
registro ha mirado una persona, que es lo que pide un auditor («¿cómo abordan los activos no autorizados?»).

## Dispositivos que (todavía) no están en la red

**+ Añadir dispositivo** registra un dispositivo a mano, para un portátil de repuesto en un armario, un switch de rack que
está apagado o un dispositivo que sabe que va a llegar. La dirección MAC es opcional:

* Con una MAC, DENIS *adoptará* el registro cuando aparezca el dispositivo, y **no** se notificará como «dispositivo
  nuevo».
* Sin ella, DENIS le da una dirección de relleno privada (`02:54:42:…`); puede crear más tarde un registro nuevo con la MAC
  real.

Los activos creados a mano se marcan como **manual**. Un *admin* puede eliminar un dispositivo, creado a mano o
descubierto, al que nada hace referencia (ninguna regla, excepción, vigilancia, zona ni política de segmentación lo
nombra, no está confirmado como puerta de enlace, no está en la lista «No tocar» ni forma parte de un dispositivo con
varias interfaces, y ninguna acción de aplicación, alerta ni suceso trata de él); un dispositivo descubierto que se
vuelve a ver regresa como un dispositivo nuevo. Un dispositivo al que algo hace referencia se rechaza (`409`, la
respuesta dice qué): en su lugar, ponga su estado en `retired`. La ventana del dispositivo ofrece **Eliminar** (en
**Más**) a un administrador para todos los dispositivos salvo el propio de DENIS, y muestra ese motivo en el cuadro de
diálogo cuando se rechaza la eliminación. La eliminación también quita el dispositivo de la memoria del descubrimiento
en ejecución, de modo que su siguiente guardado no tropieza con la fila que falta.

## Dispositivos previstos

Un dispositivo que está pedido pero todavía no está en la red es un **dispositivo previsto**: un registro propio, aparte del
registro de activos. No es un activo. No tiene dirección de hardware de relleno, no cuenta en la licencia, no completa un
paso de la página Inicio, no genera alertas ni incidentes, nunca es objetivo de una acción y nunca fija el «visto por
primera vez» de un dispositivo. Por qué: el plan es lo que usted pretende, no lo que muestra la red; un registro aparte
mantiene separadas ambas cosas, y una base de datos con dispositivos previstos sigue siendo legible por la versión anterior.
Todo lo que sigue está también disponible a través de la API: [API](api.md).

**En la consola.** Los dispositivos previstos son una segunda vista de la página **Dispositivos**: un switch de dos
botones compactos, **En la red** y **Previsto** (con el número de dispositivos previstos), es el primer control de la fila de
la barra de herramientas de ambas vistas, junto a la búsqueda. La vista **Previsto** tiene un control **Agrupar**, **Por
estado** (la tabla) o **Por fecha prevista** (tarjetas para una persona que está junto al dispositivo, vea más abajo), y una
elección de sitio compartida con la tabla de dispositivos. Las direcciones son `#assets`, `#assets/planned` (agrupados por
estado), `#assets/planned/arrivals` (agrupados por fecha prevista; era la dirección de la antigua pestaña Arrivals y sigue
funcionando), `#assets/planned/<id>` para un registro y `#assets/planned/import`. La tabla de dispositivos nunca enumera un
dispositivo previsto y su recuento (`Devices (n)`) nunca incluye ninguno. Un administrador que tiene dispositivos previstos
pendientes de una decisión ve una línea discreta encima de la tabla de dispositivos, «n dispositivos previstos esperan su
confirmación», con un botón **Mostrar**; no hay insignia, porque una sugerencia no es una alerta.

![La vista Previsto de la página Dispositivos](../../docs/img/planned-devices.png)

![Un dispositivo previsto con un candidato](../../docs/img/planned-device-record.png)

* **Previsto** enumera los registros con una línea de resumen («12 dispositivos previstos: 10 observados, 1 pendiente de
  confirmación, 1 aún no visto»), una búsqueda (nombre, número de serie, etiqueta de activo, dirección, referencia), un
  filtro por estado y columnas ordenables; 100 filas por página. Un estado es una forma y una palabra: *Previsto*,
  *Pendiente de confirmación* (DENIS encontró un candidato), *Observado* (vinculado), *Retirado*. Un dispositivo previsto
  cuya fecha ha pasado dice «Esperado el {date}, aún no visto», con el mismo aspecto neutro que cualquier fila: una entrega
  tardía no es un fallo de la red. En un teléfono la tabla es una lista de tarjetas.
* **Añadir y editar.** **+ Añadir dispositivo previsto** (editores) abre un único formulario: sitio, nombre, tipo, modelo,
  responsable, departamento, ubicación, cómo lo reconocerá DENIS (dirección de hardware prevista, número de serie, etiqueta
  de activo, nombre de host previsto, dirección IP prevista), la fecha prevista con el interruptor del aviso (necesita una
  fecha), su referencia, notas. Indique al menos uno de nombre, referencia, número de serie, etiqueta de activo o una
  dirección prevista. Cada mensaje aparece bajo su campo. **Añadir dispositivo** en la tabla de dispositivos, enviado **sin
  dirección de hardware**, no crea un dispositivo de relleno: abre este formulario con los campos que comparten ambos
  formularios y nombra los que un plan no guarda (criticidad, estado, etiquetas, campos personalizados y similares), que se
  fijan en el dispositivo después de vincularlo. Con una dirección, **Añadir dispositivo** no cambia.
* **El registro** se abre en un cuadro de diálogo: el plan, de dónde vino (escrito a mano, importado, creado por la API) y,
  para un registro vinculado, el dispositivo al que está vinculado con una tabla de lo que dice el plan, lo que muestra el
  dispositivo (*igual* o *distinto*, con palabras) y de dónde vino el valor del dispositivo; lo que el vínculo escribió en
  el dispositivo; y las diferencias que existen ahora (se muestran, nunca se resuelven). **Retirar** (un registro previsto o
  en espera) pregunta primero y se puede deshacer con **Restaurar**; **Eliminar** (un administrador, para un registro
  previsto o retirado) dice que no se puede deshacer y que el registro completo permanece en el registro de auditoría. En un
  registro vinculado ambos se muestran pero desactivados, con el motivo «Deshaga primero el vínculo.». La ventana de
  dispositivo de un dispositivo vinculado muestra «Previsto como: {name}» y un botón al plan.
* **Una sugerencia** (administradores del sitio) muestra el candidato con la misma tabla y, antes de los botones, qué campos
  escribiría un «sí» en el dispositivo («donde el dispositivo no tiene nada; no se cambia nada de lo que mostró la red»).
  **Sí, es este dispositivo** vincula la pareja y cierra las demás sugerencias del registro; **No es este dispositivo** se
  recuerda y no se vuelve a proponer. Los editores y lectores ven quién decide en lugar de los botones. **Vincular con un
  dispositivo...** vincula un registro a mano: enumera los dispositivos libres del sitio del registro (50 como máximo, con
  búsqueda), muestra la comparación con lo que difiere primero y dice lo que se escribirá antes de que usted confirme.
* **Deshacer el vínculo** (administradores) dice primero lo que ocurre: el plan vuelve a *Previsto*, qué campos copiados se
  restituyen porque siguen tal como los escribió el vínculo, cuáles se quedan porque una persona los cambió desde entonces y
  que DENIS no volverá a vincular la pareja por sí solo. Después, el aviso indica lo que hizo el servidor.
* **Por fecha prevista** es para una persona que está junto al dispositivo con un teléfono: los mismos registros como
  tarjetas, agrupadas por día previsto: hoy, esta semana, esperados antes y aún no vistos, más tarde, sin fecha, observados
  recientemente (los últimos 7 días), observados antes y retirados (los dos últimos grupos empiezan cerrados). La búsqueda
  y el filtro **Mostrar** se aplican como en la tabla. **Ya está aquí: introduzca su dirección de hardware** toma la
  dirección de la etiqueta del dispositivo y guarda solo eso; DENIS vincula el dispositivo cuando ve exactamente esa
  dirección, y la tarjeta dice «Waiting for DENIS to see {address} on the network...» hasta entonces. No hay ningún botón
  que marque un dispositivo como llegado: el plan nunca es una evidencia. Un registro con un candidato muestra **Revisar y
  confirmar** (un administrador) o dice que lo confirma un administrador. **No llegará: retirar** es la salida para un
  registro que no va a llegar.
* **CSV.** **Plantilla CSV** y **Exportar CSV** descargan los archivos; **Importar CSV...** (editores) abre un cuadro de
  diálogo con tres pasos: elija el archivo (uno de más de 5 MB se rechaza antes de enviar nada), *Vista previa* (recuentos y
  después las líneas que requieren atención primero: qué se crearía, cambiaría o quedaría igual, con el valor anterior y el
  nuevo de cada cambio; todavía no se escribe nada), *Aplicar*. Una línea sin clave se omite salvo que elija **Crear de
  todos modos** para ella (o para todas las líneas así); cada elección genera una vista previa nueva, porque el resumen
  criptográfico de la vista previa la incluye. Las líneas con un conflicto o un error se nombran y no se importan; el resto
  se aplica. Si un dispositivo previsto o el archivo cambiaron desde la vista previa, no se importa nada y el cuadro de
  diálogo lo dice, con **Repetir la vista previa**.

Qué puede hacer cada persona: los lectores lo ven todo y descargan la plantilla y la exportación; los editores añaden,
editan, retiran, restauran e importan; los administradores del sitio y los administradores además confirman o rechazan una
sugerencia, vinculan a mano, deshacen un vínculo y eliminan. Un control que el rol nunca puede usar no se dibuja; uno que
prohíbe el estado se dibuja desactivado con el motivo; para un sitio que puede leer pero no modificar, la respuesta del
servidor («Puede leer este sitio pero no modificarlo.») se muestra en el sitio. Un token de API nunca vincula, desvincula,
decide ni elimina.

**Qué contiene un registro.** Un nombre, un tipo, un responsable, un departamento, una ubicación, un modelo, un número de
serie, una etiqueta de activo, una dirección de hardware prevista, una dirección IP prevista, un nombre de host previsto, una
fecha prevista (`YYYY-MM-DD`), un interruptor para el aviso «previsto pero no visto», notas y una referencia propia opcional
(por ejemplo, la línea de pedido; única dentro de un sitio). Cada registro pertenece a un sitio y lo conserva. Como máximo
25.000 por inquilino (por instalación cuando no tiene inquilinos).

**Estados.** `planned` (en espera), `suggested` (DENIS encontró un candidato del que no puede estar seguro y pregunta a una
persona), `matched` (vinculado a un dispositivo), `withdrawn` (no va a llegar). Un registro vinculado se retira o se elimina
solo después de deshacer el vínculo; solo se elimina un registro `planned` o `withdrawn` (un administrador). «Atrasado» no es
un estado sino un filtro calculado al leer: el registro sigue en `planned` o `suggested`, su aviso está activado y han pasado
7 días desde su fecha prevista. Antes de la fecha es «previsto para ...», nunca un fallo.

**Correspondencia.** Una tarea (cada 5 minutos en el nodo que dirige, y una vez después de cada edición) compara los registros
de un sitio con los dispositivos del mismo sitio, nunca entre sitios:

* Una **correspondencia clara** se vincula sola (`linked_by` es `auto:mac`): exactamente un registro del sitio tiene la
  dirección de hardware prevista, exactamente un dispositivo del sitio la tiene, ese dispositivo no está vinculado a otro
  registro ni es la correspondencia de un segundo (dos interfaces de un mismo dispositivo), la pareja nunca fue rechazada y el dispositivo no muestra un valor distinto donde el plan tiene uno (dirección
  IP, nombre de host, número de serie, etiqueta de activo).
* Todo lo demás es una **sugerencia** que un administrador acepta o rechaza: dos registros para dos
  interfaces de un mismo dispositivo (`mac`, 4.11.0), la misma dirección de hardware con un
  valor distinto (`mac_conflict`), una dirección IP prevista que ahora tiene exactamente un dispositivo (`ip`), un
  nombre de host previsto (el nombre completo o, si no, la primera etiqueta cuando es única en ambos lados,
  `hostname`), un número de serie que no es de relleno y es igual al del dispositivo (`serial`), una etiqueta de
  activo igual a la del dispositivo (`asset_tag`). La sugerencia conserva el valor del plan, el del dispositivo, de
  dónde vino el valor del dispositivo (observado, anunciado por el dispositivo o escrito), cuándo, y cada valor del
  plan que el dispositivo contradice (4.10.1, para cada uno de estos motivos). Un registro tiene como máximo 10
  sugerencias abiertas.
* Una dirección de hardware administrada localmente (incluye el relleno `02:54:42:...` de un dispositivo añadido sin una), o
  que un administrador marcó como usada por más de un dispositivo, nunca es evidencia. Un número de serie de relleno (`N/A`,
  `0000`, ...) tampoco lo es nunca.
* Un dispositivo que coincide claramente con un plan sigue generando la alerta normal de dispositivo nuevo: el plan no
  silencia la detección.

**El enlace.** No cambia ningún dato de la red: las direcciones, los nombres, el historial, las líneas base y las alertas
del dispositivo permanecen como los creó la red. Los campos introducidos del plan (nombre, tipo, responsable, departamento,
ubicación, modelo, número de serie, etiqueta de activo) se copian en el dispositivo **solo donde el campo del dispositivo
está vacío**: lo que una persona escribió en el dispositivo nunca se sobrescribe. Cada campo copiado aparece con su valor
anterior. Una diferencia permanece visible y no se resuelve. El historial del dispositivo muestra el vínculo como cualquier
edición (quién: la persona, o `planned-match`).

**La vuelta atrás.** Un administrador deshace un vínculo: el registro vuelve a `planned`, la pareja se recuerda (la tarea
nunca vuelve a vincularla por sí sola; una persona todavía puede) y cada campo copiado que siga tal como lo escribió el
vínculo se restituye. Un campo que alguien cambió desde entonces se deja como está y se nombra en la respuesta. Si se elimina
el dispositivo vinculado, el registro vuelve solo a `planned` (no hay nada que restituir).

**El aviso «previsto pero no visto».** Con el aviso activado, un registro que siga en `planned` o `suggested` una vez pasadas
su fecha prevista y 7 días genera un aviso en la campana (editores y administradores, de su sitio; nunca una alerta); al
hacer clic en él se abre el registro (`#assets/planned/<uid>`). Se cierra (solo en la campana) cuando el registro se vincula,
se retira o se elimina, o se cambia su fecha. Las fechas cuentan en días UTC, así que alrededor de medianoche el aviso puede
llegar hasta un día antes o después para un sitio lejano de UTC.

**Qué dispositivos y números de serie cuentan.** Un dispositivo que nunca se vio en la red (un dispositivo añadido a mano,
`last seen` vacío) nunca se vincula por correspondencia clara; todavía puede sugerirse por su dirección, nombre, número de
serie o etiqueta de activo. Los números de serie de un dispositivo son el que una persona escribió en sus campos y los que un
switch o un conector notificaron para el dispositivo al que está ligado (por un canal autenticado, o por la propia
declaración de un administrador); la sugerencia dice cuál. Un número de serie notificado por el dispositivo que difiera del
del plan convierte una correspondencia clara en una sugerencia. Una fila vinculada que pasa a ser una interfaz de otro
dispositivo (las reglas de identidad, o una fusión) lleva consigo el vínculo al nuevo dispositivo.

**CSV: plantilla, exportación, vista previa, aplicación, importar de nuevo.** `GET /api/planned-devices/template.csv` es la
línea de cabecera (`uid, external_ref, site, name, type, owner, department, location, model, serial, asset_tag, expected_mac,
expected_ip, expected_hostname, expected_date, notice, notes`, separadas por comas, UTF-8); rellénela con una línea por
dispositivo. La exportación (`export.csv`) tiene las mismas columnas, contiene sus registros y se vuelve a importar sin
cambios. Una importación tiene dos pasos. La **vista previa** dice por línea qué ocurriría: *crear*, *actualizar* (con los
campos y sus valores anteriores y nuevos), *sin cambios*, *requiere una decisión* o *error*, y da un resumen criptográfico;
no cambia nada y DENIS no guarda nada de ella. La **aplicación** envía el mismo archivo con ese resumen y escribe todo en una
sola transacción; si un dispositivo previsto o el archivo cambiaron desde la vista previa, responde
`planned_import_preview_stale` y no escribe nada, y usted repite la vista previa. Las líneas que requieren una decisión o
tienen un error se omiten; el resto se aplica.

*Importar de nuevo no cambia nada dos veces.* Una línea nombra su registro por `uid`, si no por su referencia
(`external_ref`), si no por el número de serie (un relleno como `N/A` no cuenta), si no por la etiqueta de activo,
cada uno dentro del sitio de la línea. Así, el mismo archivo importado dos veces no crea duplicados, y una celda
cambiada actualiza solo ese campo. Una celda en blanco nunca borra un campo (bórrelo en el propio registro), y una
columna que el archivo no tiene no cambia nada. Todas las claves que lleve una línea deben coincidir: una referencia
nueva con un número de serie o una etiqueta de activo que ya pertenecen a un registro requiere una decisión (sería un
segundo registro del mismo dispositivo). Una línea sin ninguna de esas claves se añadiría otra vez en cada
importación: requiere una decisión, y puede elegir «crear de todos modos» para todas las líneas así o para las que
nombre. Dos líneas para un mismo registro, o un número de serie o una etiqueta que compartan dos registros del sitio,
también requieren una decisión (indique el `uid`). Un `uid` que DENIS no conoce, o que pertenece a un sitio que no
puede modificar, es un error, con la misma respuesta para ambos casos. La columna del sitio admite `local`, un nombre
de sitio o un id de sitio; una celda de sitio vacía significa el sitio local (una línea con un `uid` conserva el sitio
del registro), así que quien no puede leer el sitio local debe rellenarla. Solo se importa en sitios que puede
modificar; una línea que no cambia nada en un sitio que solo puede leer es sencillamente *sin cambios*. Como máximo
5.000 líneas (y 64 celdas por línea, 5 MiB) por archivo y 25.000 dispositivos previstos por inquilino; el número de
línea es la fila que muestra una hoja de cálculo (las filas vacías cuentan). Las celdas que una hoja de cálculo
ejecutaría como fórmula (las que empiezan por `=`, `+`, `-` o `@`) se exportan con un apóstrofo delante, que la
importación vuelve a quitar. Una importación se audita como una fila `planned.import` con recuentos y resúmenes
criptográficos, nunca el contenido, y despierta la correspondencia. Los registros creados así tienen el origen `csv`.
El **Importar CSV** existente de dispositivos (necesita una columna `mac`) no cambia.

## Direcciones de sus redes

*Red → Direcciones* (4.10.0) muestra, para cada red que DENIS supervisa, con qué direcciones se ha visto un dispositivo
últimamente y cuáles están sin registro. Es una lectura de lo que DENIS ha guardado: no se envía nada a la red, no se asigna
ni se reserva nada y DENIS no lee un servidor DHCP. Cada persona que ha iniciado sesión ve las redes de los sitios que puede
leer.

**Qué significa «sin registro».** Una dirección está *sin registro* cuando DENIS no guarda ningún avistamiento de un
dispositivo con ella en los últimos N días (30 salvo que elija 7, 90 o 365). **No** significa que nadie la use. DENIS escucha,
así que una dirección permanece sin registro cuando su dispositivo está apagado o no dice nada donde DENIS pueda oírlo, cuando
está detrás de un router o cuando alguien quitó el dispositivo del registro. Compruebe una dirección antes de asignarla a un
dispositivo. La lista distingue tres clases:

| Estado | Significado |
|---|---|
| Visto antes | se vio un dispositivo con ella, pero hace más tiempo; se muestran la hora y el dispositivo |
| Previsto, no visto | no se guarda ningún avistamiento, y la espera un [dispositivo previsto](#dispositivos-previstos) que aún no se ha vinculado |
| Ningún registro | no se guarda nada en absoluto sobre ella; las direcciones vecinas de esta clase forman una sola fila |

**Cuando DENIS dice «No se puede determinar».** Entonces ni siquiera puede decir «no vista en N días», y el motivo aparece
junto a la red:

* no se vio ningún dispositivo en la red en este tiempo, así que probablemente DENIS no la oye;
* el registro es más reciente que los días que eligió: DENIS, o la supervisión de esta red, empezó más tarde, o se quitaron sus
  dispositivos más antiguos. El inicio es el avistamiento más antiguo que todavía se guarda en esta red, así que solo puede ser
  demasiado tardío, nunca demasiado temprano;
* DENIS estuvo apagado, o no oyó ningún paquete, durante más de 24 horas de este tiempo (las redes propias de esta
  instalación; de los últimos 90 días como máximo);
* una interfaz de captura no funciona, el agente no informa o no se ha visto ningún dispositivo de todo el sitio desde hace 24
  horas;
* un dispositivo de la red usó más de unas 20 direcciones en este tiempo: DENIS guarda las 20 últimas de cada dispositivo;
* el sitio contiene casi tantos dispositivos como DENIS guarda (45.000 de 50.000);
* IPv6: una red tiene demasiadas direcciones para contarlas, así que solo se enumeran las que se vieron.

Una red que DENIS ve solo a través de tráfico replicado se marca como tal: detrás de un router DENIS ve la dirección de
hardware del router y puede que se le escapen los dispositivos. Lo que DENIS no puede notar aquí: los días en mitad
del periodo en que un agente no funcionó.

**Las cifras.** *Direcciones* es lo que pueden tener los dispositivos en la red (IPv4 sin la dirección de red ni la de
difusión). Es la suma de *Visto* y *Sin registro*. Dos dispositivos vistos con una dirección cuentan como una dirección; se
enumeran ambos, el más reciente primero. Las redes que se solapan se cuentan cada una por separado. Un dispositivo que su
licencia no enumera se cuenta sin su nombre, para que su dirección no parezca libre. Las redes son las de Ajustes, Captura y,
para un sitio remoto, la red que notifica su agente.

Lo mismo está en la [API](api.md): `GET /api/network/addresses` y `GET /api/network/addresses/list`.

## Ciclo de vida y estado

* Los dispositivos con una **garantía** caducada o que caduca en 60 días aparecen en el informe en *Lifecycle: needs
  attention*, y la página del dispositivo muestra una cuenta atrás.
* Un dispositivo con estado **perdido** o **robado** aparece en la misma sección.
* Se espera que los dispositivos retirados o de repuesto estén desconectados y nunca generan alertas de «dispositivo en
  silencio».

## Agrupar y filtrar la lista

**Agrupar por** (arriba en la pestaña Dispositivos) divide la lista en secciones por **tipo**, **ubicación** o
**responsable**, cada una con un recuento; los dispositivos sin nada introducido en ese campo quedan en un grupo «unset» al
final. **Filtros** combina varias condiciones a la vez (tipo, ubicación, fabricante y responsable, elegidos entre lo que
realmente hay en su registro, además de una subcadena de la suposición de sistema operativo), de modo que «el tipo es equipo,
la ubicación es Oficina 11, el sistema operativo contiene Unix» se limita exactamente a eso. Ambos son por navegador y solo
cambian lo que se *muestra*; **Devices CSV** siempre exporta todo.

**Visto por primera vez {from} – {to}**: una barra de **Dispositivos nuevos** del Panel abre la lista reducida a los
dispositivos vistos por primera vez en ese tiempo, con una insignia que lo dice; la **×** de la insignia vuelve a mostrar toda
la lista. La misma lista tiene su propia dirección, `#assets/first/<from>-<to>` (segundos Unix, el final no incluido), así que
se puede guardar como marcador o enviar a un colega. Un dispositivo eliminado o fusionado desde entonces no está ni en la
barra ni en la lista.

En una red grande la lista se dibuja de forma diferida: a partir de unos cientos de dispositivos, el filtrado, la ordenación y
la agrupación se siguen haciendo sobre todos los dispositivos, pero solo se dibujan realmente las filas próximas a donde está
desplazada la vista, así que la tabla se mantiene fluida con miles de dispositivos. Las redes más pequeñas se ven y se
comportan exactamente como antes.

## Exportación e importación CSV

**Devices CSV** (un botón de la pestaña Dispositivos, junto a **Importar CSV**) exporta todos los dispositivos, con las
columnas descubiertas e introducidas juntas, al margen de la agrupación o el filtro que haya aplicados.
La columna `ipv6` enumera las direcciones IPv6 del dispositivo (las más recientes primero, separadas por punto y coma); está vacía salvo que DENIS funcione con `--ipv6`, y la importación la ignora.

Para **editar en una hoja de cálculo e importar de nuevo**:

1. Exporte, abra en Excel/LibreOffice/Google Sheets y edite las columnas editables (`display_name`, `asset_tag`,
   `serial_number`, `owner`, `location`, `warranty_expires`, `tags`, `custom.<name>`…).
2. Guarde como CSV y haga clic en **Importar CSV** (rol de *editor*).

Reglas:

* La columna **`mac`** identifica el dispositivo; es obligatoria. Las MAC desconocidas crean activos manuales.
* **Las celdas vacías no cambian nada.** Para borrar un valor use el formulario de edición.
* Las columnas que describen el descubrimiento (`ip`, `vendor`, `risk_score`, …) pueden quedarse en el archivo; se ignoran.
* **`site`** es opcional: `local`, un nombre de sitio o un id de sitio (una exportación escribe el nombre). Elige el
  dispositivo cuando la misma MAC se conoce en varios sitios (sin ella, una fila así se rechaza) y fija el sitio de un registro
  manual nuevo (sin ella, el sitio local). Un sitio desconocido, o un nombre que comparten dos sitios, es un error de fila.
  Cada fila se comprueba según su acceso a su sitio: una fila de un sitio que solo puede leer se rechaza con su propio error y
  las demás filas se aplican igualmente.
* `tags` se separan con `;`. Los campos personalizados usan el prefijo `custom.` y conservan sus mayúsculas.
* Las fechas son `YYYY-MM-DD`. `status`, `criticality`, `icon` y `purdue_level` deben ser valores válidos.
* El archivo debe ser ≤ 5 MB y ≤ 5000 filas. Un resumen muestra cuántas filas se crearon, actualizaron o quedaron sin cambios
  y qué líneas tuvieron problemas (con el motivo). Las filas correctas se aplican igualmente.
* Desde la 4.11.0, una fila con más valores que columnas es un error (ponga entre comillas un valor que contenga una coma; las celdas
  vacías al final de una fila no cuentan), y se rechaza un archivo con la misma columna dos veces.
* Importar el mismo archivo dos veces no cambia nada.

**Seguridad:** los nombres proceden de la red y pueden contener fórmulas. En las exportaciones, las celdas que empiezan por
`=`, `+`, `-` o `@` llevan delante un apóstrofo para que una hoja de cálculo no las ejecute; la importación vuelve a
quitarlo.

## Búsqueda

El cuadro de filtro de la pestaña Dispositivos busca por IP, MAC, nombre, fabricante, tipo, sistema operativo, puertos, sitio
**y** responsable, número de serie, etiqueta de activo, ubicación, departamento, zona, estado y etiquetas.

Para averiguar **qué dispositivo tenía una dirección en un momento dado**, escriba la dirección, una `@` y la hora en el mismo
cuadro: `10.0.20.15 @ 2026-10-21 14:02` (su hora local). DENIS enumera todos los dispositivos que usaron la dirección en un
margen de cinco minutos de ese momento, con la ventana en la que cada uno la tuvo, el puerto de switch en el que se vio
entonces y los dispositivos que la usaron después. Cuando aparece más de un dispositivo (una concesión DHCP que cambió de
sitio), compare las ventanas: DENIS nunca elige uno por usted. Un dispositivo que reenvía tráfico de otros (un router, un
cortafuegos) se marca, porque la dirección puede pertenecer a una máquina que está detrás de él.

## La pestaña Historial

Desde la 4.8.0 el Historial de un dispositivo es una sección de la ventana grande del dispositivo, no una pestaña de un panel
lateral. Este encabezado se mantiene para que los enlaces antiguos sigan funcionando; el texto está en [La sección Historial](#la-sección-historial).

## La sección Historial

La sección **Historial** de un dispositivo (la sexta de la lista de la ventana, dirección `#device/<id>/history`) reúne todo lo
que DENIS sabe del dispositivo en una sola lista, lo más reciente primero, 200 entradas por página («Mostrar entradas más
antiguas» lee la página siguiente). Lee las tablas que DENIS ya guarda y no almacena nada nuevo:

![La sección Historial de un dispositivo](../../docs/img/device-timeline.png)

| Grupo | Qué muestra | De dónde procede |
|---|---|---|
| Direcciones | una dirección empezó a usarse, se vio por última vez | el historial IPv4 e IPv6 del dispositivo |
| Puerto y VLAN | el puerto de switch en el que se vio, cambios de puerto, cambios de VLAN | las tablas de puertos del switch y el registro de cambios |
| Contactos | primer contacto con un par (una vez por día y por dispositivo par), contactado primero por | las relaciones de tráfico |
| Alertas y eventos | alertas, alertas silenciosas, otros sucesos, cambios de huella | los sucesos |
| Incidentes | un incidente abierto para el dispositivo | los incidentes |
| Respuestas | lo que DENIS o una persona hizo al dispositivo y cada paso | el libro de registro de aplicación |
| Identidad | interfaces vinculadas, copias fusionadas, sugerencias y lo que se decidió | vínculos, fusiones y sugerencias de dispositivos |
| Cambios | ediciones, confirmaciones y otros cambios de estado | el registro de auditoría y el registro de decisiones |

Cada entrada dice de dónde procede (un sensor, un switch, un conector, una persona, DENIS) y cómo la conoce DENIS (observada,
notificada por otro sistema, inferida, introducida o decidida). Un dispositivo formado por varias interfaces muestra el
historial de todas ellas. Un dispositivo de un sitio que no puede leer no se encuentra, y un par o un compañero propuesto de
un sitio así se deja fuera de las entradas, como en todas partes. Los botones de filtro y el selector de periodo reducen la
lista.

Los sucesos, las alertas y los movimientos de puerto más antiguos que el periodo de retención (Ajustes → Datos → Retención de
datos, 90 días salvo que lo haya cambiado) se eliminan, y la sección lo dice al final de la lista. Las direcciones, «visto por
primera vez» y «visto por última vez» nunca se eliminan. Para un dispositivo con más de 2.000 relaciones de tráfico o 500
ediciones, la sección lee las más recientes y dice que algunas más antiguas pueden no estar en la lista.
No están en la lista: los cambios de nombre de host y los cambios de la respuesta a «¿hay algo que gestione este
dispositivo?», que DENIS no guarda.

## Detalles de la consola

Explicaciones que antes aparecían en las pantallas de la consola. La consola muestra una versión breve tras el pequeño botón (i) situado después de la etiqueta que explica; «Más en la documentación» dentro de él lleva aquí.

* Quién ha enviado y recibido más desde que empezó su línea base de tráfico: una clasificación en vivo, no un gráfico en el tiempo. La pasarela y este host de supervisión se excluyen automáticamente; haga clic en × en un dispositivo para ocultarlo también de estas tres listas.
* Contrasta el descubrimiento propio de DENIS con el inventario obtenido de estas fuentes: emparejado por nombre de host, mostrado como contexto adicional, nunca escrito de vuelta y nunca usado para sustituir la identidad que un dispositivo ha obtenido por su propia huella.

<!-- source-sha256: 1252202325cf8551e4308c97e419f8740b8a8fa9066fceb668a54dd79098c4de -->
