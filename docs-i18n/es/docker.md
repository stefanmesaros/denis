# Docker

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/docker.md).*

Dos formas independientes de usar la imagen: elija una, no ejecute ambas contra el mismo volumen de datos.
Todo lo que sigue se compiló y ejecutó de verdad (un `colima`/Docker Engine real en local, no se dio por supuesto que
funcionara), incluida la detección y corrección de tres errores reales que solo aparecieron al hacerlo. Lo que sigue
siendo realmente no verificado se señala de forma explícita, del mismo modo que en el resto de la documentación de este
proyecto.

## Probarlo: la demostración incluida, sin captura real

```bash
docker compose up demo
```

Carga en el primer arranque los datos de demostración incluidos (una empresa ficticia, 42 dispositivos, 17 alertas) en un
volumen con nombre y sirve después la consola en <http://localhost:8080>. La contraseña de administrador de un solo uso se
escribe en `/data/first-admin-password` dentro del contenedor, legible solo para el usuario del contenedor (los registros
solo dicen dónde está): `docker compose exec demo cat /data/first-admin-password`. Debe cambiarse en el primer inicio de
sesión, y entonces se elimina el archivo. Lo mismo vale para el servicio `denis` de más abajo
(`docker compose exec denis cat /data/first-admin-password`). A diferencia de la instalación directa
`./denis demo && ./denis serve --insecure-no-auth` del README del proyecto, aquí se exige un inicio de sesión real:
`--insecure-no-auth` solo funciona cuando la consola escucha en una dirección de bucle local, y un contenedor accesible a
través de un puerto publicado no lo es. Reiniciar el contenedor no recarga ni borra los datos (el punto de entrada solo
carga la demostración la primera vez que el volumen está vacío): elimine el volumen `denis-demo-data` para empezar de
nuevo.

La demostración se publica solo en este equipo (`127.0.0.1:8080`), porque habla HTTP sin cifrar. Para abrirla desde
otro equipo, use un túnel SSH o cambie la línea del puerto en `docker-compose.yml` en una red de confianza. Un primer
arranque que se interrumpió mientras se cargaban los datos de demostración vuelve a empezar la carga (4.10.1).

Este camino no necesita ningún modo de red especial ni capacidades de Linux: red puente corriente, no se toca nada de
una red real.

## Supervisar una red real

```bash
DENIS_LISTEN=0.0.0.0:8443 docker compose up -d denis
```

El servicio pasa al contenedor `DENIS_LISTEN` (predeterminado `0.0.0.0:8443`) y `DENIS_NO_TLS` (predeterminado vacío,
así que HTTPS con el certificado incluido). Use `DENIS_LISTEN=127.0.0.1:8443` para que la consola sea solo local, o
`DENIS_NO_TLS=true` detrás de un proxy inverso. Con un `docker run` simple se aplican los valores predeterminados de
la propia imagen: HTTP sin cifrar en todas las direcciones. Ponga también `DENIS_NO_TLS=` (vacío) siempre que el
contenedor use la red del host, o las contraseñas cruzarán su red sin cifrar: `docker run --network host -e
DENIS_NO_TLS= -e DENIS_LISTEN=0.0.0.0:8443 …`.

