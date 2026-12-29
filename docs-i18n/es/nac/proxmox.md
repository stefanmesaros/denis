# Aplicación: Proxmox Virtual Environment (VE)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/proxmox.md).*

Estado: **Experimental.** Todo lo que sigue se construyó a partir de la referencia publicada de la API de Proxmox VE y se comprobó contra un clúster Proxmox simulado en las propias pruebas de DENIS. Nunca se ha ejecutado contra un clúster real. Nada de lo que hay aquí figura como validado en hardware.

Uso de laboratorio: el aislamiento de invitados (el bloqueo que existía antes de la 4.1) solo se permite mientras un administrador tenga activado *Permitir conectores experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Las acciones nuevas de la 4.1 (bloqueo de flujo, cuarentena, enlace caído) necesitan además *Permitir acciones experimentales (uso de laboratorio)*. Liberar una acción y retirar lo que DENIS creó siempre funciona.

Además de los rechazos propios del conector, toda acción a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para las direcciones de la lista protegida de este conector, para un invitado que tenga una de esas direcciones, para un invitado de la lista **No poner nunca en cuarentena estos invitados** y para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo), antes de que se envíe nada. Liberar nunca se rechaza por estos motivos.

## Qué puede hacer DENIS en un clúster Proxmox

Un invitado es una máquina virtual (`qemu`) o un contenedor (`lxc`). La ruta antigua lo nombra como `node/qemu/ID` o `node/lxc/ID`. Las acciones nuevas nombran un dispositivo por su **dirección**, y DENIS encuentra el invitado que la posee (vea *Cómo se encuentra un invitado*).

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (aislar el invitado) | Las opciones de cortafuegos propias del invitado: `enable=1`, `policy_in=DROP`, `policy_out=DROP`. Las opciones tal como estaban se registran primero y se vuelven a poner exactamente cuando la acción termina. | No corta una conexión que ya está abierta (vea los límites más abajo). Nunca escribe una regla. |
| **Cuarentena** (conjunto de IP del clúster) | Una dirección del invitado, añadida a un **conjunto de IP del clúster que usted creó** (Datacenter, Firewall, IPSet), con un comentario que la marca como de DENIS. Se vuelve a retirar cuando la acción termina. | Nunca crea ni edita el conjunto, y **nunca escribe una regla de permiso**. Lo que puede alcanzar un invitado en cuarentena lo deciden sus propias reglas de cortafuegos que usan el conjunto (un grupo de seguridad o reglas a nivel de datacenter). DENIS no las comprueba. |
| **Bloquear flujo** (regla de denegación) | Una regla `DROP` por sentido en el cortafuegos del invitado que posee un extremo del flujo, insertada en la posición 0, para exactamente un origen, destino, protocolo y puerto, llamada `denis-<tag>-<id>` en su comentario. Releída. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este Proxmox*. Solo denegación: ningún camino del código construye una regla accept. Nunca `any`, nunca una red, nunca un nombre. Nunca activa un cortafuegos. Una regla no corta las conexiones que ya están abiertas. |
| **Desactivar puerto** (enlace caído) | El dispositivo de red `netN` del invitado recibe `link_down=1`, como si se desenchufara. Cuando la acción termina se restaura a partir del valor actual del dispositivo, de modo que se conserva un cambio que otra persona haya hecho en otra propiedad. | Solo un dispositivo de red de un invitado: nunca un nodo ni su interfaz de gestión. No toca las demás propiedades del dispositivo. |
| Finalizar sesiones | No disponible: Proxmox no tiene ninguna llamada que DENIS pueda usar para terminar las sesiones de un invitado. | |

Cada regla y cada entrada de conjunto de IP que DENIS crea lleva `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` en su comentario. El texto que usted escribió como motivo nunca se envía al Proxmox. DENIS solo elimina objetos que llevan su propio marcador de propietario. Una regla o entrada con un nombre al estilo de DENIS que no lleve el marcador nunca se toca, y la acción se rechaza.

## Cómo se encuentra un invitado

La vía de acciones nombra un dispositivo por su dirección IP (y por la dirección de hardware cuando la petición la trae). DENIS lee `GET /cluster/resources?type=vm`, después la configuración de cada invitado que no sea una plantilla (la dirección de hardware y la dirección fija de cada `netN`, el `ipconfigN` de cloud-init), y para un invitado en ejecución con el agente activado, lo que informa el agente de invitado (y para un contenedor, su lista de interfaces). Solo actúa cuando **exactamente un** invitado posee la dirección:

