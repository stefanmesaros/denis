# Deployment and administration

## Ports and processes

| Purpose | Default | Notes |
|---|---|---|
| Web UI + API | `127.0.0.1:8080` | HTTPS (certificate created by DENIS), sign-in required; this machine only. `--listen` / `DENIS_LISTEN` changes it |
| Agent ingest | *off* | enable with `--ingest-listen 0.0.0.0:8081`; per-agent bearer tokens |
| RADIUS accounting receiver (4.6.0, Experimental) | *off* | one UDP port that only receives accounting records (1813 is the port the standard names); set up under *Network → Sign-ins → Setup*, no default address, your firewall must let the access devices reach it: [RADIUS accounting](radius-accounting.md) |

DENIS is one binary. `denis run` is the whole system for one network (collector, detection, UI). Add
`denis agent` processes for extra sites.

## The first screen: the Setup guide

On a new installation an administrator's first menu entry is the **Setup guide** (`#start`). Since 4.6.0 it is one page: the
quick start of 4.4 and the setup guide checklist are merged. It asks where DENIS gets your network from, then shows one
checklist and a first look. Old addresses (`#setup`, `#setup-guide`, `#quickstart`) open the same page. See
[Quick start](quickstart.md#2a-the-setup-guide-your-first-look-at-the-network).

## Installing on a Linux server (a permanent service)

You do not need a compiler. The installer downloads the program from the GitHub release, **checks its signature
and checksum**, sets it up as a service (systemd, or OpenRC on Alpine) and tells you where to open it.

**Supported systems:** Linux on x86-64 and ARM64, with **systemd** (Ubuntu, Debian, Raspberry Pi OS, RHEL-family,
Fedora, Arch, ...) or **OpenRC** (Alpine). Two builds of the program exist, and the installer picks one:

* Debian, Ubuntu and Raspberry Pi OS get the usual build (`denis-*-unknown-linux-gnu`). It uses the system's libpcap
  (`libpcap.so.0.8`), which the installer adds with `apt-get` when it is missing.
* Alpine and every other Linux get the **static build** (`denis-*-unknown-linux-musl`, from 4.1.1): libpcap and the C
  library are built in, so nothing else is installed and it runs regardless of which libpcap the system has (or none).
  `--static` takes it on Debian or Ubuntu too.
* **High availability** (a second node on a shared PostgreSQL database) needs the PostgreSQL build: a ready-made PostgreSQL build is attached to every release from 4.2.1 (`denis-pg-x86_64-unknown-linux-musl`, `denis-pg-aarch64-unknown-linux-musl`): static, signed like the others, so nothing needs to be built. `sudo bash install.sh --postgres` installs it, and it updates itself to the PostgreSQL build of each new release. `denis --version` ends with `(postgresql)` when it is that build. See [High availability](high-availability.md).

On a system with neither systemd nor OpenRC the installer stops and suggests `--no-service` (below).

One line, as a user who may use sudo (as root, leave out the first word):

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
```

It says what it does as it goes ("downloading the installer", "verifying the signature of the release", "OK, the installer of
release 4.10.1 is signed with the DENIS release key", "installing"), and stops with a sentence at the first step that fails,
before anything is run or changed.

**What it checks (4.10.1).** It downloads `install.sh`, `SHA256SUMS` and `SHA256SUMS.sig` of the release into a private folder
that is removed afterwards. The Ed25519 signature of the list must be made with a DENIS release key, and `install.sh` must have
the SHA-256 the list gives. The keys are written in the command itself (the two long words after `for k in`: the main key and
the [standby key](updates.md#the-two-release-keys)), so nothing that is downloaded can bring its own key: a changed file on GitHub is refused. What you trust is the place you copy the command
from: this page, or your DENIS console, whose program carries the same keys. The installer then checks the program the same way.
A command the console makes also names its release and refuses the signed list of another one. This one takes the
newest release and says which it got: that GitHub offers the newest one is not proven by the signature.

It needs `bash`, `curl` and **OpenSSL 3** (Ubuntu 22.04, Debian 12, RHEL 9 or newer). With an older OpenSSL it stops with "the
signature is wrong, or OpenSSL 3 is missing here to check it": download `install.sh`, `SHA256SUMS` and
`SHA256SUMS.sig` on another machine, check them there as below, copy `install.sh` over and run
`sudo bash install.sh --no-signature-check` (the program is then checked by its SHA-256 only). Options of the installer go at the end of
the line, after `denis-install`: `... denis-install --postgres`.

**Alpine:** the installer is a bash script and downloads with curl, so add those first, then run the line above as root without
`sudo`:

```sh
apk add bash curl openssl
```

It writes `/etc/init.d/denis` (supervised by OpenRC's `supervise-daemon`, started at boot in the `default` runlevel),
logs to `/var/log/denis/denis.log`, and gives the `denis` user's process the two capture capabilities through OpenRC
(`capabilities=`, OpenRC 0.45 or newer, so the console can still update the program). On an older OpenRC it gives the
program file the capabilities with `setcap` instead (installing `libcap-setcap` if needed); updates then go through
the installer, because the console does not replace a file that carries capabilities, and only root and the user `denis`
may run that file (4.10.1), because it gives its capabilities to whoever starts it. Manage it with
`rc-service denis status|restart|stop`.

The log files on Alpine do not limit themselves. The installer writes `/etc/logrotate.d/denis` for them (4.10.1: weekly or
from 50 MB on, four old files kept); it takes effect when logrotate is there: `apk add logrotate`.

**The user `denis`.** The service runs as a system user of that name. When a person's account is already called `denis`
(a user number from 1000 on and a login shell), a first installation stops and changes nothing (4.10.1): the service would
otherwise share its database and its key with that person. An installation that already runs that way is still updated, and
`--uninstall --purge` leaves the account alone.

**Check the installer by hand, and read it before running it** (releases from 4.1.1 on list `install.sh` in the signed
`SHA256SUMS`). The one line above makes the same check. In bash, with the two release keys from `src/update_key.rs` (the same
keys the installer carries; a signature of either is good):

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

What you see at the end (example):

```
==> Signature OK (signed with the DENIS release key)
==> Checksum OK
==> DENIS 2.51.0 is running
    Open   https://192.168.1.20:8443
    Sign in as   admin   with the one-time password below (you must change it at first sign-in):
      xxxxxxxxxxxxxxxxxxxx
    (kept in /var/lib/denis/first-admin-password, readable by denis and root only, until you change it)
```

Open the address in a browser. It warns once about the certificate (DENIS made its own; see
[HTTPS](#reaching-the-ui-securely-https-is-on-by-default) to trust or replace it), then sign in as `admin` with the
one-time password and choose your own. The installer reads the password from `/var/lib/denis/first-admin-password`, a
file only the `denis` user and root can read (mode 0600); DENIS never writes it to the journal or a log. The file is
removed when you change the password (a file whose password no longer works is also removed at the next start). Lost
it? `sudo -u denis denis user reset admin --db /var/lib/denis/denis.db`.

**What the installer changes**, and nothing else: the program at `/usr/local/lib/denis/denis` (owned by the `denis`
user, so it can update itself later — see *Update* below) with the command `/usr/local/bin/denis` (from 4.10.1 a link
to the small script `/usr/local/libexec/denis-command`, which belongs to root and runs the program as the `denis` user when root
calls it: that user can replace the program, so root never runs it, and at a terminal it gets one of its own; as root use this command rather than `sudo -u denis`, which shares root's terminal with the program where sudo has no `use_pty`; a file you name must be one that user can read or write), the
`denis` system user, the service `/etc/systemd/system/denis.service`, `/etc/denis/env` (your settings) and
`/var/lib/denis` (the data). From release 4.8.0 on, with systemd, it also puts the host helper on the disk,
**switched off** (a root-owned copy of the program in `/usr/local/libexec/denis/` and the units
`denis-host-helper.socket` and `.service`, neither enabled nor started, and the boot unit of the way back of an address
change, `denis-host-helper-revert.service`, also switched off; see [Looking after the computer](host-care.md)).
It does not touch firewalls or other services, and it never takes over a port that is in use.

**Ports.** The console listens on **8443** on every address, or the next free port if that is taken (8080, the
"usual" port, is often used by something else, so DENIS does not start there on a server). Choose yourself with
`--port 9000`. `--local-only` listens on `127.0.0.1` only (from 8080 upward), for use through an SSH tunnel:
`ssh -L 8443:localhost:8443 you@server` then `https://localhost:8443`. If you pick a port that is already in use the
installer stops before changing anything and says so. If a firewall is on (`ufw`), the installer tells you the one
command that opens the port; it does not run it.

| Option | Meaning |
|---|---|
| `--version v2.51.0` | install that release instead of the newest |
| `--port N` | console port |
| `--local-only` | listen on this machine only |
| `--name NAME` | another name or address the certificate must cover (repeatable); the machine's address and name are added automatically |
| `--dry-run` | download and verify, change nothing (no root needed): a safe way to try it |
| `--no-service` | install the program, the `denis` user, `/etc/denis/env` and the data folder, but no service (see below) |
| `--static` | take the static build even on Debian or Ubuntu |
| `--postgres` | take the PostgreSQL build (`denis-pg-*`, static; release 4.2.1 or newer; master only), for [high availability](high-availability.md). Required when running the installer again on a PostgreSQL installation (also to move one built by hand from 4.2.0 or earlier: do not use the console Update button for that). Keep the database address in `/etc/denis/env` (`DENIS_DATABASE_URL`), not in the service file, which the installer rewrites. Updates need `pg_dump` (the PostgreSQL client of your server's version) |
| `--standard` | take the standard build although a PostgreSQL build is installed (it refuses `--database-url`) |
| `--no-signature-check` | check the SHA-256 only, for a system whose `openssl` is too old for Ed25519 |
| `--uninstall` | stop and remove the program and service (and the host helper's units and copy), **keep the data** |
| `--uninstall --purge` | also delete the data (and the host helper's `/var/lib/denis-host-helper` and its opt-in file `/etc/denis-host-helper/allow-shutdown`), the settings and the `denis` user. What DENIS keeps on another disk stays and is named. If a remote agent is installed here too, the program, the `denis` user and the agent's files stay (4.10.1) |
| `--uninstall --purge --purge-storage` | also delete DENIS's folders on other disks (4.10.0). Stops before anything is removed if one of the disks is not mounted |
| `--storage FOLDER` | prepare a folder on another, mounted disk for the data or the backups (4.10.0): see [Preparing the disk](operations.md#preparing-the-disk-installsh---storage-4100). With DENIS 4.10.0 or newer already installed, nothing is downloaded or updated |

**Without a service (`--no-service`).** For a system with neither systemd nor OpenRC, or to run DENIS under your own
supervisor (runit, s6, supervisord, a container). The installer verifies and installs the program as usual, creates
the `denis` user, `/etc/denis/env` (readable by the `denis` group, since the program reads it itself) and
`/var/lib/denis`, gives the program file the capture capabilities with `setcap`, and prints the command to start it:

```sh
su -s /bin/sh denis -c 'exec /usr/local/libexec/denis-with-settings /etc/denis/env /usr/local/lib/denis/denis run --db /var/lib/denis/denis.db'
```

The first start writes the one-time `admin` password to `/var/lib/denis/first-admin-password` (mode 0600) and says
where it is. The console cannot update a program file that carries
capabilities, so update by running `bash install.sh --no-service` again (stop DENIS first, start it afterwards). Only root
and the user `denis` may run that file (4.10.1).
`--agent --no-service` does the same for a remote agent (`denis agent --db /var/lib/denis-agent/agent.db`).

**Change a setting later** (port, extra certificate names, alert webhook…): edit `/etc/denis/env` and
`sudo systemctl restart denis` (OpenRC: `rc-service denis restart`). Any `denis run` option that has an environment name can go there, for example
`DENIS_LISTEN=0.0.0.0:9443`, `DENIS_TLS_NAMES=denis.example.lan`, `DENIS_WEBHOOK=…`, `DENIS_NO_UPDATE_CHECK=1`.
An on/off setting takes `1`, `true`, `yes` or `on`, and `0`, `false`, `no`, `off` or nothing (before 4.10.1 only `true` and `false`: any other value kept DENIS from starting).
The file is only readable by root. When `DENIS_LISTEN` names the machine's own address (not `0.0.0.0`) and that address
is not on an interface yet when DENIS starts (a late link or DHCP), Linux binds it anyway (`IP_FREEBIND`) and the log
says so; the console answers as soon as the address appears. DENIS looks for the address every 30 seconds: when it has not
appeared after 5 minutes (usually a typo in `DENIS_LISTEN`), the log says so as an error and the Health page warns until it
appears. The port for agents (`--ingest-listen`) and the standby node of a pair are bound the same way; only the log
says that their address is missing. On other systems DENIS stops with "address not available".

The management address can be changed from the console (4.8.0, Experimental, [Looking after the computer](host-care.md#the-management-address))
only while DENIS listens on every address (`DENIS_LISTEN=0.0.0.0:<port>` or `[::]:<port>`): the change is kept only by
pressing Keep in a console opened at the new address, and DENIS must answer there. With `DENIS_LISTEN` naming the old
address, or loopback behind a reverse proxy, the change is refused and is made on the computer itself.

**Update.** The console tells administrators when a new version exists (Settings → System → Updates, or the banner under the
header) and **installs it itself** with one click — no root needed, because `/usr/local/lib/denis` is owned by the
`denis` user (`ReadWritePaths` is the one exception `ProtectSystem=strict` allows). It backs the database up to
`/var/lib/denis/backups/` first and keeps the old program as `/usr/local/lib/denis/denis.previous`. Prefer to control
it yourself, or air-gapped: run the installer again (`sudo bash install.sh`, after downloading the newest one; on a PostgreSQL installation add `--postgres`; without it the installer stops instead of replacing the build when it recognises the installation, see [High availability](high-availability.md)) instead —
same backup, same result (data in PostgreSQL is not backed up by the installer: take a `pg_dump` first). It does not go back
to an older version by itself: when the release offered as the newest is older than the installed one it stops, and
`--version vX.Y.Z` is the way to go back on purpose (4.10.1). The new program is written beside the old one before the service is stopped; if the installer
cannot finish after that (a full disk, a lost connection), it puts the previous program back and starts the service again
(4.10.1). An installation from before this existed (the program straight at `/usr/local/bin/denis`,
owned by root, not writable by the service user) needs `sudo bash install.sh` run **once** to move it into the new
layout (it also updates the systemd unit's `ExecStart`/`ReadWritePaths`, which only root can do); every update after
that can be the one-click kind. Only stable releases are offered unless an administrator opts in to pre-releases
(release candidates, for testers; see [Updates](updates.md#pre-release-versions-for-testers)). If GitHub cannot be reached, the
same signed files are fetched from `usedenis.com`, which can be switched off. Remote agents are updated from the **Sites**
page, by hand by default: see [Updating remote agents](updates.md#updating-remote-agents).

**If something is wrong.** `systemctl status denis` and `journalctl -u denis -n 30` say what happened (OpenRC:
`rc-service denis status` and `tail -n 30 /var/log/denis/denis.log`). The usual one:

* *`Address already in use`* means the port in `/etc/denis/env` was taken after the installer chose it (another program
  started, or you moved it). DENIS exits, changes nothing else, and systemd tries five times in two minutes and then
  leaves the service *failed*. Set a free `DENIS_LISTEN` in `/etc/denis/env`, then
  `sudo systemctl reset-failed denis && sudo systemctl restart denis`. `ss -ltnp` shows who holds a port.
* *No devices*: see [Troubleshooting](troubleshooting.md).

### Without the installer

The same thing by hand (x86-64 shown; the ARM64 file is `denis-aarch64-unknown-linux-gnu`; for the static build
take `denis-x86_64-unknown-linux-musl` and skip the libpcap package):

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

(`SHA256SUMS.sig` is an Ed25519 signature of `SHA256SUMS`; the installer checks it with the project's release keys.
To check it yourself: the keys are in `src/update_key.rs`, and `openssl pkeyutl -verify -rawin` verifies it. From 4.6.1
the first line of `SHA256SUMS` is `# denis-release <version>`, signed with the rest: check that it names the release you
downloaded. `sha256sum -c` skips it as a comment; the installer refuses a list of 4.6.1 or later that does not name
the release it asked for.)

Or **build from source** (needs [Rust](https://rustup.rs)): `sudo apt install build-essential libpcap-dev`,
`cargo build --release` (the static build: [below](#building-the-static-program-yourself)), `sudo install -m755 -o denis -g denis target/release/denis /usr/local/lib/denis/denis`
(after the `useradd`/`install -d` steps above), then the service steps above.

The service runs as the unprivileged `denis` user with only the capabilities packet capture needs
(`CAP_NET_RAW`, `CAP_NET_ADMIN`; no `setcap` is needed) and keeps its data in `/var/lib/denis`. The unit's syntax is
checked with `systemd-analyze verify`; read the comments at the top of `packaging/denis.service`.

The first-start administrator password is written to `first-admin-password` in the data folder, readable by the
service user only (mode 0600): read it with `sudo cat /var/lib/denis/first-admin-password`, or run
`sudo -u denis denis user reset admin --db /var/lib/denis/denis.db` for a new one. The journal shows only where the
file is, never the password (a DENIS before 4.7.0 printed it to the journal). The password must be changed at the
first sign-in, and the file is removed then; a file whose password no longer signs anyone in (after
`denis user reset`, or left from an earlier database) is removed at the next start. An installation that already has
its administrator gets no file. Each tenant's first administrator gets its own file, in that tenant's data folder
(`<data folder>/tenants/<tenant>/first-admin-password`). On Windows the file has no mode bits: it takes the
permissions of the data folder, which `install.ps1` restricts to Administrators and SYSTEM (best effort: a data folder
with wider permissions gives the file the same).

### Building the static program yourself

The release files `denis-x86_64-unknown-linux-musl` and `denis-aarch64-unknown-linux-musl` are built with the musl C
library and libpcap linked in. They need nothing installed and run on Alpine, Debian, RHEL, Arch, systems with
`libpcap.so.1` or with no libpcap at all. They are built in an Alpine container, so only Docker is needed. The script is in the source tree of a release (it is not
in the release files):

```bash
tools/build-musl.sh                              # -> ./denis-<arch>-unknown-linux-musl (this machine's CPU type)
tools/build-musl.sh --smoke ./denis-aarch64-unknown-linux-musl   # run it in a clean alpine container
FEATURES=postgres tools/build-musl.sh            # the PostgreSQL flavour -> ./denis-pg-<arch>-unknown-linux-musl
```

What the script does in the `rust:1-alpine` container (pinned by digest in the script; the release workflow runs the same script):

```sh
apk add gcc musl-dev libpcap-dev pkgconf linux-headers file   # libpcap-dev includes the static libpcap.a
export RUSTFLAGS="-C target-feature=+crt-static"           # link the C library in
export PKG_CONFIG_ALL_STATIC=1                             # make the pcap crate link libpcap.a, not libpcap.so
cargo build --release --locked --target "$(uname -m)-unknown-linux-musl"
file target/.../denis                                      # must say "static-pie linked" (or "statically linked")
```

`--smoke` starts the result in a plain `alpine:latest` container with no package added: `denis --version`,
`denis interfaces`, then `denis run --passive-only` until `/api/health` answers.

The build is for the CPU of the machine (or Docker VM) it runs on: an Apple silicon Mac makes the ARM64 file. The
x86-64 file is made by the release workflow on an x86-64 runner (or locally with `docker run --platform linux/amd64`,
emulated and slow). The release build of the `denis` crate needs about 3 GB of memory; give Docker that much, or swap.

## Reaching the UI securely: HTTPS is on by default

DENIS serves the console **and the agent port over HTTPS out of the box**. On first start it creates a small
certificate authority ("DENIS local CA") and a server certificate for `localhost`, this machine's name and addresses
(and any `--tls-name`). The certificate lasts about two years and is **renewed automatically** before it ends, or
when the machine gets a new address. Since 4.11.0 a new authority and its certificate have ECDSA P-384 keys; an
authority that exists stays, with certificates of its own kind, so nothing has to be trusted again. TLS 1.2/1.3 only, with the
[post-quantum key exchange](security.md) for whoever offers it, HTTP/2 offered, session cookie marked `Secure` and called
`__Host-denis_session` ([details](security.md#the-session-cookie-4100)).

The authority can only vouch for this console: it is created with X.509 name constraints that limit it to the
console's own host names (and their subdomains) and to private, loopback, link-local and carrier-grade-NAT
addresses (plus any public address the machine has or is named with). Even someone who later copies `tls/ca.key`
cannot use it to impersonate another website to a browser that trusts the CA. A new `--tls-name`, a
new name of the machine or a new public address outside those names does **not** make a new authority (since 4.10.1;
before, one was made within the hour, and every agent that pins the old one stopped reporting): the certificate goes
without it, and the log and the Health page (`tls_names_not_covered`) name what is missing. To cover it, delete
`tls/ca.pem` and `tls/ca.key`, restart, trust the new CA, and give agents the new file with `--master-ca`. DENIS makes a
new authority by itself only when there is none or when it ends within a year, and keeps the one it replaces as
`ca.pem.previous` and `ca.key.previous`. An authority made by an earlier version has no constraints: it keeps working, and the log and the Health page
warn until you replace it (delete `tls/ca.pem` and `tls/ca.key`, restart, trust the new CA, and give agents the
new file with `--master-ca`).

Browse to **https://localhost:8080** (or the address and port you set in `DENIS_LISTEN`). Browsers do not know the DENIS authority, so they warn once. Two ways to make the
warning go away:

* **Trust the DENIS CA once**: *Settings → Sign-in & security → HTTPS certificate → Download the CA certificate* (or copy
  `tls/ca.pem` from beside the database) and add it to your browser or operating system's trust store. From then on
  the generated certificate is trusted, including after every automatic renewal.
* **Use your own certificate** (Let's Encrypt, your company CA, a purchased one): *Settings → Sign-in & security → HTTPS certificate → Use my
  own certificate…*, paste the chain and the private key. DENIS checks that they belong together and are valid, and starts
  using them **immediately, without a restart**. *Go back to the generated certificate* undoes it.

Prefer files? `denis run --tls-cert fullchain.pem --tls-key privkey.pem` uses your files instead (re-read every 6 hours,
so a renewed certificate needs no restart), and the console's upload is then disabled. Certificates and keys live in
`tls/` beside the database (`--tls-dir` to move it); keys are readable by the DENIS user only.

Agents on other machines trust the master's certificate with `--master-ca`: give them the CA file
(`tls/ca.pem`, downloadable from the console). For more than a couple of agents, copying a file to
every machine is the tedious part — not renewal: the CA itself is long-lived and does not change
when the master's own certificate renews, so an agent set up once keeps working across every later
renewal without touching it again. To skip the file copy itself, use `--master-ca-pem`
(or `DENIS_MASTER_CA_PEM`) with the certificate's *text* instead of a path — *Settings → Sign-in & security → HTTPS
certificate → Copy for --master-ca-pem* puts it on the clipboard, ready to push through whatever
already deploys each agent's token (a secrets manager, Ansible, cloud-init), with nothing extra to
transfer per machine. Give either `--master-ca` or `--master-ca-pem`, never both.

Because a listener that is not on loopback accepts any `Host` name, put a firewall in front of it if it is reachable
from a network you do not fully trust.

**Plain HTTP (only when something else provides TLS):** `--no-tls` serves plain HTTP. Use it behind a reverse proxy
on the same machine, or with an SSH tunnel (`ssh -L 8080:localhost:8080 you@server`). **Do not** expose plain HTTP on a
network: sign-in credentials and the session cookie would cross it in clear text.

**TLS reverse proxy on the same machine** (for a shared console). Example with Caddy (automatic certificates):

```
denis.example.com {
    reverse_proxy 127.0.0.1:8080
}
```

Start DENIS with `--no-tls --secure-cookies --public-url https://denis.example.com`. While the UI listens on loopback
DENIS refuses any `Host` name it does not know (protection against DNS rebinding); `--public-url` tells it the public
name is fine and it is also what [passkeys](security.md#passkeys) are bound to. Caddy passes the original `Host` on by
default; with nginx use `proxy_set_header Host $host;` (when the public port is not 443, use `proxy_set_header Host
$http_host;` so the port is passed on) and `proxy_set_header X-Forwarded-For $remote_addr;` (DENIS uses
the last `X-Forwarded-For` entry to rate-limit sign-in attempts per client and in the audit log). Name the proxy in
`DENIS_TRUSTED_PROXIES` or `--trusted-proxy` (addresses or CIDR ranges, comma-separated): `--trusted-proxy 127.0.0.1`
for a proxy on this machine (needed on a new installation since 4.6.1; an upgraded one still takes the header from a
proxy on this machine without it, and Health asks to name it), or the address of a proxy on another machine (a load
balancer). Without it every client behind that proxy shares its address for the sign-in limits
([Security](security.md#sign-in-limits-and-lock-out)).

A change under *Settings, MSP* or on the storage page is accepted only from the console's own page: DENIS compares the
browser's `Origin` with the `Host` the proxy passes on and, since 4.10.1, also with the names given in `--public-url` and
`--allowed-host`. Anything else is refused with `cross_origin_refused`; when that happens to you behind a proxy, set one
of the two.

## Users and roles

Manage users on the **Users** tab (admins) or with the CLI on the server:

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

`denis user` works on the SQLite file (`--db`, `--data-dir` for where `secrets.key` is) or, on a PostgreSQL
installation, on the database of `--database-url` (the same value as `denis run`, the password in
`DENIS_DATABASE_PASSWORD`), so a locked-out installation can always be recovered from the host's shell. What it changes is in
the audit log since 4.10.1, under the console's action names (`user.create`, `user.reset_password`, `user.update`,
`user.site_access`), by `command line` and with the name of the account on the host.

| Role | Can |
|---|---|
| **viewer** | see everything, export CSV, open the report |
| **editor** | + edit assets, add/import assets, acknowledge alerts, start scans |
| **admin** | + manage users, agent tokens, view the audit log, delete manual assets |

Rules: new and reset passwords are one-time and **must be changed at first sign-in**; passwords need ≥ 12
characters; five wrong passwords from one address lock that account out *for that address* for 30 seconds (doubling for
repeated failures, up to 15 minutes; the exact limits, and why a stranger cannot lock the owner out, are in
[Security](security.md#sign-in-limits-and-lock-out)); sessions end after 12 h idle or 7 days; changing a password signs out the user's other sessions;
**the last enabled administrator cannot be removed or demoted**, and since 4.3 neither can the last one who is not
limited to some sites ([site administrators](tour.md#users-administrators)). Everything security-relevant is in the
audit log.

## Multiple sites (agents)

### The easy way

1. On the master, make sure it accepts agents: *Settings → Capture → Network interface → Accept remote agents at*
   (for example `0.0.0.0:8081`), then restart. Or start it with `denis run --ingest-listen 0.0.0.0:8081`.
2. Open the **Sites** tab and press **Add agent**. Give the agent an id (and, if you like, a name and a site; the id
   `local` and ids that begin with `demo-` are reserved),
   and DENIS creates its token and shows the exact commands, with this master's address and CA certificate filled
   in, ready to copy: one for Linux, one for Docker and one for running `denis agent` by hand. The token is shown
   once.
3. Run the Linux command on the remote machine. It looks like this (the dialog fills in the values; the CA
   certificate follows as the text after `<<'PEM_…'`, a random delimiter). The installer then asks for the token:
   paste it from the dialog. Since 4.1.1 the token is not on the command line, where other users of the machine could
   read it in the process list, and not in the shell history (`DENIS_AGENT_TOKEN` in the environment or
   `--token-file FILE` work too; `--token` still works). `denis run` and `denis agent` say in their log when a
   secret (`--webhook`, `--token`, `--enroll-code`) is on their command line instead of in the environment (4.10.1).

![Sites, One-line enrolment: the address, how many agents and an optional label and site](img/sites-enroll.png)

![The enrolment code, shown with an example code: the one-line command and the same for other ways to install, and the agents that have enrolled](img/sites-enroll-code.png)

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/download/v4.10.1; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); [ "$r" = 4.10.1 ] || no "the signed list is of release $r, not 4.10.1"; h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install --version v4.10.1 --agent --master https://MASTER:8081 --id branch-1 --name 'Branch office' --site Branch --flows --master-ca-pem - <<'PEM_7Q2K9XWA'
-----BEGIN CERTIFICATE-----
…
-----END CERTIFICATE-----
PEM_7Q2K9XWA
```

**One-line enrolment (4.4).** Instead of an agent id and a token, make a code: **Sites, One-line enrolment**. Choose which of the
master's addresses goes into the code (the one on your network, or the public one), how many agents it may enrol (1, or a
number for a fleet) and press *Create code*. The code works for 24 hours and only for that many agents; each agent gets its own
token. The dialog shows the command and the same for cloud-init, EC2 user-data, Docker, Ansible and systemd, and a live
*Waiting for the agent to enrol... Connected: <id>* state while you run it:

```
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install --agent --enroll dme1.…
```

The code carries the master's address and, for a master with its own certificate authority, the SHA-256 of that certificate.
The line checks the signature and the checksum of `install.sh` before it runs it, with the release keys written in the line
([what it checks](#installing-on-a-linux-server-a-permanent-service)), and stops when anything is wrong; the commands for
cloud-init, EC2 user-data, Ansible and Add agent do the same. `install.sh` (which then checks the release's signature and checksum) fetches the certificate from the master's console, uses
it only if its SHA-256 is the pinned one, exchanges the code for the agent's permanent token and writes it into
`/etc/denis/agent.env` (mode 600). The code is on the command line of the one-liner, so on a shared machine give it in the
environment (`sudo -E`, `DENIS_ENROLL_CODE`) or in a file (`--enroll-file FILE`) instead. The agent program does the same by
itself when it starts with `DENIS_ENROLL_CODE` and no token (Docker, systemd, Ansible): it keeps the result under
`<data folder>/enrolled/` and ignores the code afterwards. `denis agent-enroll` is the step on its own. **Revoke the code** in
the dialog (or `DELETE /api/enroll-codes/{id}`) to stop it early; agents already enrolled keep their tokens. An agent older than
4.4 simply keeps using Add agent. Add agent is unchanged.

**If an enrolment is cut off (4.5.2).** On the master, taking one use of the code, making the agent's token and writing the audit
entry are one database transaction: a crash or an error leaves all of it or none of it, never a used code without a token. If
only the *answer* is lost (a dropped connection, a restart of the master at that moment), the agent repeats the same request
(three tries, with the same random proof it generated for this one exchange). Within five minutes of the first try, and as long as
the token that first try issued was never used, the master answers again for the same agent id with a **new** token, revokes that
first one and takes no second use of the code. Only the token that enrolment issued can be replaced: a credential issued since by
hand (for example an administrator's re-issue) is never touched by the old proof. The five minutes hold also when the code's own
expiry falls inside them (the expiry ends only new enrolments). The first use of a token is recorded in the same database statement
that checks it is still active, so a first request and a repeat cannot both win. On the agent, the proof is written to a private
file next to the target folder (`.enrolled.pending`, mode 600, flushed) before the first request and removed after the result is
published, so the same agent started again after a crash or a restart repeats the request with the same proof (a record older than
five minutes, or for another code or id, is not reused); everything that writes the folder runs under one lock file
(`.enrolled.lock`), and a second writer is told to wait. After five minutes, with a different proof, or once the first token has been used, the repeat is
refused as before, and the way out is also as before: revoke and delete that id under **Sites**, then enrol again (one more use of the
code is spent). On the agent, the result (`master`, `token`, `id`, `ca.pem` and a `manifest` with their SHA-256) is built in a
hidden folder next to `enrolled/` and moved into place with one rename, the manifest being the sign of a finished enrolment;
a folder that does not match its manifest is reported as damaged and not used. A folder, or a file in it, that is a link or
belongs to another user is refused, and permissions are only ever narrowed (folder 700, files 600). A folder written by an
earlier version (no manifest) is accepted as it was.

`install.sh --agent` downloads the same signed release as the master install and checks its signature and
checksum before changing anything. It then installs the program the same way, writes `/etc/denis/agent.env` (mode
600, because the token is in it), puts the CA at `/etc/denis/ca.pem`, installs the `denis-agent` service and starts
it. Within a minute or so the agent appears under **Sites** on the master. Details:

* `--dry-run` downloads and verifies and says what it would write, without changing anything or needing root.
* It refuses to run on a machine that already runs the master (the same network would be watched twice); add
  `--allow-master-here` if you really mean it.
* `--master-ca-pem FILE` takes a file instead; leave the option out when the master uses a publicly trusted
  certificate. `--master-ca-pem -` reads the text from standard input, which the command leaves to the installer.
* A plain `http://` master address is refused unless you add `--allow-plain-http` (a VPN or tunnel you trust). The
  dialog never adds it for you: it warns, and you add the option yourself.
* Agent mode needs release 4.1.0 or newer (a 4.1.0 release candidate counts too). Without `--version` the installer
  takes the latest stable release; a release candidate must be named with `--version`, because "latest" skips
  pre-releases.
* On Alpine the agent is an OpenRC service too (`/etc/init.d/denis-agent`, log `/var/log/denis/denis-agent.log`), and
  the static build (agent mode on Alpine therefore needs 4.1.1 or newer).
* To change settings later, edit `/etc/denis/agent.env` and `sudo systemctl restart denis-agent` (OpenRC:
  `rc-service denis-agent restart`), or run the
  installer again with the new token. Running it with `--agent` alone updates the program and keeps the settings.
  `--agent --uninstall` removes the service (`--purge` also deletes its data and settings).
* Docker: see [Docker, Run a remote agent](docker.md#run-a-remote-agent).

### By hand

On the master:

```bash
denis run --ingest-listen 0.0.0.0:8081
denis agent-token issue --id branch-1 --label "Branch office"     # prints a token once
```

At the remote site:

```bash
DENIS_AGENT_TOKEN=dat_… denis agent --master https://MASTER:8081 --master-ca /etc/denis/ca.pem --id branch-1 --name "Branch office" --site Branch --flows
```

The agent's settings can also come from the environment (`DENIS_MASTER`, `DENIS_AGENT_TOKEN`, `DENIS_AGENT_ID`,
`DENIS_AGENT_NAME`, `DENIS_AGENT_SITE`, `DENIS_FLOWS`, `DENIS_MASTER_CA` or `DENIS_MASTER_CA_PEM`); that is how the
installed service and the Docker image are configured. `packaging/denis-agent.service` is the service file the
installer uses; it needs no editing.

### A site keeps collecting while the master is away

From 4.5.4 an agent that was set up once does not need the master to start or to keep its data.

* **Start.** Before it starts collecting, the agent asks the master once (`/api/v1/ping`). If the master **cannot be
  reached** (the name does not resolve, the connection or the TLS handshake fails, it times out, or a proxy answers
  with an error) the agent starts anyway, says `collecting, master unreachable since ...` in its log and keeps
  trying. The start stops only when the master **refuses** the agent (HTTP 401: the token is unknown or revoked;
  403: the token is not valid for this agent) or when the agent's own configuration cannot be read (no token, an
  unreadable CA file). **While it runs**, the same two answers mean the same thing (since 4.6.1; before, a 403 counted
  as "master unreachable"): the agent says `collecting_master_refuses`, keeps collecting and keeps its reports on
  disk, and sends them once it is started with a token the master accepts.
  A first enrolment with a one-time code still needs the master: the code is exchanged there.
* **Queue on disk.** Every report is written into the agent's own database (table `agent_outbox`) before it is sent
  and deleted when the master acknowledges it. A report that waits is sent again unchanged, also after a restart of
  the agent or of its machine, with the same run id and number, so the master does not count it twice. When the
  master is back, the waiting reports go out oldest first, about one a second.
* **Bounds.** The queue keeps at most 512 MiB of reports (`--outbox-max-mb`, `DENIS_AGENT_OUTBOX_MAX_MB` in
  `/etc/denis/agent.env`; at least 64) and no report longer than 72 hours. Past a bound the **oldest** reports are
  dropped and counted. 512 MiB is a best guess, not a measured figure: a quiet site stays far below it for the
  whole 72 hours, a busy site with `--flows` may reach it sooner. The database file grows by what waits and does
  not shrink again on its own; plan the disk for the bound.
* **Honest gaps.** The agent's next report tells the master how many reports were dropped and which time span they
  covered. The master records it in its ledger of received reports (on **Sites**, under "Incomplete data", and as a
  notice), writes it to the audit log (`agent.batches_dropped`) and shows it in **Health** for seven days ("Remote
  sites gave up reports they could not deliver to this master ..."). Since 4.6.0 this also holds for a report the
  master refused (as too large, or after failing on it 20 times): what it carried is told once, by the master
  itself or by the agent's next report. When the dropped reports belonged to a run
  the master had already heard from, Sites also shows the hole in their numbers ("never arrived"); both lines then
  describe the same reports (best guess: the agent does not say which numbers it dropped). The traffic records of that
  span are missing at the master; devices are not, because the agent sends every device again once the master
  answers. Alerts for what happened during an outage are raised when the reports arrive, not when it happened.
* **Stop and restart.** A planned stop (`systemctl stop denis-agent`, an update) writes the last collection window
  into the queue and offers what waits to the master for a few seconds; what is not acknowledged by then is sent
  by the next start; a send that hangs at that moment is not waited for (4.6.0). A crash or a power cut loses at most
  what was collected since the last report was written (one report interval, or up to a minute while reports wait),
  never a report that was written: since 4.6.0 each write of a report to the queue is synced to disk (one sync per
  report interval). Reports queued under another agent id (the agent was enrolled again with a new `--id` and kept
  its data folder) are dropped at the start and counted, because the master refuses them for this token (4.6.0).
* **A busy master.** When the master answers "too many reports right now" (HTTP 429) or "retry shortly" (HTTP 503
  with `Retry-After`: it is not the leader of a pair, or its database failed for a moment), the agent keeps the
  report, waits as long as the master asks and stays `reporting`; such a report is never dropped for it (4.6.0).
  Since 4.6.0 a master answers an error of its own database that way instead of with HTTP 500, which an agent
  counts and, after 20 in a row for one report, drops the report for. A 503 without `Retry-After` (a proxy in front
  of a master that is down) counts as "master unreachable".
* **Status.** `agent-status.json` in the agent's data folder (for the installed service
  `/var/lib/denis-agent/agent-status.json`) says `reporting`, `collecting_master_unreachable`,
  `collecting_master_refuses` or (since 4.6.1) `stopped` after a planned stop, since when, why, how many reports wait
  and how many were dropped since the start, and `reporter_restarts`. `updated_at` is when the state last changed;
  `alive_at` (4.6.1) is when the running agent last wrote the file, at least every 5 minutes. A file whose `alive_at`
  is more than 15 minutes old and that does not say `stopped` belongs to an agent that ended without a planned stop (a
  crash, a kill, a power cut). It holds no token and no address.
* **The report loop is watched.** If the part of the agent that builds and sends reports fails (an error in the
  program), it is started again after a short pause and the failure is counted: in `agent-status.json`
  (`reporter_restarts`), in the agent's log, and on the master as a notice for the site and an audit row
  (`agent.reporter_restarted`). What that part held in memory at that moment (at most about one report interval of
  records) is lost; reports already on disk are not. If it fails more than 5 times within 10 minutes the agent ends
  with an error, so that systemd or OpenRC starts it again.
* **A report the master refuses.** When the master refuses a report as unacceptable (HTTP 400 or 422) its records
  are dropped, but its devices are sent again with a later report (at most 3 times an hour, so a device the master
  refuses itself does not make every report a refused one).

What is checked and how (verified by automated tests against the real ingest code and a local listener, not on a
real WAN link or with the installed service): a start with nothing listening at the master's address, a restart in
the middle of an outage, the queue at its size and age bound, a 401 at the start, a planned stop. The 512 MiB
default and the catch-up time after a long outage are not measured.

### Windows and macOS

There is no agent installer for Windows or macOS yet. `packaging/install.sh` is Linux only (systemd, OpenRC, or `--no-service`). The
Windows script `packaging/install.ps1` has not been verified, and there is no signed Windows release, so an agent
on Windows is not something we can support today. On macOS (or anywhere else) you can download the program and
run `denis agent ...` by hand as above, but there is no service setup and capture needs administrator rights;
these paths have not been tested for agents. For a site without a Linux machine, run the agent on a small Linux
box or in Docker on the site's network.

* Each agent has **its own token, bound to its id**; a token cannot speak for another agent. Revoke it with
  `denis agent-token revoke --id branch-1` (or in the **Sites** tab): the agent is cut off immediately.
* Agents only make *outbound* connections. They send changes every 15 s and keep unsent data in the queue on disk
  (see above) while the master is unreachable.
* **The ingest port speaks the same HTTPS as the console** (the DENIS local CA or your own certificate; see
  [HTTPS](#reaching-the-ui-securely-https-is-on-by-default)), and the agent pins the master's CA with
  `--master-ca` / `--master-ca-pem`. Across the Internet, a firewall rule limiting the port to the agents'
  addresses, or a VPN (WireGuard/Tailscale/SSH tunnel), is still worth adding. Repeated bad tokens from one
  address are throttled; a valid token is never refused for its address.
* The listener can also be switched on from the console (*Settings → Capture → Network interface*, "Accept
  remote agents at"); like the interface choice, it needs a restart to take effect.
* Give each site its own learning period; the master handles it automatically.
* **Set the agent's clock** (NTP). The master drops records dated more than 1 hour ahead of its own clock or more than 7
  days old, and the Health page names an agent whose records are dropped for that reason. A device time from before
  the year 2000 (a board without a battery clock reports 1970) is replaced by the master's time and counted the same
  way; a device's "last seen" never moves backwards because of an agent's report.
* **New devices of an agent** count against the same limits as the master's own: at most 50,000 devices per site and,
  after the site's first hour (its first full sync), at most 2,000 new devices a minute. A site that is close to the
  50,000 (90 %) gets room back by itself: once an hour DENIS removes devices of that site that were not seen for 30
  days and that nothing refers to (no name, owner, status or note, no alert or event, no enforcement action, not part of
  a device with several interfaces, not named by a rule, exception, watch or the hands-off list). A device that was
  seen once only (for at most a minute) goes after 7 days, also when it has its new-device alert and nothing else (since 4.10.1;
  the alert goes with it): invented hardware addresses leave such devices, and before they kept a site full until their
  alerts reached the end of the retention. A device with any other alert stays. Such a device comes
  back as a new device if it is seen again. A site below that mark is never touched.
* **Deleting a site does not revoke its agent's token.** If the agent keeps running, its next report registers the
  site again; DENIS then writes `agent.site_recreated` to the audit log and the log, and holds the site's new devices
  to 2,000 a minute from its first report. Revoke the token as well if the agent should not report.
* **One agent configuration on two machines** (a copied virtual machine or SD-card image): the master notices two runs
  of one agent id that take turns, logs "two collectors report as agent ...", and still recognises a resent batch of
  either as a duplicate. Enrol the copy as an agent of its own. The master also logs when an agent's report sequence has
  a gap (batches the agent dropped); after 20 failed attempts an agent drops a batch's traffic records but sends its
  devices again. Give the site its **time
  zone** on the Sites page so hour-of-day rules (`unusual_hours`) use the site's local time, not the master's.
* A report is size-checked on arrival (at most 32 MB, and a fixed number of devices, traffic windows and so on); see
  [Security](security.md#what-a-master-accepts-from-an-agent).
* **Overlapping private ranges.** Two sites may both use 10.0.0.0/24: a device is `(site, MAC)`, so their
  devices never mix. Bind each switch and each enforcement connector to its site (Network → Equipment and
  Settings → Response policy show **Site** once there are two or more sites), so that DENIS never acts on a
  device of one site through the firewall of the other. Unbound ones keep working but are marked "Not
  bound to a site" and need a ticked warning to block. See [Concepts](concepts.md#what-a-device-is-site-vlan-mac).
* Do not point a second collector at a network the master already captures itself: every device would be
  listed twice ([Concepts](concepts.md#visibility-what-can-be-seen-from-where)).

## MSP: keeping a copy of a customer's backups

If you run one DENIS install per customer and manage them, you can have each customer's install
push its own scheduled backups to your own master too — so you still have yesterday's device list
(and everything else in the database) if a customer is ever hit by ransomware, without needing any
inbound access to their network.

On your (the MSP's) master, issue the customer a token the same way as for an agent — this only
grants backup uploads, nothing else, unless you also set them up as a reporting agent:

```bash
denis run --ingest-listen 0.0.0.0:8081   # if not already running for agents
denis agent-token issue --id customer-a --label "Customer A"
```

On the customer's own install:

```bash
DENIS_BACKUP_TOKEN=dat_… denis run --backup-upstream https://YOUR-MSP:8081
```

* Their local scheduled backups (*Settings → Data → Backups*) are unaffected. **How often the
  newest one is also pushed to you** is a separate schedule the customer sets themselves
  (*Settings → Data → Backup schedule*, "Uploading to your MSP"): manually only, every 8/12/24 hours, or
  every 7 days — independent of their own local backup schedule, and only shown once
  `--backup-upstream` is configured. It never triggers a new backup by itself; it just pushes
  whatever the newest one already is when it is due.
* The copy pushed to you is the database only (4.9.0): it never holds the customer's control store (operators,
  their password hashes and second factors, customer links and signing keys), which their local backups do carry. A
  restore of your copy brings back their database only; they restore their operators from their own local backup (see
  [Operations](operations.md#backup-and-restore)).
* On your side they land under `backups/from-agents/customer-a/` next to your own database's
  backups, named the same way, but with their own retention: **how many of a given customer's
  uploads you keep** is your own setting (*Settings → Data → Backup schedule*, "Customers' backups to keep",
  default 10; the uploads themselves are listed in the *Backups* card), unrelated to that customer's local `keep`.
  The newest upload of each day (UTC) is kept first, for as many days as the number allows, and only the places left over go
  to further uploads of those days (4.10.1). So many uploads on one day never remove the only backup of an earlier day
  while there are places for both. With the default of 10 and one upload a day you have ten days; with a number of 1 there
  is only the newest one, so keep at least a few.
* **Not for a customer on PostgreSQL.** You take SQLite backups only. An install on PostgreSQL started with
  `--backup-upstream` says so in its log at the start and on its Health page and sends nothing (4.10.1; earlier versions
  tried, and the MSP refused each upload). Its PostgreSQL server needs a backup of its own to another place.
* The address must start with `https://` (4.10.1), or be this computer. When your master serves the certificate of its own
  local authority, give the customer its `ca.pem` and add `--backup-upstream-ca <file>`; this is the only authority then
  trusted for the upload. With a plain `http://` address DENIS starts, sends no backup and says so in its log and on
  Health; `--backup-upstream-allow-plain-http` accepts it when a VPN or tunnel you trust carries it. A redirect is not
  followed.
* A customer with `--backup-upstream` set but no reachable MSP just logs a warning and keeps its
  local backup; nothing about their own install depends on you being reachable.
* This is independent of whether that customer also reports live as an agent (`denis agent`) —
  backups can flow to you even if their master runs entirely standalone otherwise.

## MSP: live devices and alerts from a customer's own master

Beyond backups, a customer's own master (not just a lightweight agent) can relay its devices and
already-scored alerts to your master too, live — so it shows up in your **MSP view** (Settings →
MSP view) alongside every other customer, each kept apart by [site access](tour.md#msp-view-optional).

```bash
denis run --ingest-listen 0.0.0.0:8081   # on your (the MSP's) master, if not already running
denis agent-token issue --id customer-a --label "Customer A"
```

On the customer's own master:

```bash
DENIS_REPORT_TOKEN=dat_… denis run --report-to https://YOUR-MSP:8081
```

**From 4.10.0 a customer you manage needs none of this.** When the customer pairs with an invitation (see
[MSP management](msp-management.md#the-mirrors-state)), the pairing switches the mirror on: the customer's master sends
the same devices and alerts to the address of the link, with the token the pairing stored (kind `msp_relay`, under the
customer's relay id, so your licence count recognises it). No token to issue by hand, no environment file, no
`--report-to` and no restart. `--report-to` stays for a customer that mirrors without being managed, and keeps working
as before for existing set-ups; it is used instead of the link when both are there. Everything below holds for both.

**Bandwidth-conscious by design** — this was built specifically so a large customer never means a
large, constant stream of traffic:

* **Devices are sent only when they actually changed** (compared by content, ignoring volatile
  fields like "last seen"), not the whole register every cycle — a customer with 1000 devices that
  are not currently changing sends next to nothing most cycles. A full resync happens every 6
  hours regardless, so nothing silently drifts.
* **A cycle in which no device changed does not read the register** (4.7.0). The customer's database keeps a revision
  of its device register (schema V75) that changes whenever a device or its details are added, changed or removed.
  While it is the one the relay saw at its last cycle, the relay does not load and compare the devices at all; it
  still sends new alerts. This saves work on the customer's master, not traffic: what is sent is the same. A device
  that is seen again counts as a change too (its addresses' "last seen" times are part of what is sent), so on a busy
  network most cycles still read the register; the saving is largest on quiet networks and at quiet times.
* **Your master notices when its copy no longer follows the customer's** (4.7.0). Each batch of devices carries a
  revision that follows the one before it; your master keeps the last one per customer. When a batch does not follow
  (your master was restored from a backup, or another master answers at the same address), your master still takes
  the batch and asks for the whole register, and the customer's master sends it on its next cycle instead of waiting
  for the six-hour resync. Alerts are not part of this: they keep their own cursor, so alerts your master lost in a
  restore are not sent again. Both sides understand the older form: a customer's master before 4.7.0 sends no
  revision and is taken as before, and a master of yours before 4.7.0 never asks, so the customer's master keeps to
  the six-hour resync.
* **Alerts are sent only past a cursor** (the ones you have not already received) — inherently a
  small number, however many devices a customer has.
* **A raised alert updates your copy (4.9.0).** When the customer's master raises the severity of an alert it already
  sent (the tunnel rule, see [detection rules](detection-rules.md)), it sends one update record in the payload's
  additive field `raised` (the alert as it is now: the same kind, device and time, the new severity and score, the
  reasons with the added line and `raw_details.raised`). Your master raises its own copy of that alert in place, under
  the same rules as the customer's (only while it is open on your side, once, never lower) and with a *raised* entry
  in its history, so your channels and exports are told as described in [alerting](alerting.md). It never stores a
  second alert for it; when your master has no copy (the device was not stored yet), it stores the alert as it is now.
  A raise written while the link was off is not sent later, like the alerts of that time. Both sides understand the
  older form: a customer's master before 4.9.0 sends no `raised` field, and your master before 4.9.0 ignores it, so its
  copy keeps the first severity (verified by in-process tests against a simulated MSP on loopback).
* **Findings and compliance are never sent at all.** Once a customer's register is mirrored, your
  master computes those itself the same way it already does for your own local devices — sending
  them separately would just be redundant traffic.
* The default cycle is **60 seconds**, deliberately not as frequent as the console's own on-screen
  refresh (that never leaves the browser-to-local-master link anyway). Change it with
  `--report-to-interval` if you want it less frequent still.
* **`--report-to` must be `https://`.** A plain `http://` address is refused unless it is this machine or you also give
  `--report-to-allow-plain-http` (for a VPN or tunnel you trust); `--report-to-ca` trusts your MSP's own certificate
  authority. A refused address is logged and the relay stays off; the customer's DENIS still starts normally.
* **When the customer's master is also paired for MSP management, `--report-to` must name the same address as the link
  code (4.7.0).** The relay sends only to the MSP the link is paired with, and compares scheme, host and port as
  written: a host name and its IP address, an internal and a public name, or another forwarded port are different
  addresses. A master that relayed to `https://10.8.0.1:9000` over a VPN while its link code says
  `https://msp.example:9000` stops relaying after the update to 4.7.0. Its log says once
  `MSP relay stopped (other_msp): --report-to names https://10.8.0.1:9000, but this master is paired with the MSP at
  https://msp.example:9000 (the address in its link code)`, the customer's console says *Not reporting* on its MSP page
  with both addresses, and `GET /api/msp-link` gives `relay_held: "other_msp"` and `relay_addresses` (only scheme, host
  and port, never a user name, a path or a token). On your side the customer's site stops changing. To fix it, restart
  the customer's master with `--report-to` set to the address the log names for the paired MSP (if that address is not
  reachable from the customer, make it reachable, for example by name resolution inside the VPN; or make a new link
  code with `--url` set to the address the customer reaches and pair again). Alerts raised meanwhile are kept and sent
  once the addresses agree. See [MSP management](msp-management.md).
* **Each customer machine is a site of its own on your master.** A customer master that relays several of its own
  agents appears as one sub-site per agent (at most 256 per customer). Access restrictions you set on the customer's
  site are copied onto its sub-sites and are only ever tightened, never widened and never deleted by a later sync. Devices
  the customer sent before 4.0.2 are adopted into the new sub-site, not counted twice. See
  [Security](security.md#what-a-master-accepts-from-an-agent) for what your master accepts from a relay.
* This does **not** replace `--backup-upstream` above — run both if you want live visibility *and*
  a backup copy; they are independent and one does not require the other.

## MSP: remote management of a customer's own master

The relay above only mirrors. With [MSP management](msp-management.md), your technicians can also
**open the customer's console from yours and work in it**, at the level the customer allows. A summary of what you have to
provide; the page linked has the steps and the limits.

* **On your master**: `--ingest-listen` reachable by customers over HTTPS (they dial out to it, nothing listens at the
  customer), `--public-url` for your own console, and one operator per technician with a second factor (an authenticator
  app, or a passkey with `--public-url`).
* **A portal domain**, separate from your console's, for the customers' consoles: one address per customer
  (`acme.portal.example`). Needed: a **wildcard certificate** for `*.portal.example` that the listener (or the reverse proxy
  in front of it) presents, a **wildcard DNS record** for it, and `denis msp portal --domain portal.example` (or the operator
  page). DENIS does not request certificates. With a reverse proxy, forward the original `Host` header. With DENIS's own
  listener, use `--tls-cert`/`--tls-key` (or the console's upload) with a certificate whose names include your console's
  address and `*.portal.example`; the generated local CA vouches only for the console's own names. Serving customers
  on your console's own domain is possible after an explicit acknowledgement and is less safe: see the page.
* **On the customer's master**: nothing but a version with 4.1, an outbound HTTPS connection to your ingest address and an
  administrator who pairs it (Settings, MSP, or `denis msp-link connect`). `--no-msp-management` switches
  the feature off for a process. A customer behind a private CA gives its master the CA with `--report-to-ca`.
* **High availability**: only the active node of a pair connects (customer side) or serves the channel (MSP side).

```bash
denis msp portal --domain portal.example
denis msp customer add acme --name "Acme" --host acme.portal.example --url https://msp.example:8081
denis operator grant alex default editor && denis msp customer grant alex acme editor
```

## One or more mirror-port interfaces for whole-network flow visibility

`--flows` only sees traffic that crosses the interface DENIS listens on (see
[Concepts](concepts.md#visibility-what-can-be-seen-from-where)). Normally that means a separate
`denis` instance on the router itself, or on a mirror/SPAN port. `--mirror-iface` lets one
instance do that too, on one machine, alongside its usual discovery:

```bash
denis run --iface eth0 --mirror-iface eth1
```

* `--iface` (`eth0` above) is unchanged from today: ARP sweeps, port scans, everything discovery
  does. There is always exactly one of these — it is where "the subnet" comes from.
* `--mirror-iface` (`eth1` above) is capture-only — never probed, never used for discovery, never
  needs an IPv4 address of its own (a mirror/SPAN destination port usually has none; `denis
  interfaces` lists it separately for that reason). It is decoded into the same flow accounting as
  `--iface`, correlated to already-known devices by MAC address; traffic from a device DENIS has
  not discovered yet is dropped until discovery (on `--iface`) finds it. Implies `--flows`.
* **Repeatable**: pass `--mirror-iface` more than once for more than one mirror interface — one
  per VLAN, say, each on its own switch mirror/SPAN port fed into its own NIC on the same server.
  All of them feed the same flow accounting and the same device register; no separate agent
  process is needed just to see several VLANs from one box. (What this does **not** do is run
  independent discovery per VLAN — that still needs `denis agent`, one per network, if each VLAN
  needs its own ARP sweep and subnet of known devices.)
* **`--mirror-subnet <CIDR>`** (repeatable) tells DENIS about a subnet it cannot see on its own. A
  mirror on the *same* subnet/VLAN as `--iface` needs nothing extra — that range is already known.
  But a mirror carrying a **different** VLAN (the common reason to add one) usually has no IPv4
  address of its own to auto-detect its range from, and without being told, DENIS cannot tell that
  VLAN's traffic apart from "random internet noise": neither device-to-device traffic on it nor its
  traffic to the internet is recognised as belonging to a local device, so flow accounting and
  industrial-protocol decoding produce nothing for it — silently, no error. If a mirror interface
  *does* have its own address, its subnet is added automatically; `--mirror-subnet` is only needed
  when it does not. DENIS logs a warning at start-up when a mirror interface has neither.

```bash
denis run --iface eth0 --mirror-iface eth1 --mirror-subnet 10.20.0.0/24
```

Typical wiring: the switch's uplink to the router/firewall is mirrored to a spare switch port, fed
into a second NIC (or a USB-Ethernet adapter) on the same server that already runs DENIS.

**DENIS does not stop for a network card.** A mirror port without link while the switch boots, an
unplugged USB adapter, a typo in `--mirror-iface` or a missing capture permission (`CAP_NET_RAW`)
never keeps DENIS from starting: the console, the database, alerts and every other interface keep
working, and DENIS retries the interface on its own (every few seconds, a little longer when it
keeps failing; every five minutes for a missing permission). Each interface has its own state on
the Health page: *capturing*, *no traffic* (a quiet mirror is not broken), *no link*, *missing*,
*capture error* or *switched off*, with its counters, last packet and last error, and a **Re-check**
button. When the main interface is not ready, network sweeps and port scans wait for it, and so does
the "device went silent" check (an unplugged mirror does not pause it). A capture thread that waits
because the database side is behind is not reported as broken. The capture totals on the Health page
(and `denis_capture_dropped_packets`) count since start, including interfaces removed meanwhile. One
notification is sent when an interface has not worked for its grace period (60 seconds for the main
interface, 120 seconds for a mirror, set from 30 seconds to 60 minutes under Settings → Capture) and
one when it works again.

**Settings → Capture → Network interface** picks the discovery interface (applied after a restart). It
cannot be one of the mirror interfaces, and DENIS never picks a mirror interface itself when it chooses
the main interface automatically. Saving it never changes the mirror interfaces.
Under **Capture interfaces** an administrator adds, switches off, switches on and removes mirror
interfaces; this applies at once, without a restart, and the own subnet of a mirror that has an address
follows at once. The first change there saves the list, and from
then on the saved list replaces `--mirror-iface` (an interface removed there does not come back from
the service's start command). The main interface cannot be removed there. An interface whose capture
did not stop when it was removed cannot be added again until that capture has ended.

**Settings → Capture → Monitored networks** lists every subnet DENIS treats as your own: the
interfaces' own subnets (cannot be removed), the `--mirror-subnet` values ("command line") and the
ones added there. Adding or removing one needs the administrator password, applies at once and is
audited. A `--mirror-subnet` value removed there stays off although the start command still names it,
and can be switched back on (also a command-line value that would not be accepted if typed there). A
monitored network is never swept (sweeps, pings and port scans reach only hosts inside the main
interface's own subnet, and for IPv6 its own prefixes; a single known device scanned again on request is the
exception, as its network's probing switches allow), never widens what an enforcement action may touch,
and is never learned from traffic: the "seen but not monitored" lines are hints only. Ranges that only
stand for other addresses (IPv4-mapped, NAT64, discard-only, site-local IPv6) and IPv4 ranges covering
169.254.0.0/16 are refused. Under Advanced, an IPv4 network can be assigned to the capture interface
that sees it; address claims for it seen on another interface are then not accepted. A network that is,
or covers, the own subnet of another capture interface cannot be assigned (that interface would no
longer accept claims from its own network).

**Do I need a second cable on every segment behind a router?** No for passive visibility: a mirror of
a VLAN or segment (and that segment's subnet under Monitored networks) is enough to see its devices
and traffic. Active discovery (ARP sweeps, port scans) only runs on the main interface's own subnet,
so a routed segment is seen only through its mirror; scanning it actively needs an interface (or an
agent) in that subnet.

A mirror delivered over the network (RSPAN VLAN, ERSPAN, AWS or Azure VXLAN) is covered in [Tunnel mirroring](tunnel-mirroring.md).

**Never mirror the same traffic to two interfaces.** The flow counts of the interfaces are added, so
overlapping mirrors count every byte twice. Health warns when two sources look identical; see
[Do not overlap your mirrors](tunnel-mirroring.md#do-not-overlap-your-mirrors). Where it cannot be avoided,
see merging copies across interfaces under [Duplicate packets from a mirror](#duplicate-packets-from-a-mirror). To see the VLAN of a
mirrored frame (recorded on the device as evidence, and used to annotate address conflicts across VLANs),
the capture interface must receive the 802.1Q tag in the frame: on a Linux network card that strips it,
`ethtool -K <iface> rxvlan off`.

### Receive offload (GRO/LRO) on the capture interface

Most network cards and drivers merge consecutive TCP packets of one connection into one large frame before
the operating system sees them (GRO, generic receive offload, in the kernel; LRO, large receive offload, on
the card). That saves work for a server, but a sensor then captures frames of up to 64 KB that never were on
the wire: the real packet boundaries are gone, and the industrial decoders, which read messages packet by
packet, can miss or misread commands. Switch both off on every capture interface (the main one and each
mirror):

```bash
sudo ethtool -K <iface> gro off lro off
ethtool -k <iface> | grep -E 'generic-receive-offload|large-receive-offload'   # both "off"
```

The setting is lost at a reboot. Keep it with your distribution's network configuration, for example a
`post-up /usr/sbin/ethtool -K <iface> gro off lro off` line under the interface in `/etc/network/interfaces`, an
`ethtool` setting in NetworkManager (`nmcli connection modify <name> ethtool.feature-gro off ethtool.feature-lro off`),
or a small systemd unit that runs the command after the interface is up. Keep the capture's snap length at
the default as well.

DENIS notices merged frames on its own: a frame longer than the interface's network can carry (its MTU plus
the Ethernet header, two VLAN tags and the checksum) on an interface with a standard MTU (1,500 or less) is
counted per interface (`denis_capture_oversize_frames_total{iface}` on `/metrics`, "larger than the network
carries" on the Health page), and the Health page warns while such frames keep arriving. DENIS's own outgoing
frames are not counted (segmentation offload makes them look large before the card splits them). On an
interface with jumbo frames, or where the MTU cannot be read, no such check is made. The same counters show
frames the capture cut short and IPv4, ARP or IPv6 frames whose header could not be read.

### Duplicate packets from a mirror

A SPAN session that mirrors both directions of two ports that talk to each other hands DENIS every packet
between them twice, a few microseconds apart. By default DENIS **counts** these copies per capture interface
(Settings > Capture > Duplicate packets) and removes none; Health warns when more than 5 % of an interface's
packets are copies, and the Visibility section shows the share per feed. Fix it on the switch where you can:
mirror one direction per port, or the VLAN instead of its ports.

Where the switch cannot be changed, an administrator can set **Remove copies** for that interface under
Settings > Capture > Duplicate removal per interface. It is never the default, it is set per interface, and
saving it asks for a confirmation, because a removed copy is not analysed by anything. With it, the capture
thread drops the second copy of a packet seen within the window (2 ms by default) before parsing it:

* A copy is the same IP packet (addresses, ports, sequence numbers, the first 64 bytes of content); the TTL,
  DSCP and VLAN may differ. A real retransmission usually arrives hundreds of milliseconds later. Packets whose
  bytes cannot prove they are copies are counted but never removed: every IPv6 packet (IPv6 has no packet ID, so a
  fast retransmission or a repeated datagram looks the same), IPv4 packets with ID 0, UDP datagrams without a checksum that carry more than 64 bytes, TCP segments without payload
  (duplicate acknowledgements) and IP fragments. In practice removal applies to IPv4 packets.
* Industrial messages (GOOSE, Sampled Values, PROFINET, TCP and UDP on an industrial port) are never removed:
  no industrial command is lost to duplicate removal. They are counted apart.
* A copy that came on another link (other Ethernet addresses or another VLAN, as on both sides of a router) is
  counted but kept: it carries the layer-2 evidence of the device on that side.
* Set an interface to **Off** to leave it out entirely ("do not dedup").

**Safety valve.** If more than 60 % of the packets an interface looked at in one check (at least 2,000
packets, checked every 5 seconds) would be removed as copies (a doubled stream is 50 %, so more points to a
mirror loop or to packets that only look alike), or its table has to give up more than 10 % of its packets
while they could still have copies, DENIS switches that interface back to counting only at once, saves that,
writes `capture.dedup.auto_off` to the audit log and warns on Health until an administrator sets the
interface's mode again.

**Two interfaces with the same traffic.** With **Merge copies across capture interfaces** switched on, an
interface also looks a packet up in the tables of the interfaces ranked above it: one marked "keep the copy of
this interface" first, then the main interface, then by name (at most four). An interface set to remove copies
drops a packet a higher-ranked interface already delivered within the window; one that only counts, counts
it. The highest-ranked interface never drops a packet because of another, so a packet is never dropped on
both. When the higher-ranked interface's thread has not reached its copy yet, both copies pass: merging may
miss a copy, it never loses a packet. This works inside one DENIS process only; copies between a remote site's
agent and the master are not merged, and the overlap estimate (`W_SOURCE_OVERLAP`) keeps reporting those.

**Cost and memory.** Each counting interface keeps a fixed table of 65,536 packets (1 MiB, allocated once), so 17
interfaces hold 17 MiB; this is capture memory, apart from the detection rules' limit. Measured with
`cargo run --release --example capture_dedup_bench` on an Apple M-series laptop: about 49 ns per frame for the
whole path in `observe` and in `on`, with or without merging (the parser costs about 64 ns per IMIX frame), which
is under 2 % of one core at 1 Gbit/s IMIX (350,000 packets a second).

`/metrics` has `denis_capture_duplicates_total{source}`, `denis_capture_dedup_removed_total{source}`,
`denis_capture_dedup_merged_total{source}` and `denis_capture_dedup_merged_pair_total{source,kept}`.

### Capture buffer on a busy mirror

The operating system keeps captured packets in a buffer until DENIS reads them. When DENIS pauses for a moment
(a busy disk, a burst of new devices) and the buffer fills, the kernel drops packets: they appear as
`denis_capture_dropped_packets_by_iface{iface}` on `/metrics` and as dropped packets on the Health page. The
system's default buffer (about 2 MiB on Linux, less on macOS) holds only a few milliseconds of a busy 1 Gbit/s
mirror, so DENIS opens every mirror interface with a 32 MiB buffer. The main interface keeps the system's
default.

`--capture-buffer-mib` (or `DENIS_CAPTURE_BUFFER_MIB`) changes it, in MiB from 0 (the system's default) to
1024:

```bash
denis run --iface eth0 --mirror-iface eth1 --capture-buffer-mib eth1=128   # one interface
denis run --iface eth0 --mirror-iface eth1 --capture-buffer-mib 64          # every capture interface
DENIS_CAPTURE_BUFFER_MIB=eth1=128,eth2=64 denis run ...                     # several, in the environment
```

A value for a named interface wins over one without a name; the last value given counts. The buffer takes that
much memory per interface. If the system refuses the size (a memory limit), the interface opens with the
system's default and DENIS logs a warning. On macOS the system caps the buffer on its own (`sysctl
debug.bpf_maxbufsize`).

`--capture-batch-ms` is off by default. With it, mirror interfaces leave immediate mode and the system hands
packets over in batches, at the latest after that many milliseconds (10 to 250). At a high packet rate that
means fewer wake-ups; it has not been measured at line rate yet, so keep the default unless your own
measurement shows fewer dropped packets with it. With the AF_PACKET ring (the default on Linux, next section) it sets
the time after which a partly filled block is handed over instead.

### Capture backend: the AF_PACKET ring on Linux

Since 4.8.0 DENIS on Linux reads each capture interface through its own **AF_PACKET ring** (TPACKET_V3) by default:
the kernel puts the packets into memory DENIS shares with it, in blocks of 256 KiB, and DENIS reads a whole block at a
time instead of asking for each packet. It is faster than libpcap (measured on virtual interfaces, see below; on a real adapter at very low traffic no difference in speed showed) and the
base for reading one busy interface with several workers in a later release. libpcap remains: on macOS and Windows
always, and on Linux whenever the ring does not open (an interface that is not Ethernet, a kernel older than 3.19, a
container that refuses it) or fails three times within ten minutes while running (an interface that is
switched off or taken away does not count, and all workers of one interface failing together count once); DENIS then logs a warning once per
interface and uses libpcap for it until the next start.

**What is the same** (documented: libpcap 1.10's `pcap-linux.c`, read for this; verified where a test is named):

* the kernel filter: the same expression, compiled by libpcap, with every accept capped at the 1,600-byte snap length
  (documented); the frames cut at 1,600 bytes and counted as truncated as with libpcap (verified:
  `a_frame_is_cut_at_the_snap_length_as_libpcap_cuts_it`);
* the VLAN tag the kernel takes out of a frame is put back as libpcap puts it back, so VLAN results are equal
  (verified on synthetic blocks: `the_afpacket_ring_reader_gives_the_same_result`, the reference recording with
  VLAN-tagged and industrial layer-2 frames gives the same devices, flows, industrial operations and alerts; verified
  on a veth pair and on loopback, where the ring and libpcap read the same bytes: `tests/afpacket_loopback.rs` and the
  lab run in `dev/evidence-4-8-0-A5-afpacket.md`);
* the capture time of each packet (the kernel's stamp, the same source as libpcap's) and the three counters: received,
  dropped (the ring was full, as `PACKET_STATISTICS` counts it, plus any frame of a block DENIS could not read) and
  dropped by the interface (`rx_missed_errors` and `rx_fifo_errors` of `/sys/class/net/<interface>/statistics`, as
  libpcap 1.10 counts them; documented). A rise of the dropped count is recorded as a `capture_loss` gap, as with
  libpcap (verified on a veth pair with a held consumer).

**What is different** (what libpcap does that the ring does not, or does otherwise):

* **Delivery delay.** libpcap in immediate mode (the main interface) hands each packet over at once. The ring hands a
  partly filled block over after at most 20 ms on the main interface and 100 ms on a mirror interface (a full block
  at once). Detection works in 10-second windows, so this changes nothing it finds (best guess); it is a delay of up
  to that long before a packet is read on a quiet line.
* **`--capture-batch-ms`** sets the libpcap read timeout of mirror interfaces; with the ring it sets the hand-over
  time of a partly filled block instead (10 to 250 ms).
* **Ring size.** `--capture-buffer-mib` sets the ring's size; without it the ring is 4 MiB on the main interface (libpcap:
  the system's default, about 2 MiB) and 32 MiB on a mirror interface (the same as libpcap).
* **The `vlan` keyword of the kernel filter.** libpcap compiles the filter for the live interface and can then test a
  VLAN tag the kernel took out of the frame; the ring's filter is compiled without that (documented). With one tag both
  accept a tagged frame by its inner type. With two tags (QinQ) the clauses for tagged frames can differ; the extra
  clauses DENIS adds for frames that still carry their tag cover this only with flow accounting on (best guess:
  equal in practice; not verified on a trunk).
* **Loopback.** A packet socket sees each packet on `lo` twice (going out and coming in); the ring leaves the outgoing
  copy out with `PACKET_IGNORE_OUTGOING`, as libpcap does (verified on loopback). A kernel older than 4.20 cannot, and
  then `lo` is opened with libpcap.
* **Kernels older than 3.19** get libpcap (their TPACKET_V3 had a fault libpcap works around; best guess from libpcap's
  own check).
* **Linux only.** On macOS and Windows there is no ring; the choice is not offered there.

**How sure we are about real equipment.** In short: verified on virtual interfaces and on one USB adapter on a mirror port at a low rate (about 70 to 380 frames a second); not yet verified at load, on a VLAN trunk or at 10 Gbit/s. In detail: verified on a pair of virtual interfaces (veth) in a Linux VM (kernel 6.8,
aarch64) and on loopback: the same frames as libpcap, the counters, the `capture_loss` gap, and a higher rate without
loss than libpcap (recorded in `dev/evidence-4-8-0-A5-afpacket.md`; a figure for virtual interfaces, not for a card).
**Verified on one real network card:** a USB adapter (driver `cdc_ncm`) on a mirror port of an x86_64 server (kernel 6.8),
read by both methods at once for 30 seconds: the ring and libpcap read the same 2,004 frames (equal frame hash), with
no drops, and two minutes of `denis run --passive-only` with each method showed no drops. That traffic was very
low (about 70 to 380 frames a second), so it says nothing about speed. **Not yet verified:** a rate above a few hundred
frames a second (a mirror port at load), a VLAN trunk, a card whose offloads split frames, or a 10 Gbit/s link:
there the card's offloads, VLAN handling and time stamps can differ (best guess: equal, as the kernel hands the same
packets to both backends). If you see a difference, switch the capture method to libpcap (below) and tell us.

**How to see which backend is used.** The log says it for each interface when it opens, for example
`eth1: capture through the AF_PACKET ring (TPACKET_V3, 128 blocks of 256 KiB, a block handed over after 100 ms at the
latest)` or `eth1: capture through libpcap (capture backend libpcap)`. Health lists every capture interface with its
`backend` (`afpacket` or `libpcap`; in `GET /api/system` under `capture.interfaces`), and Settings → Capture → Capture method and workers
shows the backend each interface uses now.

**How to choose.** On Linux, Settings → Capture → Capture method and workers (the card under *Capture*): *Automatic*,
*AF_PACKET ring (faster)* or *libpcap* (an administrator of the whole installation; it applies after DENIS restarts; on
macOS and Windows the card says that the server captures through libpcap and offers no choice). *Automatic* stores
nothing: the start command's `--capture-backend` decides, else the built-in default (the ring on Linux); the card shows
what that is now ("Automatic (currently ...)") and says so when a saved change waits for a restart. The same through the API: `PUT /api/interfaces/capture-backend` with `{"backend": "libpcap"}` or
`{"backend": "afpacket"}` (`null`, `{}` or an empty body lets the command line decide again: "Automatic"). On the command line, `--capture-backend libpcap`
or `--capture-backend afpacket` (or `DENIS_CAPTURE_BACKEND`); a choice saved in Settings wins over the flag. A remote
agent takes only the flag.

### Capture workers: one interface read by several processor cores (Linux)

Since 4.8.0 an interface read through the AF_PACKET ring can be read by **several capture workers**, each on its own
processor core. The kernel puts the workers' rings in one fanout group (`PACKET_FANOUT`) and gives each packet to one
worker by a small program of DENIS's (`PACKET_FANOUT_CBPF`):

* IPv4 and IPv6 packets by their **address pair** (source and destination combined, so both directions of a
  conversation, every connection between the same two hosts and every fragment of a datagram go to the same worker);
* every other frame (ARP, LLDP, GOOSE, Sampled Values, PROFINET) by its **MAC address pair**, so one device pair's
  industrial layer-2 traffic stays on one worker whatever its EtherType;
* a VLAN tag is skipped, never counted, so a tagged and an untagged copy of a conversation land on the same worker.

Each worker keeps its own tables of the 10-second windows (flows, conversations, east-west, DNS, names, inbound
handshakes); at the end of each window DENIS combines the workers' parts into one window before it is judged. The
limits are **shared**, never multiplied: the window tables take room from one budget per interface and window (at
most `MAX_KEYS` keys of a family in total, and the same for the others; the room kept for control commands in a full
conversation table is taken one key at a time), the connections tracked across windows (handshakes) are one count for
the interface, and the gates that thin out repeated observations of a device are one set with one set of ceilings.
Each worker keeps its own industrial stream and fragment memory with the whole per-thread limits (one address pair is
read by one worker; N workers hold at most N times 4 MiB of carried bytes and 1 MiB of fragments). Each worker's ring
gets its share of `--capture-buffer-mib`, but never less than 4 MiB: one large transfer between two hosts lands on one
ring, which then holds only its share of the time one ring of the whole size held, so the kernel memory is the larger
of the buffer and N × 4 MiB. Watch `denis_capture_worker_dropped_total` for a worker that drops while the others do not.

**A new device's first seconds (4.9.0).** DENIS writes new devices to its database every two seconds, and a flow
window is judged only for devices already written. A window that closed in a device's first seconds used to reach the
analysis before that write, and the device's conversations of that window were not recorded (counted on Health as
flows of devices not stored yet); with one worker this happened whenever a 10 s window edge fell in a device's first
two seconds. Now such a window waits for the next write, at most 5 seconds and at most 16 windows, then goes on as
before (verified in the tests; on the server session's veth test it lost 51 conversations with one worker).

**How close it is to one worker.** As long as no window table is full and no worker stalls, the records, alerts and
evidence are those of one worker: the reference recording read by 2 and 4 workers (an even and an uneven split) gives
the same text as one worker, byte for byte, in the tests. Since 4.9.0 this holds for the rules that learn while they
read a window too (`new_port`, `new_destination`): the detector reads each device's records of a window in a fixed order
(window, remote address, protocol, port), where before it read them in the order the window table handed them out, and
that order differed by worker count and from one start to the next (the same frames gave 9, 11 and 7 `new_port` alerts
with 1, 2 and 4 workers in a test of the server session; a test that reads a window in another order now gives the same
alerts, verified in the tests). Known differences (best guess where it says so):

* at a table's limit, up to a few chunks of keys per worker (at most an eighth of the limit) stay unused in a
  worker's hands, and *which* keys are kept depends on each worker's progress, not on capture order;
* a key that two workers both see (a device with several addresses behind one MAC, a router's MAC) takes room twice;
* a window part that arrives after its window was judged (a worker that stalled) is judged as a window of its own, so a
  rule that counts per window sees two halves;
* the gates compare times from workers whose clocks differ slightly, so which repeated observation of a device passes
  can differ (best guess: rarely, and never a first sighting);
* per-device name caps are applied per worker before the merge (best guess: an edge case with one host behind many
  server addresses);
* when a worker ends, its socket leaves the group and the kernel spreads the frames over the others until they stop
  too; a worker that ends stops its group at once, so this lasts at most about half a second;
* frames whose network header is not in the first part of the kernel's buffer (some cards and drivers, best guess) are
  all given to the first worker; the check below finds this.

What it does not do: one pair of hosts is never spread over two workers (a large transfer between two hosts is bounded
by one worker's speed); libpcap has no fanout here, so an interface read through libpcap has one worker; with tunnel
decapsulation (`--tunnel-mirror`) the mirrored traffic arrives on one outer address pair, so such an interface keeps one
worker; on a kernel without the classic BPF fanout (`PACKET_FANOUT_CBPF`, Linux 4.3 and later: best guess) or without
unique group ids (`PACKET_FANOUT_FLAG_UNIQUEID`, Linux 4.12 and later: best guess) the interface keeps one worker and
the log says why. The duplicate table (`capture_dedup`) is one per worker (a frame and its copies go to the same
worker), each registered on its own, so copies merged **across** interfaces are found in every worker's table.

**How to choose.** On Linux, Settings → Capture → Capture method and workers → **Workers**: *Automatic* (no stored value: the start
command's `--capture-workers` decides, else one worker until DENIS measures the host, a later part of 4.8.0; the card
shows the number, "Automatic (1 for now)") or 1 to 8. The same through the API: `PUT /api/interfaces/capture-workers`
with `{"workers": 4}` or `{"workers": "auto"}` (`null`, or a body without `workers`, lets the command line decide again:
"Automatic"). The card is not shown on macOS or Windows. On the command line `--capture-workers 4` (or
`DENIS_CAPTURE_WORKERS`). It applies after a restart. More workers help only when one worker cannot keep up (Health:
the interface's busy share near 1.0, or drops) and each needs a free core.

**How to see it.** The log says `eth1: capture through 4 AF_PACKET rings in a fanout group (...)`. Health lists under
each capture interface `workers` (per worker: frames, frames per second, the kernel's received and dropped counts,
busy share, waits for room in the observation queue and their time; 4.10.0: `fast_path` when the fast path for settled
flows is on, see below) and `workers_requested`; `/metrics` has
`denis_capture_worker_packets_total`, `denis_capture_worker_dropped_total`, `denis_capture_worker_busy_ratio` and
`denis_capture_worker_queue_wait_seconds_total` with the labels `iface` and `worker`. A worker that stops while the
others go on is shown as stalled (a gap `worker_stalled`), its interface's workers are stopped and started again
together, and a window part it sends late is judged as a window of its own, never dropped.

**Check a card before relying on it.** `afpacket_bench capture --iface IF --backend afpacket --workers 4 --secs 30
--real-iface` (it only reads) prints, per worker, the frames it read and dropped, and ends with `FANOUT CHECK: OK` or
`FANOUT CHECK: FAILED` (exit code 4) when the kernel gave frames to another worker than the rule names while all
workers ran (frames read while the run stops are counted apart). `--dump-mismatches 20` prints the first such frames to
stderr with what the rule read in them.

**How sure we are.** The split rule and the kernel program are checked against each other on every test frame, and the
limits are tested with eight workers whose clocks differ. Verified on a virtual Ethernet pair in a Linux VM: the kernel
gave every frame to the worker the rule names, every frame was read once, and DENIS showed both workers in Health.
**Verified on one real network card** (a USB adapter on a mirror port of an x86_64 server, kernel 6.8, 2026-12-09): with
2 and with 4 workers the check ended `FANOUT CHECK: OK`, with no lane mismatch and no drops (an earlier run on the same
adapter reported a failure; the cause was the end of the check itself, when a socket leaves the group, and the check no
longer counts that). **How much faster it is has not been shown**: that traffic was far too low (about 60 to 70 frames a
second) for any gain in speed or processor use to show, and on the VM the sender and the workers share four virtual
cores. **Not yet checked:** a mirror port at load, a VLAN trunk, a card whose offloads split frames, a 10 Gbit/s link.

### Fast path for settled flows (4.10.0)

Most packets on an uplink mirror belong to connections that have been running for a while: a download, a backup to the
cloud, a video call. Each capture worker keeps a small table of the connection directions it has already read in full
and found plain: the full read made only the flow record's count and, at most, the two sightings (the router as the next
hop, the device's address) that are held back for a few seconds anyway. A later packet of such a direction takes a
shorter path: its headers are read once and it is counted into the same flow record by the same code. Nothing that is
stored, sent or alerted on changes; the reference recordings give byte-equal results with the table and without it,
with one, two and four workers.

A packet never takes the fast path when it opens, closes or resets a TCP connection; when it is a fragment; when its TTL
(hop limit) differs from the packets before it; when its payload starts like a TLS handshake or like an HTTP request on
an HTTP port (the name capture and the TLS fingerprint read those); on the ports of DNS, DHCP, mDNS, LLMNR, NetBIOS names
and SSDP; when it is traffic between two local devices or out of a mirror tunnel; when it is DENIS's own. A connection
direction goes through the full read again at least every 5 seconds, and at once when the monitored subnets, the router
list or a capture switch change. One packet in 4,096 that could take the fast path is read in full instead and compared
with what the table expected: a difference is counted, the table is switched off for that interface until the next start,
and Health says so ("disagreed with the full read"). A worker whose table answers fewer than four of ten lookups for a
second (many short or new connections, more connections than the table holds) stops asking it for 10 seconds; while it
does not ask, a packet costs nothing more than without the table.

**Memory.** 32,768 entries of 112 bytes per capture worker, allocated once: 3.5 MiB per worker (so 28 MiB with eight
workers). This is capture memory, apart from the detection rules' limit.

**Setting and Health.** The setting `capture.flow_fast_path` (a JSON boolean; nothing saved means off in 4.10.0)
switches it on. It is read once at start: a change takes effect at the next start of DENIS. There is no console control. Health shows,
per capture worker (`capture.interfaces[].workers[].fast_path`): the frames that took it (`hits`), the frames that could
have and were read in full (`misses`), the entries in use, how often the table was emptied (`generation_moves`), the
compared frames and how many disagreed, how often the worker stopped asking it, and whether it was switched off.

**Off by default in 4.10.0.** The project allows a change of the capture path only when no measured mix gets more
than 3 % slower. In the measurement below one mix without long connections (DNS lookups and answers) was 3.6 % slower
than the build before the fast path, so 4.10.0 ships it off; switch it on with the setting where most traffic is long
connections (an uplink mirror, a backup or video link).

**What it saves (measured, Lenovo M80q with an i5-10500T, in memory: generated frames, no network card, medians of five
runs of 10 seconds).** One capture worker, frames of long connections only (data and acknowledgements both ways): with
256 connections 2.25 million frames a second without the fast path and 3.13 million with it (39 % more); with 4,096
connections 2.19 and 2.88 million (32 % more); with 65,536 connections (more than the table holds) the table stops itself
and the rate stays as it was (2 % more). The worst-case mix with everything switched on and 80 % of its frames on long
connections: 18 % more with one worker, 8 % more with two and with four. Mixes without long connections gain nothing
(between 4 % less and 2 % more). These are ceilings of the analysis path, not network speeds; a card was not measured.

### Processor cores for capture

Since 4.9.0 you can name the processor cores the **capture threads** may use, for example to keep cores free for other
work on the same computer. Only the capture workers are limited; the analysis, the database and the web console are not.

![Settings → Capture → Capture method and workers: the part Processor cores DENIS may use with These cores set to 0-3 and the line In force now](img/settings-capture-cores.png)

The picture shows the card on a Linux computer with 12 threads where the cores 0-3 are reserved for capture; the line *In force now* says what the running capture threads may use, and after a change a line *From the next start* says what the next start will use.

**How to set it.** On the command line `--capture-cpus 0-3,8` (or `DENIS_CAPTURE_CPUS`; `auto`, the default, is no
limit), or in Settings → Capture → Capture method and workers → **Processor cores DENIS may use**: *Automatic* (no limit,
nothing stored) or *These cores* with a list such as `0-3,8` (numbers and ranges separated by commas, spaces allowed, a
core named twice counted once, at most core 1023). The same through the API: `PUT /api/interfaces/capture-cpus` with
`{"cpus": "0-3,8"}`; `{"cpus": null}` or `""` clears it. **The start command wins when it names cores**: when
`--capture-cpus` names cores, a list saved in Settings is kept but not used, and the card says so (this differs from the
capture method and the worker count, where the setting wins). `--capture-cpus auto` is the same as leaving the option
out: a list saved in Settings stays in force; to remove a saved limit, choose *Automatic* in Settings (or `PUT` with
`{"cpus": null}`). It applies at the next start of DENIS; until then the card shows what is in force now
and what the next start will use.

**What DENIS uses.** The cores you name, **intersected** with three sets of the computer: the online cores
(`/sys/devices/system/cpu/online`), the cores the DENIS service may use (`Cpus_allowed_list` in `/proc/self/status`: the
systemd unit's `CPUAffinity=`, its cgroup's cpuset, `taskset`) and the host helper's CPU set (its drop-in of
`denis.service`, see [Looking after the computer](host-care.md)). The answer says which set took cores away, for
example "You asked for 0-7; DENIS may use 0-3 because the service is limited to 0-3." A set that cannot be read is shown
as not known and is not used to narrow the list. A list of which no core may be used is refused when it is saved
(`409 capture_cpus_none_allowed`); an unreadable list is refused with `400 bad_capture_cpus`. If at a start none of the
cores may be used any more (the computer changed), the capture threads are not limited and Health says so.

**How the cores are used.** Each capture worker pins its own thread to one core of that set (`sched_setaffinity`), the
workers of every interface taking the cores in turn. An interface whose capture is opened again (its link came back, a
recheck) takes the same cores it had, so a reopen never puts two workers on one core while another stays idle. The
worker count is not changed: *Automatic* is one worker, so it never needs more cores than you allow; a number set explicitly is kept, and when it is larger than the number of cores
the workers share them and the card says so. A pin the system refuses is logged and counted (`pin_failed`), and that
thread runs where the system places it; capture goes on. On macOS and Windows the setting is kept and the card says it
is not applied on this system.

**How to see it.** Health's `capture.cpus` and `GET /api/interfaces/capture-cpus` (`in_force`) give the source
(`flag`, `saved` or `default`), the cores asked for, the three sets, the effective cores and the explanation; the log
says `processor cores for capture: ...` at the start when cores were asked for.

**A suggestion (4.10.0).** On Linux the card also suggests a core list for the capture workers of the next start, with
*Why this choice* for each core. **Nothing chooses cores on its own**: *Automatic* stays one worker per interface that is
not pinned. *Fill in these cores* only writes the list into the field; it is saved with **Save**, like a list you
type yourself, and you can change it first to place the workers by hand. DENIS suggests one processor core per capture
worker, always inside the cores it may use (the three sets above), in this order: one thread per physical core; when the
computer has several memory (NUMA) nodes and the capture cards are all on one of them, the cores of that node first; then
performance cores before efficiency cores. There is no suggestion, and the card says why, when the cores DENIS may use
could not be read, when nothing is known about them, or when they are all alike for this number of workers (a virtual
machine, or one worker on a processor with a single kind of core).

**What DENIS reads about the computer (4.10.0).** *This computer: cores, capture cards and AF_XDP* on the same card, and
*Cores, capture cards and AF_XDP* on Health, list: how many processor cores there are and on how many physical cores, the
performance and efficiency cores where the system names them, the memory nodes, and for each capture interface its driver,
its number of receive queues and its memory node. It is read from `/sys`; nothing is changed. What cannot be read is shown
as not known. On macOS and Windows DENIS cannot tell. In a container the figures are those of the host.

**Could AF_XDP work here? (4.10.0, detection only.)** AF_XDP is a faster way of the Linux kernel to hand packets to a
program. **DENIS does not use it**; the lines only say, for each capture interface, *possible*, *not possible* with the
reasons, or *cannot tell* with what is not known. DENIS looks at the kernel version (4.18 or newer), whether the card's
driver supports it natively in that kernel (and without copying each packet), the capabilities DENIS runs with
(`CAP_NET_ADMIN`, `CAP_NET_RAW`, and `CAP_BPF` or, before Linux 5.8, `CAP_SYS_ADMIN`) and the limit on locked memory (at
least 16 MiB, or `CAP_IPC_LOCK`). It loads no program and changes nothing on the card. *Not possible* because of missing
capabilities is the normal answer for a service with few rights: it is no fault and there is nothing to change.

**How sure we are.** The list, the intersection and the words are tested with fake sets of the computer; pinning a
thread to a core and reading it back is tested on Linux. Not yet checked on the customer appliance or under load.
The suggestion is a **best guess**: no placement was measured, and hybrid processors, several memory nodes and server
cards such as the Intel X710 were tested only with made-up descriptions of such computers. The AF_XDP answer is a best
guess too: the driver list is documented (the driver table of docs.ebpf.io, read in December 2026), but nothing is tried,
and a distribution may have added support to an older kernel.

### Protocol recognition by content

For each flow between a device and the internet, DENIS reads the first bytes of the first two packets that carry data
(at most 64 bytes of each) and decides from them which protocol the flow carries, on whatever port it runs: TLS, SSH,
HTTP, FTP, SMTP, IMAP, POP3, Telnet, SIP, RTSP, MQTT, Redis, TFTP, SMB, RDP, Kerberos, MSSQL, NFS, NTP, SNMP, LDAP,
OpenVPN, WireGuard, IKE and QUIC, the industrial protocols listed below, and (4.10.0) VNC, RDP over UDP, L2TP, PPTP,
STUN, DTLS, RustDesk, TeamViewer (on port 5938 only) and NetSupport Manager's HTTP transport, with their evidence and
limits in [connection protocols](connection-protocols.md#remote-access-tunnels-and-peer-to-peer-media-4100). The port is never the decision: a flow
whose first packets match none of these stays **not decided**, and so does DNS, which DENIS recognises but does not name here. The answer is kept with the flow record (`protocol`,
with `protocol_basis` `content`). Nothing of the payload is stored or sent. The 4.10.0 signatures cost little (measured on 2026-12-21 on a Lenovo M80q, i5-10500T,
with frames generated in memory by the flood tool, five alternating rounds against the program without them, medians):
between 0.8 percent fewer and 1.8 percent more frames analysed per second with every rule on at 1, 2 and 4 capture
workers and in the payload scenario; real traffic and other hardware will differ.

**Industrial protocols: confirmed by content, or a port guess only.** These are recognised from the structure of their
first packets on any port (Modbus on port 1502 is Modbus), with checks stricter than on their usual port (a length that
must fill the packet, fixed zero fields, DNP3's header checksum):

| Confirmed by content, on any port | What is checked |
|---|---|
| Modbus/TCP | the MBAP header (protocol id 0, a length that fills the packet), a public function code and its size |
| S7comm and S7comm-plus (Siemens) | ISO-on-TCP with the S7 header, or a connection request with S7's transport selectors |
| EtherNet/IP | the encapsulation header (a known command, a length that fills the packet, options 0) |
| DNP3 | start bytes 0x05 0x64 and the header CRC |
| BACnet/IP | the BVLC header (type 0x81, a function, the datagram's length) and the NPDU version |
| OPC UA | the message type and size; for a Hello the protocol version and buffer sizes |
| IEC 60870-5-104 | the APCI frame and, for data, the ASDU type and cause |
| Omron FINS | the FINS header and a command code DENIS knows (UDP), or the FINS/TCP header |
| HART-IP | the header with a byte count equal to the packet |
| KNXnet/IP | the header (length 6, version 0x10, a service type, the packet's length) |
| MQTT | the CONNECT or CONNACK packet |

Named **by port only** (a *port guess*, never a recognised protocol; the console and alerts say so in words):
EtherNet/IP I/O on UDP 2222, CoAP, IEC 61850 MMS, PROFINET, CODESYS, Niagara Fox, GE SRTP, MELSEC, PCWorx,
Unitronics PCOM, Red Lion Crimson, and every industrial protocol inside TLS (Modbus, OPC UA, IEC 104, DNP3, MQTT and MMS
on their secure ports: the content is TLS, which is what is confirmed). The ports of a port guess come from a table
shipped with DENIS (`src/port_table/ports.tsv`, made by `tools/gen-port-table.py` from the IANA service name registry and
the protocols' own documents; DENIS never downloads it); each row says whether the port was checked against the IANA
registry (documented) or not (best guess). Like every protocol here, the industrial ones are judged on flows between a
device and the internet only in this release; DENIS's industrial conversations between local devices are read by their
own decoders on the usual ports, as before.

What "a flow" is here: one device, one remote address, one transport (TCP or UDP) and one service port, in one 10 s
window. **How the service port is told** (4.9.0: each flow record says so in `port_basis`): `handshake` when a TCP
handshake of the connection was seen (the SYN, the SYN+ACK, or a SYN+ACK the device sent from that port earlier):
confirmed; `first_packet` for UDP whose two ports are both 1024 or above and both below 32768 or both above (the numbers
say nothing): the side that sent the first packet DENIS saw is taken as the client, a guess, since capture may have
started after it; `ports` otherwise: the smaller port, or the remote's when the device's own port is 1024 or above and the
remote's is below 32768, a guess. Only the packets themselves are used, never the port scan or the inventory. Absent
for ICMP and on records from before 4.9.0. All connections of a device to the same remote service in a window share one decision, made on the first two
data packets of the window; once it is decided, no later packet of it is read in that window. In the next window it is
judged again on that window's first data packets. So a session that changes protocol is reported per window by what
the window saw first: an SMTP, IMAP, POP3, FTP or LDAP session that upgrades with STARTTLS, or an RDP session after its
negotiation, is reported as its own protocol in the window that saw the start and as TLS in the later windows. Where
two capture workers or interfaces report different protocols for the same flow in one window, the more specific one is
kept: any other protocol is preferred over TLS.

What it cannot see: anything inside TLS, SSH or a VPN (a tunnel inside TLS on port 443 is TLS); SFTP is reported as SSH,
FTPS, IMAPS and the like as TLS. Tor is not recognised; peer-to-peer traffic only by its STUN and DTLS packets. A long connection whose start DENIS
did not see often stays not decided (a TLS connection is still recognised by its record headers). Flows between two
local devices are not judged in this release.

**Where it shows in the API.** Each destination a device's traffic baseline keeps records, from 4.8.0 on, up to eight
services (transport and service port, newest first) with the protocol recognised in a window of that service: over the
windows the more specific answer stays (an RDP or STARTTLS session that later shows only TLS stays RDP or SMTP), and of
two equally specific answers the newer. The destination rows of `GET /api/assets/{id}/baseline` and
`GET /api/baseline/destinations` carry `services` and, for the newest service, `transport`, `port` and either `protocol`
with `protocol_basis` `content`, or `port_guess` (the service the port usually carries, from the port table; a guess,
never a protocol). The relationship rows of `GET /api/events/{id}/investigate` (`between`) and the industrial
conversations of `GET /api/assets/{id}/context` carry the same fields. All are optional and left out when absent: a
destination recorded before 4.8.0 has none until it is used again.

The setting `capture.classify` (a JSON boolean; nothing saved means on) switches it off. It is read once at start: a
change takes effect at the next start of DENIS. There is no console control yet. While the analysis is more than 30
seconds behind the network, the recognition pauses by itself and goes on below 10 seconds; each capture worker checks
the delay about once a second of capture time. Health lists the pause among the gaps as "protocol recognition paused".
During a pause every packet is still accounted, only no protocol is decided. While the setting has it off, it never
pauses (there is nothing to pause).

**How sure we are.** Most signatures follow fields fixed by the protocol's specification (documented); a few value
ranges are chosen from practice where the specification leaves them open (best guess, marked in the code): the word
SMTP or FTP in a 220 greeting, the Telnet option codes in use, the NTP root delay and dispersion, the OpenVPN packet
layouts, the S7 header ranges, the FINS gateway count and FINS/TCP header, and the HART-IP message ranges. Each is checked in tests with built packets, packets cut short and look-alikes with one field wrong, and DNS
queries are checked not to be taken for NTP. Random bytes matched fewer than 1 in 100,000 times in the tests. Not yet
checked against recordings of real traffic of every protocol.

## Alert notifications

Configure **Slack, Teams, Discord, PagerDuty, Pushover, ntfy, e-mail, Jira, ServiceNow and signed webhooks** in the console (*Settings → Notifications*, see [Alerting](alerting.md)); no restart, per-channel thresholds, a Test button. The simple command-line webhook below is the older way and still works:

```bash
# in /etc/denis/env (mode 600), then: sudo systemctl restart denis
DENIS_WEBHOOK=https://hooks.slack.com/services/…
```

The address of a webhook is a secret: whoever has it can post there. `--webhook <address>` works too, but a program's
command line can be read by every user of the computer, so keep the address in the environment file. The minimum score is
`--webhook-min-score 60`.

The payload is JSON with `text` (Slack) and `content` (Discord) plus the full event, so standard incoming-webhook
URLs work. Since 4.4 the alerts wait in the database and are retried for up to 24 hours (they survive a restart);
each request carries an `Idempotency-Key` and an `X-Denis-Event-Id` header. It never blocks detection. Only alerts at or
above `--webhook-min-score` are sent, and not during maintenance mode or for a muted device. The option
`--webhook-volatile` does nothing since 4.10.1: DENIS still accepts it, says so in its log at every start (also for the
environment variable `DENIS_WEBHOOK_VOLATILE`). A later version will remove it, so take it out of the service's options. (Keep the URL in the environment variable; command-line arguments are visible
to other local users.)

## Data, backup and retention

Everything is in one SQLite file (`denis.db` in the working directory by default, or `--db`).
**Back it up** while running with `denis backup` (a verified, owner-only copy; see [Operations](operations.md#backup-and-restore)):

```bash
sudo -u denis denis backup /backups/denis-$(date +%F).db --db /var/lib/denis/denis.db
```

Restore by stopping DENIS and copying the backup over the database file. Events, alerts and trend samples are
pruned after the retention period: `--retention-days` (default 90) until an administrator saves a value under
*Settings → Data → Data retention* (1 to 1095 days; the console proposes 180), which then wins. The register,
baselines, accepted risks, stored [configuration files](config-files.md) and the audit log are never pruned by retention; saved reports keep their newest (below). The **decision log** (who
acknowledged, resolved or re-opened which alert or incident, when and why) has its own period under the same heading:
1095 days (3 years) unless an administrator changes it (90 to 3650 days, or 0 to keep it for ever). It outlives the
alerts and incidents it is about, and only its own age prunes it: deleting or merging a device and *Erase all data*
leave it in place, because it holds no personal data beyond the user names and the notes people typed.

**Space for connection records** (4.9.0). The relations and looked-up names of the Traffic page are also bounded by
disk space: *Settings → Data → Space for connection records*, the smaller of 10 GB and 10 % of the database's disk by
default, at most 85 % of what they use plus the free space. When it is full the oldest go first; an installation
upgraded from an earlier version only warns until an administrator confirms the setting. Details in
[Operations](operations.md#space-for-connection-records).

**What is kept and for how long** (4.6.2). Every table of the database has one declared rule, shown under *Settings → Data →
Data retention → What is kept and for how long* and returned by `GET /api/retention` as `tables[]` (`{table, kept: {kind,
…}, note}`; `note`, from 4.6.2, says in English what an exception keeps longer or a cap removes sooner, and is absent
when there is none). A test fails when a new table has none. The clean-up runs once an hour. In short:

| Kept | Tables |
|---|---|
| The general period above | alerts and incidents (`events`, `incidents`; an incident nobody resolved, and its alerts, are kept up to 365 days longer), trend samples (`metrics`), connections (`edges`), released enforcement actions and their steps, decided block suggestions, the switch location history and its change log |
| Their own period above | observed names (at most the general period), the decision log, the port history and port hours (at most the newest 5,000,000 hours), the service check runs and hours, the configuration changes (at most the newest 100,000), ended RADIUS accounting sessions |
| A fixed age | notifications 90 days (at most 50,000; one still in force is kept), capture samples 90 days, decided Autopilot proposals and decisions 90 days (a decision an open proposal names stays with it), identity suggestions 90 days (accepted and expired ones; an open one stays while it is open, a rejected one for good), rule outcome counts 400 days, posture history 1,100 days, resolved findings 180 days, deliveries 90 days (delivered ones 30; at most 200,000 finished ones), the agent batch ledger 7 days |
| As long as what they belong to | what DENIS knows about a device (sightings, baselines, conversations, links, identity), a user's passkeys, TOTP and site access, an agent's token, a list's entries |
| Until an administrator changes them | the register of devices, settings, users, API tokens, zones and policies, threat lists, posture goals |
| The newest only | the connection tests (`connection_tests`, the newest 200), the receipts of change requests carried out over an MSP link (`msp_frame_receipts`, the newest 10,000 per link and none older than an hour; 4.7.0), saved reports: the scheduled ones by *Keep the newest* (12 by default), the ones made by hand by *Keep the newest reports made by hand* (500 by default), each kind on its own; the oldest go when a new report is saved, noted in the audit log |
| The current state only | switch and port readings now, imports from inventory and vulnerability tools (replaced at every import of their source; the rows of a source that was switched off stay until it is synchronised again), service check state (removed with its check), sign-in sessions |
| **For ever** | the **audit log** (`audit`), the segmentation history (`segmentation_history`), device merges (`device_merges`) and phone subscriptions of Autopilot (`push_subscriptions`, kept as revoked). Nothing deletes these rows yet; a period for the audit log is an open owner decision |

The database contains your network inventory and password hashes: protect it like the service itself
(owner-only permissions).

## Upgrading

Stop DENIS, replace the binary, start it. The database migrates itself on start (**one-way**: older builds refuse
a newer database): back it up first.

From 4.6.0 on SQLite, the new program writes a verified copy of each database to the `backups` folder before it upgrades
it, whichever way you updated. If that copy cannot be made, the database is not upgraded. While an update is not yet
confirmed, DENIS starts no automatic response by itself (a person can still act). When the update has to go back and the
database format allows it, only the program is swapped; otherwise the copy is put back. The details, and what is different
on PostgreSQL, are in [Updates](updates.md).

## Resource use

Sized for one /24 up to ~1000 hosts per collector. Flow accounting captures every IPv4 frame on the interface;
on a busy gigabit link use a fast machine or a dedicated capture interface. How many devices and console users one database carries is in [Operations](operations.md#how-big-can-one-installation-be).

## PostgreSQL and a second node (optional)

By default DENIS keeps everything in one SQLite file. `--database-url postgres://user@host/denis` (the password only in
`DENIS_DATABASE_PASSWORD`, never in the URL or on the command line) uses PostgreSQL instead, and lets two DENIS
nodes share that database with one of them as leader and the other on standby. It needs a DENIS built with the
`postgres` feature: a build without it refuses the option. A ready-made PostgreSQL build is attached to every release (from 4.2.1, `denis-pg-<arch>-unknown-linux-musl`; `install.sh --postgres` installs it). A SQLite install is never a pair.

* Only the leader captures, detects and serves the console and agent port; the standby answers `/api/health` with `503`
  and `role: standby` until it wins leadership. Point agents and browsers at one virtual address that routes to the
  node whose health check says leader.
* Both nodes must have the **same `secrets.key`**, always: copy it to the second node before its first start. A node
  whose key differs refuses to start when it becomes leader, and the other node's Health page names it
  ([High availability](high-availability.md#what-both-nodes-must-share)). Give both the same certificate, ideally your own (`--tls-cert`), because
  each node otherwise makes its own authority.
* Backups made while a node was leader exist only on that node's disk, and `--backup-upstream` does not send
  the backups of a PostgreSQL installation: back up the PostgreSQL server itself to another place.
* Every PostgreSQL connection carries keepalive, connect, statement, lock-wait and idle-in-transaction limits, and the
  leader proves its leadership once a second, so a database link that fails silently ends the old leader's side effects
  within about three seconds and the process within about ten. The defaults and the `DENIS_PG_*` variables that change them
  are in [High availability](high-availability.md#postgresql-connection-settings). Delivery of notifications and exports across a failover is **at least once**: after a
  failover a message can arrive twice; the design does not promise exactly once.
* **Database writes are fenced since 4.4 (Experimental).** A write from a node that is no longer the leader is refused by
  the database itself ([The write fence](high-availability.md#the-write-fence-44)). Alerts and exports still leave the
  database at least once, so a duplicate stays possible. Before 4.4 only side effects were tied to the leader's lease.
* **Tenants together with a pair (Experimental, 4.4).** With `--database-url` the tenants and the MSP data are kept in the
  database too (one schema and one database role per tenant); an install whose tenants are still in SQLite files
  refuses to start until `denis tenant move-to-postgres` has copied them. They stay Experimental until measured with
  10, 50 and 100 tenants on a managed service, which has not been done.
* **Updating a pair, backups and going back** (the schema, the one-way change of the secret format, `denis secrets
  downgrade-envelope`, `denis db undo-v58`, stopping both nodes for a command-line tool) are in one place:
  [Upgrading a pair to 4.4](high-availability.md#upgrading-a-pair-to-44). Take your own `pg_dump` first.
* Speed is not a reason to choose it: for one site SQLite is faster ([Operations](operations.md#how-big-can-one-installation-be)).

The full guide, with a load-balancer example, a failover test and a table of what is and is not covered, is
[High availability](high-availability.md). It has been tried with PostgreSQL 16 in a test container and in a local fault
lab, not on managed or clustered PostgreSQL and not in production; high availability stays Experimental in 4.4.

## Command reference

`denis run --help` and `denis agent --help` print the same flags with their full explanation. Other commands:

| Command | Purpose |
|---|---|
| `denis interfaces` | list usable interfaces (`*` = default) |
| `denis list` / `denis alerts` | inventory / alerts as a table, straight from the database (`alerts --all` also shows info-level events) |
| `denis report --days 7 -o report.html` | printable report (`--format assets-csv\|alerts-csv`) |
| `denis user …`, `denis agent-token …` | access management (see above) |
| `denis backup FILE` | verified copy of the database, while running |
| `denis replay FILE.pcap` | run a packet capture through the decoders and rules and print what was found (nothing is stored) |
| `denis serve` | console over a database, no capture (backups, demos) |
| `denis demo load\|remove` | built-in demo data (a fictional company) |
| `denis erase --yes` | empty the database of devices and history (DENIS stopped; take a backup first) |
| `denis tenant …`, `denis operator …` | tenants and MSP operator accounts, see [Multi-tenancy](multi-tenancy.md) |
| `denis msp …`, `denis msp-link …` | an MSP's remote customers and key, a customer's link to its MSP; see [MSP management](msp-management.md) |

### Flags of `denis run` and `denis agent`

The **Both** column says whether `denis agent` takes the flag too. Where a setting can also be changed in the console,
the flag only sets the starting value. Flags marked *env* can be given as an environment variable instead (so a secret
stays out of the process list).

| Flag | Both | Default | What it does |
|---|---|---|---|
| `-i`, `--iface` | yes | the default-route interface | interface to monitor |
| `--mirror-iface` | yes | none | capture-only interface (switch mirror/SPAN port); repeatable; implies `--flows` |
| `--mirror-subnet` | yes | none | extra subnet to treat as local for a mirror port; repeatable |
| `--capture-buffer-mib` *env* | yes | 32 on mirrors; on the main interface 4 with the AF_PACKET ring, the system's default with libpcap | kernel capture buffer in MiB, `MIB` or `IFACE=MIB`, 0-1024; repeatable; see [Capture buffer](#capture-buffer-on-a-busy-mirror) |
| `--capture-batch-ms` | yes | off | mirror interfaces receive packets in batches of up to this many milliseconds (10-250) instead of one by one (with the AF_PACKET ring: the hand-over time of a partly filled block); see [Capture buffer](#capture-buffer-on-a-busy-mirror) |
| `--capture-workers` *env* | yes | `auto` (one worker) | capture workers per interface read through the AF_PACKET ring, `auto` or 1-8; Settings → Capture → Capture method and workers overrides it on `run` (after a restart); see [Capture workers](#capture-workers-one-interface-read-by-several-processor-cores-linux) |
| `--capture-cpus` *env* | yes | `auto` (no limit) | processor cores the capture threads may use on Linux, a list such as `0-3,8`; intersected with the online cores, the service's allowed cores and the host helper's CPU set; a list given here **wins over** (`auto` leaves in force) Settings → Capture → Capture method and workers → Processor cores DENIS may use; applies at the next start; see [Processor cores for capture](#processor-cores-for-capture) |
| `--capture-backend` *env* | yes | `afpacket` on Linux, `libpcap` elsewhere | `afpacket`: on Linux the AF_PACKET ring, libpcap when it does not open or keeps failing; `libpcap`: libpcap everywhere; Settings → Capture → Capture method and workers overrides it on `run` (after a restart); see [Capture backend](#capture-backend-the-af_packet-ring-on-linux) |
| `--sweep-interval` | yes | 300 | seconds between ARP sweeps |
| `--rescan-interval` | yes | 1800 | minimum seconds between port scans of one host |
| `--passive-only` | yes | off | never transmit ARP, ICMP, TCP probes (nor the IPv6 discovery below); a configured [RADIUS accounting](radius-accounting.md) receiver still listens and answers the records sent to it |
| `--no-capture` | yes | off | open no capture at all (no interface, no mirror port) and send nothing (implies `--passive-only`): for a test or a rehearsal on a machine that must not watch its network; the console and the other jobs run as usual |
| `--flows` | yes | off | account traffic to and from outside the subnet and decode industrial protocols |
| `--profile it\|ot` | yes | `it` | `ot` listens only and turns on traffic analysis; see the [OT guide](ot-guide.md) |
| `--active` | yes | off | with `--profile ot`, allow a gentle, slow ARP sweep |
| `--exclude` | yes | none | never probe this range (repeatable); still observed passively. With `--ipv6`, a device whose IPv4 address is in the range gets no IPv6 probe either, and no all-nodes echo is sent. A device DENIS knows by an IPv6 address only cannot be excluded |
| `--no-extended-banners` | yes | off | do not read Telnet, MySQL/MariaDB, SMB and MSSQL banners |
| `--no-port-scan` | yes | off | do not port-scan (and so no banner reads); console setting overrides on `run` ([Security tools](security-tools.md#port-scan-and-ping-switches)) |
| `--no-ping` | yes | off | do not ping the hosts that answered the ARP sweep; console setting overrides on `run` |
| `--ipv6` | yes | off | IPv6 Neighbor Discovery, mDNS, SSDP and DHCPv6 identity, and active IPv6 discovery; see [Concepts](concepts.md#ipv6-optional) |
| `--ipv6-subnet` | yes | none | IPv6 prefix to treat as local (repeatable); needed for IPv6 flows and industrial decoding |
| `--east-west` | yes | off | record traffic between two local devices as relationship edges (console setting overrides on `run`) |
| `--passive-dns` | yes | off | remember the names each device looked up (console setting overrides on `run`) |
| `--capture-names` | yes | off | read the TLS server name (SNI) and the host and path of plain-HTTP requests and compare them with the threat lists; nothing is stored, the query string is cut, other headers are never read (console setting overrides on `run`) |
| `--ot-sv` | yes | off | decode IEC 61850 Sampled Values, sampled to one frame per stream per second (console setting overrides on `run`, after a restart) |
| `-l`, `--listen` | run | `127.0.0.1:8080` | web console address (*env* `DENIS_LISTEN`) |
| `--db` | yes | `denis.db` / `denis-agent.db` | database file |
| `--data-dir` | run | the database's folder | backups, uploaded agent backups, GeoIP database (*env* `DENIS_DATA_DIR`) |
| `--database-url` | run | none (SQLite) | PostgreSQL URL; the password only through `DENIS_DATABASE_PASSWORD`; needs a build with PostgreSQL (*env* `DENIS_DATABASE_URL`). `DENIS_DATABASE_CA_FILE` (4.10.1, only as an environment variable): the PEM file of the authority that signed the database server's certificate; `DENIS_PG_BIN_DIR` (4.10.1, the same): the folder with `pg_dump` and `pg_restore`; see [High availability](high-availability.md) |
| `--ingest-listen` | run | off | accept remote agents on this address |
| `--insecure-no-auth` | run | off | no sign-in; development only, refused unless the console is on loopback and, since 4.10.1, together with `--public-url`, `--allowed-host` or `--trusted-proxy`; every such start is in the audit log (`auth.no_sign_in`) |
| `--public-url` | run | none | the address people type; passkeys are bound to it (*env* `DENIS_PUBLIC_URL`) |
| `--allowed-host` | run | none | public host name a local reverse proxy forwards (repeatable) (*env* `DENIS_ALLOWED_HOSTS`) |
| `--no-tls` | run | off | plain HTTP, for a TLS-terminating proxy or an SSH tunnel (*env* `DENIS_NO_TLS`) |
| `--tls-name`, `--tls-dir`, `--tls-cert`, `--tls-key` | run | | names in the generated certificate, its folder, or your own certificate and key (*env* `DENIS_TLS_*`) |
| `--secure-cookies` | run | off | mark the session cookie `Secure` behind a TLS proxy (its name is then `__Host-denis_session`, an MSP operator's `__Host-denis_operator`, 4.10.0) (*env* `DENIS_SECURE_COOKIES`, 4.10.1). DENIS warns at the start when a console on plain HTTP is reachable from the network without it |
| `--learning-minutes` | run | 1440 | how long a device or site is observed before new things count as anomalies |
| `--min-score` | run | 30 | scores below this are logged as info, not raised |
| `--rule-weight RULE=WEIGHT` | run | none | scale a rule's score (0 disables); repeatable |
| `--bucket-secs`, `--min-volume-mb`, `--min-samples` | run | 300, 5, 12 | volume rule: bucket length, smallest bucket considered, buckets needed before a baseline is trusted |
| `--hours-learning-days` | run | 7 | unusual-hours rule: days observed before a daily pattern is judged |
| `--silent-minutes` | run | 120 | silent-device rule; needs active sweeps |
| `--retention-days` | run | 90 | delete history older than this: trend samples, alerts, incidents, events, connections, the history of actions and of switch ports |
| `--threat-list` | run | none | text file of known-bad IPv4 addresses and networks; needs `--flows` (*env* `DENIS_THREAT_LIST`) |
| `--webhook`, `--webhook-min-score` | run | none, 60 | post alerts as JSON (*env* `DENIS_WEBHOOK`) |
| `--syslog` | run | none | send alerts as syslog/CEF; only seeds the console setting (*env* `DENIS_SYSLOG`) |
| `--openobserve-url`, `-org`, `-prefix`, `-interval` | run | none, `default`, `denis`, 15 | export to OpenObserve; credentials from `DENIS_OPENOBSERVE_USER` and `DENIS_OPENOBSERVE_PASSWORD` |
| `--license-file` | run | none | signed commercial license (*env* `DENIS_LICENSE_FILE`) |
| `--no-update-check` | run | off | never contact GitHub for a new version (*env* `DENIS_NO_UPDATE_CHECK`) |
| `--update-channel stable\|prerelease` | run | `stable` | also offer pre-release versions (beta / release candidates) to testers; a choice saved in Settings wins (*env* `DENIS_UPDATE_CHANNEL`); see [Updates](updates.md#pre-release-versions-for-testers) |
| `--auto-security-updates on\|off` | run | none | install security updates (stable releases of the running minor line) automatically; used while no administrator has chosen in the console, a choice saved there wins (*env* `DENIS_AUTO_SECURITY_UPDATES`); without it a new installation starts with them on and an existing one is asked; see [Updates](updates.md#automatic-security-updates) |
| `--auto-rollback on\|off` | run, agent | on | return to the previous version by itself when a new version fails to start twice (*env* `DENIS_AUTO_ROLLBACK`); `off` keeps the update marker and a note and starts nothing automatically, for operators who restore by hand; see [Updates](updates.md#turning-the-automatic-return-off) |
| `--update-repo` | run | the project's | `owner/repo` whose releases DENIS updates from (*env* `DENIS_UPDATE_REPO`) |
| `--update-mirror` | run | `https://usedenis.com` | the fallback host tried only when GitHub cannot be reached; an empty value removes the fallback (*env* `DENIS_UPDATE_MIRROR`); see [Updates](updates.md#if-github-cannot-be-reached) |
| `--backup-upstream`, `--backup-upstream-token-env`, `--backup-upstream-ca`, `--backup-upstream-allow-plain-http` | run | none, `DENIS_BACKUP_TOKEN`, none, off | push this install's backups to an MSP; see above. A refused address is logged, shown on Health, and nothing is sent |
| `--report-to`, `--report-to-token-env`, `--report-to-interval`, `--report-to-ca`, `--report-to-allow-plain-http` | run | none, `DENIS_REPORT_TOKEN`, 60, none, off | relay devices and alerts to an MSP; see above. A refused address, a missing token and an unusable CA file are logged and the relay skipped |
| `--no-msp-management` | run | off (`DENIS_NO_MSP_MANAGEMENT`) | no remote management by an MSP in this process, whatever the console says; see [MSP management](msp-management.md) |
| `--no-msp-console-admin` | run | off (`DENIS_NO_MSP_CONSOLE_ADMIN`) | 4.10.0: the console administrator cannot make or change the MSP's technicians (Settings, MSP, Technicians); they are changed only with `denis operator` on this computer. For an MSP that wants the host to stay the only root of trust. Shown in Health; see [MSP management](msp-management.md#technicians-4100) |
| `--master`, `--token`, `--master-ca`, `--master-ca-pem`, `--allow-plain-http`, `--id`, `--name`, `--site`, `--report-interval` | agent | `--report-interval` 15 | where and how an agent reports; see [Multiple sites](#multiple-sites-agents). `--token` can come from `DENIS_AGENT_TOKEN` |
| `--no-self-update` | agent | off | never take an update from the master's command; the agent still reports its version (*env* `DENIS_AGENT_NO_SELF_UPDATE`); see [Updating remote agents](updates.md#updating-remote-agents) |
| `--outbox-max-mb N` | agent | `512` | the most disk the reports waiting for the master may take, in MiB (at least 64); past it, or after 72 hours, the oldest are dropped and the master is told (*env* `DENIS_AGENT_OUTBOX_MAX_MB`); see [A site keeps collecting while the master is away](#a-site-keeps-collecting-while-the-master-is-away) |

`--industrial-decoding=false` (4.6.2) stops decoding every industrial protocol (Modbus, S7, DNP3, IEC 104, EtherNet/IP and the
others, GOOSE, PROFINET DCP Set, Sampled Values) on a network that has none; flow accounting, LLDP and CDP stay. It is on by
default. On `run` it is only the default: *Settings → Capture → Network interface → Advanced → Industrial protocols* switches it at once; on
`agent` it is the only switch. While it is off, Health shows one note about it (with a link to the setting), the status
answer has `industrial_decoding: false` and `/metrics` has `denis_industrial_decoding 0`. After 7 days of capture with no
industrial protocol and no industrial device seen, the card *Industrial protocols* and Health suggest switching it off
(one button; DENIS never switches it off by itself; "Keep it on" holds the suggestion back for 30 days); see
[the OT guide](ot-guide.md).

Some more flags are left out of `--help`. `--ot-l2=false` stops decoding layer-2 industrial protocols (GOOSE, PROFINET
DCP Set); it is on by default and only exists as an escape hatch. `--update-mirror` is in the table above.
`--update-api-base` (*env* `DENIS_UPDATE_API_BASE`) and `--update-download-prefix` (*env*
`DENIS_UPDATE_DOWNLOAD_PREFIX`) name the API address and the download address of a GitHub Enterprise server that
holds the releases of `--update-repo`; leave them alone otherwise.

## Details from the console

Explanations that used to be printed on the console screens. The console shows a short version behind the small (i) button after the label it explains; "More in the docs" in it leads here.

* One row per site — the local network and every remote agent you can see. Click a row to open its devices.
* For more than a couple of agents, this is usually simpler than copying the CA file to every machine: paste it as one value, e.g. DENIS_MASTER_CA_PEM, wherever you already push each agent's token.
* Lets other DENIS agents on other networks report to this instance over the internet or a VPN. Leave blank for a standalone install (the normal case). Saved with the Save button above.
* With (auto), DENIS picks the interface on its own: the one that holds the default route. Choose one yourself only when DENIS is watching the wrong network.
