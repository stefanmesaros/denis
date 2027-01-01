# DNS pasivo

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/passive-dns.md).*

**Desactivado de forma predeterminada.** Cuando lo activa (Ajustes → Captura → Interfaz de red), DENIS lee las
respuestas DNS que reciben los dispositivos cuando buscan un nombre (por ejemplo, `updates.vendor.example`) y recuerda
qué nombres buscó cada dispositivo, durante el periodo de retención que usted elija (de 1 a 90 días, 30 de forma
predeterminada, nunca más que la retención general). Los nombres aparecen entonces junto a las direcciones en las
alertas, en la página propia de cada dispositivo y en la búsqueda de [Preguntar a DENIS](tour.md) («¿qué dispositivos
buscaron example.com?»).

Es una función delicada para la privacidad. Los nombres que busca un dispositivo pueden revelar lo que hacen las
personas que lo usan (los sitios web que visitan, los servicios que usan) de una forma que una dirección IP desnuda
normalmente no puede. Actívela solo donde eso sea aceptable y se haya informado a sus usuarios, y mantenga corta la
retención. Los nombres viajan adonde viajen las alertas (canales de notificación, exportación SIEM, OpenObserve),
porque van adjuntos directamente a las pruebas de las alertas.

Las búsquedas por IPv6 también se registran cuando DENIS se ejecuta con `--ipv6` y `--ipv6-subnet` indica sus prefijos
([Conceptos](concepts.md#ipv6-opcional)); `dns_resolver_changed` entonces juzga también los resolutores IPv6 de un
dispositivo.

## Qué puede ver DENIS: la ubicación lo decide todo

El DNS pasivo solo lee las respuestas que cruzan una interfaz en la que DENIS realmente captura. Un mapa de nombres
vacío en una instalación conectada a un puerto de switch corriente es el resultado esperado, no un error: mire la
tarjeta de estado (abajo) antes de suponer que algo va mal.

| Dónde escucha DENIS | Qué registra el DNS pasivo |
|---|---|
| Un espejo/SPAN del switch de acceso, o del puerto LAN del router | Las respuestas de todos los clientes, del resolutor local y de resolutores externos. La imagen completa. |
| DENIS se ejecuta en el propio resolutor (un equipo con Pi-hole, un router) | Todas las respuestas que envía: sus propias tramas, aceptadas a propósito. Imagen completa. |
| Un espejo solo del enlace WAN | Solo las búsquedas del propio router hacia arriba. Cada nombre se atribuye al **router** (es el cliente en ese tramo): correcto, pero inútil por dispositivo. |
| Un puerto de switch corriente, sin espejo | Nada sobre otros dispositivos. La tarjeta de estado explica por qué. |
| Cualquier ubicación, con clientes que usan DoH o DoT (DNS seguro de los navegadores, DNS privado de Android, perfiles de DNS cifrado de Apple) | Nada para esas búsquedas: son HTTPS o TLS, no DNS en claro. DoT aparece como un enlace de flujo `tcp/853`, pero su contenido es invisible; DoH, ni eso. `dns_resolver_changed` (abajo) no ve a un dispositivo que se ha pasado por completo a uno de ellos. |
| Cualquier ubicación, un resolutor en un puerto distinto del 53 | La conexión se muestra como DNS, reconocida por el contenido (4.11.0), pero sus nombres no se leen: DENIS lee nombres solo del puerto UDP 53 |

Necesita contabilidad de tráfico (`--flows`) o una interfaz espejo, el mismo requisito que el
[tráfico este-oeste](concepts.md#visibilidad-qué-se-puede-ver-desde-dónde). En los agentes remotos se activa con
`--passive-dns`.

## Dónde aparecen los nombres

* **Junto a una dirección**, dondequiera que ya aparezca con su contexto de red (geolocalización, DNS inverso): la
  sección *Contexto de red* del cuadro de diálogo de la alerta y de la vista de eventos, las *Conexiones recientes* de
  la ventana del dispositivo (línea base aprendida, sección Tráfico; se llamaban *Destinos recientes* antes de la 4.8.0)
  y su sección *Investigar*, y `talks-to`/`talked-to-by`/`contacted` en la API. Siempre se redacta como **«buscado como
  `vendor.example`»**, nunca como «es `vendor.example`»: una fila de nombre solo promete que a un dispositivo se le
  *dijo*, en algún momento, que el nombre está en esa dirección, nunca que una conexión posterior a esa dirección fuera
  *para* ese nombre. Las direcciones se reutilizan y se comparten (una CDN, un equilibrador de carga en la nube), así
  que se muestran hasta 3 nombres, los buscados más recientemente primero.
* **En las pruebas de las alertas** `new_destination`, `new_destination_v6`, `new_port`, `threat_list_match`,
  `threat_list_address`, `it_watch` y `segmentation_violation`: un campo `names` junto a la dirección, relleno solo
  cuando el DNS pasivo buscó algo para ese par exacto (dispositivo, dirección) hace poco. En otro caso se omite por
  completo, así que una instalación con la función desactivada (o una alerta anterior a que existiera la función) se ve
  exactamente como siempre. La propia `dns_resolver_changed` (abajo) nunca incluye nombres a propósito: la regla trata
  del resolutor, y una muestra de nombres buscados en esa única alerta exportaría datos de navegación sin ningún valor
  para la detección.
* **Estado** enumera los dispositivos que DENIS trata como servidores DNS de otros dispositivos (tres o más dispositivos recibieron
  respuestas de ellos). Sus propias búsquedas no se registran, así que mire la lista: un dispositivo que no es servidor DNS no debería estar en ella.
* **El bloque «Nombres buscados» de la ventana del dispositivo (sección Tráfico)**: todos los nombres registrados para
  ese dispositivo, los vistos más recientemente primero, cada uno marcado como **contactado** o **solo buscado** (vea
  más abajo).
* **Preguntar a DENIS y `GET /api/relationships/contacted?name=`**: la búsqueda de dominios, a continuación.

## La búsqueda de dominios

Haga a Preguntar a DENIS una pregunta que nombre un dominio («¿algo ha hablado con evil.example?», «¿qué dispositivos
buscaron vendor.example?») y ejecutará la misma búsqueda que hace la de direcciones para una IP o un CIDR, solo que
por el nombre. Acepta:

* `example.com`: el nombre y todo lo que cuelga de él (subdominios incluidos);
* `*.example.com`: solo los nombres *bajo* él, no el nombre en sí;
* `=example.com` o `"example.com"`: solo ese nombre exacto;
* una URL pegada (`https://evil.example/path`): su host, la forma más habitual de pegar uno.

Si el DNS pasivo nunca se ha activado en ningún sitio que esta consola pueda ver, Preguntar a DENIS lo dice con
claridad («DENIS solo sabe qué nombres buscaron los dispositivos donde el DNS pasivo está activado … y aquí no lo ha
estado. En cambio, puedo buscar una dirección IP») en lugar de buscar nada en silencio.

**Solo buscado frente a contactado es la distinción más importante de la respuesta, y no es cosmética.** Los
navegadores precargan nombres a los que nunca se conectan, y un resolutor con filtrado responde `0.0.0.0` para un
nombre bloqueado, lo que se registra como «buscado, bloqueado». Para una búsqueda de indicadores de amenaza, «buscó un
dominio conocido como malicioso pero nunca llegó a él» sigue siendo útil saberlo: el dispositivo (o algo en él) lo
intentó. A DENIS se le indica, en su propia instrucción, que nunca describa una simple búsqueda como un contacto.

Cuando la cobertura es parcial (el DNS pasivo es un ajuste por recolector), la respuesta señala que los nombres solo se
registran en los recolectores que lo tienen activado, siempre que al menos un sitio que usted puede leer lo tenga
desactivado.

## La alerta `dns_resolver_changed`

Un dispositivo recibe una respuesta DNS de una dirección de resolutor que nunca había usado, después de que su propio
conjunto de resolutores haya tenido tiempo de asentarse (se aprende en silencio durante el periodo de aprendizaje
normal, contado desde que el DNS pasivo vio por primera vez el dispositivo, no desde que apareció el propio
dispositivo, así que activar la función no juzga de golpe el resolutor que ya tenía cada dispositivo). Juzga solo el
*cambio*, nunca qué resolutor usa un dispositivo por sí mismo: un dispositivo que siempre pregunta a la misma dirección
nunca genera una alerta por ello.

La puntuación, con palabras: 40 puntos de base por un resolutor que este dispositivo nunca había usado, y después:

| el nuevo resolutor es… | puntos |
|---|---|
| una dirección pública que ningún otro dispositivo de esta red usa | +25 |
| un dispositivo local que no es ni la puerta de enlace ni un servidor DNS de los que reparte su DHCP | +15 |
| un resolutor público muy conocido (Google, Cloudflare, Quad9, OpenDNS y similares) | −10 |
| el servidor DNS que reparte ahora su propio servidor DHCP (probablemente solo una renovación de la concesión) | −30 |
| usado ya por al menos otros 3 dispositivos de aquí (un resolutor asentado) | −20 |

Una alerta por dispositivo cada seis horas. Otro resolutor nuevo que el dispositivo use dentro de esas seis horas no
se olvida (desde la 4.10.1): se notifica cuando el dispositivo lo vuelve a usar después de que hayan pasado, y cada
resolutor se notifica una vez. Si tres o más dispositivos pasan al *mismo* resolutor nuevo en una hora, todos se
registran, pero solo los tres primeros generan alerta; el resto recibe una nota de que esto parece un cambio
deliberado en toda la red, junto con `dhcp_options_changed`. Cuando esta regla salta, suprime durante diez minutos la
alerta `new_destination` correspondiente en el puerto 53, así que un cambio de resolutor produce una alerta, no dos
más un incidente combinado espurio.

*Falso positivo típico:* usted (o el usuario) cambió de proveedor de DNS, activó un cliente VPN o sustituyó el router.
La alerta lo dice claramente en su texto «se puede ignorar si», y no hace falta hacer nada cuando eso es lo que ha
pasado. En caso contrario, así es exactamente como el software malicioso y los ataques que cambian el DNS redirigen un
dispositivo, así que compruebe sus ajustes de red y el software instalado, y si el resolutor que nombra la alerta es
realmente suyo o de su proveedor. Vea las [reglas de detección](detection-rules.md) para la entrada
completa, e [Incidentes](incidents.md) para ver cómo se une al patrón «alguien intenta convertirse en la puerta de
enlace o el servidor DNS de la red» junto con actividad de DHCP o RA no autorizados.

## Tiempo de vida y cadena CNAME

Desde la 4.10.0, un nombre registrado dice además, en el detalle de su registro en la página [Tráfico](traffic.md) y en
las [conexiones que se guardan con una alerta](alerting.md#las-conexiones-detrás-de-una-alerta):

* el **tiempo de vida DNS**: durante cuántos segundos puede el dispositivo usar la respuesta antes de tener que volver a
  preguntar. Es el menor valor entre los registros de dirección de las respuestas de la ventana de 10 segundos más
  reciente en la que se respondió el nombre. Un resolutor que responde desde su propia caché va descontando, así que el
  valor difiere de una búsqueda a otra; 0 es un valor real;
* la **cadena CNAME**: los nombres por los que pasó la respuesta, en orden. Se guardan los cuatro primeros; si hay más,
  se muestra el último de toda la cadena después de «…».

**No registrado** (nunca 0 ni «ninguno») aparece en los nombres registrados antes de la 4.10.0 y en los nombres de un
agente antiguo. La [caché de respuestas](#límites-y-retención) no cambia ninguno de los dos valores: una respuesta
repetida dice su propio tiempo de vida.

## Límites y retención

* Como máximo 1024 nombres por dispositivo; se descartan primero los más antiguos y menos repetidos: suficiente para
  unos 2 millones de filas con 2000 dispositivos, un tamaño manejable.
* La captura, la cola y la ingesta tienen cada una su propio límite (visibles en la página Estado como filas
  registradas, descartadas por antigüedad y perdidas en cada etapa), con la misma forma que los límites del tráfico
  este-oeste.
* A un dispositivo que también responde DNS a otros (un resolutor propio) no se le registran sus *propios* nombres:
  solo se registran los clientes a los que resuelve, nunca el tráfico del propio resolutor hacia servidores
  superiores.
* Una respuesta solo se cree junto con su consulta, y solo cuando la respuesta va dirigida a la dirección de hardware
  de la que salió la consulta, así que un dispositivo de la red no puede colocar respuestas falsas a otro. Una consulta
  y su respuesta vistas en interfaces distintas de un mismo DENIS (un TAP con una interfaz por sentido) se emparejan.
  Cada cliente puede tener como máximo 256 consultas a la espera de respuesta.
* Los resolutores que responden en un sitio se recuerdan durante 24 horas después de su última respuesta (4.10.1), así
  que un ordenador que respondió DNS para otros una vez no se queda fuera del registro para siempre.
* **Listas de amenazas (4.5).** Con el DNS pasivo activado, la búsqueda de un nombre que figura en una de sus
  [listas de amenazas](threat-lists.md) genera [`threat_list_domain`](detection-rules.md). Mientras exista una
  lista con nombres, DENIS guarda además en memoria, por dispositivo, las direcciones que se le respondieron, durante
  diez minutos (como máximo 128 por dispositivo y 50 000 en total; nunca se escriben en la base de datos y desaparecen
  al reiniciar), para que la alerta pueda decir, como *estimación*, para cuántos otros nombres recibió el dispositivo la
  misma dirección. Con el DNS pasivo desactivado no existe nada de esto.
* **Caché de respuestas (4.9.0).** Un dispositivo que recibe otra vez la misma respuesta (el mismo mensaje, salvo su
  identificador de transacción y el tiempo de vida de los registros de la respuesta) dentro del tiempo de caché no se
  vuelve a leer: se usan los nombres, el CNAME y las direcciones leídos la primera vez. La respuesta se sigue emparejando
  con su consulta y se sigue registrando, contando y juzgando exactamente igual que sin la caché; solo se ahorra la
  lectura de los nombres. En la caché no se guarda ningún veredicto, así que una actualización de una lista de amenazas,
  un cambio de regla o un dispositivo borrado nunca se encuentran con una respuesta antigua. Ajuste: **Tiempo de caché de
  respuestas** en la tarjeta de DNS pasivo (Ajustes → Captura), 0 = desactivado, de 5 a 3600 segundos, 300 de forma
  predeterminada; un cambio surte efecto de inmediato y vacía la caché. Una respuesta se guarda a partir de la segunda
  vez que se ve (la primera solo anota una huella, así que las respuestas que no se repiten no cuestan nada extra); cada
  hilo de captura guarda como máximo 8192 respuestas y 2 MiB, más una tabla fija de 192 KiB. Medido en el Mac del
  desarrollador (mejor estimación para otros equipos): una respuesta encontrada se lee alrededor de un cuarto más rápido
  y una primera vez cuesta en torno a un 4 % más, así que la ganancia es como mucho de alrededor de un 2 % de un hilo de
  captura, y solo donde se repiten la mayoría de las respuestas. Estado muestra las respuestas guardadas y cuántas
  búsquedas se encontraron (`passive_dns.answer_cache`).
* Retención: de 1 a 90 días, a su elección, con el tope de la retención general de la consola. Se depura cada hora como
  todo lo demás.
* **«Eliminar todos los nombres registrados…»** (administrador, con un cuadro de confirmación) borra de inmediato todos
  los nombres registrados. *Desactivar* la función **no** borra nada de lo ya registrado: desactivar significa «dejar de
  registrar», el botón de borrar significa «olvidar». Se mantienen separados para que desactivar un momento, por error
  o para pausar la recogida, nunca destruya las pruebas de una investigación.

## API

Vea [API](api.md) para las formas exactas: `GET/PUT /api/interfaces/passive-dns` (el interruptor y la
retención), `GET /api/assets/{id}/dns-names` (las filas de un dispositivo), `GET
/api/relationships/contacted?name=` (la búsqueda), `DELETE /api/dns-names` (el botón de purga) y el campo `names` que
llevan `talks-to`/`talked-to-by`/`contacted` y los puntos de acceso de las líneas base.

## Los nombres de servidor y las direcciones web son un interruptor aparte

El DNS pasivo es el único sitio donde DENIS **registra** nombres. Leer el nombre de servidor TLS de una conexión y el
host y la ruta de una petición HTTP sin cifrar (4.5, para las
[listas de amenazas del administrador](threat-lists.md#leer-nombres-de-servidor-y-direcciones-web-opcional)) es un
segundo interruptor distinto (*Ajustes -> Captura -> Interfaz de red -> Avanzado -> Nombres de servidor y direcciones
web*; `--capture-names` en un agente), desactivado de forma predeterminada, y no registra **nada** por su cuenta: los
nombres se comparan con sus listas y se olvidan, así que no tiene retención ni botón de «borrar todo». Desde la 4.5.0,
un nombre de servidor leído en una conexión a una dirección que genera una alerta de dirección de lista de amenazas se
copia en las pruebas de conexión de esa alerta, etiquetado como *Observed TLS SNI* u *Observed HTTP Host*; para
hacerlo posible, el maestro tiene los nombres en memoria durante 15 minutos mientras haya cargada una lista así, nunca
los almacena por sí solos y no guarda nada cuando no la hay
([Listas de amenazas](threat-lists.md#pruebas-de-la-conexión-450)). En las mismas pruebas, un nombre del DNS pasivo se
etiqueta como *DNS correlated (inferred)*. Activar o desactivar el DNS pasivo no lo cambia, y viceversa. La pista que
enlaza un flujo con una respuesta DNS listada necesita el DNS pasivo; las dos fuentes de nombres no se necesitan entre
sí.

## Una nota sobre los datos personales

En una red doméstica o de una oficina pequeña, qué sitios web y servicios visita el usuario de un dispositivo es un
dato personal, no solo un metadato técnico: el mismo razonamiento que se aplica al registro de accesos de un proxy web
o al registro DNS de un router. El DNS pasivo pone ese registro a disposición dentro de DENIS. Antes de activarlo,
asegúrese de que hacerlo es aceptable donde lo opera y de que se ha informado a las personas cuyos dispositivos están
en la red, igual que con cualquier otra supervisión que introduzca. Mantener corta la retención y desactivarlo (o
borrar lo registrado) cuando ya no haga falta son las dos formas más sencillas de limitar cuántos de esos datos quedan
por ahí.

<!-- source-sha256: 958a90824a7ea8e8e30ef020d40f0ad762e005e8e46395bff9d8c607953fe4dc -->
