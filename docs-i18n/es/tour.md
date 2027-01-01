# La consola, pestaña a pestaña

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/tour.md).*

Todo lo que DENIS muestra o hace, en el orden en que se lo encontrará. Las pestañas que solo ve un administrador están
marcadas. Las direcciones como `#rules` o `#device/12` se pueden guardar como marcador o pegar en un mensaje.
Una pequeña **i** redonda tras un encabezado, una etiqueta o una casilla abre una breve explicación justo debajo (clic,
Intro o Espacio); Escape o un segundo clic la cierran, y abrir otra cierra la primera. Cuando hay más que decir, la
explicación termina con *Más en la documentación*.

## Guía de configuración (primer arranque)

Para un administrador, la **Guía de configuración** es la primera entrada del menú hasta que alguien la marca como hecha
(desde la 4.6.0 es una sola página: el inicio rápido y la lista de comprobación de la guía de configuración de versiones
anteriores juntos). En una instalación nueva pregunta de dónde debe obtener DENIS su red (un controlador o cortafuegos que
lee, la red propia de esta máquina, un puerto espejo, datos de ejemplo), puede leer un controlador con una clave de solo
lectura, configura una dirección de correo electrónico con un **resumen semanal** opcional (solo en inglés, recuentos sin
direcciones) y muestra una lista de primeros pasos (captura en marcha, una lista de dispositivos, alguien avisado de las
alertas, un switch de solo lectura con sus contadores de tráfico y errores, la primera investigación), cada uno hecho,
pendiente u omitido, y después un primer vistazo: dispositivos, dispositivos desconocidos, lo que DENIS no ve y lo que está
activado y desactivado. **Marcar la guía de configuración como hecha** la quita del menú; *Ajustes → Sistema → Guía de
configuración → Abrir la guía de configuración* la recupera. Detalles:
[Inicio rápido](quickstart.md#2a-la-guía-de-configuración-su-primer-vistazo-a-la-red).

Dos novedades de la 4.6.0 que puede encontrar: la lista **Requiere atención** del Panel (incluidas las marcas de
[estado de los puertos](switches.md#en-el-panel-y-en-la-página-estado), Experimental) y, cuando está configurada la
[contabilidad RADIUS](radius-accounting.md) (Experimental), los **Inicios de sesión en la red** de la ventana del dispositivo
(sección Red) y la página *Red → Inicios de sesión*.

## Vista MSP (opcional)

Desactivada de forma predeterminada. Un administrador la activa en **Ajustes → Marca → Vista MSP** para instalaciones
que gestionan más de un par de sitios: un MSP con varios clientes, o una empresa con varios sitios. Una fila por sitio (la
red local y cada agente remoto que pueda ver, respetando su propio acceso por sitio): estado en línea, número de
dispositivos, alertas abiertas por gravedad, hora del último informe. Haga clic en una fila para abrir los dispositivos de
ese sitio.

## Cabecera

El nombre y el logotipo del producto (los suyos, consulte [Marca](branding.md)), una insignia de estado (un punto más
«sweep 3m ago» o «sweeping…», con una etiqueta «export ok» / «export FAILING» cuando hay una exportación configurada; pase
el puntero para ver la frase completa: modo, red, dispositivos, último barrido, estado de las exportaciones, que también se
muestra en la página [Estado](#estado)), el selector de **idioma**, el botón del **tema de color** (automático / día /
noche), su nombre (haga clic para [Mi cuenta](#mi-cuenta)), **Ayuda** (esta documentación, con un cuadro de búsqueda en
cada página: pulse `/` para llegar a él, consulte [Resumen](index.md)), **Cerrar sesión** y **Escanear ahora** (un barrido y
un escaneo de puertos inmediatos; desactivado en el modo solo pasivo).
**Buscar un dispositivo** es un campo en la cabecera de cada página (un botón de lupa en una pantalla estrecha; pulse `/`
para llegar a él cuando no esté escribiendo en otro campo). Encuentra solo dispositivos, por nombre, nombre de host,
cualquier dirección o dirección de hardware (una dirección de hardware se puede escribir con o sin dos puntos, en
mayúsculas o minúsculas; a partir de cuatro dígitos), y enumera las ocho mejores coincidencias con tipo, dirección,
dirección de hardware y un punto de en línea: primero una dirección exacta, después los nombres que empiezan por lo que
escribió y después el resto. Las flechas se mueven, **Intro** o un clic abren el dispositivo en su ventana grande, y la
última línea, *Mostrar los N en Dispositivos*, abre la página Dispositivos con la búsqueda rellenada. **Escape** cierra la
lista y después vacía el campo. Solo ve los dispositivos de los sitios que puede ver. Busca en la lista que la consola ya ha
cargado, así que no pide nada al servidor mientras escribe.
**Preguntar a DENIS** aparece junto a *Escanear ahora* cuando esa función de IA está activada
([Ajustes → Funciones de IA](#ajustes-administradores)): un cuadro de preguntas flotante que permanece abierto mientras se
mueve entre páginas. Hace cinco cosas, cada una respondida a partir de los datos reales o la documentación real del propio
DENIS, nunca de lo que el modelo ya «sabe» sobre redes en general:

* **Buscar alertas recientes.** *«¿Alguna alerta de gravedad alta hoy?»*, *«destinos nuevos desde la VLAN de finanzas esta
  semana»*: un sustituto en lenguaje llano de los filtros propios de la página Alertas.
* **Buscar un destino en el historial de todos los dispositivos.** *«¿Ha hablado alguna vez algo con 203.0.113.9?»*, *«¿qué
  dispositivos han contactado con 10.0.5.0/24?»*: busca en la línea base aprendida de cada dispositivo y en sus
  [relaciones](concepts.md#relaciones-y-la-sección-investigar) registradas, no solo en las alertas recientes. Una
  dirección IP, un rango CIDR o, donde el DNS pasivo está activado, un nombre de dominio ([la búsqueda de dominios](passive-dns.md#la-búsqueda-de-dominios)).
* **Navegar.** *«Llévame al mapa de la red»*, *«abre los ajustes de SSO»*, *«muéstrame los dispositivos OT»*: salta
  directamente allí, igual que escribir la dirección, sin nada que leer después.
* **Responder preguntas sobre cómo hacer algo y sobre configuración** a partir de esta misma documentación. *«¿Cómo añado un
  switch?»*, *«¿cómo configuro el inicio de sesión único?»*: respondido desde la página real que lo trata, nunca adivinado.
* **Decir qué puede hacer**, con veracidad y a partir de los interruptores de funciones de esta instalación: *«¿qué puedes
  hacer?»* enumera exactamente las cinco cosas anteriores más las funciones de IA bajo demanda (evaluación, explicaciones de
  comportamiento, consecuencias del incidente…) que estén realmente activadas para usted, nunca más.

Nunca cambia un ajuste, confirma una alerta ni realiza ninguna acción por sí solo: solo consulta, navega o describe lo que
realmente hay. Aparece un aviso amarillo mientras el **modo de mantenimiento** silencia las notificaciones; uno azul mientras
hay datos de demostración cargados o hay una actualización disponible.

El menú de la izquierda enumera *Panel* (con *Guía de configuración* encima hasta que se marque como hecha, y *Vista MSP* en
la consola de un MSP), *Dispositivos* (las vistas *En la red* y *Previsto*), *Alertas*, *Incidentes*, *Hallazgos*
(Hallazgos, Orden de trabajo, Cobertura, Postura) y *Red* (Mapa, Equipos, Direcciones, Comprobaciones de servicio,
Inicios de sesión, Mensajes
de registro, Cambios de configuración, Respuesta, Configuración de red; el número junto a *Red* son las respuestas que DENIS
tiene en vigor), y después los grupos *Registros* (Tráfico, Eventos, Registro de auditoría), *Segmentación* (Zonas, OT),
*Gobernanza* (Cumplimiento, Informes, Software, Servicios de IA) y *Administrar* (Reglas, Sitios, Usuarios, Estado, Ajustes;
los canales de alerta están en *Ajustes → Notificaciones*). El botón de la parte superior del menú (y el botón ☰ de la
cabecera) lo contrae a una **barra de iconos** para dar más ancho a la página: solo quedan los iconos, al pasar el puntero o
llegar con el tabulador a un icono se muestra el nombre de la página junto a la barra, los números que requieren atención
(alertas abiertas, incidentes, hallazgos, estado) se convierten en pequeñas insignias sobre el icono y los encabezados de
grupo se convierten en líneas finas. La página abierta enumera sus propias páginas (por ejemplo, las doce categorías de
*Ajustes*) en la misma sugerencia. La elección se guarda por persona, en este navegador y en el servidor, así que le sigue a
otro navegador; el menú empieza expandido. En un teléfono el menú mantiene su propio comportamiento. *Ajustes* tiene doce
categorías, enumeradas [más abajo](#ajustes-administradores).

**El patrón de página (4.10.0).** Todas las páginas de la consola comparten una disposición (primero Alertas, Dispositivos,
Hallazgos, Ajustes y el Panel, y el resto también con la 4.10.0: Incidentes, Red, Reglas, OT, Cumplimiento, Informes,
Software, Servicios de IA, Eventos, Registro de auditoría, Sitios, Usuarios, Zonas, Estado, Dispositivos previstos, el Centro
de notificaciones y Mi cuenta): una cabecera con el título y el recuento, una línea que dice qué es la página, una línea de
estado y el botón principal de la página a la derecha; después una fila de controles; después la lista o las tarjetas,
separadas 12 px. Las listas nunca se desplazan lateralmente con 1024 px o más de ancho (la matriz de Cobertura, con su primera
columna fija, y la página Tráfico son las dos excepciones): una columna que no cabe cede y lo dice bajo la tabla; cuando no
queda ninguna columna que pueda ceder, las celdas se ajustan en varias líneas, y un encabezado nunca se corta dentro de una
palabra. Los avisos (licencia, actualización, demostración, sugerencia de regla…) son como máximo **una línea**: el más
urgente, con *N avisos más* que abre el resto. La línea que explica alerta, incidente y hallazgo se puede cerrar para siempre
(se guarda por persona). **Preguntar a DENIS** puede saltar a cualquiera de estas páginas por su nombre.

## Panel

![El Panel con datos de demostración: el menú de la izquierda con el grupo Registros (Tráfico, Eventos, Registro de
auditoría), los recuentos de incidentes abiertos, alertas abiertas y dispositivos, lo que requiere atención, las
principales exposiciones y las tendencias](../../docs/img/dashboard.png)

La pantalla de inicio, y lo primero que ve tras iniciar sesión. Responde, de arriba abajo: ¿necesita algo mi atención ahora,
qué es y qué ha estado haciendo esta red? Todo está en la página; solo Tendencias está plegado en una pantalla de menos de
1.000 px de alto (un clic en *Tendencias* las abre; en una pantalla más alta están abiertas).

* **Avisos**, de una línea cada uno: el periodo de aprendizaje, reglas nuevas en espera, Autopilot (Experimental).
* **Seis cifras**, siempre las mismas seis: incidentes abiertos (y la antigüedad del más reciente), alertas abiertas (cuántas
  altas y medias), dispositivos de riesgo alto (del total), hallazgos que requieren atención (por gravedad), requiere revisión
  (y los dispositivos nuevos de las últimas 24 horas), dispositivos (en línea ahora y desconectados). Cada una es un enlace a
  su lista filtrada. El rojo se reserva para los incidentes abiertos y una alerta abierta alta, el ámbar para el trabajo
  persistente, y un color siempre va acompañado de una marca y una palabra. Una cifra que todavía no se conoce es una barra
  gris; una que no se pudo leer dice «not known», nunca 0.
* **Requiere atención**, justo debajo de las seis cifras (4.10.0): lo que necesita a una persona, en grupos (incidentes de
  seguridad, fallos, supervisión, huecos de datos, notas), una línea por elemento: la gravedad como palabra y marca, qué es
  (un incidente por su número, título, dispositivo y número de alertas), su estado, desde cuándo y **Abrir**. Un clic en la
  línea muestra sus detalles: dónde, desde cuándo, cómo lo sabe DENIS y el siguiente paso. Se muestran como máximo tres líneas
  por grupo y siete en total; **Mostrar todo** abre un grupo. La línea sobre el propio DENIS («DENIS itself: 1 problem. Open
  Health») está a la derecha del encabezado.
* **Resumen**: el día de ayer en una frase y los datos que no son cifras (lo que queda por revisar hoy, los objetivos de
  postura no cumplidos, los sitios que informan, los dispositivos OT). Con un proveedor de IA configurado y **Ajustes →
  Funciones de IA → Resumen de IA del panel** activado, hay a su derecha un switch **AI | Facts** con AI elegido primero;
  su elección se recuerda en este navegador. El texto de la IA solo se escribe cuando cambian las alertas, nunca al cargar la
  página, y nunca dirige las alertas. Con la IA desactivada no hay switch y nada menciona la IA.
* **Un panel con tres listas**: **Principales exposiciones de hoy** (los dispositivos con un hecho persistente grave, cada uno
  con su motivo más fuerte; [cómo se ordena](concepts.md#principales-exposiciones-de-hoy); la ventana del dispositivo muestra todos los
  motivos), **Alertas recientes** y **Hallazgos que requieren atención**. Las tres columnas tienen el mismo número de filas (de
  dos a cinco), así que una lista corta nunca deja un hueco; **Mostrar todo** abre la página completa.
* **Tendencias** (plegadas por debajo de una pantalla de 1.000 px; el encabezado las abre), con el periodo a la derecha de la
  primera línea interior (las últimas 24 horas de forma predeterminada, 7 días, 30 días): **Dispositivos en línea** (con los
  dispositivos del registro como línea discontinua; el espacio entre ambas son los desconectados), **Dispositivos nuevos**,
  **Dispositivos por tipo** (una sola barra; una parte o su leyenda abre Dispositivos con ese tipo, y **Dispositivos OT** abre
  la página OT), **Tráfico** (recibido y enviado fuera de la red; necesita `--flows`) y **Alertas generadas**, y después
  **Dispositivos con más tráfico** y **Postura**. Los dispositivos con más tráfico son totales desde la línea base de tráfico
  de cada dispositivo, no de un periodo (pase el puntero por una barra para ver el inicio propio de ese dispositivo); la
  pasarela y este host de supervisión se excluyen automáticamente, y **×** oculta un dispositivo para todos. La postura es
  siempre de 30 días.

Un gráfico temporal es un solo control: señálelo, tóquelo o llegue a él con **Tab** y elija una hora con **←**, **→**,
**Inicio** y **Fin**. La línea bajo el gráfico dice esa hora, su valor y lo que abre un clic. Una barra de **Dispositivos
nuevos** abre Dispositivos reducido a los dispositivos vistos por primera vez entonces, y una barra de **Alertas generadas**
abre la página Alertas reducida a las alertas generadas entonces (cada uno con una insignia que lo dice; un clic con el ratón
lo abre de inmediato, un toque muestra primero la línea con su enlace, **Intro** lo abre desde el teclado). Las barras de estos
dos gráficos se cuentan a partir de las horas de primera visión de los dispositivos y de las horas propias de las alertas, igual
que se recortan las listas, de modo que una barra y su lista dan la misma cifra. **Mostrar como lista**, debajo, enumera cada
hora que no esté vacía. Un punto pasado de **Dispositivos en línea** y una barra de **Tráfico** no abren nada y dicen por qué:
para una hora pasada solo se guardan los recuentos, no qué dispositivos estaban en línea ni qué dispositivo envió los bytes (los
dispositivos con más tráfico muestran los dispositivos).

Las partes de Tendencias se leen cuando se acercan a la pantalla, y de nuevo como máximo una vez por minuto mientras están en
ella y la pestaña del navegador no está oculta (otro periodo u otro sitio se leen de inmediato); el resumen de IA se lee también
como máximo una vez por minuto. Las cifras y Requiere atención siguen la actualización habitual de la consola. Una parte que no
se pudo leer lo dice, con **Intentar de nuevo**, y conserva lo que mostraba antes: nunca se muestra como vacía ni como
desactivada.

![Dispositivos con más tráfico](../../docs/img/top-talkers.png)

Las cifras y las listas se dibujan a partir del estado que la consola ya tiene; las tendencias solo cuestan sus propias
solicitudes cuando usted se desplaza hasta ellas. Las demás pestañas siguen a un clic en la barra lateral.

## Tablas: columnas

Cada tabla con cuatro columnas o más tiene un botón **Columnas** encima. **Marque** las columnas que quiera ver, **muévalas**
con las flechas (o arrastrando un encabezado sobre otro) y **cambie el tamaño** de una arrastrando el borde derecho de su
encabezado (allí se muestra una línea fina cuando el puntero está sobre el encabezado; haga doble clic en el borde para ajustar
la columna a su contenido, o use las flechas izquierda y derecha sobre él). **Restablecer columnas** lo devuelve todo a su sitio.
Su elección se guarda **solo en este navegador**, por tabla: no cambia lo que ve nadie más, y borrar los datos del sitio en el
navegador la restablece. Ordenar por un encabezado funciona como antes, y la disposición se mantiene mientras las listas se
actualizan.

Una lista nunca se desplaza lateralmente (la página [Tráfico](traffic.md) es la única excepción, por diseño): cuando las columnas
que eligió no caben en el ancho de la pantalla, se omiten primero las menos importantes (en Dispositivos: suposición de sistema
operativo, tipo, MAC, puertos abiertos, ubicación, visto por última vez, fabricante y riesgo, y después IP) y una línea bajo la
lista las nombra; en una pantalla más ancha vuelven. Las columnas que redimensionó a mano se mantienen como las puso.

## Dispositivos

![Dispositivos](../../docs/img/devices.png)

Todos los dispositivos encontrados. Columnas: punto de en línea, puntuación de riesgo, IP, MAC, fabricante, nombre (con su
icono), tipo, ubicación, suposición de sistema operativo, puertos abiertos, visto por última vez. Haga clic en un encabezado
para ordenar; escriba en el cuadro de filtro para buscar IP, MAC, nombres, responsables, números de serie, etiquetas y más. Un
dispositivo con más de una dirección muestra las demás en una segunda línea bajo su IP (recortadas para que quepan; pase el
puntero para leerlas todas).

* **Agrupar por** (tipo, ubicación o responsable) divide la lista en secciones, cada una con su recuento; un dispositivo sin
  nada introducido en ese campo queda en un grupo «unset» al final. La ordenación sigue funcionando dentro de cada grupo.
* **Filtros** combina varias condiciones a la vez (tipo **y** ubicación **y** fabricante **y** responsable **y** una subcadena
  de la suposición de sistema operativo): una insignia en el botón muestra cuántas hay puestas; **Borrar filtros** las
  restablece.
* **solo en línea** oculta los dispositivos silenciosos; **requiere revisión** muestra la
  [cola de revisión](asset-management.md#la-cola-de-revisión). Ambos, y **No gestionado por ninguna herramienta** (abajo), están en
  el menú desplegable **Filtros**, así que la fila de controles es de una sola línea a partir de 1280 px de ancho; la insignia de
  **Filtros** los cuenta junto con las demás condiciones.
* **No gestionado por ninguna herramienta** responde a *¿qué hay en mi red que nada gestiona?* a partir de lo que DENIS ya sabe:
  los dispositivos que ninguna herramienta de gestión, directorio, escaneo o endpoint notifica, y que ningún switch o conector
  lee DENIS. Dice *No se puede determinar* donde no se pudo consultar una herramienta, y nunca llama a un dispositivo así
  gestionado ni no gestionado ([detalles](coverage.md#no-gestionado-por-ninguna-herramienta)).

![No gestionado por ninguna herramienta](../../docs/img/not-managed.png)

* **Devices CSV** e **Importar CSV** son botones contiguos; **+ Añadir dispositivo** añade uno a mano.

La agrupación y los filtros son por navegador, como las columnas de las tablas; reducen lo que se muestra, no lo que se exporta
(**Devices CSV** siempre exporta todos los dispositivos).

**Dispositivos previstos** (4.8.0). Un dispositivo que está pedido pero aún no está en la red es un *dispositivo previsto*, un
registro propio aparte del registro de activos. La vista Previsto tiene su propia cabecera (el recuento, y **+ Añadir dispositivo
previsto**, **Importar CSV…**, **Plantilla CSV** y **Exportar CSV** a la derecha); el primer control de la fila de debajo es un
switch de dos botones, **En la red** y **Previsto**; la vista Previsto los enumera por estado o por fecha prevista, y la tabla
de dispositivos nunca enumera ninguno. Las direcciones son `#assets`, `#assets/planned`, `#assets/planned/arrivals` y
`#assets/planned/import`. Detalles: [Gestión de activos](asset-management.md#dispositivos-previstos).

La **puntuación de riesgo** (0–100) se explica factor por factor en la página del dispositivo: servicios expuestos (Telnet,
RDP…), lo bien identificado que está el dispositivo y sus alertas abiertas. Los dispositivos que usted clasifica como *críticos*
pesan más.

### Un dispositivo

![La ventana grande del dispositivo con datos de demostración: la sección Resumen con la prioridad, por qué es una de las principales exposiciones, hallazgos e información del dispositivo; las demás secciones son Alertas e incidentes, Red, Tráfico e Historial](../../docs/img/device-detail.png)

Todo lo que DENIS sabe: sus datos (responsable, número de serie, garantía…), lo que *descubrió* y la **evidencia que hay tras
cada suposición** («Por qué esta suposición»), el historial de IP, los puertos abiertos, la **línea base de tráfico** aprendida
(destinos, puertos, volumen y horas de actividad habituales), sus alertas y el **historial de cambios** de sus ediciones. Un
dispositivo de la lista de Principales exposiciones del Panel tiene además una sección **Por qué es una de las principales
exposiciones** en su Resumen, línea por línea.

Un clic en un dispositivo lo abre en una **ventana grande** con cinco secciones a la izquierda (Resumen, Alertas e incidentes,
Red, Tráfico, Historial; Evidencia y Fuentes son dos tarjetas al final de Resumen, abiertas hasta que las cierre; las tarjetas
se colocan en dos columnas sin huecos, Tráfico es una columna; Tráfico y Red se leen a mano hasta que elija un intervalo de
Actualización automática, el mismo menú que la página Tráfico); Escape o **×** la cierran, y **Anterior** y **Siguiente**
(teclas **K** y **J**) recorren la lista desde la que se abrió. El icono al principio de una fila (o Mayús con un clic) muestra
en su lugar una **barra lateral rápida** más estrecha junto a la lista; púlselo de nuevo para cerrarla. Las acciones poco usadas
(este es el mismo dispositivo que…, separar, desvincular, Eliminar) están en **Más**. En un teléfono un toque abre la ventana a
pantalla completa. Detalles: [Abrir un dispositivo](asset-management.md#abrir-un-dispositivo).

La sección **Historial** es una lista con todo lo que DENIS sabe del dispositivo, lo más reciente primero: sus direcciones, los
puertos de switch y las VLAN en los que se vio, primeros contactos, alertas, incidentes y lo que se le hizo. Elija un grupo o un
periodo para reducirla; no se guarda nada para ella, se lee de lo que DENIS ya conserva
([detalles](asset-management.md#la-sección-historial)). El cuadro de búsqueda responde además a *quién tenía esta dirección
entonces*: escriba `10.0.20.15 @ 2026-10-21 14:02`.

![La sección Historial de la ventana grande del dispositivo: las direcciones, contactos, alertas, incidentes y respuestas del dispositivo en orden temporal, con filtros encima de la lista](../../docs/img/device-timeline.png)

### Editar un dispositivo

![Editar un dispositivo](../../docs/img/edit-asset.png)

Nombre, icono, tipo de dispositivo, estado, criticidad, responsable, departamento, ubicación, zona, nivel Purdue, etiqueta de
activo, número de serie, modelo, proveedor, fechas de compra y de garantía, etiquetas y sus propios campos personalizados.
**Silenciar notificaciones hasta** detiene las alertas por chat o correo sobre este dispositivo concreto hasta una fecha (para un
banco de pruebas o trabajos planificados); las alertas se siguen mostrando en la consola. Guardar marca el dispositivo como
revisado. El descubrimiento nunca sobrescribe lo que usted escribió.

La fila del icono muestra el icono actual con **Cambiar…** justo al lado; eso abre una ventana con los más de 120 iconos agrupados
por clase y un cuadro de búsqueda, y **Automático** deja que DENIS elija según el tipo de dispositivo. Elegir un icono establece
el tipo de dispositivo correspondiente; el tipo de dispositivo es una lista (primera entrada: *Automático (detectado: …)*).

![Elegir un icono](../../docs/img/icon-picker.png)

## Alertas

![La página Alertas con datos de demostración: su propia página en la entrada Alertas del menú, con las alertas abiertas, su puntuación, tipo, dispositivo y lo que ocurrió, y un enlace al incidente al que pertenece una alerta](../../docs/img/alerts.png)

**Alertas** es la lista de todas las señales; el número a su lado en el menú son las alertas abiertas (sin confirmar y
no silenciosas; también las antiguas, hasta 1000, y después la página dice que hay más), en color neutro, porque una
alerta por sí sola no es una llamada a una persona. La cabecera de la página dice cuántas están abiertas y cuántas de
ellas pertenecen a un incidente, con un enlace a [Incidentes](#incidentes). Cada alerta es **una fila de dos líneas**
(54 px): gravedad y puntuación, la frase única (con la insignia *Incident #N*), después el dispositivo, el tipo y la
hora, y **Confirmar**; los motivos de la puntuación están en el cuadro de diálogo de la alerta, no en la fila. *Filas
compactas* (un interruptor de la fila de controles, guardado por persona) la reduce a una línea de 36 px. La
ordenación es un menú de la fila de controles (por prioridad, las más recientes, la puntuación más alta, tipo,
dispositivo, lo que ocurrió). Una fila que pertenece a un incidente lleva una insignia *Incident #N* que lo abre;
**Solo alertas fuera de incidentes** oculta esas filas. Las respuestas en espera y las preguntas de Autopilot aparecen
en tarjetas en la parte superior de esta página.

Cosas que cambiaron, puntuadas de 0 a 100 (alta ≥ 70, media ≥ 50, baja ≥ 30; por debajo de la puntuación mínima un suceso solo
se registra). Haga clic en una alerta para ver la historia completa:

![Una alerta](../../docs/img/alert-dialog.png)

el nombre de la regla como título, la frase única, los datos (dispositivo, destino, lo que se vio, cuántas veces antes), tres
líneas de orientación (*Si es real*, *Normal si*, *Siguiente paso*) y secciones cerradas para *Investigar*, *Puntuación y
detalles de la regla* y *Notificaciones* ([la disposición](alerting.md#el-cuadro-de-diálogo-de-la-alerta)). **Confirmar** una alerta cuando se
haya atendido, con un motivo opcional (resuelto / falso positivo / comportamiento esperado); las alertas confirmadas ya no
cuentan para la puntuación de riesgo de un dispositivo. Marque varias filas para confirmarlas juntas, o **Confirmar todo**. El
mismo tipo de alerta repetido para el mismo dispositivo se pliega en una fila («×12, recurrente desde…») que se expande al hacer
clic. **Más → Silenciar esta regla para este dispositivo…** (administradores; *No volver a alertar por esto* antes de la 4.6.0)
detiene esa regla para ese dispositivo sin pasar por la página Reglas; las alertas posteriores no se guardan, durante el tiempo
que elija. **Esto es normal…** (editores y administradores) cierra la alerta como comportamiento esperado y mantiene las alertas
posteriores similares fuera de la lista de alertas durante el tiempo que elija (90 días de forma predeterminada), para esta regla
en este dispositivo, para este dispositivo y destino, o para todo lo corriente del dispositivo. No se elimina nada: las alertas
silenciosas se siguen guardando y contando, y un administrador quita la excepción en *Reglas → Suprimidas por «Esto es normal»*
([detalles](detection-rules.md#esto-es-normal-y-qué-tan-útil-es-cada-regla)).

![Esto es normal](../../docs/img/this-is-normal.png)

Con un proveedor de IA configurado, aparece en el cuadro de diálogo **Pedir la opinión de la IA** (*Evaluar y explicar con IA*
antes de la 4.6.0): un clic da la propia estimación de riesgo y clasificación de la IA, su razonamiento y lo que sugiere
comprobar, además (para las alertas sobre un cambio respecto a la línea base de un dispositivo) de una explicación del cambio de
comportamiento. La respuesta es un panel cerrado cuya cabecera dice el riesgo en palabras; nunca mueve los datos. La orientación
propia de DENIS dice lo que significa la alerta y lo que ocurre si se ignora, así que las versiones de la IA de esas dos cosas no
se muestran. A la IA se le dice qué clase de dirección es cada una de las direcciones de la alerta (este dispositivo, privada y
si está en una red supervisada, o pública), así que no llama externa a una dirección privada.
Los editores pueden seguir hablando de la alerta bajo esa respuesta (*Hacer una pregunta sobre esta alerta…*, hasta seis
preguntas por hilo): elija una pregunta sugerida o escriba una, y añada **Lo que sé** (un dato que solo usted tiene, como «el
teléfono se apagó justo después de esto»), que se envía con la pregunta como afirmación no verificada y nunca cambia la gravedad
ni la puntuación propias de DENIS.
**What will be sent** muestra el texto exacto antes de que salga. La conversación no se conserva cuando cierra la alerta; marque
*Guardar también esto como nota en la alerta* (o use *Guardar solo la nota*) para poner su nota en *Historial*, donde la lee todo el que
pueda ver la alerta. **Continuar en «Preguntar a DENIS»** lleva la alerta al panel de Preguntar a DENIS.
**CSV de alertas** (un botón junto a *mostrar confirmadas*) exporta la lista. Una barra de **Alertas generadas** del Panel abre
la página Alertas reducida a las alertas generadas en esa hora, mostrando también las confirmadas, con una insignia **Generadas {from} –
{to}** (**×** la quita); la dirección es `#alerts/time/<since>-<until>` (segundos Unix, el final no incluido), y una hora
más antigua que las alertas que tiene la consola se lee del servidor.

Un cuadro de diálogo de una alerta que pertenece a un incidente empieza con **Parte del incidente #N: title
(status).** y un enlace **Abrir el incidente**. **Mostrar estas N alertas en la lista de alertas**, en un incidente
(dirección `#alerts/incident/<id>`), reduce la lista a las alertas de ese incidente, mostrando también las
confirmadas, con una insignia **Incident #N** (**×** la quita). Las direcciones `#alerts/<id>` y `#incidents/<id>` son
formas cortas de `#alert/<id>` y `#incident/<id>`; todas las direcciones que funcionaban antes siguen funcionando. Una
alerta que no está en la lista cargada se busca entre las 10 000 más recientes; cuando no se encuentra allí, un
mensaje lo dice (4.10.1).

**Investigar**, una sección plegable del mismo cuadro de diálogo, muestra la alerta en su contexto: los demás sucesos del
dispositivo una hora antes y después, lo que DENIS registró entre el dispositivo y la otra parte de la alerta, qué otros
dispositivos contactaron con esa misma parte y el incidente al que pertenece. El tráfico entre dos de sus propios dispositivos
solo aparece allí con el tráfico este-oeste activado (Ajustes → Captura → Interfaz de red; desactivado de forma predeterminada).
Cada fila de relación dice quién abrió la conexión (**Iniciada por**: este dispositivo, la otra parte o desconocido, confirmado o
supuesto, con una sugerencia emergente), y su flecha lo sigue, o apunta en ambos sentidos cuando se desconoce. Consulte
[Relaciones](concepts.md#relaciones-y-la-sección-investigar).

Una alerta de una **conexión desde Internet** (`inbound_from_public`) tiene su propia sección en el cuadro de diálogo con la
evidencia por origen: dirección, nombre, país, red, marca de lista de amenazas, servicio y puerto, intentos y negociaciones
completadas, visto por primera y última vez, bytes en cada sentido y los demás dispositivos a los que llegó. Los administradores
pueden marcar el puerto como esperado desde allí con un clic; la red de origen la cubre **Permitir este proveedor**. Consulte
[Reglas de detección](detection-rules.md#inbound_from_public-se-ha-conectado-una-dirección-pública-necesita---flows).

Cualquier dirección IP pública que mencione la alerta tiene su propia sección **Contexto de red**: la dirección, su país/ASN/ISP
(o «private»/«loopback»/etc. para una que no sea pública), el nombre de host del DNS inverso y (haga clic) un panel de detalle
completo con las coordenadas, el tipo de conexión y qué base de datos GeoIP respondió. Consulte
[Enriquecimiento de IP](#enriquecimiento-de-ip) más abajo para saber de dónde vienen estos datos y cómo configurarlo. La misma sección
aparece en la página Eventos (cuadro de diálogo idéntico) y, para el historial de una dirección, en el panel propio del
dispositivo.

## Incidentes

![La página Incidentes, con un incidente abierto: su estado, la cronología de sus alertas, los dispositivos implicados y los botones para confirmarlo o resolverlo](../../docs/img/incidents.png)

**Incidentes** es su propia página en el menú, justo después de Alertas (el número rojo sobre ella cuenta los incidentes abiertos
que necesitan a una persona: *Actuar ahora* o *Investigar hoy*). Las alertas relacionadas se agrupan en un incidente con su propia
prioridad (*Actuar ahora* / *Investigar hoy* / *Revisar* / *Puede esperar*), de modo que un dispositivo que pasa por varias fases de
un problema es una sola fila en la que trabajar en lugar de varias repartidas por la página [Alertas](#alertas). La línea de arriba
dice cuántos están abiertos y cómo se clasifican; los botones de debajo (*Abierto*, *Confirmado*, *Resuelto*, *Todos*, cada uno con
su recuento, una lista en un teléfono) eligen cuáles enumerar. Una alerta que se queda sola permanece sin más en Alertas: los
incidentes nunca ocultan ni sustituyen nada allí. Una respuesta que espera su aprobación permanece en la página Alertas; mientras
haya una esperando, una línea de Incidentes lo dice y enlaza con ella. Haga clic en un incidente para ver su cronología, los
dispositivos implicados, los hallazgos en esos dispositivos y, con un proveedor de IA configurado, **Evaluar consecuencias con IA**;
bajo la cronología, **Mostrar estas N alertas en la lista de alertas** abre Alertas reducida a ese incidente
(`#alerts/incident/<id>`). Un incidente se trabaja en tres pasos (*Abierto*, *Confirmado*, *Resuelto*), cada uno registrado con quién
y cuándo; **Resolver…** necesita un motivo, y nada de lo que haga con un incidente cierra nunca un hallazgo. Todos los detalles,
incluido qué activa la agrupación y cómo llegan los incidentes a sus canales de notificación, en [Incidentes](incidents.md).

## Hallazgos

![Hallazgos](../../docs/img/findings.png)

La página se abre con los hallazgos (los primeros 30, y después **Show 30 more**), después **Elementos de trabajo** y después los
riesgos aceptados. El tiempo tras el cual DENIS confirma una corrección de comportamiento es un enlace en la cabecera de
*Elementos de trabajo* (administradores), no un ajuste de la página.

Cada hallazgo es una fila: su gravedad, su título con el número de dispositivos y la fecha en que se vio por primera vez, una línea
de evidencia y los botones **Comprobar de nuevo** y **Aceptar este riesgo…**. **Detalles** abre por qué importa, qué hacer, la
evidencia de cada dispositivo, las insignias de los dispositivos y los incidentes en los que intervinieron.

Debilidades persistentes y problemas de mantenimiento que permanecen hasta que se corrige la causa: Telnet o RDP abiertos, un
dispositivo marcado como *perdido* que sigue en la red, dispositivos críticos sin responsable, dispositivos que nadie ha revisado,
garantías a punto de caducar. Los dispositivos con el mismo problema se agrupan, cada grupo con por qué importa y qué hacer
([lista](detection-rules.md#hallazgos-problemas-permanentes-con-una-solución)).

Los hallazgos sobre versiones de software (soporte terminado, un rango explotado conocido) enumeran, por dispositivo, el producto, la
versión que se leyó de su banner y lo que significa ([detalles](detection-rules.md#versiones-de-software-fin-de-soporte-y-exploits-conocidos)).

Cada hallazgo tiene dos botones. **Comprobar de nuevo** (editores y administradores) vuelve a mirar: DENIS escanea los
dispositivos en ese momento y le dice,
dispositivo por dispositivo, si el problema ha desaparecido. **Aceptar este riesgo…** (administradores) registra una
decisión de convivir con
él, con un motivo y, normalmente, una fecha de fin; el dispositivo sale del hallazgo y aparece más abajo en **Riesgos aceptados**, con
quién lo aceptó y por qué ([detalles](detection-rules.md#verificar-una-corrección-y-aceptar-un-riesgo)).

![Riesgos aceptados](../../docs/img/accepted-risks.png)

**Orden de trabajo** (4.11.0), la segunda vista de la página, ordena lo que está abierto en cuatro carriles: *Corregir
primero*, *Verificar*, *Planificar* y *Confirmar corrección*. Cada fila dice por qué está donde está, y los
dispositivos que un solo cambio corregiría están en una misma fila ([cómo se deciden los
carriles](concepts.md#orden-de-trabajo)). **Cobertura** y **Postura** se describen en [Cobertura de controles e
historial de postura](coverage.md).

## Reglas

![Reglas](../../docs/img/rules.png)

Cada detección con lo que hace, lo que necesita, si está activada, su peso (`0` = desactivada, `2` = el doble de alta), sus umbrales y
una puntuación mínima propia, además de **excepciones** (dispositivos, tipos de dispositivo, etiquetas o redes sobre los que una regla
calla), sus propias **reglas IT** (qué dispositivos pueden hablar con qué direcciones y puertos) y sus propias **reglas OT**. La página
muestra IT y después OT; en cada una, primero van sus propias reglas y las incluidas van a continuación en grupos temáticos, cerrados
salvo que hayan alertado en los últimos 7 días. Una barra en la parte superior busca (`/`), filtra y tiene un único menú **+ Nueva
regla**; el interruptor de una regla se guarda de inmediato, mientras que Más bajo / Normal / Más alto y los umbrales pasan por una
barra de guardado. **+ Nueva regla IT** y **+ Nueva regla OT** abren un cuadro de diálogo que se lee como una frase, con plantillas, una
vista previa de lo que habría hecho la regla y un Deshacer tras guardar
([detalles](detection-rules.md#sus-propias-reglas-reglas-de-ti-y-reglas-de-ot)). Todos pueden leer la página; los administradores la cambian. Los
cambios se aplican en segundos, sobreviven a los reinicios y se escriben en el registro de auditoría
([detalles](detection-rules.md)). Los administradores encuentran además aquí **Continuar el modo de aprendizaje** y **Olvidar todos los
datos de referencia aprendidos**, y pueden exportar los ajustes de las reglas como archivo e importarlos en otro sitio.

Hay dos secciones más encima de la lista. **Suprimidas por «Esto es normal»** enumera lo que el botón de arriba mantuvo en silencio, con
una forma de retirar cada excepción. **Qué tan útil es cada regla** cuenta, por regla, cuántas alertas generó y qué fue de ellas
(atendidas, marcadas como normales, cerradas automáticamente, con actuación, aún abiertas tras una semana), para 30 o 90 días, con un
CSV; solo cuenta, nada sale del sistema, y una regla cuyas alertas rara vez provocan actuación recibe una sugerencia de silenciarla
([detalles](detection-rules.md#esto-es-normal-y-qué-tan-útil-es-cada-regla)). El recuadro **Protección del rendimiento** de arriba dice lo
que hace DENIS cuando una regla retrasa la detección: pausar esa regla y decirlo (lo predeterminado para sus propias reglas IT y las
incluidas más recientes), o mantenerla en marcha; de las reglas industriales solo se avisa salvo que elija otra cosa
([detalles](detection-rules.md#cuando-la-detección-está-sobrecargada)).

![Qué tan útil es cada regla](../../docs/img/rule-outcomes.png)

La página tiene una segunda vista, **Excepciones, riesgos aceptados y línea base** (una subentrada del menú): todos los lugares en los
que se ha indicado a una regla o un hallazgo que calle, y todos los destinos de la línea base aprendida, agrupados por dispositivo en una
sola lista con búsqueda. Quitar algo aquí tiene exactamente el mismo efecto que quitarlo donde se añadió.

## Cumplimiento

![Cumplimiento](../../docs/img/compliance.png)

Lo completo que está su registro (revisado, con tipo, con responsable, clasificado, niveles Purdue) y cómo se corresponden las
capacidades de DENIS con los controles de **CIS Controls v8**, **NIST CSF 2.0**, **IEC 62443-3-3**, **NIST SP 800-82** (a través de sus
controles NIST SP 800-53), **ISO/IEC 27001:2022 Annex A**, **NIS2 Article 21**, **DORA**, **PCI DSS v4.0**, la **HIPAA Security Rule**,
**SOC 2** (Trust Services Criteria) y **CMMC 2.0** (a través de NIST SP 800-171): cuáles están implantados, en parte o todavía no, y por
qué. Es evidencia para su propia evaluación, no una certificación. Imprima la página para conservarla. Desde la 4.5 los controles de
supervisión cuentan como implantados solo mientras el detector está realmente en marcha (cuando últimamente no ha ejecutado su
comprobación periódica dicen *parcial*, con el motivo). Un control para juzgar el cual no hay evidencia dice **no evaluado** con el
motivo, nunca *implantado*: en una consola que todavía no ha visto ningún dispositivo (sin captura en marcha y sin que ningún sitio haya
entregado datos), todos los controles que se apoyan en lo que se ve, y la segmentación cuando no hay ningún dispositivo industrial ni
zona o política que juzgar (antes de la 4.5 decía *implantado*). Los controles que se apoyan en ajustes (el registro de auditoría, el
segundo paso de inicio de sesión, la entrega de alertas) conservan su estado. Una medida sin nada que contar muestra *n/d* en lugar de
100 %. Los encabezados de grupo cuentan *implantado* entre los controles evaluados y nombran aparte los no evaluados. El mismo estado está
en la API (`not_applicable`, y `not_applicable: true` en una medida) y en los informes guardados.

## Red

*Red* es un grupo del menú de la izquierda con nueve páginas: **Mapa**, **Equipos**, **Direcciones**, **Comprobaciones de servicio**,
**Inicios de sesión**, **Mensajes de registro**, **Cambios de configuración**, **Respuesta** y **Configuración de red**
([Comprobaciones de servicio](service-checks.md), [Contabilidad RADIUS](radius-accounting.md) y
[Cambios de configuración](config-changes.md) describen tres de ellas).

El **Mapa** dibuja su equipo (switches, cortafuegos, routers, puntos de acceso, controladores) con los cables entre ellos, el lado de
Internet arriba, y los dispositivos bajo cada puerto de switch o punto de acceso; a partir de 40 dispositivos en un sitio se agrupan en
una caja que puede abrir. Desplácelo y amplíelo con el ratón, un pellizco en el trackpad o los botones +/-; **Ajustar** muestra todo;
arrastre una caja para colocarla; **Ocultar del mapa** quita ruido (no se elimina nada); la búsqueda, los filtros y un minimapa hacen
usable un sitio grande; **Pantalla completa** da toda la ventana al mapa. Haga clic en una caja para ver sus detalles, sus puertos y las
acciones que puede realizar sobre ella. Cada cable dice cómo lo conoce DENIS: confirmado (el equipo lo anuncia por LLDP o CDP), una
mejor estimación a partir de las tablas de reenvío, o fijado a mano ([detalles](switches.md)). Los administradores guardan la
disposición para todos (se guarda sola); los demás pueden reorganizar el mapa para su propia vista. Una búsqueda muestra solo por ahora un
dispositivo de un grupo cerrado o de una caja oculta: la disposición guardada no cambia. La imagen muestra una red de ejemplo
generada con sus grupos: está seleccionada la caja *18 Wi-Fi clients*, bajo el punto de acceso en el que están, y el panel lateral los
enumera.

![El mapa de la red, con un grupo de clientes Wi-Fi bajo su punto de acceso](../../docs/img/network-map.png)

Con el teclado, llegue a una caja con el tabulador y pulse Intro para seleccionarla; después las flechas la mueven 10 px (Mayús: 50). En
una pantalla táctil, un dedo desplaza (o arrastra una caja) y dos dedos pellizcan para ampliar. Con más de 1.500 dispositivos abiertos a
la vez, los dispositivos se dibujan en un lienzo bajo el mapa para mantenerlo rápido; se les puede seguir haciendo clic, arrastrando y
moviendo con las flechas, pero un dispositivo dibujado así no tiene sugerencia emergente ni está en el orden de tabulación del teclado
(use el cuadro de búsqueda).

**Equipos** es una tabla: cada switch que DENIS lee y cada cortafuegos, controlador o plataforma en la nube a través del cual actúa, con
su estado en palabras, cuándo se leyó por última vez y lo que DENIS puede hacer con él. Abra una fila para ver los puertos en una
cuadrícula; la fila de un controlador (UniFi, Meraki) se abre en los puntos de acceso y switches que gestiona, solo para lectura, con el
número de clientes que lleva cada uno. La etiqueta *Experimental* marca un producto a través del cual DENIS todavía no puede actuar sin los
ajustes de laboratorio ([qué se verificó](nac/validation.md)). Un administrador de toda la instalación puede guardar
ahí, cifrados, los archivos de configuración de un equipo (**Archivos de configuración…**, 4.11.0;
[detalles](config-files.md)).

![Equipos](../../docs/img/equipment.png)

**Direcciones** enumera sus redes supervisadas con cuántas de sus direcciones se vieron en un dispositivo en los últimos 7, 30, 90 o 365
días, cuántas están sin registro y dónde DENIS no puede determinarlo; *Mostrar direcciones* abre la lista de una red
([qué significa «sin registro»](asset-management.md#direcciones-de-sus-redes)).

![La fila de un controlador abierta: el punto de acceso que gestiona y cuántos clientes lleva](../../docs/img/network-equipment.png)

**+ Añadir equipo…** empieza por el producto: DENIS pide entonces solo lo que ese producto necesita, prueba la conexión y dice lo que puede
hacer con él (leer los cables, situar dispositivos en puertos, bloquear, poner en cuarentena, terminar sesiones). Escriba un fabricante o
producto en el cuadro de búsqueda o elija una tarjeta; una pasarela que DENIS ya ha visto se sugiere arriba. *Cualquier switch con SNMP*
lee cualquier switch gestionado con las tablas estándar; sus acciones de puerto son Experimental. *No lo sé* pregunta a una dirección qué
es (SNMP, su página web, LLDP); en una consola arrancada solo en modo pasivo dice de antemano que la sonda igualmente contacta con esa
dirección (una acción explícita y auditada, no rechazada).

![Añadir equipo: elija el producto](../../docs/img/network-add-equipment.png)

**Configuración de red** es la configuración guiada en siete pasos: *Descubrir* (lo que DENIS ya ha encontrado, pasivamente), *Confirmar la
puerta de enlace*, *Añadir equipo*, *¿El mismo dispositivo?* (interfaces de una máquina), *Cables de los que DENIS no está seguro*,
*Credenciales de escritura* y *Prueba en seco*. Cada paso se puede volver a abrir después. Un conector cuya prueba no pudo probarlo de verdad
(*No se puede probar antes de una acción real*) deja *Credenciales de escritura* esperándole: DENIS todavía no puede actuar a través de él.
No se escribe nada en el equipo antes de que usted pulse un botón propio, y la prueba en seco solo pregunta qué es posible.

![Configuración en siete pasos](../../docs/img/network-setup.png)

**Respuesta** empieza con una franja: si la aplicación está activada, el límite por hora, lo que su cuenta puede hacer y si se permiten las
acciones experimentales. Debajo están todas las respuestas en vigor (*Bloqueado actualmente por DENIS*, con **Release**, **Ampliar** y
**Detalles**), las respuestas que esperan su aprobación y los dispositivos «No tocar» ([Aplicación](enforcement.md)). La imagen usa datos de
sustitución, porque una consola de demostración nunca activa la aplicación.

![Red → Respuesta: la franja, las respuestas en vigor y los dispositivos «No tocar»](../../docs/img/network-response.png)

## Zonas

Cómo se supone que está dividida su red y si el tráfico se atiene a ello ([Zonas y políticas](segmentation.md)). Cualquiera con acceso a la
consola puede mirar; los administradores crean y editan. Tres vistas:

* **Matriz** (la predeterminada): cada par de zonas con lo que cruzó entre ellas en la ventana elegida (último día, 7 o 30 días): una
  infracción, tráfico sin revisar, permitido o nada visto. Haga clic en una celda para ver lo que hay detrás y, como administrador, para
  permitir o denegar ese par.
* **Zonas**: los grupos de dispositivos con nombre, con su nivel de confianza, los valores predeterminados de entrada y salida y cuántos
  dispositivos contiene cada uno; *Añadir una zona…* (administradores).
* **Políticas**: las políticas de zona y las listas de permitidos, y sus reglas IT y OT que usan una zona, cada una con su historial.

Nada de aquí bloquea nada por sí solo. Una política solo puede alimentar un bloqueo cuando un administrador además la marca para aplicación
automática, que es experimental y está desactivada de forma predeterminada ([Aplicación, automatización](enforcement.md#automatización)).

## OT

![OT](../../docs/img/ot.png)

Para redes industriales ([Guía de OT](ot-guide.md)): dispositivos industriales con su nivel Purdue, su zona y los protocolos que hablan (S =
responde solicitudes, C = las envía), la **matriz de comunicaciones** (quién habla con quién por Modbus, S7, EtherNet/IP, DNP3, BACnet, OPC
UA, IEC 104, con recuentos de lecturas, escrituras y comandos de control), las funciones que usa cada camino (**Comandos vistos**: haga clic
en uno para que se le avise cada vez que se envíe) y las alertas OT abiertas. Filtre por *writes / control commands only* para ver quién puede
cambiar un proceso.
Bajo la matriz, *Archivo de ingeniería (IEC 61850 SCL)* importa el archivo SCL de una estación (administradores) y muestra qué publicadores y
servidores observados figuran en él y qué IED proyectados no se han visto ([Guía de OT](ot-guide.md#importación-scl-archivo-de-ingeniería-iec-61850)).

## Software

Cada producto y versión que DENIS ha leído de un banner de servicio (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), agrupado por software en lugar de
por dispositivo, con un estado por fila: explotado conocido, fin de soporte, fin de soporte próximo o sin problemas conocidos; los mismos datos
que comprueba la página Hallazgos, vistos en toda la flota. Haga clic en un recuento de dispositivos para ver qué dispositivos ejecutan esa
versión.

## Servicios de IA

Una página del grupo *Gobernanza*, justo después de *Software* (4.8.0; las direcciones son `#ai-services` y `#ai-services/<service id>`, que abre
un servicio desplegado). Cualquier lector puede abrirla. Responde a *¿qué servicios de IA usan los dispositivos de mi red y qué decidí sobre cada
uno?* No es una función con etiqueta: es un registro opcional, como el DNS pasivo, y no lleva ninguna marca *Experimental*.

* **Una fila por servicio de IA** que se usó en el periodo elegido (7 o 30 días): el servicio con su proveedor y su clase y si la fila de la lista
  está *documentado* o es una *mejor estimación*, **Su decisión**, el número de dispositivos, usuarios y sitios, visto por primera y última vez, los días
  en que se usó (una tira de días con su frase) y los bytes enviados y recibidos. Los bytes van marcados con **≈**: se cuentan por la dirección que
  un dispositivo consultó, así que son una mejor estimación, y la página dice *no se cuenta* mientras el seguimiento de conexiones está
  desactivado. Haga clic en el nombre de un servicio para desplegar los dispositivos que lo usaron, con su sitio, departamento, tipo, días, bytes y
  cómo los vio DENIS (respuesta DNS o nombre de servidor TLS), y un enlace que abre la ventana del dispositivo.
* **Su decisión** es *Permitido*, *No permitido* o *Sin revisar*, cada una con una marca, la palabra y una forma de borde, nunca solo el color. Un
  administrador de toda la instalación la cambia en la fila (se guarda de inmediato y un aviso ofrece **Deshacer**; con un sitio elegido cambia la
  decisión propia de ese sitio, e *Igual que en todas partes* la quita); los demás la ven. Una decisión cambia las alertas, no el tráfico: no se
  bloquea nada. La página funciona para las decisiones incluso mientras el resumen está desactivado.
* **Filtros**: búsqueda (servicio o proveedor), el periodo, sitio, departamento, tipo de dispositivo y la decisión.
  **Exportar CSV** da una línea por dispositivo, servicio y día ([API](api.md)).
* **Nombres compartidos (pueden incluir IA)** y **En la lista, no visto en este período** son listas plegadas bajo la tabla. Las primeras son
  nombres que Microsoft 365 o Google comparten con otros servicios: se enumeran, nunca se cuentan.
* Los **nombres de usuario** se muestran solo a una persona que el ajuste de identidad permite (*Red → Inicios de sesión → Setup*); un token de API y
  un técnico de MSP nunca los ven, y ningún informe contiene ninguno.
* **Lo que no puede ver**, en cualquier estado de la página: DENIS ve que un dispositivo habló con un servicio de IA, nunca lo que se dijo; un
  dispositivo que oculta los nombres que consulta (DNS sobre HTTPS, Encrypted Client Hello, una VPN) falta, no es cero; la parte de IA de una suite y
  un asistente dentro de una aplicación no generan tráfico propio; la lista es corta y con fuentes, no completa.

En la **ventana del dispositivo**, mientras el resumen está activado, Resumen lleva la línea **Servicios de IA** (hasta tres, por ejemplo «ChatGPT
(daily), Anthropic API (3 days)», cada uno un enlace a su fila aquí, y después «and 2 more») y Tráfico lleva la tarjeta **Servicios de IA**: por
servicio, su decisión, los días, las horas del día en palabras (con una tira al lado, nunca solo un color), los bytes con **≈** (una mejor
estimación), cómo lo vio DENIS y un enlace a la alerta abierta cuando se enviaron 20 MB o más en un día. Mientras está desactivado, Resumen dice
«no registrado (el resumen de uso de IA está desactivado)» con un enlace a *Ajustes → Datos*, y Tráfico no muestra nada. Un dispositivo que respondió como
servidor de IA (Ollama, por ejemplo) tiene además la tarjeta **Servidor de IA en este dispositivo** en Resumen: el servicio, **✓ confirmed by its
answer** o **≈ (estimación por puerto)** y, cuando Internet llegó hasta él, el hallazgo de la alerta abierta con un enlace a la alerta (DENIS no
cambia el servidor). Uno confirmado es también un [hallazgo](detection-rules.md#servidores-de-ia-como-hallazgos)
(4.11.0). El **Panel** tiene una tarjeta **La IA en su red** (tercera tarjeta de la última fila) solo mientras el
resumen está
activado: cuántos dispositivos usaron cuántos servicios de IA esta semana y, por servicio, **Está bien** (administradores; Permitido para toda la
red, con **Deshacer**), *Dijo que está bien*, *Dijo que no* o *Aún sin decidir*, y **Mostrar para** los dispositivos de una persona.

El interruptor y el tiempo que se conservan las líneas están en *Ajustes → Datos → Resumen de uso de IA* (`#settings/data/ai-use`), desactivado de
forma predeterminada, con un cuadro de diálogo que dice claramente que esto es un registro de quién usó qué y, en una empresa, supervisión del
personal. Nada sobre el tráfico de IA está verificado todavía en una red real. Más: [Visibilidad de IA](ai-visibility.md#el-resumen-de-uso-de-ia).

## Tráfico

Una lista de con qué hablaron todos los dispositivos, lo más reciente primero (grupo *Registros*, antes de *Eventos*): una relación de conexión por
dispositivo, dirección remota, transporte y puerto de servicio, y los nombres que consultaron los dispositivos. Filtre por dirección, rango, puerto,
transporte, sentido o nombre; **Actualizar** o **Actualización automática**; elija y ordene las columnas, y arrastre el borde de un encabezado para
cambiar el ancho de una columna (doble clic la ajusta a su contenido; esta es la única lista que se desplaza lateralmente cuando sus columnas son
más anchas que la ventana). Haga clic en una fila (o pulse Intro sobre ella) para abrir un cuadro de diálogo con todos los campos del registro,
también los de las columnas ocultas, cada uno con un botón Copiar. Una fila es una relación, no una conexión. Detalles y límites:
[Tráfico](traffic.md).

## Eventos

Cada suceso, incluidos los de puntuación baja que nunca llegaron a alertas. Útil cuando se pregunte *«¿se dio cuenta de eso?»*. Haga clic en una
fila para ver la historia completa.

## Estado

![Estado](../../docs/img/health.png)

La página **Estado** (en el grupo *Administrar*) responde a «¿está el propio DENIS en buen estado?». Primero van los problemas, en palabras
sencillas: la captura no está en marcha, se están descartando paquetes (DENIS es demasiado lento para el tráfico, o un puerto espejo lleva más de
lo que una máquina puede procesar), un barrido de red va con retraso, el disco que contiene la base de datos está casi lleno o no hay ninguna copia de
seguridad reciente, y también los más discretos en los que DENIS funciona pero faltan datos: el analizador de paquetes se bloqueó con un paquete, el
reloj de un agente remoto está tan mal que se descartan sus registros, un switch solo se pudo leer en parte, se descartaron notificaciones de alerta
([Operaciones](operations.md#advertencias-de-estado-que-señalan-datos-que-no-puede-ver)). El menú muestra cuántos problemas hay. Debajo: versión y tiempo en
marcha, tamaño de la base de datos (y cuánto de él es espacio libre), disco libre, paquetes descartados, el último barrido y cuántas filas contiene cada
tabla (qué mirar cuando la base de datos es más grande de lo esperado). **Vigilancia de conexiones de internet** cuenta los paquetes que la captura
omitió cuando una ráfaga de escaneo de Internet alcanzó sus límites por ventana (normalmente cero).

**Lo que DENIS no puede ver** es una sección de esta página (abierta de forma predeterminada): por interfaz de captura, lo que llegó y lo que se
perdió o no se pudo leer por el camino, las redes y VLAN que se pidió a DENIS vigilar frente a las que realmente vio, y una frase sencilla de consejo
para cada problema. Cada fila dice si fue *measured*, *estimated* o si es *not measurable*; la página nunca pretende verlo todo
([detalles](visibility.md)). Las cifras de la imagen son inventadas para el ejemplo. **Reglas de detección**, más abajo, muestra cuánto cuesta cada
detección y qué reglas se pausaron por ser demasiado lentas ([detalles](operations.md#cuánto-cuesta-cada-regla-de-detección)).

![Lo que DENIS no puede ver](../../docs/img/visibility.png)

La sección **Resumen** de un dispositivo tiene un interruptor, **Avisar en cada conexión desde internet**, para un dispositivo al que nunca se
debe poder llegar desde fuera; y **Conexiones recientes** (Tráfico) muestra, por dirección y servicio, quién inició el tráfico (**Iniciada por**) y
qué fue la conexión, en uno de tres niveles de certeza: confirmado por el contenido, deducido del puerto o sin decidir
([detalles](connection-protocols.md)).

**Este equipo** (4.8.0, una sección de esta página): las cifras de la máquina en la que se ejecuta DENIS (uso del procesador, memoria, espacio de
intercambio, discos, interfaces de red y el reloj), leídas del sistema operativo, con un enlace a *Ajustes → Sistema*, donde están el equipo y su
cuidado. **Registro opcional** enumera los registros que están desactivados de forma predeterminada, una fila cada uno con su estado y una cifra
(tráfico este-oeste, DNS pasivo, la vigilancia de conexiones de Internet, las listas incluidas y el resumen de uso de IA, con un enlace al ajuste).

Las copias en sí (la diaria, *Copiar ahora*, la lista para descargar o eliminar) están en *Ajustes → Datos → Copias de
seguridad* ([Operaciones](operations.md#copia-de-seguridad-y-restauración)); esta página muestra cuántas hay y cuánto
tiempo tiene la más reciente.

## Sitios

![Sitios](../../docs/img/sites.png)

El recolector local y cada **agente** remoto que informa a este maestro (solo conexiones salientes). Aquí un administrador emite y revoca un **token
por agente**, y puede **eliminar un sitio** junto con todos los dispositivos que notificó (hay que volver a escribir el id del sitio para
confirmarlo; desde la 4.5 con él se revoca el token del agente del sitio, para que el agente en marcha no vuelva a crear el sitio en su siguiente
informe, salvo que se marque *Keep the agent token*). Cada agente muestra su versión, **desactualizado** cuando es más
antigua que la del maestro, el resultado de su última actualización, cómo se cifró su último informe (4.11.0) y, para
un administrador, un botón **Actualización** (y **Actualizar todos los desactualizados** sobre la
tabla); cómo se actualizan los agentes se configura en *Ajustes → Sistema → Actualizaciones de los agentes remotos*
([Actualizaciones](updates.md#actualizar-los-agentes-remotos)). Consulte [Implementación](deployment.md#varios-sitios-agentes).

## Alertas externas (administradores)

*Ajustes → Notificaciones.*

![Alertas externas](../../docs/img/alerting.png)

A dónde van las alertas fuera de la consola: Slack, Microsoft Teams, Discord, PagerDuty, Pushover, ntfy, correo electrónico, Jira, ServiceNow y un
webhook firmado, cada uno con su propia puntuación mínima, su propia opción de **Entrega** (cada alerta individualmente, o agrupadas en
[incidentes](incidents.md#desactivarlo-y-enviar-incidentes-fuera)), un botón **Probar** y el estado de entrega en vivo. El **Modo de
mantenimiento** silencia todo entre 30 minutos y 7 días, y **Agrupar alertas relacionadas en incidentes** (activado de forma predeterminada) activa o
desactiva la propia correlación en toda la red ([detalles](alerting.md)).

## Usuarios (administradores)

![Usuarios](../../docs/img/users.png)

Cuentas y roles (*lector* lee, *editor* además edita dispositivos y confirma alertas, *administrador* además gestiona usuarios, ajustes y reglas) y
**Tokens de API** para scripts y Grafana.

Los **Tokens de API (4.3)** solo alcanzan las áreas que marque (dispositivos, alertas, red, informes, métricas, etc.), cada una en *Lectura* o *Leer y
cambiar*, y nunca administran nada. Un token caduca (90 días de forma predeterminada; se permite *No caduca nunca*, con una advertencia), se puede
**restringir** después pero nunca ampliar, **rotar** (el valor antiguo sigue funcionando durante un periodo de gracia que usted elige) y **revocar**.
*Actúa como* permite que un token funcione como una cuenta de servicio (una cuenta de lector o editor que usted creó para él), con el acceso por
sitio de esa cuenta, de modo que un token se puede limitar a algunos sitios. El propio token se muestra una sola vez, cuando se crea
([API](api.md#tokens-de-api-para-scripts-e-integraciones)).

![Tokens de API: el formulario y los dos tokens creados como ejemplo](../../docs/img/tokens.png)

**Sitios** (por usuario) abre qué sitios (la red local o un agente remoto) puede ver o cambiar esa persona: **acceso completo**, **solo lectura** o
**sin acceso**. De forma predeterminada no se fija nada, lo que significa acceso completo en todas partes, igual que antes de que existiera esto; un
administrador restringe a un usuario solo al abrirlo y elegir otra cosa. Útil para un MSP cuyos técnicos deben ver solo a sus propios clientes, o para
mantener un sitio delicado totalmente fuera de la vista de un lector.

![La consola de un administrador de sitio: sin Usuarios ni Registro de auditoría en el menú](../../docs/img/site-admin.png)

**Administradores de sitio (4.3).** Un administrador con *solo lectura* o *sin acceso* en algún sitio es administrador solo de sus demás sitios,
marcado como *solo sus sitios* en la lista. Ve y cambia solo los sitios que puede cambiar, actúa (planificar, aplicar, deshacer, ampliar) solo a
través de switches y conectores vinculados a esos sitios y solo sobre un dispositivo que DENIS conoce allí, puede desactivar la aplicación pero no
activarla, y confirma las preguntas de identidad (vínculos, sugerencias, una dirección de hardware compartida) para sus propias filas. Usuarios,
Auditoría, los Ajustes de toda la instalación, las reglas, Autopilot, las uniones y añadir o vincular equipos quedan para los administradores de toda
la instalación; el servidor los rechaza (`403`) y la consola oculta Usuarios y Auditoría. Un sitio sin entrada para la cuenta cuenta como acceso
completo, también un sitio añadido después (un agente nuevo): dé a un administrador de sitio *sin acceso* en cada sitio que no deba gestionar, y revise
sus entradas cada vez que se añada un sitio. Siempre queda al menos un administrador activo de toda la instalación: se rechaza limitar, degradar o
desactivar al último. Si aun así se llega a ese estado (una restauración), Estado lo dice y `denis user sites-clear <name>` en el servidor levanta los
límites de sitio de una cuenta.

*Actualizar desde la 4.2 o anterior:* antes de la 4.3 el acceso por sitio de un administrador no cambiaba nada; desde el primer arranque de la 4.3 un
administrador con *solo lectura* o *sin acceso* en un sitio es un administrador de sitio. Estado nombra estas cuentas durante 30 días (a los
administradores de toda la instalación; los demás lectores ven cuántas son). Si todos los administradores activos fueran a convertirse en uno, el
administrador más antiguo conserva toda la instalación: se quitan sus entradas de *solo lectura* y *sin acceso*, y el registro de auditoría lo
muestra. Revise la página Usuarios tras la actualización.

## Ajustes (administradores)

![Ajustes → Sistema con datos de demostración: la licencia, las actualizaciones y cómo se actualizan los agentes remotos; las demás categorías están en el submenú bajo Ajustes](../../docs/img/settings.png)

Todo lo de la instalación que no tiene que ver con personas, en doce categorías mostradas como submenú bajo *Ajustes*: Sistema, Este equipo,
Notificaciones, Inicio de sesión y seguridad, Captura, Política de respuesta, Datos, Integraciones, Funciones de IA, Autopilot, MSP y Marca.
(Antes de la 4.9.0, *Este equipo* formaba parte de *Sistema*, y *MSP* y *Marca* eran tres categorías llamadas *Gestión por un MSP*, *Clientes del MSP* y
*Marca y MSP*; todas las direcciones antiguas siguen abriendo el lugar correcto.) En *MSP*, *Técnicos* (4.10.0) enumera a los técnicos del MSP:
añada uno (su contraseña se muestra una vez), elija los clientes que puede abrir, desactívelo, dele una contraseña nueva o quite sus segundos pasos;
los cambios que dan acceso piden *Confirme que es usted* (su contraseña y un código de su aplicación de autenticación). Encima, *Configurar este DENIS
como MSP* (4.10.0, fase 2) enumera lo que necesita un MSP, cada línea hecha, pendiente, requiere atención o DENIS no puede determinarlo, con *Probar
ahora*; debajo, la lista de clientes funciona con su propia sesión de consola (sin inicio de sesión de operador): añada un cliente con una invitación
y véalo esperar al cliente (*Esperando al cliente (quedan 23 h)*, las palabras erróneas probadas, *Emparejado*), dé acceso a los técnicos, suspenda,
quite, configure el dominio del portal y rote la clave de firma.

* **Sistema**: licencia, actualizaciones (comprobar, instalar ahora o más tarde, incluir versiones preliminares y «Si GitHub no está disponible,
  probar usedenis.com»; el resultado de la segunda firma de la versión, 4.11.0), cómo se actualizan los agentes
  remotos (manualmente de forma predeterminada, automáticamente, desde Internet o desde este
  maestro), reiniciar / apagar, y la guía de configuración (la página del primer arranque, que puede volver a abrir aquí).
* **Este equipo**: la máquina en la que se ejecuta DENIS, **Cuidar del equipo** (el asistente del host: su interruptor, las actualizaciones del sistema
  operativo, los reinicios, las CPU que DENIS puede usar y las tareas del host; Experimental, desactivado de forma predeterminada,
  [detalles](host-care.md)) y el **paquete de diagnóstico** (un archivo creado en este equipo, después de que haya visto exactamente lo que contiene,
  con las direcciones omitidas salvo que las marque).
* **Notificaciones**: los canales a los que se envían las alertas ([Alertas externas](alerting.md)).
* **Inicio de sesión y seguridad**: quién debe usar un segundo paso, el inicio de sesión solo con clave de acceso, el inicio de sesión único (OIDC), el
  certificado HTTPS (descargue la CA local o use el suyo).
* **Captura**: lo que ve DENIS: las interfaces de descubrimiento y espejo y el receptor de agentes (en *Avanzado*: tráfico este-oeste, DNS pasivo e IEC
  61850 Sampled Values, cada uno desactivado de forma predeterminada), paquetes duplicados (contados de forma predeterminada), **Redes separadas** (más
  abajo), VLAN vigiladas, redes supervisadas y sondeo activo, certificados y páginas web, la prueba de estabilidad de
  la conexión, **Objetivos silenciosos** (4.11.0, Experimental, desactivado de forma predeterminada;
  [detalles](quiet-targets.md)), Inteligencia de red
  (GeoIP / DNS inverso), y en Linux la tarjeta **Método de captura y procesos** (anillo AF_PACKET o libpcap, cuántos procesos de captura por interfaz y,
  desde la 4.9.0, los núcleos de procesador que pueden usar los hilos de captura; consulte
  [Implementación](deployment.md#sistema-de-captura-el-anillo-af_packet-en-linux) y [Núcleos de procesador para la captura](deployment.md#núcleos-de-procesador-para-la-captura)).
  Los switches y conectores están en *Red → Equipos*.
* **Política de respuesta**: lo que DENIS puede hacer: el interruptor que permite a los administradores bloquear un dispositivo (desactivado de forma
  predeterminada), su límite por hora, los ajustes de laboratorio para las acciones experimentales y la automatización. Lo que está en vigor está en
  *Red → Respuesta* ([detalles](enforcement.md)).
* **Datos**: las copias de seguridad, su programación y su cifrado con una frase de contraseña (4.11.0;
  [detalles](operations.md#copia-de-seguridad-y-restauración)), retención de datos, el **espacio para los registros de
  conexión** y la tarjeta de **líneas de conexión** (el interruptor *Registrar cada
  conexión*, el límite de registros nuevos por segundo, lo que se registra y se pierde, *Borrar todas las líneas de conexión*;
  [detalles](operations.md#líneas-de-conexión)), el **Resumen de uso de IA** (4.8.0: el interruptor, desactivado de forma predeterminada, con su cuadro de
  diálogo sobre la supervisión del personal, el tiempo que se conservan las líneas y *Eliminar todos los registros de uso de IA*; la página es *Servicios
  de IA*), los datos de versiones de software (actualizaciones de fin de soporte, de explotados conocidos y de EPSS,
  CVE propios), las fuentes de listas de
  amenazas (las listas de bloqueo de abuse.ch, Spamhaus y salida de Tor obtenidas automáticamente, cada una programable por separado, y la
  **Auth-Key de abuse.ch** gratuita que necesita ThreatFox) y los datos de demostración: cargue una empresa ficticia para explorar, quítela o
  **borre todos los datos** cuando esté listo para la red real ([detalles](operations.md#datos-de-demostración-y-empezar-de-cero-borrar-todos-los-datos)).

  ![Ajustes → Datos → Líneas de conexión: el interruptor Registrar cada conexión, el límite de registros nuevos por segundo y Borrar todas las líneas de conexión](../../docs/img/settings-connection-lines.png)
* **Integraciones**: exportación a SIEM / registros, importación de CMDB (Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS, GCP) y el escáner de
  vulnerabilidades (Nessus). La **Entrada de syslog** (4.8.0, Experimental, desactivada de forma predeterminada: DENIS recibe las líneas de registro que
  envía su equipo, las enumera y las busca, y alerta ante una ráfaga notificada de inicios de sesión fallidos o un cambio de configuración;
  [detalles](syslog-input.md)) está en *Red → Mensajes de registro* desde la 4.9.0; Integraciones conserva una fila que apunta a ella.
* **Funciones de IA** (el texto del menú era «IA» antes de la 4.8.0; la dirección `#settings/ai` no cambia): las funciones de IA opcionales con clave
  propia, cada una con su interruptor, agrupadas por cuándo llaman al proveedor (solo cuando usted hace clic, o en segundo plano), y sus contadores de
  uso. Trata de la IA que usa el propio DENIS y dice dónde encontrar *Servicios de IA*. Debajo está la **tarjeta MCP** (4.8.0, Experimental): asistentes
  que leen DENIS a través del Model Context Protocol, con su propio interruptor, la frase escrita y la contraseña ([detalles](mcp.md)).
* **Autopilot** (marcado *Experimental*): el modo (desactivado de forma predeterminada, sombra, activo), el informe de observación, lo que puede hacer
  por su cuenta, responder desde un teléfono y el modelo de IA opcional ([Autopilot](autopilot.md)).
* **MSP**: emparejar esta instalación con un MSP mediante una invitación, el nivel que obtiene el MSP, la
  coaprobación, *Lo que hizo el MSP*,
  *Desconectar* y *Desvincular* ([Gestión de MSP](msp-management.md)); en la consola propia de un MSP, además sus clientes y cómo se configuran.
* **Marca**: nombre, logotipo, color, tema e idioma predeterminados; la vista MSP.

Los enlaces directos como `#settings/tls` siguen abriendo la categoría correcta.

**Orientarse en Ajustes (4.10.0).** Cada recuadro de Ajustes es una tarjeta con un borde visible y un título; las columnas de texto se detienen en unos
70 caracteres y una tarjeta en 880 píxeles, así que una página larga se lee como una pila de tarjetas. Encima de las tarjetas:

* el título nombra la categoría en la que está (*Ajustes · Datos*);
* **Buscar un ajuste…** busca en todas las categorías a la vez, por las palabras de los nombres de las categorías, los títulos de las tarjetas y las
  etiquetas de los campos, en el idioma de la consola (los acentos y las mayúsculas no importan; cada palabra que escriba debe estar en el texto). Las
  flechas e Intro eligen un resultado, Escape borra el campo; el resultado abre su categoría y lleva a la vista la tarjeta o el campo, marcado durante
  dos segundos. Encuentra lo que la página ya muestra: las tarjetas que DENIS dibuja desde el servidor cuando se abre su categoría (el espacio de los
  registros de conexión, las listas de IA, MSP, MCP) se encuentran por su título hasta que esa categoría se haya abierto una vez, y sus campos después;
* **En esta página** es una fila de enlaces a las tarjetas de la categoría que se muestra (en una página de una sola tarjeta, como Notificaciones, a las
  partes de su interior). No se muestra en Autopilot, que tiene pestañas.

**Autopilot tiene cuatro pestañas**: *Modo* (el modo, lo que le espera, las clases de acciones y los límites, la lista de comprobación de protección y
la configuración guiada), *Informe de observación* (el informe y el registro de decisiones), *Aprobación por teléfono* (canales, teléfono, horas de
silencio y el informe diario) y *Modelo* (el modelo de IA opcional y lo que puede salir de esta máquina). La línea de estado, el aviso Experimental, la
pausa y el botón **Apagar Autopilot** permanecen sobre las pestañas sea cual sea la pestaña abierta. Las direcciones son `#settings/autopilot` (Modo),
`#settings/autopilot/report`, `#settings/autopilot/phone` y `#settings/autopilot/model`; la antigua dirección `#settings/autopilot` sigue abriendo
Autopilot.

**Redes separadas.** Las interfaces que ven la misma red comparten una numeración de VLAN y un rango de direcciones. Cuando un mismo DENIS vigila
espejos de dos plantas que usan ambas la VLAN 10 y 10.0.0.0/24, dé aquí a las interfaces de la segunda planta un nombre de red: la misma VLAN y la
misma dirección son entonces una red distinta, no un conflicto ([detalles](concepts.md#sitios-agentes-y-el-maestro)). Dejar el nombre vacío significa
*la misma red que las demás interfaces del sitio*; nunca relaja una comprobación de aplicación.

![Ajustes → Captura → Redes separadas](../../docs/img/settings-capture-networks.png)

**La clave de abuse.ch.** La lista ThreatFox (direcciones de servidores de malware y, desde la 4.3, nombres de dominio) y, desde la 4.4, la lista
URLhaus necesitan una Auth-Key gratuita de su cuenta de abuse.ch (una clave para ambas). Péguela en *Ajustes → Datos → Fuentes de listas de
amenazas*: se guarda cifrada, se envía solo a threatfox-api.abuse.ch y urlhaus-api.abuse.ch y no se vuelve a mostrar (el recuadro solo muestra si hay
una guardada). Sin clave no se obtiene ninguna de las dos, y el recuadro lo dice. La imagen muestra el recuadro sin clave.

![Ajustes → Datos → Fuentes de listas de amenazas: el recuadro de la clave de abuse.ch sin clave](../../docs/img/settings-abusech.png)

**Sus propias listas.** Bajo las fuentes incluidas, *Ajustes → Datos → Fuentes de listas de amenazas → Sus propias listas* es donde un administrador
añade sus propias listas de direcciones, redes, nombres de dominio y direcciones web: un archivo en un servidor web, un servidor TAXII 2.1 (cada
colección que marque se convierte en una lista), un feed MISP, texto pegado o un archivo subido, tantas como quiera. Cada lista muestra su estado,
última obtención, entradas por tipo, acción, próxima obtención y memoria, y tiene **Probar** (no cambia nada), **Actualizar ahora**, **Editar** y
**Eliminar**; las credenciales solo se pueden escribir. La página, los cuadros de diálogo y lo que cuesta cada interruptor se describen en
[Listas de amenazas](threat-lists.md#usar-la-pantalla).

## Enriquecimiento de IP

![Inteligencia de red](../../docs/img/network-intelligence.png)

Cada dirección IP pública que muestra la consola (Alertas, Eventos, las Conexiones recientes y el historial de IP de un dispositivo) lleva justo al
lado una bandera, la organización del AS, el ASN y el nombre de host del DNS inverso, sin ningún clic adicional. La bandera va primero, con el nombre
del país como sugerencia al pasar el puntero en lugar de escrito en el texto; el nombre de host del DNS inverso, normalmente la parte más larga con
diferencia, va en su propia línea debajo. Una dirección privada, de bucle local, de enlace local, multidifusión o reservada no se geolocaliza nunca,
solo se clasifica como tal. Hacer clic en la propia dirección sigue abriendo un panel de detalle completo con las coordenadas, el tipo de conexión y qué
base de datos GeoIP respondió.

En *Ajustes* → **Captura** → **Inteligencia de red**:

* **DNS inverso**: activado de forma predeterminada (resolutor `1.1.1.1`, secundario `1.0.0.1`, tiempo de espera de 2000 ms): cambie el resolutor o los
  resolutores y el tiempo de espera, o desactívelo por completo.
* **Base de datos GeoIP**: **DB-IP Lite** de forma predeterminada (gratis, [CC BY 4.0](https://db-ip.com)), o apúntela a sus propios archivos `.mmdb`
  en formato MaxMind si tiene una base de datos con licencia; DENIS nunca distribuye una por usted. **Actualizar automáticamente** está activado de forma
  predeterminada (mensual): DB-IP Lite descarga e instala su versión actual por sí solo, así que una instalación nueva nunca tiene que esperar a que
  alguien vea un botón manual. Elija Diario/Semanal/Mensual, o desactívelo para hacerlo solo a petición («Actualizar ahora»). El proveedor, la versión y
  la fecha de la última actualización se muestran en vivo, y guardar en Ajustes surte efecto de inmediato, sin reinicio.
* **Caché**: de forma predeterminada las respuestas de GeoIP se guardan 30 días y las de DNS inverso 24 horas; ambas son ajustables. La misma dirección
  nunca se consulta dos veces mientras su respuesta en caché siga siendo válida, por muchas alertas que la mencionen.
* Nada de esto ralentiza ni bloquea nunca el descubrimiento de dispositivos, las alertas o el procesamiento de sucesos: el enriquecimiento ocurre en
  segundo plano, y una página de alertas muestra lo que ya se sabe en lugar de esperar a una consulta.
* **Consultado por adelantado (4.9.0)**: cada 5 minutos DENIS toma las direcciones externas que más usaron sus dispositivos en la última hora (como
  máximo 500, primero las usadas por más dispositivos) y pide las que no estén vigentes en la caché, de modo que la página Tráfico y la API encuentran
  casi siempre el nombre, el país y el propietario de la red ya disponibles. Solo se piden direcciones públicas, a través de la misma cola, resolutor,
  regla de salida y tiempos de caché anteriores; con el DNS inverso desactivado y sin base de datos GeoIP no hace nada. Se ejecuta como su propia tarea en
  segundo plano, nunca en la ruta de captura (procesos de captura, carril de flujos, detector). `GET /api/ip-enrichment` muestra cuándo se ejecutó por
  última vez (`last_warm_at`) y cuántas direcciones pidió (`warmed`).

## Usuarios: segundo paso e Inicio de sesión y seguridad

La página *Usuarios* muestra cómo inicia sesión cada persona (aplicación de autenticación, claves de acceso), y **Restablecer** quita la aplicación de
autenticación de alguien tras perder el teléfono. En *Ajustes* → **Inicio de sesión y seguridad** un administrador puede exigir un segundo paso para los
administradores o para todos y, por separado, exigir **solo clave de acceso** (una vez que una persona afectada ha añadido una, su contraseña ya no abre
ninguna sesión).

## Registro de auditoría (administradores)

![Registro de auditoría](../../docs/img/audit.png)

Cada inicio de sesión y cada cambio de usuario, token, canal y regla con quién lo hizo, con filtros por texto y por
intervalo. Se leen de una vez las 2000 entradas más recientes del intervalo; **Leer entradas más antiguas**, debajo de
la tabla, lee las 2000 siguientes (4.10.1).

## Mi cuenta

![Mi cuenta](../../docs/img/account.png)

Haga clic en su nombre en la cabecera. Cada recuadro de la página es una tarjeta. Aquí cambia su **contraseña** y gestiona sus **claves de acceso**:
inicie sesión con huella, rostro, PIN del dispositivo o llave de seguridad en lugar de una contraseña, una por dispositivo
([detalles](security.md#claves-de-acceso)), y una **aplicación de autenticación** como segundo paso tras la contraseña, con códigos de recuperación
([detalles](security.md#aplicación-de-autenticación-totp)).

## Informes

![Informes](../../docs/img/reports.png)

La página **Informes** (*Gobernanza*) guarda instantáneas de su red en el servidor de DENIS. Un informe es una página autónoma: resumen, visión de
cumplimiento, hallazgos, riesgos aceptados, tendencias, dispositivos por riesgo, alertas y ciclo de vida. Lleva su marca. **Abrirlo**,
**Descargarlo** como un archivo HTML o imprimirlo (o guardarlo como PDF) para entregarlo a un cliente o a un auditor.

* **Crear un informe ahora** (editores y administradores) para los últimos 7 días hasta un año. El informe se guarda,
  así que el del mes pasado sigue ahí el mes que viene, exactamente como era. Cuando está listo, la página lo dice con
  un botón **Abrir**; ninguna ventana se abre por sí sola.
* **Programar** (administradores): cada semana o cada mes, cubriendo el periodo que elija, opcionalmente enviado por correo como enlace cuando esté
  listo. La lista dice bajo cada informe programado si se envió por correo («E-mailed to 3») o por qué no (sin URL pública, sin canal de correo o el error
  del servidor de correo); se hace un intento por informe. DENIS conserva los N informes programados más recientes y quita los anteriores; de los informes
  que usted creó a mano conserva los 500 más recientes (*Conservar los informes manuales más recientes*, de 1 a 1.000; 50 antes de la 4.7.0), cada clase
  por separado. Los más antiguos que excedan esos números se quitan cuando se guarda un informe nuevo (también la primera vez tras una actualización,
  cuando se conservan más de 500 informes hechos a mano), y cada eliminación así es una entrada del registro de auditoría (`report.prune`: cuántos, y el
  límite). Eliminar un informe es una acción de administrador y va al registro de auditoría.
* **Compartir…** (administradores) activa un enlace que abre el informe **sin iniciar sesión** (el cuadro de diálogo lo dice claramente);
  **Dejar de compartir** lo invalida de inmediato.
* Con *Ajustes → Funciones de IA → Informes de seguridad* activado, un informe guardado lleva además un breve resumen escrito por IA; el `/report` en vivo
  nunca.
* Un informe guardado lleva además la sección **AI use** (4.8.0; tras Alertas): los servicios de IA usados, su decisión sobre cada uno tal como estaba ese
  día, las subidas por encima del umbral y los servidores de IA encontrados. Queda congelado como el resto, no contiene ningún nombre de usuario y se omite
  cuando no hay nada que decir ([Visibilidad de IA](ai-visibility.md#en-un-informe-guardado)).
* Los informes se guardan en la base de datos de DENIS, así que se incluyen en las copias de seguridad, y **Borrar todos los datos** también los elimina.

`/report?days=7` sigue dando un informe en vivo que no se guarda (consulte la [API](api.md)).

<!-- source-sha256: 85415dbe1cdda7bbf9f060c5e7198d7f0dbc3bb9eb29228f45b8bd39c91c1a49 -->