* ningún invitado la tiene: rechazado;
* más de un invitado la tiene: rechazado, DENIS no actúa sobre ninguno;
* la dirección y la dirección de hardware pertenecen a invitados distintos: rechazado;
* un invitado cuya configuración DENIS no puede leer: rechazado (podría ser el propietario);
* más de 400 invitados: rechazado (demasiados para buscar por dirección).

Nunca se actúa sobre una plantilla. Nunca se actúa sobre un invitado de la lista protegida. Nunca se actúa sobre un invitado que tenga una dirección del propio DENIS, de la puerta de enlace, de un servidor DNS o de directorio o de una red protegida, sea cual sea la de sus direcciones que se nombró.

**Migración en caliente.** Un invitado se mueve entre nodos y la ruta de la API contiene el nodo. Por eso DENIS busca el invitado por su identificador cada vez y usa el nodo en el que está **ahora**, para el cambio y para la liberación. Antes de una liberación comprueba que la máquina que hay tras el identificador todavía tiene las direcciones de hardware que tenía cuando se planificó la acción: si el identificador lo reutilizó otra máquina, DENIS no la toca y la liberación sigue abierta y visible. Un invitado que ya no existe no tiene nada que restaurar, y la liberación lo dice.

## Configuración

1. **Token de API.** En Proxmox VE cree un usuario para DENIS y un **token de API** para él (Datacenter, Permissions). Dé al token un rol con solo lo que DENIS necesita, en la ruta `/vms` (o en invitados concretos):
   * `VM.Audit` para leer los invitados, su configuración y su cortafuegos,
   * `VM.Config.Network` para cambiar las opciones y reglas de cortafuegos de un invitado y el enlace de un dispositivo de red (el aislamiento antiguo también lo necesita),
   * `VM.Monitor` (Proxmox 7) o `VM.GuestAgent.Audit` (Proxmox 8) para que DENIS pueda preguntar direcciones al agente de invitado (opcional; sin él, un invitado solo se encuentra por las direcciones de su configuración) **[verify]**.
   Para el conjunto de IP de cuarentena y para las comprobaciones de que el cortafuegos está activado, el token necesita además `Sys.Audit` en `/` (para leer las opciones del cortafuegos del clúster y los conjuntos de IP) y `Sys.Modify` en `/` (para cambiar un conjunto de IP). Proxmox no tiene un privilegio más restringido para el cortafuegos del clúster **[verify]**. Si no usa la cuarentena, basta `Sys.Audit`. Desmarque *Privilege Separation* o dé al token el propio rol.
2. **Ajustes del conector** en *Red → Equipos* → **Proxmox VE** → **Añadir…**: la **URL base** (`https://<host>:8006`), el **usuario del token** (`user@realm`, por ejemplo `denis@pve`), el **identificador del token**, el **secreto del token**, si **verificar el certificado TLS** (déjelo marcado; Proxmox incluye un certificado autofirmado en cada nodo, así que pegue la CA del clúster, `/etc/pve/pve-root-ca.pem`, en *Certificado fijado*, o desmarque la comprobación en un laboratorio) y *No poner nunca en cuarentena estos invitados*: `100`, `qemu/100`, `pve1/100` o `pve1/lxc/100`. El nodo de una entrada es solo una nota para usted: el número es único en el clúster, y un invitado que pasó a otro nodo sigue protegido. **Ponga en esta lista el invitado en el que se ejecuta el propio DENIS.**
3. **Conjunto de IP de cuarentena (opcional).** Cree un conjunto de IP del clúster (Datacenter, Firewall, IPSet) y **sus propias reglas** que lo usen: por ejemplo, un grupo de seguridad que permita lo que necesita un invitado en cuarentena (DHCP, DNS, NTP, un servidor de remediación) y descarte el resto, incluido en el cortafuegos de los invitados, o reglas de datacenter. DENIS nunca las crea. Escriba el nombre del conjunto en *Nombre del conjunto de IP de cuarentena*. Déjelo vacío para desactivar la cuarentena.
4. **El cortafuegos debe estar activado.** Proxmox aplica los ajustes de cortafuegos de un invitado solo cuando el cortafuegos está activado para el datacenter (Datacenter, Firewall, Options), para el nodo y para el invitado, y un dispositivo de red se filtra solo cuando *Firewall* está marcado en ese dispositivo. Para las acciones nuevas, DENIS lo comprueba y rechaza si no es así (un bloqueo de flujo necesita además el cortafuegos propio del invitado activado; DENIS nunca activa un cortafuegos para ello). El aislamiento antiguo no comprueba nada, como antes: establece las opciones propias del invitado y nada más.
5. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este Proxmox* solo si acepta que DENIS escriba reglas en los cortafuegos de sus invitados. Está desactivado de forma predeterminada, y DENIS no creará ninguna regla mientras esté desactivado; una regla creada antes se retira igualmente al liberar su acción. Cambiarlo necesita su contraseña. Una regla de denegación equivocada puede cortar tráfico.

