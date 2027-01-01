# Cuidar del equipo (Experimental)

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/host-care.md).*

DENIS puede cuidar del equipo Linux en el que se ejecuta mediante un pequeño servicio aparte, el **asistente del host**.
El propio DENIS nunca se ejecuta como root y nunca obtiene el derecho de cambiar el equipo: solo puede pedir al asistente
del host, a través de un socket local, una de las operaciones de una lista fija. El asistente del host no ejecuta ningún
texto de orden, ningún intérprete de órdenes, ni nombre de unidad, ruta o nombre de paquete elegido por quien llama.

Esta página describe lo que la versión 4.8.0 pone en el disco, lo que DENIS mismo cuenta sobre el asistente del host y
las primeras operaciones: **las actualizaciones del sistema operativo** (mirar la lista, actualizar la lista de paquetes,
instalar las actualizaciones de seguridad marcadas; Ubuntu y Debian), **los reinicios** del servicio DENIS y del equipo,
**las CPU que DENIS puede usar**, el **reinicio automático con salvaguardas**, **quién puede solicitar desde un MSP**, **el
cambio de la dirección de gestión** con su camino de vuelta y **apagar el equipo**. Toda operación que cambia el equipo es
Experimental: desactivada de forma predeterminada y posible solo mientras el interruptor «Cuidar del equipo» está
activado. La consola las muestra en **Ajustes, Este equipo** (abajo); las respuestas están en la
[API](api.md).

## Qué pone el instalador en el disco

En una máquina con systemd (Ubuntu, Debian y otras distribuciones con systemd), `install.sh` de la versión 4.8.0 en
adelante escribe además:

| Ruta | Qué es |
|---|---|
| `/usr/local/libexec/denis/denis-host-helper` | una copia del programa recién verificado, propiedad de root (modo 755). Es independiente de `/usr/local/lib/denis/denis`, que pertenece al usuario del servicio DENIS para que DENIS pueda actualizarse a sí mismo; la actualización propia de DENIS nunca toca la copia del asistente del host. Volver a ejecutar `install.sh` la sustituye. |
| `/etc/systemd/system/denis-host-helper.socket` | el socket `/run/denis-host-helper/helper.sock`, propiedad de root, grupo `denis`, modo 0660 |
| `/etc/systemd/system/denis-host-helper.service` | el propio asistente del host, que solo arranca a través de su socket, como root, con su propia carpeta de estado `/var/lib/denis-host-helper` (modo 0700) |
| `/etc/systemd/system/denis-host-helper-revert.service` | (4.8.0 E8) la tercera vía de vuelta de un cambio de la dirección de gestión: en el siguiente arranque del equipo, antes de que arranque la red, restaura los ajustes de red antiguos mientras un cambio siga esperando. No hace nada salvo que exista `/var/lib/denis-host-helper/address/pending.json`; el asistente del host la habilita solo mientras espera un cambio |

Las unidades están **apagadas**: el instalador ni las habilita ni las arranca, y nada en DENIS lo hace. En OpenRC
(Alpine) y con `--no-service` no se escribe nada de esto.

## Activarlo y desactivarlo

Activarlo necesita root en el equipo, una sola orden y ningún reinicio de DENIS:

```
sudo systemctl enable --now denis-host-helper.socket
```

Desactivarlo:

```
sudo systemctl disable --now denis-host-helper.socket denis-host-helper.service
```

Un asistente del host activado responde con su versión, la lista de sus operaciones y la lista de sus trabajos; no cambia
nada hasta que «Cuidar del equipo» se activa en DENIS y una persona pide una operación con la contraseña.

## Quién puede usarlo

* El socket solo lo pueden abrir root y los miembros del grupo `denis` (modo 0660).
* En cada conexión, el asistente del host pregunta al núcleo quién llama y solo atiende al usuario del servicio DENIS (o
  a root) desde un proceso del servicio DENIS (`denis.service`). Cualquier otro se rechaza antes de leer la petición.
* Una petición ocupa como máximo 64 KiB, debe llegar en 10 segundos y se decodifica de forma estricta: una operación
  desconocida o un campo desconocido se rechazan, nunca se ignoran. Hay como máximo cuatro conexiones abiertas a la vez.
* El asistente del host nunca se fía de su entorno: toma solo el socket que le entrega systemd y comprueba que es el
  socket anterior.

## Trabajos

Toda operación que vaya a cambiar el equipo es un **trabajo** con un identificador duradero. El asistente del host
conserva su propio registro de los 200 trabajos más recientes en `/var/lib/denis-host-helper/jobs/` (un archivo por
trabajo, escrito entero o nada), para que DENIS pueda encontrar el resultado de un trabajo tras una conexión perdida o
después de que el propio DENIS se haya reiniciado. Volver a pedir con el mismo identificador de petición responde con el
trabajo ya creado; nunca inicia un segundo.

## Qué cuenta DENIS sobre él

DENIS observa el asistente del host sin ningún derecho propio: archivos que cualquier usuario puede leer y un `hello` a
través del socket. Lo hace cada 30 segundos mientras la página lo pide y cada 5 minutos en otro caso, y escribe una
entrada de auditoría (`host.helper.state`, de y a) cuando cambia el estado. No se le pide nada a la persona después de
ejecutar la orden: el estado cambia solo.

| Estado | Cómo lo sabe DENIS | Siguiente paso |
|---|---|---|
| `not_available` (motivo `not_linux`, `container` o `no_systemd`) | no es Linux; un contenedor (`/.dockerenv`, `/run/.containerenv`, el nombre de un contenedor en `/proc/1/cgroup`); sin systemd (OpenRC) | ninguno: no falta nada en DENIS |
| `not_installed` | no hay archivo de unidad en `/etc/systemd/system` ni en `/usr/lib/systemd/system` | ejecute otra vez el instalador como root; conserva los datos y los ajustes y pone el asistente del host en el disco, apagado |
| `installed_off` | hay un archivo de unidad; el socket no existe o nada escucha en él | `sudo systemctl enable --now denis-host-helper.socket` (así empieza toda instalación, no es un fallo) |
| `not_answering` (motivo `no_answer` o `bad_answer`) | el socket acepta, pero no hay respuesta válida a `hello` en 5 segundos, con 3 intentos | `systemctl status denis-host-helper.socket denis-host-helper.service` |
| `not_answering` (motivo `not_allowed` o `refused`) | el socket no deja entrar al usuario del servicio DENIS, o el asistente del host no acepta a quien llama | `id denis; ls -l /run/denis-host-helper/helper.sock`; volver a ejecutar el instalador reescribe las unidades |
| `running` | `hello` respondió con la versión del protocolo que habla DENIS | ninguno; un asistente del host más antiguo se muestra con lo que le falta, y el instalador lo actualiza. Desde la 4.10.1, un asistente del host anterior a este DENIS se señala como más antiguo también cuando lo ofrece todo: una actualización de DENIS no lo sustituye, así que lo que se corrigió en él desde entonces falta hasta que root ejecute de nuevo el instalador |
| `cannot_tell` | la propia comprobación falló (una carpeta de unidades que no se puede leer, un error inesperado) | la orden de estado; no se supone nada, y no se pide nada a un asistente del host del que DENIS no puede determinar el estado |

