# Herramientas de seguridad que pueden señalar a DENIS

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/security-tools.md).*

DENIS encuentra los dispositivos escuchando y, salvo que le diga que no lo haga, preguntando. Para un sistema de
detección o prevención de intrusiones (IDS/IPS), un producto de protección de endpoints (EDR/antivirus con módulo de
red) o un cortafuegos con prevención de amenazas, el preguntar se parece al primer paso de un ataque: un equipo que
contacta con muchas direcciones y muchos puertos. Si una herramienta así se ejecuta en el servidor de DENIS, o está
entre él y los dispositivos, puede generar una alerta de «escaneo de puertos» o de «ARP» sobre DENIS. Esta página dice qué envía el descubrimiento a los dispositivos de su red, y nombra lo demás que envía DENIS, para que pueda reconocer la alerta, permitirlo a propósito o reducirlo.

## Qué envía DENIS

Todo lo de la tabla se envía solo desde el servidor de DENIS. Los barridos van a hosts de la **propia subred de la
interfaz principal** (los dispositivos vistos en un puerto espejo o en otra red supervisada nunca se barren). La única
excepción es un dispositivo concreto y conocido que se vuelve a escanear a petición (**Escanear de nuevo**, una
confirmación de corrección, una nueva comprobación de riesgo, la verificación de una tarea): se le escanean los puertos
y, si no responde, se le hace ping, esté donde esté, según lo permitan los interruptores de escaneo de puertos y ping
de su red, y nunca si es industrial. Nada de esto se envía con `--passive-only`, ni en el perfil OT salvo
que se indique `--active`.

| Qué | Cuándo | Detalle |
|---|---|---|
| Barrido ARP | cada 300 s (`--sweep-interval`, al menos 30 s) | una petición ARP «who-has» para cada dirección de la subred (hasta 1022 hosts, un /22; de una red mayor, solo el /24 propio de DENIS), dos pasadas, separadas 2 ms (50 ms en el perfil OT) |
| Ping (eco ICMP) | en cada barrido, salvo que el ping esté desactivado | una petición de eco a cada host que respondió al barrido ARP, tiempo de espera de 800 ms |
| Escaneo de puertos TCP | por host, como máximo una vez cada 1800 s (`--rescan-interval`), y para todos los hosts cuando alguien pulsa **Escanear ahora** (`POST /api/scan`); nunca mientras el escaneo de puertos esté desactivado | una conexión TCP normal (establecimiento completo, sin escaneo SYN semiabierto) a cada uno de 81 puertos habituales (la lista de `SCAN_PORTS`, `src/fingerprint.rs`), hasta 64 conexiones a la vez, 800 ms de espera cada una |
| Lectura de banners | tras el escaneo de puertos, en los puertos hallados abiertos (así que nunca si el escaneo de puertos está desactivado) | una conexión a cada uno de los puertos 21, 22, 25, 80, 8000, 8080 y 8888 que se encuentren abiertos (lee el saludo o la cabecera HTTP); también los puertos 23, 445, 1433 y 3306 (Telnet, SMB, MSSQL, MySQL/MariaDB), salvo con `--no-extended-banners`. SMB y MSSQL envían una breve negociación fija (no se autentica nada) |
| Sondeo de certificado y página web | **desactivado de forma predeterminada**; si se activa, cada 24 h o 7 días | negociaciones TLS (más dos comprobaciones cortas de si el servidor todavía acepta versiones antiguas de TLS o cifrados débiles, y una más cuando no se leyó ningún certificado) y un `GET /` en puertos que el escaneo ya encontró abiertos; como máximo 8 dispositivos a la vez |
| Descubrimiento IPv6 | solo con `--ipv6` | una petición de eco a todos los nodos y como máximo 1024 solicitudes de vecino (Neighbor Solicitation) espaciadas por barrido, solo de enlace local |

**Solo lo que usted configura envía más**, también con `--passive-only`: la lectura de los switches que usted añadió (SNMP, UDP 161), las [comprobaciones de servicios](service-checks.md) y la prueba de estabilidad de la conexión, y las peticiones a los cortafuegos, controladores y servicios en la nube que usted conectó. Cada una va solo a la dirección que usted escribió.

No hay ningún exploit, ni adivinación de contraseñas, ni sondeo de vulnerabilidades. Las «vulnerabilidades» en DENIS
proceden de comparar los banners y puertos que ya ha leído con sus propios datos, o de importar los resultados de un
escáner; ninguna de las dos cosas envía nada adicional a los dispositivos.

A los dispositivos industriales (OT) nunca se les hace ping, ni escaneo de puertos, ni lectura de banners, en ningún
perfil. Un dispositivo cuenta como industrial cuando DENIS lo ha identificado así o cuando un administrador ha puesto un
tipo industrial en su ficha del registro (desde la 4.6.2; un dispositivo que solo ve un agente remoto queda protegido
por lo que identifique el agente).