## Cómo se coloca un bloqueo de flujo

Una regla se crea con `pos=0`, así que es la primera regla del invitado. Después DENIS vuelve a leer las reglas del invitado: si la regla no está ahí, no es lo que se planeó, o hay antes de ella una regla activada que no es de DENIS, DENIS lo rechaza y la retira de nuevo. La regla va en el invitado que posee un extremo del flujo: una regla `out` en el invitado del origen y una regla `in` en el invitado del destino (ambas cuando los dos son invitados, en nodos distintos si hace falta). Para ambos sentidos se hace lo mismo con el flujo inverso. Se rechaza un flujo del que ningún extremo sea un invitado de este Proxmox. Las reglas de una acción se llaman `denis-<tag>-<id>`, `-2`, `-3`, `-4`.

## Qué está verificado

Solo contra el servidor Proxmox simulado de `src/nac_proxmox/connector/tests.rs`: encontrar el invitado (una dirección fija, el agente, un contenedor, la dirección de hardware, ambigüedad, una discrepancia, un invitado que no se puede leer, un invitado desaparecido, demasiados invitados), el aislamiento antiguo con las mismas llamadas que antes, crear, encontrar, posicionar y eliminar una regla con el digest (TCP, UDP e ICMP, rangos, ambos sentidos, dos invitados en dos nodos), el conjunto de IP (añadir, una entrada ajena, un conjunto ausente, una entrada de la que se apropió un administrador), el enlace (un dispositivo qemu y un dispositivo de contenedor, un cambio conservado al liberar, un cambio pendiente que no cuenta), los rechazos por falta de consentimiento expreso y de laboratorio, las comprobaciones del cortafuegos, respuestas perdidas y descartadas en cada escritura (la acción queda *no confirmado* y aún se puede liberar), un paso rechazado (compensado, sin dejar nada, o *aplicada parcialmente* y aún liberable), un invitado que migra, un identificador que ahora pertenece a otra máquina, un invitado eliminado, los huérfanos, la caducidad y que los secretos nunca aparecen en el libro ni en el registro de auditoría.

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `GET /cluster/resources?type=vm` enumera todos los invitados que el token puede ver, con `node`, `vmid`, `type`, `status` y `template`.
* La configuración enumera `netN` como `model=MAC,bridge=...,firewall=1,link_down=1` (qemu) o `name=eth0,hwaddr=MAC,ip=A.B.C.D/N,...` (lxc), las direcciones de cloud-init como `ipconfigN`, y lleva un `digest` que `PUT .../config` acepta como protección.
* `GET .../agent/network-get-interfaces` (qemu) y `GET .../lxc/{id}/interfaces` enumeran las direcciones de un invitado en ejecución.
* `POST .../firewall/rules` acepta `pos=0`; `GET .../firewall/rules` enumera `pos`, `type`, `action`, `source`, `dest`, `proto`, `dport`, `enable` y `comment`; `DELETE .../firewall/rules/{pos}` admite `digest`. Se acepta un comentario de hasta 255 caracteres.
* El `proto` de una regla de cortafuegos acepta `tcp`, `udp`, `icmp` y, para IPv6, `ipv6-icmp`; `dport` acepta `80` y `5000:5010`.
* `GET /cluster/firewall/options` y `/nodes/{node}/firewall/options` indican si el cortafuegos está activado; el ajuste del nodo está activado de forma predeterminada.
* `POST /cluster/firewall/ipset/{name}` con `cidr` y `comment`, y `DELETE .../ipset/{name}/{cidr}`; una entrada conserva el comentario.
* `link_down` es una propiedad de `netN` para los dos tipos de invitado, un invitado qemu en ejecución la aplica enseguida y `GET .../config?current=1` muestra lo que está aplicado (DENIS cuenta un cambio como hecho solo cuando ambas vistas lo muestran; cuando Proxmox rechaza la pregunta, confía en la configuración).
* Un conjunto de IP del clúster filtra el tráfico de los invitados solo a través de reglas que lo usen, y qué reglas alcanzan el tráfico de un invitado depende de su versión de Proxmox y de su cortafuegos (iptables o nftables).
* Una regla o política nueva detiene las conexiones nuevas. El filtro de paquetes acepta los paquetes en los estados de seguimiento de conexiones `ESTABLISHED` y `RELATED` antes que la política, así que una conexión que ya está abierta puede seguir activa. La API no tiene ninguna llamada que vacíe la tabla de seguimiento de un invitado. La relectura confirma la configuración guardada; `pve-firewall` recompila el conjunto de reglas con su propio calendario y ninguna llamada confirma que se haya puesto al día.
* Cambiar las opciones del cortafuegos o una regla solo necesita `VM.Config.Network` sobre el invitado.

