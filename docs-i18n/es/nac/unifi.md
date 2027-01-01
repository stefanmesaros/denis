# Aplicación: Ubiquiti UniFi

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../../docs/nac/unifi.md).*

Estado: **Verificado en UniFi Network 10.6.106 / UniFi OS 5.1.33, UCG Ultra: bloqueo de dispositivo mediante la política de cortafuegos, bloqueo de un flujo y su liberación (también la caducidad automática). Verificado solo para clientes inalámbricos (UCG Ultra con un punto de acceso nanoHD, en el laboratorio del propietario, 29 de octubre de 2026): bloqueo de dispositivo por la dirección MAC del cliente y desconexión del cliente inalámbrico. No verificado: el bloqueo por MAC de un cliente cableado (no se mantuvo para un cliente detrás de otro switch) y las acciones de puerto.** Las acciones verificadas no llevan la marca *Experimental* y no necesitan ningún ajuste de laboratorio. Las pruebas inalámbricas: *Desconectar al cliente inalámbrico* (los eventos del controlador mostraron el cliente desconectado a las 15:56:46 y conectado de nuevo a las 15:56:47: un teléfono suele volver a unirse enseguida, lo cual es normal); *Bloquear dispositivo* por MAC (el teléfono no pudo volver a unirse con la contraseña correcta, tampoco tras apagar y encender su Wi-Fi); liberación a mano (volvió a unirse enseguida); y el final automático tras 5 minutos (volvió a unirse sin ninguna acción). Todo lo demás de abajo se construyó a partir del comportamiento del controlador tal como se conoce públicamente y se comprobó contra una consola simulada en las propias pruebas de DENIS.

DENIS inicia sesión en UniFi de una de dos formas, elegida por conector en *Cómo inicia sesión DENIS*: una **cuenta local** (usuario y contraseña, como funcionaban todas las versiones anteriores a la 4.2) o una **clave de API** de la aplicación Network (nueva en la 4.2), o **ambas**. Lo que puede hacer cada una está en la tabla de abajo. La vía de la clave de API se construyó a partir de los documentos oficiales de la Integration API y de respuestas de solo lectura de un Cloud Gateway Ultra (Network 10.6.106), y se comprobó contra una consola simulada en las propias pruebas de DENIS; lo que se ha verificado desde entonces en una consola real está en el estado de arriba.

Uso de laboratorio: las dos acciones de política de cortafuegos (clave de API), el bloqueo por MAC de un cliente **inalámbrico** y la desconexión de un cliente inalámbrico están verificados y no necesitan ningún ajuste de laboratorio. El bloqueo por MAC de un cliente que el controlador no muestra como inalámbrico (un cliente cableado) no se mantuvo detrás de otro switch, así que sigue siendo *Experimental*: DENIS lo rechaza mientras un administrador no haya activado tanto *Permitir conectores experimentales (uso de laboratorio)* como *Permitir acciones experimentales (uso de laboratorio)* en *Ajustes → Política de respuesta*, y pide marcar la advertencia. Desactivar y poner en cuarentena un puerto de switch siguen además detrás de los dos interruptores. Liberar una acción siempre funciona.

Además de los rechazos propios de este conector, toda acción a través de él pasa por las protecciones comunes de DENIS antes de que se envíe nada: se rechazan las direcciones de bucle local, sin especificar, de difusión y multicast, el propio DENIS, la puerta de enlace y una dirección o MAC en una alerta `arp_conflict` abierta, y una lista que DENIS no puede leer rechaza la acción.

## Configuración rápida (unos 10 minutos)

**Qué debe estar en el camino.** *Bloquear dispositivo* actúa en el controlador, sobre la **dirección MAC** de un cliente: el controlador ya debe
conocer al cliente (se ha conectado una vez). Un cliente **cableado** es la cuestión abierta (vea más abajo). Las dos acciones de puerto necesitan un **switch UniFi** (tipo de dispositivo
`usw`); una puerta de enlace como el Cloud Gateway Ultra no tiene puertos de switch de ese tipo, y desconectar un cliente inalámbrico necesita
un punto de acceso adoptado. DENIS debe llegar a la dirección del controlador directamente por HTTPS (no a través de `unifi.ui.com`).
Desde la 4.2, un conector UniFi es un cortafuegos en el camino como los demás: rellene **Redes entre las que enruta este
cortafuegos** con las redes de la puerta de enlace (por ejemplo `192.168.14.0/24`). Solo un dispositivo con una dirección actual en
una de ellas recibe las respuestas de UniFi en la respuesta del diálogo Responder; para cualquier otro dispositivo aparecen en
*Otros equipos*, y la automatización nunca las usa. Las acciones de puerto actúan solo sobre un puerto de un
switch UniFi: el diálogo Responder nunca las ofrece para un puerto de un switch que DENIS lee por SNMP (un Cisco, por ejemplo).

1. **Una cuenta local para DENIS.** En UniFi OS: *Admins & Users → Create New Admin*, marque *Restrict to Local Access Only*, dele un
   nombre de usuario (por ejemplo `denis`) y una contraseña larga y aleatoria, y el rol *Site Admin* de la aplicación Network para el único sitio
   (o el rol mínimo que pueda bloquear clientes; los nombres exactos de los roles difieren entre versiones). No debe ser la cuenta
   de propietario, y no debe ser una cuenta en la nube (`ui.com`) con verificación en dos pasos: una cuenta así no puede iniciar sesión por la
   API local.
2. **Averigüe dos datos:** si el controlador es una **consola UniFi OS** (Dream Machine, Cloud Gateway, Cloud Key Gen2+) o un
   controlador clásico por software, y el **nombre corto del sitio** (`default` salvo que se haya renombrado; está en la dirección de la
   aplicación Network, `/network/<site>/`).