La orden solo se muestra a un administrador local de toda la instalación; a un operador de un MSP se le dice que tiene
que hacerlo alguien con root en el equipo del cliente.

DENIS nunca se fía de la respuesta del asistente del host tal como llega: una respuesta ocupa como máximo 64 KiB, debe
llegar dentro de su plazo, debe nombrar la petición a la que responde, y cada campo que DENIS lee se comprueba en su tipo,
su forma y su longitud. Un campo que añada un asistente del host más nuevo se ignora; cualquier otra cosa que no encaje
cuenta como «no responde».

## El interruptor «Cuidar del equipo»

Un único interruptor para toda la instalación (`host.care.lab`), desactivado salvo que un administrador de toda la
instalación lo active en la propia consola del cliente: el asistente del host debe responder, y se piden la frase escrita
`look after <host name>` y la contraseña. Desactivarlo necesita la contraseña, cancela todos los trabajos del equipo
planificados y apaga el reinicio automático (abajo) en el asistente del host. Ambas cosas se escriben en el registro de
auditoría (`host.gate`; el reinicio automático además `host.auto_restart.set` con el motivo `gate_off`). Cuando el
asistente del host no responde en ese momento, la respuesta lo dice (`auto_restart: still_on`), la consola avisa, y DENIS
vuelve a pedírselo al asistente del host en cada pasada mientras el interruptor esté apagado. Leer (el estado, los
trabajos del equipo) no necesita el interruptor; toda operación que cambia el equipo sí, y con el interruptor apagado el
reinicio automático también está apagado. Apagar el reinicio automático es una vía de vuelta y solo necesita la
contraseña, no el interruptor. Un MSP nunca puede cambiar el interruptor.

## Trabajos del equipo en DENIS

Además del registro propio del asistente del host, DENIS conserva una fila por cada trabajo del equipo (`host_jobs`), con
un número propio (`hj_` y 16 caracteres) con el que una persona encuentra el trabajo desde cualquier sesión, tras
cualquier conexión perdida o reinicio. DENIS escribe primero su fila y después pide. Un trabajo está `scheduled`, `sent`,
`running`, `succeeded`, `failed`, `refused`, `cancelled`, `waiting_confirmation` o `reverted`, y todo cambio se comprueba
contra una tabla fija de cambios permitidos, escrito en la misma transacción que su entrada de auditoría
(`host.job.requested`, `host.job.refused`, `host.job.started`, `host.job.ended`).

**No se puede determinar.** Cuando DENIS envió una petición y perdió la respuesta (una conexión perdida, el propio
DENIS reiniciado), el trabajo es `unknown`: ni está hecho ni ha fallado. Al arrancar DENIS y cada minuto mientras haya
un trabajo abierto, DENIS consulta el registro del asistente del host por el identificador de la petición y mueve la
fila según lo que encuentre. Nunca vuelve a enviar por sí solo una petición perdida, así que una petición cuyas
comprobaciones hayan caducado no puede ejecutarse más tarde. Un trabajo que el asistente del host demostrablemente
nunca recibió (no está en su registro, y seguiría ahí si se hubiera creado) termina `refused` con el motivo
`helper_never_received`; un trabajo del que DENIS no puede determinar nada sigue `unknown`, con el motivo: el
asistente del equipo no responde, o responde y no tiene registro del trabajo (`helper_record_lost`). Pasados 30 días,
DENIS deja de preguntar por un trabajo así. Un cambio de la dirección de gestión que espera una confirmación también
pasa a `unknown` cuando el asistente del equipo no tiene registro de él 15 minutos después de su plazo para confirmar;
desde entonces ya no impide pedir otro cambio. Cuando el equipo recibió otro nombre de host, sus trabajos planificados
con el nombre antiguo se rechazan y los que se enviaron pasan a `unknown` (`computer_renamed`); esto se hace al
arrancar DENIS, y no en un par de dos equipos, donde el otro nombre es el otro equipo. La única repetición de una
petición es dentro de la propia petición, justo después de una respuesta perdida, con el mismo identificador de
petición, y solo mientras el asistente del host todavía reconozca ese identificador (menos de 200 trabajos desde
entonces).

Un trabajo planificado se puede cancelar hasta que se envía (`POST /api/host/jobs/{job_uid}/cancel`); esto no necesita
contraseña ni interruptor, porque cancelar es la vía de vuelta de un plan. DENIS conserva las 1000 filas más
recientes; una fila más antigua que ya ha terminado, o por la que DENIS ya no pregunta, se elimina cuando se escribe
una nueva.

## En la consola: Ajustes, Este equipo

La tarjeta **Cuidar del equipo** (etiquetada como Experimental) siempre muestra **un estado del asistente del host y un
siguiente paso**. El estado es una pastilla y una frase:

| Pastilla | Estado | Qué dice la tarjeta y el único siguiente paso |
|---|---|---|
| No disponible aquí | `not_available` | por qué (un contenedor, sin systemd, no es Linux) y que no falta nada en DENIS; ningún paso |
| No instalado | `not_installed` | DENIS se instaló antes de la 4.8.0 o con `--no-service`; la orden del instalador con **Copiar** |
| Instalado, apagado | `installed_off` | así empieza toda instalación, no es un fallo; qué permite activarlo; la única orden `sudo systemctl enable --now denis-host-helper.socket` con **Copiar**. La página cambia sola en medio minuto |
| Activado | `running` | la versión del asistente del host frente a la de DENIS, lo que ofrece en palabras y (asistente antiguo) lo que le falta con la orden del instalador; después, el interruptor |
| Activado, no responde | `not_answering` (`no_answer`, `bad_answer`) | entretanto no se puede pedir nada y un trabajo en marcha muestra «No se puede determinar»; la orden de estado |
| Activado, rechaza a DENIS | `not_answering` (`not_allowed`, `refused`) | el socket o el asistente del host no deja entrar al usuario del servicio DENIS; no se cambió nada; la orden de comprobación de acceso |
| No se puede determinar | `cannot_tell` | la propia comprobación falló; el asistente del host se trata como no utilizable y no se supone nada; la orden de estado |

La página vuelve a preguntar cada 30 segundos mientras está abierta, y **Comprobar ahora** pregunta de inmediato. La orden
es un texto fijo del servidor y solo se muestra a un administrador local de toda la instalación; a un operador de un MSP
se le dice que tiene que hacerlo alguien con root en el equipo del cliente. Cuando una persona no puede hacer algo ahora,
**no hay ningún botón en gris**: una frase dice por qué (decide el servidor; la consola nunca deduce un derecho por sí
misma).

