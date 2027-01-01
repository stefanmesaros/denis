#!/usr/bin/env bash
# DENIS installer for Linux: systemd (Ubuntu, Debian, Raspberry Pi OS, RHEL-family, ...) or OpenRC (Alpine).
#
#   curl -fLO https://github.com/stefanmesaros/denis/releases/latest/download/install.sh
#   less install.sh                      # read it first: it runs as root
#   sudo bash install.sh
#
# On Alpine first:  apk add bash curl openssl   (then run it as root:  bash install.sh)
#
# What it does, in order:
#   1. finds the newest release (or the one you name with --version),
#   2. downloads the program for this machine (x86-64 or ARM64) and SHA256SUMS + SHA256SUMS.sig. Debian and
#      Ubuntu get the usual build (it uses the system's libpcap); Alpine and every other Linux get the static
#      build (*-unknown-linux-musl, libpcap built in, nothing else to install; release 4.1.1 or newer),
#   3. checks the Ed25519 signature on SHA256SUMS against the project's release key (built in below) and
#      the program's SHA-256 against that signed list. Anything wrong: it stops before changing anything,
#   4. installs the libpcap runtime library if the program needs it and it is missing,
#   5. installs the program at /usr/local/lib/denis/denis (owned by the "denis" service user, so the
#      console's own Settings -> Updates can update it later without root), the command
#      /usr/local/bin/denis (a link to a small root-owned script that runs the program, as the service user
#      when root calls it), the "denis" service user, the service (a systemd unit, or /etc/init.d/denis
#      on OpenRC) and /etc/denis/env. With systemd (release 4.8.0 or newer) also the host helper, SWITCHED OFF: a
#      root-owned copy of the program at /usr/local/libexec/denis/denis-host-helper and the units
#      denis-host-helper.socket and .service, neither enabled nor started (docs/host-care.md says how to switch
#      it on: sudo systemctl enable --now denis-host-helper.socket),
#   6. picks a free port for the web console (8443, or the next free one; --port to choose),
#   7. starts the service and tells you the address and the one-time administrator password (from
#      /var/lib/denis/first-admin-password, a file only the service user can read).
#
# With neither systemd nor OpenRC (or with --no-service) it stops after step 5 without a service: the
# program, the user, /etc/denis/env and the data folder are in place, and it prints how to start it.
#
# A remote agent (a second site or network segment that reports to a master) installs the same way, from
# the same signed files, with --agent. Issue the token on the master first (console: Sites -> Add agent, which
# also shows this exact command; or:  denis agent-token issue --id ID):
#
#   sudo bash install.sh --agent --master https://MASTER:8081 --id branch-1 \
#        --name "Branch office" --site Branch --flows --master-ca-pem ca.pem
#
# It asks for the token (dat_...) at the terminal, so the token is never on a command line.
#
# It then writes /etc/denis/agent.env (mode 600: the token is in it) and the denis-agent service, puts the CA
# at /etc/denis/ca.pem and starts it. Agent mode needs release 4.1.0 or newer. It refuses to run on a machine
# that already runs the master (service "denis"), because one machine should not watch the same network twice;
# --allow-master-here overrides that. No port is opened: the agent only connects out to the master.
#
# Run it again to update (your data in /var/lib/denis is backed up first and never touched) or with
# --uninstall to remove the program. Data in PostgreSQL is not backed up by this script. On a PostgreSQL installation add --postgres when you run it again: without
# it the installer stops (--standard is the explicit way to switch back to the standard build). Nothing else on the machine is changed: no firewall rules, no other
# services, nothing takes over a port that is already in use.
#
# To keep the backups or the data on another disk of this computer (4.10.0, experimental): mount the disk yourself
# (this script never formats, partitions or mounts), then
#
#   sudo bash install.sh --storage /mnt/disk2/denis
#
# It makes that folder for the service user and lets the service write there. Nothing is moved: it prints the
# commands that do that. On a computer that already runs DENIS 4.10.0 or newer nothing is downloaded or updated.
#
# Options:
#   --version vX.Y.Z    install that release instead of the newest
#   --port N            web console port (default: first free from 8443, or from 8080 with --local-only)
#   --local-only        listen on 127.0.0.1 only (reach it with an SSH tunnel); default is every address
#   --name NAME         extra name or address the console's certificate must cover (repeatable)
#   --dry-run           download and verify, change nothing (needs no root)
#   --no-service        install the program, user, settings and data folder only; no service is set up or
#                       started (for systems without systemd or OpenRC, or to run it under your own supervisor)
#   --static            take the static build (*-unknown-linux-musl) even on Debian or Ubuntu
#   --postgres          take the PostgreSQL build (denis-pg-*, static, for high availability with a shared PostgreSQL
#                       database; release 4.2.1 or newer, master only). It updates itself to the PostgreSQL build.
#   --standard          take the standard build even though a PostgreSQL build is installed (it refuses --database-url)
#   --no-signature-check  verify the SHA-256 only (for systems whose openssl cannot check Ed25519)
#   --uninstall         stop and remove the program and service (and the host helper), keep the data
#   --purge             with --uninstall: also delete the data (/var/lib/denis, /var/lib/denis-host-helper),
#                       /etc/denis and the user. Data and backups on another disk stay, and are named
#   --purge-storage     with --uninstall --purge: also delete DENIS's folders on other disks. Every disk must be
#                       mounted, else nothing at all is removed
#   --storage FOLDER    prepare FOLDER on another, mounted disk for DENIS (a mount point: the folder "denis" in it).
#                       Repeat the run for a second disk
#   --agent             install a remote agent instead of the master (the options below belong to it)
#   --master URL        the master's agent address, e.g. https://192.168.1.10:8081 (its "ingest" listener)
#   --token TOKEN       the agent's token (dat_...), from Sites -> Add agent or "denis agent-token issue".
#                       Without it the installer asks for it at the terminal (not shown, not in ps or the
#                       shell history); DENIS_AGENT_TOKEN in the environment or --token-file FILE work too.
#   --token-file FILE   read the token from the first line of FILE
#   --enroll CODE       one-line enrolment instead of --master and --token: a code (dme1...) made on the master
#                       (Sites -> Add agent -> One-line enrolment) that works once or N times and for 24 hours. It
#                       carries the master's address and, for a master with its own certificate authority, a pin of
#                       it; the program fetches that certificate, checks the pin and exchanges the code for this
#                       agent's own token, which goes into the settings file. On a shared machine give the code in
#                       the environment (DENIS_ENROLL_CODE) or with --enroll-file FILE instead: a command line is
#                       visible to the other users of the machine while it runs.
#   --enroll-file FILE  read the enrolment code from the first line of FILE
#   --id ID             this agent's id: letters, digits . _ - (up to 64)
#   --name NAME         display name (default: the id)
#   --site SITE         site or location label
#   --flows             also account traffic to/from outside the subnet (needs the agent to see it: gateway or mirror port)
#   --master-ca-pem F   the master's CA certificate, as a file, or "-" to read it from standard input
#                       (Settings -> HTTPS certificate -> Copy for --master-ca-pem). Needed when the master
#                       uses the certificate DENIS made itself; not for a publicly trusted one.
#   --allow-master-here install the agent even though this machine also runs the master
#   -h, --help          this text
# --- end of help ---
[ -n "${BASH_VERSION:-}" ] || { echo "error: run this with bash (on Alpine first: apk add bash curl openssl)" >&2; exit 1; }
set -euo pipefail

REPO="stefanmesaros/denis"
# The Ed25519 public keys release files are signed with (the same keys are built into the program): the main one, and the
# standby one that replaces it if it is lost or leaked. A signature of either is good.
RELEASE_PUBLIC_KEY_HEX="abe75462c8adfb1d4c5aa39d25e44377d00c77442f423c2f01cd51fec40e938e"
STANDBY_PUBLIC_KEY_HEX="2778fa3e700058bd21911695e26d09600c827c90075c6c3ede96a77b120ebafc"
# The keys of the second signature (SLH-DSA, from 4.11.0). The installed program checks it at every update; this script only
# reports it: most systems have an OpenSSL that cannot check it, and this script is what repairs a program that cannot update.
RELEASE_PQ_PUBLIC_KEY_HEX="aab260dc8afe567adfce1cd29a2e1921b23ec4764970def7059b6c00a65b1fa39b8f116302d094dd099858485a78f311c42655c01b9ae25384d9a373a5f2d595"
STANDBY_PQ_PUBLIC_KEY_HEX="7cec8ca8b4fc34eb2a21154f41d26c4066bf5080c2172f42fdbe4f467ccc4a5fc3b7f0ce50ab3666f8e523dc73e8fad42b0405312d4a90e8341496971b70fd77"
MIN_VERSION="0.1.3"          # the first release this installer's service layout fits
LIBDIR=/usr/local/lib/denis  # owned by the service user, so it can update itself here (see below)
BIN="$LIBDIR/denis"
LINK=/usr/local/bin/denis    # a symlink to $COMMAND, for convenience (denis backup, denis user reset, ...)
COMMAND=/usr/local/libexec/denis-command  # root-owned script that runs $BIN, never as root (see command_script)
START_WITH=/usr/local/libexec/denis-with-settings  # root-owned script: a settings file, then a program (see start_script; --no-service)
UNIT=/etc/systemd/system/denis.service
ENVFILE=/etc/denis/env
FLAVOUR_FILE=/etc/denis/flavour  # root-owned: which build the master runs (postgresql or standard), written here
DATA=/var/lib/denis
SERVICE_USER=denis
# The host helper (4.8.0, ADR 0019; systemd only): its own copy of the program in a root-owned folder that the service
# user cannot write (DENIS's own updater never touches it; this installer replaces it), and two units, written
# switched OFF. Nothing here enables or starts them.
HELPER_DIR=/usr/local/libexec/denis
HELPER_BIN="$HELPER_DIR/denis-host-helper"
HELPER_SOCKET_UNIT=/etc/systemd/system/denis-host-helper.socket
HELPER_SERVICE_UNIT=/etc/systemd/system/denis-host-helper.service
HELPER_REVERT_UNIT=/etc/systemd/system/denis-host-helper-revert.service  # E8: the way back at the next start, off
HELPER_STATE=/var/lib/denis-host-helper
HELPER_ETC=/etc/denis-host-helper   # root's own folder: the opt-in file `allow-shutdown` (nothing here creates it)
HELPER_MIN_VERSION="4.8.0"  # the first release with "denis host-helper"

# Remote-agent mode (--agent). Same program, same user, same signed download as the master install.
AGENT_UNIT=/etc/systemd/system/denis-agent.service
AGENT_ENVFILE=/etc/denis/agent.env
AGENT_CA=/etc/denis/ca.pem
AGENT_DATA=/var/lib/denis-agent
AGENT_MIN_VERSION="4.1.0"   # the first release whose agent reads its settings from the environment file
ROOT=""                     # a prefix for the agent's own files; only the tests (tools/install-agent-test.sh) set it

# OpenRC (Alpine): init scripts instead of systemd units, logs in files
OPENRC_INIT=/etc/init.d/denis
OPENRC_AGENT_INIT=/etc/init.d/denis-agent
LOGDIR=/var/log/denis
LOGROTATE=/etc/logrotate.d/denis  # written on OpenRC only
STATIC_MIN_VERSION="4.1.1"  # the first release with the static builds (denis-*-unknown-linux-musl)
SUMS_RELEASE_MIN_VERSION="4.6.1"  # the first release whose signed SHA256SUMS names it ("# denis-release <version>")
# Another disk for the data or the backups (4.10.0, ADR 0024). A drop-in, so the unit stays as shipped and an update keeps it
STORAGE_DROPIN=/etc/systemd/system/denis.service.d/storage.conf
STORAGE_MIN_VERSION="4.10.0"  # the first release with "denis storage"
STORAGE_FS="ext2 ext3 ext4 xfs btrfs f2fs zfs bcachefs jfs"  # what src/storage_place/disks.rs calls local
INIT=systemd                # systemd, openrc or none; decided by detect_init below (the tests keep systemd)

