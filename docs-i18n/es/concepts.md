# Conceptos

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/concepts.md).*

## Cómo se encuentran los dispositivos

| Técnica | Tipo | Qué aporta |
|---|---|---|
| ARP (solicitudes, respuestas, barrido) | pasiva + activa | el emparejamiento MAC ↔ IP, la columna vertebral del inventario |
| DHCP | pasiva | el nombre de host del propio dispositivo, la clase de proveedor («MSFT 5.0», «android-dhcp») y la lista de opciones que pide su cliente DHCP, que identifica el software cliente (Windows, macOS, iOS, Android, Linux) incluso cuando el dispositivo tiene una MAC privada y no tiene nombre |
| mDNS / SSDP | pasiva | nombres, servicios (impresora, AirPlay, Chromecast), cadenas de modelo; también se lee por IPv6 cuando IPv6 está activado |
| DHCPv6 (solo IPv6, opcional) | pasiva | el nombre del dispositivo (FQDN del cliente), la clase de proveedor, las opciones que pide y su identificador de cliente; DENIS solo escucha |
| LLDP / CDP / PROFINET DCP | pasiva | switches, puntos de acceso y dispositivos industriales que se anuncian |
| Negociaciones TCP, respuestas a ping | pasiva + activa | familia del sistema operativo (TTL, tamaño de ventana, orden de las opciones) |
| Protocolos industriales | pasiva | qué dispositivos son PLC/HMI y quién habla con quién ([Guía de OT](ot-guide.md)) |
| Escaneo de puertos (81 puertos habituales) | activa | servicios abiertos |

El fabricante procede del registro IEEE compilado en el programa (funciona sin conexión). Los teléfonos y portátiles
que usan una **dirección MAC privada o aleatoria** no tienen fabricante; DENIS los etiqueta como *(MAC privada)*.

Cada suposición sobre el tipo de dispositivo y el sistema operativo es un conjunto de reglas ponderadas, y la página del
dispositivo enumera las reglas que se activaron en **Por qué esta suposición**. Si DENIS se equivoca, corríjalo (Editar
dispositivo → Tipo de dispositivo); su valor prevalece en todas partes.

## Visibilidad: qué se puede ver desde dónde

Un switch de red envía a cada máquina solo el tráfico dirigido a ella, además de las difusiones. Por tanto:

* El **descubrimiento** funciona desde cualquier máquina del segmento de red (la difusión y la multidifusión son
  visibles para todos).
* El **análisis de tráfico** (`--flows`: quién habla con Internet, cuánto y por qué puertos; conversaciones
  industriales) solo ve el tráfico que *cruza la interfaz en la que escucha DENIS*. Para ver una red entera,
  coloque el recolector donde está el tráfico:
  * en el propio **router o cortafuegos**, o
  * en un **puerto espejo (SPAN)** o un tap de red de un switch, o
  * un recolector por segmento.
