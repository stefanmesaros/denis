# Bereitstellung und Administration

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/deployment.md).*

## Ports und Prozesse

| Zweck | Standard | Hinweise |
|---|---|---|
| Web-Oberfläche + API | `127.0.0.1:8080` | HTTPS (von DENIS erstelltes Zertifikat), Anmeldung erforderlich; nur dieser Rechner. `--listen` / `DENIS_LISTEN` ändert das |
| Agenten-Annahme | *aus* | einschalten mit `--ingest-listen 0.0.0.0:8081`; Bearer-Token je Agent |
| RADIUS-Accounting-Empfänger (4.6.0, Experimentell) | *aus* | ein UDP-Port, der nur Accounting-Datensätze empfängt (1813 ist der Port, den der Standard nennt); wird unter *Netzwerk → Anmeldungen → Einrichtung* eingerichtet, keine Standardadresse, Ihre Firewall muss die Zugangsgeräte durchlassen: [RADIUS-Accounting](radius-accounting.md) |

DENIS ist eine einzige Programmdatei. `denis run` ist das ganze System für ein Netzwerk (Kollektor, Erkennung, Oberfläche). Für zusätzliche Standorte fügen Sie
`denis agent`-Prozesse hinzu.

## Der erste Bildschirm: der Einrichtungsassistent