VERSION="" PORT="" LOCAL_ONLY=0 DRY=0 NOSIG=0 UNINSTALL=0 PURGE=0 NOSERVICE=0 STATIC=0 POSTGRES=0 STANDARD=0 FLAVOUR=""
POSTGRES_MIN_VERSION="4.2.1"  # the first release with the PostgreSQL build (denis-pg-*)
AGENT=0 MASTER_URL="" AGENT_TOKEN="" AGENT_ID="" AGENT_NAME="" AGENT_SITE="" AGENT_FLOWS=0 CA_SRC="" ALLOW_MASTER=0
STORAGE="" STORAGE_ONLY=0 STORAGE_DIR="" STORAGE_MNT="" PURGE_STORAGE=0 CURRENT_BIN="$BIN"
CA_PEM="" ALLOW_HTTP=0 AGENT_KEEP_ENV=0 TOKEN_FILE="" TOKEN_PROMPT=1 ENROLL_CODE="" ENROLL_FILE=""
NAMES=()

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[31merror:\033[0m %s\n' "$*" >&2; exit 1; }
# How to run this installer again with the options $*, for the closing lines. The one-line install command keeps it (beside
# the key and the signature it was checked with) in a folder that is gone afterwards, so there the answer is that command again.
again_hint() {
  local d; d=$(dirname "$0")
  if [ -f "$d/key" ] && [ -f "$d/sig" ]; then echo "the one-line install command again, ending in:  denis-install${*:+ $*}"
  else echo "$([ "$INIT" = systemd ] && echo 'sudo ')bash $(basename "$0")${*:+ $*}"; fi
}
usage() { sed -n '2,/^# --- end of help ---$/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; exit 0; }

# ------------------------------------------------------------------------------ remote agent helpers
# (kept as functions so tools/install-agent-test.sh can source this file and exercise them without root)

agent_unit() {  # the service file; identical to packaging/denis-agent.service below its header (the tests check)
# --- agent unit begin ---
cat <<'AGENT_UNIT_EOF'
[Unit]
Description=denis remote agent
After=network-online.target
Wants=network-online.target
# a start that keeps failing (a wrong token or address) is not retried forever
StartLimitIntervalSec=120
StartLimitBurst=5

[Service]
User=denis
# DENIS_MASTER, DENIS_AGENT_TOKEN, DENIS_AGENT_ID, DENIS_AGENT_NAME, DENIS_AGENT_SITE, DENIS_FLOWS and
# DENIS_MASTER_CA come from here: nothing to edit in this file.
EnvironmentFile=/etc/denis/agent.env
ExecStart=/usr/local/lib/denis/denis agent --db /var/lib/denis-agent/agent.db
Restart=on-failure
RestartSec=5
# Readable/writable by no one else (SECURITY_ARCHITECTURE_REVIEW.md M10).
StateDirectory=denis-agent
StateDirectoryMode=0700
UMask=0077

AmbientCapabilities=CAP_NET_RAW CAP_NET_ADMIN
CapabilityBoundingSet=CAP_NET_RAW CAP_NET_ADMIN
NoNewPrivileges=true
ProtectSystem=strict
# owned by the service user: the one exception, so an update commanded by the master can replace the program
ReadWritePaths=/usr/local/lib/denis
ProtectHome=true
PrivateTmp=true
ProtectKernelTunables=true
ProtectControlGroups=true
RestrictAddressFamilies=AF_INET AF_INET6 AF_PACKET AF_UNIX AF_NETLINK
# what a program that only watches the network never needs
LimitCORE=0
LockPersonality=true
# no ProtectClock: it also blocks reading the clock's state (adjtimex), which Health shows; without CAP_SYS_TIME
# in the bounding set the clock cannot be set anyway
ProtectKernelLogs=true
ProtectKernelModules=true
RestrictNamespaces=true
RestrictRealtime=true
RestrictSUIDSGID=true
SystemCallArchitectures=native

[Install]
WantedBy=multi-user.target
AGENT_UNIT_EOF
# --- agent unit end ---
}

openrc_script() {  # /etc/init.d/denis; identical to packaging/denis.openrc (the tests check)
# --- openrc begin ---
cat <<'OPENRC_EOF'
#!/sbin/openrc-run
# The DENIS service for OpenRC (Alpine Linux). packaging/install.sh writes it to /etc/init.d/denis.
# Settings: /etc/denis/env (DENIS_LISTEN=..., any `denis run` option's environment name).
# After editing:  rc-service denis restart      Logs: /var/log/denis/denis.log
description="denis network asset discovery"
command=/usr/local/lib/denis/denis
command_args="run --db /var/lib/denis/denis.db"
command_user="denis:denis"
supervisor=supervise-daemon
# a start that keeps failing (for instance a taken port) is not retried forever
respawn_delay=5
respawn_max=5
respawn_period=120
output_log=/var/log/denis/denis.log
error_log=/var/log/denis/denis.log
# the database holds TOTP secrets and integration credentials: readable by the service user only
umask=077
# Only what capture/injection needs, as ambient capabilities of the service user (no capability on
# the file, so the console's own Settings -> Updates can still replace the program). install.sh
# removes this line on an OpenRC too old for it and gives the file the capabilities instead.
capabilities="^cap_net_raw,^cap_net_admin"

depend() {
	need net
	after firewall
}

# KEY=value lines, read the way systemd reads an EnvironmentFile: no shell code in the file runs as root
denis_env() {
	[ -r "$1" ] || return 0
	while IFS= read -r line || [ -n "$line" ]; do
		case "$line" in DENIS_*=*) ;; *) continue ;; esac
		key=${line%%=*}
		val=${line#*=}
		case "$key" in *[!A-Za-z0-9_]*) continue ;; esac
		case "$val" in \"*\") val=${val#\"}; val=${val%\"} ;; esac
		export "$key=$val"
	done < "$1"
}

start_pre() {
	checkpath -d -o denis:denis -m 0700 /var/lib/denis
	checkpath -d -o denis:denis -m 0750 /var/log/denis
	export DENIS_LISTEN=127.0.0.1:8080
	denis_env /etc/denis/env
}
OPENRC_EOF
# --- openrc end ---
}

openrc_agent_script() {  # /etc/init.d/denis-agent; identical to packaging/denis-agent.openrc (the tests check)
# --- openrc agent begin ---
cat <<'OPENRC_AGENT_EOF'
#!/sbin/openrc-run
# The DENIS remote agent for OpenRC (Alpine Linux). packaging/install.sh --agent writes it to /etc/init.d/denis-agent.
# DENIS_MASTER, DENIS_AGENT_TOKEN, DENIS_AGENT_ID, ... come from /etc/denis/agent.env: nothing to edit here.
# After editing that file:  rc-service denis-agent restart      Logs: /var/log/denis/denis-agent.log
description="denis remote agent"
command=/usr/local/lib/denis/denis
command_args="agent --db /var/lib/denis-agent/agent.db"
command_user="denis:denis"
supervisor=supervise-daemon
# a start that keeps failing (a wrong token or address) is not retried forever
respawn_delay=5
respawn_max=5
respawn_period=120
output_log=/var/log/denis/denis-agent.log
error_log=/var/log/denis/denis-agent.log
umask=077
# see /etc/init.d/denis: ambient capabilities, so an update commanded by the master can replace the program
capabilities="^cap_net_raw,^cap_net_admin"

depend() {
	need net
	after firewall
}

# KEY=value lines, read the way systemd reads an EnvironmentFile: no shell code in the file runs as root
denis_env() {
	[ -r "$1" ] || return 0
	while IFS= read -r line || [ -n "$line" ]; do
		case "$line" in DENIS_*=*) ;; *) continue ;; esac
		key=${line%%=*}
		val=${line#*=}
		case "$key" in *[!A-Za-z0-9_]*) continue ;; esac
		case "$val" in \"*\") val=${val#\"}; val=${val%\"} ;; esac
		export "$key=$val"
	done < "$1"
}

start_pre() {
	checkpath -d -o denis:denis -m 0700 /var/lib/denis-agent
	checkpath -d -o denis:denis -m 0750 /var/log/denis
	denis_env /etc/denis/agent.env
}
OPENRC_AGENT_EOF
# --- openrc agent end ---
}

# ------------------------------------------------------------------------------ which system, which program

detect_init() {  # sets INIT: systemd, openrc or none
  if command -v systemctl >/dev/null && [ -d /run/systemd/system ]; then INIT=systemd
  elif command -v openrc-run >/dev/null || command -v rc-service >/dev/null || [ -x /sbin/openrc ]; then INIT=openrc
  else INIT=none; fi
}

is_musl_system() {  # Alpine, or another Linux built on the musl C library
  [ -f /etc/alpine-release ] && return 0
  local out
  out=$(ldd --version 2>&1 || true)   # (captured first: musl's ldd exits 1, and pipefail would hide the match)
  case "$out" in *musl*|*MUSL*|*Musl*) return 0 ;; esac
  return 1
}

has_pcap08() {  # Debian's libpcap SONAME, the one the glibc build is linked against
  local out
  out=$(ldconfig -p 2>/dev/null || true)
  case "$out" in *libpcap.so.0.8*) return 0 ;; esac
  return 1
}

ver_lt() {  # is version $1 older than $2? (numbers only: 4.1.1-rc.1 counts as 4.1.1; no sort -V needed)
  local a b i x y
  a="${1#v}"; a="${a%%-*}"; b="${2#v}"; b="${b%%-*}"
  IFS=. read -r -a x <<< "$a"; IFS=. read -r -a y <<< "$b"
  for i in 0 1 2; do
    [ "$((10#${x[i]:-0}))" -lt "$((10#${y[i]:-0}))" ] && return 0
    [ "$((10#${x[i]:-0}))" -gt "$((10#${y[i]:-0}))" ] && return 1
  done
  return 1
}

sums_release_ok() {  # does the signed list $1 belong to release $2? (4.6.1: its line "# denis-release <version>")
  # A list that names the release must name exactly $2; a list without the line is taken only for a release older
  # than SUMS_RELEASE_MIN_VERSION (signed before the line existed). Says why on stderr when it does not.
  local want="${2#v}" named
  named=$(sed -n 's/^# denis-release //p' "$1" | tr -d '\r')
  if [ -z "$named" ]; then
    ver_lt "$want" "$SUMS_RELEASE_MIN_VERSION" && return 0
    echo "the signed list does not name its release (every release from $SUMS_RELEASE_MIN_VERSION on does)" >&2
    return 1
  fi
  if [ "$(printf '%s\n' "$named" | sort -u)" != "$want" ]; then
    echo "the signed list belongs to release $(printf '%s' "$named" | tr '\n' ' ' | sed 's/ $//'), not to $want" >&2
    return 1
  fi
}

choose_libc() {  # sets LIBC (gnu or musl) and LIBC_WHY; $1 = the release, for the fallback of older ones
  LIBC=gnu LIBC_WHY=""
  if [ "$POSTGRES" = 1 ]; then
    # the PostgreSQL build exists only as the static program
    ver_lt "$1" "$POSTGRES_MIN_VERSION" && die "$1 has no PostgreSQL build: the first is v$POSTGRES_MIN_VERSION. Leave out --version, or name a newer one."
    LIBC=musl LIBC_WHY="--postgres was given; the PostgreSQL build is static" FLAVOUR="pg-"
  elif [ "$STATIC" = 1 ]; then LIBC=musl LIBC_WHY="--static was given"
  elif is_musl_system; then LIBC=musl LIBC_WHY="this system uses the musl C library (Alpine)"
  elif ! has_pcap08 && ! command -v apt-get >/dev/null; then LIBC=musl LIBC_WHY="no Debian-style libpcap here"
  fi
  if [ "$LIBC" = musl ] && [ "$POSTGRES" = 0 ] && ver_lt "$1" "$STATIC_MIN_VERSION"; then
    case "$LIBC_WHY" in
      "no Debian-style libpcap here")
        warn "$1 has no static build (the first is v$STATIC_MIN_VERSION): taking the usual one, which needs libpcap.so.0.8"
        LIBC=gnu LIBC_WHY="" ;;
      *) die "$1 has no static build, which this system needs ($LIBC_WHY): the first is v$STATIC_MIN_VERSION. Leave out --version, or name a newer one." ;;
    esac
  fi
}

svc_files() {  # the master's service files: unit and drop-ins (systemd), init script and its conf.d (OpenRC)
  local f
  for f in "${ROOT:-}$UNIT" "${ROOT:-}/etc/systemd/system/denis.service.d/"*.conf \
           "${ROOT:-}/run/systemd/system/denis.service.d/"*.conf "${ROOT:-}$OPENRC_INIT" "${ROOT:-}/etc/conf.d/denis"; do
    [ -f "$f" ] && printf '%s\n' "$f"
  done
  return 0
}

names_database_url() {  # does file $1 (or standard input with -) set a PostgreSQL address for DENIS?
  grep -Eq -- '--database-url|DENIS_DATABASE_URL=' "$1"
}

as_user() {  # run a command as the service user (runuser is missing on Alpine), in a session of its own: that user can replace
  # the program, and what it starts must not reach the terminal of the root shell
  local own=""; if command -v setsid >/dev/null; then own=setsid; fi
  if command -v runuser >/dev/null; then $own runuser -u "$SERVICE_USER" -- "$@"
  else $own su -s /bin/sh "$SERVICE_USER" -c "$(printf '%q ' "$@")"; fi
}

person_account() {  # is the user "$SERVICE_USER" the account of a person (a number from 1000 on and a shell to sign in with)?
  local n sh
  n=$(id -u "$SERVICE_USER" 2>/dev/null) || return 1
  [ "$n" -ge 1000 ] || return 1
  sh=$(getent passwd "$SERVICE_USER" 2>/dev/null || grep "^$SERVICE_USER:" /etc/passwd 2>/dev/null) || sh=""
  case "$sh" in */nologin|*/false) return 1 ;; esac
}

env_value() {  # the value of $1 in the settings file, as the service gets it (the last line wins, quotes and spaces around it go)
  local v
  v=$(sed -n "s/^[[:space:]]*\(export[[:space:]]\{1,\}\)\{0,1\}$1=//p" "${ROOT:-}$ENVFILE" 2>/dev/null | tail -n 1 | sed 's/[[:space:]]*$//' || true)
  case "$v" in \"*\") v="${v#\"}"; v="${v%\"}" ;; \'*\') v="${v#\'}"; v="${v%\'}" ;; esac
  printf '%s\n' "$v"
}

put_program() {  # put_program TARGET [SOURCE]: writes TARGET in $LIBDIR from SOURCE, or from standard input. All of it is done as
  # the service user, who owns that folder: root changes nothing in it but the folder's own owner. The program goes into
  # place with a rename, so a link at TARGET is replaced and what it points to is left alone.
  as_user sh -c 'set -e; [ -L "$1" ] || [ ! -d "$1" ]; rm -f "$1.new"; cat ${2:+"$2"} > "$1.new"; chmod 755 "$1.new"; [ ! -L "$1" ] || rm -f "$1"; mv -f "$1.new" "$1"' sh "$@" \
    || die "could not write $1 as the user \"$SERVICE_USER\""
}

swap_program() {  # swap_program FROM TO, both in $LIBDIR: a rename, as the service user (it needs no space on the disk)
  as_user sh -c 'set -e; [ ! -L "$2" ] || rm -f "$2"; mv -f "$1" "$2"' sh "$1" "$2"
}

command_script() {  # the command "denis": the service user can replace the program (it updates itself), so root must not run it
cat <<COMMAND_EOF
#!/bin/sh
# Written by packaging/install.sh: the command "denis". The user "$SERVICE_USER" can replace the program, so root runs it as that user.
p=$BIN
[ "\$(id -u)" = 0 ] || exec "\$p" "\$@"
# at a terminal the program gets one of its own (what it is asked for still works); a pipe or a file is passed as it is, and
# the program then runs in a session of its own, so that it never shares the terminal of the root shell
tty=""
if [ -t 0 ] && [ -t 1 ] && [ -t 2 ]; then tty=1; fi
has() { command -v "\$1" >/dev/null && "\$1" --help 2>&1 | grep -q -e "\$2"; }
# as a child, never with exec: a script started at a prompt leads its process group, and for a leader setsid forks and does not
# wait. The keys of the terminal (Ctrl-C) do not reach the other session, so a signal to this script is passed on to it.
run() {
  command -v setsid >/dev/null || exec "\$@"
  pid=""
  trap '[ -z "\$pid" ] || kill -TERM "-\$pid" 2>/dev/null || kill -TERM "\$pid" 2>/dev/null' INT TERM HUP QUIT
  exec 3<&0
  setsid "\$@" <&3 3<&- &
  pid=\$!; exec 3<&-
  wait "\$pid"; rc=\$?
  while kill -0 "\$pid" 2>/dev/null; do wait "\$pid"; rc=\$?; done
  exit "\$rc"
}
if command -v runuser >/dev/null; then
  if [ -n "\$tty" ] && has runuser --pty; then exec runuser --pty -u $SERVICE_USER -- "\$p" "\$@"; fi
  run runuser -u $SERVICE_USER -- "\$p" "\$@"
fi
c="exec \$p"
for a in "\$@"; do c="\$c '\$(printf '%s' "\$a" | sed "s/'/'\\\\\\\\''/g")'"; done
if [ -n "\$tty" ] && has su --pty; then exec su --pty -s /bin/sh $SERVICE_USER -c "\$c"; fi
run su -s /bin/sh $SERVICE_USER -c "\$c"
COMMAND_EOF
}

start_script() {  # for --no-service: the settings file is KEY=value lines, not shell code, so a value with $ & ; or a space stays whole
cat <<'START_EOF'
#!/bin/sh
# Written by packaging/install.sh: denis-with-settings SETTINGS-FILE PROGRAM [ARGUMENT...]
# Sets the DENIS_... lines of the file the way systemd reads an EnvironmentFile (nothing in it runs), then becomes the program.
[ $# -ge 2 ] || { echo "usage: denis-with-settings SETTINGS-FILE PROGRAM [ARGUMENT...]" >&2; exit 2; }
[ -r "$1" ] || { echo "denis-with-settings: cannot read $1 (run it as the service user)" >&2; exit 1; }
while IFS= read -r line || [ -n "$line" ]; do
	case "$line" in DENIS_*=*) ;; *) continue ;; esac
	key=${line%%=*}
	val=${line#*=}
	case "$key" in *[!A-Za-z0-9_]*) continue ;; esac
	case "$val" in \"*\") val=${val#\"}; val=${val%\"} ;; esac
	export "$key=$val"
done < "$1"
shift
exec "$@"
START_EOF
}