**Solo x86-64.** La imagen publicada (`ghcr.io/stefanmesaros/denis`) está compilada para x86-64 (amd64). En una
máquina ARM64 (una Raspberry Pi, un Mac con chip de Apple) use el
[instalador](deployment.md#instalación-en-un-servidor-linux-un-servicio-permanente), que tiene programas ARM64, o [compile
usted mismo la imagen](#compilarlo-usted-mismo) en esa máquina.

**Comprobar la imagen (4.10.1).** Desde la 4.10.1, cada imagen publicada la firma el workflow que compila la versión,
con [cosign](https://docs.sigstore.dev/) y sin clave almacenada. Con cosign 3:

```bash
cosign verify \
  --certificate-identity https://github.com/stefanmesaros/denis-src/.github/workflows/release.yml@refs/tags/v4.10.1 \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/stefanmesaros/denis:4.10.1
```

Termina con un error cuando la imagen no está firmada o la firmó otra cosa. Ponga su versión en los dos sitios. Para
`latest`, indique en la identidad la versión que espera: la comprobación falla cuando `latest` es otra. `denis-src` es
el repositorio de código (privado) cuyo workflow de publicación firma; la firma queda registrada en el registro
público de Sigstore. Una etiqueta se puede mover más tarde; para estar seguro de lo que arranca, compruebe y arranque
el digest que imprime `docker pull` (`ghcr.io/stefanmesaros/denis@sha256:…`) en lugar de la etiqueta. Es un ancla de
confianza distinta de la de los programas descargados: Sigstore y GitHub responden del workflow, no la clave de
publicación de DENIS. Las imágenes anteriores a la 4.10.1 no están firmadas.

El servicio vuelve a arrancar solo tras un fallo y tras un reinicio del host (`restart: unless-stopped`); `docker
compose stop denis` lo mantiene detenido.

Este es el que exige compromisos reales, expuestos aquí en lugar de ocultos en una opción:

* **`network_mode: host`**: la red puente propia de un contenedor es un espacio de nombres de red distinto del del
  anfitrión: la captura solo vería la interfaz virtual del propio contenedor, nunca la LAN que un recolector real tiene
  que observar. La red de anfitrión comparte la pila de red del anfitrión, así que el contenedor ve directamente las
  interfaces reales del anfitrión (y se puede llegar a él por ellas): sin asignación de puertos y también sin aislamiento
  de red respecto del anfitrión. Es la forma habitual de ejecutar herramientas de supervisión de red en Docker; sigue
  siendo una reducción real del aislamiento, no un valor predeterminado que tomar a la ligera.
* **`cap_add: [NET_RAW, NET_ADMIN]`, `user: root`**: las mismas dos capacidades que `packaging/denis.service` concede a
  un usuario `denis` dedicado y sin privilegios en una instalación directa en Linux mediante `AmbientCapabilities`.
  Primero se probó una capacidad de **archivo** de Linux (`setcap`), para que el contenedor no fuera root del mismo
  modo: no funciona: una capacidad de archivo solo puede conceder lo que el *conjunto delimitador* de capacidades del
  propio contenedor ya tiene, y el conjunto delimitador predeterminado de Docker excluye ambas. Se confirmó ejecutándolo
  de verdad: `denis --version` falló con «Operation not permitted» dentro de un contenedor que tenía la capacidad de
  archivo establecida pero ninguna de las dos añadida a nivel de Docker. Así que el contenedor se ejecuta como root con
  el conjunto de capacidades predeterminado de Docker más `NET_ADMIN`. Se probó a retirar todas las demás capacidades
  (`cap_drop: [ALL]`) y eso rompió la escritura en el volumen de datos (root pierde `CAP_DAC_OVERRIDE`), así que no se
  usa; esto está menos acotado que una instalación directa.
* Con la red de anfitrión, la detección automática (la interfaz que tiene la ruta predeterminada) funciona igual que en
  una instalación directa: no se necesita `--iface` de forma predeterminada. Para supervisar una interfaz concreta, o
  añadir un `--mirror-iface` para un puerto SPAN/espejo, sustituya la orden en `docker-compose.yml`, por ejemplo
  `command: ["run", "--iface", "eth0"]`.

**Qué está verificado aquí y qué no.** La imagen se compila, arranca, enlaza su puerto y sirve la consola con datos de
demostración reales a través de un inicio de sesión real: todo confirmado haciéndolo de verdad. **La captura real de
paquetes desde dentro de este contenedor, en una red real, no se ha verificado**: la topología de red de esta máquina de
desarrollo no sirve de sustituto, la misma laguna reconocida que en la compilación para Windows ([Inicio
rápido](quickstart.md)).

## Datos o copias de seguridad en otro disco

Desde la 4.10.0 DENIS puede guardar sus copias de seguridad o (experimental) sus datos en un segundo disco
([Operaciones](operations.md#conservar-los-datos-en-otro-disco-denis-storage-4100-experimental)). Un contenedor necesita
ese disco como segundo volumen; `/data` se queda, con la clave y el archivo que dice dónde están los datos. Aquí no se usa
el instalador. En el anfitrión, con el disco montado en `/mnt/disk2`:

```bash
sudo install -d -o root -g root -m 700 /mnt/disk2/denis   # the user of the container: root for the "denis" service
```

En `docker-compose.yml`, quite el `#` delante del segundo volumen del servicio `denis` (con `docker run`:
`--mount type=bind,source=/mnt/disk2/denis,target=/data2`) y después:

```bash
docker compose up -d denis
docker compose exec denis denis storage backups --to /data2 --db /data/denis.db    # new backups go to the disk

docker compose stop denis                                                       # the data: DENIS must be stopped
docker compose run --rm denis storage move --to /data2 --db /data/denis.db
docker compose up -d denis
```

* La carpeta debe pertenecer al usuario con el que se ejecuta el contenedor, con modo 700. Es root para el servicio
  `denis`; para un contenedor sin `user: root` es el usuario `denis` de la imagen (`docker compose exec demo id` muestra
  su número).
* Use un montaje enlazado (bind mount) de una carpeta del otro disco, no un volumen con nombre: un volumen con nombre está
  en el disco de Docker, el mismo que `/data`, y se rechaza (`storage_same_disk`).
* `--mount`, y `create_host_path: false` en Compose, hacen que Docker rechace una carpeta que no existe. La forma corta
  `-v` crearía una vacía en el disco del sistema cuando el otro disco no está montado. DENIS también rechaza una carpeta
  así (`storage_not_mounted`).
* Un contenedor no ve un disco que se montó en el anfitrión después de que arrancara: reinicie el contenedor.

**No verificado:** esto todavía no se ha ejecutado en un contenedor; las órdenes se deducen del punto de entrada y de las
comprobaciones de `denis storage`.

## Ejecutar un agente remoto

Un agente observa la red de la máquina en la que se ejecuta e informa a un maestro (consulte
[Varios sitios](deployment.md#varios-sitios-agentes)). En el maestro, *Sitios → Añadir agente* crea el token y muestra
esta orden con todo rellenado, incluido el certificado de la CA del maestro. A mano:

```bash
docker run -d --name denis-agent --restart unless-stopped --no-healthcheck \
  --network host --user root --cap-add NET_RAW --cap-add NET_ADMIN \
  -v denis-agent-data:/data \
  -e DENIS_MASTER=https://MASTER:8081 \
  -e DENIS_AGENT_TOKEN=dat_... \
  -e DENIS_AGENT_ID=branch-1 -e DENIS_AGENT_NAME="Branch office" -e DENIS_AGENT_SITE=Branch \
  -e DENIS_FLOWS=true \
  -e DENIS_MASTER_CA_PEM="$(cat ca.pem)" \
  ghcr.io/stefanmesaros/denis:latest agent
```

O con Compose, desde una copia de trabajo de este repositorio (compila la imagen en local):

```bash
DENIS_MASTER=https://MASTER:8081 DENIS_AGENT_TOKEN=dat_... DENIS_AGENT_ID=branch-1 \
DENIS_MASTER_CA_PEM="$(cat ca.pem)" docker compose up -d agent
```

Qué necesita y por qué:

* **`--network host`**: el mismo motivo que para un recolector, arriba. En una red puente el agente solo vería la
  interfaz virtual del propio contenedor, no la LAN. Esto elimina el aislamiento de red entre el contenedor y el
  anfitrión.
* **`--user root` con `NET_RAW` y `NET_ADMIN`**: captura de paquetes y modo promiscuo, como para el recolector (la imagen
  se ejecuta de forma predeterminada como un usuario sin privilegios, que no puede usarlos en un contenedor).
* **`--no-healthcheck`**: la comprobación de estado de la imagen sondea el puerto de la consola, y un agente no sirve
  ninguno.
* **HTTPS saliente hacia el maestro** en su puerto de agentes es la única conexión necesaria; el agente no abre ningún
  puerto.
* **`-v denis-agent-data:/data`** conserva la pequeña base de datos del agente (`/data/agent.db`) entre sustituciones del
  contenedor. Sin él, un contenedor actualizado arranca con una vacía.
* **`DENIS_MASTER_CA_PEM`** es el certificado de la CA como texto (*Ajustes → Inicio de sesión y seguridad → Certificado
  HTTPS → Copiar para --master-ca-pem*). Omítalo cuando el maestro use un certificado de confianza pública.
* El token está en el entorno del contenedor, así que aparece en `docker inspect` para cualquiera que pueda usar Docker en
  esa máquina. Revóquelo en el maestro (Sitios) cuando retire el agente.
* Actualice un agente en un contenedor sustituyendo el contenedor por una imagen más nueva (`docker pull` y de nuevo la
  orden); no confíe en el botón *Actualización* del maestro para ello.

**No verificado:** este modo de agente de la imagen (punto de entrada `agent`, los ajustes a partir de las variables
`DENIS_*`, el servicio de Compose) todavía no se ha compilado ni arrancado contra un maestro real, ni tampoco la captura
de paquetes ni el acceso a un maestro desde dentro de un contenedor en una red real. Trátelo como no probado hasta que
haya visto aparecer el agente en *Sitios* en su propia instalación, la misma laguna reconocida que se indicó arriba para
el recolector.

## Errores reales encontrados al compilar y ejecutar esto de verdad (no por inspección)

* Una línea de `.dockerignore` pensada para excluir artefactos de ejecución (`data/`) excluía también
  `data/vulndata.json`, un archivo de *código fuente* necesario (incorporado al binario con `include_str!`): la
  compilación fallaba sin más hasta que se acotó la regla.
* `Serve.listen` (usado por el servicio `demo`) no tenía el vínculo `env = "DENIS_LISTEN"`, a diferencia de `Run.listen`:
  establecer la variable de entorno no hacía nada en silencio, y la consola seguía escuchando en `127.0.0.1` dentro del
  contenedor, inaccesible a través del puerto publicado. Se corrigió en `src/main.rs` para seguir la convención que ya
  tenía `Run`.
* `DENIS_NO_TLS=1` no era un valor válido: `denis run` se negó a arrancar hasta que el Dockerfile usó `true`. Desde la 4.10.1 todo
  ajuste de activado o desactivado admite `true`, `1`, `yes` u `on`, y `false`, `0`, `no`, `off` o nada.

Ninguno de estos se habría detectado leyendo el Dockerfile; los tres solo aparecieron al compilar de verdad la imagen y
arrancar un contenedor a partir de ella.

## Variables de entorno

Aquí funciona cualquier opción de `denis run`/`denis serve` que tenga un vínculo `env = "DENIS_..."` (consulte la nota de
`docs/deployment.md` sobre el archivo de entorno de `install.sh` para la misma convención). La propia imagen establece
dos, que se pueden sustituir:

| Variable | Valor en la imagen | Significado |
|---|---|---|
| `DENIS_NO_TLS` | `true` | HTTP sin cifrar en lugar del HTTPS incluido (un certificado autofirmado generado por el contenedor suele dar más molestias de lo que vale detrás de un proxy inverso). Anúlela (`environment: {DENIS_NO_TLS: ""}`) para tener el mismo HTTPS que una instalación directa. Solo afecta al servicio `denis` (captura): `serve` (el servicio `demo`) no usa TLS en ningún caso. |
| `DENIS_LISTEN` | `0.0.0.0:8080` | La dirección en la que escucha DENIS dentro del contenedor. Para el servicio `demo`, cambie el puerto *publicado* en `docker-compose.yml` en lugar de esta; para `denis` (red de anfitrión, sin asignación de puertos), este es el puerto real por el que se llega a él. |
| `DENIS_DB` | `/data/denis.db` | Dónde indica el script de punto de entrada a DENIS que guarde su base de datos: coincide con el montaje del volumen, no hay motivo para cambiarlo. |

## Compilarlo usted mismo

```bash
docker build -t denis:local .
```

En varias etapas, usando [`cargo-chef`](https://github.com/LukeMathWalker/cargo-chef) para que un cambio en el código
propio de DENIS no obligue a recompilar desde cero todo su árbol de dependencias cada vez: solo la primera compilación (o
un cambio en `Cargo.lock`) paga ese coste.

<!-- source-sha256: 5bc392d36ef889ab056520dba92cc648cd1e0cd2e66a2c00524307c01a53e919 -->
