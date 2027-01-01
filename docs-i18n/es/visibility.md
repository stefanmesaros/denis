# Lo que DENIS no puede ver

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/visibility.md).*

DENIS aprende sobre su red a partir de los paquetes que llegan a sus puertos de captura. Solo ve esos. Esta página
explica la sección **Lo que DENIS no puede ver** de Estado (Estado > Lo que DENIS no puede ver) y cómo configurar la
captura para que DENIS vea más de lo que le importa. Está escrita como una guía de implementación: cada hallazgo de la
página enlaza con el párrafo siguiente que lo explica.

La sección muestra lo que DENIS puede ver y lo que sabe que no puede. Nunca dice que DENIS lo vea todo, y nunca da
una única cifra de cobertura. Algunas pérdidas no puede medirlas DENIS en absoluto: un paquete que el switch o la
sesión de espejo descartó antes de que llegara al puerto de captura no deja rastro.

Cada fila indica lo segura que es:

| Palabra | Significado |
| --- | --- |
| Medido | DENIS lo contó en un puerto de captura. |
| Estimado | Calculado a partir de los dispositivos que DENIS ha visto (por ejemplo, «no se ha visto ningún dispositivo en esta red desde hace tres días»). Puede estar equivocado: una red silenciosa parece un espejo que falta. |
| No medible | DENIS no tiene forma de saberlo (por ejemplo, la pérdida en el switch antes de que un paquete llegue al puerto de captura). |

La imagen muestra la sección para una red de ejemplo (las cifras son inventadas): un espejo que pierde paquetes y
entrega muchos de ellos dos veces, una VLAN que no llega y una red supervisada sin ningún dispositivo.

![Lo que DENIS no puede ver](../../docs/img/visibility.png)

## Lo que muestra la sección

* **Fuentes.** Una fila por interfaz de captura (la principal y cada espejo): su estado, cuándo llegó el último
  paquete, los paquetes que entregó y lo que se perdió o no se pudo leer por el camino. Las cifras se cuentan desde que
  se inició DENIS, y sobre las últimas 24 horas una vez que existen las muestras horarias. Las horas sin muestra
  significan que DENIS no estaba en marcha, no que no llegara nada.
* **Hallazgos.** Frases sencillas con lo que hay que hacer. Primero van los problemas que DENIS midió; después, las
  notas informativas.
* **Redes.** Las redes que usted le indicó a DENIS que supervisara, con los dispositivos vistos en cada una y cuándo se
  vio el más reciente. Las redes cuyo tráfico llega a un puerto de captura, pero que no están supervisadas, se
  enumeran con un botón **Añadir como supervisada**. DENIS nunca añade una red por su cuenta.
* **VLAN.** Las VLAN que se espera que transporte cada interfaz (puede enumerarlas) frente a las VLAN vistas en ella en
  las últimas 24 horas. La lista de vistas es una estimación: DENIS sabe en qué VLAN se vio cada dispositivo y por qué
  interfaz, no qué VLAN llegó por qué interfaz.
* **Historial.** Los contadores se muestrean cada pocos minutos y se conservan por hora durante 90 días, así que una
  pregunta como «¿estaba recibiendo tráfico el martes pasado?» tiene respuesta.

Los sitios remotos (agentes) muestran su último informe. Sus contadores de captura no se envían al maestro en esta
versión, así que la página dice «sin medir» para ellos.

## Enlace

DENIS notifica una interfaz de captura sin enlace, una que no existe o una que no pudo abrir.

* Puede que el cable esté desconectado, o que el puerto del switch esté apagado o en estado de error.
* En un espejo, puede que se haya eliminado o cambiado la sesión de monitorización del switch; compruebe que su destino
  es el puerto al que está conectado el cable.
* Un adaptador que se desconectó, o una interfaz a la que se cambió el nombre, aparece como «ausente». Conéctelo o
  corrija el nombre en Ajustes > Captura.