system_folder() {  # the folder with storage.json and secrets.key: DENIS_DATA_DIR of the settings file, as the service gets it, or $DATA
  local v
  v=$(env_value DENIS_DATA_DIR)
  while [ "$v" != / ] && [ "$v" != "${v%/}" ]; do v="${v%/}"; done
  echo "${v:-$DATA}"
}

data_dir_shown() {  # what a shown command needs beside --db, so that it works on the folder the service uses
  local a; a=$(system_folder)
  [ "$a" = "$DATA" ] || printf ' --data-dir %q' "$a"
}

data_folder() {  # where the data is: $DATA, or the folder on another disk that `denis storage move` moved it to (4.10.0)
  local d
  # a program before 4.10.0 has no `storage` command and its data is in $DATA
  d="$(as_user "$CURRENT_BIN" storage status --db "$DATA/denis.db" --data-dir "$(system_folder)" 2>/dev/null | sed -n 's|^data  *\(/.*\)$|\1|p' | LC_ALL=C tr -d '[:cntrl:]' || true)"
  echo "${d:-$DATA}"
}

# --- another disk (--storage). The folder is typed by a person and handled as root: every folder on the way must be
# root's alone, so nobody can exchange one between the check and its use, and no link is followed.

storage_stat() { stat -c "$1" "$2"; }         # (functions of their own: the tests answer for another system)
storage_mounts() { cat /proc/self/mountinfo; }

storage_mount_of() {  # the mount that holds path $1: its file system, "ro" or "rw", its folder (one per line)
  storage_mounts | P="$1" LC_ALL=C awk '
    { m = $5; gsub(/\\040/, " ", m)
      if (m != "/" && ENVIRON["P"] != m && index(ENVIRON["P"], m "/") != 1) next
      if (length(m) < length(best)) next   # of two on the same folder the later one is on top
      for (i = 7; i <= NF && $i != "-"; i++);
      best = m; type = $(i + 1)
      rw = ($6 ~ /(^|,)ro(,|$)/ || $(i + 3) ~ /(^|,)ro(,|$)/) ? "ro" : "rw" }
    END { print type; print rw; print best }'
}

storage_root_only() {  # folder $1 is there, is no link, only root can change it, and the service user can pass through
  local facts mode
  [ -L "$1" ] && die "--storage: $1 is a link. Give the real folder."
  [ -d "$1" ] || die "--storage: there is no folder $1. Mount the disk first; only the last folder of the path is made for you."
  facts=$(storage_stat '%u %a' "$1") || die "--storage: $1 cannot be read"
  mode=$((8#${facts#* }))
  { [ "${facts% *}" = 0 ] && [ $((mode & 8#022)) = 0 ]; } \
    || die "--storage: $1 can be changed by other users than root. Every folder above the one for DENIS must belong to root and be writable by root only (chown root:root, chmod 755)."
  [ $((mode & 8#001)) != 0 ] || die "--storage: the user \"$SERVICE_USER\" cannot pass through $1 (chmod 755)"
}

storage_check() {  # may folder $1 become DENIS's? Sets STORAGE_DIR and STORAGE_MNT; changes nothing
  local p="$1" up="" rest facts fs rw a dev
  plain_value "$p" || die "--storage: the path has a control character in it"
  case "$p" in /*) ;; *) die "--storage needs the full path of a folder, for example /mnt/disk2/denis" ;; esac
  p="${p%/}"
  case "$p/" in *//*|*/./*|*/../*) die "--storage: write the path in its plain form, without //, . or .." ;; esac
  case "$p" in *[\"\'\\%\$\`]*) die "--storage: quotes, \\, %, \$ and \` are not possible in the path (a space is)" ;; esac
  # the disk rule below keeps out what is on the system disk; these can be disks of their own, and the service has its
  # own or no view of /home, /root, /run/user and /tmp
  case "$p/" in
    /|/bin/*|/boot/*|/dev/*|/etc/*|/home/*|/lib/*|/lib32/*|/lib64/*|/proc/*|/root/*|/run/*|/sbin/*|/sys/*|/tmp/*|/usr/*|/var/lib/*|/var/log/*|/var/tmp/*)
      die "--storage: ${p:-/} is a folder of the system or one the service cannot use. Mount the disk under /mnt, /srv or /media." ;;
  esac
  storage_root_only /
  rest="${p#/}"
  while [ "$rest" != "${rest#*/}" ]; do
    up="$up/${rest%%/*}"; rest="${rest#*/}"
    storage_root_only "$up"
  done
  { IFS= read -r fs; IFS= read -r rw; IFS= read -r STORAGE_MNT; } <<< "$(storage_mount_of "$p")"
  if [ "$p" = "$STORAGE_MNT" ]; then storage_root_only "$p"; p="$p/denis"; fi   # the disk itself stays root's
  [ "${STORAGE_MNT:-/}" != / ] || die "--storage: no other disk is mounted at $p, it is on the system disk. Mount the disk first (/etc/fstab); this script mounts nothing."
  dev=$(storage_stat %d "$STORAGE_MNT") || die "--storage: $STORAGE_MNT cannot be read"
  a="$DATA"; while [ ! -e "$a" ]; do a=$(dirname "$a"); done
  if [ "$dev" = "$(storage_stat %d /)" ] || [ "$dev" = "$(storage_stat %d "$a")" ]; then
    die "--storage: $p is on the same file system as the system or $DATA; it must be another disk"
  fi
  case " $STORAGE_FS " in
    *" $fs "*) ;;
    *) die "--storage: the file system of $STORAGE_MNT is \"$fs\". DENIS needs one of this computer with owners and access rights: $STORAGE_FS. No network drive, no FAT or NTFS." ;;
  esac
  [ "$rw" = rw ] || die "--storage: $STORAGE_MNT is mounted read-only"
  [ "$(printf '%s' "$p" | wc -c)" -le 255 ] || die "--storage: the path is too long"
  [ -L "$p" ] && die "--storage: $p is a link. Give the real folder."
  if [ -e "$p" ]; then
    [ -d "$p" ] || die "--storage: $p is not a folder"
    [ ! -e "$p/denis-storage.json" ] || die "--storage: $p is a folder DENIS made itself; name the one above it"
    facts=$(storage_stat %u "$p") || die "--storage: $p cannot be read"
    if [ "$facts" != "$(id -u "$SERVICE_USER" 2>/dev/null || echo none)" ]; then
      { [ "$facts" = 0 ] && [ -z "$(ls -A "$p")" ]; } || die "--storage: $p is in use: it belongs to another user, or it is root's and not empty. Name a new folder."
    fi
  fi
  STORAGE_DIR="$p"
}

storage_prepare() {  # make the checked folder the service user's, and let the service write there
  if [ ! -d "$STORAGE_DIR" ]; then mkdir -m 700 "$STORAGE_DIR" || die "--storage: $STORAGE_DIR could not be made"; fi
  { chown "$SERVICE_USER:$SERVICE_USER" "$STORAGE_DIR" && chmod 700 "$STORAGE_DIR"; } || die "--storage: $STORAGE_DIR could not be given to the user \"$SERVICE_USER\""
  say "The folder $STORAGE_DIR is ready for DENIS (user \"$SERVICE_USER\", mode 700)"
  if [ "$INIT" = systemd ]; then storage_dropin; fi
  P="$STORAGE_MNT" awk '{ m = $2; gsub(/\\040/, " ", m) } $1 !~ /^#/ && m == ENVIRON["P"] { f = 1 } END { exit !f }' "$ROOT/etc/fstab" 2>/dev/null \
    || warn "$STORAGE_MNT is not in /etc/fstab: unless something else mounts it, the disk is not there after a restart of the computer. Add it by UUID, with the option nofail."
}

storage_dropin() {  # add the folder to the drop-in; what is in it already (another disk) stays
  # "-": a missing folder does not stop the service. Wants, not RequiresMountsFor: the service waits for the disk, but a
  # lost disk of the backups must not keep DENIS from starting, and without its data DENIS itself refuses and says why.
  local f="$ROOT$STORAGE_DROPIN" line unit
  line="ReadWritePaths=\"-$STORAGE_DIR\""
  if [ -f "$f" ] && grep -Fxq -- "$line" "$f"; then return 0; fi
  unit=$(systemd-escape -p --suffix=mount "$STORAGE_MNT") || die "--storage: systemd-escape failed"
  mkdir -p "$(dirname "$f")"
  {
    if [ -f "$f" ]; then cat "$f"
    else echo "# Written by install.sh --storage: folders on other disks the DENIS service may write to."; fi
    printf '\n[Unit]\nWants=%s\nAfter=%s\n[Service]\n%s\n' "$unit" "$unit" "$line"
  } > "$f.new"
  chmod 644 "$f.new"
  mv -f "$f.new" "$f"
  say "The service may write there ($STORAGE_DROPIN)"
}

storage_next() {  # what a person runs to use the folder
  local d as sys
  d=$(printf '%q' "$STORAGE_DIR"); sys=$(data_dir_shown)
  as="sudo -u $SERVICE_USER"; command -v sudo >/dev/null || as="runuser -u $SERVICE_USER --"
  if ! command -v sudo >/dev/null && ! command -v runuser >/dev/null; then as="doas -u $SERVICE_USER"; fi
  echo "    Nothing is stored there yet. Experimental, see \"Keeping the data on another disk\" in docs/operations.md:"
  echo "      new backups there:   $as $LINK storage backups --to $d --db $DATA/denis.db$sys"
  echo "      the data there:      stop DENIS, then  $as $LINK storage move --to $d --db $DATA/denis.db$sys  and start DENIS"
}

installed_has_storage() {  # is a DENIS with "denis storage" installed here?
  local v
  [ -x "$BIN" ] || return 1
  if [ "$(id -u)" = 0 ]; then
    id "$SERVICE_USER" >/dev/null 2>&1 || return 1
    v=$(as_user "$BIN" --version 2>/dev/null || true)
  else v=$("$BIN" --version 2>/dev/null || true); fi
  v=$(printf '%s\n' "$v" | sed -n 's/^denis \([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p')
  [ -n "$v" ] && ! ver_lt "$v" "$STORAGE_MIN_VERSION"
}

storage_places() {  # DENIS's folders on other disks, one per line, from `denis storage status`; fails when it cannot tell
  local out sys
  sys=$(system_folder)
  [ -e "$sys/storage.json" ] || return 0
  out=$(as_user "$CURRENT_BIN" storage status --db "$DATA/denis.db" --data-dir "$(system_folder)" 2>/dev/null | LC_ALL=C tr -d '\000-\010\013-\037\177' || true)
  [ -n "$out" ] || return 1
  printf '%s\n' "$out" | sed -n -e 's|^data  *\(/.*\)$|\1|p' -e 's|^backups  *\(/.*\)$|\1|p' -e 's|^older backups  *\(/.*\)$|\1|p' \
      -e 's|^old copy  *\(/.*\) of [0-9][^/]* (not in use)$|\1|p' -e 's|^left behind  *\(/.*\) (not in use)$|\1|p' \
    | D="$sys/" awk 'index($0, ENVIRON["D"]) != 1 && !seen[$0]++ && !(top != "" && index($0, top "/") == 1) { print; if (top == "") top = $0 }'
  case "$out" in *"
problem "*) return 1 ;; esac
}

storage_deletable() {  # is $1 a folder DENIS made, of this installation, and there? The names come from a file of the service user:
  # everything here and the deletion itself run as that user, who can delete nothing that is not DENIS's
  local id
  case "${1##*/}" in
    denis-data.partial-*) as_user test -d "$1"; return ;;   # a copy that was never finished has no marker
    denis-data|denis-data.*|denis-backups) ;;
    *) return 1 ;;
  esac
  id=$(as_user cat "$(system_folder)/storage.json" 2>/dev/null | sed -n 's/.*"installation" *: *"\([A-Za-z0-9_-][A-Za-z0-9_-]*\)".*/\1/p' | head -n 1)
  [ -n "$id" ] && as_user test ! -L "$1" && as_user grep -qF "\"$id\"" "$1/denis-storage.json" 2>/dev/null
}

storage_uninstall_check() {  # before anything is removed: sets PLACES and SYSTEM_KEPT; with --purge-storage every place must be deletable
  local p sure=1
  SYSTEM_KEPT=$(system_folder)   # a folder the person chose: --purge does not delete it
  case "$SYSTEM_KEPT/" in "$DATA"/*) SYSTEM_KEPT="" ;; esac
  [ -z "$SYSTEM_KEPT" ] || [ -d "$SYSTEM_KEPT" ] || SYSTEM_KEPT=""
  PLACES=$(storage_places) || sure=0
  [ "$PURGE_STORAGE" = 1 ] || { [ "$sure" = 1 ] || warn "DENIS keeps files on another disk and could not name all of them now (is the disk mounted?). They are not touched."; return 0; }
  [ "$sure" = 1 ] || die "--purge-storage: DENIS cannot say now where all its files are (sudo -u $SERVICE_USER $LINK storage status --db $DATA/denis.db$(data_dir_shown)). Mount the disk, or leave out --purge-storage. Nothing was removed."
  while IFS= read -r p; do
    [ -z "$p" ] || storage_deletable "$p" || die "--purge-storage: $p is not there, or is not a folder of this DENIS. Mount its disk, or leave out --purge-storage. Nothing was removed."
  done <<< "$PLACES"
}

storage_purge() {  # delete the PLACES that were checked, then the folders this script made for them if they are empty now
  local p
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    say "Deleting $p"
    as_user rm -rf "$p" || warn "$p could not be deleted completely"
  done <<< "$PLACES"
  [ -f "$ROOT$STORAGE_DROPIN" ] || return 0
  while IFS= read -r p; do   # (root's own file; an empty folder only)
    [ -z "$p" ] || rmdir "$p" 2>/dev/null || true
  done <<< "$(sed -n 's|^ReadWritePaths="-\(/.*\)"$|\1|p' "$ROOT$STORAGE_DROPIN")"
}

installed_is_postgres() {  # is the DENIS already here the PostgreSQL build (or set up for a database URL)?
  local b f
  # what this installer wrote with --postgres (root-owned)
  [ -f "${ROOT:-}$FLAVOUR_FILE" ] && grep -qx 'postgresql' "${ROOT:-}$FLAVOUR_FILE" && return 0
  # a database address in the settings file or in the service (unit, drop-ins, init script, conf.d)
  [ -f "${ROOT:-}$ENVFILE" ] && grep -Eq '^[[:space:]]*(export[[:space:]]+)?DENIS_DATABASE_URL=' "${ROOT:-}$ENVFILE" && return 0
  while IFS= read -r f; do
    [ -n "$f" ] && names_database_url "$f" && return 0
  done <<< "$(svc_files)"
  if [ -z "${ROOT:-}" ] && command -v systemctl >/dev/null; then
    systemctl cat denis 2>/dev/null | names_database_url - && return 0
  fi
  # the program's own answer. The program folder belongs to the service user, so as root it is run only as that user
  # (never as root); without that user nothing is run.
  for b in "${ROOT:-}$BIN" "${ROOT:-}$LINK"; do
    [ -x "$b" ] || continue
    if [ "$(id -u)" = 0 ]; then
      id "$SERVICE_USER" >/dev/null 2>&1 || continue
      as_user "$b" --version 2>/dev/null | grep -qF "(postgresql)" && return 0
    else
      "$b" --version 2>/dev/null | grep -qF "(postgresql)" && return 0
    fi
  done
  return 1
}

installed_version() {  # the version of the DENIS that is here (x.y.z, by its own answer), or nothing
  local b v
  for b in "${ROOT:-}$BIN" "${ROOT:-}$LINK"; do
    [ -x "$b" ] || continue
    if [ "$(id -u)" = 0 ]; then
      id "$SERVICE_USER" >/dev/null 2>&1 || continue
      v=$(as_user "$b" --version 2>/dev/null || true)
    else v=$("$b" --version 2>/dev/null || true); fi
    v=$(printf '%s\n' "$v" | sed -n 's/^denis \([0-9]\{1,6\}\.[0-9]\{1,6\}\.[0-9]\{1,6\}\).*/\1/p' | head -n 1)
    [ -z "$v" ] || { echo "$v"; return 0; }
  done
}

unit_has_database_url() {  # the files this installer rewrites (the unit, the OpenRC script) name a database address
  [ -f "${ROOT:-}$UNIT" ] && names_database_url "${ROOT:-}$UNIT" && return 0
  [ -f "${ROOT:-}$OPENRC_INIT" ] && names_database_url "${ROOT:-}$OPENRC_INIT" && return 0
  return 1
}

own_service_options() {  # what an administrator changed in the start command of the service file this installer rewrites
  # printed is the command as it stands there, nothing when it is one DENIS ships or has shipped
  local line
  if [ -f "${ROOT:-}$UNIT" ]; then
    line=$(sed -e ':a' -e '/\\$/{N;s/\\\n */ /;ta' -e '}' "${ROOT:-}$UNIT" | sed -n 's/^ExecStart=[[:space:]]*//p' | tail -n 1 | tr -s '[:space:]' ' ' | sed 's/ $//')
    case "$line" in
      "" | "$BIN run --db $DATA/denis.db" | "$LINK run --db $DATA/denis.db" | "$LINK run --db $DATA/denis.db --listen 127.0.0.1:8080") ;;
      *) printf '%s\n' "$line" ;;
    esac
  elif [ -f "${ROOT:-}$OPENRC_INIT" ]; then
    line=$(sed -n 's/^command_args=//p' "${ROOT:-}$OPENRC_INIT" | tail -n 1 | tr -d "\"'" | tr -s '[:space:]' ' ' | sed 's/ $//')
    case "$line" in
      "" | "run --db $DATA/denis.db") ;;
      *) printf '%s\n' "$line" ;;
    esac
  fi
}

