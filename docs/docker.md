# Docker

Two independent ways to use the image — pick one, do not run both against the same data volume.
Everything below was actually built and run (a real `colima`/Docker Engine locally, not assumed to
work), including finding and fixing three real bugs that only showed up by doing that. What is
still genuinely unverified is called out explicitly, the same way the rest of this project's
documentation does.

## Try it: the built-in demo, no real capture

```bash
docker compose up demo
```

Loads the built-in demo data (a fictional company, 42 devices, 17 alerts) into a named volume on
first start, then serves the console on <http://localhost:8080>. The one-time administrator
password is written to `/data/first-admin-password` inside the container, readable by the container's user only (the
logs say only where it is): `docker compose exec demo cat /data/first-admin-password`. It must be changed at the first
sign-in, and the file is removed then. The same holds for the `denis` service below
(`docker compose exec denis cat /data/first-admin-password`). Unlike the bare-metal
`./denis demo && ./denis serve --insecure-no-auth` in the project's README, a real
sign-in is required here: `--insecure-no-auth` only works when the console listens on a loopback
address, and a container reachable through a published port is not one. Restarting the container
does not reload or wipe the data (the entrypoint only loads the demo the first time the volume is
empty) — remove the `denis-demo-data` volume to start over.

The demo is published on this computer only (`127.0.0.1:8080`), because it speaks plain HTTP. To open it from another
computer, use an SSH tunnel, or change the port line in `docker-compose.yml` on a network you trust. A first start that was
interrupted while the demo data was being loaded starts the load again (4.10.1).

This path needs no special network mode or Linux capabilities: ordinary bridge networking, nothing
about a real network is touched.

## Monitor a real network

```bash
DENIS_LISTEN=0.0.0.0:8443 docker compose up -d denis
```

The service passes `DENIS_LISTEN` (default `0.0.0.0:8443`) and `DENIS_NO_TLS` (default empty, so HTTPS with the built-in
certificate) to the container. Use `DENIS_LISTEN=127.0.0.1:8443` to keep the console local, or `DENIS_NO_TLS=true` behind a
reverse proxy. With plain `docker run` the image's own defaults apply: plain HTTP on every address. Set `DENIS_NO_TLS=` (empty) as
well whenever the container uses the host's network, or passwords cross your network unencrypted:
`docker run --network host -e DENIS_NO_TLS= -e DENIS_LISTEN=0.0.0.0:8443 …`.

