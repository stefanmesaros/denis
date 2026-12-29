# Alta disponibilidad: dos nodos sobre PostgreSQL

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/high-availability.md).*

Esta página es para el administrador que ejecuta dos servidores DENIS contra una base de datos PostgreSQL compartida, con
uno como líder y el otro en espera. Explica qué debe ser igual en las dos máquinas, qué no, cómo poner un balanceador de
carga delante de ellas, cómo probar usted mismo el par y qué se garantiza y qué no tras una conmutación por error. La
versión corta está en [Despliegue › PostgreSQL y un segundo nodo](deployment.md#postgresql-y-un-segundo-nodo-opcional).

**Antes de empezar:**

* La alta disponibilidad necesita PostgreSQL. Una instalación con SQLite nunca es un par.
* **La alta disponibilidad es Experimental** (desde la 4.4, y todavía en la 4.7). Se prueba con una base de datos en un
  contenedor, con dos procesos en una misma máquina y en un laboratorio de fallos local (un clúster Patroni en Docker), no
  en PostgreSQL gestionado ni en clúster. La tabla [En qué punto estamos](#en-qué-punto-estamos) dice qué está cubierto y
  qué no.
* Necesita la compilación de DENIS para PostgreSQL. Una compilación sin ella rechaza `--database-url`. No hace falta
  compilarla usted: desde la 4.2.1 cada versión lleva adjunta una compilación PostgreSQL lista
  (`denis-pg-x86_64-unknown-linux-musl`, `denis-pg-aarch64-unknown-linux-musl`): estática, firmada como las demás, así
  que no hay que compilar nada. `sudo bash install.sh --postgres` la instala, y se actualiza a sí misma a la
  compilación PostgreSQL de cada nueva versión. `denis --version` termina en `(postgresql)` cuando es esa compilación.
  Compilarla usted (`cargo build --release --features postgres`) sigue funcionando; una compilación hecha del código
  de la 4.2.1 no puede actualizarse sola en una plataforma que no tenga archivo de versión para PostgreSQL. **Si
  compiló a mano el programa PostgreSQL desde la 4.2.0 o anterior, no use el botón de actualizar de la consola** (el
  programa antiguo no conoce la variante y tomaría la compilación estándar, que rechaza `--database-url`): ejecute en
  su lugar `sudo bash install.sh --postgres` una vez. Volver a ejecutar el instalador sin `--postgres` se detiene con
  un mensaje cuando encuentra una instalación PostgreSQL: una que instaló con `--postgres`, un programa que dice
  `(postgresql)`, o una dirección de base de datos en `/etc/denis/env` o en el servicio (unidad, fragmento adicional,
  script de OpenRC o `/etc/conf.d/denis`). `--standard` es la forma explícita de volver a la compilación estándar.
  Guarde la dirección de la base de datos en `/etc/denis/env` (`DENIS_DATABASE_URL`, la contraseña en
  `DENIS_DATABASE_PASSWORD`): el instalador reescribe el archivo del servicio, y se detiene mientras ese archivo
  nombre él mismo la base de datos. La compilación PostgreSQL hace copia de la base de datos con `pg_dump` antes de
  cada actualización: instale el cliente de PostgreSQL de la versión de su servidor (Alpine: `apk add
  postgresql-client`; Debian/Ubuntu: `apt install postgresql-client`). `DENIS_PG_BIN_DIR` (4.10.1, una variable de
  entorno) indica la carpeta que contiene `pg_dump` y `pg_restore` cuando hay varias versiones instaladas, o cuando
  solo se debe confiar en esa carpeta; sin ella se buscan en el `PATH`.
* El `--database-url` de ambos nodos apunta a la misma base de datos. La contraseña va solo en `DENIS_DATABASE_PASSWORD`,
  nunca en la URL ni en la línea de órdenes.
* **Cifrado hacia la base de datos.** Añada `?sslmode=require` a la dirección: DENIS se conecta entonces solo cifrado
  y solo a un servidor cuyo certificado puede verificar. Se confía en las autoridades de certificación públicas; para
  un servidor con un certificado de su propia autoridad, ponga en `DENIS_DATABASE_CA_FILE` (4.10.1) el archivo PEM de
  esa autoridad, en el mismo sitio que la contraseña. Esa autoridad es entonces la única en la que se confía, toda
  conexión por la red debe ir cifrada (también con `sslmode=disable` en la dirección) y `pg_dump` recibe el mismo
  archivo. Un archivo que no se puede leer, o que no contiene ningún certificado, impide que DENIS se conecte. Sin
  ninguna de las dos cosas, Estado avisa cuando la base de datos está en otro equipo. Aún no se ha ejecutado con un
  servidor real: compilado, y probadas las partes que no necesitan base de datos.
* **Los inquilinos junto con un par son Experimentales (4.4).** Con `--database-url` los inquilinos y los operadores del
  MSP viven también en la base de datos (un esquema y un rol de base de datos por inquilino), así que los dos nodos
  ejecutan los mismos inquilinos. Una instalación cuyos inquilinos todavía están en archivos SQLite se niega a arrancar
  con `--database-url` hasta que `denis tenant move-to-postgres` los haya copiado
  ([el esquema de control y los esquemas de inquilinos](#el-esquema-de-control-y-los-esquemas-de-inquilinos-en-postgresql-44),
  [Varios inquilinos](multi-tenancy.md)).
* La disponibilidad del propio PostgreSQL (un servicio gestionado o en clúster) depende de su plataforma de base de datos.
  Cuando no se puede llegar a la base de datos, los dos nodos se quedan en espera, porque ninguno puede convertirse en
  líder.
* Esto se ha probado con PostgreSQL 16 en un contenedor de prueba, con dos procesos en una misma máquina y en el
  laboratorio de fallos local. No se ha probado en PostgreSQL gestionado ni en clúster, ni en producción. Ejecute la
  [prueba de conmutación](#probar-una-conmutación-por-error) en su propio par antes de fiarse de él.
* **Actualice primero un par de prueba.** El código nuevo para PostgreSQL (las tablas de los ámbitos de los tokens de API,
  los resultados de las reglas, las muestras de captura y la cola de entrega, la barrera de escritura, el esquema de
  control) se ha ejecutado en PostgreSQL 16 en contenedores y en el laboratorio, pero no contra una base de datos de
  producción. Actualice un par de prueba, vuelva a ejecutar la prueba de conmutación y solo entonces el par de producción,
  siguiendo [Actualizar un par a la 4.4](#actualizar-un-par-a-la-44). Límites conocidos de la 4.3.0:
  [Límites conocidos en la 4.3.0](updates.md#límites-conocidos-en-la-430).

## En qué punto estamos

| Parte | Estado | Pruebas y lo que falta |
|---|---|---|
| Un nodo sobre PostgreSQL | Opcional; la base de datos estándar sigue siendo SQLite | Almacén completo, probado en PostgreSQL 16. Para un sitio SQLite es más rápido; PostgreSQL se elige para un par |
| Par con líder y nodo en espera | **Experimental** | `kill -9`, una sesión de bloqueo detenida, una conmutación planificada de la base de datos y una promoción probados en una máquina y en el laboratorio. No ejecutado en un servicio gestionado; sin prueba de resistencia de muchas horas |
| Barrera de escritura (esquema V58) | **Experimental** | Probada en contenedores y en el laboratorio (escenarios `s5_fence`, `s5b_paused_leader`). No ejecutada en un servicio gestionado ni tras un corte de corriente real |
| El líder antiguo se rinde en un enlace medio abierto | Corregido, **por confirmar en el laboratorio** | Corregido después de la ejecución del laboratorio y comprobado con una prueba de dos procesos; los escenarios `s3b_half_open` y `s3c_cut_after_takeover` del laboratorio no se han vuelto a ejecutar |
| Cola de entrega (esquema V59) | Al menos una vez, nunca exactamente una vez | Probada en PostgreSQL 16, incluidas pruebas de conmutación y de avalancha; vea [Entrega](#la-entrega-es-al-menos-una-vez-no-exactamente-una-vez) |
| Clave de datos por inquilino, cambios de clave | Probado en SQLite y PostgreSQL 16 | [Gestión de claves](key-management.md); el procedimiento para el par no se ha ejecutado en dos máquinas reales |
| Esquema de control e inquilinos sobre PostgreSQL | **Experimental** hasta que se mida | Probado en contenedores y con dos procesos. Nada medido con 10, 50 o 100 inquilinos, y no se promete ningún número |
| Servicio PostgreSQL gestionado (por ejemplo, una instancia Multi-AZ en la nube) | **Todavía sin cubrir** | La ejecución en un servicio gestionado está por hacer. Su cambio de DNS, sus proxies, su cadena TLS, sus tareas de mantenimiento y la latencia entre zonas no se han probado |
| Agrupadores de conexiones en modo transacción | **No admitidos** | Los bloqueos de sesión y los ajustes de sesión necesitan agrupación por sesión o una conexión directa |

Cómo volver atrás después de una actualización (la copia de seguridad, el cambio en un solo sentido del formato de los
secretos, las órdenes que lo deshacen) está en una sola sección de la página:
[Actualizar un par a la 4.4](#actualizar-un-par-a-la-44).

## Cómo funciona el par

Los dos nodos arrancan e intentan tomar un único bloqueo de toda la instalación en la base de datos. El que lo
consigue se convierte en el **líder**: captura, detecta, envía notificaciones y sirve la consola y el puerto de los
agentes. El otro está **en espera**: solo sirve `/api/health`, que responde HTTP `503` con
`{"ok":false,"role":"standby","can_take_over":true}`, y no abre en absoluto el puerto de los agentes
(`--ingest-listen`). Un nodo en espera cuyo programa es más antiguo que el esquema de la base de datos (un nodo
actualizado y el otro no) responde `"can_take_over":false`, no intenta tomar el bloqueo (no podría abrir la base de
datos después de ganarlo) y deja una nota `ha.standby_incompatible` (equipo, versión, el esquema más nuevo que abre,
el esquema de la base de datos) para el líder; actualice ese nodo a la versión del líder (4.5). También dice
`"can_take_over":false` mientras no puede leer el esquema de la base de datos varias veces seguidas (4.10.1). El
`/api/health` del líder responde `{"ok":true,"role":"leader","ha":{"mode":"leader","may_act":true}}`.

Qué dice `/api/health` sobre este nodo y qué significa:

| `role` | `ha.mode` | `ha.may_act` | El nodo |
|---|---|---|---|
| `standalone` | `standalone` | `true` | no tiene `--database-url`: un solo nodo, no hay par |
| `leader` | `leader` | `true` | tiene el bloqueo y sigue demostrándolo: actúa |
| `leader` | `holding_off` | `false` | acaba de tomar el relevo y espera unos segundos (4 s) a que el líder anterior deje de actuar antes de enviar, exportar o cambiar nada |
| `lost` | `lost` | `false` | era el líder y su concesión caducó o fue revocada: ya no cuenta como líder y está a punto de terminar |

Antes de la 4.5 la última fila respondía `"role":"standalone"`, lo que se lee como «un nodo único sano». Un balanceador que
solo busque `"role":"leader"` no se ve afectado: en ese estado el nodo nunca fue `leader` y sigue sin serlo. El bloque
`ha` es nuevo y aditivo; `role` conserva su nombre y sus dos primeros valores.

Cuando el líder se detiene, el nodo en espera toma el bloqueo y se convierte en líder, en las pruebas en unos 2 segundos
desde que la base de datos advierte que la sesión antigua ha desaparecido. Cuando el líder antiguo vuelve, arranca como
nodo en espera; el liderazgo no regresa solo y no hay que devolver nada a mano.

## Qué deben compartir los dos nodos

**La base de datos.** Los dos valores de `--database-url` apuntan a la misma base de datos PostgreSQL.

**El mismo `secrets.key`, siempre.** Toda credencial de integración (secretos de cliente de la CMDB, contraseñas de
conectores, claves de escáneres, etcétera) y, desde la 4.2, todo secreto de aplicación autenticadora se guarda en la base
de datos compartida, cifrado con una clave que vive en el archivo `secrets.key` del directorio de datos de cada nodo, nunca
en la base de datos. Cada nodo crea su propia clave en su primer arranque, así que las dos difieren hasta que usted copie
una.

Copie `secrets.key` del primer nodo al segundo **antes del primer arranque del segundo nodo** (deténgalo, copie el archivo
con modo `0600` y el usuario del servicio como propietario, arránquelo) y manténgalo idéntico a partir de entonces. Esto es
necesario haya o no alguna credencial guardada. Nada renueva la clave automáticamente, así que basta una copia, siempre que
una reinstalación o un disco borrado no cree una nueva en uno de los nodos.

DENIS lo comprueba. El primer nodo que arranca como líder registra en la base de datos compartida un valor de comprobación
de su clave (un HMAC de un texto fijo bajo la clave; no se puede convertir de vuelta en la clave). Un nodo cuya clave
difiera se niega a arrancar cuando se convierte en líder, antes de sellar o abrir nada, con un error que lo dice; el otro
nodo conserva o toma el liderazgo, y su página Estado nombra al nodo que se negó hasta que ese nodo arranque con la clave
correcta. Sin esta comprobación, un nodo con otra clave sellaría los secretos de autenticador nuevos con la suya, y tras la
siguiente conmutación el otro nodo no podría leerlos: los códigos de esas personas se rechazarían.

Un nodo que aún espera el liderazgo hace la misma comparación una vez al arrancar (solo lee el valor registrado; no ejecuta
ninguna migración): con otra clave se detiene de inmediato con el mismo error y deja una nota para la página Estado del nodo
que funciona, en lugar de enterarse cuando tome el relevo.

Antes de actualizar un par a la 4.2, compare `secrets.key` en los dos nodos (`sha256sum secrets.key`) y cópielo si difiere.
Si la clave del par se ha perdido para siempre (por ejemplo, tras restaurar en nodos nuevos), el arranque también se
rechaza: `denis user reset-mfa --unreadable` con el `--database-url` y el `--data-dir` de ese nodo (con DENIS detenido en
los dos nodos: desde la 4.4 la orden toma el bloqueo del líder, vea
[la barrera de escritura](#la-barrera-de-escritura-44)) elimina las aplicaciones autenticadoras que la clave nueva no puede
abrir (esas personas las vuelven a configurar) y registra la clave nueva para el par; las credenciales de integración se
introducen de nuevo, como tras cualquier restauración sin la clave.

**El cambio de formato de los secretos (4.4) se ejecuta en el líder.** El primer arranque de la 4.4 traslada los secretos
guardados de la base de datos compartida a una clave de datos del inquilino (una sola transacción, todo o nada; vea
[Actualizar el formato de los secretos](security.md#actualizar-el-formato-de-los-secretos-44)). Solo lo hace el nodo que
tiene el liderazgo, después de la comprobación de clave anterior; el nodo en espera nunca escribe en la base de datos antes
de ser líder. Si el traslado no se puede hacer, el líder arranca igualmente en el formato antiguo y la página Estado dice
por qué. Durante una actualización escalonada, no ejecute la 4.3 en el segundo nodo una vez que el primer nodo en la 4.4
haya trasladado la base de datos: la 4.3 no puede leer el formato nuevo. Actualice los dos nodos, o restaure la copia previa
a la actualización para volver atrás. `denis secrets migrate --dry-run --database-url ...` muestra antes los recuentos.

**Cambiar `secrets.key` en un par.** Detenga el nodo en espera y el líder, ejecute `denis secrets rotate-master
--confirm-stopped` en el líder, copie el nuevo `secrets.key` al nodo en espera, arranque el líder y después el nodo en
espera. La rotación actualiza el valor de comprobación registrado en la base de datos compartida, así que un nodo que aún
tenga el archivo antiguo se niega a arrancar. Los pasos, qué se comprueba primero y cómo se termina una ejecución
interrumpida están en [Gestión de claves](key-management.md#cambiar-la-clave-maestra). Cambiar la clave de datos de un
inquilino (`denis secrets rotate`) no necesita parada ni copia; se ejecuta contra la base de datos compartida.

Guarde una copia de `secrets.key` en lugar seguro y aparte de las copias de seguridad de la base de datos (ni en el mismo
sitio ni en el mismo archivo): `denis secrets key-export` la escribe protegida con una frase de contraseña que usted
teclea, y una restauración la necesita; una base de datos restaurada sin la clave correspondiente le pide introducir de
nuevo todas las credenciales de integración y rechaza los códigos de autenticador hasta que se restablezcan esas
aplicaciones.

**El mismo certificado.** Los clientes llegan al par por una sola dirección, así que los dos nodos deben presentar un
certificado en el que los clientes confíen para esa dirección.

* **Recomendado:** su propio certificado de una autoridad real (pública o su autoridad interna) para la dirección
  compartida, entregado a los dos nodos con `--tls-cert` y `--tls-key` (o cargado en la consola), y mantenido idéntico en
  los dos con sus propias herramientas. DENIS lo vuelve a leer cada 6 horas sin reiniciarse.
* De fábrica, cada nodo crea su **propia** autoridad certificadora en su primer arranque, en `tls/` junto a sus datos. Los
  navegadores y agentes (`--master-ca`) que confían en la autoridad del primer nodo no confiarán en la del segundo tras una
  conmutación. Si de todos modos quiere el certificado propio de DENIS, arranque el primer nodo, copie su directorio `tls/`
  completo (`ca.pem`, `ca.key`, `server.pem`, `server.key`) al `--tls-dir` del segundo nodo antes de su primer arranque, y
  dé a los dos el mismo `--tls-name <shared host name>`.
* El certificado propio de DENIS se renueva solo 30 días antes de caducar (aproximadamente cada dos años), en el nodo que
  sea líder en ese momento, y solo en el `tls/` de ese nodo. Por tanto, una copia hecha una sola vez acaba divergiendo. O
  bien ponga `--tls-dir` en un sistema de archivos que compartan los dos nodos, o copie periódicamente `tls/` del líder
  actual (vea `role` en `/api/health`) al otro nodo. Su propio certificado lo evita.

## Qué no hace falta compartir

* **La base de datos GeoIP** (`geoip/` en el directorio de datos). Cada nodo descarga y actualiza su propia copia.
* **Los archivos de copia de seguridad.** Solo el líder ejecuta la copia programada, y escribe en su propio disco. Una
  copia hecha mientras un nodo era líder solo existe en ese nodo; si esa máquina se pierde para siempre, la copia se
  va con ella. Haga copia del propio servidor PostgreSQL en otro lugar y no comparta la carpeta de copias; el trabajo
  de copia la necesita para él solo. `--backup-upstream` no envía las copias de una instalación PostgreSQL (el MSP
  solo admite copias de SQLite; Estado lo dice desde la 4.10.1). Tras una conmutación, la consola del nuevo líder solo
  lista las copias de su propio disco; las antiguas están en el otro nodo. Un lugar en otro disco (`denis storage
  backups`, 4.10.0) se fija en cada nodo.
* Los archivos de registro propios de cada nodo y cualquier otra cosa que sea solo de ese proceso.
* **El registro de llamadas MCP** (4.8.0, Experimental): solo el líder responde a los asistentes de IA y escribe los
  archivos de llamadas, en su propio directorio de datos; las anclas están en el registro de auditoría compartido y nombran
  al nodo. Tras una conmutación, los archivos del líder antiguo se quedan en esa máquina (comprobar uno desde el nuevo líder
  dice `cannot_tell`), y el cursor de cada asistente caduca
  ([Asistentes de IA (MCP)](mcp.md#el-registro-de-cada-llamada)).

## Balanceador de carga o dirección virtual

Dirija los agentes, los navegadores y todo lo demás a **una sola dirección virtual o nombre de equipo** que compruebe los
dos nodos y envíe el tráfico solo al que tenga en `/api/health` `"role":"leader"` (un nodo que dice `"role":"lost"` ha
perdido el bloqueo y está a punto de terminar). Nunca apunte nada a la dirección propia de un nodo:

* el nodo en espera es por definición el que no debe atenderle, y cuál de los dos lidera cambia sin ningún cambio de
  configuración;
* el nodo en espera no abre en absoluto el puerto de los agentes, así que un agente dirigido a él recibe «conexión
  rechazada», no una respuesta lenta.

Ejemplo con HAProxy (su versión de código abierto puede comprobar el cuerpo de la respuesta de estado; nginx de código
abierto no tiene comprobación de estado activa):

```
global
    maxconn 4096

defaults
    log     global
    retries 3
    timeout connect 5s
    timeout client  60s
    timeout server  60s

# TCP passthrough: DENIS keeps serving its own TLS end to end, so the
# certificate is managed in one place (see "The same certificate").
frontend denis_console
    mode tcp
    bind *:8443
    default_backend denis_console_nodes

backend denis_console_nodes
    mode tcp
    option httpchk GET /api/health
    http-check expect string "\"role\":\"leader\""
    server node-a 192.0.2.11:8443 check check-ssl verify none
    server node-b 192.0.2.12:8443 check check-ssl verify none

# The same for --ingest-listen if agents report to a separate port. The health
# check still goes to the console port: /api/health is only served there.
frontend denis_ingest
    mode tcp
    bind *:8444
    default_backend denis_ingest_nodes

backend denis_ingest_nodes
    mode tcp
    option httpchk GET /api/health
    http-check expect string "\"role\":\"leader\""
    server node-a 192.0.2.11:8444 check port 8443 check-ssl verify none
    server node-b 192.0.2.12:8444 check port 8443 check-ssl verify none
```

* `verify none` en la comprobación de estado es para la autoridad certificadora propia de DENIS, en la que HAProxy no
  confía. Con su propio certificado, dé a HAProxy su autoridad (`ca-file`) y quite `verify none`.
* HAProxy comprueba de forma predeterminada cada 2 segundos, aproximadamente con la misma frecuencia con la que el nodo en
  espera busca el bloqueo; comprobar mucho más a menudo gana poco.

## Probar una conmutación por error

Ejecute esto una vez después de montar el par, y otra vez tras cualquier cambio en la configuración de cualquiera de los
nodos.

1. **Compruebe que exactamente un nodo es líder:**
   ```
   curl -sk https://node-a:8443/api/health || curl -s http://node-a:8443/api/health
   curl -sk https://node-b:8443/api/health || curl -s http://node-b:8443/api/health
   ```
   El líder responde por HTTPS; un nodo en espera responde por HTTP sin cifrar en el mismo puerto (todavía no tiene
   certificado), por eso cada línea prueba primero HTTPS y después HTTP. Un nodo debe responder
   `{"ok":true,"role":"leader",…}` (el cuerpo lleva además una sección `ha`), el otro
   `{"ok":false,"role":"standby","can_take_over":true}` con HTTP 503. Si los dos o ninguno dicen `leader`, deténgase: algo
   ya va mal (dos nodos en bases de datos distintas, un problema de la base de datos o un nodo que todavía está
   arrancando).
2. **Anote la hora y detenga el líder a la fuerza**, no de forma ordenada, porque una conmutación está pensada para un líder
   que no puede limpiar tras de sí:
   ```
   # on the leader's own machine
   sudo kill -9 $(pgrep -f 'denis run')
   ```
   Al menos una vez, pruebe también a desenchufar el cable de red o a apagar la máquina: eso prueba con qué rapidez la base
   de datos advierte una conexión que ha muerto sin decir nada.
3. **Consulte el nodo en espera hasta que diga líder** y anote cuánto tardó:
   ```
   while true; do
     curl -sfk https://node-b:8443/api/health && break
     sleep 0.5
   done
   ```
   Espere unos segundos más el tiempo de ida y vuelta de su red y de su base de datos. Si tarda decenas de segundos, mire
   primero la conexión con PostgreSQL (un keepalive TCP largo, o un cortafuegos o NAT que descarta en silencio las
   conexiones inactivas); vea los [ajustes de conexión](#ajustes-de-conexión-de-postgresql).
4. **Compruebe a través de la dirección compartida**, no del nodo directamente: abra la consola a través de la dirección
   virtual. Así se prueba su balanceador de carga, no solo la elección.
5. **Compruebe que el nodo detenido vuelve como nodo en espera.** DENIS no se reinicia a sí mismo: un nodo que pierde el
   liderazgo termina, y su gestor de servicios debe arrancarlo de nuevo. Ponga la dirección de la base de datos en
   `/etc/denis/env`, el archivo de ajustes que lee el servicio (este es el sitio admitido: el instalador reescribe el
   archivo del servicio en cada ejecución y se niega a ejecutarse mientras ese archivo nombre él mismo la base de datos):
   ```
   DENIS_DATABASE_URL=postgres://denis@db.example/denis
   DENIS_DATABASE_PASSWORD=...
   ```
   y haga que systemd reinicie el nodo (`sudo systemctl edit denis`):
   ```ini
   [Service]
   Restart=always
   RestartSec=2
   ```
   El nodo reiniciado registra `standby: waiting for the install-wide HA leader lock` y se queda en espera.
6. Cuando los dos nodos están en marcha con un líder y uno en espera, ha terminado.

## El laboratorio de fallos local (4.4)

**Estado: Experimental.** El laboratorio de fallos es un montaje de prueba de las personas que desarrollan y revisan DENIS;
no forma parte del paquete de la versión ni es algo que ejecutar en producción. Arranca, en Docker en una sola máquina, un
clúster PostgreSQL 16 de tres nodos con Patroni (con etcd), un HAProxy que siempre apunta al primario, Toxiproxy (un punto
de escucha por cada nodo DENIS, para cortar, detener y ralentizar el enlace con la base de datos) y dos nodos DENIS, y
después inyecta fallos y comprueba lo que hace el par. Muestra cómo se comporta **nuestro código** ante la pérdida del
líder, los fallos de red y una conmutación de la base de datos. No dice nada sobre un servicio de base de datos gestionado
(su cambio de DNS, sus proxies y agrupadores, su cadena TLS, sus tareas de mantenimiento, su latencia entre zonas); para
eso hace falta una ejecución en el propio servicio.

El laboratorio necesita Docker con unos 6 GB de memoria para la máquina de Docker, y la compilación PostgreSQL de DENIS
para Linux, que el propio laboratorio compila. Una ejecución tarda unos 16 minutos con todos los escenarios, y un escenario
se puede ejecutar solo. Las contraseñas se crean cuando arranca el laboratorio y se borran cuando se desmonta. Una
ejecución escribe un registro y un resultado en JSON. Un muestreador pregunta `/api/health` a los dos nodos unas cinco
veces por segundo durante toda la ejecución y cuenta cada muestra en la que los dos respondieron `leader`. Para repetir una
comprobación en su propio par, use la [prueba de conmutación](#probar-una-conmutación-por-error) anterior.

| Escenario | Fallo | Qué debe cumplirse |
|---|---|---|
| `s0_steady` | ninguno, 60 s (`SOAK_SECONDS`) | un líder, un nodo en espera, número de elección sin cambios |
| `s1_kill` | proceso líder matado con `kill -9` | lidera el otro nodo, el número avanzó una vez, el nodo matado vuelve en espera |
| `s1b_cable` | la máquina líder desaparece: congelada, red perdida, sin reset | lidera el otro nodo, el número avanzó una vez, el antiguo se marcha cuando vuelve |
| `s2_lock_session` | `pg_terminate_backend` sobre la sesión de bloqueo del líder | el líder antiguo termina, de nuevo un único líder, el número avanzó una vez |
| `s3_partition` | el enlace del líder con la base de datos se corta con un reset | el otro nodo toma el relevo, el antiguo no sigue liderando |
| `s3b_half_open` | paquetes engullidos, sin reset | el líder antiguo se rinde solo en unos 9 s, el otro nodo toma el relevo |
| `s3c_cut_after_takeover` | lo mismo, en el primer segundo después de que un nodo ganara la elección | el nuevo líder se marcha en menos de 100 s |
| `s4a_switchover_async`, `s4b_switchover_sync` | conmutación planificada de la base de datos, asíncrona y con una réplica síncrona | los dos nodos se recuperan solos en menos de 120 s, un líder |
| `s4c_primary_dies` | se mata el primario de la base de datos, se promueve una réplica, el antiguo primario se reincorpora | lo mismo |
| `s5_fence` | una sesión sin marca de líder, y otra con la marca del líder depuesto, intentan escribir | ambas rechazadas con `DN001`; la marca actual se acepta |
| `s5b_paused_leader` | se congela el líder, se corta su sesión de bloqueo, lidera el otro nodo, el antiguo se reanuda | el nuevo líder responde `leader` en todas las muestras, el antiguo se marcha |
| `s6_split_brain` | un tercer nodo con una copia del directorio de datos del líder; un nodo con otro `secrets.key`; una escritura sin marca | el tercer nodo se queda en espera; el extraño nunca lidera; la escritura se rechaza |
| `s7_slow_link` | 200 ms de retardo añadido y 5 % de pérdidas en el camino a la base de datos durante 120 s | nada oscila: mismo líder, número sin cambios, ningún nodo termina |
| `s8_backup_restore` | `pg_dump`, dos relevos, restauración del volcado antiguo, arranque del par | el par arranca, el primer relevo tras la restauración funciona, el número de elección avanza |

**Resultado de la ejecución del 2026-11-04** (Apple silicon, Docker mediante colima, PostgreSQL 16.15, Patroni 3.3.2; 3486
muestras de estado en 16 minutos, ninguna con dos líderes): pasaron 13 de 15 escenarios. Medido: desde el `kill -9` del
líder hasta que el otro nodo responde como líder, 0,8 s; sesión de bloqueo eliminada, 0,3 s hasta que se marchó el líder
antiguo; conmutación de la base de datos (asíncrona y síncrona) y promoción tras matar el primario: los dos nodos volvieron
a ser un par en funcionamiento en 1 s, 1 s y 8 s (el primario se trasladó unos 22 s después de matarlo); un enlace lento
(200 ms, 5 % de pérdidas) durante 120 s no cambió nada. El par restaurado desde un volcado antiguo arrancó y volvió a tomar
el relevo. Fallaron dos escenarios, vea la lista siguiente.

**Hallazgos de esta ejecución (uno corregido y por confirmar en el laboratorio, dos abiertos).**

* *Un enlace que queda medio abierto retrasó la salida del líder antiguo mucho más allá de los 8 segundos documentados*
  (`s3b_half_open`, `s3c_cut_after_takeover`; **corregido después de la ejecución, por confirmar en el laboratorio**: aún no
  se ha vuelto a ejecutar allí). En un nodo que llevaba un rato liderando y fue cortado, el registro decía «did not answer
  within 8 s» pero solo unos 60 segundos después del corte en las cuatro ejecuciones de los escenarios, y un nodo cortado
  en su primer segundo como líder no se había marchado al cabo de 100 s. La barrera de la base de datos siguió rechazando
  toda escritura de ese nodo y la concesión caducó a los 3 s, así que nada se guardó por su culpa; la respuesta de estado,
  sin embargo, decía `leader` hasta que el proceso terminaba. Causa: el plazo de 8 s de la comprobación era un temporizador
  asíncrono, y la consola y los trabajos del nodo llaman a la base de datos desde código asíncrono, así que mientras el
  enlace estaba en silencio esas llamadas ocupaban todos los hilos de trabajo del entorno de ejecución y el temporizador no
  podía dispararse hasta que quedara uno libre. Una prueba de dos procesos (un proxy que engulle el tráfico, con peticiones
  de la consola en marcha entretanto) lo reprodujo: el programa antiguo no se había marchado al cabo de 40 s. Corrección:
  la comprobación (renovación de la concesión, el plazo, la salida) se ejecuta ahora en su propio hilo del sistema
  operativo con esperas de hilo simples, y pregunta a la base de datos a través de un pequeño hilo propio; no usa los hilos
  de trabajo del entorno de ejecución ni el grupo de conexiones. `/api/health` también deja de decir `leader` en cuanto la
  concesión ha caducado (un nodo que solo espera tras un relevo sigue diciendo `leader`). Con la corrección, la misma
  prueba ve que el nodo se marcha al cabo de unos 9 s. Los escenarios del laboratorio no se han vuelto a ejecutar (el
  programa para el laboratorio no se compila en una máquina de Docker de 6 GB); vuelva a ejecutar esos dos escenarios para
  confirmarlo, con una máquina de Docker mayor para la compilación del laboratorio. Mientras el enlace está en silencio,
  puede que la propia consola del nodo tampoco responda (sus hilos de trabajo esperan en la conexión muerta); para un
  balanceador de carga eso también cuenta como no líder.
* *La pérdida silenciosa de la máquina líder tarda unos 2,5 minutos en advertirse en este laboratorio* (`s1b_cable`:
  153 s), porque el interlocutor del servidor de base de datos es HAProxy y Toxiproxy, que conservan la sesión hasta que su
  propio keepalive se rinde. Los ajustes de keepalive del lado del servidor de la 4.4 (unos 25 s) no se pueden probar aquí;
  una ejecución en un servicio gestionado sí puede.
* *Todavía no hecho:* la ejecución en un servicio PostgreSQL gestionado de alquiler (paso P13 del plan), que estaba prevista
  para después de la versión 4.4.0 y a la que aún no se le ha asignado versión, con una prueba de resistencia y la medición
  con 10, 50 y 100 inquilinos. Hasta entonces, los resultados del laboratorio anteriores son el límite de lo verificado.
* El montaje comprueba la marca de elección que escribe el par; no envía datos de agentes, así que la regla de «no perder
  datos de agentes» no está cubierta, y una prueba de resistencia de muchas horas es una ejecución aparte (`SOAK_SECONDS`
  alarga la línea base).

Lo que el laboratorio omite a propósito: un `pg_dump -n` por inquilino y una restauración en el camino SQLite independiente
(los pasos de inquilinos tienen sus propias pruebas), una restauración a un momento concreto del proveedor y todo lo que
pertenece a un servicio gestionado.

## Ajustes de conexión de PostgreSQL

Una conexión PostgreSQL silenciada por una partición de red, un cortafuegos o un interlocutor muerto no informa de ningún
error por sí sola. Sin límites, un líder aislado de la base de datos esperaría el tiempo de abandono TCP del sistema
operativo, a menudo muchos minutos, y el nodo en espera no podría tomar el relevo entretanto. Por eso toda conexión de
DENIS lleva estos límites. Cambie uno con su variable de entorno (segundos; `0` desactiva el límite), o nombrando el mismo
parámetro de libpq en `--database-url`, que siempre tiene prioridad (`keepalives_idle`, `keepalives_interval`,
`keepalives_retries`, `connect_timeout`, `tcp_user_timeout` y `options=-c statement_timeout=...`).

| Ajuste | Variable | Valor predeterminado | Qué limita |
|---|---|---|---|
| Plazo de conexión | `DENIS_PG_CONNECT_TIMEOUT_SECS` | 10 | Abrir una conexión con un servidor que no responde |
| Keepalive TCP: inactividad / intervalo / reintentos | `DENIS_PG_KEEPALIVE_IDLE_SECS`, `DENIS_PG_KEEPALIVE_INTERVAL_SECS`, `DENIS_PG_KEEPALIVE_RETRIES` | 10 / 5 / 3 | Un interlocutor silencioso en una conexión inactiva se advierte al cabo de unos 25 s |
| Plazo de usuario TCP (Linux) | `DENIS_PG_TCP_USER_TIMEOUT_SECS` | 20 | Datos escritos pero nunca confirmados |
| Plazo de sentencia | `DENIS_PG_STATEMENT_TIMEOUT_SECS` | 120 | Una consulta que se ejecuta o se atasca en el servidor; DENIS además deja de esperar 30 s más tarde |
| Plazo de espera de bloqueo | `DENIS_PG_LOCK_TIMEOUT_SECS` | 30 | Esperar un bloqueo que tiene otra sesión |
| Plazo de inactividad en transacción | `DENIS_PG_IDLE_IN_TRANSACTION_TIMEOUT_SECS` | 60 | Una transacción que se deja abierta |
| Plazo de sentencia de la sesión del bloqueo de líder | `DENIS_PG_LOCK_SESSION_STATEMENT_TIMEOUT_SECS` | 5 | Las sentencias propias del bloqueo de líder (la inactividad en transacción allí es el doble de esto; DENIS deja de esperar 3 s más tarde) |

Cuando DENIS deja de esperar una llamada que aún estaba en cola detrás de otras en su conexión (un servidor atascado), la
llamada se retira y no se ejecuta nunca más tarde (desde la 4.6.2): un error respondido para ella significa que no se llevó
a cabo. Una llamada que ya había empezado la termina el plazo de sentencia del servidor; DENIS la notifica como un error
que aun así puede haberse escrito.

Las migraciones de la base de datos al arrancar levantan los límites de sentencia y de bloqueo para su propia transacción,
porque una migración puede ser larga y puede esperar al otro nodo.

### Interlocutores muertos (4.4)

Los ajustes anteriores hacen que DENIS advierta un servidor de base de datos muerto. Lo inverso necesita la ayuda del
servidor: cuando una máquina DENIS pierde la corriente o se le desenchufa el cable de red, ningún reset TCP llega a la base
de datos, y el servidor conserva las sesiones de esa máquina, y con ellas el bloqueo de líder, hasta su propio abandono TCP
(unas dos horas con los valores predeterminados de Linux; comportamiento documentado de PostgreSQL:
`tcp_keepalives_idle = 0` significa el valor del sistema operativo). Entretanto el nodo en espera no puede tomar el relevo.
Por eso cada sesión de DENIS fija además, justo después de conectarse, los gemelos del lado del servidor de los mismos
valores: `tcp_keepalives_idle`, `tcp_keepalives_interval` y `tcp_keepalives_count` (a partir de las tres variables de
keepalive anteriores), `tcp_user_timeout` (a partir de `DENIS_PG_TCP_USER_TIMEOUT_SECS`, en milisegundos) y
`client_connection_check_interval` (5 s; PostgreSQL 14 y posteriores). Con los valores predeterminados, el servidor
descarta la sesión de una máquina desaparecida al cabo de unos 25 s.

Un servidor o un agrupador que rechace uno de estos ajustes no detiene a DENIS: ese ajuste se omite y un aviso lo nombra en
el registro («did not accept these session settings»), porque entonces un interlocutor muerto se advierte más tarde. Un
valor de `0` para el plazo de usuario desactiva ese ajuste y la comprobación de conexión.

Dos reglas más sobre las conexiones (4.4). Una sesión solo se acepta en un servidor que admita escrituras
(`target_session_attrs=read-write`): tras una conmutación gestionada, un nombre DNS que todavía lleve al servidor antiguo,
ahora de solo lectura, se rechaza en lugar de usarse; nombre `target_session_attrs` en la URL para cambiarlo. Y una conexión
del grupo que el servidor haya cerrado (un reinicio, `pg_terminate_backend`, un proxy que retira las sesiones inactivas) la
vuelve a abrir su trabajador: la llamada que se topó con la conexión muerta falla, la conexión se sustituye de inmediato, y
una conexión inactiva se comprueba cada 15 segundos. La sesión del bloqueo de líder es la excepción: nunca se vuelve a
abrir, porque su muerte es la pérdida del bloqueo.

Con qué seguridad: **verificado** contra PostgreSQL 16.15 en un contenedor (`SHOW` de cada ajuste en la sesión de bloqueo y
en la sesión del grupo, un proceso del grupo matado que volvió, una sesión de bloqueo matada que siguió muerta). La cifra de
25 s se calcula a partir de los ajustes; no se ha medido con un corte de corriente real en dos máquinas.

## Qué le pasa al líder antiguo

El líder comprueba una vez por segundo que todavía tiene el liderazgo. Cada respuesta buena renueva una concesión local de
tres segundos. Si la respuesta dice que lidera otro nodo, es un error o no llega en unos 10 segundos (30 segundos cuando
`DENIS_PG_LOCK_SESSION_STATEMENT_TIMEOUT_SECS` está puesto a `0`; entretanto la base de datos rechaza las escrituras de ese
nodo), el nodo abandona la concesión y termina; su gestor de servicios lo arranca de nuevo como nodo en espera. Esta
comprobación se ejecuta en su propio hilo, aparte del trabajo de la consola y de los trabajos, así que un enlace con la base
de datos que se haya quedado en silencio no puede retrasarla. Una vez caducada la concesión, `/api/health` ya no responde
`leader`, incluso antes de que el proceso haya terminado.

**Los relojes de la concesión (4.6.2).** La concesión se mide con dos relojes del nodo, y termina cuando cualquiera de los
dos lo dice:

* un reloj que nunca retrocede y sigue contando mientras la máquina está suspendida (`CLOCK_BOOTTIME` en Linux,
  `CLOCK_MONOTONIC` en macOS). Antes de la 4.6.2 era un reloj que se detiene mientras la máquina duerme, así que un líder
  suspendido y reanudado veía su antigua concesión como válida durante el resto de sus tres segundos;
* el reloj de pared. Una máquina virtual pausada por su anfitrión no ve avanzar ninguno de los dos relojes mientras está
  pausada (mejor estimación: así es como KVM y VMware presentan el tiempo a un huésped pausado). Cuando el reloj de pared se
  pone en hora al reanudarse (la sincronización horaria del hipervisor, chrony o NTP), la concesión ha caducado de
  inmediato y el nodo no envía nada hasta su siguiente comprobación correcta. Un reloj de pared atrasado nunca alarga la
  concesión; uno adelantado de golpe pausa los efectos externos del nodo durante un máximo de un segundo, hasta la
  siguiente comprobación.

Cada comprobación lee además el reloj propio de la base de datos (`clock_timestamp()`). Cuando el reloj de la base de datos
avanzó más que la concesión (tres segundos) por encima de lo que vio el reloj del propio nodo entre dos comprobaciones, el
nodo estuvo parado entretanto: el registro dice «this node stood still for about N s while the database's clock went on».
En ese caso el nodo sigue siendo el líder, porque nadie tomó el relevo (la comprobación encontró la misma marca de líder).
Lo que queda: un nodo pausado cuyo reloj de pared no se ponga en hora al reanudarse todavía puede actuar durante el resto de
su concesión (como máximo tres segundos) hasta su primera comprobación tras reanudarse; entretanto sus escrituras en la base
de datos se rechazan si otro nodo ha tomado el relevo. Probado con relojes movidos por las pruebas; con esta versión no se
ha medido una máquina virtual realmente pausada (escenario `s5b_paused_leader` del laboratorio).

Todo lo que tiene un efecto fuera de la base de datos comprueba la concesión inmediatamente antes de actuar: enviar una
notificación (todos los canales y el webhook), agrupar una alerta en un incidente y notificarlo, exportar a OpenObserve,
retransmitir a un MSP y mover la posición que cada uno de ellos guarda. Un nodo cuya concesión ha caducado no hace ninguna
de estas cosas. Así que un nodo que perdió el liderazgo todavía puede enviar algo durante como máximo unos tres segundos
después de su última comprobación correcta, incluso cuando su conexión con la base de datos murió en silencio. Un nodo que
acaba de tomar el relevo espera cuatro segundos antes de enviar o mover nada por sí mismo (la consola y la ingesta de los
agentes funcionan de inmediato), así que para entonces el líder antiguo ha parado. Desde la 4.4 la base de datos además
rechaza las escrituras de ese nodo una vez que otro nodo ha tomado el relevo
([la barrera de escritura](#la-barrera-de-escritura-44)).

## La entrega es al menos una vez, no exactamente una vez

Las notificaciones y las exportaciones se entregan **al menos una vez**:

* **Los mensajes de los canales pasan por una cola en la base de datos (4.4).** Un mensaje se escribe allí en el mismo paso
  que mueve la posición del canal, y solo envía el líder. Cada envío se anota después de que el receptor lo aceptara. Si el
  líder se detiene entretanto (una caída, una concesión perdida), el líder siguiente encuentra el mensaje todavía marcado
  como en envío, espera a que la reserva quede obsoleta (dos minutos) y lo envía otra vez **con la misma clave** (la
  cabecera `Idempotency-Key` de un webhook, un `Message-ID` de correo fijo, la etiqueta de Jira o la línea de ServiceNow que
  permite a un reintento encontrar la incidencia). La nota tardía del líder antiguo de que lo entregó la rechaza la barrera
  de la base de datos. Las exportaciones (syslog, Elasticsearch, OpenObserve) guardan su propia posición en la base de datos
  y la mueven solo después de que el destino aceptara el lote.
* Un nodo puede pasar la comprobación de la concesión, perder el liderazgo un instante después y aun así terminar el único
  envío que había empezado, mientras el nuevo líder envía la misma alerta.
* **Las escrituras en la base de datos están protegidas por la barrera desde la 4.4** (vea
  [La barrera de escritura](#la-barrera-de-escritura-44) más abajo): la propia base de datos rechaza una escritura de un
  nodo que ya no es el líder y no guarda nada. Lo que sigue siendo al menos una vez es todo lo que sale de la base de datos
  (un mensaje ya en camino, una exportación ya enviada), porque una base de datos no puede retirar un mensaje.

Donde un duplicado importe, haga que el receptor lo tolere: el webhook genérico lleva el identificador de la alerta, y cada
documento exportado tiene un identificador estable. Las alertas de más de 24 horas nunca se envían, lo que limita lo antiguo
que puede ser un mensaje repetido. La aplicación automática de medidas en un par se ejecuta solo en el líder. La barrera
cierra el lado de la base de datos de un líder que perdió su concesión en mitad de una escritura, pero una acción ya enviada
a un switch, un cortafuegos u otro equipo no se puede retirar, así que trate con cuidado la
[automatización](enforcement.md#automatización) en un par mientras la alta disponibilidad sea Experimental. Desde la 4.5.2
los conectores de ASA, FMC, FDM, Check Point, UniFi y FortiGate, desde la 4.5.3 el de Palo Alto, desde la 4.6.0 los de
MikroTik y RADIUS CoA, y desde la 4.6.2 todos los demás conectores vuelven a preguntar por la concesión inmediatamente antes
de que salga cada petición que cambia algo, también después de una espera o una repetición (una pausa por límite de
peticiones, un nuevo inicio de sesión, la espera entre dos tareas del fabricante), así que un nodo que perdió la concesión
no envía nada más, liberaciones incluidas; una petición que ya se había enviado la relee el nuevo líder. Desde la 4.6.2 la
misma pregunta consulta además el interruptor de corte y la retención de actualizaciones para una petición que aplica o
amplía (nunca para una liberación). Qué cuenta cada conector como una petición está en
[Medidas de aplicación › Respuestas activas](enforcement.md#respuestas-activas). Las pruebas de escritura de un switch también preguntan antes de cada SET (desde la 4.7.0).

## La barrera de escritura (4.4)

**Estado: Experimental.** Se ejecutó contra PostgreSQL 16 en un contenedor de prueba, con dos procesos en una misma máquina.
No se ha probado en PostgreSQL gestionado ni en clúster.

Antes de la 4.4 solo el código que envía cosas preguntaba «¿sigo siendo el líder?» (la concesión anterior); la base de datos
aceptaba una escritura de cualquier conexión. Un líder al que solo se le cayera la sesión de bloqueo, o que estuviera un
rato en pausa, todavía podía terminar una escritura después de que el otro nodo hubiera tomado el relevo, y podía seguirse un
cursor movido o una fila sobrescrita. Ahora:

* Cada tabla de DENIS (una lista fija de unas ochenta, la misma en el esquema principal, en un esquema de inquilino y en el
  esquema de control) tiene un disparador que se ejecuta una vez por sentencia de escritura y compara la **marca de líder**
  que lleva la conexión con la de la base de datos. La marca es el número de elección más un testigo aleatorio elegido en cada
  relevo. El testigo importa cuando la propia base de datos retrocedió en el tiempo (se promovió una réplica que había perdido
  su última confirmación): el número puede entonces repetirse, el testigo no.
* Un nodo pone su marca en cada una de sus conexiones a la base de datos cuando las abre, y otra vez cuando abre una de
  nuevo. Una conexión sin marca no puede escribir. La lectura nunca se rechaza.
* Un nodo que toma el relevo espera a que terminen las transacciones de escritura abiertas del líder anterior (como máximo
  unos dos minutos y medio; el propio límite de sentencia del líder anterior es de dos minutos) y entonces registra su marca.
  A partir de ese momento toda escritura con la marca antigua se rechaza: nada de lo que el líder antiguo escriba después del
  relevo se guarda, y una escritura que ya estaba en curso ha terminado antes de que el nuevo líder lea nada.
* Una escritura rechazada vuelve como `this node is not the HA leader`. La concesión del líder antiguo se revoca de inmediato
  y el proceso termina sin esperar a su siguiente comprobación. Una petición web o un informe de un agente que se topen con el
  rechazo reciben HTTP `503` con `Retry-After`, no un error interno: un agente conserva el lote y lo vuelve a enviar al nodo
  que lidera ahora, y un lote repetido no se aplica dos veces.

Qué puede ver y qué hacer:

* `denis user ...`, `denis secrets ...` y las demás herramientas de línea de órdenes que cambian una instalación PostgreSQL
  toman ahora primero el bloqueo de líder. Mientras lidera un nodo DENIS se detienen con «a DENIS node is running as the HA
  leader»: detenga primero DENIS en los dos nodos. Sus escrituras saltan la barrera a propósito, y el siguiente arranque del
  líder registra que la base de datos se cambió con la barrera desactivada.
* Un operador que deba cambiar datos a mano en `psql` escribe primero `SET denis.fence_exempt = 'maintenance';` (cualquier
  otro valor no exime), y debe hacerlo solo con DENIS detenido. Sin ello la escritura se rechaza con SQLSTATE `DN001` y un
  mensaje que nombra este ajuste. Una copia de la página *Copias de seguridad* de una instalación PostgreSQL (un archivo SQL
  sin formato) lo fija ella misma antes de sus filas de ajustes, así que se puede restaurar con
  `psql -v ON_ERROR_STOP=1 --dbname=<empty database> < <file>`; el archivo crea el esquema `public`, así que elimine antes el
  que trae una base de datos nueva (`DROP SCHEMA public;`). Verificado en PostgreSQL 16 (ejecución de pruebas de la 4.5.0).
  Desde la 4.6.2 esta copia se ejecuta en una conexión propia a la base de datos, y la transacción que mantiene su
  instantánea está exenta del límite de inactividad en transacción (`DENIS_PG_IDLE_IN_TRANSACTION_TIMEOUT_SECS`, 60 s):
  antes, una copia cuyo `pg_dump` tardaba más que ese límite (o más que el límite de llamada de 150 s) fallaba en su último
  paso y su archivo se eliminaba. Una copia puede ahora tardar hasta seis horas. Verificado en PostgreSQL 16 en un contenedor
  con un volcado retenido por un bloqueo durante más de un minuto, y restaurado.
  Desde la 4.7.0 cada parte de esta copia tiene su propio tiempo: 5 minutos para la conexión (su instantánea y las filas de
  ajustes), seis horas para `pg_dump`, 10 minutos para la limpieza posterior (la comprobación de que el volcado está
  completo, las filas de ajustes, la escritura en disco). `pg_dump` se detiene cuando aún queda el tiempo de la limpieza, y
  una copia fallida dice qué parte falló o agotó su tiempo (`backup stage: connection`,
  `backup stage: external command (pg_dump)` o `backup stage: cleanup`) en la respuesta de la consola y en el aviso de una
  copia programada. El archivo en sí no cambia. Todavía no se ha ejecutado contra un servidor real: compilado, y probadas las
  partes que no necesitan base de datos.
* **Dé a DENIS un esquema o una base de datos propios.** La barrera se pone solo en las tablas de DENIS, nunca en una tabla
  de otra aplicación, pero DENIS sigue dando por hecho que su esquema es suyo (cambia sus tablas en cada actualización). No
  comparta el esquema con otra aplicación. El rol de base de datos de un inquilino no tiene ningún derecho sobre la tabla de
  elección ni sobre las notas de los nodos: la función del disparador se ejecuta con el rol que migra el esquema principal.
* La nota del nodo en espera sobre un arranque rechazado (un `secrets.key` distinto) se guarda en la tabla `ha_node_notes`,
  que la barrera no cubre, porque un nodo en espera no debe escribir en las demás tablas.
* El coste es una llamada de disparador por sentencia de escritura. Medido en PostgreSQL 16.15 en un contenedor en un
  portátil ocupado: una inserción de una sola fila tardó 663 µs sin el disparador y 670 µs con él (+1,0 %); una llamada
  almacenada que inserta, actualiza y confirma tardó 2988 µs y 2969 µs (la diferencia queda por debajo del ruido del volcado
  a disco); una inserción de 50 filas tardó 1236 µs y 1233 µs. En un servidor real las cifras difieren; el disparador en sí
  añade unos pocos microsegundos por sentencia.

## Actualizar un par a la 4.7

La 4.7.0 añade el esquema V77 y sella el secreto de cliente del inicio de sesión único. El líder aplica V77 y después sella
el secreto; esa única transacción sube además el mínimo de compatibilidad, así que una base de datos con inicio de sesión
único no puede abrirse después con la 4.6.x (en PostgreSQL un programa más antiguo rechaza de todos modos cualquier número de
esquema más nuevo). Un nodo en espera no escribe nada y solo lee el secreto cuando lidera. Actualice primero el líder y
después el nodo en espera; no arranque nunca la 4.6.x en un nodo una vez que haya arrancado un nodo 4.7. Haga primero el
`pg_dump` y conserve `secrets.key`, como para la 4.4 más abajo. Una lista de amenazas puesta en su periodo de prueba sube el
mínimo de la misma forma ([Operación](operations.md#volver-atrás-de-la-v76)). La 4.7.0 sigue directamente a la 4.6.2, y la
4.6.2 sobre PostgreSQL rechaza todo esquema por encima del suyo (72), así que la forma de volver a ella es: detener los dos
nodos y restaurar el volcado hecho antes de la actualización. `denis secrets undo-v77 --database-url ...`
([Operación](operations.md#volver-atrás-de-la-v77)) solo devuelve la base de datos a V76, que la 4.6.2 sigue rechazando; ir
más allá sin el volcado significa aplicar a mano, en cada esquema, los pasos desde «Rolling back V76» hasta «Rolling back
V73».

## Actualizar un par a la 4.4

La 4.4 cambia tres cosas que un programa más antiguo no puede leer. Lea esto antes de actualizar, y actualice primero un par
de prueba.

* **El esquema de la base de datos** pasa a la versión 60 (58: la barrera de escritura; 59: la cola de entrega; 60: la
  división de una dirección de hardware). Un programa más antiguo lo rechaza («newer than this build»).
* **El formato de los secretos guardados** cambia de `enc1:` a `enc2:` en el primer arranque del líder. Esto es en un solo
  sentido: un programa más antiguo no puede leer `enc2:` (detalles y las dos formas de volver atrás:
  [Seguridad](security.md#actualizar-el-formato-de-los-secretos-44)).
* **Los inquilinos** se quedan en sus archivos SQLite hasta que usted los traslade. Nada se mueve solo.

**1. Haga primero una copia de seguridad. Esto le corresponde a usted; DENIS no lo sustituye.** La actualización también
guarda su propia copia, pero haga la suya antes de empezar:

```
PGPASSWORD="$DENIS_DATABASE_PASSWORD" pg_dump --format=custom --file=denis-before-4.4.dump "$DENIS_DATABASE_URL"
sha256sum <data directory>/secrets.key     # the same value must come out on both nodes
denis secrets key-export --to /safe/place/denis-master-key.json   # a copy of the key under a passphrase, kept apart from the dump
```

Un volcado sin el `secrets.key` correspondiente no puede devolver las credenciales guardadas, y la clave debe
guardarse aparte del volcado. Si los inquilinos viven en la base de datos, este volcado solo cubre todos los esquemas
cuando el rol de inicio de sesión es superusuario. Con un rol de inicio de sesión normal, añada `--schema=public
--schema=denis_control` y vuelque cada inquilino por separado: `pg_dump --role=denis_t_<id> --schema=t_<id>` (`-` en
el id es `_` en el rol; sin `--role`, un rol de inicio de sesión normal se rechaza).

**2. Actualice los dos nodos** (o siga su propio orden escalonado, pero no ejecute nunca la 4.3 en el segundo nodo una vez
que el primer nodo en la 4.4 haya trasladado los secretos). El primer arranque de la 4.4 en el líder aplica el esquema y,
como líder, traslada los secretos en una sola transacción (todo o nada; si no puede, arranca en el formato antiguo y la
página Estado dice por qué). `denis secrets migrate --dry-run --database-url ...` muestra antes los recuentos.

**3. Volver atrás.** Detenga primero DENIS en los **dos** nodos (abajo). Después, una de estas dos vías:

* **Restaure el volcado** junto con el `secrets.key` al que pertenece y arranque la versión anterior. Es la forma sencilla y
  cubre a la vez el esquema y los secretos. O bien
* **Deshaga los cambios sobre el terreno**, en este orden, y después arranque la versión anterior:

  ```
  denis secrets downgrade-envelope --database-url postgres://denis@db.example/denis   # enc2: back to enc1:, deletes the data key
  # schema 59 -> 58: the two statements of "Rolling back V59" in Operations
  denis db undo-v58 --database-url postgres://denis@db.example/denis                  # schema 58 -> 57
  ```

  (la contraseña en `DENIS_DATABASE_PASSWORD`; añada `--dry-run` a `downgrade-envelope` para ver antes los recuentos).
  Deshacer V59 a mano se describe en [Operación](operations.md#volver-atrás-de-la-v59): elimina los mensajes de entrega
  pendientes y nada más. `denis db undo-v58` se rechaza mientras lidera un nodo y mientras la base de datos está en la
  versión 59.

`denis db undo-v58` quita el disparador de todas las tablas, las funciones `denis_fence()` y `denis_fence_attach()`, la tabla
`ha_node_notes` y la columna `ha_leader_epoch.token`, y devuelve la versión del esquema a 57, en una sola transacción; no se
toca ningún dato. Los mismos pasos a mano:

```sql
DO $$ DECLARE t record; BEGIN
  FOR t IN SELECT tgrelid::regclass AS r FROM pg_trigger WHERE tgname = 'denis_fence' AND NOT tgisinternal
  LOOP EXECUTE format('DROP TRIGGER denis_fence ON %s', t.r); END LOOP; END $$;
DROP FUNCTION IF EXISTS public.denis_fence_attach();
DROP FUNCTION IF EXISTS public.denis_fence();
DROP TABLE IF EXISTS public.ha_node_notes;
ALTER TABLE public.ha_leader_epoch DROP COLUMN IF EXISTS token;
UPDATE schema_version SET version = 57 WHERE version = 58;
```

El siguiente arranque de la 4.4 vuelve a aplicar las versiones. Inquilinos trasladados a PostgreSQL: los archivos SQLite
nunca se cambiaron, así que volver a SQLite es «arrancar sin `--database-url`» (lo que se hizo después en PostgreSQL no está
en ellos; vea más abajo).

### Detener los dos nodos para una herramienta de línea de órdenes

Las herramientas que cambian una instalación PostgreSQL (`denis user ...`, `denis secrets ...`, `denis db undo-v58`,
`denis tenant ...`, `denis operator ...`) toman el bloqueo de líder y se rechazan mientras lidera un nodo. Detenga primero el
nodo en espera y después el líder, compruebe que ninguno responde, ejecute la herramienta y arranque de nuevo el primer nodo
y después el segundo:

```
# on each node (systemd; OpenRC: rc-service denis stop; Docker: docker stop <container>)
sudo systemctl stop denis
# check from anywhere: both must refuse the connection or time out
curl -sk --max-time 3 https://node-a:8443/api/health; curl -sk --max-time 3 https://node-b:8443/api/health
# run the tool on one node with its own --database-url and --data-dir, then:
sudo systemctl start denis     # on the node that was leader first, then on the other
```

Detrás de un balanceador de carga, la dirección compartida está caída el tiempo que va de las dos paradas al primer arranque;
planifíquelo para un momento tranquilo. Los agentes conservan sus lotes y los vuelven a enviar.

No ejecute su propio `pg_dump` de la base de datos mientras DENIS se actualiza: la actualización espera a los bloqueos
que mantiene el volcado, y el volcado puede contener el estado de media actualización. Hágalo antes o después.

## El esquema de control y los esquemas de inquilinos en PostgreSQL (4.4)

**Estado: Experimental.** Los inquilinos sobre PostgreSQL siguen siendo Experimentales hasta que se hayan medido con 10, 50 y
100 inquilinos en un clúster gestionado; todavía no existe ninguna de esas cifras. Todo lo de aquí está probado contra
PostgreSQL 16 en un contenedor, con dos procesos DENIS en una misma máquina.

**Qué cambia para una instalación.** Nada, salvo que se ejecute con `--database-url`. Con él, `denis run` guarda el almacén de
control (inquilinos, nombres de equipo de las consolas, operadores del MSP y clientes remotos, claves de vínculo) en el
esquema `denis_control` y cada inquilino en su propio esquema, todo sobre el único grupo de conexiones (`--pg-pool-size`, 8 de
forma predeterminada, de 1 a 64; no crece con el número de inquilinos), y no lee `control.db` ni `tenants/<id>.db`. Los dos
nodos de un par ejecutan entonces los mismos inquilinos: el líder carga cada inquilino, el nodo que toma el relevo los carga
de los mismos esquemas. Un inquilino cuyo esquema falte o cuyas tablas no se puedan poner al día no se carga y responde 503;
todos los demás inquilinos arrancan, y el registro nombra el motivo.

**Cómo llegar desde inquilinos en SQLite.** Detenga DENIS y ejecute después `denis tenant move-to-postgres
--database-url ...` (añada primero `--dry-run`: lee, informa de tablas, filas y problemas, y no cambia nada). Copia
`control.db` en el esquema de control y cada `tenants/<id>.db` en el esquema del inquilino (primero creado y migrado,
después rellenado), una transacción por tabla, y vuelve a comprobar cada tabla: recuento de filas y una suma de
comprobación de todos sus valores en los dos lados. Los secretos se quedan sellados exactamente como están guardados y
no se imprime ningún valor. Los archivos SQLite solo se leen. La orden se puede volver a ejecutar tras una
interrupción y continúa con las tablas sin terminar; hasta que termina, `denis run` no carga ese inquilino
(`tenant_move_unfinished`, 4.10.1); un inquilino que ya tenga datos propios en PostgreSQL no se sobrescribe salvo que
añada `--replace-target` (que destruye esos datos). `default` no se traslada: es la base de datos propia de la
instalación (`public`) y esta orden no la toca.

* **`control.db` sigue siendo la fuente hasta que la copia esté verificada.** `denis run --database-url` se niega a arrancar
  mientras un `control.db` del directorio de datos contenga inquilinos, cuentas de operador, clientes remotos o claves de MSP
  que todavía no estén en la base de datos, e indica la orden que hay que ejecutar. Tras el traslado, conserve los archivos un
  tiempo; una vez que dependa de PostgreSQL, cambie el nombre de `control.db` (por ejemplo, `control.db.moved`) para que no se
  confunda con el vigente.
* **Vuelta atrás.** Los archivos SQLite nunca se cambiaron: detenga DENIS, arránquelo sin `--database-url` y
  funcionará con ellos como antes (lo que se haya hecho después en PostgreSQL no está en ellos). Para eliminar lo
  copiado: `denis tenant delete <id> --yes --leave-actions-in-force --database-url ...` elimina el esquema y el rol de
  un inquilino (las acciones copiadas pertenecen al lado SQLite, que las libera); `DROP SCHEMA denis_control CASCADE`
  elimina el esquema de control. `denis tenant move-to-postgres --replace-target` copia de nuevo desde cero.
* **Las herramientas de línea de órdenes necesitan DENIS detenido en los dos nodos** cuando se da `--database-url`
  (`denis tenant add | delete | list | suspend | resume | limit | set-hosts`, `denis operator ...`, `denis secrets
  ...`): toman el bloqueo de líder y escriben con la barrera de líder desactivada, como hace `denis user`, y se
  rechazan mientras lidera un nodo. En una instalación SQLite, `denis tenant suspend` llega a un DENIS en marcha en
  pocos segundos; en una instalación PostgreSQL necesita la parada en esta versión. `denis msp` y `denis msp-link`
  todavía no funcionan en una instalación PostgreSQL y lo dicen. `denis tenant export` e `import` funcionan con
  inquilinos SQLite; para un inquilino en PostgreSQL use `pg_dump --role=denis_t_<id> -n t_<id>`.
* **Qué se queda en el disco de cada nodo.** Los archivos de fondo de los inquilinos (las copias de seguridad que
  suben sus agentes, en `<data dir>/tenants/<id>/`) son archivos, no filas: tras una conmutación, el nuevo líder no
  tiene los del líder antiguo. Copie usted mismo esa carpeta a otro lugar.
* **Crear un inquilino** (`denis tenant add <id> --name ... --database-url ...`) crea su esquema y su rol y crea sus tablas de
  inmediato. Un rol de inicio de sesión sin `CREATEROLE` se rechaza antes de registrar nada, con la orden exacta
  `ALTER ROLE ... CREATEROLE` que hay que ejecutar una vez como superusuario. Un rol de inicio de sesión superusuario
  funciona, y la orden avisa de que entonces los inquilinos se mantienen separados solo por el cambio de esquema que hace el
  programa.

**El esquema de control `denis_control`.** Los mismos datos que `control.db` (los inquilinos y los nombres de equipo de sus
consolas, los operadores del MSP con sus pertenencias, sesiones, segundos factores, códigos de traspaso, clientes remotos,
claves de firma de vínculos y ajustes del MSP), guardados en el esquema `denis_control` de la base de datos de la instalación,
de modo que los dos nodos de un par ven los mismos inquilinos y operadores. Tiene su propia serie pequeña de versiones (`C1`,
`C2`, ...), aparte de la versión de esquema de las tablas de datos. Cada tabla tiene la barrera de escritura de la sección
anterior: un nodo que ya no es el líder no puede escribirla.

* Para quitarlo: `DROP SCHEMA denis_control CASCADE;` elimina el esquema por completo y no toca nada más. El `control.db`
  local sigue siendo la fuente de verdad hasta que se haya hecho y comprobado una copia a PostgreSQL; consérvelo.
* Los valores sellados que contiene (los secretos de autenticador de los operadores, las claves de vínculo del MSP) siguen
  sellados con la clave secreta de la instalación, nunca en texto sin cifrar. Tras un cambio de clave, las dos tablas se
  reescriben para que los valores sustituidos no se queden en los archivos de las tablas.
* Antes de actualizar, haga la copia de seguridad que pide la sección anterior; el esquema nuevo se crea en el siguiente
  arranque.

**Un esquema y un rol por inquilino.** Un inquilino `acme` vive en el esquema `t_acme`, que pertenece al rol de base de datos
`denis_t_acme`. `default` se queda en `public` (no se mueve nada). El programa llega a todos los inquilinos a través del mismo
pequeño conjunto de conexiones a la base de datos (8 de forma predeterminada, compartidas por todos los inquilinos, así que el
número de conexiones no crece con el número de inquilinos). Antes de cada tarea, la conexión cambia al esquema y al rol del
inquilino; la ruta de búsqueda de una conexión de inquilino lista solo su propio esquema, así que una tabla que falta es un
error y nunca recae en la tabla de otro inquilino, y las sentencias en caché de una conexión se descartan en cada cambio.

* El usuario de base de datos de `--database-url` debe ser un **rol corriente con `CREATEROLE`** (no un superusuario). No es
  propietario de nada en los esquemas de los inquilinos y es miembro de los roles de inquilino sin usar sus derechos salvo que
  cambie a ellos (PostgreSQL 16: `WITH INHERIT FALSE`). Una sesión que olvide cambiar, o que cambie a otro inquilino, es
  entonces rechazada por la base de datos («permission denied»). En PostgreSQL anterior a la 16, el usuario debe ser
  `NOINHERIT` (`ALTER ROLE denis NOINHERIT`); si no lo es, crear un inquilino se rechaza con esa orden exacta. Un superusuario
  ignora todo esto: funciona, pero los inquilinos se mantienen separados solo por el cambio que hace el programa, y el
  programa lo dice.
* Un rol pertenece a todo el **servidor** PostgreSQL, no a una base de datos. Dos bases de datos de DENIS en un mismo
  servidor (una de pruebas y una de producción, por ejemplo) que tienen un inquilino con el mismo id comparten su rol:
  al crear el segundo se dice, y eliminar un inquilino borra su esquema y conserva el rol mientras la otra base de
  datos lo siga usando (4.10.1). Use un servidor propio para una instalación de pruebas, u otros id de inquilino.
* Si el usuario de base de datos no puede crear roles (algunos servicios gestionados), crear un inquilino se rechaza con un
  mensaje claro. No hay un modo más débil que lo haga de todas formas.
* Cada esquema de inquilino tiene su propia copia de las tablas de datos y su propio `schema_version`, y la barrera de
  escritura en cada tabla. El esquema principal (`public`) debe estar antes en la versión de esquema 58 o posterior: la
  función de la barrera, la tabla de elección y las notas del nodo en espera existen una sola vez, allí.
* Copias de seguridad: la copia de un inquilino es un `pg_dump --role=denis_t_acme --schema=t_acme`. La copia que
  DENIS hace antes de una actualización contiene `public` y el esquema de control `denis_control`; cada esquema de
  inquilino `t_<id>` propiedad de su rol `denis_t_<id>` es un archivo propio en la carpeta `<copy>.tenants` junto a
  ella (4.10.1; antes estaban en la propia copia, lo que necesita un superusuario). Los archivos se hacen uno tras
  otro, así que entre dos inquilinos puede haber unos minutos de diferencia; cada uno es coherente en sí mismo. Cómo
  restaurarlos: [Actualizaciones](updates.md). Los esquemas de otra aplicación en la misma base de datos no están en
  ella. Quitar un inquilino elimina su esquema y su rol para siempre (las copias hechas antes conservan sus datos).
* PgBouncer en modo transacción no funciona con DENIS (bloqueos de sesión y ajustes de sesión); use agrupación por sesión o
  una conexión directa.
* Las cifras para muchos inquilinos (10, 50, 100) no se han medido y no se promete ninguna.

<!-- source-sha256: c60a996d0fd441af05706df7640dde7f079059b7ba3cfe196ca52f6ae205faa3 -->