restart_hint() {  # how to restart service $1 after editing its settings
  case "$INIT" in
    systemd) echo "sudo systemctl restart $1" ;;
    openrc) echo "rc-service $1 restart" ;;
    *) echo "restart the program" ;;
  esac
}

master_present() {  # is this machine already running the master (service "denis")?
  [ -f "$ROOT$UNIT" ] && return 0
  [ -f "$ROOT$OPENRC_INIT" ] && return 0
  [ -z "$ROOT" ] && command -v systemctl >/dev/null && systemctl list-unit-files denis.service 2>/dev/null | grep -q '^denis\.service' && return 0
  return 1
}

agent_present() {  # is the remote agent (service "denis-agent") installed here?
  [ -f "$ROOT$AGENT_UNIT" ] || [ -f "$ROOT$OPENRC_AGENT_INIT" ]
}

agent_read_token() {  # the token without putting it on a command line, where other users see it in ps (review D-8):
  # from --token-file, from DENIS_AGENT_TOKEN in the environment, or typed at the terminal (not echoed)
  if [ -z "$AGENT_TOKEN" ] && [ -n "$TOKEN_FILE" ]; then
    [ -r "$TOKEN_FILE" ] || die "--token-file $TOKEN_FILE cannot be read"
    IFS= read -r AGENT_TOKEN < "$TOKEN_FILE" || true
    AGENT_TOKEN="${AGENT_TOKEN%$'\r'}"
  fi
  if [ -z "$AGENT_TOKEN" ] && [ -n "${DENIS_AGENT_TOKEN:-}" ]; then AGENT_TOKEN="$DENIS_AGENT_TOKEN"; fi
  # standard input may carry the CA (--master-ca-pem -), so the question goes to the terminal itself
  if [ -z "$AGENT_TOKEN" ] && [ -n "$MASTER_URL" ] && [ "$TOKEN_PROMPT" = 1 ] && { : < /dev/tty; } 2>/dev/null; then
    printf 'Paste the agent token (dat_..., it is not shown) and press Enter: ' > /dev/tty
    IFS= read -rs AGENT_TOKEN < /dev/tty || true
    printf '\n' > /dev/tty
  fi
  return 0
}

agent_read_enroll() {  # the one-time enrolment code: --enroll, --enroll-file or DENIS_ENROLL_CODE; checks only its form
  if [ -z "$ENROLL_CODE" ] && [ -n "$ENROLL_FILE" ]; then
    [ -r "$ENROLL_FILE" ] || die "--enroll-file $ENROLL_FILE cannot be read"
    IFS= read -r ENROLL_CODE < "$ENROLL_FILE" || true
    ENROLL_CODE="${ENROLL_CODE%$'\r'}"
  fi
  if [ -z "$ENROLL_CODE" ] && [ -n "${DENIS_ENROLL_CODE:-}" ]; then ENROLL_CODE="$DENIS_ENROLL_CODE"; fi
  if [ -n "$ENROLL_CODE" ]; then
    { [ "${#ENROLL_CODE}" -ge 25 ] && [ "${#ENROLL_CODE}" -le 8000 ] && printf '%s' "$ENROLL_CODE" | grep -Eq '^dme1\.[A-Za-z0-9_-]+$'; } || die "--enroll: that is not an enrolment code (it starts with dme1. and has no spaces)"
  fi
  return 0
}

plain_value() {  # no control character at all (a newline would let a second line of the settings file in; grep -x checks per line)
  [ "$(printf '%s' "$1" | LC_ALL=C tr -d '[:cntrl:]')" = "$1" ]
}

agent_validate_enrolled() {  # what the enrolment gave is written into a settings file: it must be exactly what it should be,
  # whatever the program (or whoever is in the way) answered. The same strictness as for --master, --token and --id.
  plain_value "$MASTER_URL" && plain_value "$AGENT_TOKEN" && plain_value "$AGENT_ID" || die "the enrolment gave a value with a control character in it"
  printf '%s' "$MASTER_URL" | grep -Eq '^https?://[][A-Za-z0-9._:-]+$' || die "the enrolment gave a master address that is not valid"
  case "$MASTER_URL" in
    http://*) [ "$ALLOW_HTTP" = 1 ] || die "the enrolment gave a plain http address: add --allow-plain-http on a network you trust, or make the code with the https address" ;;
  esac
  printf '%s' "$AGENT_TOKEN" | grep -Eq '^dat_[A-Za-z0-9_-]{16,}$' || die "the enrolment gave a token that is not valid"
  [ "${#AGENT_TOKEN}" -le 512 ] || die "the enrolment gave a token that is far too long"
  printf '%s' "$AGENT_ID" | grep -Eq '^[A-Za-z0-9._-]{1,64}$' || die "the enrolment gave an agent id that is not valid"
  if [ -n "$CA_PEM" ]; then
    [ "${#CA_PEM}" -le 100000 ] || die "the enrolment gave a CA text that is far too long"
    case "$CA_PEM" in *"PRIVATE KEY"*) die "the enrolment gave a private key instead of a certificate" ;; esac
    case "$CA_PEM" in *"-----BEGIN CERTIFICATE-----"*"-----END CERTIFICATE-----"*) ;; *) die "the enrolment gave no certificate where one was expected" ;; esac
  fi
}

agent_enroll() {  # agent_enroll [PROGRAM]: exchange the one-time code for this agent's own token, with the program just verified;
  # the result goes through a private folder of the service user, never through a command line or the screen. The program's
  # folder belongs to that user, so the program is run, and what it wrote is read, as that user and not as root
  local d out
  d=$(as_user mktemp -d /tmp/denis-enroll.XXXXXX) || die "cannot make a temporary folder"
  out="$d/out"
  say "Enrolling with the master"
  if ! DENIS_ENROLL_CODE="$ENROLL_CODE" as_user "${1:-${ROOT:-}$BIN}" agent-enroll --out "$out" ${AGENT_ID:+--id "$AGENT_ID"} ${AGENT_NAME:+--name "$AGENT_NAME"} ${ALLOW_HTTP:+$([ "$ALLOW_HTTP" = 1 ] && echo --allow-plain-http)}; then
    as_user rm -rf "$d"
    die "the enrolment did not work (the lines above say why). Make a new code on the master: Sites -> Add agent -> One-line enrolment."
  fi
  MASTER_URL=$(as_user sed -n 1p "$out/master") || true
  AGENT_TOKEN=$(as_user sed -n 1p "$out/token") || true
  AGENT_ID=$(as_user sed -n 1p "$out/id") || true
  if as_user test -f "$out/ca.pem"; then CA_PEM=$(as_user cat "$out/ca.pem") || true; fi
  as_user rm -rf "$d"
  ENROLL_CODE=""
  [ -n "$MASTER_URL" ] && [ -n "$AGENT_TOKEN" ] && [ -n "$AGENT_ID" ] || die "the enrolment gave no usable answer"
  agent_validate_enrolled
}

agent_check_args() {  # validate everything given on the command line (and the CA text); changes nothing
  agent_read_token
  agent_read_enroll
  if [ -n "$ENROLL_CODE" ]; then
    [ -z "$MASTER_URL$AGENT_TOKEN$TOKEN_FILE$CA_SRC" ] || die "--enroll brings the master's address, the token and its certificate: do not give --master, --token, --token-file or --master-ca-pem as well"
  fi
  if [ "${#NAMES[@]}" -gt 1 ]; then die "--name was given more than once"; fi
  [ "${#NAMES[@]}" -eq 1 ] && AGENT_NAME="${NAMES[0]}"
  if [ -z "$ENROLL_CODE" ] && [ -z "$MASTER_URL" ] && [ -z "$AGENT_TOKEN" ] && [ -f "$ROOT$AGENT_ENVFILE" ]; then
    # an update: the settings already on this machine stay as they are
    if [ -n "$AGENT_ID$AGENT_NAME$AGENT_SITE$CA_SRC" ] || [ "$AGENT_FLOWS" = 1 ]; then
      die "$AGENT_ENVFILE already exists. To change the agent's settings give --master and --token again (a new token from Sites -> Add agent), or edit the file and run: $(restart_hint denis-agent)"
    fi
    AGENT_KEEP_ENV=1
    return 0
  fi
  [ -n "$ENROLL_CODE" ] || [ -n "$MASTER_URL" ] || die "--agent needs --master URL: the master's agent address, for example https://192.168.1.10:8081 (Sites -> Add agent shows the whole command)"
  [ -n "$ENROLL_CODE" ] || [ -n "$AGENT_TOKEN" ] || die "--agent needs the agent token (dat_...): type it when asked, or give --token-file FILE or DENIS_AGENT_TOKEN. Issue one on the master (Sites -> Add agent, or: denis agent-token issue --id ID)"
  [ -n "$ENROLL_CODE" ] || [ -n "$AGENT_ID" ] || die "--agent needs --id: a short name for this agent, for example branch-1"
  plain_value "$MASTER_URL" && plain_value "$AGENT_TOKEN" && plain_value "$AGENT_ID" || [ -n "$ENROLL_CODE" ] || die "--master, --token and --id must not contain a control character (a newline would add a line to the settings file)"
  MASTER_URL="${MASTER_URL%/}"
  [ -n "$ENROLL_CODE" ] || printf '%s' "$MASTER_URL" | grep -Eq '^https?://[][A-Za-z0-9._:-]+$' || die "--master must look like https://host:8081 (no path, no spaces)"
  case "$MASTER_URL" in
    http://*) [ "$ALLOW_HTTP" = 1 ] || die "--master $MASTER_URL is plain http: the token and the inventory would cross the network unencrypted. Use the https:// address, or add --allow-plain-http on a network you trust (a VPN or tunnel)." ;;
  esac
  [ -n "$ENROLL_CODE" ] || printf '%s' "$AGENT_TOKEN" | grep -Eq '^dat_[A-Za-z0-9_-]{16,}$' || die "--token is not an agent token (it starts with dat_ and has no spaces)"
  { [ -n "$ENROLL_CODE" ] && [ -z "$AGENT_ID" ]; } || printf '%s' "$AGENT_ID" | grep -Eq '^[A-Za-z0-9._-]{1,64}$' || die "--id may use letters, digits, dot, underscore and dash only (up to 64)"
  local label v
  for label in AGENT_NAME AGENT_SITE; do
    v="${!label}"
    [ "${#v}" -le 100 ] || die "--${label#AGENT_} is longer than 100 characters"
    case "$v" in *'"'*|*'\'*) die "--$(printf '%s' "${label#AGENT_}" | tr 'A-Z' 'a-z') must not contain double quotes or backslashes" ;; esac
    case "$v" in *$'\n'*|*$'\r'*|*$'\t'*) die "--$(printf '%s' "${label#AGENT_}" | tr 'A-Z' 'a-z') has a control character in it" ;; esac
    if [ "$(printf '%s' "$v" | LC_ALL=C tr -d '[:cntrl:]')" != "$v" ]; then die "--$(printf '%s' "${label#AGENT_}" | tr 'A-Z' 'a-z') has a control character in it"; fi
  done
  if [ -n "$CA_SRC" ]; then
    if [ "$CA_SRC" = "-" ]; then CA_PEM=$(cat)
    else [ -r "$CA_SRC" ] || die "cannot read the CA file $CA_SRC"; CA_PEM=$(cat "$CA_SRC"); fi
    [ "${#CA_PEM}" -le 100000 ] || die "the CA text is far too long to be a certificate"
    case "$CA_PEM" in *"PRIVATE KEY"*) die "that is a private key, not a certificate. Use Settings -> HTTPS certificate -> Copy for --master-ca-pem on the master." ;; esac
    case "$CA_PEM" in *"-----BEGIN CERTIFICATE-----"*"-----END CERTIFICATE-----"*) ;; *) die "--master-ca-pem: no PEM certificate found (it should start with -----BEGIN CERTIFICATE-----)" ;; esac
    if command -v openssl >/dev/null && ! printf '%s\n' "$CA_PEM" | openssl x509 -noout >/dev/null 2>&1; then
      die "--master-ca-pem: openssl cannot read that certificate; copy it again from the master"
    fi
  elif [ -z "$ENROLL_CODE" ] && [ "${MASTER_URL#https://}" != "$MASTER_URL" ]; then
    warn "no --master-ca-pem: the master's certificate must be one that this machine already trusts (a public one). A master that made its own certificate needs it: Settings -> HTTPS certificate -> Copy for --master-ca-pem."
  fi
}

