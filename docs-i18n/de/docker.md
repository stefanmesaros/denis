# Docker

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/docker.md).*

Zwei unabhängige Wege, das Image zu verwenden — wählen Sie einen, führen Sie nicht beide gegen dasselbe Daten-Volume aus.
Alles Folgende wurde tatsächlich gebaut und ausgeführt (eine echte `colima`/Docker Engine lokal, nicht nur als funktionierend
angenommen), einschließlich des Findens und Behebens von drei echten Fehlern, die sich erst dadurch zeigten. Was
wirklich noch nicht verifiziert ist, wird ausdrücklich benannt, so wie es der Rest der Dokumentation
dieses Projekts tut.

## Ausprobieren: die eingebaute Demo, kein echter Mitschnitt

```bash
docker compose up demo
```

Lädt beim ersten Start die eingebauten Demodaten (ein fiktives Unternehmen, 42 Geräte, 17 Warnungen) in ein benanntes Volume
und stellt dann die Konsole unter <http://localhost:8080> bereit. Das Einmalpasswort des Administrators
wird nach `/data/first-admin-password` im Container geschrieben, nur vom Benutzer des Containers lesbar (die
Protokolle sagen nur, wo es liegt): `docker compose exec demo cat /data/first-admin-password`. Es muss bei der ersten
Anmeldung geändert werden, und die Datei wird dann entfernt. Dasselbe gilt für den Dienst `denis` unten
(`docker compose exec denis cat /data/first-admin-password`). Anders als beim Bare-Metal-Befehl
`./denis demo && ./denis serve --insecure-no-auth` in der README des Projekts ist hier eine echte
Anmeldung erforderlich: `--insecure-no-auth` funktioniert nur, wenn die Konsole auf einer Loopback-Adresse
lauscht, und ein über einen veröffentlichten Port erreichbarer Container ist keine. Ein Neustart des Containers
lädt die Daten weder neu noch löscht er sie (der Entrypoint lädt die Demo nur beim ersten Mal, wenn das Volume
leer ist) — entfernen Sie das Volume `denis-demo-data`, um neu zu beginnen.

Die Demo ist nur auf diesem Computer veröffentlicht (`127.0.0.1:8080`), weil sie unverschlüsseltes HTTP spricht. Um
sie von einem anderen Computer zu öffnen, verwenden Sie einen SSH-Tunnel oder ändern Sie die Port-Zeile in
`docker-compose.yml` in einem Netzwerk, dem Sie vertrauen. Ein erster Start, der beim Laden der Demodaten unterbrochen
wurde, beginnt das Laden erneut (4.10.1).

Dieser Weg braucht weder einen besonderen Netzwerkmodus noch Linux-Capabilities: gewöhnliches Bridge-Networking, nichts
an einem echten Netzwerk wird berührt.

## Ein echtes Netzwerk überwachen

```bash
DENIS_LISTEN=0.0.0.0:8443 docker compose up -d denis
```

Der Dienst übergibt `DENIS_LISTEN` (Standard `0.0.0.0:8443`) und `DENIS_NO_TLS` (Standard leer, also HTTPS mit dem
eingebauten Zertifikat) an den Container. Verwenden Sie `DENIS_LISTEN=127.0.0.1:8443`, um die Konsole lokal zu halten,
oder `DENIS_NO_TLS=true` hinter einem Reverse Proxy. Mit einfachem `docker run` gelten die eigenen Vorgaben des
Images: unverschlüsseltes HTTP auf jeder Adresse. Setzen Sie zusätzlich `DENIS_NO_TLS=` (leer), wann immer der
Container das Netzwerk des Hosts benutzt, sonst gehen Passwörter unverschlüsselt durch Ihr Netzwerk: `docker run
--network host -e DENIS_NO_TLS= -e DENIS_LISTEN=0.0.0.0:8443 …`.