**Only x86-64.** The published image (`ghcr.io/stefanmesaros/denis`) is built for x86-64 (amd64). On an ARM64 machine (a
Raspberry Pi, a Mac with Apple silicon) use the [installer](deployment.md#installing-on-a-linux-server-a-permanent-service), which has ARM64 programs, or
[build the image yourself](#building-it-yourself) on that machine.

**Check the image (4.10.1).** From 4.10.1 on every published image is signed by the workflow that builds the release, with
[cosign](https://docs.sigstore.dev/) and without a stored key. With cosign 3:

```bash
cosign verify \
  --certificate-identity https://github.com/stefanmesaros/denis-src/.github/workflows/release.yml@refs/tags/v4.10.1 \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/stefanmesaros/denis:4.10.1
```

It ends with an error when the image is not signed or was signed by anything else. Put your version in both places. For `latest`, name
the version you expect in the identity: the check fails when `latest` is another one. `denis-src` is the
(private) source repository whose release workflow signs; the signature is recorded in Sigstore's public log. A tag
can be moved later; to be sure of what you start, check and start the digest that `docker pull` prints
(`ghcr.io/stefanmesaros/denis@sha256:…`) instead of the tag. This is a different trust anchor than that of the
downloaded programs: Sigstore and GitHub vouch for the workflow, not the DENIS release key. Images before 4.10.1 are not signed.

The service starts again by itself after a crash and after a restart of the host (`restart: unless-stopped`);
`docker compose stop denis` keeps it stopped.

This is the one that needs real trade-offs, spelled out rather than hidden in a flag:

* **`network_mode: host`**: a container's own bridge network is a different network namespace than
  the host's — capture would only ever see the container's own virtual interface, never the LAN a
  real collector needs to watch. Host networking shares the host's network stack instead, so the
  container sees (and can be reached on) the host's real interfaces directly — no port mapping, and
  no network isolation from the host either. This is the standard way network-monitoring tools run
  in Docker; it is still a real reduction in isolation, not a default to take lightly.
* **`cap_add: [NET_RAW, NET_ADMIN]`, `user: root`**: the same two
  capabilities `packaging/denis.service` grants a dedicated, unprivileged `denis` user on a
  bare-metal Linux install via `AmbientCapabilities`. A Linux **file** capability (`setcap`) was
  tried first, to keep the container non-root the same way — it does not work: a file capability
  can only grant what the container's own capability *bounding set* already has, and Docker's
  default bounding set excludes both. Confirmed by actually running it: `denis --version` failed
  with "Operation not permitted" inside a container that had the file capability set but neither
  capability added at the Docker level. So the container runs as root with Docker's default capability set plus
  `NET_ADMIN`. Dropping every other capability (`cap_drop: [ALL]`) was tried and broke writing to the data
  volume (root loses `CAP_DAC_OVERRIDE`), so it is not used; this is less tightly scoped than a bare-metal install.
* With host networking, auto-detection (the interface holding the default route) works the same
  way it does on a bare-metal install — no `--iface` needed by default. To monitor a specific
  interface, or add a `--mirror-iface` for a SPAN/mirror port, override the command in
  `docker-compose.yml`, e.g. `command: ["run", "--iface", "eth0"]`.

**What is verified here, and what is not.** The image builds, starts, binds its port, and serves
the console with real demo data through a real login — all confirmed by actually doing it. **Real
packet capture from inside this container, on a real network, has not been verified** — this
development machine's own network topology is not a stand-in for that, the same honest gap as
for the Windows build ([Quick start](quickstart.md)).

## Data or backups on another disk

From 4.10.0 DENIS can keep its backups, or (experimental) its data, on a second disk
([Operations](operations.md#keeping-the-data-on-another-disk-denis-storage-4100-experimental)). A container needs that disk as a second
volume; `/data` stays, with the key and the file that says where the data is. The installer is not used here. On the host, with
the disk mounted at `/mnt/disk2`:

```bash
sudo install -d -o root -g root -m 700 /mnt/disk2/denis   # the user of the container: root for the "denis" service
```

In `docker-compose.yml` remove the `#` before the second volume of the `denis` service (with `docker run`:
`--mount type=bind,source=/mnt/disk2/denis,target=/data2`), then:

```bash
docker compose up -d denis
docker compose exec denis denis storage backups --to /data2 --db /data/denis.db    # new backups go to the disk

docker compose stop denis                                                       # the data: DENIS must be stopped
docker compose run --rm denis storage move --to /data2 --db /data/denis.db
docker compose up -d denis
```

* The folder must belong to the user the container runs as, mode 700. That is root for the `denis` service; for a container
  without `user: root` it is the image's user `denis` (`docker compose exec demo id` shows its number).
* Use a bind mount of a folder on the other disk, not a named volume: a named volume is on the disk of Docker, the same as
  `/data`, and is refused (`storage_same_disk`).
* `--mount`, and `create_host_path: false` in Compose, make Docker refuse a folder that is not there. The short form `-v` would make an
  empty one on the system disk when the other disk is not mounted. DENIS refuses such a folder too (`storage_not_mounted`).
* A disk that was mounted on the host after the container started is not seen by it: restart the container.

**Not verified:** this was not run in a container yet; the commands follow from the entrypoint and the checks of `denis storage`.

## Run a remote agent

An agent watches the network of the machine it runs on and reports to a master (see
[Multiple sites](deployment.md#multiple-sites-agents)). On the master, *Sites → Add agent* creates the
token and prints this command with everything filled in, including the master's CA certificate. By hand:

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

Or with Compose, from a checkout of this repository (it builds the image locally):

```bash
DENIS_MASTER=https://MASTER:8081 DENIS_AGENT_TOKEN=dat_... DENIS_AGENT_ID=branch-1 \
DENIS_MASTER_CA_PEM="$(cat ca.pem)" docker compose up -d agent
```

What it needs, and why:

* **`--network host`**: the same reason as for a collector above. In a bridge network the agent would only see
  the container's own virtual interface, not the LAN. This removes the network isolation between the container
  and the host.
* **`--user root` with `NET_RAW` and `NET_ADMIN`**: packet capture and promiscuous mode, as for the collector
  (the image runs as an unprivileged user by default, which cannot use them in a container).
* **`--no-healthcheck`**: the image's health check probes the console port, and an agent serves none.
* **Outbound HTTPS to the master** on its agent port is the only connection needed; the agent opens no port.
* **`-v denis-agent-data:/data`** keeps the agent's small database (`/data/agent.db`) across container
  replacements. Without it an upgraded container starts with an empty one.
* **`DENIS_MASTER_CA_PEM`** is the CA certificate as text (*Settings → Sign-in & security → HTTPS certificate → Copy for
  --master-ca-pem*). Leave it out when the master uses a publicly trusted certificate.
* The token is in the container's environment, so it shows in `docker inspect` for anyone who may use Docker
  on that machine. Revoke it on the master (Sites) when the agent is retired.
* Update an agent in a container by replacing the container with a newer image (`docker pull`, then the
  command again); do not rely on the master's *Update* button for it.

**Not verified:** this agent mode of the image (entrypoint `agent`, the settings from `DENIS_*` variables, the
Compose service) has not been built and started against a real master yet, and neither has packet capture or
reaching a master from inside a container on a real network. Treat it as untested until you have seen the agent
appear under *Sites* on your own setup, the same honest gap stated for the collector above.

## Real bugs found by actually building and running this (not by inspection)

* A `.dockerignore` line meant to exclude runtime artifacts (`data/`) also excluded
  `data/vulndata.json`, a required *source* file (`include_str!`'d into the binary) — the build
  failed outright until this was narrowed.
* `Serve.listen` (used by the `demo` service) had no `env = "DENIS_LISTEN"` binding, unlike
  `Run.listen` — setting the environment variable silently did nothing, and the console kept
  binding to `127.0.0.1` inside the container, unreachable through the published port. Fixed in
  `src/main.rs` to match `Run`'s existing convention.
* `DENIS_NO_TLS=1` was not a valid value: `denis run` refused to start until the Dockerfile used `true`. From 4.10.1 every
  on/off setting takes `true`, `1`, `yes` or `on`, and `false`, `0`, `no`, `off` or nothing.

None of these would have been caught by reading the Dockerfile; all three only showed up by
actually building the image and starting a container from it.

## Environment variables

Any `denis run`/`denis serve` flag with an `env = "DENIS_..."` binding works here (see
`docs/deployment.md`'s note on `install.sh`'s environment file for the same convention). Two are
set by the image itself and can be overridden:

| Variable | Image default | Meaning |
|---|---|---|
| `DENIS_NO_TLS` | `true` | Plain HTTP instead of the built-in HTTPS (a container-generated self-signed certificate is usually more friction than it is worth behind a reverse proxy). Unset it (`environment: {DENIS_NO_TLS: ""}`) for the same HTTPS a bare-metal install has. Only affects the `denis` (capture) service — `serve` (the `demo` service) never uses TLS at all. |
| `DENIS_LISTEN` | `0.0.0.0:8080` | The address DENIS binds inside the container. Change the *published* port in `docker-compose.yml` instead of this for the `demo` service; for `denis` (host networking, no port mapping), this is the actual port to reach it on. |
| `DENIS_DB` | `/data/denis.db` | Where the entrypoint script tells DENIS to keep its database — matches the volume mount, no reason to change it. |

## Building it yourself

```bash
docker build -t denis:local .
```

Multi-stage, using [`cargo-chef`](https://github.com/LukeMathWalker/cargo-chef) so a change to
DENIS's own source does not force recompiling its entire dependency tree from scratch every time —
only the first build (or a `Cargo.lock` change) pays that cost.