openrc_caps() {  # an OpenRC older than 0.45 cannot hand capabilities to the process: the file has them instead (OPENRC_CAPS=0)
  if [ "${OPENRC_CAPS:-1}" = 1 ]; then cat; else sed '/^capabilities=/d'; fi
}

write_log_rotation() {  # OpenRC only (with systemd the journal does this): both services add to a file in $LOGDIR
  mkdir -p "$ROOT$(dirname "$LOGROTATE")"
  cat > "$ROOT$LOGROTATE" <<LOGROTATE_EOF
# Written by packaging/install.sh. The services keep the files open, so they are copied and emptied in place.
$LOGDIR/*.log {
	su $SERVICE_USER $SERVICE_USER
	weekly
	maxsize 50M
	rotate 4
	compress
	missingok
	notifempty
	copytruncate
}
LOGROTATE_EOF
  chmod 644 "$ROOT$LOGROTATE"
  command -v logrotate >/dev/null || echo "    The log files in $LOGDIR grow without a limit until logrotate is installed (apk add logrotate); its settings for them are in $LOGROTATE"
}

write_agent_files() {  # $1 = "keep" leaves an existing agent.env alone; the service file follows $INIT
  mkdir -p "$ROOT/etc/denis"
  if [ "${1:-}" != keep ]; then
    if [ -n "$CA_PEM" ]; then
      printf '%s\n' "$CA_PEM" > "$ROOT$AGENT_CA"
      chmod 644 "$ROOT$AGENT_CA"
    fi
    if [ -f "$ROOT$AGENT_ENVFILE" ]; then
      install -m 600 "$ROOT$AGENT_ENVFILE" "$ROOT$AGENT_ENVFILE.previous"
    fi
    # created private first, filled afterwards: the token is never world-readable. Then a rename: a full disk leaves the old file
    install -m 600 /dev/null "$ROOT$AGENT_ENVFILE.new"
    {
      echo "# Settings for the DENIS remote agent. After editing:  $(restart_hint denis-agent)"
      echo "# Written by install.sh --agent. The token is a secret: keep this file readable by root only."
      echo "DENIS_MASTER=$MASTER_URL"
      echo "DENIS_AGENT_TOKEN=$AGENT_TOKEN"
      echo "DENIS_AGENT_ID=$AGENT_ID"
      [ -z "$AGENT_NAME" ] || echo "DENIS_AGENT_NAME=\"$AGENT_NAME\""
      [ -z "$AGENT_SITE" ] || echo "DENIS_AGENT_SITE=\"$AGENT_SITE\""
      [ "$AGENT_FLOWS" = 0 ] || echo "DENIS_FLOWS=true"
      [ -z "$CA_PEM" ] || echo "DENIS_MASTER_CA=$AGENT_CA"
      [ "$ALLOW_HTTP" = 0 ] || echo "DENIS_ALLOW_PLAIN_HTTP=true"
    } > "$ROOT$AGENT_ENVFILE.new"
    mv -f "$ROOT$AGENT_ENVFILE.new" "$ROOT$AGENT_ENVFILE"
  fi
  case "$INIT" in
    systemd)
      mkdir -p "$ROOT$(dirname "$AGENT_UNIT")"
      agent_unit > "$ROOT$AGENT_UNIT.new"
      chmod 644 "$ROOT$AGENT_UNIT.new"
      mv -f "$ROOT$AGENT_UNIT.new" "$ROOT$AGENT_UNIT" ;;
    openrc)
      mkdir -p "$ROOT$(dirname "$OPENRC_AGENT_INIT")"
      openrc_agent_script | openrc_caps > "$ROOT$OPENRC_AGENT_INIT.new"
      chmod 755 "$ROOT$OPENRC_AGENT_INIT.new"
      mv -f "$ROOT$OPENRC_AGENT_INIT.new" "$ROOT$OPENRC_AGENT_INIT" ;;
  esac
}

write_host_helper_files() {  # $1 = the program just verified. Its root-owned copy and the two units, switched OFF
  local dir="$ROOT$HELPER_DIR" new
  [ -L "$dir" ] && die "$HELPER_DIR is a symbolic link; the host helper's folder must be a plain folder owned by root"
  mkdir -p "$dir"
  chmod 755 "$dir"
  new="$dir/.denis-host-helper.new"
  rm -f "$new"
  install -m 755 "$1" "$new"
  if [ -z "$ROOT" ]; then chown root:root "$dir" "$new"; fi
  mv -f "$new" "$ROOT$HELPER_BIN"   # a rename: a running helper keeps its old copy until it is restarted
  mkdir -p "$ROOT$(dirname "$HELPER_SOCKET_UNIT")"
  helper_socket_unit > "$ROOT$HELPER_SOCKET_UNIT"
  helper_service_unit > "$ROOT$HELPER_SERVICE_UNIT"
  helper_revert_unit > "$ROOT$HELPER_REVERT_UNIT"
  chmod 644 "$ROOT$HELPER_SOCKET_UNIT" "$ROOT$HELPER_SERVICE_UNIT" "$ROOT$HELPER_REVERT_UNIT"
}

host_helper_no_pending() {  # a change of the management address still waits: take its way back first, or refuse (the new
  # address would otherwise stay for good once the program its timers run is gone)
  pending="$ROOT$HELPER_STATE/address/pending.json"
  [ -e "$pending" ] || return 0
  if [ -z "$ROOT" ] && [ -x "$HELPER_BIN" ]; then
    say "A change of the management address still waits for its confirmation: putting the old address back first"
    "$HELPER_BIN" host-helper revert-network >/dev/null 2>&1 || true
  fi
  [ -e "$pending" ] || return 0
  die "A change of the management address still waits for its confirmation and could not be taken back. Keep it or go back in DENIS (Settings, System, Management address), or run: sudo $HELPER_BIN host-helper revert-network. Then uninstall again. Nothing was removed."
}

host_helper_busy() {  # is a job of the host helper under way (accepted, running, or an address change waiting for its
  # confirmation)? A restart of the helper then would end the job "interrupted" and take a waiting change back (R14-2 M1)
  jobs="$ROOT$HELPER_STATE/jobs"
  [ -d "$jobs" ] || return 1
  grep -lsE '"state":"(accepted|running|waiting_confirmation)"' "$jobs"/*.json >/dev/null 2>&1
}

remove_host_helper() {  # switch the host helper off and delete its units and its copy of the program; $1 = purge: its state too
  if [ -z "$ROOT" ] && command -v systemctl >/dev/null && [ -d /run/systemd/system ]; then
    systemctl disable --now denis-host-helper.socket denis-host-helper.service >/dev/null 2>&1 || true
    systemctl disable denis-host-helper-revert.service >/dev/null 2>&1 || true
  fi
  rm -f "$ROOT$HELPER_SOCKET_UNIT" "$ROOT$HELPER_SERVICE_UNIT" "$ROOT$HELPER_REVERT_UNIT"
  rm -rf "$ROOT$HELPER_DIR"
  if [ "${1:-}" = purge ]; then rm -rf "$ROOT$HELPER_STATE"; rm -f "$ROOT$HELPER_ETC/allow-shutdown"; rmdir "$ROOT$HELPER_ETC" 2>/dev/null || true; fi
  if [ -z "$ROOT" ] && command -v systemctl >/dev/null; then systemctl daemon-reload 2>/dev/null || true; fi
}

helper_socket_unit() {  # denis-host-helper.socket; identical to packaging/denis-host-helper.socket below its header (the tests check)
# --- helper socket begin ---
cat <<'HELPER_SOCKET_EOF'
[Unit]
Description=DENIS host helper socket (looks after this computer for DENIS; off unless switched on)

[Socket]
ListenStream=/run/denis-host-helper/helper.sock
SocketUser=root
SocketGroup=denis
SocketMode=0660
DirectoryMode=0755
Accept=no
RemoveOnStop=true

[Install]
WantedBy=sockets.target
HELPER_SOCKET_EOF
# --- helper socket end ---
}

helper_service_unit() {  # denis-host-helper.service; identical to packaging/denis-host-helper.service below its header (the tests check)
# --- helper service begin ---
cat <<'HELPER_SERVICE_EOF'
[Unit]
Description=DENIS host helper (looks after this computer for DENIS)
Requires=denis-host-helper.socket
After=denis-host-helper.socket

[Service]
Type=simple
User=root
ExecStart=/usr/local/libexec/denis/denis-host-helper host-helper
StateDirectory=denis-host-helper
StateDirectoryMode=0700
UMask=0077
ProtectHome=true
PrivateTmp=true
ProtectKernelModules=true
ProtectClock=true
RestrictAddressFamilies=AF_UNIX AF_NETLINK AF_INET AF_INET6
MemoryMax=256M
HELPER_SERVICE_EOF
# --- helper service end ---
}

helper_revert_unit() {  # denis-host-helper-revert.service; identical to packaging/denis-host-helper-revert.service below its header (the tests check)
# --- helper revert begin ---
cat <<'HELPER_REVERT_EOF'
[Unit]
Description=DENIS host helper: put back the network settings of an address change that was not kept
DefaultDependencies=no
After=local-fs.target
Before=network-pre.target systemd-networkd.service
Wants=network-pre.target
ConditionPathExists=/var/lib/denis-host-helper/address/pending.json

[Service]
Type=oneshot
User=root
ExecStart=/usr/local/libexec/denis/denis-host-helper host-helper revert-network --at-boot
UMask=0077

[Install]
WantedBy=sysinit.target
HELPER_REVERT_EOF
# --- helper revert end ---
}

# Tests source this file to reach the functions above; running it that way stops here.
if [ "${DENIS_INSTALLER_LIB:-}" = 1 ]; then return 0 2>/dev/null || exit 0; fi

# One function, called in the last line: of a download that ended early nothing runs.
main() {
# the folders and scripts made here are for the service user too, whatever umask root has; what is secret is made private by name
umask 022

while [ $# -gt 0 ]; do
  case "$1" in
    --version) VERSION="${2:?--version needs a value}"; shift 2 ;;
    --port) PORT="${2:?--port needs a value}"; shift 2 ;;
    --local-only) LOCAL_ONLY=1; shift ;;
    --name) NAMES+=("${2:?--name needs a value}"); shift 2 ;;
    --agent) AGENT=1; shift ;;
    --master) MASTER_URL="${2:?--master needs a value}"; shift 2 ;;
    --token) AGENT_TOKEN="${2:?--token needs a value}"; shift 2 ;;
    --token-file) TOKEN_FILE="${2:?--token-file needs a file name}"; shift 2 ;;
    --enroll) ENROLL_CODE="${2:?--enroll needs a code}"; shift 2 ;;
    --enroll-file) ENROLL_FILE="${2:?--enroll-file needs a file name}"; shift 2 ;;
    --id) AGENT_ID="${2:?--id needs a value}"; shift 2 ;;
    --site) AGENT_SITE="${2:?--site needs a value}"; shift 2 ;;
    --flows) AGENT_FLOWS=1; shift ;;
    --master-ca-pem) CA_SRC="${2:?--master-ca-pem needs a file name, or - for standard input}"; shift 2 ;;
    --allow-plain-http) ALLOW_HTTP=1; shift ;;
    --allow-master-here) ALLOW_MASTER=1; shift ;;
    --dry-run) DRY=1; shift ;;
    --no-service) NOSERVICE=1; shift ;;
    --static) STATIC=1; shift ;;
    --postgres) POSTGRES=1; shift ;;
    --standard) STANDARD=1; shift ;;
    --no-signature-check) NOSIG=1; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    --purge) PURGE=1; shift ;;
    --purge-storage) PURGE_STORAGE=1; shift ;;
    --storage) STORAGE="${2:?--storage needs a folder}"; shift 2 ;;
    -h|--help) usage ;;
    *) die "unknown option $1 (see --help)" ;;
  esac
done

[ "$(uname -s)" = Linux ] || die "this installer is for Linux. On macOS download the program from the Releases page and run it (see the quick start)."
[ "$DRY" = 1 ] || [ "$(id -u)" = 0 ] || die "run it as root:  sudo bash $0   (Alpine: run it in a root shell, or with doas)"
detect_init
if [ "$NOSERVICE" = 1 ]; then
  INIT=none
elif [ "$INIT" = none ] && [ "$DRY" = 0 ] && [ "$UNINSTALL" = 0 ]; then
  die "neither systemd nor OpenRC was found, so no service can be set up. Run it again with --no-service: it installs the program, the \"denis\" user, $ENVFILE and the data folder, and prints the command to start DENIS (put that under your own supervisor). See docs/deployment.md."
fi
for c in curl sha256sum; do command -v "$c" >/dev/null || die "$c is required (Alpine: apk add curl)"; done
if [ -n "$VERSION" ]; then
  printf '%s' "$VERSION" | grep -Eq '^v?[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?$' || die "--version must look like v4.1.1"
fi

if [ "$PURGE_STORAGE" = 1 ]; then
  [ "$UNINSTALL$PURGE$AGENT" = 110 ] || die "--purge-storage goes with --uninstall --purge, for the master"
fi
if [ -n "$STORAGE" ]; then
  [ "$UNINSTALL$AGENT" = 00 ] || die "--storage is for installing the master: not with --uninstall or --agent"
  storage_check "$STORAGE"
  # DENIS is here already and no build or release was named: only the folder is prepared
  if [ "$VERSION$STATIC$POSTGRES$STANDARD" = 000 ] && installed_has_storage; then STORAGE_ONLY=1; fi
fi

if [ "$UNINSTALL" = 0 ] && [ ! -e "$LIBDIR" ] && [ ! -e "$LINK" ] && [ ! -e "$DATA" ] && person_account; then
  die "the user \"$SERVICE_USER\" here is the account of a person. DENIS runs as a user of that name, which can read the database and the key for the stored credentials. Give that account another name (usermod -l), or install DENIS on another computer. Nothing was changed."
fi
if [ "$POSTGRES" = 1 ] && [ "$AGENT" = 1 ]; then
  die "--postgres is for the master: an agent does not use PostgreSQL"
fi
[ "$POSTGRES" = 1 ] && [ "$STANDARD" = 1 ] && die "--postgres and --standard exclude each other"
if [ "$AGENT" = 0 ] && [ "$UNINSTALL" = 0 ] && [ "$STORAGE_ONLY" = 0 ] && [ "$POSTGRES" = 0 ] && [ "$STANDARD" = 0 ] && installed_is_postgres; then
  die "this machine runs the PostgreSQL build of DENIS (for high availability). Run the installer again with --postgres to update it, or with --standard to really switch to the standard build (it refuses --database-url, so a node on PostgreSQL would not start)."
fi
if [ "$AGENT" = 0 ] && [ "$UNINSTALL" = 0 ] && [ "$STORAGE_ONLY" = 0 ] && unit_has_database_url; then
  die "the service file ($UNIT or $OPENRC_INIT) names the PostgreSQL database itself. This installer rewrites that file, so DENIS would start without its database. Move the address into $ENVFILE as DENIS_DATABASE_URL=... (the password as DENIS_DATABASE_PASSWORD=...), take --database-url out of the service file, then run the installer again. See docs/high-availability.md."
fi
if [ "$AGENT" = 0 ] && [ "$UNINSTALL" = 0 ] && [ "$STORAGE_ONLY" = 0 ] && [ -n "$(own_service_options)" ]; then
  die "the start command in the service file ($UNIT or $OPENRC_INIT) was changed on this machine: $(own_service_options)
This installer rewrites that file, so DENIS would start without those options. Put them where they stay: an option with an environment name into $ENVFILE (for example DENIS_FLOWS=true for --flows, see docs/deployment.md), with systemd any other one into a drop-in (systemctl edit denis: a line ExecStart= alone, then the whole ExecStart= line). Then set the line in the service file back to
  $BIN run --db $DATA/denis.db
and run the installer again. Nothing was changed."
fi
if [ "$AGENT" = 1 ] && [ "$UNINSTALL" = 0 ] && master_present && installed_is_postgres; then
  die "this machine runs the PostgreSQL build of the DENIS master. The agent shares its program, and installing it would replace that program with the standard build, which cannot use the database. Install the agent on a different machine."
fi
if [ "$AGENT" = 1 ]; then
  [ -z "$PORT" ] && [ "$LOCAL_ONLY" = 0 ] || die "--port and --local-only belong to the master: an agent opens no port"
  if [ "$UNINSTALL" = 0 ]; then
    agent_check_args
    if master_present && [ "$ALLOW_MASTER" = 0 ]; then
      die "this machine already runs the DENIS master (service \"denis\"). An agent here would watch the same network a second time and list every device twice. Install the agent on a different machine; if you really mean it, add --allow-master-here."
    fi
  fi
else
  [ -z "$MASTER_URL$AGENT_TOKEN$TOKEN_FILE$AGENT_ID$AGENT_SITE$CA_SRC$ENROLL_CODE$ENROLL_FILE" ] && [ "$AGENT_FLOWS" = 0 ] && [ "$ALLOW_MASTER" = 0 ] && [ "$ALLOW_HTTP" = 0 ] \
    || die "--master, --token, --enroll, --id, --site, --flows and --master-ca-pem are for a remote agent: add --agent"
fi

port_in_use() {  # is something listening on TCP port $1?
  if command -v ss >/dev/null; then ss -ltnH 2>/dev/null | awk '{print $4}' | grep -Eq "[:.]$1\$"
  elif command -v netstat >/dev/null; then netstat -ltn 2>/dev/null | awk 'NR > 2 {print $4}' | grep -Eq "[:.]$1\$"
  else (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; fi
}

# ------------------------------------------------------------------------------ the service, for systemd or OpenRC
svc_stop() {
  case "$INIT" in
    systemd) systemctl stop "$1" 2>/dev/null || true ;;
    openrc) rc-service "$1" stop >/dev/null 2>&1 || true ;;
  esac
}
svc_start() {  # start at boot, and (re)start now
  case "$INIT" in
    systemd) systemctl daemon-reload; systemctl enable "$1" >/dev/null 2>&1; systemctl restart "$1" ;;
    openrc) rc-update add "$1" default >/dev/null 2>&1 || true; rc-service "$1" restart ;;
  esac
}
svc_running() {
  case "$INIT" in
    systemd) systemctl is-active --quiet "$1" ;;
    openrc) rc-service "$1" status >/dev/null 2>&1 ;;
    *) return 1 ;;
  esac
}
svc_failed() {
  case "$INIT" in
    systemd) systemctl is-failed --quiet "$1" ;;
    openrc) ! rc-service "$1" status >/dev/null 2>&1 ;;
    *) return 1 ;;
  esac
}
# An update stops the service for a moment. If this script ends in that moment (a full disk, a lost connection), the program
# from before is put back and the service started again. Not once the new program was started: it may have changed the database.
UNDO=0 WAS_RUNNING=0 SWAPPED=0 FILE_CAPS=0 STAGED=0 BACKUP_FILE=""
give_caps() {  # the capture capabilities on the file $1. It then gives them to whoever starts it: only root and the service user may
  as_user chmod 750 "$1" && setcap cap_net_raw,cap_net_admin+ep "$1"
}
finish() {  # the end of the script, whatever ended it (the exit status stays)
  set +e
  rm -rf "$TMP"
  [ "$STAGED" = 0 ] || as_user rm -f "$BIN.next" "$BIN.next.new"
  [ "$UNDO" = 1 ] || return 0
  if [ "$SWAPPED" = 1 ]; then
    if swap_program "$BIN.previous" "$BIN"; then
      [ "$FILE_CAPS" = 0 ] || give_caps "$BIN"
      warn "the update did not finish: the program from before is back at $BIN"
    else
      warn "the update did not finish, and the program from before could not be put back: it is $BIN.previous"
    fi
  fi
  [ "$WAS_RUNNING" = 1 ] || return 0
  if svc_start "$SVC"; then warn "the service $SVC was started again"
  else warn "the service $SVC is stopped. Start it:  $(restart_hint "$SVC")"; fi
}
going_back() {  # $1 = service: how to put the program from before back by hand, when the new one was started and did not stay up
  local as="sudo -u $SERVICE_USER"
  [ "$INIT" = systemd ] || as="runuser -u $SERVICE_USER --"
  command -v "${as%% *}" >/dev/null || as="doas -u $SERVICE_USER"
  {
    echo "    To go back to the program from before (docs/updates.md):"
    if [ "$INIT" = systemd ]; then echo "      sudo systemctl stop $1"; else echo "      rc-service $1 stop"; fi
    echo "      $as mv $BIN.previous $BIN"
    if [ -n "$BACKUP_FILE" ]; then
      echo "      only if it then refuses the database as too new: put the copy from before the update back, $BACKUP_FILE (docs/operations.md, Backup and restore)"
    fi
    [ "$FILE_CAPS" = 0 ] || echo "      chmod 750 $BIN && setcap cap_net_raw,cap_net_admin+ep $BIN"
    echo "      $(restart_hint "$1")"
  } >&2
}
svc_log() {  # the last $2 lines the service $1 wrote
  case "$INIT" in
    systemd) journalctl -u "$1" --no-pager -n "$2" -o cat 2>/dev/null ;;
    openrc) tail -n "$2" "$LOGDIR/$1.log" 2>/dev/null ;;
  esac
}
svc_remove() {  # stop, disable and delete service $1, whichever kind is on this machine
  if command -v systemctl >/dev/null && [ -d /run/systemd/system ]; then systemctl disable --now "$1" 2>/dev/null || true; fi
  if [ -f "/etc/systemd/system/$1.service" ]; then
    rm -f "/etc/systemd/system/$1.service"
    command -v systemctl >/dev/null && systemctl daemon-reload 2>/dev/null || true
  fi
  if [ -f "/etc/init.d/$1" ] && head -1 "/etc/init.d/$1" | grep -q openrc-run; then
    rc-service "$1" stop >/dev/null 2>&1 || true
    rc-update del "$1" default >/dev/null 2>&1 || true
    rm -f "/etc/init.d/$1"
  fi
}
svc_status_line() {  # the "Service / Logs" hint for service $1
  case "$INIT" in
    systemd) echo "Service:  systemctl status $1     Logs:  journalctl -u $1 -f" ;;
    openrc) echo "Service:  rc-service $1 status     Logs:  tail -f $LOGDIR/$1.log" ;;
    *) echo "No service was set up (--no-service)" ;;
  esac
}
create_user() {
  if command -v useradd >/dev/null; then
    useradd --system --no-create-home --shell /usr/sbin/nologin "$SERVICE_USER"
  elif command -v adduser >/dev/null; then  # Alpine (busybox)
    addgroup -S "$SERVICE_USER" 2>/dev/null || true
    adduser -S -D -H -h "$DATA" -s /sbin/nologin -G "$SERVICE_USER" "$SERVICE_USER"
  else
    die "neither useradd nor adduser is here: create a system user \"$SERVICE_USER\" yourself and run this again"
  fi
}
delete_user() {
  if command -v userdel >/dev/null; then userdel "$SERVICE_USER"
  elif command -v deluser >/dev/null; then deluser "$SERVICE_USER"; fi
}
ensure_setcap() {
  command -v setcap >/dev/null && return 0
  say "Installing setcap (to give the program its two capture capabilities)"
  if command -v apk >/dev/null; then apk add -q libcap-setcap 2>/dev/null || apk add -q libcap-utils 2>/dev/null || apk add -q libcap
  elif command -v apt-get >/dev/null; then apt-get install -y -qq libcap2-bin
  elif command -v dnf >/dev/null; then dnf install -y -q libcap
  elif command -v yum >/dev/null; then yum install -y -q libcap
  fi
  command -v setcap >/dev/null || die "setcap is needed to let the service user capture: install it (Alpine: apk add libcap-setcap) and run this again"
}

# ------------------------------------------------------------------------------ only a folder on another disk
if [ "$STORAGE_ONLY" = 1 ]; then
  if [ "$DRY" = 1 ]; then
    say "Dry run: $STORAGE_DIR would become a folder of the user \"$SERVICE_USER\"$([ "$INIT" = systemd ] && echo ", $STORAGE_DROPIN would let the service write there, and DENIS would be restarted if it runs"). Nothing was changed."
    exit 0
  fi
  storage_prepare
  if [ "$INIT" = systemd ]; then
    systemctl daemon-reload
    if svc_running denis; then
      say "Restarting DENIS, so that it sees the folder"
      systemctl restart denis || die "DENIS did not start again: journalctl -u denis -n 30"
    fi
  fi
  storage_next
  exit 0
fi

# ------------------------------------------------------------------------------ uninstall
if [ "$UNINSTALL" = 1 ] && [ "$AGENT" = 1 ]; then
  say "Stopping and removing the DENIS agent (its data is kept unless --purge)"
  svc_remove denis-agent
  if [ -f "$UNIT" ] || [ -f "$OPENRC_INIT" ]; then
    say "The master is still installed here, so the program and the service user stay."
  else
    rm -f "$LINK" "$LINK.previous" "$COMMAND" "$START_WITH" "$LOGROTATE"; rm -rf "$LIBDIR"
  fi
  if [ "$PURGE" = 1 ]; then
    # the certificate goes with the settings that name it
    rm -rf "$AGENT_CA" "$AGENT_DATA" "$AGENT_ENVFILE" "$AGENT_ENVFILE.previous" "$LOGDIR/denis-agent.log"
    say "The agent and its data are removed. Delete its token on the master too (Sites)."
  else
    say "Removed. Its settings stay in $AGENT_ENVFILE and its data in $AGENT_DATA (add --purge to delete them). The token still works until you revoke it on the master."
  fi
  exit 0
fi
if [ "$UNINSTALL" = 1 ]; then
  host_helper_no_pending
  storage_uninstall_check
  say "Stopping and removing DENIS (data kept unless --purge)"
  svc_remove denis
  if [ "$PURGE" = 1 ]; then remove_host_helper purge; else remove_host_helper; fi
  AGENT_STAYS=0
  if agent_present; then AGENT_STAYS=1; else rm -f "$LINK" "$LINK.previous" "$COMMAND" "$START_WITH" "$LOGROTATE"; rm -rf "$LIBDIR"; fi
  if [ "$PURGE" = 1 ]; then
    if [ "$PURGE_STORAGE" = 1 ]; then storage_purge; fi
    rm -f "$STORAGE_DROPIN"; rmdir "$(dirname "$STORAGE_DROPIN")" 2>/dev/null || true
    rm -rf "$DATA"
    if [ "$AGENT_STAYS" = 1 ]; then   # everything but the agent's own files
      for d in /etc/denis/ "$LOGDIR/"; do
        [ ! -d "$d" ] || find "$d" -mindepth 1 -maxdepth 1 ! -name "${AGENT_ENVFILE##*/}*" ! -name "${AGENT_CA##*/}" ! -name 'denis-agent.log*' -exec rm -rf {} +
      done
    else
      rm -rf /etc/denis "$LOGDIR"
      if person_account; then say "The user \"$SERVICE_USER\" stays: it is the account of a person."
      else id "$SERVICE_USER" >/dev/null 2>&1 && delete_user || true; fi
    fi
    if [ "$PURGE_STORAGE" = 0 ] && [ -n "$PLACES" ]; then
      say "Removed, with the data in $DATA. Not deleted, because they are on another disk:"
      printf '%s\n' "$PLACES" | sed 's/^/      /'
      if [ -n "$SYSTEM_KEPT" ]; then echo "    Delete these folders yourself when you do not need them."
      else echo "    The key for the stored credentials was in $DATA and is gone. Delete these folders yourself when you do not need them."; fi
    elif [ -n "$SYSTEM_KEPT" ] || [ "$AGENT_STAYS" = 1 ]; then say "Removed, with the data in $DATA."
    else
      say "Everything removed, including the data."
    fi
    [ -z "$SYSTEM_KEPT" ] || echo "    Not deleted either: $SYSTEM_KEPT (DENIS_DATA_DIR in the settings), with the key for the stored credentials. Delete it yourself when you do not need it."
  else
    say "Removed. Your data is still in $DATA and settings in /etc/denis (add --purge to delete them)."
    if [ -n "$PLACES" ]; then
      echo "    Also kept, on another disk:"
      printf '%s\n' "$PLACES" | sed 's/^/      /'
    fi
  fi
  if [ "$AGENT_STAYS" = 1 ]; then
    echo "    The DENIS agent (service denis-agent) is still installed here, so the program, the user \"$SERVICE_USER\" and the agent's settings stay. To remove it too: --agent --uninstall"
  fi
  exit 0
fi

# ------------------------------------------------------------------------------ what to install
case "$(uname -m)" in
  x86_64|amd64) ARCH=x86_64 ;;
  aarch64|arm64) ARCH=aarch64 ;;
  *) die "no pre-built program for $(uname -m): build from source (docs/deployment.md)" ;;