**Nur x86-64.** Das veröffentlichte Image (`ghcr.io/stefanmesaros/denis`) ist für x86-64 (amd64) gebaut. Auf einer
ARM64-Maschine (einem Raspberry Pi, einem Mac mit Apple-Chip) verwenden Sie den
[Installer](deployment.md#installation-auf-einem-linux-server-ein-dauerhafter-dienst), der ARM64-Programme hat, oder [bauen Sie
das Image selbst](#selbst-bauen) auf dieser Maschine.

**Das Image prüfen (4.10.1).** Ab 4.10.1 wird jedes veröffentlichte Image von dem Workflow signiert, der die Version
baut, mit [cosign](https://docs.sigstore.dev/) und ohne gespeicherten Schlüssel. Mit cosign 3:

```bash
cosign verify \
  --certificate-identity https://github.com/stefanmesaros/denis-src/.github/workflows/release.yml@refs/tags/v4.10.1 \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  ghcr.io/stefanmesaros/denis:4.10.1
```

Der Befehl endet mit einem Fehler, wenn das Image nicht signiert ist oder von etwas anderem signiert wurde. Setzen Sie
Ihre Version an beiden Stellen ein. Bei `latest` nennen Sie in der Identität die Version, die Sie erwarten: Die
Prüfung schlägt fehl, wenn `latest` eine andere ist. `denis-src` ist das (private) Quell-Repository, dessen
Release-Workflow signiert; die Signatur ist im öffentlichen Log von Sigstore verzeichnet. Ein Tag kann später
verschoben werden; um sicher zu sein, was Sie starten, prüfen und starten Sie statt des Tags den Digest, den `docker
pull` ausgibt (`ghcr.io/stefanmesaros/denis@sha256:…`). Das ist ein anderer Vertrauensanker als der der
heruntergeladenen Programme: Für den Workflow bürgen Sigstore und GitHub, nicht der Release-Schlüssel von DENIS.
Images vor 4.10.1 sind nicht signiert.

Der Dienst startet nach einem Absturz und nach einem Neustart des Hosts von selbst wieder (`restart: unless-stopped`);
`docker compose stop denis` hält ihn gestoppt.

Dies ist der Weg, der echte Abwägungen verlangt, hier offen dargelegt statt in einem Schalter versteckt:

* **`network_mode: host`**: Das eigene Bridge-Netz eines Containers ist ein anderer Netzwerk-Namespace als
  der des Hosts — der Mitschnitt sähe immer nur die eigene virtuelle Schnittstelle des Containers, nie das LAN, das ein
  echter Collector beobachten muss. Host-Networking teilt stattdessen den Netzwerkstack des Hosts, sodass der
  Container die echten Schnittstellen des Hosts direkt sieht (und über sie erreichbar ist) — keine Portzuordnung und
  auch keine Netzwerkisolation vom Host. Das ist die übliche Art, wie Netzwerküberwachungswerkzeuge
  in Docker laufen; es ist trotzdem eine echte Verringerung der Isolation, kein leichtfertig zu übernehmender Standard.
* **`cap_add: [NET_RAW, NET_ADMIN]`, `user: root`**: dieselben zwei
  Capabilities, die `packaging/denis.service` auf einer Bare-Metal-Linux-Installation einem eigenen, unprivilegierten Benutzer `denis`
  über `AmbientCapabilities` gewährt. Zuerst wurde eine Linux-**Datei**-Capability (`setcap`)
  versucht, um den Container auf dieselbe Weise nicht als root laufen zu lassen — das funktioniert nicht: Eine Datei-Capability
  kann nur gewähren, was die *Bounding Set* der Capabilities des Containers selbst schon hat, und die
  standardmäßige Bounding Set von Docker schließt beide aus. Bestätigt durch tatsächliches Ausführen: `denis --version` schlug
  mit „Operation not permitted“ fehl in einem Container, in dem die Datei-Capability gesetzt, aber keine der beiden
  Capabilities auf Docker-Ebene hinzugefügt war. Der Container läuft also als root mit Dockers Standard-Capabilities plus
  `NET_ADMIN`. Alle anderen Capabilities zu entfernen (`cap_drop: [ALL]`) wurde versucht und zerstörte das Schreiben in das
  Daten-Volume (root verliert `CAP_DAC_OVERRIDE`), deshalb wird es nicht verwendet; dies ist weniger eng begrenzt als eine Bare-Metal-Installation.
* Mit Host-Networking funktioniert die automatische Erkennung (die Schnittstelle mit der Standardroute) genauso
  wie bei einer Bare-Metal-Installation — standardmäßig ist kein `--iface` nötig. Um eine bestimmte
  Schnittstelle zu überwachen oder ein `--mirror-iface` für einen SPAN-/Mirror-Port hinzuzufügen, überschreiben Sie den Befehl in
  `docker-compose.yml`, z. B. `command: ["run", "--iface", "eth0"]`.

**Was hier verifiziert ist und was nicht.** Das Image baut, startet, bindet seinen Port und stellt
die Konsole mit echten Demodaten über eine echte Anmeldung bereit — alles durch tatsächliches Tun bestätigt. **Echter
Paketmitschnitt aus diesem Container heraus, in einem echten Netzwerk, wurde nicht verifiziert** — die eigene
Netzwerktopologie dieses Entwicklungsrechners ist dafür kein Ersatz, dieselbe ehrliche Lücke wie
beim Windows-Build ([Schnellstart](quickstart.md)).

## Daten oder Sicherungen auf einer anderen Festplatte

Seit 4.10.0 kann DENIS seine Sicherungen oder (experimentell) seine Daten auf einer zweiten Festplatte halten
([Betrieb](operations.md#die-daten-auf-einer-anderen-festplatte-halten-denis-storage-4100-experimentell)). Ein Container braucht diese Festplatte als zweites
Volume; `/data` bleibt, mit dem Schlüssel und der Datei, die sagt, wo die Daten sind. Der Installer wird hier nicht verwendet. Auf dem Host, mit
der unter `/mnt/disk2` eingehängten Festplatte:

```bash
sudo install -d -o root -g root -m 700 /mnt/disk2/denis   # the user of the container: root for the "denis" service
```

Entfernen Sie in `docker-compose.yml` das `#` vor dem zweiten Volume des Dienstes `denis` (mit `docker run`:
`--mount type=bind,source=/mnt/disk2/denis,target=/data2`), dann:

```bash
docker compose up -d denis
docker compose exec denis denis storage backups --to /data2 --db /data/denis.db    # new backups go to the disk

docker compose stop denis                                                       # the data: DENIS must be stopped
docker compose run --rm denis storage move --to /data2 --db /data/denis.db
docker compose up -d denis
```

* Der Ordner muss dem Benutzer gehören, als der der Container läuft, Modus 700. Das ist root beim Dienst `denis`; bei einem Container
  ohne `user: root` ist es der Benutzer `denis` des Images (`docker compose exec demo id` zeigt seine Nummer).
* Verwenden Sie ein Bind-Mount eines Ordners auf der anderen Festplatte, kein benanntes Volume: Ein benanntes Volume liegt auf der Festplatte von Docker, so wie
  `/data`, und wird abgelehnt (`storage_same_disk`).
* `--mount` und `create_host_path: false` in Compose lassen Docker einen nicht vorhandenen Ordner ablehnen. Die Kurzform `-v` würde bei
  nicht eingehängter anderer Festplatte einen leeren auf der Systemfestplatte anlegen. DENIS lehnt einen solchen Ordner ebenfalls ab (`storage_not_mounted`).
* Eine Festplatte, die erst nach dem Start des Containers auf dem Host eingehängt wurde, sieht er nicht: Starten Sie den Container neu.

**Nicht verifiziert:** Dies wurde noch nicht in einem Container ausgeführt; die Befehle folgen aus dem Entrypoint und den Prüfungen von `denis storage`.

## Einen entfernten Agenten betreiben

Ein Agent beobachtet das Netzwerk der Maschine, auf der er läuft, und berichtet an einen Master (siehe
[Mehrere Standorte](deployment.md#mehrere-standorte-agenten)). Auf dem Master erzeugt *Standorte → Agent hinzufügen* das
Token und gibt diesen Befehl mit allem ausgefüllt aus, einschließlich des CA-Zertifikats des Masters. Von Hand:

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

Oder mit Compose, aus einem Checkout dieses Repositorys (es baut das Image lokal):

```bash
DENIS_MASTER=https://MASTER:8081 DENIS_AGENT_TOKEN=dat_... DENIS_AGENT_ID=branch-1 \
DENIS_MASTER_CA_PEM="$(cat ca.pem)" docker compose up -d agent
```

Was er braucht und warum:

* **`--network host`**: derselbe Grund wie beim Collector oben. In einem Bridge-Netz sähe der Agent nur
  die eigene virtuelle Schnittstelle des Containers, nicht das LAN. Dies hebt die Netzwerkisolation zwischen Container
  und Host auf.
* **`--user root` mit `NET_RAW` und `NET_ADMIN`**: Paketmitschnitt und Promiscuous Mode, wie beim Collector
  (das Image läuft standardmäßig als unprivilegierter Benutzer, der sie in einem Container nicht verwenden kann).
* **`--no-healthcheck`**: Der Health-Check des Images prüft den Konsolenport, und ein Agent stellt keinen bereit.
* **Ausgehendes HTTPS zum Master** auf dessen Agenten-Port ist die einzige nötige Verbindung; der Agent öffnet keinen Port.
* **`-v denis-agent-data:/data`** behält die kleine Datenbank des Agenten (`/data/agent.db`) über das Ersetzen des Containers
  hinweg. Ohne sie startet ein aktualisierter Container mit einer leeren.
* **`DENIS_MASTER_CA_PEM`** ist das CA-Zertifikat als Text (*Einstellungen → Anmeldung & Sicherheit → HTTPS-Zertifikat → Für --master-ca-pem kopieren*).
  Lassen Sie es weg, wenn der Master ein öffentlich vertrauenswürdiges Zertifikat verwendet.
* Das Token steht in der Umgebung des Containers, erscheint also in `docker inspect` für jeden, der auf dieser Maschine
  Docker verwenden darf. Widerrufen Sie es auf dem Master (Standorte), wenn der Agent außer Betrieb geht.
* Aktualisieren Sie einen Agenten in einem Container, indem Sie den Container durch ein neueres Image ersetzen (`docker pull`, dann erneut
  der Befehl); verlassen Sie sich dafür nicht auf den Knopf *Aktualisierung* des Masters.

**Nicht verifiziert:** Dieser Agentenmodus des Images (Entrypoint `agent`, die Einstellungen aus `DENIS_*`-Variablen, der
Compose-Dienst) wurde noch nicht gebaut und gegen einen echten Master gestartet, und auch der Paketmitschnitt oder
das Erreichen eines Masters aus einem Container heraus in einem echten Netzwerk nicht. Betrachten Sie ihn als ungetestet, bis Sie den Agenten
auf Ihrem eigenen Aufbau unter *Standorte* erscheinen gesehen haben, dieselbe ehrliche Lücke wie oben beim Collector.

## Echte Fehler, gefunden durch tatsächliches Bauen und Ausführen (nicht durch Ansehen)

* Eine Zeile in `.dockerignore`, die Laufzeitartefakte ausschließen sollte (`data/`), schloss auch
  `data/vulndata.json` aus, eine erforderliche *Quell*datei (per `include_str!` in die Binärdatei eingebunden) — der Build
  schlug schlicht fehl, bis dies eingeengt wurde.
* `Serve.listen` (vom Dienst `demo` verwendet) hatte keine Bindung `env = "DENIS_LISTEN"`, anders als
  `Run.listen` — das Setzen der Umgebungsvariable tat stillschweigend nichts, und die Konsole band sich weiter
  an `127.0.0.1` im Container, über den veröffentlichten Port nicht erreichbar. Behoben in
  `src/main.rs`, passend zur bestehenden Konvention von `Run`.
* `DENIS_NO_TLS=1` war kein gültiger Wert: `denis run` weigerte sich zu starten, bis das Dockerfile `true` verwendete. Ab 4.10.1 nimmt jede
  Ein/Aus-Einstellung `true`, `1`, `yes` oder `on` und `false`, `0`, `no`, `off` oder nichts.

Keiner davon wäre beim Lesen des Dockerfiles aufgefallen; alle drei zeigten sich erst beim
tatsächlichen Bauen des Images und Starten eines Containers daraus.

## Umgebungsvariablen

Jeder Schalter von `denis run`/`denis serve` mit einer Bindung `env = "DENIS_..."` funktioniert hier (siehe
den Hinweis in `docs/deployment.md` zur Umgebungsdatei von `install.sh` für dieselbe Konvention). Zwei werden
vom Image selbst gesetzt und können überschrieben werden:

| Variable | Standard des Images | Bedeutung |
|---|---|---|
| `DENIS_NO_TLS` | `true` | Unverschlüsseltes HTTP statt des eingebauten HTTPS (ein vom Container erzeugtes selbstsigniertes Zertifikat bringt hinter einem Reverse Proxy meist mehr Reibung, als es wert ist). Entfernen Sie den Wert (`environment: {DENIS_NO_TLS: ""}`), um dasselbe HTTPS zu erhalten wie eine Bare-Metal-Installation. Betrifft nur den Dienst `denis` (Mitschnitt) — `serve` (der Dienst `demo`) verwendet überhaupt nie TLS. |
| `DENIS_LISTEN` | `0.0.0.0:8080` | Die Adresse, an die DENIS im Container bindet. Ändern Sie beim Dienst `demo` stattdessen den *veröffentlichten* Port in `docker-compose.yml`; bei `denis` (Host-Networking, keine Portzuordnung) ist dies der tatsächliche Port, unter dem er erreichbar ist. |
| `DENIS_DB` | `/data/denis.db` | Wo das Entrypoint-Skript DENIS die Datenbank halten lässt — passt zum Volume-Mount, kein Grund, sie zu ändern. |

## Selbst bauen

```bash
docker build -t denis:local .
```

Mehrstufig, mit [`cargo-chef`](https://github.com/LukeMathWalker/cargo-chef), sodass eine Änderung am
Quellcode von DENIS nicht jedes Mal das Neukompilieren des gesamten Abhängigkeitsbaums erzwingt —
nur der erste Build (oder eine Änderung an `Cargo.lock`) zahlt diesen Preis.

<!-- source-sha256: 5bc392d36ef889ab056520dba92cc648cd1e0cd2e66a2c00524307c01a53e919 -->
