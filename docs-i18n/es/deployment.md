# Implementación y administración

*Traducción automática, no revisada por un hablante nativo; prevalece la [página en inglés](../../docs/deployment.md).*

## Puertos y procesos

| Finalidad | Predeterminado | Notas |
|---|---|---|
| Interfaz web + API | `127.0.0.1:8080` | HTTPS (certificado creado por DENIS), requiere iniciar sesión; solo esta máquina. `--listen` / `DENIS_LISTEN` lo cambia |
| Ingesta de agentes | *desactivada* | se activa con `--ingest-listen 0.0.0.0:8081`; tokens de portador por agente |
| Receptor de contabilidad RADIUS (4.6.0, Experimental) | *desactivado* | un puerto UDP que solo recibe registros de contabilidad (1813 es el puerto que nombra el estándar); se configura en *Red → Inicios de sesión → Configuración*, sin dirección predeterminada, su cortafuegos debe dejar que los dispositivos de acceso lleguen a él: [Contabilidad RADIUS](radius-accounting.md) |

DENIS es un solo binario. `denis run` es el sistema completo para una red (recolector, detección, interfaz). Añada procesos
`denis agent` para sitios adicionales.

## La primera pantalla: la Guía de configuración

En una instalación nueva, la primera entrada del menú de un administrador es la **Guía de configuración** (`#start`). Desde la
4.6.0 es una sola página: el inicio rápido de la 4.4 y la lista de comprobación de la guía de configuración están unidos.
Pregunta de dónde obtiene DENIS su red y después muestra una lista de comprobación y un primer vistazo. Las direcciones
antiguas (`#setup`, `#setup-guide`, `#quickstart`) abren la misma página. Consulte
[Inicio rápido](quickstart.md#2a-la-guía-de-configuración-su-primer-vistazo-a-la-red).

## Instalación en un servidor Linux (un servicio permanente)

No necesita un compilador. El instalador descarga el programa de la versión publicada en GitHub, **comprueba su firma y su suma
de comprobación**, lo configura como servicio (systemd, u OpenRC en Alpine) y le dice dónde abrirlo.

**Sistemas admitidos:** Linux en x86-64 y ARM64, con **systemd** (Ubuntu, Debian, Raspberry Pi OS, la familia RHEL, Fedora,
Arch, ...) u **OpenRC** (Alpine). Existen dos compilaciones del programa y el instalador elige una:

* Debian, Ubuntu y Raspberry Pi OS reciben la compilación habitual (`denis-*-unknown-linux-gnu`). Usa la libpcap del sistema
  (`libpcap.so.0.8`), que el instalador añade con `apt-get` cuando falta.
* Alpine y cualquier otro Linux reciben la **compilación estática** (`denis-*-unknown-linux-musl`, desde la 4.1.1): libpcap y la
  biblioteca de C van incluidas, así que no se instala nada más y funciona sea cual sea la libpcap que tenga el sistema (o
  ninguna). `--static` la toma también en Debian o Ubuntu.
* La **alta disponibilidad** (un segundo nodo sobre una base de datos PostgreSQL compartida) necesita la compilación
  PostgreSQL: desde la 4.2.1 se adjunta a cada versión una compilación PostgreSQL ya hecha
  (`denis-pg-x86_64-unknown-linux-musl`, `denis-pg-aarch64-unknown-linux-musl`): estática, firmada como las demás, así que no hay
  que compilar nada. `sudo bash install.sh --postgres` la instala, y se actualiza sola a la compilación PostgreSQL de cada versión
  nueva. `denis --version` termina en `(postgresql)` cuando es esa compilación. Consulte
  [Alta disponibilidad](high-availability.md).

En un sistema sin systemd ni OpenRC el instalador se detiene y sugiere `--no-service` (más abajo).

Una sola línea, como usuario que puede usar sudo (como root, omita la primera palabra):

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
```

Va diciendo lo que hace («downloading the installer», «verifying the signature of the release», «OK, the installer of
release 4.10.1 is signed with the DENIS release key», «installing») y se detiene con una frase en el primer paso que falla,
antes de ejecutar o cambiar nada.

**Qué comprueba (4.10.1).** Descarga `install.sh`, `SHA256SUMS` y `SHA256SUMS.sig` de la versión en una carpeta privada que
se elimina después. La firma Ed25519 de la lista debe estar hecha con una clave de publicación de DENIS, y `install.sh` debe
tener el SHA-256 que da la lista. Las claves están escritas en la propia orden (las dos palabras largas después de `for k in`:
la clave principal y la [clave de reserva](updates.md#las-dos-claves-de-publicación)), así que nada de lo que se descarga puede
traer su propia clave: un archivo cambiado en GitHub se rechaza. En lo que usted confía es en el lugar de donde copia la
orden: esta página, o su consola de DENIS, cuyo programa lleva las mismas claves. El instalador comprueba después el programa
del mismo modo. Una orden que genera la consola además nombra su versión y rechaza la lista firmada de otra. Esta toma la
versión más reciente y dice cuál obtuvo: que GitHub ofrezca la más reciente no lo prueba la firma.

Necesita `bash`, `curl` y **OpenSSL 3** (Ubuntu 22.04, Debian 12, RHEL 9 o posterior). Con un OpenSSL anterior se detiene con
«the signature is wrong, or OpenSSL 3 is missing here to check it»: descargue `install.sh`, `SHA256SUMS` y `SHA256SUMS.sig` en
otra máquina, compruébelos allí como se indica más abajo, copie `install.sh` y ejecute
`sudo bash install.sh --no-signature-check` (el programa se comprueba entonces solo por su SHA-256). Las opciones del instalador
van al final de la línea, después de `denis-install`: `... denis-install --postgres`.

**Alpine:** el instalador es un script de bash y descarga con curl, así que añádalos primero y ejecute la línea anterior como
root sin `sudo`:

```sh
apk add bash curl openssl
```

Escribe `/etc/init.d/denis` (supervisado por `supervise-daemon` de OpenRC, iniciado en el arranque en el nivel de ejecución
`default`), registra en `/var/log/denis/denis.log` y da al proceso del usuario `denis` las dos capacidades de captura mediante
OpenRC (`capabilities=`, OpenRC 0.45 o posterior, para que la consola siga pudiendo actualizar el programa). En un OpenRC
anterior da en su lugar las capacidades al archivo del programa con `setcap` (instalando `libcap-setcap` si hace falta); las
actualizaciones pasan entonces por el instalador, porque la consola no sustituye un archivo que lleva capacidades, y solo root y
el usuario `denis` pueden ejecutar ese archivo (4.10.1), porque da sus capacidades a quien lo inicie. Gestiónelo con
`rc-service denis status|restart|stop`.

Los archivos de registro en Alpine no se limitan solos. El instalador escribe para ellos `/etc/logrotate.d/denis` (4.10.1:
semanalmente o a partir de 50 MB, se conservan cuatro archivos antiguos); surte efecto cuando logrotate está instalado:
`apk add logrotate`.

**El usuario `denis`.** El servicio se ejecuta como un usuario de sistema con ese nombre. Cuando ya hay una cuenta de una persona
llamada `denis` (un número de usuario a partir de 1000 y un shell de inicio de sesión), una primera instalación se detiene y no
cambia nada (4.10.1): de lo contrario el servicio compartiría su base de datos y su clave con esa persona. Una instalación que ya
funciona así se sigue actualizando, y `--uninstall --purge` deja la cuenta como está.

**Compruebe el instalador a mano, y léalo antes de ejecutarlo** (las versiones desde la 4.1.1 incluyen `install.sh` en el
`SHA256SUMS` firmado). La línea de arriba hace la misma comprobación. En bash, con las dos claves de publicación de
`src/update_key.rs` (las mismas claves que lleva el instalador; una firma de cualquiera de ellas es válida):

```bash
V=vX.Y.Z; B=https://github.com/stefanmesaros/denis/releases/download/$V
curl -fLO $B/install.sh -O $B/SHA256SUMS -O $B/SHA256SUMS.sig
hex2bin() { printf '%b' "$(printf '%s' "$1" | sed 's/../\\x&/g')"; }
hex2bin "$(tr -d ' \n\r' < SHA256SUMS.sig)" > SHA256SUMS.bin
for k in abe75462c8adfb1d4c5aa39d25e44377d00c77442f423c2f01cd51fec40e938e 2778fa3e700058bd21911695e26d09600c827c90075c6c3ede96a77b120ebafc; do
  hex2bin 302a300506032b6570032100$k > denis-release.der
  openssl pkeyutl -verify -pubin -inkey denis-release.der -keyform DER -rawin -in SHA256SUMS -sigfile SHA256SUMS.bin
done                       # one of the two must say: Signature Verified Successfully
sha256sum -c --ignore-missing SHA256SUMS   # must say: install.sh: OK
less install.sh            # it runs as root
sudo bash install.sh
```

Lo que ve al final (ejemplo):

```
==> Signature OK (signed with the DENIS release key)
==> Checksum OK
==> DENIS 2.51.0 is running
    Open   https://192.168.1.20:8443
    Sign in as   admin   with the one-time password below (you must change it at first sign-in):
      xxxxxxxxxxxxxxxxxxxx
    (kept in /var/lib/denis/first-admin-password, readable by denis and root only, until you change it)
```

Abra la dirección en un navegador. Avisa una vez sobre el certificado (DENIS creó el suyo; consulte
[HTTPS](#acceder-a-la-interfaz-de-forma-segura-https-está-activado-de-forma-predeterminada) para confiar en él o sustituirlo), después inicie sesión como `admin`
con la contraseña de un solo uso y elija la suya. El instalador lee la contraseña de `/var/lib/denis/first-admin-password`, un
archivo que solo pueden leer el usuario `denis` y root (modo 0600); DENIS nunca la escribe en el diario ni en un registro. El
archivo se elimina cuando cambia la contraseña (un archivo cuya contraseña ya no funciona también se elimina en el siguiente
arranque). ¿La ha perdido? `sudo -u denis denis user reset admin --db /var/lib/denis/denis.db`.

**Qué cambia el instalador**, y nada más: el programa en `/usr/local/lib/denis/denis` (propiedad del usuario `denis`, para que
pueda actualizarse solo más tarde; consulte *Actualizar* más abajo) con la orden `/usr/local/bin/denis` (desde la 4.10.1 un
enlace al pequeño script `/usr/local/libexec/denis-command`, que pertenece a root y ejecuta el programa como el usuario `denis`
cuando lo llama root: ese usuario puede sustituir el programa, así que root nunca lo ejecuta, y en un terminal recibe uno propio; como root use esta orden y no `sudo -u denis`, que comparte el terminal de root con el programa donde sudo no tiene `use_pty`; un archivo que usted nombre debe
ser uno que ese usuario pueda leer o escribir),
el usuario del sistema `denis`, el servicio `/etc/systemd/system/denis.service`, `/etc/denis/env` (sus ajustes) y
`/var/lib/denis` (los datos). Desde la versión 4.8.0, con systemd, pone además en el disco el asistente del equipo,
**desactivado** (una copia del programa propiedad de root en `/usr/local/libexec/denis/` y las unidades
`denis-host-helper.socket` y `.service`, ninguna habilitada ni iniciada, y la unidad de arranque de la vuelta atrás de un cambio
de dirección, `denis-host-helper-revert.service`, también desactivada; consulte [Cuidar del equipo](host-care.md)).
No toca los cortafuegos ni otros servicios, y nunca se apodera de un puerto en uso.

**Puertos.** La consola escucha en el **8443** en todas las direcciones, o en el siguiente puerto libre si está ocupado (el
8080, el puerto «habitual», suele usarlo otra cosa, así que DENIS no empieza ahí en un servidor). Elija usted con `--port 9000`.
`--local-only` escucha solo en `127.0.0.1` (desde el 8080 hacia arriba), para usarlo a través de un túnel SSH:
`ssh -L 8443:localhost:8443 you@server` y luego `https://localhost:8443`. Si elige un puerto ya en uso, el instalador se detiene
antes de cambiar nada y lo dice. Si hay un cortafuegos activo (`ufw`), el instalador le dice la única orden que abre el puerto;
no la ejecuta.

| Opción | Significado |
|---|---|
| `--version v2.51.0` | instalar esa versión en lugar de la más reciente |
| `--port N` | puerto de la consola |
| `--local-only` | escuchar solo en esta máquina |
| `--name NAME` | otro nombre o dirección que debe cubrir el certificado (repetible); la dirección y el nombre de la máquina se añaden automáticamente |
| `--dry-run` | descargar y verificar, sin cambiar nada (no necesita root): una forma segura de probarlo |
| `--no-service` | instalar el programa, el usuario `denis`, `/etc/denis/env` y la carpeta de datos, pero sin servicio (consulte más abajo) |
| `--static` | tomar la compilación estática incluso en Debian o Ubuntu |
| `--postgres` | tomar la compilación PostgreSQL (`denis-pg-*`, estática; versión 4.2.1 o posterior; solo maestro), para [alta disponibilidad](high-availability.md). Obligatoria al volver a ejecutar el instalador en una instalación PostgreSQL (también para pasar una compilada a mano desde la 4.2.0 o anterior: no use para eso el botón Actualizar de la consola). Conserve la dirección de la base de datos en `/etc/denis/env` (`DENIS_DATABASE_URL`), no en el archivo de servicio, que el instalador reescribe. Las actualizaciones necesitan `pg_dump` (el cliente PostgreSQL de la versión de su servidor) |
| `--standard` | tomar la compilación estándar aunque haya instalada una compilación PostgreSQL (rechaza `--database-url`) |
| `--no-signature-check` | comprobar solo el SHA-256, para un sistema cuyo `openssl` sea demasiado antiguo para Ed25519 |
| `--uninstall` | detener y eliminar el programa y el servicio (y las unidades y la copia del asistente del equipo), **conservar los datos** |
| `--uninstall --purge` | eliminar también los datos (y `/var/lib/denis-host-helper` del asistente del equipo y su archivo de adhesión `/etc/denis-host-helper/allow-shutdown`), los ajustes y el usuario `denis`. Lo que DENIS guarda en otro disco permanece y se nombra. Si aquí también hay instalado un agente remoto, el programa, el usuario `denis` y los archivos del agente permanecen (4.10.1) |
| `--uninstall --purge --purge-storage` | eliminar también las carpetas de DENIS en otros discos (4.10.0). Se detiene antes de eliminar nada si uno de los discos no está montado |
| `--storage FOLDER` | preparar una carpeta en otro disco montado para los datos o las copias de seguridad (4.10.0): consulte [Preparar el disco](operations.md#preparar-el-disco-installsh---storage-4100). Con DENIS 4.10.0 o posterior ya instalado, no se descarga ni se actualiza nada |

**Sin servicio (`--no-service`).** Para un sistema sin systemd ni OpenRC, o para ejecutar DENIS bajo su propio supervisor
(runit, s6, supervisord, un contenedor). El instalador verifica e instala el programa como de costumbre, crea el usuario `denis`,
`/etc/denis/env` (legible por el grupo `denis`, ya que el propio programa lo lee) y `/var/lib/denis`, da al archivo del programa
las capacidades de captura con `setcap` y muestra la orden para iniciarlo:

```sh
su -s /bin/sh denis -c 'exec /usr/local/libexec/denis-with-settings /etc/denis/env /usr/local/lib/denis/denis run --db /var/lib/denis/denis.db'
```

El primer arranque escribe la contraseña de un solo uso de `admin` en `/var/lib/denis/first-admin-password` (modo 0600) y dice
dónde está. La consola no puede actualizar un archivo de programa que lleva capacidades, así que actualice ejecutando de nuevo
`bash install.sh --no-service` (detenga DENIS antes e inícielo después). `--agent --no-service` hace lo mismo para un agente
remoto (`denis agent --db /var/lib/denis-agent/agent.db`). Solo root y el usuario `denis` pueden ejecutar ese archivo (4.10.1).

**Cambiar un ajuste después** (puerto, nombres adicionales del certificado, webhook de alertas…): edite `/etc/denis/env` y
`sudo systemctl restart denis` (OpenRC: `rc-service denis restart`). Cualquier opción de `denis run` que tenga un nombre de
variable de entorno puede ir ahí, por ejemplo `DENIS_LISTEN=0.0.0.0:9443`, `DENIS_TLS_NAMES=denis.example.lan`,
`DENIS_WEBHOOK=…`, `DENIS_NO_UPDATE_CHECK=1`. Un ajuste de activado o desactivado admite `1`, `true`, `yes` u `on`, y `0`, `false`, `no`, `off` o nada (antes de la 4.10.1 solo `true` y `false`: cualquier otro valor impedía que DENIS arrancara). El archivo solo lo puede leer root. Cuando `DENIS_LISTEN` nombra la propia
dirección de la máquina (no `0.0.0.0`) y esa dirección todavía no está en una interfaz cuando arranca DENIS (un enlace o DHCP
tardíos), Linux la enlaza de todos modos (`IP_FREEBIND`) y el registro lo dice; la consola responde en cuanto aparece la
dirección. DENIS busca la dirección cada 30 segundos: cuando no ha aparecido a los 5 minutos (normalmente una errata en
`DENIS_LISTEN`), el registro lo dice como error y la página Estado avisa hasta que aparezca. El puerto para agentes (`--ingest-listen`) y el nodo de reserva de un par
se enlazan igual; solo el registro dice que falta su dirección. En otros sistemas DENIS se detiene
con «address not available».

La dirección de gestión puede cambiarse desde la consola (4.8.0, Experimental,
[Cuidar del equipo](host-care.md#la-dirección-de-gestión)) solo mientras DENIS escucha en todas las direcciones
(`DENIS_LISTEN=0.0.0.0:<port>` o `[::]:<port>`): el cambio se conserva solo pulsando Conservar en una consola abierta en la
dirección nueva, y DENIS debe responder allí. Con `DENIS_LISTEN` nombrando la dirección antigua, o loopback detrás de un proxy
inverso, el cambio se rechaza y se hace en el propio ordenador.

**Actualizar.** La consola avisa a los administradores cuando existe una versión nueva (Ajustes → Sistema → Actualizaciones, o
la franja bajo la cabecera) y **la instala ella misma** con un clic, sin necesidad de root, porque `/usr/local/lib/denis` es
propiedad del usuario `denis` (`ReadWritePaths` es la única excepción que permite `ProtectSystem=strict`). Primero hace una copia
de la base de datos en `/var/lib/denis/backups/` y conserva el programa antiguo como `/usr/local/lib/denis/denis.previous`.
¿Prefiere controlarlo usted, o está aislado de la red? Ejecute en su lugar de nuevo el instalador (`sudo bash install.sh`,
después de descargar el más reciente; en una instalación PostgreSQL añada `--postgres`; sin él el instalador se detiene en lugar
de sustituir la compilación cuando reconoce la instalación, consulte [Alta disponibilidad](high-availability.md)):
la misma copia, el mismo resultado (el instalador no hace copia de los datos en PostgreSQL: haga antes un `pg_dump`). No vuelve por sí
solo a una versión anterior: cuando la versión ofrecida como la más reciente es anterior a la instalada, se detiene, y
`--version vX.Y.Z` es la forma de volver atrás a propósito (4.10.1). El programa nuevo se escribe junto al antiguo antes de detener
el servicio; si después el instalador no puede terminar (un disco lleno, una conexión perdida), vuelve a poner el programa anterior e
inicia de nuevo el servicio (4.10.1). Una instalación anterior a que esto existiera (el programa directamente en
`/usr/local/bin/denis`, propiedad de root, no escribible por el usuario del servicio) necesita ejecutar `sudo bash install.sh`
**una vez** para pasarla a la disposición nueva (también actualiza `ExecStart`/`ReadWritePaths` de la unidad systemd, algo que
solo puede hacer root); toda actualización posterior puede ser de un clic. Solo se ofrecen versiones estables salvo que un
administrador se apunte a las preliminares (candidatas a versión final, para evaluadores; consulte
[Actualizaciones](updates.md#versiones-preliminares-para-evaluadores)). Si no se puede llegar a GitHub, los mismos archivos firmados se
obtienen de `usedenis.com`, que puede desactivarse. Los agentes remotos se actualizan desde la página **Sitios**, a mano de forma
predeterminada: consulte [Actualizar los agentes remotos](updates.md#actualizar-los-agentes-remotos).

**Si algo va mal.** `systemctl status denis` y `journalctl -u denis -n 30` dicen qué ha pasado (OpenRC: `rc-service denis
status` y `tail -n 30 /var/log/denis/denis.log`). Lo habitual:

* *`Address already in use`* significa que el puerto de `/etc/denis/env` se ocupó después de que lo eligiera el instalador (se
  inició otro programa, o usted lo cambió). DENIS sale, no cambia nada más, y systemd lo intenta cinco veces en dos minutos y
  después deja el servicio *failed*. Ponga un `DENIS_LISTEN` libre en `/etc/denis/env` y después
  `sudo systemctl reset-failed denis && sudo systemctl restart denis`. `ss -ltnp` muestra quién tiene un puerto.
* *No hay dispositivos*: consulte [Solución de problemas](troubleshooting.md).

### Sin el instalador

Lo mismo a mano (se muestra x86-64; el archivo ARM64 es `denis-aarch64-unknown-linux-gnu`; para la compilación estática tome
`denis-x86_64-unknown-linux-musl` y omita el paquete libpcap):

```bash
sudo apt install libpcap0.8t64            # Ubuntu 22.04 and Debian: libpcap0.8
V=vX.Y.Z                                   # the version you want, see the Releases page
cd /tmp
curl -fLO https://github.com/stefanmesaros/denis/releases/download/$V/denis-x86_64-unknown-linux-gnu
curl -fLO https://github.com/stefanmesaros/denis/releases/download/$V/SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS   # must say: denis-x86_64-unknown-linux-gnu: OK
sudo useradd --system --no-create-home --shell /usr/sbin/nologin denis
sudo install -d -o denis -g denis /usr/local/lib/denis
sudo install -m755 -o denis -g denis denis-x86_64-unknown-linux-gnu /usr/local/lib/denis/denis
sudo ln -sf /usr/local/lib/denis/denis /usr/local/bin/denis   # convenience: sudo -u denis denis backup, ... (not as root: the user denis can replace the program)
sudo curl -fL -o /etc/systemd/system/denis.service https://raw.githubusercontent.com/stefanmesaros/denis/$V/packaging/denis.service
sudo mkdir -p /etc/denis && sudo tee /etc/denis/env >/dev/null <<'EOF'
DENIS_LISTEN=0.0.0.0:8443
DENIS_TLS_NAMES=192.168.1.20
EOF
sudo chmod 600 /etc/denis/env
sudo systemctl daemon-reload && sudo systemctl enable --now denis
sudo cat /var/lib/denis/first-admin-password      # the one-time admin password (removed once changed)
```

(`SHA256SUMS.sig` es una firma Ed25519 de `SHA256SUMS`; el instalador la comprueba con las claves de publicación del proyecto.
Para comprobarla usted: las claves están en `src/update_key.rs`, y `openssl pkeyutl -verify -rawin` la verifica. Desde la 4.6.1 la
primera línea de `SHA256SUMS` es `# denis-release <version>`, firmada con el resto: compruebe que nombra la versión que descargó.
`sha256sum -c` la salta como comentario; el instalador rechaza una lista de la 4.6.1 o posterior que no nombre la versión que
pidió.)

O **compile desde el código fuente** (necesita [Rust](https://rustup.rs)): `sudo apt install build-essential libpcap-dev`,
`cargo build --release` (la compilación estática: [más abajo](#compilar-usted-mismo-el-programa-estático)),
`sudo install -m755 -o denis -g denis target/release/denis /usr/local/lib/denis/denis` (después de los pasos `useradd`/`install -d`
de arriba), y luego los pasos del servicio de arriba.

El servicio se ejecuta como el usuario sin privilegios `denis` con solo las capacidades que necesita la captura de paquetes
(`CAP_NET_RAW`, `CAP_NET_ADMIN`; no hace falta `setcap`) y guarda sus datos en `/var/lib/denis`. La sintaxis de la unidad se
comprueba con `systemd-analyze verify`; lea los comentarios al principio de `packaging/denis.service`.

La contraseña de administrador del primer arranque se escribe en `first-admin-password` en la carpeta de datos, legible solo por
el usuario del servicio (modo 0600): léala con `sudo cat /var/lib/denis/first-admin-password`, o ejecute
`sudo -u denis denis user reset admin --db /var/lib/denis/denis.db` para obtener una nueva. El diario muestra solo dónde está el
archivo, nunca la contraseña (un DENIS anterior a la 4.7.0 la imprimía en el diario). La contraseña debe cambiarse en el primer
inicio de sesión, y el archivo se elimina entonces; un archivo cuya contraseña ya no permite iniciar sesión a nadie (tras
`denis user reset`, o sobrante de una base de datos anterior) se elimina en el siguiente arranque. Una instalación que ya tiene
su administrador no recibe ningún archivo. El primer administrador de cada inquilino tiene su propio archivo, en la carpeta de
datos de ese inquilino (`<data folder>/tenants/<tenant>/first-admin-password`). En Windows el archivo no tiene bits de modo: toma
los permisos de la carpeta de datos, que `install.ps1` restringe a Administradores y SYSTEM (en la medida de lo posible: una
carpeta de datos con permisos más amplios da lo mismo al archivo).

### Compilar usted mismo el programa estático

Los archivos de versión `denis-x86_64-unknown-linux-musl` y `denis-aarch64-unknown-linux-musl` se compilan con la biblioteca de C
musl y libpcap enlazadas dentro. No necesitan nada instalado y se ejecutan en Alpine, Debian, RHEL, Arch, en sistemas con
`libpcap.so.1` o sin libpcap alguna. Se compilan en un contenedor Alpine, así que solo hace falta Docker. El script está en el
árbol de código de una versión (no está en los archivos de la versión):

```bash
tools/build-musl.sh                              # -> ./denis-<arch>-unknown-linux-musl (this machine's CPU type)
tools/build-musl.sh --smoke ./denis-aarch64-unknown-linux-musl   # run it in a clean alpine container
FEATURES=postgres tools/build-musl.sh            # the PostgreSQL flavour -> ./denis-pg-<arch>-unknown-linux-musl
```

Lo que hace el script en el contenedor `rust:1-alpine` (fijado por digest en el script; el flujo de publicación ejecuta el mismo script):

```sh
apk add gcc musl-dev libpcap-dev pkgconf linux-headers file   # libpcap-dev includes the static libpcap.a
export RUSTFLAGS="-C target-feature=+crt-static"           # link the C library in
export PKG_CONFIG_ALL_STATIC=1                             # make the pcap crate link libpcap.a, not libpcap.so
cargo build --release --locked --target "$(uname -m)-unknown-linux-musl"
file target/.../denis                                      # must say "static-pie linked" (or "statically linked")
```

`--smoke` arranca el resultado en un contenedor `alpine:latest` limpio sin ningún paquete añadido: `denis --version`,
`denis interfaces` y después `denis run --passive-only` hasta que responde `/api/health`.

La compilación es para la CPU de la máquina (o máquina virtual de Docker) donde se ejecuta: un Mac con Apple silicon genera el
archivo ARM64. El archivo x86-64 lo genera el flujo de publicación en un ejecutor x86-64 (o localmente con
`docker run --platform linux/amd64`, emulado y lento). La compilación de versión de la caja `denis` necesita unos 3 GB de memoria;
dé esa cantidad a Docker, o espacio de intercambio.

## Acceder a la interfaz de forma segura: HTTPS está activado de forma predeterminada

DENIS sirve la consola **y el puerto de agentes por HTTPS desde el primer momento**. En el primer arranque crea una pequeña
autoridad de certificación («DENIS local CA») y un certificado de servidor para `localhost`, el nombre y las direcciones de esta
máquina (y cualquier `--tls-name`). El certificado dura unos dos años y se **renueva automáticamente** antes de que termine, o
cuando la máquina obtiene una dirección nueva. Desde la 4.11.0 una autoridad nueva y su certificado tienen claves
ECDSA P-384; una autoridad que ya existe se queda, con certificados de su mismo tipo, así que no hay que volver a
confiar en nada. Solo TLS 1.2/1.3, con el [intercambio de claves poscuántico](security.md) para quien lo ofrezca, se
ofrece HTTP/2, la cookie de sesión se marca `Secure` y se llama
`__Host-denis_session` ([detalles](security.md#la-cookie-de-sesión-4100)).

La autoridad solo puede avalar esta consola: se crea con restricciones de nombres X.509 que la limitan a los nombres de host propios
de la consola (y sus subdominios) y a direcciones privadas, loopback, de enlace local y de NAT de operador (más cualquier dirección
pública que tenga la máquina o con la que se la nombre). Ni siquiera alguien que más tarde copie `tls/ca.key` puede usarla para
suplantar otro sitio web ante un navegador que confíe en la CA. Un `--tls-name` nuevo, un nombre nuevo de la máquina o una
dirección pública nueva fuera de esos nombres **no** crea una autoridad nueva (desde la 4.10.1; antes se creaba una en menos de una
hora y todo agente que fijaba la antigua dejaba de informar): el certificado queda sin ello, y el registro y la página Estado
(`tls_names_not_covered`) nombran lo que falta. Para cubrirlo, elimine `tls/ca.pem` y `tls/ca.key`, reinicie, confíe en la CA nueva
y dé a los agentes el archivo nuevo con `--master-ca`. DENIS crea una autoridad nueva por sí solo únicamente cuando no hay ninguna o
cuando la que hay termina dentro de un año, y conserva la que sustituye como `ca.pem.previous` y `ca.key.previous`. Una autoridad
creada por una versión anterior no tiene restricciones: sigue funcionando, y el registro y la página Estado avisan hasta que la
sustituya (elimine `tls/ca.pem` y `tls/ca.key`, reinicie, confíe en la CA nueva y dé a los agentes el archivo nuevo con
`--master-ca`).

Navegue a **https://localhost:8080** (o a la dirección y puerto que puso en `DENIS_LISTEN`). Los navegadores no conocen la
autoridad de DENIS, así que avisan una vez. Hay dos formas de que desaparezca el aviso:

* **Confiar una vez en la CA de DENIS**: *Ajustes → Inicio de sesión y seguridad → Certificado HTTPS → Descargar el certificado de la
  CA* (o copie `tls/ca.pem` de junto a la base de datos) y añádalo al almacén de confianza de su navegador o sistema operativo. A
  partir de entonces se confía en el certificado generado, también después de cada renovación automática.
* **Usar su propio certificado** (Let's Encrypt, la CA de su empresa, uno comprado): *Ajustes → Inicio de sesión y seguridad →
  Certificado HTTPS → Usar mi propio certificado…*, pegue la cadena y la clave privada. DENIS comprueba que se correspondan y que
  sean válidos, y empieza a usarlos **de inmediato, sin reiniciar**. *Volver al certificado generado* lo deshace.

¿Prefiere archivos? `denis run --tls-cert fullchain.pem --tls-key privkey.pem` usa en su lugar sus archivos (se releen cada 6 horas,
así que un certificado renovado no necesita reiniciar), y entonces la carga desde la consola queda deshabilitada. Los certificados y
claves viven en `tls/` junto a la base de datos (`--tls-dir` para moverlo); las claves solo las puede leer el usuario de DENIS.

Los agentes de otras máquinas confían en el certificado del maestro con `--master-ca`: deles el archivo de la CA (`tls/ca.pem`,
descargable desde la consola). Para más de un par de agentes, copiar un archivo a cada máquina es la parte pesada, no la renovación:
la propia CA es de larga duración y no cambia cuando se renueva el certificado del maestro, así que un agente configurado una vez
sigue funcionando a través de cada renovación posterior sin volver a tocarlo. Para evitar la copia del archivo en sí, use
`--master-ca-pem` (o `DENIS_MASTER_CA_PEM`) con el *texto* del certificado en lugar de una ruta: *Ajustes → Inicio de sesión y
seguridad → Certificado HTTPS → Copiar para --master-ca-pem* lo pone en el portapapeles, listo para enviarlo por lo que ya despliega
el token de cada agente (un gestor de secretos, Ansible, cloud-init), sin nada adicional que transferir por máquina. Indique
`--master-ca` o `--master-ca-pem`, nunca ambos.

Como un oyente que no está en loopback acepta cualquier nombre `Host`, ponga un cortafuegos delante si es accesible desde una red en
la que no confía plenamente.

**HTTP sin cifrar (solo cuando otra cosa proporciona TLS):** `--no-tls` sirve HTTP sin cifrar. Úselo detrás de un proxy inverso en la
misma máquina, o con un túnel SSH (`ssh -L 8080:localhost:8080 you@server`). **No** exponga HTTP sin cifrar en una red: las
credenciales de inicio de sesión y la cookie de sesión la cruzarían en claro.

**Proxy inverso TLS en la misma máquina** (para una consola compartida). Ejemplo con Caddy (certificados automáticos):

```
denis.example.com {
    reverse_proxy 127.0.0.1:8080
}
```

Inicie DENIS con `--no-tls --secure-cookies --public-url https://denis.example.com`. Mientras la interfaz escucha en loopback, DENIS
rechaza cualquier nombre `Host` que no conozca (protección contra el DNS rebinding); `--public-url` le dice que el nombre público
es correcto y es además a lo que se vinculan las [claves de acceso](security.md#claves-de-acceso). Caddy transmite el `Host` original de forma
predeterminada; con nginx use `proxy_set_header Host $host;` (cuando el puerto público no es 443, use
`proxy_set_header Host $http_host;` para que se transmita el puerto) y `proxy_set_header X-Forwarded-For $remote_addr;` (DENIS
usa la última entrada `X-Forwarded-For` para limitar la frecuencia de los intentos de inicio de sesión por cliente y en el registro de
auditoría). Nombre el proxy en `DENIS_TRUSTED_PROXIES` o `--trusted-proxy` (direcciones o rangos CIDR, separados por comas):
`--trusted-proxy 127.0.0.1` para un proxy en esta máquina (necesario en una instalación nueva desde la 4.6.1; una actualizada sigue
tomando la cabecera de un proxy en esta máquina sin él, y Estado pide nombrarlo), o la dirección de un proxy en otra máquina (un
balanceador de carga). Sin ello, todos los clientes detrás de ese proxy comparten su dirección para los límites de inicio de sesión
([Seguridad](security.md#límites-de-inicio-de-sesión-y-bloqueo)).

Un cambio en *Ajustes, MSP* o en la página de almacenamiento solo se acepta desde la propia página de la consola: DENIS compara el
`Origin` del navegador con el `Host` que transmite el proxy y, desde la 4.10.1, también con los nombres dados en `--public-url` y
`--allowed-host`. Cualquier otra cosa se rechaza con `cross_origin_refused`; si le ocurre detrás de un proxy, defina una de las
dos opciones.

## Usuarios y roles

Gestione los usuarios en la pestaña **Usuarios** (administradores) o con la CLI en el servidor:

```bash
denis user list
denis user add jana --role editor        # prints a one-time password
denis user reset jana                    # new one-time password, signs her out everywhere
denis user disable jana                  # and: denis user enable jana
denis user reset-mfa jana                # removes her authenticator app and signs her out; she sets it up again
denis user reset-mfa --unreadable        # every account whose authenticator app secrets.key cannot open
denis user reset-passkeys jana           # removes all her passkeys and signs her out; she signs in with the password
denis user scrub-backups               # seals authenticator secrets left readable in scheduled and manual backups
denis user sites-clear jana              # removes every site limit of jana (a site administrator becomes a full one)
```

`denis user` trabaja sobre el archivo SQLite (`--db`, `--data-dir` para saber dónde está `secrets.key`) o, en una instalación
PostgreSQL, sobre la base de datos de `--database-url` (el mismo valor que `denis run`, la contraseña en
`DENIS_DATABASE_PASSWORD`), así que una instalación bloqueada siempre puede recuperarse desde la terminal del equipo. Desde la
4.10.1 lo que cambia queda en el registro de auditoría, con los nombres de acción de la consola (`user.create`,
`user.reset_password`, `user.update`, `user.site_access`), como `command line` y con el nombre de la cuenta en el equipo.

| Rol | Puede |
|---|---|
| **lector** (viewer) | verlo todo, exportar CSV, abrir el informe |
| **editor** | + editar activos, añadir o importar activos, reconocer alertas, iniciar escaneos |
| **administrador** (admin) | + gestionar usuarios, tokens de agente, ver el registro de auditoría, eliminar activos manuales |

Reglas: las contraseñas nuevas y restablecidas son de un solo uso y **deben cambiarse en el primer inicio de sesión**; las
contraseñas necesitan ≥ 12 caracteres; cinco contraseñas erróneas desde una dirección bloquean esa cuenta *para esa dirección*
durante 30 segundos (se duplica con fallos repetidos, hasta 15 minutos; los límites exactos, y por qué un desconocido no puede dejar
fuera al propietario, están en [Seguridad](security.md#límites-de-inicio-de-sesión-y-bloqueo)); las sesiones terminan tras 12 h de inactividad o
7 días; cambiar una contraseña cierra las demás sesiones del usuario; **el último administrador activo no puede eliminarse ni
degradarse**, y desde la 4.3 tampoco el último que no está limitado a algunos sitios
([administradores de sitio](tour.md#usuarios-administradores)). Todo lo relevante para la seguridad está en el registro de auditoría.

## Varios sitios (agentes)

### La forma fácil

1. En el maestro, asegúrese de que acepta agentes: *Ajustes → Captura → Interfaz de red → Aceptar agentes remotos en* (por ejemplo
   `0.0.0.0:8081`) y reinicie. O inícielo con `denis run --ingest-listen 0.0.0.0:8081`.
2. Abra la pestaña **Sitios** y pulse **Añadir agente**. Dé al agente un id (y, si quiere, un nombre y un sitio; el id `local` y los ids que empiezan por `demo-` están reservados), y DENIS crea su token y
   muestra las órdenes exactas, con la dirección y el certificado de la CA de este maestro rellenados, listas para copiar: una para Linux,
   una para Docker y otra para ejecutar `denis agent` a mano. El token se muestra una vez.
3. Ejecute la orden de Linux en la máquina remota. Tiene este aspecto (el diálogo rellena los valores; el certificado de la CA sigue
   como el texto tras `<<'PEM_…'`, un delimitador aleatorio). El instalador pide entonces el token: péguelo desde el diálogo. Desde la
   4.1.1 el token no está en la línea de órdenes, donde otros usuarios de la máquina podrían leerlo en la lista de procesos, ni en el
   historial de la shell (`DENIS_AGENT_TOKEN` en el entorno o `--token-file FILE` también sirven; `--token` sigue funcionando). `denis run` y `denis agent` dicen en su registro cuando un secreto (`--webhook`, `--token`,
   `--enroll-code`) está en su línea de órdenes en lugar de en el entorno (4.10.1).

![Sitios, alta en una línea: la dirección, cuántos agentes y una etiqueta y un sitio opcionales](../../docs/img/sites-enroll.png)

![El código de alta, mostrado con un código de ejemplo: la orden de una línea y lo mismo para otras formas de instalar, y los agentes que se han dado de alta](../../docs/img/sites-enroll-code.png)

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/download/v4.10.1; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); [ "$r" = 4.10.1 ] || no "the signed list is of release $r, not 4.10.1"; h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install --version v4.10.1 --agent --master https://MASTER:8081 --id branch-1 --name 'Branch office' --site Branch --flows --master-ca-pem - <<'PEM_7Q2K9XWA'
-----BEGIN CERTIFICATE-----
…
-----END CERTIFICATE-----
PEM_7Q2K9XWA
```

**Alta en una línea (4.4).** En lugar de un id de agente y un token, cree un código: **Sitios, Alta en una línea**. Elija cuál de las
direcciones del maestro va en el código (la de su red o la pública), cuántos agentes puede dar de alta (1, o un número para una flota) y
pulse *Crear el código*. El código funciona 24 horas y solo para ese número de agentes; cada agente obtiene su propio token. El diálogo
muestra la orden y lo mismo para cloud-init, user-data de EC2, Docker, Ansible y systemd, y un estado en vivo *Esperando a que el agente
se dé de alta... Conectado: <id>* mientras usted la ejecuta:

```
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install --agent --enroll dme1.…
```

El código lleva la dirección del maestro y, para un maestro con su propia autoridad de certificación, el SHA-256 de ese certificado.
La línea comprueba la firma y la suma de `install.sh` antes de ejecutarlo, con las claves de publicación escritas en la línea
([qué comprueba](#instalación-en-un-servidor-linux-un-servicio-permanente)), y se detiene cuando algo va mal; las órdenes para
cloud-init, EC2 user-data, Ansible y Añadir agente hacen lo mismo. `install.sh` (que después comprueba la firma y la suma de la versión) descarga el certificado de la consola del maestro, lo usa solo si su
SHA-256 es el fijado, canjea el código por el token permanente del agente y lo escribe en `/etc/denis/agent.env` (modo 600). El código está
en la línea de órdenes de la orden de una línea, así que en una máquina compartida páselo en el entorno (`sudo -E`, `DENIS_ENROLL_CODE`) o en
un archivo (`--enroll-file FILE`). El programa del agente hace lo mismo por sí solo cuando arranca con `DENIS_ENROLL_CODE` y sin token
(Docker, systemd, Ansible): conserva el resultado en `<data folder>/enrolled/` e ignora el código después. `denis agent-enroll` es el paso por
separado. **Revoque el código** en el diálogo (o `DELETE /api/enroll-codes/{id}`) para detenerlo antes; los agentes ya dados de alta conservan
sus tokens. Un agente anterior a la 4.4 simplemente sigue usando Añadir agente. Añadir agente no ha cambiado.

**Si un alta se corta (4.5.2).** En el maestro, consumir un uso del código, crear el token del agente y escribir la entrada de auditoría son
una sola transacción de base de datos: un fallo o un error dejan todo o nada, nunca un código usado sin token. Si solo se pierde la
*respuesta* (una conexión caída, un reinicio del maestro en ese momento), el agente repite la misma petición (tres intentos, con la misma
prueba aleatoria que generó para este único intercambio). Dentro de los cinco minutos siguientes al primer intento, y mientras el token que
emitió ese primer intento no se haya usado nunca, el maestro vuelve a responder para el mismo id de agente con un token **nuevo**, revoca ese
primero y no toma un segundo uso del código. Solo puede sustituirse el token que emitió el alta: una credencial emitida después a mano (por
ejemplo, una nueva emisión de un administrador) nunca la toca la prueba antigua. Los cinco minutos valen también cuando la caducidad del
propio código cae dentro de ellos (la caducidad termina solo altas nuevas). El primer uso de un token se registra en la misma sentencia de base
de datos que comprueba que sigue activo, así que una primera petición y una repetición no pueden ganar las dos. En el agente, la prueba se
escribe en un archivo privado junto a la carpeta de destino (`.enrolled.pending`, modo 600, volcado a disco) antes de la primera petición y se
elimina después de publicar el resultado, así que el mismo agente arrancado de nuevo tras un fallo o un reinicio repite la petición con la misma
prueba (un registro de más de cinco minutos, o de otro código o id, no se reutiliza); todo lo que escribe la carpeta se ejecuta bajo un archivo de
bloqueo (`.enrolled.lock`), y a un segundo escritor se le dice que espere. Pasados cinco minutos, con una prueba distinta, o una vez usado el
primer token, la repetición se rechaza como antes, y la salida también es como antes: revoque y elimine ese id en **Sitios** y vuelva a dar de
alta (se consume un uso más del código). En el agente, el resultado (`master`, `token`, `id`, `ca.pem` y un `manifest` con sus SHA-256) se
construye en una carpeta oculta junto a `enrolled/` y se coloca en su sitio con un solo cambio de nombre, siendo el manifiesto la señal de un alta
terminada; una carpeta que no coincide con su manifiesto se comunica como dañada y no se usa. Una carpeta, o un archivo en ella, que sea un enlace
o pertenezca a otro usuario se rechaza, y los permisos solo se restringen (carpeta 700, archivos 600). Una carpeta escrita por una versión
anterior (sin manifiesto) se acepta tal como era.

`install.sh --agent` descarga la misma versión firmada que la instalación del maestro y comprueba su firma y suma antes de cambiar nada.
Después instala el programa de la misma forma, escribe `/etc/denis/agent.env` (modo 600, porque contiene el token), pone la CA en
`/etc/denis/ca.pem`, instala el servicio `denis-agent` y lo inicia. En más o menos un minuto el agente aparece en **Sitios** en el maestro.
Detalles:

* `--dry-run` descarga y verifica y dice lo que escribiría, sin cambiar nada ni necesitar root.
* Se niega a ejecutarse en una máquina que ya ejecuta el maestro (la misma red se vigilaría dos veces); añada `--allow-master-here` si de
  verdad es lo que quiere.
* `--master-ca-pem FILE` toma en su lugar un archivo; omita la opción cuando el maestro use un certificado de confianza pública.
  `--master-ca-pem -` lee el texto de la entrada estándar, que la orden deja para el instalador.
* Una dirección de maestro `http://` sin cifrar se rechaza salvo que añada `--allow-plain-http` (una VPN o túnel de confianza). El diálogo nunca
  la añade por usted: avisa, y la opción la añade usted.
* El modo agente necesita la versión 4.1.0 o posterior (también cuenta una candidata de la 4.1.0). Sin `--version` el instalador toma la versión
  estable más reciente; una candidata debe nombrarse con `--version`, porque «latest» omite las preliminares.
* En Alpine el agente es también un servicio OpenRC (`/etc/init.d/denis-agent`, registro `/var/log/denis/denis-agent.log`), con la compilación
  estática (por eso el modo agente en Alpine necesita la 4.1.1 o posterior).
* Para cambiar ajustes más tarde, edite `/etc/denis/agent.env` y `sudo systemctl restart denis-agent` (OpenRC: `rc-service denis-agent restart`),
  o vuelva a ejecutar el instalador con el token nuevo. Ejecutarlo solo con `--agent` actualiza el programa y conserva los ajustes.
  `--agent --uninstall` elimina el servicio (`--purge` elimina también sus datos y ajustes).
* Docker: consulte [Docker, ejecutar un agente remoto](docker.md#ejecutar-un-agente-remoto).

### A mano

En el maestro:

```bash
denis run --ingest-listen 0.0.0.0:8081
denis agent-token issue --id branch-1 --label "Branch office"     # prints a token once
```

En el sitio remoto:

```bash
DENIS_AGENT_TOKEN=dat_… denis agent --master https://MASTER:8081 --master-ca /etc/denis/ca.pem --id branch-1 --name "Branch office" --site Branch --flows
```

Los ajustes del agente también pueden venir del entorno (`DENIS_MASTER`, `DENIS_AGENT_TOKEN`, `DENIS_AGENT_ID`, `DENIS_AGENT_NAME`,
`DENIS_AGENT_SITE`, `DENIS_FLOWS`, `DENIS_MASTER_CA` o `DENIS_MASTER_CA_PEM`); así es como se configuran el servicio instalado y la imagen de
Docker. `packaging/denis-agent.service` es el archivo de servicio que usa el instalador; no necesita edición.

### Un sitio sigue recogiendo datos mientras el maestro no está

Desde la 4.5.4, un agente que se configuró una vez no necesita al maestro para arrancar ni para conservar sus datos.

* **Arranque.** Antes de empezar a recoger, el agente pregunta una vez al maestro (`/api/v1/ping`). Si **no se puede llegar** al maestro (el
  nombre no se resuelve, falla la conexión o el protocolo de enlace TLS, se agota el tiempo o un proxy responde con un error), el agente arranca
  igualmente, dice `collecting, master unreachable since ...` en su registro y sigue intentándolo. El arranque se detiene solo cuando el maestro
  **rechaza** al agente (HTTP 401: el token es desconocido o está revocado; 403: el token no es válido para este agente) o cuando no se puede leer
  la propia configuración del agente (sin token, un archivo de CA ilegible). **Mientras funciona**, las mismas dos respuestas significan lo mismo
  (desde la 4.6.1; antes un 403 contaba como «maestro inaccesible»): el agente dice `collecting_master_refuses`, sigue recogiendo y conserva sus
  informes en disco, y los envía cuando se le arranca con un token que el maestro acepta. Una primera alta con un código de un solo uso sigue
  necesitando al maestro: el código se canjea allí.
* **Cola en disco.** Cada informe se escribe en la base de datos propia del agente (tabla `agent_outbox`) antes de enviarse y se elimina cuando el
  maestro lo confirma. Un informe que espera se vuelve a enviar sin cambios, también tras un reinicio del agente o de su máquina, con el mismo id de
  ejecución y número, así que el maestro no lo cuenta dos veces. Cuando el maestro vuelve, los informes en espera salen del más antiguo al más
  reciente, aproximadamente uno por segundo.
* **Límites.** La cola conserva como máximo 512 MiB de informes (`--outbox-max-mb`, `DENIS_AGENT_OUTBOX_MAX_MB` en `/etc/denis/agent.env`; al menos
  64) y ningún informe de más de 72 horas. Pasado un límite, los informes **más antiguos** se descartan y se cuentan. 512 MiB es una mejor
  estimación, no una cifra medida: un sitio tranquilo se queda muy por debajo durante las 72 horas completas, un sitio con mucha actividad y
  `--flows` puede alcanzarlo antes. El archivo de base de datos crece con lo que espera y no vuelve a encogerse solo; planifique el disco para el
  límite.
* **Huecos sinceros.** El siguiente informe del agente dice al maestro cuántos informes se descartaron y qué intervalo de tiempo cubrían. El
  maestro lo registra en su libro de informes recibidos (en **Sitios**, bajo «Datos incompletos», y como aviso), lo escribe en el registro de
  auditoría (`agent.batches_dropped`) y lo muestra en **Estado** durante siete días («Los sitios remotos abandonaron informes que no pudieron
  entregar a este maestro ...»). Desde la 4.6.0 esto vale también para un informe que el maestro rechazó (por ser demasiado grande o tras fallar 20
  veces con él): lo que llevaba se cuenta una vez, por el propio maestro o por el siguiente informe del agente. Cuando los informes descartados
  pertenecían a una ejecución de la que el maestro ya había oído, Sitios muestra además el hueco en sus números («nunca llegaron»); ambas líneas
  describen entonces los mismos informes (mejor estimación: el agente no dice qué números descartó). Los registros de tráfico de ese intervalo
  faltan en el maestro; los dispositivos no, porque el agente vuelve a enviar todos los dispositivos cuando responde el maestro. Las alertas de lo
  que ocurrió durante una caída se generan cuando llegan los informes, no cuando ocurrió.
* **Parada y reinicio.** Una parada planificada (`systemctl stop denis-agent`, una actualización) escribe en la cola la última ventana de recogida y
  ofrece lo pendiente al maestro durante unos segundos; lo que no se haya confirmado para entonces lo envía el siguiente arranque; no se espera por un
  envío que se cuelga en ese momento (4.6.0). Un fallo o un corte de energía pierde como máximo lo recogido desde que se escribió el último informe
  (un intervalo de informe, o hasta un minuto mientras esperan informes), nunca un informe que se escribió: desde la 4.6.0 cada escritura de un
  informe en la cola se sincroniza a disco (una sincronización por intervalo de informe). Los informes encolados bajo otro id de agente (el agente se
  dio de alta de nuevo con un `--id` nuevo y conservó su carpeta de datos) se descartan al arrancar y se cuentan, porque el maestro los rechaza para
  este token (4.6.0).
* **Un maestro ocupado.** Cuando el maestro responde «demasiados informes ahora mismo» (HTTP 429) o «reintente en breve» (HTTP 503 con
  `Retry-After`: no es el líder de un par, o su base de datos falló un momento), el agente conserva el informe, espera lo que pide el maestro y sigue
  en `reporting`; un informe así nunca se descarta por ello (4.6.0). Desde la 4.6.0 un maestro responde así a un error de su propia base de datos en
  lugar de con HTTP 500, que un agente cuenta y, tras 20 seguidos para un informe, hace que descarte el informe. Un 503 sin `Retry-After` (un proxy
  delante de un maestro caído) cuenta como «maestro inaccesible».
* **Estado.** `agent-status.json` en la carpeta de datos del agente (para el servicio instalado `/var/lib/denis-agent/agent-status.json`) dice
  `reporting`, `collecting_master_unreachable`, `collecting_master_refuses` o (desde la 4.6.1) `stopped` tras una parada planificada, desde cuándo, por
  qué, cuántos informes esperan y cuántos se descartaron desde el arranque, y `reporter_restarts`. `updated_at` es cuándo cambió por última vez el
  estado; `alive_at` (4.6.1) es cuándo escribió por última vez el archivo el agente en marcha, al menos cada 5 minutos. Un archivo cuyo `alive_at`
  tiene más de 15 minutos y no dice `stopped` pertenece a un agente que terminó sin una parada planificada (un fallo, una muerte forzada, un corte de
  energía). No contiene ningún token ni dirección.
* **El bucle de informes está vigilado.** Si falla la parte del agente que construye y envía los informes (un error del programa), se vuelve a
  arrancar tras una breve pausa y el fallo se cuenta: en `agent-status.json` (`reporter_restarts`), en el registro del agente y, en el maestro, como un
  aviso del sitio y una fila de auditoría (`agent.reporter_restarted`). Lo que esa parte tenía en memoria en ese momento (como mucho, los registros de
  aproximadamente un intervalo de informe) se pierde; los informes ya en disco no. Si falla más de 5 veces en 10 minutos, el agente termina con un
  error, para que systemd u OpenRC lo arranquen de nuevo.
* **Un informe que el maestro rechaza.** Cuando el maestro rechaza un informe por inaceptable (HTTP 400 o 422), sus registros se descartan, pero sus
  dispositivos se vuelven a enviar con un informe posterior (como máximo 3 veces por hora, para que un dispositivo que el propio maestro rechaza no
  haga que cada informe sea rechazado).

Qué se comprobó y cómo (verificado con pruebas automatizadas contra el código de ingesta real y un oyente local, no en un enlace WAN real ni con el
servicio instalado): un arranque sin nada escuchando en la dirección del maestro, un reinicio en medio de una caída, la cola en su límite de tamaño y
antigüedad, un 401 al arrancar, una parada planificada. El valor predeterminado de 512 MiB y el tiempo de puesta al día tras una caída larga no están
medidos.

### Windows y macOS

Todavía no hay instalador de agente para Windows ni macOS. `packaging/install.sh` es solo para Linux (systemd, OpenRC o `--no-service`). El script de
Windows `packaging/install.ps1` no se ha verificado, y no hay una versión firmada para Windows, así que hoy no podemos dar soporte a un agente en
Windows. En macOS (o en cualquier otro sitio) puede descargar el programa y ejecutar `denis agent ...` a mano como arriba, pero no hay configuración de
servicio y la captura necesita permisos de administrador; estas vías no se han probado para agentes. Para un sitio sin una máquina Linux, ejecute el
agente en un pequeño equipo Linux o en Docker en la red del sitio.

* Cada agente tiene **su propio token, ligado a su id**; un token no puede hablar por otro agente. Revóquelo con
  `denis agent-token revoke --id branch-1` (o en la pestaña **Sitios**): el agente queda cortado de inmediato.
* Los agentes solo hacen conexiones *salientes*. Envían cambios cada 15 s y conservan los datos sin enviar en la cola del disco (vea arriba) mientras el maestro está inaccesible.
* **El puerto de ingesta habla el mismo HTTPS que la consola** (la CA local de DENIS o su propio certificado; consulte
  [HTTPS](#acceder-a-la-interfaz-de-forma-segura-https-está-activado-de-forma-predeterminada)), y el agente fija la CA del maestro con `--master-ca` / `--master-ca-pem`. A través de
  Internet, sigue mereciendo la pena añadir una regla de cortafuegos que limite el puerto a las direcciones de los agentes, o una VPN
  (WireGuard/Tailscale/túnel SSH). Los tokens erróneos repetidos desde una dirección se limitan; un token válido nunca se rechaza por su dirección.
* El oyente también puede activarse desde la consola (*Ajustes → Captura → Interfaz de red*, «Aceptar agentes remotos en»); como la elección de
  interfaz, necesita un reinicio para tener efecto.
* Dé a cada sitio su propio periodo de aprendizaje; el maestro lo gestiona automáticamente.
* **Ajuste el reloj del agente** (NTP). El maestro descarta registros fechados más de 1 hora por delante de su propio reloj o con más de 7 días de
  antigüedad, y la página Estado nombra al agente cuyos registros se descartan por ese motivo. Una hora de dispositivo anterior al año 2000 (una placa
  sin reloj con batería informa 1970) se sustituye por la hora del maestro y se cuenta igual; la «última vez visto» de un dispositivo nunca retrocede
  por un informe de un agente.
* **Los dispositivos nuevos de un agente** cuentan contra los mismos límites que los propios del maestro: como máximo 50 000 dispositivos por sitio y,
  después de la primera hora del sitio (su primera sincronización completa), como máximo 2000 dispositivos nuevos por minuto. Un sitio que se acerca a
  los 50 000 (90 %) recupera espacio por sí solo: una vez por hora DENIS elimina los dispositivos de ese sitio que no se vieron en 30 días y a los que
  nada hace referencia (sin nombre, responsable, estado ni nota, sin alerta ni suceso, sin acción de aplicación, sin formar parte de un dispositivo con
  varias interfaces, no nombrado por una regla, excepción, vigilancia o la lista de no tocar). Un dispositivo visto una sola vez (durante como
  máximo un minuto) se va a los 7 días, también cuando tiene su alerta de dispositivo nuevo y nada más (desde la 4.10.1; la alerta
  se va con él): las direcciones de hardware inventadas dejan dispositivos así, y antes mantenían lleno un sitio hasta que sus alertas
  llegaban al final de la retención. Un dispositivo con cualquier otra alerta permanece. Un dispositivo así vuelve como nuevo si se ve otra vez.
  Un sitio por debajo de esa marca nunca se toca.
* **Eliminar un sitio no revoca el token de su agente.** Si el agente sigue en marcha, su siguiente informe registra de nuevo el sitio; DENIS escribe
  entonces `agent.site_recreated` en el registro de auditoría y en el registro, y limita los dispositivos nuevos del sitio a 2000 por minuto desde su
  primer informe. Revoque también el token si el agente no debe informar.
* **Una configuración de agente en dos máquinas** (una máquina virtual o imagen de tarjeta SD copiada): el maestro nota dos ejecuciones de un id de
  agente que se turnan, registra «two collectors report as agent ...» y sigue reconociendo como duplicado un lote reenviado de cualquiera de las dos.
  Dé de alta la copia como un agente propio. El maestro también registra cuando la secuencia de informes de un agente tiene un hueco (lotes que el
  agente descartó); tras 20 intentos fallidos un agente descarta los registros de tráfico de un lote pero vuelve a enviar sus dispositivos. Dé al sitio
  su **zona horaria** en la página Sitios para que las reglas por hora del día (`unusual_hours`) usen la hora local del sitio, no la del maestro.
* Un informe se comprueba en tamaño al llegar (como máximo 32 MB, y un número fijo de dispositivos, ventanas de tráfico, etc.); consulte
  [Seguridad](security.md#qué-acepta-un-maestro-de-un-agente).
* **Rangos privados solapados.** Dos sitios pueden usar ambos 10.0.0.0/24: un dispositivo es `(sitio, MAC)`, así que sus dispositivos nunca se
  mezclan. Vincule cada switch y cada conector de aplicación a su sitio (Red → Equipos y Ajustes → Política de respuesta muestran **Sitio** cuando hay
  dos o más sitios), para que DENIS nunca actúe sobre un dispositivo de un sitio a través del cortafuegos del otro. Los no vinculados siguen
  funcionando pero se marcan como «No vinculado a un sitio» y necesitan una advertencia marcada para bloquear. Consulte
  [Conceptos](concepts.md#qué-es-un-dispositivo-sitio-vlan-mac).
* No apunte un segundo recolector a una red que el propio maestro ya captura: cada dispositivo aparecería dos veces
  ([Conceptos](concepts.md#visibilidad-qué-se-puede-ver-desde-dónde)).

## MSP: conservar una copia de las copias de seguridad de un cliente

Si ejecuta una instalación de DENIS por cliente y las gestiona, puede hacer que la instalación de cada cliente envíe además sus propias copias
programadas a su maestro, para que siga teniendo la lista de dispositivos de ayer (y todo lo demás de la base de datos) si un cliente sufre alguna vez un
ransomware, sin necesitar ningún acceso entrante a su red.

En su maestro (el del MSP), emita para el cliente un token igual que para un agente; esto solo concede subidas de copias de seguridad, nada más, salvo
que también lo configure como agente informante:

```bash
denis run --ingest-listen 0.0.0.0:8081   # if not already running for agents
denis agent-token issue --id customer-a --label "Customer A"
```

En la instalación propia del cliente:

```bash
DENIS_BACKUP_TOKEN=dat_… denis run --backup-upstream https://YOUR-MSP:8081
```

* Sus copias programadas locales (*Ajustes → Datos → Copias de seguridad*) no se ven afectadas. **Con qué frecuencia se le envía además la más
  reciente** es un horario aparte que fija el propio cliente (*Ajustes → Datos → Programación de copias*, «Envío a su MSP»): solo manualmente, cada 8, 12 o
  24 horas, o cada 7 días, con independencia de su horario local de copias, y solo se muestra cuando está configurado `--backup-upstream`. Por sí solo
  nunca desencadena una copia nueva; solo envía la que ya sea la más reciente cuando toca.
* La copia que se le envía es solo la base de datos (4.9.0): nunca contiene el almacén de control del cliente (operadores, los hashes de sus contraseñas
  y segundos factores, enlaces de clientes y claves de firma), que sus copias locales sí llevan. Restaurar su copia recupera solo su base de datos; los
  operadores los restauran desde su propia copia local (consulte [Operaciones](operations.md#copia-de-seguridad-y-restauración)).
* En su lado quedan en `backups/from-agents/customer-a/`, junto a las copias de su propia base de datos, con los mismos nombres, pero con su propia
  retención: **cuántas subidas de un cliente determinado conserva** es un ajuste suyo (*Ajustes → Datos → Programación de copias*, «Copias de clientes que
  conservar», 10 de forma predeterminada; las subidas se enumeran en la tarjeta *Copias de seguridad*), sin relación con el `keep` local de ese cliente.
  La subida más reciente de cada día (UTC) se conserva primero, para tantos días como permita el número, y solo los huecos
  sobrantes van a otras subidas de esos días (4.10.1). Así, muchas subidas en un día nunca eliminan la única copia de un día
  anterior mientras haya huecos para ambas. Con el valor predeterminado de 10 y una subida al día tiene diez días; con un número 1
  solo está la más reciente, así que conserve al menos unas cuantas.
* **No para un cliente con PostgreSQL.** Usted solo recibe copias SQLite. Una instalación PostgreSQL iniciada con
  `--backup-upstream` lo dice en su registro al arrancar y en su página Estado y no envía nada (4.10.1; las versiones anteriores
  lo intentaban y el MSP rechazaba cada subida). Su servidor PostgreSQL necesita su propia copia en otro lugar.
* La dirección debe empezar por `https://` (4.10.1) o ser este equipo. Cuando su maestro sirve el certificado de su propia
  autoridad local, dé al cliente su `ca.pem` y añada `--backup-upstream-ca <file>`; esa es entonces la única autoridad en la
  que se confía para la subida. Con una dirección `http://` sin cifrar DENIS arranca, no envía ninguna copia y lo dice en su
  registro y en Estado; `--backup-upstream-allow-plain-http` lo acepta cuando la transporta una VPN o un túnel de confianza. No
  se sigue ninguna redirección.
* Un cliente con `--backup-upstream` definido pero sin un MSP accesible solo registra una advertencia y conserva su copia local; nada de su propia
  instalación depende de que usted esté accesible.
* Esto es independiente de si ese cliente además informa en vivo como agente (`denis agent`): las copias pueden llegarle aunque su maestro funcione por
  completo aislado en todo lo demás.

## MSP: dispositivos y alertas en vivo desde el maestro propio de un cliente

Más allá de las copias de seguridad, el maestro propio de un cliente (no solo un agente ligero) puede retransmitir también a su maestro sus dispositivos
y alertas ya puntuadas, en vivo, de modo que aparece en su **Vista MSP** (Ajustes → Vista de MSP) junto a todos los demás clientes, cada uno separado
por el [acceso a sitios](tour.md#vista-msp-opcional).

```bash
denis run --ingest-listen 0.0.0.0:8081   # on your (the MSP's) master, if not already running
denis agent-token issue --id customer-a --label "Customer A"
```

En el maestro propio del cliente:

```bash
DENIS_REPORT_TOKEN=dat_… denis run --report-to https://YOUR-MSP:8081
```

**Desde la 4.10.0, un cliente que usted gestiona no necesita nada de esto.** Cuando el cliente se empareja con una invitación (consulte
[Gestión por un MSP](msp-management.md#el-estado-del-espejo)), el emparejamiento activa el espejo: el maestro del cliente envía los mismos dispositivos y
alertas a la dirección del enlace, con el token que guardó el emparejamiento (tipo `msp_relay`, bajo el id de retransmisión del cliente, así que su
recuento de licencias lo reconoce). Sin token que emitir a mano, sin archivo de entorno, sin `--report-to` y sin reiniciar. `--report-to` se mantiene
para un cliente que refleja sin ser gestionado, y sigue funcionando como antes en las instalaciones existentes; se usa en lugar del enlace cuando hay
ambos. Todo lo que sigue vale para los dos.

**Cuidadoso con el ancho de banda por diseño**: esto se construyó específicamente para que un cliente grande nunca signifique un flujo de tráfico
grande y constante:

* **Los dispositivos se envían solo cuando de verdad cambiaron** (comparados por contenido, ignorando campos volátiles como «última vez visto»), no
  todo el registro en cada ciclo: un cliente con 1000 dispositivos que no están cambiando no envía casi nada en la mayoría de los ciclos. Cada 6 horas
  se hace una resincronización completa en cualquier caso, así que nada se desvía en silencio.
* **Un ciclo en el que no cambió ningún dispositivo no lee el registro** (4.7.0). La base de datos del cliente mantiene una revisión de su registro de
  dispositivos (esquema V75) que cambia cada vez que se añade, cambia o elimina un dispositivo o sus detalles. Mientras sea la que la retransmisión vio en
  su último ciclo, la retransmisión no carga ni compara los dispositivos en absoluto; sigue enviando las alertas nuevas. Esto ahorra trabajo en el maestro
  del cliente, no tráfico: lo que se envía es lo mismo. Un dispositivo que se vuelve a ver también cuenta como cambio (las horas de «última vez visto» de
  sus direcciones forman parte de lo que se envía), así que en una red con mucha actividad la mayoría de los ciclos todavía leen el registro; el ahorro es
  mayor en redes tranquilas y en momentos de calma.
* **Su maestro nota cuando su copia deja de seguir a la del cliente** (4.7.0). Cada lote de dispositivos lleva una revisión que sigue a la anterior; su
  maestro guarda la última por cliente. Cuando un lote no la sigue (su maestro se restauró desde una copia, u otro maestro responde en la misma dirección),
  su maestro acepta igualmente el lote y pide el registro completo, y el maestro del cliente lo envía en su siguiente ciclo en lugar de esperar a la
  resincronización de seis horas. Las alertas no entran en esto: conservan su propio cursor, así que las alertas que su maestro perdió en una restauración no
  se vuelven a enviar. Ambas partes entienden la forma antigua: un maestro de cliente anterior a la 4.7.0 no envía revisión y se toma como antes, y un maestro
  suyo anterior a la 4.7.0 nunca pide, así que el maestro del cliente se atiene a la resincronización de seis horas.
* **Las alertas se envían solo a partir de un cursor** (las que todavía no ha recibido): inherentemente un número pequeño, por muchos dispositivos que
  tenga un cliente.
* **Una alerta elevada actualiza su copia (4.9.0).** Cuando el maestro del cliente eleva la gravedad de una alerta que ya envió (la regla de túnel, consulte
  [reglas de detección](detection-rules.md)), envía un registro de actualización en el campo aditivo `raised` de la carga útil (la alerta tal como
  está ahora: el mismo tipo, dispositivo y hora, la gravedad y puntuación nuevas, los motivos con la línea añadida y `raw_details.raised`). Su maestro eleva
  en su sitio su propia copia de esa alerta, con las mismas reglas que las del cliente (solo mientras está abierta por su lado, una vez, nunca a la baja) y con
  una entrada *elevada* en su historial, de modo que se avisa a sus canales y exportaciones como se describe en [alertas](alerting.md). Nunca guarda una
  segunda alerta por ello; cuando su maestro no tiene copia (el dispositivo aún no estaba guardado), guarda la alerta tal como está ahora. Una elevación
  escrita mientras el enlace estaba desactivado no se envía más tarde, como las alertas de ese periodo. Ambas partes entienden la forma antigua: un maestro
  de cliente anterior a la 4.9.0 no envía el campo `raised`, y su maestro anterior a la 4.9.0 lo ignora, así que su copia conserva la primera gravedad
  (verificado con pruebas dentro del proceso contra un MSP simulado en loopback).
* **Los hallazgos y el cumplimiento no se envían nunca.** Una vez reflejado el registro de un cliente, su maestro los calcula él mismo igual que ya hace con
  sus propios dispositivos locales; enviarlos por separado sería tráfico redundante.
* El ciclo predeterminado es de **60 segundos**, deliberadamente no tan frecuente como la actualización en pantalla de la propia consola (que de todos modos
  nunca sale del enlace entre el navegador y el maestro local). Cámbielo con `--report-to-interval` si lo quiere aún menos frecuente.
* **`--report-to` debe ser `https://`.** Una dirección `http://` sin cifrar se rechaza salvo que sea esta máquina o que indique además
  `--report-to-allow-plain-http` (para una VPN o túnel de confianza); `--report-to-ca` confía en la autoridad de certificación propia de su MSP. Una dirección
  rechazada se registra y la retransmisión queda desactivada; el DENIS del cliente arranca igualmente con normalidad.
* **Cuando el maestro del cliente además está emparejado para la gestión por un MSP, `--report-to` debe nombrar la misma dirección que el código de enlace
  (4.7.0).** La retransmisión envía solo al MSP con el que está emparejado el enlace, y compara esquema, host y puerto tal como están escritos: un nombre de
  host y su dirección IP, un nombre interno y uno público, u otro puerto reenviado son direcciones distintas. Un maestro que retransmitía a
  `https://10.8.0.1:9000` por una VPN mientras su código de enlace dice `https://msp.example:9000` deja de retransmitir tras la actualización a la 4.7.0. Su
  registro dice una vez `MSP relay stopped (other_msp): --report-to names https://10.8.0.1:9000, but this master is paired with the MSP at
  https://msp.example:9000 (the address in its link code)`, la consola del cliente dice *No informa* en su página MSP con ambas direcciones, y
  `GET /api/msp-link` da `relay_held: "other_msp"` y `relay_addresses` (solo esquema, host y puerto, nunca un nombre de usuario, una ruta ni un token). En su
  lado, el sitio del cliente deja de cambiar. Para arreglarlo, reinicie el maestro del cliente con `--report-to` puesto en la dirección que el registro nombra
  para el MSP emparejado (si esa dirección no es accesible desde el cliente, hágala accesible, por ejemplo mediante resolución de nombres dentro de la VPN; o
  cree un código de enlace nuevo con `--url` puesto en la dirección a la que llega el cliente y vuelva a emparejar). Las alertas generadas entretanto se
  conservan y se envían cuando las direcciones coincidan. Consulte [Gestión por un MSP](msp-management.md).
* **Cada máquina de cliente es un sitio propio en su maestro.** Un maestro de cliente que retransmite varios de sus propios agentes aparece como un subsitio
  por agente (como máximo 256 por cliente). Las restricciones de acceso que ponga en el sitio del cliente se copian a sus subsitios y solo se endurecen, nunca
  se amplían ni las elimina una sincronización posterior. Los dispositivos que el cliente envió antes de la 4.0.2 se adoptan en el subsitio nuevo, sin contarse
  dos veces. Consulte [Seguridad](security.md#qué-acepta-un-maestro-de-un-agente) para lo que acepta su maestro de una retransmisión.
* Esto **no** sustituye a `--backup-upstream` de arriba: ejecute ambos si quiere visibilidad en vivo *y* una copia de seguridad; son independientes y uno no
  requiere el otro.

## MSP: gestión remota del maestro propio de un cliente

La retransmisión de arriba solo refleja. Con la [gestión por un MSP](msp-management.md), sus técnicos pueden además **abrir la consola del cliente desde la
suya y trabajar en ella**, en el nivel que permita el cliente. Un resumen de lo que tiene que proporcionar; la página enlazada tiene los pasos y los límites.

* **En su maestro**: `--ingest-listen` accesible para los clientes por HTTPS (ellos marcan hacia él, en el cliente no escucha nada), `--public-url` para su
  propia consola y un operador por técnico con un segundo factor (una aplicación de autenticación, o una clave de acceso con `--public-url`).
* **Un dominio de portal**, separado del de su consola, para las consolas de los clientes: una dirección por cliente (`acme.portal.example`). Hace falta: un
  **certificado comodín** para `*.portal.example` que presente el oyente (o el proxy inverso de delante), un **registro DNS comodín** para él y
  `denis msp portal --domain portal.example` (o la página de operador). DENIS no solicita certificados. Con un proxy inverso, reenvíe la cabecera `Host`
  original. Con el oyente propio de DENIS, use `--tls-cert`/`--tls-key` (o la carga desde la consola) con un certificado cuyos nombres incluyan la dirección de
  su consola y `*.portal.example`; la CA local generada solo avala los nombres propios de la consola. Servir a los clientes en el dominio propio de su consola
  es posible tras un reconocimiento explícito y es menos seguro: consulte la página.
* **En el maestro del cliente**: nada más que una versión con la 4.1, una conexión HTTPS saliente a su dirección de ingesta y un administrador que lo empareje
  (Ajustes, MSP, o `denis msp-link connect`). `--no-msp-management` desactiva la función para un proceso. Un cliente detrás de una CA privada da a su maestro
  la CA con `--report-to-ca`.
* **Alta disponibilidad**: solo el nodo activo de un par se conecta (lado del cliente) o sirve el canal (lado del MSP).

```bash
denis msp portal --domain portal.example
denis msp customer add acme --name "Acme" --host acme.portal.example --url https://msp.example:8081
denis operator grant alex default editor && denis msp customer grant alex acme editor
```

## Una o más interfaces de puerto espejo para ver los flujos de toda la red

`--flows` solo ve el tráfico que cruza la interfaz en la que escucha DENIS (consulte
[Conceptos](concepts.md#visibilidad-qué-se-puede-ver-desde-dónde)). Normalmente eso significa una instancia de `denis` separada en el propio router, o en un
puerto espejo (SPAN). `--mirror-iface` permite que una sola instancia haga también eso, en una máquina, junto a su descubrimiento habitual:

```bash
denis run --iface eth0 --mirror-iface eth1
```

* `--iface` (`eth0` arriba) no cambia respecto a hoy: barridos ARP, escaneos de puertos, todo lo que hace el descubrimiento. Siempre hay exactamente una de
  estas: es de donde sale «la subred».
* `--mirror-iface` (`eth1` arriba) es solo de captura: nunca se sondea, nunca se usa para el descubrimiento, nunca necesita una dirección IPv4 propia (un
  puerto de destino de espejo/SPAN normalmente no la tiene; por eso `denis interfaces` la enumera por separado). Se decodifica en la misma contabilidad de
  flujos que `--iface`, correlacionada con dispositivos ya conocidos por la dirección MAC; el tráfico de un dispositivo que DENIS todavía no ha descubierto se
  descarta hasta que el descubrimiento (en `--iface`) lo encuentra. Implica `--flows`.
* **Repetible**: pase `--mirror-iface` más de una vez para más de una interfaz espejo, por ejemplo una por VLAN, cada una en su propio puerto espejo/SPAN de
  switch conectado a su propia tarjeta de red del mismo servidor. Todas alimentan la misma contabilidad de flujos y el mismo registro de dispositivos; no hace
  falta ningún proceso agente aparte solo para ver varias VLAN desde un equipo. (Lo que esto **no** hace es ejecutar un descubrimiento independiente por VLAN:
  para eso sigue haciendo falta `denis agent`, uno por red, si cada VLAN necesita su propio barrido ARP y su propia subred de dispositivos conocidos.)
* **`--mirror-subnet <CIDR>`** (repetible) informa a DENIS de una subred que no puede ver por sí mismo. Un espejo en la *misma* subred o VLAN que `--iface` no
  necesita nada más: ese rango ya se conoce. Pero un espejo que lleva una VLAN **distinta** (el motivo habitual para añadirlo) normalmente no tiene una
  dirección IPv4 propia de la que detectar automáticamente su rango, y sin que se le diga, DENIS no puede distinguir el tráfico de esa VLAN del «ruido
  aleatorio de internet»: ni el tráfico entre dispositivos de ella ni su tráfico hacia internet se reconocen como de un dispositivo local, así que la
  contabilidad de flujos y la decodificación de protocolos industriales no producen nada para ella, en silencio y sin error. Si una interfaz espejo *sí* tiene
  dirección propia, su subred se añade automáticamente; `--mirror-subnet` solo hace falta cuando no. DENIS registra una advertencia al arrancar cuando una
  interfaz espejo no tiene ninguna de las dos cosas.

```bash
denis run --iface eth0 --mirror-iface eth1 --mirror-subnet 10.20.0.0/24
```

Cableado típico: el enlace ascendente del switch hacia el router o cortafuegos se refleja a un puerto libre del switch, conectado a una segunda tarjeta de red
(o a un adaptador USB-Ethernet) del mismo servidor que ya ejecuta DENIS.

**DENIS no se detiene por una tarjeta de red.** Un puerto espejo sin enlace mientras arranca el switch, un adaptador USB desenchufado, una errata en
`--mirror-iface` o un permiso de captura que falta (`CAP_NET_RAW`) nunca impiden que DENIS arranque: la consola, la base de datos, las alertas y todas las demás
interfaces siguen funcionando, y DENIS reintenta la interfaz por sí solo (cada pocos segundos, algo más cuando sigue fallando; cada cinco minutos cuando falta
un permiso). Cada interfaz tiene su propio estado en la página Estado: *capturando*, *sin tráfico* (un espejo tranquilo no está roto), *sin enlace*, *ausente*,
*error de captura* o *apagada*, con sus contadores, último paquete y último error, y un botón **Volver a comprobar**. Cuando la interfaz principal no está
lista, los barridos de red y los escaneos de puertos la esperan, y también la comprobación de «el dispositivo se quedó en silencio» (un espejo desenchufado no la
pausa). Un hilo de captura que espera porque el lado de la base de datos va retrasado no se comunica como averiado. Los totales de captura de la página Estado
(y `denis_capture_dropped_packets`) cuentan desde el arranque, incluidas las interfaces retiradas entretanto. Se envía una notificación cuando una interfaz no
ha funcionado durante su periodo de gracia (60 segundos para la interfaz principal, 120 segundos para un espejo, configurable de 30 segundos a 60 minutos en
Ajustes → Captura) y otra cuando vuelve a funcionar.

**Ajustes → Captura → Interfaz de red** elige la interfaz de descubrimiento (se aplica tras un reinicio). No puede ser una de las interfaces espejo, y DENIS
nunca elige una interfaz espejo cuando escoge automáticamente la principal. Guardarla nunca cambia las interfaces espejo. En **Interfaces de captura** un
administrador añade, apaga, enciende y quita interfaces espejo; esto se aplica de inmediato, sin reiniciar, y la subred propia de un espejo que tiene dirección
sigue de inmediato. El primer cambio allí guarda la lista, y desde entonces la lista guardada sustituye a `--mirror-iface` (una interfaz quitada allí no vuelve
desde la orden de arranque del servicio). La interfaz principal no puede quitarse allí. Una interfaz cuya captura no se detuvo al quitarla no puede volver a
añadirse hasta que esa captura haya terminado.

**Ajustes → Captura → Redes supervisadas** enumera todas las subredes que DENIS trata como propias: las subredes propias de las interfaces (no pueden quitarse),
los valores de `--mirror-subnet` («línea de órdenes») y las añadidas allí. Añadir o quitar una necesita la contraseña de administrador, se aplica de inmediato y
se audita. Un valor de `--mirror-subnet` quitado allí queda desactivado aunque la orden de arranque todavía lo nombre, y puede volver a activarse (también un
valor de línea de órdenes que no se aceptaría si se escribiera allí). Una red supervisada nunca se barre (los barridos, pings y escaneos de puertos solo
alcanzan hosts dentro de la subred propia de la interfaz principal, y para IPv6 sus propios prefijos; la excepción es un único dispositivo conocido que se
vuelve a escanear a petición, según lo permitan los interruptores de sondeo de su red), nunca amplía lo que puede tocar una acción de aplicación y nunca se
aprende del tráfico: las líneas «vista pero no supervisada» son solo pistas. Los rangos que solo representan otras direcciones (IPv4 mapeadas, NAT64, solo de
descarte, IPv6 de ámbito de sitio) y los rangos IPv4 que cubren 169.254.0.0/16 se rechazan. En Avanzado, una red IPv4 puede asignarse a la interfaz de captura
que la ve; las reclamaciones de direcciones de ella vistas en otra interfaz no se aceptan entonces. Una red que es, o cubre, la subred propia de otra interfaz de
captura no puede asignarse (esa interfaz ya no aceptaría reclamaciones de su propia red).

**¿Necesito un segundo cable en cada segmento detrás de un router?** No para la visibilidad pasiva: un espejo de una VLAN o segmento (y la subred de ese
segmento en Redes supervisadas) basta para ver sus dispositivos y tráfico. El descubrimiento activo (barridos ARP, escaneos de puertos) solo se ejecuta en la
subred propia de la interfaz principal, así que un segmento enrutado solo se ve a través de su espejo; escanearlo activamente necesita una interfaz (o un
agente) en esa subred.

Un espejo que llega por la red (VLAN RSPAN, ERSPAN, VXLAN de AWS o Azure) se trata en [Espejo por túnel](tunnel-mirroring.md).

**Nunca refleje el mismo tráfico a dos interfaces.** Los recuentos de flujos de las interfaces se suman, así que unos espejos solapados cuentan cada byte dos
veces. Estado avisa cuando dos fuentes parecen idénticas; consulte [No solape sus espejos](tunnel-mirroring.md#no-solape-sus-espejos). Cuando no
pueda evitarse, consulte la unificación de copias entre interfaces en [Paquetes duplicados de un espejo](#paquetes-duplicados-de-un-espejo). Para ver la VLAN de
una trama reflejada (se registra en el dispositivo como prueba y se usa para anotar los conflictos de direcciones entre VLAN), la interfaz de captura debe
recibir la etiqueta 802.1Q en la trama: en una tarjeta de red Linux que la elimina, `ethtool -K <iface> rxvlan off`.

### Descarga de recepción (GRO/LRO) en la interfaz de captura

La mayoría de las tarjetas de red y controladores combinan paquetes TCP consecutivos de una conexión en una sola trama grande antes de que el sistema operativo los
vea (GRO, descarga de recepción genérica, en el núcleo; LRO, descarga de recepción grande, en la tarjeta). Eso ahorra trabajo a un servidor, pero un sensor
captura entonces tramas de hasta 64 KB que nunca estuvieron en el cable: los límites reales de los paquetes desaparecen, y los decodificadores industriales, que
leen los mensajes paquete a paquete, pueden perder o leer mal órdenes. Desactive ambos en cada interfaz de captura (la principal y cada espejo):

```bash
sudo ethtool -K <iface> gro off lro off
ethtool -k <iface> | grep -E 'generic-receive-offload|large-receive-offload'   # both "off"
```

El ajuste se pierde al reiniciar. Consérvelo con la configuración de red de su distribución, por ejemplo una línea
`post-up /usr/sbin/ethtool -K <iface> gro off lro off` bajo la interfaz en `/etc/network/interfaces`, un ajuste de `ethtool` en NetworkManager
(`nmcli connection modify <name> ethtool.feature-gro off ethtool.feature-lro off`), o una pequeña unidad de systemd que ejecute la orden cuando la interfaz esté
activa. Deje también la longitud de captura en su valor predeterminado.

DENIS nota por sí mismo las tramas combinadas: una trama más larga de lo que puede llevar la red de la interfaz (su MTU más la cabecera Ethernet, dos etiquetas
VLAN y la suma de verificación) en una interfaz con una MTU estándar (1500 o menos) se cuenta por interfaz
(`denis_capture_oversize_frames_total{iface}` en `/metrics`, «más grandes de lo que lleva la red» en la página Estado), y la página Estado avisa mientras sigan
llegando esas tramas. Las tramas salientes propias de DENIS no se cuentan (la descarga de segmentación las hace parecer grandes antes de que la tarjeta las
divida). En una interfaz con tramas jumbo, o donde no se puede leer la MTU, no se hace esa comprobación. Los mismos contadores muestran las tramas que la captura
cortó y las tramas IPv4, ARP o IPv6 cuya cabecera no se pudo leer.

### Paquetes duplicados de un espejo

Una sesión SPAN que refleja ambas direcciones de dos puertos que hablan entre sí entrega a DENIS cada paquete entre ellos dos veces, con unos microsegundos de
diferencia. De forma predeterminada DENIS **cuenta** estas copias por interfaz de captura (Ajustes > Captura > Paquetes duplicados) y no elimina ninguna; Estado
avisa cuando más del 5 % de los paquetes de una interfaz son copias, y la sección Visibilidad muestra la proporción por fuente. Arréglelo en el switch cuando
pueda: refleje una dirección por puerto, o la VLAN en lugar de sus puertos.

Cuando no se pueda cambiar el switch, un administrador puede poner **Eliminar copias** para esa interfaz en Ajustes > Captura > Eliminación de duplicados por
interfaz. Nunca es el valor predeterminado, se configura por interfaz, y guardarlo pide una confirmación, porque una copia eliminada no la analiza nada. Con ello,
el hilo de captura descarta la segunda copia de un paquete vista dentro de la ventana (2 ms de forma predeterminada) antes de analizarlo:

* Una copia es el mismo paquete IP (direcciones, puertos, números de secuencia, los primeros 64 bytes de contenido); el TTL, DSCP y VLAN pueden diferir. Una
  retransmisión real suele llegar cientos de milisegundos después. Los paquetes cuyos bytes no pueden demostrar que son copias se cuentan pero nunca se
  eliminan: todo paquete IPv6 (IPv6 no tiene ID de paquete, así que una retransmisión rápida o un datagrama repetido se ven igual), los paquetes IPv4 con ID 0, los datagramas UDP sin suma de comprobación que llevan más de 64 bytes,
  los segmentos TCP sin carga (confirmaciones duplicadas) y los fragmentos IP. En la práctica, la eliminación se aplica a los paquetes IPv4.
* Los mensajes industriales (GOOSE, Sampled Values, PROFINET, TCP y UDP en un puerto industrial) nunca se eliminan: ninguna orden industrial se pierde por la
  eliminación de duplicados. Se cuentan aparte.
* Una copia que llegó por otro enlace (otras direcciones Ethernet u otra VLAN, como a ambos lados de un router) se cuenta pero se conserva: lleva la prueba de
  capa 2 del dispositivo de ese lado.
* Ponga una interfaz en **Desactivado** para dejarla por completo fuera («no deduplicar»).

**Válvula de seguridad.** Si más del 60 % de los paquetes que una interfaz examinó en una comprobación (al menos 2000 paquetes, comprobado cada 5 segundos) se
eliminarían como copias (un flujo duplicado es un 50 %, así que más apunta a un bucle de espejo o a paquetes que solo se parecen), o su tabla tiene que desechar
más del 10 % de sus paquetes cuando todavía podían tener copias, DENIS devuelve de inmediato esa interfaz a solo contar, guarda ese cambio, escribe
`capture.dedup.auto_off` en el registro de auditoría y avisa en Estado hasta que un administrador vuelva a fijar el modo de la interfaz.

**Dos interfaces con el mismo tráfico.** Con **Unificar copias entre interfaces de captura** activado, una interfaz además busca un paquete en las tablas de las
interfaces de rango superior: la marcada como «conservar la copia de esta interfaz» primero, después la interfaz principal, y luego por nombre (como máximo
cuatro). Una interfaz configurada para eliminar copias descarta un paquete que una de rango superior ya entregó dentro de la ventana; una que solo cuenta, lo
cuenta. La de rango más alto nunca descarta un paquete por otra, así que un paquete nunca se descarta en ambas. Cuando el hilo de la interfaz de rango superior
todavía no ha llegado a su copia, pasan las dos: la unificación puede perder una copia, nunca pierde un paquete. Funciona solo dentro de un proceso de DENIS; las
copias entre el agente de un sitio remoto y el maestro no se unifican, y la estimación de solapamiento (`W_SOURCE_OVERLAP`) sigue comunicándolas.

**Coste y memoria.** Cada interfaz que cuenta mantiene una tabla fija de 65 536 paquetes (1 MiB, asignada una vez), así que 17 interfaces ocupan 17 MiB; es
memoria de captura, aparte del límite de las reglas de detección. Medido con `cargo run --release --example capture_dedup_bench` en un portátil Apple de la serie
M: unos 49 ns por trama para toda la ruta en `observe` y en `on`, con o sin unificación (el analizador cuesta unos 64 ns por trama IMIX), lo que es menos del 2 %
de un núcleo a 1 Gbit/s IMIX (350 000 paquetes por segundo).

`/metrics` tiene `denis_capture_duplicates_total{source}`, `denis_capture_dedup_removed_total{source}`, `denis_capture_dedup_merged_total{source}` y
`denis_capture_dedup_merged_pair_total{source,kept}`.

### Búfer de captura en un espejo con mucho tráfico

El sistema operativo guarda los paquetes capturados en un búfer hasta que DENIS los lee. Cuando DENIS se detiene un momento (un disco ocupado, una ráfaga de
dispositivos nuevos) y el búfer se llena, el núcleo descarta paquetes: aparecen como `denis_capture_dropped_packets_by_iface{iface}` en `/metrics` y como paquetes
descartados en la página Estado. El búfer predeterminado del sistema (unos 2 MiB en Linux, menos en macOS) contiene solo unos milisegundos de un espejo de
1 Gbit/s con mucho tráfico, así que DENIS abre cada interfaz espejo con un búfer de 32 MiB. La interfaz principal conserva el predeterminado del sistema.

`--capture-buffer-mib` (o `DENIS_CAPTURE_BUFFER_MIB`) lo cambia, en MiB de 0 (el predeterminado del sistema) a 1024:

```bash
denis run --iface eth0 --mirror-iface eth1 --capture-buffer-mib eth1=128   # one interface
denis run --iface eth0 --mirror-iface eth1 --capture-buffer-mib 64          # every capture interface
DENIS_CAPTURE_BUFFER_MIB=eth1=128,eth2=64 denis run ...                     # several, in the environment
```

Un valor para una interfaz nombrada prevalece sobre uno sin nombre; cuenta el último valor dado. El búfer ocupa esa memoria por interfaz. Si el sistema rechaza el
tamaño (un límite de memoria), la interfaz se abre con el predeterminado del sistema y DENIS registra una advertencia. En macOS el sistema limita por sí mismo el
búfer (`sysctl debug.bpf_maxbufsize`).

`--capture-batch-ms` está desactivado de forma predeterminada. Con él, las interfaces espejo salen del modo inmediato y el sistema entrega los paquetes en lotes,
como muy tarde tras esos milisegundos (de 10 a 250). A una tasa de paquetes alta eso significa menos despertares; todavía no se ha medido a velocidad de línea, así
que deje el predeterminado salvo que su propia medición muestre menos paquetes descartados con él. Con el anillo AF_PACKET (el predeterminado en Linux, sección
siguiente) fija el tiempo tras el cual se entrega en su lugar un bloque parcialmente lleno.

### Sistema de captura: el anillo AF_PACKET en Linux

Desde la 4.8.0, DENIS en Linux lee de forma predeterminada cada interfaz de captura mediante su propio **anillo AF_PACKET** (TPACKET_V3): el núcleo pone los
paquetes en memoria que DENIS comparte con él, en bloques de 256 KiB, y DENIS lee un bloque entero cada vez en lugar de pedir cada paquete. Es más rápido que
libpcap (medido en interfaces virtuales, consulte más abajo; en un adaptador real con muy poco tráfico no se vio diferencia de velocidad) y es la base para leer una
interfaz ocupada con varios procesos en una versión posterior. libpcap se mantiene: en macOS y Windows siempre, y en Linux cuando el anillo no se abre (una
interfaz que no es Ethernet, un núcleo anterior a 3.19, un contenedor que lo rechaza) o falla tres veces en diez minutos mientras funciona (una interfaz que se desactiva o se retira no cuenta, y todos los procesos de una interfaz que fallan a la vez cuentan una sola vez); DENIS registra entonces
una advertencia una vez por interfaz y usa libpcap para ella hasta el siguiente arranque.

**Lo que es igual** (documentado: `pcap-linux.c` de libpcap 1.10, leído para esto; verificado donde se nombra una prueba):

* el filtro del núcleo: la misma expresión, compilada por libpcap, con cada aceptación limitada a la longitud de captura de 1600 bytes (documentado); las tramas
  cortadas a 1600 bytes y contadas como truncadas como con libpcap (verificado: `a_frame_is_cut_at_the_snap_length_as_libpcap_cuts_it`);
* la etiqueta VLAN que el núcleo saca de una trama se vuelve a poner como la pone libpcap, así que los resultados de VLAN son iguales (verificado con bloques
  sintéticos: `the_afpacket_ring_reader_gives_the_same_result`, la grabación de referencia con tramas etiquetadas con VLAN e industriales de capa 2 da los mismos
  dispositivos, flujos, operaciones industriales y alertas; verificado en un par veth y en loopback, donde el anillo y libpcap leen los mismos bytes:
  `tests/afpacket_loopback.rs` y la ejecución de laboratorio en `dev/evidence-4-8-0-A5-afpacket.md`);
* la hora de captura de cada paquete (la marca del núcleo, la misma fuente que la de libpcap) y los tres contadores: recibidos, descartados (el anillo estaba
  lleno, como lo cuenta `PACKET_STATISTICS`, más cualquier trama de un bloque que DENIS no pudo leer) y descartados por la interfaz (`rx_missed_errors` y
  `rx_fifo_errors` de `/sys/class/net/<interface>/statistics`, como los cuenta libpcap 1.10; documentado). Un aumento del recuento de descartados se registra como un
  hueco `capture_loss`, como con libpcap (verificado en un par veth con un consumidor retenido).

**Lo que es distinto** (lo que libpcap hace que el anillo no hace, o hace de otra forma):

* **Retraso de entrega.** libpcap en modo inmediato (la interfaz principal) entrega cada paquete enseguida. El anillo entrega un bloque parcialmente lleno como
  muy tarde a los 20 ms en la interfaz principal y a los 100 ms en una interfaz espejo (un bloque lleno, enseguida). La detección trabaja en ventanas de 10
  segundos, así que esto no cambia nada de lo que encuentra (mejor estimación); es un retraso de hasta ese tiempo antes de que se lea un paquete en una línea
  tranquila.
* **`--capture-batch-ms`** fija el tiempo de espera de lectura de libpcap de las interfaces espejo; con el anillo fija en su lugar el tiempo de entrega de un bloque
  parcialmente lleno (de 10 a 250 ms).
* **Tamaño del anillo.** `--capture-buffer-mib` fija el tamaño del anillo; sin él, el anillo es de 4 MiB en la interfaz principal (libpcap: el predeterminado del
  sistema, unos 2 MiB) y de 32 MiB en una interfaz espejo (igual que libpcap).
* **La palabra clave `vlan` del filtro del núcleo.** libpcap compila el filtro para la interfaz activa y puede entonces comprobar una etiqueta VLAN que el núcleo sacó
  de la trama; el filtro del anillo se compila sin eso (documentado). Con una etiqueta ambos aceptan una trama etiquetada por su tipo interno. Con dos etiquetas
  (QinQ) las cláusulas para tramas etiquetadas pueden diferir; las cláusulas adicionales que DENIS añade para las tramas que aún llevan su etiqueta cubren esto solo
  con la contabilidad de flujos activada (mejor estimación: igual en la práctica; no verificado en un enlace troncal).
* **Loopback.** Un socket de paquetes ve cada paquete en `lo` dos veces (saliendo y entrando); el anillo deja fuera la copia saliente con `PACKET_IGNORE_OUTGOING`,
  como hace libpcap (verificado en loopback). Un núcleo anterior a 4.20 no puede, y entonces `lo` se abre con libpcap.
* Los **núcleos anteriores a 3.19** usan libpcap (su TPACKET_V3 tenía un fallo que libpcap sortea; mejor estimación a partir de la propia comprobación de
  libpcap).
* **Solo Linux.** En macOS y Windows no hay anillo; la opción no se ofrece allí.

**Cuán seguros estamos sobre equipo real.** En resumen: verificado en interfaces virtuales y en un adaptador USB en un puerto espejo a una tasa baja (unas 70 a 380
tramas por segundo); todavía no verificado bajo carga, en un enlace troncal de VLAN ni a 10 Gbit/s. En detalle: verificado en un par de interfaces virtuales (veth) en
una máquina virtual Linux (núcleo 6.8, aarch64) y en loopback: las mismas tramas que libpcap, los contadores, el hueco `capture_loss` y una tasa más alta sin pérdidas
que libpcap (registrado en `dev/evidence-4-8-0-A5-afpacket.md`; una cifra de interfaces virtuales, no de una tarjeta). **Verificado en una tarjeta de red real:** un
adaptador USB (controlador `cdc_ncm`) en un puerto espejo de un servidor x86_64 (núcleo 6.8), leído por ambos métodos a la vez durante 30 segundos: el anillo y
libpcap leyeron las mismas 2004 tramas (mismo hash de tramas), sin descartes, y dos minutos de `denis run --passive-only` con cada método no mostraron descartes. Ese
tráfico era muy bajo (unas 70 a 380 tramas por segundo), así que no dice nada sobre la velocidad. **Todavía no verificado:** una tasa por encima de unos cientos de
tramas por segundo (un puerto espejo bajo carga), un enlace troncal de VLAN, una tarjeta cuyas descargas dividen tramas, o un enlace de 10 Gbit/s: allí las descargas,
el tratamiento de VLAN y las marcas de tiempo de la tarjeta pueden diferir (mejor estimación: iguales, ya que el núcleo entrega los mismos paquetes a ambos
sistemas). Si ve una diferencia, cambie el método de captura a libpcap (más abajo) y avísenos.

**Cómo ver qué sistema se usa.** El registro lo dice para cada interfaz cuando se abre, por ejemplo `eth1: capture through the AF_PACKET ring (TPACKET_V3, 128 blocks
of 256 KiB, a block handed over after 100 ms at the latest)` o `eth1: capture through libpcap (capture backend libpcap)`. Estado enumera cada interfaz de captura con su
`backend` (`afpacket` o `libpcap`; en `GET /api/system` bajo `capture.interfaces`), y Ajustes → Captura → Método de captura y procesos muestra el sistema que usa ahora cada
interfaz.

**Cómo elegir.** En Linux, Ajustes → Captura → Método de captura y procesos (la tarjeta bajo *Captura*): *Automático*, *Anillo AF_PACKET (más rápido)* o *libpcap* (un
administrador de toda la instalación; se aplica después de que DENIS se reinicie; en macOS y Windows la tarjeta dice que el servidor captura mediante libpcap y no ofrece
elección). *Automático* no guarda nada: decide `--capture-backend` de la orden de arranque y, si no, el predeterminado integrado (el anillo en Linux); la tarjeta muestra
cuál es ahora («Automático (ahora ...)») y lo dice cuando un cambio guardado espera un reinicio. Lo mismo a través de la API: `PUT /api/interfaces/capture-backend` con
`{"backend": "libpcap"}` o `{"backend": "afpacket"}` (`null`, `{}` o un cuerpo vacío deja que vuelva a decidir la línea de órdenes: «Automático»). En la línea de órdenes,
`--capture-backend libpcap` o `--capture-backend afpacket` (o `DENIS_CAPTURE_BACKEND`); una elección guardada en Ajustes prevalece sobre la opción. Un agente remoto solo
acepta la opción.

### Procesos de captura: una interfaz leída por varios núcleos de procesador (Linux)

Desde la 4.8.0, una interfaz leída mediante el anillo AF_PACKET puede ser leída por **varios procesos de captura** (workers), cada uno en su propio núcleo de procesador. El
núcleo pone los anillos de los procesos en un grupo de reparto (`PACKET_FANOUT`) y da cada paquete a un proceso mediante un pequeño programa de DENIS
(`PACKET_FANOUT_CBPF`):

* los paquetes IPv4 e IPv6 por su **par de direcciones** (origen y destino combinados, así que ambas direcciones de una conversación, todas las conexiones entre los mismos
  dos hosts y todos los fragmentos de un datagrama van al mismo proceso);
* toda otra trama (ARP, LLDP, GOOSE, Sampled Values, PROFINET) por su **par de direcciones MAC**, así que el tráfico industrial de capa 2 de un par de dispositivos se queda
  en un proceso sea cual sea su EtherType;
* una etiqueta VLAN se omite, nunca se cuenta, así que una copia etiquetada y otra sin etiqueta de una conversación caen en el mismo proceso.

Cada proceso mantiene sus propias tablas de las ventanas de 10 segundos (flujos, conversaciones, este-oeste, DNS, nombres, protocolos de enlace entrantes); al final de cada
ventana DENIS combina las partes de los procesos en una sola ventana antes de juzgarla. Los límites son **compartidos**, nunca multiplicados: las tablas de ventana toman sitio
de un presupuesto por interfaz y ventana (como máximo `MAX_KEYS` claves de una familia en total, y lo mismo para las demás; el sitio reservado a las órdenes de control en una
tabla de conversaciones llena se toma clave a clave), las conexiones seguidas entre ventanas (protocolos de enlace) son un recuento para la interfaz, y las puertas que
reducen las observaciones repetidas de un dispositivo son un conjunto con un solo conjunto de topes. Cada proceso mantiene su propia memoria de flujos industriales y de
fragmentos con los límites completos por hilo (un par de direcciones lo lee un proceso; N procesos tienen como máximo N veces 4 MiB de bytes arrastrados y 1 MiB de
fragmentos). El anillo de cada proceso recibe su parte de `--capture-buffer-mib`, pero nunca menos de 4 MiB: una transferencia grande entre dos hosts cae en un anillo, que
entonces contiene solo su parte del tiempo que contenía un anillo del tamaño completo, así que la memoria del núcleo es el mayor de entre el búfer y N × 4 MiB. Vigile
`denis_capture_worker_dropped_total` para ver un proceso que descarta mientras los demás no.

**Los primeros segundos de un dispositivo nuevo (4.9.0).** DENIS escribe los dispositivos nuevos en su base de datos cada dos segundos, y una ventana de flujos se juzga solo
para dispositivos ya escritos. Una ventana que se cerraba en los primeros segundos de un dispositivo solía llegar al análisis antes de esa escritura, y las conversaciones del
dispositivo de esa ventana no se registraban (contadas en Estado como flujos de dispositivos aún no guardados); con un proceso esto ocurría cada vez que un borde de ventana
de 10 s caía en los dos primeros segundos de un dispositivo. Ahora una ventana así espera a la siguiente escritura, como máximo 5 segundos y como máximo 16 ventanas, y
después sigue como antes (verificado en las pruebas; en la prueba veth de la sesión del servidor se perdían 51 conversaciones con un proceso).

**Cuánto se parece a un solo proceso.** Mientras ninguna tabla de ventana esté llena y ningún proceso se atasque, los registros, alertas y pruebas son los de un solo
proceso: la grabación de referencia leída por 2 y 4 procesos (un reparto par y uno desigual) da el mismo texto que un proceso, byte por byte, en las pruebas. Desde la 4.9.0
esto vale también para las reglas que aprenden mientras leen una ventana (`new_port`, `new_destination`): el detector lee los registros de cada dispositivo de una ventana en un
orden fijo (ventana, dirección remota, protocolo, puerto), donde antes los leía en el orden en que los entregaba la tabla de ventanas, y ese orden difería según el número de
procesos y de un arranque a otro (las mismas tramas daban 9, 11 y 7 alertas `new_port` con 1, 2 y 4 procesos en una prueba de la sesión del servidor; una prueba que lee una
ventana en otro orden da ahora las mismas alertas, verificado en las pruebas). Diferencias conocidas (mejor estimación donde lo dice):

* en el límite de una tabla, hasta unos pocos bloques de claves por proceso (como mucho un octavo del límite) quedan sin usar en manos de un proceso, y *qué* claves se
  conservan depende del avance de cada proceso, no del orden de captura;
* una clave que ven dos procesos (un dispositivo con varias direcciones detrás de una MAC, la MAC de un router) ocupa sitio dos veces;
* una parte de ventana que llega después de juzgada su ventana (un proceso que se atascó) se juzga como una ventana propia, así que una regla que cuenta por ventana ve dos
  mitades;
* las puertas comparan horas de procesos cuyos relojes difieren ligeramente, así que qué observación repetida de un dispositivo pasa puede diferir (mejor estimación: rara
  vez, y nunca un primer avistamiento);
* los topes de nombres por dispositivo se aplican por proceso antes de combinar (mejor estimación: un caso límite con un host detrás de muchas direcciones de servidor);
* cuando un proceso termina, su socket deja el grupo y el núcleo reparte las tramas entre los demás hasta que ellos también se detienen; un proceso que termina detiene su grupo
  enseguida, así que esto dura como máximo alrededor de medio segundo;
* las tramas cuya cabecera de red no está en la primera parte del búfer del núcleo (algunas tarjetas y controladores, mejor estimación) se dan todas al primer proceso; la
  comprobación de abajo lo detecta.

Lo que no hace: un par de hosts nunca se reparte entre dos procesos (una transferencia grande entre dos hosts está acotada por la velocidad de un proceso); libpcap no tiene
reparto aquí, así que una interfaz leída mediante libpcap tiene un proceso; con desencapsulado de túnel (`--tunnel-mirror`) el tráfico reflejado llega en un único par de
direcciones exterior, así que tal interfaz mantiene un proceso; en un núcleo sin el reparto BPF clásico (`PACKET_FANOUT_CBPF`, Linux 4.3 y posterior: mejor estimación) o sin
identificadores de grupo únicos (`PACKET_FANOUT_FLAG_UNIQUEID`, Linux 4.12 y posterior: mejor estimación), la interfaz mantiene un proceso y el registro dice por qué. La
tabla de duplicados (`capture_dedup`) es una por proceso (una trama y sus copias van al mismo proceso), cada una registrada por separado, así que las copias unificadas
**entre** interfaces se encuentran en la tabla de cada proceso.

**Cómo elegir.** En Linux, Ajustes → Captura → Método de captura y procesos → **Procesos**: *Automático* (sin valor guardado: decide `--capture-workers` de la orden de
arranque y, si no, un proceso hasta que DENIS mida el equipo, una parte posterior de la 4.8.0; la tarjeta muestra el número, «Automático (1 por ahora)») o de 1 a 8. Lo mismo a
través de la API: `PUT /api/interfaces/capture-workers` con `{"workers": 4}` o `{"workers": "auto"}` (`null`, o un cuerpo sin `workers`, deja que vuelva a decidir la línea de
órdenes: «Automático»). La tarjeta no se muestra en macOS ni Windows. En la línea de órdenes `--capture-workers 4` (o `DENIS_CAPTURE_WORKERS`). Se aplica tras un reinicio. Más
procesos ayudan solo cuando un proceso no da abasto (Estado: la proporción de ocupación de la interfaz cerca de 1,0, o descartes), y cada uno necesita un núcleo libre.

**Cómo verlo.** El registro dice `eth1: capture through 4 AF_PACKET rings in a fanout group (...)`. Estado enumera bajo cada interfaz de captura `workers` (por proceso: tramas,
tramas por segundo, los recuentos de recibidos y descartados del núcleo, proporción de ocupación, esperas por sitio en la cola de observaciones y su tiempo; 4.10.0:
`fast_path` cuando está activa la vía rápida para flujos asentados, consulte más abajo) y `workers_requested`; `/metrics` tiene `denis_capture_worker_packets_total`,
`denis_capture_worker_dropped_total`, `denis_capture_worker_busy_ratio` y `denis_capture_worker_queue_wait_seconds_total` con las etiquetas `iface` y `worker`. Un proceso que se
detiene mientras los demás siguen se muestra como atascado (un hueco `worker_stalled`), los procesos de su interfaz se detienen y arrancan juntos de nuevo, y una parte de
ventana que envía tarde se juzga como una ventana propia, nunca se descarta.

**Compruebe una tarjeta antes de confiar en ella.** `afpacket_bench capture --iface IF --backend afpacket --workers 4 --secs 30 --real-iface` (solo lee) imprime, por proceso, las
tramas que leyó y descartó, y termina con `FANOUT CHECK: OK` o `FANOUT CHECK: FAILED` (código de salida 4) cuando el núcleo dio tramas a un proceso distinto del que nombra la
regla mientras todos los procesos funcionaban (las tramas leídas mientras se detiene la ejecución se cuentan aparte). `--dump-mismatches 20` imprime las primeras tramas así en
stderr con lo que la regla leyó en ellas.

**Cuán seguros estamos.** La regla de reparto y el programa del núcleo se comprueban uno contra otro con cada trama de prueba, y los límites se prueban con ocho procesos cuyos
relojes difieren. Verificado en un par Ethernet virtual en una máquina virtual Linux: el núcleo dio cada trama al proceso que nombra la regla, cada trama se leyó una vez, y
DENIS mostró ambos procesos en Estado. **Verificado en una tarjeta de red real** (un adaptador USB en un puerto espejo de un servidor x86_64, núcleo 6.8, 2026-12-09): con 2 y con
4 procesos la comprobación terminó `FANOUT CHECK: OK`, sin ningún desajuste de carril y sin descartes (una ejecución anterior en el mismo adaptador comunicó un fallo; la causa
era el final de la propia comprobación, cuando un socket deja el grupo, y la comprobación ya no cuenta eso). **No se ha demostrado cuánto más rápido es**: ese tráfico era
demasiado bajo (unas 60 a 70 tramas por segundo) para que se viera ganancia alguna de velocidad o de uso de procesador, y en la máquina virtual el emisor y los procesos comparten
cuatro núcleos virtuales. **Todavía no comprobado:** un puerto espejo bajo carga, un enlace troncal de VLAN, una tarjeta cuyas descargas dividen tramas, un enlace de 10 Gbit/s.

### Vía rápida para flujos asentados (4.10.0)

La mayoría de los paquetes de un espejo del enlace ascendente pertenecen a conexiones que llevan un rato en marcha: una descarga, una copia de seguridad a la nube, una
videollamada. Cada proceso de captura mantiene una pequeña tabla de las direcciones de conexión que ya ha leído por completo y que ha encontrado corrientes: la lectura completa
solo produjo el recuento del registro de flujo y, como mucho, los dos avistamientos (el router como siguiente salto, la dirección del dispositivo) que de todos modos se retienen
unos segundos. Un paquete posterior de esa dirección toma un camino más corto: sus cabeceras se leen una vez y se cuenta en el mismo registro de flujo con el mismo código. No
cambia nada de lo que se guarda, se envía o sobre lo que se alerta; las grabaciones de referencia dan resultados iguales byte a byte con la tabla y sin ella, con uno, dos y cuatro
procesos.

Un paquete nunca toma la vía rápida cuando abre, cierra o reinicia una conexión TCP; cuando es un fragmento; cuando su TTL (límite de saltos) difiere de los paquetes anteriores;
cuando su carga empieza como un protocolo de enlace TLS o como una petición HTTP en un puerto HTTP (los leen la captura de nombres y la huella TLS); en los puertos de DNS, DHCP,
mDNS, LLMNR, nombres NetBIOS y SSDP; cuando es tráfico entre dos dispositivos locales o sale de un túnel espejo; cuando es del propio DENIS. Una dirección de conexión vuelve a
pasar por la lectura completa al menos cada 5 segundos, y de inmediato cuando cambian las subredes supervisadas, la lista de routers o un interruptor de captura. Uno de cada 4096
paquetes que podrían tomar la vía rápida se lee completo en su lugar y se compara con lo que esperaba la tabla: una diferencia se cuenta, la tabla se desactiva para esa interfaz
hasta el siguiente arranque, y Estado lo dice («disagreed with the full read»). Un proceso cuya tabla responde menos de cuatro de cada diez consultas durante un segundo (muchas
conexiones cortas o nuevas, más conexiones de las que cabe en la tabla) deja de consultarla 10 segundos; mientras no la consulta, un paquete no cuesta nada más que sin la tabla.

**Memoria.** 32 768 entradas de 112 bytes por proceso de captura, asignadas una vez: 3,5 MiB por proceso (así que 28 MiB con ocho procesos). Es memoria de captura, aparte del
límite de las reglas de detección.

**Ajuste y Estado.** El ajuste `capture.flow_fast_path` (un booleano JSON; sin nada guardado significa desactivado en la 4.10.0) la activa. Se lee una vez al arrancar: un cambio
tiene efecto en el siguiente arranque de DENIS. No hay control en la consola. Estado muestra, por proceso de captura (`capture.interfaces[].workers[].fast_path`): las tramas que la
tomaron (`hits`), las que podrían haberla tomado y se leyeron completas (`misses`), las entradas en uso, cuántas veces se vació la tabla (`generation_moves`), las tramas
comparadas y cuántas no coincidieron, cuántas veces el proceso dejó de consultarla, y si se desactivó.

**Desactivada de forma predeterminada en la 4.10.0.** El proyecto permite un cambio en la ruta de captura solo cuando ninguna mezcla medida se vuelve más de un 3 % más lenta. En la
medición de abajo una mezcla sin conexiones largas (consultas y respuestas DNS) fue un 3,6 % más lenta que la compilación anterior a la vía rápida, así que la 4.10.0 la entrega
desactivada; actívela con el ajuste donde la mayor parte del tráfico sean conexiones largas (un espejo del enlace ascendente, un enlace de copias o de vídeo).

**Lo que ahorra (medido en un Lenovo M80q con un i5-10500T, en memoria: tramas generadas, sin tarjeta de red, medianas de cinco ejecuciones de 10 segundos).** Un proceso de captura,
solo tramas de conexiones largas (datos y confirmaciones en ambos sentidos): con 256 conexiones, 2,25 millones de tramas por segundo sin la vía rápida y 3,13 millones con ella (39 %
más); con 4096 conexiones 2,19 y 2,88 millones (32 % más); con 65 536 conexiones (más de las que cabe en la tabla) la tabla se detiene sola y la tasa queda como estaba (2 % más). La
mezcla del peor caso con todo activado y el 80 % de sus tramas en conexiones largas: 18 % más con un proceso, 8 % más con dos y con cuatro. Las mezclas sin conexiones largas no
ganan nada (entre un 4 % menos y un 2 % más). Son topes de la ruta de análisis, no velocidades de red; no se midió una tarjeta.

### Núcleos de procesador para la captura

Desde la 4.9.0 puede nombrar los núcleos de procesador que pueden usar los **hilos de captura**, por ejemplo para dejar núcleos libres para otro trabajo del mismo ordenador. Solo se
limitan los procesos de captura; el análisis, la base de datos y la consola web no.

![Ajustes → Captura → Método de captura y procesos: la parte Núcleos de procesador que DENIS puede usar con Estos núcleos puesto en 0-3 y la línea En vigor ahora](../../docs/img/settings-capture-cores.png)

La imagen muestra la tarjeta en un ordenador Linux con 12 hilos donde los núcleos 0-3 están reservados para la captura; la línea *En vigor ahora* dice qué pueden usar los hilos de
captura en ejecución, y tras un cambio una línea *Desde el próximo arranque* dice qué usará el siguiente arranque.

**Cómo definirlo.** En la línea de órdenes `--capture-cpus 0-3,8` (o `DENIS_CAPTURE_CPUS`; `auto`, el predeterminado, es sin límite), o en Ajustes → Captura → Método de captura y
procesos → **Núcleos de procesador que DENIS puede usar**: *Automático* (sin límite, no se guarda nada) o *Estos núcleos* con una lista como `0-3,8` (números y rangos separados por
comas, se permiten espacios, un núcleo nombrado dos veces cuenta una, como mucho el núcleo 1023). Lo mismo a través de la API: `PUT /api/interfaces/capture-cpus` con
`{"cpus": "0-3,8"}`; `{"cpus": null}` o `""` lo borra. **La orden de arranque prevalece cuando nombra núcleos**: cuando `--capture-cpus` nombra núcleos, una lista guardada en Ajustes
se conserva pero no se usa, y la tarjeta lo dice (esto difiere del método de captura y del número de procesos, donde prevalece el ajuste). `--capture-cpus auto` es lo mismo que no
poner la opción: una lista guardada en Ajustes sigue en vigor; para quitar un límite guardado, elija *Automático* en Ajustes (o `PUT` con `{"cpus": null}`). Se aplica en el siguiente
arranque de DENIS; hasta entonces la tarjeta muestra lo que está en vigor ahora y lo que usará el siguiente arranque.

**Qué usa DENIS.** Los núcleos que usted nombra, **intersecados** con tres conjuntos del ordenador: los núcleos en línea (`/sys/devices/system/cpu/online`), los núcleos que puede usar
el servicio de DENIS (`Cpus_allowed_list` en `/proc/self/status`: `CPUAffinity=` de la unidad systemd, el cpuset de su cgroup, `taskset`) y el conjunto de CPU del asistente del equipo
(su drop-in de `denis.service`, consulte [Cuidar del equipo](host-care.md)). La respuesta dice qué conjunto quitó núcleos, por ejemplo «Pidió 0-7; DENIS puede usar 0-3
porque el servicio está limitado a 0-3.». Un conjunto que no se puede leer se muestra como desconocido y no se usa para restringir la lista. Una lista de la que no puede usarse ningún
núcleo se rechaza al guardar (`409 capture_cpus_none_allowed`); una lista ilegible se rechaza con `400 bad_capture_cpus`. Si en un arranque ya no puede usarse ninguno de los núcleos
(el ordenador cambió), los hilos de captura no se limitan y Estado lo dice.

**Cómo se usan los núcleos.** Cada proceso de captura fija su propio hilo a un núcleo de ese conjunto (`sched_setaffinity`), y los procesos de cada interfaz toman los núcleos por
turnos. Una interfaz cuya captura se vuelve a abrir (volvió su enlace, una nueva comprobación) toma los mismos núcleos que tenía, así que una reapertura nunca pone dos procesos en un
núcleo mientras otro queda libre. El número de procesos no cambia: *Automático* es un proceso, así que nunca necesita más núcleos de los que permite; un número fijado explícitamente se
conserva, y cuando es mayor que el número de núcleos, los procesos los comparten y la tarjeta lo dice. Una fijación que el sistema rechaza se registra y se cuenta (`pin_failed`), y ese
hilo se ejecuta donde lo coloque el sistema; la captura continúa. En macOS y Windows el ajuste se conserva y la tarjeta dice que no se aplica en este sistema.

**Cómo verlo.** `capture.cpus` de Estado y `GET /api/interfaces/capture-cpus` (`in_force`) dan el origen (`flag`, `saved` o `default`), los núcleos pedidos, los tres conjuntos, los núcleos
efectivos y la explicación; el registro dice `processor cores for capture: ...` al arrancar cuando se pidieron núcleos.

**Una sugerencia (4.10.0).** En Linux la tarjeta también sugiere una lista de núcleos para los procesos de captura del siguiente arranque, con *Por qué esta elección* para cada núcleo.
**Nada elige núcleos por su cuenta**: *Automático* sigue siendo un proceso por interfaz sin fijar. *Rellenar con estos núcleos* solo escribe la lista en el campo; se guarda con **Guardar**,
como una lista que usted escriba, y puede cambiarla antes para colocar los procesos a mano. DENIS sugiere un núcleo de procesador por proceso de captura, siempre dentro de los núcleos que
puede usar (los tres conjuntos anteriores), en este orden: un hilo por núcleo físico; cuando el ordenador tiene varios nodos de memoria (NUMA) y las tarjetas de captura están todas en
uno de ellos, primero los núcleos de ese nodo; después los núcleos de rendimiento antes que los de eficiencia. No hay sugerencia, y la tarjeta dice por qué, cuando no se pudieron leer
los núcleos que DENIS puede usar, cuando no se sabe nada de ellos, o cuando son todos iguales para este número de procesos (una máquina virtual, o un proceso en un procesador con un solo
tipo de núcleo).

**Qué lee DENIS sobre el ordenador (4.10.0).** *Este equipo: núcleos, tarjetas de captura y AF_XDP* en la misma tarjeta, y *Núcleos, tarjetas de captura y AF_XDP* en Estado, enumeran:
cuántos núcleos de procesador hay y en cuántos núcleos físicos, los núcleos de rendimiento y de eficiencia donde el sistema los nombra, los nodos de memoria y, para cada interfaz de
captura, su controlador, su número de colas de recepción y su nodo de memoria. Se lee de `/sys`; no se cambia nada. Lo que no puede leerse se muestra como desconocido. En macOS y Windows
DENIS no puede saberlo. En un contenedor las cifras son las del equipo anfitrión.

**¿Podría funcionar aquí AF_XDP? (4.10.0, solo detección.)** AF_XDP es una forma más rápida del núcleo de Linux de entregar paquetes a un programa. **DENIS no lo usa**; las líneas solo
dicen, para cada interfaz de captura, *posible*, *no posible* con los motivos, o *no determinable* con lo que no se conoce. DENIS mira la versión del núcleo (4.18 o posterior), si el
controlador de la tarjeta lo admite de forma nativa en ese núcleo (y sin copiar cada paquete), las capacidades con las que se ejecuta DENIS (`CAP_NET_ADMIN`, `CAP_NET_RAW`, y `CAP_BPF`
o, antes de Linux 5.8, `CAP_SYS_ADMIN`) y el límite de memoria bloqueada (al menos 16 MiB, o `CAP_IPC_LOCK`). No carga ningún programa ni cambia nada en la tarjeta. *No posible* por
falta de capacidades es la respuesta normal para un servicio con pocos derechos: no es un fallo y no hay nada que cambiar.

**Cuán seguros estamos.** La lista, la intersección y los textos se prueban con conjuntos falsos del ordenador; fijar un hilo a un núcleo y volver a leerlo se prueba en Linux. Todavía no se
ha comprobado en el equipo del cliente ni bajo carga. La sugerencia es una **mejor estimación**: no se midió ninguna colocación, y los procesadores híbridos, varios nodos de memoria y
tarjetas de servidor como la Intel X710 se probaron solo con descripciones inventadas de tales ordenadores. La respuesta sobre AF_XDP es también una mejor estimación: la lista de
controladores está documentada (la tabla de controladores de docs.ebpf.io, leída en diciembre de 2026), pero no se prueba nada, y una distribución puede haber añadido soporte a un núcleo
más antiguo.

### Reconocimiento de protocolos por contenido

Para cada flujo entre un dispositivo e internet, DENIS lee los primeros bytes de los dos primeros paquetes que llevan datos (como máximo 64 bytes de cada uno) y decide a partir de ellos
qué protocolo lleva el flujo, en el puerto que sea: TLS, SSH, HTTP, FTP, SMTP, IMAP, POP3, Telnet, SIP, RTSP, MQTT, Redis, TFTP, SMB, RDP, Kerberos, MSSQL, NFS, NTP, SNMP, LDAP,
OpenVPN, WireGuard, IKE y QUIC, los protocolos industriales enumerados abajo y (4.10.0) VNC, RDP sobre UDP, L2TP, PPTP, STUN, DTLS, RustDesk, TeamViewer (solo en el puerto 5938) y el
transporte HTTP de NetSupport Manager, con sus pruebas y límites en [protocolos de conexión](connection-protocols.md#acceso-remoto-túneles-y-medios-entre-pares-4100). El puerto
nunca es la decisión: un flujo cuyos primeros paquetes no coinciden con ninguno de ellos queda **sin decidir**, y también DNS, que DENIS reconoce pero no nombra aquí. La respuesta se conserva con el registro del flujo (`protocol`, con
`protocol_basis` `content`). No se guarda ni se envía nada de la carga. Las firmas de la 4.10.0 cuestan poco (medido el 2026-12-21 en un Lenovo M80q, i5-10500T, con tramas generadas en
memoria por la herramienta de inundación, cinco rondas alternas frente al programa sin ellas, medianas): entre un 0,8 por ciento menos y un 1,8 por ciento más de tramas analizadas por
segundo con todas las reglas activas con 1, 2 y 4 procesos de captura y en el escenario de carga; el tráfico real y otro hardware diferirán.

**Protocolos industriales: confirmados por contenido, o solo una suposición por el puerto.** Estos se reconocen por la estructura de sus primeros paquetes en cualquier puerto (Modbus en el
puerto 1502 es Modbus), con comprobaciones más estrictas que en su puerto habitual (una longitud que debe llenar el paquete, campos fijos a cero, la suma de comprobación de cabecera de
DNP3):

| Confirmado por contenido, en cualquier puerto | Qué se comprueba |
|---|---|
| Modbus/TCP | la cabecera MBAP (id de protocolo 0, una longitud que llena el paquete), un código de función público y su tamaño |
| S7comm y S7comm-plus (Siemens) | ISO sobre TCP con la cabecera S7, o una petición de conexión con los selectores de transporte de S7 |
| EtherNet/IP | la cabecera de encapsulación (una orden conocida, una longitud que llena el paquete, opciones 0) |
| DNP3 | bytes de inicio 0x05 0x64 y el CRC de la cabecera |
| BACnet/IP | la cabecera BVLC (tipo 0x81, una función, la longitud del datagrama) y la versión NPDU |
| OPC UA | el tipo y tamaño del mensaje; para un Hello, la versión del protocolo y los tamaños de búfer |
| IEC 60870-5-104 | la trama APCI y, para datos, el tipo y la causa de ASDU |
| Omron FINS | la cabecera FINS y un código de orden que DENIS conoce (UDP), o la cabecera FINS/TCP |
| HART-IP | la cabecera con un recuento de bytes igual al paquete |
| KNXnet/IP | la cabecera (longitud 6, versión 0x10, un tipo de servicio, la longitud del paquete) |
| MQTT | el paquete CONNECT o CONNACK |

Nombrados **solo por el puerto** (*deducido del puerto*, nunca un protocolo reconocido; la consola y las alertas lo dicen con palabras): E/S de EtherNet/IP en UDP 2222, CoAP, MMS de
IEC 61850, PROFINET, CODESYS, Niagara Fox, GE SRTP, MELSEC, PCWorx, Unitronics PCOM, Red Lion Crimson y todo protocolo industrial dentro de TLS (Modbus, OPC UA, IEC 104, DNP3, MQTT y MMS en
sus puertos seguros: el contenido es TLS, que es lo que se confirma). Los puertos de una suposición por puerto proceden de una tabla que se entrega con DENIS (`src/port_table/ports.tsv`, creada
por `tools/gen-port-table.py` a partir del registro de nombres de servicio de la IANA y los documentos propios de los protocolos; DENIS nunca la descarga); cada fila dice si el puerto se
comprobó con el registro de la IANA (documentado) o no (mejor estimación). Como todo protocolo aquí, los industriales se juzgan en esta versión solo en flujos entre un dispositivo e
internet; las conversaciones industriales de DENIS entre dispositivos locales las leen sus propios decodificadores en los puertos habituales, como antes.

Qué es «un flujo» aquí: un dispositivo, una dirección remota, un transporte (TCP o UDP) y un puerto de servicio, en una ventana de 10 s. **Cómo se distingue el puerto de servicio** (4.9.0:
cada registro de flujo lo dice en `port_basis`): `handshake` cuando se vio un protocolo de enlace TCP de la conexión (el SYN, el SYN+ACK, o un SYN+ACK que el dispositivo envió desde ese
puerto antes): confirmado; `first_packet` para UDP cuyos dos puertos son ambos 1024 o superiores y ambos inferiores a 32768 o ambos superiores (los números no dicen nada): se toma como
cliente el lado que envió el primer paquete que vio DENIS, una suposición, ya que la captura pudo empezar después; `ports` en otro caso: el puerto menor, o el del remoto cuando el puerto
propio del dispositivo es 1024 o superior y el del remoto es inferior a 32768, una suposición. Solo se usan los propios paquetes, nunca el escaneo de puertos ni el inventario. Ausente para
ICMP y en registros anteriores a la 4.9.0. Todas las conexiones de un dispositivo al mismo servicio remoto en una ventana comparten una decisión, tomada sobre los dos primeros paquetes con
datos de la ventana; una vez decidida, no se lee ningún paquete posterior de esa conexión en esa ventana. En la siguiente ventana se vuelve a juzgar sobre los primeros paquetes de datos de
esa ventana. Así que una sesión que cambia de protocolo se comunica por ventana según lo que vio primero la ventana: una sesión SMTP, IMAP, POP3, FTP o LDAP que se actualiza con STARTTLS, o
una sesión RDP tras su negociación, se comunica como su propio protocolo en la ventana que vio el comienzo y como TLS en las posteriores. Cuando dos procesos o interfaces de captura
comunican protocolos distintos para el mismo flujo en una ventana, se conserva el más específico: cualquier otro protocolo se prefiere a TLS.

Lo que no puede ver: nada dentro de TLS, SSH o una VPN (un túnel dentro de TLS en el puerto 443 es TLS); SFTP se comunica como SSH, FTPS, IMAPS y similares como TLS. Tor no se reconoce; el
tráfico entre pares solo por sus paquetes STUN y DTLS. Una conexión larga cuyo comienzo DENIS no vio suele quedar sin decidir (una conexión TLS todavía se reconoce por las cabeceras de sus
registros). Los flujos entre dos dispositivos locales no se juzgan en esta versión.

**Dónde aparece en la API.** Cada destino que conserva la línea base de tráfico de un dispositivo registra, desde la 4.8.0, hasta ocho servicios (transporte y puerto de servicio, los más
nuevos primero) con el protocolo reconocido en una ventana de ese servicio: a lo largo de las ventanas se mantiene la respuesta más específica (una sesión RDP o STARTTLS que después solo
muestra TLS sigue siendo RDP o SMTP), y de dos respuestas igualmente específicas, la más nueva. Las filas de destino de `GET /api/assets/{id}/baseline` y `GET /api/baseline/destinations`
llevan `services` y, para el servicio más nuevo, `transport`, `port` y o bien `protocol` con `protocol_basis` `content`, o bien `port_guess` (el servicio que suele llevar el puerto, según la
tabla de puertos; una suposición, nunca un protocolo). Las filas de relación de `GET /api/events/{id}/investigate` (`between`) y las conversaciones industriales de
`GET /api/assets/{id}/context` llevan los mismos campos. Todos son opcionales y se omiten cuando faltan: un destino registrado antes de la 4.8.0 no tiene ninguno hasta que se vuelve a usar.

El ajuste `capture.classify` (un booleano JSON; sin nada guardado significa activado) lo desactiva. Se lee una vez al arrancar: un cambio tiene efecto en el siguiente arranque de DENIS.
Todavía no hay control en la consola. Mientras el análisis va más de 30 segundos por detrás de la red, el reconocimiento se pausa solo y continúa por debajo de 10 segundos; cada proceso de
captura comprueba el retraso aproximadamente una vez por segundo de tiempo de captura. Estado enumera la pausa entre los huecos como «reconocimiento del protocolo en pausa». Durante una pausa todos los
paquetes se siguen contabilizando, solo que no se decide ningún protocolo. Mientras el ajuste lo tiene desactivado, nunca se pausa (no hay nada que pausar).

**Cuán seguros estamos.** La mayoría de las firmas siguen campos fijados por la especificación del protocolo (documentado); unos pocos rangos de valores se eligen de la práctica donde la
especificación los deja abiertos (mejor estimación, marcada en el código): la palabra SMTP o FTP en un saludo 220, los códigos de opción de Telnet en uso, el retardo y la dispersión raíz de
NTP, las estructuras de paquete de OpenVPN, los rangos de cabecera S7, el recuento de pasarelas FINS y la cabecera FINS/TCP, y los rangos de mensaje de HART-IP. Cada una se comprueba en
pruebas con paquetes construidos, paquetes cortados y parecidos con un campo erróneo, y se comprueba que las consultas DNS no se tomen por NTP. En las pruebas, los bytes aleatorios
coincidieron menos de 1 vez en 100 000. Todavía no comprobado con grabaciones de tráfico real de todos los protocolos.

## Notificaciones de alertas

Configure **Slack, Teams, Discord, PagerDuty, Pushover, ntfy, correo electrónico, Jira, ServiceNow y webhooks firmados** en la consola (*Ajustes → Notificaciones*, consulte
[Alertas](alerting.md)); sin reiniciar, con umbrales por canal y un botón de prueba. El webhook sencillo de línea de órdenes de abajo es la forma antigua y sigue funcionando:

```bash
# in /etc/denis/env (mode 600), then: sudo systemctl restart denis
DENIS_WEBHOOK=https://hooks.slack.com/services/…
```

La dirección de un webhook es un secreto: quien la tenga puede publicar ahí. `--webhook <address>` también funciona, pero la línea de
órdenes de un programa la puede leer cualquier usuario del equipo, así que conserve la dirección en el archivo de entorno. La puntuación
mínima es `--webhook-min-score 60`.

La carga es JSON con `text` (Slack) y `content` (Discord) más el suceso completo, así que las URL de webhook entrante estándar funcionan. Desde la 4.4 las alertas esperan en la base de
datos y se reintentan hasta 24 horas (sobreviven a un reinicio); cada petición lleva las cabeceras `Idempotency-Key` y `X-Denis-Event-Id`. Nunca bloquea la detección. Solo se envían las
alertas en o por encima de `--webhook-min-score`, y no en modo de mantenimiento ni para un dispositivo silenciado. La opción `--webhook-volatile` no hace nada
desde la 4.10.1: DENIS la sigue aceptando, lo dice en su registro en cada arranque (también para la variable de entorno
`DENIS_WEBHOOK_VOLATILE`), y una versión posterior la eliminará, así que quítela de las opciones del servicio.
(Mantenga la URL en la variable de entorno; los argumentos de línea de órdenes son
visibles para otros usuarios locales.)

## Datos, copias de seguridad y retención

Todo está en un archivo SQLite (`denis.db` en el directorio de trabajo de forma predeterminada, o `--db`). **Haga una copia** mientras está en marcha con `denis backup` (una copia verificada y
solo para el propietario; consulte [Operaciones](operations.md#copia-de-seguridad-y-restauración)):

```bash
sudo -u denis denis backup /backups/denis-$(date +%F).db --db /var/lib/denis/denis.db
```

Restaure deteniendo DENIS y copiando la copia de seguridad sobre el archivo de base de datos. Los sucesos, alertas y muestras de tendencia se depuran tras el periodo de retención:
`--retention-days` (90 de forma predeterminada) hasta que un administrador guarde un valor en *Ajustes → Datos → Retención de datos* (de 1 a 1095 días; la consola propone 180), que entonces
prevalece. El registro de activos, las líneas base, los riesgos aceptados, los [archivos de
configuración](config-files.md) guardados y el registro de auditoría nunca se depuran por retención; los informes
guardados conservan los más recientes (abajo).
El **registro de decisiones** (quién reconoció, resolvió o reabrió qué alerta o incidente, cuándo y por qué) tiene su propio periodo bajo el mismo apartado: 1095 días (3 años) salvo que un
administrador lo cambie (de 90 a 3650 días, o 0 para conservarlo para siempre). Sobrevive a las alertas e incidentes de los que trata, y solo su propia antigüedad lo depura: eliminar o
fusionar un dispositivo y *Borrar todos los datos* lo dejan en su sitio, porque no contiene datos personales más allá de los nombres de usuario y las notas que escribieron las personas.

**Espacio para los registros de conexiones** (4.9.0). Las relaciones y los nombres consultados de la página Tráfico también están limitados por el espacio en disco: *Ajustes → Datos → Espacio
para los registros de conexiones*, de forma predeterminada el menor entre 10 GB y el 10 % del disco de la base de datos, como máximo el 85 % de lo que usan más el espacio libre. Cuando está
lleno, los más antiguos salen primero; una instalación actualizada desde una versión anterior solo avisa hasta que un administrador confirme el ajuste. Detalles en
[Operaciones](operations.md#espacio-para-los-registros-de-conexiones).

**Qué se conserva y durante cuánto tiempo** (4.6.2). Cada tabla de la base de datos tiene una regla declarada, mostrada en *Ajustes → Datos → Retención de datos → Qué se conserva y durante
cuánto tiempo* y devuelta por `GET /api/retention` como `tables[]` (`{table, kept: {kind, …}, note}`; `note`, desde la 4.6.2, dice en inglés lo que una excepción conserva más tiempo o un tope
elimina antes, y falta cuando no hay ninguna). Una prueba falla cuando una tabla nueva no tiene ninguna. La limpieza se ejecuta una vez por hora. En resumen:

| Se conserva | Tablas |
|---|---|
| El periodo general anterior | alertas e incidentes (`events`, `incidents`; un incidente que nadie resolvió, y sus alertas, se conservan hasta 365 días más), muestras de tendencia (`metrics`), conexiones (`edges`), acciones de aplicación liberadas y sus pasos, sugerencias de bloqueo decididas, el historial de ubicación en switches y su registro de cambios |
| Su propio periodo anterior | nombres observados (como máximo el periodo general), el registro de decisiones, el historial de puertos y las horas de puerto (como máximo los 5 000 000 de horas más recientes), las ejecuciones y horas de comprobaciones de servicio, los cambios de configuración (como máximo los 100 000 más recientes), sesiones de contabilidad RADIUS terminadas |
| Una antigüedad fija | notificaciones 90 días (como máximo 50 000; una todavía en vigor se conserva), muestras de captura 90 días, propuestas y decisiones de Autopilot decididas 90 días (una decisión que nombra una propuesta abierta permanece con ella), sugerencias de identidad 90 días (las aceptadas y caducadas; una abierta permanece mientras está abierta, una rechazada para siempre), recuentos de resultados de reglas 400 días, historial de postura 1100 días, hallazgos resueltos 180 días, entregas 90 días (las entregadas 30; como máximo 200 000 terminadas), el libro de lotes de agentes 7 días |
| Tanto como aquello a lo que pertenecen | lo que DENIS sabe sobre un dispositivo (avistamientos, líneas base, conversaciones, enlaces, identidad), las claves de acceso, TOTP y acceso a sitios de un usuario, el token de un agente, las entradas de una lista |
| Hasta que un administrador las cambie | el registro de dispositivos, ajustes, usuarios, tokens de API, zonas y políticas, listas de amenazas, objetivos de postura |
| Solo lo más reciente | las pruebas de conexión (`connection_tests`, las 200 más nuevas), los recibos de peticiones de cambio ejecutadas a través de un enlace de MSP (`msp_frame_receipts`, los 10 000 más nuevos por enlace y ninguno de más de una hora; 4.7.0), los informes guardados: los programados según *Conservar los más recientes* (12 de forma predeterminada), los hechos a mano según *Conservar los informes manuales más recientes* (500 de forma predeterminada), cada tipo por separado; los más antiguos salen cuando se guarda un informe nuevo, anotado en el registro de auditoría |
| Solo el estado actual | las lecturas de switches y puertos actuales, las importaciones de herramientas de inventario y de vulnerabilidades (se sustituyen en cada importación de su origen; las filas de un origen desactivado permanecen hasta que se vuelve a sincronizar), el estado de las comprobaciones de servicio (se elimina con su comprobación), las sesiones de inicio de sesión |
| **Para siempre** | el **registro de auditoría** (`audit`), el historial de segmentación (`segmentation_history`), las fusiones de dispositivos (`device_merges`) y las suscripciones de teléfono de Autopilot (`push_subscriptions`, conservadas como revocadas). Nada elimina estas filas todavía; un periodo para el registro de auditoría es una decisión pendiente del propietario |

La base de datos contiene su inventario de red y los hashes de contraseñas: protéjala como el propio servicio (permisos solo para el propietario).

## Actualización

Detenga DENIS, sustituya el binario e inícielo. La base de datos se migra sola al arrancar (**en un solo sentido**: las compilaciones más antiguas rechazan una base de datos más nueva): haga
antes una copia.

Desde la 4.6.0 en SQLite, el programa nuevo escribe una copia verificada de cada base de datos en la carpeta `backups` antes de actualizarla, sea cual sea la forma en que actualizó. Si esa
copia no puede hacerse, la base de datos no se actualiza. Mientras una actualización no está confirmada, DENIS no inicia ninguna respuesta automática por sí mismo (una persona todavía puede
actuar). Cuando la actualización tiene que volver atrás y el formato de la base de datos lo permite, solo se cambia el programa; si no, se restaura la copia. Los detalles, y lo que es distinto
en PostgreSQL, están en [Actualizaciones](updates.md).

## Uso de recursos

Dimensionado para una /24 de hasta ~1000 hosts por recolector. La contabilidad de flujos captura cada trama IPv4 de la interfaz; en un enlace gigabit con mucho tráfico use una máquina rápida o
una interfaz de captura dedicada. Cuántos dispositivos y usuarios de consola soporta una base de datos está en [Operaciones](operations.md#cuán-grande-puede-ser-una-instalación).

## PostgreSQL y un segundo nodo (opcional)

De forma predeterminada DENIS guarda todo en un solo archivo SQLite. `--database-url postgres://user@host/denis` (la contraseña solo en `DENIS_DATABASE_PASSWORD`, nunca en la URL ni en la línea
de órdenes) usa en su lugar PostgreSQL, y permite que dos nodos de DENIS compartan esa base de datos, uno como líder y el otro en espera. Necesita un DENIS compilado con la característica
`postgres`: una compilación sin ella rechaza la opción. Se adjunta una compilación PostgreSQL ya hecha a cada versión (desde la 4.2.1, `denis-pg-<arch>-unknown-linux-musl`;
`install.sh --postgres` la instala). Una instalación SQLite nunca es un par.

* Solo el líder captura, detecta y sirve la consola y el puerto de agentes; el nodo en espera responde a `/api/health` con `503` y `role: standby` hasta que gana el liderazgo. Apunte los
  agentes y navegadores a una dirección virtual que dirija al nodo cuya comprobación de estado diga líder.
* Ambos nodos deben tener el **mismo `secrets.key`**, siempre: cópielo al segundo nodo antes de su primer arranque. Un nodo cuya clave difiera se niega a arrancar cuando pasa a ser líder, y la
  página Estado del otro nodo lo nombra ([Alta disponibilidad](high-availability.md#qué-deben-compartir-los-dos-nodos)). Dé a ambos el mismo certificado, idealmente el suyo (`--tls-cert`),
  porque de lo contrario cada nodo crea su propia autoridad.
* Las copias de seguridad hechas mientras un nodo era líder existen solo en el disco de ese nodo, y `--backup-upstream` no envía
  las copias de una instalación PostgreSQL: haga copia del propio servidor PostgreSQL en otro lugar.
* Cada conexión a PostgreSQL lleva límites de keepalive, conexión, sentencia, espera de bloqueo e inactividad en transacción, y el líder demuestra su liderazgo una vez por segundo, así que un
  enlace a la base de datos que falla en silencio termina los efectos secundarios del antiguo líder en unos tres segundos y el proceso en unos diez. Los valores predeterminados y las variables
  `DENIS_PG_*` que los cambian están en [Alta disponibilidad](high-availability.md#ajustes-de-conexión-de-postgresql). La entrega de notificaciones y exportaciones a través de una
  conmutación es **al menos una vez**: tras una conmutación un mensaje puede llegar dos veces; el diseño no promete exactamente una.
* **Las escrituras en la base de datos están cercadas desde la 4.4 (Experimental).** Una escritura de un nodo que ya no es líder la rechaza la propia base de datos
  ([La barrera de escritura](high-availability.md#la-barrera-de-escritura-44)). Las alertas y exportaciones siguen saliendo de la base de datos al menos una vez, así que un duplicado sigue
  siendo posible. Antes de la 4.4 solo los efectos secundarios estaban ligados a la concesión del líder.
* **Inquilinos junto con un par (Experimental, 4.4).** Con `--database-url`, los inquilinos y los datos del MSP también se guardan en la base de datos (un esquema y un rol de base de datos por
  inquilino); una instalación cuyos inquilinos todavía están en archivos SQLite se niega a arrancar hasta que `denis tenant move-to-postgres` los haya copiado. Siguen siendo Experimental hasta
  que se midan con 10, 50 y 100 inquilinos en un servicio gestionado, lo que no se ha hecho.
* **Actualizar un par, copias de seguridad y volver atrás** (el esquema, el cambio de un solo sentido del formato de secretos, `denis secrets downgrade-envelope`, `denis db undo-v58`, detener
  ambos nodos para una herramienta de línea de órdenes) están en un solo sitio:
  [Actualizar un par a la 4.4](high-availability.md#actualizar-un-par-a-la-44). Haga antes su propio `pg_dump`.
* La velocidad no es un motivo para elegirlo: para un sitio SQLite es más rápido ([Operaciones](operations.md#cuán-grande-puede-ser-una-instalación)).

La guía completa, con un ejemplo de balanceador de carga, una prueba de conmutación y una tabla de lo que se cubre y lo que no, es
[Alta disponibilidad](high-availability.md). Se ha probado con PostgreSQL 16 en un contenedor de pruebas y en un laboratorio local de fallos, no con PostgreSQL gestionado o en
clúster ni en producción; la alta disponibilidad sigue siendo Experimental en la 4.4.

## Referencia de órdenes

`denis run --help` y `denis agent --help` muestran las mismas opciones con su explicación completa. Otras órdenes:

| Orden | Finalidad |
|---|---|
| `denis interfaces` | enumerar las interfaces utilizables (`*` = predeterminada) |
| `denis list` / `denis alerts` | inventario / alertas como tabla, directamente de la base de datos (`alerts --all` muestra además los sucesos de nivel informativo) |
| `denis report --days 7 -o report.html` | informe imprimible (`--format assets-csv\|alerts-csv`) |
| `denis user …`, `denis agent-token …` | gestión de accesos (ver arriba) |
| `denis backup FILE` | copia verificada de la base de datos, en marcha |
| `denis replay FILE.pcap` | pasar una captura de paquetes por los decodificadores y reglas e imprimir lo encontrado (no se guarda nada) |
| `denis serve` | consola sobre una base de datos, sin captura (copias, demostraciones) |
| `denis demo load\|remove` | datos de demostración integrados (una empresa ficticia) |
| `denis erase --yes` | vaciar la base de datos de dispositivos e historial (DENIS detenido; haga antes una copia) |
| `denis tenant …`, `denis operator …` | inquilinos y cuentas de operador de MSP, consulte [Multiinquilino](multi-tenancy.md) |
| `denis msp …`, `denis msp-link …` | los clientes remotos y la clave de un MSP, el enlace de un cliente con su MSP; consulte [Gestión por un MSP](msp-management.md) |

### Opciones de `denis run` y `denis agent`

La columna **Ambos** dice si `denis agent` también admite la opción. Cuando un ajuste puede cambiarse además en la consola, la opción solo fija el valor inicial. Las opciones marcadas con *env*
pueden darse en su lugar como variable de entorno (así un secreto queda fuera de la lista de procesos).

| Opción | Ambos | Predeterminado | Qué hace |
|---|---|---|---|
| `-i`, `--iface` | sí | la interfaz de la ruta predeterminada | interfaz que vigilar |
| `--mirror-iface` | sí | ninguna | interfaz solo de captura (puerto espejo/SPAN de switch); repetible; implica `--flows` |
| `--mirror-subnet` | sí | ninguna | subred adicional que tratar como local para un puerto espejo; repetible |
| `--capture-buffer-mib` *env* | sí | 32 en espejos; en la interfaz principal 4 con el anillo AF_PACKET, el predeterminado del sistema con libpcap | búfer de captura del núcleo en MiB, `MIB` o `IFACE=MIB`, 0-1024; repetible; consulte [Búfer de captura](#búfer-de-captura-en-un-espejo-con-mucho-tráfico) |
| `--capture-batch-ms` | sí | desactivado | las interfaces espejo reciben los paquetes en lotes de hasta estos milisegundos (10-250) en lugar de uno a uno (con el anillo AF_PACKET: el tiempo de entrega de un bloque parcialmente lleno); consulte [Búfer de captura](#búfer-de-captura-en-un-espejo-con-mucho-tráfico) |
| `--capture-workers` *env* | sí | `auto` (un proceso) | procesos de captura por interfaz leída mediante el anillo AF_PACKET, `auto` o 1-8; Ajustes → Captura → Método de captura y procesos la sustituye en `run` (tras un reinicio); consulte [Procesos de captura](#procesos-de-captura-una-interfaz-leída-por-varios-núcleos-de-procesador-linux) |
| `--capture-cpus` *env* | sí | `auto` (sin límite) | núcleos de procesador que pueden usar los hilos de captura en Linux, una lista como `0-3,8`; intersecada con los núcleos en línea, los núcleos permitidos al servicio y el conjunto de CPU del asistente del equipo; una lista dada aquí **prevalece sobre** (`auto` deja en vigor) Ajustes → Captura → Método de captura y procesos → Núcleos de procesador que DENIS puede usar; se aplica en el siguiente arranque; consulte [Núcleos de procesador para la captura](#núcleos-de-procesador-para-la-captura) |
| `--capture-backend` *env* | sí | `afpacket` en Linux, `libpcap` en el resto | `afpacket`: en Linux el anillo AF_PACKET, libpcap cuando no se abre o sigue fallando; `libpcap`: libpcap en todas partes; Ajustes → Captura → Método de captura y procesos la sustituye en `run` (tras un reinicio); consulte [Sistema de captura](#sistema-de-captura-el-anillo-af_packet-en-linux) |
| `--sweep-interval` | sí | 300 | segundos entre barridos ARP |
| `--rescan-interval` | sí | 1800 | segundos mínimos entre escaneos de puertos de un host |
| `--passive-only` | sí | desactivado | no transmitir nunca ARP, ICMP ni sondeos TCP (ni el descubrimiento IPv6 de abajo); un receptor de [contabilidad RADIUS](radius-accounting.md) configurado sigue escuchando y respondiendo a los registros que se le envían |
| `--no-capture` | sí | desactivado | no abrir ninguna captura (ninguna interfaz, ningún puerto espejo) y no enviar nada (implica `--passive-only`): para una prueba o un ensayo en una máquina que no debe vigilar su red; la consola y las demás tareas funcionan como de costumbre |
| `--flows` | sí | desactivado | contabilizar el tráfico hacia y desde fuera de la subred y decodificar protocolos industriales |
| `--profile it\|ot` | sí | `it` | `ot` solo escucha y activa el análisis de tráfico; consulte la [guía de OT](ot-guide.md) |
| `--active` | sí | desactivado | con `--profile ot`, permitir un barrido ARP suave y lento |
| `--exclude` | sí | ninguno | nunca sondear este rango (repetible); se sigue observando pasivamente. Con `--ipv6`, un dispositivo cuya dirección IPv4 está en el rango tampoco recibe ningún sondeo IPv6, y no se envía ningún eco a todos los nodos. Un dispositivo que DENIS conoce solo por una dirección IPv6 no puede excluirse |
| `--no-extended-banners` | sí | desactivado | no leer los banners de Telnet, MySQL/MariaDB, SMB y MSSQL |
| `--no-port-scan` | sí | desactivado | no escanear puertos (y por tanto no leer banners); el ajuste de la consola la sustituye en `run` ([Herramientas de seguridad](security-tools.md#interruptores-de-escaneo-de-puertos-y-ping)) |
| `--no-ping` | sí | desactivado | no hacer ping a los hosts que respondieron al barrido ARP; el ajuste de la consola la sustituye en `run` |
| `--ipv6` | sí | desactivado | descubrimiento de vecinos IPv6, identidad mDNS, SSDP y DHCPv6, y descubrimiento IPv6 activo; consulte [Conceptos](concepts.md#ipv6-opcional) |
| `--ipv6-subnet` | sí | ninguno | prefijo IPv6 que tratar como local (repetible); necesario para flujos IPv6 y decodificación industrial |
| `--east-west` | sí | desactivado | registrar el tráfico entre dos dispositivos locales como aristas de relación (el ajuste de la consola la sustituye en `run`) |
| `--passive-dns` | sí | desactivado | recordar los nombres que consultó cada dispositivo (el ajuste de la consola la sustituye en `run`) |
| `--capture-names` | sí | desactivado | leer el nombre de servidor TLS (SNI) y el host y la ruta de peticiones HTTP sin cifrar y compararlos con las listas de amenazas; no se guarda nada, la cadena de consulta se corta, nunca se leen otras cabeceras (el ajuste de la consola la sustituye en `run`) |
| `--ot-sv` | sí | desactivado | decodificar Sampled Values de IEC 61850, muestreados a una trama por flujo y segundo (el ajuste de la consola la sustituye en `run`, tras un reinicio) |
| `-l`, `--listen` | run | `127.0.0.1:8080` | dirección de la consola web (*env* `DENIS_LISTEN`) |
| `--db` | sí | `denis.db` / `denis-agent.db` | archivo de base de datos |
| `--data-dir` | run | la carpeta de la base de datos | copias de seguridad, copias subidas por agentes, base de datos GeoIP (*env* `DENIS_DATA_DIR`) |
| `--database-url` | run | ninguna (SQLite) | URL de PostgreSQL; la contraseña solo mediante `DENIS_DATABASE_PASSWORD`; necesita una compilación con PostgreSQL (*env* `DENIS_DATABASE_URL`). `DENIS_DATABASE_CA_FILE` (4.10.1, solo como variable de entorno): el archivo PEM de la autoridad que firmó el certificado del servidor de base de datos; `DENIS_PG_BIN_DIR` (4.10.1, igual): la carpeta con `pg_dump` y `pg_restore`; consulte [Alta disponibilidad](high-availability.md) |
| `--ingest-listen` | run | desactivado | aceptar agentes remotos en esta dirección |
| `--insecure-no-auth` | run | desactivado | sin inicio de sesión; solo desarrollo, se rechaza salvo que la consola esté en loopback y, desde la 4.10.1, junto con `--public-url`, `--allowed-host` o `--trusted-proxy`; cada arranque así queda en el registro de auditoría (`auth.no_sign_in`) |
| `--public-url` | run | ninguna | la dirección que escribe la gente; las claves de acceso se vinculan a ella (*env* `DENIS_PUBLIC_URL`) |
| `--allowed-host` | run | ninguno | nombre de host público que reenvía un proxy inverso local (repetible) (*env* `DENIS_ALLOWED_HOSTS`) |
| `--no-tls` | run | desactivado | HTTP sin cifrar, para un proxy que termina TLS o un túnel SSH (*env* `DENIS_NO_TLS`) |
| `--tls-name`, `--tls-dir`, `--tls-cert`, `--tls-key` | run | | nombres del certificado generado, su carpeta, o su propio certificado y clave (*env* `DENIS_TLS_*`) |
| `--secure-cookies` | run | desactivado | marcar la cookie de sesión `Secure` detrás de un proxy TLS (su nombre es entonces `__Host-denis_session`, el de un operador de MSP `__Host-denis_operator`, 4.10.0) (*env* `DENIS_SECURE_COOKIES`, 4.10.1). DENIS avisa al arrancar cuando una consola por HTTP sin cifrar es accesible desde la red sin esto |
| `--learning-minutes` | run | 1440 | cuánto tiempo se observa un dispositivo o sitio antes de que las cosas nuevas cuenten como anomalías |
| `--min-score` | run | 30 | las puntuaciones por debajo se registran como informativas, no se generan |
| `--rule-weight RULE=WEIGHT` | run | ninguno | escalar la puntuación de una regla (0 la desactiva); repetible |
| `--bucket-secs`, `--min-volume-mb`, `--min-samples` | run | 300, 5, 12 | regla de volumen: longitud del intervalo, el intervalo más pequeño que se considera, intervalos necesarios antes de fiarse de una línea base |
| `--hours-learning-days` | run | 7 | regla de horas inusuales: días observados antes de juzgar un patrón diario |
| `--silent-minutes` | run | 120 | regla de dispositivo silencioso; necesita barridos activos |
| `--retention-days` | run | 90 | eliminar el historial más antiguo que esto: muestras de tendencia, alertas, incidentes, sucesos, conexiones, el historial de acciones y de puertos de switch |
| `--threat-list` | run | ninguno | archivo de texto de direcciones y redes IPv4 maliciosas conocidas; necesita `--flows` (*env* `DENIS_THREAT_LIST`) |
| `--webhook`, `--webhook-min-score` | run | ninguno, 60 | publicar alertas como JSON (*env* `DENIS_WEBHOOK`) |
| `--syslog` | run | ninguno | enviar alertas como syslog/CEF; solo siembra el ajuste de la consola (*env* `DENIS_SYSLOG`) |
| `--openobserve-url`, `-org`, `-prefix`, `-interval` | run | ninguno, `default`, `denis`, 15 | exportar a OpenObserve; credenciales de `DENIS_OPENOBSERVE_USER` y `DENIS_OPENOBSERVE_PASSWORD` |
| `--license-file` | run | ninguno | licencia comercial firmada (*env* `DENIS_LICENSE_FILE`) |
| `--no-update-check` | run | desactivado | no contactar nunca con GitHub para buscar una versión nueva (*env* `DENIS_NO_UPDATE_CHECK`) |
| `--update-channel stable\|prerelease` | run | `stable` | ofrecer también versiones preliminares (beta / candidatas) a los evaluadores; una elección guardada en Ajustes prevalece (*env* `DENIS_UPDATE_CHANNEL`); consulte [Actualizaciones](updates.md#versiones-preliminares-para-evaluadores) |
| `--auto-security-updates on\|off` | run | ninguno | instalar automáticamente las actualizaciones de seguridad (versiones estables de la línea menor en ejecución); se usa mientras ningún administrador haya elegido en la consola, una elección guardada allí prevalece (*env* `DENIS_AUTO_SECURITY_UPDATES`); sin ella una instalación nueva empieza con ellas activadas y a una existente se le pregunta; consulte [Actualizaciones](updates.md#actualizaciones-de-seguridad-automáticas) |
| `--auto-rollback on\|off` | run, agent | on | volver por sí solo a la versión anterior cuando una versión nueva no arranca dos veces (*env* `DENIS_AUTO_ROLLBACK`); `off` conserva el marcador de actualización y una nota y no inicia nada automáticamente, para operadores que restauran a mano; consulte [Actualizaciones](updates.md#desactivar-el-retorno-automático) |
| `--update-repo` | run | el del proyecto | `owner/repo` de cuyas versiones se actualiza DENIS (*env* `DENIS_UPDATE_REPO`) |
| `--update-mirror` | run | `https://usedenis.com` | el servidor alternativo que se prueba solo cuando no se puede llegar a GitHub; un valor vacío elimina la alternativa (*env* `DENIS_UPDATE_MIRROR`); consulte [Actualizaciones](updates.md#si-no-se-puede-llegar-a-github) |
| `--backup-upstream`, `--backup-upstream-token-env`, `--backup-upstream-ca`, `--backup-upstream-allow-plain-http` | run | ninguno, `DENIS_BACKUP_TOKEN`, ninguno, desactivado | enviar las copias de esta instalación a un MSP; ver arriba. Una dirección rechazada se registra, se muestra en Estado y no se envía nada |
| `--report-to`, `--report-to-token-env`, `--report-to-interval`, `--report-to-ca`, `--report-to-allow-plain-http` | run | ninguno, `DENIS_REPORT_TOKEN`, 60, ninguno, desactivado | retransmitir dispositivos y alertas a un MSP; ver arriba. Una dirección rechazada, un token que falta y un archivo de CA inservible se registran y la retransmisión se omite |
| `--no-msp-management` | run | desactivado (`DENIS_NO_MSP_MANAGEMENT`) | sin gestión remota por un MSP en este proceso, diga lo que diga la consola; consulte [Gestión por un MSP](msp-management.md) |
| `--no-msp-console-admin` | run | desactivado (`DENIS_NO_MSP_CONSOLE_ADMIN`) | 4.10.0: el administrador de consola no puede crear ni cambiar los técnicos del MSP (Ajustes, MSP, Técnicos); se cambian solo con `denis operator` en este ordenador. Para un MSP que quiera que el equipo siga siendo la única raíz de confianza. Se muestra en Estado; consulte [Gestión por un MSP](msp-management.md#técnicos-4100) |
| `--master`, `--token`, `--master-ca`, `--master-ca-pem`, `--allow-plain-http`, `--id`, `--name`, `--site`, `--report-interval` | agent | `--report-interval` 15 | dónde y cómo informa un agente; consulte [Varios sitios](#varios-sitios-agentes). `--token` puede venir de `DENIS_AGENT_TOKEN` |
| `--no-self-update` | agent | desactivado | no tomar nunca una actualización por orden del maestro; el agente sigue comunicando su versión (*env* `DENIS_AGENT_NO_SELF_UPDATE`); consulte [Actualizar los agentes remotos](updates.md#actualizar-los-agentes-remotos) |
| `--outbox-max-mb N` | agent | `512` | el máximo de disco que pueden ocupar los informes que esperan al maestro, en MiB (al menos 64); pasado eso, o tras 72 horas, los más antiguos se descartan y se avisa al maestro (*env* `DENIS_AGENT_OUTBOX_MAX_MB`); consulte [Un sitio sigue recogiendo datos mientras el maestro no está](#un-sitio-sigue-recogiendo-datos-mientras-el-maestro-no-está) |

`--industrial-decoding=false` (4.6.2) deja de decodificar todos los protocolos industriales (Modbus, S7, DNP3, IEC 104, EtherNet/IP y los demás, GOOSE, PROFINET DCP Set, Sampled Values) en una red
que no tenga ninguno; la contabilidad de flujos, LLDP y CDP se mantienen. Está activada de forma predeterminada. En `run` es solo el valor predeterminado: *Ajustes → Captura → Interfaz de red →
Avanzado → Protocolos industriales* lo cambia de inmediato; en `agent` es el único interruptor. Mientras está desactivada, Estado muestra una nota sobre ello (con un enlace al ajuste), la respuesta de
estado tiene `industrial_decoding: false` y `/metrics` tiene `denis_industrial_decoding 0`. Tras 7 días de captura sin ver ningún protocolo industrial ni ningún dispositivo industrial, la tarjeta
*Protocolos industriales* y Estado sugieren desactivarla (un botón; DENIS nunca la desactiva por sí mismo; «Mantenerlo activado» retiene la sugerencia 30 días); consulte
[la guía de OT](ot-guide.md).

Algunas opciones más no aparecen en `--help`. `--ot-l2=false` deja de decodificar los protocolos industriales de capa 2 (GOOSE, PROFINET
DCP Set); está activada de forma predeterminada y solo existe como vía de escape. `--update-mirror` está en la tabla anterior.
`--update-api-base` (*env* `DENIS_UPDATE_API_BASE`) y `--update-download-prefix` (*env* `DENIS_UPDATE_DOWNLOAD_PREFIX`) nombran la
dirección de la API y la de descarga de un servidor GitHub Enterprise que contiene las versiones de `--update-repo`; en otro caso no
las toque.

## Detalles de la consola

Explicaciones que antes se imprimían en las pantallas de la consola. La consola muestra una versión corta detrás del pequeño botón (i) junto a la etiqueta que explica; «Más en la documentación» en ella
lleva aquí.

* Una fila por sitio: la red local y cada agente remoto que puede ver. Haga clic en una fila para abrir sus dispositivos.
* Para más de un par de agentes, esto suele ser más sencillo que copiar el archivo de la CA a cada máquina: péguelo como un único valor, por ejemplo DENIS_MASTER_CA_PEM, allí donde ya envía el token de cada agente.
* Permite que otros agentes de DENIS de otras redes informen a esta instancia por internet o por una VPN. Déjelo en blanco para una instalación independiente (el caso normal). Se guarda con el botón Guardar de arriba.
* Con (auto), DENIS elige la interfaz por sí mismo: la que tiene la ruta predeterminada. Elija una usted mismo solo cuando DENIS esté vigilando la red equivocada.

<!-- source-sha256: af02933b901d5552e21b15966f3efa0f849a7dfedc140b41b4c06c1e07d4f223 -->