Cuando el asistente del host está en marcha, la tarjeta muestra el interruptor **Cuidar del equipo** (apagado al
principio). Activarlo abre un cuadro de diálogo con tres bloques (qué pasa, qué puede salir mal, cómo se deshace), una
casilla, la frase escrita `look after <host name>` y la contraseña; el cuadro dice claramente que alguien que se hiciera
con el programa DENIS podría pedir al asistente del host las mismas cosas sin contraseña, dentro de sus propios límites.
Desactivarlo pide la contraseña y cancela todos los trabajos del equipo planificados. Solo un administrador local ve los
botones.

Debajo de la tarjeta se listan los **trabajos del equipo**, los más recientes primero, 25 por página: la operación en
palabras, el estado, quién lo pidió («anna», «j.novak, a través del MSP», «el propio asistente del host»), cuándo
(«planificado para ...» en un trabajo planificado) y el número (`hj_...`). Una fila abre la página del trabajo en
`#settings/system/job/<number>`: quién y cuándo, una frase para el estado, las comprobaciones previas, el final de lo que
dijo el equipo y el curso con sus horas. Cuando un trabajo tiene resultados posteriores, **«¿Está el equipo en marcha?»** y
**«¿Recibe tramas el sensor?»** son dos respuestas, una línea por interfaz de captura, y nunca se funden en una. Un
trabajo en el estado *No se puede determinar* dice que DENIS envió la petición, perdió la conexión antes de la respuesta
y vuelve a preguntar al asistente del host cada minuto; la página vuelve a preguntar cada 5 segundos mientras un trabajo
no haya terminado. **Cancelar este trabajo** solo se muestra mientras el trabajo está planificado y solo a quien el
servidor dice que puede (`may.cancel` de `GET /api/host/environment`: la misma regla que la propia petición de
cancelación, así que un administrador local puede, y un operador de un MSP solo cuando el cliente lo incluyó en la lista
para el vínculo actual). Las tarjetas de las actualizaciones, los reinicios, las CPU que DENIS puede usar, la dirección de
gestión y el apagado están debajo de la tarjeta.

