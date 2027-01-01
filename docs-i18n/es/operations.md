# Operaciones: copias de seguridad, datos de demostración, supervisión, actualizaciones

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/operations.md).*

## Copia de seguridad y restauración

**En la consola** (*Ajustes → Datos → Copias de seguridad*, administradores): DENIS hace una copia de su propia base de datos **cada día** y conserva las
7 más recientes (cambie o desactive el horario en la tarjeta *Programación de copias* que está debajo; conserve hasta 60). *Copiar ahora* hace una a mano; cada copia puede
**descargarse** o eliminarse. Se escriben en la carpeta `backups` junto a la base de datos (`/var/lib/denis/backups/`
con la disposición del instalador), con nombres `denis-auto-…`, `denis-manual-…`; las copias hechas antes de una actualización
(`denis-before-…`) también aparecen en la lista, pero de ellas se ocupa el actualizador. Solo las copias programadas se eliminan
automáticamente. DENIS se niega a hacer una copia cuando el disco no podría contenerla, y la página Estado avisa cuando la
copia más reciente es demasiado antigua. Una copia en el mismo disco no sobrevive al disco: lleve algunas copias a otro sitio, o deje que DENIS escriba sus copias en
otro disco del equipo ([más abajo](#copias-de-seguridad-en-otro-disco-4100-experimental)). Una copia se escribe con un nombre temporal
propio (`….partial`) y recibe su nombre real solo cuando está completa y se han quitado los secretos de las integraciones; dos
copias iniciadas en el mismo segundo (dos clics, o un clic y el horario) reciben cada una su propio archivo (la segunda
con el nombre `…-2.db`), y una copia nunca sustituye un archivo que ya está ahí. Si la carpeta no puede volcarse a disco justo
después de dar nombre a una copia, la copia se conserva y se marca como no confirmada en disco: para una copia hecha con **Copiar ahora**
la consola dice que puede faltar tras un corte de energía (revise la lista después del siguiente arranque); una copia programada
solo escribe una advertencia en el registro (ningún mensaje en la consola, ninguna línea en Estado). Si falla
a medias (el disco se llena, por ejemplo), el archivo sin terminar se elimina, y uno que dejó un fallo o un corte de energía nunca
aparece en la lista, nunca cuenta como la última copia programada, nunca se sube a un MSP, y lo elimina la tarea de copias en su
siguiente arranque (junto con el archivo de diario que SQLite pueda dejar a su lado). La lista nunca ofrece una copia parcial para restaurar. Un archivo de base de datos dañado al arrancar se comunica con su ruta.

**Quién puede leer las copias (4.10.0).** En Linux y macOS, toda copia que DENIS hace de una base de datos en la carpeta `backups` se
crea legible y escribible solo por el usuario de DENIS (modo `0600`), igual que las copias que una importación de inquilino y la
vuelta atrás automática de una actualización ponen en su sitio. La carpeta `backups` y las carpetas que contiene se crean
con modo `0700`, y en cada arranque una carpeta `backups` existente, `backups/tenants` y las carpetas que contiene, y la
carpeta `backups` de cada inquilino, se vuelven a poner en `0700`. Una carpeta que no puede cambiar (un enlace a otro sitio, otro propietario, un sistema
de archivos sin modos) se nombra en el registro y el arranque continúa. Una tarea de otro usuario que recoge copias tiene que ejecutarse
como el usuario de DENIS o como root.

**Copias de seguridad cifradas (4.11.0).** En *Ajustes → Datos → Programación de copias* un administrador puede fijar
una frase de contraseña (al menos 12 caracteres, con la propia contraseña del administrador). Hasta entonces está
desactivado. Con ella:

* Cada copia nueva, programada o manual, se cifra (AES-256-GCM) y se llama `denis-….denisbk`. DENIS vuelve a leer el
  archivo terminado antes de que cuente como copia de seguridad. Las copias antiguas sin cifrar se quedan como están;
  elimínelas cuando ya no las necesite.
* **Esta instalación abre sus propias copias sin la frase de contraseña**: la clave se guarda en la base de datos,
  sellada con `secrets.key`. **Cualquier otro ordenador necesita la frase de contraseña.** DENIS no la guarda y nadie
  puede recuperarla: anótela y manténgala lejos de las copias. Una frase nueva vale para las copias nuevas; las
  antiguas conservan aquella con la que se hicieron.
* **Restaurar:** `denis restore denis-….denisbk` como abajo. Pide la frase de contraseña cuando la clave no está en
  este ordenador. Con el `secrets.key` de esta instalación en su sitio, el cifrado sigue después por sí solo, con la
  frase que valía aquí antes de la restauración; la frase de un archivo más antiguo solo abre ese archivo. Restaurar
  una copia sin cifrar de antes del cifrado no lo desactiva.
* **Cuando falta la clave** (porque, por ejemplo, se puso a mano la copia sin cifrar de una base de datos), DENIS **no
  hace ninguna copia** y lo dice en la página Estado (`backup_key_missing`) hasta que usted vuelva a fijar una frase o
  desactive el cifrado. Nunca recurre a una copia sin cifrar.
* **También la copia que se envía a un MSP** (`--backup-upstream`) sale cifrada: el MSP puede guardarla y devolverla,
  pero no leerla. El MSP necesita DENIS 4.11.0 o posterior; uno más antiguo rechaza el archivo y DENIS no envía en su
  lugar nada sin cifrar.
* **Sin cifrar:** las copias que DENIS hace antes de una actualización (`denis-before-…`, el camino de vuelta debe
  funcionar sin una persona) y `denis backup` en la línea de comandos.
* **Volver a la 4.10** pone fin al cifrado: esa versión hace copias sin cifrar y envía copias sin cifrar a un MSP. Si
  eso importa, desactive antes la programación y el envío. DENIS anterior a la 4.11.0 ni enumera ni restaura un
  archivo `.denisbk`. `denis backup-decrypt FILE.denisbk OUT.db` escribe una copia sin cifrar; trátela como la base de
  datos.
* Una copia cifrada necesita, mientras se hace, espacio para una copia más de la base de datos.

**Las líneas de conexión no forman parte de una copia (4.9.0).** Toda copia, programada o manual, deja fuera las filas de las
[líneas de conexión](#líneas-de-conexión) (`connection_lines`) y el registro de las perdidas (`connection_line_loss`); las
tablas en sí están en ella. Por tanto, una base de datos restaurada tiene las líneas de conexión vacías y vuelve a registrarlas
desde ese momento; todas las demás filas (dispositivos, alertas, relaciones, nombres, ajustes) están en la copia como antes, y el
aviso de una base de datos restaurada lo dice. En SQLite la copia se construye tabla a tabla a partir de una instantánea de la base de datos
(como funciona el propio `VACUUM` de SQLite), y las filas de las dos tablas nunca se leen ni se escriben, así que el archivo no contiene ninguna
de ellas y las líneas no ocupan sitio mientras se hace la copia; en PostgreSQL `pg_dump` se ejecuta con
`--exclude-table-data` para las dos tablas. Una copia necesita el doble del tamaño de la base de datos **sin** sus líneas
de conexión libre en el disco de la copia (la copia y su compactación una vez quitados los secretos); unas líneas en su límite
de espacio no hacen que se rechace una copia.

**Una copia mientras DENIS sigue registrando (SQLite, desde la 4.5.4).** La copia se lee por una conexión propia a la base de datos,
así que la captura, la detección y la consola siguen escribiendo mientras se ejecuta; antes de la 4.5.4 toda escritura esperaba a la copia
entera (medido con 374 MiB: la escritura más larga de 2,7 a 8,5 s). Lo que cuesta en su lugar: el registro de escritura anticipada de la base de datos (el
archivo `denis.db-wal` que está al lado) no puede volver a integrarse en la base de datos hasta que la copia haya terminado, así que crece con lo que
se escribe entretanto y necesita ese espacio en el disco; las escrituras posteriores a la copia lo reintegran, y el archivo se
recorta de nuevo a 32 MiB. La página Estado
nombra una copia que tardó 10 minutos o más o dejó un registro de 1 GiB o más, y un registro que ahora mismo es de 1 GiB o más.
Una copia programada que falla (el disco se llena durante la copia, por ejemplo) no elimina nada: las copias antiguas se depuran
solo después de que una nueva esté completa, así que la última copia buena permanece por muchas veces que falle el intento.

Desde la línea de órdenes:

```bash
sudo -u denis denis backup /safe/place/denis-2026-09-21.db --db /var/lib/denis/denis.db   # a verified copy, made while DENIS keeps running
```

* La copia es coherente (una instantánea), se **comprueba su integridad** antes de que la orden informe de éxito, y solo la puede leer
  su propietario. Contiene hashes de contraseñas y secretos de notificación: guárdela como un secreto. Desde la 4.9.0 lleva
  también el almacén de control cuando `control.db` está en la carpeta de `--db` (ver más abajo).
* La orden se niega a sobrescribir un archivo existente.
* En un servidor configurado por el instalador se ejecuta como el usuario `denis`, así que ese usuario debe poder escribir en la carpeta.
* Prográmela, por ejemplo con una tarea cron nocturna del usuario `denis` (`sudo crontab -u denis -e`) o un temporizador de systemd:

```bash
0 2 * * *  /usr/local/bin/denis backup /backups/denis-$(date +\%F).db --db /var/lib/denis/denis.db && find /backups -name 'denis-*.db' -mtime +14 -delete
```

**Con varios inquilinos** ([Multiinquilino](multi-tenancy.md)): la copia de la consola, `denis backup` y la copia
de actualización cubren cada una una base de datos. La copia automática antes de una actualización (y su vuelta atrás automática) cubre además **todas**
las bases de datos de inquilino bajo `tenants/`, guardadas en `backups/tenants/<id>/`. Para hacer a mano una copia de un inquilino use
`denis tenant export <id> --to <file>`. La base de datos de un inquilino lleva estampado su id de inquilino: restaurar el archivo de un inquilino
en el hueco de otro se rechaza al arrancar (ese inquilino responde 503 y el registro dice por qué), e importar un archivo
como inquilino lo vuelve a estampar. Los secretos sellados con la clave de otra instalación se descartan al importar y se introducen de nuevo.

**El almacén de control forma parte de una copia (4.9.0).** `control.db`, en el directorio de datos, contiene los operadores del MSP y sus
segundos factores, los clientes remotos del MSP y su clave de firma de enlace, los inquilinos y sus nombres de host, y los ajustes
del MSP ([Multiinquilino](multi-tenancy.md)). Hasta la 4.8 ninguna copia lo incluía: tras perder un disco, cada cliente tenía que emparejarse
de nuevo y cada operador se creaba otra vez. Toda copia de la base de datos propia de la instalación en SQLite que se queda en esta
máquina (programada, *Copiar ahora* y `denis backup`) lleva ahora una instantánea del mismo, dentro del archivo de copia (así que una
descarga sigue siendo un solo archivo):

* Se toma como se toma la copia de la base de datos (`VACUUM INTO`, una instantánea coherente mientras DENIS sigue en marcha, nunca
  una copia del archivo vivo) y se comprueba (`integrity_check`), con un SHA-256 que la restauración verifica.
* Las mismas reglas que para la copia propia de la base de datos, nunca más débiles: las aplicaciones de autenticación de los operadores y la clave de firma de enlace
  permanecen **selladas con el `secrets.key` de esta instalación**, que no está en ninguna copia (igual que las aplicaciones de autenticación de las
  cuentas de la base de datos); las sesiones de inicio de sesión de operador y los códigos de traspaso de un solo uso del portal se dejan fuera, y la copia se
  compacta para que las filas eliminadas no queden en páginas libres. Los hashes de contraseñas de los operadores están en ella, como los de los usuarios en la
  parte de la base de datos: guarde una copia como un secreto.
* **Solo una persona con una cuenta de esta consola puede descargar una copia así** (4.10.1): a un técnico del MSP que trabaja en
  la consola propia de la instalación se le niega (`msp_admin_person_only`), porque dentro están los hashes de contraseñas de los demás
  técnicos. En PostgreSQL vale lo mismo para las copias hechas antes de una actualización.
* **La copia que se envía a un MSP con `--backup-upstream` nunca lo contiene.** Antes de enviar la copia más reciente, DENIS
  hace una copia de ella sin la parte de control y compacta esa copia (`secure_delete`, `VACUUM`), de modo que ningún operador, ningún
  hash de contraseña, ningún valor sellado ni ningún enlace de cliente está en los bytes que salen, ni siquiera en una página libre; la copia
  local conserva su parte. Una restauración de la copia del MSP recupera solo la base de datos y deja `control.db` como está:
  restaure los operadores y los enlaces de clientes desde su propia copia local.
* La copia de un inquilino, una exportación de inquilino (`denis tenant export`) y el paquete de soporte nunca lo contienen; la copia de una
  instalación importada como inquilino (`denis tenant import`) pierde su parte de control al entrar. La copia que se hace
  antes de una actualización (`denis-before-…`) tampoco lo contiene: es la copia de vuelta atrás de un archivo de base de datos, y una
  vuelta atrás automática nunca restaura `control.db` (un DENIS más antiguo abre un `control.db` más nuevo).
* Una copia también necesita espacio para él: el doble de la base de datos sin sus líneas de conexión **más el doble** del almacén de control.
* **Un almacén de control que no puede tomarse no detiene la copia de la base de datos.** Cuando falla la instantánea
  (`control.db` dañado, ilegible, ocupado más de 10 segundos, o mayor que los 256 MiB que lee una restauración), la
  copia se hace sin la parte de control, y esto nunca es silencioso: el archivo de copia lo registra (con el motivo), la
  respuesta de *Copiar ahora* lleva `control_part: "missing"`, `denis backup` lo dice, el registro de auditoría tiene
  `backup.control_part_missing` con el nombre de la copia y el motivo, y Estado muestra la advertencia
  `backup_without_control_part` hasta que una copia vuelva a llevar el almacén de control. La restauración de una copia así restaura la
  base de datos, deja `control.db` como está y dice por qué falta la parte.
* **PostgreSQL:** los datos de control son el esquema `denis_control` de la propia base de datos, así que no se añade nada a un
  archivo de copia. La copia que se hace antes de una actualización vuelca `denis_control` junto con todo lo demás; la copia de la consola (y por tanto
  la copia que se envía con `--backup-upstream`) vuelca solo el esquema propio del almacén, así que **`denis_control` no está en ella**: en
  PostgreSQL los datos de control los conserva el volcado anterior a una actualización y la copia propia de la base de datos (por ejemplo, la del
  servicio gestionado). Desde la 4.10.1 la copia desde la consola de una instalación PostgreSQL no se envía a ningún MSP, consulte
  [Implementación](deployment.md#msp-conservar-una-copia-de-las-copias-de-seguridad-de-un-cliente). Esto está documentado, no se cambia en la 4.9.0, y la copia de `denis_control` en PostgreSQL no se
  ha ejecutado en un servidor PostgreSQL real.

**Restaure con `denis restore` (4.9.0)**, con DENIS detenido. Ejecútelo como el usuario con el que se ejecuta el servicio: para la
instalación empaquetada (el servicio se ejecuta como `denis`):

```bash
sudo systemctl stop denis
sudo -u denis denis restore /var/lib/denis/backups/denis-manual-20261216T020000Z.db --db /var/lib/denis/denis.db
```

(Alpine con OpenRC: `rc-service denis stop`, y luego `su -s /bin/sh denis -c 'denis restore … --db /var/lib/denis/denis.db'`.)
El archivo de copia debe poder leerlo ese usuario (copie uno de otro sitio a `/var/lib/denis/backups/` y
haga `chown denis:`).

* **El usuario.** Ejecutada por root (u otro usuario) sobre datos que pertenecen al usuario del servicio, la restauración se rechaza antes de
  tocar nada (`restore_wrong_user`), con la orden que hay que ejecutar en su lugar: los archivos que pondría en su sitio
  pertenecerían a root, legibles solo por root, y el servicio no podría abrirlos. Un rechazo `run_lock_invalid` (un archivo de bloqueo
  de otro usuario, o uno que otros pueden leer) suele tener la misma causa: ejecute la orden como el usuario del servicio, no
  elimine el archivo de bloqueo.
* **El directorio de datos.** La restauración usa el mismo directorio de datos que `denis run`: `--data-dir`, si no `DENIS_DATA_DIR`,
  si no la carpeta de la base de datos. Si el servicio obtiene su directorio de datos de `/etc/denis/env` (`DENIS_DATA_DIR`) o
  de su línea de órdenes, indique la misma carpeta con `--data-dir` (ese archivo no lo lee una shell). Cuando la carpeta
  se toma solo de la carpeta de la base de datos y no tiene `control.db` ni `secrets.key` junto a una base de datos existente,
  no es la carpeta que usa el servicio, y la restauración se detiene (`restore_data_dir_unsure`): nómbrela con `--data-dir`.
* **PostgreSQL.** Con `DENIS_DATABASE_URL` definido la restauración se rechaza (`restore_postgres`): una instalación PostgreSQL
  se restaura con `pg_restore --clean` (como en [Actualizaciones](updates.md)), y un `control.db` de SQLite escrito en su carpeta de datos
  detendría el siguiente arranque. Sin esa variable la orden no puede distinguir la carpeta de datos de una instalación PostgreSQL:
  no la ejecute allí.
* Se rechaza mientras un DENIS funciona sobre estos datos (`already_running`). Mantiene el bloqueo de ejecución hasta terminar, así que ninguno arranca
  entretanto.
* Todo se comprueba **antes de sustituir nada**: un archivo SQLite (`backup_unreadable`), `integrity_check`
  (`backup_damaged`, y desde la 4.10.1 ninguna vista, disparador, tabla virtual ni columna calculada que no sea propia de DENIS: `backup_schema_unknown`), una base de datos de DENIS (`backup_not_denis`) de un esquema que esta versión conoce (`backup_too_new`), la
  base de datos propia de la instalación y no la de un inquilino (`backup_of_a_tenant`: impórtela con `denis tenant import`); y la
  parte de control: su suma de comprobación, `integrity_check`, las tablas de un almacén de control (`control_part_damaged`) y un formato y
  esquema que esta versión conoce (`control_part_too_new`). Un rechazo no cambia nada.
* El archivo de copia no puede ser uno de los archivos que la restauración sustituye o escribe (la base de datos, `control.db`, sus
  `-wal` y `-shm`, `restore.journal`, `restore.staging`, o un archivo preparado o conservado de una restauración que se detuvo a
  medias): tal restauración se rechaza antes de tocar nada (`restore_input_collides`); copie antes la copia a otro
  nombre.
* Los dos archivos se escriben primero junto a sus destinos con nombres propios de esta restauración
  (`denis.db.restoring-<time>-<process>`, `control.db.restoring-<time>-<process>`; un archivo que usted haya llamado
  `denis.db.restoring` nunca se toca), enumerados en `restore.staging` en el directorio de datos antes de crear cada uno. Una
  restauración detenida antes de su diario los deja; la siguiente restauración elimina exactamente los archivos que nombra esa lista (una lista
  que no puede leerse se elimina y sus archivos se dejan, y se dice en el registro). Solo entonces los archivos
  en su sitio (con sus `-wal` y `-shm`) se renombran a `denis.db.before-restore-<time>` y
  `control.db.before-restore-<time>`, **se conservan**, y los restaurados se renombran a su sitio. Elimine los archivos conservados cuando el
  DENIS restaurado funcione; hasta entonces la restauración puede revertirse renombrándolos de vuelta (con DENIS detenido).
* Un error durante los cambios de nombre devuelve todos los archivos a su sitio de inmediato. Si la restauración se detiene a medias (un corte de energía, una muerte forzada),
  el archivo `restore.journal` queda en el directorio de datos y `denis run` se niega a arrancar (`restore_unfinished`):
  `denis restore --undo` devuelve todos los archivos que estaban, o ejecutar `denis restore` de nuevo deshace primero la detenida
  y después restaura. El diario nombra cada archivo con su ruta completa, así que `--undo` funciona desde cualquier carpeta. Si la
  base de datos no está ni con su propio nombre ni con el nombre con que se conservó, `--undo` no cambia nada, conserva el diario y
  se rechaza (`restore_undo_files_missing`), también cuando ha desaparecido el archivo `-wal` que pertenecía a una
  base de datos ya apartada (sus últimos cambios pueden estar solo ahí): devuelva a mano los archivos
  `*.before-restore-*` (cada uno sobre el nombre anterior a
  `.before-restore`) y después elimine `restore.journal`.
* Si todo se puso en su sitio pero después no se pudo eliminar `restore.journal`, la respuesta dice que la restauración está
  completa (`restore_journal_left`): elimine `restore.journal` a mano. **No** ejecute entonces `--undo`: volvería a poner los
  archivos antiguos.
* **Una copia sin parte de control** (hecha antes de la 4.9.0, o `denis-before-…`) restaura solo la base de datos y deja el
  `control.db` actual como está; la orden lo dice.
* **Qué recupera la parte de control y qué quita (un punto sin retorno una vez eliminados los archivos conservados).** Los
  operadores, sus pertenencias y segundos factores, los clientes remotos, las claves de firma de enlace, los inquilinos y sus nombres
  de host, y los ajustes del MSP son los de la copia. Los operadores eliminados desde entonces vuelven (revíselos, como los usuarios de
  la parte de la base de datos); los operadores, clientes e inquilinos añadidos desde entonces desaparecen. Un cliente emparejado después de la copia debe emparejarse
  de nuevo; tras una rotación de clave posterior a la copia, los clientes que ya siguen la clave nueva deben emparejarse de nuevo. Nadie queda
  con la sesión iniciada. La orden enumera los inquilinos que el almacén restaurado nombra y cuya base de datos no está en `tenants/`: el siguiente arranque
  de DENIS crea una base de datos **nueva y vacía** para cada uno (sus datos no están), así que devuelva el archivo del inquilino como
  `tenants/<id>.db` antes de arrancar DENIS, o elimine el inquilino (`denis tenant delete <id>`). También enumera las bases de datos
  de inquilino en `tenants/` que el almacén restaurado no nombra: se dejan como están; para recuperar una, muévala
  primero fuera de `tenants/` y después `denis tenant import <id> <file>` (la importación rechaza un archivo que ya esté en su propio
  destino).
* **Sobre la clave de otra instalación** (una máquina nueva sin el `secrets.key` antiguo): los valores sellados se conservan, nunca
  se eliminan ni se abren en claro. Un operador cuya aplicación de autenticación no se abre no puede iniciar sesión con un código (el
  segundo paso nunca se omite) hasta `denis operator reset-factors <name>`, y entonces se inscribe de nuevo; las claves de acceso siguen funcionando.
  Una clave de firma de enlace que no se abre no firma nada: devuelva el `secrets.key` antiguo, o ejecute
  `denis msp key rotate --revoke-old` y empareje de nuevo a cada cliente. La orden, el registro y la entrada de auditoría
  `control.secrets.reentry_required` (en la base de datos restaurada) nombran los operadores y cuentan las claves; toda restauración
  escribe la entrada de auditoría `backup.restore`. Sin ningún `secrets.key` en el directorio de datos, la orden dice que no puede
  saber si los valores sellados se abren; devuelva la clave de la instalación **antes** de arrancar: un arranque sin
  `secrets.key` crea una clave nueva cuando la base de datos no contiene ningún valor sellado, y entonces los valores sellados del
  almacén de control restaurado no se abren (los operadores necesitan `denis operator reset-factors`, las claves de enlace no firman nada).

* Los archivos `*.before-restore-<time>` conservados contienen todo lo que contenían la base de datos y el almacén de control, incluidas las sesiones
  de inicio de sesión, y DENIS no los enumera ni los cuenta en ninguna parte: elimínelos cuando el DENIS restaurado funcione.

**Restaurar copiando el archivo** (solo la base de datos, como antes de la 4.9.0): detenga DENIS (nunca copie sobre la base de datos de un DENIS en marcha), elimine `denis.db-wal` y `denis.db-shm`
junto a la base de datos si están (pertenecen a la base de datos que se sustituye, y SQLite los aplicaría al
archivo restaurado), copie la copia de seguridad sobre el archivo de base de datos (`denis.db`) e inicie DENIS. Esto deja `control.db` como está:
la parte de control del archivo copiado no se usa (la usa `denis restore`). Una restauración recupera las cuentas
y los tokens tal como estaban cuando se hizo la copia: revise después los usuarios. Los tokens de API, los tokens de agente y las invitaciones que
se revocaron después de hacer la copia se revocan de nuevo al arrancar (vea más abajo el diario de revocaciones).

**Bloqueos de la antigua solicitud de bloqueo en una copia restaurada (4.9.0).** Una copia hecha por la 4.6 o anterior puede contener bloqueos
creados con la propia solicitud de bloqueo de un conector que todavía estén vigentes. En el arranque tras la restauración, DENIS convierte los bloqueos de clientes
de UniFi en acciones ordinarias y marca cualquier otro registro de ese tipo como *Requiere atención*; Estado nombra cada uno (número de registro,
lo que bloquea, conector). DENIS ya no los libera por sí mismo: libere a mano el bloqueo en el dispositivo y después cierre el
registro en *Red* → *Respuesta* → *Bloqueado actualmente por DENIS* con *Resuelto a mano* (un motivo, su contraseña y la
casilla). Consulte [Acciones sin hora de fin](enforcement.md#acciones-sin-hora-de-fin-470).

Lo que una restauración no puede recuperar, y lo que DENIS nota (4.5):

* **Sin sesiones.** Una copia no contiene sesiones de inicio de sesión (se dejan fuera), así que un archivo restaurado no
  deja a nadie con la sesión iniciada.
* **Se reconoce una copia antigua.** DENIS mantiene un número de generación en la base de datos y en el archivo `db-generation` del
  directorio de datos, y lo avanza en cada arranque y cada vez que se quita una credencial (un token de API o de agente
  revocado, un usuario desactivado, degradado o eliminado, una contraseña restablecida o cambiada, una clave de acceso o aplicación de autenticación quitada).
  Cuando un arranque encuentra la base de datos por detrás del directorio de datos (se devolvió una copia antigua), terminan todas las sesiones, y también todos los enlaces a un informe compartido (4.10.1: uno que se terminó después de la copia volvería a funcionar; cree de nuevo los que necesite), el registro
  lo dice con un error, el registro de auditoría tiene `store.restore_detected`, y el ajuste `store.restored_from_older_copy`
  registra cuándo; la página Estado lo muestra durante 30 días. Revise entonces lo que la copia trajo de vuelta: los usuarios eliminados y las claves de acceso o aplicaciones de autenticación quitadas han vuelto, los códigos de recuperación usados funcionan de nuevo. Revóquelos o
  quítelos una vez más. Una restauración sobre un directorio de datos nuevo (sin archivo `db-generation`) no se reconoce. Un
  volcado de PostgreSQL hecho por DENIS también deja fuera las sesiones (la tabla está, vacía).
* **Los tokens e invitaciones revocados siguen revocados (4.5.2).** Toda revocación de un token de API, un token de agente (también el que
  quita una rotación o un alta reintentada) o una invitación (revocada, reclamada, con todos sus usos consumidos) se añade además a
  `revoked.journal` en el directorio de datos, **fuera de la base de datos y por tanto fuera de toda copia**. Contiene una línea por
  revocación: el tipo, el SHA-256 que ya conserva la tabla de tokens (o del id de invitación), la hora y un `ok` de cierre;
  nunca un token. Una línea solo se lee cuando está completa (todos los campos, el `ok`, el salto de línea): una línea cortada por un
  fallo o un disco lleno se ignora. La línea se escribe **antes** de confirmar la revocación en la base de datos, así que un fallo
  puede dejar una línea sin revocación (inofensivo) pero no una revocación sin su línea; si no se puede escribir el diario,
  la revocación se hace igualmente y la página Estado lo dice.
  El archivo es privado (modo 600), solo se le añade, y se conservan las 10 000 revocaciones más recientes. Añadir y reescribir
  toman un archivo de bloqueo (`revoked.journal.lock`) a su lado, así que la consola y una herramienta de línea de órdenes pueden ejecutarse a la vez. En cada
  arranque DENIS lo abre solo si es un archivo normal del usuario de DENIS (o de root) que nadie más puede leer ni escribir (nunca
  a través de un enlace), lo lee y revoca de nuevo lo que la base de datos tenga abierto; el registro lo dice con un error y el registro
  de auditoría tiene `tokens.revocations_reapplied` con los recuentos. Un token que la base de datos se negó a revocar de nuevo se **rechaza**
  hasta que un arranque posterior lo consiga, y Estado y el registro de auditoría (`tokens.revocation_replay_incomplete`) lo dicen; un diario que no
  puede leerse o no es válido se muestra en Estado y en el registro de auditoría de la misma forma (las credenciales que habría nombrado no se
  conocen entonces: revise los tokens). `denis serve` y `denis demo`, que abren una copia para verla, también reproducen el diario. Así que un
  token revocado después de la copia se revoca de nuevo tras restaurar la copia. Lo que **no** cubre: una restauración sobre un
  directorio de datos sin el diario (una máquina nueva; copie `revoked.journal` junto con `secrets.key` si mueve el directorio
  de datos), revocaciones más antiguas que las 10 000 más recientes, tokens cuya validez solo se acortó por una rotación, un código de alta
  de varios usos que se usó algunas veces pero no todas, y (en la 4.5.2) la línea de una invitación que se cierra, que
  se escribe justo después de guardar la invitación. Los usuarios eliminados, las claves de acceso, las aplicaciones de autenticación y los códigos de recuperación tampoco están en el
  diario (ver arriba).
  El diario lo escriben la consola y las herramientas de línea de órdenes que revocan algo (`denis agent-token`,
  `denis user`, `denis msp ...`; encuentran el directorio de datos por `--data-dir` o la carpeta de `--db`; un proceso que
  no lo conoce lo dice una vez en el registro), y se aplica a la base de datos de cada inquilino cuando ese inquilino se abre, no
  solo a la predeterminada. **En un par PostgreSQL cada nodo tiene su propio `revoked.journal`**: una revocación hecha a través
  del nodo A está solo en el archivo de A, y una restauración de la base de datos seguida de un arranque en B no la conocería. Antes de restaurar
  un volcado PostgreSQL, fusione los dos archivos en ambos nodos. En una carpeta con `a/revoked.journal` y `b/revoked.journal`
  (copias de los archivos de los dos nodos), ejecute
  `cat a/revoked.journal b/revoked.journal | sort -k4,4nr | awk '!seen[$2 " " $3]++' | sort -k4,4n > merged`
  (se conserva la hora más reciente por revocación, las más antiguas primero), copie `merged` sobre `revoked.journal` en cada nodo y ponga modo 600.
  DENIS no lo hace por sí mismo: cualquier copia guardada en la
  base de datos se desharía con la misma restauración a la que debe sobrevivir. Una línea cortada por un disco lleno o un fallo se
  cierra con un salto de línea antes de escribir la siguiente (y sigue ignorada), un byte que no es texto solo estropea su propia línea,
  y un diario que no puede leerse se registra como error al arrancar.
  **Lo que garantiza el diario, y lo que ve un operador (4.5.3).**
  * *Primero el diario, a propósito.* La línea se escribe antes de confirmar la revocación. Si la confirmación falla después (o el
    proceso muere entre las dos), la línea sigue siendo válida, y el siguiente arranque revoca ese token, aunque la revocación
    nunca se confirmara. Es la opción de fallo cerrado: una revocación nunca se pierde por una restauración. Puede verlo: el token
    sigue funcionando hasta ese arranque, y la entrada de auditoría del arranque `tokens.revocations_reapplied` tiene
    `restore_detected: false` (dice `true` solo cuando el arranque además reconoció una copia antigua de la base de datos). Si volvió a emitir
    un token y el sustituto nunca se entregó, repita la emisión tras un arranque así.
  * *Una revocación que no pudo anotarse en el diario* (disco lleno, permisos erróneos, u otro proceso con el bloqueo durante
    más de 5 segundos) se hace igualmente, porque un token robado siempre debe poder revocarse. Nunca es silenciosa: el registro tiene
    un error, la página Estado avisa hasta que DENIS se reinicie, la entrada de auditoría de la llamada de consola que revoca el token tiene
    `journaled: false`, y la respuesta lleva la cabecera `X-Denis-Journal: not-written`. Ese token NO está protegido
    frente a una restauración hasta que se revoque una vez más con un diario escribible.
  * *El bloqueo está acotado.* `revoked.journal.lock` se abre sin seguir un enlace (debe ser un archivo normal del
    usuario de DENIS, modo 600, un solo nombre; cualquier otra cosa se rechaza con un error, nunca se espera por ella) y se espera como máximo 5
    segundos en todas las plataformas (`flock` en Unix, `LockFileEx` en Windows). Un proceso detenido o atascado que lo tenga retrasa una
    revocación como mucho esos segundos; el arranque nunca lo espera, porque la reproducción solo lee el diario y una
    línea que ya está en el diario no se vuelve a escribir.
  * *Repetir la reproducción es seguro.* Arrancar dos veces no cambia nada la segunda vez: ninguna segunda entrada de auditoría, ninguna segunda
    línea de diario.
  * *La compactación* conserva las 10 000 revocaciones distintas más recientes **por hora** (la línea posterior gana un empate) y las escribe de la más
    antigua a la más reciente, y después vuelca la carpeta; un diario fusionado de dos nodos en cualquier orden conserva las líneas correctas.
  * *Una reproducción que no puede demostrar que fue completa* se muestra, nunca se da por limpia: Estado y la entrada de auditoría
    `tokens.revocation_replay_incomplete` lo dicen cuando el diario no puede leerse, cuando una credencial no pudo revocarse
    de nuevo (se rechaza hasta que se pueda, por almacén; incluido el token de arranque de una invitación), o cuando los registros de
    invitaciones no pudieron leerse por completo (`invitations_unverified`). **Qué hacer entonces:** arregle la causa que nombra el registro (el
    propietario y el modo del archivo, la base de datos), reinicie DENIS y compruebe que la advertencia ha desaparecido. Mientras no desaparezca, trate
    cada token y código de alta o de enlace como posiblemente abierto tras una restauración: revoque y vuelva a emitir los tokens de API y de agente
    en los que confía, y elimine los códigos de alta y de enlace abiertos (Sitios, Añadir agente) que no reconozca. Si el diario se
    pierde para siempre, no hay nada que reproducir: revise los tokens a mano.
* **La clave secreta.** `secrets.key` no está en las copias de la base de datos. Cuando falta al arrancar y la base de datos contiene
  valores sellados con una clave (credenciales de integraciones, secretos de aplicaciones de autenticación, la clave de datos), DENIS se niega a arrancar
  y lo dice, en lugar de crear una clave nueva que no podría abrir ninguno (4.5; antes se creaba en silencio una clave nueva).
  Devuelva el `secrets.key` de la instalación al directorio de datos (modo 0600) y arranque de nuevo. Una base de datos sin nada
  sellado sigue recibiendo una clave nueva en su primer arranque, como antes. Pruebe una restauración una vez
antes de necesitarla: `denis serve --db /backups/denis-2026-09-21.db` abre una copia en una consola **sin
capturar nada**, así que puede comprobarla con seguridad (ver más abajo).

## Conservar los datos en otro disco: `denis storage` (4.10.0, experimental)

DENIS guarda sus datos en una carpeta (empaquetado: `/var/lib/denis`). `denis storage` puede mover los datos a una carpeta en otro
disco del mismo equipo, y de vuelta. **Mover los datos es experimental**: nada se mueve hasta que un administrador pide un
traslado con una frase escrita y una contraseña. Puede hacerse en la consola ([más abajo](#almacenamiento-en-la-consola-ajustes-datos-almacenamiento-y-discos)), con la
línea de órdenes o con la [API](api.md#almacenamiento-4100-experimental). Se probó con una parada después de cada paso del
traslado, pero todavía no en hardware real con un segundo disco.

Lo que se mueve: `denis.db`, `control.db`, las bases de datos y carpetas de los inquilinos, `backups`, los archivos GeoIP y las compilaciones de agente.
Lo que se queda en la carpeta donde estaba (la *carpeta del sistema*): `secrets.key`, el registro de revocaciones, el certificado y el
pequeño archivo `storage.json`, que dice dónde están los datos. Por tanto, la clave nunca está en el disco cuyos valores abre.

```bash
denis storage status                      # where everything is, how the last move ended, which old copies are kept
denis storage move --to /mnt/disk2/denis  # DENIS makes /mnt/disk2/denis/denis-data
denis storage move --to home              # back to the system folder
denis storage backups --to /mnt/disk2/denis  # only the backups, see below
denis storage cancel                      # take back a move that has not begun
denis storage use-old-copy                # the other disk is lost: use the copy the move left
denis storage remove-old-copy             # delete the old copies
```

Ejecute las órdenes como el usuario con el que se ejecuta DENIS, con el mismo `--db` (y `--data-dir`) que el servicio:
`sudo systemctl stop denis`, y luego `sudo -u denis denis storage move --to /mnt/disk2/denis --db /var/lib/denis/denis.db`.
Si el servicio obtiene su directorio de datos de `/etc/denis/env` (`DENIS_DATA_DIR`), indique esa carpeta con `--data-dir`: ninguna shell lee
ese archivo. `storage move` y `storage backups` se detienen cuando la carpeta no tiene `secrets.key` (`storage_data_dir_unsure`), porque entonces no
es la carpeta que usa el servicio. Las órdenes que imprime `install.sh --storage` tienen la carpeta correcta.

* **Antes.** Haga una copia de seguridad y prepare el disco (siguiente parte). Se rechazan las unidades de red, FAT, exFAT y NTFS, y los sistemas de archivos en
  memoria. Sin la preparación, el servicio systemd empaquetado no puede escribir en el disco, y DENIS no arranca
  después del traslado (`storage_read_only`).
  El [reinicio automático](host-care.md) puede quedarse activado: DENIS le dice al principio de su arranque que está arrancando, y este
  espera hasta que DENIS funciona (4.10.1).
* **Durante.** DENIS está detenido y no vigila la red mientras se copian los datos: minutos, según su tamaño. Cada
  archivo se compara con su origen y cada base de datos se comprueba antes de usar la copia. El cambio en sí es una sola escritura de
  `storage.json`. Si el traslado falla, o el equipo se queda sin energía, DENIS sigue con los datos donde estaban; `status` y el
  registro de auditoría (`storage.moved`, `storage.move_failed`) dicen cómo terminó. Los demás cambios también se auditan, desde la línea de órdenes y la API: `storage.move_cancelled`,
  `storage.old_copy_removed`, `storage.backup_place_changed`, y `storage.move_requested` para un traslado pedido a través de la API. Un traslado interrumpido no se repite por sí solo.
* **Después.** La copia antigua permanece con otros nombres (`denis.db.moved-<time>`, etc.) hasta que la elimine. Está desactualizada
  desde el primer minuto. Con los nombres antiguos `denis.db` y `control.db` hay ahora un archivo de texto corto. Déjelo ahí: hace que
  un DENIS que no encuentre `storage.json`, o una versión anterior, se detenga en lugar de arrancar con una base de datos vacía.
  Un segundo traslado espera hasta que todos los archivos de la última copia antigua tengan sus otros nombres (`storage_old_copy_not_aside`). Cada arranque de DENIS lo intenta
  de nuevo y su registro dice qué lo impide. Si la copia antigua estaba en un disco perdido para siempre, cree una carpeta vacía en la ruta donde estaba
  y ejecute `denis storage remove-old-copy`.
* **El disco no está.** DENIS no arranca (`storage_not_mounted`) y no escribe nada en el disco del sistema. Monte el disco
  y arranque de nuevo. Si el disco se perdió, restaure una copia de seguridad o ejecute `denis storage use-old-copy`: todo lo registrado desde el
  traslado falta en esa copia. Los bloqueos y cuarentenas establecidos después de ese momento no le son conocidos: compruébelos en el equipo.
  Si los datos estaban en la carpeta del sistema cuando usa una copia antigua de otro disco, lo que había allí se conserva como la nueva copia antigua.
* **El disco desaparece mientras DENIS funciona.** DENIS comprueba cada minuto el disco de sus datos. Cuando ha desaparecido (tres comprobaciones seguidas, separadas 5 segundos, o
  sin respuesta), DENIS escribe en su registro un error con el código `storage_lost`, envía un mensaje a cada canal de notificación
  habilitado y se detiene con un error, para que no se escriba nada en el disco del sistema en su lugar. El mensaje es un intento sin garantías: se envía con los ajustes que DENIS
  guarda en memoria, dispone de 10 segundos y no se repite. Ignora la puntuación mínima de un canal, su política y el modo de mantenimiento. Un cambio de los
  canales cuenta para él en un minuto. Desde la pérdida hasta el final pasan menos de dos minutos, menos de tres cuando el
  disco se cuelga. Un gestor de servicios que reinicie DENIS obtiene `storage_not_mounted` hasta que el disco vuelva.
  No hay entrada de auditoría, porque el registro de auditoría está en ese disco. Un agente (`denis agent`) se detiene de la misma forma sin un mensaje
  propio; su maestro comunica que se quedó en silencio.
* **El disco pasó a ser de solo lectura mientras DENIS funciona.** DENIS sigue, pero no puede guardar nada; Estado lo dice (`storage_read_only`).
* **Volver a una versión anterior a la 4.10.0.** Devuelva antes los datos a casa. La versión anterior no puede leer `storage.json`; se detiene en
  el archivo de texto.
* **PostgreSQL.** La base de datos está en su servidor, así que los datos no pueden moverse fuera (`storage_database_external`). Los datos que se
  movieron antes del cambio a PostgreSQL pueden devolverse; indique `--database-url` y detenga todos los nodos que usen la carpeta.
* **No se mueven:** una base de datos que no está en la propia carpeta de datos (`storage_database_elsewhere`), los archivos que conservó una restauración
  (`*.before-restore-*`), y nada que DENIS no haya creado. Los enlaces en la carpeta de datos se rechazan (`storage_source_not_plain`).
  Tras un traslado desde otro disco, esos archivos están en la carpeta de la copia antigua y se eliminan con ella.

### Almacenamiento en la consola: Ajustes, Datos, Almacenamiento y discos

Un administrador de toda la instalación, con sesión en su consola principal (no con un token de API, no a través de un MSP, no la
consola de un inquilino), ve la tarjeta **Almacenamiento y discos** en Ajustes, Datos (dirección `#settings/storage`; la búsqueda de Ajustes
la encuentra). Muestra para los datos y para las copias de seguridad dónde están, el disco (sistema de archivos, espacio libre), el tamaño que usa DENIS,
los problemas, un traslado que se pidió, cómo terminó el último traslado, las copias antiguas, los lugares donde antes se guardaban copias y los
demás discos del equipo. Un tamaño o recuento que DENIS no puede leer se muestra como *no se sabe*, nunca como ninguno.

* **Comprobar** (en cada cuadro de diálogo) ejecuta las mismas comprobaciones que un cambio, y no cambia nada.
* **Mover los datos a otro disco** y **Devolver los datos al disco del sistema** (Experimental) piden la frase escrita que muestra el
  diálogo y su contraseña (una cuenta con inicio de sesión único o solo con una clave de acceso necesita en su lugar un inicio de sesión de los últimos 10
  minutos). DENIS se reinicia y copia los datos; la página espera y dice cómo terminó. **Cancelar el traslado** retira un traslado
  que no ha empezado. **Eliminar las copias antiguas** las borra para siempre.
* **Guardar las copias en otro disco** y **Volver a guardar las copias con los datos** tienen efecto de inmediato.
* Prepare antes el disco (siguiente parte); la tarjeta nombra la orden del instalador cuando no aparece ningún disco utilizable.

En Ajustes, Datos, Copias de seguridad, una copia de un lugar anterior está marcada, y la lista dice cuándo un lugar no puede leerse. Las advertencias
de Estado sobre los discos tienen un botón que abre la tarjeta.

### Preparar el disco: `install.sh --storage` (4.10.0)

Ni DENIS ni su instalador formatean, particionan ni montan un disco. Esa es su parte, una sola vez:

1. Ponga un sistema de archivos en el disco (ext4 o xfs, por ejemplo) y cree la carpeta donde se montará: `sudo mkdir -p /mnt/disk2`.
2. Añádalo a `/etc/fstab` por su UUID (`lsblk -f` lo muestra), con `nofail`, para que el equipo arranque también sin el disco:
   `UUID=<uuid> /mnt/disk2 ext4 defaults,nofail,x-systemd.device-timeout=30s 0 2`
3. `sudo systemctl daemon-reload && sudo mount /mnt/disk2`, y entonces `findmnt /mnt/disk2` debe mostrar el disco.
4. Con el [instalador](deployment.md) de la 4.10.0 o posterior: `sudo bash install.sh --storage /mnt/disk2/denis`

El paso 4 crea la carpeta, se la da al usuario `denis` (modo 700) y, con systemd, permite al servicio escribir allí con el
complemento `/etc/systemd/system/denis.service.d/storage.conf`. DENIS se reinicia si está en marcha. Donde está instalado DENIS 4.10.0 o posterior, no se
descarga ni se actualiza nada; un DENIS más antiguo, o un equipo sin él, recibe la instalación o actualización como de costumbre. No se mueve ningún dato:
el instalador imprime las órdenes del paso siguiente. `--dry-run` solo comprueba. Ejecútelo de nuevo para un segundo disco; las actualizaciones posteriores conservan el complemento.

* **Qué carpeta.** La ruta completa, en un disco montado que no sea el del sistema. Solo se crea la última carpeta de la ruta. Si
  indica el propio punto de montaje, DENIS recibe en él la carpeta `denis`. Cada carpeta por encima debe pertenecer a root, ser escribible
  solo por root y dejar pasar a los demás (modo 755). Se rechazan: un enlace en cualquier parte de la ruta, carpetas del sistema, `/home`, `/tmp` y `/run` (el
  servicio no las ve como usted), comillas, `\`, `%`, `$` y acentos graves en la ruta, y una carpeta con archivos de otra persona. Un espacio
  en la ruta es posible.
* **Si el disco no está en un arranque del equipo.** El servicio espera el montaje y después arranca de todos modos: sin el disco
  de las copias DENIS funciona y solo fallan las copias; sin el disco de los datos el propio DENIS se niega y el registro dice por qué. Después
  de montar el disco, ejecute `sudo systemctl reset-failed denis; sudo systemctl restart denis`, para que el servicio pueda escribir en él.
* **A mano** (una instalación sin el instalador): `sudo install -d -o denis -g denis -m 700 /mnt/disk2/denis`, y
  `sudo systemctl edit denis` con `[Service]` y `ReadWritePaths=-/mnt/disk2/denis`, y después un reinicio.
* **OpenRC (Alpine), `--no-service`:** la carpeta es todo lo que hace falta. **Docker:** consulte [Docker](docker.md#datos-o-copias-de-seguridad-en-otro-disco).
* **Desinstalar.** `--uninstall` lo conserva todo. `--uninstall --purge` elimina `/var/lib/denis`, con la clave, y **deja y
  nombra** lo que está en otros discos, y una carpeta del sistema propia (`DENIS_DATA_DIR` en `/etc/denis/env`). Solo `--uninstall --purge --purge-storage` elimina también allí las carpetas de DENIS (`denis-data`,
  `denis-backups` y copias antiguas, ningún otro archivo). Si uno de los discos no está montado, o una carpeta no es de esta instalación, se detiene antes de
  eliminar nada.
* **Una versión anterior.** El instalador rechaza `--version` anterior a la 4.10.0 mientras los datos estén en otro disco: devuelva antes los datos a casa.

Cuán seguros estamos: los pasos del instalador se probaron con sustitutos de las órdenes del sistema. Cómo se comporta systemd con un disco que está
ausente o lento en el arranque es una mejor estimación hasta que se compruebe en hardware real.

### Copias de seguridad en otro disco (4.10.0, experimental)

Las copias pueden ir a un disco propio; los datos se quedan donde están, y DENIS sigue funcionando:

```bash
denis storage backups --to /mnt/disk2/denis   # DENIS makes /mnt/disk2/denis/denis-backups (also: Settings, Data, Storage and disks)
denis storage backups --to home               # new backups go to the data's own folder again
denis storage status                          # the place in use, and the places used before
```

Es experimental porque todavía no se ha comprobado en hardware real con un segundo disco. Las reglas para la carpeta son las
de un traslado de los datos (montada, vacía, propiedad del usuario con el que se ejecuta DENIS, modo 700, un sistema de archivos local, no el disco del sistema).
Prepare también aquí antes el disco (`sudo bash install.sh --storage /mnt/disk2/denis`, la parte anterior);
sin ello, el servicio systemd empaquetado puede no poder escribir allí: toda copia falla y Estado lo dice.

* **Lo que va allí.** Toda copia hecha desde entonces, a mano o según el horario: la propia de la instalación (SQLite o un
  volcado de PostgreSQL), las de cada inquilino (`denis-backups/of-tenants/<tenant>/`) y, en un MSP, las copias que suben los clientes y
  agentes (`denis-backups/from-agents/<agent>/`). `denis backup <file>` escribe en el archivo que usted nombre, como antes.
* **Lo que se queda.** Las copias previas a una actualización o migración (`denis-before-…`) se quedan en la carpeta `backups` de los datos: volver
  a la versión anterior debe funcionar sin el otro disco. Las copias existentes no se copian ni se eliminan. La consola
  sigue enumerándolas, descargándolas y eliminándolas. El horario cuenta y elimina solo lo que está en el lugar en uso, así que las copias de un
  lugar anterior permanecen hasta que una persona las elimine. La primera copia programada en un lugar nuevo se hace en la siguiente comprobación, en
  unos 15 minutos. El límite de copias subidas cuenta solo el lugar en uso.
* **El disco no está, o pasó a ser de solo lectura.** DENIS arranca y vigila la red como antes. No se hace ninguna copia y
  **ninguna se escribe en otro lugar**; no se crea nada bajo la carpeta de montaje vacía. *Copiar ahora* responde
  `backup_place_unavailable`, una copia programada se comunica como fallida y se reintenta cada 15 minutos, una subida se rechaza
  con `503`, el registro de auditoría recibe `backup.failed` y Estado avisa (`backup_place_unavailable`). La lista muestra lo que hay en los
  lugares que se pueden leer. Conecte el disco, o cambie el lugar; ninguna de las dos cosas necesita reiniciar.
* **Restaurar.** `denis restore <file>` toma cualquier archivo de copia, de cualquier disco, y no necesita el lugar de copias.
* **En el mismo disco que los datos.** Si los datos se movieron a otro disco, `--to home` significa la carpeta `backups` de los datos en ese
  disco. La orden lo dice cuando la carpeta elegida está en el mismo disco que los datos movidos: una copia así no sobrevive al disco.
* **Dos nodos (PostgreSQL).** El lugar pertenece a un equipo. Ejecute la orden en cada nodo.
* **Volver a una versión anterior a la 4.10.0.** La versión anterior no lee `storage.json`: vuelve a escribir las copias en la carpeta propia de los datos y
  no enumera las del otro disco.

## Ver una base de datos sin capturar: `denis serve`

```bash
denis serve --db copy.db --listen 127.0.0.1:8080
```

Una consola sobre una base de datos existente **sin captura, sin sondeo y sin detección**: para comprobar una copia, para
revisar datos en otra máquina, para formación y para demostraciones. Leer y editar el registro funciona;
el descubrimiento en vivo no.

## Datos de demostración, y empezar de cero (borrar todos los datos)

**Ajustes → Datos → Datos de demostración y restablecimiento** (administradores) tiene tres botones:

* **Cargar datos de demostración**: una empresa ficticia para que pueda explorar todas las pantallas. Marcada como demostración; la ignoran el
  recolector y los detectores; una franja dice que está cargada. (API: `POST /api/demo`; línea de órdenes: `denis demo load`.)
* **Eliminar datos de demostración**: elimina solo los registros de demostración. (`DELETE /api/demo`; `denis demo remove`.)
  Cargar la demostración en una consola que ya contiene datos reales es seguro, y eliminarla quita solo lo que añadió:

  * **Switches**: los tres switches de demostración se añaden solo cuando la lista de switches está vacía. Una consola con switches conserva
    su lista, sus comunidades SNMP y su topología exactamente como estaban (entonces no tiene topología de switches de demostración). La eliminación
    quita exactamente los tres switches de demostración y su topología; un switch añadido entretanto permanece. Los switches de demostración tienen además una semana de cifras de puertos inventadas para la [salud de los puertos](switches.md) (4.10.1); siguen desactivados, así que no se lee nada y no se genera ningún aviso. Se quitan con los switches.
  * **Historial de postura**: los sesenta días de historial de la demostración se escriben solo para los días que aún no tienen muestra; un día
    con una muestra real la conserva (solo se añaden las filas propias de los sitios de demostración). Mientras la demostración está cargada, la muestra diaria
    cuenta los dispositivos de demostración solo en las filas de los sitios de demostración; la fila de «todos los sitios» cuenta los dispositivos reales (en una consola
    sin nada más que la demostración cuenta la demostración). La eliminación quita solo las filas de la demostración, también las de los días en que la demostración
    estuvo cargada.
  * **Informes y el resumen de cumplimiento**: los dispositivos de demostración, sus sitios y alertas se dejan fuera cuando hay dispositivos
    reales. En una consola sin nada más que la demostración, un informe muestra la demostración, dice «Demo data.» arriba, y su
    título termina en «(demo data)».
  * Los dos sitios de la demostración no los cuenta la línea «Informes de agentes» de la página Estado.
  * **Inicios de sesión en la red y dispositivos previstos** (4.10.1): unas pocas [sesiones RADIUS](radius-accounting.md) inventadas de
    equipos de demostración (el receptor permanece apagado) y tres [dispositivos previstos](asset-management.md) en los sitios de la demostración.
    Ambos se eliminan con los sitios de la demostración.
  * **Alertas de acceso remoto** (4.10.0 «Reconocido por»): una herramienta reconocida por el contenido de una conexión y otra solo
    por su puerto, que es una conjetura.
  * **Tráfico**: la demostración llena la [página Tráfico](traffic.md) y la sección Tráfico de sus dispositivos (unas doscientas
    líneas de conexión, las relaciones que generan y los nombres consultados, durante los últimos cinco días, para los
    portátiles, los servidores de archivos y ERP, una cámara, la impresora y el cortafuegos). Las direcciones exteriores son los
    rangos de documentación (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`) y los nombres terminan en `.example`, así que
    no se consulta ni se envía nada a ningún sitio; las filas se escriben solo en la base de datos y los detectores nunca las ven,
    así que no generan ninguna alerta. Pertenecen a dispositivos de demostración, y **Eliminar datos de demostración** borra exactamente esas filas
    (las líneas de conexión de la demostración por dispositivo, las relaciones y los nombres con el dispositivo); las filas de dispositivos reales permanecen.

  Si una eliminación se detiene a medias (un error de la base de datos), la demostración sigue apareciendo como cargada; pulse **Eliminar datos de demostración** de nuevo
  para terminar: cada paso toma solo lo que aún queda.
* **Borrar todos los datos**: para cuando haya terminado de explorar, o pase de una prueba a la red real. Elimina
  **todos los dispositivos, ediciones, alertas, líneas base, registros de comunicaciones, muestras de tendencia y sitios remotos**, y (desde la 4.6.2) las
  filas importadas de directorio, nube y escáner, las pruebas de conexión, el historial de dispositivos fusionados y la caché de
  consultas de direcciones, y (desde la 4.10.1) las líneas que los dispositivos enviaron a la entrada de syslog, los recuentos horarios de captura y lo que se
  encontró para los dispositivos previstos; olvida lo que se
  aprendió (incluidos los servidores DHCP, DHCPv6 y de anuncios de router conocidos, los barredores, los pares de direcciones y los relojes de aprendizaje
  propios de las reglas) e inicia un **nuevo periodo de aprendizaje**. Conserva las cuentas de usuario y los métodos de inicio de sesión (claves de acceso, tokens de API),
  los canales de notificación, la marca, los ajustes de reglas, las zonas y políticas, las listas de amenazas, los dispositivos previstos que usted introdujo, las
  comprobaciones de servicio y sus resultados, el registro de acciones de aplicación, el registro de decisiones, los tokens de agente y el **registro de auditoría** (que registra que el borrado
  ocurrió y quién lo hizo). Debe escribir `ERASE ALL DATA` para confirmar. **No puede deshacerse: haga antes una copia de seguridad.**
  (`POST /api/data/erase` con `{"confirm": "ERASE ALL DATA"}`; con DENIS detenido, `denis erase --yes`, que también
  olvida lo aprendido. Desde la 4.6.1 `denis erase` se niega mientras DENIS funciona sobre esa base de datos, y desde la 4.10.1 también cuando
  no hay base de datos en `--db` y en una instalación PostgreSQL, donde lo hace la consola.)

**Un DENIS por base de datos (4.6.1).** `denis run` en SQLite y `denis agent` mantienen un bloqueo mientras funcionan:
`denis-run.lock` en la carpeta de datos y `<database>.run.lock` junto al archivo de base de datos. Un segundo `denis run` sobre la misma
carpeta de datos o el mismo archivo de base de datos se detiene de inmediato con «another DENIS process is already running on this data» y
no cambia nada. El bloqueo es un bloqueo del sistema operativo sobre un archivo abierto, así que desaparece cuando el proceso termina de cualquier forma (también
un fallo o un corte de energía); los archivos permanecen y se reutilizan. En un sistema de archivos que no puede bloquear (algunas unidades de red) DENIS
registra una advertencia y arranca sin la comprobación; las órdenes que necesitan DENIS detenido (`denis erase`, `denis demo`,
`denis tenant remove` y, de `denis secrets`, `migrate`, `downgrade-envelope`, `rotate-master` y `undo-v77`) se niegan ahí desde la 4.11.0
(«cannot tell whether DENIS is running on this database»), porque nada dice si está en marcha. Es intencionado: detenga DENIS, traslade
toda la carpeta de datos a un disco que ofrezca bloqueo de archivos (uno local) y ejecute allí la orden. Un par PostgreSQL no toma ese bloqueo (sus nodos pueden compartir una carpeta; decide el
bloqueo del líder en la base de datos). Si DENIS no puede configurar sus señales de parada (SIGTERM, Ctrl-C) el registro lo dice y
sigue funcionando; antes de la 4.6.1 eso parecía una parada limpia justo después del arranque.

## Retención

Cada tabla de la base de datos tiene una regla declarada de cuánto tiempo se conservan sus filas (4.6.2): *Ajustes → Datos → Retención de
datos → Qué se conserva y durante cuánto tiempo* las enumera, `GET /api/retention` las devuelve como `tables[]`, y el resumen está
en [Implementación](deployment.md#datos-copias-de-seguridad-y-retención). El registro de auditoría, el historial de segmentación y las fusiones de dispositivos se
conservan para siempre: nada los elimina todavía. De las pruebas de conexión se conservan las 200 más recientes.

*Ajustes → Datos → Retención de datos* (administradores) fija cuánto tiempo se conservan los sucesos, las alertas y las muestras de tendencia
(de 1 a 1095 días) antes de que DENIS los elimine por sí solo, en el plazo de una hora, sin reiniciar. Hasta que se guarde un valor allí
se aplica la opción `--retention-days` (90 de forma predeterminada). El registro de activos, las líneas base, los riesgos aceptados
y el registro de auditoría no se ven afectados por la retención; los informes guardados conservan los más recientes, los programados según el número
del horario y los hechos a mano 500 salvo que un administrador elija otro número (4.6.2, *Informes*; 50 antes de la 4.7.0). La misma página fija cuánto tiempo se conserva el **registro de decisiones** (quién
reconoció, resolvió o reabrió qué alerta o incidente, cuándo y por qué): 1095 días (3 años) de forma predeterminada, de 90 a 3650
días, o 0 para conservarlo para siempre. Es independiente del periodo anterior, así que una decisión todavía puede leerse después de que su alerta
se haya eliminado. Nada más elimina filas del registro de decisiones: ni eliminar o fusionar un dispositivo, ni *Borrar todos los datos*
(las filas no contienen datos personales más allá del nombre de usuario y la nota que escribió una persona).

Una alerta que pertenece a un incidente que nadie ha resuelto todavía, y ese incidente, se conservan hasta un año más allá del
periodo, para que una investigación lenta no pierda sus pruebas; pasado ese año desaparecen como todo lo demás. Esto vale en
SQLite y, desde la 4.5, también en PostgreSQL (antes, PostgreSQL los eliminaba al cumplirse el periodo). Cada depuración horaria es su propio
paso: una que falla (por ejemplo, un tiempo de espera de sentencia en una primera depuración grande en PostgreSQL) se escribe en el registro como
«pruning ... failed» y las demás se ejecutan igualmente; se reintenta a la hora siguiente. En PostgreSQL los borrados se hacen en fragmentos
de 2000 filas, como en SQLite.

El libro de los informes de agentes recibidos (4.5.4) conserva sus propios 7 días, sea cual sea el periodo anterior; por sitio como máximo
2000 filas de informes que se aplicaron enteros y como máximo 20 000 de los demás (desde la 4.6.0: las filas aplicadas ya no
desplazan los huecos) ([Huecos en lo que informó un sitio remoto](#huecos-en-lo-que-informó-un-sitio-remoto)).

El historial de estado de los puertos de los switches (4.6.0: las muestras de tráfico y errores de cada puerto y el registro de cada
lectura de un switch) tiene su propio periodo: 8 días de forma predeterminada, de 1 a 30, depurado cada hora en fragmentos. Se configura
en *Retención de datos* en la consola o mediante `port_history_days` de `PUT /api/retention`. Un valor guardado a mano fuera de 1 a 30 se lee como 8. Una fila de ajustes que no puede
leerse no depura nada esa hora. Las condiciones abiertas (un enlace vigilado que está caído) nunca se depuran por antigüedad. Con 50
switches de 48 puertos leídos cada 5 minutos, 8 días son unos 200 a 400 MB (mejor estimación, todavía no medida); consulte
[Switches](switches.md#historial-y-su-tamaño).

### Espacio para los registros de conexiones

*Ajustes → Datos → Espacio para los registros de conexiones* (4.9.0, administradores de toda la instalación) limita el espacio en disco
que pueden ocupar los registros de conexiones: las [líneas de conexión](#líneas-de-conexión) (`connection_lines`, 4.9.0), las relaciones
(`edges`) y los nombres consultados (`dns_names`) que muestran la página [Tráfico](traffic.md) y la ventana de cada dispositivo. Cuando
usan más que el límite, DENIS elimina primero los registros más antiguos hasta que usan menos del 90 % de él: **primero las líneas
de conexión más antiguas** (por su comienzo), y las relaciones y los nombres (por cuándo se vieron por última vez) solo cuando no queda ninguna línea
que pueda eliminarse, así que «este dispositivo habló con esa dirección» sigue pudiendo responderse después de que las líneas hayan desaparecido. El periodo de retención de datos anterior sigue
aplicándose: elimina el primer límite que se alcance. No están cubiertos: las conversaciones industriales (se conservan con su dispositivo),
las líneas base, las alertas.

* **El valor.** De 1 a 2000 GB (1 GB = 10^9 bytes). El predeterminado es el menor entre 10 GB y el 10 % del disco que
  contiene la base de datos (10 GB en PostgreSQL, cuyo disco DENIS no puede ver). Un guardado que **sube** el límite (o el primer
  guardado) se rechaza (`record_space_above_free`) cuando el límite supera el 85 % de lo que usan ahora los registros más el espacio
  libre de ese disco, así que los registros nunca se llevan lo último del disco; en PostgreSQL solo se comprueba el rango. Un guardado
  que mantiene o baja el límite guardado no se comprueba contra el disco, así que en un disco lleno todavía puede desactivarse el interruptor *Registrar cada
  conexión* y bajarse el límite.
* **Una instalación actualizada desde una versión sin el ajuste solo avisa.** La primera pasada después de la actualización escribe el
  valor predeterminado con el modo `warn` cuando la base de datos ya contiene un registro o una alerta de más de un día: Estado muestra una nota
  y, desde el 90 % del límite, una advertencia, y no se elimina nada por el espacio hasta que un administrador confirme el
  ajuste con el botón *Borrar los más antiguos cuando esté lleno*; *Guardar* conserva el modo que muestra la tarjeta y no
  confirma la eliminación. Una instalación nueva empieza con `delete`.
* **Cuándo se ejecuta.** Cada hora después de las depuraciones por tiempo, y antes cuando el volcado de aristas escribió 100 000 filas desde la última
  pasada, o 1 000 000 de líneas de conexión desde la última pasada, en la misma tarea en segundo plano que las depuraciones horarias (nunca
  en la ruta de captura). Elimina en fragmentos de como máximo 2000 filas, cada fragmento una transacción corta con una pausa de 15 ms
  después, como máximo 2500 fragmentos de líneas y 200 fragmentos de relaciones y nombres por pasada; lo que queda espera a la
  siguiente. Las líneas de un dispositivo eliminado las borra la pasada en los mismos fragmentos, no el propio borrado del dispositivo
  (pueden ser millones). Las líneas de un dispositivo que se **fusionó** en otro (dos registros de un dispositivo) la misma pasada se las da,
  en los mismos fragmentos, al dispositivo en el que entró, en lugar de eliminarlas. Un reinicio a la mitad no pierde nada: un fragmento se borra entero o no se borra, y la siguiente
  pasada empieza de nuevo desde el más antiguo.
* **Nunca se eliminan por el espacio:** la relación entre un dispositivo y el otro lado de una alerta que no está
  reconocida, o de una alerta que pertenece a un incidente que nadie resolvió, y los nombres consultados de ese dispositivo para esa
  dirección. Una línea de conexión de ese dispositivo y ese otro lado se conserva solo cuando empezó entre 7 días antes y 1 día
  después de una alerta así (de lo contrario, un par muy hablador con una alerta que nadie reconoce conservaría millones de líneas y el
  límite dejaría de significar algo); Estado avisa (`record_space_protected`) cuando las líneas conservadas ocupan más del 20 % del
  límite. Cuando las líneas conservadas por sí solas están por encima del objetivo de la pasada (90 % del límite), eliminar relaciones y nombres
  no podría poner los registros bajo el límite, así que la pasada no elimina ninguno por ello: los registros siguen por encima del límite
  hasta que se reconozcan las alertas, se resuelvan los incidentes o la retención por tiempo quite las líneas. La retención por tiempo
  las quita todas cuando termina su periodo.
* **El disco.** La pasada comprueba cada vez el espacio libre del disco de la base de datos. Cuando otro programa llena ese disco,
  el sitio que pueden usar los registros se reduce con él (85 % de lo que usan más lo que está libre), y en el modo `delete` los
  más antiguos desaparecen antes; Estado lo dice (`record_space_disk`). En SQLite los bytes dentro del archivo de base de datos que no
  contienen nada (sus páginas libres y la parte sin usar de las páginas de los registros) también cuentan como libres: una eliminación los deja ahí para
  registros nuevos mientras el espacio libre del disco sigue igual, así que una pasada que eliminó una vez no vuelve a eliminar cuando
  no se ha escrito nada nuevo. En el modo `warn` no se elimina nada y Estado avisa.
* **El reloj.** Cuando el reloj de este equipo retrocedió, los registros escritos desde entonces parecerían los más antiguos. DENIS lo
  deduce de los registros: más de 20 de un tipo (relaciones, nombres consultados, líneas de conexión), y más de 1 de cada 20 de ellos,
  llevan una hora más de 10 minutos posterior al reloj. Entonces no se elimina nada por el espacio hasta que el reloj se ponga al día, y
  Estado lo dice (`record_space_clock`). Menos registros así (escritos una vez con un reloj erróneo) no detienen la pasada: permanecen y
  se eliminan los más antiguos de los demás. Una relación o un nombre que comunica un agente con un reloj adelantado se guarda con la
  hora de este equipo.
* **Cómo se mide.** En SQLite, las páginas de las relaciones y los nombres y de sus índices (tabla `dbstat`
  de SQLite), leídas por una conexión propia, así que las escrituras de la captura no esperan mientras se recorre cada página. Las
  líneas de conexión se miden igual mientras están por debajo de unos 256 MB; por encima se **estiman** (las
  líneas contadas en la última medición exacta, más las escritas desde entonces, menos las que la pasada eliminó desde entonces, por los
  bytes que entonces ocupaba una línea; la medición exacta se repite una vez al día), y la lectura lo dice. Una pasada nunca elimina
  basándose en una estimación: cuando la estimación supera el límite, las líneas se miden primero con exactitud, y solo esa cifra
  decide qué se elimina. Los registros eliminados liberan páginas
  dentro de la base de datos que los registros nuevos reutilizan; el archivo no se encoge (un `VACUUM` con DENIS detenido devuelve el espacio
  al disco). En PostgreSQL, `pg_total_relation_size` de las tres tablas en el esquema del inquilino, índices incluidos;
  las filas borradas cuentan hasta que se ha ejecutado autovacuum, lo que el objetivo del 90 % permite.
* **Estado** muestra la línea *Espacio para los registros de conexiones* en *Trabajo en segundo plano* (usado del límite, el registro más antiguo,
  la última eliminación por el espacio) y las notas anteriores. `GET /api/retention/connection-records` devuelve las mismas
  cifras; `PUT` fija el valor ([API](api.md)). Con los límites por dispositivo de relaciones y nombres (512 relaciones y
  1024 nombres por dispositivo), rara vez alcanzan el predeterminado; lo llenan las líneas de conexión.

### Líneas de conexión

Desde la 4.9.0 DENIS registra una **línea de conexión**: una fila guardada por cada tramo de actividad de un dispositivo con un servicio remoto
(dispositivo, otro lado, transporte, puerto de servicio, inicio, duración, bytes y paquetes, el protocolo leído del contenido).
Un tramo termina tras 60 segundos de silencio de su servicio y se corta al cabo de una hora (la fila siguiente dice que lo continúa). Las
líneas se hacen a partir de las ventanas de flujo de diez segundos que el análisis ya tiene, después de la captura. Lo único que la captura
añade para ellas es una nota del **puerto de origen**: para el primer paquete de cada dispositivo, otro lado, transporte y puerto de
servicio en una ventana, el puerto del lado del cliente (el puerto propio del dispositivo cuando él abrió la conexión, el del otro lado
cuando la abrió el otro lado). Una línea toma el puerto de origen de su primer paquete y lleva la nota *más puertos de origen
posibles*, porque los paquetes posteriores no se comparan (documentado). La nota se hace solo mientras se registran líneas,
no cuesta nada para los demás paquetes y no cambia nada más de lo que registra la captura. Las líneas escritas antes de que existiera esta
nota, las líneas de tráfico entre dos dispositivos y las líneas de agentes no tienen puerto de origen. La dirección de una línea se
conoce solo para el tráfico entre dos dispositivos (confirmada cuando se vio el protocolo de enlace). La página [Tráfico](traffic.md) las enumera (*Conexiones*).

* **Solo mientras el ajuste de espacio elimina los más antiguos.** Las líneas se registran solo mientras *Espacio para los registros de conexiones* está
  en el modo `delete` y su interruptor *Registrar cada conexión* está activado (el predeterminado). Una instalación actualizada desde una
  versión sin el ajuste, que solo avisa, no registra **ninguna** línea hasta que un administrador confirme el ajuste, así que
  no puede llenar su disco; Estado lo dice (`connection_lines_not_confirmed`).
* **La captura y las alertas nunca las esperan.** El análisis entrega los registros de cada ventana a una cola de como máximo
  131 072 elementos y sigue; un escritor en segundo plano los escribe cada 2 segundos en transacciones cortas (500 filas por
  transacción). Cuando la cola está llena sale su elemento **más antiguo**, así que la lista siempre llega hasta el presente y el hueco es
  un tramo del pasado. Como máximo se toman *n* líneas nuevas por segundo (`lines_per_second`, 2000 de forma predeterminada, de 100 a
  50 000); lo que excede se cuenta como perdido. Una línea todavía abierta 30 segundos después de su inicio se escribe abierta y
  se actualiza una vez cuando termina. Cuando DENIS se detiene, se escribe lo que sigue en la cola, y una línea que estaba abierta se escribe abierta
  y permanece abierta (no se vio su final); esta última escritura tiene 3 segundos, y lo que no pudo escribir para entonces se cuenta
  como perdido (`shutdown`).
* **Cada pérdida se cuenta con su motivo y hora:** `queue_full`, `rate`, `write_failed` (una transacción que falló
  no se repite), `device_unknown` (un dispositivo aún no guardado, que tampoco obtiene relación), `window_dropped` (una
  ventana de flujos que el análisis nunca juzgó), `shutdown` (DENIS se detuvo antes de que terminara la última escritura), `paused` (registros
  que llegaron durante la pausa del escritor). Se conservan por minuto y motivo (`connection_line_loss`), así que la respuesta de
  Tráfico dice dónde faltan registros (`lost`). Una pérdida la escribe la siguiente ejecución del escritor (en unos 2
  segundos) también cuando no la sigue ningún registro.
  Tras tres ejecuciones fallidas seguidas del escritor, el registro se pausa cinco minutos (`connection_lines_paused`), y también lo hace,
  antes de escribir, mientras el disco de una base de datos SQLite tiene menos de 1 GiB libre; los registros de
  esos minutos se cuentan como perdidos con `paused`.
* **Qué cuentan los contadores.** `offered` cuenta los **registros de ventana** entregados a la cola (uno por dispositivo, servicio
  y ventana de diez segundos; no líneas, y no los marcadores de fin de ventana que la cola también lleva). Cada uno o bien inicia una
  línea (`started`, que también cuenta la fila que continúa una línea cortada tras una hora), o se incorpora a una línea ya
  abierta (`merged`), o supera la tasa (`rate`), o se descarta de una cola llena (`queue_full`), o todavía espera en la cola,
  así que `offered = started + merged + rate + queue_full + queued`. `written` cuenta las líneas insertadas (una línea abierta durante
  varias ventanas es una línea); `device_unknown` y `window_dropped` son registros que nunca llegaron a la cola.
* **Estado** muestra la línea *Líneas de conexión* (escritas, cola, líneas abiertas, perdidas en la última hora y desde el arranque por
  motivo, la última pérdida) y la advertencia `connection_lines_lost` cuando se perdieron registros en la última hora;
  `/metrics` tiene `denis_connection_lines_offered_total` (registros de ventana, como `offered`),
  `denis_connection_lines_started_total`, `denis_connection_lines_merged_total`, `denis_connection_lines_written_total`,
  `denis_connection_lines_lost_total{reason}` y `denis_connection_lines_queue_items`.
* **Tamaño y copias de seguridad.** Una línea ocupa unos 100 bytes en SQLite con sus dos índices (medido con filas sintéticas): 1000
  conexiones nuevas por segundo son unos 0,36 GB por hora. Las líneas están en la base de datos principal pero **no en sus copias de seguridad**
  ([Copia de seguridad y restauración](#copia-de-seguridad-y-restauración)): una restauración las deja vacías. Se conservan durante el periodo general de retención y el límite de espacio las elimina antes,
  antes que las relaciones y los nombres.
* **Quién las lee.** Las mismas personas que la página Tráfico; nunca un token de API. Las líneas de un dispositivo se eliminan después del
  dispositivo (por la pasada de espacio). Para dejar de registrar, desactive *Registrar cada conexión* (`PUT
  /api/retention/connection-records` con `"lines": false`); lo registrado permanece hasta que la retención o el límite de
  espacio lo quiten.
* **La tarjeta en Ajustes.** *Ajustes → Datos → Líneas de conexión* (un administrador de toda la instalación) tiene el
  interruptor *Registrar cada conexión*, el campo *Como máximo este número de registros nuevos por segundo* (de 100 a 50 000) y un **Guardar**.
  Encima dice con palabras lo que DENIS hace ahora: *Grabando*, *En pausa* (tras fallos de escritura repetidos
  o mientras el disco está casi lleno, durante cinco minutos) o *Apagado* con el motivo (desactivado, el ajuste de espacio solo avisa y aún no está confirmado, o todavía no
  decidido). Debajo están los contadores de Estado (escritas, iniciadas, incorporadas a una línea abierta, en espera, ofrecidas, abiertas,
  perdidas desde el arranque por motivo y en la última hora). Guardar envía el límite de espacio y el modo tal como están guardados y
  no cambia ninguno de los dos, con la revisión del ajuste que leyó: cuando otro administrador guardó el ajuste entretanto,
  el guardado se rechaza (`record_space_changed`) y no se sobrescribe nada; lea de nuevo la tarjeta y guarde otra vez. Un
  tope que no es un número entero de 100 a 50 000 (vacío, un decimal) se muestra en el campo y no se envía nada. Dos
  guardados nunca dejan el registro en un estado distinto del guardado: un guardado y el cambio del interruptor de registro que le sigue
  son un solo paso por inquilino. No puede usarse antes de que se haya decidido el ajuste de espacio. La tarjeta dice además que las líneas están en la
  base de datos principal, cuentan contra el espacio para los registros de conexiones y no están en las copias de seguridad.
* **Eliminarlas todas a la vez.** *Ajustes → Datos → Líneas de conexión → Borrar todas las líneas de conexión* (un
  administrador de toda la instalación; nunca un token de API, nunca a través del canal de MSP) borra todas las líneas escritas
  hasta entonces y el registro de las perdidas contadas hasta entonces, tras una confirmación, **incluidas las líneas conservadas para alertas e incidentes**
  (es un borrado explícito, no el límite de espacio). Los [registros ya conservados con las alertas](alerting.md#las-conexiones-detrás-de-una-alerta)
  permanecen (4.10.0). No puede deshacerse. Se ejecuta en segundo plano en fragmentos de 2000
  con una pausa de 15 ms, así que el registro y la captura continúan; cuando termina se audita como
  `connection_lines.delete_all` con el número de filas y Estado muestra de nuevo el espacio (la propia petición se
  audita enseguida, `connection_lines.delete_all.started`, así que una parada antes del final la deja registrada). Las relaciones y los nombres
  consultados permanecen. Su límite queda fijado cuando empieza: el registro de las perdidas se borra de una vez, en la misma transacción que
  anota la línea más nueva, así que las líneas escritas y los registros perdidos mientras se ejecuta permanecen (también un recuento añadido a un minuto que
  ya estaba). Una petición que se interrumpe antes de que el borrado haya empezado (el navegador se fue) no bloquea la
  siguiente.

Cuatro periodos más pertenecen a las funciones de estado de la 4.6.0. Cada uno es una clave del ajuste de retención guardado, tiene sus propios
límites y predeterminado, y se lee por sí solo: un valor fuera de rango se lee como el predeterminado de esa clave y nunca hace
que otro recurra al suyo. Los predeterminados son una mejor estimación, no medidos. Una fila de ajustes que no puede leerse no depura nada en
ese ciclo. **Los cinco pueden configurarse en *Retención de datos* en la consola y mediante `PUT /api/retention` (administradores); un guardado conserva las claves que no se le dieron.**

| Clave | Qué conserva | Rango | Predeterminado |
|---|---|---|---|
| `port_history_days` | muestras brutas de tráfico y errores de los puertos de switch | de 1 a 30 días | 8 |
| `port_rollup_days` | las cifras horarias de puertos y switches (historial largo, hasta un año) | de 30 a 400 días | 90 |
| `check_history_days` | las ejecuciones brutas de las [comprobaciones de servicio](service-checks.md) | de 1 a 30 días | 8 |
| `check_rollup_days` | las cifras horarias de las comprobaciones de servicio | de 30 a 800 días | 400 |
| `config_history_days` | los sucesos de [cambios de configuración](config-changes.md) | de 30 a 1825 días | 400 |

Las muestras brutas de puertos se eliminan solo para las horas que ya se agregaron (consulte [Switches](switches.md#historial-y-su-tamaño)).
Las tablas horarias de puertos están limitadas a 5 000 000 de filas y los sucesos de configuración a 100 000 filas, saliendo primero
los más antiguos.

Se conservan sin límite de tiempo (documentado, ningún periodo los depura): el registro de auditoría, el registro de dispositivos fusionados (relaciona el id antiguo de un dispositivo fusionado con el que pasó a ser), el historial de
cambios de segmentación y los tokens de API, tokens de agente y suscripciones push revocados. Crecen con lo que hace la gente, no
con el tráfico. De los resultados de pruebas de conexión ejecutadas a mano se conservan los 200 más recientes, saliendo primero los más antiguos.

## El registro de llamadas MCP (4.8.0, experimental)

Cuando los asistentes de IA (MCP) están activados, cada llamada a una herramienta es una línea en
`<data directory>/tenants/<customer id>/mcp-calls/calls-<day>-<start>-<random>.jsonl` (`default` para una instalación
sin clientes; modo de carpeta 700, modo de archivo 600). En cada arranque de DENIS, en el cambio de día UTC y
a los 8 MiB empieza un archivo nuevo. Los archivos se eliminan cuando son más antiguos que la retención de la tarjeta (90 días de forma predeterminada, de 7 a 730) y, empezando por los más antiguos,
cuando la carpeta del cliente supera 256 MiB; cada eliminación es una fila de auditoría `mcp.log_pruned`. Una parada normal
de DENIS cierra el archivo abierto con una fila de auditoría `mcp.log_closed`; un archivo que un proceso caído dejó abierto se comprueba y
se cierra en el siguiente arranque (`unclean: true` cuando su última línea quedó cortada).

**Los archivos de llamadas no están en una copia de la base de datos**, y una restauración no los recupera. Añada la carpeta a su copia de
archivos si quiere conservarlos. Si no puede escribirse en la carpeta (sin espacio, propietario o modo erróneo, un enlace en su lugar),
las llamadas a herramientas se rechazan con `mcp_log_unavailable` y Estado lo dice; no se ve afectado nada más de DENIS. Detalles:
[Asistentes de IA (MCP)](mcp.md#el-registro-de-cada-llamada).

## El receptor de contabilidad RADIUS (4.6.0, experimental)

El único puerto UDP de entrada de DENIS; desactivado de forma predeterminada. Lo que acepta y por qué es seguro dejarlo desactivado está en
[Seguridad](security.md#el-receptor-de-contabilidad-radius-460-experimental). Cómo configurarlo, en DENIS y en el equipo, está en
[Contabilidad RADIUS](radius-accounting.md).

* **Activarlo.** Un administrador enumera las fuentes (una dirección IP y un secreto compartido de al menos 16
  caracteres cada una, como máximo 64 fuentes), elige la dirección de escucha (por ejemplo, la dirección de esta máquina y el puerto
  1813) y activa el receptor; eso pide de nuevo la contraseña y se audita. Enseguida (mucho antes de un segundo) el
  registro del servicio dice `RADIUS accounting: receiving on udp <address> from <n> source(s)`. Después apunte el equipo a
  esa dirección como un servidor de contabilidad más. Su cortafuegos debe dejar que el UDP de las fuentes enumeradas llegue a ese puerto.
* **Cuando no puede abrir la dirección** (en uso, no es una dirección de esta máquina, `0.0.0.0` sin la elección explícita),
  el registro dice `RADIUS accounting: cannot listen on udp ...` una vez con el motivo; DENIS sigue y lo reintenta cada
  pocos segundos.
* **Cambiar una fuente o un secreto** tiene efecto enseguida (mucho antes de un segundo): el receptor deja de recibir, guarda
  y responde los registros que ya ha recibido (como máximo durante dos segundos) y vuelve a abrir su puerto con la lista
  nueva. Los registros enviados durante ese reinicio los vuelve a enviar el equipo.
* **Desactivarlo** no necesita contraseña; el puerto se cierra enseguida (mucho antes de un segundo), después de guardar y responder los registros ya
  recibidos. Las sesiones ya registradas permanecen,
  quedan obsoletas cuando no se oye nada y terminan solas tras siete días de silencio.
* **Retención.** Las sesiones terminadas se conservan `history_days` (30 de forma predeterminada, de 1 a 365) de los ajustes propios del receptor,
  y pasadas 200 000 filas salen primero las terminadas más antiguas; las sesiones abiertas nunca se depuran. Lo hace la pasada horaria
  de retención (como máximo 10 000 filas por pasada); una fila de ajustes que no puede leerse no elimina nada esa hora.
* **Tras una restauración** los secretos compartidos no están en la copia: introduzca cada uno de nuevo, o los registros de esa fuente no se
  leen (se descartan y se cuentan).
* **Alta disponibilidad:** solo el nodo que lidera ejecuta tareas, así que solo él escucha (mejor estimación de que no hace falta nada más:
  el equipo debe enviar a la dirección que sigue al líder; no probado en un par).
* **4.6.0: solo la instalación principal.**

## Supervisar el propio DENIS (Prometheus)

`GET /metrics` expone recuentos y estado en el formato de texto de Prometheus: dispositivos (total, en línea, por tipo), alertas
abiertas por gravedad, hallazgos por gravedad, tiempo de aprendizaje restante, sitios remotos y hace cuánto informó cada uno,
exportaciones y canales de notificación que fallan, modo de mantenimiento, tiempo de actividad. No contiene **ningún nombre de dispositivo, dirección ni
texto de alerta**. Se calcula una sola recogida a la vez: una que llega mientras se calcula otra la espera y obtiene
el mismo texto.

Necesita el mismo inicio de sesión que la consola. Los recuentos son de todos los sitios, así que solo quien puede leer todos los sitios
los obtiene: una persona a la que se le niega un sitio, o un token creado por una, recibe `403`. Para Prometheus, cree un **token de API de lector**
(*Usuarios* → Tokens de API) con una cuenta que lea todos los sitios y pásselo como token de portador:

```yaml
scrape_configs:
  - job_name: denis
    scheme: https
    authorization:
      credentials: dnt_…            # the token, ideally from a file: credentials_file
    static_configs:
      - targets: ["denis.example.com"]
```

Alertas útiles: `denis_channel_failing == 1` (un canal de notificación está roto; la etiqueta `channel` es el nombre del
canal, y desde la 4.6.2 la etiqueta `channel_id` lleva su id, como en Ajustes), `denis_metrics_section_failed` (4.10.1: no se pudo leer una
parte de las métricas, nombrada por la etiqueta `section`, y se omite en esta recogida), `denis_export_failing == 1` (la etiqueta `export` dice cuál: `openobserve` o `siem`),
`denis_site_last_report_age_seconds > 900` (un sitio remoto se quedó en silencio), `denis_alerts_unacknowledged{severity="high"} > 0`,
`denis_health_warnings > 0` (la página Estado tiene algo que decir: cuenta cada advertencia que la página enumera para un
administrador de todos los sitios, incluidos RADIUS, comprobaciones de servicio, vigilancia de configuración, el enlace con el MSP, las reglas ruidosas y las actualizaciones
desde la 4.6.2; `denis_health_warnings_by_level{level="warning"}` cuenta solo las que ponen en rojo la insignia de Estado, y
`{level="advisory"}` las de mantenimiento), `denis_channels_unreadable == 1` (desde la 4.6.2: no se pueden leer los canales de
notificación guardados, por ejemplo tras una restauración con otra clave secreta, así que no se envía ningún aviso; la recogida continúa
sin los indicadores de los canales), `denis_backup_age_seconds > 172800` (sin copia de seguridad desde hace dos días),
`denis_capture_dropped_packets` en aumento (la captura no da abasto). También se exponen: `denis_database_bytes`, `denis_disk_free_bytes`.

Indicadores y contadores de las condiciones de la sección siguiente: `denis_capture_parser_panics`,
`denis_panics_caught_total{stage="capture_parse|capture_thread|flow_detection|new_asset_detection|detector_tick|agent_ingest"}`
(cada pánico que DENIS capturó y al que sobrevivió; cualquier valor por encima de 0 es un error que comunicar; los contadores de todo el proceso como este
llevan sus valores solo en la consola propia de la instalación; la consola de un inquilino los enumera sin valor), `denis_signal_buffer_saturated`,
`denis_clock_skewed_agents`, `denis_snmp_incomplete_switches`, `denis_notifications_dropped` y, para los
decodificadores industriales de capa 2, `denis_ot_sv_sampled_out_total` (tramas Sampled Values omitidas por el muestreo de una por
segundo) y `denis_ot_l2_appid_refused_total` (bloques de control rechazados porque un dispositivo ya tiene el máximo que conserva),
y para los fragmentos IP de tráfico industrial `denis_ot_fragments_reassembled_total`,
`denis_ot_fragments_dropped_total{reason="timeout|limit|overlap|oversize|tiny|malformed|truncated"}`,
`denis_ot_fragments_duplicate_total` y `denis_ot_checksum_mismatch_total{reassembled="false|true"}` (mensajes
industriales con una suma de comprobación TCP/UDP errónea, que aun así se decodifican; vea los límites en la guía de OT). Desde la 4.6.2 también `denis_industrial_decoding` (`1` mientras
la captura propia de esta consola decodifica los protocolos industriales, `0` mientras está desactivado),
`denis_new_asset_queue_depth` (volcados de inventario que esperan la detección de dispositivos nuevos; pasado su tope, los más nuevos conservan solo
sus dispositivos nuevos) con `denis_new_asset_queue_trimmed_total` (volcados cuyas demás señales se descartaron porque
la detección de dispositivos nuevos iba demasiado atrasada). Desde la 4.7.0 la cola también se limita por tamaño: `denis_new_asset_queue_bytes`
(los bytes estimados de los volcados en espera; pasados unos 64 MiB estimados, los más nuevos conservan solo sus dispositivos nuevos, como pasados 512
volcados; la cifra es una estimación, no un límite estricto de la memoria de la cola), `denis_new_asset_queue_trimmed_by_bytes_total` (de los volcados recortados, los recortados por su tamaño) y
`denis_new_asset_queue_dropped_total{kind="signals|signals_v6|identity"}` (los registros que descartaron los volcados recortados). También `denis_topology_ambiguous_mac_total` (una dirección de hardware vista en un switch
no vinculado a ningún sitio que comparten dispositivos de dos o más sitios: no se le asoció nada).

Para los switches que DENIS lee (4.6.0, estado de los puertos): `denis_switch_read_fail_streak{switch="<id>"}`, intentos fallidos
seguidos de leer un switch desde este servidor (dice que este servidor no obtuvo respuesta, no que el switch esté caído; una muestra por
switch de la lista), y `denis_switch_read_lag_seconds{switch="<id>"}`, cuánto más tarde de lo debido empezó la lectura programada más reciente de un
switch (sin muestra para un switch que aún no tiene una lectura programada). La etiqueta es el id del switch,
nunca su dirección ni su comunidad. Alertas útiles: `denis_switch_read_fail_streak >= 3` (el punto en que se abre «no se puede leer»),
`denis_switch_read_lag_seconds > 600` (con el intervalo predeterminado de 5 minutos: más de dos intervalos de retraso, como
la advertencia de Estado). Consulte [Lectura de switches](#lectura-de-switches-estado-de-los-puertos-460).

Para las comprobaciones de servicio (4.6.0): `denis_checks_runs_total{outcome}` (ejecuciones desde el arranque por resultado: `ok`, `slow`, `wrong_answer`,
`warning`, `no_answer`, `not_run`), `denis_checks_state{state}` (cuántas comprobaciones hay en cada uno de los cuatro estados, sin
muestra por comprobación), `denis_checks_skipped_total` (ejecuciones que esperaron porque había demasiadas en curso) y
`denis_checks_last_pass_seconds` (segundos desde que la tarea terminó una pasada; sin muestra antes de la primera; un valor
que sigue creciendo significa que la tarea se ha detenido). Para los cambios de configuración: `denis_config_events_total{kind}` (`changed`,
`saved`, `restart_unsaved`, `log_reset`) y `denis_config_unsaved` (switches cuyos cambios no están guardados). Los nombres y direcciones nunca
son etiquetas.

Por interfaz de captura (etiqueta `iface`): `denis_capture_dropped_packets_by_iface` (descartados entre el núcleo y
DENIS) y `denis_capture_if_dropped_packets` (descartados por la tarjeta de red o su controlador antes de que la captura los
viera; `denis_capture_dropped_packets`, sin etiqueta, se mantiene como el total), `denis_capture_unparsed_frames_total`
(tramas IPv4, ARP o IPv6 cuya cabecera no se pudo leer), `denis_capture_truncated_frames_total` (tramas cortadas por
la captura) y `denis_capture_oversize_frames_total` (tramas más largas de lo que transporta la red: la tarjeta fusiona
paquetes, consulte [Implementación, descarga de recepción](deployment.md#descarga-de-recepción-grolro-en-la-interfaz-de-captura)) y,
mientras IPv6 está desactivado, `denis_capture_ipv6_while_off_packets` (paquetes IPv6 en la última muestra de 10 segundos).
`denis_ot_unclassified_segments_total` cuenta segmentos TCP en un puerto industrial que ningún decodificador reconoció (para CODESYS y HART-IP el segundo segmento de un mensaje más largo también cuenta, porque DENIS no sigue sus mensajes entre segmentos).

Paquetes duplicados por fuente de captura (etiqueta `source`, el nombre de la interfaz; 4.3): una sesión SPAN que refleja ambas
direcciones de dos puertos entrega a DENIS cada paquete entre ellos dos veces. DENIS cuenta esas copias y no elimina ninguna
(Ajustes → Captura → Paquetes duplicados, activado de forma predeterminada, aplicado de inmediato). `denis_capture_dedup_checked_total`
(tramas IPv4, IPv6 e industriales de capa 2 examinadas), `denis_capture_duplicates_total` (copias de un paquete
ordinario dentro de la ventana, 2 ms de forma predeterminada), `denis_capture_ot_duplicates_total` (copias de una trama industrial:
GOOSE, Sampled Values, PROFINET o un puerto industrial, contadas aparte y que nunca se eliminan) y
`denis_capture_dedup_evicted_total` (entradas que la tabla fija de 65 536 por fuente tuvo que desechar cuando aún estaban dentro de la
ventana); `denis_capture_dedup_observing` es 1 mientras se cuenta. Una copia es el mismo paquete IP (pueden diferir el TTL o límite de saltos,
DSCP/ECN, la suma de comprobación de la cabecera y la etiqueta VLAN: el mismo paquete visto a ambos lados de un router), con la
misma cabecera L4 y los primeros 64 bytes de carga. Una retransmisión TCP suele llegar cientos de milisegundos después y no
es una copia. Con la eliminación activada, los paquetes cuyos bytes no pueden demostrar que son copias se cuentan pero nunca se eliminan: todo
paquete IPv6, IPv4 con ID de paquete 0, UDP sin suma de comprobación que lleva más de 64 bytes, los segmentos TCP sin carga y los fragmentos IP. Estado avisa (`W_DUPLICATES`) cuando más del 5 % de los paquetes que una interfaz recibió en el último minuto eran
copias, salvo que la interfaz las elimine. Desde la 4.3.0 un administrador puede activar la eliminación por interfaz
(`denis_capture_dedup_removed_total`: tramas eliminadas antes del análisis, nunca una industrial) y unificar copias entre
las interfaces de captura de un DENIS (`denis_capture_dedup_merged_total` y, por par, `denis_capture_dedup_merged_pair_total{source,kept}`);
consulte [Paquetes duplicados de un espejo](deployment.md#paquetes-duplicados-de-un-espejo). Una válvula de seguridad devuelve la eliminación
a solo contar (`W_DEDUP_AUTO_OFF`, auditado `capture.dedup.auto_off`). El coste se mide con
`cargo run --release --example capture_dedup_bench`.

### Cuando la base de datos no da abasto

DENIS escribe en la base de datos lo aprendido sobre los dispositivos cada dos segundos. Esa escritura se ejecuta en su propio
hilo, así que un disco o una base de datos lentos no impiden que DENIS lea paquetes: las observaciones se siguen recogiendo, y
los dispositivos que cambiaron se escriben en la siguiente ronda (varios cambios de un dispositivo se convierten en una escritura). Si la
escritura todavía está en curso cuando toca la siguiente ronda, esa ronda se omite y se cuenta. Solo cuando la cola entre
la captura y el resto de DENIS se llena tiene que esperar la captura, y entonces la tarjeta de red puede descartar
paquetes.

Estos contadores lo hacen visible, por separado de los paquetes que descarta el núcleo (`denis_capture_dropped_packets`):

| Métrica | Significado |
|---|---|
| `denis_capture_not_read_total{reason}` | Lo que la captura no pasó al inventario ni a las reglas. `sender`: un dispositivo nombró en cinco segundos más direcciones de las que se leen de un dispositivo (las reclamaciones de la dirección de un router se leen siempre). `full`: más emisores de los que se recuerdan a la vez, como en una avalancha de direcciones inventadas. `ipv6_chain`: un paquete IPv6 con más de 16 cabeceras de extensión; su flujo se conserva sin puertos. |
| `denis_observation_queue_full_total` | Veces que la captura tuvo que esperar porque la cola hacia el resto de DENIS estaba llena. Si sube: la base de datos o el disco son demasiado lentos para el tráfico. |
| `denis_flow_windows_dropped_total` | Ventanas de tráfico de diez segundos no juzgadas porque la detección no tomó ninguna ventana durante un minuto (atascada, no lenta). Cada una falta en las vistas de tráfico y se registra como un hueco de cobertura. Desde la 4.8.0 una ventana primero espera sitio. |
| `denis_flow_windows_waited_total` | Ventanas de tráfico que esperaron sitio porque la detección iba 256 ventanas por detrás (4.8.0). Mientras una ventana espera, también espera la captura. |
| `denis_analysis_gaps_total`, `denis_analysis_late_items_total` | Huecos de cobertura registrados desde el arranque (periodos que no se analizaron: tramas perdidas antes de que las leyera la captura, una captura atascada o detenida, una interfaz apagada, una ventana no juzgada; Estado enumera los más recientes), y observaciones de una captura atascada que llegaron después de que el análisis hubiera pasado su hora (se analizan igualmente). |
| `denis_flow_detection_windows_total`, `denis_flow_detection_seconds_last`, `denis_flow_detection_seconds_max`, `denis_flow_detection_seconds_sum` | Ventanas de tráfico comprobadas por las reglas de detección, y cuánto tardaron la última, la más lenta y todas. La detección se ejecuta en su propio hilo, así que una comprobación lenta retrasa las alertas pero nunca detiene la captura. |
| `denis_flow_window_lag_seconds`, `denis_flow_window_queue_depth` | Con qué retraso se comprobó la última ventana de tráfico (segundos después de cerrarse, medidos desde la hora de captura de sus paquetes) y cuántas ventanas esperaban. Un retraso que sigue creciendo significa que la detección es más lenta que el tráfico; con 256 ventanas en espera, las siguientes esperan sitio, y la captura con ellas. |
| `denis_analysis_delay_seconds` | Cuánto va el análisis por detrás de la red: la hora actual menos la hora de captura hasta la que ha analizado el recolector (0 mientras no se ha capturado ningún paquete en 30 segundos). Normalmente casi cero; crece mientras DENIS se pone al día tras una ráfaga. DENIS juzga cada paquete por la hora en que se capturó, así que un retraso está pensado para que las alertas salgan más tarde, no distintas; falta una ventana de tráfico que la detección no tomó en un minuto (`denis_flow_windows_dropped_total`) y se registra como un hueco, y los informes de agentes remotos se juzgan según el reloj propio del servidor. Con varias interfaces de captura se mide respecto a la que va más atrasada. |
| `denis_ot_conversations_dropped_total`, `denis_ot_control_conversations_dropped_total` | Mensajes industriales no contados porque la tabla de conversaciones de una ventana de diez segundos estaba llena, y cuántos de ellos eran órdenes de control (se conservan primero, así que normalmente cero). La página Estado avisa mientras el primero es mayor que cero. |
| `denis_ot_stream_carried_total`, `_completed_total`, `_gaps_total`, `_oversize_total`, `_duplicates_total`, `_capped_total`, `_evicted_total` | Lo que hizo el seguimiento de mensajes de protocolos industriales: mensajes incompletos guardados para el siguiente segmento TCP y completados, continuaciones perdidas por paquetes que faltan o llegan desordenados, mensajes demasiado largos para leerse, segmentos duplicados exactos ignorados, segmentos con más mensajes de los que se leen y estados de conexión olvidados porque había demasiados abiertos. Estado avisa ante cualquier recorte o desalojo, y ante mil huecos o mensajes demasiado largos. |
| `denis_db_flush_total`, `denis_db_flush_failures_total`, `denis_db_flush_overruns_total` | Escrituras de dispositivos hechas, fallidas (sus filas se conservan y se reintentan) y rondas omitidas porque la escritura anterior seguía en curso. |
| `denis_db_flush_seconds_last`, `denis_db_flush_seconds_max`, `denis_db_flush_seconds_sum` | Cuánto tardaron la última, la más lenta y todas las escrituras de dispositivos. Una escritura que tarda habitualmente casi dos segundos es la señal para mirar el disco. |
| `denis_inventory_flush_snapshot_seconds_last`, `denis_inventory_flush_snapshot_seconds_max` | Cuánto tiempo mantuvo DENIS bloqueada la lista de dispositivos para copiar los dispositivos cambiados para una escritura (la última y la más larga desde el arranque). Mientras la mantiene, no se sacan observaciones de la cola; una copia que supera habitualmente unas decenas de milisegundos en un espejo con mucho tráfico merece comunicarse. |
| `denis_capture_busy_ratio{iface}` | La proporción de tiempo que el proceso de cada interfaz de captura dedica a paquetes en lugar de esperar el siguiente (de 0 a 1, estimada a partir de un paquete de cada 1024; 0 tras medio segundo tranquilo). Cerca de 1 el proceso no da abasto con la interfaz y el núcleo descarta paquetes: compárela con `denis_capture_dropped_packets_by_iface`. |
| `denis_capture_worker_packets_total{iface,worker}`, `denis_capture_worker_dropped_total{iface,worker}`, `denis_capture_worker_busy_ratio{iface,worker}`, `denis_capture_worker_queue_wait_seconds_total{iface,worker}` | 4.8.0: por proceso de captura de una interfaz (uno con un solo proceso; varios con `--capture-workers`, consulte [Procesos de captura](deployment.md#procesos-de-captura-una-interfaz-leída-por-varios-núcleos-de-procesador-linux)): tramas leídas y tramas que descartó su anillo desde que se abrió la interfaz, su proporción de ocupación y el tiempo que esperó sitio en la cola de observaciones. Un proceso cerca de 1 mientras los demás están ociosos significa que el tráfico cae en un solo par de direcciones. |

### Cuánto cuesta cada regla de detección

Cada regla de detección se mide, por ejecución: una ventana de tráfico de diez segundos de una interfaz de captura, una escritura
de la lista de dispositivos (cada dos segundos) o un informe de un agente. La medición son dos lecturas de reloj por regla y
ejecución (por dispositivo para las reglas de tráfico), nunca por paquete, y se guarda en contadores sencillos; los hilos de captura
no participan. La página Estado la muestra bajo **Reglas de detección** (tiempo por ejecución, el más largo de los últimos cinco
minutos, el presupuesto, la última alerta y el estado de cada regla), y `/metrics` la exporta con la etiqueta `rule`:

| Métrica | Significado |
|---|---|
| `denis_rule_evaluations_total{rule}` | Ejecuciones en las que se comprobó la regla. |
| `denis_rule_records_total{rule}` | Registros que examinó (de tráfico, DNS, industriales o este-oeste, señales, dispositivos). |
| `denis_rule_eval_seconds_total{rule}` | El tiempo que tardó, en total. |
| `denis_rule_window_seconds_last{rule}`, `denis_rule_window_seconds_max{rule}` | El tiempo de su última ejecución, y la ejecución más larga de los últimos cinco minutos. |
| `denis_rule_budget_seconds{rule}` | Su presupuesto por ejecución (ver más abajo). |
| `denis_rule_errors_total{rule}` | Fallos capturados en el código de la regla. Su resultado para esos datos se pierde; las demás reglas siguen. |
| `denis_rule_skipped_total{rule}` | Ejecuciones en las que se omitió porque está en pausa. |
| `denis_rule_budget_trips_total{rule}` | Veces que se pausó, o se avisó de ella, por ser demasiado lenta. |
| `denis_rule_paused{rule}` | 1 mientras está en pausa (solo para las reglas que se pueden pausar). |
| `denis_rule_alerts_total{rule}` | Alertas que generó desde el arranque (todas las reglas, también las periódicas). |
| `denis_detection_breaker_enabled` | 1 mientras se puede pausar una regla de TI integrada demasiado lenta (ajuste de reglas de TI integradas `pause_rule`). |
| `denis_detection_breaker_own_enabled` | 1 mientras se puede pausar una regla propia (TI) (ajuste de sus propias reglas `pause_rule`). |
| `denis_detection_breaker_industrial_enabled` | 1 mientras se puede pausar una regla industrial que no es crítica para la seguridad (ajuste de reglas industriales `pause_rule`). |

Algunas reglas comparten un mismo fragmento de código, que se mide entonces una sola vez, con el nombre de esa parte compartida:
`flow_baselines` (destino nuevo, destino nuevo por IPv6, puerto nuevo, volumen, horas inusuales, protocolo industrial
a internet), `passive_dns` (cambio del resolutor DNS), `ot_conversations` (todas las reglas de conversaciones industriales, incluidas sus
propias reglas de OT), `link_signals` (reglas de ARP, NDP, DHCP y anuncios de router, barridos de hosts), `identity`
(cambio de huella, conflicto GOOSE) y `new_device` (dispositivos nuevos y la regla de ráfaga). Las reglas que se ejecutan según
un horario (dispositivo silencioso, agente desconectado, las reglas de switches) se cuentan cuando generan una alerta pero no se cronometran.

**Presupuestos.** Cada regla tiene un presupuesto por ejecución, fijado por su clase de coste en una tabla (`src/detect/meter.rs`,
`RULE_TABLE`), con las cifras del análisis de rendimiento:

| Clase de coste | Presupuesto por ejecución | Usada por |
|---|---|---|
| barata | 1 ms | reglas nuevas con una cantidad fija de trabajo por registro |
| moderada | 5 ms | reglas nuevas que mantienen estado a lo largo del tiempo |
| del cliente | 50 ms | todas sus reglas de TI propias juntas (`it_watch`), todas sus reglas de OT propias juntas |
| integrada | 250 ms | las reglas de DENIS 4.2 y anteriores, y las partes compartidas anteriores |

### Cuando una regla se pausa o la detección está sobrecargada

Una regla **salta** cuando una sola ejecución tarda más de **4 veces** su presupuesto en **3 de sus últimas 6 ejecuciones** (las ejecuciones en
las que no se comprobó no cuentan). Una sola ejecución lenta, tras una ráfaga de tráfico por ejemplo, nunca la hace saltar.

**Lo que ocurre entonces lo decide usted** (página Reglas, el cuadro **Protección del rendimiento** arriba; lo cambian los administradores y
se audita, los demás lo leen; Estado, Reglas de detección, enlaza a él con **Cambiar los ajustes de
protección** y no tiene una segunda copia de los controles). Hay tres ajustes, uno por tipo de regla, cada uno con una
explicación sencilla y una nota (i):

| Fila de la página Reglas | Ajuste | Opciones | Predeterminado |
|---|---|---|---|
| **Reglas de TI integradas** (las reglas que entrega DENIS) | `detection.overload_policy` | **Pausar la regla que sobrecarga la detección (recomendado: protege la captura de paquetes)** (`pause_rule`), o **Mantener todas las reglas en marcha y aceptar que se puedan perder paquetes** (`accept_drops`) | `pause_rule` |
| **Sus propias reglas de TI** (las reglas de red que definió, `it_watch`) | `detection.overload_policy_own` | las mismas dos opciones | `pause_rule`, y hasta que se guarde sigue el ajuste de las integradas |
| **Reglas industriales (OT)** (avanzado: toda regla `ot_*`, también las que definió usted, `ot_command_watch`) | `detection.overload_policy_ot` | **No pausar nunca una regla industrial, solo avisar** (`warn_only`), o **Pausar una regla industrial que no sea crítica para la seguridad** (`pause_rule`, con una advertencia contundente y una pregunta previa) | `warn_only` |

Por qué pausar: una regla mucho más lenta que su presupuesto retrasa toda la detección; cuando la detección se queda lo bastante
atrás, se descartan ventanas de tráfico y la captura tiene que esperar, así que el núcleo descarta paquetes. Pausar la única regla
lenta mantiene entera la captura. Por qué dejarla en marcha: una regla en pausa no encuentra nada, y algunos sitios prefieren perder
paquetes antes que una regla. **Una regla industrial en pausa deja de proteger su red industrial**: por eso las reglas
industriales solo se avisan salvo que usted lo active, y la consola vuelve a preguntar cuando lo hace.

**El alcance de la pausa.** Digan lo que digan los ajustes, estas reglas **nunca se pausan**, solo se avisa de ellas:

* toda regla que nunca se silencia (`quiet::NEVER_QUIET`): lista de amenazas, DHCP falso y anuncios de router, opciones
  DHCP, agotamiento de DHCP, cambios del resolutor DNS, barridos y abanico, segmentación, dispositivo nuevo en un puerto vigilado,
  cambios de huella, nombres listados (`dns_threat_domain`), nombres, direcciones web y direcciones de las listas que añadió (`threat_list_domain`, `threat_list_url`, `threat_list_address`, 4.5), un servicio expuesto seguido de una descarga
  (`inbound_then_fetch`), y las reglas industriales de órdenes, escritura, escritor inesperado, sus propias reglas de OT y los conflictos GOOSE;
* las reglas críticas para la seguridad (`NEVER_PAUSED` en `src/detect/meter.rs`): `ot_program_upload`, `ot_concurrent_masters`,
  `ot_identity_changed`, `dns_threat_domain`, `inbound_then_fetch` y `lifecycle_device_seen`;
* las reglas de las que se construye una regla así (`FEEDS` en `src/detect/meter.rs`): pausar una la dejaría sin datos mientras Estado
  todavía la mostraría en marcha. Hoy eso mantiene en marcha `inbound_bruteforce` y `anonymizer_contact` (alimentan
  `inbound_then_fetch`);
* toda regla integrada de la 4.2 y anteriores y toda pasada compartida (clase de coste `builtin`): `lan_scan`, `outbound_fanout`,
  `inbound_from_public`, `new_device` y la ráfaga de dispositivos nuevos, las líneas base de flujos y las demás se miden y
  se avisa de ellas, nunca se pausan;
* una pasada compartida que mide una de esas reglas, porque pausarla silenciaría también esa regla: las conversaciones
  industriales (`ot_conversations`), DNS pasivo (`passive_dns`, mide el cambio de resolutor), las señales de enlace
  (`link_signals`, DHCP y anuncios de router) e identidad (`identity`, huella y GOOSE);
* las reglas que no se cronometran por sí solas (se pausan o no con su pasada) y las reglas periódicas.

Lo que hoy puede pausarse: con los valores predeterminados, **sus reglas de TI propias** (`it_watch`, en conjunto) y las reglas de TI de la 4.3
que no están en la lista de nunca pausar (`iot_initiates_admin`, `admin_into_critical`, `remote_access_tool`,
`dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `admin_spread`, `new_admin_listener`,
`daily_upload_new_owner`). Con el ajuste industrial `pause_rule`, también toda regla industrial de la 4.3 que no está en
la lista de nunca pausar (`ot_new_function` y las reglas del segundo paquete industrial). Una pasada que mide reglas de más de un tipo se pausa solo cuando lo permiten todos los ajustes afectados. Cada
ajuste gobierna solo sus propias reglas: con `accept_drops` para sus reglas de TI propias, las reglas de TI integradas todavía pueden
pausarse, y al revés; el ajuste industrial nunca cambia lo que le ocurre a una regla de TI. Estado muestra el veredicto de cada regla (`may_pause`, y `not_paused`: `never` o `policy`).

**El interruptor de la 4.3.0.** Las instalaciones que desactivaron el cortacircuitos en la 4.3.0 (`detection.breaker` = `off`) mantienen esa
elección: sin un `detection.overload_policy` guardado, `off` se lee como `accept_drops`, para las reglas de TI integradas y las propias.
Del mismo modo, `detection.overload_policy` significaba las reglas de TI integradas **y** las propias en la 4.3.0, y sigue
haciéndolo hasta que se guarde `detection.overload_policy_own` (la primera vez que un administrador elige un valor para sus reglas
propias); a partir de entonces los dos son independientes. Guardar los ajustes mantiene `detection.breaker` al compás, y
`PUT /api/rules/breaker` sigue funcionando (fija ambos ajustes de TI, el industrial se conserva).

**Lo que cuenta.** Una regla se juzga por su propio trabajo: el tiempo de procesador del hilo de detección mientras se ejecutaba, sin
el tiempo de espera (la base de datos mientras otra parte de DENIS escribe en ella, el disco) y sin la carga de
detalles de dispositivos que también usan todas las reglas posteriores de la ventana. Estado muestra el tiempo completo que tardó una ejecución. Así que una base de datos lenta u ocupada
nunca hace que una regla parezca lenta, y una regla que de verdad calcula demasiado tiempo sigue saltando. Como segunda salvaguarda, una regla
también salta cuando el tiempo completo de una ejecución es 20 veces su presupuesto y al menos un segundo, en tres de sus últimas seis
ejecuciones: una regla que detiene la detección esperando también se detecta, mientras que las esperas normales quedan muy por debajo de ese límite.

Una regla que salta se **pausa** cuando los ajustes lo permiten: DENIS la omite desde la siguiente ejecución, para que una regla lenta
no pueda retrasar toda la detección, y todas las demás reglas siguen en marcha. Una regla en pausa no encuentra nada. Por eso
la pausa nunca es silenciosa: se escribe en el registro y en el registro de auditoría (`rule.paused_performance`, por
`denis`), la página Estado avisa («The detection rule ... was paused automatically ...», con el tiempo que tardó y
su presupuesto), la página Reglas marca la regla **En pausa: demasiado lenta** (sigue activada en sus ajustes) y ofrece **Ejecutar de nuevo** en sus detalles, y `denis_rule_paused{rule}` es 1. La pausa se guarda y
sobrevive a un reinicio. Tras 30 minutos, una regla en pausa se **vuelve a probar**: se ejecuta unas pocas unidades de trabajo, y cuando tres
seguidas se mantienen dentro del límite vuelve a ejecutarse sola (se registra y audita como `rule.resumed_automatically`, por
`denis`). Una ejecución de prueba con muchos menos registros que la ejecución que la pausó (una ventana tranquila) no cuenta en ningún sentido.
Una ejecución de prueba por encima del límite la vuelve a pausar y duplica la espera antes de la siguiente prueba (1 hora, después 2 horas como
máximo); una regla que se vuelve a pausar dentro de las dos horas siguientes a haber vuelto a ejecutarse sola espera más de la misma forma. Así que una regla que
de verdad es demasiado lenta cuesta una ejecución por prueba y no oscila entre en pausa y en marcha. Un administrador puede reactivarla en cualquier momento con **Reactivar** en la fila de la regla en Estado,
Reglas de detección, o con **Ejecutar de nuevo** en los detalles de la regla en la página Reglas (ambos son `POST /api/rules/paused/{rule}/resume`, auditado como `rule.resumed`); la regla empieza entonces de nuevo con
un historial limpio. Antes de reactivarla, averigüe por qué iba lenta: en sus reglas de TI propias suele ser un número muy grande
de reglas o de redes y puertos listados.

Una regla que salta y no puede pausarse sigue en marcha y se avisa de ella en Estado: «The detection rule ... is too
slow ...» (nunca se pausa), o «... It keeps running because of the overload setting ...» (un ajuste la mantiene).

**Cambiar un ajuste** se aplica de inmediato (`PUT /api/rules/overload-policy` con `detection_overload_policy`,
`detection_overload_policy_own` y/o `detection_overload_policy_ot`; un valor desconocido se rechaza y no se cambia
nada; se audita como `rule.overload_policy` con los valores anteriores y posteriores, y se avisa a los administradores). No
pausa nada de inmediato. Una regla en pausa que los ajustes nuevos ya no permiten pausar (por ejemplo, una regla
industrial tras `warn_only`, o una regla de TI integrada tras `accept_drops`) vuelve a ejecutarse con la siguiente unidad de trabajo, auditada como
`rule.resumed_automatically` con el motivo `setting`; lo mismo ocurre con una pausa guardada al arrancar. Los ajustes se
guardan en el almacén de ajustes (`detection.overload_policy`, `detection.overload_policy_own`,
`detection.overload_policy_ot`), las reglas en pausa en `detection.paused_rules`.

**Notificaciones.** Además de Estado, DENIS informa a los administradores mediante la campana y cada canal de notificación
que haya configurado (Slack, Teams, correo electrónico, ...; la puntuación mínima, el modo de mantenimiento y el tope de cada canal se aplican como para cualquier
aviso). Tres sucesos:

| Suceso | Cuándo | Gravedad |
|---|---|---|
| `rule_paused` | el cortacircuitos pausó una regla | advertencia (una regla industrial: alta) |
| `rule_over_budget` | una regla saltó y solo se avisó (nunca se pausa, o un ajuste la mantiene en marcha) | advertencia |
| `overload_packet_loss` | se perdió tráfico mientras la detección iba muy atrasada: durante al menos 5 minutos cada muestra (cada 30 s) tenía un retraso de detección de 60 s o más, o 64 o más ventanas de tráfico esperando, y en al menos dos de esos intervalos se descartaron paquetes (núcleo o interfaz) o se descartaron ventanas de tráfico (una captura que solo tuvo que esperar no perdió nada por ello; el mensaje da también ese número) | alta |

Cada mensaje nombra la regla, el tiempo de una ejecución y su presupuesto, el ajuste de sobrecarga que decidió (el de
las reglas de TI integradas, de sus reglas de TI propias o de las reglas industriales), y qué hacer (reactivar la regla en Estado,
Reglas de detección; o cambiar el ajuste en la página Reglas, Protección del rendimiento). No contiene datos de dispositivos, direcciones ni sitios.
**Como máximo un mensaje por regla y suceso cada 6 horas** (y uno cada 6 horas para la pérdida de paquetes): una repetición
dentro de ese tiempo solo se cuenta en la entrada de la campana del mensaje ya enviado, y el siguiente mensaje tras las 6
horas dice con qué frecuencia ocurrió entretanto. Una regla que oscila (pausada, reactivada, pausada otra vez) llega por tanto a
sus canales como máximo cuatro veces al día. El mensaje de pérdida de paquetes se envía cuando empieza la condición, no en cada
muestra mientras dura. El periodo de espera se conserva en `detection.overload_notices` (un reinicio no lo restablece).

Los umbrales son constantes en `src/detect/meter.rs`: `TRIP_FACTOR` = 4, `TRIP_WINDOWS` = 3, `TRIP_OF_LAST` = 6,
y los presupuestos de clase anteriores. Un fallo (pánico) dentro de una regla se captura y se cuenta
(`denis_rule_errors_total`); las demás reglas de esa ejecución se ejecutan igualmente.

La página Estado avisa (durante una hora tras la última vez) cuando la captura tuvo que esperar («Packet capture had to
wait N times ...») o cuando se descartaron ventanas de tráfico («N traffic windows ... were dropped ...»). Ambas desaparecen cuando cesa la
causa; un reinicio pone a cero los contadores.

Las eliminaciones de mantenimiento (la supresión horaria de sucesos antiguos, muestras de tendencia, relaciones, nombres e historial de switches)
se hacen en fragmentos de 2000 filas con una breve pausa entre fragmentos, así que ya no retienen la base de datos durante toda la
eliminación.

**Conexión de lectura separada (SQLite).** Cada base de datos (el sitio predeterminado y cada inquilino, cada una la suya) tiene una segunda
conexión de solo lectura que usan las lecturas de listas y detalles de la consola (el registro, alertas, incidentes, relaciones, muestras
de tendencia, auditoría, historial de switches, nombres). Una consulta larga de la consola no retrasa las escrituras, y las escrituras no
la retrasan a ella. Ve todos los cambios confirmados. Una lectura en ella que tarde más de 60 segundos se detiene (`503 read_too_long`),
para que una sola consulta no detenga la consola para todos ni impida reintegrar el registro de escritura. Está activada de forma
predeterminada desde la 4.10.1 (antes había que activarla); `DENIS_SQLITE_READ_CONNECTION=0` antes de arrancar DENIS la quita. No tiene
efecto con PostgreSQL.

## Qué significan los cuatro estados

Desde la 4.6.0, todo lo que DENIS supervisa desde este servidor (un switch, un puerto, una [comprobación de servicio](service-checks.md), la
[configuración](config-changes.md) de un switch) se muestra en uno de cuatro estados, desde un solo lugar del programa, para que el
Panel, Estado y las páginas de equipos nunca digan cosas distintas. Cada estado se juzga **desde este servidor** y
viaja con la hora en que se juzgó y desde cuándo rige.

| Estado (código) | Se muestra como | Significa |
|---|---|---|
| `healthy` | En buen estado | este servidor lo juzgó dentro del último intervalo esperado y no encontró nada mal |
| `degraded` | Degradado | respondió a este servidor, y algo no va bien: una condición en vigor, una respuesta errónea, una respuesta lenta, un certificado a punto de caducar, cambios de configuración sin guardar |
| `not_reachable` | No accesible desde este servidor | este servidor preguntó y no obtuvo respuesta del propio elemento. Siempre se dice «desde este servidor». Nunca dice «caído» ni «desconectado», porque otro lugar puede todavía llegar a él |
| `unknown` | No se sabe | ahora no puede juzgarse: aún no se ha preguntado, el último juicio es más antiguo de lo permitido, el propio servidor no pudo preguntar (sin permiso para ping, falló su propio resolutor, falla su interfaz principal; un switch que la política de salida del inquilino no permite, motivo `not_allowed`), o un estado guardado que este programa no conoce |

* **¿Por qué?** Junto a un estado que no es *En buen estado*, en las tablas de Estado, en Cambios de configuración y en Comprobaciones de servicio,
  *¿Por qué?* abre un pequeño panel: el motivo que da el servidor, desde cuándo, dónde y cuándo se juzgó, y los caminos hacia
  las lecturas en Estado y la configuración de ese monitor.
* **No hay un quinto estado.** «Desconectado» y «caído» no existen como estados en el programa (verificado: ninguna ruta de código puede
  producirlos, y una prueba revisa la redacción).
* **Sin datos es *No se sabe*, nunca «desconectado».** Algo que nada supervisa (el estado desactivado para un switch, una
  comprobación deshabilitada, un switch cuya vigilancia está desactivada) es *No se sabe* y se muestra en gris como «No supervisado»; eso nunca es un
  elemento de *Requiere atención*. Algo activado que todavía no se ha juzgado es también *No se sabe*.
* **Un juicio demasiado antiguo es *No se sabe*.** Tras tres intervalos (una comprobación: tres intervalos más su tiempo de espera) el
  último estado ya no se muestra como actual, así que una tarea detenida o un nodo en espera que asumió el mando nunca muestra un antiguo «En buen estado».
  Un juicio fechado más adelante respecto al reloj de este servidor que esa antigüedad (al menos 10 minutos) es también *No se sabe*:
  el reloj se atrasó después de hacerlo (consulte «Cuando se atrasa el reloj del servidor» en
  [switches.md](switches.md)), y no dice nada sobre el presente.
* **Cuando algo es *No accesible*, lo que cuelga de ello no se juzga entretanto.** Los puertos de un switch que no puede
  leerse se agrupan en un elemento, «Pérdida de supervisión», no se enumeran como averías propias.
* **«Este servidor no puede comprobar» no es «No accesible».** Lo primero significa que no salió ninguna pregunta de este servidor (por ejemplo, no
  se le permite enviar un ping): *No se sabe*. Lo segundo significa que se envió una pregunta y no volvió nada.
* **El estado es el mismo en todas partes.** Un valor guardado desconocido se lee como *No se sabe*, nunca como *En buen estado*.

## La página Estado

Estado responde a una pregunta: ¿puede DENIS ver, registrar y avisarle? Lo que va mal en su propia red (un incidente, un
enlace que se cayó, una comprobación que falla) está bajo **Requiere atención** en el Panel; cada una de las dos páginas lleva
una línea que apunta a la otra. Desde la 4.6.0 la página tiene cinco partes, siempre en este orden:

1. **El veredicto**: «Todo lo que DENIS necesita funciona.» o el número de problemas y notas, y cuándo se leyó Estado.
2. **Problemas** (`#health/problems`), solo cuando hay alguno, en grupos: *Inicios de sesión en la red*, *Comprobaciones de servicio*,
   *Cambios de configuración*, *Switches* y *DENIS mismo* (todo lo demás, incluidos disco y copias). Un **Problema**
   necesita revisión; una **Nota** es mantenimiento y no pone en rojo la insignia del menú. Cada uno tiene su camino, por
   ejemplo *Abrir inicios de sesión*, que abre Red → Inicios de sesión en su pestaña Configuración. Desde la 4.7.0 la lista tiene la forma de
   Requiere atención: una línea por elemento (haga clic en la frase para leerla entera), como máximo tres líneas por grupo con
   **Mostrar todo**, y dos botones encima de los grupos, **Problemas** y **Notas**, que muestran u ocultan cada tipo. Mientras hay
   algún problema, las notas están ocultas hasta que pulse **Notas**; la línea junto a los botones dice cuántas no se muestran.
3. **Supervisión** (`#health/monitoring`): una fila por función, también para una que está desactivada: *Captura*, *Lecturas de los switches*,
   *Comprobaciones de servicio*, *Inicios de sesión en la red*, *Cambios de configuración* y *Entrada de syslog*, cada una con su estado en palabras y una línea. Una función
   desactivada dice **Desactivado** en gris con **Configurar**: desactivado es una decisión, no una avería. Una fila se abre a la tabla detallada
   de esa función (`#health/capture`, `#health/switches`, `#health/checks`, `#health/sign-ins`, `#health/config`,
   `#health/syslog-in`); una
   fila cuya función no puede funcionar (un switch no accesible desde este servidor, un receptor que no puede escuchar) se abre sola.
4. **Este servidor** (`#health/server`): versión, base de datos, disco libre, copias de seguridad, paquetes descartados, el último escaneo de red;
   el registro opcional (tráfico este-oeste, DNS pasivo, la vigilancia de la conexión a internet, las listas incluidas) con dónde
   se configura cada uno; *Lo que DENIS no puede ver* (una línea mientras no hay nada que informar, abierto solo cuando lo hay)
   y *Reglas de detección*.
5. **Trabajo en segundo plano** (`#health/jobs`): tareas periódicas, servicios y tareas supervisadas (abierto solo cuando una tiene un
   error), lo que hay en la base de datos, y la línea de estado propia de esta consola.

La página se vuelve a leer cada minuto mientras está abierta. Lo que abrió sigue abierto y la página no se mueve.

Ninguna tabla de la página se desplaza de lado. Cuando una tabla no cabe en el ancho de la pantalla, primero se omiten sus columnas
menos importantes (en las lecturas de switches: procesador, memoria, puertos muestreados y después las demás cifras), y una línea bajo
la tabla nombra las columnas que no se muestran; en una pantalla más ancha vuelven. En un teléfono, cada fila de una tabla es una
tarjeta corta: el nombre en la primera línea, los valores principales en la segunda.

## Las cifras propias del equipo (4.8.0)

DENIS lee cómo le va al equipo en el que se ejecuta, a partir de los archivos que Linux ofrece a cualquier usuario (`/proc` y `/sys`). No
necesita derechos adicionales, no escribe nada y no envía nada. La lectura más reciente se guarda en memoria y todo el que la pide obtiene
esa; una petición nunca hace que DENIS lea la máquina. Un administrador de toda la instalación la lee con
`GET /api/host/figures` (un token de API nunca; la consola de un inquilino responde `404` con el código `not_available_here`;
el primer segundo tras un arranque la respuesta es `503` con `host_figures_not_ready`).

Qué contiene, y de dónde sale:

* **Procesador**: porcentaje de ocupación de todo el equipo, de cada CPU lógica y de la más ocupada (de dos lecturas, así que
  la primera lectura no tiene ninguno); la carga media; en un procesador híbrido de Intel, qué CPU son de *rendimiento* y cuáles de
  *eficiencia* (`/sys/devices/cpu_core` y `cpu_atom`; en otros «no se ofrece», nunca se adivina por las frecuencias); la
  frecuencia de cada CPU; y si el núcleo limitó la frecuencia (sus recuentos de limitación, solo Intel).
* **El propio DENIS**: su CPU (100 es una CPU entera), memoria residente y máxima, hilos y las CPU que puede usar.
* **Memoria**: total, disponible, intercambio en uso y páginas intercambiadas hacia dentro y hacia fuera por segundo.
* **Espacio libre** de la carpeta de la base de datos y de la carpeta de copias (una fila cuando ambas están en un mismo sistema de archivos).
* **Tiempo de actividad** del equipo y del proceso de DENIS, por separado.
* **Temperaturas y ventiladores** donde `hwmon` o las zonas térmicas los ofrecen (procesador, cada disco NVMe); muchos equipos
  pequeños no ofrecen ventilador.
* **Sincronización de la hora**: si el reloj está sincronizado, leído del núcleo sin derechos (con el error
  estimado); si no, del archivo marcador del servicio de hora.
* **Interfaces de red**: enlace, velocidad, dúplex, controlador y MTU (no `lo`), como máximo 64, primero los adaptadores reales; y los
  contadores propios de la tarjeta como tasas: `card_rx_per_s` (tramas que recibió la tarjeta, `statistics/rx_packets`, las haya leído
  DENIS o no) y `card_dropped_per_s` (`rx_dropped`, `rx_missed_errors` y `rx_fifo_errors` juntos, los que
  ofrece el controlador). Un contador que retrocedió (se recargó el controlador) da `first_sample`, nunca una tasa negativa.
* **Entorno**: sistema operativo y versión, núcleo, modelo de procesador, memoria total, el nombre de host y la máquina
  (fabricante y producto de `/sys/class/dmi/id`, nunca un número de serie; marcadores como «To Be Filled By O.E.M.» no son
  un nombre; `container` en un contenedor). `scope` dice si las cifras describen un `host`, una `virtual_machine` o un
  `container`.
* **Se requiere reinicio** (`reboot_wanted`): existe `/run/reboot-required`. Ese archivo lo mantienen las herramientas de paquetes de Debian
  y Ubuntu; en un sistema sin una base de datos de paquetes suya, la cifra dice `not_offered` (mejor estimación: esos sistemas no
  mantienen el archivo), y en un contenedor `container`.
* **La serie del gráfico** contiene las últimas 120 lecturas (10 minutos): el porcentaje de ocupación de todo el equipo y de la CPU más ocupada,
  y la captura de DENIS como `packets_per_s` y `losses_per_s` (tramas recibidas y tramas descartadas por el núcleo o la
  interfaz, por segundo: los contadores que muestra Estado). Las dos listas de captura se omiten mientras algún punto de los 10
  minutos no tenga esa tasa (la captura se reinició, DENIS no tiene captura), y entonces la consola dibuja la suya.

### Problemas del equipo en Estado (4.8.0)

A partir de estas cifras se juzgan cinco problemas, que se enumeran entre las advertencias de Estado para todo el que lee Estado (las
cifras en sí son solo para administradores de toda la instalación). Cada uno se abre y se cierra por la misma regla en
cada lectura, cada 5 segundos: no hay enclavamiento, y la primera lectura que no encaja lo cierra.

| Código | Se abre mientras | Nivel |
|---|---|---|
| `host_clock_unsynchronised` | el reloj dijo «no sincronizado» en cada lectura de los últimos 15 minutos (una lectura que no puede saberlo reinicia el recuento), y el equipo lleva funcionando más de 15 minutos | problema |
| `host_capture_not_reading` | en una interfaz de captura, durante 3 minutos seguidos: el enlace está activo, `rx_packets` de la tarjeta creció, el contador de recepción propio del socket de captura creció (tramas que pasaron el filtro de DENIS en el núcleo), DENIS no leyó ninguna trama en ella y DENIS no esperó en una cola llena (ni los procesos de esa interfaz ni ningún otro productor); un hueco de más de 90 segundos entre dos lecturas reinicia el recuento | problema |
| `host_swap_pressure` | salida a intercambio por encima de 0 páginas por segundo en cada lectura de los últimos 5 minutos, y la memoria propia de DENIS creció más de un 10 % en los últimos 10 minutos | problema |
| `host_backup_space_low` | las copias están en un sistema de archivos distinto del de la base de datos, y tiene menos de 1 GB o menos del 10 % libre (el límite de la advertencia del disco de la base de datos) | problema |
| `host_restart_wanted` | existe `/run/reboot-required` | aviso |

Cuando no se ha leído nada durante 90 segundos (un disco de las copias que no responde puede retener la lectura), estas cinco ya no se
juzgan a partir de las cifras antiguas; Estado lo dice en su lugar con `host_figures_old` (4.10.1).

`host_clock_unsynchronised` lee la marca propia del núcleo (`adjtimex`). Una máquina virtual cuyo reloj lo fijan las
herramientas del hipervisor (sincronización de hora de Hyper-V, VMware Tools) sin un servicio NTP puede mantener esa marca aunque su
hora sea correcta (mejor estimación, por cómo fijan el reloj esas herramientas); la advertencia dice «the kernel reports», y en una
máquina así compare la hora con otra fuente antes de activar NTP, para que ambos no se peleen.

`host_capture_not_reading` usa la misma regla que el reinicio automático protegido del asistente del equipo («capture is stuck», una
función, `src/host/stuck.rs`), así que Estado y la protección nunca discrepan. No sustituye a la advertencia de que la captura
no está en marcha en absoluto. Una línea tranquila (la tarjeta tampoco cuenta tramas) nunca es este problema, ni lo es una línea cuyas tramas deja
fuera a propósito el filtro propio de DENIS en el núcleo (IPv6 sin `--ipv6`, GOOSE o Sampled Values mientras sus interruptores están desactivados, la mayor
parte del tráfico mientras los flujos están desactivados): allí el socket no recibe nada, y un reinicio no cambiaría nada. Que el contador
del socket cuente solo las tramas que pasaron el filtro es una mejor estimación a partir del código del núcleo, todavía no comprobada en un equipo
Linux en marcha. La temperatura, la limitación, un
procesador ocupado, la carga media y el intercambio simplemente en uso se muestran, no se juzgan. La memoria que mantienen estas reglas está
acotada: dos tiempos, como máximo 121 lecturas de la memoria de DENIS y un pequeño estado por interfaz de captura (como máximo 64). El tiempo
«durante» del reloj y de una captura atascada es lo que DENIS vio desde que arrancó, así que es al menos así de largo.

Reglas documentadas; verificadas contra lecturas fijas en las pruebas, todavía no en un equipo Linux en marcha.

Cada cifra es `{"available": true, "value": ...}` o `{"available": false, "why": ...}`; una cifra que no puede
medirse nunca es un cero. Los motivos: `not_linux` (el recolector lee solo archivos de Linux; en otro sistema todas las
cifras dicen esto), `not_offered` (el archivo no existe: sin sensor, sin soporte del controlador, un núcleo más antiguo),
`needs_rights` (el archivo existe y este usuario no puede leerlo), `cannot_tell` (el texto no se pudo interpretar; el registro del servicio
nombra el archivo una vez), `container`, `first_sample` (una tasa necesita dos lecturas) y `no_link`.

Dos reglas sobre los adaptadores. **Una interfaz sin enlace no tiene velocidad**: un controlador sigue mostrando su última cifra o la predeterminada
(un adaptador USB `r8152` sin cable sigue diciendo 10 Mb/s), así que la velocidad y el dúplex se dan solo mientras el enlace está activo
y la respuesta dice `no_link`; una interfaz apagada dice `admin_down`. **Una velocidad que el controlador informa como
una cifra fija** se marca `speed_basis: "reported_by_driver"` (no negociada): adaptadores de red de clase USB como
`cdc_ncm`, `cdc_ether` y `rndis_host` (un adaptador `cdc_ncm` muestra 1000 Mb/s semidúplex sea cual sea el enlace real),
los adaptadores de una máquina virtual, dispositivos virtuales sin un `device` propio, y semidúplex a 1000 Mb/s o
más, que no existe como enlace negociado. Cualquier otra velocidad es `negotiated` (mejor estimación: los archivos no dicen
si la autonegociación está activada).

**En un contenedor** las cifras del procesador son las del anfitrión (`cpu.scope` es `host`) y `cpu.limit_cores` da el
límite de CPU propio del contenedor cuando tiene uno. La memoria se mide respecto al límite de memoria del contenedor (`memory.scope` es
`cgroup_limit`; el intercambio dice `container`); sin límite es la del anfitrión (`memory.scope` es `host`). Las temperaturas,
ventiladores, frecuencias y limitaciones describen el anfitrión y dicen `container`.

Archivos del núcleo documentados; verificados solo contra árboles grabados en las pruebas, todavía no en un equipo Linux en marcha.

### Dónde las muestra la consola (4.8.0)

Un administrador de toda la instalación ve las cifras en dos sitios. Los demás no ven nada de ellas, y una instalación que
no tiene recolector (la consola de un inquilino) lo dice en una línea en lugar de mostrar un panel.

**Estado, Este servidor, «Este equipo»** (se vuelve a leer cada 10 segundos mientras Estado está abierto, y con la lectura de cada minuto):

* Tarjetas: procesador ocupado (con la CPU más ocupada, la carga media, la parte propia de DENIS de una CPU y una nota cuando el núcleo
  limitó la frecuencia desde la última lectura), memoria en uso, intercambio en uso, espacio libre (una tarjeta para la base de datos y
  las copias, o una para cada una), cuánto lleva funcionando el equipo y cuánto lleva DENIS (por separado), la temperatura (el sensor más caliente),
  y si el reloj está sincronizado.
* Un gráfico de los últimos 10 minutos con tres bandas sobre un eje de tiempo: *Paquetes por segundo* (línea), *CPU más ocupada* en
  porcentaje (línea, fijo de 0 a 100) y *Paquetes perdidos por segundo* (barras, solo donde es mayor que cero). Cada banda tiene su propia
  escala y su valor actual; no hay un segundo eje. Una frase bajo el gráfico lo lee («No se perdió ningún paquete en los últimos 10 minutos.» o «Packets were lost for 10 s, 2 min ago. The busiest CPU was at 97 % then. One CPU was the limit, not
  the whole computer.»), porque las pérdidas junto a la CPU más ocupada es la pregunta que responde el eje compartido. Un servidor que
  rellena `series.packets_per_s` y `series.losses_per_s` hace que el gráfico esté completo al abrir la página; uno más antiguo no,
  y la página dibuja entonces esas dos bandas a partir de los contadores que Estado ya lee (tramas recibidas y tramas
  descartadas por la captura de DENIS o por la tarjeta de red), tomados mientras la página está abierta, así que empiezan vacías y se van llenando. Un
  reinicio, una interfaz quitada o un hueco de más de un minuto y medio termina la línea; nunca dibuja un pico.
* *CPU por núcleo* va seguido de una línea, «DENIS may use: CPU 0 to 15 (all).», a partir de las CPU en las que puede ejecutarse el proceso.
* *CPU por núcleo*: una fila por CPU lógica con su porcentaje de ocupación (un núcleo al 90 % o más se marca, y el número
  siempre se escribe), su frecuencia donde se ofrece, y **P** o **E** para núcleos de rendimiento y eficiencia donde el
  núcleo dice cuál. Donde no lo dice, no se adivinan letras y el motivo se escribe una vez.
* *Interfaces de red*: primero las interfaces en las que DENIS captura (enlace, velocidad, controlador, cuándo llegó la última trama, **La tarjeta
  recibe**, **DENIS lee** y **No leído**, todo en tramas por segundo), las demás en un pliegue. Una interfaz **sin
  enlace muestra «Sin enlace»**, nunca una velocidad. Una velocidad que el controlador informa como cifra fija se escribe **«(informado por el
  controlador)»**, y una línea bajo la tabla dice que no indica lo que se negoció. Bajo una interfaz capturada aparece una de
  dos frases cuando corresponde: **una línea tranquila** (la tarjeta tampoco cuenta tramas; nunca es una avería) o **la tarjeta
  cuenta tramas que DENIS no lee** (la avería: la captura en esa interfaz puede estar atascada). Los dos contadores se
  leen con un momento de diferencia, así que una pequeña diferencia no es una avería. Las dos columnas aparecen solo cuando el servidor tiene el contador de la
  tarjeta (`interfaces[].card_rx_per_s`).
* *Carga por worker de captura*: interfaz, proceso, tramas por segundo, su CPU («38 % of one CPU») y si esperó al
  análisis («waiting now», «waited 6 times since the start» o «no»). Solo se muestra cuando una interfaz tiene más de
  un proceso.
* La tarjeta de temperatura dice en una segunda línea si el procesador se ralentizó solo desde la última lectura.

Cada cifra que no está disponible muestra su motivo en palabras en lugar de un número, nunca un cero: los motivos son los de
la tabla anterior (*Solo en Linux*, *Este equipo no lo ofrece*, *Este equipo no deja que DENIS lo lea*,
*DENIS no pudo leerlo*, *No se muestra dentro de un contenedor*, *Midiendo*). En el primer segundo tras un arranque el panel dice que las
cifras todavía no están listas y lo intenta de nuevo. En una máquina virtual o un contenedor, una línea dice qué describen las cifras.

**Ajustes, Este equipo**: el sistema operativo y su versión, el núcleo, el procesador y el número de
CPU lógicas, la memoria instalada, si DENIS se ejecuta en un equipo, una máquina virtual o un contenedor, los adaptadores
de red con sus controladores, y una lista de las cifras que este equipo no ofrece, cada una con su motivo. Se
lee cuando se abre la página.

Verificado contra árboles grabados en las pruebas de la consola (`tools/host-panel-test.mjs`); todavía no se ha mirado en un equipo
Linux en marcha con un navegador real.

## Advertencias de Estado que señalan datos que no puede ver

La página **Estado** enumera primero los problemas, en palabras sencillas, y `denis_health_warnings` los cuenta. Una parte de la
base de datos que no puede leerse al construir la página se dice («Part of the database could not be read for this page»),
nunca se muestra como «nada va mal»; desde la 4.6.2 esto cubre todas las lecturas de la página. Cuando no pueden leerse las acciones de aplicación,
la página dice que DENIS no puede saber si hay puertos deshabilitados o acciones vencidas o que no se pudieron quitar, y
cuando no pueden leerse los canales de notificación también lo dice. Estas son las que significan que DENIS funciona pero falta parte
de lo que debería ver:

| La advertencia dice | Significado y qué hacer |
|---|---|
| El analizador de paquetes falló en N paquetes | El analizador capturó un pánico en un paquete, lo omitió y siguió, así que ese paquete no se analizó. Un paquete inusual o deliberadamente mal formado podría estar pasando la detección. Conserve el registro del servicio y comuníquelo; reiniciar no quita la causa. |
| Agentes remotos envían registros con una hora en la que DENIS no puede confiar | El reloj de un agente va más de 1 hora por delante del maestro, o sus registros tienen más de 7 días; esos registros se descartan. La advertencia nombra cada agente, cuántos registros se descartaron y cuándo. Ajuste la hora en esa máquina (active NTP); se vuelve a aceptar. Se muestra mientras hubo un descarte en la última hora. |
| Algunos switches devolvieron solo una parte de sus tablas SNMP | Una tabla era demasiado grande para leerse dentro de los límites de seguridad (filas, tiempo o bytes). Pueden faltar puertos, direcciones MAC o vecinos en la topología, así que un dispositivo puede parecer desenchufado. La tarjeta del switch muestra «Datos incompletos» y nombra las tablas. |
| El búfer de señales de la captura se llenó N veces | Entre dos comprobaciones llegaron más señales ARP y DHCP de las que cabe en el búfer (por ejemplo, una inundación DHCP o un barrido). Los conflictos de direcciones y los servidores ARP o DHCP falsificados se conservan antes que las peticiones rutinarias, así que lo descartado fue sobre todo rutinario. |
| La captura de paquetes tuvo que esperar N veces | La cola de observaciones pendientes de guardar se llenó, así que la captura dejó de leer paquetes un momento y la tarjeta de red puede haber descartado algunos. La base de datos o el disco son demasiado lentos: consulte [Cuando la base de datos no da abasto](#cuando-la-base-de-datos-no-da-abasto). Se muestra durante una hora. |
| Se descartaron N ventanas de tráfico | Se desecharon resúmenes de tráfico de diez segundos porque la parte que guarda el tráfico iba atrasada; esos flujos faltan en las vistas de tráfico. Misma causa y misma sección. Se muestra durante una hora. |
| No se hace ninguna copia de seguridad: no se puede usar el lugar para las copias en otro disco (4.10.0) | El disco elegido con `denis storage backups --to` no está montado, es de solo lectura o contiene la carpeta de otra instalación; cambie el lugar en Ajustes, Datos, Almacenamiento y discos si el disco ha desaparecido. La advertencia nombra la causa (`storage_not_mounted`, `storage_read_only`, `storage_marker_mismatch`). DENIS sigue y no escribe copias en otro sitio. Consulte [Copias de seguridad en otro disco](#copias-de-seguridad-en-otro-disco-4100-experimental). |
| El disco que contiene los datos de DENIS es ahora de solo lectura (4.10.0) | El disco al que se movieron los datos (`denis storage move`) pasó a ser de solo lectura mientras DENIS funciona, a menudo tras un error del disco. No se guarda nada. Código `storage_read_only`. Consulte [Conservar los datos en otro disco](#conservar-los-datos-en-otro-disco-denis-storage-4100-experimental). |
| N notificaciones no se pudieron entregar en la última hora | El receptor las rechazó, o la alerta era demasiado antigua cuando pudo enviarse. Se abandonan, se enumeran en Ajustes → Notificaciones → Envíos y pueden enviarse de nuevo desde allí. |
| Las notificaciones de un canal llevan esperando N | El mensaje más antiguo de un canal lleva más de 15 minutos esperando porque no se puede llegar al receptor o no lo acepta. Se envían de nuevo automáticamente. |
| N notificaciones no se pusieron en cola porque había demasiadas esperando | Un canal que lleva mucho tiempo caído llegó a 1000 mensajes en espera (20 000 para todos los canales); las alertas siguen en la consola. |
| Informes de los agentes (una línea de servicio) | Hay agentes dados de alta pero ninguno ha informado en 6 horas. Aviso. Los dos sitios de la demostración no cuentan. |
| Guardar dispositivos y avistamientos (o conexiones este-oeste, o nombres de DNS pasivo) en la base de datos falló N veces | Una escritura en la base de datos falló en los últimos 15 minutos: lo visto entonces no se guarda. Compruebe el espacio libre en disco y la base de datos (en PostgreSQL: ¿el primario acepta escrituras?); el registro del servicio nombra el error. Mientras fallen las escrituras, la línea de servicio **Escrituras en la base de datos** se juzga por el último volcado que no tuvo un fallo nuevo. |
| La última copia de seguridad necesitó *tiempo* para copiar la base de datos, y el registro de escritura anticipada de la base … creció hasta *tamaño* mientras tanto (4.5.4) | Aviso, SQLite. La última copia desde que arrancó DENIS tardó 10 minutos o más, o el archivo `denis.db-wal` llegó a 1 GiB mientras se ejecutaba. El registro siguió durante la copia; el registro de escritura se reintegra después. Compruebe el espacio libre en disco: el registro necesita ese sitio en cada copia. Se muestra hasta que DENIS se reinicie o la siguiente copia sea rápida y pequeña. |
| Estos inquilinos no se pudieron cargar al iniciarse DENIS y no están en funcionamiento (4.6.1) | Un maestro de MSP con inquilinos: un inquilino cuya base de datos o ajustes no se pudieron abrir al arrancar no está en marcha, y su consola y sus agentes reciben HTTP 503 hasta que se reinicie DENIS. El registro dice por qué para cada uno (código `tenants_not_loaded`). |
| Estos inquilinos suspendidos no están en funcionamiento porque falta su archivo de base de datos (4.10.1) | Un inquilino suspendido se carga al arrancar para que sus acciones de aplicación temporizadas sigan terminando. Cuando su archivo de base de datos no está, DENIS no crea uno vacío en su lugar: vuelva a poner el archivo, o conecte el disco en el que está, y reinicie DENIS (código `tenant_database_missing`). Si los datos se han perdido para siempre, `denis tenant resume <id>` y un reinicio empiezan con una base de datos vacía. |
| DENIS no pudo crear su almacén de control … al iniciarse (4.9.0, código `control_store_not_durable`) | No se pudo crear `control.db` en el directorio de datos al arrancar (una carpeta en la que DENIS no puede escribir, sus permisos). DENIS sigue, pero todo cambio de operadores, clientes del MSP, inquilinos y la clave de firma del MSP se rechaza (`503 control_store_not_durable`) en lugar de guardarse en memoria hasta el siguiente reinicio. Dé al servicio DENIS permiso de escritura en su directorio de datos y reinicie DENIS. Consulte [Multiinquilino](multi-tenancy.md#cuentas-de-operador-del-msp). |
| La decodificación industrial está desactivada en este colector (4.6.2) | Una nota, no un problema: alguien lo desactivó en *Ajustes → Captura → Interfaz de red → Avanzado → Protocolos industriales* o arrancó DENIS con `--industrial-decoding=false`. Los protocolos industriales no se decodifican y las reglas industriales no ven nada nuevo; la contabilidad de tráfico, LLDP y CDP no se ven afectados. La nota enlaza al ajuste y desaparece en cuanto la decodificación se vuelve a activar (código `industrial_decoding_off`; `/metrics` `denis_industrial_decoding 0`). |
| El registro de escritura anticipada de la base de datos … ocupa *tamaño* (4.5.4) | Aviso, SQLite. `denis.db-wal` ocupa ahora 1 GiB o más. Se reintegra cuando nada lee un estado anterior de la base de datos; si sigue así de grande, busque un programa que mantenga la base de datos abierta (otra orden `denis`, una herramienta de copia) y compruebe el espacio libre en disco. |
| No se pudo leer una parte de la base de datos para esta página | La página Estado no pudo leer las estadísticas de la base de datos o los ajustes de copias. Muestra igualmente todo lo demás; las cifras que necesitan la base de datos están vacías. |
| *Tarea*: los últimos N intentos fallaron | Una tarea periódica (Findings, Posture samples, Scheduled reports, Service probe, Tenant limits from the control store, Maintenance setting for notifications; como aviso para Vulnerability data, la actualización de la base de datos GeoIP, la importación de Entra ID e Intune, la importación del escáner de vulnerabilidades y, desde la 4.5, las importaciones de Active Directory, Jamf Pro, Microsoft Defender, AWS, Azure y Google Cloud) falló tres veces seguidas. Lo que mantiene al día es de su última ejecución completada. El error está en la advertencia y bajo **Trabajo en segundo plano**. |
| La regla *X* está activada, pero esta versión de DENIS no puede ejecutarla (4.10.1) | La regla la guardó otra versión o se cambió fuera de la consola, y sus condiciones no son válidas aquí. No genera nada. Ábrala en Reglas, corrija lo que el editor nombre y guárdela, o desactívela. |
| La lista de direcciones de hardware usadas por más de un dispositivo no se puede leer (4.10.1) | El ajuste guardado está dañado o la base de datos no respondió. DENIS no puede saber qué direcciones de hardware son compartidas, así que rechaza toda acción que nombre un dispositivo por su dirección de hardware. Una acción sobre un puerto de switch o una dirección sigue funcionando. Si la advertencia permanece mientras la base de datos funciona, restaure el ajuste desde una copia. |
| La copia guardada de una lista de amenazas no se puede leer (4.10.1) | La lista guardada está dañada. DENIS no compara nada con esa lista; las demás siguen funcionando. Actualícela en Ajustes, Datos, Fuentes de listas de amenazas. DENIS además vuelve a descargarla por sí solo en la siguiente comprobación, cada 6 horas. |
| El periodo de aprendizaje de toda la red está en pausa desde hace … (4.10.1, código `learning_paused`) | Alguien pausó *Reiniciar el modo de aprendizaje* en la página Reglas. Una pausa detiene la cuenta atrás, no el silencio: DENIS no genera ninguna alerta para ningún dispositivo hasta que una persona continúe o termine el periodo. Tras 7 días la lista *Requiere atención* del Panel también lo dice. |
| La tarea en segundo plano *X* falló N veces seguidas (4.5) | Una de las tareas que reconcilian elementos de trabajo o fusionan dispositivos unidos falla una y otra vez. El error está en la advertencia; el registro del servicio tiene más. |
| La tarea en segundo plano *X* lleva … en ejecución sin terminar (4.10.1) | Una ejecución de una tarea en segundo plano lleva más de seis horas, así que la tarea no vuelve a empezar. El registro del servicio nombra lo que estaba haciendo por último; un reinicio del servicio DENIS la vuelve a arrancar. |
| Las claves de acceso están desactivadas en esta consola / Las claves de acceso guardadas se crearon para *anterior* (4.5) | Se dice al arrancar y se mantiene en la página: la política de inicio de sesión pide claves de acceso pero no pueden usarse en este arranque (sin `--public-url`, o una dirección pública nueva). Las cuentas limitadas a claves de acceso inician sesión con su contraseña hasta que vuelvan a funcionar; `denis user reset-passkeys <name>` quita las claves antiguas de una cuenta. Desde la 4.7.0 también cuando la política de claves de acceso está desactivada pero la política *se requiere un segundo paso* cubre cuentas cuyo único segundo paso es una clave de acceso (sin aplicación de autenticación activada): inician sesión solo con su contraseña mientras las claves de acceso están desactivadas. También se cuenta una cuenta cuya aplicación de autenticación no se puede leer (DENIS no puede saber si tiene una). Solo es un aviso; el inicio de sesión se comporta como antes. |
| Esta base de datos es más antigua que la última que ejecutó esta instalación (4.5) | Se detectó al arrancar una restauración desde una copia antigua (ver arriba). Se muestra durante 30 días. |
| El nodo de reserva *host* ejecuta DENIS *versión* … (4.5) | El nodo en espera de un par PostgreSQL no puede abrir el esquema de la base de datos y no tomaría el mando. Actualícelo. |
| La exportación a *destino* no funciona desde hace *tiempo* / La configuración guardada de la exportación SIEM no supera las comprobaciones de esta versión (4.5) | La exportación a SIEM u OpenObserve lleva 15 minutos fallando, o sus ajustes guardados no pasan una comprobación de esta versión (la exportación sigue funcionando como está configurada). |
| No se pueden leer los ajustes guardados de la exportación a SIEM (4.11.0) | DENIS no puede leer lo que está guardado, así que no se envía nada. Se muestra enseguida, también cuando la exportación estaba desactivada. Introduzca los ajustes de nuevo y guárdelos. |
| La autoridad TLS local de *carpeta* no se puede leer (4.5) | `ca.pem`/`ca.key` están pero no se abren; no se sustituyen solos (los agentes los fijan). Restáurelos, o elimine ambos para crear uno nuevo. |
| Se eliminaron N dispositivos de la base de datos mientras el descubrimiento aún los tenía / Se quitaron N dispositivos … (4.5, aviso) | El inventario en vivo soltó filas que la base de datos ya no tenía, o la pasada de envejecimiento de un sitio casi lleno eliminó dispositivos a los que nada hacía referencia. Si se ven de nuevo, vuelven como dispositivos nuevos. |
| Se perdieron por el camino informes de estos agentes / Agentes remotos descartaron N registros de flujo / Dos colectores informan como el mismo agente (4.5) | Un hueco en la secuencia de informes de un agente (desde la 4.5.4 se lee del libro de lotes, así que un reinicio del maestro no lo borra; se muestra un día, con el número de informes y la antigüedad del último hueco), registros que sus búferes llenos expulsaron mientras el maestro no podía recibirlos, o dos procesos con el mismo id de agente (una máquina clonada). |
| Los informes de estos sitios se interrumpieron en este maestro / fallaron en cada intento y se apartaron / fueron rechazados por este maestro (4.5.4) | Una parte o la totalidad de un informe que envió un sitio remoto no está en esta base de datos. Cada advertencia nombra los sitios con un recuento y la antigüedad del caso más reciente, durante un día; **Sitios** enumera cada caso de los últimos 7 días con su intervalo de tiempo y motivo. Consulte [Huecos en lo que informó un sitio remoto](#huecos-en-lo-que-informó-un-sitio-remoto). |
| DENIS no pudo leer estos switches desde este servidor en N lecturas seguidas (4.6.0) | Fallaron tres o más intentos seguidos de leer un switch que está activado. Este servidor no obtiene respuesta; eso no dice que el switch esté caído. Compruebe la dirección, las credenciales SNMP y la ruta desde este servidor ([Solución de problemas](troubleshooting.md)). |
| La dirección guardada de estas integraciones contiene un usuario o una contraseña: … (4.10.0, código `address_with_credentials`) | La integración se guardó antes de que DENIS rechazara una dirección así. Sigue funcionando. Abra cada una en *Ajustes*: la dirección se muestra sin esa parte. Introduzca las credenciales en los campos hechos para ello, guarde y cambie esa contraseña, porque las copias anteriores pueden contenerla. |
| N acciones hechas por DENIS por una vía que ya no usa no tienen hora de fin (4.7.0, código `nac_no_end`) | Dos tipos de registro que ninguna tarea termina: las tareas de caducidad y reconciliación los dejan, así que solo una persona puede. Puertos de switch que apagó el primer control de puertos (4.0 y 4.1), y bloqueos creados con la propia solicitud de bloqueo de un conector (hasta la 4.6, marcados «Antigua solicitud Block» en la lista). La nota cuenta los registros todavía vigentes, por tipo y por conector. Libere las acciones de puerto en *Red* → *Respuesta* → *Bloqueado actualmente por DENIS*; donde DENIS ya no pueda (el switch se quitó, no tiene credencial de escritura o tiene otra dirección, o se renombró el puerto), cierre el registro con *Resuelto a mano*. Los bloqueos de la antigua solicitud de bloqueo se liberan a mano en el dispositivo desde la 4.9.0 y después se cierran con *Resuelto a mano*. La nota justo anterior de la lista, «N enforcement actions by DENIS are in force» (código `nac_ports_disabled`), cuenta todas las acciones vigentes de todo tipo y termina cuando termina cada una. |
| Registro N: DENIS no puede liberar / ya no libera / no libera el bloqueo de … hecho a través de … por una antigua solicitud Block (4.9.0, códigos `nac_old_row_manual_release`, `nac_old_row_connector_gone`, `nac_old_row_no_target` y `nac_old_row_other_destination`) | Una advertencia por registro (como máximo diez) que la comprobación de arranque de la 4.9.0 encontró todavía vigente y que DENIS no libera: desde la 4.9.0 no libera ninguno (`nac_old_row_manual_release`; en su lugar, los bloqueos de clientes de UniFi se convierten en acciones ordinarias), y nombra tres casos por separado: su conector se quitó o es de un tipo que esta versión no conoce (`nac_old_row_connector_gone`), el registro no dice qué se bloqueó (`nac_old_row_no_target`), o un registro de UniFi nombra otro controlador o sitio distinto del que nombra ahora el conector, o no dice cuál (`nac_old_row_other_destination`: quite el bloqueo en el controlador y sitio donde se creó). Quite a mano el bloqueo en el dispositivo (la entrada que creó DENIS tiene un nombre o comentario que empieza por `DENIS`) y después cierre el registro en *Red* → *Respuesta* → *Bloqueado actualmente por DENIS* con *Resuelto a mano* (la contraseña, un motivo y la casilla). La advertencia desaparece cuando se cierra el registro. Consulte [Acciones sin hora de fin](enforcement.md#acciones-sin-hora-de-fin-470). |
| Las lecturas del switch van con retraso (4.6.0) | La lectura programada más reciente de un switch empezó más de dos intervalos después de lo debido. Los switches se leen uno tras otro, así que un switch lento o silencioso retrasa a los demás. |
| Los contadores de tráfico de … se omitieron en algunas lecturas (4.6.0) | En al menos 3 de las últimas 12 lecturas de un switch los contadores tardaron más de sus 5 segundos y se omitieron. La lista de puertos y la topología sí se leyeron. |
| … no ofrece contadores de tráfico que DENIS pueda usar (4.6.0) | El estado de los puertos está activado y la lectura más reciente del switch no encontró ningún contador de bytes (ni de 64 ni de 32 bits). Un puerto cuyos únicos contadores son de 32 bits, demasiado pequeños para su velocidad con este intervalo, dice «Este switch no lo ofrece» en su propia fila sin esta advertencia. |
| … no se lee: *motivo* (4.6.0) | El intento más reciente, del último intervalo, no lo permitió una política de esta instalación (la política de salida del inquilino). |
| Comprobaciones de servicio (4.6.0, códigos `checks_job_stalled`, `checks_late`, `checks_icmp_not_permitted`, `checks_store_failing`; consejos: `checks_passive_only`, `checks_near_limit`) | La tarea no ha terminado una pasada en minutos; las comprobaciones se ejecutan con retraso; a este servidor no se le permite enviar ping (dé al servicio `CAP_NET_RAW` o defina `net.ipv4.ping_group_range`); las comprobaciones no pueden leerse de la base de datos; este servidor se arrancó solo en pasivo; hay 90 o más de un máximo de 100 comprobaciones listadas. Cada una se explica en [Comprobaciones de servicio](service-checks.md#advertencias-de-estado-de-las-comprobaciones-de-servicio). |
| Cambios de configuración (4.6.0, códigos `config_partial`, `config_read_failing`; consejo: `config_not_supported`) | Solo pudieron leerse parte de las marcas de tiempo de la configuración de un switch; no pudieron leerse durante más de 3 lecturas; el switch no ofrece ninguna. No se compara nada que no se haya leído. Consulte [Cambios de configuración](config-changes.md#avisos-y-estados-de-estado). |

Estas filas de Estado las producen las propias comprobaciones y la vigilancia de configuración y se muestran en la página Estado como en
la consola; sus códigos no cambian. Las demás advertencias nuevas de la 4.6.0 llevan también un `code` estable (desde la revisión
de la 4.6.0): `switch_unreadable`, `switch_reads_late`, `switch_counters_skipped`, `switch_counters_not_offered`,
`switch_not_allowed`, `db_migrated_without_copy`, `backup_copy_heavy`, `db_wal_large`, `east_west_capped`,
`passive_dns_capped`, `flows_unchecked`, `nac_unlisted_moves`, `nac_ports_disabled`, `nac_no_end` (4.7.0), `nac_old_row_connector_gone` y `nac_old_row_no_target` (4.9.0), `nac_plain_credentials`,
`nac_invalid_config`, `address_with_credentials`, `msp_mirror_not_sending` y `storage_read_only` (4.10.0), `agent_batch_interrupted`, `agent_batch_set_aside`, `agent_batch_refused`,
`agent_batches_dropped`, `agent_batches_lost`. Los problemas del equipo (4.8.0) son `host_clock_unsynchronised`,
`host_capture_not_reading`, `host_swap_pressure`, `host_backup_space_low`, `host_restart_wanted` (consejo) y `host_figures_old` (4.10.1); consulte
[Problemas del equipo en Estado](#problemas-del-equipo-en-estado-480). Un script compara el código, nunca la
frase.

Una persona que solo puede leer algunos sitios ve las advertencias que nombran agentes (informes que faltaron, se interrumpieron,
se apartaron, se rechazaron o se abandonaron en el sitio, registros de flujo descartados, dos recolectores como un agente) solo para esos sitios;
las demás se dejan fuera y no se cuentan. El recuento de cambios de estado de aplicación fuera de la tabla de estados de DENIS se muestra en
la página Estado y no cuenta para la insignia del menú.

**Tablas de estados.** Cada estado que DENIS conserva (una acción de aplicación, el marcador de actualización, una propuesta de Autopilot, una sugerencia
de identidad, el envío de un aviso, un elemento de trabajo, un inquilino, un mensaje en la cola de envío) tiene sus cambios permitidos en una
tabla. Desde la 4.7.0, una acción de aplicación no avanza por un cambio
que su tabla no enumera: no se escribe nada y el registro lo dice con el código `unlisted_move`. Una liberación, una caducidad
o una comprobación que encuentra que el cambio ha desaparecido nunca se rechaza; cuando no está en la tabla se escribe, se marca en el
registro de estados de la acción y se cuenta en la página Estado como antes. Desde la 4.10.1 las propuestas de Autopilot, las sugerencias de identidad,
los avisos, los elementos de trabajo y los inquilinos siguen la misma regla: un cambio que su tabla no enumera se rechaza y se registra con
ese código. El marcador de actualización es la excepción: un cambio no enumerado se escribe y se registra como `error`, porque un
rechazo ahí podría detener a medias una actualización o una vuelta a la versión anterior. Para buscarlo: `grep unlisted_move` en el registro del servicio (`journalctl -u denis`
en Linux). Un mensaje de la cola de envío ya solo se movía según su tabla por las propias sentencias de la base de datos;
desde la 4.7.0, un mensaje que se está enviando solo puede abandonarlo el nodo que lo envía (en un par, un nodo cuya
reclamación tomó el otro ya no puede terminar el envío del otro).

**Trabajo en segundo plano** (al final de la página Estado, plegado) enumera cada tarea periódica con su última ejecución completada,
su último intento y el último error; cada línea de servicio con su estado y la última vez que fue bien; y cada tarea supervisada
con su estado, reinicios y último error. Las tareas periódicas guardan su registro en la base de datos (ajustes `jobrun.<job>`),
así que sobrevive a un reinicio. Cuando la propia página Estado no puede leerse (falla `/api/system`), la página dice «No se pudo leer el estado» con el motivo y la insignia del menú muestra **!**, en lugar de mantener la última página buena.

Estas advertencias desaparecen cuando cesa la causa. Un reinicio pone a cero los contadores (no la causa).

## Lectura de switches (estado de los puertos, 4.6.0)

El estado de los puertos es Experimental; lo que lee y muestra está en [Switches](switches.md#salud-de-puertos-tráfico-errores-y-reinicios-experimental-460).
Para la persona que administra DENIS:

* **La tabla de Estado *Lecturas de los switches*** tiene una fila por switch de la lista: su estado de puertos (activado, desactivado o sin determinar
  para un switch anterior a la 4.6.0), la última lectura y la última buena, con cuánto retraso empezó la lectura programada
  más reciente, fallos seguidos, el tiempo que tardó, qué pasó con los contadores (leídos, en parte, omitidos, no ofrecidos, aún no
  tocan, desactivados), los puertos muestreados y las últimas 24 horas (fallidas, omitidas, no permitidas). Se construye con una fila por
  intento de leer un switch (tabla `switch_polls`), escrita para cada switch con el estado de puertos activado o desactivado. Dice cómo
  le va a este servidor al leer el switch, nunca si el switch funciona.
* **El presupuesto de lectura.** Los switches se leen uno tras otro, un bloqueo por switch (la relectura de una acción de puerto espera
  el mismo bloqueo). Los contadores se leen dentro de la lectura del switch, justo después de su lista de puertos, con un límite de
  5 segundos para todos y un reintento por petición; cuando se agota, los contadores quedan «omitidos» en esa lectura y
  el resto del switch se lee como siempre. Solo se leen cuando la última medición de un puerto tiene al menos 4 minutos,
  así que un **Leer ahora** justo después de una lectura programada, o un intervalo de 60 segundos, no añade una segunda medición. Los
  5 segundos y los 4 minutos son fijos en la 4.6.0.
* **Retroceso.** Un switch que falló tres lecturas programadas seguidas se lee solo cada dos intervalos hasta que una
  lectura tiene éxito; un **Leer ahora** con éxito lo devuelve enseguida al horario normal. Una lectura que la política de salida del
  inquilino no permite escribe como máximo una fila «no permitida» por intervalo.
* **Alta disponibilidad.** Solo el nodo activo lee switches; un nodo que pierde su concesión mientras un switch responde no escribe
  nada de esa lectura.
* **Lecturas extra (4.6.0).** Con el estado de puertos activado, una lectura pide además las cifras de procesador, memoria y PoE, y con
  la vigilancia de configuración de un switch Cisco activada, tres marcas de tiempo. Se ejecutan en una fase propia con un límite de 3 segundos
  que queda dentro del tiempo que ya tenían los contadores (así que el bloqueo por switch no se mantiene más que antes), un reintento
  por petición, y cada tabla cortada en 256 filas. Cuando los contadores usaron todo su tiempo, los extras se omiten en esa
  lectura («no se sabe», nunca 0 %). Nunca hacen fallar la lectura. Consulte [Switches](switches.md#cifras-del-equipo-procesador-memoria-tiempo-en-marcha-460).
* **La agregación horaria** se ejecuta en el ciclo horario de retención en el nodo activo, como máximo 48 horas por switch y pasada.
  Un fallo se escribe en el registro y se reintenta a la hora siguiente; las muestras brutas que cubre se conservan hasta que lo consigue.
  Cuando las horas guardadas (de puertos o de comprobaciones de servicio) son posteriores al reloj de este equipo, una línea en el registro
  indica que se compruebe el reloj, y la agregación continúa desde la hora más reciente anterior al reloj. De las horas posteriores, aquellas cuyas
  muestras brutas aún se conservan se eliminan y se suman de nuevo cuando llega su momento; las demás se quedan, así que un reloj atrasado no pierde historial.
* **Métricas**: `denis_switch_read_fail_streak` y `denis_switch_read_lag_seconds`, consulte
  [Supervisar el propio DENIS](#supervisar-el-propio-denis-prometheus).
* **Copia de seguridad y restauración.** Las tablas del estado de puertos (`port_samples`, `port_last`, `switch_polls`,
  `infra_conditions`, y desde la 4.6.0 `port_link_changes`, `poe_ports`, `port_hourly`, `switch_hourly`) forman parte de la base de datos y de toda copia; no contienen credenciales (el texto de error de una
  lectura se guarda sin secretos). Las comunidades SNMP y las contraseñas SNMPv3 se dejan fuera de las copias como los demás
  secretos de integraciones: tras una restauración, introdúzcalas de nuevo, o las lecturas de esos switches fallan y «no se puede leer»
  se abre tras tres de ellas (mejor estimación de lo que ve un operador; no probado). El historial restaurado termina en el momento de
  la copia: cuando el hueco supera tres intervalos (al menos una hora), la primera lectura tras la restauración muestra
  «No se sabe: pasó demasiado tiempo desde la lectura anterior» en lugar de una media que lo abarque, y la lectura siguiente vuelve
  a medirse. Las condiciones están como en el momento de la copia y se juzgan de nuevo desde la siguiente lectura.
* **Borrar todos los datos** elimina las cuatro tablas con el resto del inventario; quitar un switch de la lista elimina sus
  filas; la depuración horaria conserva el [periodo de historial de puertos](#retención).
* **Volver atrás.** El esquema V66 mantiene el suelo de compatibilidad: en SQLite, una compilación que conoce el suelo pero se detiene en la V65
  abre tal como está una base de datos con las tablas de estado de puertos y las deja a ellas y a sus filas en paz, así que volver atrás es cambiar el programa y el
  historial sigue ahí para la siguiente actualización ([Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)).
  En PostgreSQL, una compilación por debajo del número de esquema de la base de datos la rechaza en la 4.6.0 diga lo que diga el suelo, y el camino de vuelta
  es el volcado hecho antes de la actualización. Para quitar las tablas a mano, consulte [Volver atrás de la V66](#volver-atrás-de-la-v66) y, para las tablas posteriores, [V68](#volver-atrás-de-la-v68).

## Comprobaciones de servicio y cambios de configuración (4.6.0, experimental)

Las dos son Experimentales y están desactivadas hasta que un administrador añada una comprobación o active la vigilancia de un switch. Lo que hacen está en
[Comprobaciones de servicio](service-checks.md) y [Cambios de configuración](config-changes.md). Para la persona que administra DENIS:

* **Alta disponibilidad.** Solo el nodo activo ejecuta comprobaciones, lee los switches y genera sus avisos. Un resultado que
  llega después de que un nodo pierda su concesión se descarta, no se escribe.
* **Solo pasivo.** Un servidor arrancado con `--passive-only` no ejecuta comprobaciones (Estado lo dice); sigue leyendo un switch que
  un administrador configuró, y esa lectura lleva las marcas de tiempo de configuración cuando la vigilancia está activada.
* **Lo que envía una comprobación.** Solo a los destinos listados, desde las direcciones propias de este servidor, consulte
  [Seguridad](security.md#comprobaciones-de-servicio-460-experimental). Prevea una regla de cortafuegos para ICMP, los puertos TCP listados y DNS
  desde este servidor si filtra el tráfico saliente.
* **Copia de seguridad y restauración.** Las tablas de comprobaciones (`check_runs`, `check_state`, `check_hourly`) y de cambios de configuración
  (`config_state`, `config_events`) forman parte de la base de datos y de toda copia. La lista de comprobaciones es un ajuste
  (`checks.list`) y forma parte de los ajustes; el ajuste industrial es `checks.ot_policy`. Ninguno contiene contraseñas, secretos ni
  configuraciones. Tras una restauración las comprobaciones vuelven a ejecutarse desde su siguiente hora prevista, y la primera lectura
  de la configuración de un switch tras una restauración vuelve a ser la primera (no genera ningún suceso).
* **Borrar todos los datos** elimina las tablas de ambas; quitar una comprobación o un switch elimina sus filas.
* **Volver atrás.** Los esquemas V68, V69, V70, V71 y V72 mantienen el suelo de compatibilidad: una compilación 4.6.0 que no los conoce
  usa tal cual una base de datos así y deja en paz las tablas, columnas e índices nuevos (consulte [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)).
  Para quitarlos a mano: [V72](#volver-atrás-de-la-v72), [V71](#volver-atrás-de-la-v71), [V70](#volver-atrás-de-la-v70), [V69](#volver-atrás-de-la-v69), [V68](#volver-atrás-de-la-v68).

## ¿Es su conexión, o es DENIS?

El botón de icono junto a **Escanear ahora**, en la cabecera, abre una **prueba de estabilidad de la conexión** de 10 a 20
segundos, no una prueba de velocidad. Mide la pérdida de paquetes, la fluctuación y la latencia en dos tramos a la vez: la conexión
propia de este navegador con DENIS, y la conexión propia de DENIS con su pasarela o con un resolutor público
(a su elección, en los ajustes de la propia prueba: elija «solo pasarela» en una red sin acceso a
internet). Como se miden los dos tramos, el resultado puede decir *qué lado* fue inestable, no solo que
algo lo fue.

El resultado valora la conexión por separado para navegación web, una videollamada y transmisión en 1080p/4K:
cada una tiene una tolerancia distinta a la pérdida y la fluctuación, así que a menudo una está bien mientras otra es dudosa
o mala, cada una con la cifra concreta que la hizo saltar. También dice si la actividad de red reciente
del propio DENIS (un barrido o escaneo) coincidió con la prueba y empeoró las cosas de forma medible, no tuvo ningún
efecto, o no se estaba ejecutando en absoluto (un barrido que ya estaba en marcha cuando empezó la prueba también cuenta): la pregunta que esta función existe para responder. Cada resultado se
guarda y se muestra en la página **Estado** con un breve historial, así que un patrón a lo largo de las pruebas (un barrido
que siempre coincide con problemas, por ejemplo) se hace visible con el tiempo.

## Seguir una corrección: elementos de trabajo

Un hallazgo o un elemento de las principales exposiciones puede convertirse en un **elemento de trabajo** (*Seguir la corrección…*, desde el
panel del dispositivo o la página Hallazgos): un responsable, un estado, una fecha límite y notas, y opcionalmente un
ticket de Jira o ServiceNow enlazado (DENIS puede crearlo, o puede enlazar a mano uno existente). Cuando se creó un ticket pero se
perdió su respuesta, el siguiente intento busca y enlaza ese ticket en lugar de crear otro (desde la 4.10.1).
DENIS confirma la corrección por sí mismo, con uno de tres métodos según lo que tenga sentido para ese
hallazgo: volver a escanear el dispositivo, comprobar que el registro subyacente simplemente ha desaparecido, o vigilar
que no haya habido más contacto que coincida con el problema durante un número de horas fijado (24 de forma predeterminada,
un administrador puede cambiarlo) mientras el dispositivo sigue en línea. Una corrección confirmada se vigila durante 30
días y se reabre automáticamente si el problema vuelve.

Un elemento de trabajo creado desde los *Hallazgos relacionados* de un [incidente](incidents.md#hallazgos-relacionados) recuerda desde qué incidente se
siguió («From incident #12», un enlace) y lo conserva cuando el incidente se resuelve o caduca después; un elemento de trabajo
creado desde la página Hallazgos o un panel de dispositivo no tiene ninguno.

## Lo que hace DENIS mientras una función está desactivada (4.6.2)

Una función desactivada, o que no tiene sobre qué trabajar, no hace ningún trabajo en segundo plano más allá de un breve vistazo de vez en
cuando. Medido con una prueba que ejecuta las tareas en segundo plano de una instalación nueva (sin canal, sin switch, sin acción de
aplicación, Autopilot desactivado, sin enlace con MSP) durante diez minutos simulados: unos 420 accesos a la base de datos en lugar de unos 1640
(verificado con la prueba `idle_cost_tests`; falla cuando una tarea vuelve a trabajar más). Lo que puede notar:

| Tarea | Mientras está inactiva | Cuando empieza a trabajar |
|---|---|---|
| Notificaciones | los avisos en espera se siguen enviando; la lista de dispositivos solo se lee cuando un canal tiene alertas nuevas | sin cambios |
| Cola de envío | una cola vacía se mira una vez por minuto en lugar de cada 5 segundos | enseguida cuando DENIS encola un mensaje; un reintento en espera conserva los 5 segundos |
| Acciones de aplicación con tiempo | sin ninguna acción en el libro, una lectura cada 30 segundos y ninguna escritura (4.7.0; antes cada 10 segundos) | la tarea se despierta cuando una acción recibe un fin o uno anterior, y duerme hasta el fin más cercano; una acción termina en los 10 segundos siguientes a su vencimiento, como máximo 30 |
| Autopilot (desactivado) | la limpieza se ejecuta una vez por hora en lugar de cada minuto | de nuevo cada minuto mientras una propuesta anterior siga abierta, pospuesta o aprobada, así que todavía termina a tiempo |
| Respuestas de Autopilot por teléfono (ntfy) | se buscan una vez por minuto mientras Autopilot está desactivado o ningún canal ntfy emparejado aprueba | cada 5 segundos en cuanto uno lo hace |
| Sondeo de switches | sin ningún switch listado, una lectura de la lista cada 30 segundos y una pasada completa cada 10 minutos | un switch guardado en la lista se lee en la siguiente pasada |
| Enlace con MSP | sin enlace, o con el enlace desactivado, el enlace se lee cada 10 segundos en lugar de cada 2 | un emparejamiento en la consola se conecta enseguida; uno desde la línea de órdenes, en 10 segundos |

## ¿Cuán grande puede ser una instalación?

Medido en un solo portátil (8 núcleos, SQLite, compilación de versión, un sitio sintético), no en un servidor y sin navegadores reales, así que léalo como un orden de magnitud:

| Dispositivos en una base de datos | Usuarios de consola a la vez | Resultado |
|---|---|---|
| hasta 10 000 | hasta 4 | cómodo: el ciclo de escritura de 2 segundos termina en menos de 0,2 s y las páginas de la consola responden en bastante menos de un segundo |
| hasta 1000 | 16 | cómodo |
| 10 000 | 16 | el ciclo de escritura tarda hasta 1,9 s (todo el ciclo) y las páginas hasta 1,3 s |
| 50 000 | 1 usuario ocasional | el ciclo de escritura tarda 1,1 s, 1,9 s como mucho; con cuatro usuarios se queda atrás. No admitido |

Estas cifras son de antes de la 4.10.1, cuando todo el trabajo compartía una conexión a la base de datos: una página lenta (una lista de dispositivos con 50 000 dispositivos tarda de 0,25 a 0,45 s, un informe hasta 1,5 s) retenía las escrituras que iban detrás. El motor en sí no era el límite. Desde la 4.10.1, las lecturas de listas y detalles tienen su propia conexión (arriba) y ya no retienen las escrituras; la tabla no se ha vuelto a medir. Un grupo de varias conexiones de lectura no está construido (un prototipo en el banco de pruebas mantuvo el ciclo de escritura en 0,3 a 0,4 s con 16 usuarios y 50 000 dispositivos). Las bases de datos separadas (una por inquilino) tienen conexiones separadas; varios sitios en una base de datos no se midieron.

**Con captura en vivo (4.5.1).** Un segundo conjunto de mediciones ejecutó toda la cadena a la vez en el mismo portátil: tráfico sintético de 35 000 tramas por segundo, el detector, el ciclo de escritura de 2 segundos y lectores de consola (ejecuciones únicas de 60 segundos en una máquina ocupada, así que las diferencias de menos de un 30 % son ruido):

| Dispositivos | Lectores de consola | Ciclo de escritura más largo | Lista de dispositivos (percentil 95) | Pico de memoria |
|---|---|---|---|---|
| 20 000 | 0 / 4 / 16 | 0,6 / 1,1 / 1,9 s | - / 0,26 / 0,53 s | 0,6 / 1,2 / 1,4 GB |
| 30 000 | 0 / 4 / 16 | 0,9 / 1,2 / 2,3 s | - / 0,35 / 0,79 s | 0,8 / 1,9 / 2,0 GB |

No se perdió ninguna trama en ninguna de estas ejecuciones. Antes de la 4.5.1, el ciclo de escritura más largo con estos tamaños era de 3,3 a 3,9 s, porque esperaba detrás de escrituras largas de conexiones y nombres de DNS pasivo y detrás del guardado periódico del detector; ahora van a la base de datos en pasos pequeños. A 149 000 tramas por segundo y con 50 000 dispositivos, la misma configuración no se repitió con la 4.5.1 y debe leerse a partir de las cifras de la 4.5.0, que se atascaron allí. **Verificado hasta 30 000 dispositivos a 35 000 tramas por segundo. Léalo como el mayor tamaño que se ha demostrado que maneja una instalación SQLite en este portátil; más allá no está medido.** Los lectores de esta prueba cargan toda la lista de dispositivos en cada llamada, como hace una consola sin tope, y cada decodificación es grande: prevea 2 GB o más de memoria para 30 000 dispositivos con varias personas en la consola. Las llamadas de estado y exposición de la consola, que la 4.5.1 lee sin decodificar cada dispositivo, se quedan cerca de 0,1 a 0,3 GB en una prueba aparte solo del servidor.

**Qué es esta tabla, en palabras sencillas.** Procede de un banco de pruebas sintético, no de una red real, y las cifras son una orientación, no una promesa:

* El tráfico son **tramas generadas entregadas al proceso de captura**. No intervino ninguna tarjeta de red, controlador ni núcleo, así que «no se perdió ninguna trama» significa que no se perdió ninguna trama *dentro de DENIS*. La pérdida en el núcleo o el controlador en una interfaz real no se cuenta: el banco solo tiene los contadores de software propios de DENIS.
* Las **observaciones DNS se inyectan delante del detector**, no se analizan a partir de paquetes.
* Los **lectores de consola llaman directamente al almacén, no por HTTP**. No hay servidor web, TLS, inicio de sesión ni navegador en su tiempo, así que las páginas reales son más lentas que las cifras.
* El **«ciclo de escritura más largo» es el tiempo de la propia escritura en la base de datos** (`FlushPlan::write`, el paso que guarda los dispositivos cambiados), no el ciclo entero con el detector y el muestreo a su alrededor.
* Cada celda es una **sola ejecución de 60 segundos** en un portátil que estaba haciendo otras cosas. Las diferencias de menos de un 30 % son ruido; no lea una celda contra otra como una tendencia.

**PostgreSQL no acelera un solo sitio.** Sigue siendo la elección para alta disponibilidad. Escribir un dispositivo cambiado es una
ida y vuelta, y PostgreSQL confirma una vez por bloque: el ciclo de escritura (`FlushPlan::write`) entrega al almacén los dispositivos cambiados
en bloques de hasta 500 (`save_assets_batch`), y PostgreSQL confirma cada bloque como una transacción (unos 4 ms por
ida y vuelta frente a 0,1 ms en SQLite). Las cifras que se midieron, sin embargo, son de **antes** de esto: se tomaron
cuando el ciclo de escritura todavía confirmaba una vez por dispositivo, en la configuración de pruebas (PostgreSQL en Docker en un portátil, así que más lento que un servidor
nativo): 1,5 s con 10 000 dispositivos sin usuarios, y más del ciclo de 2 segundos con 50 000. La escritura por bloques **no se ha
vuelto a medir**, así que la estimación de unos 5000 dispositivos por sitio en PostgreSQL es **la medición antigua sobre la ruta de escritura
antigua**; ahora probablemente sea conservadora, y no está verificada en hardware de servidor.

### Huecos en lo que informó un sitio remoto

Un agente remoto envía sus observaciones en informes numerados y vuelve a enviar un informe hasta que el maestro lo confirma.
Desde la 4.5.4, el maestro escribe una fila por informe en un libro (tabla `agent_batches`): qué sitio, qué ejecución y número,
el SHA-256 del cuerpo, el intervalo de tiempo que cubren sus registros y **hasta dónde llegó el maestro con él**. El informe en sí
no se guarda. El libro es lo que hace visibles y acotados estos casos:

| Lo que ocurrió | Lo que hace el maestro | Lo que usted ve |
|---|---|---|
| El maestro se detuvo o falló mientras aplicaba un informe (un fallo, un reinicio, un error de base de datos) | El agente vuelve a enviar el informe. El maestro continúa tras la última parte que había empezado. La parte que estaba empezada cuando se detuvo **no se vuelve a aplicar** (no puede saber si terminó, y nunca se cuenta nada dos veces); todo lo posterior se aplica. | El informe aparece como incompleto con la parte que falta (por ejemplo, «registros de flujo»). Si se detuvo antes de empezar ninguna parte que cuenta, el reenvío lo aplica todo y no aparece nada. |
| El maestro se detuvo y el agente nunca reenvió el informe (se rindió, o se reinstaló) | Pasadas 6 horas sin reenvío, el informe se cierra. | Aparece como «interrupted and not sent again» desde la parte donde se detuvo. Antes de eso, a partir de 10 minutos, como «waiting for the site to send it again». |
| Un informe falló 10 veces seguidas con un fallo del programa (un pánico), también a través de reinicios del maestro | Se aparta: se le dice al agente que lo descarte y no se aplica nada más de él. Un fallo dentro de una parte que cuenta cuesta solo esa parte: el reenvío la deja fuera y aplica el resto. | Aparece como «set aside». Conserve el registro del servicio y comuníquelo. |
| Nunca llegaron informes (el agente los descartó: el maestro estuvo ausente demasiado tiempo, un informe era demasiado grande o fue rechazado) | El siguiente informe que llega muestra el hueco en los números. | Aparece como «N reports never arrived», con el intervalo de tiempo entre el informe anterior y el posterior. |
| Llegó un segundo cuerpo distinto bajo un número que ya tiene uno | Se rechaza (un número, un cuerpo). Si el primer cuerpo aún estaba sin terminar, se cierra como incompleto. | Aparece como «refused». La causa habitual son dos recolectores que funcionan con la configuración de un mismo agente (una máquina clonada con su cola). |

Dónde: **Sitios** muestra «Incomplete data: N» bajo la hora del último informe de un sitio, con una línea por caso (intervalo de tiempo, motivo,
número de informe) durante 7 días; **Estado** avisa durante un día; la campana recibe un aviso de la categoría *agent* por sitio (como máximo
uno por hora, las repeticiones se cuentan), que sigue sus canales de notificación como todo aviso. La hora del «último informe» de un sitio
por sí sola no le dice esto: un sitio puede informar cada pocos segundos y aun así tener un hueco.

Lo que esto no hace (documentado): no recupera la parte que falta, y no hace duradera la memoria propia del
detector. Los recuentos de volumen y de líneas base se mantienen en memoria y se guardan según el horario del detector, como en la
captura local, así que un fallo del maestro puede perder unos minutos de ellos para informes que el libro da por aplicados. Un paso cuya
finalización no pudo escribirse (la base de datos desapareció en ese momento) se trata como interrumpido: el libro yerra
del lado de «incompleto», nunca del lado de contar dos veces.

Las filas del libro se conservan 7 días tras su último cambio, depuradas cada hora. Por sitio se conservan como máximo las 2000 filas más recientes de
informes aplicados enteros (a un informe cada 15 segundos, unas 8 horas; solo sirven para reconocer un reenvío)
y como máximo las 20 000 más recientes de las demás, así que un hueco sigue apareciendo sus 7 días (desde la 4.6.0; antes, las filas
aplicadas contaban contra las mismas 2000 y sacaban un hueco al cabo de unas 8 horas). A unos 150 bytes por fila, son
unos 3 MB por sitio como máximo (mejor estimación, no medida). Eliminar un sitio elimina sus filas. **Sitios** y **Estado**
leen como máximo 100 casos por sitio (Sitios enumera los 20 más recientes), así que un sitio con muchos informes rechazados no oculta
a los demás; cuando no puede leerse el libro, **Sitios** sigue enumerando los sitios y dice que no puede saber lo que
falta.

## Actualización

DENIS puede actualizarse a sí mismo desde las versiones publicadas en GitHub (o, si no se puede llegar a GitHub, desde el servidor alternativo), con una copia
de seguridad previa, y puede actualizar sus agentes remotos desde la consola ([Actualizaciones](updates.md)). Para actualizar a mano:

1. Haga una copia de seguridad (arriba).
2. Sustituya el binario `denis` y reinicie el servicio. En un servicio Linux instalado con `install.sh`, simplemente vuelva a ejecutar el
   `install.sh` más reciente: hace los dos pasos ([Implementación](deployment.md#instalación-en-un-servidor-linux-un-servicio-permanente)).

La base de datos se actualiza en su sitio, en una transacción por arranque tanto en SQLite como en PostgreSQL (4.5; antes, SQLite
confirmaba cada paso por separado): un paso que falla, o una caída a mitad de la actualización, deja la base de datos en la versión que tenía
antes del arranque, que el programa que se ejecutaba antes todavía puede abrir. Un paso puede ejecutarse dos veces: una columna, tabla o índice que
añade y que ya existe (una base de datos devuelta a mano a una versión anterior) se omite en lugar de hacer fallar el arranque.

**Una base de datos más nueva que el programa** (4.6.0, SQLite): depende de su suelo de compatibilidad, el DENIS más antiguo que todavía puede
usarla ([Actualizaciones](updates.md#volver-atrás-sin-restaurar-desde-la-460)).

* El suelo admite este programa: la base de datos se abre y se usa tal como está. No se migra nada ni se escribe el número de
  formato; una advertencia en el registro lo dice, y `GET /api/health` muestra `ha.schema` (`version` por encima de `build`).
* El suelo está por encima de este programa, o la base de datos no tiene un suelo legible: se rechaza antes de cambiar nada en el archivo
  (ni siquiera su modo de diario), con un mensaje que conserva las palabras que buscan las herramientas y nombra la versión necesaria:
  `database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way
  this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with
  its secrets.key`. Un programa anterior a la 4.6.0 rechaza todo número de formato más nuevo. En PostgreSQL, un número de esquema más nuevo se
  rechaza en la 4.6.0 diga lo que diga el suelo.

**La copia antes de una actualización** (4.6.0, SQLite). El programa que actualiza una base de datos escribe primero una copia verificada de ella,
exactamente como estaba, en `<data dir>/backups/` (inquilinos: `backups/tenants/<id>/`; una base de datos abierta por una orden sin
directorio de datos: una carpeta `backups` junto a ella), con el nombre `denis-before-<version>-<time>.db`, solo para el propietario. Se conservan las cinco más recientes por
carpeta; `pre-migration.json` en la misma carpeta registra qué copia pertenece a qué actualización. Mantiene un bloqueo
(`.pre-migration.lock`) mientras actualiza: un segundo programa DENIS que quiera actualizar la misma base de datos espera hasta dos
minutos y después se detiene con «another DENIS program is upgrading this database». Si otro programa escribe en la
base de datos entre la copia y la actualización, la copia se vuelve a tomar; tras tres rondas el arranque se detiene con «another
DENIS program is writing to this database» y no se cambia nada (detenga antes el otro programa). Si no hay el doble
del tamaño de la base de datos libre en esa carpeta, o la copia no pasa su comprobación, **la base de datos no se actualiza y el arranque
falla**; el programa que se ejecutaba antes sigue abriéndola. `DENIS_MIGRATE_WITHOUT_COPY=1` (solo por entorno) actualiza sin
la copia, por su cuenta y riesgo: volver entonces a la versión anterior no puede restaurar esa base de datos, y Estado y el
registro lo dicen. No se hace copia de una base de datos nueva, en memoria o al día, de una importación o de una copia de seguridad que se está
abriendo, ni en PostgreSQL (haga usted un `pg_dump` antes de una actualización fuera del actualizador integrado).

**Volver desde la 4.4.** El esquema V57 (4.4, los recuentos del modo de prueba, que la 4.4.1 eliminó: ya ninguna regla puede ponerse a prueba, la columna permanece) añade una columna, `rule_outcomes_daily.trial`
(`INTEGER`/`BIGINT NOT NULL DEFAULT 0`, tanto en SQLite como en PostgreSQL), y nada más; los registros de prueba en sí
viven en las reglas guardadas (ajuste `rules`, campo `rule_modes`), que no necesita migración. Por tanto, volver a la 4.3 significa
restaurar la copia hecha antes de la actualización (la actualización lo hace sola cuando falla); la 4.3 rechaza
una base de datos ya en V57 («newer than this build») en lugar de abrirla. Si debe ejecutar la 4.3 sobre una base de datos V57 sin una copia, la
columna es inofensiva para la 4.3 y puede quedarse; para devolver el esquema a mano, detenga DENIS y póngalo en 56: SQLite
`PRAGMA user_version = 56;`, PostgreSQL `UPDATE schema_version SET version = 56;`. Instalar de nuevo la 4.4 o posterior
más adelante actualiza esa base de datos como de costumbre (desde la 4.5, SQLite omite la columna que ya existe; la propia 4.4
se detenía con «duplicate column name: trial», así que vaya directamente a la 4.5 o elimine antes la columna). Nada más cambia, y la 4.3 ignora los registros de prueba
de las reglas (rechazaría un archivo de reglas que los lleve, por eso una exportación de reglas nunca
los lleva). Las reglas que estaban a prueba entonces simplemente generan sus alertas como de costumbre: nada queda oculto.

**Haga una copia antes de actualizar la 4.4; otros dos cambios no pueden leerlos la 4.3.** Además de V57 y V59 (más abajo), la 4.4 añade V58 en
PostgreSQL (la barrera de escritura; `denis db undo-v58`) y cambia el formato de los secretos guardados en el primer arranque
(de `enc1:` a `enc2:`, de un solo sentido; `denis secrets downgrade-envelope` los convierte de vuelta). El orden de los pasos para un par
PostgreSQL, las órdenes de copia y cómo detener ambos nodos están en
[Alta disponibilidad](high-availability.md#actualizar-un-par-a-la-44); los secretos están en
[Seguridad](security.md#actualizar-el-formato-de-los-secretos-44). El camino de vuelta más sencillo sigue siendo el mismo: restaure la copia hecha
antes de la actualización, junto con su `secrets.key`.

**Caminos de vuelta desde la V65.** A partir del paso posterior a la V65, un paso de esquema que mantiene el suelo de compatibilidad no necesita ningún procedimiento
a mano: la versión anterior (4.6.0 o posterior) abre la base de datos tal como está, así que volver atrás es **arrancar la versión
anterior**. Los pasos V66 a V76 mantienen el suelo (`src/store/compat.rs`) y cada uno sigue teniendo abajo una sección «Volver atrás de la Vnn», para quitar a mano lo que añadió; un paso que sube el suelo siempre tiene una, y las notas de la versión dicen cuál.
La V77 (4.7.0) también mantiene el suelo, pero una base de datos que contiene un secreto de cliente de inicio de sesión único sellado, o una lista de amenazas que
se ha puesto a prueba, ve subido su suelo en la misma transacción: una versión anterior rechaza esa base de datos, y el
suelo permanece subido después de que termine la prueba. El camino de vuelta es la restauración o `denis secrets undo-v77` («Volver atrás de la V77»
más abajo).
Antes de la V65 (los pasos siguientes), cada paso tiene su propio procedimiento.

### Volver atrás de la V59

El esquema V59 (4.4, entrega duradera de alertas) añade dos tablas y nada más: `deliveries` (una fila por mensaje a un
canal: su estado, reintentos y el texto que se envía, nunca una URL, clave o token) y `delivery_events` (qué alertas
lleva una fila). No cambia ninguna tabla existente, así que puede retirarse por sí sola. Una compilación que no conoce la V59 rechaza
la base de datos («newer than this build»); restaurar la copia hecha antes de la actualización es el camino de vuelta sencillo. Para volver atrás
a mano, detenga antes DENIS en todos los nodos (en una base de datos que ya está en V60, retire primero la V60, «Volver atrás de la V60»
más abajo), y después:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE delivery_events;
DROP TABLE deliveries;
UPDATE schema_version SET version = 58 WHERE version = 59;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
PRAGMA foreign_keys = ON;
DROP TABLE delivery_events;
DROP TABLE deliveries;
PRAGMA user_version = 58;
```

Lo que se pierde: los mensajes que aún esperaban enviarse (en cola o en reintento) y el historial de lo que se
entregó, falló o se abandonó. No se tocan las alertas, los incidentes, los dispositivos ni los ajustes, ni tampoco los cursores
de los canales, así que una compilación sin la cola de envío continúa desde ellos y envía lo más nuevo que el cursor. Un mensaje que
esperaba a un receptor caído no se envía tras la vuelta atrás salvo que su alerta siga siendo más nueva que el cursor. El
siguiente arranque de una compilación 4.4 con V59 crea de nuevo las dos tablas, vacías. En PostgreSQL, `denis db undo-v58` rechaza una
base de datos que está en la versión 59: haga antes los pasos anteriores. Las órdenes se ejecutaron contra un archivo SQLite real y un
PostgreSQL 16 real en las pruebas (`store/sqlite/tests_v59.rs`, `store/pg/tests/deliveries_tests.rs`).

### Volver atrás de la V60

El esquema V60 (4.4, la división real de una dirección de hardware) añade una columna, `assets.l2_domain` (cada fila existente recibe
el valor vacío), y sustituye la clave única de una fila de dispositivo, `(site, hardware address)`, por `(site, network, hardware
address)`. No cambia nada más. Una compilación que no conoce la V60 rechaza la base de datos («newer than this build»);
restaurar la copia hecha antes de la actualización es el camino de vuelta sencillo. Para volver atrás a mano, detenga antes DENIS en todos los nodos.
Si un administrador dividió una dirección de hardware, hay filas adicionales (`l2_domain` no está vacío) y la clave antigua las
rechazaría: deshaga antes cada división en la consola (ventana del dispositivo, **Más**, *Deshacer la separación*), o compruebe que no queda ninguna:

```sql
SELECT COUNT(*) FROM assets WHERE l2_domain <> '';   -- must be 0
```

En una base de datos en V61 o posterior, retire antes los pasos más nuevos, empezando por el más reciente; en particular, «Volver atrás de la V72» quita
el índice `assets_agent_mac_dom`, que nombra `l2_domain` (SQLite se niega a eliminar la columna mientras exista).

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP INDEX assets_agent_dom_mac;
ALTER TABLE assets DROP COLUMN l2_domain;
CREATE UNIQUE INDEX assets_agent_mac ON assets ((COALESCE(agent_id, '')), mac);
UPDATE schema_version SET version = 59 WHERE version = 60;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
DROP INDEX assets_agent_dom_mac;
ALTER TABLE assets DROP COLUMN l2_domain;
CREATE UNIQUE INDEX assets_agent_mac ON assets (COALESCE(agent_id, ''), mac);
PRAGMA user_version = 59;
```

Lo que se pierde: nada más que la red de las filas (todas vuelven a ser las filas originales). El ajuste
`identity.mac_split` permanece en la tabla de ajustes y una compilación sin V60 lo ignora. El siguiente arranque de una compilación 4.4
con V60 añade de nuevo la columna, vacía. En PostgreSQL, `denis db undo-v58` rechaza una base de datos que está en la versión 60: haga
antes los pasos anteriores y después deshaga la V59 como se describe allí. Los pasos se ejecutaron contra un archivo SQLite real en las pruebas
(`store/sqlite/tests_v60.rs`); la migración de PostgreSQL la cubren los casos de conformidad compartidos del almacén.

### Volver atrás de la V61

El esquema V61 (4.5, listas de amenazas del administrador) añade dos tablas y nada más: `threat_lists` (una fila por lista: su
origen, acción, ajustes de actualización y antigüedad, el nombre de su credencial sellada y el estado de su última descarga, nunca la
credencial) y `threat_list_entries` (las entradas de cada lista). No cambia ninguna tabla existente, así que puede retirarse
por sí sola. Una compilación que no conoce la V61 rechaza la base de datos («newer than this build»); restaurar la copia hecha
antes de la actualización es el camino de vuelta sencillo. Para volver atrás a mano, detenga antes DENIS en todos los nodos, y después:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE threat_list_entries;
DROP TABLE threat_lists;
UPDATE schema_version SET version = 60 WHERE version = 61;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
PRAGMA foreign_keys = ON;
DROP TABLE threat_list_entries;
DROP TABLE threat_lists;
PRAGMA user_version = 60;
```

Lo que se pierde: todas las listas del administrador y sus entradas. Las credenciales selladas permanecen en la tabla de ajustes
(`threat_list.credential.<id>`) y una compilación anterior las ignora; bórrelas con
`DELETE FROM settings WHERE key LIKE 'threat_list.credential.%'` si no quiere conservarlas. La fila de ajustes
`threat_lists` (los interruptores globales) también se ignora. El siguiente arranque de una compilación 4.5 crea de nuevo las tablas, vacías. En
PostgreSQL, `denis db undo-v58` rechaza una base de datos que está en la versión 61 (en la versión 62, retire primero la V62, más abajo): haga antes los pasos anteriores. Los pasos de SQLite se
ejecutan contra un archivo real en `store/sqlite/tests_v61.rs`.

### Volver atrás de la V62

El esquema V62 (4.5, la consola de listas de amenazas) añade una columna, `threat_lists.csv_column` (la columna de una lista CSV que contiene
el indicador; vacío significa la primera columna). No cambia nada más. Una compilación que no conoce la V62 rechaza la base de datos
(«newer than this build»); restaurar la copia hecha antes de la actualización es el camino de vuelta sencillo. Para volver atrás a mano, detenga
antes DENIS en todos los nodos, y después:

```sql
-- PostgreSQL (one transaction)
BEGIN;
ALTER TABLE threat_lists DROP COLUMN csv_column;
UPDATE schema_version SET version = 61 WHERE version = 62;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, version 3.35 or later)
ALTER TABLE threat_lists DROP COLUMN csv_column;
PRAGMA user_version = 61;
```

Lo que se pierde: la elección de columna de cada lista CSV (esas listas vuelven a leer su primera columna). Para retroceder más,
continúe con «Volver atrás de la V61». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v62.rs`.

### Volver atrás de la V63

El esquema V63 (4.5.4, el libro de informes de agentes recibidos) añade una tabla, `agent_batches`, con tres índices, y
nada más: no cambia ninguna tabla existente. Una compilación que no conoce la V63 rechaza la base de datos («newer than this
build»); restaurar la copia hecha antes de la actualización es el camino de vuelta sencillo. Para volver atrás a mano, detenga antes DENIS en todos los
nodos, y después:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE agent_batches;
UPDATE schema_version SET version = 62 WHERE version = 63;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db)
DROP TABLE agent_batches;
PRAGMA user_version = 62;
```

Lo que se pierde: el libro (qué informes se interrumpieron, se rechazaron o nunca llegaron en los últimos 7 días). No se toca ningún dispositivo,
alerta ni ajuste; la compilación anterior confirma entonces un informe reenviado solo por su número, como antes.
El siguiente arranque de una compilación 4.5.4 crea de nuevo la tabla, vacía (en una base de datos en V73, la columna
`step_list` de la tabla desaparece con ella). Para retroceder más, continúe con «Volver atrás de la V62».
En PostgreSQL, `denis db undo-v58` rechaza una base de datos que está en la versión 63: haga antes los pasos anteriores. Los pasos de SQLite
se ejecutan contra un archivo real en `store/sqlite/tests_v63.rs`.

### Volver atrás de la V64

El esquema V64 (4.5.4) añade dos tablas, `agent_outbox` y `agent_outbox_dropped`: la cola en disco en la que un agente remoto
conserva sus informes hasta que el maestro los ha confirmado (consulte
[Un sitio sigue recogiendo datos mientras el maestro no está](deployment.md#un-sitio-sigue-recogiendo-datos-mientras-el-maestro-no-está)).
Se crean en todas las bases de datos y en un maestro quedan vacías. No cambia nada más. Una compilación que no conoce la V64
rechaza la base de datos («newer than this build»). Para volver atrás a mano, detenga antes DENIS, y después:

```sql
-- PostgreSQL (one transaction)
BEGIN;
DROP TABLE agent_outbox_dropped;
DROP TABLE agent_outbox;
UPDATE schema_version SET version = 63 WHERE version = 64;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, or the agent's own database)
DROP TABLE agent_outbox_dropped;
DROP TABLE agent_outbox;
PRAGMA user_version = 63;
```

Lo que se pierde: en un agente, los informes que todavía esperaban al
maestro, y el recuento de los que la cola ya había abandonado; envíelos antes si puede (arranque el agente con
el maestro accesible y espere a que el registro deje de decir que hay informes esperando). En un maestro no se pierde nada: allí las tablas
están vacías. El siguiente arranque de una compilación 4.5.4 crea de nuevo las tablas, vacías. Para retroceder más, continúe con
«Volver atrás de la V63». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v64.rs`.

### Volver atrás de la V65

El esquema V65 (4.6.0) es un paso marcador: no cambia ninguna tabla. Su único efecto es una fila de ajustes, `schema.min_reader`
(`{"schema": 65, "version": "4.6.0"}`, el suelo de compatibilidad), escrita en la misma transacción en SQLite y
PostgreSQL (en PostgreSQL en el esquema principal y en el de cada inquilino). La V65 sube el suelo: una compilación que no conoce
la V65 rechaza la base de datos («newer than this build»). Para volver atrás a mano, detenga antes DENIS, y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';  -- the settings table is behind the write fence
DELETE FROM settings WHERE key = 'schema.min_reader';
UPDATE schema_version SET version = 64 WHERE version = 65;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DELETE FROM settings WHERE key = 'schema.min_reader';
PRAGMA user_version = 64;
```

No se pierde nada. El siguiente arranque de una compilación 4.6.0 vuelve a escribir la fila. Para retroceder más, continúe con
«Volver atrás de la V64». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v65.rs`.

### Volver atrás de la V66

El esquema V66 (4.6.0) añade cuatro tablas para el estado de los switches que DENIS lee: `port_samples` (el historial de tráfico y errores
de cada puerto), `port_last` (la última lectura de cada puerto), `switch_polls` (una fila por intento de leer un
switch) e `infra_conditions` (las averías abiertas, como un enlace vigilado que está caído), y un índice sobre las
notificaciones (`notifications_open`). No cambia nada más, y la V66 mantiene el suelo de compatibilidad: una compilación 4.6.0 que
no conoce la V66 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza; consulte [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)),
simplemente no escribe ni depura las cuatro tablas. Para quitarlas a mano de todos modos, detenga antes DENIS (en una base de datos en
V67 o posterior, retire antes esos pasos, empezando por el más reciente, hasta «Volver atrás de la V67»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX notifications_open;
DROP TABLE infra_conditions;
DROP TABLE switch_polls;
DROP TABLE port_last;
DROP TABLE port_samples;
UPDATE schema_version SET version = 65 WHERE version = 66;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX notifications_open;
DROP TABLE infra_conditions;
DROP TABLE switch_polls;
DROP TABLE port_last;
DROP TABLE port_samples;
PRAGMA user_version = 65;
```

Lo que se pierde: el historial de puertos y el registro de lecturas de switches; una avería abierta de enlace o de switch se olvida, y su aviso
permanece marcado como abierto en el centro de notificaciones (ya nada lo cierra). El siguiente arranque de una compilación con V66
crea de nuevo las tablas, vacías. Para retroceder más, continúe con «Volver atrás de la V65». Los pasos de SQLite se ejecutan contra
un archivo real en `store/sqlite/tests_v66.rs`.

### Volver atrás de la V67

El esquema V67 (4.6.0) añade una tabla para la contabilidad RADIUS: `radius_sessions`, una fila por inicio de sesión en la red que comunicaron
los switches, controladores o servidores RADIUS listados (quién inició sesión, desde qué dirección de hardware, en qué dispositivo de
acceso y puerto, desde cuándo y cómo terminó), con sus índices. No cambia nada más, y la V67 mantiene el suelo de
compatibilidad: una compilación 4.6.0 que no conoce la V67 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza; consulte [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)),
simplemente no escribe, depura ni muestra la tabla. Para quitarla a mano de todos modos, detenga antes DENIS (en una base de datos en V68 o
posterior, retire antes esos pasos: «Volver atrás de la V92», «Volver atrás de la V91», «Volver atrás de la V90»,
«Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87», «Volver atrás de la V86», «Volver atrás
de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás de la V82», «Volver atrás de la V81»,
«Volver atrás de la V80», «Volver atrás de la V79», «Volver atrás de la V78», «Volver atrás de la V77», «Volver atrás
de la V76», «Volver atrás de la V75», «Volver atrás de la V74», «Volver atrás de la V73», «Volver atrás de la V72»,
«Volver atrás de la V71», «Volver atrás de la V70», «Volver atrás de la V69», «Volver atrás de la V68»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE radius_sessions;
UPDATE schema_version SET version = 66 WHERE version = 67;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE radius_sessions;
PRAGMA user_version = 66;
```

Eliminar la tabla elimina con ella sus índices. Lo que se pierde: el registro de inicios de sesión en la red (los abiertos y el
historial de los terminados). Nada cambia en la red, y una desconexión que se envió permanece en la lista de acciones.
El siguiente arranque de una compilación con V67 crea de nuevo la tabla, vacía; los dispositivos de acceso la vuelven a llenar con sus siguientes
registros de contabilidad. Para retroceder más, continúe con «Volver atrás de la V66». Los pasos de SQLite se ejecutan contra un archivo real
en `store/sqlite/tests_v67.rs`.

### Volver atrás de la V68

El esquema V68 (4.6.0) amplía el estado de los switches que DENIS lee: seis columnas en `switch_polls` (procesador, memoria,
alimentación por Ethernet y qué fuente respondió), dos en `port_last` (con qué frecuencia cambió un enlace y cuándo cambió por
última vez) y cuatro tablas: `port_link_changes` (una fila por cada lectura en la que cambió el enlace de un puerto), `poe_ports` (el
estado más reciente de cada puerto PoE), `port_hourly` y `switch_hourly` (las cifras horarias que mantienen pequeño un historial largo).
No cambia nada más, y la V68 mantiene el suelo de compatibilidad: una compilación 4.6.0 que no conoce la V68 usa tal cual una base de datos así
(SQLite; en PostgreSQL una compilación anterior la rechaza; consulte [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)); deja vacías las columnas
nuevas y no escribe ni depura las cuatro tablas. Para quitar las tablas a mano de todos modos, detenga antes DENIS (en una
base de datos en V69 o posterior, retire antes esos pasos: «Volver atrás de la V92», «Volver atrás de la V91», «Volver
atrás de la V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87», «Volver atrás de la
V86», «Volver atrás de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás de la V82», «Volver
atrás de la V81», «Volver atrás de la V80», «Volver atrás de la V79», «Volver atrás de la V78», «Volver atrás de la
V77», «Volver atrás de la V76», «Volver atrás de la V75», «Volver atrás de la V74», «Volver atrás de la V73», «Volver
atrás de la V72», «Volver atrás de la V71», «Volver atrás de la V70», «Volver atrás de la V69»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE switch_hourly;
DROP TABLE port_hourly;
DROP TABLE poe_ports;
DROP TABLE port_link_changes;
UPDATE schema_version SET version = 67 WHERE version = 68;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE switch_hourly;
DROP TABLE port_hourly;
DROP TABLE poe_ports;
DROP TABLE port_link_changes;
PRAGMA user_version = 67;
```

Las ocho columnas añadidas permanecen: SQLite no puede eliminar una columna en todas las versiones que DENIS admite, y una compilación sin la V68
nunca las nombra. Eliminar `port_hourly` elimina su índice. Lo que se pierde: el historial horario de puertos y switches, el
registro de cambios de enlace y los estados de los puertos PoE. Nada cambia en la red. El siguiente arranque de una compilación con V68
crea de nuevo las tablas, vacías, y encuentra las columnas como estaban. Para retroceder más, continúe con «Volver atrás de la
V67». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v68.rs`.

### Volver atrás de la V69

El esquema V69 (4.6.0) añade tres tablas para las comprobaciones de disponibilidad de servicios: `check_runs` (una fila por ejecución de una comprobación: cuándo,
el resultado, un código de motivo y números como el tiempo de respuesta, nunca texto que envió el destino), `check_state` (el estado de
cada comprobación y cuándo toca) y `check_hourly` (las cifras horarias). Las comprobaciones en sí son un ajuste
(`checks.list`), no una tabla, y permanecen. No cambia nada más, y la V69 mantiene el suelo de compatibilidad (SQLite; en PostgreSQL una compilación anterior rechaza una
base de datos más nueva). Para quitar las
tablas a mano de todos modos, detenga antes DENIS (en una base de datos en V70 o posterior, retire antes esos pasos:
«Volver atrás de la V92», «Volver atrás de la V91», «Volver atrás de la V90», «Volver atrás de la V89», «Volver atrás
de la V88», «Volver atrás de la V87», «Volver atrás de la V86», «Volver atrás de la V85», «Volver atrás de la V84»,
«Volver atrás de la V83», «Volver atrás de la V82», «Volver atrás de la V81», «Volver atrás de la V80», «Volver atrás
de la V79», «Volver atrás de la V78», «Volver atrás de la V77», «Volver atrás de la V76», «Volver atrás de la V75»,
«Volver atrás de la V74», «Volver atrás de la V73», «Volver atrás de la V72», «Volver atrás de la V71»,
«Volver atrás de la V70»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE check_hourly;
DROP TABLE check_state;
DROP TABLE check_runs;
UPDATE schema_version SET version = 68 WHERE version = 69;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE check_hourly;
DROP TABLE check_state;
DROP TABLE check_runs;
PRAGMA user_version = 68;
```

Lo que se pierde: los resultados y el historial de las comprobaciones; un aviso abierto de una comprobación permanece marcado como abierto en el
centro de notificaciones (ya nada lo cierra). La lista de comprobaciones permanece. El siguiente arranque de una compilación con V69 crea
de nuevo las tablas, vacías, y las comprobaciones vuelven a ejecutarse desde su siguiente hora prevista. Para retroceder más, continúe con «Volver
atrás de la V68». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v69.rs`.

### Volver atrás de la V70

El esquema V70 (4.6.0) añade dos tablas para el seguimiento de cambios de configuración: `config_state` (para cada dispositivo vigilado, el
resultado de la recogida más reciente y las propias marcas de tiempo del dispositivo con las que se compara) y `config_events` (una fila
por cambio, guardado o reinicio con cambios sin guardar), con dos índices. No se guarda ninguna configuración, orden ni nombre de usuario.
No cambia nada más, y la V70 mantiene el suelo de compatibilidad (SQLite; en PostgreSQL una compilación anterior rechaza una
base de datos más nueva). Para quitar las tablas a mano de todos modos, detenga antes DENIS (en
una base de datos en V71 o posterior, retire antes esos pasos: «Volver atrás de la V92», «Volver atrás de la V91»,
«Volver atrás de la V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87», «Volver atrás
de la V86», «Volver atrás de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás de la V82»,
«Volver atrás de la V81», «Volver atrás de la V80», «Volver atrás de la V79», «Volver atrás de la V78», «Volver atrás
de la V77», «Volver atrás de la V76», «Volver atrás de la V75», «Volver atrás de la V74», «Volver atrás de la V73»,
«Volver atrás de la V72», «Volver atrás de la V71»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE config_events;
DROP TABLE config_state;
UPDATE schema_version SET version = 69 WHERE version = 70;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE config_events;
DROP TABLE config_state;
PRAGMA user_version = 69;
```

Eliminar las tablas elimina con ellas sus índices. Lo que se pierde: el registro de cambios de configuración y el estado con el que se
comparaba cada dispositivo; la siguiente recogida tras la actualización vuelve a ser la primera (no genera ningún suceso). Nada cambia en la red. Para retroceder más, continúe con «Volver atrás de la V69». Los pasos de SQLite se
ejecutan contra un archivo real en `store/sqlite/tests_v70.rs`.

### Volver atrás de la V71

El esquema V71 (4.6.0) añade tres índices y nada más: `radius_sessions_heard` (la tarea de duración de sesiones, que juzga con
el reloj propio de DENIS), `radius_sessions_last` (el orden de la lista de Inicios de sesión) y `config_events_detected` (la eliminación
de sucesos de configuración antiguos). No cambia ninguna tabla, columna ni fila, y la V71 mantiene el suelo de compatibilidad: una compilación que
no conoce la V71 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza). Para quitar los índices a mano de todos modos, detenga antes DENIS, y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX radius_sessions_heard;
DROP INDEX radius_sessions_last;
DROP INDEX config_events_detected;
UPDATE schema_version SET version = 70 WHERE version = 71;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX radius_sessions_heard;
DROP INDEX radius_sessions_last;
DROP INDEX config_events_detected;
PRAGMA user_version = 70;
```

No se pierde nada: solo esas lecturas se vuelven más lentas en una tabla grande. El siguiente arranque de una compilación con V71 crea de nuevo
los índices. En una base de datos en V72 o posterior, retire antes esos pasos («Volver atrás de la V92», «Volver atrás
de la V91», «Volver atrás de la V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87»,
«Volver atrás de la V86», «Volver atrás de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás
de la V82», «Volver atrás de la V81», «Volver atrás de la V80», «Volver atrás de la V79», «Volver atrás de la V78»,
«Volver atrás de la V77», «Volver atrás de la V76», «Volver atrás de la V75», «Volver atrás de la V74», «Volver atrás
de la V73», «Volver atrás de la V72»). Para retroceder más, continúe con «Volver atrás de la
V70». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v71.rs`.

### Volver atrás de la V72

El esquema V72 (4.6.1) añade seis índices y nada más: `assets_agent_mac_dom` (encontrar un dispositivo por su dirección de hardware,
una vez por dirección en cada lectura de switch), `state_log_ts` (la eliminación del historial de estados antiguo), `sessions_expires` (la
eliminación de inicios de sesión caducados), `asset_sightings_collector` (los dispositivos que un recolector vio recientemente),
`deliveries_state_updated` (la eliminación de envíos antiguos y el recuento de los abandonados) y
`nac_action_steps_open` (las extensiones de respuesta que todavía esperan al dispositivo). No cambia ninguna tabla, columna ni fila, y la V72
mantiene el suelo de compatibilidad: una compilación que no conoce la V72 usa tal cual una base de datos así (SQLite; en PostgreSQL una
compilación anterior la rechaza). Para quitar los índices a mano de todos modos, detenga antes DENIS, y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX assets_agent_mac_dom;
DROP INDEX state_log_ts;
DROP INDEX sessions_expires;
DROP INDEX asset_sightings_collector;
DROP INDEX deliveries_state_updated;
DROP INDEX nac_action_steps_open;
UPDATE schema_version SET version = 71 WHERE version = 72;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX assets_agent_mac_dom;
DROP INDEX state_log_ts;
DROP INDEX sessions_expires;
DROP INDEX asset_sightings_collector;
DROP INDEX deliveries_state_updated;
DROP INDEX nac_action_steps_open;
PRAGMA user_version = 71;
```

No se pierde nada: solo esas lecturas se vuelven más lentas en una tabla grande. El siguiente arranque de una compilación con V72 crea de nuevo
los índices. En una base de datos en V73 o posterior, retire antes esos pasos («Volver atrás de la V92», «Volver atrás
de la V91», «Volver atrás de la V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87»,
«Volver atrás de la V86», «Volver atrás de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás
de la V82», «Volver atrás de la V81», «Volver atrás de la V80», «Volver atrás de la V79», «Volver atrás de la V78»,
«Volver atrás de la V77», «Volver atrás de la V76», «Volver atrás de la V75», «Volver atrás de la V74», «Volver atrás
de la V73»). Para retroceder más,
continúe con «Volver atrás de la V71». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v72.rs`.

### Volver atrás de la V73

El esquema V73 (4.7.0) añade una columna y nada más: `agent_batches.step_list`, los pasos de una fila del libro de
informes de agentes recibidos (qué partes terminaron, cuáles faltan) como una lista corta junto al motivo de la fila, que conserva
su forma antigua. No cambia ninguna tabla, índice ni fila, y la V73 mantiene el suelo de compatibilidad: una compilación que no conoce la V73
usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza). Sus filas nuevas dejan la columna vacía,
y una fila que cambia se vuelve a leer por su motivo (la lista lleva una copia del estado y del motivo para los que se
escribió, y no se usa cuando difieren). Para quitar la columna a mano de todos modos, detenga antes DENIS, y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE agent_batches DROP COLUMN step_list;
UPDATE schema_version SET version = 72 WHERE version = 73;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE agent_batches DROP COLUMN step_list;
PRAGMA user_version = 72;
```

No se pierde nada que se vea: la página Sitios, Estado y los avisos leen las mismas partes del motivo. El siguiente
arranque de una compilación con V73 añade de nuevo la columna, vacía; las filas escritas antes se leen por su motivo. En una
base de datos en V74 o posterior, retire antes esos pasos («Volver atrás de la V92», «Volver atrás de la V91», «Volver
atrás de la V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87», «Volver atrás de la
V86», «Volver atrás de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás de la V82», «Volver
atrás de la V81», «Volver atrás de la V80», «Volver atrás de la V79», «Volver atrás de la V78», «Volver atrás de la
V77», «Volver atrás de la V76», «Volver atrás de la V75», «Volver atrás de la V74»). Para retroceder más, continúe con
«Volver atrás de la V72». Los
pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v73.rs`.

### Volver atrás de la V74

El esquema V74 (4.7.0) añade una tabla y su índice y nada más: `msp_frame_receipts`, una fila por solicitud de cambio que el
enlace con el MSP ejecutó en la última hora (enlace, id de solicitud, un número de un solo uso de la solicitud, su hora), para que la misma
solicitud no se ejecute dos veces tras un reinicio o un cambio del nodo activo (`msp_frame_receipts_ts` sirve para la
eliminación de filas antiguas). No cambia ninguna otra tabla, y la V74 mantiene el suelo de compatibilidad: una compilación que no conoce la V74
usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza) y no escribe ni comprueba
recibos. Para quitar la tabla a mano de todos modos, detenga antes DENIS, y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE msp_frame_receipts;
UPDATE schema_version SET version = 73 WHERE version = 74;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE msp_frame_receipts;
PRAGMA user_version = 73;
```

Eliminar la tabla elimina con ella su índice. Lo que se pierde: los recibos de la última hora; una compilación con V74 que arranque sobre
el resultado vuelve a crear la tabla, vacía, y no conoce las solicitudes de esa hora (sus tramas se rechazan de todos modos
cuando tienen más de dos minutos). En una base de datos en V75 o posterior, retire antes esos pasos («Volver atrás de
la V92», «Volver atrás de la V91», «Volver atrás de la V90», «Volver atrás de la V89», «Volver atrás de la V88»,
«Volver atrás de la V87», «Volver atrás de la V86», «Volver atrás de la V85», «Volver atrás de la V84», «Volver atrás
de la V83», «Volver atrás de la V82», «Volver atrás de la V81», «Volver atrás de la V80», «Volver atrás de la V79»,
«Volver atrás de la V78», «Volver atrás de la V77», «Volver atrás de la V76», «Volver atrás de la V75»). Para
retroceder
más, continúe con «Volver atrás de la V73». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v74.rs`.

### Volver atrás de la V75

El esquema V75 (4.7.0) añade la revisión guardada del registro de dispositivos y nada más: un valor que cambia cada vez que una
fila de `assets` o `asset_meta` (un dispositivo o sus detalles) se añade, cambia o elimina, lo escriba quien lo escriba, movido por
disparadores de la propia base de datos. En SQLite es una fila de ajustes, `devices.revision` (dieciséis bytes aleatorios); en
PostgreSQL es una secuencia, `devices_revision_seq`, que una escritura mueve sin bloquear ninguna fila, así que quienes escriben en el
registro nunca se esperan unos a otros por ella. La retransmisión al MSP (`denis run --report-to`) la lee en cada ciclo y,
mientras sea el valor que vio en su último ciclo, omite la lectura de todo el registro: nada de lo que enviaría ha
cambiado. No cambia ninguna tabla ni columna, y la V75 mantiene el suelo de compatibilidad: una compilación que no conoce la V75 usa tal cual una
base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza); sus escrituras en el registro disparan los disparadores,
que solo cambian esa revisión. Para quitarla a mano de todos modos, detenga antes DENIS, y después (primero los disparadores):

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TRIGGER IF EXISTS denis_devices_revision ON assets;
DROP TRIGGER IF EXISTS denis_devices_revision ON asset_meta;
DROP FUNCTION IF EXISTS denis_devices_revision();
DROP SEQUENCE IF EXISTS devices_revision_seq;
UPDATE schema_version SET version = 74 WHERE version = 75;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TRIGGER IF EXISTS devices_revision_assets_insert;
DROP TRIGGER IF EXISTS devices_revision_assets_update;
DROP TRIGGER IF EXISTS devices_revision_assets_delete;
DROP TRIGGER IF EXISTS devices_revision_meta_insert;
DROP TRIGGER IF EXISTS devices_revision_meta_update;
DROP TRIGGER IF EXISTS devices_revision_meta_delete;
DELETE FROM settings WHERE key = 'devices.revision';
PRAGMA user_version = 74;
```

No se pierde nada: sin la fila (SQLite) o la secuencia (PostgreSQL), una retransmisión lee todo el registro en cada
ciclo, como antes de la 4.7.0, y envía los mismos dispositivos. En SQLite no elimine la fila mientras los disparadores permanezcan: es
inofensivo (los disparadores entonces no cambian nada), y la retransmisión lee el registro en cada ciclo hasta el siguiente arranque de una
compilación con V75, que vuelve a escribir la fila cuando están los disparadores (desde la 4.7.0; sin ellos no escribe nada).

**Lo que cuesta la V75 en SQLite.** Toda fila escrita de `assets` o `asset_meta` (un dispositivo visto, sus detalles cambiados) también
reescribe la única fila de ajustes, en la misma transacción, haya o no una retransmisión en marcha: una actualización indexada más de una
fila pequeña por cada fila de dispositivo escrita (mejor estimación: unos pocos microsegundos cada una; no medido en SQLite). Como el
`last_seen` de un dispositivo se escribe cada vez que se ve, una red con dispositivos activos mueve la revisión entre la mayoría de los
ciclos de retransmisión, así que la lectura omitida ayuda sobre todo a un registro tranquilo. Limitar los disparadores a las columnas que envía la retransmisión necesita
un nuevo paso de esquema y está previsto, no hecho. En PostgreSQL elimine los disparadores y la función antes que
la secuencia: una escritura del registro falla mientras un disparador nombre una secuencia que ya no existe. Para retroceder más, continúe con «Volver atrás de la V74». Los pasos de SQLite se ejecutan contra un archivo real en
`store/sqlite/tests_v75.rs`. En una base de datos en V76 o posterior, retire antes esos pasos («Volver atrás de la
V92», «Volver atrás de la V91», «Volver atrás de la V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver
atrás de la V87», «Volver atrás de la V86», «Volver atrás de la V85», «Volver atrás de la V84», «Volver atrás de la
V83», «Volver atrás de la V82», «Volver atrás de la V81», «Volver atrás de la V80», «Volver atrás de la V79», «Volver
atrás de la V78», «Volver atrás de la V77», «Volver atrás de la V76»).

### Volver atrás de la V76

El esquema V76 (4.7.0) añade la prueba de una lista de amenazas que bloquea por sí sola: la columna `threat_lists.trial` (el estado
de la prueba), la columna `nac_rule_trial.list_id` (a qué lista pertenece un registro de «habría bloqueado»; tal registro
tiene `policy_id` 0) y el índice `nac_rule_trial_list`. Cuando se ejecuta, pone en vivo toda lista que bloquea por sí sola,
activada o desactivada, para que siga funcionando como antes sin prueba (`{"started_at":0,"live_at":0,"live_by":"upgrade"}`;
solo se escriben las listas sin prueba). El paso en sí mantiene el suelo de compatibilidad: una compilación que no conoce la
V76 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza) y deja actuar a toda lista que bloquea por
sí sola, como lo hacía. **Una lista en prueba es distinta:** una compilación anterior no conoce ninguna prueba y bloquearía por sí misma cada coincidencia
con ella. Por eso, desde la 4.7.0, el guardado que pone la primera lista en una prueba que no ha pasado a estar en vivo (elegir «bloquear por
sí sola», o cambiar lo que bloquea una lista así) **sube el suelo** a `{"schema": 76, "version": "4.7.0"}` en la misma
transacción, y la 4.6.x rechaza la base de datos antes de cambiar nada (`database schema v77 is newer than this build
(v72) and needs DENIS 4.7.0 or newer ...`); la vuelta atrás del actualizador integrado restaura entonces la copia hecha antes de la
actualización. Una lista puesta en vivo (por una persona o por la actualización) no lo sube, y una base de datos sin ninguna lista en prueba conserva
su suelo. El suelo permanece subido cuando termina la prueba; los caminos de vuelta son la restauración, o `denis secrets undo-v77`
(«Volver atrás de la V77»), que devuelve toda lista que bloquea por sí sola a `prepare_block` (sus bloqueos esperan a
una persona) salvo que su prueba guardada sea legible y nombre una hora de paso a vivo (vuelven una lista en prueba, una sin texto de prueba y una cuyo texto no puede leerse) y baja el suelo en una transacción. Para quitar las columnas a mano de todos modos, detenga antes DENIS (y en una
base de datos en V77 retire antes la V77), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';
UPDATE threat_lists SET action = 'prepare_block'
  WHERE action = 'auto_block'
    AND NOT (trial IS NOT NULL AND trial ~ '"live_at"[[:space:]]*:[[:space:]]*[0-9]');  -- keeps only a list with a live time on record
UPDATE settings SET value = convert_to('{"schema":65,"version":"4.6.0"}', 'UTF8')
  WHERE key = 'schema.min_reader' AND convert_from(value, 'UTF8') = '{"schema":76,"version":"4.7.0"}';
DROP INDEX nac_rule_trial_list;
ALTER TABLE nac_rule_trial DROP COLUMN list_id;
ALTER TABLE threat_lists DROP COLUMN trial;
UPDATE schema_version SET version = 75 WHERE version = 76;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
UPDATE threat_lists SET action = 'prepare_block'
  WHERE action = 'auto_block'
    AND COALESCE(CASE WHEN trial IS NOT NULL AND json_valid(trial) THEN json_type(trial, '$.live_at') END, '') <> 'integer';  -- keeps only a list with a live time on record
UPDATE settings SET value = CAST('{"schema":65,"version":"4.6.0"}' AS BLOB)
  WHERE key = 'schema.min_reader' AND CAST(value AS TEXT) = '{"schema":76,"version":"4.7.0"}';
DROP INDEX IF EXISTS nac_rule_trial_list;
ALTER TABLE nac_rule_trial DROP COLUMN list_id;
ALTER TABLE threat_lists DROP COLUMN trial;
PRAGMA user_version = 75;
```

Lo que se pierde: el estado de la prueba de cada lista; una lista que estaba en prueba prepara bloqueos para una persona. Los registros de «habría bloqueado» de las listas permanecen como filas con
`policy_id` 0 que ninguna regla lee, y desaparecen con la eliminación a los 90 días. Una compilación con V76 que arranque sobre el resultado vuelve a ejecutar la V76:
toda lista que bloquea por sí sola vuelve a ponerse en vivo, también una que estaba en prueba (sus registros de prueba permanecen,
sin leer). Para retroceder más, continúe con «Volver atrás de la V75». Los pasos de SQLite se ejecutan contra un archivo real en
`store/sqlite/tests_list_trial.rs`.

### Volver atrás de la V77

El esquema V77 (4.7.0) no cambia ninguna tabla en SQLite (un paso marcador). En PostgreSQL añade un índice, `imported_vulns_external_id_c`,
para que la página de hallazgos de escáner importados se lea del índice en orden de bytes sea cual sea la intercalación de la base de datos; ninguna
versión anterior lo usa y no cambia ninguna fila. A partir de él, el secreto de cliente de los ajustes de inicio de sesión único
(la fila de ajustes `sso`, campo `client_secret`) se guarda sellado como toda otra credencial ([Seguridad](security.md#el-secreto-de-cliente-de-inicio-de-sesión-único-en-reposo-470)).
El paso en sí mantiene el suelo de compatibilidad. El secreto se sella en el primer arranque tras la actualización (en un par: por
el líder), o cuando se guarda en la consola, y **esa transacción sube el suelo** a
`{"schema": 77, "version": "4.7.0"}`, porque una versión anterior tomaría el texto sellado por el propio secreto. Si el
sellado falla, no cambia nada: el secreto permanece en texto sin cifrar y funciona, y el siguiente arranque lo sella.

**Sin inicio de sesión único** (o sin un secreto de cliente), y en las bases de datos propias de los agentes e inquilinos, no se sella nada
y el suelo permanece donde estaba: en SQLite la 4.6.x usa una base de datos así como antes, salvo que haya una lista de amenazas en prueba
(«Volver atrás de la V76»). En PostgreSQL la 4.6.x rechaza de todos modos todo número de esquema más nuevo (la 4.6.2, la versión anterior a la 4.7.0, está en
el 72). No hace falta deshacer el secreto.

**Con inicio de sesión único**, la 4.6.x rechaza la base de datos una vez sellado el secreto, antes de cambiar nada (4.6.2):
`database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way
this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with
its secrets.key`. **Lo que pierde si después se queda en la 4.6.x:** nada de sus datos, pero la versión
anterior no puede arrancar en absoluto con esa base de datos. Tome uno de los dos caminos de vuelta:

1. **Restaure la copia** hecha antes de la actualización (SQLite: `backups/denis-before-<version>-<time>.db`, que el
   actualizador integrado restaura solo cuando vuelve atrás; PostgreSQL: el `pg_dump` hecho antes de la actualización),
   junto con su `secrets.key`. Los cambios hechos desde la actualización se pierden.
2. **Deshacer en el sitio.** Detenga DENIS (en un par: ambos nodos), haga una copia de seguridad y ejecute una vez por base de datos:

   ```
   denis secrets undo-v77 --dry-run --db /var/lib/denis/denis.db     # shows what it would do, writes nothing
   denis secrets undo-v77 --db /var/lib/denis/denis.db               # or --database-url (password in DENIS_DATABASE_PASSWORD)
   ```

   En una sola transacción vuelve a escribir el secreto de cliente en texto sin cifrar (para ello necesita `secrets.key` en el directorio de datos;
   sin un secreto sellado no necesita clave), devuelve toda lista de amenazas que bloquea por sí sola a
   `prepare_block` salvo que su prueba guardada sea legible y nombre una hora de paso a vivo (vuelven una lista en prueba, una sin texto de prueba y una cuyo
   texto no puede leerse; sus bloqueos esperan a una persona; «Volver atrás de la V76»), vuelve a poner la fila del suelo en
   `{"schema": 65, "version": "4.6.0"}`, el esquema en la versión 76 y añade la entrada de auditoría `secrets.undo_v77` (con los
   ids de esas listas). Una base de datos que no está en 77 se deja como está. A partir de la 4.8.0 una base de datos
está en 78 o posterior: retire antes esos pasos («Volver atrás de la V92», «Volver atrás de la V91», «Volver atrás de
la V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87», «Volver atrás de la V86»,
«Volver atrás de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás de la V82», «Volver atrás
de la V81», «Volver atrás de la V80», «Volver atrás de la V79», «Volver atrás de la V78») y después ejecute la orden.
La última línea de una vuelta atrás hecha depende de la base de datos: en SQLite dice que arranque la versión
anterior; en PostgreSQL dice que la versión anterior todavía no arranca (la 4.6.2 acepta como máximo el esquema 72) y
nombra los dos caminos para continuar, la restauración del `pg_dump` hecho antes de la actualización, o los pasos
«Volver atrás de la V76» a «Volver atrás de la V73» en el esquema principal y en cada esquema de inquilino. En SQLite
se niega mientras un `denis run` o
   `denis agent` usa el archivo (`already_running`), y desde la 4.11.0 en un sistema de archivos sin bloqueo de archivos ([Un DENIS por base de datos](#datos-de-demostración-y-empezar-de-cero-borrar-todos-los-datos)), y mantiene el bloqueo de ejecución del archivo hasta terminar. No se pierde nada más. En PostgreSQL el índice de hallazgos de la V77 permanece (inofensivo; el SQL de abajo lo elimina).
   Las bases de datos de inquilinos y agentes no contienen ningún secreto de inicio de sesión único; ejecute la orden en ellas (`--db`) o el SQL de abajo cuando
   contengan una lista en prueba, o para devolver su número de esquema. **No** vuelva a arrancar la 4.7.0 o posterior sobre ella salvo que
   quiera que se vuelva a sellar.

```sql
-- PostgreSQL, a tenant schema (one transaction, with its search_path); the main schema: use the command above
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';  -- the settings table is behind the write fence
UPDATE threat_lists SET action = 'prepare_block', trial = NULL
  WHERE action = 'auto_block'
    AND NOT (trial IS NOT NULL AND trial ~ '"live_at"[[:space:]]*:[[:space:]]*[0-9]');  -- keeps only a list with a live time on record
UPDATE settings SET value = convert_to('{"schema":65,"version":"4.6.0"}', 'UTF8') WHERE key = 'schema.min_reader';
DROP INDEX IF EXISTS imported_vulns_external_id_c;  -- optional: left in place it is harmless, and V77 makes it again
UPDATE schema_version SET version = 76 WHERE version = 77;
COMMIT;
```

```sql
-- SQLite, a database without a single sign-on secret (a tenant's or an agent's)
UPDATE threat_lists SET action = 'prepare_block', trial = NULL
  WHERE action = 'auto_block'
    AND COALESCE(CASE WHEN trial IS NOT NULL AND json_valid(trial) THEN json_type(trial, '$.live_at') END, '') <> 'integer';  -- keeps only a list with a live time on record
UPDATE settings SET value = CAST('{"schema":65,"version":"4.6.0"}' AS BLOB) WHERE key = 'schema.min_reader';
PRAGMA user_version = 76;
```

No existe la 4.6.3: la 4.7.0 sigue directamente a la 4.6.2. Después, de la 4.6.0 a la 4.6.2 abren la base de datos **en SQLite** como una base de datos
más nueva que su suelo admite. **En PostgreSQL** la 4.6.x rechaza todo número de esquema por encima del suyo (4.6.2: 72), así que la
orden por sí sola no llega a una versión que arranque: el camino de vuelta práctico es el `pg_dump` hecho antes de la actualización;
sin él, continúe a mano con «Volver atrás de la V76», «Volver atrás de la V75», «Volver atrás de la V74» y «Volver atrás de la V73» en
el esquema principal y en cada esquema de inquilino. En SQLite, para retroceder más, continúe con «Volver atrás de la V76». La orden se prueba contra un archivo real en `store/sqlite/tests_v77.rs` y contra
PostgreSQL en `store/pg/tests/floor_tests.rs`.

### Volver atrás de la V78

El esquema V78 (4.8.0) añade dos tablas para los dispositivos previstos (dispositivos pedidos pero aún no en la red, [Gestión de
activos](asset-management.md#dispositivos-previstos)): `planned_devices` (una fila por dispositivo previsto: lo que se introdujo, su
estado, el dispositivo al que está vinculado y lo que la vinculación copió en él) y `planned_suggestions` (los candidatos que la tarea de coincidencia
encontró y sobre los que decide una persona, y los pares que una persona rechazó o desvinculó), con sus índices. No cambia nada más,
y la V78 mantiene el suelo de compatibilidad: una compilación 4.7.x que no conoce la V78 usa tal cual una base de datos así (SQLite; en
PostgreSQL una compilación anterior la rechaza, [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)),
simplemente no conoce los dispositivos previstos. Para quitar las tablas a mano de todos modos, detenga antes DENIS (en una base de datos en V79 o
posterior, retire antes esos pasos: «Volver atrás de la V92», «Volver atrás de la V91», «Volver atrás de la V90»,
«Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87», «Volver atrás de la V86», «Volver atrás
de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás de la V82», «Volver atrás de la V81»,
«Volver atrás de la V80», «Volver atrás de la V79»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE planned_suggestions;
DROP TABLE planned_devices;
UPDATE schema_version SET version = 77 WHERE version = 78;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE planned_suggestions;
DROP TABLE planned_devices;
PRAGMA user_version = 77;
```

La V78 añade además un índice único, `planned_devices_linked` (un registro coincidente por dispositivo). Las listas de `origin`, `state` y el `rule` de la sugerencia son restricciones CHECK de las dos tablas: un valor nuevo más adelante necesita reconstruir la tabla en SQLite, así que no es un cambio aditivo; la tabla de estados del código es la que decide un movimiento.

Lo que se pierde: todos los dispositivos previstos y todas las sugerencias y pares rechazados. Lo que una vinculación escribió en un dispositivo (su nombre,
responsable, etc., donde el dispositivo no tenía ninguno) permanece en el dispositivo: desde entonces son datos propios del dispositivo y pueden
corregirse como cualquier otra entrada. No se toca ningún dispositivo, dirección, alerta ni historial. El siguiente arranque de una compilación con V78
crea de nuevo las tablas, vacías. Para retroceder más, continúe con «Volver atrás de la V77». Los pasos de SQLite se ejecutan contra un
archivo real en `store/sqlite/tests_v78.rs`.

### Volver atrás de la V79

El esquema V79 (4.8.0) añade una tabla, `host_jobs`: el registro de DENIS de lo que pidió al asistente del equipo ([Cuidar del
equipo](host-care.md)), una fila por tarea del equipo con su número, su estado, quién la pidió y qué volvió, y un índice.
No cambia nada más, y la V79 mantiene el suelo de compatibilidad: una compilación que no conoce la V79 usa tal cual una base de datos así
(SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)),
simplemente no conoce las tareas del equipo. El estado de una fila no tiene restricción CHECK, así que un estado que añada una versión posterior no necesita
reconstruir la tabla. Para quitar la tabla a mano de todos modos, detenga antes DENIS (en una base de datos en V80 o posterior, retire antes
esos pasos), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE host_jobs;
UPDATE schema_version SET version = 78 WHERE version = 79;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE host_jobs;
PRAGMA user_version = 78;
```

Lo que se pierde: el registro de tareas del equipo (el asistente del equipo conserva su propio registro de sus 200 tareas más recientes, que no se toca).
No se toca ningún dispositivo, alerta ni ajuste. El siguiente arranque de una compilación con V79 crea de nuevo la tabla, vacía. Para retroceder
más, continúe con «Volver atrás de la V78». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v79.rs`.

### Volver atrás de la V80

El esquema V80 (4.8.0) añade una tabla, `syslog_messages`: las líneas que recibió la entrada syslog de los remitentes que un administrador
listó, con cuatro índices. No cambia nada más, y la V80 mantiene el suelo de compatibilidad: una compilación que no conoce la V80 usa
tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)),
simplemente no muestra las líneas de syslog. El tipo, el transporte y el formato de una fila no tienen restricción CHECK, así que un valor que añada una
versión posterior no necesita reconstruir la tabla. Para quitar la tabla a mano de todos modos, detenga antes DENIS (en una base de datos en
V81 o posterior, retire antes esos pasos: «Volver atrás de la V92», «Volver atrás de la V91», «Volver atrás de la
V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás de la V87», «Volver atrás de la V86», «Volver
atrás de la V85», «Volver atrás de la V84», «Volver atrás de la V83», «Volver atrás de la V82», «Volver atrás de la
V81»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE syslog_messages;
UPDATE schema_version SET version = 79 WHERE version = 80;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE syslog_messages;
PRAGMA user_version = 79;
```

Lo que se pierde: las líneas de syslog guardadas. Las alertas que generaron las dos reglas de syslog permanecen (una alerta conserva sus propias pruebas); no se toca
ningún dispositivo ni ajuste, y la fila de ajustes del receptor permanece. El siguiente arranque de una compilación con V80 crea de nuevo la tabla,
vacía. Para retroceder más, continúe con «Volver atrás de la V79». Los pasos de SQLite se ejecutan contra un archivo real en
`store/sqlite/tests_v80.rs`.

### Volver atrás de la V81

El esquema V81 (4.8.0) añade una columna y un índice a `syslog_messages`: `text_no_names`, el texto de cada línea guardada
con el nombre de usuario que leyó un reconocedor sustituido por `[hidden]` (vacío cuando la línea no contenía ese nombre), y
`syslog_messages_no_names_todo`, un índice sobre las líneas que aún no lo tienen. Una persona o un token que no puede ver nombres
de usuario busca en esa columna en lugar de en el texto (consulte [Entrada syslog](syslog-input.md)). No cambia nada más, y la V81 mantiene
el suelo de compatibilidad: una compilación que no conoce la V81 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación
anterior la rechaza). Sus líneas nuevas dejan la columna vacía; la pasada horaria de retención de una compilación con V81 la rellena. Para
quitar la columna a mano de todos modos, detenga antes DENIS, y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX IF EXISTS syslog_messages_no_names_todo;
ALTER TABLE syslog_messages DROP COLUMN text_no_names;
UPDATE schema_version SET version = 80 WHERE version = 81;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX IF EXISTS syslog_messages_no_names_todo;
ALTER TABLE syslog_messages DROP COLUMN text_no_names;
PRAGMA user_version = 80;
```

El índice va primero porque nombra la columna. Lo que se pierde: solo el texto guardado sin nombres; las líneas permanecen.
El siguiente arranque de una compilación con V81 añade de nuevo la columna y el índice, y la pasada de retención vuelve a rellenar la columna
por lotes; hasta que una línea se rellena, una búsqueda de alguien que no puede ver nombres la encuentra solo cuando DENIS no leyó ningún
campo tipado de ella. Para retroceder más, continúe con «Volver atrás de la V80». Los pasos de SQLite se ejecutan contra un archivo real en
`store/sqlite/tests_v81.rs`.

### Volver atrás de la V85

El esquema V85 (4.10.0) añade dos tablas y nada más: `alert_evidence`, una fila por cada alerta que nombra a otra parte, con
[el registro de sus conexiones](alerting.md#las-conexiones-detrás-de-una-alerta), y `alert_evidence_state`, una fila que
dice hasta dónde ha llegado la tarea que las escribe. No cambia ninguna tabla anterior, y la V85 mantiene el suelo de compatibilidad: una compilación que
no conoce la V85 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver atrás sin
restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)). No escribe registros, y una alerta que elimina se lleva su registro
consigo. Para quitar las tablas a mano de todos modos, detenga antes DENIS (en una base de datos en V86 o posterior, retire antes esos pasos:
«Volver atrás de la V92», «Volver atrás de la V91», «Volver atrás de la V90», «Volver atrás de la V89», «Volver atrás
de la V88», «Volver atrás de la V87», «Volver atrás de la V86»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE alert_evidence_state;
DROP TABLE alert_evidence;
UPDATE schema_version SET version = 84 WHERE version = 85;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE alert_evidence_state;
DROP TABLE alert_evidence;
PRAGMA user_version = 84;
```

Lo que se pierde: los registros guardados de las conexiones que hay detrás de las alertas. Las alertas, las líneas de conexión y los nombres
consultados permanecen. El siguiente arranque de una compilación con V85 crea de nuevo las tablas, vacías; escribe registros solo para las alertas nuevas. Para
retroceder más, continúe con «Volver atrás de la V84». Los pasos de SQLite se ejecutan contra un archivo real y lleno en
`store/sqlite/tests_v85.rs`.

### Volver atrás de la V86

El esquema V86 (4.10.0) añade cuatro columnas y nada más. En `connection_lines`: `packets_out` (los paquetes que envió el dispositivo)
y `tcp_seen` (qué segmentos TCP se vieron en cada sentido). En `dns_names`: `ttl` (la vida más corta de la respuesta
más reciente, en segundos) y `chain` (los nombres CNAME que llevaron a la dirección). Una columna vacía significa «no registrado», como en toda
fila anterior. La V86 mantiene el suelo de compatibilidad: una compilación que no conoce la V86 usa tal cual una base de datos así (SQLite;
en PostgreSQL una compilación anterior la rechaza, [Volver atrás sin
restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)) y deja vacías las columnas. Para quitarlas a mano de todos modos,
detenga antes DENIS (en una base de datos en V87 o posterior, retire antes esos pasos: «Volver atrás de la V92»,
«Volver atrás de la V91», «Volver atrás de la V90», «Volver atrás de la V89», «Volver atrás de la V88», «Volver atrás
de la V87»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE dns_names DROP COLUMN chain;
ALTER TABLE dns_names DROP COLUMN ttl;
ALTER TABLE connection_lines DROP COLUMN tcp_seen;
ALTER TABLE connection_lines DROP COLUMN packets_out;
UPDATE schema_version SET version = 85 WHERE version = 86;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE dns_names DROP COLUMN chain;
ALTER TABLE dns_names DROP COLUMN ttl;
ALTER TABLE connection_lines DROP COLUMN tcp_seen;
ALTER TABLE connection_lines DROP COLUMN packets_out;
PRAGMA user_version = 85;
```

Lo que se pierde: solo esas cuatro cifras; las líneas de conexión, los nombres y los registros conservados con las alertas permanecen. El siguiente
arranque de una compilación con V86 añade de nuevo las columnas, vacías. Para retroceder más, continúe con «Volver atrás de la V85». Los pasos de
SQLite se ejecutan contra un archivo real y lleno en `store/sqlite/tests_v86.rs`.

### Volver atrás de la V87

El esquema V87 (4.10.1) añade una tabla y nada más: `sign_in_addresses`, las direcciones desde las que cada cuenta inició sesión en los
últimos 30 días (como máximo 8 por cuenta), que usan los [límites de inicio de sesión](security.md#límites-de-inicio-de-sesión-y-bloqueo).
La V87 mantiene el suelo de compatibilidad: una compilación que no conoce la V87 usa tal cual una base de datos así (SQLite; en PostgreSQL
una compilación anterior la rechaza, [Volver atrás sin
restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)). Conserva las direcciones conocidas solo en memoria, y una cuenta que
elimine se lleva sus filas. Para quitar la tabla a mano de todos modos, detenga antes DENIS (en una base de datos en V88 o posterior, retire
antes esos pasos: «Volver atrás de la V92», «Volver atrás de la V91», «Volver atrás de la V90», «Volver atrás de la
V89», «Volver atrás de la V88»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE sign_in_addresses;
UPDATE schema_version SET version = 86 WHERE version = 87;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE sign_in_addresses;
PRAGMA user_version = 86;
```

Qué se pierde: solo esas direcciones; las cuentas y todo lo demás permanecen. El siguiente arranque de una compilación con V87 crea de
nuevo la tabla, vacía, y la rellena a medida que las personas inician sesión. Para retroceder más, continúe con «Volver atrás de la V86». Los pasos de SQLite
se ejecutan contra un archivo real y lleno en `store/sqlite/tests_v87.rs`.

### Volver atrás de la V88

El esquema V88 (4.10.1) añade una columna y nada más: `switch_polls.poe_limit_pct`, lo cerca que estaba de su umbral de uso, en una
lectura, el [grupo PoE](switches.md) más próximo al suyo, en porcentaje de ese umbral. Una columna vacía significa «no se sabe», como en
toda fila anterior. La V88 mantiene el suelo de compatibilidad: una compilación que no conoce la V88 usa tal cual una base de datos así
(SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver atrás sin
restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)) y deja vacía la columna. Para quitarla a mano
de todos modos, detenga antes DENIS (en una base de datos en V89 o posterior, retire antes esos pasos: «Volver atrás
de la V92», «Volver atrás de la V91», «Volver atrás de la V90», «Volver atrás de la V89»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
ALTER TABLE switch_polls DROP COLUMN poe_limit_pct;
UPDATE schema_version SET version = 87 WHERE version = 88;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
ALTER TABLE switch_polls DROP COLUMN poe_limit_pct;
PRAGMA user_version = 87;
```

Qué se pierde: solo esa cifra de las últimas lecturas. El siguiente arranque de una compilación con V88 añade de nuevo la columna, vacía, y
`poe_budget` se vuelve a juzgar tras tres lecturas. Para retroceder más, continúe con «Volver atrás de la V87». Los pasos de SQLite se ejecutan contra un
archivo real y lleno en `store/sqlite/tests_v88.rs`.

### Volver atrás de la V89

El esquema V89 (4.10.1) añade un índice y nada más: `syslog_messages_entry`, las [líneas de syslog](syslog-input.md) guardadas por entrada de
emisor, para que el límite de filas pueda quitar las líneas más antiguas de la entrada que tiene más de lo que le corresponde. La V89
mantiene el suelo de compatibilidad: una compilación que no conoce la V89 usa tal cual una base de datos así (SQLite; en PostgreSQL una
compilación anterior la rechaza, [Volver atrás sin
restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)). Para quitarlo a mano de todos modos, detenga antes
DENIS (en una base de datos en V90 o posterior, retire antes esos pasos: «Volver atrás de la V92», «Volver atrás de la
V91», «Volver atrás de la V90»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX syslog_messages_entry;
UPDATE schema_version SET version = 88 WHERE version = 89;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX syslog_messages_entry;
PRAGMA user_version = 88;
```

Qué se pierde: nada; un índice no contiene datos propios. El siguiente arranque de una compilación con V89 lo crea de nuevo. Para retroceder
más, continúe con «Volver atrás de la V88». Los pasos de SQLite se ejecutan contra un archivo real y lleno en `store/sqlite/tests_v89.rs`.

### Volver atrás de la V90

El esquema V90 (4.10.1) añade tres columnas y un índice: `switch_hourly.cpu_n`, `mem_n` y `poe_n`, cuántas lecturas de un
[switch](switches.md) representan las medias de procesador, memoria y PoE de la hora, y `agent_outbox_weight`, la hora y el tamaño de cada
informe de la cola de un agente remoto. Una columna vacía significa «no se sabe», como en toda fila anterior: las gráficas ponderan entonces
esa hora por sus lecturas respondidas, como antes. La V90 mantiene el suelo de compatibilidad: una compilación que no conoce la V90 usa tal
cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver atrás sin
restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)). Para quitarlos a mano
de todos modos, detenga antes DENIS (en una base de datos en V91 o posterior, retire antes esos pasos: «Volver atrás
de la V92», «Volver atrás de la V91»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP INDEX agent_outbox_weight;
ALTER TABLE switch_hourly DROP COLUMN poe_n;
ALTER TABLE switch_hourly DROP COLUMN mem_n;
ALTER TABLE switch_hourly DROP COLUMN cpu_n;
UPDATE schema_version SET version = 89 WHERE version = 90;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP INDEX agent_outbox_weight;
ALTER TABLE switch_hourly DROP COLUMN poe_n;
ALTER TABLE switch_hourly DROP COLUMN mem_n;
ALTER TABLE switch_hourly DROP COLUMN cpu_n;
PRAGMA user_version = 89;
```

Qué se pierde: solo esos recuentos; las medias permanecen. Para retroceder más, continúe con «Volver atrás de la V89». Los pasos de SQLite se ejecutan contra
un archivo real y lleno en `store/sqlite/tests_v90.rs`.

### Volver atrás de la V91

El esquema V91 (4.11.0) añade una tabla, `equipment_config_files`: los [archivos de configuración](config-files.md)
guardados para un equipo, comprimidos y cifrados. Su clave es la fila de ajustes `config_files.key`, que existe solo
mientras hay un archivo. La V91 mantiene el suelo de compatibilidad: una compilación que no conoce la V91 usa tal cual
una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver atrás sin
restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)). No muestra los archivos y **rechaza** `denis secrets
rotate`, un cambio de la clave de datos y `denis secrets downgrade-envelope` mientras esté la fila `config_files.key`,
porque no sabe qué es esa fila sellada; el rechazo no cambia nada. Elimine antes los archivos en la consola de la
4.11.0 (la fila desaparece con el último), o quite ambos a mano: detenga antes DENIS (en una base de datos en V92,
retire antes ese paso: «Volver atrás de la V92»), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
SET LOCAL denis.fence_exempt = 'maintenance';
DROP TABLE equipment_config_files;
DELETE FROM settings WHERE key = 'config_files.key';
UPDATE schema_version SET version = 90 WHERE version = 91;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE equipment_config_files;
DELETE FROM settings WHERE key = 'config_files.key';
PRAGMA user_version = 90;
```

Qué se pierde: todos los archivos de configuración guardados. Descargue antes los que aún necesite. Para retroceder
más, continúe con «Volver atrás de la V90». Los pasos de SQLite se ejecutan contra un archivo real y lleno en
`store/sqlite/tests_v91.rs`.

### Volver atrás de la V92

El esquema V92 (4.11.0) añade una tabla, `finding_origins`: de qué interfaz vino cada hallazgo de un [dispositivo
vinculado](asset-management.md#un-dispositivo-varias-interfaces) y el elemento de trabajo que tenía, para que
*Desvincular* devuelva ambos. No cambia nada más, y la V92 mantiene el suelo de compatibilidad: una compilación que no
conoce la V92 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver
atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)). Vincula y desvincula como antes: los
hallazgos y el trabajo se quedan con el dispositivo, y un registro de un vínculo que ella terminó no se usa más tarde.
Para quitar la tabla a mano de todos modos, detenga antes DENIS, y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE finding_origins;
UPDATE schema_version SET version = 91 WHERE version = 92;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE finding_origins;
PRAGMA user_version = 91;
```

Qué se pierde: solo esos registros, con las copias de los elementos de trabajo que se unieron a los del dispositivo al
vincular: una interfaz desvinculada más tarde deja sus hallazgos y el trabajo sobre ellos en el dispositivo. Los
hallazgos y los elementos de trabajo en sí se quedan. Para retroceder más, continúe con «Volver atrás de la V91». Los
pasos de SQLite se ejecutan contra un archivo real y lleno en `store/sqlite/tests_v92.rs`.

### Volver atrás de la V84

El esquema V84 (4.9.0) añade la revisión guardada de los registros de Tráfico y nada más: un valor que cambia cada vez que se elimina una
relación, un nombre consultado o una línea de conexión (retención, un dispositivo eliminado, borrar el historial de
conexiones) y cada vez que se cuenta un registro de conexión perdido, lo escriba quien lo escriba, movido por disparadores de la propia base de
datos. En SQLite es una fila de ajustes, `traffic.revision` (dieciséis bytes aleatorios); en PostgreSQL es una secuencia,
`traffic_revision_seq`, que una escritura mueve sin bloquear ninguna fila. La actualización automática de la página Tráfico la compara, así que un
registro eliminado nunca se responde como «sin cambios». No cambia ninguna tabla ni columna, y la V84 mantiene el suelo de compatibilidad: una
compilación que no conoce la V84 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver
atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)); sus eliminaciones disparan los disparadores, que
solo cambian esa revisión. Para quitarla a mano de todos modos, detenga antes DENIS (en una base de datos en V85 o posterior, retire antes esos
pasos: «Volver atrás de la V92», «Volver atrás de la V91», «Volver atrás de la V90», «Volver atrás de la V89», «Volver
atrás de la V88», «Volver atrás de la V87», «Volver atrás de la V86», «Volver atrás de la V85»), y después (primero
los disparadores):

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TRIGGER IF EXISTS denis_traffic_revision ON edges;
DROP TRIGGER IF EXISTS denis_traffic_revision ON dns_names;
DROP TRIGGER IF EXISTS denis_traffic_revision ON connection_lines;
DROP TRIGGER IF EXISTS denis_traffic_revision ON connection_line_loss;
DROP FUNCTION IF EXISTS denis_traffic_revision();
DROP SEQUENCE IF EXISTS traffic_revision_seq;
UPDATE schema_version SET version = 83 WHERE version = 84;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TRIGGER IF EXISTS traffic_revision_edges_delete;
DROP TRIGGER IF EXISTS traffic_revision_names_delete;
DROP TRIGGER IF EXISTS traffic_revision_lines_delete;
DROP TRIGGER IF EXISTS traffic_revision_losses_insert;
DROP TRIGGER IF EXISTS traffic_revision_losses_update;
DROP TRIGGER IF EXISTS traffic_revision_losses_delete;
DELETE FROM settings WHERE key = 'traffic.revision';
PRAGMA user_version = 83;
```

No se pierde nada: sin la fila (SQLite) o la secuencia (PostgreSQL), cada actualización automática de la página Tráfico lee
las filas, como hace pulsar **Actualizar**. **Lo que cuesta la V84 en SQLite:** toda fila eliminada de relación, nombre o línea (una
pasada de retención, un dispositivo eliminado) y todo minuto perdido contado también reescribe la única fila de ajustes, en la misma
transacción (mejor estimación: unos pocos microsegundos por fila; no medido). Un registro nuevo no dispara nada. Para retroceder más,
continúe con «Volver atrás de la V83». Los pasos de SQLite se ejecutan contra un archivo real en `store/sqlite/tests_v84.rs`.

### Volver atrás de la V83

El esquema V83 (4.9.0) añade dos tablas y tres columnas. `connection_lines` contiene el registro de cada conexión (una fila
por conexión o tramo de actividad: dispositivo, otro lado, puertos, inicio, duración, bytes cuando pueden saberse), con dos
índices; `connection_line_loss` cuenta, por minuto y motivo, los registros que no se escribieron. `edges` recibe tres
columnas que admiten nulos, `protocol`, `protocol_why` y `port_basis`. No cambia nada que lea un programa anterior, y la V83 mantiene
el suelo de compatibilidad: una compilación que no conoce la V83 usa tal cual una base de datos así (SQLite; en PostgreSQL una compilación
anterior la rechaza, [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)). No escribe,
elimina ni depura líneas de conexión, así que el espacio que ocupan sigue ocupado (y está en toda copia) hasta que una compilación con V83
vuelva a funcionar o se eliminen las tablas. Para quitarlas a mano, detenga antes DENIS (en una base de datos en V84 o posterior, retire antes
esos pasos), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE connection_line_loss;
DROP TABLE connection_lines;
ALTER TABLE edges DROP COLUMN port_basis;
ALTER TABLE edges DROP COLUMN protocol_why;
ALTER TABLE edges DROP COLUMN protocol;
UPDATE schema_version SET version = 82 WHERE version = 83;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's own database; SQLite 3.35 or newer for DROP COLUMN, which DENIS bundles)
DROP TABLE connection_line_loss;
DROP TABLE connection_lines;
ALTER TABLE edges DROP COLUMN port_basis;
ALTER TABLE edges DROP COLUMN protocol_why;
ALTER TABLE edges DROP COLUMN protocol;
PRAGMA user_version = 82;
```

Eliminar una tabla elimina con ella sus índices. El archivo no se encoge: las páginas liberadas se reutilizan, o las devuelve
`VACUUM`. Lo que se pierde: las líneas de conexión, el registro de lo perdido y el protocolo guardado en las relaciones. Las
relaciones en sí permanecen, y nada cambia en la red. El siguiente arranque de una compilación con V83 crea de nuevo las tablas
y columnas, vacías. Para retroceder más, continúe con «Volver atrás de la V82». Los pasos de SQLite se ejecutan contra un
archivo real y lleno en `store/sqlite/tests_v83.rs`.

### Volver atrás de la V82

El esquema V82 (4.8.0) añade una tabla, `ai_use_daily`: el resumen de uso de IA, una línea por dispositivo, servicio de IA y día
(conexiones, bytes salientes y entrantes, primera y última vez), con dos índices. No contiene ningún nombre de dominio, dirección ni nombre de usuario.
No cambia nada más, y la V82 mantiene el suelo de compatibilidad: una compilación que no conoce la V82 usa tal cual una base de datos así
(SQLite; en PostgreSQL una compilación anterior la rechaza, [Volver atrás sin restaurar](updates.md#volver-atrás-sin-restaurar-desde-la-460)),
simplemente no registra ni muestra el uso de IA. Las dos claves de ajustes (`ai_use.enabled`, `ai_use.retention_days`) las ignora
un programa anterior. Para quitar la tabla a mano de todos modos, detenga antes DENIS (en una base de datos en V83 o posterior, retire antes
esos pasos), y después:

```sql
-- PostgreSQL (one transaction; in a tenant schema too, with its search_path)
BEGIN;
DROP TABLE ai_use_daily;
UPDATE schema_version SET version = 81 WHERE version = 82;
COMMIT;
```

```sql
-- SQLite (sqlite3 denis.db, a tenant's or the agent's own database)
DROP TABLE ai_use_daily;
PRAGMA user_version = 81;
```

Lo que se pierde: las líneas del resumen de uso de IA. Las alertas de las reglas de servicios de IA permanecen (una alerta conserva sus propias pruebas),
y las decisiones por servicio de IA son un ajuste y permanecen; no se toca ningún dispositivo. El siguiente arranque de una compilación con V82
crea de nuevo la tabla, vacía. Para retroceder más, continúe con «Volver atrás de la V81». Los pasos de SQLite se ejecutan
contra un archivo real en `store/sqlite/tests_v82.rs`.

### La cola de envío no tiene interruptor

Desde la 4.4, los mensajes de canal (el flujo de alertas, los incidentes agrupados) se escriben en la cola de envío en el mismo paso de base
de datos que avanza el cursor del canal, y un emisor los envía con reintentos; un receptor caído, un reinicio o una
conmutación ya no pierden ningún mensaje, y un mensaje se envía al menos una vez, nunca exactamente una (tras un fallo entre el
envío y la anotación de que se envió, el receptor puede recibirlo dos veces, con la misma `Idempotency-Key` en un webhook genérico).
No hay ningún ajuste para desactivar la cola de envío ni una segunda ruta de envío en línea: un interruptor que solo detuviera al emisor
dejaría que los mensajes se amontonaran sin enviar. El camino de vuelta es la vuelta atrás anterior (los cursores no se tocan, así que una compilación
anterior continúa desde ellos). Los avisos (acciones de aplicación, sesiones de MSP, problemas de conectores y de captura) pasan por la
misma cola, una fila por canal, así que un canal caído se reintenta por sí solo y no retiene a los demás.
Los mensajes de aplicación y de MSP se envían en su propio carril por canal, por delante del flujo de alertas: una alerta que sigue
fallando nunca los retrasa, y nunca se pliegan en un resumen. Las cifras están en
`/metrics` (`denis_delivery_queued`, `denis_delivery_oldest_seconds`, `denis_delivery_dead_total`,
`denis_delivery_dropped_total`, `denis_delivery_attempts_total`) y como advertencias de Estado.

En la consola, *Ajustes → Notificaciones* muestra las mismas cifras por canal (mensajes en espera y la antigüedad del más
antiguo, entregados y abandonados en 24 horas, el último éxito y error, leídos de la base de datos para que sobrevivan a un
reinicio). **Enviar de nuevo las no entregadas** en un canal, y **Enviar de nuevo** en una fila de la lista *Envíos*, vuelven a poner en cola
un mensaje abandonado (alertas de hasta 7 días); ambos se auditan. El flujo de incidentes de SIEM y el webhook de línea de
órdenes son canales de la misma cola. Un mensaje se conserva 30 días después de entregarse y 90 días después de
abandonarse; los mensajes en espera nunca se depuran por cantidad.

### Volver atrás del esquema de control C2 (4.10.0)

La 4.10.0 añade una columna a los operadores del MSP en el almacén de control: `must_change` (un técnico creado o al que se le dio una
contraseña nueva en la consola debe elegir antes la suya). Es la versión 8 del `control.db` de SQLite y el esquema de
control `C2` de PostgreSQL (`denis_control`). El paso es aditivo y puede repetirse sin daño.

* **SQLite:** no hay que hacer nada. Un DENIS anterior abre un `control.db` de la versión 8, no lee ni escribe la columna y
  sigue funcionando (probado: `schema_v8_adds_the_password_change_flag_runs_twice_and_an_older_build_still_works`). Un
  técnico que todavía tenía que cambiar la contraseña puede entonces iniciar sesión con la contraseña de un solo uso sin que se le pida.
  Un almacén de control de una copia 4.10.0 lo rechaza una restauración anterior (su versión es superior); restáurelo con la 4.10.0.
* **PostgreSQL:** un DENIS anterior rechaza un esquema de control más nuevo que el suyo (`C2`, más nuevo que esta compilación). Detenga DENIS
  en todos los nodos, y después quite la columna y devuelva la marca:

  ```
  ALTER TABLE denis_control.operators DROP COLUMN IF EXISTS must_change;
  UPDATE denis_control.schema_version SET version = 1;
  ```

  Después arranque el DENIS anterior. (documentado; el paso de PostgreSQL se compiló, no se ejecutó contra un servidor en este cambio.)

### Volver atrás del esquema de control C3 (4.10.1)

La 4.10.1 añade una tabla al almacén de control: `operator_addresses`, las direcciones desde las que un técnico del MSP inició sesión en los
últimos 30 días (como máximo 8 por técnico). Es la versión 9 del `control.db` de SQLite y el esquema de control `C3` de PostgreSQL
(`denis_control`). El paso es aditivo y se puede ejecutar de nuevo sin daño.

* **SQLite:** no hay nada que hacer. Un DENIS anterior abre un `control.db` de versión 9, no lee ni escribe la tabla y sigue funcionando. Un
  almacén de control de una copia de la 4.10.1 lo rechaza una restauración anterior (su versión es más alta); restáurelo con la 4.10.1.
* **PostgreSQL:** un DENIS anterior rechaza un esquema de control más nuevo que el suyo (`C3`, más nuevo que esta compilación). Detenga DENIS
  en todos los nodos, y después quite la tabla y devuelva el marcador:

  ```
  DROP TABLE IF EXISTS denis_control.operator_addresses;
  UPDATE denis_control.schema_version SET version = 2;
  ```

  Después arranque el DENIS anterior (para ir a antes de la 4.10.0, continúe con «Volver atrás del esquema de control C2»). (documentado; el
  paso de PostgreSQL se compiló, no se ejecutó contra un servidor en este cambio.)

### Volver atrás del esquema de control C4 (4.10.1)

La 4.10.1 añade una segunda tabla al almacén de control: `remote_used_hosts`, los nombres de portal que abandonaron clientes que se habían
conectado; un nombre así nunca se entrega a otro cliente. Es la versión 10 del `control.db` de SQLite y el esquema de control `C4` de
PostgreSQL (`denis_control`). El paso es aditivo y se puede ejecutar de nuevo sin daño.

* **SQLite:** no hay nada que hacer. Un DENIS anterior abre el archivo, no lee la tabla y sigue funcionando; un nombre liberado mientras
  funciona el DENIS anterior no se conserva.
* **PostgreSQL:** detenga DENIS en todos los nodos, y después quite la tabla y devuelva el marcador (los nombres guardados se pierden):

  ```
  DROP TABLE IF EXISTS denis_control.remote_used_hosts;
  UPDATE denis_control.schema_version SET version = 3;
  ```

  Después arranque el DENIS anterior (para ir a antes de la 4.10.1, continúe con «Volver atrás del esquema de control C3»). (documentado; el
  paso de PostgreSQL se compiló, no se ejecutó contra un servidor en este cambio.)

### Códigos de recuperación después de volver atrás (4.10.0)

La 4.10.0 guarda los códigos de recuperación de la aplicación de autenticación en una forma nueva y convierte los existentes aproximadamente un minuto después
de arrancar (tras una actualización: una vez confirmada la versión nueva). No hay paso de esquema y el suelo de compatibilidad permanece, así que
un DENIS anterior abre la base de datos, pero no conoce la forma nueva: **rechaza** todo código de recuperación convertido
y todo el que se haya creado con la 4.10.0. No se deja pasar nada que no deba pasar.

* **No se ven afectados:** la contraseña con un código de la aplicación, las claves de acceso, el inicio de sesión único.
* **Una actualización que vuelve atrás sola** antes de confirmarse no ha convertido nada; después solo se rechazan los códigos creados con la 4.10.0 en esos
  minutos.
* **Antes de volver atrás a mano:** asegúrese de que al menos un administrador puede iniciar sesión con la aplicación o una clave de acceso, no solo
  con un código de recuperación.
* **Después de volver atrás:** todo el que quiera códigos de recuperación crea otros nuevos (*Mi cuenta* → *Nuevos códigos de recuperación*, con la
  contraseña y un código de la aplicación). A quien no tenga la aplicación lo restablece un administrador (*Usuarios* → *Restablecer*) o en el
  equipo con `denis user reset-mfa <name>`. La siguiente actualización a la 4.10.0 o posterior vuelve a convertir esos códigos; los códigos convertidos que
  no se usaron ni se sustituyeron vuelven a funcionar allí.
* **Restaurar la copia hecha antes de la actualización** devuelve los códigos tal como estaban entonces, también para la versión anterior. Los códigos
  usados desde esa copia vuelven a funcionar.
* **Par de alta disponibilidad:** actualice ambos nodos. Si un nodo con una versión anterior asume el mando, rechaza los códigos de recuperación
  hasta que vuelva a liderar un nodo con la 4.10.0.

No hay ninguna orden que vuelva a cambiar los códigos: la forma anterior no puede deducirse de la nueva.

## Actualizar la lista de amenazas

`--threat-list bad-ips.txt` se vuelve a leer cada vez que cambia el archivo, así que actualizarlo es una tarea cron que sustituye el
archivo (escriba en un nombre temporal y renombre, para que DENIS nunca lea un archivo a medio escribir). Si el archivo nuevo está roto,
DENIS conserva la lista antigua y registra una advertencia. Para las listas de bloqueo públicas (abuse.ch Feodo Tracker, ThreatFox y URLhaus, Spamhaus DROP y
ASN-DROP, la lista de salidas de Tor), DENIS puede descargarlas y
actualizarlas por sí mismo, con adhesión voluntaria en *Ajustes* → **Datos** → **Fuentes de listas de amenazas**, consulte
[Reglas de detección › `threat_list_match`](detection-rules.md#threat_list_match-contacto-con-una-dirección-maliciosa-conocida-necesita---flows-y-una-lista-de-amenazas).

## Registros

DENIS registra en la salida de error estándar (systemd: `journalctl -u denis`). `RUST_LOG=debug` añade detalle. Los secretos (URL de
webhooks, claves, contraseñas, tokens) nunca se registran.

## Detalles de la consola

Explicaciones que antes se imprimían en las pantallas de la consola. La consola muestra una versión corta detrás del pequeño botón (i) junto a la etiqueta que explica; «Más en la documentación» en ella lleva aquí.

* Estado: los problemas primero, en grupos. Después una fila por cada función, también para las desactivadas, y luego este servidor y su trabajo en segundo plano. Consulte [La página Estado](#la-página-estado).
* Con qué frecuencia se envía además la copia local más reciente al destino de copias ascendente configurado, con independencia del horario anterior.
* De 1 a 1095 días (3 años). 180 días (6 meses) es un valor razonable; una red con mucha actividad y la contabilidad de flujos activada puede generar una base de datos grande en periodos largos, así que manténgalo tan corto como permitan sus necesidades de informes.

<!-- source-sha256: 4b721f56c2d7ce125b39191f5d635ecda4598cb74fff906281199dc509523db6 -->