* «No se pudo abrir» suele deberse a que falta el permiso de captura. Estado muestra el error exacto.

Una interfaz que no ha tenido ningún paquete durante 15 minutos se muestra como silenciosa. Esto lo provoca una red
silenciosa y también una sesión de espejo que no envía nada.

## Paquetes descartados

* **Descartados por el ordenador** (descartes del núcleo): DENIS no leyó los paquetes lo bastante rápido. Replique menos
  tráfico, por ejemplo menos puertos o un solo sentido, o use un equipo más rápido.
* **Descartados por la tarjeta de red**: el anillo de recepción de la tarjeta estaba lleno. Mire el tamaño del anillo
  con `ethtool -g <interface>` y auméntelo con `ethtool -G <interface> rx <size>`.

Se informa de una fuente cuando los descartes son al menos el 0,1 % de los paquetes y al menos 100 paquetes. Todo lo
que DENIS muestra de una fuente se basa en los paquetes que sí leyó.

## Hora de captura y retraso del análisis

DENIS juzga cada paquete por la hora en que se capturó, no por el momento en que llega a él. Las ventanas de tráfico de
diez segundos, las horas de «primera vez visto» y «última vez visto» de un dispositivo, los periodos de silencio entre
alertas repetidas y las horas de una regla siguen todos la hora de captura. Tras una ráfaga de tráfico, DENIS puede
analizar un poco por detrás de la red; después se pone al día y está previsto que llegue a las mismas ventanas y
alertas que habría obtenido en tiempo real, solo que más tarde. Cuando la detección va 256 ventanas de tráfico por
detrás, la siguiente ventana espera a que haya sitio en lugar de descartarse (desde la 4.8.0); mientras espera, la
captura espera también, y si entonces la tarjeta de red o el núcleo descartan paquetes, ese tiempo se registra como un
hueco (más abajo). Una ventana que sigue sin encontrar sitio tras un minuto (la detección está atascada, no lenta) se
cuenta (`denis_flow_windows_dropped_total`) y se registra como hueco. Queda un límite: los informes de los agentes
remotos, y las comprobaciones periódicas mientras no se ha capturado ningún paquete durante 30 segundos, se juzgan
según el reloj del propio servidor.

Con varias interfaces de captura (la principal y los espejos), DENIS ha analizado hasta la hora de captura de la
interfaz que va más atrasada. Una interfaz cuya captura no entrega nada durante 5 segundos mientras las demás sí lo
hacen se marca como **detenida** y deja de frenar el análisis; lo que entregue después se sigue analizando (contado como
tardío, nunca descartado).

### Huecos en la cobertura

Un periodo que DENIS no analizó por completo se registra como un **hueco**, nunca se interpreta como silencio: tramas
que la tarjeta de red o el núcleo descartaron antes de que la captura las leyera (con su número; el hueco llega hasta la
primera trama leída después de la pérdida), una captura detenida, una interfaz cuya captura no estaba en marcha o que se
desactivó, y una ventana de tráfico que no se juzgó. Estado muestra el número y el hueco más reciente en **Huecos en la
cobertura**; `GET /api/health` enumera los 20 más recientes (`capture.analysis.gaps`: interfaz, tipo, desde, hasta,
recuento; las horas de captura son segundos Unix). La lista se mantiene en memoria (los 1.000 más recientes) y empieza
vacía tras un reinicio; el tiempo en que DENIS no estaba en marcha no se registra como hueco. Un hueco de la interfaz
principal (que no sea por desactivación), y una ventana de tráfico que no se juzgó en cualquier interfaz, impiden que
los dispositivos de esta instalación se notifiquen como silenciosos durante una ventana de presencia tras el hueco; lo
mismo hace un análisis que va más de una ventana de presencia por detrás. Un espejo que se desconecta, se elimina, se
desactiva, pierde tramas o se detiene se muestra, pero no pausa la presencia ni la automatización de todo el sitio.
La aplicación automática rechaza las evidencias que cubra un hueco así (consulte [Aplicación](enforcement.md)).

