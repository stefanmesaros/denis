# Gestión por un MSP

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/msp-management.md).*

> La gestión remota del maestro de un cliente por parte de su MSP está desactivada hasta que un administrador del cliente
> se empareja con un MSP, y está construida para que el cliente siga al mando. Manténgala en el nivel más bajo que sirva
> para el trabajo, y lea [Lo que un MSP nunca puede hacer](#lo-que-un-msp-nunca-puede-hacer).

Un MSP (una empresa que cuida las redes de otros) ejecuta un DENIS maestro. Cada uno de sus clientes ejecuta un maestro
propio, con sus propios agentes en sus propios segmentos y zonas. Con la gestión por un MSP, un técnico del MSP abre la
consola del cliente desde la consola del MSP y trabaja en ella: las mismas páginas, los mismos ajustes, las mismas listas,
tal como las ve el cliente, en la versión propia del cliente.

* **El maestro del cliente es la autoridad.** Decide qué puede hacer una petición remota, mantiene su propio registro de
  auditoría y puede cortar el enlace en cualquier momento.
* **El cliente se conecta hacia fuera.** El maestro del cliente marca a la dirección de ingesta del MSP. En el cliente no
  escucha nada, así que funciona detrás de NAT y cortafuegos.
* **No se gestiona nada hasta que un administrador del cliente lo diga.** Pega un código de enlace que le dio el MSP,
  compara la huella de la clave del MSP, elige un nivel y confirma con su contraseña.
* **Un cliente sin conexión no se puede cambiar.** El MSP sigue viendo el espejo de dispositivos y alertas (solo lectura),
  que un emparejamiento activa (4.10.0) o que envía `--report-to`. No se pone nada en cola.

## Para los clientes

![La página de gestión por un MSP de la consola de un cliente, enlazada con el nivel Lectura y escritura](../../docs/img/msp-management.png)

### Emparejamiento

**Con una invitación (4.4).** Su MSP le envía un **enlace** (o un código que empieza por `dml3.` o `dml2.`, o un
código QR del enlace) y le lee **cuatro palabras** por teléfono. Abra el enlace en su consola de DENIS (inicie sesión
antes si se le pide: el código se conserva para esta pestaña del navegador): llega a *Ajustes, MSP* con el código ya
puesto y muestra la página de consentimiento. **Escriba las cuatro palabras** que le leyó el MSP (la consola no
muestra ninguna), compruebe qué podrán hacer (la sugerencia del MSP viene rellenada, decide usted), escriba su
contraseña y pulse *Permitir «<nombre del MSP>»*. *Ahora no* olvida el código y no guarda nada. Las palabras son un
secreto aleatorio que el MSP creó para esta única invitación; no están en ningún código, enlace ni registro. El código
solo lleva un compromiso de ellas, así que su consola puede comprobar contra el código lo que usted escribió: un
código modificado por el camino (otra clave de MSP, otro enlace, otro compromiso) no puede coincidir con las palabras
que leyó el MSP auténtico, y un código filtrado no puede reclamarlo nadie que no las oyera (el MSP permite cinco
intentos erróneos y después revoca la invitación). El enlace funciona **una vez**, durante **24 horas**. Sin enlace:
*Inicio, tengo un código de mi MSP*, o pegue el código en *Ajustes, MSP*. El código está en el fragmento del enlace
(`#join=`), que ningún servidor, registro de proxy ni Referer ve nunca; la consola lo saca de la barra de direcciones
de inmediato. La invitación solo contiene un token de un solo uso: el token de retransmisión de su propia consola se
entrega cuando se usa la invitación, no antes, y una invitación usada, revocada o caducada no vale nada. Una frase que
no coincide (palabras erróneas, invitación caducada o usada) se detiene antes de que se guarde nada. Desde una
terminal: `DENIS_LINK_CODE=<code> denis msp-link connect --phrase "<the four words, typed>"` (sin `--phrase` solo
muestra de quién es el código y no guarda nada; para una invitación la huella sola no basta). Si la conexión se corta
justo en el momento en que la consola del MSP acepta la invitación, la invitación queda usada allí y su consola no ha
guardado nada: pida una nueva a su MSP.

**La página de consentimiento (4.10.0).** Una página, una confirmación, en este orden:

* **La dirección a la que este DENIS se conectará**, en grande (el host, la dirección completa debajo). Es lo único de un
  código que usted puede reconocer por sí mismo: el propio dominio de su MSP. **El nombre** que el remitente se ha puesto
  se muestra en pequeño y entre comillas: un código puede llevar cualquier nombre, así que el nombre no prueba nada.
* **Las cuatro palabras** que le dijo su MSP.
* **Lo que pueden hacer**: *Solo lectura*, *Lectura y escritura* o *Acceso completo*, con su sugerencia marcada, debajo la
  frase del nivel elegido y *Qué significa cada nivel* para los tres.
* La casilla del **espejo**, sin marcar (más abajo).
* *Más*: qué puede hacer el MSP con las reglas que envía, la huella larga, la versión del código y la caducidad.
* *Usted sigue al mando* (su registro de auditoría, Desconectar es un clic), su contraseña, *Permitir «<name>»* y
  *Ahora no*.

Este DENIS comprueba las palabras cuando pulsa *Permitir* (la comprobación necesita el servidor; una palabra errónea no
guarda ni envía nada, `words_mismatch`). Tras *Permitir*, la página dice lo que demostraron las palabras (*Las palabras
coinciden: esta invitación no ha cambiado, dirección incluida*, para un código `dml3.`) y se convierte en el bloque de
estado: el enlace, la conexión y la línea del espejo, que pasa de *iniciando* a *enviando* en menos de un minuto.

**Una CA privada del MSP (4.10.0).** Cuando la dirección de su MSP usa un certificado de su propia autoridad de
certificación, la invitación nombra esa CA (su SHA-256 y la dirección de la consola del MSP que la publica en
`/tls/ca.pem`). Después de que las palabras coincidan, este DENIS descarga allí el certificado, lo usa solo si su SHA-256
es exactamente el del código, confía en él para el emparejamiento y lo conserva con el enlace para cada conexión posterior y
para el espejo. Si no puede descargarse o no coincide, el emparejamiento se detiene con `msp_ca_unavailable` y no se
reclama nada: el mismo código vuelve a funcionar cuando su MSP lo haya arreglado. Antes de la 4.10.0 la CA no se conservaba,
así que un MSP con CA privada no se podía emparejar con una invitación. Cuando la reclamación no llega a pasar, el mensaje
nombra los motivos probables: el nombre no se resuelve desde su red, un cortafuegos o un certificado en el que este DENIS no
confía (entonces su MSP define su CA en *Direcciones para las invitaciones* y crea una invitación nueva).

**El espejo se activa con el emparejamiento (4.10.0).** La página de emparejamiento tiene la casilla *Guardar una
copia de la lista de dispositivos y de las alertas en el MSP (el espejo)*, sin marcar desde la 4.10.1. Si la marca, su
maestro envía sus dispositivos y alertas al MSP con el que se emparejó, por la misma dirección y con el mismo token
que guardó el emparejamiento: sin segundo token, sin archivo de entorno, sin opción de arranque y sin reinicio. La
primera copia (toda la lista de dispositivos tal como está y las alertas generadas **desde el momento en que se
emparejó**; las anteriores no se envían, su MSP las ve en su consola a través del enlace) sale en menos de un minuto.
El bloque de estado en *Ajustes, MSP* dice entonces *Espejo: enviando* con la hora de la última copia, o por qué no
envía (consulte [El estado del espejo](#el-estado-del-espejo)). Desde una terminal, el emparejamiento admite `--mirror
on|off` (la salida dice cuál; desde la 4.10.1 está desactivado de forma predeterminada, y una llamada a la API sin ese
campo también lo deja desactivado). La copia permanece en el MSP cuando este DENIS está sin conexión, y también tras
un Desconectar: ese es el sentido del espejo y la razón de que sea un consentimiento propio.

**Qué cubren las cuatro palabras (4.6.2).** Un código de invitación viene en dos versiones, y la consola muestra cuál en
*Código* antes de emparejar, y en *Emparejado con* después:

* **`dml3.`** (desde la 4.6.2): las cuatro palabras cubren **todo lo que hay en el código salvo su token de un solo uso**: la
  dirección a la que se conecta su maestro, la CA privada (su SHA-256 y dónde se publica), el nombre y la clave del MSP, el
  enlace y la caducidad y las sugerencias de la invitación. Si las palabras coinciden, la dirección es la que su MSP puso en
  el código; un código con algo de eso cambiado se rechaza con el código `words_mismatch`, como unas palabras mal escritas,
  y no se guarda ni se envía nada.
* **`dml2.`** (de la 4.4 a la 4.6.1, y para un cliente que el MSP marcó como que ejecuta un DENIS más antiguo): las cuatro
  palabras cubren la clave del MSP y el enlace, no la dirección. La consola le pide que compare la dirección con la que le
  lea su MSP.

El DENIS de su MSP crea un código `dml3.` salvo que su maestro comunicara un DENIS anterior a la 4.6.2 o que su MSP
pidiera `dml2.` (4.10.0; antes, un cliente cuya versión no se conocía recibía `dml2.`). Una vez que este maestro se ha
emparejado con un MSP mediante un código `dml3.`, un código más antiguo (`dml2.`, o un código de enlace `dml1.`) del
mismo MSP o para el mismo enlace se rechaza aquí (`code_downgrade`), también tras un Desconectar y tras emparejarse
con otro MSP (este maestro recuerda sus últimos 32 emparejamientos de este tipo), y la consola del MSP no le crea uno.
**Desde la 4.11.0 un DENIS solo se empareja con un código `dml3.`** (en la 4.10.1 eso valía para las instalaciones
nuevas): un código más antiguo se rechaza con `code_too_old`, en la consola y desde la terminal. Un enlace que se hizo
con uno de ellos sigue funcionando. **También desde la 4.11.0 ningún enlace nuevo va a una dirección `http://` sin
cifrar** (`msp_link_plain_http`, salvo a esta máquina), tampoco con `--allow-plain-http`; un enlace así más antiguo
sigue funcionando y Estado le pide emparejar de nuevo. Un DENIS anterior a la 4.6.2 no puede comprobar un código
`dml3.`: su consola dice que el código no
es válido (o, abierto como enlace, no lo recoge). Desde la 4.6.2, a un código de una versión más nueva de la que
conoce este DENIS se le responde con *Actualice DENIS para emparejar con este código* (`newer_code`).

**Con un código de enlace (`dml1.`; solo en un DENIS anterior a la 4.11.0 que se instaló antes de la 4.10.1).**

1. Su MSP le da un **código de enlace** (empieza por `dml1.`) y le dice su **huella de clave** por teléfono o en persona.
2. En su consola abra **Ajustes, MSP**, pegue el código y pulse *Comprobar el código*. La página muestra el nombre del MSP,
   su dirección y la huella de la clave **leída del código**.
3. Compare esa huella con la que le dijo el MSP. Si difieren, pare: puede que otra persona le haya enviado el código.
4. Elija el nivel (consulte más abajo) y qué puede hacer el MSP con las **reglas que envía** (*No permitido*, *Preguntarme*,
   el predeterminado, o *Aceptar las reglas nuevas enseguida; llegan desactivadas*; consulte
   [Enviar reglas a los clientes](#enviar-reglas-a-los-clientes)), marque que las huellas son idénticas, escriba su contraseña
   y pulse *Emparejar*.

La clave del MSP queda fijada. A partir de entonces toda petición debe ir firmada con ella. El token de retransmisión que va
dentro del código se guarda sellado con la clave secreta de esta instalación y no vuelve a mostrarse.

Desde una terminal, sin la consola: `DENIS_LINK_CODE=<code> denis msp-link connect` imprime la huella y no guarda nada;
ejecútelo de nuevo con `--fingerprint "<what you compared>"` para emparejar (`--level read|configure|full`,
`--rule-push off|ask|accept`, `--replace` para volver a emparejar). Un maestro en marcha recoge el enlace en diez segundos
(un enlace emparejado en la consola, de inmediato).

Un enlace nuevo empieza en **Lectura y escritura** (`configure`). Las casillas de aplicación empiezan **sin marcar**. La
coaprobación empieza **desactivada**.

### Niveles

Usted elige qué puede hacer el MSP. El rol que el MSP da a un técnico en su lado solo puede restringirlo, nunca ampliarlo.

| Nivel | Qué puede hacer el MSP |
| --- | --- |
| Desactivado | Nada. El espejo de dispositivos y alertas (impulsado por el enlace, 4.10.0, o iniciado con `--report-to`) también se detiene mientras el nivel está Desactivado (4.6.2), y lo que ocurre mientras está Desactivado no se envía nunca después. |
| Solo lectura | Ver todo lo que muestra la consola, salvo las cuentas, los tokens de API y de agente y la política de inicio de sesión (4.10.1). Opcionalmente, solo algunos de sus sitios remotos. |
| Lectura y escritura (`configure`) | Además, ver las cuentas y los tokens (nunca un secreto) y cambiar reglas, políticas, zonas, integraciones, alertas, incidentes, informes, retención, canales de notificación, los ajustes de sus sitios y el modo de actualización de sus agentes. Los secretos pueden escribirse pero nunca leerse. |
| Acceso completo | Además, gestionar usuarios que no son administradores, **crear administradores**, emitir tokens de agente, **reiniciar y actualizar este maestro**, **leer, guardar y eliminar los [archivos de configuración](config-files.md) guardados de sus equipos, con las contraseñas que contienen** (4.11.0), y, solo para las acciones que usted marque, la aplicación. Cada una de ellas necesita una prueba de segundo factor en el MSP de los últimos 10 minutos. |

Las **casillas de aplicación** (bloquear dispositivo, bloquear flujo, cuarentena, apagar puerto de switch, terminar
sesiones) existen solo en Acceso completo y están desactivadas hasta que las marque. Un MSP con una casilla marcada
puede cortar dispositivos y tráfico de su red. Cada acción necesita además un conector configurado en Ajustes,
Política de respuesta. Solo puede marcar las acciones que su propia cuenta puede ejecutar (4.10.1,
`enforce_right_required`); una casilla ya marcada puede quedarse, y desmarcar no necesita nada. **Límite por sitios**
(solo en Solo lectura): marque los sitios que el MSP puede ver; el propio sitio del maestro queda oculto mientras haya
un límite.

Bajar el nivel, no marcar nada, añadir un límite por sitios o bloquear a un técnico tiene efecto inmediato y no necesita
contraseña. **Todo lo que dé más al MSP pide la contraseña de su administrador en la misma petición.**

### Lo que un MSP nunca puede hacer

De forma remota, en cualquier nivel (la petición se rechaza antes de ejecutarse, envíe lo que envíe el MSP):

1. Leer o cambiar el propio enlace: el nivel, las casillas, el límite por sitios, los técnicos bloqueados, el
   emparejamiento, la clave del MSP.
2. Leer o cambiar el registro de auditoría, acortar su retención o cambiar adónde se envía.
3. Cambiar, desactivar o eliminar a sus propios administradores, o restablecer sus contraseñas, segundos factores, claves de
   acceso o sesiones. (Crear un administrador nuevo está permitido en Acceso completo, se anuncia claramente y puede esperar
   su aprobación.)
4. Iniciar sesión como uno de sus usuarios, quitar o configurar la aplicación de autenticación o las claves de acceso
   de nadie, o crear tokens de API. Una cuenta que el MSP crea en Acceso completo, o cuya contraseña temporal
   restableció, pertenece al MSP solo mientras el MSP esté conectado con Acceso completo: se **desactiva** (no se
   elimina) y sus sesiones terminan en el momento en que usted pulsa Desconectar, desvincula el MSP o baja el nivel, y
   aparece en Ajustes, MSP con «Volver a activar» (pide su contraseña). Hay un caso en el que sigue activa: cuando es
   el último administrador activo de la instalación, porque DENIS nunca le deja fuera de su propia consola.
   Desconectar, el cambio de nivel y `denis msp-link off` lo dicen entonces (`code` `msp_made_not_all_off`, un aviso
   alto «Las cuentas creadas por el MSP siguen activas»); cree un administrador propio y DENIS desactiva la cuenta en
   cinco minutos. Una cuenta que usted ya había desactivado cuando terminó el enlace se deja como está, y volver a
   activarla en la página Usuarios es decisión suya. Desde la 4.6.2 una cuenta que el MSP vuelve a activar o a la que
   da un rol superior figura en la lista de la misma forma (*activada*, *rol elevado*), un nuevo restablecimiento o
   activación por el MSP hace que una cuenta de la lista vuelva a ser del MSP, y cuando uno de sus administradores
   activa una cuenta de la lista en la página Usuarios, es suya y sale de la lista. Desde la 4.10.1 una cuenta así no
   puede ampliar lo que puede hacer el MSP (el nivel, las casillas, el emparejamiento), aprobar las peticiones del MSP
   ni dar a otros cuentas, contraseñas o inicio de sesión único, tampoco cuando alguien inicia sesión con ella aquí
   (`403`, `code` `msp_made_account`). Si es el único administrador que tiene, asúmala en el servidor: `denis user
   enable NAME`. Recomendamos la [coaprobación](#coaprobación-cuatro-ojos) para cada cliente con Acceso completo.
5. Cambiar el inicio de sesión único o cualquier regla de inicio de sesión.
6. Cambiar el certificado TLS, las direcciones de escucha, los hosts permitidos, la dirección pública o las interfaces de
   captura.
7. Descargar, cargar o restaurar copias de seguridad, exportar un inquilino, borrar datos o cambiar el modo de
   demostración. Puede aumentar cuántas copias se conservan, pero nunca reducirlo (reducirlo elimina de inmediato las más
   antiguas). Del mismo modo (4.6.2), puede alargar un periodo de retención (*Ajustes → Retención de datos*), nunca
   acortarlo: uno más corto elimina el historial más antiguo en la siguiente limpieza (`403`, `code`
   `msp_retention_shorter`).
8. Dar a DENIS una forma de cambiar un switch, o quitársela (4.6.2): añadir, cambiar o borrar la comunidad de escritura o el
   usuario de escritura SNMPv3 de un switch, eliminar un switch que tenga uno, o darle otra dirección, se rechaza en todos
   los niveles (`403`, `code` `msp_switch_write`). Su administrador confirma «DENIS ya no puede deshacer sus propios
   bloqueos en este switch»; el MSP nunca. El MSP puede seguir añadiendo switches que DENIS solo lee y editar sus demás
   ajustes. La VLAN de cuarentena de un switch y su marca de «probado» forman parte de la cuarentena (4.10.1):
   cambiarlas necesita Full con la casilla *cuarentena* y un segundo factor reciente (`403`, `code` `msp_enforce`, o `401`,
   `code` `msp_stepup_required`).
9. Leer secretos almacenados, o mover un secreto entre instalaciones. (Un [archivo de configuración](config-files.md)
   guardado no está en esta lista: con Acceso completo el MSP puede descargarlo, con todas las contraseñas que
   contiene.) Eso incluye apuntar una integración a otra dirección
   conservando su clave guardada: la dirección local del proveedor de IA y la dirección de un conector deben enviarse de
   nuevo con todas las credenciales, o lo hace un administrador de aquí.
10. Cambiar adónde envía este maestro sus datos (`--report-to`, `--backup-upstream`) o, desde la 4.10.1, a quién se
    envían por correo los informes programados (`403`, `code` `msp_report_recipients`). Los informes programados
    tampoco se envían por un canal de correo que el MSP haya añadido o redirigido. Mire una vez los destinatarios que
    tiene ahora (*Informes*): la lista puede ser anterior a esta regla.
11. Cualquier cosa que se sirva a alguien sin sesión (enlaces de informes compartidos, enlaces de aprobación por teléfono) y
    las páginas de operador.
12. Cualquier cosa que a su vez se reenviaría por otro canal de gestión (un solo salto).
13. Preguntar a un dispositivo de su red qué es (Red → Equipos → **Añadir equipo** → *Averiguar*, nuevo en la 4.3). Esa
    petición sale de su red y va a la dirección de un dispositivo, así que solo la hace uno de sus propios administradores,
    nunca de forma remota y nunca con un token de API.

14. Retirar las reglas que envió. (Su elección sobre qué reglas puede enviar es suya, pero un técnico con rol de
    administrador, a través de un enlace en *Lectura y escritura* o superior, puede rechazar una oferta y cambiar esa elección, con un segundo factor reciente para una más permisiva, y
    queda en su registro de auditoría; desde la 4.10.1 solo puede cambiarla mientras usted no tenga una cuenta de administrador propia activa; mantenga el enlace en *Solo lectura* para que todas las decisiones sigan en manos de
    su propia gente. Consulte [Enviar reglas a los clientes](#enviar-reglas-a-los-clientes).)

15. Cambiar su ventana de servicio o su lista de técnicos que pueden pedir tareas del equipo, activar «Cuidar del equipo» o
    su reinicio automático, cambiar la dirección de gestión o apagar el ordenador (4.8.0; consulte
    [Tareas del equipo desde el MSP](#tareas-del-equipo-desde-el-msp)).

Todo esto se queda con usted para que siempre pueda ver lo que ha pasado, quitar el acceso y recuperarse.

### Tareas del equipo desde el MSP

Desde la 4.8.0, DENIS puede cuidar el ordenador en el que se ejecuta mediante el asistente del equipo
([Cuidar del equipo](host-care.md), Experimental, desactivado de forma predeterminada). Su MSP puede pedir
algunas de esas tareas (instalar actualizaciones de seguridad del sistema operativo, reiniciar el servicio DENIS o el
ordenador, las CPU que puede usar DENIS) solo cuando se cumplen **las cuatro** condiciones:

1. el enlace está en **Acceso completo**;
2. el técnico está en **su lista** para este ordenador, para el enlace **actual** (una lista hecha para un enlace anterior
   cuenta como nadie, así que desvincular o vincular de nuevo no requiere limpieza);
3. el técnico confirmó su segundo factor en los últimos 10 minutos (como para toda petición de la clase Admin; con la
   coaprobación activada, espera su aprobación como de costumbre);
4. su **ventana de servicio** está abierta ahora: días de la semana y horas en la hora propia de este ordenador, por ejemplo
   de lunes a viernes de 22:00 a 04:00 (una ventana que pasa de medianoche pertenece al día en que empieza; un cambio al
   horario de verano o desde él se trata como en la ventana de actualización). **Sin ventana significa nunca.**

Defina ambas cosas en **Ajustes → Este equipo → Quién puede solicitar a través de un MSP → Cambiar…**, solo en su propia
consola (con su contraseña). A un técnico se le conoce por el número que le da el MSP; el editor ofrece los números y los
nombres que vio su registro de auditoría. Cada cambio se audita (`host.service_window`, `host.msp_operators`) con el valor
anterior y posterior. El MSP puede leer la ventana y la lista (para saber cuándo pedir) pero nunca cambiarlas, y nunca
cambia el interruptor «Cuidar del equipo», el reinicio automático, la dirección de gestión ni apaga el ordenador. Fuera de la
ventana, el técnico ve las tareas y las listas, en solo lectura, con la frase «Fuera de la ventana de servicio del cliente».

### Enviar reglas a los clientes

Un MSP puede enviar **un archivo de reglas** (`denis.rules/1`, el archivo que crea *Exportar reglas*) a varios de sus
clientes. El MSP solo envía; **toda decisión es del cliente** (la única excepción es un cliente sin administrador propio:
consulte más abajo).

![La página Reglas del cliente: una oferta del MSP que espera una decisión, y reglas que entregó el MSP, marcadas como gestionadas por el MSP](../../docs/img/rule-managed.png)

**Qué decide el cliente** (Ajustes, MSP, *Reglas de su MSP*). La elección se hace **cuando se crea el enlace**: el diálogo de
emparejamiento (y `denis msp-link connect --rule-push off|ask|accept`) ofrece una elección, y para un cliente emparejado con un
MSP el valor predeterminado es *Preguntarme*. Después la cambia un administrador que ha iniciado sesión en la consola del
cliente, o un técnico del MSP (consulte más abajo):

| Elección | Qué ocurre |
| --- | --- |
| *No permitido* | Se rechaza el envío, incluso como comprobación. No se guarda nada. |
| *Preguntarme* | El envío espera como una **oferta**. Un administrador la abre en la página Reglas, ve el plan de la importación (nuevas, ya presentes, distintas, en conflicto, rechazadas, cada una con su motivo), elige regla por regla y acepta, o rechaza. Toda regla aceptada llega desactivada. |
| *Aceptar las reglas nuevas enseguida; llegan desactivadas* | Las reglas nuevas se aceptan de inmediato y **llegan desactivadas**: el cliente activa cada una cuando esté listo. Una regla que **sustituiría** a otra, o está en conflicto, sigue esperando como oferta: nada se sustituye en silencio. |

* **Quién responde a una oferta.** A una oferta responde el cliente: **aceptar** corresponde al administrador propio del
  cliente que ha iniciado sesión en la consola del cliente. A través del enlace ningún técnico la acepta, sea cual sea su rol
  en el MSP (`403 accept_needs_customer`), como con las listas. Un técnico que tiene el rol de **administrador** en ese
  cliente, a través de un enlace en *Lectura y escritura* o *Acceso completo*, puede **rechazar** una oferta, y la auditoría
  nombra a `msp:<MSP>:<technician>` (`rules.push.offered`, `rules.push.declined`; una aceptación del administrador del cliente
  es `rules.push.accepted` y `rules.import`). El mismo técnico puede cambiar la elección anterior, y **hacerla más permisiva**
  (Preguntarme, o aceptar las reglas nuevas enseguida) requiere su segundo factor reciente de los últimos 10 minutos, igual
  que la contraseña para el propio administrador del cliente; una elección más prudente no necesita nada. Un técnico por
  debajo del rol de administrador, y un enlace por debajo de *Lectura y escritura*, no pueden hacer ninguna de las dos cosas.
  **Retirar una entrega** sigue siendo cosa de los propios administradores del cliente. Para que todas las decisiones sigan en
  manos de su propia gente, mantenga el enlace en *Solo lectura*: en *Lectura y escritura* un técnico administrador puede
  permitir que el MSP envíe reglas a un cliente.
  Desde la 4.10.1 solo puede hacerlo con un cliente sin cuenta de administrador propia activa: si la tiene, todo cambio de la
  elección por el enlace se rechaza (`403 customer_has_admin`), también uno más prudente.
* **Ampliar la elección pide la contraseña.** En la consola del cliente, cambiar *Reglas de su MSP* a una opción más
  permisiva (de *No permitido* a *Preguntarme* o a *Aceptar las reglas nuevas enseguida*, o de *Preguntarme* a *Aceptar las
  reglas nuevas enseguida*) pide la contraseña del administrador, como al subir el nivel de acceso; bajarla no pide nada.
* **Se avisa al MSP.** Los canales de notificación del MSP (a través de la bandeja de salida de entrega) reciben un aviso
  cuando un envío se **entrega**, se **ofrece** o se **rechaza**, y otro cuando el cliente **acepta**, **rechaza** o **retira**
  reglas: recuentos y nombres, nunca una regla. Las respuestas del cliente viajan con el siguiente sondeo del canal de gestión
  (segundos). Los administradores del cliente reciben un aviso (`msp_rules_offer`) cuando llega una oferta.
* **Su propio grupo.** Las reglas entregadas se muestran en un grupo **«Enviadas por <MSP>»** dentro de la tarjeta
  *Sus reglas* de la página Reglas, aparte de las del cliente, cada una marcada con quién la envió (el nombre del MSP
  del enlace fijado, nunca de una petición). El cliente puede activarlas y desactivarlas, verlas y eliminarlas, pero
  no editarlas en el sitio. **Retirar todas** retira una entrega: una regla que añadió se elimina, y una regla que solo actualizó recupera su versión
  anterior y queda activada o desactivada como está ahora (4.10.1; antes, una regla así también se eliminaba); se conserva el historial de revisiones
  de cada regla. Una regla entregada se ejecuta como cualquier regla.
* **Despliegue por fases.** Una regla entregada llega **desactivada** y nunca se activa sola.
* **Sin aplicación.** Una regla entregada nunca lleva una respuesta ni una acción de aplicación: un archivo que la tenga se
  rechaza.
* **Válida para todos los clientes.** Una regla que nombra un dispositivo o un sitio por número se rechaza (los números
  difieren en cada cliente); una zona se empareja por su **nombre** (la zona con ese nombre en el cliente; ninguna, o dos,
  es un rechazo). La consola del MSP lo comprueba antes de enviar nada a nadie; el cliente vuelve a comprobarlo con sus
  propias zonas y límites.
* **Roles.** El técnico necesita el rol de **administrador** en el cliente en el MSP (las rutas de reglas del cliente son del
  administrador) y el cliente debe haber concedido como mínimo *Lectura y escritura*. Un envío real necesita una prueba de
  segundo factor de los últimos 10 minutos; una comprobación necesita el factor y una prueba en la sesión. A un cliente cuyo
  maestro no está conectado se le responde *no conectado*: no se pone nada en cola.
* **Auditoría.** En el cliente, una importación enviada se escribe como `rules.import` por `msp:<MSP>:<technician>` (solo
  identificadores), una oferta aceptada por el administrador que la aceptó, con `push` y `managed_by`; las ofertas, los
  rechazos y los cambios de consentimiento son `rules.push.offered`, `rules.push.declined`, `rules.push.consent`. En el MSP,
  `msp.rules.push` por cliente, con un hash corto del archivo y nunca sus reglas.

En la página de operador del MSP, debajo de los clientes: **Enviar reglas a los clientes**: elija el archivo, los clientes y
una nota opcional, **Comprobar** (no se envía ni se cambia nada) y **Enviar**. **Enviar** está disponible solo tras una
**Comprobar** de exactamente el archivo, los clientes y la nota elegidos ahora; un cambio en cualquiera de ellos pide antes
una nueva Comprobar (4.5). La respuesta tiene una línea por cliente. Lo mismo desde la API:
`POST /api/operator/msp/rules/push` ([API](api.md)).

### Enviar listas de amenazas a los clientes

Nuevo en la 4.5. Un MSP puede enviar la **definición** de una lista de amenazas (consulte
[Listas de amenazas](threat-lists.md)) a clientes elegidos: de dónde procede (una dirección web, una colección
TAXII o un feed MISP), cómo se lee, qué hace una coincidencia, con qué frecuencia se descarga. La lista se convierte en una
**lista gestionada** en el cliente: el cliente la ve, marcada como *Enviada por <MSP>*, y no puede cambiar su origen. Vale la
misma regla que para las reglas: el MSP solo envía; **toda decisión es del cliente.**

* **El consentimiento es el de las reglas** (*Reglas de su MSP*: *No permitido*, *Preguntarme*,
  *Aceptar las nuevas enseguida*). *No permitido* rechaza un envío, incluso como comprobación. *Preguntarme* lo guarda como
  **oferta** en Ajustes, Datos, Fuentes de listas de amenazas, que un administrador del cliente acepta o rechaza (un
  técnico con rol de administrador solo puede rechazarla, exactamente como con las reglas, y queda en el registro de
  auditoría). Mientras el consentimiento sea *No permitido*, una oferta que todavía espera no se responde a través del enlace;
  un administrador del cliente sí puede. *Aceptar las nuevas enseguida* acepta de inmediato las listas **nuevas**
  (desactivadas); un cambio de una lista que el cliente ha **activado** espera también como oferta, igual que la sustitución
  de una regla, así que nada cambia en una lista en uso sin el cliente.
* **Llega desactivada.** No se descarga nada hasta que el cliente activa la lista. Una lista enviada nunca permite una
  dirección dentro de la red del cliente, nunca permite http sin cifrar y no puede configurarse para bloquear por sí sola: se
  pueden enviar *alertar* y *preparar un bloqueo para su aprobación*; el bloqueo automático (Experimental) es elección del
  propio cliente.
* **Ninguna credencial, jamás.** Una definición no tiene campo para una clave, un token o una contraseña, y una que tenga un
  campo que lo parezca se rechaza (`push_list_credential`) en la consola del MSP y de nuevo en el cliente. Una dirección web
  con consulta o fragmento también se rechaza, porque una clave en ella viajaría en claro (`push_list_url_query`). Las claves
  y los tokens van en la credencial, nunca en la dirección ni en la nota: la dirección y la nota de una definición se guardan
  tal como están, sin sellar. El cliente pone su propia credencial **a mano** en su página de Listas de amenazas; se sella en
  esa instalación, se envía solo a la dirección de la lista y nunca se muestra, se exporta, se incluye en un paquete de
  soporte ni se devuelve al MSP (al MSP solo se le dice si hay una). Cuando un envío posterior mueve la lista a **otro
  servidor**, se elimina la credencial que se había puesto para el antiguo y la lista se desactiva, para que una credencial
  introducida para un servidor no se envíe nunca a otro porque un MSP lo pidió.
* **Qué puede seguir haciendo el cliente:** activarla y desactivarla, poner o quitar la credencial, actualizarla, eliminarla.
  No cambiar la dirección, la acción ni el horario. Eliminar una lista es solo del cliente: no es accesible a través del
  enlace de gestión (el MSP retira sus propias listas por la clave).
* **Idempotente.** Enviar de nuevo la misma definición no cambia nada (`unchanged`); una modificada actualiza la lista en su
  sitio y conserva su interruptor, su credencial y sus entradas. Una lista se identifica por el MSP y la **clave** que le dio
  el MSP, nunca solo por el nombre: el envío de otro MSP con la misma clave se rechaza, y una lista que el cliente creó él
  mismo con el mismo nombre se rechaza (`push_list_name_taken`). Una entrega que mueve la lista a otro servidor se rechaza
  con `push_list_busy` mientras se está descargando esa lista (vuelva a enviarla más tarde).
* **Retirarla.** El MSP que envió una lista puede retirarla por su clave: la lista, sus entradas y su credencial sellada se
  eliminan en el cliente, y una oferta suya que aún espera (una clave que solo tiene una oferta retira la oferta) (también
  cuando el consentimiento se ha bajado entretanto, porque solo reduce lo que dio el MSP). Un envío posterior de la misma
  clave sustituye una oferta en espera. Una regla que nombraba la lista conserva su condición, que entonces nunca se cumple;
  el editor de reglas lo dice. Si el cliente elimina la lista él mismo, el registro de ella en el MSP desaparece con ella.
* **Inquilinos.** No se comparte nada entre clientes: un envío llega solo a los clientes nombrados en la petición (de 1 a 50,
  cada uno administrado por el técnico), y lo que escribe vive en las listas propias de esa instalación. El MSP no guarda
  ninguna entrada de un cliente.
* **La comparación se queda en el cliente.** El maestro del cliente compara y genera las alertas, que nombran la lista; el MSP
  las ve en la consola del cliente y a través de la retransmisión como cualquier alerta.
* **Auditoría.** En el cliente: `threat_list.managed.push` (por `msp:<MSP>:<technician>`: clave, id de lista, resultado),
  `.offered`, `.accepted`, `.declined`, `.revoke`, `.refused`. En el MSP: `msp.lists.push` y `msp.lists.revoke` por cliente,
  con la clave y un hash de la definición, nunca su dirección.
* **Roles.** Como con las reglas: el rol de administrador en el cliente en el MSP, un enlace en *Lectura y escritura* o
  superior, una prueba de segundo factor de los últimos 10 minutos para un envío y una retirada (una comprobación y *¿Qué
  tienen?* necesitan cualquier prueba en la sesión). A un cliente que no está conectado se le responde *no conectado*: no se
  pone nada en cola.

En la página de operador del MSP, debajo de *Enviar reglas a los clientes*: **Enviar una lista de amenazas a los clientes**:
describa la lista, elija los clientes, **Comprobar**, **Enviar**, **Retirar** o **¿Qué tienen?**. Desde la API:
`POST /api/operator/msp/lists/push`, `/revoke` y `/status` ([API](api.md)).

### Notificaciones

Los actos del MSP se anuncian de inmediato en todos los canales de notificación activos (el filtro por puntuación de
un canal no los oculta) y se escriben en el registro de auditoría como `msp.notified`: una cuenta creada, o una
contraseña restablecida, por el MSP; el nivel, las casillas o el límite por sitios cambiados (por cualquiera de las
partes); una petición que espera su aprobación; una petición de aplicación que se ha ejecutado (desde la 4.11.0 no un
plan, ni una petición que DENIS rechazó). Todos están en la
campana y en el registro de auditoría. El envío a los canales se limita a cinco por tipo cada diez minutos: los que
superan el límite van solo a la campana, agrupados en una fila cada diez minutos («repetido n veces»), y se cuentan en
el siguiente mensaje que se envíe. Una cuenta de administrador creada por el MSP siempre se envía. Desde la 4.10.1,
una cuenta que el MSP ascendió, activó o vinculó al inicio de sesión único se anuncia del mismo modo. Si el enlace se
corta mientras el MSP está creando una cuenta, la cuenta se desactiva en cuanto queda registrada.

La aplicación automática que un técnico activó para una política también termina con el enlace: se elimina cuando el MSP se
desconecta, se desvincula o se baja por debajo de Acceso completo, así que tiene que volver a activarla usted mismo.

**Canales de notificación que el MSP añadió o redirigió** (4.6.1). En Lectura y escritura un técnico puede añadir un canal de
notificación o cambiar uno; toda alerta y aviso va a un canal, así que un canal que el MSP **añadió**, o cuyo **destino**
cambió (la dirección, los destinatarios, la cuenta), se anuncia de inmediato y se envía («El MSP ha añadido o cambiado un
canal de notificación», `msp_channel_made`), y aparece en Ajustes, MSP. Se **desactiva** (no se elimina) cuando usted
desconecta o desvincula el MSP o baja el nivel a Solo lectura o Desactivado, con un aviso alto «Se han desactivado los
canales de notificación creados por el MSP» y la entrada de auditoría `msp.channels.disabled`; bajar de Acceso completo a
Lectura y escritura lo conserva. Vuélvalo a activar en Ajustes, Notificaciones (**Activar**): cualquier edición del canal por
uno de sus propios administradores lo hace suyo (`msp.channel.vouched`) y desde entonces permanece activo. La comprobación de
cinco minutos desactiva un canal así que siga activo mientras el nivel esté por debajo de Lectura y escritura. Un cambio
solo de su nombre, puntuación o texto no es un destino nuevo y no se registra. Si no se puede leer la lista, el canal que
acaba de añadir un técnico se desactiva de inmediato (`msp.channel.unrecorded`).

**Volver a emparejar** (4.6.2). Emparejarse con otro enlace (*sustituir*: otro MSP o una invitación nueva) termina primero el
enlace antiguo como hace Desconectar, con su entrada de auditoría `msp.disconnected`: las cuentas que creó el MSP antiguo se
desactivan y sus activaciones de aplicación automática se eliminan, así que nada de lo que creó o activó pasa al
consentimiento que da al enlace nuevo. Emparejar de nuevo el mismo enlace, o un enlace del mismo MSP (la misma dirección),
conserva los técnicos que usted bloqueó. Una regla que un técnico puso en automático actúa solo bajo el consentimiento del
propio MSP de ese técnico.

**Una parada a medias se repara** (4.6.1). El cambio de nivel, su entrada de auditoría (`msp.level.changed`,
`msp.disconnected`, `msp.unlinked`) y desactivar lo que creó el MSP son escrituras separadas. El nivel se escribe siempre
primero, así que el MSP pierde el acceso antes de que ocurra nada más, y el cambio queda registrado hasta que se hace cada
paso. Si DENIS se detiene a medias (un fallo, un reinicio, un error de base de datos), termina el cambio en el siguiente
arranque y vuelve a comprobarlo cada cinco minutos: una bajada de nivel, un Desconectar o un Desvincular se completa, una
subida que nunca se escribió se descarta, y el registro de auditoría recibe `msp.link_change.repaired` (una entrada de
auditoría escrita por la reparación lleva `"repaired": true`). Un cambio nuevo hecho antes de que se ejecute la reparación
termina antes el interrumpido. La misma comprobación desactiva toda cuenta creada por el MSP que siga activa mientras el
nivel está por debajo de Acceso completo, la haya dejado activa lo que sea. Si no se puede leer la lista de cuentas creadas
por el MSP, DENIS lo dice en lugar de mostrar una lista vacía (`made_users_unreadable` en `GET /api/msp-link`), nunca la
sobrescribe y desactiva de inmediato una cuenta nueva que crea el MSP (`msp.user.unrecorded`), porque no podría desactivarse
después. Esto está documentado y cubierto por pruebas; no se comprobó con una base de datos que falle en hardware real.

### Coaprobación («cuatro ojos»)

En *Aprobación por un administrador aquí* puede hacer que las **peticiones de aplicación y las peticiones para crear
un administrador** del MSP esperen hasta que uno de sus administradores las apruebe con su contraseña. A la petición
del MSP se le responde `202 awaiting approval`; la cola muestra quién pidió qué y hasta cuándo (10 minutos). Aprobar
ejecuta de nuevo la petición guardada a través de su consola, como el técnico del MSP, repitiendo cada comprobación
contra el nivel tal como está *ahora*. Denegar la descarta. Está desactivada de forma predeterminada; desactivarla
pide su contraseña. Una petición demasiado grande para guardarla hasta su aprobación se rechaza (`msp_hold_too_big`,
4.10.1), nunca se ejecuta sin ella.

### El estado del espejo

El espejo es la copia de su lista de dispositivos y alertas que se guarda en el MSP (`msp_relay`, los mismos datos que envía
`--report-to`). Desde la 4.10.0 lo impulsa el enlace de gestión. Antes de cada ciclo (60 segundos,
`--report-to-interval`), su maestro decide adónde envía:

1. **Iniciado con `--report-to`** y su token: allí, exactamente como antes. Se retiene mientras el enlace está desactivado o
   nombra otra dirección (`other_msp`, 4.7.0), y también mientras usted desactivó el espejo en la consola (el *Desactivado*
   de un administrador nunca lo anula una opción de arranque). Un límite por sitios no lo retiene (como antes de la 4.10.0;
   consulte más abajo).
2. **Si no, un enlace en Solo lectura o superior cuyo espejo está activado**: a la propia dirección del enlace, con el token y
   la CA que guardó el emparejamiento.
3. **Si no**, nada, y la página dice por qué.

*Ajustes, MSP* muestra una línea *Espejo* con *Activar el espejo* (su contraseña: da más al MSP) o *Desactivar el
espejo* (cualquier administrador, sin contraseña, el siguiente envío se detiene). Desde una terminal: `denis msp-link
mirror on|off`, y `denis msp-link status` imprime una línea del espejo (hasta donde una terminal puede saberlo: no
conoce las opciones de arranque del servicio ni su última copia). `GET /api/msp-link` tiene el objeto `mirror` con
`wanted`, `source` (`start_option` o `link`), `state`, `reason`, `address` (solo esquema, host y puerto),
`last_ok_at`, `last_try_at`, `last_devices`, `last_alerts`, `alerts_refused` (desde la 4.10.1: alertas que el MSP
respondió que no aceptó, normalmente porque no tiene el dispositivo), `error` y `choice` (`on`, `off`, `absent`); `PUT
/api/msp-link/mirror` admite `{on, password}`.

**Cuando el MSP no tiene sitio para un dispositivo (4.11.0).** El MSP nombra los dispositivos que no aceptó (un límite de
dispositivos o de sitios). El DENIS del cliente los ofrece de nuevo en cada ciclo y lee para ello su lista completa de
dispositivos. Sus alertas esperan hasta un día al dispositivo (el plazo vuelve a contar tras un reinicio) y después se
cuentan en `alerts_refused`; las alertas de otros dispositivos siguen adelante. Haga sitio en el MSP para que esto termine.

| `state` / `reason` | Qué significa |
| --- | --- |
| `off` / `mirror_off` | El espejo está desactivado para este enlace: se desactivó o nunca se activó. **Un enlace emparejado antes de la 4.10.0 no tiene elección** y la actualización no inicia un espejo por sí sola: actívelo si lo quiere. |
| `waiting` / `first_cycle` | Enviará en menos de un minuto. |
| `sending` | La última copia salió a las `last_ok_at`. |
| `held` / `disconnected`, `unlinked`, `unreadable` | El enlace está desactivado o se eliminó, o no se puede leer el enlace o el ajuste del espejo. |
| `held` / `other_msp` | `--report-to` nombra una dirección distinta de la del MSP emparejado. Quite `--report-to` del servicio y el enlace envía al MSP con el que está emparejado. |
| `held` / `site_limit` | Usted limitó el MSP a algunos sitios (nivel Solo lectura). El espejo los copiaría todos, así que el enlace no envía (falla en cerrado). Un espejo iniciado con `--report-to` no se retiene por un límite por sitios y envía todos los sitios, como antes de la 4.10.0. |
| `held` / `not_leader`, `process_disabled` | Este nodo no es el activo; la gestión por un MSP está desactivada para este programa (`--no-msp-management`). |
| `held` / `no_address`, `token_unreadable`, `plain_http` | El enlace no tiene una dirección utilizable; no se puede leer el token guardado (vuelva a emparejar); la dirección del MSP es `http://` hacia otro host (solo con `--report-to-allow-plain-http`). |
| `failing` / `refused_token` | El MSP respondió 401 o 403: puede que le haya eliminado o suspendido. |
| `failing` / `msp_unreachable`, `msp_error`, `local_error` | No se pudo contactar con el MSP, no aceptó la copia o este maestro no pudo prepararla. Lo vuelve a intentar en cada ciclo y no se pierde nada: lo que no se envió va con la siguiente copia. |

Desactivar el espejo funciona como el nivel Desactivado: lo que se genera mientras está desactivado no se envía nunca
después, tampoco cuando vuelve a activarse (empieza desde ese momento). Activarlo o desactivarlo escribe `msp.mirror.on` o
`msp.mirror.off` en el registro de auditoría (quién, el id del enlace), y `msp.paired` lleva `mirror`. A través del enlace del
MSP la elección no puede leerse ni cambiarse (*Lo que un MSP nunca puede hacer*, punto 1). **Estado** avisa cuando se quiere el
espejo pero está retenido por un problema (`other_msp`, `site_limit`, `unreadable`, `no_address`, `token_unreadable`,
`plain_http`) o falla durante 10 minutos; desactivado por elección, el enlace desactivado, otro nodo activo o
`--no-msp-management` no son ningún aviso.

**Pasar una instalación existente con `--report-to` al enlace.** Active el espejo en la consola, quite `--report-to` y el
archivo de entorno con su token del servicio, y reinicie una vez. Si el token entregado a mano tenía otro id de retransmisión
que el enlace, el MSP tiene entonces su sitio dos veces (la copia antigua deja de actualizarse): el MSP elimina el token
antiguo (`denis agent-token revoke`) y su sitio.

### Verlo y detenerlo

* Una **franja en cada página** dice *Gestionado por <MSP>*, el nivel y cuándo pidió algo el MSP por última vez, con *Ver lo
  que hicieron* y *Desconectar*. Un técnico que trabaja en su consola ve una franja que le nombra a él y al MSP.
* **Lo que hizo el MSP** enumera las entradas de auditoría que causó el MSP: sus cambios (`msp.request`, una por petición de
  escritura, con el mismo id de petición que las entradas propias del manejador, que llevan el usuario
  `msp:<MSP>:<technician>`), rechazos, técnicos bloqueados, aprobaciones, cambios de nivel y un resumen
  `msp.session.reads` por técnico cada cinco minutos con el número de lecturas (las lecturas se resumen, no se registran una a
  una).
* **Bloquear a este técnico** detiene las peticiones de un técnico. Los técnicos se identifican por el número que les da el
  MSP, y el propio MSP declara ese número: el bloqueo no puede detener a un MSP que mienta. Use Desconectar si no confía en
  él.
* **DESCONECTAR** (cualquier administrador, un clic, sin contraseña) pone el nivel en Desactivado. El canal se cae en
  segundos, la siguiente petición se rechaza. `denis msp-link off` hace lo mismo desde una terminal y funciona con la consola
  inaccesible. Volver a dar entrada al MSP requiere la contraseña de un administrador. Desde la 4.6.2, Desconectar,
  Desvincular y `denis msp-link off` también detienen el espejo de inmediato, sin reiniciar: un maestro iniciado con
  `--report-to` no envía dispositivos ni alertas al MSP desde el momento en que se registra el cambio (lee el enlace antes de
  cada envío), y la página MSP de la consola dice *No informa*. Volver a subir el nivel, o volver a emparejar tras un
  Desvincular (con el mismo MSP o con otro), reinicia el espejo **desde ese momento**: las alertas generadas y los cambios de
  dispositivos hechos mientras el enlace estaba desactivado no se envían nunca, tampoco más tarde. Esa parte se pierde para
  el MSP por diseño: desactivar el enlace significa que al MSP no se le cuenta lo ocurrido entretanto. La copia completa
  periódica del registro (cada seis horas) envía entonces los dispositivos tal como estén en ese momento. Desde la 4.7.0, el
  primer cambio de dispositivo tras volver a activar el enlace empieza una nueva serie de revisiones del espejo
  ([Implementación](deployment.md#msp-dispositivos-y-alertas-en-vivo-desde-el-maestro-propio-de-un-cliente)), así que un MSP que no
  tiene copia de las anteriores tampoco pide todo el registro en ese momento. Un maestro que retransmite con `--report-to` y
  nunca se emparejó no se ve afectado. El estado del enlace (`GET /api/msp-link`) da `relay_held`: `disconnected`,
  `unlinked`, `unreadable` (no se puede leer el enlace, así que no se envía nada hasta que se pueda), `other_msp` (abajo,
  4.7.0), `mirror_off` o `site_limit` (4.10.0, [El estado del espejo](#el-estado-del-espejo)), o `null`.
* **El espejo va solo al MSP con el que está emparejado el enlace (4.7.0).** Un código de enlace lleva la dirección del MSP.
  Mientras el enlace está emparejado con un MSP en una dirección distinta de la que nombra `--report-to` (por ejemplo, tras un
  Desvincular y un emparejamiento con otro MSP, con `--report-to` nombrando todavía el antiguo), el maestro no envía
  dispositivos ni alertas a la dirección de `--report-to`: el registro dice una vez `MSP relay stopped (other_msp):
  --report-to names <address>, but this master is paired with the MSP at <address> (the address in its link code)`,
  `relay_held` es `other_msp` y `relay_addresses` da `{report_to, paired}`, y la página MSP de la consola dice *No informa* y
  nombra ambas direcciones. Las direcciones se comparan por esquema, host y puerto tal como están escritas
  (`https://msp.example` y `https://msp.example:443/` son la misma dirección; un nombre de host y su dirección IP no lo son,
  ni un nombre interno y uno público, ni dos puertos). **Al actualizar a la 4.7.0** esto también detiene un maestro que
  siempre ha retransmitido al mismo MSP con una escritura distinta de la del código de enlace (por ejemplo
  `--report-to https://10.8.0.1:9000` por una VPN frente a un código de enlace con `https://msp.example:9000`):
  `--report-to` debe usar la misma dirección que el enlace de emparejamiento. Para volver a retransmitir, inicie el maestro con
  `--report-to` puesto en la dirección del MSP emparejado exactamente como la nombran el registro y la consola, o emparéjese
  con el MSP que nombra `--report-to` (un código de enlace nuevo creado con `--url` puesto en la dirección a la que llega el
  cliente). Las alertas generadas entretanto se conservan: se envían al MSP emparejado cuando `--report-to` lo nombre (un
  emparejamiento con el otro MSP, en cambio, empieza desde ese momento, como todo emparejamiento tras un Desconectar o un
  Desvincular). Un enlace emparejado sin dirección (la dirección es la propia `--report-to`) no se compara. Documentado y
  comprobado con pruebas contra un MSP simulado en loopback.
* **Desvincular** olvida por completo al MSP (su clave, el token guardado, la lista de bloqueados) y las ofertas de reglas que
  envió y que nadie respondió. Emparejarse con otro enlace hace lo mismo con las ofertas del enlace antiguo: una oferta solo se
  muestra y se acepta bajo el enlace que la envió.
* `denis run --no-msp-management` (o `DENIS_NO_MSP_MANAGEMENT=1`) desactiva toda la función para el proceso diga lo que diga
  la consola: este maestro nunca se conecta hacia fuera para ello (también se rechaza la vinculación), y una consola que sea de un MSP nunca sirve a clientes.
* **Estado** avisa cuando hay un enlace activo pero este nodo no es el nodo activo de su par, o cuando este maestro no ha
  llegado al MSP desde hace 10 minutos.

### Alta disponibilidad

Solo el líder de un par marca al MSP y responde a sus peticiones; el nodo en espera nunca. Una petición en vuelo durante una
conmutación falla y el técnico la reintenta. Un cliente rechaza una petición firmada antes de que él arrancara (la
comprobación de repetición); un reloj que se retrasa después del arranque (una máquina sin reloj de tiempo real cuya hora se
corrigió tarde) ya no hace que rechace peticiones recientes durante la magnitud de la corrección. Desde la 4.7.0, toda
petición de cambio (cualquier cosa que no sea una lectura) que un cliente aceptó deja un recibo en su base de datos, que
comparten los dos nodos de un par: la misma petición no se ejecuta por segunda vez tras un reinicio o después de que asumiera
el otro nodo. A una petición cuyo recibo no puede escribirse se le responde `503 msp_receipt_unavailable` y no se cambia nada;
el técnico lo intenta de nuevo.

Un recibo demuestra que una petición fue **aceptada**, no que su cambio se **hizo**: se escribe antes de ejecutar la
petición, y una parada entre ambas cosas (o justo después del cambio) no deja constancia del resultado. Por eso, a la
repetición de una petición aceptada se le responde `401` con `code: msp_frame_already_accepted` y `result: unknown`, no
ejecuta nada, y la frase le dice al técnico que lea el valor actual en el cliente y, si el cambio sigue siendo necesario, que
envíe una petición nueva (una petición nueva tiene su propio número, así que se ejecuta). Todo recibo, viejo o nuevo,
significa «resultado desconocido»; un recibo no lleva resultado.

**Emparejamiento.** Una invitación se consume en cuanto el MSP la acepta: si la respuesta se pierde por el camino, o el enlace
no puede guardarse después, el emparejamiento lo dice y usted necesita una invitación nueva del MSP.

### Licencias

Un maestro enlazado a un MSP no necesita licencia propia mientras la licencia del MSP sea válida: Ajustes, Licencia muestra
**Licenciado a través de <MSP>**. Cada 15 minutos (y también cuando el nivel está Desactivado) su maestro envía al MSP un
número, cuántos dispositivos estuvieron activos en los últimos 30 días, y recibe de vuelta una declaración firmada de que está
cubierto. No se envía nada sobre sus dispositivos. Si no se puede contactar con el MSP, la declaración vale 14 días. Después, o
cuando desvincula, o cuando el MSP termina la cobertura, la consola pasa a ser una edición Community con una prueba de 30 días
(la lista de dispositivos no se acorta durante ella, una franja cuenta los días), tras la cual la lista se limita a 100; la
detección continúa y sus datos se conservan. Si tiene una licencia propia, se usa y el MSP no cuenta sus dispositivos.
Detalles: [Licencias](licensing.md#clientes-de-un-msp-cubiertos-por-la-licencia-del-msp).

## Para los MSP

### Qué necesita

* El oyente de ingesta de su maestro (`--ingest-listen`) accesible para sus clientes por **HTTPS** (un cliente puede usar
  `http://` sin cifrar solo con `--report-to-allow-plain-http`, para pruebas y túneles de confianza). El código de enlace lleva
  su dirección.
* `--public-url https://denis.msp.example`: la dirección de su propia consola, y aquello a lo que se vinculan las claves de
  acceso.
* Un **dominio de portal** con un certificado comodín y un registro DNS comodín, una dirección por cliente
  (`acme.portal.example`), que apunte al oyente de su consola. Consulte la sección siguiente.
* Operadores (técnicos) con un **segundo factor** (una aplicación de autenticación o una clave de acceso) para **todo**
  operador que abre un cliente, incluidos los de solo visualización: abrir un cliente y cada petición posterior necesitan un
  factor registrado y una prueba en la sesión actual. Créelos en *Ajustes, MSP, Técnicos* (4.10.0, consulte más abajo) o con
  `denis operator add`.

### Configurar este DENIS como MSP (4.10.0)

*Ajustes, MSP* empieza con una lista de comprobación de lo que necesita un MSP, en orden, cada línea *Hecha*, *Pendiente*,
*Requiere atención* o *DENIS no puede saberlo*, con una frase que dice qué hacer: la gestión remota activada, el almacén de
control guardado en disco, un segundo paso en su propia cuenta, la dirección a la que se conectan los clientes (el oyente de
ingesta: se guarda en *Ajustes, Captura* y se aplica en el siguiente arranque; «guardada pero aún no escucha» significa que hay
un reinicio pendiente), que no comparte el puerto de la consola, la dirección de esta consola (`--public-url`), los nombres y
la fecha de fin del certificado que presenta el propio DENIS (comparados con la dirección de la consola y el dominio del
portal), la dirección que se pone en las invitaciones, el dominio del portal (un dominio compartido con la consola nunca se
muestra como hecho: funciona y es menos seguro), la clave de firma y un técnico con un segundo paso. `--public-url` y
`--no-msp-management` son opciones de arranque: DENIS dice la línea que hay que poner y no puede reiniciarse solo con otras
opciones. Detrás de un proxy inverso, DENIS no presenta el certificado, así que dice que no puede saberlo.

*Probar ahora* comprueba desde este servidor la dirección de las invitaciones y la dirección de la consola: resuelve el nombre
y, solo cuando el nombre apunta a una dirección de este ordenador, abre una conexión TLS con él y no envía nada más. Cuando el
certificado que responde es el que sirve el propio DENIS, la línea dice *alcanzada desde este servidor*; otro certificado (un
proxy delante) o un nombre que apunta a otra parte (un router, NAT) es *DENIS no puede saberlo*: DENIS no envía nada fuera de
este ordenador, así que pruebe desde la red de un cliente. Solo se prueban las direcciones guardadas. (Documentado a partir
del código: la autoprueba se ejecutó contra dos servidores de prueba locales, no contra una instalación real de MSP.)

No lo hace DENIS: el certificado, los nombres DNS, el cortafuegos y la instalación del servicio.

### Técnicos (4.10.0)

*Ajustes, MSP, Técnicos* es donde el administrador de consola de la instalación crea y cambia los técnicos del MSP, sin terminal
y sin reiniciar: añadir uno (se genera una contraseña y se muestra **una vez**), elegir qué clientes puede abrir y con qué rol,
desactivarlos o activarlos, darles una contraseña nueva, quitar sus segundos pasos (un teléfono perdido) y eliminarlos.
*Añadirme como técnico* rellena su propio nombre: la cuenta de técnico sigue siendo una identidad separada con su propia
contraseña y segundo paso, porque el registro de auditoría, la lista de bloqueo y la lista de tareas del equipo del cliente
nombran al técnico, nunca su cuenta de consola.

Quién puede hacerlo: un administrador de toda la instalación, con sesión iniciada en la consola propia de la instalación con su
propia cuenta (no un token de API, no un administrador de sitio, no un técnico trabajando en la consola, no la consola de otro
inquilino). Lo que necesita un cambio:

* Los cambios que **dan** algo (un técnico nuevo, un cliente añadido o un rol ampliado, activar, una contraseña nueva, quitar
  segundos pasos, eliminar) necesitan, en este orden: una aplicación de autenticación configurada en su propia cuenta, un
  código suyo introducido en esta sesión en los últimos 10 minutos (el diálogo *Confirme que es usted* lo pide cuando hace
  falta) y su contraseña en la misma petición. Una cuenta que inicia sesión con inicio de sesión único o solo con clave de
  acceso da un inicio de sesión de los últimos 10 minutos en lugar de la contraseña. Las claves de acceso todavía no pueden
  usarse para esta prueba: configure una aplicación de autenticación.
* Desde la 4.10.1 la aplicación de autenticación debe tener al menos un día para un cambio que da algo
  (`msp_admin_factor_too_new`): quien se ha apoderado de una sesión o de una contraseña no puede configurar una
  aplicación y usarla enseguida. El primer día, use `denis operator` en el host. Los cambios que quitan, borrar un
  técnico y quitar un cliente no esperan.
* Los cambios que **quitan** (desactivar, un cliente retirado o un rol reducido) no necesitan nada de eso: quitar nunca es más
  difícil que dar.
* La contraseña de un técnico se muestra solo por HTTPS o en el ordenador en el que se ejecuta DENIS, en una sola respuesta que
  los navegadores no guardan, y nunca en el registro de auditoría ni en una notificación. Un técnico nuevo **no** tiene rol en
  su propia consola salvo que elija uno en *Más*, y no puede abrir ningún cliente hasta que configure un segundo paso en la
  página de operador.
* Una contraseña nueva o unos segundos pasos quitados terminan de inmediato las sesiones del técnico. Desactivar le cierra la
  sesión de inmediato.
* El último técnico activo que administra esta instalación (el rol de administrador en *esta consola*, necesario para la lista
  de clientes de la página de operador) no se elimina: cree antes otro, o desactívelo. Esto protege solo de un descuido; no es
  una garantía (el rol puede quitarse antes, y siempre puede crear un técnico nuevo).
* Cada cambio se audita como `msp.technician.created`, `.access`, `.disabled`, `.enabled`, `.password_reset`,
  `.factors_reset` o `.deleted` con su nombre, y cada cambio que da se anuncia en todos los canales de notificación
  (`msp_technician_changed`), sean cuales sean los filtros del canal. También el acceso dado en la consola desde la página de un
  cliente o mientras se añade un cliente; quitar acceso, o reducirlo, no.

* Un MSP que quiera que el equipo siga siendo la única raíz de confianza inicia DENIS con `--no-msp-console-admin` (o
  `DENIS_NO_MSP_CONSOLE_ADMIN=1`): entonces se rechaza todo cambio en esta tarjeta (`msp_console_admin_off`), la lista todavía
  puede leerse, y Estado lo dice (como información, no como aviso: es elección del equipo). No se puede volver a activar desde
  la web. También rechaza los cambios de consola de los clientes (más abajo); la página de operador no se ve afectada.
* Lo que esto no puede garantizar: un administrador que todavía no tiene una aplicación de autenticación puede
  configurarla solo con la contraseña y crear técnicos un día después. Estado nombra a esos administradores mientras
  la instalación tenga técnicos (4.10.1), y DENIS anuncia en todos los canales de notificación la configuración o la
  desactivación de una aplicación de autenticación de cada administrador, así que la configuración por un extraño se
  ve enseguida. Configure su propia aplicación de autenticación justo después de instalar, y exija un segundo paso
  para los administradores en *Ajustes, Seguridad del inicio de sesión*. Desactivar su propia aplicación de
  autenticación necesita un código suyo o un código de recuperación (o una prueba de ella en esta sesión), nunca solo
  la contraseña, también en la página *Usuarios*; sin ninguno de los dos, la quita otro administrador, o la terminal
  (`denis user reset-mfa`). Una aplicación que este servidor ya no puede abrir (se perdió su clave) se desactiva con
  un código de recuperación, por otro administrador o desde la terminal. Quitar la aplicación de un administrador en
  la página *Usuarios*, y convertir en administrador a un usuario que tiene una aplicación, también se anuncian en
  todos los canales.
* Un técnico creado o al que se le da aquí una contraseña nueva debe elegir una contraseña propia en el primer inicio
  de sesión en la página de operador (4.10.0): hasta entonces, toda ruta de operador salvo iniciar sesión, cerrar
  sesión y cambiar la contraseña responde `operator_password_change_required`, y no se puede abrir nada (ningún
  cliente, ningún inquilino). Lo mismo vale desde la 4.10.1 para una contraseña de `denis operator add` y `denis
  operator reset-password`; a las cuentas creadas antes no se les pide. La lista *Técnicos* muestra quién todavía no
  lo ha hecho.

Un cambio hecho con `denis operator ...` mientras DENIS está en marcha se ve en la siguiente petición, sin reiniciar (4.9.0: el
almacén de control `control.db` se crea en el primer arranque).

### Dónde se sirven las consolas de los clientes: el dominio del portal

Una consola de cliente ejecuta páginas que sirve el propio maestro del cliente. Si ese maestro es tomado alguna vez, esas
páginas se ejecutan en el navegador de su técnico. Por eso DENIS recomienda servir las consolas de los clientes en un **dominio
separado** de su propia consola (`portal.example` junto a `denis.example`), con:

* un **certificado comodín** para `*.portal.example`. DENIS no obtiene certificados. O da a la consola un certificado cuyos
  nombres incluyan la dirección propia de la consola y `*.portal.example` (`--tls-cert` y `--tls-key`, o *Ajustes,
  Inicio de sesión y seguridad, Certificado HTTPS*; la CA local generada cubre solo los nombres propios de la
  consola), o termina TLS en un proxy inverso que tenga el
  certificado comodín y reenvíe la cabecera `Host` original (consulte
  [Implementación](deployment.md#acceder-a-la-interfaz-de-forma-segura-https-está-activado-de-forma-predeterminada));
* un **registro DNS comodín** `*.portal.example` que apunte a ese oyente;
* el dominio definido en la página de operador, *Dominio del portal*, o `denis msp portal --domain portal.example`.

Un MSP pequeño puede usar en su lugar el dominio de su propia consola. DENIS le pide entonces que reconozca el riesgo
(`denis msp portal --allow-same-domain`, o la casilla de la página de operador) y mantiene la protección que queda: cookies
`__Host-` solo para el host ligadas a la sesión del técnico, una política de contenido estricta y ninguna cookie compartida.
DENIS siempre rechaza una dirección de cliente igual a la dirección de su consola o situada bajo ella, y rechaza una en el
dominio registrable de su consola salvo que se haya marcado el reconocimiento (una heurística sin una lista de sufijos
públicos). Lo que ninguna cabecera puede impedir en un dominio compartido: una página hostil de un cliente puede poner una
cookie para el dominio padre compartido (cookie tossing). Desde la 4.10.0 la cookie de sesión de la consola y la cookie de
operador del propio técnico detrás de TLS son `__Host-denis_session` y `__Host-denis_operator`, que una cookie así no puede
poner, sustituir ni eclipsar (sobre HTTP sin cifrar conservan sus nombres antiguos y esta protección no se aplica;
[detalles](security.md#la-cookie-de-sesión-4100)). Un dominio separado sigue siendo la instalación más sólida: use uno
si puede.

### Añadir un cliente

**En la consola (4.4; 4.10.0: sin inicio de sesión de operador).** *Ajustes, MSP*, *Clientes del MSP*. Desde la 4.10.0 el
administrador de consola de la instalación lo hace directamente con la sesión de consola, con la misma prueba que para los
técnicos (una aplicación de autenticación en su propia cuenta, un código suyo en los últimos 10 minutos, su contraseña en la
misma petición; el diálogo *Confirme que es usted* pide lo que falte); el panel de inicio de sesión de operador ya no existe.
Se aplican las mismas reglas y las mismas acciones de auditoría que en la página de operador (`operator.msp.customer_add`,
`.invite`, `.invite_revoke`, `.member_set`, `.customer_update`, `.customer_remove`, `.defaults`, `.portal`, `.key_rotate`),
con su nombre de consola como actor y `"via": "console"` en el detalle; una invitación creada aquí registra
`console:<your name>` como quien la creó. Desde la consola también define quién puede abrir un cliente (*Técnicos*), lo
suspende o lo reanuda, lo quita (escribiendo el nombre), fija el dominio del portal y rota la clave de firma. El código de
enlace anterior, el envío de reglas y el envío de listas se quedan en la página de operador. `--no-msp-console-admin` también
rechaza estos cambios. Primero defina la dirección a la que se conectan sus clientes y, si su oyente de agentes usa una CA
privada, su SHA-256 y la dirección de esta consola, que publica el certificado en `/tls/ca.pem` (*Direcciones para las
invitaciones*; van en cada invitación). La consola del cliente descarga el certificado de esa dirección después de que
coincidan las cuatro palabras y lo usa solo si su SHA-256 es exactamente el de la invitación; el emparejamiento y toda conexión
posterior se comprueban entonces solo contra ese certificado. Después, *Añadir cliente*: el nombre, la dirección de la consola
propia del cliente (opcional: se usa solo para crear el enlace), el nivel de acceso que sugiere (*Solo lectura* de forma
predeterminada), lo que puede enviar como reglas y los técnicos que pueden abrir el cliente.

**El diálogo desde la 4.10.0.** *Añadir cliente* muestra tres campos: el **nombre** (el único que debe rellenar), el **acceso
que sugiere** (*Solo lectura*) y una **nota** solo para usted (nunca se envía al cliente; *Nota* en la fila la cambia). En
*Más*: la dirección de la consola del cliente (para un enlace en el que puedan hacer clic), la marca *Este cliente ejecuta un
DENIS anterior a la 4.6.2* (crea un código `dml2.`; sin ella el código es `dml3.`), los técnicos que pueden abrirlo (aquí no
se preselecciona a nadie; la lista dice entonces *Ningún técnico puede abrir aún este cliente*), las reglas que puede enviar, el
id del cliente, su dirección de portal y el id de retransmisión. La dirección a la que se conectan los clientes no está en el
diálogo: viene de *Direcciones para las invitaciones*. Cuando no hay ninguna guardada, *Añadir cliente* la pide primero,
rellenada con una sugerencia (el host de la dirección pública de esta consola y el puerto en el que DENIS escucha a los
clientes); compruebe el puerto cuando DENIS está detrás de NAT, guárdela una vez (la misma confirmación) y se abre el diálogo.
El resultado se muestra una vez: las **cuatro palabras** para leer al cliente por teléfono (no las envíe con el enlace; se
muestran solo ahora y no se guardan en ningún sitio, así que si se pierden cree una invitación nueva), el **enlace**, el
**código QR** y el código, válido **24 horas** y para **una sola vez**. Crear una invitación no cambia nada que ya funcione: un
cliente ya enlazado conserva su enlace hasta que se usa la invitación nueva (pide *sustituir*), y una invitación que nunca se
usa, caduca o se revoca deja todo como estaba. La tabla de clientes muestra la invitación de cada cliente (pendiente, caducada,
revocada), si está emparejado y cuándo se vio por última vez, el nivel que comunicó, su licencia (cubierto, propia, no
cubierto) y sus dispositivos activos (solo números). *Nueva invitación* revoca una pendiente y crea una nueva; *Revocar la
invitación* la termina de inmediato. La página de operador sigue funcionando como antes.

**Esperando al cliente (4.10.0).** La invitación permanece abierta en un panel: *1* el enlace (con *Copiar* y el código QR), *2*
las cuatro palabras para leer por teléfono, *3* la línea de espera, que pregunta cada 5 segundos mientras el panel está abierto
y la página visible: *Esperando al cliente, quedan 23 h. Palabras erróneas probadas: 0 de 5*. Cambia sola a *Emparejado a las
14:12 desde 203.0.113.7. Esperando su primera conexión*, luego *Emparejado a las 14:12 desde 203.0.113.7. Nivel elegido: Solo
lectura. Emparejado y conectado. Esperando los primeros dispositivos y alertas*, y deja de vigilar en *Emparejado. Llegan
dispositivos y alertas: última copia 14:13*. Termina con *Alguien probó palabras incorrectas cinco veces. Esta invitación ha
terminado: cree una nueva y envíe el enlace por otra vía*, o *La invitación caducó*. *Emparejado* proviene solo de los
registros propios del MSP (se usó la invitación y el DENIS del cliente se conectó después), nunca de lo que comunique el
cliente. Las cuatro palabras salen de la página cuando la invitación se reclama o termina y cuando se cierra el panel. La
dirección después de *desde* es la que vio el oyente de este DENIS como origen de la reclamación: detrás de un proxy inverso es
la del proxy, y nunca es prueba de quién se emparejó.

**Siempre un enlace, un mensaje preparado y una orden (4.10.0).** Cuando esta consola tiene una dirección https pública
(`--public-url`), cada invitación tiene además un enlace a la **página de unión** de esta consola,
`https://<your console>/join#<code>`; el panel lo muestra como el enlace cuando usted no dio ninguna dirección de la consola
propia del cliente, y el código QR lo contiene. El código está en la parte posterior a `#`, que un navegador no envía a ningún
servidor, ni siquiera al suyo. La página de unión no necesita inicio de sesión ni contiene datos de su instalación: muestra en
grande la dirección de su consola (el cliente ve *su* dominio en la barra de direcciones antes de hacer nada, que es la única
comprobación que ayuda contra una invitación falsa), *Copiar código* con los tres clics para pegarlo (Ajustes, gestión por un
MSP) y un campo *Dirección de su DENIS* que abre `https://<what they typed>/#join=<code>`. Nada más indica adónde va: ni parte
de la propia dirección de la página, ni consulta, ni cabecera, así que la página no puede enviar a nadie a otro sitio. La
página no hace ninguna petición (su política de contenido dice `connect-src 'none'` y `form-action 'none'`), no envía referrer y
no tiene scripts en línea; se sirve solo en su consola, nunca en la dirección de portal de un cliente, y el canal del MSP nunca
puede llamarla. *Copiar mensaje* copia un texto preparado para el administrador del cliente: qué hacer (abrir el enlace, o
pegar el código) y hasta cuándo; nunca contiene las cuatro palabras. Para un cliente que solo tiene una terminal, *Para un
cliente sin consola* contiene una orden,
`DENIS_LINK_CODE='<code>' denis msp-link connect --level read --phrase "<the four words>"`, con el nivel que usted sugirió; las
cuatro palabras no están en ella, el cliente las escribe en el lugar del marcador.

**Lo que dice la lista de clientes (4.10.0).** Una frase por cliente, solo a partir de sus propios registros (la invitación,
cuándo se conectó por última vez el cliente, cuándo llegaron por última vez sus dispositivos y alertas); la vista general la
lleva como `state`:

| `state` | Frase |
|---|---|
| `invitation_pending` | Esperando al cliente (quedan 23 h). Palabras erróneas probadas: 0 de 5. |
| `paired_not_connected` | Emparejado a las 14:12 desde 203.0.113.7. Esperando su primera conexión. |
| `waiting_first_data` | Emparejado y conectado. Esperando los primeros dispositivos y alertas (los primeros 3 minutos tras el emparejamiento). |
| `no_data` | Emparejado y conectado, pero no llegan dispositivos ni alertas. La consola del cliente indica por qué en Ajustes, gestión por un MSP (el espejo puede estar desactivado o limitado a algunos sitios). |
| `older_customer` | Emparejado y conectado. Sin dispositivos ni alertas: el cliente ejecuta un DENIS anterior a la 4.10.0, donde el espejo se configura a mano en su equipo (`--report-to`). |
| `receiving` | Emparejado. Llegan dispositivos y alertas: última copia 14:27. |
| `stale` | Conectado, pero los últimos dispositivos y alertas tienen más de 15 minutos. |
| `waiting_first_data`, `no_data`, `older_customer`, `receiving` o `stale`, sin conexión durante 10 minutos | Emparejado, pero sin conexión desde 14:27. Compruebe que el DENIS del cliente funciona y llega hasta usted. (4.10.1, en la consola; `state` conserva su valor, lo dicen `online` y `last_poll_at`) |
| `invitation_wrong_words`, `invitation_expired`, `invitation_revoked` | La invitación terminó (cinco palabras erróneas, caducó, revocada). |
| `suspended`, `not_paired` | Suspendido por usted; nunca invitado ni conectado. |

**Lo que dice el cliente (4.10.0).** Un cliente con 4.10.0 o posterior también dice en cada ronda de su conexión qué hace su
espejo (el estado y el motivo de sus propios Ajustes, gestión por un MSP: desactivado, esperando, enviando, retenido o con
fallos, con el motivo, como desactivado o limitado a algunos sitios). Cuando faltan o son antiguos los dispositivos y alertas
(`waiting_first_data`, `no_data`, `stale`), la frase lo añade, siempre etiquetado: *El cliente dice: espejo desactivado
(desactivado)*. Es solo informativo: nunca decide el estado, que viene de sus propios registros, y un cliente puede decir ahí
cualquier cosa. Se conserva en la memoria del programa en ejecución (el `customer_says` de la vista general), así que tras un
reinicio vuelve con la siguiente conexión del cliente; un cliente más antiguo no dice nada y un MSP más antiguo lo ignora.

Una fila cuyo cliente nadie puede abrir dice *Ningún técnico puede abrir aún este cliente*. Los 3 y 15 minutos son
mejores estimaciones. Desde una terminal: `denis msp customer list` tiene las columnas *INVITATION*, *MIRROR LAST* y *STATE*
(y *LAST POLL*, cuándo se conectó por última vez), y `denis msp customer status acme` imprime la frase con los registros que la
respaldan (cuándo y desde dónde se emparejó, último sondeo, última copia, versión, nota).

![Ajustes, Clientes del MSP: los clientes, su estado, el nivel que comunicaron y los dispositivos activos que informa cada uno](../../docs/img/msp-customers.png)

![El diálogo Añadir cliente](../../docs/img/msp-add-customer.png)

![La invitación, mostrada una vez: las cuatro palabras para leer por teléfono, el enlace y el código](../../docs/img/msp-invitation.png)

Desde una terminal, con el mismo efecto:

```
denis msp defaults set --ingest-url https://msp.example:9000 [--ca-sha256 <hex> --ca-url https://msp.example:8443]
denis msp defaults show
denis msp customer add acme --name "Acme" --host acme.portal.example
denis msp customer invite acme [--replace] [--address https://denis.acme.example:8443] [--code dml3|dml2]
denis msp customer list
denis msp customer status acme
```

`denis msp defaults set` (4.10.0) guarda las mismas tres *Direcciones para las invitaciones* que la consola, con las mismas
reglas (solo https, una CA privada necesita la dirección que la publica); `--url` y `--ca-sha256` de `customer add` y
`customer invite` todavía las sustituyen para una invitación.

**Nombres de portal (4.10.1).** Un nombre de portal que un cliente tuvo mientras estaba conectado nunca se da a otro
cliente, a un inquilino ni a su propia consola, tampoco después de quitar el cliente (`portal_name_used`): sus páginas
funcionaron con ese nombre en los navegadores de sus técnicos. El mismo cliente puede recuperar su propio nombre; un
cliente que se quita y se vuelve a añadir es uno nuevo y necesita un nombre nuevo. El nombre de un cliente que nunca
se conectó vuelve a estar libre.

`customer add` crea por sí solo una invitación desde la 4.11.0 (`--invite` se sigue aceptando y no cambia nada). Antes
imprimía el código de enlace `dml1.` anterior salvo que se diera `--invite`: un script que lee su salida encuentra
ahora un código `dml3.` y las cuatro palabras. Si el cliente ya retransmite con `--report-to` y usted reutiliza su id
de retransmisión, ese token se sustituye cuando el cliente acepta la invitación; dé en su lugar al enlace de gestión
un id propio (`--relay-id acme-link`) para que ambos sigan funcionando.

Ambas imprimen las cuatro palabras, la huella larga, el código (y un enlace cuando se indica `--address`).

**Qué código (4.6.2; 4.10.0).** Una invitación es un código `dml3.`, cuyas cuatro palabras cubren también la dirección que
contiene, así que no se le pide al cliente que la compare. Desde la 4.10.0 también es así cuando no se conoce la versión del
cliente (un cliente nuevo, o uno que nunca se conectó); antes, un cliente así recibía `dml2.`. Un cliente que comunicó un DENIS
anterior a la 4.6.2 recibe por sí solo un código `dml2.`; para un cliente nuevo del que sabe que ejecuta de la 4.4 a la 4.6.1,
marque *Este cliente ejecuta un DENIS anterior a la 4.6.2* (`--code dml2`): entonces léale también la dirección (la invitación
la muestra). Un DENIS más antiguo al que se le da un código `dml3.` dice que el código no es válido, o no lo recoge del enlace.
En la API, `code: "auto"` conserva su nombre; solo cambió su significado para una versión desconocida. Un código `dml2.` se
rechaza para un cliente que puede comprobar `dml3.` (`dml3_required`). La tabla de clientes muestra la versión de la última
invitación de cada cliente.

**El código anterior** es solo para un cliente con DENIS 4.10 o más antiguo: desde la 4.11.0 un cliente se empareja
con una invitación (`dml3.`) y rechaza este. En la página de operador (`/operator.html`), como administrador del
inquilino predeterminado con un segundo factor probado en los últimos 10 minutos: *Administrar a sus clientes, Añadir
un cliente* (la terminal solo crea invitaciones desde la 4.11.0). Muestra una vez el **código de enlace** y la
**huella de la clave**. Dé el código al administrador del cliente (contiene un secreto) y **léale la huella por
teléfono o en persona**: la compara antes de emparejarse. Este código no puede nombrar una CA privada: use para eso
una invitación (`dml2.` o `dml3.`). Si el cliente ya retransmite con `--report-to` y usted reutiliza su id de
retransmisión, no se crea un código nuevo (se conserva su token); dé en su lugar al enlace de gestión un id propio
(`acme-link`) para que la retransmisión y el canal conserven cada uno su token.

Después, dé a cada técnico un rol en el cliente (`denis msp customer grant alex acme editor`, o *Quién puede abrirlo* en la
página de operador): `viewer`, `editor` o `admin`. El rol solo restringe lo que concedió el cliente.

### Su licencia cubre a sus clientes

Toda licencia puede actuar como licencia de MSP; no hay una edición separada. Los maestros de sus clientes enlazados con usted
están cubiertos por su licencia (no necesitan una propia) y sus dispositivos activos se suman a su bolsa: sus propios
dispositivos activos, las cifras que comunican sus clientes cubiertos (solo números: ningún dato de dispositivos) y los de sus
inquilinos. La cifra de cada cliente está en la página de operador, en *Clientes*, con si está cubierto, tiene licencia propia
(entonces no está en su bolsa) o no está cubierto. El espejo de un cliente (`--report-to`) se cuenta como el mayor entre la
cifra comunicada y el recuento del propio espejo, y no forma parte de su propia lista. Por encima del tope, solo se acorta su
propia lista (nunca por debajo de 100 dispositivos); los clientes nunca se ven afectados. Un MSP en la edición Community no
puede cubrir clientes. Consulte [Licencias](licensing.md#clientes-de-un-msp-cubiertos-por-la-licencia-del-msp).

### Abrir un cliente

El técnico inicia sesión en su consola (`/operator.html`) con contraseña y segundo factor, ve los clientes que puede abrir
(estado en línea, versión, el último nivel que comunicó el cliente: solo informativo) y pulsa **Abrir**. DENIS entrega al
navegador una dirección de un solo uso en el host de portal del cliente (válida 60 segundos). Esa dirección muestra primero una
página que dice «Va a abrir al cliente como técnico» y espera un clic en el mismo navegador (así que un enlace enviado a un
colega, o una petición falsificada desde otro sitio, no inicia sesión a nadie). El clic pone una cookie `__Host-` y muestra la
consola del cliente. La franja nombra al técnico y al MSP.

Si el maestro del cliente no está conectado, el técnico ve una página que dice cuándo se conectó por última vez, con un enlace
a los dispositivos y alertas reflejados (solo lectura). No se pone nada en cola.

**Dos pestañas.** Una pestaña de la consola trabaja en el cliente para el que se abrió. Si el técnico elige otro
cliente en otra pestaña, la siguiente petición de la primera pestaña (también una lectura) se rechaza con `409
tenant_switched`: sus diálogos se cierran, su actualización se detiene y una franja ofrece recargarla en el cliente
ahora elegido. Nada de lo que aún tenía en pantalla llega al otro cliente. Cuando el técnico ya no trabaja en ningún
cliente (cerró sesión o volvió a la lista de clientes en otra pestaña, la sesión caducó, se le quitó el acceso), la
pestaña se rechaza con `409 tenant_not_open` y nunca se responde con los datos propios del MSP; una pestaña de la
consola propia del MSP se rechaza del mismo modo (`409 tenant_switched`) en cuanto se elige un cliente en otra
pestaña. (Un cliente que no envía el cliente de la pestaña, como un script, funciona como antes.)

### Verificación adicional

Las peticiones de las clases Admin y Enforce (usuarios, tokens, reinicio, actualización, aplicación, administradores nuevos)
necesitan una prueba de segundo factor de los últimos 10 minutos. Cuando está caducada, la consola del cliente muestra
*Confirme en la consola de su MSP* y abre la página de verificación adicional de su consola (`/operator.html#stepup=<customer>`)
en una ventana propia, donde se comprueba el código de la aplicación de autenticación o la clave de acceso. Por eso las claves
de acceso funcionan: la ceremonia se ejecuta en la dirección propia de su consola, nunca en una dirección de portal. La prueba
vive en memoria: un reinicio pide al técnico que vuelva a demostrarlo.

### Claves, suspensión, eliminación

* `denis msp key rotate` (o la página de operador) crea una nueva clave de firma. Los clientes la siguen solos en 7 días (la
  clave antigua firma un aviso para la nueva). `--revoke-old` elimina la clave antigua de inmediato: todos los clientes tienen
  que emparejarse de nuevo con un código nuevo. Úselo si la clave puede haberse filtrado.
* *Suspender* (`denis msp customer suspend acme`) detiene el canal del cliente y se niega a abrirlo. Desde la 4.10.0 también
  rechaza el espejo del cliente: `POST /api/v1/msp-sync` responde 403 con el código `customer_suspended`, y la consola del
  cliente dice *Espejo: con fallos. El MSP rechazó este DENIS*. Sus copias se vuelven a aceptar tras *Reanudar*. Un espejo
  enviado con un token de retransmisión que no es de ningún cliente remoto (`--report-to` sin emparejamiento) no se ve afectado.
  *Quitar* lo olvida y, con `--revoke-token`, también termina su espejo.
* Un técnico que perdió el teléfono: `denis operator reset-factors <name>`.

### Qué envía el MSP y qué vuelve

El método, la ruta y la consulta, cuatro cabeceras (`content-type`, `accept`, `accept-language`, `if-none-match`) y el
cuerpo, firmados con la clave de enlace del MSP junto con la identidad y el rol del técnico y la hora de su última
prueba de segundo factor. Las cookies del navegador y las cabeceras `Authorization` nunca cruzan. Lo que vuelve: el
estado, el cuerpo y como máximo seis cabeceras (`content-type`, `content-disposition`, `etag`, `cache-control`,
`content-language` y, desde la 4.7.0, `x-denis-next`, que nombra la siguiente página de una lista paginada como los
hallazgos del escáner). Se descartan `Set-Cookie`, las redirecciones y las cabeceras de seguridad propias del cliente;
el MSP añade las suyas (una política de contenido que permite a la página hablar solo con su propia dirección de
portal, sin marcos, sin referrer, `nosniff`, aislamiento del mismo origen; solo la página propia del portal que
pregunta antes de abrir un cliente da su dirección, al propio portal).

A un cambio que no obtiene respuesta del cliente en 30 segundos se le responde `504 customer_timeout` con
`may_have_committed: true` y «El cambio puede haberse ejecutado: compruébelo antes de volver a intentarlo»: puede
haberse ejecutado, y un reintento es una petición nueva que lo ejecuta de nuevo. A una petición cuyo manejador falla
en el cliente se le responde `500 customer_error`; el canal del cliente continúa. Cuando el cliente aceptó un cambio y
su respuesta nunca volvió (se cortó la conexión, o tardó más de lo que espera el MSP), la consola del MSP responde lo
mismo: el código del error, `may_have_committed: true` y `rid`, el id de petición que tienen los dos registros de
auditoría (4.10.1). Lo mismo vale para un envío de reglas o listas que no obtiene respuesta a tiempo.

Límites: 2 MiB de cuerpo de petición, 16 MiB de respuesta, 40 segundos por petición, 32 peticiones a la vez por
cliente. Por técnico y cliente: 20 peticiones por segundo sostenidas, 2 escrituras por segundo y una pausa de cinco
minutos tras 30 rechazos del cliente. En el cliente: 60 escrituras y 20 peticiones Admin o Enforce por minuto. Todo
cambio (`POST`, `PUT`, `PATCH`, `DELETE`) se escribe en el registro de auditoría del MSP con técnico, cliente, id de
petición y estado, nunca cuerpos ni cadenas de consulta. Una petición rechazada de un técnico con sesión iniciada se
escribe con su motivo, como máximo una vez por minuto por motivo y cliente (sin acceso, cliente suspendido, falta el
segundo paso, demasiadas peticiones, demasiado grande, un enlace de apertura usado o ajeno); una petición sin sesión
no nombra a nadie y no se escribe. Las lecturas se cuentan y se resumen cinco minutos después de la primera, y cuando
el técnico se va; un reinicio del DENIS del MSP pierde como máximo la cuenta de esos cinco minutos.

## Cómo se juzga una petición

Decide la consola propia del cliente, que vuelve a leer los ajustes del enlace en cada petición (no hay caché, así que el
interruptor de emergencia es la siguiente petición). En orden: el interruptor del proceso, el enlace y su nivel, los técnicos
bloqueados, la clase de la ruta (toda ruta tiene una; una que no la tiene se rechaza), el rol del técnico, la antigüedad de la
verificación adicional para Admin y Enforce, las casillas marcadas para Enforce, los límites de frecuencia, los administradores
intocables, la coaprobación. Después la petición pasa por los manejadores propios de la consola como el usuario
`msp:<MSP>:<technician>`, bajo cada comprobación a la que se somete un usuario local. Una petición remota nunca se trata como si
viniera de la máquina local.

## Lo que no es posible

* Una firma demuestra que el maestro del MSP afirmó la identidad de un técnico, no que una persona concreta estuviera al
  teclado. Su registro de auditoría demuestra que el MSP lo pidió.
* Un cliente sin conexión no se puede cambiar, y las peticiones no se ponen en cola.
* Las consolas de clientes no se anidan: un MSP no puede gestionar un cliente que a su vez es cliente remoto de un MSP, y no hay
  cadena de revendedores construida.
* Las cargas grandes (más de 2 MiB) se rechazan: hágalas en la consola propia del cliente. La única excepción, desde
  la 4.11.0 en ambos lados, es un [archivo de configuración](config-files.md) de hasta 8 MB (8 MiB), uno cada vez por
  cliente; hacia un cliente más antiguo se rechaza con `413` y el `code` `upload_needs_newer_customer`.
* Un MSP por cliente, y solo el inquilino predeterminado del cliente.
* Los asistentes de IA (MCP, Experimental) nunca pasan por el canal de gestión. El administrador propio del cliente activa MCP y
  crea el token del asistente en la consola del cliente; un asistente lee un cliente por conversación, con el token de ese
  cliente. Un técnico puede leer los ajustes de MCP, listar y comprobar los archivos de llamadas y desactivar MCP (nivel Admin),
  nunca activarlo ni exportar los archivos ([Asistentes de IA (MCP)](mcp.md)).
* El «Permitir la gestión» de un clic del diseño para un cliente que ya retransmite con `--report-to` no está construido: un
  cliente así se empareja con un código de enlace nuevo como cualquier otro.

## Versiones

El cliente sirve su propia consola y ejecuta su propia API, así que el MSP no necesita conocer las rutas del cliente: un MSP más
nuevo y un cliente 4.1 más antiguo (o al revés) simplemente funcionan. Solo el protocolo del canal tiene versiones (se entienden
esta y la anterior). Un cliente anterior a la 4.1 no tiene gestión y sigue retransmitiendo al espejo.

## Notas de seguridad

* **Nombres de portal** (4.10.1). Una consola servida en una dirección de portal no puede instalar un service worker,
  y al navegador se le dice que olvide lo que guardó la página cuando el técnico se va o termina la sesión. Dé a cada
  cliente un nombre de portal propio y no use el nombre de un cliente quitado para otro. La contraseña del MSP nunca
  se escribe en una dirección de portal.
* Desde la 4.10.1, la marca y el logotipo de un cliente, su licencia, los ajustes del sondeo de servicios y las
  actualizaciones de agentes son de la clase Admin: el enlace necesita el nivel Acceso completo para ellos.
* El número de peticiones que un enlace de gestión puede traer por minuto está limitado, desde la 4.10.1 también el de las de lectura (`429`, `code` `msp_rate_limited`).
* El canal lo inicia el cliente, lo firma el MSP (Ed25519) con una ventana de repetición de dos minutos, un conjunto de nonces,
  un hash del cuerpo y un id de enlace que debe coincidir. Una trama que falle en cualquiera de estos nunca se ejecuta. Una
  petición de cambio necesita además su recibo en la base de datos del cliente (se conserva una hora), así que se acepta una
  sola vez, también tras un reinicio y un cambio del nodo activo (el recibo demuestra la aceptación, no que se hiciera el
  cambio: consulte Alta disponibilidad).
* Toda ruta de la consola del cliente tiene una clase (Read, Configure, Admin, Enforce o Never); una prueba de completitud hace
  fallar la compilación cuando una ruta no tiene ninguna, y una ruta sin clase se rechaza en tiempo de ejecución.
* Los secretos sellados nunca salen del cliente: ninguna API los devuelve. Los [archivos de
  configuración](config-files.md) guardados sí salen cuando un técnico con Acceso completo descarga uno: cada descarga
  necesita un segundo factor de los últimos 10 minutos y consta en el registro de auditoría del cliente antes de que
  se envíe el archivo.
* Si el maestro del MSP es tomado, un atacante puede hacer, a cada cliente, lo que ese cliente permitió, mientras está en línea y
  dentro de los límites de frecuencia, y cada acto aparece en el registro de auditoría y en la franja de ese cliente. El cliente
  puede desconectar localmente y recuperarse, porque sus administradores, su política de inicio de sesión, su registro de
  auditoría y sus copias de seguridad no se pueden tocar de forma remota.
* Si el maestro de un cliente es tomado, puede mentir al MSP (siempre pudo) y servir páginas hostiles al técnico, lo que
  contienen el dominio de portal separado, las cookies `__Host-` y la política de contenido del proxy.

Consulte también [Seguridad](security.md#gestión-por-un-msp) e
[Implementación](deployment.md#msp-gestión-remota-del-maestro-propio-de-un-cliente).

## Órdenes

| Orden | Dónde | Qué |
| --- | --- | --- |
| `denis msp customer add\|list\|remove\|set-hosts\|suspend\|resume\|grant\|revoke` | MSP | Los clientes, sus direcciones y quién puede abrirlos |
| `denis msp key rotate [--revoke-old]` · `denis msp key show` | MSP | La clave de firma y la huella que comparan los clientes |
| `denis msp coverage [--set FILE \| --clear]` | MSP | El certificado del fabricante de que su licencia cubre a sus clientes ([Licencias](licensing.md#clientes-de-un-msp-cubiertos-por-la-licencia-del-msp), 4.10.1) |
| `denis msp portal [--domain D \| --clear] [--allow-same-domain \| --no-same-domain]` | MSP | Dónde se sirven las consolas de los clientes |
| `denis operator reset-factors <name>` | MSP | Quitar los segundos factores de un operador |
| `denis operator require-factor [on\|off]` | MSP | Pedir un segundo factor a cada operador, también en los inquilinos de esta instalación (4.10.1) |
| `denis msp-link connect\|off\|status` | cliente | Emparejar desde una terminal (`--mirror on\|off`, desactivado de forma predeterminada desde la 4.10.1), el interruptor de emergencia, el estado |
| `denis msp-link mirror on\|off` | cliente | El espejo de dispositivos y alertas en el MSP (4.10.0) |
| `denis run --no-msp-management` · `DENIS_NO_MSP_MANAGEMENT=1` | cualquiera | Desactivar la función para el proceso |

<!-- source-sha256: c8414c2dcee76c91b4121d03d2de85eea9993e332e715fcf0d68c07f0cabf5a8 -->