* En un servidor corriente en un puerto corriente, `--flows` solo ve el tráfico propio de ese servidor.
* **`--mirror-iface`** (repetible) permite que una instancia haga ambas cosas a la vez: `--iface` sigue haciendo el
  descubrimiento exactamente como se ha descrito, y cualquier número de interfaces adicionales, solo de captura
  (cada una conectada a un puerto espejo/SPAN, una por VLAN, por ejemplo) se decodifican en la misma contabilidad de
  flujos, sin necesidad de un proceso `denis` separado por VLAN. Un espejo en una subred/VLAN *distinta* de la de
  `--iface` necesita además **`--mirror-subnet`** para indicar ese rango (un puerto SPAN normalmente no tiene una
  dirección propia de la que deducirlo): sin él, el tráfico de esa VLAN es invisible: no se reconoce como local, así
  que no se decodifica nada de él, sin ningún error. Consulte
  [Implementación](deployment.md#una-o-más-interfaces-de-puerto-espejo-para-ver-los-flujos-de-toda-la-red).
* El **tráfico este-oeste** (tráfico entre dos de sus propios dispositivos: un portátil y el servidor de archivos, un
  HMI y un PLC) **no se registra de forma predeterminada**, ni siquiera con `--flows`: muestra un comportamiento
  interno que DENIS de otro modo nunca ve. Actívelo por recolector en Ajustes → Captura → Interfaz de red (surte
  efecto de inmediato), o con `--east-west` en un agente remoto. Se guarda entonces como *aristas de relación*: quién
  habló con quién, por qué protocolo y puerto, cuándo se vio por primera y última vez, y si se vio al cliente abrir la
  conexión TCP (`initiator: syn`) o solo se supuso a partir de los números de puerto (`ports`). Tiene límites en cada
  paso (20.000 parejas de dispositivos por ventana de captura de 10 segundos, 256 aristas por dispositivo para los
  pares entre dispositivos y 256 para las direcciones externas, el periodo de retención general); lo que recortó cada
  límite está en la página Estado. Pasado el límite de una ventana, cada uno de los demás dispositivos aún tiene algo
  de sitio (unos 60 pares), así que un dispositivo que la llena no oculta a los demás (4.10.1; lo mismo para las
  conexiones a Internet, las consultas de nombres y las conexiones desde Internet). Reglas que lo usan: `lan_scan`, `admin_into_critical` y
  `segmentation_violation` ([Reglas de detección](detection-rules.md)). Con él desactivado, no se registra nada entre dos de sus propios dispositivos más allá de las
  conversaciones industriales que DENIS ya decodifica; consulte [Relaciones](#relaciones-y-la-sección-investigar) más
  abajo.
* El **DNS pasivo** (también opcional, desactivado de forma predeterminada) lee las respuestas DNS que cruzan la misma
  interfaz y recuerda qué nombre consultó cada dispositivo, pero solo las consultas que realmente la cruzan: un espejo
  del lado LAN (o DENIS ejecutándose en el propio servidor DNS) ve las consultas de cada dispositivo, un espejo del
  enlace WAN solo atribuye todos los nombres al router, un puerto de switch corriente no ve nada, y el DNS cifrado
  (DoH, DoT) no se ve nunca. Consulte [DNS pasivo](passive-dns.md).

Ponga **un recolector por segmento de red**. Dos recolectores en el mismo segmento (por ejemplo, la captura propia del
maestro más un agente en la misma LAN) informan de cada dispositivo dos veces, una por sitio: la identidad de un
dispositivo es `(site, MAC)` por diseño. Si ocurre, un administrador puede indicar que un agente observa la misma red
que la captura local (*Sitios* → *Misma red que…*) y después fusionar las copias que ya haya notificado con los
dispositivos locales; consulte [Solución de problemas](troubleshooting.md).

## IPv6 (opcional)

IPv6 está **desactivado de forma predeterminada**; una instalación solo IPv4 no cambia por su causa. Actívelo con
`--ipv6` en `denis run` o `denis agent` (solo es una opción de línea de órdenes: no hay ningún interruptor en la
consola) y añada `--ipv6-subnet <prefix>` (repetible) para indicar qué prefijos IPv6 son suyos. A diferencia de IPv4,
una interfaz puede tener varios prefijos globales y una dirección de enlace local a la vez, así que DENIS no adivina
«la subred». Consulte [Implementación](deployment.md#opciones-de-denis-run-y-denis-agent).

| Usted indica | DENIS hace |
|---|---|
| solo `--ipv6` | lee el descubrimiento de vecinos IPv6 y los anuncios de router (las direcciones IPv6 de un dispositivo aparecen en su panel, solo para lectura, y en la columna `ipv6` del CSV de dispositivos), lee los anuncios mDNS, SSDP y DHCPv6 para obtener nombres e identidad, y detecta conflictos de direcciones, un vecino falsificado y un router IPv6 nuevo. A menos que se use `--passive-only`, también busca dispositivos IPv6 en su propio enlace (más abajo) |
| además `--ipv6-subnet` | contabiliza también el tráfico IPv6 (requiere `--flows` o una interfaz espejo): el tráfico que sale de la red, el tráfico entre sus propios dispositivos (con `--east-west`), el DNS pasivo y los protocolos industriales decodificados sobre IPv6 |

Qué está cubierto:

* **Detección.** El tráfico IPv6 se juzga con las mismas reglas que IPv4: [`new_destination_v6`](detection-rules.md#new_destination_v6--ndp_mismatch-las-contrapartes-de-ipv6)
  (la forma IPv6 de `new_destination`), `new_port`, `lan_scan`, `outbound_fanout`, `threat_list_match`,
  `segmentation_violation`, `dns_resolver_changed`, las reglas de TI y las reglas industriales. IPv6 tiene su propio
  periodo de aprendizaje: con los flujos IPv6 recién activados, no se alerta de nada durante el primer periodo de
  aprendizaje, y una instalación que ya tenía flujos IPv6 desde la 4.0.2 los aprende una vez más tras la actualización.
* **Conflictos de direcciones.** Dos dispositivos que reclaman una misma dirección IPv6 generan `arp_conflict` (la
  alerta indica `family: ipv6`). Es deliberadamente discreta: solo cuenta una disputa clara (un aspirante a la
  dirección del router IPv6, de inmediato; cualquier otra dirección, solo cuando dos dispositivos se la intercambian de
  un lado a otro en cinco minutos). Los anuncios anycast y de proxy, un relevo tras un silencio y una dirección que
  cambia de manos una sola vez no son conflictos, porque las direcciones de privacidad de IPv6 rotan constantemente.
* **Encontrar dispositivos.** El descubrimiento pasivo aprende una dirección solo a partir del descubrimiento de
  vecinos, nunca de una carga útil. Además, una vez por barrido (no con `--passive-only`, ni en el perfil OT salvo con
  `--active`) DENIS envía una solicitud de eco a todos los nodos (se omite mientras se conozca un dispositivo
  industrial: a estos nunca se les hace ping) y como máximo 1.024 Neighbor Solicitations, a ritmo controlado, a las
  direcciones que un dispositivo *conocido* tendría si usara su dirección de hardware (de enlace local, y en cada /64
  que se sabe que usa la red, como máximo cuatro). Nunca escanea un rango de direcciones, y no se sondean los
  dispositivos con direcciones de hardware aleatorias. Los dispositivos que solo usan direcciones de privacidad
  responden con su dirección de enlace local (así que se encuentran); sus direcciones globales se aprenden cuando
  hablan.
* **Identidad.** Los mensajes IPv6 de mDNS, SSDP y de *cliente* DHCPv6 alimentan los mismos campos de nombre de host,
  modelo y proveedor que sus versiones IPv4. DHCPv6 da el nombre del cliente (FQDN), su clase de proveedor y las
  opciones que pide; los mensajes retransmitidos se leen solo cuando el retransmisor indica la dirección de hardware
  del cliente y (desde la 4.6.2) solo añaden un nombre a un dispositivo que DENIS ya conoce por un nombre: un mensaje
  retransmitido nunca añade un dispositivo, nunca le da a uno su primer nombre y no fija ninguna clase de proveedor,
  ya que la dirección de hardware que contiene es la palabra del retransmisor. Las respuestas del servidor nunca se
  leen. De estos mensajes no se registra la dirección IPv6 del remitente.
* **NAT64.** Un dispositivo de una red solo IPv6 que contacta con una dirección IPv4 incluida en una lista a través
  de una pasarela NAT64 (`64:ff9b::/96` o `64:ff9b:1::/48`) genera `threat_list_match`. No se reconoce un prefijo
  NAT64 específico del sitio.
* Los **agentes remotos** envían sus datos IPv6 al maestro igual que los datos IPv4; un maestro más antiguo ignora los
  registros IPv6 que no puede leer en lugar de rechazar el informe completo.

Lo que sigue siendo solo IPv4: el barrido ARP, los escaneos de puertos y las lecturas de banners (así que los
servicios y las versiones de software se encuentran solo en direcciones IPv4). No se leen LLMNR sobre IPv6 ni el
tráfico de detección de direcciones duplicadas.

**Verificado frente a no verificado.** Todo esto está probado con tramas construidas a mano y pruebas de integración.
No se ha ejecutado en una red real de doble pila, y el envío por socket sin procesar del descubrimiento activo solo se
ha comprobado en cuanto al formato del mensaje y el manejo de errores, no en hardware. Las puntuaciones de las alertas
para IPv6 reutilizan las de IPv4 y puede que haya que ajustarlas con tráfico IPv6 real.

Un espejo también puede llegar a DENIS en una VLAN (RSPAN) o como paquetes ERSPAN, VXLAN o Geneve: consulte [Espejo por túnel](tunnel-mirroring.md).

## Periodo de aprendizaje

Una instalación recién hecha no sabe nada, así que todo parecería «nuevo». Durante las primeras **24 horas** (ajustable
con `--learning-minutes`) DENIS solo aprende. Cada sitio remoto tiene su propio periodo de aprendizaje, y también lo
tiene la línea base de tráfico de cada dispositivo. Excepciones: los conflictos ARP, los comandos de control
industrial y los protocolos industriales que cruzan el límite de la red alertan de inmediato. Un reloj que se ajusta
mientras transcurre el periodo (un equipo que arrancó con la hora desfasada) no lo acorta: DENIS detecta el salto y
conserva el tiempo restante.

## Líneas base

Para cada dispositivo con tráfico, DENIS aprende: las direcciones con las que habla, los puertos que usa, cuánto envía
en una ventana de 5 minutos (media y dispersión) y en qué horas del día está activo. Las alertas son desviaciones
respecto de lo normal *de ese dispositivo en concreto*, no de un umbral global.

## Puntuaciones, gravedad y ajuste

Cada alerta tiene una **puntuación de 0 a 100** y una lista de los factores que hay detrás (visibles en la interfaz y
en las notificaciones). La gravedad sigue a la puntuación: por debajo de `--min-score` (30) solo se registra
(*info*), 30–49 *bajo*, 50–69 *medio*, 70 o más *alto*.

¿Demasiado ruido? **Baje una regla en lugar de desactivarla:** `--rule-weight new_destination=0.5` reduce a la mitad
sus puntuaciones; un peso de `0` la desactiva. Suba `--min-score` para ver menos alertas y más importantes. Consulte
[Reglas de detección](detection-rules.md).

Las alertas relacionadas sobre el mismo dispositivo (o el mismo patrón de ataque reconocible) se agrupan además en un
**[incidente](incidents.md)** con su propia prioridad, de modo que un suceso de varias fases es una sola cosa que
tratar en lugar de varias filas separadas.

## Puntuación de riesgo

Cada dispositivo tiene además una **puntuación de riesgo** (0–100) construida a partir de lo que expone y de lo que ha
hecho: Telnet/RDP/FTP… abiertos, un tipo sin identificar, categorías «sin parches por naturaleza» (IoT, cámaras) y sus
alertas *sin confirmar* (las recientes y graves cuentan más). Los factores se enumeran en la página del dispositivo.
**Confirmar** una alerta elimina su contribución: el flujo de trabajo es *investigar → confirmar → el riesgo baja*.
Desde la 4.10.1 cada regla dice cuánto pesan sus alertas: las señales de un ataque (un escaneo, una puerta de enlace
predeterminada cambiada, minería, un servidor DHCP no autorizado) y lo que se sale de lo normal en una red bien
llevada pueden hacer que un dispositivo sea de alto riesgo; los destinos nuevos, los protocolos en texto claro y cosas
cotidianas parecidas, y lo que un emisor de syslog solo comunica, suman juntos como máximo 30 puntos. La criticidad
(Editar dispositivo) hace que las alertas sobre un dispositivo importante pesen más. No lee los
[Hallazgos](detection-rules.md#hallazgos-problemas-permanentes-con-una-solución) propios del dispositivo ni los
resultados del escáner: una coincidencia con una vulnerabilidad explotada conocida o con el fin de vida útil no eleva
por sí sola esta puntuación. Esos hechos persistentes son lo que ordena [Principales exposiciones de
hoy](#principales-exposiciones-de-hoy).

## Principales exposiciones de hoy

Una respuesta breve a «¿qué dispositivos debo mirar primero?». Un dispositivo está en la lista solo si tiene al menos
un **ancla**, un hecho persistente lo bastante grave por sí mismo; cada hecho que justifica su puesto se indica en su
propia línea `+N reason`, con su origen (un banner, una importación de escáner, un hallazgo, un incidente, el registro
de activos). Los puntos son fijos:

| Ancla (cualquiera de ellas pone un dispositivo en la lista) | Puntos |
|---|---|
| Vulnerabilidad explotada conocida (CISA KEV, o su propia lista de CVE; la línea dice cuál), a partir de un banner de software o de un CVE coincidente del escáner | 40 |
| Incidente abierto en *Actuar ahora* o *Investigar hoy* | 35 |
| Resultado crítico del escáner (no contado ya como explotado conocido) | 30 |
| Incidente abierto en *Revisar* o *Puede esperar* | 20 |
| Resultado alto del escáner (solo cuando no hay ninguno crítico) | 20 |
| Software sin soporte (fin del soporte) | 20 |
| Cualquier otro hallazgo de gravedad alta (Telnet abierto, un dispositivo marcado como perdido visto en línea…) | 20 |

| Contexto (solo se añade a un dispositivo que ya tiene un ancla) | Puntos |
|---|---|
| Un dispositivo industrial en el nivel Purdue 0–2 | +25 |
| Clasificado como *crítico* | +20 |
| Clasificado como *alto*, o un dispositivo de clase servidor / nivel Purdue 3 | +10 |
| Clasificado como *bajo* | −10 |
| Sin responsable registrado, en un dispositivo clasificado por encima de lo normal | +5 |

El contexto es la misma evaluación de «qué está en juego» con la que se priorizan los [incidentes](incidents.md), de
modo que ambos nunca discrepan sobre cuánto importa un dispositivo. Cada clase de hecho cuenta una vez por
dispositivo: doce filas altas del escáner son una línea con «+11 más», no doce. Un hallazgo cuyo riesgo se ha aceptado
no es un ancla, y un incidente confirmado no está abierto. El total es solo una clave de ordenación, no una puntuación
de 0 a 100. Todavía no se cuenta nada sobre la accesibilidad («¿puede un atacante llegar hasta él?»).

Aparece en el Panel como **Principales exposiciones de hoy** (hasta cinco dispositivos, una línea cada uno con su
motivo más fuerte y «+N más»; **Abrir los dispositivos en riesgo** bajo la lista) y, en un dispositivo que tiene un
ancla, como **Por qué es una de las principales exposiciones** en la sección Resumen de la ventana del dispositivo, con
todos los motivos. Solo ve usted dispositivos de los sitios que puede leer. API: `GET /api/exposures`
([API](api.md)).

## Orden de trabajo

*Hallazgos → Orden de trabajo* ordena los mismos hechos según lo que hay que hacer con ellos, una fila por cada cosa
que corregir, con los dispositivos que lo necesitan. Un hallazgo está en el primer carril que corresponda:

| Carril | Qué contiene |
|---|---|
| **Confirmar corrección** | Alguien marcó su tarea como corregida, o DENIS confirmó la corrección hace menos de 30 días y aún la vigila |
| **Corregir primero** | Una CVE suya está en una lista de vulnerabilidades explotadas (la fila dice de quién es la lista), **y** se cumple al menos una de estas cosas: en los últimos 30 días se completó una conexión desde Internet al dispositivo; el dispositivo es el actor de un incidente abierto; un dispositivo industrial en el nivel Purdue 0-2, un dispositivo clasificado como *crítico* o *alto*, un dispositivo de clase servidor o del nivel Purdue 3; CISA dice que se usa en campañas de ransomware |
| **Verificar** | No es seguro que el dispositivo esté afectado: un aviso de ICS-CERT que coincidió por el nombre del fabricante. Una fila por cada aviso |
| **Planificar** | Todo lo demás que pondría un dispositivo en *Principales exposiciones* |

Para el software leído de un banner solo cuenta una conexión al puerto de ese servicio. Un resultado de escáner no
dice de qué servicio se trata; ahí cuenta cualquier puerto, y la fila lo dice. Cuando no se puede leer una lista
guardada de vulnerabilidades explotadas, DENIS dice «no se puede determinar» y nunca pone la fila en *Corregir
primero*. Un riesgo que usted aceptó no está en ningún carril. Las filas se juntan cuando un solo cambio las corrige:
la misma comprobación del escáner, o la misma CVE en el mismo producto.

DENIS no tiene un modelo de qué se puede alcanzar desde dónde. Una conexión completada desde Internet es un hecho que
vio; no es prueba de que el servicio se pueda explotar.

## Relaciones y la sección Investigar

DENIS mantiene una **relación** por dispositivo, par (otro dispositivo o una dirección externa), protocolo y puerto,
con la primera y la última vez que se vio, cuánto tráfico y cuántas ventanas de captura. Las relaciones proceden del
tráfico hacia direcciones externas (`--flows`), de las conversaciones industriales que DENIS decodifica, del tráfico
este-oeste cuando está activado (arriba) y, una sola vez al actualizar a la 3.2.0, de los destinos de la línea base
aprendida de cada dispositivo (esas no tienen puerto). Cada una indica cómo la conoce DENIS: **observada** (DENIS vio
el tráfico) o **inferida** (solo a partir de una línea base), y si el lado cliente está **confirmado** (se vio una
negociación TCP, o el protocolo lo dice), **supuesto** (a partir de los números de puerto) o **desconocido** (un
dispositivo y una dirección externa).

El cuadro de diálogo de una alerta tiene una sección plegable **Investigar**, que se carga la primera vez que la abre:
los demás sucesos del dispositivo en la hora anterior y posterior a la alerta, lo que DENIS registró entre el
dispositivo y la otra parte de la alerta (con el contexto de red de esa dirección), qué otros dispositivos contactaron
con la misma parte y el incidente al que pertenece la alerta. Solo lee; no cambia nada. Si el tráfico este-oeste está
desactivado, un contacto entre dos de sus propios dispositivos no aparecerá, y la sección lo indica.

La pregunta «¿ha hablado alguna vez algo con…?» de Preguntar a DENIS también busca en las relaciones, así que
encuentra destinos locales que una línea base nunca incluye. Acepta una dirección IP, un rango CIDR o, donde el DNS
pasivo está activado, un nombre de dominio ([la búsqueda de dominios](passive-dns.md#la-búsqueda-de-dominios)).

## Sitios, agentes y el maestro

Una red pequeña necesita un solo proceso: `denis run`. Para más sitios, ejecute `denis agent` en cada sitio remoto;
recopila localmente y envía resúmenes al maestro (solo conexión saliente, así que funciona detrás de NAT).
Consulte [Implementación](deployment.md#varios-sitios-agentes).

### Qué es un dispositivo: sitio, VLAN, MAC

Un dispositivo es su **dirección MAC en un sitio** (el recolector local o el agente que lo notifica). Esa clave no ha
cambiado en la 4.1, y nada relativo a una VLAN forma parte de ella:

- **Sitio.** Dos sitios pueden usar el mismo rango privado (ambos 10.0.0.0/24). Sus dispositivos son dispositivos
  distintos, incluso con la misma dirección o la misma MAC. Un switch o un conector de aplicación puede
  **vincularse a un sitio** (Red → Equipos, Ajustes → Política de respuesta; la opción aparece una vez que el
  inquilino tiene dos o más sitios): DENIS busca entonces un dispositivo solo en los switches de su propio sitio y
  nunca actúa sobre un dispositivo de un sitio a través del cortafuegos de otro ([Switches](switches.md),
  [Aplicación](enforcement.md)). Un switch o conector **no vinculado** sigue funcionando como antes y se marca como
  «Sin vincular a un sitio» mientras el inquilino tenga varios sitios.
- **VLAN.** La VLAN por la que viajó una trama se registra como evidencia en el dispositivo («Visto en» en el panel
  del dispositivo), cuando la captura puede ver la etiqueta. La misma MAC en dos VLAN es **un solo dispositivo**,
  señalado (ni fusionado ni dividido): un router o un switch de capa 3 está legítimamente en muchas VLAN, y un host que
  cambia de VLAN (802.1X, una VLAN de cuarentena) debe conservar su línea base. La misma dirección reclamada desde dos
  VLAN se anota en la alerta de conflicto («vista en distintas VLAN... normalmente reutilización de direcciones, no
  suplantación»), consulte
  [VLAN en la 4.1](tunnel-mirroring.md#las-vlan-en-la-41-qué-se-anota-y-qué-no-se-combina).
- Las **direcciones de router virtual** (VRRP, HSRP, GLBP) se reconocen por sus rangos de direcciones reservados:
  nunca se señalan como «varias VLAN», cuentan como reenviadores, un cambio de puerto de una de ellas se anota como una
  probable conmutación por error, y DENIS nunca bloquea una.
- **Fuente de captura.** La interfaz principal y cada interfaz espejo son fuentes de captura numeradas. Dos fuentes
  que ven el mismo tráfico lo cuentan dos veces; Estado lo indica
  ([No solape sus espejos](tunnel-mirroring.md#no-solape-sus-espejos)).
- **Red de capa 2 (4.3).** Un número de VLAN solo significa algo dentro de una red de capa 2. De forma
  predeterminada, todas las interfaces de captura de un sitio ven **una** red, así que un espejo y la interfaz
  principal que ven la misma red se comportan exactamente como antes. Cuando un mismo DENIS tiene espejos de dos redes
  separadas (planta A y planta B, ambas con la VLAN 10 y 10.0.0.0/24), un administrador coloca las interfaces en redes
  separadas (`PUT /api/interfaces/capture/l2-domains`, consulte [API](api.md)). DENIS juzga entonces una reclamación
  de dirección por red y VLAN a la vez: la misma dirección en dos redes se notifica como reutilización de direcciones
  (la alerta nombra ambas redes), nunca como que un dispositivo se apropia de la dirección de otro, y no se adivina un
  resultado que identifica un dispositivo solo por su dirección. Las redes separadas nunca relajan una protección de
  la aplicación: el bloqueo sigue comprobando todos los dispositivos del sitio que tienen la dirección. Una interfaz
  que no figura en la lista permanece en la red predeterminada.
  Ajustes → Captura → *Redes separadas* enumera cada interfaz de captura por sitio (las de esta instalación y las de
  cada agente) y establece la red de cada una; un agente recibe su propia configuración con la respuesta a su siguiente
  informe.

  ![Ajustes → Captura → Redes separadas: la interfaz eth2 ve otra planta](../../docs/img/settings-capture-networks.png)

  Cuando dos redes separadas usan la **misma dirección de pasarela** (cada red tiene su propia pasarela), DENIS sigue
  notificándolo, una vez por periodo de espera como cualquier conflicto de direcciones, pero con una puntuación más
  baja: no se suma el peso adicional de una reclamación de pasarela (la posición de intermediario), y la alerta nombra
  ambas redes. Un administrador puede silenciarlas con el ajuste que silencia los conflictos entre VLAN y redes
  (`cross_vlan_conflicts: quiet`); van entonces a la corriente silenciosa con el motivo `gateway_other_network`
  («La dirección de la pasarela se usa en dos redes separadas, cada una con su propia pasarela.»). Un dispositivo que
  reclama tres o más direcciones nunca se silencia. Dentro de una red, y con la red predeterminada de una por sitio,
  una reclamación de pasarela se pondera y nunca se silencia, como antes. Nada de esto entrega la dirección de la
  pasarela al otro dispositivo ni rebaja su protección: la aplicación sigue negándose a actuar sobre la pasarela y
  comprueba todos los dispositivos del sitio que tienen la dirección.
- **Espacio de direcciones (4.4).** Un administrador puede declarar que algunas VLAN (de una red o de varias) comparten
  **una tabla de enrutamiento**, una VRF: Ajustes → Captura → *Espacios de direcciones*, por sitio (`GET` y `PUT
  /api/network/address-spaces`, consulte [API](api.md)). De forma predeterminada no se declara nada y DENIS juzga cada
  VLAN como una red propia, exactamente como en la 4.3: la misma dirección reclamada en dos VLAN se anota como dos
  redes que usan un mismo rango. Una vez que las VLAN se declaran como un espacio, la misma dirección reclamada en dos
  de ellas es un conflicto de direcciones corriente (una red), como dentro de una VLAN. Entre dos espacios no se
  descarta nada: la reclamación sigue anotada, los dos dispositivos siguen siendo dos (un espacio nunca fusiona ni
  divide un dispositivo), y DENIS recuerda quién tiene la dirección en cada espacio, de modo que una consulta que
  indica de qué VLAN procede encuentra el dispositivo correcto, mientras que una que no puede indicarlo sigue
  negándose a adivinar. Una VLAN que no está en ningún espacio sigue siendo una red propia. Los espacios de un
  dispositivo se calculan al mostrarlo, a partir de las VLAN e interfaces por las que se vio (`spaces` en la lista de
  dispositivos, `spaces` y `space` en `GET /api/assets/{id}/l2`). Los espacios de direcciones nunca relajan una
  protección de la aplicación; añaden una: se rechaza una acción que nombra una **dirección** que tienen dispositivos
  de dos espacios distintos de un sitio, y la frase indica qué espacios. Identifique el dispositivo por su dirección de
  hardware, o actúe sobre un puerto de switch. Un sitio que no declaró ningún espacio se juzga exactamente como antes.
  Un agente recibe los espacios de su sitio con la respuesta a su siguiente informe.
  La declaración se comprueba (una VLAN pertenece a un solo espacio, como máximo 32 espacios y 4.096 VLAN por sitio),
  se cambia con la versión que se leyó (el cambio de otra persona es un conflicto, no una sobrescritura) y se escribe
  en el registro de auditoría.
- **Dirección de hardware compartida (4.3).** Una dirección de hardware vista al mismo tiempo (en un plazo de 24
  horas) en dos redes separadas de un sitio, o en dos sitios, se marca como «dirección de hardware compartida» en la
  lista de dispositivos y en la ventana del dispositivo, con el motivo. Es una marca para comprobar (una máquina
  virtual copiada, una dirección de fábrica): DENIS no divide el dispositivo, no fusiona dispositivos de sitios o redes
  distintos y no cambia ninguna decisión de aplicación por ella. Una pasarela, un router u otro reenviador se espera en
  varias redes y no se marca por ello; una dirección de router virtual (VRRP, HSRP, GLBP) nunca se marca. Otro sitio
  solo se menciona a quien puede verlo.
- **La usa más de un dispositivo (4.3, confirmado).** Un administrador del sitio del dispositivo puede confirmar, con
  un motivo, que una dirección de hardware la usa realmente más de un dispositivo (ventana del dispositivo, **Más**,
  «La usa más de un dispositivo»). A partir de entonces DENIS falla en modo cerrado con ella: toda acción que
  identifique el dispositivo por esa dirección de hardware se rechaza, al planificarla y de nuevo al aplicarla (actúe
  sobre un puerto de switch o sobre una dirección); una acción de puerto para el dispositivo ya no confía en el puerto
  en el que se vio la dirección; la tarea de identidad nunca enlaza ni propone la fila. Los dispositivos siguen siendo
  una sola fila (incluidas sus alertas y su historial) hasta que exista una división real; quitar la marca se audita
  igual que ponerla. Una marca en cualquier sitio cuenta para el equipo de todos los sitios (más estricto, nunca más
  laxo), así que un administrador limitado a algunos sitios solo puede ponerla cuando ningún dispositivo de un sitio
  que no puede cambiar tiene la misma dirección de hardware. Como máximo 1000 marcas por sitio.
  ![Ajustes, Captura, Espacios de direcciones: dos espacios de direcciones, Production con las VLAN 10 a 20 en dos redes y Guest con la VLAN 30](../../docs/img/settings-address-spaces.png)

- **Separar en dispositivos distintos (4.4, confirmado).** La marca anterior deja los dispositivos en una sola fila.
  Cuando un administrador sabe que un segundo dispositivo vive realmente en una de las **redes separadas** del sitio
  (Ajustes → Captura → *Redes separadas*), la ventana del dispositivo ofrece *Separar en dispositivos distintos…* (en
  **Más**, en la barra de acciones): las redes en las que está el segundo dispositivo se eligen de la lista propia del
  sitio (con lo que esta fila vio en cada una), se exige un motivo y debe devolverse una huella de lo que se mostró,
  de modo que un cambio entre medias es un conflicto, no una sobrescritura. DENIS mantiene entonces **una fila por red
  indicada** además de la fila original. Solo una dirección que el administrador confirmó obtiene una segunda fila,
  nunca automáticamente: cualquier otra dirección de hardware sigue siendo un solo dispositivo, por muchas VLAN en las
  que se vea. Lo que se oye en una red indicada va a la fila de esa red: una reclamación de dirección (ARP, DHCP, la
  dirección de origen de un flujo) lleva su red, y un nombre, un servicio o una huella que no llevan red siguen la red
  de la última reclamación de la dirección (en un plazo de 15 minutos); en caso contrario van a la fila original, que
  además conserva todo lo visto antes de la separación (sucesos, historial, línea base) y todas las redes no indicadas.
  Para los nombres y las huellas es una mejor estimación, y la ventana lo dice. Los dos dispositivos pueden tener
  la misma dirección IP en sus dos redes sin que haya conflicto entre ellos.
  Lo que sigue siendo estricto: la dirección se marca además como usada por más de un dispositivo, y la marca se
  mantiene cuando se deshace la separación. Toda acción que identifique un dispositivo por esa dirección de hardware se
  rechaza, y una tabla de switch no tiene red, así que una dirección de hardware vista en un puerto no se asigna a
  ninguna de las filas (los datos de puerto de una dirección separada son ambiguos y una acción de puerto sobre ella se
  rechaza). La detección se sigue manteniendo por dirección de hardware: las alertas (incluidas las generadas a partir
  de una reclamación de dirección, como un conflicto de direcciones), el comportamiento normal aprendido (con quién
  habla el dispositivo), los flujos y las conversaciones industriales permanecen en la fila original. Lo que obtiene el
  segundo dispositivo es su propia fila con sus propias direcciones, nombres, servicios, puertos abiertos, huella y
  evidencias de capa 2. *Deshacer la separación* (o *Volver a unir este dispositivo* en una fila adicional) pliega las
  filas adicionales en la original: el historial, los nombres, las direcciones y las alertas de la fila adicional se
  conservan en ella; la entrada desaparece, la marca permanece. Un deshacer que se detiene a medias indica cuántas
  filas siguen separadas, abre el dispositivo original y mantiene abierto el formulario para deshacer de nuevo. El
  recolector de un sitio remoto recibe la separación con la respuesta a su siguiente informe; las filas adicionales de
  un recolector incorporado pasan al sitio local junto con el dispositivo y llevan consigo la separación y la marca.
  Como máximo 200 direcciones separadas por sitio y 8 redes adicionales por dirección; cada cambio se audita
  (`identity.mac_split`, `identity.mac_unsplit`).

  ![El panel de dispositivo de un administrador, con el botón Separar en dispositivos distintos](../../docs/img/device-split.png)

  (Esta imagen es anterior a la 4.8.0: el botón está ahora en **Más**, en la barra de acciones de la ventana del
  dispositivo.)

  ![El cuadro de diálogo Separar en dispositivos distintos: las redes en las que está el segundo dispositivo y un motivo](../../docs/img/device-split-dialog.png)

## Zonas horarias

Las reglas basadas en la hora del día usan la *zona horaria local del servidor* o, para los dispositivos de un sitio
remoto, la zona horaria propia de ese sitio cuando un administrador la ha definido (página Sitios, «Zona horaria»; un
nombre IANA como Europe/Bratislava, con el horario de verano incluido: un cambio de reloj se detecta en un minuto; un
desfase fijo como UTC-05:00 se sigue aceptando, pero no sigue el horario de verano; la zona propia del servidor es la
predeterminada; la base de datos de zonas procede del sistema operativo cuando la tiene y, en caso contrario, de una
copia incluida en DENIS). Las marcas de tiempo de la interfaz usan la del navegador; las exportaciones y el informe
usan UTC y lo indican.

## Detalles de la consola

Explicaciones que antes aparecían en las pantallas de la consola. La consola muestra una versión breve tras el pequeño botón (i) situado después de la etiqueta que explica; «Más en la documentación» dentro de él lleva aquí.

* Dispositivos con al menos un hecho persistente grave (una vulnerabilidad explotada conocida o crítica, software sin soporte, un incidente abierto, un hallazgo de gravedad alta), ordenados por esos hechos y por lo que está en juego en el dispositivo. Cada punto se enumera con su origen.
* Cada producto y versión que DENIS ha leído del banner de servicio de un dispositivo (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), agrupado por software en lugar de por dispositivo: los mismos datos que la página Hallazgos ya contrasta con las vulnerabilidades explotadas conocidas y las fechas de fin de soporte, vistos en toda la flota.
* Debilidades persistentes y problemas de mantenimiento de su inventario: a diferencia de las alertas, permanecen hasta que corrige la causa y desaparecen solos una vez que lo ha hecho.
* Hallazgos con los que alguien decidió convivir, y por qué. Vuelven a contar cuando vence el plazo o cuando un administrador retira la decisión.
* DENIS sigue vigilándolos: avisa 14 días y 3 días antes de que venza una decisión, vuelve a escanear los de puertos abiertos una vez al día y anota en el registro de sucesos cuándo ha desaparecido un problema.

<!-- source-sha256: d6566e4ce0dbdefc86d886c22db19d163740b84a33b476ae07950cca1403b896 -->