**Lo que cuesta esperar.** Cuando la detección sigue siendo más lenta que el tráfico (más de diez segundos para juzgar
cada ventana), esperarla frena el recolector y después la propia captura: el anillo de la captura se llena y el núcleo
descarta tramas de todo tipo (también tráfico de direcciones, DHCP y dispositivos nuevos, no solo flujos), y cada
pérdida de estas se registra como un hueco. Antes de la 4.8.0 solo se perdían las ventanas de tráfico. Estado lo muestra
como ventanas que esperaron (`flow_windows_waited`) y como esperas en la cola de observaciones llena.

Estado lo muestra como **Retraso del análisis**: la hora actual menos la hora de captura hasta la que DENIS ha
analizado, y esa hora de captura (`analysis_delay_seconds` y `analysed_until` en `GET /api/health`,
`denis_analysis_delay_seconds` en `/metrics`). Normalmente está cerca de cero. Una alerta conserva en su `timestamp` la
hora en que se generó; cuando esta difiere de la hora en la que se juzgó, sus detalles llevan `observed_at` (segundos
Unix): para una ventana de tráfico, el final de la ventana; para las demás alertas, la hora de captura hasta la que
DENIS había analizado cuando las juzgó. La consola la muestra como «observed …» junto a la hora de la alerta cuando
ambas difieren en más de diez segundos.

## Tramas ilegibles y recortadas

* Las tramas **ilegibles** tienen una cabecera de red que DENIS no puede leer. La causa habitual es un espejo que añade
  una cabecera que DENIS no desencapsula: un túnel ERSPAN, GRE, VXLAN o Geneve (consulte [Espejo por
  túnel](tunnel-mirroring.md)) o una etiqueta del fabricante. Las tramas dañadas producen lo mismo.
* Las tramas **recortadas** se capturaron con menos bytes de los que tenían en el cable. Falta su contenido, así que no
  se pueden leer nombres, huellas de dispositivos ni mensajes industriales. Aumente el límite de tamaño de paquete de la
  sesión de espejo, o desactive el recorte de paquetes (packet slicing) en el switch.

Se informa de una fuente cuando al menos el 1 % de sus paquetes están afectados, y al menos 100 tramas.

## Modo promiscuo rechazado

Cuando el controlador de una interfaz de espejo rechaza el modo promiscuo, DENIS ve ahí solo difusiones y el tráfico de su
propio equipo, y Estado lo dice (4.11.0). Use otra tarjeta de red o, en una máquina virtual, permita el modo promiscuo en
su conmutador virtual.

## Descarga en recepción

Una tarjeta de red con descarga en recepción (GRO o LRO) une varios paquetes en una trama grande antes de que DENIS la
vea. La trama es más grande de lo que la red puede transportar. El recuento de bytes sigue funcionando, pero los
decodificadores industriales pierden los límites de los paquetes originales y pueden perder mensajes. DENIS lo notifica
cuando una fuente ha recibido al menos 20 de esas tramas y la última fue en el último día. Desactive la descarga en la
interfaz de captura:

```
ethtool -K <interface> gro off lro off
```

Hágalo permanente en su configuración de red, porque no sobrevive a un reinicio. El mismo consejo está en
la [Guía de OT](ot-guide.md).

## Paquetes duplicados

Una sesión de espejo que copia ambos sentidos de dos puertos que hablan entre sí entrega a DENIS cada paquete dos
veces. Los volúmenes de tráfico de esa fuente se cuentan entonces demasiado altos. De forma predeterminada DENIS cuenta
las copias (Ajustes > Captura, paquetes duplicados: contar) y no elimina ninguna. Avisa cuando más del 5 % de los
paquetes examinados son copias. Una retransmisión no es una copia: suele llegar cientos de milisegundos más tarde (y la
eliminación nunca toca paquetes IPv6, paquetes IPv4 con ID 0, segmentos TCP sin carga útil ni fragmentos, donde un
segundo paquete puede parecer exactamente una copia).

