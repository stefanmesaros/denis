# Qué era una conexión: tres niveles de certeza

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/connection-protocols.md).*

*Añadido en la 4.8.0.* Toda lista de las conexiones de un dispositivo (la sección **Tráfico** de la ventana grande del
dispositivo, **Red**, la barra lateral rápida, el *Contexto de red* de una alerta) dice qué era cada conexión. Lo dice en
uno de tres niveles, y los niveles nunca se mezclan. Esta página los explica, las razones que da DENIS y lo que ninguno
de ellos puede decirle.

## Los tres niveles

| Nivel | Qué ve | Qué significa |
|---|---|---|
| **Confirmado por el contenido** | el nombre del protocolo en negrita, con la insignia `✓ confirmado por el contenido` | DENIS reconoció el protocolo en los primeros paquetes de la conexión, en el puerto que fuera. Solo esto es «el protocolo» en filtros, recuentos y reglas. |
| **Estimación por puerto** | una frase en cursiva en un marco discontinuo: `≈ Estimación por puerto: normalmente Syslog` | DENIS no reconoció el contenido, pero el número de puerto suele corresponder a un protocolo. Es una pista para usted, no un hallazgo. Cualquier cosa puede funcionar en cualquier puerto. |
| **Sin determinar** | `? Sin determinar`, con el motivo debajo | Ni lo uno ni lo otro: no se reconoció el contenido y el puerto no dice nada habitual. La columna **Puerto** muestra solo el puerto. |

Una fila registrada antes de la 4.8.0 (o mientras el reconocimiento de protocolos estaba desactivado) no muestra nada en
la celda Protocolo: DENIS no la juzgó, y no adivina después.

El nivel siempre se escribe con palabras. Las marcas (`✓ ≈ ? ⚠`), el grosor del nombre y el estilo del marco (continuo,
discontinuo, punteado) lo repiten; el color por sí solo nunca lo transmite.

## Por qué una conexión no se confirmó

Una fila de estimación por puerto y una «sin determinar» dicen por qué no hay reconocimiento por el contenido:

* **No se vieron los primeros paquetes.** La conexión empezó antes de que DENIS la viera, así que no había principio que
  leer.
* **El contenido está cifrado** (dentro de TLS o de una VPN) y no muestra ningún protocolo propio.
* **Los primeros paquetes no coinciden con ningún protocolo de la lista que DENIS reconoce.**
* **Se vieron los primeros paquetes y no son el protocolo habitual del puerto.** Ejemplo: UDP 53 que no es DNS. El
  contenido ya ha dicho que no, así que DENIS no ofrece una estimación para ese puerto. Lo dice para los puertos de
  los protocolos añadidos en la 4.11.0 (abajo), y solo cuando lo leído vale para toda la fila: una conexión, sobre TCP
  desde su inicio, dos paquetes con contenido leído, y ninguno parece una parte o una forma rara del protocolo propio
  del puerto (la segunda mitad de un mensaje, la respuesta de un servidor, una respuesta sin su pregunta). Cuando eso
  no se puede determinar, la fila sigue siendo una estimación por puerto.

DENIS juzga cada ventana de nuevo. Una ventana posterior que leyó paquetes y no puede descartar el protocolo vuelve a
hacer de la fila una estimación por puerto; una ventana que no leyó nada (la conexión simplemente siguió) no cambia
nada. Un agente anterior a la 4.11.0 nunca buscó los protocolos añadidos en ella, así que sus filas solo dicen que los
primeros paquetes no coinciden con nada de la lista. Actualice primero el maestro y después sus agentes: un maestro
más antiguo que su agente no conoce este motivo y no muestra ninguno.

## Qué ventana decide

DENIS lee una conexión en **ventanas de 10 segundos**, y cada ventana se juzga por separado. Por eso el protocolo que se
muestra para una conexión es el más específico que **dijo cualquier ventana de la conexión**, no solo la última: una
sesión que empieza como SMTP y se eleva a TLS se muestra como SMTP; un protocolo visto en una ventana y no reconocido en
la siguiente sigue reconocido. Lo mismo vale para una alerta: «reconocido por el contenido» significa que al menos una
ventana lo dijo. Basta una ventana porque un túnel muestra lo que es solo en sus primeros paquetes; los posteriores
van cifrados. Por eso las comprobaciones son estrictas, y desde la 4.11.0 un mensaje DNS bien formado nunca se toma
por otro protocolo, ni un paquete QUIC por FINS. El primer arranque de la 4.11.0 quita, una sola vez, el protocolo que
versiones anteriores guardaron para conexiones en los puertos de DNS (53, 5353) y FINS en puertos distintos del 9600.