esac
NEWEST=0
if [ -z "$VERSION" ]; then
  NEWEST=1
  say "Looking for the newest release"
  VERSION=$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest" | sed 's|.*/||') \
    || die "could not reach GitHub"
  printf '%s' "$VERSION" | grep -Eqx 'v[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?' || die "could not find a release (got \"$(printf '%s' "$VERSION" | LC_ALL=C tr -d '[:cntrl:]' | cut -c1-60)\")"
fi
case "$VERSION" in v*) ;; *) VERSION="v$VERSION" ;; esac
if [ "$NEWEST" = 1 ]; then  # an old release served as the newest would bring its old faults back
  HAVE=$(installed_version)
  if [ -n "$HAVE" ] && ver_lt "$VERSION" "$HAVE"; then
    die "$VERSION is offered as the newest release, but DENIS $HAVE is installed here and is newer. Nothing was changed. To go back on purpose, name the release: --version $VERSION (first read docs/operations.md, Rolling back)"
  fi
fi
if [ "$AGENT" = 1 ]; then
  # compare the number part only, so that 4.1.0-rc.1 counts as 4.1.0
  BASEV="${VERSION#v}"; BASEV="${BASEV%%-*}"
  if [ "$(printf '%s\n%s\n' "$BASEV" "$AGENT_MIN_VERSION" | sort -V | head -1)" != "$AGENT_MIN_VERSION" ]; then
    die "$VERSION is older than $AGENT_MIN_VERSION: agent mode needs 4.1.0 or newer (earlier agents were set up by hand, see docs/deployment.md). Name a newer one with --version, for example --version v$AGENT_MIN_VERSION"
  fi