**La contraseña otra vez.** Todo cuadro de diálogo que cambia el equipo vuelve a pedir la contraseña, salvo a una
persona que no tenga ninguna que dar: un administrador que inicia sesión con inicio de sesión único, o a quien la
política de claves de acceso limita a una clave de acceso, se acredita en su lugar con un inicio de sesión de los
últimos 10 minutos (desde la 4.10.1 el inicio de sesión único necesita un [nuevo inicio de sesión en el proveedor de
identidad](security.md#confirmar-con-inicio-de-sesión-único-4101)) (el cuadro lo dice y no tiene campo de contraseña; con un
inicio de sesión más antiguo el servidor responde `reauth_sso` y el cuadro dice que vuelva a iniciar sesión). El
segundo factor de un operador de un MSP de los últimos 10 minutos cuenta. `GET /api/host/environment` le dice a la
consola cuál de los tres se aplica (`reauth`: `password`, `fresh_sign_in`, `second_factor`); el servidor lo decide de
la misma forma cuando llega la petición.

El reinicio automático con salvaguardas (abajo) juzga «la captura está atascada» con la misma regla que el problema
`host_capture_not_reading` de Estado (vea [operación](operations.md#problemas-del-equipo-en-estado-480)): durante 3
minutos seguidos el enlace está activo, la tarjeta cuenta tramas, el núcleo entrega a DENIS tramas que pasaron el filtro
de captura de DENIS, DENIS no lee ninguna y no está esperando a una cola llena. Es una sola función en DENIS, así que la
salvaguarda y Estado nunca discrepan.

## Actualizaciones del sistema operativo

Se muestran en Ajustes, Este equipo, mientras el asistente del host responde.

* **Mirar de nuevo** lee lo que el equipo ya sabe: el asistente del host ejecuta `apt-get --simulate upgrade` (una
  simulación: no se instala nada, no se bloquea nada, no se usa la red) y DENIS muestra cada actualización con la
  versión instalada, la versión nueva y su origen. Una actualización de seguridad es aquella cuyos orígenes incluyen
  el archivo de seguridad de Ubuntu o Debian (`…-security`, de un origen que se llama a sí mismo `Ubuntu`, `Debian` o
  `Debian-Security`; un repositorio de terceros cuya suite simplemente termina en `-security` no lo es). El nombre es
  el que dice el archivo de publicación del propio repositorio, así que un repositorio de terceros que se llame a sí
  mismo Ubuntu seguiría contando (mejor estimación a partir de la salida de la simulación de apt; por comprobar en una
  máquina de prueba): añada solo orígenes de paquetes en los que confíe tanto como en la distribución. Las
  actualizaciones de Ubuntu Pro (ESM) cuentan como «otras» (sus orígenes se llaman de otra manera, mejor estimación:
  `UbuntuESM`, `UbuntuESMApps`), así que se listan sin casilla y un operador de un MSP no puede instalarlas;
  instálelas en el propio equipo. Mirar no necesita ni el interruptor ni contraseña, y no crea ningún trabajo del
  equipo en DENIS; en su lugar, una lista que se miró hace menos de 30 segundos se muestra otra vez (4.10.1). La lista
  se mantiene en memoria hasta que DENIS se reinicia o se pide al equipo que la cambie. Las actualizaciones que el
  propio equipo retiene (retenidas, en hold o escalonadas por Ubuntu) se cuentan y nunca se ofrecen.
* **Actualizar la lista de paquetes…** ejecuta `apt-get update` en el equipo. Usa la red del equipo (sus orígenes de
  paquetes o su proxy) y no instala nada. Interruptor activado y contraseña de nuevo.
* **Instalar las actualizaciones de seguridad marcadas…** Solo las filas de seguridad tienen casilla. DENIS envía la lista
  exacta `package=version` de las filas marcadas; rechaza de inmediato cuando una fila no es una fila de seguridad de la
  lista que mostró (`host_update_items_changed`: mire de nuevo y marque otra vez). Entonces el asistente del host mira de
  nuevo por sí mismo y rechaza el trabajo entero, antes de que cambie nada, cuando un elemento ya no se puede actualizar a
  exactamente esa versión desde un origen de seguridad (`host_update_items_changed`), cuando la instalación quitaría un
  paquete (`would_remove`) o cuando instalaría o actualizaría un paquete que no se marcó (`would_install_other`). Vuelve a
  mirar si otro gestor de paquetes ha arrancado entretanto (`package_manager_busy`), y solo entonces ejecuta `apt-get
  install --only-upgrade -y --no-remove` con dpkg conservando los archivos de configuración modificados en el equipo: si
  las listas de paquetes hubieran cambiado desde la simulación, apt se detiene antes que quitar un paquete (documentado
  en apt-get(8)). Nunca `dist-upgrade`, nunca `full-upgrade`, nunca una eliminación. La instalación se ejecuta en su
  propio servicio de corta duración, `denis-host-helper-apt-<job>.service` (arrancado con `systemd-run`), no dentro del
  servicio del asistente del host: dpkg y los scripts propios de los paquetes se ejecutan entonces sin el endurecimiento
  del asistente del host (una actualización del initramfs o del cargador de arranque necesita los módulos del núcleo y los
  discos) y fuera de su límite de memoria, y un reinicio del asistente del host no detiene dpkg a medias. El entorno es el
  fijo del asistente del host, con `NEEDRESTART_SUSPEND=1`, así que needrestart no reinicia ningún servicio durante la
  instalación (documentado en el README de needrestart): un servicio que aún use una biblioteca antigua sigue ejecutándose
  hasta que se reinicie él o el equipo. Una instalación que agota sus 30 minutos se detiene (se mata su servicio con todos
  los programas que arrancó) y termina como *Fallida*; su salida dice entonces que ejecute `sudo dpkg --configure -a` en
  el equipo antes de la siguiente instalación. DENIS no deshace una actualización instalada. Instalar actualizaciones a
  través del asistente del host todavía no se ha probado en un equipo real (vea «Con qué seguridad»).
* Un reinicio que el equipo quiere después (`/run/reboot-required`) y una nueva versión del sistema operativo en oferta se
  muestran como hechos, nunca como fallos. DENIS nunca pasa el equipo a una versión nueva.

**Comprobaciones previas** (de DENIS; se listan en la página del trabajo, todas a la vez): ninguna actualización de
DENIS en curso ni retención de actualizaciones en vigor (`update_running`), ninguna copia de seguridad escribiéndose
(`backup_running`), ninguna acción en la red que termine en 20 minutos ni ninguna aplicándose o liberándose ahora
(`action_expiring`); una acción cuya liberación falló se muestra como aviso y no rechaza. En una instalación con
varios inquilinos cuentan las acciones de todos, porque un reinicio los detiene a todos; cuando no se pueden leer las
acciones de un inquilino y ninguna de las otras termina, la comprobación no dice «superada» sino **«No se pudo
comprobar»** (`unknown`, motivo `tenant_actions_unknown`; 4.11.0), lo que no rechaza. Una comprobación fallida rechaza
el trabajo con todos los
motivos (`host_precheck_failed`) y no se pide nada al equipo. El asistente del host añade las suyas: un trabajo cada
vez (`helper_busy`) y ningún otro gestor de paquetes trabajando (`package_manager_busy`: un bloqueo de dpkg tomado, o
apt, dpkg o unattended-upgrades ejecutándose como root; un proceso de otro usuario con ese nombre no cuenta).

**Cuándo**: ahora, o a una hora que elija (dentro de 30 días). Un trabajo planificado vuelve a pasar sus
comprobaciones cuando llega su hora y se rechaza si alguna falla; se puede cancelar hasta que empieza. Desde la 4.10.1
espera mientras el asistente del equipo está ocupado con otro trabajo, no se inicia más de una hora después de su hora
(`host_plan_missed`: DENIS o el equipo estaba apagado), y un trabajo planificado aquí se rechaza cuando la cuenta que
lo planificó ya no existe, está deshabilitada o ya no es administradora de toda la instalación
(`host_asker_not_authorised`). Desactivar «Cuidar del equipo» cancela todos los trabajos planificados.

**Después: dos resultados separados** en la página del trabajo, escritos una vez, en unos 20 minutos desde el final:
«1. ¿Está el equipo en marcha?» (el asistente del host responde; `not_back` tras 15 minutos sin respuesta) y «2.
¿Recibe tramas el sensor?» por interfaz de captura: `receiving` (DENIS leyó una trama después del trabajo),
`quiet_line` (ninguna trama, y la tarjeta tampoco cuenta ninguna: normal en una línea tranquila, nunca un fallo),
`stuck` (la tarjeta cuenta tramas y DENIS no leyó ninguna en 3 minutos), `link_down` o `cannot_tell`. Justo después de
arrancar DENIS aún no hay lectura de las interfaces, y una interfaz puede faltar en una lectura: la respuesta espera
entonces y solo es `cannot_tell` al final de los 20 minutos.

**Salida**: con el trabajo se conservan los últimos 16 KiB de lo que dijo apt; en cada dirección web, el nombre de
usuario, la contraseña y, desde la 4.10.1, la ruta se sustituyen por `***` (una fuente de paquetes privada suele tener
ahí su token); solo se conservan las rutas de los archivos de Ubuntu y Debian. No contiene nada que enviara DENIS
(ninguna contraseña).

**Idempotente**: cada petición lleva un identificador de petición. Un segundo clic con el mismo identificador responde con
el mismo trabajo del equipo; una respuesta perdida se busca por el identificador en el asistente del host y nunca produce
una segunda instalación. Un trabajo cuya respuesta sigue perdida queda como «No se puede determinar» hasta que el
registro del asistente del host diga cómo terminó. Un trabajo que estaba en curso cuando se detuvo el asistente del host
termina `failed` con el motivo `interrupted`: mire el equipo antes de volver a pedir. En una instalación, su salida nombra
su propio servicio, que puede seguir ejecutándose o haberse detenido a medias: mire `systemctl status
denis-host-helper-apt-<job>.service` y, una vez que haya terminado, ejecute `sudo dpkg --configure -a`. Una actualización
de DENIS con `install.sh` no reinicia el asistente del host mientras uno de sus trabajos está en curso (una instalación, o
un cambio de la dirección de gestión que espera); lo dice y le deja a usted el reinicio.

**Desde un MSP**: mirar la lista es una lectura (basta el nivel Read). Actualizar e instalar necesitan todo a la vez: el
vínculo en el nivel Full, el operador en la lista del cliente para ese vínculo, un segundo factor de los últimos 10
minutos (sustituye a la contraseña) y la ventana de servicio del cliente abierta en ese momento (`host_outside_window` en
otro caso; una ventana que no está definida nunca está abierta). La ventana y la lista solo se fijan en la propia consola
del cliente.

Un trabajo que planifique un operador de un MSP debe planificarse para una hora dentro de la ventana de servicio
(`host_outside_window` en otro caso). Cuando llega su hora, se vuelve a juzgar según el consentimiento del cliente en ese
momento, como si se pidiera entonces: el vínculo es aquel por el que se pidió y sigue en Full, el operador sigue en la
lista de ese vínculo y no está rechazado, y la ventana está abierta a la hora planificada (DENIS mira aproximadamente una
vez por minuto: hasta 5 minutos después de la hora planificada se juzga la ventana a esa hora; más tarde, en el momento en
que mira). En otro caso el trabajo se rechaza (`host_msp_not_authorised` o `host_outside_window`) y no se pide nada al
equipo. Un cambio del consentimiento mientras DENIS juzga un trabajo lo deja planificado y se vuelve a juzgar un minuto
después. Quitar a un operador de la lista cancela de inmediato sus trabajos planificados (motivo
`host_msp_not_authorised`), y también desvincular el MSP, apagarlo o bajarlo por debajo de Full.

Auditoría: `host.job.requested`, `host.job.refused` (con los motivos), `host.job.started`, `host.job.ended` y
`host.job.after` con los dos resultados posteriores. Ninguna contraseña y ninguna salida de órdenes.

## Reinicios y las CPU que DENIS puede usar

Se muestran en Ajustes, Este equipo, mientras el asistente del host responde, en **Reiniciar y apagar** y **CPU que DENIS
puede usar**. Cada cuadro de diálogo lee primero las comprobaciones previas (`GET /api/host/prechecks`) y las lista todas;
una comprobación que rechaza sustituye el botón de envío por sus motivos. Cuando una persona no puede pedir ahora, una
frase dice por qué en lugar de un botón.

* **Reiniciar el servicio DENIS…** El asistente del host ejecuta `systemctl restart denis.service` (el nombre de la unidad
  está fijo en el asistente del host; nada de la petición nombra una unidad). En ese momento no se vigila nada; las
  acciones en vigor siguen en vigor en los equipos; la consola se reconecta sola. DENIS ya puede reiniciarse a sí mismo
  (Ajustes, Sistema, Reiniciar); este además funciona cuando DENIS no responde, y es un trabajo del equipo con sus
  resultados posteriores.
* **Reiniciar el equipo…** El rojo. El asistente del host escribe primero el reinicio en su propio registro, responde,
  espera 5 segundos y ejecuta `systemctl reboot`. Sus bloques dicen que entretanto no se vigila nada, que DENIS no puede
  informar de un equipo que no volvió (es precisamente lo que falta) y que el asistente del host reinicia el equipo **como
  máximo una vez en 24 horas**. Ese límite se guarda en el estado propio del asistente del host, que DENIS no puede
  escribir ni restablecer; cuando está gastado, el botón se sustituye por «No es posible ahora … lo hizo {when}». Se pide
  la casilla «Puedo llegar a este equipo de otra forma si no vuelve.». El trabajo sigue *En marcha* hasta que el equipo
  vuelve: el asistente del host que arranca tras el reinicio lo termina como *Hecho* cuando cambió el identificador de
  arranque, y como *Fallida* (`not_restarted`) cuando no, o cuando el equipo sigue encendido 10 minutos después de la
  petición.
* **CPU que DENIS puede usar** muestra las CPU en vigor para DENIS ahora (`Cpus_allowed_list` de su proceso), el conjunto
  escrito (ninguno: todas las CPU) y las CPU de rendimiento y de eficiencia cuando el núcleo lo dice (procesadores
  híbridos de Intel; nunca se adivina). **Elegir las CPU…** tiene una casilla por cada CPU en línea; **Volver a usar todas
  las CPU…** elimina el conjunto. El asistente del host comprueba cada CPU contra la lista de CPU en línea del equipo
  (`host_cpu_set_invalid` en otro caso; DENIS también rechaza de inmediato), escribe un archivo fijo,
  `/etc/systemd/system/denis.service.d/50-denis-host-cpus.conf` (`[Service]` `CPUAffinity=`, legible por todos para que
  DENIS pueda mostrarlo), y ejecuta `systemctl daemon-reload`. **Surte efecto en el siguiente reinicio del servicio
  DENIS**, que la fila ofrece como un trabajo propio; nada se reinicia al fijarlo. Este conjunto limita todo el servicio.
  Para limitar además solo los hilos de captura, dentro de él, use Ajustes → Captura → Núcleos de procesador que DENIS
  puede usar o `--capture-cpus` ([Núcleos de procesador para la captura](deployment.md#núcleos-de-procesador-para-la-captura));
  DENIS toma los núcleos que están en ambos y lo dice.

**Comprobaciones previas** a un reinicio (de DENIS; se listan todas, ADR 0019 sección 5): ninguna actualización de
DENIS en curso (`update_running`), ninguna copia de seguridad escribiéndose (`backup_running`), ninguna acción en la
red que termine en 20 minutos ni ninguna aplicándose o liberándose ahora (`action_expiring`; una acción cuya
liberación falló es un aviso, porque un reinicio puede ser el remedio; «No se pudo comprobar» cuando no se pueden leer
las acciones de un inquilino) y, en el líder de un par PostgreSQL, la casilla
**«que el otro nodo toma el relevo»** (`ha_leader`). Esa casilla solo se ofrece cuando se ha visto el nodo en espera
en los últimos 3 minutos; si no, el reinicio se rechaza (`ha_no_standby`), porque nada tomaría el relevo. Un nodo en
espera que podría tomar el relevo deja una nota que lo dice una vez por minuto. Un reinicio del equipo lista además el
límite de 24 horas (`computer_restart_limit`). El asistente del host añade las suyas: un trabajo cada vez
(`helper_busy`), ningún gestor de paquetes trabajando (`package_manager_busy`), otra vez el límite de 24 horas y un
reinicio planificado que llega antes de tiempo (`too_early`). Un registro de reinicios que el asistente del host no
puede leer rechaza todo reinicio del equipo (`restart_record_unreadable`) hasta que alguien con root lo mire: el
límite falla cerrando.

**Después: dos resultados separados** en la página del trabajo. «1. ¿Está el equipo en marcha?»: para el servicio, *DENIS
funciona de nuevo* con el tiempo que tardó (el número de arranque propio de DENIS cambió), o *DENIS funciona; no se
reinició*; para el equipo, *Equipo encendido desde hace* con el tiempo que tardó cuando el identificador de arranque
difiere del que DENIS anotó justo antes de enviar la petición, *Equipo en marcha; no se reinició* tras un trabajo fallido,
*No se puede determinar* cuando un trabajo dice hecho y el identificador de arranque no cambió. «2. ¿Recibe tramas el
sensor?» por interfaz de captura, como en las actualizaciones (`receiving`, `quiet_line` nunca un fallo, `stuck`,
`link_down`, `cannot_tell`). Las dos nunca se funden en una.

**Desde un MSP**: como en las actualizaciones (el vínculo en Full, el operador en la lista del cliente para ese vínculo, un
segundo factor de los últimos 10 minutos en lugar de la contraseña, la ventana de servicio del cliente abierta ahora). Las
comprobaciones y las CPU son lecturas. Auditoría: las filas `host.job.*` con la operación, y `host.job.after` con los dos
resultados. Ninguna contraseña.

## El reinicio automático

Desactivado de forma predeterminada, Experimental. **Ajustes, Este equipo → Reinicio automático → Activar…** (un
administrador de toda la instalación, solo en la propia consola del cliente, con la contraseña; el interruptor «Cuidar del
equipo» debe estar activado). **Apagar…** solo necesita la contraseña: también se ofrece con el interruptor apagado.
Desactivar «Cuidar del equipo» apaga también el reinicio automático. Marque las interfaces de captura que vigila (al menos
una). El interruptor lo guarda el propio asistente del host, en su propia carpeta de estado, y también sus límites: DENIS
no puede cambiarlos.

La salvaguarda se ejecuta **en el asistente del host**, porque un DENIS que no responde no puede reiniciarse a sí mismo.
DENIS le envía un informe cada 30 segundos (por cada interfaz de captura, las tramas que recibió su socket de captura y
las que leyó DENIS, si esperaba a una cola llena, y si se está escribiendo una copia de seguridad, se ejecuta una
actualización o una acción vence en 20 minutos o se está revirtiendo); el asistente del host lee la tarjeta por sí mismo y
pregunta a systemd si el servicio DENIS está en marcha.

* **La captura está atascada** solo según la regla anterior (`host_capture_not_reading` de Estado, la misma función), en
  una interfaz que usted haya marcado, durante 3 minutos seguidos.
* **DENIS no responde** solo cuando el servicio está en marcha (`active`), no ha llegado ningún informe en 5 minutos y
  el puerto propio de DENIS en este equipo no respondió 3 veces, con un minuto de separación. Un servicio que alguien
  detuvo nunca se reinicia, una línea tranquila nunca cuenta, y el silencio por sí solo nunca es un motivo. Cuando
  DENIS escucha solo en una dirección distinta de loopback o de «todas las direcciones», no existe esa comprobación
  (ni reinicio por «no responde»). Un arranque nunca se juzga, por mucho que tarde el traslado de los datos o la
  conversión de la base de datos: DENIS dice que está arrancando antes de empezarlos (4.10.1). Por eso la guardia no
  cura un arranque que se queda colgado. Al propio asistente del equipo lo inicia la primera llamada de DENIS, también
  tras un reinicio del equipo: hasta que DENIS ha enviado su primer informe la guardia no funciona, y no puede ver un
  DENIS que se cuelga antes de eso.
* **Pasos**: reinicia el servicio DENIS; espera 10 minutos; cuando el fallo vuelve dentro de los 30 minutos de ese
  reinicio, reinicia el equipo. Un reinicio del equipo necesita un informe de DENIS de menos de 10 minutos; un DENIS
  que no responde no envía ninguno, así que para «DENIS no responde» la salvaguarda en la práctica solo reinicia el
  servicio y después se contiene (`held_cannot_tell`) en lugar de reiniciar el equipo. Solo una captura atascada, con
  DENIS todavía informando, puede llevar a un reinicio del equipo. Como máximo 3 reinicios del servicio en 24 horas, y
  como máximo 1 reinicio del equipo en 24 horas (el mismo límite que un reinicio que pide una persona). Tras un
  reinicio del equipo que no curó el fallo, se detiene hasta que una persona lo vuelva a activar. Un reinicio del
  servicio que no llegó a ejecutarse no cuenta como «el fallo ha vuelto», así que nunca lleva a un reinicio del
  equipo; un reinicio del equipo que no llegó a ejecutarse no se vuelve a pedir en 24 horas
  (`computer_restart_failed`).
* **Se contiene** cuando el último informe de DENIS tiene más de 10 minutos (`held_cannot_tell`), cuando ese informe dice
  que se escribe una copia de seguridad, se ejecuta una actualización o una acción vence pronto (`held_flags`), cuando se
  alcanza un límite (`held_limit`) y cuando la comprobación propia del reinicio dice que no (el gestor de paquetes está
  ocupado, otro trabajo está en marcha). Desde la 4.10.1, el reinicio de un DENIS que no responde, aplazado solo por eso, se
  vuelve a pedir hasta una hora después del último informe de DENIS.

Cada reinicio es un trabajo del asistente del host y una entrada de su registro, y DENIS lo lista también entre sus
trabajos del equipo (pedido por «el propio asistente del host», con los dos resultados posteriores: si el equipo está
en marcha y si el sensor recibe tramas). Cuando DENIS vuelve a responder, escribe cada reinicio, contención y
detención en su registro de auditoría (`host.auto_restart.fired`, por `host-helper`) y genera un aviso por cada uno.
Activarlo o desactivarlo se audita como `host.auto_restart.asked` antes de preguntar al asistente (y otra vez con
`result: unknown` cuando su respuesta se perdió, desde la 4.10.1) y como `host.auto_restart.set` con el valor de antes
y de después. Un operador de un MSP ve la fila y nunca un botón.

`GET /api/host/auto-restart` responde `{on, interfaces, stopped, last_fired, limits, entries, capture_interfaces, may}`;
`PUT /api/host/auto-restart` recibe `{on, interfaces, password}` (vea la [API](api.md)).

## La dirección de gestión

Experimental. **Ajustes, Este equipo → Dirección de gestión** muestra la interfaz que lleva la dirección de este equipo,
su dirección (fija o por DHCP), la puerta de enlace y los servidores de nombres, y un botón rojo **Cambiar la dirección…**
para un administrador de toda la instalación en la propia consola del cliente (nunca por el canal del MSP), mientras el
interruptor «Cuidar del equipo» está activado.

**Qué se ofrece.** Solo el caso sencillo: un archivo netplan en `/etc/netplan` que describe exactamente una interfaz
Ethernet por su nombre, con una dirección IPv4 fija o DHCP, una ruta predeterminada y servidores de nombres. Un segundo
archivo, archivos en `/run/netplan` o `/lib/netplan`, un bond, un puente, una VLAN, una segunda interfaz, una dirección
IPv6, un ajuste que DENIS no conoce o un archivo que escribió cloud-init mientras cloud-init todavía gestiona la red
(puede volver a escribirlo en el siguiente arranque; desactívelo con `network: {config: disabled}` en
`/etc/cloud/cloud.cfg.d/`, documentado por cloud-init) no se cambian desde DENIS; la tarjeta dice por qué y la dirección
se cambia en el propio equipo.

**Las comprobaciones propias del cuadro de diálogo**, cada una con su motivo cuando falla: la interfaz no es una
interfaz de captura (`host_capture_interface`; en los primeros segundos tras un arranque DENIS aún no puede
determinarlo, `host_capture_unknown`); los ajustes de red son el caso sencillo anterior (`host_netplan_unknown`); la
consola escucha en todas las direcciones del equipo (`DENIS_LISTEN` es `0.0.0.0` o `::`), así que responderá en la
nueva (`host_ip_would_cut_console`: escuchar solo en la dirección antigua cortaría la única vía hacia la consola, y
escuchar en loopback detrás de un proxy inverso o en otra dirección significa que una confirmación nunca podrá llegar
a la nueva dirección); se pueden preparar las tres vías de vuelta (`host_ways_back_not_ready`: ejecute otra vez el
instalador); no espera ningún otro cambio (`host_address_pending`). Las comprobaciones propias de DENIS, como antes de
un reinicio: ninguna actualización de DENIS en curso (`update_running`), ninguna copia de seguridad escribiéndose
(`backup_running`) y ninguna acción en la red que termine en 20 minutos o se esté aplicando o liberando ahora
(`action_expiring`). Los equipos a menudo solo admiten la dirección de gestión que conocen; una liberación que tenga
que llegar a ellos mientras espera el cambio podría fallar, así que el cambio espera a que esas acciones terminen
(`host_precheck_failed` con los motivos). Estas comprobaciones se hacen cuando empieza el cambio; nada retiene una
nueva acción con plazo ni una liberación mientras el cambio espera, así que no inicie ni libere acciones hasta que
mantenga el cambio o vuelva atrás (el cuadro lo dice). Luego el formulario (fija o DHCP, dirección, longitud de
prefijo de 8 a 30, puerta de enlace en la misma red, hasta tres servidores de nombres, 2, 5 o 10 minutos para
confirmar), la casilla «Puedo abrir la consola en la nueva dirección desde donde estoy.» y la contraseña.

**Qué ocurre.** El certificado de la consola se rehace para una nueva dirección fija, por la autoridad que ya existe, antes
de que cambie nada. Aquí nunca se crea una autoridad nueva (los agentes y los navegadores confían en la existente): cuando
esa autoridad no puede firmar para la dirección o falta su clave (`certificate: authority_cannot_sign`), o vence en menos
de un año (`authority_expiring`; DENIS crea una nueva en su siguiente arranque, y es entonces cuando los agentes confían
de nuevo en ella), no se crea nada, y un certificado cargado se deja como está (`custom`): el navegador avisa entonces una
vez en la nueva dirección. El asistente del host conserva entonces una copia del archivo netplan, **arma las tres vías de
vuelta**, escribe el archivo nuevo y lo aplica (`netplan generate`, `netplan apply`):

1. su propio temporizador: el trabajo espera el tiempo para confirmar;
2. un temporizador del sistema operativo (`systemd-run`) que ejecuta la vía de vuelta del asistente del host incluso si el
   propio asistente del host se ha detenido. Se arma antes de aplicar los ajustes nuevos, así que espera el tiempo para
   confirmar más 30 segundos más los 4 minutos que pueden tardar `netplan generate` y `netplan apply`: nunca llega antes
   que el tiempo propio del asistente del host;
3. la unidad de arranque anterior, habilitada solo mientras espera el cambio, que restaura la copia en el siguiente
   arranque del equipo.

La primera de estas que se ejecute, o la respuesta de una persona, decide; todas las posteriores no encuentran nada que
hacer. Los ajustes nuevos que no se aplican se retiran de inmediato (el trabajo termina como *Se deshizo*,
`apply_failed`).

**Mantenerlo.** La consola en la dirección antigua deja de responder. Abra la consola en la nueva dirección, inicie
sesión y pulse **Conservar**: solo eso cuenta, porque demuestra que se puede llegar a la nueva dirección. Demuestra
exactamente esto y nada más: un navegador donde usted está llegó a esta consola en la nueva dirección. No demuestra
que los equipos a los que llega DENIS (switches, cortafuegos y controladores cuyas listas de acceso solo admiten la
dirección antigua) sigan respondiendo a DENIS, ni que los agentes o el vínculo del MSP lleguen a DENIS, ni que el
equipo sea accesible desde todas las redes que importan (mejor estimación: Linux responde en cualquiera de sus
direcciones desde cualquier red en la que esté, así que llegar a la nueva dirección desde el segmento antiguo dice
poco sobre los demás segmentos). El cuadro de Mantener lo dice. DENIS compara la dirección local de la conexión por la
que llegó la petición con la nueva dirección (con DHCP: una dirección que la interfaz tiene ahora y que no es ninguna
de las antiguas: cuando el servidor DHCP da al equipo la dirección que tenía, el cambio no se puede mantener y vuelven
los ajustes antiguos, así que dele allí otra dirección o deje los ajustes como están; el cuadro lo dice); un Mantener
que llegó a otro sitio se rechaza (`host_keep_wrong_address`), y la página en la dirección antigua muestra el enlace a
la nueva en lugar de Mantener. Mientras espera el cambio, hay en todas las páginas de la consola un rótulo con el
tiempo que queda. El tiempo restante se cuenta desde la hora propia del asistente del host (`confirm_until`), no desde
que se abrió la página. **Volver ahora a la dirección antigua** es posible desde cualquiera de las dos direcciones
mientras espera, y no necesita contraseña ni interruptor (una vía de vuelta siempre debe ser posible). Después de
Mantener no hay vuelta automática; los agentes, el vínculo de un MSP y los marcadores que usen la dirección antigua se
cambian a mano.

Cuando nadie lo mantiene, la dirección antigua vuelve sola: el trabajo termina como *Se deshizo* con la vía que lo
hizo (`time_ran_out`, `way_back_timer`, `way_back_boot`, `helper_restarted` o `person_chose`; `way_back_command`
cuando root ejecutó `denis-host-helper host-helper revert-network` a mano, o lo ejecutó `install.sh --uninstall`). *Se
deshizo* se dice solo cuando la interfaz vuelve a tener su dirección antigua (con DHCP: una dirección); tiene 20
segundos para ello. Un archivo de ajustes que alguien cambió a mano mientras el cambio esperaba no frena la vía de
vuelta: se guarda como `/var/lib/denis-host-helper/address/changed-by-hand.yaml` y la salida del trabajo lo dice.
Cuando ni siquiera restaurar los ajustes antiguos funciona (`revert_failed`), o la dirección antigua no vuelve
(`revert_unverified`), el trabajo termina como *Fallida* y las otras vías de vuelta siguen armadas. La tarjeta lo dice
entonces y ofrece otra vez **Volver ahora a la dirección antigua**, tantas veces como haga falta; el cambio ya no se
puede mantener, y un cambio nuevo se rechaza hasta que vuelvan los ajustes antiguos. El trabajo conserva su final
*Fallida*; la tarjeta dice cuándo volvieron los ajustes antiguos y por qué vía. Cuando no se puede llegar a la
consola, o el asistente del equipo es anterior a la 4.10.1 (la tarjeta muestra entonces la orden en lugar del botón),
root toma la misma vía de vuelta en el equipo:

```
sudo /usr/local/libexec/denis/denis-host-helper host-helper revert-network
```

Auditoría: `host.address.applied`, `host.address.confirmed`, `host.address.reverted`, `host.address.revert_asked` (se
pidió otra vez y los ajustes antiguos no habían vuelto cuando respondió el asistente del equipo), además de las filas
`host.job.*`.

## Apagar el equipo

Experimental. DENIS puede apagar el equipo y nunca puede encenderlo. Por eso **Apagar el equipo** no se ofrece hasta que
**root en el equipo lo haya permitido**, una vez, con una orden (desactivado de forma predeterminada; el instalador nunca
la ejecuta y DENIS no puede):

```
sudo install -D -m 0644 /dev/null /etc/denis-host-helper/allow-shutdown
```

El asistente del host rechaza todo apagado mientras ese archivo falte, no sea un archivo normal, no sea de root o lo pueda
escribir alguien más (`shutdown_not_allowed`); `sudo rm /etc/denis-host-helper/allow-shutdown` retira el sí. Su `hello`
dice si el archivo está, y la tarjeta muestra la orden a un administrador local mientras no está
(`host_shutdown_not_allowed`). Esto mantiene un límite dentro del asistente del host: un programa que se hiciera con DENIS
no puede apagar un equipo cuyo root nunca dijo que sí. Tampoco se ofrece hasta que un administrador de toda la
instalación, en la propia consola del cliente, haya declarado cómo se vuelve a encender el equipo (**Indicar cómo se
enciende…**: Wake-on-LAN, una toma de corriente conmutada, el controlador de gestión (BMC, vPro) o una persona en el
lugar, con detalles para el colega que los necesite). DENIS no comprueba la declaración; se guarda con el nombre y la hora
(`host.power_on`, auditado como `host.power_on_stated`) y se muestra en el cuadro de diálogo de apagado.

El cuadro rojo dice que DENIS no vigila nada hasta que el equipo se vuelva a encender, que las acciones con hora de fin
terminan solo después de que DENIS vuelva a funcionar, que DENIS nunca probó la forma declarada, y que no se puede deshacer
ni detener una vez que corren sus 10 segundos. Pide una casilla, la frase escrita `shut down <host name>` y la contraseña.
Las comprobaciones previas son las de un reinicio (una actualización o una copia de seguridad en curso, una acción que
termina en 20 minutos, el líder de un par). El asistente del host apaga el equipo 10 segundos después de su respuesta
(`systemctl poweroff`); el trabajo termina como *Hecho* cuando el asistente del host arranca de nuevo después de que se
encienda el equipo, y como *Fallida* (`not_shut_down`) cuando el equipo siguió encendido. Nunca por el canal del MSP y
nunca de forma automática. Rechazos: `host_shutdown_not_allowed`, `host_power_on_not_stated`, `host_confirm_phrase`.

## Quién puede solicitar desde un MSP

**Ajustes, Este equipo → Quién puede solicitar a través de un MSP** muestra a todos los que ven la página la ventana de
servicio y los operadores del vínculo actual que el cliente permite; **Cambiar…** solo se ofrece al administrador local.
Vea [Gestión de MSP](msp-management.md#tareas-del-equipo-desde-el-msp).

## Quitarlo

`install.sh --uninstall` apaga el asistente del host y elimina sus unidades y su copia del programa. Mientras un cambio de
la dirección de gestión todavía espera su confirmación, primero restaura la dirección antigua (la vía de vuelta del
asistente del host); cuando eso no funciona, se detiene con un mensaje y no quita nada, porque si no la nueva dirección se
quedaría para siempre. `install.sh --uninstall --purge` borra además su carpeta de estado `/var/lib/denis-host-helper` y el
archivo de permiso de root `/etc/denis-host-helper/allow-shutdown`.

## Con qué seguridad

Las partes del programa (el formato de las peticiones, la comprobación de quién llama, los archivos de trabajos, el cliente
de DENIS y su lectura estricta de las respuestas, los estados, el registro de trabajos del equipo y la consulta del
registro del asistente del host) están probadas contra el propio servidor del asistente del host en un socket de prueba.
Las operaciones de actualización están probadas contra un ejecutor de programas falso y textos escritos en el formato que
imprime apt (mejor estimación: todavía no se han capturado de un equipo Ubuntu o Debian en marcha, y la salida de la
simulación de apt es texto pensado para personas; una línea que el asistente del host no puede leer rechaza toda la
operación). Todavía no se ha instalado ninguna actualización en un equipo real: instalar actualizaciones a través del
asistente del host no se ha probado. Que el servicio propio de la instalación (`systemd-run --wait --pipe`) devuelva la
salida y el código de salida de apt, ejecute los scripts de los paquetes (initramfs, cargador de arranque) sin el
endurecimiento del asistente del host, sobreviva a un reinicio del asistente del host y que `NEEDRESTART_SUSPEND=1` impida
que needrestart reinicie servicios está documentado o es una mejor estimación hasta que se pruebe en una máquina de prueba.
Los reinicios y el conjunto de CPU se prueban de la misma forma, contra un ejecutor de programas falso y carpetas que
representan el equipo: ninguna prueba ha ejecutado `systemctl`, reiniciado nada ni cambiado un conjunto de CPU. Que
`systemctl reboot` deje que el archivo del trabajo llegue al disco dentro de los 5 segundos, que `CPUAffinity=` en el
fragmento de configuración surta efecto en el siguiente reinicio y la nota del nodo en espera en un par PostgreSQL real son
mejores estimaciones hasta que se prueben en una máquina de prueba. El cambio de la dirección de gestión se prueba con
archivos netplan escritos para las pruebas (un archivo de instalador de Ubuntu, DHCP, cloud-init, dos interfaces, un bond)
con un ejecutor de programas falso: ninguna prueba ha ejecutado netplan o systemctl ni cambiado una dirección. Que `netplan
generate` antes de que arranque la red sea suficiente para la unidad de arranque, que el temporizador transitorio
sobreviva a una caída del asistente del host y que el endurecimiento de la unidad del asistente del host permita `netplan
apply` son mejores estimaciones hasta que se pruebe cada vía de vuelta en una máquina de prueba. El apagado se prueba de la
misma forma; DENIS nunca prueba Wake-on-LAN ni las demás formas de encender un equipo. Las partes de systemd (activación
por socket, los modos de carpeta que crea systemd, una conexión desde el servicio DENIS bajo su sandbox) son mejores
estimaciones hasta que se prueben en una máquina de prueba; esta página lo dirá cuando lo estén.

<!-- source-sha256: 7638eb59e9d6f81280a5c5fa5086a017567a19c48d837f92a78969b75b0cc506 -->