**Qué paquetes se leen.** En cada ventana DENIS lee como máximo los **dos primeros paquetes con contenido** de una fila de
conexión (el mismo dispositivo, dirección remota, transporte y puerto), como máximo 64 bytes de cada uno, y decide con
ellos. Un protocolo que solo aparece a partir del tercer paquete no se reconoce en esa ventana. Cuando una interfaz la
leen varios procesos de captura (`--capture-workers`), los dos paquetes son los dos primeros de la fila **en tiempo de
captura entre todos los procesos**, así que la respuesta es la misma que con uno solo, como quiera que se hayan repartido
los paquetes de la fila (verificado con una prueba sobre repartos aleatorios de los mismos paquetes entre 1, 2 y 4
procesos). Esto se cumple mientras las marcas de tiempo de los procesos sean comparables: el reloj de un proceso nunca
retrocede, y una trama que llega a un proceso más de un segundo tarde tras un periodo de inactividad puede recibir una
marca posterior a la de su captura, así que en ese caso raro el orden entre procesos puede diferir del orden en el cable
(mejor estimación: hace falta una acumulación de más de un segundo justo después de una línea ociosa). Una excepción: dos
paquetes de la fila marcados con el mismo microsegundo en procesos distintos se toman en un orden fijo (primero un
protocolo reconocido), que puede diferir del orden en que los habría leído un solo proceso.

## El nombre del servidor, puertos envueltos y discrepancias

* En TLS y QUIC, el **nombre del servidor** (SNI) se muestra en una segunda línea cuando el saludo lo llevaba: `Nombre
  del servidor: mail.example.com`. Una fila TLS sin él muestra «Nombre del servidor no registrado.»
* En un puerto que suele llevar un protocolo **dentro de TLS** (993 IMAP, 995 POP3, 465 SMTP, 636 LDAP, 853 DNS, 8883
  MQTT, 990 FTP), una fila TLS confirmada añade: *El puerto 993 suele llevar IMAP dentro de TLS; DENIS solo ve el TLS.*