La mejor solución está en el switch: replique un sentido por puerto, o replique la VLAN en lugar de sus puertos. Cuando
no se puede cambiar el switch, un administrador puede activar **Eliminar copias** para esa interfaz (Ajustes >
Captura, eliminación de duplicados por interfaz). DENIS descarta entonces la segunda copia antes de cualquier análisis,
y la fila de la fuente muestra cuántas eliminó. Nunca elimina:

* un mensaje industrial (GOOSE, Sampled Values, PROFINET, o TCP y UDP en un puerto industrial), así que no se pierde
  ningún comando industrial;
* una copia que llegó por otro enlace (otras direcciones Ethernet u otra VLAN, como a ambos lados de un router):
  lleva la evidencia de capa 2 del dispositivo de ese lado, así que se cuenta y se conserva;
* la primera copia, ni nada en una interfaz que solo cuenta o está desactivada.

La eliminación nunca está activada de forma predeterminada y se activa por interfaz, con una confirmación. Si más del
60 % de los paquetes de una interfaz resultan ser copias (un flujo duplicado es un 50 %), o su tabla de tamaño fijo tiene
que desechar antes de tiempo más del 10 % de sus paquetes, DENIS devuelve esa interfaz al modo de solo contar, lo
registra en el registro de auditoría y avisa en Estado hasta que un administrador vuelva a activar la eliminación.

Dos interfaces de captura de un mismo DENIS que ven el mismo tráfico se notifican como una estimación («parecen ver el
mismo tráfico»). Con **Unificar copias entre interfaces de captura** activado, DENIS también busca un paquete en la tabla
de la interfaz situada por encima (la marcada para conservar su copia, después la interfaz principal, después por
nombre): una interfaz configurada para eliminar copias descarta un paquete que la de rango superior ya entregó; una que
solo cuenta, lo cuenta. Esto funciona dentro de un solo DENIS. No se unifican las copias entre el agente de un sitio
remoto y el maestro.

## Dónde poner el sensor

* DENIS ve el tráfico que llega a su puerto de captura. En un switch, el tráfico entre otros dos dispositivos no le
  llega a menos que el switch lo replique. Con un solo puerto de red, DENIS ve lo que recibe ese puerto
  (difusiones, y el tráfico hacia y desde el propio equipo).
* Use un **puerto espejo (SPAN)** en el switch, o un **TAP** de red, conectado a una tarjeta de red libre del equipo de
  DENIS, y añádalo como espejo en Ajustes > Captura. Un TAP entrega cada paquete de un enlace, nunca descarta bajo carga
  y cuesta un dispositivo. Un puerto SPAN es gratis, pero puede descartar paquetes cuando los puertos replicados
  transportan más que el puerto de destino.
* Un espejo entregado a través de la red (RSPAN, ERSPAN, VXLAN) se trata en [Espejo por
  túnel](tunnel-mirroring.md). ERSPAN y los demás túneles están desactivados de forma predeterminada.
* Redes detrás de un router: si replica solo los puertos de un switch, el tráfico de una red enrutada se ve solo donde
  cruza esos puertos. Una red enrutada que importa necesita su propio espejo (el puerto del router, o el switch que la
  lleva) o su propio equipo de captura o agente.
* Ponga un sensor donde cruza el tráfico que le importa: el enlace de subida al router ve el tráfico entre redes y hacia
  Internet, pero no el tráfico dentro de una red.

## Ambos sentidos

Un espejo puede llevar los paquetes recibidos de un puerto, los enviados o ambos. DENIS no puede medir cuál. Un espejo
de un solo sentido muestra las solicitudes pero no las respuestas, o al revés, y entonces los flujos parecen
unilaterales. En el switch, replique ambos sentidos de cada puerto (recibidos y enviados), pero cada paquete una sola vez
(vea los duplicados arriba). En un switch Cisco la palabra clave es `both`; otros fabricantes lo llaman «rx and tx» o
«ingress and egress».

