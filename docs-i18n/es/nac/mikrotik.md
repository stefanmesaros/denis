# Aplicación: MikroTik RouterOS

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/mikrotik.md).*

Estado: **Verificado en MikroTik E50UG, RouterOS 7.21.4: bloqueo de dispositivo (lista de direcciones), bloqueo de un flujo, cuarentena por dirección, Finalizar sesiones (necesita el seguimiento TCP flexible desactivado y reglas drop-invalid, vea las notas de configuración) y su liberación; en la nueva pila `wifi` con un punto de acceso bajo un gestor CAPsMAN (4.5): bloqueo de cliente Wi-Fi por MAC, su liberación y desconexión de cliente Wi-Fi; no probado: desactivar un puerto.** Probado en un MikroTik E50UG real (familia hEX, RouterOS 7.21.4) con un portátil detrás: bloqueo de flujo (regla creada, tráfico detenido, los contadores del router confirman los descartes, la caducidad retiró la regla); bloqueo de dispositivo (los ping se detuvieron en 3 s, DENIS releyó la entrada y la confirmó, liberación manual en 3 s, y la caducidad automática también la liberó; funciona la corrección de la relectura de la 4.2); cuarentena por dirección (en vigor en 3 s, liberación en 3 s, ampliación del tiempo, una cuarentena repetida rechazada como conflicto, caducidad); Finalizar sesiones (se cortó una sesión SSH establecida, pero solo con el seguimiento TCP flexible desactivado y una regla drop-invalid en las cadenas input y forward; el plan avisa cuando faltan); y el rechazo de los bloqueos de flujo mientras *Permitir que DENIS cree reglas de denegación* está desactivado. No probado: desactivar un puerto, eliminar conexiones de una dirección IPv6, respuestas perdidas, un reinicio, una edición simultánea de otro administrador, una retención de 24 horas, ciclos repetidos, otras versiones o modelos de RouterOS. Las acciones verificadas no llevan la marca *Experimental* y no necesitan ningún ajuste de laboratorio; desactivar un puerto sigue siendo *Experimental* y necesita los interruptores de laboratorio de abajo.

Uso de laboratorio: *Bloquear dispositivo*, *Bloquear una conexión*, la cuarentena por dirección y *Finalizar sesiones* están validados en equipo real y no necesitan ningún ajuste de laboratorio. Desactivar un puerto solo se permite mientras un administrador tenga activados tanto *Permitir conectores experimentales (uso de laboratorio)* como *Permitir acciones experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*. Liberar una acción y retirar lo que DENIS creó siempre funciona. La lectura de los clientes Wi-Fi y puntos de acceso es *Experimental*. *Bloquear el cliente Wi-Fi por dirección MAC* y *Desconectar el cliente Wi-Fi* están verificados en la nueva pila `wifi` (un punto de acceso bajo un gestor CAPsMAN) y no necesitan ningún ajuste de laboratorio; un cliente de la pila antigua (no admitida) se rechaza salvo que estén activados los dos ajustes de laboratorio (vea *Wi-Fi* más abajo).

Además de los rechazos propios del conector, todo bloqueo a través de él se rechaza para una dirección de bucle local, sin especificar, de difusión o multicast, para el propio DENIS y para la puerta de enlace, para los servidores DNS y de directorio, para cualquier cosa de las *protected networks* del conector y para una dirección en una alerta `arp_conflict` abierta (salvo que el administrador marque una casilla para aceptarlo), antes de que se envíe nada. Desbloquear nunca se rechaza por estos motivos.

## Configuración rápida (unos 10 minutos)

Probado en un MikroTik E50UG con RouterOS 7.21.4 (bloqueo de dispositivo, bloqueo de flujo, cuarentena por dirección, Finalizar sesiones, liberación, caducidad y
ampliación). Otras versiones de RouterOS 7 comparten la misma API REST y se espera que funcionen; no se han probado.
RouterOS 6 no tiene API REST y no está admitido.

**Qué debe estar en el camino del tráfico.** Los dispositivos que quiere detener deben **estar enrutados por este MikroTik**: el bloqueo funciona en la
cadena `forward` del cortafuegos, así que el tráfico que se queda dentro de un bridge o switch (dos dispositivos de la misma subred en puertos
del bridge) nunca llega a ella, y tampoco el tráfico que el chip de switch reenvía por hardware. DENIS llega a la dirección HTTPS del router
(`www-ssl`) desde el servidor de DENIS.

**Antes de empezar:** esté conectado al router por WinBox (también por dirección MAC) o SSH, preferiblemente en *Safe Mode* (Ctrl-X) para que
un error se revierta solo; conozca la dirección IP del servidor de DENIS; haga antes una copia de seguridad
(`/system backup save name=pre-denis` y `/export file=pre-denis`).

1. **HTTPS y el usuario de la API.** En el terminal de RouterOS (sustituya `<router address>` y `<DENIS address>`). **El certificado
   no es opcional**: RouterOS no tiene certificado en `www-ssl` de forma predeterminada, y sin uno el router acepta la conexión TCP
   pero la negociación TLS falla, así que DENIS no puede conectarse. La restricción `address=` mantiene el servicio y el usuario
   accesibles solo desde DENIS. (Si DENIS llega al router por otra interfaz, la cadena `input` del cortafuegos del router
   también debe permitir TCP 443 desde el servidor de DENIS.)
   ```
   /certificate add name=denis-rest common-name=<router address> subject-alt-name=IP:<router address> days-valid=3650 key-usage=key-cert-sign,crl-sign,digital-signature,key-encipherment,tls-server
   /certificate sign denis-rest
   /ip service set www-ssl certificate=denis-rest disabled=no address=<DENIS address>/32
   /user group add name=denis-api policy=read,write,rest-api
   /user add name=denis group=denis-api password=<a long random password> address=<DENIS address>/32
   ```
2. **Regla de cuarentena (solo si quiere *Cuarentena*; hágalo una vez, a mano).** La regla debe estar en `forward` **antes de la
   regla fasttrack**, o las conexiones ya abiertas no se cortan:
   ```
   /ip firewall filter add chain=forward action=drop src-address-list=denis-quarantine place-before=[find where action=fasttrack-connection] comment="DENIS quarantine"
   ```
   *Bloquear dispositivo* no necesita ninguna regla suya (DENIS crea sus dos reglas drop al principio de la tabla filter).
3. **En DENIS:** *Red → Equipos → + Añadir un conector…* → *MikroTik RouterOS (lista de direcciones)*: **URL base (servicio www-ssl)**
   `https://<router address>`, **Usuario de la API REST** `denis` y su **Contraseña**, **Nombre de la lista de direcciones de bloqueo** `denis-blocked`,
   **Nombre de la lista de direcciones de cuarentena (opcional)** `denis-quarantine` (solo si creó la regla del paso 2), y en **No bloquear nunca
   estas direcciones IP** las direcciones propias del router, la puerta de enlace y DENIS. Para el certificado, o bien péguelo en **Certificado del
   router fijado (PEM, para un certificado autofirmado)** (expórtelo con `/certificate export-certificate denis-rest type=pem` y abra como texto el archivo
   `cert_export_denis-rest.crt` en *Files*), o bien, en un laboratorio, desmarque **Verificar el certificado TLS**. Pulse **Probar
   conexión**: lee la identidad, la versión y las direcciones propias del router, y no escribe nada.
   Después, en *Ajustes → Política de respuesta* marque *Permitir que los administradores bloqueen dispositivos desde DENIS*. El bloqueo de dispositivo,
   el bloqueo de flujo, la cuarentena por dirección y Finalizar sesiones están validados y no necesitan ningún ajuste de laboratorio; desactivar un puerto necesita
   los dos interruptores de laboratorio (*Permitir conectores experimentales (uso de laboratorio)* y *Permitir acciones
   experimentales (uso de laboratorio)*). Para que Finalizar sesiones corte sesiones TCP en curso, configure el router como en *Finalizar sesiones: qué
   debe tener el router* más abajo (seguimiento TCP flexible desactivado, reglas drop-invalid en input y forward).
4. **Pruébelo en un dispositivo inofensivo:** *Responder → Bloquear dispositivo* durante 5 minutos en un cliente de prueba detrás del MikroTik. El cliente debe
   perder la conexión y recuperarla al final (o al **Liberar**). **Bloquear flujo** (un flujo) necesita *Permitir que DENIS cree reglas de
   denegación en este cortafuegos* marcado (vuelve a pedir su contraseña); el plan muestra el protocolo y el puerto, y «any» cuando no se
   dio ninguno. En WinBox, *IP → Firewall → Filter Rules* muestra las reglas de DENIS con sus contadores de paquetes, y *Address Lists*
   muestra la entrada.

Si algo falla: HTTP 403 significa que al grupo le falta `rest-api` o que la *address* del usuario no incluye el servidor de DENIS;
la conexión falla en el paso TLS cuando `www-ssl` no tiene un certificado asignado o el certificado
no nombra la dirección de la URL base; «aceptado pero aún accesible» significa que el tráfico no pasa por la cadena forward,
o que la regla de cuarentena no está antes de `fasttrack`.