* Cuando un protocolo confirmado está en un puerto que no le es habitual, una línea lo dice en palabras sencillas: *SSH en
  el puerto 2222. SSH suele usar el puerto 22.* o, cuando el puerto suele llevar otro protocolo, *OpenVPN en el puerto
  443. El puerto 443 suele llevar HTTPS; el contenido era OpenVPN.* Esta línea no es una alerta; la regla
  [`protocol_on_unusual_port`](detection-rules.md#protocol_on_unusual_port-un-servicio-conocido-en-un-puerto-inusual-necesita---flows)
  genera una.

## La etiqueta «(estimación por puerto)» en alertas y notificaciones

Un título de alerta, una frase o una notificación que nombre un protocolo conocido **solo por el puerto** lleva la
etiqueta corta **(estimación por puerto)** justo después del nombre, por ejemplo *en tcp/3389, rdp (estimación por
puerto)*. Un protocolo reconocido por el contenido no lleva etiqueta. La etiqueta se muestra en el idioma de la consola.

Qué reglas pueden nombrar un protocolo por el puerto:

* Las reglas en las que **el propio puerto es el riesgo** lo hacen, y siempre con la etiqueta: `inbound_from_public`,
  `inbound_bruteforce` e `inbound_new_country` nombran el servicio del puerto al que llegó una conexión.
* Las reglas que necesitan el **contenido** nunca lo hacen: `protocol_on_unusual_port`, `cleartext_protocol_in_use` y
  `risky_protocol_to_internet` solo saltan con un protocolo reconocido por el contenido, y nunca juzgan un flujo sin
  decisión.
* `vpn_tunnel_start`, `remote_access_tool` y `ot_remote_access_path` (4.10.0) leen las dos cosas: un túnel o una
  herramienta reconocidos por el contenido cuentan en cualquier puerto y dicen «por contenido»; una coincidencia solo por
  puerto es una estimación por puerto que dice «estimación por puerto, contenido no visto» (o «(estimación por puerto)»,
  o que el contenido se leyó y no coincide con nada) y puntúa menos donde la regla lo diga; y una coincidencia de puerto
  cuyos primeros paquetes se leyeron y son de otro protocolo no genera alerta, como tampoco el puerto de una herramienta
  con una firma que es una mejor estimación cuyos primeros paquetes se leyeron y no son de la herramienta. «No coincide»
  solo cuenta si lo dice un programa que lleva la firma: actualice los agentes para las comprobaciones de contenido de los
  protocolos nuevos. Vea las [reglas de detección](detection-rules.md).

### Las etiquetas que dicen en qué se apoya una alerta (4.10.0)

Las alertas de `vpn_tunnel_start`, `remote_access_tool` y `ot_remote_access_path` terminan su frase con una etiqueta que
dice cómo lo sabe DENIS. La consola muestra cada etiqueta en su propio idioma, también en listas, notificaciones y en la
vista de incidentes:

| Etiqueta | Significado |
|---|---|
| (reconocido por el nombre) | el dispositivo buscó un nombre de la herramienta, o se leyó en la conexión el nombre de servidor de la herramienta |
| (reconocido por el contenido), (por contenido) | los primeros paquetes de la conexión son del protocolo de la herramienta o del túnel |
| (reconocido por el contenido, mejor estimación), (por contenido, mejor estimación) | los primeros paquetes coinciden con una firma que es una mejor estimación |
| (por número de protocolo IP) | GRE o ESP: el número de protocolo fija el tipo |
| (estimación por puerto, contenido no visto), (por puerto, contenido no visto) | solo el número de puerto; no se leyó el contenido |
| (estimación por puerto: el contenido es TLS), (estimación por puerto: el contenido es HTTP) | se leyó el contenido y es TLS o HTTP, como usa la herramienta en su puerto; no nombra la herramienta |
| (estimación por puerto: quizá no se leyeron todas las conexiones), (por puerto, quizá no se leyeron todas las conexiones) | el contenido que se leyó no es de la herramienta, pero el dispositivo tenía en ese momento más de una conexión a esa dirección y puerto (o el agente, anterior a la 4.10.0, no lo dice), así que otra puede ser la herramienta |
| (estimación por puerto: el contenido no coincide con ningún protocolo que DENIS conozca), (por puerto, el contenido no coincide con ningún protocolo que DENIS conozca) | los primeros paquetes se leyeron y no coinciden con nada; solo el puerto nombra la herramienta (una herramienta sin firma, un flujo UDP cuyo principio pudo perderse o un agente anterior a la 4.10.0 que no lleva la firma) |

En el cuadro de diálogo de la alerta, la fila **Reconocido por** da la frase que hay detrás de la etiqueta: el nombre que
buscó, o el nombre de servidor que presentó; el contenido del tráfico (los primeros paquetes son *X*); el número de
protocolo IP; o «solo el número de puerto» con la razón por la que no se vio el contenido. Una afirmación por nombre,
contenido o número de protocolo se dibuja con un marco continuo y una marca de verificación. Una estimación por puerto, y
una coincidencia con una firma que es una mejor estimación, se dibujan con un marco discontinuo y el signo ≈, en cursiva,
y la fila añade qué lo confirmaría (una búsqueda del nombre de la herramienta por el dispositivo, o los primeros paquetes
de una conexión nueva). Las palabras también lo dicen, así que no depende del color. Una alerta escrita antes de la 4.10.0
no tiene esa fila, salvo una alerta de `remote_access_tool`, que dice «a name the device looked up» u «only the port
number» a partir del campo que siempre tuvo.

## Acceso remoto, túneles y medios entre pares (4.10.0)

DENIS 4.10.0 también reconoce estos por el contenido de los primeros paquetes. Solo se comprueban cuando ninguno de los
protocolos anteriores coincide con el paquete, así que una conexión reconocida antes conserva su respuesta.
*Fundamento:* **documentado** = la disposición está fijada por la especificación del protocolo o por el código fuente del
propio programa; **mejor estimación** = construido a partir de descripciones públicas (reglas de detección de
intrusiones, clasificadores de tráfico de código abierto) y todavía no comprobado en tráfico real. Una mejor estimación
no lleva etiqueta y no está desactivada, pero `remote_access_tool` puntúa como estimación una herramienta reconocida así
(«reconocido por el contenido, mejor estimación»). Una coincidencia de mejor estimación nunca hace que DENIS descarte la
alerta de **otra** herramienta, pero el puerto de una herramienta cuya propia firma es una mejor estimación (TeamViewer,
RustDesk, NetSupport) no genera alerta cuando se leyeron sus primeros paquetes y no son de la herramienta: en ese caso se
pasa por alto un TeamViewer real cuyos primeros paquetes difieran de la firma, hasta que una captura de laboratorio lo
confirme o lo corrija. Los primeros paquetes de 39 capturas públicas (el corpus de pruebas del proyecto) se comprobaron
contra estas firmas: las documentadas coincidieron donde se esperaba. Una captura de laboratorio de TeamViewer 15.85.3
mostró una cabecera que ninguna descripción pública recoge (`11 30 ...`); la firma ahora la lee, y la forma pública
`17 24` se conserva para versiones antiguas. Solo esa cabecera sobre TCP está verificada; las demás versiones y UDP no.
No había ninguna captura pública de RustDesk ni de NetSupport.

| Protocolo (id de `protocol`) | Qué se comprueba | Dónde | Fundamento |
|---|---|---|---|
| VNC (`vnc`) | el mensaje de versión de 12 bytes `RFB xxx.yyy` que el servidor envía primero y el cliente repite | TCP, cualquier puerto | documentado (RFC 6143) |
| RDP sobre UDP (`rdp`, el mismo id que RDP sobre TCP) | el datagrama SYN del cliente: cuatro bytes `FF`, la marca SYN sin ACK, dos valores de MTU de 1132 a 1232 y el datagrama rellenado hasta el menor | UDP, cualquier puerto | documentado (Microsoft MS-RDPEUDP) |
| L2TP (`l2tp`) | la petición de conexión de control: versión 2, túnel y sesión 0, el tipo de mensaje primero; en UDP 1701 todos los mensajes (4.10.1), de control y de datos, de la versión 2 y de la versión 3 | UDP, cualquier puerto | documentado (RFC 2661, RFC 3931) |
| PPTP (`pptp`) | la petición o respuesta de conexión de control: 156 bytes, la cookie mágica, versión 1.0 | TCP, cualquier puerto | documentado (RFC 2637) |
| STUN (`stun`) | la cookie mágica y una longitud que encaja en el paquete; sobre TCP también tras la longitud de dos bytes que las conexiones entre pares (ICE) ponen delante, que debe encajar con el mensaje | UDP y TCP, cualquier puerto | documentado (RFC 8489; RFC 4571 y RFC 6544 para la longitud delantera) |
| DTLS (`dtls`) | un registro ClientHello de DTLS 1.0, 1.2 o 1.3 en la época 0; también de la versión `01 00` anterior a la norma (OpenSSL 0.9.8, Cisco AnyConnect), en una sola pieza que llena su registro | UDP, cualquier puerto | documentado (RFC 6347, RFC 9147; `01 00`: el código fuente de OpenSSL y openconnect) |
| OpenVPN con tls-crypt-v2 (`openvpn`, el mismo id que antes de la 4.10.0) | el primer mensaje del cliente cuando anuncia la negociación temprana: tipo de mensaje 10, clave 0 y el número de paquete `0F 00 00 01` (OpenVPN 2.6 y posteriores, OpenVPN 3) o `0A 01 00 01` (versiones de desarrollo anteriores a 2.6) con una hora tras el id de sesión. El primer mensaje del cliente con tls-crypt, y con tls-crypt-v2 antes de 2.6, lleva el número 1 y ya se reconocía antes | UDP y TCP, cualquier puerto | documentado (código fuente de OpenVPN). La captura pública muestra solo la forma de desarrollo; una versión 2.6 o posterior todavía no se ha comprobado en una captura |
| RustDesk (`rustdesk`) | un cliente que se registra en su servidor de encuentro (UDP), o el intercambio de claves del servidor de encuentro y la prueba de NAT (TCP) | UDP y TCP, cualquier puerto | documentado en el código fuente del programa, todavía no comprobado en una captura: se trata como mejor estimación |
| TeamViewer (`teamviewer`) | sobre TCP: la cabecera de 24 bytes vista en las capturas de laboratorio del propio proyecto (`11 30`, un byte cero y la longitud de cabecera `18 00 00 00` en el desplazamiento 20), o los dos bytes `17 24` de las descripciones públicas; sobre UDP: dos bytes fijos en el desplazamiento 11 | TCP y UDP **solo 5938** (datos aleatorios ahí coinciden con la cabecera alrededor de 1 de cada 2^56, con los dos bytes antiguos alrededor de 1 de cada 65 000) | **cabecera TCP: verificada** en TeamViewer 15.85.3 (dos capturas del 2026-12-22, un Mac y un teléfono; solo esa versión); `17 24` y UDP: mejor estimación |
| NetSupport Manager (`netsupport`) | una petición HTTP POST cuya segunda línea es la cabecera `User-Agent: NetSupport Manager/`, o una respuesta de pasarela cuya segunda línea es `Server: NetSupport Gateway/` | TCP, cualquier puerto; en otro caso la conexión es HTTP | mejor estimación |

STUN y DTLS no son herramientas ni túneles: nombran medios entre pares (cámaras, llamadas, WebRTC) y la forma UDP de
algunas VPN en la página Tráfico, y ninguna regla genera una alerta por ellos. En el puerto de una herramienta o un túnel
cuentan como «otro protocolo»: UDP 5938 que resulte ser STUN no es TeamViewer.

**Lo que no se reconoce, dicho claramente:**

* **AnyDesk**: usa TLS. El nombre de la herramienta está en su saludo TLS (el valor ALPN), pero más allá de los 64 bytes
  que lee DENIS (en el byte 270 en la captura pública, y solo en una de sus cuatro conexiones). El certificado del cliente
  también lleva el nombre, pero en un paquete posterior, cuando la conexión ya se ha reconocido como TLS y no se vuelve a
  leer; TLS 1.3 lo cifra. Así que aquí AnyDesk es TLS y se conoce por el nombre que buscó el dispositivo, o como
  estimación por su puerto.
* **Splashtop y ScreenConnect**: TLS o su propio protocolo cifrado sin descripción pública. Solo por nombre y puerto.
* **TeamViewer fuera del puerto 5938** (en el 443 es TLS, su alternativa HTTP no tiene descripción pública) y el
  **transporte propio de NetSupport** en el puerto 5405: solo por nombre y puerto.
* **Túneles SSH** (`-R`, `-L`, `-D`): la petición está dentro del cifrado; la conexión es SSH.
* **Cualquier cosa dentro de TLS**: VPN SSL (SSTP, AnyConnect, FortiClient SSL) y toda herramienta a la que se llega por
  el puerto 443 cuando su propio puerto está cerrado. El STUN clásico sin la cookie mágica (RFC 3489) y L2TP versión 3 en un puerto distinto del 1701
  tampoco se reconocen; L2TP casi siempre va dentro de IPsec, donde solo se ven IKE y ESP.
* **Un mensaje repartido en dos paquetes**: cada paquete se lee por separado, así que un primer mensaje que llega en dos
  segmentos TCP queda sin determinar (desde la 4.11.0, MySQL y PostgreSQL se reconocen cuando el primer segmento
  contiene lo suficiente).
* **NetSupport tras una línea de petición larga**: cuando la petición indica una dirección completa
  (`POST http://.../`), la cabecera User-Agent queda más allá de los 64 bytes leídos y la conexión sigue siendo HTTP; en
  el puerto 5405 de NetSupport eso es una estimación por puerto que dice que el contenido es HTTP.
* **Variantes de las formas documentadas** (solo documentación en la 4.10.0): las variantes de WireGuard que usan los
  bytes reservados (mejor estimación: Cloudflare WARP) no se reconocen.

## Nombres, bases de datos, SOCKS y RADIUS (4.11.0)

Hasta la 4.11.0 eran estimaciones por puerto. Ahora DENIS los reconoce por el contenido de los primeros paquetes,
también entre dos de sus propios dispositivos cuando la contabilidad este-oeste está activada (desde la 4.11.0 el
tráfico entre sus dispositivos se lee para todos los protocolos que DENIS reconoce, no solo estos). Todo ello está
**documentado** (las disposiciones las fijan las especificaciones nombradas) y probado con paquetes construidos a
partir de ellas, todavía no con capturas de tráfico real.

| Protocolo (id de `protocol`) | Qué se comprueba | Dónde |
|---|---|---|
| DNS (`dns`) | la cabecera completa (operación, bit reservado, lo que una consulta debe dejar a cero, recuentos que caben en la longitud), una pregunta cuyo nombre es una cadena de etiquetas, un tipo y una clase asignados; sobre TCP, tras la longitud de dos bytes | UDP y TCP, cualquier puerto (RFC 1035) |
| mDNS (`mdns`) | la misma cabecera tal como la rellena el DNS multicast | solo UDP 5353; el mismo mensaje en otro sitio es DNS (RFC 6762) |
| LLMNR (`llmnr`) | lo mismo, con los indicadores propios de LLMNR | solo el puerto 5355; en otro sitio es DNS (RFC 4795) |
| Nombres NetBIOS (`netbios-ns`) | un nombre de 32 letras de la A a la P, con el tipo y la clase del servicio de nombres | UDP, cualquier puerto (RFC 1002) |
| MySQL y MariaDB (`mysql`) | el saludo o el rechazo del servidor, o la respuesta del cliente a él, con una longitud que encaja; un mensaje que sigue en el segmento siguiente cuenta cuando el primero lo muestra (la versión y los bytes fijos) | TCP, cualquier puerto |
| PostgreSQL (`postgresql`) | el primer mensaje del cliente: inicio (una lista de nombres y valores; basta su primer nombre cuando el mensaje sigue en el segmento siguiente), solicitud de TLS o GSSAPI, cancelación. Otras bases de datos que hablan el protocolo de PostgreSQL también se llaman PostgreSQL | TCP, cualquier puerto |
| SOCKS (`socks`) | una solicitud que nombra un host (versiones 4a y 5), con su longitud exacta | TCP, cualquier puerto (RFC 1928) |
| SOCKS, sus mensajes cortos | el saludo, la elección del servidor, una solicitud de una dirección | **solo** TCP **1080** |
| RADIUS (`radius`) | el código, una longitud igual al paquete (en sus propios puertos puede seguir relleno) y atributos que llevan hasta su final; fuera de sus puertos, al menos dos atributos conocidos del tamaño correcto | UDP, cualquier puerto (RFC 2865, 2866, 5176) |

**Lo que no se puede determinar:**

* **DNS cifrado.** DNS sobre TLS es TLS; en el puerto 853 DENIS añade que el puerto suele ser DNS dentro de TLS. DNS
  sobre HTTPS no se puede distinguir de cualquier otro tráfico web, y DNS sobre QUIC es QUIC.
* **SOCKS en un puerto distinto del 1080 cuando la solicitud nombra una dirección.** Los tres primeros bytes de casi
  toda conexión SOCKS 5 (`05 01 00`) son demasiado pocos para distinguirla de otro tráfico. Por eso un proxy en otro
  puerto solo se reconoce cuando uno de los dos primeros paquetes leídos pide un nombre de host; normalmente los dos
  primeros son el saludo y la elección, así que un proxy así suele quedar sin determinar.
* **Multicast y broadcast.** La página Tráfico enumera conexiones entre dos extremos. Una pregunta mDNS o LLMNR a su
  dirección multicast, o una pregunta NetBIOS a todos, no tiene otro extremo y no crea ninguna fila; los nombres de
  esos paquetes se siguen usando para [identificar el dispositivo](concepts.md). mDNS, LLMNR y los nombres NetBIOS
  aparecen en la página Tráfico solo cuando se envían a una única dirección, casi siempre una respuesta.
* **Una conexión de base de datos que empezó antes de que DENIS la viera**, y MySQL o PostgreSQL dentro de TLS desde
  el primer byte.

**Qué no ha cambiado.** No se añadió ninguna regla de alerta para estos protocolos, y ninguna los lee (BitTorrent,
abajo, tiene una). Los nombres del [DNS pasivo](passive-dns.md) se siguen leyendo solo del puerto UDP 53: el DNS en
otro puerto se muestra como DNS en la página Tráfico, pero sus nombres no se guardan y las reglas sobre nombres no los
ven. Como con cualquier otro protocolo reconocido por una firma documentada, el puerto de una herramienta o de un
túnel cuyo contenido es uno de estos no genera alerta por la herramienta, y un puerto industrial alcanzado desde
Internet cuyo contenido es uno de estos puntúa bajo (35) y dice cuál es el contenido. Actualice también los agentes:
un agente más antiguo no reconoce estos protocolos, y sus filas siguen siendo estimaciones por puerto.

## BitTorrent (4.11.0)

| Qué se reconoce (id de `protocol` `bittorrent`) | Qué se comprueba | Dónde | Fundamento |
|---|---|---|---|
| el inicio de una conexión entre dos pares | la longitud 19 y las palabras `BitTorrent protocol` | TCP, cualquier puerto; UDP cuando lo lleva el primer paquete de datos uTP, también tras las extensiones de uTP | documentado (BEP 3, BEP 29) |
| un mensaje de la DHT | un diccionario en bencode que empieza con el id de 20 bytes del nodo, con sitio para los campos que tiene todo mensaje, que deben estar cuando se leyó el paquete entero | UDP, cualquier puerto | documentado (BEP 5) |
| la primera solicitud a un tracker UDP | el número de conexión fijo y la acción 0 | UDP, cualquier puerto | documentado (BEP 15) |

* **El BitTorrent cifrado no se puede reconocer.** Con el cifrado del protocolo todos los bytes parecen aleatorios
  desde el primero. DENIS deja una conexión así sin determinar y nunca adivina. La mayoría de los programas cifran
  cuando el otro lado puede.
* **Los demás paquetes uTP** (la apertura, los acuses de recibo) contienen una versión, un tipo y contadores,
  demasiado poco para distinguirlos de otro tráfico. Quedan sin determinar.
* Los **trackers HTTP** son HTTP, o TLS.

La regla [`bittorrent_use`](detection-rules.md#bittorrent_use-se-usa-bittorrent-en-la-red-necesita---flows) puede
decirle qué dispositivos lo usan. Está desactivada hasta que usted la active. La etiqueta de la página Tráfico dice
qué llevaba la conexión, lo enviara quien lo enviara; la regla cuenta solo lo que envió el propio dispositivo.

## La tabla Tráfico

**Conexiones recientes** (la lista que antes se llamaba *Destinos recientes*) tiene una fila por cada otro extremo,
transporte y puerto de servicio, las más nuevas primero. Encima hay botones de filtro: **Todos**, un botón por cada
protocolo confirmado por el contenido (con su recuento) y dos discontinuos, **≈ Estimación por puerto** y **? Sin
determinar**. Una estimación por puerto nunca crea un botón de protocolo salvo que marque *los filtros de protocolo
incluyen estimaciones por puerto*, y aun así la fila conserva su forma de estimación. *El protocolo y el puerto no
coinciden* deja las filas con la línea descrita arriba. Las columnas se pueden ordenar. **¿Qué significan las
etiquetas?** abre las tres formas con una frase cada una. La línea bajo la tabla cuenta lo que se muestra: *8 de 8
conexiones mostradas: 5 confirmadas por el contenido, 3 estimaciones por puerto, 0 sin determinar.* En un teléfono cada
fila es un bloque, con una etiqueta escrita para cada cifra.

## Lo que nada de esto puede decirle

* Qué hay **dentro** de TLS, SSH o una VPN. SFTP se muestra como SSH; FTPS, IMAPS y similares se muestran como TLS.
* Un túnel dentro de TLS en el puerto 443 parece HTTPS.
* Una **estimación por puerto es una estimación**. DENIS nunca la cuenta como protocolo y ninguna regla que necesite el
  contenido la lee.
* **Quién abrió la conexión** es una etiqueta aparte (*Abierta por este dispositivo / el otro extremo*), con su propio
  fundamento.
* Un protocolo que DENIS no reconoce (por ejemplo, Syslog, SSDP) solo puede ser una estimación por puerto. Las
  herramientas de acceso remoto y los túneles que DENIS no puede ver por el contenido se enumeran en la sección anterior.

Los puertos de una estimación proceden de una tabla que se distribuye con DENIS (`src/port_table/ports.tsv`, generada a
partir del registro de nombres de servicio de IANA y de los documentos propios de los protocolos industriales); DENIS
nunca la descarga, y cada fila dice si se comprobó contra el registro (*documentado*) o no (*mejor estimación*).

## En la API

Todos los campos son opcionales y faltan en una respuesta anterior a la 4.8.0:

| Campo | Significado |
|---|---|
| `protocol` | el id del catálogo (`ssh`, `tls`, `modbus` …), **solo** cuando se reconoció por el contenido |
| `protocol_basis` | `content`, exactamente cuando `protocol` está presente |
| `port_guess` | el servicio que suele llevar el puerto, solo cuando no se reconoció ningún protocolo; nunca se copia en `protocol` |
| `transport`, `port` | el puerto de servicio de la fila |
| `protocol_why` | por qué no hay protocolo, solo en una fila sin él: `started` (la conexión empezó antes de que DENIS la viera: pasaron segmentos TCP de la fila en la ventana y ninguno era un SYN, así que no se vio abrirse ninguna conexión de la fila), `notlisted` (los primeros paquetes se leyeron y no coinciden con ningún protocolo de la lista), `notusual` (4.11.0: lo mismo, y tampoco son el protocolo habitual del puerto; `port_guess` falta entonces), `off` (el reconocimiento estaba desactivado o en pausa mientras pasaba el tráfico), `encrypted` (el contenido está cifrado y no muestra protocolo propio; la consola lo conoce, DENIS todavía no lo escribe). Un lector ignora un código que no conoce. Falta cuando nada lo explica (una conexión solo de confirmaciones) |
| `services` | en un destino de línea base: hasta 4 servicios de esa dirección, los más nuevos primero, cada uno con los campos anteriores, `last_seen` y `bytes` |

**Nombre del servidor (`sni`).** La consola muestra el nombre de servidor TLS cuando una fila lo lleva, pero DENIS no lo
escribe. El nombre está más allá de los primeros 64 bytes de un paquete que lee el reconocimiento (la única carga útil
que se guarda por flujo), y la captura de nombres de las listas de amenazas lo lee solo para comparar y no almacena nada,
a propósito. Así que por ahora una fila TLS dice «Nombre del servidor no registrado».

Lo llevan una fila de destino de `GET /api/assets/{id}/baseline`, una fila de relación de una respuesta de Investigar y
una conversación industrial. Una alerta escrita por las tres reglas de protocolo tiene `basis`, `protocol`, `port` y
`transport` en su `raw_details`; una alerta de las reglas de entrada tiene `service` y `service_basis: "port"`. Los bytes
de carga útil nunca aparecen en la API ni en los registros.

**Tamaño de una fila de línea base (medido).** Los servicios hacen más grande la fila de línea base de un dispositivo. La
peor fila que permiten los límites (2000 destinos por familia de direcciones, el `max_destinations` predeterminado, cada
uno con 4 servicios que llevan todos un protocolo) ocupa unos 2,3 MB de JSON (eran 3,8 MB con 8 servicios), frente a
unos 0,74 MB sin servicios; una prueba lo mantiene por debajo de 2,4 MB
(`model::tests::the_worst_baseline_row_with_services_is_bounded`). La fila se vuelve a escribir siempre que cambia la
línea base, así que un servidor muy activo que de verdad alcance estos límites escribe unos pocos MB por volcado. Los
dispositivos típicos tienen muchos menos destinos y servicios.

<!-- source-sha256: 3667438f39f54c2d96ce4d89417625d00b98cdae806b020c5414338ec1c45268 -->