DENIS lo **estima** a partir de las conversaciones TCP que ve. Una conversación TCP siempre tiene dos sentidos (incluso
una transferencia unidireccional recibe confirmaciones de vuelta), así que una de al menos 10 paquetes con bytes en un
sentido y ninguno en el otro es señal de una visión unilateral. Por interfaz de captura y red remota (/24), sobre los
últimos 30 minutos: cuando se vieron al menos 50 de esas conversaciones y más del 80 % de ellas muestran el mismo
sentido único, la sección enumera el par en **Tráfico visto en un solo sentido** y añade un hallazgo, por ejemplo «en
eth1 DENIS ve tráfico de 10.0.20.0/24 hacia 10.0.30.0/24 pero casi nada de vuelta». El lado local son las redes de los
dispositivos implicados.

Es una estimación, etiquetada como tal, y nunca una alerta: algunas redes enrutan las respuestas por otro enlace a
propósito (enrutamiento asimétrico), y entonces el consejo no se aplica. Cuando sí se aplica, replique ambos sentidos del
puerto o de la VLAN. No se mide nada por paquete para ello: DENIS cuenta las ventanas de flujo que ya conserva. Las
conversaciones de un sitio remoto no se juzgan en el maestro.

## Redes

* **No se ha visto ningún dispositivo en una red supervisada.** DENIS lo estima a partir de los dispositivos que
  conoce. Una red puede ser silenciosa, ser nueva, o su tráfico puede no llegar a ningún puerto de captura. Compruebe
  que existe un espejo de los puertos o de la VLAN que la lleva. Si la red ya no se usa, elimínela en Ajustes > Captura,
  redes supervisadas.
* **Tráfico de una red que no está supervisada.** DENIS vio tramas de direcciones ajenas a toda red supervisada y no
  registra dispositivos a partir de ellas. Si es su red, añádala (el botón **Añadir como supervisada** abre el ajuste);
  si es tráfico externo, por ejemplo el lado de Internet de un router, déjela.

## VLAN

Si enumera las VLAN que debe transportar una interfaz (en la página, **VLAN esperadas**), DENIS compara la lista con las
VLAN vistas en las últimas 24 horas:

* una VLAN de la lista que no se vio: puede que el switch no la esté replicando. Añádala a la sesión de monitorización,
  o compruebe que el enlace troncal la lleva. Una VLAN silenciosa se ve igual;
* una VLAN vista que no está en la lista: solo informativo.

DENIS solo conoce las VLAN cuando le llegan tramas con una etiqueta VLAN (consulte [Espejo por
túnel](tunnel-mirroring.md#rspan-y-tramas-con-etiqueta-vlan)); una tarjeta de red de Linux puede quitar la etiqueta.

## IPv6

El tráfico IPv6 que llega a un puerto de captura mientras DENIS funciona con IPv6 desactivado no se analiza. DENIS lo
cuenta en una muestra corta y se lo indica. Para incluirlo, inicie DENIS con `--ipv6`.

## Sitios remotos

El agente de un sitio remoto envía sus dispositivos y flujos al maestro, pero no sus contadores de captura en esta
versión. Abra la consola propia del sitio para ver sus fuentes de captura. La página muestra cuándo informó el agente por
última vez, y avisa cuando lleva más de 15 minutos en silencio.

## Para integraciones

`GET /api/visibility?site=` devuelve el mismo informe en JSON (consulte la [Referencia de la API](api.md)): las fuentes,
las redes, las VLAN, los hallazgos con su texto, sus valores y el enlace a esta guía, y el historial. Un token necesita
el área Network para leerlo.

<!-- source-sha256: 9eb00ec57570d3c1d1a9f9fb982b0928ddd62268198ce402a0ff58aed945897d -->