elif [ "$(printf '%s\n%s\n' "${VERSION#v}" "$MIN_VERSION" | sort -V | head -1)" != "$MIN_VERSION" ]; then
  if [ "$DRY" = 1 ]; then warn "$VERSION is older than $MIN_VERSION: this installer's service would not fit it (dry run only)"
  else die "$VERSION is older than $MIN_VERSION, the first release this installer supports"; fi
fi
if [ "$AGENT" = 0 ] && ver_lt "$VERSION" "$STORAGE_MIN_VERSION"; then
  [ -z "$STORAGE" ] || die "$VERSION is older than $STORAGE_MIN_VERSION, the first release that can keep its data or backups on another disk. Nothing was changed."
  # it would stop at the text file at the old place of the database
  if [ "$(id -u)" = 0 ] && [ -e "$(system_folder)/storage.json" ] && [ "$(data_folder)" != "$DATA" ]; then
    die "the data of DENIS is on another disk ($(data_folder)), and $VERSION cannot find it there. Move it back first: stop DENIS, then  sudo -u $SERVICE_USER $LINK storage move --to home --db $DATA/denis.db$(data_dir_shown) . Nothing was changed."
  fi
fi
choose_libc "$VERSION"
TARGET="$FLAVOUR$ARCH-unknown-linux-$LIBC"
say "Release $VERSION for $TARGET${LIBC_WHY:+ (the static build: $LIBC_WHY)}"

if [ -t 2 ]; then PROGRESS="--progress-bar"; else PROGRESS="-s"; fi
TMP=$(mktemp -d); trap finish EXIT
BASE="https://github.com/$REPO/releases/download/$VERSION"
for f in "denis-$TARGET" SHA256SUMS SHA256SUMS.sig; do
  say "Downloading $f"
  curl -fSL --retry 3 $PROGRESS -o "$TMP/$f" "$BASE/$f" || die "could not download $BASE/$f"
done

# ------------------------------------------------------------------------------ verify
# The second signature (from 4.11.0): said, never required. It is there as soon as the release was signed a second time by hand,
# and only OpenSSL 3.5 or newer can check it.
second_signature() {
  local key
  [ -n "$RELEASE_PQ_PUBLIC_KEY_HEX" ] || return 0
  if ! openssl list -signature-algorithms 2>/dev/null | grep -qi 'SLH-DSA-SHA2-256s'; then
    say "Second signature: not checked (it needs OpenSSL 3.5 or newer); the installed program checks it at every update"
    return 0
  fi
  if ! curl -fsSL --retry 3 --max-filesize 65536 -o "$TMP/SHA256SUMS.sig2" "$BASE/SHA256SUMS.sig2" 2>/dev/null; then
    say "Second signature: this release has none (yet)"
    return 0
  fi
  hex2bin "$(tr -cd '0-9a-fA-F' < "$TMP/SHA256SUMS.sig2")" > "$TMP/sig2.bin"
  { printf 'denis-sig2 sums\n'; cat "$TMP/SHA256SUMS"; } > "$TMP/sums2"
  for key in "$RELEASE_PQ_PUBLIC_KEY_HEX" "$STANDBY_PQ_PUBLIC_KEY_HEX"; do
    [ -n "$key" ] || continue
    hex2bin "3050300b0609608648016503040318034100$key" > "$TMP/key2.der"
    if openssl pkeyutl -verify -pubin -inkey "$TMP/key2.der" -keyform DER -rawin -in "$TMP/sums2" -sigfile "$TMP/sig2.bin" >/dev/null 2>&1; then
      say "Second signature OK"
      return 0
    fi
  done
  warn "the second signature of this release does not verify. The first one does, so the install goes on; please tell the DENIS project"
}
if [ "$NOSIG" = 1 ]; then
  warn "skipping the signature check: only the checksum is verified (it comes from the same place as the program)"
else
  command -v openssl >/dev/null || die "openssl is needed to check the signature (or use --no-signature-check)"
  hex2bin() { printf '%b' "$(printf '%s' "$1" | sed 's/../\\x&/g')"; }
  hex2bin "$(tr -d ' \n\r' < "$TMP/SHA256SUMS.sig")" > "$TMP/sig.bin"
  signed=0
  for key in "$RELEASE_PUBLIC_KEY_HEX" "$STANDBY_PUBLIC_KEY_HEX"; do
    hex2bin "302a300506032b6570032100$key" > "$TMP/key.der"
    if out=$(openssl pkeyutl -verify -pubin -inkey "$TMP/key.der" -keyform DER -rawin -in "$TMP/SHA256SUMS" -sigfile "$TMP/sig.bin" 2>&1); then signed=1; break; fi
    case "$out" in
      *"Signature Verification Failure"*) ;;  # not this key
      *) die "this openssl cannot check Ed25519 signatures ($out). Update openssl, or use --no-signature-check" ;;
    esac
  done
  [ "$signed" = 1 ] || die "THE SIGNATURE DOES NOT MATCH: the download is not from the DENIS project. Nothing was installed."
  say "Signature OK (signed with the DENIS release key)"
  second_signature
fi
# the signed list must be the list of the release asked for: an older, correctly signed release served under a newer
# number is refused here (4.6.1)
why=$(sums_release_ok "$TMP/SHA256SUMS" "$VERSION" 2>&1) \
  || die "THE SIGNED LIST IS NOT THE ONE OF $VERSION: $why. Nothing was installed."
( cd "$TMP" && grep " denis-$TARGET\$" SHA256SUMS | sha256sum -c - >/dev/null ) \
  || die "THE CHECKSUM DOES NOT MATCH: the download is damaged or altered. Nothing was installed."
say "Checksum OK"
chmod 755 "$TMP/denis-$TARGET"
"$TMP/denis-$TARGET" --version >/dev/null 2>&1 || warn "the program does not start on this machine (missing library?); the install continues so you can see why"

# ------------------------------------------------------------------------------ choose the address
if [ "$AGENT" = 1 ]; then
  KEEP_ENV=1  # not used by the agent; it has no port to choose
elif [ -f "$ENVFILE" ]; then
  LISTEN=$(env_value DENIS_LISTEN)
  LISTEN="${LISTEN:-127.0.0.1:8080}"   # without the line the service file's own address is used
  say "Keeping your settings in $ENVFILE (listening on $LISTEN)"
  KEEP_ENV=1
else
  KEEP_ENV=0
  if [ "$LOCAL_ONLY" = 1 ]; then HOST=127.0.0.1 START=8080; else HOST=0.0.0.0 START=8443; fi
  if [ -n "$PORT" ]; then
    port_in_use "$PORT" && die "port $PORT is already in use (see: ss -ltnp). Choose another with --port."
    P=$PORT
  else
    P=$START
    while port_in_use "$P"; do
      say "Port $P is in use, trying the next one"
      P=$((P + 1))
      [ "$P" -lt $((START + 50)) ] || die "no free port found near $START: choose one with --port"
    done
  fi
  LISTEN="$HOST:$P"
fi

if [ "$DRY" = 1 ] && [ "$AGENT" = 1 ]; then
  say "Dry run: everything downloaded and verified. Would install $VERSION to $BIN and set up the agent \"${AGENT_ID:-as before}\" (service denis-agent). Nothing was changed."
  if [ "$AGENT_KEEP_ENV" = 1 ]; then echo "    It would keep your settings in $AGENT_ENVFILE."
  else
    echo "    It would write:"
    [ -z "$ENROLL_CODE" ] || echo "      (the master's address, this agent's token and, for a master with its own certificate authority, its certificate come from the enrolment code when it is run for real; the code is not used now)"
    echo "      $AGENT_ENVFILE (mode 600):  DENIS_MASTER=${MASTER_URL:-(from the code)}  DENIS_AGENT_ID=${AGENT_ID:-(from the master)}  DENIS_AGENT_TOKEN=(hidden)${AGENT_NAME:+  DENIS_AGENT_NAME=\"$AGENT_NAME\"}${AGENT_SITE:+  DENIS_AGENT_SITE=\"$AGENT_SITE\"}$([ "$AGENT_FLOWS" = 1 ] && echo '  DENIS_FLOWS=true')"
    [ -z "$CA_PEM" ] || echo "      $AGENT_CA (the master's CA certificate, $(printf '%s\n' "$CA_PEM" | grep -c 'BEGIN CERTIFICATE') certificate(s))"
  fi
  case "$INIT" in
    systemd) echo "      $AGENT_UNIT (generated; it reads the settings above)" ;;
    openrc) echo "      $OPENRC_AGENT_INIT (generated; it reads the settings above)" ;;
    *) echo "      no service (--no-service, or neither systemd nor OpenRC here)" ;;
  esac
  master_present && echo "    This machine also runs the master (--allow-master-here was given)."
  exit 0
fi
if [ "$DRY" = 1 ]; then
  say "Dry run: everything downloaded and verified. Would install $VERSION to $BIN and listen on ${LISTEN} (service: $INIT). Nothing was changed."
  if [ "$INIT" = systemd ] && ! ver_lt "$VERSION" "$HELPER_MIN_VERSION"; then
    echo "    It would also put the host helper on the disk, switched off: $HELPER_BIN, $HELPER_SOCKET_UNIT and $HELPER_SERVICE_UNIT (neither enabled nor started)."
  fi
  [ -z "$STORAGE" ] || echo "    It would also make $STORAGE_DIR a folder of the user \"$SERVICE_USER\" and let the service write there."
  exit 0
fi

# ------------------------------------------------------------------------------ install
# the static build (musl) has libpcap inside; only the usual build needs the system's
if [ "$LIBC" = gnu ] && ! has_pcap08; then
  say "Installing the libpcap runtime library"
  if command -v apt-get >/dev/null; then
    apt-get update -qq && { apt-get install -y -qq libpcap0.8t64 2>/dev/null || apt-get install -y -qq libpcap0.8; }
  elif command -v dnf >/dev/null; then dnf install -y -q libpcap
  elif command -v yum >/dev/null; then yum install -y -q libpcap
  else die "please install the libpcap runtime library (libpcap0.8) and run this again"; fi
fi

id "$SERVICE_USER" >/dev/null 2>&1 || { say "Creating the service user \"$SERVICE_USER\""; create_user; }
if [ -n "$STORAGE" ]; then storage_prepare; fi   # before the running DENIS is stopped: a refusal leaves it alone

UPGRADE=0
SVC=denis; [ "$AGENT" = 1 ] && SVC=denis-agent
# An install from before this layout existed put the real binary straight at $LINK: a plain file
# there (not a symlink) means this is one of those, and it is moved into $LIBDIR below so that, from
# now on, the console's own Settings -> Updates can update it without root (ProtectSystem=strict
# only allows writes under $LIBDIR, which is owned by the service user).
OLD_LAYOUT=0
[ -e "$LINK" ] && [ ! -L "$LINK" ] && OLD_LAYOUT=1
[ "$OLD_LAYOUT" = 1 ] && CURRENT_BIN="$LINK"
if [ "$POSTGRES" = 1 ] && ! command -v pg_dump >/dev/null; then
  warn "pg_dump is not installed: the PostgreSQL build backs the database up with it before every update, so an update from the console stops at the backup without it. Install the PostgreSQL client of your server's version (Alpine: apk add postgresql-client; Debian/Ubuntu: apt install postgresql-client)."
fi

# Everything that can fail comes before the running service is stopped: the new program is written beside the old one, and an
# agent's enrolment code is exchanged with it.
mkdir -p "$LIBDIR"
chown "$SERVICE_USER":"$SERVICE_USER" "$LIBDIR"
STAGED=1
put_program "$BIN.next" < "$TMP/denis-$TARGET"

# Capture needs CAP_NET_RAW and CAP_NET_ADMIN. systemd and OpenRC 0.45+ give them to the service user's
# process (ambient), which leaves the file plain so the console can still update it. Without a service, or
# with an older OpenRC, the file itself gets them; the console then refuses to replace such a file
# (it would lose them), so updates go through this installer.
OPENRC_CAPS=1
if [ "$INIT" = openrc ]; then
  # (it wants the service name first even for --help, and exits non-zero after printing it)
  SD_HELP=$(RC_SVCNAME=denis supervise-daemon denis --help 2>&1 || true)
  case "$SD_HELP" in *--capabilities*) ;; *) OPENRC_CAPS=0 ;; esac
fi
if [ "$INIT" = none ] || [ "$OPENRC_CAPS" = 0 ]; then
  FILE_CAPS=1
  ensure_setcap
  give_caps "$BIN.next"
  say "Gave $BIN the capture capabilities (cap_net_raw, cap_net_admin), so only root and the user \"$SERVICE_USER\" may run it; update it later by running this installer again"
fi
if [ -n "$ENROLL_CODE" ]; then agent_enroll "$BIN.next"; fi

if [ -x "$CURRENT_BIN" ]; then
  UPGRADE=1
  if [ "$AGENT" = 1 ]; then say "A DENIS program is already installed here: replacing it with $VERSION"
  elif [ "$POSTGRES" = 1 ] || installed_is_postgres; then
    say "Existing installation found: updating"
    warn "the data is in PostgreSQL, which this script does not back up. Take a pg_dump before an update (docs/high-availability.md)"
  else say "Existing installation found: updating (your data is backed up first)"; fi
  if [ "$OLD_LAYOUT" = 1 ]; then
    say "Moving the program to $LIBDIR so it can update itself from the console from now on"
    put_program "$BIN.previous" < "$CURRENT_BIN"
  else
    put_program "$BIN.previous" "$BIN"
  fi
  if svc_running "$SVC"; then WAS_RUNNING=1; fi
  UNDO=1
  svc_stop "$SVC"
  [ "$INIT" = none ] && warn "--no-service: if DENIS is running, stop it now and start it again after this (the files are replaced underneath it)"
  if [ "$AGENT" = 0 ] && [ -f "$DATA/denis.db" ]; then
    D="$(data_folder)"
    # nothing is made below a mount folder whose disk is away
    if [ -f "$D/denis.db" ]; then
      as_user mkdir -p "$D/backups" || true
      B="$D/backups/denis-before-${VERSION#v}-$(date +%Y%m%d-%H%M%S).db"
      as_user "$CURRENT_BIN" backup --db "$DATA/denis.db" "$B" >/dev/null 2>&1 \
        && { BACKUP_FILE="$B"; say "Backup written to $B"; } || warn "could not back up the database with the old program; copy $D/denis.db yourself if it matters"
    else
      warn "no backup was made: the data is in $D, and its disk is not there. DENIS will not start without it"
    fi
  fi