### Qué ocurre en el router, en orden

* **Bloqueo de dispositivo:** DENIS se asegura de que existan sus dos reglas drop (`chain=forward`, una para `src-address-list` y otra para
  `dst-address-list`, colocadas antes de la primera regla, es decir, antes de fasttrack), añade el dispositivo a `denis-blocked`, elimina
  las conexiones abiertas del dispositivo y relee la lista y las reglas. **Liberar** (o el final del tiempo) elimina la entrada
  de la lista. Las dos reglas drop se quedan (no coinciden con nada mientras la lista está vacía).
* **Cuarentena por dirección:** el mismo tipo de entrada en `denis-quarantine`; el descarte es **su** regla (paso 2), que debe
  estar antes de la regla fasttrack o las conexiones ya abiertas no se cortan. DENIS no crea ninguna regla para ella.
* **Bloqueo de flujo:** una regla drop para exactamente un origen, destino, protocolo y puerto al principio de la tabla filter, releída
  para comprobar su posición y retirada al final.
* **Ampliar** suma el tiempo que usted elija a lo que queda de forma predeterminada (una acción a la que le quedan 4 minutos, ampliada en 15, termina en
  19); la otra opción, *a partir de ahora*, fija el nuevo final a esa distancia del momento en que confirma. El diálogo muestra el nuevo final
  como una hora del reloj antes de que dé su contraseña. El trabajo de caducidad libera unos 30 segundos después del final. (En la versión
  probada, anterior a la 4.2, Ampliar siempre contaba a partir de ahora.)
* **Una acción repetida** sobre la misma dirección se rechaza como conflicto (no hay entrada duplicada).
* **Persistencia:** RouterOS aplica los cambios REST a su configuración de inmediato. DENIS elimina lo que creó al final; las
  órdenes de *Retirarlo todo a mano* de más abajo lo hacen manualmente.

### Problemas conocidos en la versión probada y lo que cambia la 4.2

Se vieron en el E50UG con una versión anterior a la 4.2. La 4.2 cambia el código para cada uno; la corrección de la relectura del bloqueo de dispositivo se confirmó en el propio router (2026-10-21), las demás se prueban contra respuestas construidas a partir de la documentación de RouterOS.

* **Relectura del bloqueo de dispositivo.** En el E50UG el bloqueo de dispositivo se aplicó (tráfico detenido, paquetes contados, la caducidad restauró
  el cliente) pero DENIS informó de que la relectura de la entrada falló: la relectura contaba las reglas predeterminadas de la cadena input
  por encima de las reglas drop de DENIS. La 4.2 cuenta solo las reglas de la cadena forward que pueden dejar pasar el tráfico. La corrección se confirmó en el E50UG (RouterOS 7.21.4): DENIS releyó la entrada e informó el bloqueo como confirmado. Si todavía ve una relectura
  fallida, compruebe el router (*Address Lists* y los contadores de paquetes de las reglas) y los pasos de la acción antes de
  repetirlo.
* **La cuarentena por dirección de hardware** desde el diálogo Responder se rechazaba cuando una dirección antigua del dispositivo está en una red
  enumerada en *No bloquear nunca las direcciones de estas redes*. En la 4.2 una dirección que el dispositivo dejó hace más de un día, con una
  dirección reciente fuera de esas redes desde entonces, es una advertencia que se marca (el plan nombra la dirección antigua); una reciente todavía
  rechaza.
* Un flujo introducido sin protocolo y puerto se bloquea para **todos** los protocolos y puertos entre las dos direcciones. En la 4.2
  el plan lo dice («Covers traffic of any protocol and to any port ...»).

## Qué puede hacer DENIS en un MikroTik