3. **En DENIS:** *Red → Equipos → + Añadir un conector…* → *Ubiquiti UniFi (controlador local)*: **Dirección del
   controlador** (`https://192.0.2.10`, sin ruta; añada `:port` si no es 443), **Nombre corto del sitio**,
   **Usuario**, **Contraseña**, marque **Esto es una consola UniFi OS (Dream Machine, Cloud Key Gen2+, …)** en una
   consola (déjelo sin marcar en un controlador clásico; una elección errónea falla al iniciar sesión y no cambia
   nada), **Perfil de puerto de cuarentena (nombre o ID, opcional)** solo si construyó uno (vea *Configuración*), y
   **No bloquear nunca estas direcciones MAC**: el propio adaptador de DENIS, la puerta de enlace, el controlador y
   cualquier punto de acceso o switch del que dependa. **Verificar el certificado TLS** sigue marcado si el
   certificado de la consola es de confianza; el certificado propio de la consola es autofirmado, así que péguelo como
   PEM en **Certificado fijado** (en un laboratorio puede desmarcar la comprobación). Pulse **Probar conexión**.
4. **Ajustes → Política de respuesta:** marque *Permitir que los administradores bloqueen dispositivos desde DENIS*. Las acciones verificadas no necesitan nada más. Los dos interruptores de laboratorio (*Permitir conectores experimentales* y *Permitir acciones experimentales*) abren las acciones experimentales de **todos** los conectores: márquelos solo para probar una.
5. **Primera prueba, en un dispositivo inofensivo:** *Responder → Bloquear dispositivo* en un cliente de prueba durante **5 minutos**. Un objetivo con solo una dirección
   IP se rechaza; el plan necesita la MAC del cliente. Se espera: un cliente inalámbrico se desconecta enseguida;
   el controlador muestra al cliente como *Bloqueado*; al final del tiempo (o al **Liberar**) DENIS lo desbloquea. **En una consola
   real el bloqueo no se mantuvo para un cliente cableado detrás de otro switch** (el controlador lo mostraba como *Bloqueado*, pero
   su tráfico volvió antes de que se acabara el tiempo): use el método de política de cortafuegos para dispositivos cableados. El plan avisa cuando
   el controlador no dice que el cliente es inalámbrico, y el método de política de cortafuegos es el que DENIS preselecciona cuando
   ambos están configurados.

**Si algo falla:** un fallo de inicio de sesión significa que la cuenta es una cuenta en la nube, tiene verificación en dos pasos, no es una cuenta
local, o la casilla de consola no corresponde al tipo de controlador; «the controller has no site of that name» significa que el nombre
corto del sitio es erróneo; un cliente del que «the controller has no record of» nunca se ha conectado a este sitio; un puerto se rechaza por ser un
enlace ascendente, un miembro de agregación de enlaces, un troncal, o porque hay otro dispositivo UniFi o una MAC de la lista detrás de él.