## Por qué puede reaccionar una herramienta de seguridad

* **Escaneo de puertos.** Una función de detección de escaneos cuenta cuántos puertos (o hosts) distintos toca un
  origen en poco tiempo. El servidor de DENIS conectando a 81 puertos de cada uno de muchos hosts en un barrido supera
  esos umbrales por diseño. Como DENIS completa el establecimiento de la conexión y luego la lee o la cierra, parece un
  escaneo por conexión.
* **ARP.** Una petición ARP para cada dirección de la subred desde un solo host parece un reconocimiento ARP para las
  herramientas que lo vigilan.
* **Barrido de ping.** Peticiones de eco a muchos hosts seguidas es el patrón clásico de barrido.
* **Sondeos de banners y TLS.** Una conexión corta que envía un mensaje fijo y se cierra puede coincidir con firmas de
  escáneres para comprobaciones de SMB, MSSQL o versiones de TLS.

Ejemplos típicos son productos de endpoint en el propio servidor de DENIS (un mensaje de «amenaza de red bloqueada:
ataque de escaneo de puertos»), un IPS en un cortafuegos entre el servidor de DENIS y una VLAN, sistemas de detección
de red que observan un puerto espejo y protección de endpoints gestionada en la nube. Los nombres de los productos
cambian; la causa es la misma.

## Qué hacer

1. **Confirme el origen.** La alerta nombra como atacante la dirección del servidor de DENIS. Si es así, la alerta es
   DENIS haciendo lo que está configurado para hacer. Si el origen es cualquier otra dirección, trátelo como un hallazgo
   real y no lo descarte basándose en esta página.
2. **Permita el servidor de DENIS solo para esa detección.** En la herramienta de seguridad, añada la dirección del
   servidor de DENIS a la lista de exclusiones o permitidos de las detecciones de escaneo de puertos, barrido ARP y
   barrido de ping (los nombres varían según el producto: direcciones de confianza, excepciones del IDS, exclusiones de
   detección de escaneos). Prefiera una regla que nombre esa única dirección y esa única detección. **No** desactive la
   herramienta de seguridad ni excluya toda la subred.
3. **Informe al equipo de seguridad** de que el servidor de DENIS es un escáner autorizado, para que una alerta
   posterior de otro origen no se dé por buena junto con esta.
4. **Reduzca lo que se envía** si no es posible permitirlo, vea más abajo.

## Cómo reducir el sondeo