* `GET /nodes` lista los nodos con su `status` (`online`, `offline` o `unknown`; documentado en el visor de la API, no comprobado en un clúster).

## Límites

* Mientras un nodo del clúster está caído, no se pueden leer sus invitados. DENIS los deja fuera solo cuando el propio clúster informa de que el nodo está offline y exactamente un invitado que sí se puede leer tiene la dirección (4.10.1); el plan nombra el nodo. Cuando ningún invitado legible tiene la dirección, o un invitado no se puede leer por otro motivo, rechaza.

* Una dirección por petición: se aceptan tanto IPv4 como IPv6 para las acciones sobre hosts y los flujos.
* El tráfico entre dos invitados del mismo puente se filtra solo cuando el cortafuegos está activado para ambos, y una regla en uno no cubre al otro.
* El aislamiento antiguo establece las opciones del invitado para todos sus dispositivos de red; que se filtre un dispositivo sin la marca *Firewall* lo decide Proxmox, y DENIS no lo comprueba en la ruta antigua.
* Un bloqueo de flujo es una regla de cortafuegos de invitado: no cambia lo que hace el cortafuegos del nodo o del datacenter.
* Finalizar sesiones no está disponible.

## Credenciales

Un token de API de Proxmox: *usuario del token* e *identificador del token* (sin secreto) y el *secreto del token*, guardado solo en el almacén de secretos cifrado (`nac.proxmox.token_secret`) y enviado como `Authorization: PVEAPIToken=user@realm!tokenid=secret`. Nunca se escribe en el libro, en el registro de auditoría ni en una notificación.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: la misma dirección de invitado (`node/qemu/ID`), las mismas llamadas a la API en el mismo orden (leer las opciones, escribirlas, releerlas), la misma fila del libro con las opciones tal como estaban. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). La prueba de conexión solo comprueba que la configuración está completa: no hay ninguna petición inofensiva que no nombre un invitado, así que se contacta por primera vez con el clúster cuando usted planifica un bloqueo. Los registros de las acciones nuevas se liberan desde la lista de acciones. Lo único que cambió es quién escribe el registro: la fila del libro la escribe ahora el orquestador de la aplicación, que además aplica el límite horario y el interruptor de emergencia y marca la fila con la instancia del conector.

## Dónde está conectado (4.4)

Con **Leer las máquinas virtuales de este host (solo lectura)** marcado (marcado en un conector nuevo; un conector creado antes de la 4.4 permanece desactivado hasta que lo marque), DENIS lee las máquinas virtuales y los contenedores del clúster y dibuja cada uno bajo el host (nodo) en el que se ejecuta, con el puente de su dispositivo de red como puerto. Solo se envían peticiones `GET`, con el mismo token, dirección y ajuste de certificado que el resto de este conector. Basta un token con el rol PVEAuditor en `/` (solo lectura). Etiquetas de evidencia:

* **documentado** (comprobado el 2026-11-02): `GET /api2/json/cluster/resources?type=vm` y sus campos `node`, `vmid`, `name`, `status`, `type` (`qemu` o `lxc`) y `template`, leídos del cliente del esquema de API generado (la página oficial del visor de API era demasiado grande para leerla entera); el sobre de respuesta `{"data": ...}` y la cabecera `PVEAPIToken=user@realm!tokenid=secret` (wiki de Proxmox); la línea de dispositivo de red `netN: virtio=AA:BB:CC:DD:EE:FF,bridge=vmbr0,tag=10` y el `ipconfigN: ip=10.1.2.3/24` de cloud-init (manual `qm.conf` de Proxmox).
* **mejor estimación** (no comprobado en un clúster): la forma de contenedor `netN: name=eth0,bridge=vmbr0,hwaddr=...,ip=...`, y que `GET /api2/json/nodes/{node}/{qemu|lxc}/{vmid}/config` se la responda a ese token.
* **verificado**: nada todavía. Ningún clúster Proxmox ha respondido estas llamadas para DENIS.

Límites y lo que se deja fuera:

* Se leen como máximo 200 configuraciones de invitados en una pasada, una petición cada vez, dentro de un límite de tiempo; los invitados en ejecución van primero. Si la lista es más larga o se alcanza el límite, la lectura cuenta como parcial: los invitados no leídos conservan lo que se leyó antes, y las notas del conector lo dicen.
* Las plantillas se omiten. Un invitado detenido se enumera a partir de su configuración y se muestra como sin conexión.
* Solo se muestra una dirección cuando la configuración contiene una fija (`ip=` de un contenedor, `ipconfigN` de cloud-init). No se pregunta al agente de invitado (una llamada más por invitado, y su respuesta no se comprobó). Tampoco se lee el nombre del clúster.
* El host no tiene ninguna dirección de hardware conocida, así que aparece como una caja con el nombre del nodo, bajo la caja del conector.

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre del conjunto de IP de cuarentena (opcional)**: el conjunto de IP del clúster que usted creó para la cuarentena (Datacenter, Firewall, IPSet). DENIS le añade una dirección de invitado y la vuelve a sacar, y nada más: lo que puede alcanzar el conjunto lo deciden sus propias reglas de cortafuegos que lo usan. DENIS nunca crea el conjunto y nunca escribe una regla de permiso. Déjelo vacío para desactivar la cuarentena.
- **Permitir que DENIS cree reglas de denegación en este Proxmox**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una regla DROP por cada bloqueo de flujo en el cortafuegos del invitado que posee un extremo del flujo, la primera de las reglas de ese invitado, llamada denis-... y etiquetada DENIS managed, y eliminarla de nuevo cuando la acción termina. Nunca crea una regla de permiso. Necesita el cortafuegos de Proxmox activado para el datacenter, el nodo, el invitado y sus dispositivos de red. Una regla de denegación equivocada puede cortar tráfico.

## 4.5.0: comprobaciones y liberaciones

* **La dirección del clúster se registra** en el registro de la acción (`base_url`). Un invitado que `/cluster/resources` no
  enumera ha desaparecido solo cuando su propio estado en el nodo en el que estaba responde «does not exist» (404, o el HTTP 500 que Proxmox
  usa para ello mientras la lista de invitados propia de ese nodo responde y ya no contiene el identificador; un 500 con esa lista ilegible o
  que todavía contiene el identificador es un fallo, no una eliminación); uno que el token ya no puede
  ver (403), o uno detrás de un conector apuntado a otra dirección, deja la comprobación *desconocido*, y la liberación se
  rechaza con una frase que dice por qué.
* **Una liberación encuentra el invitado por su identificador y una dirección de hardware registrada**: un dispositivo de red añadido o regenerado
  desde entonces ya no hace que la liberación falle para siempre; el resultado lo dice. El plan y la aplicación mantienen la comprobación exacta.
* **La liberación del aislamiento mira primero.** Vuelve a poner las opciones antiguas del cortafuegos solo mientras
  el invitado todavía tenga el aislamiento de DENIS (`enable=1`, `DROP`, `DROP`). Las opciones que alguien haya puesto
  desde entonces se dejan como están y el resultado lo dice; DENIS nunca desactiva un cortafuegos de invitado que
  alguien haya activado entretanto. Desde la 4.10.1 la acción sigue abierta mientras algunas de ellas sigan como las
  puso DENIS (más abajo).