**Qué hace cada acción y cómo se verifica:** *Bloquear dispositivo* envía `block-sta` para la MAC y relee el cliente
(`blocked`); *Desconectar al cliente inalámbrico* envía `kick-sta`, después mira una vez la lista de clientes del controlador y registra si el cliente ha desaparecido o se ha vuelto a conectar (un cliente que se reconecta enseguida es un resultado normal, no un fallo); **Liberar** envía `unblock-sta` solo mientras el cliente sigue bloqueado. **Ampliar** añade tiempo a lo que queda o
fija un nuevo final a partir de ahora ([cómo](../enforcement.md#respuestas-activas)), y necesita su contraseña. Las acciones de puerto cambian **un campo de una entrada de puerto** y se releen.
En el controlador no se crea nada que tenga nombre, así que no hay nada que limpiar a mano.

## Qué hace cada acción y qué no hace

| Acción | Qué envía DENIS | Qué no hace |
|---|---|---|
| **Bloquear dispositivo** (`block_sta`) | `POST cmd/stamgr` `block-sta` para la dirección MAC del cliente, y después relee el cliente (`stat/user/{mac}`, `blocked`). Se libera con `unblock-sta`, solo mientras el cliente sigue bloqueado. | Bloquea por **dirección MAC**: un objetivo con solo una dirección IP se rechaza. Un cliente inalámbrico se desconecta enseguida. **No es fiable para un cliente cableado detrás de otro switch** (vea más abajo): el plan avisa, y la relectura solo dice que el controlador muestra al cliente como bloqueado. Se rechaza un cliente del que el controlador no tiene registro. |
| **Desconectar un cliente inalámbrico** (`kick_sta`, «finalizar sesiones») | `POST cmd/stamgr` `kick-sta`, tras comprobar que `stat/sta` muestra al cliente conectado e inalámbrico. | **Solo clientes inalámbricos.** Se rechazan un cliente cableado, un cliente que no está conectado y un cliente cuya fila no dice si es cableado. El cliente puede reconectarse enseguida: esto termina una sesión, no mantiene al cliente fuera. Liberarlo solo cierra el registro: una sesión terminada no se puede deshacer, no se envía nada. |
| **Desactivar puerto** (`port_disable`) | `PUT rest/device/{id}` con la lista de anulaciones de puertos del dispositivo, en la que la entrada de ese puerto usa el perfil de puerto **Disabled** integrado del controlador. El puerto se relee del controlador. | Nunca cambia ningún otro puerto, ningún otro campo ni ningún perfil o red. Un controlador sin un perfil llamado Disabled rechaza. |
| **Cuarentena** (`port_profile`) | La misma escritura, con la entrada de ese puerto en el **perfil de puerto que usted creó** para la cuarentena. | DENIS nunca crea ni edita un perfil de puerto ni una red, y nunca escribe una regla de cortafuegos: lo que permite la red de cuarentena es su propia definición. El perfil debe llevar solo su red nativa (sin redes etiquetadas), o DENIS rechaza. |
| **Bloquear dispositivo: política de cortafuegos en la puerta de enlace** (`fw_policy`, clave de API) | Una **política de cortafuegos** basada en zonas por cada par de zonas: desde la zona de la red del dispositivo a cada zona del sitio, incluida la del propio dispositivo, excepto la zona **Gateway** (salvo que la marque). Cada política tiene acción **BLOCK** (descarte silencioso, nunca REJECT), un filtro de origen de exactamente un elemento, la dirección del dispositivo como `a.b.c.d/32` (solo IPv4: DENIS todavía no puede saber la red de una dirección IPv6, y la rechaza), y se pone **la primera** en el orden de su par de zonas; el orden se relee. Un bloqueo posterior pone su propia política la primera, así que una anterior de DENIS queda solo detrás de políticas propias de DENIS, lo que todavía cuenta como en vigor; una política de cualquier otra persona delante de ella no. La relectura compara la política entera con lo que DENIS escribió (acción, zonas, la única dirección, la familia de direcciones, `matchOpposite` y, para un flujo, el protocolo y el puerto): una política cambiada en la consola queda *sin confirmar*. Se libera eliminando las políticas. | Compara la **dirección IP** del dispositivo, no su dirección MAC: otra dirección del dispositivo (IPv6, otra red) no se bloquea, y el plan lo dice. **El tráfico dentro de la red propia del dispositivo se conmuta y nunca llega a la puerta de enlace: no se bloquea.** El dispositivo todavía puede llegar a la propia puerta de enlace (DHCP, DNS), así que conserva su dirección y sigue visible. **No se ha probado si se cortan las conexiones ya abiertas.** Se rechazan un dispositivo de la lista protegida, la dirección propia de la puerta de enlace y una dirección de ninguna red del sitio. |
| **Bloquear una conexión** (`fw_flow`, clave de API) | Una política de cortafuegos desde la zona del origen a la zona del destino (`External` para una dirección de internet), con la dirección de destino como un elemento `/32`, y el puerto y protocolo del flujo cuando los tiene **[verify the port and protocol filter shape on the console]**. Se coloca la primera de su par, se relee y se elimina al liberar. | Solo el tráfico que pasa por la puerta de enlace. Solo con la cuenta local no se ofrece. Una política cubre un sentido: un bloqueo en ambos sentidos se rechaza (4.10.1); bloquee el otro sentido como una acción aparte. |

### Qué rechazan las dos acciones de puerto (y no se les puede decir lo contrario)

Solo se cambia un puerto que el controlador muestre como un puerto corriente de un **switch** UniFi (tipo de dispositivo `usw`). El puerto se vuelve a leer justo antes de la escritura, y se rechaza un puerto que haya cambiado desde el plan. Se rechazan:

* un **enlace ascendente** (`is_uplink`), un miembro o maestro de una **agregación de enlaces**, un puerto **espejo**;
* un puerto con un **vecino LLDP**, un puerto con **otro dispositivo UniFi** del sitio detrás (su MAC en la tabla MAC del puerto o como chasis LLDP: puntos de acceso, otros switches, la puerta de enlace) y un puerto con una **dirección MAC de su lista protegida** detrás. El controlador no sabe nada de los dispositivos que no gestiona, así que **enumere el propio DENIS, su puerta de enlace y el controlador en *No bloquear nunca estas direcciones MAC*** (son además los dispositivos a través de los cuales se llega a DENIS). Entonces se rechaza un puerto que tenga uno de ellos detrás;
* un **troncal**: un puerto cuyo perfil lleve una lista personalizada de redes etiquetadas (`forward: customize`);
* un puerto con **redes puestas en el propio puerto**, junto a su perfil (4.10.1): DENIS solo cambia el perfil y no puede determinar cuál de los dos sigue el switch;
* un puerto que DENIS no puede leer, un puerto ya apagado, un switch desconocido, un dispositivo que no es un switch, un número de puerto que no es un número del 1 al 256.

Una cuarentena también se rechaza para un puerto con **más de un dispositivo** detrás, con una **red de voz** (probablemente hay un teléfono detrás) o bajo **control de puertos 802.1X**. Un puerto que deja pasar redes etiquetadas propias (perfil «All», el predeterminado de fábrica) pide una casilla marcada: DENIS sustituye el perfil entero del puerto, así que después lleva solo el perfil de cuarentena.

DENIS mantiene una sola acción activa por puerto: una desactivación y una cuarentena del mismo puerto no pueden estar activas a la vez.

### Cómo se escribe la lista de anulaciones

Las `port_overrides` de un dispositivo se sustituyen enteras con un solo `PUT`. Por eso DENIS lee el dispositivo justo antes de la escritura, cambia **solo la entrada de ese puerto** (solo su `portconf_id`), conserva todas las demás entradas exactamente como las informó el controlador y escribe bajo un cerrojo por instancia de controlador. La liberación devuelve **solo ese campo**, y solo mientras la entrada todavía muestre el perfil de DENIS: si entretanto alguien puso el puerto en otro perfil, DENIS lo deja en paz y lo dice en los pasos. Si la entrada no existía antes, se retira de nuevo; si existía, todo lo demás de ella (un nombre, el modo PoE) se queda como está en ese momento.

## Bloquear dominio: no se ofrece (4.5)

Las políticas de cortafuegos de la consola pueden comparar un **dominio** como destino (documentado en las páginas de ayuda de Ubiquiti), y un cliente de terceros de la Integration API modela un filtro de dominio en una política (mejor estimación para los nombres de campo). DENIS no encontró **ninguna documentación de Ubiquiti de ese campo en la interfaz que usa**, y no escribirá un lenguaje de reglas que no puede comprobar, así que *Bloquear dominio* **no se ofrece** en UniFi. No se probó nada. La alternativa es la misma que en todas partes: bloquear las direcciones a las que se resuelve el nombre (*solo direcciones, pueden cambiar*) con el método de política de cortafuegos.

## Los tipos de controlador

* **Consola UniFi OS** (Dream Machine, Cloud Gateway, Cloud Key Gen2+): inicio de sesión en `/api/auth/login`, API bajo `/proxy/network`, y cada llamada lleva el `X-Csrf-Token` del inicio de sesión. Cuando una respuesta lleva un token más nuevo (`X-Updated-Csrf-Token`), DENIS usa ese a partir de entonces.
* **Controlador clásico** (por software o autoalojado): inicio de sesión en `/api/login`, sin prefijo, sin cabecera CSRF.
* La configuración dice cuál es (**sin valor predeterminado**). Una elección errónea falla al iniciar sesión y no cambia nada.
* **Sitio:** el nombre corto del sitio (`default` salvo que se haya renombrado). Las acciones nuevas en la 4.1 comprueban antes que nada que el controlador tiene un sitio con ese nombre (`GET /api/self/sites`).
* **Cuenta local y sesión:** una cuenta **local** del controlador con usuario y contraseña, con sesión iniciada para cada acción y descartada cuando termina. Una cuenta en la nube (`unifi.ui.com`) con verificación en dos pasos no puede iniciar sesión por la API local. El bloqueo de cliente, la desconexión inalámbrica y las dos acciones de puerto la usan (`cmd/stamgr`, `rest/device`), sin cambios.
* **Clave de API:** se envía como la cabecera `X-API-KEY` a la Integration API bajo `/proxy/network/integration/v1` (el certificado autofirmado propio de la consola: péguelo en *Certificado fijado*, o dé a la consola un certificado en el que DENIS confíe; desactive *Verificar el certificado TLS* solo en una red de confianza). La lista de clientes, las redes, las zonas de cortafuegos y las políticas de cortafuegos se leen a través de ella, y las políticas de cortafuegos propias de DENIS se añaden, ordenan y eliminan a través de ella. Las listas se leen página a página, como máximo 4000 elementos; una lista más larga se rechaza en lugar de leerse en parte, y lo mismo una respuesta que no es una lista (una página de proxy, un cuerpo vacío) o una lista que termina antes del recuento que dio la consola: una liberación nunca concluye «no queda ninguna» a partir de una lista que no pudo leer. Un sitio con más de 64 redes se rechaza del mismo modo. Cuando varias redes contienen una dirección, la de prefijo más largo decide su zona. *Probar conexión* lee la versión de Network (se necesita 9.4 o posterior para las políticas de cortafuegos con una clave), el sitio, las zonas (ninguna significa que el sitio no usa el cortafuegos basado en zonas), una política y un cliente, y no escribe nada. Una versión demasiado antigua o un sitio sin zonas hace fallar la prueba, con solo la clave de API y con ambos inicios de sesión (los métodos de política de cortafuegos no funcionarían). Con solo la clave de API, los métodos de la cuenta local (bloquear un cliente, desconectar, las acciones de puerto) se rechazan ya en el plan, y las políticas de cortafuegos con solo la cuenta local, antes de que se envíe nada.
* UniFi alojado en la nube (`unifi.ui.com`) queda fuera de alcance: DENIS debe llegar al controlador directamente.

## Configuración

1. Cree (o reutilice) una **cuenta local** del controlador para DENIS. Un *Site Admin* del único sitio basta para bloquear clientes; cambiar los ajustes de puerto de un switch necesita el derecho a editar dispositivos del sitio **[verify]**. No use la cuenta de propietario.
2. Anote si el controlador es una **consola UniFi OS** o un controlador **clásico**, y el **nombre corto del sitio**.
3. **Perfil de puerto de cuarentena (opcional).** En el controlador cree un perfil de *Switch Ports* (Settings → Profiles): su **red nativa** es su VLAN de cuarentena, con el DHCP y las reglas que quiera ahí, y no lleva **ninguna red etiquetada**. Escriba su **nombre o id** en *Perfil de puerto de cuarentena*. Déjelo vacío para desactivar la cuarentena de puertos.
4. *Red → Equipos* → **Ubiquiti UniFi** → **Añadir…**: la dirección del controlador (`https://host[:port]`, sin ruta), sitio, usuario, contraseña, la casilla de consola, el perfil de puerto de cuarentena y **las direcciones MAC que no se deben bloquear nunca**: el propio adaptador de DENIS, la puerta de enlace, el controlador y cualquier punto de acceso o switch del que dependa.
5. **Para una acción de puerto**, el objetivo es la **dirección MAC** del switch y el **número de puerto** como lo numera el controlador (del 1 al 256).

### Con una clave de API (4.2)

1. En UniFi OS cree un administrador local para DENIS (por ejemplo `denis`) con acceso solo a la aplicación **Network**, con el acceso remoto desactivado. Una clave lleva **todos los derechos del administrador que la creó**, y no hay un ámbito más restringido por clave: la clave puede cambiar cualquier ajuste de Network que ese administrador pueda. Hace falta un rol que permita al administrador añadir políticas de cortafuegos (*Site Admin* basta **[verify the smallest role; a View Only admin's key must be refused when it writes]**).
2. Con la sesión iniciada como ese administrador, abra la aplicación Network, *Settings → Control Plane → Integrations*, y cree una **clave de API**. Se muestra una sola vez.
3. En el conector elija *Cómo inicia sesión DENIS*: **Clave de API** (o **Ambos**, para conservar también el bloqueo de cliente y las acciones de puerto de la cuenta local), pegue la clave y marque **Permitir que DENIS cree políticas de firewall en esta consola**. Con solo la clave, el usuario puede quedar vacío.
4. Opcional: *Las políticas de firewall bloquean también el acceso del dispositivo a la puerta de enlace (DHCP, DNS)* (desactivado de forma predeterminada) y *Máximo de políticas de firewall de DENIS en este sitio* (50 de forma predeterminada: DENIS rechaza un bloqueo que lo sobrepase).
5. El sitio debe usar el **cortafuegos basado en zonas** (Network 9 y posteriores migran a él). *Probar conexión* lo dice cuando no es así.

## Desbloquear, liberar y caducidad

* **Bloqueo de cliente:** se libera con `unblock-sta` solo mientras el cliente sigue bloqueado. Un cliente que otra persona ya desbloqueó se deja en paz.
* **Qué cuenta como respuesta sobre el cliente (4.9.0).** DENIS lee `stat/user/{mac}` en el sitio del conector y toma
  solo los registros de `data` que nombran a este cliente (`mac`). `"blocked": true` es bloqueado, `"blocked": false` no lo es. Un registro
  del cliente sin ninguna clave `blocked` se lee como no bloqueado (mejor estimación: un cliente que el controlador nunca bloqueó
  no lleva tal clave; esto no se ha visto en equipo real). Todo lo demás es *no determinable*: un `blocked` que no es verdadero ni
  falso, registros que se contradicen, una lista que solo contiene otros clientes y también ningún registro del cliente en ese sitio (`404`
  o una lista vacía). Un bloqueo de un cliente del que el controlador no tiene registro se rechaza, como antes. Una liberación que no puede saberlo
  no escribe nada, nunca dice *restored* y deja la acción activa (*Falló la retirada*) para liberarla de nuevo cuando el
  controlador responda con claridad; o retire el bloqueo en el controlador y cierre el registro con *Resuelto a mano*.
* **Otro controlador o sitio.** Un bloqueo se libera solo en el controlador y el sitio en los que se hizo: una vez que el
  conector apunta a otra dirección o a otro sitio, la liberación se rechaza (*Falló la retirada*) y no se envía nada.
  Cambiar el sitio de un conector con acciones activas pide la misma confirmación que cambiar su dirección (4.9.0).
* **Acciones de puerto:** vea arriba. Una liberación que el controlador rechaza deja la acción activa, marcada y con reintentos; nunca se cierra.
* **Caducidad** revierte una acción tras su duración, digan lo que digan el interruptor de emergencia, el límite horario y los dos interruptores de laboratorio.
* La antigua solicitud *Bloquear…* se retiró en la 4.7.0 y la antigua *Desbloquear* en la 4.9.0 (ambas responden `410 retired`). Un bloqueo de cliente que hizo el antiguo *Bloquear…* lo convierte en una acción corriente la comprobación de arranque de la 4.9.0 y se libera como una de ellas, cuando su registro nombra el controlador y el sitio a los que apunta ahora el conector (en caso contrario se marca para liberarlo a mano, Estado `nac_old_row_other_destination`); cualquier otro registro de la ruta antigua se libera en el controlador y se cierra con *Resuelto a mano…* ([Aplicación](../enforcement.md)).

## Cuando cambia un bloqueo en el controlador (4.5)

* **Políticas de cortafuegos.** La comprobación horaria y **Comprobar** cierran una acción como retirada fuera de DENIS solo cuando no queda ninguna de sus
  políticas. Una política de otra persona (o de otra instalación de DENIS) delante de la de DENIS en su par de zonas, una
  política cambiada o desactivada en la consola, o una de varias políticas retirada mantiene la acción en vigor con un
  aviso; la liberación sigue eliminando lo que queda.
* **Una política renombrada o descrita de nuevo en la consola (4.10.1).** Mientras su descripción siga diciendo *DENIS
  managed* para esta acción, una política renombrada es una desviación y la liberación la borra. Una política que
  conservó su nombre pero perdió esa descripción no se borra, porque DENIS no puede demostrar que la hizo: la
  liberación se rechaza y lo dice. Borre la política en la consola, o renómbrela si debe quedarse, y libere la acción
  de nuevo.
* **Cuarentena.** Una cuarentena cuyo perfil de puerto ahora deja pasar redes etiquetadas mantiene la acción en vigor con un
  aviso.
* **Redes puestas en el propio puerto (4.10.1).** UniFi puede guardar redes en los ajustes propios del puerto, junto a
  su perfil, y pueden tener prioridad sobre el perfil de cuarentena (mejor estimación a partir de los datos del
  controlador). La cuarentena de un puerto así se rechaza: quítelas primero en el puerto. Las redes puestas en el
  puerto después de la cuarentena mantienen la acción en vigor con un aviso.
* **Dos acciones sobre un puerto.** Un puerto que está en el perfil de puerto de cuarentena no se desactiva además (libere antes
  la cuarentena): si no, la liberación de la desactivación devolvería la cuarentena sin ninguna acción que la terminara.
* **Liberar después de que se eliminara el perfil anterior.** El puerto recibe el perfil de la tabla de puertos del switch, y un paso
  lo dice, en lugar de un rechazo en cada reintento. Una fila de puerto sin datos de deshacer dice que cambie el puerto en el controlador
  y marque la acción como resuelta.
* **Un puerto detrás del cual DENIS no ve.** Si en la respuesta del controlador falta la tabla de direcciones del
  puerto, la lista de dispositivos del sitio o el propio switch en esa lista, el puerto se rechaza: DENIS no puede
  determinar qué hay detrás.
* **Una respuesta sin la lista de ajustes propios de puerto (port override).** DENIS vuelve a escribir esa lista
  entera. Si el controlador no envía ninguna, una acción de puerto siempre se rechaza (`port_list_missing`, 4.11.0;
  antes era una advertencia que marcar), en el plan y otra vez justo antes de escribir: se perderían los ajustes de
  los demás puertos. Una lista vacía es una respuesta, y en ella se escribe. Una liberación sin la lista dice que
  DENIS no puede determinar si el puerto sigue como DENIS lo puso; la acción sigue en vigor y se puede liberar de
  nuevo, a mano o por DENIS, en cuanto el controlador envíe la lista. Solo cuando el propio puerto ya muestra otro
  perfil termina la liberación, como en un puerto que alguien cambió.
* **Un cerrojo por consola y sitio** para la lista de anulaciones de puertos, como para el orden del cortafuegos: dos instancias de conector de
  un mismo sitio nunca entrelazan su lectura y su escritura.
* **El camino propio de DENIS hacia el controlador.** Un puerto con una de las direcciones de hardware propias de esta máquina detrás se rechaza,
  como un puerto con una dirección protegida.
* Una liberación no la frena una MAC que se puso en la lista protegida después del bloqueo.
* Un bloqueo de una dirección MAC privada (aleatoria) dice en el plan que el dispositivo puede volver con otra.

## Huérfanos

Las acciones de la cuenta local **no crean ningún objeto con nombre** en el controlador: el registro es el libro (los datos de deshacer de una acción de puerto contienen el switch, el puerto, si existía una anulación y el perfil que hay que devolver).

Las políticas de cortafuegos de la vía de la clave de API se llaman `denis-<install tag>-<action>-<n>` y llevan la descripción `DENIS managed; owner <tag>; action <id>; by <login>; expires <time>` (nunca su motivo). Una política es de DENIS solo cuando su nombre, su descripción y el origen `USER_DEFINED` propio de la consola lo dicen: una política suya con un nombre parecido nunca se enumera, cambia ni retira. La conciliación enumera como huérfanas las políticas así que ninguna acción activa explica, y usted puede retirarlas desde *Red → Respuesta*. Una política que usted elimine o apague en la consola se informa como *Cambiado fuera de DENIS*; DENIS no la vuelve a poner. Si alguien reordena un par de zonas mientras DENIS coloca su política, la acción se marca como sin confirmar y la política sigue en vigor. Colocar una política lee y escribe el orden de su par de zonas bajo un cerrojo por dirección de consola y sitio, así que dos conectores del mismo sitio nunca se entrelazan. Mientras el libro tiene acciones de política de cortafuegos de un conector, una lista de huérfanos que no se puede leer (ya no hay clave de API) es un error, y la última lista sigue a la vista.

## Qué está verificado

**En una consola UniFi real** (UniFi Cloud Gateway Ultra, UniFi Network 10.6.106, UniFi OS 5.1.33, clave de API, cortafuegos basado en zonas, 2026-10): *Bloquear dispositivo* con la política de cortafuegos, *Bloquear una conexión* y su liberación a mano, anticipada y al caducar. Con un punto de acceso nanoHD (29 de octubre de 2026): el bloqueo por MAC y la desconexión de un cliente inalámbrico. No probado en equipo real: las acciones de puerto (necesitan un switch UniFi); siguen siendo *Experimental*. El bloqueo de cliente por MAC (inicio de sesión *Ambos*) se probó en un cliente cableado detrás de otro switch y **no se mantuvo**: el controlador mostraba al cliente como bloqueado y DENIS lo releyó así, pero el tráfico volvió antes de que se acabara el tiempo; para un cliente que no es inalámbrico sigue siendo *Experimental*. En las propias pruebas de DENIS, contra un controlador simulado: las rutas antiguas hacen las mismas llamadas y la misma fila del libro que el código anterior a la 4.1 en una consola y en un controlador clásico; bloqueo y liberación; rechazo de un cliente desconocido, ya bloqueado o protegido y de una dirección IP; la rotación del token CSRF; un sitio que el controlador no tiene; respuestas perdidas, escrituras rechazadas y errores de servidor; desactivar y poner en cuarentena un puerto con todas las anulaciones dejadas como estaban, todos los rechazos duros de la tabla de arriba, un puerto que cambia entre el plan y la aplicación, una liberación que deja en paz un puerto cambiado, una liberación que el controlador rechaza; la desconexión inalámbrica y sus rechazos; la caducidad ignorando el interruptor de emergencia, el límite y los dos interruptores de laboratorio; los rechazos de laboratorio enviando cero peticiones; el bloqueo de flujo rechazado con cero peticiones. Un Cloud Gateway Ultra no tiene puertos de switch UniFi: una prueba real de las acciones de puerto necesita un switch UniFi.

Comportamientos que son datos del fabricante no demostrados (marcados como **[verify]** en el código):

* `GET stat/device/{mac}` devuelve el `_id` del dispositivo, `type` (`usw` para un switch), `port_table` (por puerto `port_idx`, `is_uplink`, `aggregated_by`, `op_mode`, `portconf_id`, `enable`, `lldp_table`, `mac_table`) y `port_overrides`. Un puerto sin `is_uplink` es desconocido y se rechaza.
* `PUT rest/device/{id}` con `{"port_overrides": [...]}` sustituye la lista, surte efecto en el switch sin más pasos, y un puerto cuya entrada usa el perfil Disabled se cae.
* `GET rest/portconf` enumera los perfiles con `_id`, `name`, `forward` (`all`, `native`, `customize`, `disabled`), `native_networkconf_id`, `voice_networkconf_id` y `dot1x_ctrl`; el perfil integrado llamado `Disabled` tiene `forward: disabled`.
* `GET stat/sta` enumera los clientes conectados con `is_wired`; `kick-sta` termina una sesión inalámbrica.
* **Qué hace `block-sta` a un cliente cableado.** UniFi documenta el bloqueo como una desconexión para clientes inalámbricos. En un UCG Ultra (Network 10.6.106) no detuvo a un cliente cableado detrás de otro switch aunque el controlador lo mostraba como bloqueado (2026-10-21). Use el método de política de cortafuegos para dispositivos cableados.
* Que la aplicación Network conserve un bloqueo de cliente tras un reinicio de la consola.
* El rol que necesita una cuenta limitada para las escrituras de puertos.

## Límites

* Un sitio por instancia de conector.
* Políticas de cortafuegos (clave de API): solo el tráfico que pasa por la puerta de enlace; en esta versión no se escribe ninguna regla ACL en un switch UniFi (la consola usada para las pruebas no ofrece ACL de switch); la cuarentena y las acciones de puerto siguen con la cuenta local.
* El tráfico dentro de una VLAN que se conmuta, no se enruta, nunca pasa por la puerta de enlace: un bloqueo de cliente en el controlador es el único control que lo cubre, y su comportamiento en cableado es la incógnita de arriba.
* Una acción de puerto de switch no es una regla de cortafuegos: corta o mueve un puerto, con todo lo que hay detrás. Los dispositivos que el switch enumera en el puerto (`mac_table`) se comparan con la [lista «No tocar»](../enforcement.md#dispositivos-no-tocar), y el plan los nombra.
* La sesión local se guarda en memoria (vea *Límites de inicio de sesión* más abajo); no hay mantenimiento de sesión.

## Límites de inicio de sesión

Un controlador UniFi limita con qué frecuencia puede iniciar sesión una cuenta (HTTP 429). Con *Cómo inicia sesión DENIS = Ambos*, DENIS inicia sesión con la cuenta local para el bloqueo de cliente, el final de sesión inalámbrica y las acciones de puerto. Desde la 4.2.1 inicia sesión **una vez** y reutiliza esa sesión para las comprobaciones del plan, *Comprobar de nuevo*, *Probar conexión* y las acciones, durante hasta 10 minutos sin uso y 30 minutos en total. La sesión vive solo en memoria (nunca en disco, en un registro ni en el libro) y se descarta en cuanto cambian la dirección, el usuario o la contraseña, o cuando el controlador responde que caducó (DENIS entonces vuelve a iniciar sesión una vez). La vía de la clave de API no necesita inicio de sesión.

Cuando el controlador sí responde 429, DENIS espera tanto como pide el controlador (`Retry-After`, como máximo 2 minutos; 1 minuto si no lo dice) antes de intentar iniciar sesión de nuevo, y muestra «UniFi limita con qué frecuencia DENIS puede iniciar sesión. Espere unos minutos y vuelva a comprobar.». Es una respuesta temporal, no un rechazo de DENIS: no se cambió nada, y comprobar de nuevo más tarde funciona.

Use una **cuenta local dedicada** para DENIS (un rol limitado a lo que DENIS necesita, no su propia cuenta de administrador), para que los inicios de sesión de DENIS y los suyos nunca cuenten unos contra otros.

## Credenciales

Usuario (configuración en claro), contraseña (`nac.unifi.password`) y clave de API (`nac.unifi.api_key`), ambas en el almacén de secretos cifrado, de solo escritura en el formulario. Ninguna se escribe nunca en el libro, el plan, los pasos, el registro de auditoría, una notificación, una línea de registro ni un paquete de soporte; un error de la consola se reduce a su estado y código antes de que DENIS lo conserve.

## Visibilidad de clientes (solo lectura, 4.3)

Con **Leer los clientes que ve este controlador** marcado, DENIS enumera los clientes que ve la consola y los muestra en
*Red → Mapa* (un cliente Wi-Fi bajo su punto de acceso, con su SSID y VLAN), en el panel de dispositivo del mapa («Seen on SSID
Corporate, VLAN 120, via AP-07 of UniFi A, 2m ago») y como *N clients seen* en la fila del conector de *Red →
Equipos*. **Nunca escribe**: toda petición es un `GET` (más el inicio de sesión de la cuenta local), nada se bloquea,
desconecta ni cambia en la consola, y nada de lo que lee decide ni relaja una respuesta: un puerto de switch que DENIS lee por
SNMP conserva su lugar en el mapa, y las acciones de puerto, los planes y las protecciones nunca usan lo que informa un controlador.

* **Activado de forma predeterminada en un conector UniFi nuevo.** Un conector creado antes de la 4.3 no lee nada hasta que un administrador marque la
  casilla (Editar conector). Desmarcarla olvida lo que se leyó.
* **Qué se lee**, cada 2 minutos, solo por el nodo líder:
  * con la cuenta local: `GET {prefix}/api/s/{site}/stat/sta` (los clientes conectados ahora: MAC, IP, nombre de host, cableado o
    inalámbrico, punto de acceso, SSID, VLAN, señal, switch y puerto, primera y última vez visto, la marca de bloqueado propia de la consola) y
    `GET .../stat/device` (los nombres de los puntos de acceso, switches y la puerta de enlace). `{prefix}` es `/proxy/network` en una
    consola UniFi OS, nada en un controlador clásico;
  * solo con la clave de API: `GET /sites/{id}/clients` y `/sites/{id}/devices` de la Integration API (paginados). Esto da
    el cliente, su dirección, cableado o inalámbrico y el dispositivo al que está conectado, pero **no el SSID, la VLAN, la señal ni el puerto**;
    la fila de Equipos lo dice.
* **Permisos:** una cuenta local con el rol *View Only* de la aplicación Network, o una clave creada por un administrador así,
  basta para la lectura. Use una cuenta aparte si el conector además actúa.
* **Límites:** como máximo 4.000 clientes por lectura (20 páginas de 200) y 1.000 dispositivos gestionados; todos los textos recortados a 96
  caracteres; 15 s por petición; la respuesta de la consola limitada en tamaño. Una lista más larga es una lectura *parcial*: los clientes que no
  nombra se conservan como estaban, nunca se dan por desaparecidos. Tras una lectura fallida se conserva la última lista, la siguiente lectura espera
  más (hasta 30 minutos), y tras tres lecturas perdidas Estado dice que no se pudo leer la consola.
* **Correspondencia:** por dirección MAC dentro del sitio del conector, y después por una dirección IP que tenga exactamente un dispositivo de ese sitio
  (un cliente que la consola conoce con otra MAC). Un cliente que DENIS no conoce no crea ningún dispositivo. Un dispositivo cuya MAC es
  aleatoria nunca se corresponde por dirección. El roaming, una dirección nueva o una VLAN nueva se conservan como *Before: ...* en el panel.
* **Verificado con:** verificado en un Cloud Gateway Ultra (Network 10.6.106): la MAC del cliente y la marca de cableado o inalámbrico. Sin verificar en
  hardware: la MAC y el puerto del switch, la VLAN, la última vez visto y todos los campos inalámbricos: los campos
  `essid`, `vlan`, `ap_mac`, `sw_mac`, `sw_port`, `signal`, `first_seen`, `last_seen` de `stat/sta` y la característica `accessPoint`
  de los dispositivos de la Integration API están marcados como *unverified* en el código, así que dónde se coloca un cliente cableado en su switch y puerto se apoya en
  campos que ningún hardware ha confirmado todavía. En las propias pruebas de DENIS (una consola simulada): clientes cableados e inalámbricos, 800 clientes en cuatro
  páginas, una lista más larga que el límite, roaming entre dos puntos de acceso, una consola caída, respuestas mal formadas y
  que nunca se envía nada más que una lectura.

### Dónde está conectado (4.4)

Con la lectura de clientes activada, DENIS lee además de qué cuelga cada punto de acceso y switch, de modo que el mapa ya no deja un punto
de acceso flotando: se dibuja bajo su puerta de enlace o switch, con el puerto de ese switch cuando la consola lo dice, o marcado como
*Malla Wi-Fi* cuando cuelga de otro punto de acceso por el aire. La página de dispositivo de un cliente Wi-Fi lo dice con palabras: *Wi-Fi
'Unifi' on Nano HD, signal -54 dBm*, y debajo *Nano HD is connected to Ubiquiti Cloud Gateway Ultra*. Un dispositivo que la consola
coloca de este modo no tiene el botón «Ubicarlo a mano…»: una persona no tiene motivo para colocarlo a mano.

* **Cuenta local:** `stat/device` da a cada punto de acceso o switch un `uplink` (la MAC del padre `uplink_mac`, el
  medio `type`, el puerto del padre `uplink_remote_port`), o un `last_uplink` cuando ahora está sin conexión. La forma está
  **sin verificar** en hardware más allá de los campos vistos en el laboratorio; el `uplink` propio de la puerta de enlace es su lado de internet y se
  ignora.
* **Solo clave de API:** se usa el `uplinkDeviceId` (o `uplink.deviceId`) de la Integration API cuando la lista de dispositivos lo lleva;
  si no, no se dibuja nada.
* **Nunca se adivina:** cuando la consola no nombra un padre, o nombra uno que DENIS no conoce, el dispositivo se queda donde
  estaba (bajo la caja del conector o la puerta de enlace). Un bucle de padres se corta. Un switch que DENIS lee por SNMP conserva su propio lugar.
* **Falta el puerto:** cuando la consola nombra el padre pero no el puerto (no hay `uplink_remote_port`), y el padre es un
  switch que DENIS lee por SNMP, la [unión de puertos](../switches.md#unión-de-puertos-el-puerto-de-un-punto-de-acceso-o-switch-que-un-controlador-no-nombró)
  lo completa a partir de ese switch, solo cuando encaja exactamente un puerto.
* La línea del mapa dice *indicado por el controlador*: es la palabra de la consola, no un cable que DENIS haya visto, y nada
  decide ni relaja una respuesta por ello. `GET /api/topology/controller-clients` lo lleva como `infra[].uplink`.

## Cambios de configuración (4.6.0, Experimental)

Desactivado hasta que marque *Avisarme cuando cambie la configuración enviada a un dispositivo (Experimental)* para este conector. Cada
15 minutos DENIS lee la lista de dispositivos del sitio (`GET {prefix}/api/s/<site>/stat/device`) con la cuenta local del conector
(solo GET, no se escribe nada) y toma solo el identificador y la versión de configuración (`cfgversion`) de cada dispositivo. Dice
**que cambió la configuración que el controlador envió a un dispositivo**, y para cuántos dispositivos, nunca cuál. Es
una vigilancia **parcial**, y un cambio **también puede seguir a una actualización del controlador o de un dispositivo**. Un dispositivo que se añade o
se retira no se informa como un cambio de configuración. DENIS nunca lee los ajustes del sitio ni las redes Wi-Fi (contienen
secretos). Necesita la cuenta local: solo con la clave de API muestra «no ofrecido». Medido en un Cloud Gateway Ultra
con un nanoHD (verificado; no se registró la versión de la aplicación Network); detalles, límites y lo que sigue abierto:
[Cambios de configuración](../config-changes.md#unifi-la-configuración-enviada-a-un-dispositivo).

## Detalles de la consola

La consola muestra una línea corta bajo cada campo y una nota breve tras su (i). La explicación completa de cada campo está aquí.

- **Perfil de puerto de cuarentena (nombre o ID, opcional)**: el perfil de puerto de switch que usted creó en el controlador para la cuarentena: su red nativa es su VLAN de cuarentena y no lleva redes etiquetadas. DENIS pone un puerto en él y vuelve a poner el perfil antiguo, y nada más: lo que permite la VLAN lo deciden sus propias reglas. DENIS nunca crea ni edita un perfil de puerto ni una red. Déjelo vacío para desactivar la cuarentena de puertos en este controlador.
- **No bloquear nunca estas direcciones MAC**: direcciones que DENIS nunca bloquea y de las que nunca aparta un puerto de switch. Enumere aquí el propio DENIS, su puerta de enlace y el controlador, así como cualquier otro dispositivo que DENIS nunca deba cortar: se rechaza un puerto de switch que tenga uno de ellos detrás.
- **Permitir que DENIS cree políticas de firewall en esta consola**: desactivado de forma predeterminada. Cuando está activado, y DENIS inicia sesión con una clave de API, DENIS puede añadir sus propias políticas de cortafuegos (solo de bloqueo, llamadas denis-... y marcadas DENIS managed), ponerlas las primeras en el orden de su par de zonas y eliminarlas de nuevo cuando la acción termina. Nunca crea una política de permiso y nunca cambia una política, zona o red que no haya creado. Un bloqueo equivocado puede cortar tráfico.
- **Avisarme cuando cambie la configuración enviada a un dispositivo (Experimental)** (4.6.0): desactivado de forma predeterminada. Solo lectura: cada 15 minutos DENIS lee la versión de configuración que el controlador da a cada dispositivo del sitio, con la cuenta local (no con la clave de API), y dice cuándo cambió la configuración enviada a un dispositivo. Conserva solo huellas cortas y el número de dispositivos, nunca nombres, direcciones ni ajustes. La versión también cambia tras una actualización del controlador o de un dispositivo. Vea [Cambios de configuración](../config-changes.md#unifi-la-configuración-enviada-a-un-dispositivo).

<!-- source-sha256: 59471a769470ff2859dee9384a5ed5c8c005ffea62a50886c01308405c010309 -->