fi
[ "$UNDO" = 0 ] || SWAPPED=1
swap_program "$BIN.next" "$BIN" || die "could not put the new program at $BIN as the user \"$SERVICE_USER\""
mkdir -p "$(dirname "$COMMAND")"
command_script > "$COMMAND.new"
chmod 755 "$COMMAND.new"
mv -f "$COMMAND.new" "$COMMAND"
if [ "$INIT" = none ]; then
  start_script > "$START_WITH.new"
  chmod 755 "$START_WITH.new"
  mv -f "$START_WITH.new" "$START_WITH"
fi
ln -sf "$COMMAND" "$LINK"
if [ "$INIT" = none ]; then  # what systemd's StateDirectory and the OpenRC script's checkpath do otherwise
  D="$DATA"; [ "$AGENT" = 1 ] && D="$AGENT_DATA"
  mkdir -p "$D"; chown "$SERVICE_USER":"$SERVICE_USER" "$D"; chmod 700 "$D"
fi

# ------------------------------------------------------------------------------ the agent: its own files, then done
if [ "$AGENT" = 1 ]; then
  case "$INIT" in systemd) SVCFILE="$AGENT_UNIT" ;; openrc) SVCFILE="$OPENRC_AGENT_INIT" ;; *) SVCFILE="" ;; esac
  UPGRADE=0; [ -n "$SVCFILE" ] && [ -f "$SVCFILE" ] && UPGRADE=1
  say "Writing the agent's settings${SVCFILE:+ and service} ($AGENT_ENVFILE${SVCFILE:+, $SVCFILE})"
  if [ "$AGENT_KEEP_ENV" = 1 ]; then write_agent_files keep; else write_agent_files; fi
  if [ "$INIT" = none ]; then
    UNDO=0
    # the command below runs as the service user, which must be able to read its settings
    chgrp "$SERVICE_USER" "$AGENT_ENVFILE" && chmod 640 "$AGENT_ENVFILE"
    echo
    say "The DENIS agent ${VERSION#v} is installed (no service: --no-service)"
    echo "    Start it, as the service user, with its settings (put this under your own supervisor so it starts at boot):"
    echo "      su -s /bin/sh $SERVICE_USER -c 'exec $START_WITH $AGENT_ENVFILE $BIN agent --db $AGENT_DATA/agent.db'"
    echo "    Settings:  $AGENT_ENVFILE     Update:  $(again_hint --agent --no-service)"
    echo "    Remove:    $(again_hint --agent --uninstall)"
    exit 0
  fi
  [ "$INIT" != openrc ] || write_log_rotation
  say "Starting the DENIS agent"
  UNDO=0
  svc_start denis-agent || true   # (what went wrong is said below)
  ok=0
  for _ in $(seq 1 15); do
    sleep 1
    if svc_running denis-agent; then ok=1; else ok=0; fi
    svc_failed denis-agent && break
  done
  if [ "$ok" = 0 ]; then
    svc_log denis-agent 25 | sed 's/\x1b\[[0-9;]*m//g' | grep -v 'dat_' >&2 || true
    [ "$SWAPPED" = 0 ] || going_back denis-agent
    die "The agent did not stay running. The lines above say why (a wrong token or address is the usual reason). Fix $AGENT_ENVFILE, then:  $(restart_hint denis-agent)"
  fi
  echo
  say "The DENIS agent ${VERSION#v} is running"
  [ "$AGENT_KEEP_ENV" = 1 ] && echo "    Updated. Its settings in $AGENT_ENVFILE are as they were." \
    || echo "    It reports to ${MASTER_URL} as \"$AGENT_ID\"."
  echo "    On the master, open the Sites tab: within a minute or so this agent should appear there with its name, site and device count."
  if [ "$INIT" = openrc ]; then LOGCMD="tail -f $LOGDIR/denis-agent.log"; else LOGCMD="journalctl -u denis-agent -f"; fi
  echo "    If it does not: on this machine  $LOGCMD  (a refused token or an untrusted certificate is said plainly there),"
  echo "    and check that this machine can reach the master's agent address (outbound only; nothing is opened here)."
  master_present && echo "    This machine also runs the master: restart it ($(restart_hint denis)) to use the program just installed."
  echo
  echo "    $(svc_status_line denis-agent)     Settings:  $AGENT_ENVFILE"
  echo "    Update:   from the master (Sites -> Update), or $(again_hint --agent)"
  echo "    Remove:   $(again_hint --agent --uninstall)"
  exit 0
fi

if [ "$INIT" = systemd ]; then
say "Writing the service ($UNIT)"
# --- unit begin ---
cat > "$UNIT.new" <<'UNIT_EOF'
[Unit]
Description=denis network asset discovery
After=network-online.target
Wants=network-online.target
# a start that keeps failing (for instance a taken port) is not retried forever
StartLimitIntervalSec=120
StartLimitBurst=5

[Service]
User=denis
Environment=DENIS_LISTEN=127.0.0.1:8080
EnvironmentFile=-/etc/denis/env
ExecStart=/usr/local/lib/denis/denis run --db /var/lib/denis/denis.db
Restart=on-failure
RestartSec=5

# /var/lib/denis, owned by the service user, and readable/writable by no one else: it holds the
# database and secrets.key, the key that seals the stored credentials and authenticator secrets.
StateDirectory=denis
StateDirectoryMode=0700
UMask=0077

# Only what capture/injection needs: CAP_NET_RAW (packet sockets, raw ICMP),
# CAP_NET_ADMIN (promiscuous mode via PACKET_ADD_MEMBERSHIP).
AmbientCapabilities=CAP_NET_RAW CAP_NET_ADMIN
CapabilityBoundingSet=CAP_NET_RAW CAP_NET_ADMIN
NoNewPrivileges=true
ProtectSystem=strict
# owned by the service user (see above): the one exception, so the program can update itself
ReadWritePaths=/usr/local/lib/denis
ProtectHome=true
PrivateTmp=true
ProtectKernelTunables=true
ProtectControlGroups=true
RestrictAddressFamilies=AF_INET AF_INET6 AF_PACKET AF_UNIX AF_NETLINK
# what a program that only watches the network never needs
LimitCORE=0
LockPersonality=true
# no ProtectClock: it also blocks reading the clock's state (adjtimex), which Health shows; without CAP_SYS_TIME
# in the bounding set the clock cannot be set anyway
ProtectKernelLogs=true
ProtectKernelModules=true
RestrictNamespaces=true
RestrictRealtime=true
RestrictSUIDSGID=true
SystemCallArchitectures=native

[Install]
WantedBy=multi-user.target
UNIT_EOF
# --- unit end ---
chmod 644 "$UNIT.new"
mv -f "$UNIT.new" "$UNIT"
if ! ver_lt "$VERSION" "$HELPER_MIN_VERSION"; then
  say "Putting the host helper on the disk, switched off ($HELPER_BIN, denis-host-helper.socket; see docs/host-care.md)"
  write_host_helper_files "$TMP/denis-$TARGET"
fi
elif [ "$INIT" = openrc ]; then
  say "Writing the service ($OPENRC_INIT)"
  openrc_script | openrc_caps > "$OPENRC_INIT.new"
  chmod 755 "$OPENRC_INIT.new"
  mv -f "$OPENRC_INIT.new" "$OPENRC_INIT"
  write_log_rotation
fi

if [ "$KEEP_ENV" = 0 ]; then
  ADDR=$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.*src \([0-9.]*\).*/\1/p' | head -1)
  TLS_NAMES=$(printf '%s\n' "$ADDR" "$(hostname)" ${NAMES[@]+"${NAMES[@]}"} | grep -v '^$' | paste -sd, -)
  mkdir -p /etc/denis
  install -m 600 /dev/null "$ENVFILE"   # private before anything is in it
  {
    echo "# Settings for the DENIS service. After editing:  $(restart_hint denis)"
    echo "# All options are listed in docs/deployment.md; any 'denis run' option with an environment name works here."
    echo "DENIS_LISTEN=$LISTEN"
    [ "$LOCAL_ONLY" = 1 ] || [ -z "$TLS_NAMES" ] || echo "DENIS_TLS_NAMES=$TLS_NAMES"
  } > "$ENVFILE"
  chmod 600 "$ENVFILE"
fi
PORT_NOW="${LISTEN##*:}"
# which build the master runs, root-owned (the next run of this installer reads it instead of running the program)
mkdir -p "$(dirname "$FLAVOUR_FILE")"
if [ "$POSTGRES" = 1 ]; then echo postgresql; else echo standard; fi > "$FLAVOUR_FILE"
chown root:root "$FLAVOUR_FILE" 2>/dev/null || true
chmod 644 "$FLAVOUR_FILE"

if [ "$INIT" = none ]; then
  UNDO=0
  # the command below runs as the service user, which must be able to read its settings (no secret is in them)
  chgrp "$SERVICE_USER" "$ENVFILE" && chmod 640 "$ENVFILE"
  echo
  say "DENIS ${VERSION#v} is installed (no service: --no-service)"
  echo "    Start it, as the service user, with its settings (put this under your own supervisor so it starts at boot):"
  echo "      su -s /bin/sh $SERVICE_USER -c 'exec $START_WITH $ENVFILE $BIN run --db $DATA/denis.db'"
  if [ "$UPGRADE" = 0 ]; then
    echo "    At its first start it writes the one-time password for   admin   to $DATA/first-admin-password (you must change it at first sign-in; the file is removed then)."
  else
    echo "    Updated. Your data and settings are as they were; the previous program is $BIN.previous."
    if [ -s "$DATA/first-admin-password" ]; then echo "    The one-time password for   admin   is still in $DATA/first-admin-password (you must change it at first sign-in)."; fi
  fi
  echo "    The console will be at https://$(hostname):$PORT_NOW (it listens on ${LISTEN})."
  if [ -n "$STORAGE" ]; then storage_next; fi
  echo "    Settings:  $ENVFILE     Update:  $(again_hint --no-service)"
  echo "    Remove:    $(again_hint --uninstall)"
  exit 0
fi

say "Starting DENIS"
SINCE=$(date '+%Y-%m-%d %H:%M:%S')
LOG_BEFORE=0
[ "$INIT" = openrc ] && [ -f "$LOGDIR/denis.log" ] && LOG_BEFORE=$(wc -c < "$LOGDIR/denis.log")
UNDO=0
# DENIS is stopped here: whoever has its port now is another program (it may be on another address, so this is no error yet)
TAKEN=0; if port_in_use "$PORT_NOW"; then TAKEN=1; fi
svc_start denis || true   # (what went wrong is said below)
# a host helper an administrator switched on runs the copy just replaced from its next start; one that is off stays off.
# Not while one of its jobs is under way (an install, a waiting address change): that job would end "interrupted" (R14-2 M1)
if [ "$INIT" = systemd ]; then
  if host_helper_busy; then
    echo "    The host helper has a job under way; it keeps its old copy until it starts again. When the job has ended, run: sudo systemctl try-restart denis-host-helper.service"
  else
    systemctl try-restart denis-host-helper.service >/dev/null 2>&1 || true
  fi
fi
# it runs when the service is up and its port is open; when the port was open before, the service must stay up for a while
ok=0 up=0
for _ in $(seq 1 40); do
  if svc_running denis && port_in_use "$PORT_NOW"; then up=$((up + 1)); else up=0; fi
  if [ "$up" -ge $((TAKEN * 11 + 1)) ]; then ok=1; break; fi
  svc_failed denis && break
  sleep 1
done
if [ "$ok" = 0 ]; then
  svc_log denis 25 | sed 's/\x1b\[[0-9;]*m//g' | grep -vi 'password' >&2 || true
  [ "$SWAPPED" = 0 ] || going_back denis
  [ "$TAKEN" = 0 ] || warn "another program was using port $PORT_NOW before DENIS was started (see: ss -ltnp)"
  die "DENIS did not start. The lines above say why. Fix it, then:  $(restart_hint denis)   (settings: $ENVFILE)"
fi

# ------------------------------------------------------------------------------ what now
HOSTS=$(env_value DENIS_TLS_NAMES | tr ',' ' ')
echo
say "DENIS ${VERSION#v} is running"
if [ "${LISTEN%%:*}" = 127.0.0.1 ]; then
  echo "    The console listens on this machine only. From your computer:"
  echo "      ssh -L $PORT_NOW:localhost:$PORT_NOW ${SUDO_USER:-you}@$(hostname)    then open   https://localhost:$PORT_NOW"
else
  for h in ${HOSTS:-$(hostname)}; do echo "    Open   https://$h:$PORT_NOW"; done
  echo "    (your browser will warn once: DENIS made its own certificate. Settings -> HTTPS certificate explains how to trust or replace it.)"
  if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q 'Status: active'; then
    echo "    The firewall (ufw) is on. To allow the console:  sudo ufw allow $PORT_NOW/tcp"
  fi
fi
PWFILE="$DATA/first-admin-password"
# (also after a first installation that did not start and was run again: the password was never shown then)
if [ "$UPGRADE" = 0 ] || [ -s "$PWFILE" ]; then
  echo "    Sign in as   admin   with the one-time password below (you must change it at first sign-in):"
  # 4.7.0 on: DENIS writes it to a file only the service user (and root) can read, never to the log. The file is
  # removed when the password is changed. It can come a moment after the port opens.
  for _ in 1 2 3 4 5; do [ -s "$PWFILE" ] && break; sleep 1; done
  PW=""
  if [ -s "$PWFILE" ]; then
    PW=$(head -n 1 "$PWFILE" | tr -d '\r') || PW=""
  else
    # an older DENIS (before 4.7.0) printed it to its log instead
    if [ "$INIT" = openrc ]; then
      NEWLOG=$(tail -c +"$((LOG_BEFORE + 1))" "$LOGDIR/denis.log" 2>/dev/null) || NEWLOG=""
    else
      NEWLOG=$(journalctl -u denis --since "$SINCE" --no-pager -o cat 2>/dev/null) || NEWLOG=""
    fi
    PW=$(printf '%s\n' "$NEWLOG" | sed 's/\x1b\[[0-9;]*m//g' | grep -m1 -i 'password:' | sed 's/.*password: *//; s/ *[│|].*//; s/ *$//') || true
  fi
  if [ -n "${PW:-}" ]; then
    echo "      $PW"
    if [ -s "$PWFILE" ]; then echo "    (kept in $PWFILE, readable by $SERVICE_USER and root only, until you change it)"; fi
  elif [ "$INIT" = systemd ]; then echo "      (not found: run   sudo -u $SERVICE_USER $BIN user reset admin --db $DATA/denis.db   for a new one)"
  else echo "      (not found: run   su -s /bin/sh $SERVICE_USER -c '$BIN user reset admin --db $DATA/denis.db'   for a new one)"; fi
  echo "    Open the address above and sign in: the Start page walks you through the first look at your network."
else
  echo "    Updated. Your data and settings are as they were; the previous program is $BIN.previous."
fi
if [ -n "$STORAGE" ]; then storage_next; fi
echo
echo "    $(svc_status_line denis)     Settings:  $ENVFILE"
echo "    Update:   $(again_hint)"
echo "    Remove:   $(again_hint --uninstall)"
}
main "$@"