| Acción | Qué escribe DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (lista de direcciones) | Una entrada en la lista de direcciones que usted nombra (`denis-blocked` de forma predeterminada), con un comentario encabezado por `denis-<tag>-<id>`; las dos reglas drop de DENIS (`chain=forward`, `src-address-list` y `dst-address-list`) si todavía no existen, al principio de la cadena forward; elimina las conexiones abiertas del dispositivo. | Nunca edita, mueve, activa ni elimina ninguna otra regla. Las dos reglas drop se quedan tras una liberación (no coinciden con nada mientras la lista está vacía). |
| **Cuarentena** (lista de cuarentena) | El mismo tipo de entrada en una segunda lista de direcciones que usted creó para la cuarentena. Elimina las conexiones abiertas del dispositivo. | No crea **ninguna regla** y nunca una regla de permiso. Lo que puede alcanzar un dispositivo en cuarentena lo deciden sus propias reglas de cortafuegos que usan esa lista (DHCP, DNS, NTP, un servidor de remediación). DENIS no las comprueba. |
| **Bloquear flujo** (regla drop) | Una regla filter `chain=forward action=drop` para exactamente un host de origen, un host de destino, protocolo y puerto, colocada al principio de la tabla filter (por encima de cualquier regla fast-track), con comentario `denis-<tag>-<id> DENIS managed; owner <tag>; ...`; se eliminan las conexiones abiertas del flujo. | Solo con el interruptor por instancia *Permitir que DENIS cree reglas de denegación en este cortafuegos*. Solo drop: ningún camino del código construye una regla accept, fast-track u otra. Nunca una red, una lista ni un nombre. Nunca la cadena `input` ni `output`, así que no se puede cortar la gestión propia del router. |
| **Desactivar puerto** (Ethernet) | `PATCH interface/ethernet/<id>` con `disabled=true` para un puerto Ethernet, tras la confirmación tecleada de su nombre; se libera con `disabled=false`. | Nunca un enlace ascendente, un troncal, un miembro de agregación de enlaces, un puerto enrutado, el puerto por el que se llega a DENIS, el puerto de la puerta de enlace ni un enlace a otro equipo de red (vea más abajo). Cuando DENIS no puede saberlo, rechaza. Nunca un puerto con un [dispositivo «No tocar»](../enforcement.md#dispositivos-no-tocar) detrás: DENIS lee los dispositivos de la tabla de hosts del bridge (`interface/bridge/host`). |
| **Finalizar sesiones** (eliminación de conexiones) | Elimina las entradas de la tabla de conexiones de una dirección, durante un minuto como máximo. Cuando quedan algunas, la acción está «Sin confirmar» y dice cuántas. | No se puede deshacer. El dispositivo puede abrir conexiones nuevas enseguida. Nunca las direcciones propias del router. |
| **Bloquear el cliente Wi-Fi por dirección MAC** (`block_client_mac`) | Una entrada en la lista de acceso Wi-Fi del router que rechaza la dirección MAC del cliente, la primera de la lista, con un comentario encabezado por `denis-<tag>-<id>`; después se elimina la fila del cliente de la tabla de registro para que se desconecte. | Nunca edita otra entrada. Solo clientes Wi-Fi; se rechazan un dispositivo cableado, un punto de acceso CAPsMAN, un vecino y el propio router. Vea *Wi-Fi* más abajo. |
| **Desconectar el cliente Wi-Fi** (`disconnect_client`) | Elimina la fila del cliente de la tabla de registro Wi-Fi. | No bloquea nada: el cliente puede volver a unirse enseguida. |
| Mover a la VLAN de cuarentena | No está construido en esta versión. | |

Cada objeto que DENIS crea por la vía nueva lleva `denis-<tag>-<id> DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` en su comentario (RouterOS no tiene campo de nombre en una regla ni en una entrada de lista, así que el comentario es el nombre). El texto que usted escribió como motivo nunca se envía al router. DENIS solo elimina objetos cuyo comentario empieza por su propio nombre y etiqueta de propietario. Un objeto con un nombre al estilo de DENIS que no lleve el marcador nunca se toca, y la acción se rechaza.

### Las cinco acciones del diálogo Responder, en palabras sencillas

El diálogo nombra una acción por lo que le hace al dispositivo y después por cómo lo hace el conector. En *Bloquear dispositivo* un MikroTik ofrece *Añadir a la lista de direcciones de bloqueo* (cableado o cualquier dispositivo detrás del router) o *Bloquear el cliente Wi-Fi por dirección MAC* (un cliente Wi-Fi); en *Terminar sus sesiones* ofrece *Eliminar las conexiones abiertas del dispositivo* o *Desconectar el cliente Wi-Fi*. La cuarentena tiene una sola forma. Las órdenes de abajo son órdenes del terminal de RouterOS para mirar el resultado en el router; solo leen.

| En el diálogo | Qué significa | Qué hace DENIS en el router | Cómo verlo | Qué no hace |
|---|---|---|---|---|
| **Bloquear dispositivo: Añadir a la lista de direcciones de bloqueo** | El dispositivo ya no puede enviar ni recibir nada **a través de este router**, hasta que se libere o se acabe el tiempo. | Añade la dirección del dispositivo a la lista de direcciones `denis-blocked` (comentario `denis-<tag>-<id> DENIS managed; ...`), se asegura de que existan sus dos reglas drop (origen en la lista, destino en la lista, arriba de la cadena `forward`, antes de fast-track) y elimina las conexiones abiertas del dispositivo. Verificado en equipo real. | `/ip firewall address-list print where list=denis-blocked` y `/ip firewall filter print where comment~"DENIS managed"` | Solo una dirección (el plan enumera lo que no queda cubierto: otra dirección, IPv6, otra red). El tráfico que no pasa por la cadena forward del router (dos dispositivos en un switch o bridge, tráfico descargado en hardware) no se detiene. Las dos reglas drop se quedan tras la liberación. |
| **Bloquear dispositivo: Bloquear el cliente Wi-Fi por dirección MAC** | El cliente Wi-Fi ya no puede unirse a la red Wi-Fi, use la dirección que use, y se desconecta ahora. | Añade una entrada a la lista de acceso Wi-Fi del router (`reject`, la primera de la lista, marcada `denis-<tag>-<id>`) y después elimina el cliente de la tabla de registro. Verificado en la nueva pila `wifi` con un punto de acceso bajo un gestor CAPsMAN. | `/interface/wifi/access-list print where comment~"denis-"` y `/interface/wifi/registration-table print` | Se rechazan los dispositivos cableados y las interfaces propias del router. Un teléfono con una MAC privada (aleatoria) puede volver a unirse con otra dirección (el plan avisa). No se admiten el `wireless` antiguo ni el CAPsMAN antiguo. |
| **Terminar sus sesiones: Eliminar las conexiones abiertas del dispositivo** | Se cortan ahora todas las conexiones que el router está siguiendo para la dirección. El dispositivo no queda bloqueado y puede abrir otras enseguida. | Elimina de la tabla de conexiones las entradas de la dirección (origen, destino y el lado de respuesta). Verificado en equipo real, con el seguimiento TCP flexible desactivado y una regla drop-invalid (el plan avisa cuando faltan). | `/ip firewall connection print where src-address=<address>` antes y después | No se puede deshacer y no bloquea nada. Un flujo TCP en curso solo se corta de verdad cuando el router descarta los paquetes inválidos (vea *Finalizar sesiones: qué debe tener el router*). |
| **Terminar sus sesiones: Desconectar el cliente Wi-Fi** | El cliente Wi-Fi es expulsado ahora del punto de acceso. | Elimina la fila del cliente de la tabla de registro Wi-Fi. Verificado en la nueva pila `wifi` con CAPsMAN. | `/interface/wifi/registration-table print` | No bloquea nada: muchos dispositivos vuelven a unirse enseguida, lo cual es normal y no un fallo. |
| **Poner el dispositivo en cuarentena** | El dispositivo se pone en la lista de direcciones de cuarentena. Lo que eso significa es **su** regla de cortafuegos: normalmente se descarta todo excepto DHCP, DNS, NTP y un servidor de remediación. | Añade la dirección a la lista de direcciones que usted nombró para la cuarentena (`denis-quarantine` de forma predeterminada) y elimina sus conexiones abiertas. No crea **ninguna regla**. Verificado en equipo real con una regla drop hecha a mano antes de fast-track. | `/ip firewall address-list print where list=denis-quarantine` y `/ip firewall filter print where src-address-list=denis-quarantine` | Sin su regla, la entrada de la lista no hace nada. La regla debe estar antes de la regla fast-track, o las conexiones ya abiertas no se cortan. DENIS no comprueba sus reglas. |

Toda acción termina releyendo el router. *Liberar*, el final del tiempo y el trabajo de caducidad eliminan solo los objetos cuyo comentario lleva el marcador propio de DENIS para esa acción, y nunca tocan otra entrada, ni siquiera una con un nombre parecido al de DENIS. Un bloqueo que usted haya eliminado a mano en el router lo informa la siguiente relectura completa como *Cambiado fuera de DENIS* (tras un reinicio esa lectura ocurre dos minutos después, y luego cada hora).

## Bloquear dominio (4.5, Experimental)

Etiquetas de evidencia de esta sección: **documentado** (en las páginas publicadas del fabricante), **mejor estimación** (del producto o del código de otras personas, no comprobado en una página publicada), **verificado** (probado en equipo real, con la fecha). **Nada de esta sección está verificado**; se construyó y probó solo contra el dispositivo simulado de DENIS, así que la acción es Experimental y necesita los dos interruptores de laboratorio.

**Qué escribe DENIS** (método `dns_static`): una entrada DNS estática (`ip/dns/static`) para el nombre con `type=FWD`, `forward-to` = el primer servidor DNS que usa el router, `match-subdomain=yes` para *y lo de debajo*, `address-list` = **la lista de nombres propia de DENIS** `<block list>-names` (nunca la lista de bloqueo de hosts, cuyas dos reglas descartan en ambos sentidos), con comentario `denis-<tag>-<id> DENIS managed; owner <tag>; ...`. El primer bloqueo de nombre crea además la cadena de DENIS del mismo nombre: un salto al principio de la cadena forward para el tráfico **hacia** una dirección de la lista de nombres (`dst-address-list`), y después en la cadena una regla `return` por cada dirección que nunca se descarta (rangos IPv4 privados, compartidos, de bucle local, de enlace local, multicast y reservados, las *protected addresses* y *protected networks* del conector, los servidores DNS propios del router y los resolutores públicos conocidos), y después una regla `drop`. Un `return` vuelve a la cadena forward debajo del salto, así que sus propias reglas y las demás reglas de DENIS siguen aplicándose a ese tráfico. La liberación elimina la entrada, y la liberación del último bloqueo de nombre elimina el salto y la cadena. Necesita *Permitir que DENIS cree reglas de denegación*. Una entrada estática para el mismo nombre que DENIS no haya creado, o una regla en la cadena de DENIS que DENIS no haya creado, nunca se toca y la acción se rechaza.

**Las direcciones a las que se resuelve el nombre.** Como el router convierte el nombre en direcciones, el plan resuelve ahora el nombre y rechaza el bloqueo cuando alguna respuesta es una dirección que DENIS nunca bloquea (privada, interna o especial, una dirección protegida, la dirección de DENIS, de la sesión del administrador o del router, o un resolutor DNS), enumerando las direcciones. El plan dice además que las direcciones pueden cambiar después de aplicar el bloqueo: las reglas return de arriba son lo que impide que una respuesta posterior de ese tipo se descarte. Desde la 4.6.2 se rechaza un nombre que DENIS no puede resolver al planificar o aplicar, y la comprobación horaria vuelve a resolver los nombres de los bloqueos de nombre activos y anuncia uno cuyo nombre se resuelve ahora a una dirección así (una vez por cada conjunto de direcciones); el bloqueo permanece en vigor hasta que una persona lo libere, lo hiciera quien lo hiciera, y las reglas `return` impiden entretanto que se descarte una dirección así. La relectura horaria juzga un bloqueo de nombre por lo que DENIS posee: si la entrada DNS estática marcada ha desaparecido, el bloqueo ha desaparecido; la entrada desactivada, alimentando otra lista o con el ajuste de subdominios cambiado se informa como una desviación (el bloqueo sigue en efecto, un aviso dice qué difiere, y la liberación todavía elimina la entrada). Cuando el conjunto de excepciones de hoy ha crecido (se añadió una dirección o red protegida, cambiaron los servidores DNS del router, por ejemplo un nuevo resolutor del proveedor, o se añadió un resolutor a la lista de DENIS), una relectura informa el bloqueo como cambiado y no escribe (4.6.0: una comprobación solo lee). Con *Permitir que DENIS cree reglas de denegación* activado, la comprobación horaria de DENIS añade entonces las reglas `return` que faltan a la cadena de DENIS como un paso propio (registrado como `reapply`, auditado `nac.reapplied`; una regla `return` solo deja pasar más, así que no hace falta ninguna persona), solo mientras la aplicación está encendida, este nodo es el líder y no hay una actualización de DENIS esperando confirmación, y vuelve a leer el bloqueo. *Comprobar ahora* y *Resuelto a mano* solo leen. Una cadena que alguien cambió (una regla que DENIS no creó, una regla desactivada, un salto o una regla drop ausentes) se informa como una desviación: la acción sigue en efecto, un aviso dice qué difiere, DENIS no la cambia y la liberación todavía elimina la entrada.

**Qué hace:** afecta a todo dispositivo detrás de este router que use el router como su servidor DNS.

**Qué no hace:** solo funciona para los nombres que resuelve el propio router (*IP, DNS, allow remote requests* activado, y los dispositivos apuntando al router). Un dispositivo con otro resolutor, DNS cifrado o una conexión directa por dirección no se detiene (el router no puede saber el nombre). Las direcciones ya aprendidas permanecen en la lista hasta que termina su vida DNS, **también después de la liberación**. Solo IPv4. **Mejor estimación, no comprobado en una página publicada ni en un router:** que `address-list` funcione en una entrada estática `FWD` en la versión de RouterOS en uso, y que `match-subdomain` se le aplique.

**Qué probamos:** el router simulado de las pruebas de DENIS (entrada y cadena creadas y releídas, un segundo nombre que comparte la cadena, liberación y eliminación de la cadena con el último nombre, retirada de huérfanos, una entrada o regla de cadena ajena rechazada, sin servidor DNS rechazado, un nombre que se resuelve a una dirección privada, protegida o de resolutor rechazado). Nada en un RouterOS real. **Documentado, no verificado:** que una regla `return` en una cadena a la que se saltó reanude la cadena forward debajo del salto (las acciones de filtro de cortafuegos `jump` y `return` de RouterOS); no probado en un router.

## Cómo funciona un bloqueo de host (el método antiguo, sigue igual)

Un bloqueo de una dirección IPv4 o IPv6, mediante la **API REST 7.1+** de RouterOS del router (`https://<router>/rest/...`):

1. **Se asegura de que existan las dos reglas drop de DENIS**, por cada familia de direcciones, y las crea cuando no existen: `chain=forward action=drop src-address-list=<list>` y `chain=forward action=drop dst-address-list=<list>`, cada una con el comentario `DENIS managed (...)`, colocadas **antes de la primera regla existente** (el principio de la cadena forward).
2. **Añade la dirección** a la lista. Para los botones antiguos el comentario es `DENIS <ledger id> <timestamp>`, para las acciones nuevas `denis-<tag>-<id> DENIS managed; ...`.
3. **Elimina las conexiones del objetivo** de la tabla de seguimiento de conexiones (`/ip/firewall/connection`, o `/ipv6/firewall/connection`): una nueva regla no vuelve a mirar una conexión seguida o en fast-track. Elimina primero las que están en fast-track, vuelve a leer la tabla y sigue hasta que no queda ninguna, durante un minuto como máximo. Cuando quedan algunas, la tabla no se puede leer o el router rechaza la eliminación, el bloqueo sigue en vigor y se puede liberar, pero está «Sin confirmar» y dice por qué. La cuarentena y el bloqueo de flujo hacen lo mismo con sus conexiones.
4. **Relee** la entrada de la lista y las dos reglas. Solo entonces el bloqueo es «Bloqueado»; en caso contrario es
   «Sin confirmar». La relectura comprueba además que nada por encima de las dos reglas de DENIS pueda dejar pasar el
   tráfico de la dirección: una regla `accept`, `fasttrack-connection`, `jump` o `return` de la cadena **forward**.
   Las reglas de las cadenas `input` y `output` no cuentan (nunca ven el tráfico que atraviesa el router), ni las
   reglas desactivadas, la propia regla dinámica de contador de RouterOS, ni las reglas que descartan o solo
   registran. Las reglas predeterminadas `accept in ipsec policy` y `accept out ipsec policy` cuentan solo cuando el
   router tiene una política IPsec en vigor. Cuando una regla así está por encima de las reglas de DENIS, el bloqueo
   sigue «Sin confirmar» y los pasos de la acción nombran la regla. La comprobación horaria de un bloqueo y de un
   bloqueo de flujo pregunta también al router por sus conexiones en fast-track. Mientras siga abierta una que el
   bloqueo debería cortar, la acción lo dice y sigue activa. (Mejor estimación, no comprobada en un router: que la API
   REST filtra las conexiones por `fasttrack`.) Una cuarentena no se comprueba así, porque sus propias reglas pueden
   permitir una conexión de ese tipo.

Un desbloqueo elimina de la lista las entradas de DENIS para esa dirección y relee la lista. Si la regla drop propia de DENIS se ha desactivado en el router, el bloqueo se rechaza con una frase que lo dice, en lugar de cambiarla en silencio.

### Qué cubre un bloqueo de host y qué no

Las dos reglas drop están en la cadena `forward`, así que el bloqueo detiene todo lo que **atraviesa el router** desde o hacia la dirección: internet y las demás redes que enruta el router (documentado: la finalidad de la cadena; se verificó internet, no se probaron otras redes). No detiene:

* **El tráfico que no atraviesa el router.** Un dispositivo en el mismo switch o punto de acceso, en la misma red, habla directamente con sus vecinos, así que un bloqueo mediante el router no lo aísla de ellos. Para aislar un dispositivo de sus vecinos, ponga en cuarentena su puerto de switch (un dispositivo cableado) o use una VLAN de cuarentena, o bloquéelo en su punto de acceso (un cliente Wi-Fi: un punto de acceso que tenga conector propio, o el gestor CAPsMAN).
* **El tráfico al propio router** (DHCP, DNS preguntado al router, ping a su dirección). Esos paquetes pertenecen a la cadena `input`, que las reglas de DENIS nunca tocan: el dispositivo conserva su dirección y todavía puede preguntar nombres al router, pero no puede llegar a lo que nombran las respuestas.
* **La asociación Wi-Fi.** Un punto de acceso detrás del router no sabe nada del bloqueo; el dispositivo sigue conectado a la Wi-Fi.

Probado el 6 de noviembre de 2026 en el E50UG del propietario (RouterOS 7.21.4) con un cliente conectado a través de un punto de acceso MikroTik independiente (un cAP lite): su tráfico se detuvo en unos dos o tres segundos, los contadores de la regla `drop from list` subieron y la liberación restauró el tráfico en unos dos o tres segundos y dejó la lista vacía.

## La regla de flujo y adónde va

Un bloqueo de flujo escribe una regla (dos cuando se bloquean ambos sentidos: la segunda es `denis-<tag>-<id>-r`) con `chain=forward action=drop src-address=<src> dst-address=<dst>`, más `protocol` y `dst-port` cuando el flujo los tiene. DENIS pide a RouterOS que la ponga antes de la primera regla de la tabla filter (`place-before`), relee la tabla y comprueba que ninguna regla anterior pueda dejar pasar el flujo (la misma comprobación que para las reglas del bloqueo de host de arriba). A un router que ignore `place-before` se le pide una vez que mueva la regla; si la regla sigue sin estar arriba, DENIS la elimina y la acción termina *fallida*. Las reglas de arriba están por encima de la regla predeterminada `fasttrack-connection`, que es lo que permite a la regla drop ver los paquetes de las conexiones que antes iban por fast-track. DENIS elimina además las conexiones abiertas del flujo de la tabla de conexiones (solo las entradas entre las dos direcciones, y de ese protocolo y puerto; una conexión que entró por una redirección de puerto se reconoce por la dirección y el puerto internos que la responden), porque una nueva regla no reevalúa una conexión establecida o en fast-track.

RouterOS comprueba la cadena forward **después del NAT de destino y antes del NAT de origen**: un destino detrás de una redirección de puertos se compara por su dirección interna, y un origen detrás de masquerade por su dirección antes de la traducción.

## Desactivar un puerto: qué rechaza DENIS

DENIS actúa solo sobre un puerto que figure en *Interfaces, Ethernet*, y solo después de leer el router. Rechaza, y no envía nada, cuando el puerto:

* es miembro de una interfaz de bonding (agregación de enlaces);
* tiene una dirección IP, o es la interfaz de un cliente DHCP o PPPoE (un puerto enrutado o de enlace ascendente);
* tiene un vecino visto en él (LLDP, MNDP o CDP: un enlace a otro equipo de red);
* está etiquetado en una VLAN de bridge, lleva una interfaz VLAN o es un puerto de bridge que admite tramas etiquetadas (un troncal);
* es el puerto por el que se llega a DENIS: DENIS encuentra la interfaz de la red conectada en la que está la dirección de DENIS, o la ruta hacia ella, y cuando es un bridge busca el host de DENIS en la tabla ARP y en la tabla de hosts del bridge para encontrar el puerto exacto; si no puede encontrarlo, se rechazan todos los puertos de ese bridge;
* es el puerto de la puerta de enlace predeterminada, hallado del mismo modo (IPv4 y, donde el router tenga el paquete IPv6, IPv6);
* ya está desactivado, no existe, o su nombre tiene algo más que letras, dígitos, puntos, guiones y guiones bajos.

Cuando falla cualquiera de estas lecturas, DENIS rechaza («no pudo saberlo»); nunca supone que un puerto es un puerto de acceso corriente. La comprobación se hace cuando usted pide el plan y de nuevo justo antes de la escritura. El nombre del puerto se debe teclear en la confirmación. El puerto permanece desactivado en la configuración del router, también tras un reinicio, hasta que se vuelva a activar.

## Finalizar sesiones: qué debe tener el router

*Finalizar sesiones* elimina de la tabla de conexiones del router los registros de la dirección. Un flujo TCP en curso no termina solo con eso: mientras el **seguimiento TCP flexible** está activado, RouterOS crea un registro nuevo cuando llega el siguiente paquete del flujo, y un flujo que el router ya no sigue solo se detiene si una regla **drop invalid** descarta sus paquetes. En un router configurado así, se confirmó que la eliminación de los registros termina una sesión SSH establecida (RouterOS 7.21.4, E50UG):

`/ip firewall connection tracking set loose-tcp-tracking=no`
`/ip firewall filter add chain=input action=drop connection-state=invalid place-before=0`
`/ip firewall filter add chain=forward action=drop connection-state=invalid place-before=0`

La configuración predeterminada de RouterOS ya tiene las dos reglas drop-invalid (*defconf: drop invalid*); un router que se restableció o construyó sin ella no las tiene. Desde la 4.2.1 el plan de *Finalizar sesiones* lee ambos ajustes y muestra una advertencia que usted marca cuando el seguimiento flexible está activado o falta una regla drop-invalid activada en la cadena input o forward (la advertencia dice cuál); cuando no se puede leer el router, la advertencia lo dice y el plan funciona igualmente. *Probar conexión* muestra la misma advertencia. Las acciones automáticas nunca aceptan una advertencia.

DENIS informa de lo que hizo: «removed N of M connection records» en los pasos, y «no connection records for this address» solo cuando no había ninguno. Incluso con los ajustes de arriba, **Bloquear dispositivo es la forma fiable de cortar sesiones**: además impide que la dirección abra otras nuevas.

## Qué no hace

* **No bloquea por MAC dispositivos cableados.** Las acciones de lista de direcciones rechazan un objetivo que sea solo una MAC. El bloqueo por MAC en capa 2 (`/interface/bridge/filter`, hosts de bridge) no forma parte de este conector. Las acciones Wi-Fi de abajo usan la dirección MAC, solo para clientes Wi-Fi.
* **Solo se detiene el tráfico que pasa por la cadena `forward` del router.** Dos dispositivos que hablan dentro de un bridge o switch sin cortafuegos de bridge (`use-ip-firewall`) nunca llegan a ella, y el tráfico que el chip de switch del router reenvía por hardware (descarga por hardware) nunca llega al cortafuegos de la CPU. El bloqueo sigue a la dirección: una concesión DHCP puede pasar la dirección a otro dispositivo más tarde, así que confirme que la dirección sigue siendo la correcta justo antes de bloquear.
* **No gestiona las demás reglas de cortafuegos, NAT, DHCP ni usuarios del router.**
* **No crea el usuario, el grupo ni el certificado** (abajo), y no activa el servicio `www-ssl`.

## Configuración en el router

Las órdenes son de la CLI de RouterOS (Terminal en WinBox o SSH); lo mismo se puede hacer en WinBox. Compruébelas con la documentación de MikroTik para su versión de RouterOS antes de fiarse de ellas.

1. **Un certificado para `www-ssl`.** RouterOS no tiene certificado en `www-ssl` de forma predeterminada. Cree uno autofirmado que nombre la dirección a la que se conecta DENIS:
   `/certificate add name=denis-rest common-name=192.168.88.1 subject-alt-name=IP:192.168.88.1 days-valid=3650 key-usage=key-cert-sign,crl-sign,digital-signature,key-encipherment,tls-server`, y después `/certificate sign denis-rest`.
2. **Active el servicio**, con ese certificado, accesible solo desde DENIS:
   `/ip service set www-ssl certificate=denis-rest disabled=no address=<DENIS address>/32`
   (la API REST se sirve en el puerto `www-ssl`, 443 de forma predeterminada; el `www` sin cifrar también la sirve, pero DENIS solo habla HTTPS).
3. **Un grupo y un usuario de mínimo privilegio.** Las políticas que DENIS necesita son **`read`, `write` y `rest-api`**: `read` para las lecturas, `write` para la lista de direcciones, las reglas filter, la tabla de conexiones y los puertos Ethernet, `rest-api` para usar la API REST. No hacen falta `policy` (gestión de usuarios y grupos) ni `test`, `ssh`, `winbox` y las demás. Este es el conjunto usado en la prueba con el E50UG. Si el router responde HTTP 403, compruebe primero el `address=` del usuario; solo después añada `api` y luego `web` de una en una y díganos cuál hizo falta.
   `/user group add name=denis-api policy=read,write,rest-api`
   `/user add name=denis group=denis-api password=<a long random password> address=<DENIS address>/32`
4. **Cuarentena (opcional).** Cree una segunda lista de direcciones para la cuarentena (puede estar vacía) y **sus propias reglas de cortafuegos** que la usen: permita lo que necesita un dispositivo en cuarentena (DHCP, DNS, NTP, el servidor de remediación) y descarte el resto, por encima de las reglas que de otro modo lo dejarían pasar. DENIS nunca las crea. Escriba el nombre de la lista en *Nombre de la lista de direcciones de cuarentena*. Déjelo vacío para desactivar la cuarentena.
5. **En DENIS** (*Red → Equipos → + Añadir un conector… → MikroTik RouterOS (lista de direcciones)*): **URL base** `https://<router address>` (añada `:port` si lo cambió), **Usuario de la API REST** y **Contraseña** (se guarda sellada como `nac.mikrotik.password`), el **nombre de la lista de direcciones** (`denis-blocked` de forma predeterminada), las direcciones que no se deben bloquear nunca y los ajustes TLS de abajo. Use **Probar conexión**: lee la identidad, la versión y las direcciones propias del router y las reglas de DENIS, y no escribe nada.
6. **Bloqueos de flujo:** marque *Permitir que DENIS cree reglas de denegación en este cortafuegos* solo si acepta que DENIS escriba reglas filter en este router. Está desactivado de forma predeterminada, y DENIS no creará una regla de flujo mientras esté desactivado. Activarlo necesita de nuevo su contraseña y queda escrito en el registro de auditoría. Una regla drop equivocada puede cortar tráfico.
7. **Desactivar un puerto:** para el nombre de dispositivo de un puerto, use el nombre de este conector (o la identidad del router) y el nombre del puerto, por ejemplo `ether3`.

## TLS

RouterOS viene con certificados autofirmados, así que DENIS ofrece dos formas:

* **Certificado fijado (recomendado).** Deje marcado *Verificar el certificado TLS* y pegue el certificado del router (PEM) en *Certificado del router fijado (PEM, para un certificado autofirmado)*. Expórtelo en el router con `/certificate export-certificate denis-rest type=pem` (crea `cert_export_denis-rest.crt` en *Files*) y abra ese archivo como texto. Con un certificado fijado, DENIS confía **solo** en ese certificado. El certificado debe nombrar la dirección de la URL base (`subject-alt-name=IP:...` de arriba), o la conexión se rechaza.
* **Verificación desactivada.** Desmarque *Verificar el certificado TLS* para un laboratorio. La conexión está cifrada pero no autenticada.

Cambiar la URL base, los ajustes TLS o el certificado fijado mientras se conserva la contraseña guardada necesita su contraseña de DENIS (la misma regla que para todos los conectores).

## Credenciales

Un nombre de usuario (configuración en claro) y una contraseña (`nac.mikrotik.password`), enviados como autenticación HTTP Basic en cada petición. La contraseña nunca se registra, se audita ni se devuelve.

## Qué registra DENIS

La fila del libro se escribe antes de que cambie nada (`unconfirmed`), la entrada de auditoría antes de tocar el conector, y la entrada de auditoría del resultado lleva la identidad del router y la versión de RouterOS. Cada paso de una acción (regla creada, regla movida, comprobación arriba, conexiones eliminadas, puerto desactivado) se registra con su resultado. Una escritura cuya respuesta se perdió (un tiempo de espera, un reinicio de conexión, un 5xx) se relee y se registra como `unconfirmed` si la relectura no coincide; un rechazo definitivo (un 4xx) tras un paso anterior se compensa (se deshacen los pasos anteriores) y la acción termina *fallida*, o *parcial* y aún liberable si también se rechaza el deshacer.

## Rechazos propios de este conector

Las **direcciones propias** del router (IPv4 de `/ip/address`, IPv6 de `/ipv6/address`; si no se pueden leer, el bloqueo se rechaza), también para un extremo del flujo en un bloqueo de flujo y para finalizar sesiones; la dirección de la URL base cuando es una IP literal, la dirección desde la que el propio DENIS envía hacia el router, la lista *No bloquear nunca estas direcciones IP*, un RouterOS anterior a la 7.1 (sin API REST), una regla drop de DENIS desactivada o inválida y una entrada de lista para la dirección que DENIS no haya creado.

## Cuando cambia un bloqueo en el router (4.5)

La comprobación horaria y **Comprobar** distinguen un bloqueo que ha desaparecido de uno que solo se ha debilitado. *Desaparecido* (cerrado como retirado
fuera de DENIS) solo cuando el objeto propio de DENIS ya no está: la entrada marcada de la lista de direcciones, la regla o reglas drop de un
bloqueo de flujo, la entrada marcada de la lista de acceso Wi-Fi. Cuando el objeto sigue ahí pero ya no está en vigor, la acción sigue
en efecto con un aviso, y su liberación todavía elimina el objeto:

* un bloqueo de host cuya entrada está en la lista mientras una de las dos reglas drop de DENIS falta o está desactivada;
* un bloqueo de flujo cuya regla ya no es la primera de la cadena forward, se cambió o desactivó, o del que solo queda uno de sus dos
  sentidos;
* un bloqueo Wi-Fi cuyo cliente vuelve a estar conectado (una entrada por encima de la de DENIS, u otra pila Wi-Fi, lo deja entrar) o cuya
  entrada se desactivó.
* un bloqueo de nombre cuya entrada DNS estática se desactivó, se movió a otra lista de direcciones o a la que se le cambió el ajuste de subdominios
  (la entrada sigue ahí, así que la liberación todavía la elimina).

Antes de que DENIS vuelva a crear sus dos reglas drop (porque alguien las eliminó), elimina de la lista las entradas que
llevan su marcador y cuya fila del libro se ha leído y ha terminado (una entrada cuya fila falta, no se puede leer o cuyo nombre
no lleva ningún identificador de acción se deja donde está): una regla creada de nuevo las volvería a bloquear sin ninguna acción que las termine.
Toda escritura en un router retiene ese router, así que dos acciones nunca se entrelazan en la cadena compartida, las reglas o el orden
de la lista de acceso; una segunda copia de la regla drop de DENIS en la cadena de nombres es suya, y el siguiente bloqueo de nombre la elimina. Un
puerto liberado se encuentra por el identificador de interfaz registrado al bloquear, así que un router, un conector o un puerto renombrado todavía
se activa. La liberación
de un bloqueo Wi-Fi lee además la lista de acceso registrada al bloquear, y una lista de acceso que no puede leer detiene la liberación
sin cambiar nada (solo un menú que el router ya no tiene cuenta como desaparecido). Una regla de flujo bajo el nombre de DENIS cuyo comentario
perdió el marcador de DENIS no se elimina: la liberación lo dice; elimínela a mano y marque la acción como resuelta.

## Retirarlo todo a mano

* Entradas: `/ip firewall address-list remove [find comment~"^DENIS"]` y `... [find comment~"^denis-"]` (y `/ipv6 firewall address-list ...`).
* Reglas: `/ip firewall filter remove [find comment~"^DENIS managed"]` y `... [find comment~"^denis-"]` (y `/ipv6 firewall filter ...`).
* Un puerto: `/interface ethernet enable ether3`.
* Entradas Wi-Fi: `/interface wifi access-list remove [find comment~"^denis-"]`, `/interface wireless access-list remove [find comment~"^denis-"]` y `/caps-man access-list remove [find comment~"^denis-"]`.

## Verificado y no verificado

* **En un E50UG real (RouterOS 7.21.4), 6 de noviembre de 2026, para un cliente detrás de un punto de acceso:** el bloqueo de dispositivo mediante la lista de direcciones detuvo el tráfico de un iPhone conectado a un punto de acceso MikroTik independiente (cAP lite) cableado a la LAN del router en unos dos o tres segundos, los contadores de la regla drop subieron y la liberación restauró el tráfico en unos dos o tres segundos y dejó la lista vacía (vea *Qué cubre un bloqueo de host*).
* **En un E50UG real (RouterOS 7.21.4):** bloqueo de flujo (regla drop arriba, tráfico bloqueado, los contadores confirman los descartes,
  la caducidad retiró la regla y restauró el tráfico); bloqueo de dispositivo (aplicado, reglas antes de fasttrack, miles de paquetes
  descartados, la caducidad restauró el cliente y dejó la lista vacía; la relectura se informó como fallida, vea arriba);
  cuarentena por dirección con una regla hecha a mano antes de fasttrack (aplicada con relectura, la liberación manual restauró enseguida,
  la ampliación funcionó, una cuarentena repetida rechazada como conflicto, caducidad); el interruptor *Permitir que DENIS cree
  reglas de denegación* aplicado por el servidor. El 21 de octubre de 2026, con la relectura
  corregida: bloqueo de dispositivo confirmado y liberado, y finalización de sesiones (se cortó una sesión SSH abierta, con los requisitos
  previos que nombra el plan). **Todavía no hecho:** desactivar un puerto, respuestas
  perdidas, un reinicio, una edición simultánea, una retención de 24 horas, ciclos repetidos. Resultado: el bloqueo de dispositivo, el bloqueo de flujo,
  la cuarentena por dirección y la finalización de sesiones están validados; desactivar un puerto y el bloqueo de dominio no.
* **En las propias pruebas de DENIS, contra un servidor REST de RouterOS simulado sobre TLS:** la secuencia de peticiones, la forma de las reglas (solo forward, solo drop, arriba de la cadena, creadas una vez), los comentarios de entrada y de regla, un segundo bloqueo idempotente, la eliminación de conexiones para los cuatro campos de dirección y solo para las conexiones propias de un flujo, el desbloqueo que deja las reglas del bloqueo de host, la cuarentena sin escribir ninguna regla, la comprobación de posición y la alternativa de mover, la retirada de una regla que no se puede poner arriba, un objeto ajeno con un nombre de DENIS rechazado y nunca tocado, una escritura rechazada tras pasos anteriores (compensada o parcial), una respuesta perdida (releída, liberable), los rechazos de puerto uno a uno, el nombre del puerto tecleado, desactivar y activar un puerto, el rechazo de las direcciones propias del router, el certificado fijado, los fallos de autenticación y permisos, 4xx, 5xx y tiempos de espera, las rutas IPv6, los huérfanos encontrados por marcador y retirados solo cuando lo llevan.

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* **`place-before` en un `PUT` REST** a `ip/firewall/filter` pone la regla antes de la regla dada. Si no lo hace, DENIS prueba `POST ip/firewall/filter/move` con `numbers` y `destination` y vuelve a comprobar.
* **Descarga por hardware y fast-track.** El tráfico que un chip de switch reenvía por hardware, y las conexiones en fast-track, pueden esquivar el cortafuegos de la CPU; DENIS elimina las conexiones seguidas pero no puede detener un flujo reenviado por hardware entre dos puertos de un bridge.
* `PATCH interface/ethernet/<id>` con `disabled=true` (y `false`) desactiva y activa el puerto, y `disabled` se relee como `true` o `false`.
* Un `GET` con `name=`, `interface=`, `address=` o `mac-address=` filtra las filas.
* `ip/neighbor` enumera los vecinos LLDP, MNDP y CDP con la interfaz en la que se vieron, y un vecino de un host corriente (que no es equipo de red) puede hacer que un puerto parezca infraestructura; DENIS entonces rechaza, nunca al revés.
* Las filas de `ip/route` llevan `immediate-gw` (`<address>%<interface>` o el nombre de una interfaz) y `dst-address`, y `active=true` selecciona las activas.
* `interface/bridge/host` enumera en `on-interface` el puerto en el que se aprendió una dirección MAC, y la tabla de vecinos IPv6 es `ipv6/neighbor`.
* RouterOS acepta la consulta `.proplist` y el JSON con valores de cadena que lee el código, y un 404 en un borrado significa que el objeto ya no existe.
* El campo de comentario acepta el marcador de 255 caracteres.

## Límites

* La clasificación de puertos lee siempre las rutas y direcciones IPv4, e IPv6 solo donde el router tiene el paquete IPv6. Un router cuya única salida sea algo que DENIS no puede resolver se rechaza en todos los puertos que puedan estar en el camino.
* El traslado de VLAN de acceso no está construido.
* IPv4 e IPv6 están admitidos para los bloqueos de host, la cuarentena, los bloqueos de flujo y la finalización de sesiones.

## Wi-Fi: clientes, puntos de acceso, bloqueo y desconexión

Desde la 4.4 el conector puede leer los clientes Wi-Fi y los puntos de acceso de un router RouterOS, y bloquear o desconectar un cliente Wi-Fi. El bloqueo por MAC, su liberación y la desconexión están **verificados** en la nueva pila `wifi` con un punto de acceso bajo un gestor CAPsMAN (4.5) y no necesitan ningún interruptor de laboratorio. En la pila antigua se rechazan salvo que estén activados los dos interruptores de laboratorio (*Permitir conectores experimentales (uso de laboratorio)* y *Permitir acciones experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*). La lectura es *Experimental* y está detrás de su propia casilla. Donde esta página dice «documentado», la fuente son las páginas de ayuda de MikroTik (RouterOS WiFi, API REST y CAPsMAN); donde dice «supuesto», el punto viene de las órdenes de la consola o de respuestas de foros y hay que comprobarlo en un router.

### Las dos pilas Wi-Fi

RouterOS 7 tiene dos pilas Wi-Fi. DENIS admite el nuevo paquete `wifi` (el que viene en los puntos de acceso MikroTik actuales y el único probado en equipo real). El paquete antiguo `wireless` y el CAPsMAN antiguo **no están admitidos**: el código para ellos existe y se probó contra un router simulado únicamente, puede funcionar o no, y no se ofrece como una forma admitida de usar DENIS. Desde la 4.5 el plan rechaza el bloqueo o la desconexión de un cliente que DENIS encuentre en la pila antigua, salvo que estén activados los dos interruptores de laboratorio. La tabla enumera lo que usa cada pila:

| | Nuevo paquete `wifi` | Paquete antiguo `wireless` |
|---|---|---|
| Interfaces | `/interface/wifi` | `/interface/wireless` |
| Clientes registrados | `/interface/wifi/registration-table` (documentado: `mac-address`, `interface`, `ssid`, `signal`, `uptime`, `tx-rate`, `rx-rate`) | `/interface/wireless/registration-table` (supuesto que lleva los mismos campos; la señal puede escribirse `-62dBm@5GHz`) |
| Lista de acceso | `/interface/wifi/access-list`, `action=reject` (documentado: `accept`, `reject`, `query-radius`; gana la primera regla que coincide; no hay un rechazo implícito) | `/interface/wireless/access-list`, `authentication=no` y `forwarding=no` (de respuestas de foros, válido mientras la interfaz tenga `default-authentication=yes`) |
| CAPsMAN | En el mismo paquete: `/interface/wifi/capsman/remote-cap` (documentado: `identity`, `base-mac`, `address`, `board-name`) | CAPsMAN antiguo: `/caps-man/remote-cap`, `/caps-man/registration-table`, `/caps-man/access-list` (documentado: `accept`, `reject`, `query-radius`) |
| Nombres de paquete que busca DENIS | `wifi-qcom`, `wifi-qcom-ac`, `wifiwave2` (supuesto) | `wireless` |

DENIS averigua qué pila tiene el router a partir de `/system/package` (un paquete desactivado no cuenta). Un router puede tener ambas. Cuando no se puede leer la lista de paquetes, la lectura prueba las dos e ignora la que está ausente; las acciones rechazan, porque deben saber dónde está el cliente.

### Muchos puntos de acceso: use CAPsMAN, un conector

Si tiene muchos puntos de acceso MikroTik, la forma de cubrirlos con **un** conector es CAPsMAN: los puntos de acceso (CAP) los gestiona un router (el gestor), y DENIS lee y actúa a través del conector de ese gestor. Un CAP no necesita un conector propio.

* **CAPsMAN antiguo** (`/caps-man`) gestiona puntos de acceso que ejecutan el paquete `wireless`. El **nuevo CAPsMAN** (`/interface/wifi/capsman`) gestiona puntos de acceso que ejecutan el paquete `wifi` (`wifi-qcom`, `wifi-qcom-ac`; `wifiwave2` antes de RouterOS 7.13). Documentado: el manual de MikroTik del nuevo CAPsMAN cubre los paquetes `wifi-qcom` y `wifi-qcom-ac`, y el paquete `wireless` no puede ejecutarse junto con `wifi-qcom` en un mismo router (help.mikrotik.com, páginas WiFi y Packages).
* **Qué paquete necesita el propio router gestor**: probado en el laboratorio en un hEX (E50UG, RouterOS 7.21.4) cuyo único paquete es `routeros`: el menú `/interface/wifi/capsman` está ahí y un hAP ax lite (RouterOS 7.20.8) se unió a él como CAP, se aprovisionó, y un teléfono se conectó a través de él y obtuvo una dirección de la red del gestor. Desde la 4.4.3 DENIS busca además el menú `/interface/wifi` cuando no se nombra ningún paquete Wi-Fi, de modo que un gestor así no se informa como «sin paquete Wi-Fi». El bloqueo por MAC, su liberación y la desconexión de un cliente que está en un CAP del nuevo paquete funcionan a través de la lista de acceso y la tabla de registro del gestor: verificado con un punto de acceso bajo el gestor (4.5); no se probó una instalación con varios puntos de acceso.
* **Configurar el nuevo CAPsMAN** (pasos que funcionaron en el laboratorio, gestor RouterOS 7.21.4, CAP hAP ax lite): en el gestor `/interface/wifi/capsman set enabled=yes interfaces=bridge`, un perfil `security`, una `configuration` con el SSID, `security` y `datapath.bridge=bridge`, y una regla `provisioning` con `action=create-dynamic-enabled`; en el CAP `/interface/wifi/cap set enabled=yes discovery-interfaces=bridge` y `/interface/wifi set wifi1 configuration.manager=capsman` (un CAP que todavía tiene la configuración local de *Quick Set > Home AP* conserva su SSID y no se toma el control); si la radio aparece en el gestor (`/interface/wifi/radio print`) pero no se envía ningún SSID, `/interface/wifi/radio provision 0`. En el laboratorio, `datapath.bridge` no puso la interfaz Wi-Fi del CAP en su bridge, y los clientes no obtuvieron dirección hasta que se añadió `/interface/bridge/port add bridge=bridge interface=wifi1` en el CAP; compruebe allí `/interface/bridge/port print`.
* Un punto de acceso **independiente** (RouterOS con radio propia, no bajo CAPsMAN) necesita por ahora un conector propio. Cada uno es un conector normal con el mismo usuario REST. Todavía no hay una forma de añadirlos en bloque.
* Un router **sin paquete Wi-Fi** (un hEX, por ejemplo) no tiene clientes Wi-Fi propios. Una vez que DENIS lo ha leído y lo ha descubierto, *Responder* enumera *Bloquear el cliente Wi-Fi por dirección MAC* y *Desconectar el cliente Wi-Fi* de ese conector en «no disponible» con el motivo «sin paquete Wi-Fi», y nunca los preselecciona. Antes de la primera lectura no se sabe nada y las opciones aparecen como siempre; el plan sigue rechazando con la misma frase.

### Leer los clientes y puntos de acceso

Marque *Leer los clientes Wi-Fi y los puntos de acceso de este router (solo lectura, Experimental)* en el formulario del conector (está desactivado en un conector creado antes de la 4.4 y activado en uno nuevo). DENIS lee entonces cada 120 segundos, solo con peticiones `GET`, con el mismo usuario y contraseña que las demás acciones. Enumera:

* **Clientes:** dirección MAC, dirección IP (de la tabla ARP y las concesiones DHCP del router cuando las tiene), nombre de host (la concesión), SSID, señal, la interfaz Wi-Fi y el punto de acceso (el propio router o el CAP). Los clientes cableados no se enumeran, y no se inventa nada: un campo que el router no dio se queda vacío.
* **Puntos de acceso:** los CAP del CAPsMAN (identidad, MAC base, dirección, placa) colgando bajo el router que los gestiona; y, cuando el router tiene radios y ningún CAP, el propio router como punto de acceso. Un punto de acceso independiente cuelga del vecino de `/ip/neighbor` (un switch o router con una dirección MAC) cuando se ve exactamente un vecino así en un puerto que no es una interfaz Wi-Fi; con ninguno o varios, no se dibuja ningún padre.
* En qué CAP está un cliente del nuevo CAPsMAN se supone a partir del `radio-name` de la fila o de la MAC de radio de su interfaz frente a la MAC base del CAP (los cinco primeros octetos); un cliente que DENIS no puede ubicar se muestra en el router.

La lectura necesita la política `read` para el usuario. Los datos usan los mismos ajustes de conexión (certificado fijado o *Verificar el certificado TLS*) que las acciones. La lectura está acotada: como máximo 5000 clientes y 1000 puntos de acceso, un límite de tiempo por lectura, un límite de tamaño por respuesta, y una lectura parcial nunca concluye que un cliente ha desaparecido.

### Bloquear un cliente Wi-Fi por MAC

1. DENIS busca al cliente en las tablas de registro (las radios propias del router y, mediante CAPsMAN, sus CAP). Una petición con solo IP se resuelve a una MAC mediante la tabla ARP y las concesiones DHCP solo cuando se encuentra exactamente una MAC; en caso contrario se rechaza.
2. Añade una entrada a la lista de acceso que gobierna al cliente, como primera entrada (`place-before` de la primera entrada; esto está documentado para las reglas de cortafuegos y supuesto para las listas de acceso): nueva pila y CAPsMAN antiguo `action=reject`, radios locales antiguas `authentication=no forwarding=no`. El comentario empieza por `denis-<tag>-<id> DENIS managed; owner <tag>; ...`, como en las entradas de la lista de direcciones. DENIS comprueba que la entrada es la primera; si el router ignoró `place-before`, se intenta un movimiento (`POST .../move`, supuesto); si la entrada sigue sin ser la primera, se elimina y la acción falla.
3. Elimina la fila del cliente de la tabla de registro, así que el cliente se desconecta (documentado). Una entrada nueva sola no expulsa a una estación que ya está asociada, por eso este paso forma parte del bloqueo.
4. **Relectura:** la entrada está en la lista y la MAC ya no está en las tablas de registro. **Liberar** (o el final del tiempo) elimina solo las entradas que llevan el marcador de DENIS para esa acción; cualquier otra entrada, aunque tenga un nombre parecido al de DENIS, se deja en paz.

La entrada reject siempre surte efecto: la nueva pila no tiene ninguna regla de rechazo implícita y gana la primera regla que coincide, y DENIS pone su entrada la primera. Si más tarde se cambia la acción de la entrada, o se pone por encima una entrada que puede dejar entrar al cliente, la comprobación dice que el bloqueo está debilitado (4.10.1); la liberación retira la entrada de todos modos. Si la lista de acceso ya tiene para esa MAC alguna entrada que DENIS no haya creado, el plan se rechaza. Un teléfono con una dirección MAC privada (aleatoria) recibe una advertencia que usted marca: puede volver a unirse con otra dirección.

**Rechazados** (el plan dice por qué, y no se escribe nada): una MAC de la lista *No bloquear nunca estas direcciones MAC (clientes Wi-Fi)* del conector, una de las interfaces propias del router, un punto de acceso CAPsMAN o un vecino que ve el router, un cliente con una dirección de DENIS o del router, una MAC que no es un cliente Wi-Fi conectado (un cliente cableado, o uno que no está), una dirección IP sin una única MAC y todo lo que DENIS no pudo leer.

### Desconectar un cliente Wi-Fi

Elimina la fila del cliente de la tabla de registro (`DELETE /rest/interface/wifi/registration-table/<id>`, la forma REST de la orden documentada `remove`). No bloquea nada. En los pasos se escribe una mirada posterior: el cliente se ha ido, o ha vuelto a unirse enseguida (normal en muchos dispositivos; no es un fallo). Si el router no encontró ninguna fila del cliente que eliminar y todavía enumera al cliente, no se desconectó nada y la acción falla.

### Configurar el usuario del router

La lectura y las acciones Wi-Fi usan el mismo usuario REST que el resto de esta página: políticas de grupo `read,write,rest-api`. `read` lee las tablas, `write` añade y elimina las entradas de la lista de acceso y las filas de registro, `rest-api` hace falta para cualquier llamada REST. No hace falta nada más (supuesto; si el router responde HTTP 403, compruebe primero la *address* del usuario, como arriba, y díganos después qué política adicional hizo falta). Con una cuenta de solo lectura, la lectura funciona y el router rechaza todas las acciones.

### Límites

* Solo el tráfico que llevan las radios propias del router o sus puntos de acceso CAPsMAN. Un punto de acceso no gestionado por CAPsMAN no se ve desde el router (añádalo como conector propio si ejecuta RouterOS).
* Un cliente que está en un CAP del paquete *nuevo* aparece en el `/interface/wifi/registration-table` del gestor, y la lista de acceso del gestor se le aplica: verificado con un punto de acceso bajo el gestor (4.5), no con varios.
* Un bloqueo por MAC no detiene a un dispositivo que se una con otra dirección MAC, y una conexión cableada del mismo dispositivo no se ve afectada.
* La entrada de DENIS es la primera, así que ninguna regla anterior (una regla `query-radius` o `ssid-regexp`, por ejemplo) puede dejar entrar al cliente; las reglas de debajo no se leen ni se cambian.

## Instancias existentes

Las instancias de versiones anteriores siguen funcionando y nada cambia para ellas: la misma lista de bloqueo, las mismas dos reglas drop, las mismas entradas (comentario `DENIS <ledger id> <timestamp>`), las mismas filas del libro. La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`): DENIS ya no libera un bloqueo que hicieron; libérelo en el dispositivo y después cierre el registro con *Resuelto a mano…* ([Aplicación](../enforcement.md)). Los registros de las acciones nuevas se liberan desde la lista de acciones.

## Cambios de configuración (4.6.0, Experimental)

Desactivado hasta que marque *Avisarme cuando cambie su configuración (Experimental)* para este router. Cada 15 minutos DENIS lee
el historial propio de cambios de configuración del router (`GET /rest/system/history?.proplist=.id,time`) y su tiempo en marcha
(`GET /rest/system/resource?.proplist=uptime`) con el usuario del conector (solo GET, no se escribe nada), y dice **que
la configuración cambió, al menos una vez, entre dos lecturas**. Nunca lee las órdenes del historial ni quién
las hizo. RouterOS aplica un cambio de inmediato, así que no existe el «no guardado». RouterOS 6 no está admitido (sin API REST).
Medido en un hEX E50UG con RouterOS 7.21.4 (verificado); detalles, límites y lo que sigue abierto:
[Cambios de configuración](../config-changes.md#mikrotik-el-historial-de-cambios-del-router).

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Nombre de la lista de direcciones de cuarentena (opcional)**: la lista de direcciones que usted creó para la cuarentena. DENIS le añade un dispositivo y lo vuelve a sacar, y nada más: lo que puede alcanzar la lista lo deciden sus propias reglas de cortafuegos en el router. DENIS nunca crea una regla para ella. Déjelo vacío para desactivar la cuarentena en este router.
- **Permitir que DENIS cree reglas de denegación en este cortafuegos**: desactivado de forma predeterminada. Cuando está activado, DENIS puede crear una regla drop por cada bloqueo de flujo en la cadena forward de este router, al principio de la tabla filter, marcada denis-... y DENIS managed, y eliminarla de nuevo cuando la acción termina. Nunca crea una regla de permiso y nunca usa ninguna dirección que no sean los dos hosts del flujo. Una regla drop equivocada puede cortar tráfico: actívelo solo si lo acepta.
- **Avisarme cuando cambie su configuración (Experimental)** (4.6.0): desactivado de forma predeterminada. Solo lectura: cada 15 minutos DENIS lee el identificador y la hora de cada entrada del historial propio de cambios de configuración del router (`/system/history`) y su tiempo en marcha, con el mismo usuario, y dice cuándo se movió el historial. Nunca lee las órdenes del historial ni quién las hizo. Solo RouterOS 7: RouterOS 6 no tiene API REST y no está admitido. Vea [Cambios de configuración](../config-changes.md#mikrotik-el-historial-de-cambios-del-router).

## 4.6.2: una entrada editada, una entrada desactivada y una regla estrechada

Documentado a partir del código; no probado en un router.

* Una entrada para la dirección bloqueada en la lista de DENIS cuyo comentario ya no lleva el marcador de DENIS
  (editada en WinBox, o añadida por alguien), y una regla drop con la forma del flujo cuyo comentario ya no empieza
  por el nombre de la acción, siguen bloqueando: la comprobación muestra una desviación y mantiene la acción abierta,
  y la liberación no elimina el objeto y no dice «released» (*... no longer carries DENIS's marker, so DENIS does not
  remove it*). Compruébelo en el router, elimínelo si es el bloqueo de DENIS, y después marque la acción como
  resuelta. Una regla drop de la misma forma que ya estaba en el router antes de planificar el bloqueo de flujo es de
  otra persona y no se cuenta. Una regla añadida mientras el bloqueo está en vigor: vea 4.10.1 más abajo.
* Una entrada de la lista de DENIS apagada en el router (la marca X) no bloquea nada: una desviación, no en vigor; la liberación todavía
  la elimina. Un bloqueo que encuentra apagada la entrada propia de DENIS se rechaza en lugar de decir «ya está».
* Una de las dos reglas drop de DENIS estrechada con otro criterio de coincidencia (una interfaz, una dirección, un puerto) cuenta como una regla desactivada,
  y una regla de flujo con un criterio que DENIS nunca pone (una interfaz, un puerto de origen) no está en vigor como se planeó.
* Una lectura de tabla respondida con 200 y algo que no es una lista es «el dispositivo respondió, pero no con nada que DENIS pueda
  leer», nunca una tabla vacía. Lo mismo vale para las direcciones propias del router (una acción sobre una dirección del router se
  rechaza entonces, nunca se deja pasar) y para sus políticas IPsec (entonces «no determinable», nunca «sin política IPsec»).

### 4.6.2: entradas Wi-Fi y DNS estáticas

Una entrada de la lista de acceso para la MAC bloqueada, o una entrada DNS estática del nombre bloqueado que alimenta la lista de DENIS, cuyo comentario
ya no lleva el marcador de DENIS es una desviación, nunca «desaparecida»; la liberación no la elimina, lo dice y sigue abierta (la
cadena de nombres se queda también). Compruébelo en el router y después marque la acción como resuelta a mano. Documentado a partir del código.

### 4.10.1

* **Una entrada de cuarentena desactivada, editada o sin la marca de DENIS es una desviación**, como en *Bloquear
  dispositivo*: la acción sigue abierta, y solo la cierra una dirección que ya no está en la lista de cuarentena.
* **Cualquier condición que alguien añada a una de las reglas de DENIS** (un estado de conexión, una hora, un límite
  de tasa, un tamaño de paquete, indicadores TCP, etc., no solo una interfaz, una dirección o un puerto) hace la regla
  más estrecha que el bloqueo: es una desviación, y un bloqueo nuevo no cuenta la regla como en funcionamiento.
* **Una regla drop propia de usted para el mismo flujo, añadida mientras el bloqueo de DENIS está en vigor**, no
  retiene la liberación: una vez que el router ha confirmado que la regla de DENIS está borrada, una regla que queda
  es suya y no se toca. Sin esa confirmación (alguien editó o quitó la regla de DENIS, o se perdió la respuesta a su
  creación o eliminación) DENIS no puede determinar de quién es la regla, y la acción sigue abierta. DENIS se guía por
  su propia eliminación y no por un id de regla recordado, porque RouterOS no documenta que un id siga siendo el mismo
  tras un reinicio o una copia restaurada (mejor estimación: sí lo es). Documentado a partir del código; no probado en
  un router.

<!-- source-sha256: 7a104a43fdc19400e0fabeac0a7352d6db83529a750a29b5a6bc4cb84568a034 -->