Las opciones son de `denis run` y `denis agent`
([Instalación y despliegue](deployment.md#opciones-de-denis-run-y-denis-agent)); las dos primeras son las únicas que
detienen el tráfico por completo. El escaneo de puertos y el ping también se pueden desactivar en la consola, para
todas las redes o para una (vea
[Interruptores de escaneo de puertos y ping](#interruptores-de-escaneo-de-puertos-y-ping) más abajo).

| Objetivo | Cómo |
|---|---|
| No enviar nada en absoluto | `--passive-only`. DENIS entonces solo escucha: ARP, DHCP, mDNS, SSDP, LLDP/CDP y similares. Faltarán en el inventario los dispositivos que nunca se anuncian, las listas de puertos, los banners y el sondeo de certificados |
| Solo escuchar en una red industrial o sensible | `--profile ot` (sin barrido, sin ping, sin escaneo de puertos, sin lectura de banners). `--active` vuelve a añadir un barrido ARP lento y espaciado |
| No enviar nada, desde la consola | Ajustes → Captura → Sondeo activo, **Barrido ARP** desactivado (4.4; el inicio rápido hace lo mismo con *No, solo escuchar*). El ping, el escaneo de puertos y el sondeo de certificados y páginas web dependen del barrido, así que también se detienen. Los dispositivos aparecen entonces cuando hablan. Surte efecto en el siguiente barrido, sin reinicio |
| Detener el escaneo de puertos, mantener el barrido ARP y el ping | Ajustes → Captura → Sondeo activo, **Escaneo de puertos** desactivado, o `--no-port-scan`. La lectura de banners se detiene con él. Las listas de puertos y los banners dejan de actualizarse |
| Detener el ping, mantener el barrido ARP | **Ping** desactivado en el mismo sitio, o `--no-ping` |
| Detener uno u otro solo en una red | Ajustes → Captura → Redes supervisadas, **Sondeo…** en esa red: escaneo de puertos y ping, cada uno *como el ajuste global*, *activado* o *Desactivado* |
| No sondear nunca algunos rangos | `--exclude 10.20.0.0/24` (se puede repetir). Los hosts de ahí se siguen observando de forma pasiva |
| Sondear con menos frecuencia | `--sweep-interval` (segundos entre barridos, mínimo 30) y `--rescan-interval` (segundos mínimos entre escaneos de puertos de un host). Subirlos, por ejemplo, a 3600 y 86400 reduce el número de alertas, no su naturaleza |
| Omitir la lectura de banners de Telnet, MySQL/MariaDB, SMB y MSSQL | `--no-extended-banners` |
| Mantener desactivado el sondeo de certificados y páginas web | está desactivado salvo que un administrador lo active (Ajustes → Captura → Certificados y páginas web) |
| Evitar el tráfico de descubrimiento IPv6 | deje `--ipv6` desactivado (lo predeterminado) |
| Evitar escaneos completos manuales | no pulse **Escanear ahora**; fuerza un escaneo de puertos de todos los hosts sin tener en cuenta el intervalo de nuevo escaneo |

Para el servicio de systemd ponga las opciones en los argumentos del servicio o en `/etc/denis/env` como se describe en
[Instalación y despliegue](deployment.md). Las opciones fijan los valores iniciales; se aplican cuando DENIS arranca.

### Interruptores de escaneo de puertos y ping

Una instalación totalmente nueva de la 4.4 o posterior empieza con el **escaneo de puertos desactivado**: el inicio rápido lo pregunta primero, y la comprobación de puertos solo se activa si el administrador la marca. ARP y ping están activados desde el principio. Una instalación que ya existía no se cambia.

Dos interruptores, ambos activados de forma predeterminada (una instalación que nunca los cambia envía exactamente lo que enviaba antes de la 4.2):

* **Escaneo de puertos**: el escaneo por conexión TCP de los 81 puertos, según el calendario, con **Escanear ahora** y
  cuando se vuelve a escanear un solo dispositivo (**Escanear de nuevo**, una confirmación de corrección, una nueva
  comprobación de riesgo, la verificación de una tarea; un dispositivo cuyo escaneo de puertos está desactivado se
  indica en su lugar como excluido del sondeo). La lectura de banners forma parte de él: solo conecta a puertos que el
  escaneo acaba de encontrar abiertos.
* **Ping**: la petición de eco ICMP a cada host que respondió al barrido ARP, y el ping que recibe un solo dispositivo
  cuando no responde a su nuevo escaneo. Con `--ipv6`, las peticiones de eco IPv6 siguen también el interruptor: solo
  salen mientras el interruptor global de ping está activado, nunca hacia un dispositivo cuya dirección IPv4 tiene el
  ping desactivado para su red, y el eco IPv6 a todos los nodos no se envía mientras alguna red supervisada tenga el
  ping desactivado.

Nunca se vuelve a escanear un dispositivo concreto mientras el inventario activo tenga un dispositivo industrial en su
dirección, o mientras dos VLAN reclamen esa dirección, diga lo que diga la petición (la misma regla que en el barrido).

De dónde sale el valor para un host, por cada interruptor:

1. **El ajuste propio de la red.** En Ajustes → Captura → Redes supervisadas, cada red IPv4 tiene **Sondeo…**: escaneo
   de puertos y ping, cada uno *como el ajuste global* (lo predeterminado), *activado* o *Desactivado*. Cuando las redes
   se solapan, decide la más específica que tenga un valor propio. Los barridos cubren solo la subred de la interfaz
   principal (solo su propio /24 cuando tiene más de 1022 direcciones); la tabla indica para el resto que no se barre o
   que se barre en parte. El ajuste de una red sigue aplicándose ahí a un dispositivo concreto que se vuelve a escanear.
   El ajuste de una red desaparece cuando la red deja de supervisarse (se quita en Ajustes, o desaparece de las
   interfaces y de la línea de órdenes), así que nunca vuelve por sí solo si la red se supervisa de nuevo más adelante.
2. **El ajuste de la consola** (Ajustes → Captura → Sondeo activo), una vez que un administrador ha guardado uno.
3. **La opción de arranque**, `--no-port-scan` o `--no-ping`, y si no, activado.

En `denis run` la opción es solo el valor inicial: en cuanto la consola guarda una elección, manda la consola (un
reinicio posterior con una opción distinta no la cambia). **Usar los valores del comando de inicio**, en Sondeo activo,
borra la elección guardada, así que vuelve a aplicarse la opción (`PUT /api/interfaces/probing` con `"default"`). En
`denis agent`, que no tiene consola propia, la opción es el único interruptor: se ignora una elección o un ajuste de red
que un `denis run` anterior guardara en el mismo directorio de datos. `--passive-only` (y el perfil OT sin `--active`)
lo detiene todo, digan lo que digan los interruptores. Los cambios se aplican desde el siguiente barrido (uno que ya
está en curso termina como empezó), sin reinicio, y se registran en el registro de auditoría con el valor antiguo y el
nuevo. Solo los administradores pueden cambiarlos; como el interruptor este-oeste, no piden contraseña (añadir o quitar
una red supervisada sí la pide).

Un ajuste guardado que no se puede leer (un valor dañado, un error de la base de datos) nunca vuelve a activar el
sondeo: el escaneo de puertos y el ping quedan entonces desactivados en todo lo que ese ajuste decidiría (un ajuste de
red cuya red todavía se conoce cuenta como desactivado para esa red; una elección global o una lista que no se puede
leer en absoluto desactiva ambos en todas partes o, mientras DENIS está en marcha, conserva los valores ya en vigor).
El registro y la página Estado lo indican hasta que el ajuste se vuelva a guardar.

### Otros sondeos que siguen los interruptores

El **sondeo de certificados y páginas web** (con su propio interruptor de activación, Ajustes → Captura → Certificados
y páginas web) obedece al interruptor de escaneo de puertos: no conecta a un host de una red cuyo escaneo de puertos
está desactivado. Con el barrido ARP desactivado no conecta a nada (4.10.1). La **prueba de estabilidad de la conexión** no envía pings cuando el ping está desactivado para la
red de su destino (la puerta de enlace o el resolutor público), con `--passive-only` o en una consola que no captura
ella misma (un lector, o la consola de un inquilino alimentada por agentes); la prueba informa entonces de un tramo WAN
vacío y valora solo el tramo del navegador.

### Qué no cubren los interruptores

* Las **solicitudes de vecino IPv6** (Neighbor Solicitations) del descubrimiento IPv6 (`--ipv6`) pertenecen al barrido,
  como el barrido ARP, y se siguen enviando con el ping desactivado; solo se detiene el eco IPv6 a todos los nodos. Vea
  el descubrimiento IPv6.

### Qué no se puede desactivar por separado

* El barrido ARP se desactiva por completo (**Barrido ARP** en Ajustes → Captura, o `--passive-only`, o el perfil OT): no hay ningún ajuste que conserve el ping y el escaneo de puertos y elimine el barrido, porque trabajan sobre los hosts que encontró el barrido. Un nuevo escaneo que usted pida (**Escanear de nuevo**, una confirmación de corrección) se sigue enviando.
* La lista de puertos escaneados, el límite de conexiones (64 a la vez) y el tiempo de espera (800 ms) están fijos en el programa.
* El espaciado del barrido ARP es fijo (2 ms, o 50 ms en el perfil OT) y no se puede cambiar.
* La lectura de banners de los tipos siempre activos (SSH, FTP, SMTP y HTTP) no se puede desactivar por sí sola mientras
  el escaneo de puertos esté activado; solo se pueden desactivar los cuatro tipos ampliados. Desactivar el escaneo de
  puertos los detiene todos.
* `--passive-only`, `--exclude`, los intervalos y `--no-extended-banners` son opciones de arranque, no ajustes de la
  consola.

## Dispositivos con varias direcciones MAC

Un segundo tipo de alerta no tiene nada que ver con el tráfico propio de DENIS. Un punto de acceso, un nodo de red en
malla, un router o un switch suele tener varias direcciones de hardware: una para el puerto cableado y una por cada
radio, que difieren en el último dígito o en los dos últimos. Cuando el dispositivo responde por la misma dirección IP
desde una de ellas y luego desde otra, una herramienta que vigila ARP ve que una dirección IP cambia de dueño, que es
también lo que parece un envenenamiento de la caché ARP o una suplantación de MAC. Una alerta así sobre un punto de
acceso suele ser un falso positivo causado por el punto de acceso, no por DENIS ni por nada de la red.

DENIS vigila lo mismo (la regla `arp_conflict`), y puede mostrar un dispositivo así como **un solo dispositivo** con
varias interfaces: cuando el dispositivo informa de sus propias direcciones (por ejemplo, a través de SNMP o de un
conector) o cuando un administrador enlaza las filas a mano. Vea «un dispositivo por caja física» en la
[API](api.md) y en [Conceptos](concepts.md). Un conflicto ARP abierto pausa el enlace automático hasta que se
resuelve. Para silenciar otra herramienta, use su propia excepción para las direcciones de ese punto de acceso;
compruebe antes que las dos direcciones de hardware pertenecen de verdad al mismo punto de acceso, por ejemplo en su
etiqueta o en su página de administración.

## Vea también

[Inicio rápido](quickstart.md) · [Instalación y despliegue](deployment.md) · [Guía de OT](ot-guide.md) · [Conceptos](concepts.md) ·
[Solución de problemas](troubleshooting.md)

<!-- source-sha256: 13b7ba15997408e650df7d8d152b27158b23cb850e5c9f9e8f89959d206d5ff9 -->