Bei einer neuen Installation ist der erste Menüpunkt eines Administrators der **Einrichtungsassistent** (`#start`). Seit 4.6.0 ist er eine einzige Seite: Der
Schnellstart aus 4.4 und die Checkliste des Einrichtungsassistenten sind zusammengeführt. Er fragt, woher DENIS Ihr Netzwerk bekommt, zeigt dann eine
Checkliste und einen ersten Blick. Alte Adressen (`#setup`, `#setup-guide`, `#quickstart`) öffnen dieselbe Seite. Siehe
[Schnellstart](quickstart.md#2a-der-einrichtungsassistent-ihr-erster-blick-auf-das-netzwerk).

## Installation auf einem Linux-Server (ein dauerhafter Dienst)

Sie brauchen keinen Compiler. Das Installationsskript lädt das Programm aus dem GitHub-Release, **prüft seine Signatur
und Prüfsumme**, richtet es als Dienst ein (systemd, oder OpenRC auf Alpine) und sagt Ihnen, wo Sie es öffnen.

**Unterstützte Systeme:** Linux auf x86-64 und ARM64 mit **systemd** (Ubuntu, Debian, Raspberry Pi OS, RHEL-Familie,
Fedora, Arch, ...) oder **OpenRC** (Alpine). Es gibt zwei Builds des Programms, und das Installationsskript wählt einen aus:

* Debian, Ubuntu und Raspberry Pi OS erhalten den gewöhnlichen Build (`denis-*-unknown-linux-gnu`). Er verwendet das libpcap des Systems
  (`libpcap.so.0.8`), das das Installationsskript bei Bedarf mit `apt-get` hinzufügt.
* Alpine und jedes andere Linux erhalten den **statischen Build** (`denis-*-unknown-linux-musl`, ab 4.1.1): libpcap und die C-Bibliothek
  sind eingebaut, sodass nichts weiter installiert wird und er unabhängig davon läuft, welches libpcap das System hat (oder ob es keines hat).
  `--static` nimmt ihn auch auf Debian oder Ubuntu.
* **Hochverfügbarkeit** (ein zweiter Knoten auf einer gemeinsamen PostgreSQL-Datenbank) braucht den PostgreSQL-Build: Ab 4.2.1 ist jedem Release ein fertiger PostgreSQL-Build beigefügt (`denis-pg-x86_64-unknown-linux-musl`, `denis-pg-aarch64-unknown-linux-musl`): statisch, signiert wie die anderen, sodass nichts gebaut werden muss. `sudo bash install.sh --postgres` installiert ihn, und er aktualisiert sich selbst auf den PostgreSQL-Build jedes neuen Releases. `denis --version` endet auf `(postgresql)`, wenn es dieser Build ist. Siehe [Hochverfügbarkeit](high-availability.md).

Auf einem System ohne systemd und ohne OpenRC hält das Installationsskript an und schlägt `--no-service` vor (unten).

Eine Zeile, als Benutzer, der sudo verwenden darf (als root lassen Sie das erste Wort weg):

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install
```

Es sagt unterwegs, was es tut („downloading the installer“, „verifying the signature of the release“, „OK, the installer of
release 4.10.1 is signed with the DENIS release key“, „installing“), und hält beim ersten Schritt, der fehlschlägt, mit einem Satz an,
bevor irgendetwas ausgeführt oder geändert wird.

**Was geprüft wird (4.10.1).** Es lädt `install.sh`, `SHA256SUMS` und `SHA256SUMS.sig` des Releases in einen privaten Ordner,
der danach entfernt wird. Die Ed25519-Signatur der Liste muss mit einem DENIS-Release-Schlüssel erstellt sein, und `install.sh` muss
den SHA-256 haben, den die Liste angibt. Die Schlüssel stehen in dem Befehl selbst (die zwei langen Wörter nach `for k in`: der Hauptschlüssel und
der [Reserveschlüssel](updates.md#die-zwei-release-schlüssel)), sodass nichts Heruntergeladenes seinen eigenen Schlüssel mitbringen kann: Eine auf GitHub geänderte Datei wird abgelehnt. Worauf Sie vertrauen, ist der Ort, von dem Sie den Befehl
kopieren: diese Seite oder Ihre DENIS-Konsole, deren Programm dieselben Schlüssel trägt. Das Installationsskript prüft dann das Programm auf dieselbe Weise.
Ein Befehl, den die Konsole erzeugt, nennt außerdem sein Release und lehnt die signierte Liste eines anderen ab. Dieser hier nimmt das
neueste Release und sagt, welches er bekommen hat: Dass GitHub wirklich das neueste anbietet, wird durch die Signatur nicht bewiesen.

Er braucht `bash`, `curl` und **OpenSSL 3** (Ubuntu 22.04, Debian 12, RHEL 9 oder neuer). Mit einem älteren OpenSSL hält er mit „the
signature is wrong, or OpenSSL 3 is missing here to check it“ an: Laden Sie `install.sh`, `SHA256SUMS` und
`SHA256SUMS.sig` auf einem anderen Rechner herunter, prüfen Sie sie dort wie unten, kopieren Sie `install.sh` herüber und führen Sie
`sudo bash install.sh --no-signature-check` aus (das Programm wird dann nur anhand seines SHA-256 geprüft). Optionen des Installationsskripts stehen am Ende
der Zeile, nach `denis-install`: `... denis-install --postgres`.

**Alpine:** Das Installationsskript ist ein Bash-Skript und lädt mit curl herunter; fügen Sie diese also zuerst hinzu und führen Sie dann die Zeile oben als root ohne `sudo` aus:

```sh
apk add bash curl openssl
```

Es schreibt `/etc/init.d/denis` (überwacht von OpenRCs `supervise-daemon`, beim Booten im Runlevel `default` gestartet), protokolliert nach `/var/log/denis/denis.log` und gibt dem Prozess des Benutzers `denis` über OpenRC die beiden Capture-Capabilities (`capabilities=`, OpenRC 0.45 oder neuer, damit die Konsole das Programm weiterhin aktualisieren kann). Bei einem älteren OpenRC gibt es die Capabilities stattdessen der Programmdatei mit `setcap` (und installiert bei Bedarf `libcap-setcap`); Aktualisierungen laufen dann über das Installationsskript, weil die Konsole keine Datei ersetzt, die Capabilities trägt, und nur root und der Benutzer `denis` dürfen diese Datei ausführen (seit 4.10.1), weil sie ihre Capabilities an jeden gibt, der sie startet. Verwalten Sie es mit `rc-service denis status|restart|stop`.

Die Protokolldateien unter Alpine begrenzen sich nicht selbst. Das Installationsskript schreibt dafür `/etc/logrotate.d/denis` (seit 4.10.1: wöchentlich oder
ab 50 MB, vier alte Dateien werden behalten); es wirkt, wenn logrotate vorhanden ist: `apk add logrotate`.

**Der Benutzer `denis`.** Der Dienst läuft als Systembenutzer dieses Namens. Wenn das Konto einer Person bereits `denis` heißt
(eine Benutzernummer ab 1000 und eine Login-Shell), hält eine Erstinstallation an und ändert nichts (seit 4.10.1): Der Dienst würde
sonst seine Datenbank und seinen Schlüssel mit dieser Person teilen. Eine Installation, die bereits so läuft, wird weiterhin aktualisiert, und
`--uninstall --purge` lässt das Konto unberührt.

**Prüfen Sie das Installationsskript von Hand und lesen Sie es, bevor Sie es ausführen** (Releases ab 4.1.1 führen `install.sh` in der signierten `SHA256SUMS` auf). Die Zeile oben führt dieselbe Prüfung durch. In Bash, mit den zwei Release-Schlüsseln aus `src/update_key.rs` (dieselben Schlüssel, die das Installationsskript mitbringt; eine Signatur mit einem der beiden ist gültig):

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

Was Sie am Ende sehen (Beispiel):

```
==> Signature OK (signed with the DENIS release key)
==> Checksum OK
==> DENIS 2.51.0 is running
    Open   https://192.168.1.20:8443
    Sign in as   admin   with the one-time password below (you must change it at first sign-in):
      xxxxxxxxxxxxxxxxxxxx
    (kept in /var/lib/denis/first-admin-password, readable by denis and root only, until you change it)
```

Öffnen Sie die Adresse in einem Browser. Er warnt einmal vor dem Zertifikat (DENIS hat sein eigenes erstellt; siehe
[HTTPS](#die-oberfläche-sicher-erreichen-https-ist-standardmäßig-an), um ihm zu vertrauen oder es zu ersetzen), melden Sie sich dann als `admin` mit dem
Einmalpasswort an und wählen Sie ein eigenes. Das Installationsskript liest das Passwort aus `/var/lib/denis/first-admin-password`, einer
Datei, die nur der Benutzer `denis` und root lesen können (Modus 0600); DENIS schreibt es nie ins Journal oder in ein Protokoll. Die Datei wird
entfernt, sobald Sie das Passwort ändern (eine Datei, deren Passwort nicht mehr funktioniert, wird ebenfalls beim nächsten Start entfernt). Verloren?
`sudo -u denis denis user reset admin --db /var/lib/denis/denis.db`.

**Was das Installationsskript ändert**, und nichts sonst: das Programm unter `/usr/local/lib/denis/denis` (im Besitz des Benutzers `denis`, damit es sich später selbst aktualisieren kann — siehe *Aktualisieren* unten) mit dem Befehl `/usr/local/bin/denis` (ab 4.10.1 ein Link auf das kleine Skript `/usr/local/libexec/denis-command`, das root gehört und das Programm als Benutzer `denis` ausführt, wenn root es aufruft: Dieser Benutzer kann das Programm ersetzen, also führt root es nie aus, und an einem Terminal bekommt es ein eigenes; verwenden Sie als root diesen Befehl statt `sudo -u denis`, das ohne `use_pty` in sudo das Terminal von root mit dem Programm teilt; eine Datei, die Sie nennen, muss eine sein, die dieser Benutzer lesen oder schreiben kann), den Systembenutzer `denis`, den Dienst `/etc/systemd/system/denis.service`, `/etc/denis/env` (Ihre Einstellungen) und `/var/lib/denis` (die Daten). Ab Release 4.8.0 legt es mit systemd außerdem den Host-Helfer auf die Festplatte, **ausgeschaltet** (eine root gehörende Kopie des Programms in `/usr/local/libexec/denis/` und die Units `denis-host-helper.socket` und `.service`, keine davon aktiviert oder gestartet, sowie die Boot-Unit für den Rückweg einer Adressänderung, `denis-host-helper-revert.service`, ebenfalls ausgeschaltet; siehe [Den Computer betreuen](host-care.md)). Es rührt weder Firewalls noch andere Dienste an und übernimmt nie einen Port, der in Benutzung ist.

**Ports.** Die Konsole lauscht auf **8443** auf allen Adressen oder auf dem nächsten freien Port, wenn dieser belegt ist (8080, der
„übliche“ Port, wird oft von etwas anderem verwendet, deshalb startet DENIS auf einem Server nicht dort). Wählen Sie selbst mit
`--port 9000`. `--local-only` lauscht nur auf `127.0.0.1` (ab 8080 aufwärts), zur Nutzung über einen SSH-Tunnel:
`ssh -L 8443:localhost:8443 you@server`, dann `https://localhost:8443`. Wählen Sie einen bereits benutzten Port,
hält das Installationsskript an, bevor es etwas ändert, und sagt das. Ist eine Firewall an (`ufw`), nennt Ihnen das Installationsskript den einen
Befehl, der den Port öffnet; es führt ihn nicht aus.

| Option | Bedeutung |
|---|---|
| `--version v2.51.0` | dieses Release statt des neuesten installieren |
| `--port N` | Port der Konsole |
| `--local-only` | nur auf diesem Rechner lauschen |
| `--name NAME` | ein weiterer Name oder eine weitere Adresse, die das Zertifikat abdecken muss (wiederholbar); Adresse und Name des Rechners werden automatisch hinzugefügt |
| `--dry-run` | herunterladen und prüfen, nichts ändern (kein root nötig): ein sicherer Weg, es auszuprobieren |
| `--no-service` | das Programm, den Benutzer `denis`, `/etc/denis/env` und den Datenordner installieren, aber keinen Dienst (siehe unten) |
| `--static` | den statischen Build auch auf Debian oder Ubuntu nehmen |
| `--postgres` | den PostgreSQL-Build nehmen (`denis-pg-*`, statisch; Release 4.2.1 oder neuer; nur Master), für [Hochverfügbarkeit](high-availability.md). Erforderlich, wenn das Installationsskript erneut auf einer PostgreSQL-Installation ausgeführt wird (auch um eine von Hand gebaute aus 4.2.0 oder früher umzustellen: verwenden Sie dafür nicht den Aktualisieren-Knopf der Konsole). Behalten Sie die Datenbankadresse in `/etc/denis/env` (`DENIS_DATABASE_URL`), nicht in der Dienstdatei, die das Installationsskript neu schreibt. Aktualisierungen brauchen `pg_dump` (den PostgreSQL-Client der Version Ihres Servers) |
| `--standard` | den Standard-Build nehmen, obwohl ein PostgreSQL-Build installiert ist (er lehnt `--database-url` ab) |
| `--no-signature-check` | nur SHA-256 prüfen, für ein System, dessen `openssl` für Ed25519 zu alt ist |
| `--uninstall` | Programm und Dienst anhalten und entfernen (auch die Units und die Kopie des Host-Helfers), **Daten behalten** |
| `--uninstall --purge` | außerdem die Daten (und `/var/lib/denis-host-helper` des Host-Helfers sowie seine Opt-in-Datei `/etc/denis-host-helper/allow-shutdown`), die Einstellungen und den Benutzer `denis` löschen. Was DENIS auf einer anderen Festplatte aufbewahrt, bleibt und wird benannt. Ist hier auch ein entfernter Agent installiert, bleiben das Programm, der Benutzer `denis` und die Dateien des Agenten erhalten (4.10.1) |
| `--uninstall --purge --purge-storage` | außerdem die Ordner von DENIS auf anderen Festplatten löschen (4.10.0). Bricht ab, bevor etwas entfernt wird, wenn eine der Festplatten nicht eingehängt ist |
| `--storage FOLDER` | einen Ordner auf einer anderen, eingehängten Festplatte für die Daten oder die Backups vorbereiten (4.10.0): siehe [Die Festplatte vorbereiten](operations.md#die-festplatte-vorbereiten-installsh---storage-4100). Ist bereits DENIS 4.10.0 oder neuer installiert, wird nichts heruntergeladen oder aktualisiert |

**Ohne Dienst (`--no-service`).** Für ein System ohne systemd und ohne OpenRC oder um DENIS unter Ihrem eigenen
Supervisor (runit, s6, supervisord, ein Container) zu betreiben. Das Installationsskript prüft und installiert das Programm wie gewohnt, legt
den Benutzer `denis`, `/etc/denis/env` (für die Gruppe `denis` lesbar, weil das Programm die Datei selbst liest) und
`/var/lib/denis` an, gibt der Programmdatei mit `setcap` die Capture-Capabilities und gibt den Befehl zum Starten aus:

```sh
su -s /bin/sh denis -c 'exec /usr/local/libexec/denis-with-settings /etc/denis/env /usr/local/lib/denis/denis run --db /var/lib/denis/denis.db'
```

Der erste Start schreibt das einmalige `admin`-Passwort nach `/var/lib/denis/first-admin-password` (Modus 0600) und sagt, wo es liegt. Die Konsole kann keine Programmdatei aktualisieren, die Capabilities trägt, aktualisieren Sie also, indem Sie `bash install.sh --no-service` erneut ausführen (DENIS vorher anhalten, danach starten). Nur root und der Benutzer `denis` dürfen diese Datei ausführen (seit 4.10.1). `--agent --no-service` macht dasselbe für einen entfernten Agenten (`denis agent --db /var/lib/denis-agent/agent.db`).

**Eine Einstellung später ändern** (Port, zusätzliche Zertifikatsnamen, Warnungs-Webhook…): Bearbeiten Sie `/etc/denis/env` und führen Sie `sudo systemctl restart denis` aus (OpenRC: `rc-service denis restart`). Jede Option von `denis run`, die einen Umgebungsnamen hat, kann dort stehen, zum Beispiel `DENIS_LISTEN=0.0.0.0:9443`, `DENIS_TLS_NAMES=denis.example.lan`, `DENIS_WEBHOOK=…`, `DENIS_NO_UPDATE_CHECK=1`. Eine Ein/Aus-Einstellung nimmt `1`, `true`, `yes` oder `on` und `0`, `false`, `no`, `off` oder nichts (vor 4.10.1 nur `true` und `false`: Jeder andere Wert hinderte DENIS am Start). Die Datei ist nur für root lesbar. Nennt `DENIS_LISTEN` die eigene Adresse des Rechners (nicht `0.0.0.0`) und liegt diese Adresse beim Start von DENIS noch auf keiner Schnittstelle (ein spät aktiver Link oder DHCP), bindet Linux sie trotzdem (`IP_FREEBIND`), und das Protokoll sagt das; die Konsole antwortet, sobald die Adresse erscheint. DENIS sucht alle 30 Sekunden nach der Adresse: Ist sie nach 5 Minuten nicht erschienen (meist ein Tippfehler in `DENIS_LISTEN`), sagt das Protokoll das als Fehler, und die Zustandsseite warnt, bis sie erscheint. Der Port für Agenten (`--ingest-listen`) und der Standby-Knoten eines Paars werden auf dieselbe Weise gebunden; nur das Protokoll sagt, dass ihre Adresse fehlt. Auf anderen Systemen hält DENIS mit „address not available“ an.

Die Verwaltungsadresse kann nur dann aus der Konsole geändert werden (4.8.0, Experimentell, [Den Computer betreuen](host-care.md#die-verwaltungsadresse)),
wenn DENIS auf allen Adressen lauscht (`DENIS_LISTEN=0.0.0.0:<port>` oder `[::]:<port>`): Die Änderung bleibt nur erhalten, wenn
in einer an der neuen Adresse geöffneten Konsole auf Behalten gedrückt wird, und DENIS muss dort antworten. Nennt `DENIS_LISTEN` die alte
Adresse oder Loopback hinter einem Reverse Proxy, wird die Änderung abgelehnt und am Rechner selbst vorgenommen.

**Aktualisieren.** Die Konsole sagt Administratoren, wenn eine neue Version existiert (Einstellungen → System → Aktualisierungen oder das Banner unter der Kopfzeile), und **installiert sie selbst** mit einem Klick — ohne root, weil `/usr/local/lib/denis` dem Benutzer `denis` gehört (`ReadWritePaths` ist die eine Ausnahme, die `ProtectSystem=strict` zulässt). Sie sichert die Datenbank zuerst nach `/var/lib/denis/backups/` und behält das alte Programm als `/usr/local/lib/denis/denis.previous`. Wollen Sie es lieber selbst steuern oder sind ohne Netzzugang (air-gapped): Führen Sie stattdessen das Installationsskript erneut aus (`sudo bash install.sh`, nachdem Sie das neueste heruntergeladen haben; bei einer PostgreSQL-Installation fügen Sie `--postgres` hinzu; ohne es hält das Installationsskript an, statt den Build zu ersetzen, wenn es die Installation erkennt, siehe [Hochverfügbarkeit](high-availability.md)) — dasselbe Backup, dasselbe Ergebnis (in PostgreSQL liegende Daten sichert das Installationsskript nicht: erstellen Sie zuerst ein `pg_dump`). Es geht nicht von selbst auf eine ältere Version zurück: Ist das als neuestes angebotene Release älter als das installierte, hält es an, und `--version vX.Y.Z` ist der Weg, absichtlich zurückzugehen (seit 4.10.1). Das neue Programm wird neben das alte geschrieben, bevor der Dienst angehalten wird; kann das Installationsskript danach nicht fertig werden (volle Festplatte, verlorene Verbindung), setzt es das vorherige Programm zurück und startet den Dienst wieder (seit 4.10.1). Eine Installation aus der Zeit, bevor es das gab (das Programm direkt unter `/usr/local/bin/denis`, im Besitz von root, für den Dienstbenutzer nicht schreibbar), braucht **einmal** `sudo bash install.sh`, um in den neuen Aufbau umzuziehen (dabei werden auch `ExecStart`/`ReadWritePaths` der systemd-Unit aktualisiert, was nur root kann); jede Aktualisierung danach kann die mit einem Klick sein. Angeboten werden nur stabile Releases, sofern ein Administrator nicht Vorabversionen (Release-Kandidaten, für Tester; siehe [Aktualisierungen](updates.md#vorabversionen-für-tester)) zulässt. Ist GitHub nicht erreichbar, werden dieselben signierten Dateien von `usedenis.com` geholt, was abgeschaltet werden kann. Entfernte Agenten werden von der Seite **Standorte** aus aktualisiert, standardmäßig von Hand: siehe [Entfernte Agenten aktualisieren](updates.md#entfernte-agenten-aktualisieren).

**Wenn etwas nicht stimmt.** `systemctl status denis` und `journalctl -u denis -n 30` sagen, was passiert ist (OpenRC:
`rc-service denis status` und `tail -n 30 /var/log/denis/denis.log`). Das Übliche:

* *`Address already in use`* bedeutet, dass der Port in `/etc/denis/env` belegt wurde, nachdem das Installationsskript ihn gewählt hatte (ein anderes Programm
  startete, oder Sie haben ihn verschoben). DENIS beendet sich, ändert sonst nichts, und systemd versucht es fünfmal in zwei Minuten und
  lässt den Dienst dann als *failed* stehen. Setzen Sie ein freies `DENIS_LISTEN` in `/etc/denis/env`, dann
  `sudo systemctl reset-failed denis && sudo systemctl restart denis`. `ss -ltnp` zeigt, wer einen Port belegt.
* *Keine Geräte*: siehe [Fehlerbehebung](troubleshooting.md).

### Ohne das Installationsskript

Dasselbe von Hand (gezeigt für x86-64; die ARM64-Datei ist `denis-aarch64-unknown-linux-gnu`; für den statischen Build
nehmen Sie `denis-x86_64-unknown-linux-musl` und lassen das libpcap-Paket weg):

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

(`SHA256SUMS.sig` ist eine Ed25519-Signatur von `SHA256SUMS`; das Installationsskript prüft sie mit den Release-Schlüsseln des Projekts. Um sie selbst zu prüfen: Die Schlüssel stehen in `src/update_key.rs`, und `openssl pkeyutl -verify -rawin` prüft sie. Ab 4.6.1 ist die erste Zeile von `SHA256SUMS` `# denis-release <version>`, mit dem Rest signiert: Prüfen Sie, dass sie das Release nennt, das Sie heruntergeladen haben. `sha256sum -c` überspringt sie als Kommentar; das Installationsskript lehnt eine Liste ab 4.6.1 ab, die nicht das angeforderte Release nennt.)

Oder **aus dem Quellcode bauen** (braucht [Rust](https://rustup.rs)): `sudo apt install build-essential libpcap-dev`,
`cargo build --release` (der statische Build: [unten](#das-statische-programm-selbst-bauen)), `sudo install -m755 -o denis -g denis target/release/denis /usr/local/lib/denis/denis`
(nach den Schritten `useradd`/`install -d` oben), dann die Dienstschritte oben.

Der Dienst läuft als unprivilegierter Benutzer `denis` nur mit den Capabilities, die der Paketmitschnitt braucht
(`CAP_NET_RAW`, `CAP_NET_ADMIN`; `setcap` ist nicht nötig), und behält seine Daten in `/var/lib/denis`. Die Syntax der Unit ist mit
`systemd-analyze verify` geprüft; lesen Sie die Kommentare am Anfang von `packaging/denis.service`.

Das Administratorpasswort des ersten Starts wird nach `first-admin-password` im Datenordner geschrieben, nur für den
Dienstbenutzer lesbar (Modus 0600): Lesen Sie es mit `sudo cat /var/lib/denis/first-admin-password` oder führen Sie
`sudo -u denis denis user reset admin --db /var/lib/denis/denis.db` für ein neues aus. Das Journal zeigt nur, wo die
Datei ist, nie das Passwort (ein DENIS vor 4.7.0 gab es im Journal aus). Das Passwort muss bei der
ersten Anmeldung geändert werden, und die Datei wird dann entfernt; eine Datei, deren Passwort niemanden mehr anmeldet (nach
`denis user reset` oder aus einer früheren Datenbank übrig), wird beim nächsten Start entfernt. Eine Installation, die ihren
Administrator schon hat, bekommt keine Datei. Der erste Administrator jedes Mandanten bekommt eine eigene Datei im Datenordner dieses Mandanten
(`<data folder>/tenants/<tenant>/first-admin-password`). Unter Windows hat die Datei keine Modusbits: Sie übernimmt die
Berechtigungen des Datenordners, den `install.ps1` auf Administratoren und SYSTEM beschränkt (so gut wie möglich: ein Datenordner
mit weiteren Berechtigungen gibt der Datei dieselben).

### Das statische Programm selbst bauen

Die Release-Dateien `denis-x86_64-unknown-linux-musl` und `denis-aarch64-unknown-linux-musl` sind mit der C-Bibliothek musl
und eingebundenem libpcap gebaut. Sie brauchen nichts Installiertes und laufen auf Alpine, Debian, RHEL, Arch, Systemen mit
`libpcap.so.1` oder ganz ohne libpcap. Sie werden in einem Alpine-Container gebaut, sodass nur Docker nötig ist. Das Skript liegt im Quellbaum eines Releases (nicht
in den Release-Dateien):

```bash
tools/build-musl.sh                              # -> ./denis-<arch>-unknown-linux-musl (this machine's CPU type)
tools/build-musl.sh --smoke ./denis-aarch64-unknown-linux-musl   # run it in a clean alpine container
FEATURES=postgres tools/build-musl.sh            # the PostgreSQL flavour -> ./denis-pg-<arch>-unknown-linux-musl
```

Was das Skript im Container `rust:1-alpine` tut (im Skript per Digest festgelegt; der Release-Workflow führt dasselbe Skript aus):

```sh
apk add gcc musl-dev libpcap-dev pkgconf linux-headers file   # libpcap-dev includes the static libpcap.a
export RUSTFLAGS="-C target-feature=+crt-static"           # link the C library in
export PKG_CONFIG_ALL_STATIC=1                             # make the pcap crate link libpcap.a, not libpcap.so
cargo build --release --locked --target "$(uname -m)-unknown-linux-musl"
file target/.../denis                                      # must say "static-pie linked" (or "statically linked")
```

`--smoke` startet das Ergebnis in einem schlichten `alpine:latest`-Container ohne zusätzliches Paket: `denis --version`,
`denis interfaces`, dann `denis run --passive-only`, bis `/api/health` antwortet.

Der Build ist für die CPU des Rechners (oder der Docker-VM), auf dem er läuft: Ein Apple-Silicon-Mac erzeugt die ARM64-Datei. Die
x86-64-Datei erzeugt der Release-Workflow auf einem x86-64-Runner (oder lokal mit `docker run --platform linux/amd64`,
emuliert und langsam). Der Release-Build des Crates `denis` braucht etwa 3 GB Arbeitsspeicher; geben Sie Docker so viel oder Swap.

## Die Oberfläche sicher erreichen: HTTPS ist standardmäßig an

DENIS liefert die Konsole **und den Agenten-Port von Haus aus über HTTPS** aus. Beim ersten Start erstellt es eine kleine
Zertifizierungsstelle („DENIS local CA“) und ein Serverzertifikat für `localhost`, den Namen und die Adressen dieses Rechners
(und jeden `--tls-name`). Das Zertifikat gilt etwa zwei Jahre und wird **automatisch erneuert**, bevor es abläuft oder
wenn der Rechner eine neue Adresse bekommt. Seit 4.11.0 haben eine neue Zertifizierungsstelle und ihr Zertifikat
ECDSA-P-384-Schlüssel; eine vorhandene Zertifizierungsstelle bleibt, mit Zertifikaten ihrer eigenen Art, es muss also
nichts erneut als vertrauenswürdig eingestuft werden. Nur TLS 1.2/1.3, mit dem
[Post-Quanten-Schlüsselaustausch](security.md) für jeden, der ihn anbietet, HTTP/2 angeboten, das Sitzungscookie als
`Secure` markiert und
`__Host-denis_session` genannt ([Einzelheiten](security.md#das-sitzungscookie-4100)).

Die Zertifizierungsstelle kann nur für diese Konsole bürgen: Sie wird mit X.509-Namensbeschränkungen erstellt, die sie auf die eigenen Hostnamen der Konsole (und deren Subdomains) sowie auf private, Loopback-, Link-Local- und Carrier-Grade-NAT-Adressen beschränken (plus jede öffentliche Adresse, die der Rechner hat oder mit der er benannt ist). Selbst wer später `tls/ca.key` kopiert, kann damit gegenüber einem Browser, der der CA vertraut, keine andere Website vortäuschen. Ein neuer `--tls-name`, ein neuer Name des Rechners oder eine neue öffentliche Adresse außerhalb dieser Namen lässt DENIS **keine** neue Zertifizierungsstelle erstellen (seit 4.10.1; vorher wurde innerhalb einer Stunde eine erstellt, und jeder Agent, der die alte festlegte, hörte auf zu berichten): Das Zertifikat wird ohne ihn ausgestellt, und das Protokoll und die Zustandsseite (`tls_names_not_covered`) nennen, was fehlt. Um ihn abzudecken, löschen Sie `tls/ca.pem` und `tls/ca.key`, starten Sie neu, vertrauen Sie der neuen CA und geben Sie Agenten die neue Datei mit `--master-ca`. DENIS erstellt eine neue Zertifizierungsstelle von selbst nur, wenn es keine gibt oder wenn sie innerhalb eines Jahres abläuft, und behält die ersetzte als `ca.pem.previous` und `ca.key.previous`. Eine von einer früheren Version erstellte Zertifizierungsstelle hat keine Beschränkungen: Sie funktioniert weiter, und das Protokoll und die Zustandsseite warnen, bis Sie sie ersetzen (löschen Sie `tls/ca.pem` und `tls/ca.key`, starten Sie neu, vertrauen Sie der neuen CA und geben Sie Agenten die neue Datei mit `--master-ca`).

Öffnen Sie **https://localhost:8080** (oder die Adresse und den Port, die Sie in `DENIS_LISTEN` gesetzt haben). Browser kennen die DENIS-Zertifizierungsstelle nicht und warnen deshalb einmal. Zwei Wege, die
Warnung verschwinden zu lassen:

* **Der DENIS-CA einmal vertrauen**: *Einstellungen → Anmeldung & Sicherheit → HTTPS-Zertifikat → CA-Zertifikat herunterladen* (oder
  `tls/ca.pem` neben der Datenbank kopieren) und zum Vertrauensspeicher Ihres Browsers oder Betriebssystems hinzufügen. Von da an
  wird dem erzeugten Zertifikat vertraut, auch nach jeder automatischen Erneuerung.
* **Eigenes Zertifikat verwenden** (Let's Encrypt, Ihre Firmen-CA, ein gekauftes): *Einstellungen → Anmeldung & Sicherheit → HTTPS-Zertifikat → Eigenes
  Zertifikat verwenden …*, fügen Sie Kette und privaten Schlüssel ein. DENIS prüft, dass sie zusammengehören und gültig sind, und verwendet
  sie **sofort, ohne Neustart**. *Zurück zum erzeugten Zertifikat* macht es rückgängig.

Lieber Dateien? `denis run --tls-cert fullchain.pem --tls-key privkey.pem` verwendet stattdessen Ihre Dateien (alle 6 Stunden neu gelesen,
sodass ein erneuertes Zertifikat keinen Neustart braucht), und der Upload in der Konsole ist dann abgeschaltet. Zertifikate und Schlüssel liegen in
`tls/` neben der Datenbank (`--tls-dir`, um es zu verschieben); Schlüssel sind nur für den DENIS-Benutzer lesbar.

Agenten auf anderen Rechnern vertrauen dem Zertifikat des Masters mit `--master-ca`: Geben Sie ihnen die CA-Datei
(`tls/ca.pem`, aus der Konsole herunterladbar). Bei mehr als ein paar Agenten ist das Kopieren einer Datei auf
jeden Rechner der mühsame Teil — nicht die Erneuerung: Die CA selbst ist langlebig und ändert sich nicht,
wenn sich das eigene Zertifikat des Masters erneuert, sodass ein einmal eingerichteter Agent über jede spätere
Erneuerung hinweg weiterarbeitet, ohne noch einmal angefasst zu werden. Um das Kopieren der Datei selbst zu vermeiden, verwenden Sie `--master-ca-pem`
(oder `DENIS_MASTER_CA_PEM`) mit dem *Text* des Zertifikats statt eines Pfades — *Einstellungen → Anmeldung & Sicherheit → HTTPS-Zertifikat →
Für --master-ca-pem kopieren* legt ihn in die Zwischenablage, fertig zum Weitergeben über das,
was schon das Token jedes Agenten verteilt (ein Secrets-Manager, Ansible, cloud-init), ohne je Rechner
etwas Zusätzliches zu übertragen. Geben Sie entweder `--master-ca` oder `--master-ca-pem` an, nie beides.

Weil ein Listener, der nicht auf Loopback liegt, jeden `Host`-Namen annimmt, setzen Sie eine Firewall davor, wenn er
aus einem Netzwerk erreichbar ist, dem Sie nicht voll vertrauen.

**Reines HTTP (nur wenn etwas anderes TLS bereitstellt):** `--no-tls` liefert reines HTTP. Verwenden Sie es hinter einem Reverse Proxy
auf demselben Rechner oder mit einem SSH-Tunnel (`ssh -L 8080:localhost:8080 you@server`). Geben Sie reines HTTP **nicht** in einem
Netzwerk frei: Anmeldedaten und Sitzungscookie würden im Klartext darüber gehen.

**TLS-Reverse-Proxy auf demselben Rechner** (für eine gemeinsam genutzte Konsole). Beispiel mit Caddy (automatische Zertifikate):

```
denis.example.com {
    reverse_proxy 127.0.0.1:8080
}
```

Starten Sie DENIS mit `--no-tls --secure-cookies --public-url https://denis.example.com`. Solange die Oberfläche auf Loopback lauscht, lehnt DENIS jeden `Host`-Namen ab, den es nicht kennt (Schutz gegen DNS-Rebinding); `--public-url` sagt ihm, dass der öffentliche Name in Ordnung ist, und daran sind auch [Passkeys](security.md#passkeys) gebunden. Caddy gibt den ursprünglichen `Host` standardmäßig weiter; bei nginx verwenden Sie `proxy_set_header Host $host;` (wenn der öffentliche Port nicht 443 ist, `proxy_set_header Host $http_host;`, damit der Port weitergegeben wird) und `proxy_set_header X-Forwarded-For $remote_addr;` (DENIS verwendet den letzten `X-Forwarded-For`-Eintrag, um Anmeldeversuche je Client zu begrenzen und im Audit-Protokoll). Nennen Sie den Proxy in `DENIS_TRUSTED_PROXIES` oder `--trusted-proxy` (Adressen oder CIDR-Bereiche, durch Kommas getrennt): `--trusted-proxy 127.0.0.1` für einen Proxy auf diesem Rechner (seit 4.6.1 bei einer neuen Installation nötig; eine aktualisierte übernimmt den Header weiterhin ohne ihn von einem Proxy auf diesem Rechner, und die Zustandsseite bittet, ihn zu benennen) oder die Adresse eines Proxys auf einem anderen Rechner (ein Load Balancer). Ohne dies teilt sich jeder Client hinter dem Proxy dessen Adresse für die Anmeldebegrenzungen ([Sicherheit](security.md#anmeldegrenzen-und-sperren)).

Eine Änderung unter *Einstellungen, MSP* oder auf der Speicherseite wird nur von der eigenen Seite der Konsole angenommen: DENIS vergleicht den
`Origin` des Browsers mit dem `Host`, den der Proxy weitergibt, und seit 4.10.1 auch mit den in `--public-url` und
`--allowed-host` angegebenen Namen. Alles andere wird mit `cross_origin_refused` abgelehnt; passiert Ihnen das hinter einem Proxy, setzen Sie eines
der beiden.

## Benutzer und Rollen

Verwalten Sie Benutzer auf dem Reiter **Benutzer** (Administratoren) oder mit der CLI auf dem Server:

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

`denis user` arbeitet auf der SQLite-Datei (`--db`, `--data-dir` dafür, wo `secrets.key` liegt) oder bei einer PostgreSQL-Installation auf der Datenbank von `--database-url` (derselbe Wert wie bei `denis run`, das Passwort in `DENIS_DATABASE_PASSWORD`), sodass eine ausgesperrte Installation immer von der Shell des Hosts aus wiederhergestellt werden kann. Was er ändert, steht seit 4.10.1 im Audit-Protokoll unter den Aktionsnamen der Konsole (`user.create`, `user.reset_password`, `user.update`, `user.site_access`), mit `command line` und dem Namen des Kontos auf dem Host.

| Rolle | Darf |
|---|---|
| **viewer** | alles sehen, CSV exportieren, den Bericht öffnen |
| **editor** | + Geräte bearbeiten, Geräte hinzufügen/importieren, Warnungen bestätigen, Scans starten |
| **admin** | + Benutzer und Agenten-Token verwalten, das Audit-Protokoll ansehen, manuelle Geräte löschen |

Regeln: Neue und zurückgesetzte Passwörter sind einmalig und **müssen bei der ersten Anmeldung geändert werden**; Passwörter brauchen ≥ 12
Zeichen; fünf falsche Passwörter von einer Adresse sperren dieses Konto *für diese Adresse* 30 Sekunden (bei
wiederholten Fehlern verdoppelt, bis zu 15 Minuten; die genauen Grenzen und warum ein Fremder den Eigentümer nicht aussperren kann, stehen unter
[Sicherheit](security.md#anmeldegrenzen-und-sperren)); Sitzungen enden nach 12 h Inaktivität oder 7 Tagen; eine Passwortänderung meldet die anderen Sitzungen des Benutzers ab;
**der letzte aktive Administrator kann nicht entfernt oder herabgestuft werden**, und seit 4.3 auch nicht der letzte, der nicht auf
bestimmte Standorte beschränkt ist ([Standortadministratoren](tour.md#benutzer-administratoren)). Alles Sicherheitsrelevante steht im
Audit-Protokoll.

## Mehrere Standorte (Agenten)

### Der einfache Weg

1. Stellen Sie auf dem Master sicher, dass er Agenten annimmt: *Einstellungen → Erfassung → Netzwerkschnittstelle → Entfernte Agenten annehmen auf*
   (zum Beispiel `0.0.0.0:8081`), und starten Sie dann neu. Oder starten Sie ihn mit `denis run --ingest-listen 0.0.0.0:8081`.
2. Öffnen Sie den Reiter **Standorte** und drücken Sie **Agent hinzufügen**. Geben Sie dem Agenten eine ID (und, wenn Sie mögen, einen Namen und einen Standort; die ID `local` und IDs, die mit `demo-` beginnen, sind reserviert), und DENIS erstellt sein Token und zeigt die genauen Befehle mit der Adresse und dem CA-Zertifikat dieses Masters bereits ausgefüllt, fertig zum Kopieren: einen für Linux, einen für Docker und einen, um `denis agent` von Hand zu starten. Das Token wird nur einmal angezeigt.
3. Führen Sie den Linux-Befehl auf dem entfernten Rechner aus. Er sieht so aus (der Dialog füllt die Werte ein; das CA-Zertifikat folgt als Text nach `<<'PEM_…'`, einem zufälligen Trennzeichen). Das Installationsskript fragt dann nach dem Token: Fügen Sie es aus dem Dialog ein. Seit 4.1.1 steht das Token nicht in der Befehlszeile, wo andere Benutzer des Rechners es in der Prozessliste lesen könnten, und nicht im Shell-Verlauf (`DENIS_AGENT_TOKEN` in der Umgebung oder `--token-file FILE` funktionieren ebenfalls; `--token` funktioniert weiterhin). `denis run` und `denis agent` sagen in ihrem Protokoll, wenn ein Geheimnis (`--webhook`, `--token`, `--enroll-code`) auf der Befehlszeile statt in der Umgebung steht (seit 4.10.1).

![Standorte, Einzeilige Anmeldung: die Adresse, wie viele Agenten sowie eine optionale Bezeichnung und ein Standort](../../docs/img/sites-enroll.png)

![Der Anmeldecode, gezeigt mit einem Beispielcode: der einzeilige Befehl und dasselbe für andere Installationswege sowie die Agenten, die sich angemeldet haben](../../docs/img/sites-enroll-code.png)

```bash
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/download/v4.10.1; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); [ "$r" = 4.10.1 ] || no "the signed list is of release $r, not 4.10.1"; h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install --version v4.10.1 --agent --master https://MASTER:8081 --id branch-1 --name 'Branch office' --site Branch --flows --master-ca-pem - <<'PEM_7Q2K9XWA'
-----BEGIN CERTIFICATE-----
…
-----END CERTIFICATE-----
PEM_7Q2K9XWA
```

**Einzeilige Anmeldung (4.4).** Statt einer Agenten-ID und eines Tokens erstellen Sie einen Code: **Standorte, Einzeilige Anmeldung**. Wählen Sie, welche
Adresse des Masters in den Code kommt (die in Ihrem Netzwerk oder die öffentliche), wie viele Agenten er anmelden darf (1 oder eine
Zahl für eine ganze Flotte), und drücken Sie *Code erstellen*. Der Code gilt 24 Stunden und nur für so viele Agenten; jeder Agent bekommt ein
eigenes Token. Der Dialog zeigt den Befehl und dasselbe für cloud-init, EC2 user-data, Docker, Ansible und systemd sowie den laufenden
Zustand *Warten auf die Anmeldung des Agenten... Verbunden: <id>*, während Sie ihn ausführen:

```
sudo bash -c 'u=https://github.com/stefanmesaros/denis/releases/latest/download; d=$(mktemp -d) || exit 1; c() { rm -rf "$d"; }; trap c EXIT; no() { echo "DENIS: $1. Nothing was installed." >&2; exit 1; }; echo "DENIS: downloading the installer"; for f in install.sh SHA256SUMS SHA256SUMS.sig; do curl -fsSL -o "$d/$f" "$u/$f" || no "$f could not be downloaded"; done; echo "DENIS: verifying the signature of the release"; s=$(tr -d " \r\n" < "$d/SHA256SUMS.sig"); [[ $s =~ ^[0-9a-f]{128}$ ]] || no "the signature file is not a signature"; for ((i = 0; i < 128; i += 2)); do printf "\x${s:i:2}"; done > "$d/sig"; for k in q+dUYsit+x1MWqOdJeRDd9AMd0QvQjwvAc1R/sQOk44= J3j6PnAAWL0hkRaV4m0JYAyCfJAHXGw+3panexIOuvw=; do echo MCowBQYDK2VwAyEA$k | openssl base64 -d > "$d/key"; openssl pkeyutl -verify -pubin -inkey "$d/key" -keyform DER -rawin -in "$d/SHA256SUMS" -sigfile "$d/sig" > /dev/null 2>&1 && break; done || no "the signature is wrong, or OpenSSL 3 is missing here to check it"; r=$(sed -n "1s/^# denis-release //p" "$d/SHA256SUMS"); h=$(sha256sum < "$d/install.sh"); grep -qxF "${h%% *}  install.sh" "$d/SHA256SUMS" || no "the installer is not the one in the signed list"; echo "DENIS: OK, the installer of release $r is signed with the DENIS release key"; echo "DENIS: installing"; bash "$d/install.sh" "$@"' denis-install --agent --enroll dme1.…
```

Der Code trägt die Adresse des Masters und, bei einem Master mit eigener Zertifizierungsstelle, den SHA-256 dieses Zertifikats. Die Zeile prüft die Signatur und die Prüfsumme von `install.sh`, bevor sie es ausführt, mit den in der Zeile stehenden Release-Schlüsseln ([was geprüft wird](#installation-auf-einem-linux-server-ein-dauerhafter-dienst)), und hält an, wenn etwas nicht stimmt; die Befehle für cloud-init, EC2-User-Data, Ansible und Agent hinzufügen tun dasselbe. `install.sh` (das dann Signatur und Prüfsumme des Releases prüft) holt das Zertifikat von der Konsole des Masters, verwendet es nur, wenn sein SHA-256 der festgelegte ist, tauscht den Code gegen das dauerhafte Token des Agenten und schreibt es in `/etc/denis/agent.env` (Modus 600). Der Code steht in der Befehlszeile des Einzeilers, geben Sie ihn auf einem gemeinsam genutzten Rechner also stattdessen in der Umgebung (`sudo -E`, `DENIS_ENROLL_CODE`) oder in einer Datei (`--enroll-file FILE`). Das Agentenprogramm macht dasselbe von selbst, wenn es mit `DENIS_ENROLL_CODE` und ohne Token startet (Docker, systemd, Ansible): Es behält das Ergebnis unter `<data folder>/enrolled/` und ignoriert den Code danach. `denis agent-enroll` ist dieser Schritt für sich. **Widerrufen Sie den Code** im Dialog (oder `DELETE /api/enroll-codes/{id}`), um ihn vorzeitig zu beenden; bereits angemeldete Agenten behalten ihre Token. Ein Agent, der älter als 4.4 ist, verwendet einfach weiter Agent hinzufügen. Agent hinzufügen ist unverändert.

**Wenn eine Anmeldung abgebrochen wird (4.5.2).** Auf dem Master sind das Verbrauchen einer Verwendung des Codes, das Erstellen des Agenten-Tokens und das Schreiben des Audit-Eintrags
eine Datenbanktransaktion: Ein Absturz oder ein Fehler lässt alles oder nichts davon übrig, nie einen verbrauchten Code ohne Token. Geht
nur die *Antwort* verloren (eine abgebrochene Verbindung, ein Neustart des Masters in diesem Moment), wiederholt der Agent dieselbe Anfrage
(drei Versuche, mit demselben zufälligen Nachweis, den er für diesen einen Austausch erzeugt hat). Innerhalb von fünf Minuten nach dem ersten Versuch, und solange
das im ersten Versuch ausgegebene Token nie benutzt wurde, antwortet der Master erneut für dieselbe Agenten-ID mit einem **neuen** Token, widerruft das
erste und verbraucht keine zweite Verwendung des Codes. Nur das Token, das die Anmeldung ausgestellt hat, kann ersetzt werden: Ein seither von Hand
ausgestellter Zugang (zum Beispiel die Neuausstellung durch einen Administrator) wird vom alten Nachweis nie angerührt. Die fünf Minuten gelten auch, wenn der Ablauf des Codes
selbst in sie fällt (der Ablauf beendet nur neue Anmeldungen). Die erste Verwendung eines Tokens wird in derselben Datenbankanweisung festgehalten,
die prüft, ob es noch aktiv ist, sodass eine erste Anfrage und eine Wiederholung nicht beide gewinnen können. Auf dem Agenten wird der Nachweis vor der ersten Anfrage
in eine private Datei neben dem Zielordner geschrieben (`.enrolled.pending`, Modus 600, auf die Platte geschrieben) und nach der Veröffentlichung des Ergebnisses
entfernt, sodass derselbe nach einem Absturz oder Neustart erneut gestartete Agent die Anfrage mit demselben Nachweis wiederholt (ein Datensatz, der älter als
fünf Minuten ist oder zu einem anderen Code oder einer anderen ID gehört, wird nicht wiederverwendet); alles, was in den Ordner schreibt, läuft unter einer Sperrdatei
(`.enrolled.lock`), und einem zweiten Schreiber wird gesagt, er solle warten. Nach fünf Minuten, mit einem anderen Nachweis oder sobald das erste Token benutzt wurde, wird die Wiederholung
wie zuvor abgelehnt, und der Ausweg ist auch wie zuvor: diese ID unter **Standorte** widerrufen und löschen, dann erneut anmelden (eine weitere Verwendung des
Codes wird verbraucht). Auf dem Agenten wird das Ergebnis (`master`, `token`, `id`, `ca.pem` und ein `manifest` mit ihrem SHA-256) in einem
versteckten Ordner neben `enrolled/` aufgebaut und mit einem einzigen Umbenennen an seinen Platz verschoben, wobei das Manifest das Zeichen einer abgeschlossenen Anmeldung ist;
ein Ordner, der nicht zu seinem Manifest passt, wird als beschädigt gemeldet und nicht verwendet. Ein Ordner oder eine Datei darin, die ein Link ist oder
einem anderen Benutzer gehört, wird abgelehnt, und Berechtigungen werden nur je verengt (Ordner 700, Dateien 600). Ein von einer
früheren Version geschriebener Ordner (ohne Manifest) wird so angenommen, wie er war.

`install.sh --agent` lädt dasselbe signierte Release wie die Master-Installation und prüft Signatur und
Prüfsumme, bevor es etwas ändert. Dann installiert es das Programm auf dieselbe Weise, schreibt `/etc/denis/agent.env` (Modus
600, weil das Token darin steht), legt die CA nach `/etc/denis/ca.pem`, installiert den Dienst `denis-agent` und startet
ihn. Innerhalb etwa einer Minute erscheint der Agent unter **Standorte** auf dem Master. Einzelheiten:

* `--dry-run` lädt herunter, prüft und sagt, was es schreiben würde, ohne etwas zu ändern oder root zu brauchen.
* Es weigert sich, auf einem Rechner zu laufen, der bereits den Master ausführt (dasselbe Netzwerk würde zweimal überwacht); fügen Sie
  `--allow-master-here` hinzu, wenn Sie es wirklich so meinen.
* `--master-ca-pem FILE` nimmt stattdessen eine Datei; lassen Sie die Option weg, wenn der Master ein öffentlich vertrautes Zertifikat verwendet. `--master-ca-pem -` liest den Text von der Standardeingabe, was der Befehl dem Installationsskript überlässt.
* Eine reine `http://`-Adresse des Masters wird abgelehnt, sofern Sie nicht `--allow-plain-http` hinzufügen (ein VPN oder Tunnel, dem Sie vertrauen). Der
  Dialog fügt es nie für Sie hinzu: Er warnt, und Sie fügen die Option selbst hinzu.
* Der Agentenmodus braucht Release 4.1.0 oder neuer (auch ein Release-Kandidat von 4.1.0 zählt). Ohne `--version` nimmt das Installationsskript
  das neueste stabile Release; ein Release-Kandidat muss mit `--version` benannt werden, weil „latest“ Vorabversionen
  überspringt.
* Auf Alpine ist auch der Agent ein OpenRC-Dienst (`/etc/init.d/denis-agent`, Protokoll `/var/log/denis/denis-agent.log`) und
  der statische Build (der Agentenmodus auf Alpine braucht daher 4.1.1 oder neuer).
* Um Einstellungen später zu ändern, bearbeiten Sie `/etc/denis/agent.env` und führen `sudo systemctl restart denis-agent` aus (OpenRC:
  `rc-service denis-agent restart`), oder führen Sie
  das Installationsskript erneut mit dem neuen Token aus. Wird es nur mit `--agent` ausgeführt, aktualisiert es das Programm und behält die Einstellungen.
  `--agent --uninstall` entfernt den Dienst (`--purge` löscht außerdem seine Daten und Einstellungen).
* Docker: siehe [Docker, Einen entfernten Agenten betreiben](docker.md#einen-entfernten-agenten-betreiben).

### Von Hand

Auf dem Master:

```bash
denis run --ingest-listen 0.0.0.0:8081
denis agent-token issue --id branch-1 --label "Branch office"     # prints a token once
```

Am entfernten Standort:

```bash
DENIS_AGENT_TOKEN=dat_… denis agent --master https://MASTER:8081 --master-ca /etc/denis/ca.pem --id branch-1 --name "Branch office" --site Branch --flows
```

Die Einstellungen des Agenten können auch aus der Umgebung kommen (`DENIS_MASTER`, `DENIS_AGENT_TOKEN`, `DENIS_AGENT_ID`,
`DENIS_AGENT_NAME`, `DENIS_AGENT_SITE`, `DENIS_FLOWS`, `DENIS_MASTER_CA` oder `DENIS_MASTER_CA_PEM`); so werden der
installierte Dienst und das Docker-Image konfiguriert. `packaging/denis-agent.service` ist die Dienstdatei, die das
Installationsskript verwendet; sie muss nicht bearbeitet werden.

### Ein Standort sammelt weiter, während der Master nicht erreichbar ist

Ab 4.5.4 braucht ein einmal eingerichteter Agent den Master nicht, um zu starten oder seine Daten zu behalten.

* **Start.** Bevor er mit dem Sammeln beginnt, fragt der Agent den Master einmal (`/api/v1/ping`). Ist der Master **nicht erreichbar**
  (der Name lässt sich nicht auflösen, die Verbindung oder der TLS-Handshake scheitert, es läuft in ein Zeitlimit, oder ein Proxy antwortet
  mit einem Fehler), startet der Agent trotzdem, sagt `collecting, master unreachable since ...` in seinem Protokoll und versucht es
  weiter. Der Start bricht nur ab, wenn der Master den Agenten **ablehnt** (HTTP 401: das Token ist unbekannt oder widerrufen;
  403: das Token ist für diesen Agenten nicht gültig) oder wenn die eigene Konfiguration des Agenten nicht lesbar ist (kein Token, eine
  unlesbare CA-Datei). **Während er läuft**, bedeuten dieselben zwei Antworten dasselbe (seit 4.6.1; vorher zählte ein 403
  als „master unreachable“): Der Agent sagt `collecting_master_refuses`, sammelt weiter, behält seine Berichte auf
  der Festplatte und sendet sie, sobald er mit einem Token gestartet wird, das der Master annimmt.
  Eine erste Anmeldung mit einem Einmalcode braucht den Master weiterhin: Der Code wird dort eingetauscht.
* **Warteschlange auf der Festplatte.** Jeder Bericht wird in die eigene Datenbank des Agenten (Tabelle `agent_outbox`) geschrieben, bevor er gesendet
  wird, und gelöscht, wenn der Master ihn quittiert. Ein wartender Bericht wird unverändert erneut gesendet, auch nach einem Neustart
  des Agenten oder seines Rechners, mit derselben Lauf-ID und Nummer, sodass der Master ihn nicht doppelt zählt. Ist der
  Master wieder da, gehen die wartenden Berichte ältester zuerst hinaus, etwa einer pro Sekunde.
* **Grenzen.** Die Warteschlange behält höchstens 512 MiB an Berichten (`--outbox-max-mb`, `DENIS_AGENT_OUTBOX_MAX_MB` in
  `/etc/denis/agent.env`; mindestens 64) und keinen Bericht älter als 72 Stunden. Jenseits einer Grenze werden die **ältesten** Berichte
  verworfen und gezählt. 512 MiB sind eine Vermutung, kein gemessener Wert: Ein ruhiger Standort bleibt die ganzen
  72 Stunden weit darunter, ein belebter mit `--flows` kann sie früher erreichen. Die Datenbankdatei wächst um das, was wartet, und
  schrumpft nicht von selbst wieder; planen Sie die Festplatte für die Grenze.
* **Ehrliche Lücken.** Der nächste Bericht des Agenten sagt dem Master, wie viele Berichte verworfen wurden und welche Zeitspanne sie
  abdeckten. Der Master hält es in seinem Buch der empfangenen Berichte fest (auf **Standorte** unter „Unvollständige Daten“ und als
  Hinweis), schreibt es ins Audit-Protokoll (`agent.batches_dropped`) und zeigt es sieben Tage lang unter **Zustand** („Entfernte
  Standorte haben Berichte aufgegeben, die sie diesem Master nicht zustellen konnten ...“). Seit 4.6.0 gilt das auch für einen Bericht, den der
  Master ablehnte (als zu groß oder nachdem er 20-mal daran gescheitert war): Was er enthielt, wird einmal mitgeteilt, vom Master
  selbst oder mit dem nächsten Bericht des Agenten. Gehörten die verworfenen Berichte zu einem Lauf, von dem
  der Master schon gehört hatte, zeigt Standorte auch das Loch in ihren Nummern („nie angekommen“); beide Zeilen
  beschreiben dann dieselben Berichte (Vermutung: Der Agent sagt nicht, welche Nummern er verworfen hat). Die Verkehrsdatensätze dieser
  Spanne fehlen beim Master; Geräte nicht, weil der Agent jedes Gerät erneut sendet, sobald der Master
  antwortet. Warnungen zu dem, was während eines Ausfalls geschah, werden ausgelöst, wenn die Berichte eintreffen, nicht als es geschah.
* **Anhalten und Neustart.** Ein geplantes Anhalten (`systemctl stop denis-agent`, eine Aktualisierung) schreibt das letzte Erfassungsfenster
  in die Warteschlange und bietet dem Master einige Sekunden lang an, was wartet; was bis dahin nicht quittiert ist, wird
  beim nächsten Start gesendet; auf einen Sendevorgang, der in diesem Moment hängt, wird nicht gewartet (4.6.0). Ein Absturz oder Stromausfall verliert höchstens,
  was seit dem letzten geschriebenen Bericht gesammelt wurde (ein Berichtsintervall oder bis zu eine Minute, während Berichte warten),
  nie einen geschriebenen Bericht: Seit 4.6.0 wird jedes Schreiben eines Berichts in die Warteschlange auf die Festplatte synchronisiert (ein Sync je
  Berichtsintervall). Berichte, die unter einer anderen Agenten-ID warten (der Agent wurde mit einer neuen `--id` erneut angemeldet und behielt
  seinen Datenordner), werden beim Start verworfen und gezählt, weil der Master sie für dieses Token ablehnt (4.6.0).
* **Ein ausgelasteter Master.** Antwortet der Master gerade „zu viele Berichte“ (HTTP 429) oder „bitte gleich erneut“ (HTTP 503
  mit `Retry-After`: Er ist nicht der Leader eines Paares, oder seine Datenbank ist kurz ausgefallen), behält der Agent den
  Bericht, wartet so lange, wie der Master verlangt, und bleibt `reporting`; ein solcher Bericht wird dafür nie verworfen (4.6.0).
  Seit 4.6.0 beantwortet ein Master einen Fehler seiner eigenen Datenbank so statt mit HTTP 500, den ein Agent
  zählt und für den er nach 20 in Folge bei einem Bericht diesen verwirft. Ein 503 ohne `Retry-After` (ein Proxy vor
  einem ausgefallenen Master) zählt als „master unreachable“.
* **Status.** `agent-status.json` im Datenordner des Agenten (beim installierten Dienst
  `/var/lib/denis-agent/agent-status.json`) sagt `reporting`, `collecting_master_unreachable`,
  `collecting_master_refuses` oder (seit 4.6.1) `stopped` nach einem geplanten Anhalten, seit wann, warum, wie viele Berichte warten,
  wie viele seit dem Start verworfen wurden, und `reporter_restarts`. `updated_at` ist, wann sich der Zustand zuletzt änderte;
  `alive_at` (4.6.1) ist, wann der laufende Agent die Datei zuletzt schrieb, mindestens alle 5 Minuten. Eine Datei, deren `alive_at`
  mehr als 15 Minuten alt ist und die nicht `stopped` sagt, gehört zu einem Agenten, der ohne geplantes Anhalten endete (ein
  Absturz, ein Kill, ein Stromausfall). Sie enthält kein Token und keine Adresse.
* **Die Berichtsschleife wird überwacht.** Versagt der Teil des Agenten, der Berichte baut und sendet (ein Fehler im
  Programm), wird er nach kurzer Pause neu gestartet, und das Versagen wird gezählt: in `agent-status.json`
  (`reporter_restarts`), im Protokoll des Agenten und auf dem Master als Hinweis für den Standort und eine Audit-Zeile
  (`agent.reporter_restarted`). Was dieser Teil in dem Moment im Speicher hielt (höchstens etwa ein Berichtsintervall an
  Datensätzen), geht verloren; Berichte, die schon auf der Festplatte liegen, nicht. Versagt er mehr als 5-mal in 10 Minuten, beendet sich der Agent
  mit einem Fehler, sodass systemd oder OpenRC ihn neu startet.
* **Ein Bericht, den der Master ablehnt.** Lehnt der Master einen Bericht als unannehmbar ab (HTTP 400 oder 422), werden seine Datensätze
  verworfen, seine Geräte aber mit einem späteren Bericht erneut gesendet (höchstens 3-mal je Stunde, sodass ein Gerät, das der Master
  selbst ablehnt, nicht jeden Bericht zu einem abgelehnten macht).

Was wie geprüft ist (durch automatisierte Tests gegen den echten Annahmecode und einen lokalen Listener verifiziert, nicht über eine
echte WAN-Verbindung oder mit dem installierten Dienst): ein Start, bei dem an der Adresse des Masters nichts lauscht, ein Neustart mitten in
einem Ausfall, die Warteschlange an ihrer Größen- und Altersgrenze, ein 401 beim Start, ein geplantes Anhalten. Der Standardwert
512 MiB und die Aufholzeit nach einem langen Ausfall sind nicht gemessen.

### Windows und macOS

Es gibt noch kein Installationsskript für Agenten unter Windows oder macOS. `packaging/install.sh` ist nur für Linux (systemd, OpenRC oder `--no-service`). Das
Windows-Skript `packaging/install.ps1` ist nicht verifiziert, und es gibt kein signiertes Windows-Release, sodass ein Agent
unter Windows nichts ist, was wir heute unterstützen können. Unter macOS (oder anderswo) können Sie das Programm herunterladen und
`denis agent ...` von Hand wie oben ausführen, aber es gibt keine Diensteinrichtung, und der Mitschnitt braucht Administratorrechte;
diese Wege sind für Agenten nicht getestet. Für einen Standort ohne Linux-Rechner betreiben Sie den Agenten auf einem kleinen Linux-Gerät
oder in Docker im Netzwerk des Standorts.

* Jeder Agent hat **ein eigenes Token, an seine ID gebunden**; ein Token kann nicht für einen anderen Agenten sprechen. Widerrufen Sie es mit
  `denis agent-token revoke --id branch-1` (oder auf dem Reiter **Standorte**): Der Agent wird sofort abgetrennt.
* Agenten bauen nur *ausgehende* Verbindungen auf. Sie senden alle 15 s Änderungen und halten ungesendete Daten in der Warteschlange auf der Festplatte
  (siehe oben), solange der Master nicht erreichbar ist.
* **Der Annahme-Port spricht dasselbe HTTPS wie die Konsole** (die lokale DENIS-CA oder Ihr eigenes Zertifikat; siehe
  [HTTPS](#die-oberfläche-sicher-erreichen-https-ist-standardmäßig-an)), und der Agent bindet sich mit
  `--master-ca` / `--master-ca-pem` fest an die CA des Masters. Über das Internet lohnt sich zusätzlich noch eine Firewall-Regel, die den Port auf die
  Adressen der Agenten beschränkt, oder ein VPN (WireGuard/Tailscale/SSH-Tunnel). Wiederholte falsche Token von einer
  Adresse werden gedrosselt; ein gültiges Token wird nie wegen seiner Adresse abgelehnt.
* Der Listener kann auch in der Konsole eingeschaltet werden (*Einstellungen → Erfassung → Netzwerkschnittstelle*, „Entfernte
  Agenten annehmen auf“); wie die Wahl der Schnittstelle braucht er einen Neustart, um zu wirken.
* Geben Sie jedem Standort eine eigene Lernphase; der Master erledigt das automatisch.
* **Stellen Sie die Uhr des Agenten** (NTP). Der Master verwirft Datensätze, die mehr als 1 Stunde vor seiner eigenen Uhr oder mehr als 7
  Tage alt datiert sind, und die Zustandsseite nennt einen Agenten, dessen Datensätze aus diesem Grund verworfen werden. Eine Gerätezeit von vor
  dem Jahr 2000 (ein Board ohne Batterieuhr meldet 1970) wird durch die Zeit des Masters ersetzt und genauso
  gezählt; das „zuletzt gesehen“ eines Geräts geht durch den Bericht eines Agenten nie rückwärts.
* **Neue Geräte eines Agenten** zählen gegen dieselben Grenzen wie die eigenen des Masters: höchstens 50.000 Geräte je Standort und, nach der ersten Stunde des Standorts (seiner ersten vollständigen Synchronisation), höchstens 2.000 neue Geräte pro Minute. Ein Standort nahe an den 50.000 (90 %) schafft sich selbst wieder Platz: Einmal pro Stunde entfernt DENIS Geräte dieses Standorts, die seit 30 Tagen nicht gesehen wurden und auf die nichts verweist (kein Name, Eigentümer, Status oder Notiz, keine Warnung oder Ereignis, keine Durchsetzungsaktion, nicht Teil eines Geräts mit mehreren Schnittstellen, nicht in einer Regel, Ausnahme, Beobachtung oder der Hände-weg-Liste genannt). Ein Gerät, das nur einmal gesehen wurde (höchstens eine Minute lang), verschwindet nach 7 Tagen, auch wenn es seine Neues-Gerät-Warnung hat und sonst nichts (seit 4.10.1; die Warnung verschwindet mit ihm): Erfundene Hardwareadressen hinterlassen solche Geräte, und vorher hielten sie einen Standort voll, bis ihre Warnungen das Ende der Aufbewahrung erreichten. Ein Gerät mit irgendeiner anderen Warnung bleibt. Ein solches Gerät kommt als neues Gerät zurück, wenn es wieder gesehen wird. Ein Standort unterhalb dieser Marke wird nie angerührt.
* **Das Löschen eines Standorts widerruft nicht das Token seines Agenten.** Läuft der Agent weiter, registriert sein nächster Bericht den
  Standort erneut; DENIS schreibt dann `agent.site_recreated` ins Audit-Protokoll und ins Protokoll und hält die neuen Geräte des Standorts
  ab seinem ersten Bericht auf 2.000 pro Minute. Widerrufen Sie auch das Token, wenn der Agent nicht berichten soll.
* **Eine Agentenkonfiguration auf zwei Rechnern** (eine kopierte virtuelle Maschine oder ein SD-Karten-Abbild): Der Master bemerkt zwei Läufe
  einer Agenten-ID, die sich abwechseln, protokolliert „two collectors report as agent ...“ und erkennt trotzdem ein erneut gesendetes Paket von
  beiden als Duplikat. Melden Sie die Kopie als eigenen Agenten an. Der Master protokolliert auch, wenn die Berichtsfolge eines Agenten
  eine Lücke hat (vom Agenten verworfene Pakete); nach 20 gescheiterten Versuchen verwirft ein Agent die Verkehrsdatensätze eines Pakets, sendet aber dessen
  Geräte erneut. Geben Sie dem Standort auf der Seite Standorte seine **Zeitzone**,
  damit Tageszeitregeln (`unusual_hours`) die Ortszeit des Standorts verwenden, nicht die des Masters.
* Ein Bericht wird beim Eintreffen auf Größe geprüft (höchstens 32 MB und eine feste Zahl an Geräten, Verkehrsfenstern und so weiter); siehe
  [Sicherheit](security.md#was-ein-master-von-einem-agenten-annimmt).
* **Überlappende private Bereiche.** Zwei Standorte dürfen beide 10.0.0.0/24 verwenden: Ein Gerät ist `(Standort, MAC)`, sodass sich ihre
  Geräte nie mischen. Ordnen Sie jeden Switch und jeden Durchsetzungs-Connector seinem Standort zu (Netzwerk → Ausstattung und
  Einstellungen → Reaktionsrichtlinie zeigen **Standort**, sobald es zwei oder mehr Standorte gibt), damit DENIS nie über die Firewall
  eines Standorts auf ein Gerät eines anderen wirkt. Nicht zugeordnete funktionieren weiter, sind aber mit „Keinem
  Standort zugeordnet“ markiert und verlangen für das Sperren eine angehakte Warnung. Siehe [Konzepte](concepts.md#was-ein-gerät-ist-standort-vlan-mac).
* Richten Sie keinen zweiten Kollektor auf ein Netzwerk, das der Master bereits selbst mitschneidet: Jedes Gerät würde
  doppelt aufgeführt ([Konzepte](concepts.md#sichtbarkeit-was-von-wo-aus-gesehen-werden-kann)).

## MSP: eine Kopie der Backups eines Kunden aufbewahren

Wenn Sie je Kunde eine DENIS-Installation betreiben und sie verwalten, können Sie jede Installation der Kunden ihre
eigenen geplanten Backups auch an Ihren Master schicken lassen — so haben Sie die Geräteliste von gestern
(und alles andere in der Datenbank), falls ein Kunde je von Ransomware getroffen wird, ohne eingehenden
Zugriff auf sein Netzwerk zu brauchen.

Stellen Sie auf Ihrem Master (dem des MSP) dem Kunden ein Token aus, genauso wie für einen Agenten — dies erlaubt nur
das Hochladen von Backups, nichts anderes, es sei denn, Sie richten ihn auch als berichtenden Agenten ein:

```bash
denis run --ingest-listen 0.0.0.0:8081   # if not already running for agents
denis agent-token issue --id customer-a --label "Customer A"
```

Auf der eigenen Installation des Kunden:

```bash
DENIS_BACKUP_TOKEN=dat_… denis run --backup-upstream https://YOUR-MSP:8081
```

* Die lokalen geplanten Backups (*Einstellungen → Daten → Backups*) sind davon nicht betroffen. **Wie oft das
  neueste auch an Sie geschickt wird**, ist ein eigener Zeitplan, den der Kunde selbst festlegt
  (*Einstellungen → Daten → Backup-Zeitplan*, „Hochladen zu Ihrem MSP“): nur manuell, alle 8/12/24 Stunden oder
  alle 7 Tage — unabhängig vom eigenen lokalen Backup-Zeitplan und nur sichtbar, wenn
  `--backup-upstream` konfiguriert ist. Er löst nie selbst ein neues Backup aus; er schickt nur,
  was das neueste bereits ist, wenn es fällig ist.
* Die zu Ihnen geschickte Kopie ist nur die Datenbank (4.9.0): Sie enthält nie den Control Store des Kunden (Operatoren,
  ihre Passwort-Hashes und zweiten Faktoren, Kundenverbindungen und Signaturschlüssel), den seine lokalen Backups enthalten. Eine
  Wiederherstellung Ihrer Kopie bringt nur seine Datenbank zurück; seine Operatoren stellt er aus dem eigenen lokalen Backup wieder her (siehe
  [Betrieb](operations.md#backup-und-wiederherstellung)).
* Auf Ihrer Seite landen sie unter `backups/from-agents/customer-a/` neben den Backups Ihrer eigenen Datenbank, gleich benannt, aber mit eigener Aufbewahrung: **Wie viele Uploads eines Kunden Sie behalten**, ist Ihre eigene Einstellung (*Einstellungen → Daten → Backup-Zeitplan*, „Aufbewahrte Kunden-Backups“, Standard 10; die Uploads selbst stehen in der Karte *Backups*), unabhängig vom lokalen `keep` des Kunden. Der neueste Upload jedes Tages (UTC) wird zuerst behalten, für so viele Tage, wie die Anzahl erlaubt, und nur die übrigen Plätze gehen an weitere Uploads dieser Tage (seit 4.10.1). Viele Uploads an einem Tag entfernen also nie das einzige Backup eines früheren Tages, solange Plätze für beide da sind. Mit der Voreinstellung 10 und einem Upload pro Tag haben Sie zehn Tage; bei der Anzahl 1 gibt es nur den neuesten, behalten Sie also mindestens einige.
* **Nicht für einen Kunden mit PostgreSQL.** Sie nehmen nur SQLite-Backups an. Eine Installation auf PostgreSQL, die mit
  `--backup-upstream` gestartet wird, sagt das beim Start in ihrem Protokoll und auf ihrer Zustandsseite und sendet nichts (seit 4.10.1; frühere Versionen
  versuchten es, und der MSP lehnte jeden Upload ab). Ihr PostgreSQL-Server braucht ein eigenes Backup an einem anderen Ort.
* Die Adresse muss mit `https://` beginnen (seit 4.10.1) oder dieser Rechner sein. Wenn Ihr Master das Zertifikat seiner eigenen
  lokalen Zertifizierungsstelle ausliefert, geben Sie dem Kunden dessen `ca.pem` und fügen Sie `--backup-upstream-ca <file>` hinzu; dann ist nur
  diese Stelle für den Upload vertrauenswürdig. Mit einer schlichten `http://`-Adresse startet DENIS, sendet kein Backup und sagt das in seinem Protokoll und auf
  der Zustandsseite; `--backup-upstream-allow-plain-http` akzeptiert sie, wenn ein VPN oder Tunnel, dem Sie vertrauen, sie trägt. Einer Weiterleitung wird nicht
  gefolgt.
* Ein Kunde mit gesetztem `--backup-upstream`, aber ohne erreichbaren MSP protokolliert nur eine Warnung und behält sein
  lokales Backup; nichts an seiner eigenen Installation hängt davon ab, dass Sie erreichbar sind.
* Das ist unabhängig davon, ob der Kunde auch live als Agent berichtet (`denis agent`) —
  Backups können zu Ihnen fließen, auch wenn sein Master sonst ganz eigenständig läuft.

## MSP: Geräte und Warnungen live vom eigenen Master eines Kunden

Über Backups hinaus kann der eigene Master eines Kunden (nicht nur ein leichter Agent) seine Geräte und
bereits bewerteten Warnungen auch live an Ihren Master weiterleiten — sodass er in Ihrer **MSP-Ansicht** (Einstellungen →
MSP-Ansicht) neben jedem anderen Kunden erscheint, jeder durch [Standortzugriff](tour.md#msp-ansicht-optional) getrennt.

```bash
denis run --ingest-listen 0.0.0.0:8081   # on your (the MSP's) master, if not already running
denis agent-token issue --id customer-a --label "Customer A"
```

Auf dem eigenen Master des Kunden:

```bash
DENIS_REPORT_TOKEN=dat_… denis run --report-to https://YOUR-MSP:8081
```

**Ab 4.10.0 braucht ein Kunde, den Sie verwalten, nichts davon.** Koppelt sich der Kunde mit einer Einladung (siehe
[MSP-Verwaltung](msp-management.md#der-zustand-des-spiegels)), schaltet die Kopplung den Spiegel ein: Der Master des Kunden sendet
dieselben Geräte und Warnungen an die Adresse der Verbindung, mit dem Token, das die Kopplung gespeichert hat (Art `msp_relay`, unter der
Relay-ID des Kunden, damit Ihre Lizenzzählung ihn erkennt). Kein Token von Hand, keine Umgebungsdatei, kein
`--report-to` und kein Neustart. `--report-to` bleibt für einen Kunden, der spiegelt, ohne verwaltet zu werden, und funktioniert
für bestehende Einrichtungen wie bisher; es wird statt der Verbindung verwendet, wenn beides vorhanden ist. Alles Folgende gilt für beide.

**Bewusst bandbreitenschonend** — dies wurde gezielt gebaut, damit ein großer Kunde nie einen
großen, ständigen Datenstrom bedeutet:

* **Geräte werden nur gesendet, wenn sie sich wirklich geändert haben** (nach Inhalt verglichen, flüchtige
  Felder wie „zuletzt gesehen“ ignoriert), nicht das ganze Register in jedem Zyklus — ein Kunde mit 1000 Geräten, die
  sich gerade nicht ändern, sendet in den meisten Zyklen fast nichts. Eine vollständige Neusynchronisation geschieht trotzdem alle 6
  Stunden, damit nichts unbemerkt auseinanderdriftet.
* **Ein Zyklus, in dem sich kein Gerät geändert hat, liest das Register nicht** (4.7.0). Die Datenbank des Kunden führt eine Revision
  ihres Geräteregisters (Schema V75), die sich ändert, sobald ein Gerät oder seine Angaben hinzugefügt, geändert oder entfernt werden.
  Solange sie die ist, die das Relay beim letzten Zyklus sah, lädt und vergleicht das Relay die Geräte gar nicht; neue
  Warnungen sendet es trotzdem. Das spart Arbeit auf dem Master des Kunden, nicht Datenverkehr: Gesendet wird dasselbe. Ein erneut gesehenes Gerät
  zählt ebenfalls als Änderung (die „zuletzt gesehen“-Zeiten seiner Adressen gehören zum Gesendeten), sodass in einem
  belebten Netzwerk die meisten Zyklen das Register trotzdem lesen; die Ersparnis ist in ruhigen Netzwerken und zu ruhigen Zeiten am größten.
* **Ihr Master bemerkt, wenn seine Kopie dem Kunden nicht mehr folgt** (4.7.0). Jedes Paket Geräte trägt eine
  Revision, die auf die vorherige folgt; Ihr Master behält je Kunde die letzte. Folgt ein Paket nicht
  (Ihr Master wurde aus einem Backup wiederhergestellt, oder ein anderer Master antwortet unter derselben Adresse), nimmt Ihr Master das Paket
  trotzdem und fordert das ganze Register an, und der Master des Kunden sendet es im nächsten Zyklus, statt
  auf die sechsstündliche Neusynchronisation zu warten. Warnungen gehören nicht dazu: Sie behalten ihren eigenen Zeiger, sodass Warnungen, die Ihr Master bei einer
  Wiederherstellung verlor, nicht erneut gesendet werden. Beide Seiten verstehen die ältere Form: Ein Master eines Kunden vor 4.7.0 sendet keine
  Revision und wird wie bisher behandelt, und ein Master von Ihnen vor 4.7.0 fragt nie, sodass der Master des Kunden bei der
  sechsstündlichen Neusynchronisation bleibt.
* **Warnungen werden nur hinter einem Zeiger gesendet** (die, die Sie noch nicht erhalten haben) — naturgemäß eine
  kleine Zahl, wie viele Geräte ein Kunde auch hat.
* **Eine hochgestufte Warnung aktualisiert Ihre Kopie (4.9.0).** Stuft der Master des Kunden den Schweregrad einer schon
  gesendeten Warnung hoch (die Tunnelregel, siehe [Erkennungsregeln](detection-rules.md)), sendet er einen Aktualisierungsdatensatz im
  zusätzlichen Feld `raised` der Nutzlast (die Warnung wie jetzt: gleiche Art, Gerät und Zeit, der neue Schweregrad und die neue Bewertung, die
  Gründe mit der hinzugefügten Zeile und `raw_details.raised`). Ihr Master stuft seine eigene Kopie dieser Warnung an Ort und Stelle hoch, nach
  denselben Regeln wie beim Kunden (nur solange sie bei Ihnen offen ist, einmal, nie niedriger) und mit einem Eintrag *raised*
  in ihrem Verlauf, sodass Ihre Kanäle und Exporte wie unter [Alarmierung](alerting.md) beschrieben informiert werden. Er speichert nie eine
  zweite Warnung dafür; hat Ihr Master keine Kopie (das Gerät war noch nicht gespeichert), speichert er die Warnung so, wie sie jetzt ist.
  Ein Hochstufen, das geschrieben wurde, während die Verbindung aus war, wird nicht später gesendet, wie die Warnungen dieser Zeit. Beide Seiten verstehen die
  ältere Form: Ein Master eines Kunden vor 4.9.0 sendet kein Feld `raised`, und Ihr Master vor 4.9.0 ignoriert es, sodass seine
  Kopie den ersten Schweregrad behält (verifiziert durch Tests im Prozess gegen einen simulierten MSP auf Loopback).
* **Befunde und Compliance werden nie gesendet.** Ist das Register eines Kunden gespiegelt, berechnet Ihr
  Master diese selbst, so wie er es schon für Ihre eigenen lokalen Geräte tut — sie separat zu
  senden wäre nur überflüssiger Verkehr.
* Der Standardzyklus ist **60 Sekunden**, bewusst nicht so häufig wie die eigene Bildschirmaktualisierung
  der Konsole (die ohnehin nie die Verbindung Browser–lokaler Master verlässt). Ändern Sie ihn mit
  `--report-to-interval`, wenn Sie ihn noch seltener wollen.
* **`--report-to` muss `https://` sein.** Eine reine `http://`-Adresse wird abgelehnt, sofern es nicht dieser Rechner ist oder Sie auch
  `--report-to-allow-plain-http` angeben (für ein VPN oder einen Tunnel, dem Sie vertrauen); `--report-to-ca` vertraut der eigenen Zertifizierungsstelle
  Ihres MSP. Eine abgelehnte Adresse wird protokolliert, und das Relay bleibt aus; das DENIS des Kunden startet trotzdem normal.
* **Ist der Master des Kunden auch für die MSP-Verwaltung gekoppelt, muss `--report-to` dieselbe Adresse wie der Kopplungscode
  nennen (4.7.0).** Das Relay sendet nur an den MSP, mit dem die Verbindung gekoppelt ist, und vergleicht Schema, Host und Port wie
  geschrieben: Ein Hostname und seine IP-Adresse, ein interner und ein öffentlicher Name oder ein anderer weitergeleiteter Port sind verschiedene
  Adressen. Ein Master, der über ein VPN an `https://10.8.0.1:9000` weiterleitete, während sein Kopplungscode
  `https://msp.example:9000` sagt, leitet nach der Aktualisierung auf 4.7.0 nicht mehr weiter. Sein Protokoll sagt einmal
  `MSP relay stopped (other_msp): --report-to names https://10.8.0.1:9000, but this master is paired with the MSP at
  https://msp.example:9000 (the address in its link code)`, die Konsole des Kunden sagt auf seiner MSP-Seite *Meldet nicht*
  mit beiden Adressen, und `GET /api/msp-link` liefert `relay_held: "other_msp"` und `relay_addresses` (nur Schema, Host
  und Port, nie ein Benutzername, ein Pfad oder ein Token). Auf Ihrer Seite hört der Standort des Kunden auf, sich zu ändern. Zur Behebung starten Sie
  den Master des Kunden neu, mit `--report-to` auf die Adresse gesetzt, die das Protokoll für den gekoppelten MSP nennt (ist diese Adresse
  für den Kunden nicht erreichbar, machen Sie sie erreichbar, zum Beispiel per Namensauflösung im VPN; oder erstellen Sie einen neuen Kopplungscode
  mit `--url` auf die Adresse, die der Kunde erreicht, und koppeln Sie neu). Inzwischen ausgelöste Warnungen werden aufbewahrt und gesendet,
  sobald die Adressen übereinstimmen. Siehe [MSP-Verwaltung](msp-management.md).
* **Jeder Kundenrechner ist auf Ihrem Master ein eigener Standort.** Ein Kunden-Master, der mehrere eigene
  Agenten weiterleitet, erscheint als ein Unterstandort je Agent (höchstens 256 je Kunde). Zugriffsbeschränkungen, die Sie am Standort
  des Kunden setzen, werden auf seine Unterstandorte übernommen und nur je verschärft, nie gelockert und von einer späteren Synchronisation nie gelöscht. Geräte,
  die der Kunde vor 4.0.2 gesendet hat, werden in den neuen Unterstandort übernommen, nicht doppelt gezählt. Siehe
  [Sicherheit](security.md#was-ein-master-von-einem-agenten-annimmt) dazu, was Ihr Master von einem Relay annimmt.
* Dies ersetzt **nicht** das obige `--backup-upstream` — führen Sie beides aus, wenn Sie Live-Sicht *und*
  eine Backup-Kopie wollen; sie sind unabhängig, und keines setzt das andere voraus.

## MSP: Fernverwaltung des eigenen Masters eines Kunden

Das Relay oben spiegelt nur. Mit der [MSP-Verwaltung](msp-management.md) können Ihre Techniker außerdem
**die Konsole des Kunden aus Ihrer heraus öffnen und darin arbeiten**, auf der Stufe, die der Kunde erlaubt. Eine Zusammenfassung dessen, was Sie
bereitstellen müssen; die verlinkte Seite hat die Schritte und die Grenzen.

* **Auf Ihrem Master**: `--ingest-listen`, für Kunden über HTTPS erreichbar (sie wählen sich dorthin ein, beim Kunden lauscht
  nichts), `--public-url` für Ihre eigene Konsole und ein Operator je Techniker mit einem zweiten Faktor (eine Authenticator-App
  oder ein Passkey mit `--public-url`).
* **Eine Portal-Domain**, getrennt von der Ihrer Konsole, für die Konsolen der Kunden: eine Adresse je Kunde
  (`acme.portal.example`). Nötig: ein **Wildcard-Zertifikat** für `*.portal.example`, das der Listener (oder der Reverse Proxy
  davor) vorzeigt, ein **Wildcard-DNS-Eintrag** dafür und `denis msp portal --domain portal.example` (oder die Operator-Seite).
  DENIS fordert keine Zertifikate an. Mit einem Reverse Proxy geben Sie den ursprünglichen `Host`-Header weiter. Mit dem eigenen
  Listener von DENIS verwenden Sie `--tls-cert`/`--tls-key` (oder den Upload in der Konsole) mit einem Zertifikat, dessen Namen die Adresse Ihrer
  Konsole und `*.portal.example` enthalten; die erzeugte lokale CA bürgt nur für die eigenen Namen der Konsole. Kunden auf der eigenen Domain Ihrer Konsole
  zu bedienen, ist nach einer ausdrücklichen Bestätigung möglich und weniger sicher: siehe die Seite.
* **Auf dem Master des Kunden**: nichts außer einer Version ab 4.1, eine ausgehende HTTPS-Verbindung zu Ihrer Annahmeadresse und ein
  Administrator, der sie koppelt (Einstellungen, MSP oder `denis msp-link connect`). `--no-msp-management` schaltet
  die Funktion für einen Prozess aus. Ein Kunde hinter einer privaten CA gibt seinem Master die CA mit `--report-to-ca`.
* **Hochverfügbarkeit**: Nur der aktive Knoten eines Paares verbindet sich (Kundenseite) oder bedient den Kanal (MSP-Seite).

```bash
denis msp portal --domain portal.example
denis msp customer add acme --name "Acme" --host acme.portal.example --url https://msp.example:8081
denis operator grant alex default editor && denis msp customer grant alex acme editor
```

## Eine oder mehrere Mirror-Port-Schnittstellen für netzwerkweite Verkehrssicht

`--flows` sieht nur den Verkehr, der über die Schnittstelle läuft, an der DENIS lauscht (siehe
[Konzepte](concepts.md#sichtbarkeit-was-von-wo-aus-gesehen-werden-kann)). Normalerweise heißt das eine eigene
`denis`-Instanz auf dem Router selbst oder an einem Mirror-/SPAN-Port. `--mirror-iface` lässt eine
Instanz das auch tun, auf einem Rechner, neben ihrer üblichen Erkennung:

```bash
denis run --iface eth0 --mirror-iface eth1
```

* `--iface` (`eth0` oben) bleibt wie bisher: ARP-Sweeps, Portscans, alles, was die Erkennung
  tut. Davon gibt es immer genau eine — von ihr kommt „das Subnetz“.
* `--mirror-iface` (`eth1` oben) ist nur Mitschnitt — nie abgetastet, nie zur Erkennung verwendet, braucht nie
  eine eigene IPv4-Adresse (ein Mirror-/SPAN-Zielport hat meist keine; `denis
  interfaces` führt ihn deshalb gesondert auf). Er wird in dieselbe Verkehrsabrechnung wie
  `--iface` dekodiert und bereits bekannten Geräten über die MAC-Adresse zugeordnet; Verkehr eines Geräts, das DENIS noch
  nicht entdeckt hat, wird verworfen, bis die Erkennung (auf `--iface`) es findet. Schließt `--flows` ein.
* **Wiederholbar**: Geben Sie `--mirror-iface` mehr als einmal an, für mehr als eine Mirror-Schnittstelle — zum Beispiel
  je VLAN eine, jede an einem eigenen Mirror-/SPAN-Port des Switches in eine eigene Netzwerkkarte desselben Servers.
  Alle speisen dieselbe Verkehrsabrechnung und dasselbe Geräteregister; kein eigener Agentenprozess
  ist nötig, nur um mehrere VLANs von einem Rechner aus zu sehen. (Was dies **nicht** tut, ist eine
  unabhängige Erkennung je VLAN — dafür braucht es weiterhin `denis agent`, einen je Netzwerk, falls jedes VLAN
  seinen eigenen ARP-Sweep und sein Subnetz bekannter Geräte braucht.)
* **`--mirror-subnet <CIDR>`** (wiederholbar) sagt DENIS von einem Subnetz, das es nicht selbst sehen kann. Ein
  Mirror im *selben* Subnetz/VLAN wie `--iface` braucht nichts extra — dieser Bereich ist schon bekannt.
  Ein Mirror, der ein **anderes** VLAN führt (der übliche Grund, einen hinzuzufügen), hat aber meist keine eigene
  IPv4-Adresse, aus der sich sein Bereich automatisch erkennen ließe, und ohne die Angabe kann DENIS den Verkehr dieses
  VLANs nicht von „zufälligem Internetrauschen“ unterscheiden: Weder sein Verkehr zwischen Geräten noch sein
  Verkehr ins Internet wird als zu einem lokalen Gerät gehörig erkannt, sodass Verkehrsabrechnung und
  Dekodierung der Industrieprotokolle dafür nichts liefern — stillschweigend, ohne Fehler. Hat eine Mirror-Schnittstelle
  *doch* eine eigene Adresse, wird ihr Subnetz automatisch hinzugefügt; `--mirror-subnet` ist nur nötig,
  wenn nicht. DENIS protokolliert beim Start eine Warnung, wenn eine Mirror-Schnittstelle weder das eine noch das andere hat.

```bash
denis run --iface eth0 --mirror-iface eth1 --mirror-subnet 10.20.0.0/24
```

Typische Verkabelung: Der Uplink des Switches zum Router/zur Firewall wird auf einen freien Switch-Port gespiegelt, der in eine
zweite Netzwerkkarte (oder einen USB-Ethernet-Adapter) desselben Servers führt, auf dem DENIS bereits läuft.

**DENIS hält wegen einer Netzwerkkarte nicht an.** Ein Mirror-Port ohne Link, während der Switch bootet, ein
abgezogener USB-Adapter, ein Tippfehler in `--mirror-iface` oder eine fehlende Mitschnittberechtigung (`CAP_NET_RAW`)
hindert DENIS nie am Start: Die Konsole, die Datenbank, Warnungen und jede andere Schnittstelle arbeiten
weiter, und DENIS versucht die Schnittstelle von selbst erneut (alle paar Sekunden, etwas länger, wenn sie
weiter fehlschlägt; alle fünf Minuten bei einer fehlenden Berechtigung). Jede Schnittstelle hat auf der
Zustandsseite ihren eigenen Status: *erfasst*, *kein Verkehr* (ein ruhiger Mirror ist nicht defekt), *keine Verbindung*, *fehlt*,
*Erfassungsfehler* oder *ausgeschaltet*, mit ihren Zählern, letztem Paket und letztem Fehler und einem Knopf **Erneut prüfen**.
Ist die Hauptschnittstelle nicht bereit, warten Netzwerk-Sweeps und Portscans auf sie, ebenso
die Prüfung „Gerät ist verstummt“ (ein abgezogener Mirror pausiert sie nicht). Ein Mitschnitt-Thread, der wartet,
weil die Datenbankseite hinterherhinkt, wird nicht als defekt gemeldet. Die Mitschnittsummen auf der Zustandsseite
(und `denis_capture_dropped_packets`) zählen seit dem Start, einschließlich inzwischen entfernter Schnittstellen. Eine
Benachrichtigung wird gesendet, wenn eine Schnittstelle für ihre Karenzzeit nicht funktioniert hat (60 Sekunden für die Hauptschnittstelle, 120 Sekunden für einen Mirror, unter Einstellungen → Erfassung von 30 Sekunden bis 60 Minuten einstellbar), und
eine, wenn sie wieder funktioniert.

**Einstellungen → Erfassung → Netzwerkschnittstelle** wählt die Erkennungsschnittstelle (wirkt nach einem Neustart). Sie
darf keine der Mirror-Schnittstellen sein, und DENIS wählt selbst nie eine Mirror-Schnittstelle, wenn es die Hauptschnittstelle automatisch wählt. Das Speichern ändert die Mirror-Schnittstellen nie.
Unter **Erfassungsschnittstellen** fügt ein Administrator Mirror-Schnittstellen hinzu, schaltet sie aus und ein und entfernt
sie; das wirkt sofort, ohne Neustart, und das eigene Subnetz eines Mirrors mit Adresse
folgt sofort. Die erste Änderung dort speichert die Liste, und von
da an ersetzt die gespeicherte Liste `--mirror-iface` (eine dort entfernte Schnittstelle kommt nicht aus dem
Startbefehl des Dienstes zurück). Die Hauptschnittstelle kann dort nicht entfernt werden. Eine Schnittstelle, deren Mitschnitt
beim Entfernen nicht beendet wurde, kann erst wieder hinzugefügt werden, wenn dieser Mitschnitt beendet ist.

**Einstellungen → Erfassung → Überwachte Netze** führt jedes Subnetz auf, das DENIS als Ihr eigenes behandelt: die
eigenen Subnetze der Schnittstellen (nicht entfernbar), die Werte von `--mirror-subnet` („Befehlszeile“) und die
dort hinzugefügten. Hinzufügen oder Entfernen braucht das Administratorpasswort, wirkt sofort und wird
auditiert. Ein dort entfernter Wert von `--mirror-subnet` bleibt aus, obwohl der Startbefehl ihn noch nennt,
und kann wieder eingeschaltet werden (auch ein Befehlszeilenwert, der dort eingegeben nicht angenommen würde). Ein
überwachtes Netz wird nie abgesweept (Sweeps, Pings und Portscans erreichen nur Hosts im eigenen Subnetz der Hauptschnittstelle
und bei IPv6 deren eigene Präfixe; ein auf Anforderung erneut gescanntes einzelnes bekanntes Gerät ist die
Ausnahme, soweit die Abtastschalter seines Netzes es erlauben), erweitert nie, was eine Durchsetzungsaktion anfassen darf,
und wird nie aus dem Verkehr gelernt: Die Zeilen „gesehen, aber nicht überwacht“ sind nur Hinweise. Bereiche, die nur
für andere Adressen stehen (IPv4-gemappt, NAT64, discard-only, site-local IPv6), und IPv4-Bereiche, die
169.254.0.0/16 abdecken, werden abgelehnt. Unter Erweitert kann ein IPv4-Netz der Erfassungsschnittstelle zugeordnet werden,
die es sieht; Adressbeanspruchungen dafür, die auf einer anderen Schnittstelle gesehen werden, werden dann nicht angenommen. Ein Netz, das
das eigene Subnetz einer anderen Erfassungsschnittstelle ist oder abdeckt, kann nicht zugeordnet werden (diese Schnittstelle würde
Beanspruchungen aus ihrem eigenen Netz nicht mehr annehmen).

**Brauche ich hinter einem Router ein zweites Kabel an jedem Segment?** Nein, für passive Sicht: Ein Mirror eines
VLANs oder Segments (und dessen Subnetz unter Überwachte Netze) genügt, um seine Geräte
und seinen Verkehr zu sehen. Die aktive Erkennung (ARP-Sweeps, Portscans) läuft nur im eigenen Subnetz der Hauptschnittstelle,
sodass ein geroutetes Segment nur durch seinen Mirror gesehen wird; um es aktiv zu scannen, braucht es eine Schnittstelle (oder einen
Agenten) in diesem Subnetz.

Ein über das Netzwerk zugestellter Mirror (RSPAN-VLAN, ERSPAN, AWS- oder Azure-VXLAN) wird unter [Tunnel-Mirroring](tunnel-mirroring.md) behandelt.

**Spiegeln Sie nie denselben Verkehr auf zwei Schnittstellen.** Die Verkehrszähler der Schnittstellen werden addiert, sodass
überlappende Mirrors jedes Byte doppelt zählen. Die Zustandsseite warnt, wenn zwei Quellen identisch aussehen; siehe
[Mirrors nicht überlappen lassen](tunnel-mirroring.md#lassen-sie-ihre-mirrors-nicht-überlappen). Wo es sich nicht vermeiden lässt,
siehe das Zusammenführen von Kopien über Schnittstellen unter [Doppelte Pakete von einem Mirror](#doppelte-pakete-von-einem-mirror). Um das VLAN eines
gespiegelten Frames zu sehen (beim Gerät als Beleg festgehalten und zur Kennzeichnung von Adresskonflikten über VLANs hinweg verwendet),
muss die Erfassungsschnittstelle das 802.1Q-Tag im Frame erhalten: Bei einer Linux-Netzwerkkarte, die es entfernt,
`ethtool -K <iface> rxvlan off`.

### Receive-Offload (GRO/LRO) auf der Erfassungsschnittstelle

Die meisten Netzwerkkarten und Treiber fassen aufeinanderfolgende TCP-Pakete einer Verbindung zu einem großen Frame zusammen, bevor
das Betriebssystem sie sieht (GRO, generic receive offload, im Kernel; LRO, large receive offload, auf
der Karte). Das spart einem Server Arbeit, aber ein Sensor schneidet dann Frames bis 64 KB mit, die nie auf
der Leitung waren: Die echten Paketgrenzen sind weg, und die Industriedecoder, die Nachrichten Paket für
Paket lesen, können Befehle verpassen oder falsch lesen. Schalten Sie beides auf jeder Erfassungsschnittstelle aus (die Haupt- und jede
Mirror-Schnittstelle):

```bash
sudo ethtool -K <iface> gro off lro off
ethtool -k <iface> | grep -E 'generic-receive-offload|large-receive-offload'   # both "off"
```

Die Einstellung geht bei einem Neustart verloren. Halten Sie sie mit der Netzwerkkonfiguration Ihrer Distribution fest, zum Beispiel mit einer
Zeile `post-up /usr/sbin/ethtool -K <iface> gro off lro off` unter der Schnittstelle in `/etc/network/interfaces`, einer
`ethtool`-Einstellung im NetworkManager (`nmcli connection modify <name> ethtool.feature-gro off ethtool.feature-lro off`)
oder einer kleinen systemd-Unit, die den Befehl ausführt, nachdem die Schnittstelle oben ist. Belassen Sie auch die Snap-Länge des Mitschnitts
beim Standard.

DENIS bemerkt zusammengefasste Frames selbst: Ein Frame, der länger ist, als das Netzwerk der Schnittstelle tragen kann (ihre MTU plus
Ethernet-Header, zwei VLAN-Tags und Prüfsumme), auf einer Schnittstelle mit Standard-MTU (1.500 oder weniger) wird
je Schnittstelle gezählt (`denis_capture_oversize_frames_total{iface}` auf `/metrics`, „larger than the network
carries“ auf der Zustandsseite), und die Zustandsseite warnt, solange solche Frames weiter eintreffen. Die eigenen ausgehenden
Frames von DENIS werden nicht gezählt (Segmentation-Offload lässt sie groß aussehen, bevor die Karte sie teilt). Auf einer
Schnittstelle mit Jumbo-Frames oder wo sich die MTU nicht lesen lässt, findet keine solche Prüfung statt. Dieselben Zähler zeigen
Frames, die der Mitschnitt gekürzt hat, und IPv4-, ARP- oder IPv6-Frames, deren Header nicht gelesen werden konnte.

### Doppelte Pakete von einem Mirror

Eine SPAN-Sitzung, die beide Richtungen zweier miteinander sprechender Ports spiegelt, gibt DENIS jedes Paket
zwischen ihnen zweimal, wenige Mikrosekunden auseinander. Standardmäßig **zählt** DENIS diese Kopien je Erfassungsschnittstelle
(Einstellungen > Erfassung > Doppelte Pakete) und entfernt keine; die Zustandsseite warnt, wenn mehr als 5 % der Pakete einer Schnittstelle
Kopien sind, und der Abschnitt Sichtbarkeit zeigt den Anteil je Quelle. Beheben Sie es am Switch, wo Sie können:
Spiegeln Sie eine Richtung je Port oder das VLAN statt seiner Ports.

Wo sich der Switch nicht ändern lässt, kann ein Administrator für diese Schnittstelle unter
Einstellungen > Erfassung > Entfernen von Duplikaten je Schnittstelle **Kopien entfernen** setzen. Es ist nie Standard, wird je Schnittstelle gesetzt, und
das Speichern verlangt eine Bestätigung, weil eine entfernte Kopie von nichts analysiert wird. Damit verwirft der Mitschnitt-Thread die zweite Kopie eines innerhalb des Fensters (standardmäßig 2 ms) gesehenen Pakets, bevor er sie auswertet:

* Eine Kopie ist dasselbe IP-Paket (Adressen, Ports, Sequenznummern, die ersten 64 Byte Inhalt); TTL, DSCP und VLAN dürfen abweichen. Eine echte Neuübertragung trifft meist Hunderte Millisekunden später ein. Pakete, deren Bytes nicht beweisen können, dass sie Kopien sind, werden gezählt, aber nie entfernt: jedes IPv6-Paket (IPv6 hat keine Paket-ID, sodass eine schnelle Neuübertragung oder ein wiederholtes Datagramm gleich aussieht), IPv4-Pakete mit ID 0, UDP-Datagramme ohne Prüfsumme mit mehr als 64 Bytes Nutzlast, TCP-Segmente ohne Nutzdaten (doppelte Quittungen) und IP-Fragmente. In der Praxis gilt das Entfernen für IPv4-Pakete.
* Industrielle Nachrichten (GOOSE, Sampled Values, PROFINET, TCP und UDP auf einem Industrieport) werden nie entfernt:
  Kein industrieller Befehl geht durch das Entfernen von Duplikaten verloren. Sie werden gesondert gezählt.
* Eine Kopie, die auf einer anderen Verbindung kam (andere Ethernet-Adressen oder ein anderes VLAN, wie auf beiden Seiten eines Routers), wird
  gezählt, aber behalten: Sie trägt den Layer-2-Beleg des Geräts auf dieser Seite.
* Setzen Sie eine Schnittstelle auf **Aus**, um sie ganz auszunehmen („nicht deduplizieren“).

**Sicherheitsventil.** Würden in einer Prüfung mehr als 60 % der Pakete, die eine Schnittstelle betrachtet hat (mindestens 2.000
Pakete, alle 5 Sekunden geprüft), als Kopien entfernt (ein verdoppelter Strom sind 50 %, mehr deutet also auf eine
Mirror-Schleife oder auf Pakete, die nur gleich aussehen), oder muss ihre Tabelle mehr als 10 % ihrer Pakete
aufgeben, während sie noch Kopien haben könnten, schaltet DENIS diese Schnittstelle sofort auf reines Zählen zurück, speichert das,
schreibt `capture.dedup.auto_off` ins Audit-Protokoll und warnt auf der Zustandsseite, bis ein Administrator den
Modus der Schnittstelle erneut setzt.

**Zwei Schnittstellen mit demselben Verkehr.** Mit eingeschaltetem **Kopien über Erfassungsschnittstellen hinweg zusammenführen** sucht eine
Schnittstelle ein Paket auch in den Tabellen der ihr übergeordneten Schnittstellen: zuerst eine, die mit „die Kopie dieser
Schnittstelle behalten“ markiert ist, dann die Hauptschnittstelle, dann nach Namen (höchstens vier). Eine Schnittstelle, die Kopien entfernen soll,
verwirft ein Paket, das eine höherrangige Schnittstelle schon innerhalb des Fensters geliefert hat; eine, die nur zählt, zählt
es. Die höchstrangige Schnittstelle verwirft nie ein Paket wegen einer anderen, sodass ein Paket nie auf
beiden verworfen wird. Hat der Thread der höherrangigen Schnittstelle ihre Kopie noch nicht erreicht, gehen beide durch: Das Zusammenführen kann
eine Kopie verpassen, es verliert nie ein Paket. Das funktioniert nur innerhalb eines DENIS-Prozesses; Kopien zwischen dem Agenten eines entfernten
Standorts und dem Master werden nicht zusammengeführt, und die Überlappungsschätzung (`W_SOURCE_OVERLAP`) meldet sie weiter.

**Kosten und Speicher.** Jede zählende Schnittstelle hält eine feste Tabelle mit 65.536 Paketen (1 MiB, einmal belegt), sodass 17
Schnittstellen 17 MiB belegen; das ist Mitschnittspeicher, getrennt von der Grenze der Erkennungsregeln. Gemessen mit
`cargo run --release --example capture_dedup_bench` auf einem Laptop der Apple-M-Serie: etwa 49 ns je Frame für den
ganzen Pfad in `observe` und in `on`, mit oder ohne Zusammenführen (der Parser kostet etwa 64 ns je IMIX-Frame), was
unter 2 % eines Kerns bei 1 Gbit/s IMIX (350.000 Pakete pro Sekunde) liegt.

`/metrics` hat `denis_capture_duplicates_total{source}`, `denis_capture_dedup_removed_total{source}`,
`denis_capture_dedup_merged_total{source}` und `denis_capture_dedup_merged_pair_total{source,kept}`.

### Mitschnittpuffer an einem belebten Mirror

Das Betriebssystem hält mitgeschnittene Pakete in einem Puffer, bis DENIS sie liest. Pausiert DENIS einen Moment
(eine ausgelastete Festplatte, ein Schwall neuer Geräte) und der Puffer füllt sich, verwirft der Kernel Pakete: Sie erscheinen als
`denis_capture_dropped_packets_by_iface{iface}` auf `/metrics` und als verworfene Pakete auf der Zustandsseite. Der
Standardpuffer des Systems (etwa 2 MiB unter Linux, weniger unter macOS) fasst nur wenige Millisekunden eines belebten 1-Gbit/s-Mirrors,
deshalb öffnet DENIS jede Mirror-Schnittstelle mit einem 32-MiB-Puffer. Die Hauptschnittstelle behält den Standard
des Systems.

`--capture-buffer-mib` (oder `DENIS_CAPTURE_BUFFER_MIB`) ändert ihn, in MiB von 0 (Standard des Systems) bis
1024:

```bash
denis run --iface eth0 --mirror-iface eth1 --capture-buffer-mib eth1=128   # one interface
denis run --iface eth0 --mirror-iface eth1 --capture-buffer-mib 64          # every capture interface
DENIS_CAPTURE_BUFFER_MIB=eth1=128,eth2=64 denis run ...                     # several, in the environment
```

Ein Wert für eine benannte Schnittstelle hat Vorrang vor einem ohne Namen; der zuletzt angegebene Wert zählt. Der Puffer belegt
so viel Speicher je Schnittstelle. Lehnt das System die Größe ab (eine Speichergrenze), wird die Schnittstelle mit dem
Standard des Systems geöffnet, und DENIS protokolliert eine Warnung. Unter macOS begrenzt das System den Puffer selbst (`sysctl
debug.bpf_maxbufsize`).

`--capture-batch-ms` ist standardmäßig aus. Damit verlassen Mirror-Schnittstellen den Sofortmodus, und das System übergibt
Pakete stapelweise, spätestens nach so vielen Millisekunden (10 bis 250). Bei hoher Paketrate bedeutet das
weniger Aufwecken; es ist noch nicht bei Leitungsgeschwindigkeit gemessen, behalten Sie also den Standard, sofern Ihre eigene
Messung damit nicht weniger verworfene Pakete zeigt. Beim AF_PACKET-Ring (Standard unter Linux, nächster Abschnitt) legt es
die Zeit fest, nach der stattdessen ein teilweise gefüllter Block übergeben wird.

### Mitschnitt-Backend: der AF_PACKET-Ring unter Linux

Seit 4.8.0 liest DENIS unter Linux jede Erfassungsschnittstelle standardmäßig über einen eigenen **AF_PACKET-Ring** (TPACKET_V3): Der Kernel legt die Pakete in Speicher, den er mit DENIS teilt, in Blöcken von 256 KiB, und DENIS liest einen ganzen Block auf einmal, statt jedes Paket einzeln anzufordern. Er ist schneller als libpcap (auf virtuellen Schnittstellen gemessen, siehe unten; auf einem echten Adapter bei sehr wenig Verkehr zeigte sich kein Geschwindigkeitsunterschied) und die Grundlage dafür, eine belebte Schnittstelle in einem späteren Release mit mehreren Workern zu lesen. libpcap bleibt: unter macOS und Windows immer, und unter Linux, wenn sich der Ring nicht öffnen lässt (eine Schnittstelle, die kein Ethernet ist, ein Kernel älter als 3.19, ein Container, der ihn verweigert) oder im Betrieb dreimal innerhalb von zehn Minuten ausfällt (eine ausgeschaltete oder entfernte Schnittstelle zählt nicht, und alle gemeinsam ausfallenden Worker einer Schnittstelle zählen einmal); DENIS protokolliert dann einmal je Schnittstelle eine Warnung und verwendet dafür bis zum nächsten Start libpcap.

**Was gleich ist** (dokumentiert: `pcap-linux.c` von libpcap 1.10, dafür gelesen; verifiziert, wo ein Test genannt ist):

* der Kernelfilter: derselbe Ausdruck, von libpcap kompiliert, wobei jedes Annehmen auf die Snap-Länge von 1.600 Byte begrenzt ist
  (dokumentiert); die Frames werden bei 1.600 Byte abgeschnitten und wie bei libpcap als gekürzt gezählt (verifiziert:
  `a_frame_is_cut_at_the_snap_length_as_libpcap_cuts_it`);
* das VLAN-Tag, das der Kernel aus einem Frame nimmt, wird wie bei libpcap wieder eingefügt, sodass die VLAN-Ergebnisse gleich sind
  (verifiziert an synthetischen Blöcken: `the_afpacket_ring_reader_gives_the_same_result`, die Referenzaufzeichnung mit
  VLAN-getaggten und industriellen Layer-2-Frames ergibt dieselben Geräte, Verkehrsflüsse, industriellen Operationen und Warnungen; verifiziert
  an einem veth-Paar und auf Loopback, wo Ring und libpcap dieselben Bytes lesen: `tests/afpacket_loopback.rs` und der
  Laborlauf in `dev/evidence-4-8-0-A5-afpacket.md`);
* die Erfassungszeit jedes Pakets (der Stempel des Kernels, dieselbe Quelle wie bei libpcap) und die drei Zähler: empfangen,
  verworfen (der Ring war voll, wie `PACKET_STATISTICS` zählt, plus jeder Frame eines Blocks, den DENIS nicht lesen konnte) und
  von der Schnittstelle verworfen (`rx_missed_errors` und `rx_fifo_errors` von `/sys/class/net/<interface>/statistics`, wie
  libpcap 1.10 sie zählt; dokumentiert). Ein Anstieg des Verworfenen-Zählers wird als Lücke `capture_loss` festgehalten, wie bei
  libpcap (verifiziert an einem veth-Paar mit angehaltenem Verbraucher).

**Was anders ist** (was libpcap tut, der Ring nicht tut oder anders tut):

* **Zustellverzögerung.** libpcap im Sofortmodus (Hauptschnittstelle) übergibt jedes Paket sofort. Der Ring übergibt einen
  teilweise gefüllten Block spätestens nach 20 ms auf der Hauptschnittstelle und 100 ms auf einer Mirror-Schnittstelle (einen vollen Block
  sofort). Die Erkennung arbeitet in 10-Sekunden-Fenstern, sodass dies nichts ändert, was sie findet (Vermutung); es ist eine Verzögerung von bis
  zu dieser Zeit, bevor auf einer ruhigen Leitung ein Paket gelesen wird.
* **`--capture-batch-ms`** legt das libpcap-Lesezeitlimit von Mirror-Schnittstellen fest; beim Ring legt es stattdessen die
  Übergabezeit eines teilweise gefüllten Blocks fest (10 bis 250 ms).
* **Ringgröße.** `--capture-buffer-mib` legt die Größe des Rings fest; ohne es ist der Ring auf der Hauptschnittstelle 4 MiB groß (libpcap:
  der Standard des Systems, etwa 2 MiB) und auf einer Mirror-Schnittstelle 32 MiB (wie bei libpcap).
* **Das Schlüsselwort `vlan` des Kernelfilters.** libpcap kompiliert den Filter für die aktive Schnittstelle und kann dann ein
  VLAN-Tag prüfen, das der Kernel aus dem Frame genommen hat; der Filter des Rings wird ohne das kompiliert (dokumentiert). Mit einem Tag nehmen beide
  einen getaggten Frame nach seinem inneren Typ an. Mit zwei Tags (QinQ) können sich die Klauseln für getaggte Frames unterscheiden; die zusätzlichen
  Klauseln, die DENIS für Frames hinzufügt, die ihr Tag noch tragen, decken das nur bei eingeschalteter Verkehrsabrechnung ab (Vermutung:
  in der Praxis gleich; an einem Trunk nicht verifiziert).
* **Loopback.** Ein Packet-Socket sieht jedes Paket auf `lo` zweimal (hinaus und herein); der Ring lässt die ausgehende
  Kopie mit `PACKET_IGNORE_OUTGOING` weg, wie libpcap (verifiziert auf Loopback). Ein Kernel älter als 4.20 kann das nicht, und
  dann wird `lo` mit libpcap geöffnet.
* **Kernel älter als 3.19** bekommen libpcap (ihr TPACKET_V3 hatte einen Fehler, den libpcap umgeht; Vermutung aus der eigenen
  Prüfung von libpcap).
* **Nur Linux.** Unter macOS und Windows gibt es keinen Ring; die Wahl wird dort nicht angeboten.

**Wie sicher wir bei echter Hardware sind.** Kurz: verifiziert auf virtuellen Schnittstellen und auf einem USB-Adapter an einem Mirror-Port bei niedriger Rate (etwa 70 bis 380 Frames pro Sekunde); noch nicht unter Last, an einem VLAN-Trunk oder bei 10 Gbit/s verifiziert. Im Einzelnen: verifiziert auf einem Paar virtueller Schnittstellen (veth) in einer Linux-VM (Kernel 6.8,
aarch64) und auf Loopback: dieselben Frames wie libpcap, die Zähler, die Lücke `capture_loss` und eine höhere Rate ohne
Verlust als libpcap (festgehalten in `dev/evidence-4-8-0-A5-afpacket.md`; ein Wert für virtuelle Schnittstellen, nicht für eine Karte).
**Verifiziert auf einer echten Netzwerkkarte:** ein USB-Adapter (Treiber `cdc_ncm`) an einem Mirror-Port eines x86_64-Servers (Kernel 6.8),
30 Sekunden lang gleichzeitig mit beiden Verfahren gelesen: Ring und libpcap lasen dieselben 2.004 Frames (gleicher Frame-Hash), ohne
Verwürfe, und zwei Minuten `denis run --passive-only` mit jedem Verfahren zeigten keine Verwürfe. Dieser Verkehr war sehr
schwach (etwa 70 bis 380 Frames pro Sekunde), sagt also nichts über die Geschwindigkeit. **Noch nicht verifiziert:** eine Rate über einigen hundert
Frames pro Sekunde (ein Mirror-Port unter Last), ein VLAN-Trunk, eine Karte, deren Offloads Frames teilen, oder eine 10-Gbit/s-Verbindung:
Dort können Offloads, VLAN-Behandlung und Zeitstempel der Karte abweichen (Vermutung: gleich, da der Kernel beiden Backends dieselben
Pakete übergibt). Sehen Sie einen Unterschied, stellen Sie das Aufnahmeverfahren auf libpcap um (unten) und sagen Sie es uns.

**Wie man sieht, welches Backend verwendet wird.** Das Protokoll sagt es für jede Schnittstelle beim Öffnen, zum Beispiel
`eth1: capture through the AF_PACKET ring (TPACKET_V3, 128 blocks of 256 KiB, a block handed over after 100 ms at the
latest)` oder `eth1: capture through libpcap (capture backend libpcap)`. Die Zustandsseite führt jede Erfassungsschnittstelle mit ihrem
`backend` auf (`afpacket` oder `libpcap`; in `GET /api/system` unter `capture.interfaces`), und Einstellungen → Erfassung → Aufnahmeverfahren und Worker
zeigt das Backend, das jede Schnittstelle jetzt verwendet.

**Wie man wählt.** Unter Linux: Einstellungen → Erfassung → Aufnahmeverfahren und Worker (die Karte unter *Erfassung*): *Automatisch*,
*AF_PACKET-Ring (schneller)* oder *libpcap* (ein Administrator der gesamten Installation; wirkt nach einem Neustart von DENIS; unter
macOS und Windows sagt die Karte, dass der Server über libpcap mitschneidet, und bietet keine Wahl). *Automatisch* speichert
nichts: `--capture-backend` des Startbefehls entscheidet, sonst der eingebaute Standard (der Ring unter Linux); die Karte zeigt,
was das jetzt ist („Automatisch (derzeit ...)“), und sagt es, wenn eine gespeicherte Änderung auf einen Neustart wartet. Dasselbe über die API: `PUT /api/interfaces/capture-backend` mit `{"backend": "libpcap"}` oder
`{"backend": "afpacket"}` (`null`, `{}` oder ein leerer Body lässt wieder die Befehlszeile entscheiden: „Automatisch“). Auf der Befehlszeile `--capture-backend libpcap`
oder `--capture-backend afpacket` (oder `DENIS_CAPTURE_BACKEND`); eine in den Einstellungen gespeicherte Wahl hat Vorrang vor dem Schalter. Ein entfernter
Agent nimmt nur den Schalter.

### Mitschnitt-Worker: eine Schnittstelle von mehreren Prozessorkernen gelesen (Linux)

Seit 4.8.0 kann eine über den AF_PACKET-Ring gelesene Schnittstelle von **mehreren Mitschnitt-Workern** gelesen werden, jeder auf einem eigenen
Prozessorkern. Der Kernel fasst die Ringe der Worker zu einer Fanout-Gruppe (`PACKET_FANOUT`) zusammen und gibt jedes Paket durch ein
kleines Programm von DENIS (`PACKET_FANOUT_CBPF`) genau einem Worker:

* IPv4- und IPv6-Pakete nach ihrem **Adresspaar** (Quelle und Ziel kombiniert, sodass beide Richtungen einer
  Konversation, jede Verbindung zwischen denselben zwei Hosts und jedes Fragment eines Datagramms zum selben Worker gehen);
* jeder andere Frame (ARP, LLDP, GOOSE, Sampled Values, PROFINET) nach seinem **MAC-Adresspaar**, sodass der industrielle
  Layer-2-Verkehr eines Gerätepaars unabhängig vom EtherType bei einem Worker bleibt;
* ein VLAN-Tag wird übersprungen, nie mitgezählt, sodass eine getaggte und eine ungetaggte Kopie einer Konversation beim selben Worker landen.

Jeder Worker führt eigene Tabellen der 10-Sekunden-Fenster (Flows, Konversationen, East-West, DNS, Namen, eingehende
Handshakes); am Ende jedes Fensters fasst DENIS die Teile der Worker zu einem Fenster zusammen, bevor es beurteilt wird. Die
Grenzen sind **geteilt**, nie vervielfacht: Die Fenstertabellen nehmen Platz aus einem Budget je Schnittstelle und Fenster
(höchstens `MAX_KEYS` Schlüssel einer Familie insgesamt, für die anderen dasselbe; der Platz, der in einer vollen Konversationstabelle für Steuerbefehle
freigehalten wird, wird Schlüssel für Schlüssel genommen), die über Fenster hinweg verfolgten Verbindungen (Handshakes) sind eine Zahl für
die Schnittstelle, und die Schleusen, die wiederholte Beobachtungen eines Geräts ausdünnen, sind ein Satz mit einem Satz Obergrenzen.
Jeder Worker hält seinen eigenen industriellen Strom- und Fragmentspeicher mit den vollen Grenzen je Thread (ein Adresspaar wird von
einem Worker gelesen; N Worker halten höchstens N mal 4 MiB übertragene Bytes und 1 MiB Fragmente). Der Ring jedes Workers
bekommt seinen Anteil an `--capture-buffer-mib`, aber nie weniger als 4 MiB: Eine große Übertragung zwischen zwei Hosts landet in einem
Ring, der dann nur seinen Anteil der Zeit hält, die ein Ring der ganzen Größe hielt, sodass der Kernelspeicher das Größere
aus dem Puffer und N × 4 MiB ist. Beobachten Sie `denis_capture_worker_dropped_total` auf einen Worker, der verwirft, während die anderen es nicht tun.

**Die ersten Sekunden eines neuen Geräts (4.9.0).** DENIS schreibt neue Geräte alle zwei Sekunden in seine Datenbank, und ein
Verkehrsfenster wird nur für bereits geschriebene Geräte beurteilt. Ein Fenster, das in den ersten Sekunden eines Geräts schloss, erreichte früher
die Analyse vor diesem Schreiben, und die Konversationen des Geräts in diesem Fenster wurden nicht festgehalten (auf der Zustandsseite als
Flows noch nicht gespeicherter Geräte gezählt); mit einem Worker geschah das, wann immer eine 10-s-Fenstergrenze in die ersten
zwei Sekunden eines Geräts fiel. Jetzt wartet ein solches Fenster auf das nächste Schreiben, höchstens 5 Sekunden und höchstens 16 Fenster, und geht dann wie
zuvor weiter (in den Tests verifiziert; im veth-Test der Serversitzung gingen mit einem Worker 51 Konversationen verloren).

**Wie nah es an einem Worker ist.** Solange keine Fenstertabelle voll ist und kein Worker stockt, sind die Datensätze, Warnungen und
Belege die eines Workers: Die Referenzaufzeichnung, von 2 und 4 Workern gelesen (eine gerade und eine ungerade Aufteilung), ergibt
in den Tests Byte für Byte denselben Text wie mit einem Worker. Seit 4.9.0 gilt das auch für die Regeln, die lernen, während sie
ein Fenster lesen (`new_port`, `new_destination`): Der Detektor liest die Datensätze eines Geräts in einem Fenster in fester Reihenfolge
(Fenster, entfernte Adresse, Protokoll, Port), während er sie früher in der Reihenfolge las, in der die Fenstertabelle sie ausgab, und
diese Reihenfolge unterschied sich je Worker-Anzahl und von Start zu Start (dieselben Frames ergaben in einem Test der Serversitzung 9, 11 und 7
`new_port`-Warnungen mit 1, 2 und 4 Workern; ein Test, der ein Fenster in anderer Reihenfolge liest, ergibt jetzt dieselben
Warnungen, in den Tests verifiziert). Bekannte Unterschiede (Vermutung, wo es so heißt):

* an der Grenze einer Tabelle bleiben je Worker bis zu einige Blöcke von Schlüsseln (höchstens ein Achtel der Grenze) ungenutzt in der
  Hand eines Workers, und *welche* Schlüssel behalten werden, hängt vom Fortschritt jedes Workers ab, nicht von der Mitschnittreihenfolge;
* ein Schlüssel, den zwei Worker beide sehen (ein Gerät mit mehreren Adressen hinter einer MAC, die MAC eines Routers), belegt zweimal Platz;
* ein Fensterteil, der eintrifft, nachdem sein Fenster beurteilt wurde (ein stockender Worker), wird als eigenes Fenster beurteilt, sodass eine
  Regel, die je Fenster zählt, zwei Hälften sieht;
* die Schleusen vergleichen Zeiten von Workern, deren Uhren leicht abweichen, sodass sich unterscheiden kann, welche wiederholte Beobachtung eines Geräts
  durchkommt (Vermutung: selten, und nie eine erste Sichtung);
* Grenzen für Namen je Gerät werden je Worker vor dem Zusammenführen angewendet (Vermutung: ein Randfall mit einem Host hinter vielen
  Serveradressen);
* endet ein Worker, verlässt sein Socket die Gruppe, und der Kernel verteilt die Frames über die anderen, bis auch diese
  anhalten; ein endender Worker hält seine Gruppe sofort an, sodass dies höchstens etwa eine halbe Sekunde dauert;
* Frames, deren Netzwerkheader nicht im ersten Teil des Kernelpuffers liegt (manche Karten und Treiber, Vermutung), werden
  alle dem ersten Worker gegeben; die Prüfung unten findet das.

Was es nicht tut: Ein Hostpaar wird nie auf zwei Worker verteilt (eine große Übertragung zwischen zwei Hosts ist durch die
Geschwindigkeit eines Workers begrenzt); libpcap hat hier keinen Fanout, sodass eine über libpcap gelesene Schnittstelle einen Worker hat; bei Tunnel-Entkapselung (`--tunnel-mirror`) kommt der gespiegelte Verkehr auf einem äußeren Adresspaar an, sodass eine solche Schnittstelle einen
Worker behält; auf einem Kernel ohne den klassischen BPF-Fanout (`PACKET_FANOUT_CBPF`, Linux 4.3 und neuer: Vermutung) oder ohne
eindeutige Gruppen-IDs (`PACKET_FANOUT_FLAG_UNIQUEID`, Linux 4.12 und neuer: Vermutung) behält die Schnittstelle einen Worker, und
das Protokoll sagt warum. Die Duplikattabelle (`capture_dedup`) gibt es je Worker eine (ein Frame und seine Kopien gehen an denselben
Worker), jede einzeln registriert, sodass **über** Schnittstellen hinweg zusammengeführte Kopien in der Tabelle jedes Workers gefunden werden.

**Wie man wählt.** Unter Linux: Einstellungen → Erfassung → Aufnahmeverfahren und Worker → **Worker**: *Automatisch* (kein gespeicherter Wert: `--capture-workers`
des Startbefehls entscheidet, sonst ein Worker, bis DENIS den Host misst, ein späterer Teil von 4.8.0; die Karte
zeigt die Zahl, „Automatisch (vorerst 1)“) oder 1 bis 8. Dasselbe über die API: `PUT /api/interfaces/capture-workers`
mit `{"workers": 4}` oder `{"workers": "auto"}` (`null` oder ein Body ohne `workers` lässt wieder die Befehlszeile entscheiden:
„Automatisch“). Die Karte wird unter macOS und Windows nicht gezeigt. Auf der Befehlszeile `--capture-workers 4` (oder
`DENIS_CAPTURE_WORKERS`). Wirkt nach einem Neustart. Mehr Worker helfen nur, wenn ein Worker nicht mithalten kann (Zustandsseite:
der Auslastungsanteil der Schnittstelle nahe 1,0 oder Verwürfe), und jeder braucht einen freien Kern.

**Wie man es sieht.** Das Protokoll sagt `eth1: capture through 4 AF_PACKET rings in a fanout group (...)`. Die Zustandsseite führt unter
jeder Erfassungsschnittstelle `workers` auf (je Worker: Frames, Frames pro Sekunde, die vom Kernel gezählten empfangenen und verworfenen,
Auslastungsanteil, Wartevorgänge auf Platz in der Beobachtungswarteschlange und deren Zeit; 4.10.0: `fast_path`, wenn der Schnellweg für ruhig laufende
Verbindungen an ist, siehe unten) und `workers_requested`; `/metrics` hat
`denis_capture_worker_packets_total`, `denis_capture_worker_dropped_total`, `denis_capture_worker_busy_ratio` und
`denis_capture_worker_queue_wait_seconds_total` mit den Labels `iface` und `worker`. Ein Worker, der anhält, während die
anderen weiterlaufen, wird als stockend angezeigt (eine Lücke `worker_stalled`), die Worker seiner Schnittstelle werden gemeinsam angehalten und neu
gestartet, und ein von ihm verspätet gesendeter Fensterteil wird als eigenes Fenster beurteilt, nie verworfen.

**Prüfen Sie eine Karte, bevor Sie sich darauf verlassen.** `afpacket_bench capture --iface IF --backend afpacket --workers 4 --secs 30
--real-iface` (liest nur) gibt je Worker die gelesenen und verworfenen Frames aus und endet mit `FANOUT CHECK: OK` oder
`FANOUT CHECK: FAILED` (Rückgabewert 4), wenn der Kernel Frames an einen anderen Worker gab, als die Regel nennt, während alle
Worker liefen (beim Beenden des Laufs gelesene Frames werden gesondert gezählt). `--dump-mismatches 20` gibt die ersten solchen Frames
mit dem, was die Regel darin las, auf stderr aus.

**Wie sicher wir sind.** Die Aufteilungsregel und das Kernelprogramm werden bei jedem Testframe gegeneinander geprüft, und die
Grenzen werden mit acht Workern mit abweichenden Uhren getestet. Verifiziert auf einem virtuellen Ethernet-Paar in einer Linux-VM: Der Kernel
gab jeden Frame dem Worker, den die Regel nennt, jeder Frame wurde einmal gelesen, und DENIS zeigte beide Worker auf der Zustandsseite.
**Verifiziert auf einer echten Netzwerkkarte** (ein USB-Adapter an einem Mirror-Port eines x86_64-Servers, Kernel 6.8, 2026-12-09): mit
2 und mit 4 Workern endete die Prüfung mit `FANOUT CHECK: OK`, ohne Zuordnungsabweichung und ohne Verwürfe (ein früherer Lauf auf demselben
Adapter meldete einen Fehler; die Ursache war das Ende der Prüfung selbst, wenn ein Socket die Gruppe verlässt, und die Prüfung zählt
das nicht mehr). **Wie viel schneller es ist, ist nicht gezeigt**: Der Verkehr war viel zu gering (etwa 60 bis 70 Frames pro
Sekunde), als dass sich ein Gewinn an Geschwindigkeit oder Prozessorlast zeigen könnte, und auf der VM teilen sich Sender und Worker vier virtuelle
Kerne. **Noch nicht geprüft:** ein Mirror-Port unter Last, ein VLAN-Trunk, eine Karte, deren Offloads Frames teilen, eine 10-Gbit/s-Verbindung.

### Schnellweg für ruhig laufende Verbindungen (4.10.0)

Die meisten Pakete an einem Uplink-Mirror gehören zu Verbindungen, die seit einer Weile laufen: ein Download, ein Backup in die
Cloud, ein Videoanruf. Jeder Mitschnitt-Worker führt eine kleine Tabelle der Verbindungsrichtungen, die er bereits vollständig gelesen
und unauffällig gefunden hat: Die volle Lesung ergab nur den Zähler des Flow-Datensatzes und höchstens die zwei Sichtungen (den Router als nächsten
Sprung, die Adresse des Geräts), die ohnehin einige Sekunden zurückgehalten werden. Ein späteres Paket einer solchen Richtung nimmt einen
kürzeren Weg: Seine Header werden einmal gelesen, und es wird vom selben Code in denselben Flow-Datensatz gezählt. Nichts, was
gespeichert, gesendet oder alarmiert wird, ändert sich; die Referenzaufzeichnungen ergeben mit und ohne die Tabelle byte-gleiche Ergebnisse,
mit einem, zwei und vier Workern.

Ein Paket nimmt nie den Schnellweg, wenn es eine TCP-Verbindung öffnet, schließt oder zurücksetzt; wenn es ein Fragment ist; wenn seine TTL
(Hop-Limit) von den vorherigen Paketen abweicht; wenn seine Nutzdaten wie ein TLS-Handshake oder auf einem HTTP-Port wie eine HTTP-Anfrage beginnen
(Namenserfassung und TLS-Fingerabdruck lesen diese); auf den Ports von DNS, DHCP, mDNS, LLMNR, NetBIOS-Namen
und SSDP; wenn es Verkehr zwischen zwei lokalen Geräten oder aus einem Mirror-Tunnel ist; wenn es der eigene Verkehr von DENIS ist. Eine Verbindungsrichtung geht mindestens alle 5 Sekunden erneut durch die volle Lesung, und sofort, wenn sich die überwachten Subnetze, die Router-Liste oder ein Mitschnittschalter ändern. Eines von 4.096 Paketen, das den Schnellweg nehmen könnte, wird stattdessen vollständig gelesen und mit dem
verglichen, was die Tabelle erwartete: Eine Abweichung wird gezählt, die Tabelle für diese Schnittstelle bis zum nächsten Start abgeschaltet,
und die Zustandsseite sagt es („disagreed with the full read“). Ein Worker, dessen Tabelle eine Sekunde lang weniger als vier von zehn Nachfragen
beantwortet (viele kurze oder neue Verbindungen, mehr Verbindungen, als die Tabelle fasst), fragt sie 10 Sekunden lang nicht mehr; während er nicht
fragt, kostet ein Paket nicht mehr als ohne die Tabelle.

**Speicher.** 32.768 Einträge zu 112 Byte je Mitschnitt-Worker, einmal belegt: 3,5 MiB je Worker (also 28 MiB mit acht
Workern). Das ist Mitschnittspeicher, getrennt von der Grenze der Erkennungsregeln.

**Einstellung und Zustandsseite.** Die Einstellung `capture.flow_fast_path` (ein JSON-Boolean; nichts Gespeichertes bedeutet in 4.10.0 aus)
schaltet ihn ein. Sie wird einmal beim Start gelesen: Eine Änderung wirkt beim nächsten Start von DENIS. Es gibt keinen Schalter in der Konsole. Die Zustandsseite zeigt
je Mitschnitt-Worker (`capture.interfaces[].workers[].fast_path`): die Frames, die ihn nahmen (`hits`), die Frames, die ihn hätten
nehmen können und vollständig gelesen wurden (`misses`), die belegten Einträge, wie oft die Tabelle geleert wurde (`generation_moves`), die
verglichenen Frames und wie viele abwichen, wie oft der Worker aufhörte, sie zu fragen, und ob sie abgeschaltet wurde.

**In 4.10.0 standardmäßig aus.** Das Projekt erlaubt eine Änderung des Mitschnittpfads nur, wenn keine gemessene Mischung mehr
als 3 % langsamer wird. In der Messung unten war eine Mischung ohne lange Verbindungen (DNS-Anfragen und -Antworten) 3,6 % langsamer
als der Build vor dem Schnellweg, deshalb liefert 4.10.0 ihn ausgeschaltet aus; schalten Sie ihn mit der Einstellung ein, wo der meiste Verkehr aus langen
Verbindungen besteht (ein Uplink-Mirror, eine Backup- oder Videoleitung).

**Was er spart (gemessen, Lenovo M80q mit einem i5-10500T, im Speicher: erzeugte Frames, keine Netzwerkkarte, Mediane aus fünf
Läufen zu je 10 Sekunden).** Ein Mitschnitt-Worker, nur Frames langer Verbindungen (Daten und Quittungen in beide Richtungen): bei
256 Verbindungen 2,25 Millionen Frames pro Sekunde ohne Schnellweg und 3,13 Millionen mit ihm (39 % mehr); bei 4.096
Verbindungen 2,19 und 2,88 Millionen (32 % mehr); bei 65.536 Verbindungen (mehr, als die Tabelle fasst) hält die Tabelle sich selbst an,
und die Rate bleibt wie zuvor (2 % mehr). Die ungünstigste Mischung mit allem eingeschaltet und 80 % ihrer Frames auf langen
Verbindungen: 18 % mehr mit einem Worker, 8 % mehr mit zwei und mit vier. Mischungen ohne lange Verbindungen gewinnen nichts
(zwischen 4 % weniger und 2 % mehr). Das sind Obergrenzen des Analysepfads, keine Netzwerkgeschwindigkeiten; eine Karte wurde nicht gemessen.

### Prozessorkerne für den Mitschnitt

Seit 4.9.0 können Sie die Prozessorkerne benennen, die die **Mitschnitt-Threads** verwenden dürfen, zum Beispiel um Kerne für andere
Arbeit auf demselben Rechner freizuhalten. Nur die Mitschnitt-Worker werden beschränkt; Analyse, Datenbank und Web-Konsole nicht.

![Einstellungen → Erfassung → Aufnahmeverfahren und Worker: der Teil Prozessorkerne, die DENIS nutzen darf mit Diese Kerne auf 0-3 gesetzt und der Zeile Jetzt in Kraft](../../docs/img/settings-capture-cores.png)

Das Bild zeigt die Karte auf einem Linux-Rechner mit 12 Threads, auf dem die Kerne 0-3 für den Mitschnitt reserviert sind; die Zeile *Jetzt in Kraft* sagt, was die laufenden Mitschnitt-Threads verwenden dürfen, und nach einer Änderung sagt eine Zeile *Ab dem nächsten Start*, was der nächste Start verwenden wird.

**Wie man es einstellt.** Auf der Befehlszeile `--capture-cpus 0-3,8` (oder `DENIS_CAPTURE_CPUS`; `auto`, der Standard, ist keine
Beschränkung) oder unter Einstellungen → Erfassung → Aufnahmeverfahren und Worker → **Prozessorkerne, die DENIS nutzen darf**: *Automatisch* (keine Beschränkung,
nichts gespeichert) oder *Diese Kerne* mit einer Liste wie `0-3,8` (Zahlen und Bereiche durch Kommas getrennt, Leerzeichen erlaubt, ein
doppelt genannter Kern zählt einmal, höchstens Kern 1023). Dasselbe über die API: `PUT /api/interfaces/capture-cpus` mit
`{"cpus": "0-3,8"}`; `{"cpus": null}` oder `""` hebt es auf. **Der Startbefehl hat Vorrang, wenn er Kerne nennt**: Nennt
`--capture-cpus` Kerne, wird eine in den Einstellungen gespeicherte Liste behalten, aber nicht verwendet, und die Karte sagt das (anders als beim
Aufnahmeverfahren und der Worker-Anzahl, wo die Einstellung Vorrang hat). `--capture-cpus auto` ist dasselbe wie das Weglassen der Option:
Eine in den Einstellungen gespeicherte Liste bleibt in Kraft; um eine gespeicherte Beschränkung zu entfernen, wählen Sie in den Einstellungen *Automatisch* (oder `PUT` mit
`{"cpus": null}`). Wirkt beim nächsten Start von DENIS; bis dahin zeigt die Karte, was jetzt in Kraft ist
und was der nächste Start verwenden wird.

**Was DENIS verwendet.** Die von Ihnen benannten Kerne, **geschnitten** mit drei Mengen des Rechners: den Kernen, die online sind
(`/sys/devices/system/cpu/online`), den Kernen, die der DENIS-Dienst verwenden darf (`Cpus_allowed_list` in `/proc/self/status`: die
`CPUAffinity=` der systemd-Unit, das cpuset ihrer cgroup, `taskset`), und dem CPU-Satz des Host-Helfers (sein Drop-in von
`denis.service`, siehe [Den Computer betreuen](host-care.md)). Die Antwort sagt, welche Menge Kerne weggenommen hat, zum
Beispiel „Sie haben 0-7 verlangt; DENIS darf 0-3 verwenden, weil der Dienst auf 0-3 beschränkt ist.“ Eine nicht lesbare Menge wird
als unbekannt angezeigt und nicht zum Einengen der Liste verwendet. Eine Liste, von der kein Kern verwendet werden darf, wird beim Speichern abgelehnt
(`409 capture_cpus_none_allowed`); eine unlesbare Liste wird mit `400 bad_capture_cpus` abgelehnt. Darf bei einem Start keiner der
Kerne mehr verwendet werden (der Rechner hat sich geändert), werden die Mitschnitt-Threads nicht beschränkt, und die Zustandsseite sagt das.

**Wie die Kerne verwendet werden.** Jeder Mitschnitt-Worker bindet seinen eigenen Thread an einen Kern dieser Menge (`sched_setaffinity`), die
Worker jeder Schnittstelle nehmen die Kerne reihum. Eine Schnittstelle, deren Mitschnitt neu geöffnet wird (ihr Link kam zurück, eine
erneute Prüfung), nimmt dieselben Kerne wie zuvor, sodass ein Wiederöffnen nie zwei Worker auf einen Kern legt, während ein anderer untätig bleibt. Die
Worker-Anzahl wird nicht geändert: *Automatisch* ist ein Worker, braucht also nie mehr Kerne, als Sie erlauben; eine ausdrücklich gesetzte Zahl bleibt, und wenn sie größer ist als die Zahl der Kerne,
teilen die Worker sie sich, und die Karte sagt das. Ein vom System abgelehntes Binden wird protokolliert und gezählt (`pin_failed`), und dieser
Thread läuft dort, wo das System ihn platziert; der Mitschnitt geht weiter. Unter macOS und Windows bleibt die Einstellung erhalten, und die Karte sagt, dass sie
auf diesem System nicht angewendet wird.

**Wie man es sieht.** `capture.cpus` der Zustandsseite und `GET /api/interfaces/capture-cpus` (`in_force`) nennen die Quelle
(`flag`, `saved` oder `default`), die verlangten Kerne, die drei Mengen, die wirksamen Kerne und die Erklärung; das Protokoll
sagt beim Start `processor cores for capture: ...`, wenn Kerne verlangt wurden.

**Ein Vorschlag (4.10.0).** Unter Linux schlägt die Karte außerdem eine Kernliste für die Mitschnitt-Worker des nächsten Starts vor, mit
*Warum diese Auswahl* für jeden Kern. **Nichts wählt selbst Kerne**: *Automatisch* bleibt ein Worker je Schnittstelle, die
nicht gebunden ist. *Diese Kerne eintragen* schreibt die Liste nur in das Feld; gespeichert wird sie mit **Speichern**, wie eine Liste, die Sie
selbst eintippen, und Sie können sie vorher ändern, um die Worker von Hand zu platzieren. DENIS schlägt je Mitschnitt-Worker einen Prozessorkern vor,
immer innerhalb der Kerne, die es verwenden darf (die drei Mengen oben), in dieser Reihenfolge: ein Thread je physischem Kern; hat der
Rechner mehrere Speicherknoten (NUMA) und liegen alle Mitschnittkarten an einem davon, zuerst die Kerne dieses Knotens; dann
Leistungskerne vor Effizienzkernen. Es gibt keinen Vorschlag, und die Karte sagt warum, wenn sich die Kerne, die DENIS verwenden darf,
nicht lesen ließen, wenn nichts über sie bekannt ist oder wenn sie für diese Worker-Anzahl alle gleich sind (eine virtuelle
Maschine oder ein Worker auf einem Prozessor mit nur einer Kernart).

**Was DENIS über den Rechner liest (4.10.0).** *Dieser Computer: Kerne, Aufnahmekarten und AF_XDP* auf derselben Karte und
*Kerne, Aufnahmekarten und AF_XDP* auf der Zustandsseite führen auf: wie viele Prozessorkerne es gibt und auf wie vielen physischen Kernen, die
Leistungs- und Effizienzkerne, wo das System sie benennt, die Speicherknoten und für jede Erfassungsschnittstelle ihren Treiber,
die Zahl ihrer Empfangswarteschlangen und ihren Speicherknoten. Gelesen wird aus `/sys`; nichts wird geändert. Was nicht lesbar ist, wird
als unbekannt angezeigt. Unter macOS und Windows kann DENIS es nicht sagen. In einem Container sind die Werte die des Hosts.

**Könnte AF_XDP hier funktionieren? (4.10.0, nur Erkennung.)** AF_XDP ist ein schnellerer Weg des Linux-Kernels, Pakete an ein
Programm zu übergeben. **DENIS verwendet es nicht**; die Zeilen sagen nur für jede Erfassungsschnittstelle *möglich*, *nicht möglich* mit den
Gründen oder *nicht feststellbar* mit dem, was unbekannt ist. DENIS betrachtet die Kernelversion (4.18 oder neuer), ob der Treiber der
Karte es in diesem Kernel nativ unterstützt (und ohne jedes Paket zu kopieren), die Capabilities, mit denen DENIS läuft
(`CAP_NET_ADMIN`, `CAP_NET_RAW` und `CAP_BPF` oder, vor Linux 5.8, `CAP_SYS_ADMIN`), und die Grenze für gesperrten Speicher (mindestens
16 MiB oder `CAP_IPC_LOCK`). Es lädt kein Programm und ändert nichts an der Karte. *Nicht möglich* wegen fehlender
Capabilities ist die normale Antwort für einen Dienst mit wenigen Rechten: Es ist kein Fehler, und es ist nichts zu ändern.

**Wie sicher wir sind.** Die Liste, der Schnitt und die Formulierungen werden mit nachgebildeten Mengen des Rechners getestet; das Binden eines
Threads an einen Kern und das Zurücklesen wird unter Linux getestet. Auf der Kunden-Appliance oder unter Last noch nicht geprüft.
Der Vorschlag ist eine **Vermutung**: Keine Platzierung wurde gemessen, und Hybridprozessoren, mehrere Speicherknoten und Serverkarten wie die Intel X710 wurden nur mit erfundenen Beschreibungen solcher Rechner getestet. Die AF_XDP-Antwort ist ebenfalls eine
Vermutung: Die Treiberliste ist dokumentiert (die Treibertabelle von docs.ebpf.io, gelesen im Dezember 2026), aber nichts wird ausprobiert,
und eine Distribution kann in einem älteren Kernel Unterstützung nachgerüstet haben.

### Protokollerkennung am Inhalt

Für jeden Flow zwischen einem Gerät und dem Internet liest DENIS die ersten Bytes der ersten zwei Pakete, die Daten tragen (höchstens 64 Byte von jedem), und entscheidet daraus, welches Protokoll der Flow führt, egal auf welchem Port er läuft: TLS, SSH, HTTP, FTP, SMTP, IMAP, POP3, Telnet, SIP, RTSP, MQTT, Redis, TFTP, SMB, RDP, Kerberos, MSSQL, NFS, NTP, SNMP, LDAP, OpenVPN, WireGuard, IKE und QUIC, die unten aufgeführten Industrieprotokolle und (4.10.0) VNC, RDP über UDP, L2TP, PPTP, STUN, DTLS, RustDesk, TeamViewer (nur auf Port 5938) und den HTTP-Transport des NetSupport Manager, mit ihren Belegen und Grenzen unter [Verbindungsprotokolle](connection-protocols.md#fernzugriff-tunnel-und-peer-to-peer-medien-4100). Der Port entscheidet nie: Ein Flow, dessen erste Pakete zu keinem davon passen, bleibt **nicht entschieden**, ebenso DNS, das DENIS erkennt, hier aber nicht benennt. Die Antwort wird mit dem Flow-Datensatz aufbewahrt (`protocol`, mit `protocol_basis` `content`). Von den Nutzdaten wird nichts gespeichert oder gesendet. Die Signaturen von 4.10.0 kosten wenig (gemessen am 2026-12-21 auf einem Lenovo M80q, i5-10500T, mit im Speicher vom Flood-Werkzeug erzeugten Frames, fünf abwechselnde Runden gegen das Programm ohne sie, Mediane): zwischen 0,8 Prozent weniger und 1,8 Prozent mehr analysierte Frames pro Sekunde mit jeder Regel an bei 1, 2 und 4 Mitschnitt-Workern und im Nutzdaten-Szenario; echter Verkehr und andere Hardware werden abweichen.

**Industrieprotokolle: durch den Inhalt bestätigt oder nur eine Portvermutung.** Diese werden an der Struktur ihrer
ersten Pakete auf jedem Port erkannt (Modbus auf Port 1502 ist Modbus), mit strengeren Prüfungen als auf ihrem üblichen Port (eine Länge, die
das Paket füllen muss, feste Nullfelder, die Header-Prüfsumme von DNP3):

| Durch den Inhalt bestätigt, auf jedem Port | Was geprüft wird |
|---|---|
| Modbus/TCP | der MBAP-Header (Protokoll-ID 0, eine Länge, die das Paket füllt), ein öffentlicher Funktionscode und seine Größe |
| S7comm und S7comm-plus (Siemens) | ISO-on-TCP mit dem S7-Header oder eine Verbindungsanfrage mit den Transport-Selektoren von S7 |
| EtherNet/IP | der Kapselungsheader (ein bekannter Befehl, eine Länge, die das Paket füllt, Optionen 0) |
| DNP3 | Startbytes 0x05 0x64 und die Header-CRC |
| BACnet/IP | der BVLC-Header (Typ 0x81, eine Funktion, die Länge des Datagramms) und die NPDU-Version |
| OPC UA | Nachrichtentyp und Größe; bei einem Hello Protokollversion und Puffergrößen |
| IEC 60870-5-104 | der APCI-Rahmen und bei Daten ASDU-Typ und -Ursache |
| Omron FINS | der FINS-Header und ein Befehlscode, den DENIS kennt (UDP), oder der FINS/TCP-Header |
| HART-IP | der Header mit einem Byte-Zähler, der dem Paket entspricht |
| KNXnet/IP | der Header (Länge 6, Version 0x10, ein Diensttyp, die Länge des Pakets) |
| MQTT | das CONNECT- oder CONNACK-Paket |

**Nur nach Port** benannt (eine *Portvermutung*, nie ein erkanntes Protokoll; Konsole und Warnungen sagen das in Worten):
EtherNet/IP I/O auf UDP 2222, CoAP, IEC 61850 MMS, PROFINET, CODESYS, Niagara Fox, GE SRTP, MELSEC, PCWorx,
Unitronics PCOM, Red Lion Crimson und jedes Industrieprotokoll innerhalb von TLS (Modbus, OPC UA, IEC 104, DNP3, MQTT und MMS
auf ihren sicheren Ports: Der Inhalt ist TLS, und das ist es, was bestätigt wird). Die Ports einer Portvermutung stammen aus einer Tabelle,
die mit DENIS geliefert wird (`src/port_table/ports.tsv`, erzeugt von `tools/gen-port-table.py` aus der IANA-Dienstnamenregistrierung und
den eigenen Dokumenten der Protokolle; DENIS lädt sie nie herunter); jede Zeile sagt, ob der Port gegen die IANA-Registrierung
geprüft wurde (dokumentiert) oder nicht (Vermutung). Wie jedes Protokoll hier werden die industriellen in diesem Release nur auf Flows
zwischen einem Gerät und dem Internet beurteilt; die industriellen Konversationen zwischen lokalen Geräten liest DENIS wie bisher mit
eigenen Decodern auf den üblichen Ports.

Was ein „Flow“ hier ist: ein Gerät, eine entfernte Adresse, ein Transport (TCP oder UDP) und ein Dienstport in einem 10-s-Fenster.
**Wie der Dienstport bestimmt wird** (4.9.0: Jeder Flow-Datensatz sagt es in `port_basis`): `handshake`, wenn ein TCP-Handshake der
Verbindung gesehen wurde (das SYN, das SYN+ACK oder ein SYN+ACK, das das Gerät früher von diesem Port sendete):
bestätigt; `first_packet` für UDP, dessen zwei Ports beide 1024 oder höher und beide unter 32768 oder beide darüber sind (die Zahlen
sagen nichts): Die Seite, die das erste von DENIS gesehene Paket sendete, gilt als Client, eine Vermutung, da der Mitschnitt danach
begonnen haben kann; sonst `ports`: der kleinere Port, oder der der Gegenseite, wenn der Port des Geräts selbst 1024 oder höher ist und
der der Gegenseite unter 32768, eine Vermutung. Nur die Pakete selbst werden verwendet, nie der Portscan oder das Inventar. Fehlt
bei ICMP und in Datensätzen von vor 4.9.0. Alle Verbindungen eines Geräts zum selben entfernten Dienst in einem Fenster teilen eine Entscheidung, getroffen an den ersten zwei
Datenpaketen des Fensters; ist sie gefällt, wird kein späteres Paket davon in diesem Fenster gelesen. Im nächsten Fenster wird
erneut an dessen ersten Datenpaketen beurteilt. So wird eine Sitzung, die das Protokoll wechselt, je Fenster nach dem gemeldet,
was das Fenster zuerst sah: Eine SMTP-, IMAP-, POP3-, FTP- oder LDAP-Sitzung, die auf STARTTLS hochschaltet, oder eine RDP-Sitzung nach ihrer
Aushandlung wird im Fenster, das den Anfang sah, als eigenes Protokoll und in den späteren Fenstern als TLS gemeldet. Melden
zwei Mitschnitt-Worker oder Schnittstellen verschiedene Protokolle für denselben Flow in einem Fenster, wird das spezifischere
behalten: Jedes andere Protokoll hat Vorrang vor TLS.

Was es nicht sehen kann: alles innerhalb von TLS, SSH oder einem VPN (ein Tunnel innerhalb von TLS auf Port 443 ist TLS); SFTP wird als SSH gemeldet,
FTPS, IMAPS und Ähnliches als TLS. Tor wird nicht erkannt; Peer-to-Peer-Verkehr nur an seinen STUN- und DTLS-Paketen. Eine lange Verbindung, deren Anfang DENIS
nicht gesehen hat, bleibt oft nicht entschieden (eine TLS-Verbindung wird dennoch an ihren Record-Headern erkannt). Flows zwischen zwei
lokalen Geräten werden in diesem Release nicht beurteilt.

**Wo es in der API erscheint.** Jedes Ziel, für das die Verkehrs-Baseline eines Geräts Datensätze hält, behält ab 4.8.0 bis zu acht
Dienste (Transport und Dienstport, neueste zuerst) mit dem in einem Fenster dieses Dienstes erkannten Protokoll: Über die
Fenster bleibt die spezifischere Antwort (eine RDP- oder STARTTLS-Sitzung, die später nur TLS zeigt, bleibt RDP oder SMTP), und von
zwei gleich spezifischen Antworten die neuere. Die Zielzeilen von `GET /api/assets/{id}/baseline` und
`GET /api/baseline/destinations` führen `services` und für den neuesten Dienst `transport`, `port` und entweder `protocol`
mit `protocol_basis` `content` oder `port_guess` (den Dienst, den der Port üblicherweise trägt, aus der Porttabelle; eine Vermutung,
nie ein Protokoll). Die Beziehungszeilen von `GET /api/events/{id}/investigate` (`between`) und die industriellen
Konversationen von `GET /api/assets/{id}/context` führen dieselben Felder. Alle sind optional und werden weggelassen, wenn sie fehlen: Ein
vor 4.8.0 festgehaltenes Ziel hat keine, bis es erneut verwendet wird.

Die Einstellung `capture.classify` (ein JSON-Boolean; nichts Gespeichertes bedeutet an) schaltet es aus. Sie wird einmal beim Start gelesen: Eine
Änderung wirkt beim nächsten Start von DENIS. Es gibt noch keinen Schalter in der Konsole. Liegt die Analyse mehr als 30
Sekunden hinter dem Netzwerk, pausiert die Erkennung von selbst und läuft unter 10 Sekunden weiter; jeder Mitschnitt-Worker prüft
die Verzögerung etwa einmal je Sekunde Erfassungszeit. Die Zustandsseite führt die Pause unter den Lücken als „Protokollerkennung pausiert“.
Während einer Pause wird jedes Paket weiterhin abgerechnet, nur wird kein Protokoll entschieden. Solange die Einstellung es abgeschaltet hat,
pausiert es nie (es gibt nichts zu pausieren).

**Wie sicher wir sind.** Die meisten Signaturen folgen Feldern, die die Protokollspezifikation festlegt (dokumentiert); einige Wertebereiche
sind aus der Praxis gewählt, wo die Spezifikation sie offen lässt (Vermutung, im Code markiert): das Wort
SMTP oder FTP in einer 220-Begrüßung, die gebräuchlichen Telnet-Optionscodes, NTP-Root-Delay und -Dispersion, die OpenVPN-Paketlayouts, die S7-Header-Bereiche, die Gateway-Zahl und der FINS/TCP-Header von FINS und die HART-IP-Nachrichtenbereiche. Jede wird in Tests mit gebauten Paketen, abgeschnittenen Paketen und Doppelgängern mit einem falschen Feld geprüft, und DNS-Anfragen werden darauf geprüft, nicht für NTP gehalten zu werden. Zufällige Bytes trafen in den Tests weniger als 1 von 100.000 Mal zu. Noch nicht
gegen Aufzeichnungen echten Verkehrs jedes Protokolls geprüft.

## Benachrichtigungen bei Warnungen

Richten Sie **Slack, Teams, Discord, PagerDuty, Pushover, ntfy, E-Mail, Jira, ServiceNow und signierte Webhooks** in der Konsole ein (*Einstellungen → Benachrichtigungen*, siehe [Alarmierung](alerting.md)); kein Neustart, Schwellen je Kanal, ein Test-Knopf. Der einfache Befehlszeilen-Webhook unten ist der ältere Weg und funktioniert weiterhin:

```bash
# in /etc/denis/env (mode 600), then: sudo systemctl restart denis
DENIS_WEBHOOK=https://hooks.slack.com/services/…
```

Die Adresse eines Webhooks ist ein Geheimnis: Wer sie hat, kann dort posten. `--webhook <address>` funktioniert auch, aber die
Befehlszeile eines Programms kann von jedem Benutzer des Rechners gelesen werden, halten Sie die Adresse also in der Umgebungsdatei. Die Mindestpunktzahl ist
`--webhook-min-score 60`.

Die Nutzlast ist JSON mit `text` (Slack) und `content` (Discord) sowie dem vollständigen Ereignis, sodass
Standard-URLs für eingehende Webhooks funktionieren. Seit 4.4 warten die Warnungen in der Datenbank und werden bis zu
24 Stunden lang erneut versucht (sie überstehen einen Neustart); jede Anfrage trägt einen Header `Idempotency-Key` und
`X-Denis-Event-Id`. Er blockiert nie die Erkennung. Nur Warnungen ab `--webhook-min-score` werden gesendet, und nicht
während des Wartungsmodus oder für ein stummgeschaltetes Gerät. Die Option `--webhook-volatile` bewirkt seit 4.10.1
nichts mehr: DENIS nimmt sie noch an, sagt das bei jedem Start in seinem Protokoll (auch für die Umgebungsvariable
`DENIS_WEBHOOK_VOLATILE`), und eine spätere Version wird sie entfernen, nehmen Sie sie also aus den Optionen des
Dienstes. (Halten Sie die URL in der Umgebungsvariablen; Befehlszeilenargumente sind für andere lokale Benutzer
sichtbar.)

## Daten, Backup und Aufbewahrung

Alles liegt in einer SQLite-Datei (standardmäßig `denis.db` im Arbeitsverzeichnis, oder `--db`).
**Sichern Sie sie** im laufenden Betrieb mit `denis backup` (eine geprüfte, nur für den Eigentümer lesbare Kopie; siehe [Betrieb](operations.md#backup-und-wiederherstellung)):

```bash
sudo -u denis denis backup /backups/denis-$(date +%F).db --db /var/lib/denis/denis.db
```

Stellen Sie wieder her, indem Sie DENIS anhalten und das Backup über die Datenbankdatei kopieren. Ereignisse, Warnungen und Trendproben werden
nach der Aufbewahrungszeit bereinigt: `--retention-days` (Standard 90), bis ein Administrator unter
*Einstellungen → Daten → Datenaufbewahrung* einen Wert speichert (1 bis 1095 Tage; die Konsole schlägt 180 vor), der dann Vorrang hat. Das Register,
Baselines, akzeptierte Risiken, gespeicherte [Konfigurationsdateien](config-files.md) und das Audit-Protokoll werden
nie durch die Aufbewahrung bereinigt; gespeicherte Berichte behalten ihre neuesten (unten). Das
**Entscheidungsprotokoll** (wer
welche Warnung oder welchen Vorfall wann und warum bestätigt, abgeschlossen oder wieder geöffnet hat) hat unter derselben Überschrift eine eigene Frist:
1095 Tage (3 Jahre), sofern ein Administrator sie nicht ändert (90 bis 3650 Tage, oder 0 für dauerhaft). Es überdauert die
Warnungen und Vorfälle, um die es geht, und nur sein eigenes Alter bereinigt es: Das Löschen oder Zusammenführen eines Geräts und *Alle Daten löschen*
lassen es stehen, weil es keine personenbezogenen Daten außer den Benutzernamen und den eingetippten Notizen enthält.

**Speicherplatz für Verbindungsaufzeichnungen** (4.9.0). Die Beziehungen und nachgeschlagenen Namen der Seite Datenverkehr sind auch durch den
Festplattenplatz begrenzt: *Einstellungen → Daten → Speicherplatz für Verbindungsaufzeichnungen*, standardmäßig der kleinere Wert von 10 GB und 10 % der Datenbankfestplatte,
höchstens 85 % dessen, was sie belegen, plus freiem Platz. Ist er voll, gehen die ältesten zuerst; eine von einer früheren Version
aktualisierte Installation warnt nur, bis ein Administrator die Einstellung bestätigt. Einzelheiten unter
[Betrieb](operations.md#platz-für-verbindungsdatensätze).

**Was wie lange aufbewahrt wird** (4.6.2). Jede Tabelle der Datenbank hat eine deklarierte Regel, gezeigt unter *Einstellungen → Daten →
Datenaufbewahrung → Was wie lange aufbewahrt wird* und zurückgegeben von `GET /api/retention` als `tables[]` (`{table, kept: {kind,
…}, note}`; `note`, ab 4.6.2, sagt auf Englisch, was eine Ausnahme länger aufbewahrt oder eine Obergrenze früher entfernt, und fehlt,
wenn es keine gibt). Ein Test schlägt fehl, wenn eine neue Tabelle keine hat. Die Bereinigung läuft einmal pro Stunde. Kurz gefasst:

| Aufbewahrt | Tabellen |
|---|---|
| Die allgemeine Frist oben | Warnungen und Vorfälle (`events`, `incidents`; ein von niemandem abgeschlossener Vorfall und seine Warnungen werden bis zu 365 Tage länger aufbewahrt), Trendproben (`metrics`), Verbindungen (`edges`), aufgehobene Durchsetzungsaktionen und ihre Schritte, entschiedene Sperrvorschläge, der Verlauf der Switch-Standorte und sein Änderungsprotokoll |
| Ihre eigene Frist oben | beobachtete Namen (höchstens die allgemeine Frist), das Entscheidungsprotokoll, die Port-Historie und Port-Stunden (höchstens die neuesten 5.000.000 Stunden), die Läufe und Stunden der Dienstprüfungen, die Konfigurationsänderungen (höchstens die neuesten 100.000), beendete RADIUS-Accounting-Sitzungen |
| Ein festes Alter | Benachrichtigungen 90 Tage (höchstens 50.000; eine noch geltende bleibt), Mitschnittproben 90 Tage, entschiedene Autopilot-Vorschläge und -Entscheidungen 90 Tage (eine Entscheidung, die ein offener Vorschlag nennt, bleibt mit ihm), Identitätsvorschläge 90 Tage (angenommene und abgelaufene; ein offener bleibt, solange er offen ist, ein abgelehnter dauerhaft), Zähler der Regelausgänge 400 Tage, Haltungsverlauf 1.100 Tage, behobene Befunde 180 Tage, Zustellungen 90 Tage (zugestellte 30; höchstens 200.000 abgeschlossene), das Buch der Agentenpakete 7 Tage |
| So lange wie das, wozu sie gehören | was DENIS über ein Gerät weiß (Sichtungen, Baselines, Konversationen, Verbindungen, Identität), die Passkeys, TOTP und der Standortzugriff eines Benutzers, das Token eines Agenten, die Einträge einer Liste |
| Bis ein Administrator sie ändert | das Geräteregister, Einstellungen, Benutzer, API-Token, Zonen und Richtlinien, Bedrohungslisten, Haltungsziele |
| Nur die neuesten | die Verbindungstests (`connection_tests`, die neuesten 200), die Quittungen über einen MSP-Link ausgeführter Änderungsanfragen (`msp_frame_receipts`, die neuesten 10.000 je Link und keine älter als eine Stunde; 4.7.0), gespeicherte Berichte: die geplanten nach *Die neuesten behalten* (standardmäßig 12), die von Hand erstellten nach *Die neuesten von Hand erstellten Berichte behalten* (standardmäßig 500), jede Art für sich; die ältesten gehen, wenn ein neuer Bericht gespeichert wird, im Audit-Protokoll vermerkt |
| Nur der aktuelle Zustand | aktuelle Switch- und Portmesswerte, Importe aus Inventar- und Schwachstellenwerkzeugen (bei jedem Import ihrer Quelle ersetzt; die Zeilen einer abgeschalteten Quelle bleiben, bis sie erneut synchronisiert wird), Zustand der Dienstprüfungen (mit der Prüfung entfernt), Anmeldesitzungen |
| **Dauerhaft** | das **Audit-Protokoll** (`audit`), der Segmentierungsverlauf (`segmentation_history`), Gerätezusammenführungen (`device_merges`) und Telefon-Abonnements des Autopilot (`push_subscriptions`, als widerrufen aufbewahrt). Diese Zeilen löscht noch nichts; eine Frist für das Audit-Protokoll ist eine offene Entscheidung des Eigentümers |

Die Datenbank enthält Ihr Netzwerkinventar und Passwort-Hashes: Schützen Sie sie wie den Dienst selbst
(nur für den Eigentümer lesbare Berechtigungen).

## Aktualisieren

Halten Sie DENIS an, ersetzen Sie die Programmdatei, starten Sie es. Die Datenbank migriert sich beim Start selbst (**nur in eine Richtung**: ältere Builds verweigern
eine neuere Datenbank): Sichern Sie sie zuerst.

Ab 4.6.0 schreibt das neue Programm auf SQLite eine geprüfte Kopie jeder Datenbank in den Ordner `backups`, bevor es sie aktualisiert,
egal wie Sie aktualisiert haben. Kann diese Kopie nicht erstellt werden, wird die Datenbank nicht aktualisiert. Solange eine Aktualisierung noch nicht
bestätigt ist, startet DENIS von selbst keine automatische Reaktion (eine Person kann weiterhin handeln). Muss die Aktualisierung zurückgehen und
erlaubt das Datenbankformat es, wird nur das Programm getauscht; sonst wird die Kopie zurückgespielt. Die Einzelheiten und was
auf PostgreSQL anders ist, stehen unter [Aktualisierungen](updates.md).

## Ressourcenbedarf

Ausgelegt für ein /24 bis etwa 1000 Hosts je Kollektor. Die Verkehrsabrechnung schneidet jeden IPv4-Frame auf der Schnittstelle mit;
auf einer belebten Gigabit-Verbindung verwenden Sie einen schnellen Rechner oder eine eigene Erfassungsschnittstelle. Wie viele Geräte und Konsolenbenutzer eine Datenbank trägt, steht unter [Betrieb](operations.md#wie-groß-kann-eine-installation-sein).

## PostgreSQL und ein zweiter Knoten (optional)

Standardmäßig hält DENIS alles in einer SQLite-Datei. `--database-url postgres://user@host/denis` (das Passwort nur in
`DENIS_DATABASE_PASSWORD`, nie in der URL oder auf der Befehlszeile) verwendet stattdessen PostgreSQL und lässt zwei DENIS-Knoten
diese Datenbank teilen, mit einem als Leader und dem anderen in Bereitschaft. Es braucht ein DENIS, das mit dem Feature
`postgres` gebaut ist: Ein Build ohne es lehnt die Option ab. Jedem Release (ab 4.2.1, `denis-pg-<arch>-unknown-linux-musl`; `install.sh --postgres` installiert ihn) ist ein fertiger PostgreSQL-Build beigefügt. Eine SQLite-Installation ist nie ein Paar.

* Nur der Leader schneidet mit, erkennt und bedient Konsole und Agenten-Port; der Bereitschaftsknoten antwortet auf `/api/health` mit `503`
  und `role: standby`, bis er die Führung gewinnt. Richten Sie Agenten und Browser auf eine virtuelle Adresse, die zu dem
  Knoten führt, dessen Zustandsprüfung Leader sagt.
* Beide Knoten müssen immer **dieselbe `secrets.key`** haben: Kopieren Sie sie vor dem ersten Start auf den zweiten Knoten. Ein Knoten,
  dessen Schlüssel abweicht, verweigert den Start, wenn er Leader wird, und die Zustandsseite des anderen nennt ihn
  ([Hochverfügbarkeit](high-availability.md#was-beide-knoten-teilen-müssen)). Geben Sie beiden dasselbe Zertifikat, am besten Ihr eigenes (`--tls-cert`), weil
  sonst jeder Knoten eine eigene Zertifizierungsstelle erstellt.
* Backups, die gemacht wurden, während ein Knoten Leader war, existieren nur auf der Festplatte dieses Knotens, und `--backup-upstream` sendet die Backups einer PostgreSQL-Installation nicht: Sichern Sie den PostgreSQL-Server selbst an einem anderen Ort.
* Jede PostgreSQL-Verbindung hat Grenzen für Keepalive, Verbindungsaufbau, Anweisung, Sperrwarten und Leerlauf in Transaktion, und der
  Leader beweist einmal pro Sekunde seine Führung, sodass eine still ausfallende Datenbankverbindung die Nebenwirkungen des alten Leaders
  binnen etwa drei Sekunden und den Prozess binnen etwa zehn beendet. Die Standardwerte und die `DENIS_PG_*`-Variablen, die sie ändern,
  stehen unter [Hochverfügbarkeit](high-availability.md#postgresql-verbindungseinstellungen). Die Zustellung von Benachrichtigungen und Exporten über ein Failover ist **mindestens einmal**: Nach einem
  Failover kann eine Nachricht zweimal ankommen; das Design verspricht nicht genau einmal.
* **Datenbankschreibvorgänge sind seit 4.4 abgeschirmt (Experimentell).** Ein Schreiben eines Knotens, der nicht mehr Leader ist, wird von der
  Datenbank selbst abgelehnt ([Der Schreibzaun](high-availability.md#die-schreibsperre-44)). Warnungen und Exporte verlassen die
  Datenbank trotzdem mindestens einmal, sodass ein Duplikat möglich bleibt. Vor 4.4 waren nur Nebenwirkungen an die Lease des Leaders gebunden.
* **Mandanten zusammen mit einem Paar (Experimentell, 4.4).** Mit `--database-url` liegen auch die Mandanten und die MSP-Daten in der
  Datenbank (ein Schema und eine Datenbankrolle je Mandant); eine Installation, deren Mandanten noch in SQLite-Dateien liegen,
  verweigert den Start, bis `denis tenant move-to-postgres` sie kopiert hat. Sie bleiben Experimentell, bis sie mit
  10, 50 und 100 Mandanten auf einem verwalteten Dienst gemessen sind, was nicht geschehen ist.
* **Ein Paar aktualisieren, Backups und Zurückgehen** (das Schema, die einseitige Änderung des Geheimnisformats, `denis secrets
  downgrade-envelope`, `denis db undo-v58`, das Anhalten beider Knoten für ein Befehlszeilenwerkzeug) stehen an einer Stelle:
  [Ein Paar auf 4.4 aktualisieren](high-availability.md#ein-paar-auf-44-aktualisieren). Machen Sie vorher Ihren eigenen `pg_dump`.
* Geschwindigkeit ist kein Grund, es zu wählen: Für einen Standort ist SQLite schneller ([Betrieb](operations.md#wie-groß-kann-eine-installation-sein)).

Die vollständige Anleitung mit einem Load-Balancer-Beispiel, einem Failover-Test und einer Tabelle, was abgedeckt ist und was nicht, ist
[Hochverfügbarkeit](high-availability.md). Sie wurde mit PostgreSQL 16 in einem Testcontainer und in einem lokalen Fehlerlabor
erprobt, nicht auf verwaltetem oder geclustertem PostgreSQL und nicht im Produktivbetrieb; die Hochverfügbarkeit bleibt in 4.4 Experimentell.

## Befehlsreferenz

`denis run --help` und `denis agent --help` geben dieselben Schalter mit ihrer vollen Erklärung aus. Weitere Befehle:

| Befehl | Zweck |
|---|---|
| `denis interfaces` | nutzbare Schnittstellen auflisten (`*` = Standard) |
| `denis list` / `denis alerts` | Inventar / Warnungen als Tabelle, direkt aus der Datenbank (`alerts --all` zeigt auch Ereignisse der Stufe Info) |
| `denis report --days 7 -o report.html` | druckbarer Bericht (`--format assets-csv\|alerts-csv`) |
| `denis user …`, `denis agent-token …` | Zugriffsverwaltung (siehe oben) |
| `denis backup FILE` | geprüfte Kopie der Datenbank, im laufenden Betrieb |
| `denis replay FILE.pcap` | einen Paketmitschnitt durch Decoder und Regeln laufen lassen und ausgeben, was gefunden wurde (nichts wird gespeichert) |
| `denis serve` | Konsole über eine Datenbank, ohne Mitschnitt (Backups, Demos) |
| `denis demo load\|remove` | eingebaute Demodaten (eine erfundene Firma) |
| `denis erase --yes` | die Datenbank von Geräten und Verlauf leeren (DENIS angehalten; vorher sichern) |
| `denis tenant …`, `denis operator …` | Mandanten und MSP-Operator-Konten, siehe [Mandantenfähigkeit](multi-tenancy.md) |
| `denis msp …`, `denis msp-link …` | die entfernten Kunden und der Schlüssel eines MSP, die Verbindung eines Kunden zu seinem MSP; siehe [MSP-Verwaltung](msp-management.md) |

### Schalter von `denis run` und `denis agent`

Die Spalte **Beide** sagt, ob auch `denis agent` den Schalter annimmt. Wo sich eine Einstellung auch in der Konsole ändern lässt,
setzt der Schalter nur den Startwert. Mit *env* markierte Schalter können stattdessen als Umgebungsvariable angegeben werden (so bleibt ein Geheimnis
aus der Prozessliste).

| Schalter | Beide | Standard | Was er tut |
|---|---|---|---|
| `-i`, `--iface` | ja | die Schnittstelle der Standardroute | zu überwachende Schnittstelle |
| `--mirror-iface` | ja | keine | Schnittstelle nur für Mitschnitt (Mirror-/SPAN-Port des Switches); wiederholbar; schließt `--flows` ein |
| `--mirror-subnet` | ja | keine | zusätzliches Subnetz, das für einen Mirror-Port als lokal gilt; wiederholbar |
| `--capture-buffer-mib` *env* | ja | 32 auf Mirrors; auf der Hauptschnittstelle 4 mit dem AF_PACKET-Ring, der Standard des Systems mit libpcap | Kernel-Mitschnittpuffer in MiB, `MIB` oder `IFACE=MIB`, 0-1024; wiederholbar; siehe [Mitschnittpuffer](#mitschnittpuffer-an-einem-belebten-mirror) |
| `--capture-batch-ms` | ja | aus | Mirror-Schnittstellen erhalten Pakete in Stapeln von bis zu so vielen Millisekunden (10-250) statt einzeln (beim AF_PACKET-Ring: die Übergabezeit eines teilweise gefüllten Blocks); siehe [Mitschnittpuffer](#mitschnittpuffer-an-einem-belebten-mirror) |
| `--capture-workers` *env* | ja | `auto` (ein Worker) | Mitschnitt-Worker je über den AF_PACKET-Ring gelesener Schnittstelle, `auto` oder 1-8; Einstellungen → Erfassung → Aufnahmeverfahren und Worker überschreibt es bei `run` (nach einem Neustart); siehe [Mitschnitt-Worker](#mitschnitt-worker-eine-schnittstelle-von-mehreren-prozessorkernen-gelesen-linux) |
| `--capture-cpus` *env* | ja | `auto` (keine Beschränkung) | Prozessorkerne, die die Mitschnitt-Threads unter Linux verwenden dürfen, eine Liste wie `0-3,8`; geschnitten mit den Kernen, die online sind, den erlaubten Kernen des Dienstes und dem CPU-Satz des Host-Helfers; eine hier gegebene Liste **hat Vorrang vor** (`auto` lässt in Kraft) Einstellungen → Erfassung → Aufnahmeverfahren und Worker → Prozessorkerne, die DENIS nutzen darf; wirkt beim nächsten Start; siehe [Prozessorkerne für den Mitschnitt](#prozessorkerne-für-den-mitschnitt) |
| `--capture-backend` *env* | ja | `afpacket` unter Linux, sonst `libpcap` | `afpacket`: unter Linux der AF_PACKET-Ring, libpcap, wenn er sich nicht öffnet oder wiederholt ausfällt; `libpcap`: überall libpcap; Einstellungen → Erfassung → Aufnahmeverfahren und Worker überschreibt es bei `run` (nach einem Neustart); siehe [Mitschnitt-Backend](#mitschnitt-backend-der-af_packet-ring-unter-linux) |
| `--sweep-interval` | ja | 300 | Sekunden zwischen ARP-Sweeps |
| `--rescan-interval` | ja | 1800 | Mindestsekunden zwischen Portscans eines Hosts |
| `--passive-only` | ja | aus | nie ARP-, ICMP-, TCP-Proben senden (auch nicht die IPv6-Erkennung unten); ein konfigurierter Empfänger für [RADIUS-Accounting](radius-accounting.md) lauscht trotzdem und beantwortet die an ihn gesendeten Datensätze |
| `--no-capture` | ja | aus | gar keinen Mitschnitt öffnen (keine Schnittstelle, kein Mirror-Port) und nichts senden (schließt `--passive-only` ein): für einen Test oder eine Probe auf einem Rechner, der sein Netzwerk nicht überwachen darf; die Konsole und die anderen Aufgaben laufen wie gewohnt |
| `--flows` | ja | aus | Verkehr zum und vom Netz außerhalb des Subnetzes abrechnen und Industrieprotokolle dekodieren |
| `--profile it\|ot` | ja | `it` | `ot` lauscht nur und schaltet die Verkehrsanalyse ein; siehe den [OT-Leitfaden](ot-guide.md) |
| `--active` | ja | aus | mit `--profile ot` einen sanften, langsamen ARP-Sweep erlauben |
| `--exclude` | ja | keine | diesen Bereich nie abtasten (wiederholbar); passiv weiterhin beobachtet. Mit `--ipv6` bekommt ein Gerät, dessen IPv4-Adresse im Bereich liegt, auch keine IPv6-Probe, und kein All-Nodes-Echo wird gesendet. Ein Gerät, das DENIS nur anhand einer IPv6-Adresse kennt, kann nicht ausgeschlossen werden |
| `--no-extended-banners` | ja | aus | keine Banner von Telnet, MySQL/MariaDB, SMB und MSSQL lesen |
| `--no-port-scan` | ja | aus | keinen Portscan (und damit keine Banner-Lesungen); die Konsoleneinstellung überschreibt bei `run` ([Sicherheitswerkzeuge](security-tools.md#schalter-für-portscan-und-ping)) |
| `--no-ping` | ja | aus | die Hosts, die auf den ARP-Sweep geantwortet haben, nicht anpingen; die Konsoleneinstellung überschreibt bei `run` |
| `--ipv6` | ja | aus | IPv6 Neighbor Discovery, mDNS, SSDP und DHCPv6-Identität sowie aktive IPv6-Erkennung; siehe [Konzepte](concepts.md#ipv6-optional) |
| `--ipv6-subnet` | ja | keine | IPv6-Präfix, das als lokal gilt (wiederholbar); nötig für IPv6-Flows und industrielle Dekodierung |
| `--east-west` | ja | aus | Verkehr zwischen zwei lokalen Geräten als Beziehungskanten festhalten (die Konsoleneinstellung überschreibt bei `run`) |
| `--passive-dns` | ja | aus | die Namen merken, die jedes Gerät nachgeschlagen hat (die Konsoleneinstellung überschreibt bei `run`) |
| `--capture-names` | ja | aus | den TLS-Servernamen (SNI) sowie Host und Pfad reiner HTTP-Anfragen lesen und mit den Bedrohungslisten vergleichen; nichts wird gespeichert, die Abfragezeichenfolge wird abgeschnitten, andere Header werden nie gelesen (die Konsoleneinstellung überschreibt bei `run`) |
| `--ot-sv` | ja | aus | IEC-61850-Sampled-Values dekodieren, auf einen Frame je Strom und Sekunde abgetastet (die Konsoleneinstellung überschreibt bei `run`, nach einem Neustart) |
| `-l`, `--listen` | run | `127.0.0.1:8080` | Adresse der Web-Konsole (*env* `DENIS_LISTEN`) |
| `--db` | ja | `denis.db` / `denis-agent.db` | Datenbankdatei |
| `--data-dir` | run | der Ordner der Datenbank | Backups, hochgeladene Agenten-Backups, GeoIP-Datenbank (*env* `DENIS_DATA_DIR`) |
| `--database-url` | run | keine (SQLite) | PostgreSQL-URL; das Passwort nur über `DENIS_DATABASE_PASSWORD`; braucht einen Build mit PostgreSQL (*env* `DENIS_DATABASE_URL`). `DENIS_DATABASE_CA_FILE` (4.10.1, nur als Umgebungsvariable): die PEM-Datei der Stelle, die das Zertifikat des Datenbankservers signiert hat; `DENIS_PG_BIN_DIR` (4.10.1, ebenso): der Ordner mit `pg_dump` und `pg_restore`; siehe [Hochverfügbarkeit](high-availability.md) |
| `--ingest-listen` | run | aus | entfernte Agenten auf dieser Adresse annehmen |
| `--insecure-no-auth` | run | aus | keine Anmeldung; nur für die Entwicklung, abgelehnt, sofern die Konsole nicht auf Loopback liegt und, seit 4.10.1, zusammen mit `--public-url`, `--allowed-host` oder `--trusted-proxy`; jeder solche Start steht im Audit-Protokoll (`auth.no_sign_in`) |
| `--public-url` | run | keine | die Adresse, die Menschen eintippen; Passkeys sind daran gebunden (*env* `DENIS_PUBLIC_URL`) |
| `--allowed-host` | run | keine | öffentlicher Hostname, den ein lokaler Reverse Proxy weiterleitet (wiederholbar) (*env* `DENIS_ALLOWED_HOSTS`) |
| `--no-tls` | run | aus | reines HTTP, für einen TLS-terminierenden Proxy oder einen SSH-Tunnel (*env* `DENIS_NO_TLS`) |
| `--tls-name`, `--tls-dir`, `--tls-cert`, `--tls-key` | run | | Namen im erzeugten Zertifikat, sein Ordner oder Ihr eigenes Zertifikat samt Schlüssel (*env* `DENIS_TLS_*`) |
| `--secure-cookies` | run | aus | das Sitzungscookie hinter einem TLS-Proxy als `Secure` markieren (sein Name ist dann `__Host-denis_session`, der eines MSP-Operators `__Host-denis_operator`, 4.10.0) (*env* `DENIS_SECURE_COOKIES`, 4.10.1). DENIS warnt beim Start, wenn eine Konsole auf reinem HTTP ohne dieses aus dem Netz erreichbar ist |
| `--learning-minutes` | run | 1440 | wie lange ein Gerät oder Standort beobachtet wird, bevor Neues als Anomalie zählt |
| `--min-score` | run | 30 | Bewertungen darunter werden als Info protokolliert, nicht ausgelöst |
| `--rule-weight RULE=WEIGHT` | run | keine | die Bewertung einer Regel skalieren (0 schaltet sie aus); wiederholbar |
| `--bucket-secs`, `--min-volume-mb`, `--min-samples` | run | 300, 5, 12 | Volumenregel: Länge des Zeitabschnitts, kleinster betrachteter Abschnitt, nötige Abschnitte, bevor eine Baseline vertraut wird |
| `--hours-learning-days` | run | 7 | Regel für ungewöhnliche Uhrzeiten: beobachtete Tage, bevor ein Tagesmuster beurteilt wird |
| `--silent-minutes` | run | 120 | Regel für verstummte Geräte; braucht aktive Sweeps |
| `--retention-days` | run | 90 | Verlauf löschen, der älter ist: Trendproben, Warnungen, Vorfälle, Ereignisse, Verbindungen, den Verlauf von Aktionen und von Switch-Ports |
| `--threat-list` | run | keine | Textdatei bekannt bösartiger IPv4-Adressen und -Netze; braucht `--flows` (*env* `DENIS_THREAT_LIST`) |
| `--webhook`, `--webhook-min-score` | run | keine, 60 | Warnungen als JSON posten (*env* `DENIS_WEBHOOK`) |
| `--syslog` | run | keine | Warnungen als syslog/CEF senden; belegt nur die Konsoleneinstellung vor (*env* `DENIS_SYSLOG`) |
| `--openobserve-url`, `-org`, `-prefix`, `-interval` | run | keine, `default`, `denis`, 15 | Export nach OpenObserve; Zugangsdaten aus `DENIS_OPENOBSERVE_USER` und `DENIS_OPENOBSERVE_PASSWORD` |
| `--license-file` | run | keine | signierte kommerzielle Lizenz (*env* `DENIS_LICENSE_FILE`) |
| `--no-update-check` | run | aus | nie GitHub nach einer neuen Version fragen (*env* `DENIS_NO_UPDATE_CHECK`) |
| `--update-channel stable\|prerelease` | run | `stable` | auch Vorabversionen (Beta / Release-Kandidaten) an Tester anbieten; eine in den Einstellungen gespeicherte Wahl hat Vorrang (*env* `DENIS_UPDATE_CHANNEL`); siehe [Aktualisierungen](updates.md#vorabversionen-für-tester) |
| `--auto-security-updates on\|off` | run | keine | Sicherheitsaktualisierungen (stabile Releases der laufenden Nebenlinie) automatisch installieren; gilt, solange kein Administrator in der Konsole gewählt hat, eine dort gespeicherte Wahl hat Vorrang (*env* `DENIS_AUTO_SECURITY_UPDATES`); ohne ihn startet eine neue Installation mit eingeschalteten, eine bestehende wird gefragt; siehe [Aktualisierungen](updates.md#automatische-sicherheitsaktualisierungen) |
| `--auto-rollback on\|off` | run, agent | on | von selbst zur vorherigen Version zurückkehren, wenn eine neue Version zweimal nicht startet (*env* `DENIS_AUTO_ROLLBACK`); `off` behält die Aktualisierungsmarke und eine Notiz und startet nichts automatisch, für Betreiber, die von Hand wiederherstellen; siehe [Aktualisierungen](updates.md#die-automatische-rückkehr-ausschalten) |
| `--update-repo` | run | das des Projekts | `owner/repo`, aus dessen Releases sich DENIS aktualisiert (*env* `DENIS_UPDATE_REPO`) |
| `--update-mirror` | run | `https://usedenis.com` | der Ersatzhost, der nur versucht wird, wenn GitHub nicht erreichbar ist; ein leerer Wert entfernt den Ersatz (*env* `DENIS_UPDATE_MIRROR`); siehe [Aktualisierungen](updates.md#wenn-github-nicht-erreichbar-ist) |
| `--backup-upstream`, `--backup-upstream-token-env`, `--backup-upstream-ca`, `--backup-upstream-allow-plain-http` | run | keine, `DENIS_BACKUP_TOKEN`, keine, aus | die Backups dieser Installation an einen MSP schicken; siehe oben. Eine abgelehnte Adresse wird protokolliert, auf der Zustandsseite gezeigt, und nichts wird gesendet |
| `--report-to`, `--report-to-token-env`, `--report-to-interval`, `--report-to-ca`, `--report-to-allow-plain-http` | run | keine, `DENIS_REPORT_TOKEN`, 60, keine, aus | Geräte und Warnungen an einen MSP weiterleiten; siehe oben. Eine abgelehnte Adresse, ein fehlendes Token und eine unbrauchbare CA-Datei werden protokolliert und das Relay übersprungen |
| `--no-msp-management` | run | aus (`DENIS_NO_MSP_MANAGEMENT`) | keine Fernverwaltung durch einen MSP in diesem Prozess, egal was die Konsole sagt; siehe [MSP-Verwaltung](msp-management.md) |
| `--no-msp-console-admin` | run | aus (`DENIS_NO_MSP_CONSOLE_ADMIN`) | 4.10.0: Der Konsolenadministrator kann die Techniker des MSP nicht anlegen oder ändern (Einstellungen, MSP, Techniker); sie werden nur mit `denis operator` auf diesem Rechner geändert. Für einen MSP, der will, dass der Host die einzige Vertrauenswurzel bleibt. Auf der Zustandsseite angezeigt; siehe [MSP-Verwaltung](msp-management.md#techniker-4100) |
| `--master`, `--token`, `--master-ca`, `--master-ca-pem`, `--allow-plain-http`, `--id`, `--name`, `--site`, `--report-interval` | agent | `--report-interval` 15 | wohin und wie ein Agent berichtet; siehe [Mehrere Standorte](#mehrere-standorte-agenten). `--token` kann aus `DENIS_AGENT_TOKEN` kommen |
| `--no-self-update` | agent | aus | nie eine Aktualisierung auf Befehl des Masters annehmen; der Agent meldet weiterhin seine Version (*env* `DENIS_AGENT_NO_SELF_UPDATE`); siehe [Entfernte Agenten aktualisieren](updates.md#entfernte-agenten-aktualisieren) |
| `--outbox-max-mb N` | agent | `512` | der größte Plattenplatz, den auf den Master wartende Berichte belegen dürfen, in MiB (mindestens 64); darüber oder nach 72 Stunden werden die ältesten verworfen und der Master wird informiert (*env* `DENIS_AGENT_OUTBOX_MAX_MB`); siehe [Ein Standort sammelt weiter, während der Master nicht erreichbar ist](#ein-standort-sammelt-weiter-während-der-master-nicht-erreichbar-ist) |

`--industrial-decoding=false` (4.6.2) stoppt die Dekodierung jedes Industrieprotokolls (Modbus, S7, DNP3, IEC 104, EtherNet/IP und der
anderen, GOOSE, PROFINET DCP Set, Sampled Values) in einem Netzwerk, das keines hat; Verkehrsabrechnung, LLDP und CDP bleiben. Es ist
standardmäßig an. Bei `run` ist es nur der Standard: *Einstellungen → Erfassung → Netzwerkschnittstelle → Erweitert → Industrieprotokolle* schaltet es sofort um; bei
`agent` ist es der einzige Schalter. Solange es aus ist, zeigt die Zustandsseite einen Hinweis darauf (mit einem Link zur Einstellung), die Statusantwort hat `industrial_decoding: false` und `/metrics` hat `denis_industrial_decoding 0`. Nach 7 Tagen Mitschnitt ohne
gesehenes Industrieprotokoll und Industriegerät schlagen die Karte *Industrieprotokolle* und die Zustandsseite vor, es abzuschalten
(ein Knopf; DENIS schaltet es nie von selbst ab; „Eingeschaltet lassen“ hält den Vorschlag 30 Tage zurück); siehe
[den OT-Leitfaden](ot-guide.md).

Einige weitere Schalter sind in `--help` ausgelassen. `--ot-l2=false` stoppt die Dekodierung der Layer-2-Industrieprotokolle (GOOSE, PROFINET DCP Set). er ist standardmäßig an und existiert nur als Notausstieg. `--update-mirror` steht in der Tabelle oben. `--update-api-base` (*env* `DENIS_UPDATE_API_BASE`) und `--update-download-prefix` (*env* `DENIS_UPDATE_DOWNLOAD_PREFIX`) nennen die API-Adresse und die Download-Adresse eines GitHub-Enterprise-Servers, der die Releases von `--update-repo` hält; lassen Sie sie sonst unverändert.

## Details aus der Konsole

Erklärungen, die früher auf den Bildschirmen der Konsole standen. Die Konsole zeigt eine Kurzfassung hinter dem kleinen (i)-Knopf nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Eine Zeile je Standort — das lokale Netzwerk und jeder entfernte Agent, den Sie sehen können. Klicken Sie auf eine Zeile, um ihre Geräte zu öffnen.
* Bei mehr als ein paar Agenten ist das meist einfacher, als die CA-Datei auf jeden Rechner zu kopieren: Fügen Sie sie als einen Wert ein, z. B. DENIS_MASTER_CA_PEM, dort, wo Sie ohnehin das Token jedes Agenten verteilen.
* Lässt andere DENIS-Agenten in anderen Netzwerken über das Internet oder ein VPN an diese Instanz berichten. Für eine eigenständige Installation (der Normalfall) leer lassen. Wird mit dem Speichern-Knopf oben gespeichert.
* Bei (auto) wählt DENIS die Schnittstelle selbst: die mit der Standardroute. Wählen Sie nur dann selbst eine, wenn DENIS das falsche Netzwerk überwacht.

<!-- source-sha256: af02933b901d5552e21b15966f3efa0f849a7dfedc140b41b4c06c1e07d4f223 -->