* **Un dispositivo de red cuyo cortafuegos no está marcado** (añadido o cambiado tras un aislamiento) mantiene la acción activa con
  un aviso: el tráfico que pasa por él no se filtra.
* **Una cuarentena de un invitado que no filtra nada** (el cortafuegos del invitado o del nodo desactivado, o un
  dispositivo de red sin la marca) se advierte en el plan. La entrada se crea y la acción está *sin confirmar* hasta que
  el cortafuegos esté activado.
* **La cuarentena por conjunto de IP sigue a la dirección.** La entrada es la dirección del invitado en el momento del bloqueo. Cuando la
  configuración o el agente del invitado muestran que ya no tiene esa dirección, la acción sigue activa con un aviso;
  la entrada puede alcanzar ahora a otra máquina. Libérela y vuelva a poner al invitado en cuarentena.

## 4.6.2: opciones no establecidas, conjuntos renombrados y medio bloqueo

Documentado a partir del código; una ejecución en laboratorio aclara qué significa en un invitado una política de entrada sin establecer.

* El plan registra qué opciones de cortafuegos no tenía establecidas el invitado; la liberación las vuelve a dejar sin establecer (el
  `delete` de la API), nunca como ACCEPT. Una fila hecha antes de la 4.6.2 se restaura como antes.
* Un conjunto de IP de cuarentena que no figura con su nombre (renombrado o eliminado) es «no determinable»: la liberación no retira nada
  y la acción sigue abierta. Una lista de conjuntos de IP o de entradas que no es una lista es un error, nunca «no existe tal conjunto».
* Un bloqueo de flujo con una regla ausente, desactivada, editada o empujada hacia abajo mientras otra regla de DENIS sigue ahí, y un
  aislamiento con una sola política DROP restante mientras el cortafuegos está activado, o con sus políticas DROP conservadas mientras se desactivó el cortafuegos
  del invitado (vuelven a actuar cuando se activa), son desviaciones, nunca algo «desaparecido».
* Cuando DENIS no puede leer su propio registro de acciones, las comprobaciones de «ya retenido» rechazan.

## 4.10.1: reglas propias del invitado y opciones cambiadas después

Documentado a partir del código; no probado en un clúster real.

* **Un invitado con reglas de cortafuegos propias activadas que dejan pasar tráfico no se puede aislar.** Proxmox
  aplica una regla antes que la política, así que una regla `ACCEPT` o un grupo de seguridad seguiría dejando pasar
  tráfico a través del aislamiento. El plan se rechaza, enumera las reglas y no cambia nada en el invitado. Desactive
  las reglas en Proxmox y planifique de nuevo.
* **La comprobación pregunta si el bloqueo funciona, no solo si están los ajustes de DENIS.** Un aislamiento o un
  bloqueo de flujo es una desviación cuando el cortafuegos se desactivó para el centro de datos, el nodo (ambos también para una cuarentena), el invitado
  (bloqueo de flujo) o un dispositivo de red, y un aislamiento también cuando desde entonces se añadió una regla que
  deja pasar tráfico.
* **Alguien cambió solo algunas de las opciones que puso DENIS** (*Firewall*, *Input Policy*, *Output Policy*), por
  ejemplo desactivó el cortafuegos del invitado y dejó las dos políticas `DROP`. La liberación las deja todas, nombra
  las que siguen como las puso DENIS, y la acción sigue abierta; la comprobación periódica lo comunica como
  desviación. Ponga las opciones como las quiera en Proxmox VE y libere la acción de nuevo: se cierra cuando no queda
  nada de lo que puso DENIS. Cuando lo que queda es lo que usted quiere, elija *Resuelto a mano…* y confirme que lo
  asume ([Aplicación](../enforcement.md)).
* **Alguien las cambió todas**: las opciones son suyas, la liberación las deja, lo dice y cierra, como antes.

<!-- source-sha256: e14c9d7e0da4f018a6fdb9d4f0937bea1d986e4b1fa63021ea1a125ff2168de7 -->
