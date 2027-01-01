# Hochverfügbarkeit: zwei Knoten auf PostgreSQL

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/high-availability.md).*

Diese Seite ist für den Administrator, der zwei DENIS-Server gegen eine gemeinsame PostgreSQL-Datenbank betreibt, wobei einer
führt und der andere in Bereitschaft steht. Sie behandelt, was auf beiden Rechnern gleich sein muss und was nicht, wie man
einen Load Balancer davorsetzt, wie man das Paar selbst testet und was nach einem Failover garantiert ist und was nicht. Die
Kurzfassung steht in [Bereitstellung › PostgreSQL und ein zweiter Knoten](deployment.md#postgresql-und-ein-zweiter-knoten-optional).

**Bevor Sie beginnen:**

* Hochverfügbarkeit braucht PostgreSQL. Eine SQLite-Installation ist nie ein Paar.
* **Hochverfügbarkeit ist experimentell** (seit 4.4 und noch in 4.7). Sie ist mit einem Datenbank-Container, mit zwei Prozessen
  auf einem Rechner und in einem lokalen Fehlerlabor (ein Patroni-Cluster in Docker) getestet, nicht auf verwaltetem oder
  geclustertem PostgreSQL. Die Tabelle [Wo die Dinge stehen](#wo-die-dinge-stehen) sagt, was abgedeckt ist und was nicht.
* Sie braucht den PostgreSQL-Build von DENIS. Ein Build ohne ihn lehnt `--database-url` ab. Selbst bauen ist nicht
  nötig: Seit 4.2.1 liegt jeder Version ein fertiger PostgreSQL-Build bei (`denis-pg-x86_64-unknown-linux-musl`,
  `denis-pg-aarch64-unknown-linux-musl`): statisch, wie die anderen signiert, es muss also nichts gebaut werden. `sudo
  bash install.sh --postgres` installiert ihn, und er aktualisiert sich auf den PostgreSQL-Build jeder neuen Version.
  `denis --version` endet mit `(postgresql)`, wenn es dieser Build ist. Selbst bauen (`cargo build --release
  --features postgres`) funktioniert weiterhin; ein aus 4.2.1-Quellen gebautes Programm kann sich auf einer Plattform
  ohne PostgreSQL-Release-Datei nicht selbst aktualisieren. **Wenn Sie das PostgreSQL-Programm von Hand aus 4.2.0 oder
  früher gebaut haben, verwenden Sie nicht die Aktualisieren-Schaltfläche der Konsole** (das alte Programm kennt die
  Variante nicht und würde den Standard-Build nehmen, der `--database-url` ablehnt): Führen Sie stattdessen einmal
  `sudo bash install.sh --postgres` aus. Läuft das Installationsprogramm erneut ohne `--postgres`, bricht es mit einer
  Meldung ab, wenn es eine PostgreSQL-Installation findet: eine, die es mit `--postgres` installiert hat, ein
  Programm, das `(postgresql)` sagt, oder eine Datenbankadresse in `/etc/denis/env` oder im Dienst (Unit, Drop-in,
  OpenRC-Skript oder `/etc/conf.d/denis`). `--standard` ist der ausdrückliche Weg zurück zum Standard-Build. Halten
  Sie die Datenbankadresse in `/etc/denis/env` (`DENIS_DATABASE_URL`, das Passwort in `DENIS_DATABASE_PASSWORD`): Das
  Installationsprogramm schreibt die Dienstdatei neu und bricht ab, solange diese Datei die Datenbank selbst nennt.
  Der PostgreSQL-Build sichert die Datenbank vor jeder Aktualisierung mit `pg_dump`: Installieren Sie den
  PostgreSQL-Client in der Version Ihres Servers (Alpine: `apk add postgresql-client`; Debian/Ubuntu: `apt install
  postgresql-client`). `DENIS_PG_BIN_DIR` (4.10.1, eine Umgebungsvariable) nennt den Ordner mit `pg_dump` und
  `pg_restore`, wenn mehrere Versionen installiert sind oder nur diesem Ordner vertraut werden soll; ohne sie werden
  sie im `PATH` gesucht.
* Die `--database-url` beider Knoten zeigt auf dieselbe Datenbank. Das Passwort gehört nur in `DENIS_DATABASE_PASSWORD`, nie in
  die URL oder auf die Befehlszeile.
* **Verschlüsselung zur Datenbank.** Hängen Sie `?sslmode=require` an die Adresse an: DENIS verbindet sich dann nur
  verschlüsselt und nur mit einem Server, dessen Zertifikat es prüfen kann. Den öffentlichen Zertifizierungsstellen
  wird vertraut; für einen Server mit einem Zertifikat Ihrer eigenen Zertifizierungsstelle setzen Sie
  `DENIS_DATABASE_CA_FILE` (4.10.1) auf deren PEM-Datei, an derselben Stelle wie das Passwort. Dann wird nur noch
  dieser Stelle vertraut, jede Verbindung über das Netzwerk muss verschlüsselt sein (auch bei `sslmode=disable` in der
  Adresse), und `pg_dump` bekommt dieselbe Datei. Eine Datei, die nicht gelesen werden kann oder kein Zertifikat
  enthält, hindert DENIS am Verbinden. Ohne beides warnt Zustand, wenn die Datenbank auf einem anderen Computer liegt.
  Noch nicht gegen einen echten Server gelaufen: kompiliert, und die Teile, die keine Datenbank brauchen, sind
  getestet.
* **Mandanten zusammen mit einem Paar sind experimentell (4.4).** Mit `--database-url` liegen auch die Mandanten und die
  Operatoren des MSP in der Datenbank (ein Schema und eine Datenbankrolle je Mandant), sodass beide Knoten dieselben Mandanten
  betreiben. Eine Installation, deren Mandanten noch in SQLite-Dateien liegen, verweigert den Start mit `--database-url`, bis
  `denis tenant move-to-postgres` sie kopiert hat
  ([das Control-Schema und die Mandantenschemas](#das-control-schema-und-die-mandantenschemas-auf-postgresql-44),
  [Mandantenfähigkeit](multi-tenancy.md)).
* Die Verfügbarkeit von PostgreSQL selbst (ein verwalteter oder geclusterter Dienst) liegt bei Ihrer Datenbankplattform. Ist die
  Datenbank nicht erreichbar, bleiben beide Knoten in Bereitschaft, weil keiner Leader werden kann.
* Dies wurde mit PostgreSQL 16 in einem Testcontainer, mit zwei Prozessen auf einem Rechner und im lokalen Fehlerlabor
  ausprobiert. Es wurde nicht auf verwaltetem oder geclustertem PostgreSQL und nicht im Produktivbetrieb ausprobiert. Führen Sie
  den [Failover-Test](#einen-failover-testen) an Ihrem eigenen Paar aus, bevor Sie sich darauf verlassen.
* **Aktualisieren Sie zuerst ein Testpaar.** Der neuere PostgreSQL-Code (die Tabellen für API-Token-Bereiche, Regelergebnisse,
  Mitschnittproben und die Zustellwarteschlange, die Schreibsperre, das Control-Schema) lief auf PostgreSQL 16 in Containern und im
  Labor, aber nicht gegen eine Produktionsdatenbank. Aktualisieren Sie ein Testpaar, führen Sie den Failover-Test erneut aus und
  erst dann das Produktivpaar, nach [Ein Paar auf 4.4 aktualisieren](#ein-paar-auf-44-aktualisieren).

## Wo die Dinge stehen

| Teil | Stand | Belege und was fehlt |
|---|---|---|
| Ein Knoten auf PostgreSQL | Optional; die Standarddatenbank bleibt SQLite | Vollständiger Speicher, auf PostgreSQL 16 getestet. Für einen Standort ist SQLite schneller; PostgreSQL wählt man für ein Paar |
| Paar mit Leader und Standby | **Experimentell** | `kill -9`, eine gestoppte Lock-Sitzung, ein Datenbank-Switchover und eine Beförderung auf einem Rechner und im Labor getestet. Nicht auf einem verwalteten Dienst ausgeführt; kein Dauerlauf über viele Stunden |
| Schreibsperre (Schema V58) | **Experimentell** | In Containern und im Labor getestet (Szenarien `s5_fence`, `s5b_paused_leader`). Nicht auf einem verwalteten Dienst oder nach echtem Stromausfall ausgeführt |
| Alter Leader gibt bei halb offener Verbindung auf | Behoben, **im Labor noch zu bestätigen** | Nach dem Laborlauf behoben und durch einen Test mit zwei Prozessen geprüft; die Laborszenarien `s3b_half_open` und `s3c_cut_after_takeover` wurden nicht erneut ausgeführt |
| Zustellwarteschlange (Schema V59) | Mindestens einmal, nie genau einmal | Auf PostgreSQL 16 getestet, einschließlich Failover- und Flutungstests; siehe [Zustellung](#zustellung-mindestens-einmal-nicht-genau-einmal) |
| Datenschlüssel je Mandant, Schlüsselwechsel | Auf SQLite und PostgreSQL 16 getestet | [Schlüsselverwaltung](key-management.md); der Ablauf für das Paar wurde nicht auf zwei echten Rechnern ausgeführt |
| Control-Schema und Mandanten auf PostgreSQL | **Experimentell**, bis gemessen | In Containern und mit zwei Prozessen getestet. Nichts mit 10, 50 oder 100 Mandanten gemessen, und keine Zahl wird zugesagt |
| Verwalteter PostgreSQL-Dienst (zum Beispiel eine Cloud-Instanz mit Multi-AZ) | **Noch nicht abgedeckt** | Der Lauf auf einem verwalteten Dienst steht noch aus. Sein DNS-Umschalten, Proxys, TLS-Kette, Wartungsereignisse und Latenz zwischen Zonen sind ungetestet |
| Verbindungspooler im Transaktionsmodus | **Nicht unterstützt** | Sitzungssperren und Sitzungseinstellungen brauchen Sitzungs-Pooling oder eine direkte Verbindung |

Das Zurückgehen nach einer Aktualisierung (das Backup, die unumkehrbare Änderung des Geheimnisformats, die Befehle, die sie
rückgängig machen) steht in einem Abschnitt: [Ein Paar auf 4.4 aktualisieren](#ein-paar-auf-44-aktualisieren).

## Wie das Paar arbeitet

Beide Knoten starten und versuchen, eine installationsweite Sperre in der Datenbank zu nehmen. Wer sie bekommt, wird
der **Leader**: Er schneidet mit, erkennt, sendet Benachrichtigungen und stellt die Konsole und den Agentenport
bereit. Der andere ist in **Bereitschaft**: Er bedient nur `/api/health`, das mit HTTP `503` und
`{"ok":false,"role":"standby","can_take_over":true}` antwortet, und öffnet den Agentenport (`--ingest-listen`) gar
nicht. Ein Standby, dessen Programm älter ist als das Schema der Datenbank (ein Knoten aktualisiert, der andere
nicht), antwortet `"can_take_over":false`, versucht die Sperre nicht (er könnte die Datenbank nach dem Gewinnen nicht
öffnen) und hinterlässt für den Leader eine Notiz `ha.standby_incompatible` (Host, Version, das neueste Schema, das er
öffnet, das Schema der Datenbank); aktualisieren Sie diesen Knoten auf die Version des Leaders (4.5). Er sagt auch
`"can_take_over":false`, solange er das Schema der Datenbank mehrmals hintereinander nicht lesen kann (4.10.1).
`/api/health` des Leaders antwortet `{"ok":true,"role":"leader","ha":{"mode":"leader","may_act":true}}`.

Was `/api/health` über diesen Knoten sagt und was es bedeutet:

| `role` | `ha.mode` | `ha.may_act` | Der Knoten |
|---|---|---|---|
| `standalone` | `standalone` | `true` | hat keine `--database-url`: ein einzelner Knoten, es gibt kein Paar |
| `leader` | `leader` | `true` | hält die Sperre und beweist es weiter: er handelt |
| `leader` | `holding_off` | `false` | hat gerade übernommen und wartet ein paar Sekunden (4 s), bis der vorherige Leader aufgehört hat zu handeln, bevor er etwas sendet, exportiert oder ändert |
| `lost` | `lost` | `false` | war der Leader, und seine Lease ist abgelaufen oder wurde entzogen: Er gilt nicht mehr als Leader und beendet sich gleich |

Vor 4.5 antwortete die letzte Zeile `"role":"standalone"`, was wie „ein gesunder einzelner Knoten“ klingt. Ein Balancer, der nur
nach `"role":"leader"` sucht, ist nicht betroffen: Der Knoten war in diesem Zustand nie `leader` und ist es noch nicht. Der
Block `ha` ist neu und additiv; `role` behält seinen Namen und seine ersten beiden Werte.

Hält der Leader an, nimmt der Standby die Sperre und wird Leader, in Tests innerhalb von etwa 2 Sekunden, nachdem die Datenbank
merkt, dass die alte Sitzung weg ist. Kommt der alte Leader zurück, startet er als Standby; die Führung wandert nicht von selbst
zurück, und von Hand ist nichts zurückzuschalten.

## Was beide Knoten teilen müssen

**Die Datenbank.** Beide Werte von `--database-url` zeigen auf dieselbe PostgreSQL-Datenbank.

**Dieselbe `secrets.key`, immer.** Alle Zugangsdaten von Integrationen (CMDB-Client-Geheimnisse, Connector-Passwörter,
Scanner-Schlüssel und so weiter) und seit 4.2 jedes Geheimnis einer Authenticator-App werden in der gemeinsamen Datenbank
gespeichert, verschlüsselt mit einem Schlüssel, der in der Datei `secrets.key` im Datenverzeichnis jedes Knotens liegt, nie in der
Datenbank. Jeder Knoten erzeugt beim ersten Start seinen eigenen Schlüssel, sodass die beiden sich unterscheiden, bis Sie einen
kopieren.

Kopieren Sie `secrets.key` vom ersten Knoten zum zweiten **vor dem ersten Start des zweiten Knotens** (ihn stoppen, die Datei mit
Modus `0600` und dem Dienstbenutzer als Eigentümer kopieren, ihn starten) und halten Sie sie von da an identisch. Das ist nötig,
ob Zugangsdaten gespeichert sind oder nicht. Nichts erneuert den Schlüssel automatisch, eine Kopie genügt also, solange eine
Neuinstallation oder eine gelöschte Platte nicht auf einem Knoten einen neuen erzeugt.

DENIS prüft es. Der erste Knoten, der als Leader startet, hält in der gemeinsamen Datenbank einen Prüfwert seines Schlüssels fest
(ein HMAC eines festen Texts unter dem Schlüssel; er lässt sich nicht in den Schlüssel zurückrechnen). Ein Knoten, dessen
Schlüssel abweicht, verweigert den Start, wenn er Leader wird, bevor er irgendetwas versiegelt oder öffnet, mit einem Fehler, der
das sagt; der andere Knoten behält oder übernimmt die Führung, und seine Zustandsseite nennt den verweigernden Knoten, bis dieser
Knoten mit dem richtigen Schlüssel startet. Ohne diese Prüfung würde ein Knoten mit anderem Schlüssel neue Authenticator-Geheimnisse unter seinem eigenen Schlüssel versiegeln, und nach dem nächsten Failover könnte der andere Knoten sie nicht lesen:
Die Codes dieser Personen würden abgelehnt.

Ein Knoten, der noch auf die Führung wartet, macht denselben Vergleich einmal beim Start (er liest nur den festgehaltenen Wert;
er führt keine Migration aus): Mit einem anderen Schlüssel bricht er sofort mit demselben Fehler ab und hinterlässt eine Notiz für
die Zustandsseite des laufenden Knotens, statt es erst bei der Übernahme zu merken.

Vergleichen Sie vor dem Aktualisieren eines Paars auf 4.2 die `secrets.key` auf beiden Knoten (`sha256sum secrets.key`) und
kopieren Sie sie, falls sie abweicht. Ist der Schlüssel des Paars endgültig verloren (zum Beispiel nach einer Wiederherstellung auf
neue Knoten), wird auch der Start verweigert: `denis user reset-mfa --unreadable` mit `--database-url` und `--data-dir` dieses
Knotens (bei auf beiden Knoten gestopptem DENIS: Seit 4.4 nimmt der Befehl die Leader-Sperre, siehe
[die Schreibsperre](#die-schreibsperre-44)) entfernt die Authenticator-Apps, die der neue Schlüssel nicht öffnen kann (diese
Personen richten sie neu ein), und hält den neuen Schlüssel für das Paar fest; die Zugangsdaten der Integrationen werden wie nach
jeder Wiederherstellung ohne Schlüssel neu eingegeben.

**Die Änderung des Geheimnisformats (4.4) läuft auf dem Leader.** Der erste Start von 4.4 stellt die gespeicherten Geheimnisse
der gemeinsamen Datenbank auf einen Datenschlüssel des Mandanten um (eine Transaktion, alles oder nichts; siehe
[Das Format der Geheimnisse aktualisieren](security.md#das-format-der-geheimnisse-aktualisieren-44)). Nur der Knoten, der die
Führung hält, tut das, nach der Schlüsselprüfung oben; der Standby schreibt nie in die Datenbank, bevor er Leader ist. Kann die
Umstellung nicht erfolgen, startet der Leader trotzdem im alten Format, und die Zustandsseite sagt, warum. Lassen Sie während
eines rollierenden Upgrades nicht 4.3 auf dem zweiten Knoten laufen, sobald der erste Knoten auf 4.4 die Datenbank umgestellt hat:
4.3 kann das neue Format nicht lesen. Aktualisieren Sie beide Knoten oder stellen Sie zum Zurückgehen die Kopie von vor der
Aktualisierung wieder her. `denis secrets migrate --dry-run --database-url ...` zeigt zuerst die Anzahlen.

**`secrets.key` bei einem Paar wechseln.** Stoppen Sie den Standby und den Leader, führen Sie `denis secrets rotate-master
--confirm-stopped` auf dem Leader aus, kopieren Sie die neue `secrets.key` auf den Standby, starten Sie den Leader und dann den
Standby. Die Rotation aktualisiert den in der gemeinsamen Datenbank festgehaltenen Prüfwert, sodass ein Knoten mit der alten Datei
den Start verweigert. Die Schritte, was zuerst geprüft wird und wie ein unterbrochener Lauf beendet wird, stehen in der
[Schlüsselverwaltung](key-management.md#den-hauptschlüssel-wechseln). Das Wechseln des Datenschlüssels eines Mandanten
(`denis secrets rotate`) braucht kein Anhalten und keine Kopie; es läuft gegen die gemeinsame Datenbank.

Bewahren Sie eine Kopie der `secrets.key` sicher und getrennt von den Datenbanksicherungen auf (nicht am selben Ort und nicht im
selben Archiv): `denis secrets key-export` schreibt sie unter einer Passphrase, die Sie tippen; eine Wiederherstellung braucht
sie, und eine ohne den passenden Schlüssel wiederhergestellte Datenbank fordert Sie auf, alle Zugangsdaten der Integrationen neu
einzugeben, und lehnt die Authenticator-Codes ab, bis diese Apps zurückgesetzt sind.

**Dasselbe Zertifikat.** Clients erreichen das Paar über eine Adresse, also müssen beide Knoten ein Zertifikat vorlegen, dem die
Clients für diese Adresse vertrauen.

* **Empfohlen:** Ihr eigenes Zertifikat von einer echten Zertifizierungsstelle (öffentlich oder Ihre interne) für die gemeinsame
  Adresse, beiden Knoten mit `--tls-cert` und `--tls-key` gegeben (oder in der Konsole hochgeladen) und mit Ihren eigenen
  Werkzeugen auf beiden identisch gehalten. DENIS liest es alle 6 Stunden ohne Neustart neu.
* Von Haus aus erzeugt jeder Knoten beim ersten Start seine **eigene** Zertifizierungsstelle, in `tls/` neben seinen Daten.
  Browser und Agenten (`--master-ca`), die der Stelle des ersten Knotens vertrauen, vertrauen nach einem Failover nicht der des
  zweiten. Wollen Sie trotzdem das eigene Zertifikat von DENIS, starten Sie den ersten Knoten, kopieren Sie sein ganzes
  Verzeichnis `tls/` (`ca.pem`, `ca.key`, `server.pem`, `server.key`) vor dem ersten Start des zweiten Knotens in dessen
  `--tls-dir` und geben Sie beiden denselben `--tls-name <shared host name>`.
* Das eigene Zertifikat von DENIS erneuert sich 30 Tage vor Ablauf (etwa alle zwei Jahre) auf dem Knoten, der dann Leader ist, und
  nur in dessen `tls/`. Eine einmalige Kopie läuft daher auseinander. Legen Sie entweder `--tls-dir` auf ein Dateisystem, das
  beide Knoten teilen, oder kopieren Sie `tls/` vom aktuellen Leader (siehe `role` in `/api/health`) nach Zeitplan auf den anderen
  Knoten. Ein eigenes Zertifikat vermeidet das.

## Was nicht geteilt werden muss

* **Die GeoIP-Datenbank** (`geoip/` im Datenverzeichnis). Jeder Knoten lädt und aktualisiert seine eigene Kopie.
* **Backup-Dateien.** Nur der Leader führt das geplante Backup aus, und er schreibt auf seine eigene Platte. Eine
  Backup, das entstand, während ein Knoten Leader war, existiert nur auf diesem Knoten; ist dieser Rechner endgültig
  verloren, geht das Backup mit ihm. Sichern Sie den PostgreSQL-Server selbst an einen anderen Ort, und teilen Sie den
  Backup-Ordner nicht; die Backup-Aufgabe braucht ihn für sich. `--backup-upstream` sendet die Backups einer
  PostgreSQL-Installation nicht (der MSP nimmt nur SQLite-Backups; Zustand sagt das seit 4.10.1). Nach einem Failover
  listet die Konsole des neuen Leaders nur die Backups auf seiner eigenen Platte; die älteren liegen auf dem anderen
  Knoten. Ein Ort auf einer anderen Platte (`denis storage backups`, 4.10.0) wird auf jedem Knoten gesetzt.
* Die eigenen Protokolldateien jedes Knotens und alles andere, das nur diesen Prozess betrifft.
* **Das MCP-Aufrufprotokoll** (4.8.0, experimentell): Nur der Leader beantwortet KI-Assistenten und schreibt die
  Aufrufdateien, in sein eigenes Datenverzeichnis; die Anker stehen im gemeinsamen Audit-Protokoll und nennen den Knoten. Nach
  einem Failover bleiben die Dateien des alten Leaders auf dessen Rechner (eine vom neuen Leader aus geprüfte sagt
  `cannot_tell`), und der Cursor jedes Assistenten läuft ab
  ([KI-Assistenten (MCP)](mcp.md#das-protokoll-jedes-aufrufs)).

## Load Balancer oder virtuelle Adresse

Richten Sie Agenten, Browser und alles andere auf **eine virtuelle Adresse oder einen Hostnamen**, der beide Knoten prüft und den
Verkehr nur an den schickt, dessen `/api/health` `"role":"leader"` sagt (ein Knoten, der `"role":"lost"` sagt, hat die Sperre
verloren und beendet sich gleich). Richten Sie nie etwas auf die eigene Adresse eines Knotens:

* Der Standby ist per Definition nicht der Knoten, der Sie bedienen sollte, und welcher Knoten führt, ändert sich ohne
  Konfigurationsänderung;
* der Standby öffnet den Agentenport überhaupt nicht, sodass ein an ihn geschickter Agent „connection refused“ bekommt, keine
  langsame Antwort.

Beispiel mit HAProxy (seine Open-Source-Version kann den Inhalt der Health-Antwort prüfen; Open-Source-nginx hat keine aktive
Zustandsprüfung):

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

* `verify none` bei der Zustandsprüfung ist für die eigene Zertifizierungsstelle von DENIS, der HAProxy nicht vertraut. Geben Sie
  HAProxy bei eigenem Zertifikat dessen Stelle (`ca-file`) und lassen Sie `verify none` weg.
* HAProxy prüft standardmäßig alle 2 Sekunden, etwa so oft, wie der Standby nach der Sperre schaut; viel häufiger zu prüfen
  bringt wenig.

## Einen Failover testen

Führen Sie dies einmal aus, nachdem Sie das Paar eingerichtet haben, und erneut nach jeder Änderung der Konfiguration eines
Knotens.

1. **Prüfen Sie, dass genau ein Knoten Leader ist:**
   ```
   curl -sk https://node-a:8443/api/health || curl -s http://node-a:8443/api/health
   curl -sk https://node-b:8443/api/health || curl -s http://node-b:8443/api/health
   ```
   Der Leader antwortet über HTTPS; ein wartender Standby antwortet über unverschlüsseltes HTTP auf demselben Port (er hat noch
   kein Zertifikat), deshalb versucht jede Zeile zuerst HTTPS und dann HTTP. Ein Knoten muss
   `{"ok":true,"role":"leader",…}` antworten (der Körper trägt auch einen Abschnitt `ha`), der andere
   `{"ok":false,"role":"standby","can_take_over":true}` mit HTTP 503. Sagen beide oder keiner `leader`, halten Sie an: Etwas
   stimmt schon nicht (zwei Knoten auf verschiedenen Datenbanken, ein Datenbankproblem oder ein noch startender Knoten).
2. **Notieren Sie die Uhrzeit und stoppen Sie den Leader hart**, nicht sanft, weil ein Failover für einen Leader gedacht ist, der
   sich nicht selbst aufräumen kann:
   ```
   # on the leader's own machine
   sudo kill -9 $(pgrep -f 'denis run')
   ```
   Probieren Sie mindestens einmal auch, das Netzwerkkabel zu ziehen oder den Rechner auszuschalten: Das testet, wie schnell die
   Datenbank eine Verbindung bemerkt, die ohne ein Wort gestorben ist.
3. **Fragen Sie den Standby ab, bis er sich als Leader meldet,** und notieren Sie, wie lange es gedauert hat:
   ```
   while true; do
     curl -sfk https://node-b:8443/api/health && break
     sleep 0.5
   done
   ```
   Rechnen Sie mit ein paar Sekunden plus Ihrer Netzwerk- und Datenbank-Laufzeit. Dauert es Dutzende Sekunden, schauen Sie
   zuerst auf die Verbindung zu PostgreSQL (langes TCP-Keepalive oder eine Firewall oder ein NAT, das untätige Verbindungen
   still verwirft); siehe die [Verbindungseinstellungen](#postgresql-verbindungseinstellungen).
4. **Prüfen Sie über die gemeinsame Adresse**, nicht direkt am Knoten: Öffnen Sie die Konsole über die virtuelle Adresse. Das
   testet Ihren Load Balancer, nicht nur die Wahl.
5. **Prüfen Sie, dass der gestoppte Knoten als Standby zurückkommt.** DENIS startet sich nicht selbst neu: Ein Knoten, der die
   Führung verliert, beendet sich, und Ihr Dienstverwalter muss ihn wieder starten. Legen Sie die Datenbankadresse in
   `/etc/denis/env`, die Einstellungsdatei, die der Dienst liest (das ist der unterstützte Ort: Das Installationsprogramm
   schreibt die Dienstdatei bei jedem Lauf neu und verweigert die Ausführung, solange diese Datei die Datenbank selbst nennt):
   ```
   DENIS_DATABASE_URL=postgres://denis@db.example/denis
   DENIS_DATABASE_PASSWORD=...
   ```
   und lassen Sie systemd den Knoten neu starten (`sudo systemctl edit denis`):
   ```ini
   [Service]
   Restart=always
   RestartSec=2
   ```
   Der neu gestartete Knoten protokolliert `standby: waiting for the install-wide HA leader lock` und bleibt Standby.
6. Wenn beide Knoten laufen, mit einem Leader und einem Standby, sind Sie fertig.

## Das lokale Fehlerlabor (4.4)

**Status: experimentell.** Das Fehlerlabor ist ein Testaufbau der Menschen, die DENIS bauen und prüfen; es ist nicht Teil des
Release-Pakets und nichts für den Produktivbetrieb. Es startet in Docker auf einem Rechner einen PostgreSQL-16-Patroni-Cluster mit
drei Knoten (mit etcd), einen HAProxy, der immer auf den Primärknoten zeigt, Toxiproxy (ein Listener je DENIS-Knoten, um die
Verbindung zur Datenbank zu kappen, anzuhalten und zu verlangsamen) und zwei DENIS-Knoten, speist dann Fehler ein und prüft, was
das Paar tut. Es zeigt, wie sich **unser Code** bei Verlust des Leaders, Netzwerkfehlern und einem Datenbank-Failover verhält. Es
sagt nichts über einen verwalteten Datenbankdienst (sein DNS-Umschalten, seine Proxys und Pooler, seine TLS-Kette, seine
Wartungsereignisse, seine Latenz zwischen Zonen); dafür braucht es einen Lauf auf dem Dienst selbst.

Das Labor braucht Docker mit etwa 6 GB Speicher für die Docker-Maschine und den PostgreSQL-Build von DENIS für Linux, den das Labor
selbst baut. Ein Lauf aller Szenarien dauert etwa 16 Minuten, und ein Szenario kann allein ausgeführt werden. Die Passwörter werden
beim Start des Labors erzeugt und beim Abbau entfernt. Ein Lauf schreibt ein Protokoll und ein JSON-Ergebnis. Ein Abtaster fragt
während des ganzen Laufs beide Knoten etwa fünfmal pro Sekunde nach `/api/health` und zählt jede Stichprobe, in der beide `leader`
antworteten. Um eine Prüfung an Ihrem eigenen Paar zu wiederholen, verwenden Sie den [Failover-Test](#einen-failover-testen) oben.

| Szenario | Fehler | Was gelten muss |
|---|---|---|
| `s0_steady` | keiner, 60 s (`SOAK_SECONDS`) | ein Leader, ein Standby, Wahlnummer unverändert |
| `s1_kill` | Leader-Prozess mit `kill -9` beendet | der andere Knoten führt, die Nummer hat sich einmal bewegt, der beendete Knoten kommt als Standby zurück |
| `s1b_cable` | Leader-Rechner verschwindet: eingefroren, Netz weg, kein Reset | der andere Knoten führt, die Nummer hat sich einmal bewegt, der alte geht, wenn er zurückkehrt |
| `s2_lock_session` | `pg_terminate_backend` auf der Lock-Sitzung des Leaders | der alte Leader beendet sich, wieder ein einziger Leader, Nummer einmal bewegt |
| `s3_partition` | die Verbindung des Leaders zur Datenbank wird mit Reset gekappt | der andere Knoten übernimmt, der alte führt nicht weiter |
| `s3b_half_open` | Pakete verschluckt, nichts zurückgesetzt | der alte Leader gibt von selbst nach etwa 9 s auf, der andere Knoten übernimmt |
| `s3c_cut_after_takeover` | dasselbe, in der ersten Sekunde, nachdem ein Knoten die Wahl gewonnen hat | der neue Leader geht innerhalb von 100 s |
| `s4a_switchover_async`, `s4b_switchover_sync` | geplanter Switchover der Datenbank, asynchron und mit synchronem Standby | beide Knoten erholen sich allein innerhalb von 120 s, ein Leader |
| `s4c_primary_dies` | der Datenbank-Primärknoten wird beendet, eine Replik befördert, der alte Primärknoten tritt wieder bei | dasselbe |
| `s5_fence` | eine Sitzung ohne Leader-Markierung und eine mit der Markierung des abgesetzten Leaders versuchen zu schreiben | beide mit `DN001` abgelehnt; die aktuelle Markierung wird akzeptiert |
| `s5b_paused_leader` | der Leader wird eingefroren, seine Lock-Sitzung gekappt, der andere Knoten führt, der alte läuft weiter | der neue Leader antwortet in jeder Stichprobe `leader`, der alte geht |
| `s6_split_brain` | ein dritter Knoten mit einer Kopie des Datenverzeichnisses des Leaders; ein Knoten mit anderer `secrets.key`; ein Schreiben ohne Markierung | der dritte Knoten bleibt Standby; der Fremde führt nie; das Schreiben wird abgelehnt |
| `s7_slow_link` | 200 ms zusätzliche Verzögerung und 5 % Verlust auf dem Weg zur Datenbank, 120 s lang | nichts flattert: derselbe Leader, Nummer unverändert, kein Knoten beendet sich |
| `s8_backup_restore` | `pg_dump`, zwei Übernahmen, Wiederherstellung des alten Dumps, Start des Paars | das Paar startet, die erste Übernahme nach der Wiederherstellung funktioniert, die Wahlnummer rückt vorwärts |

**Ergebnis des Laufs vom 2026-11-04** (Apple silicon, Docker über colima, PostgreSQL 16.15, Patroni 3.3.2; 3.486
Health-Stichproben in 16 Minuten, keine mit zwei Leadern): 13 von 15 Szenarien bestanden. Gemessen: `kill -9` des Leaders bis zur
Antwort des anderen Knotens als Leader 0,8 s; Lock-Sitzung gekappt, 0,3 s, bis der alte Leader ging; Datenbank-Switchover (asynchron
und synchron) und Beförderung nach dem Beenden des Primärknotens: Beide Knoten waren innerhalb von 1 s, 1 s und 8 s wieder ein
funktionierendes Paar (der Primärknoten wanderte etwa 22 s nach dem Beenden); eine langsame Verbindung (200 ms, 5 % Verlust) 120 s
lang änderte nichts. Das aus einem alten Dump wiederhergestellte Paar startete und übernahm erneut. Zwei Szenarien schlugen fehl,
siehe die nächste Liste.

**Befunde dieses Laufs (einer behoben und im Labor noch zu bestätigen, zwei offen).**

* *Eine halb offene Verbindung verzögerte das Beenden des alten Leaders weit über die dokumentierten 8 Sekunden hinaus*
  (`s3b_half_open`, `s3c_cut_after_takeover`; **nach dem Lauf behoben, im Labor noch zu bestätigen**: dort noch nicht erneut
  ausgeführt). Bei einem Knoten, der eine Weile geführt hatte und abgeschnitten wurde, sagte das Protokoll „did not answer within
  8 s“, aber in allen vier Szenarioläufen erst etwa 60 Sekunden nach dem Kappen, und ein in seiner ersten Sekunde als Leader
  abgeschnittener Knoten war nach 100 s nicht gegangen. Die Datenbanksperre lehnte weiterhin jedes Schreiben dieses Knotens ab,
  und die Lease lief nach 3 s ab, sodass nichts dadurch gespeichert wurde; die Health-Antwort sagte jedoch `leader`, bis der
  Prozess sich beendete. Ursache: Die 8-s-Frist der Prüfung war ein asynchroner Timer, und Konsole und Aufgaben des Knotens rufen
  die Datenbank aus asynchronem Code auf; während die Verbindung schwieg, hielten diese Aufrufe jeden Worker-Thread der Laufzeit,
  und der Timer konnte erst feuern, wenn einer frei war. Ein Test mit zwei Prozessen (ein Proxy, der den Verkehr verschluckt,
  während Konsolenanfragen laufen) stellte es nach: Das alte Programm war nach 40 s nicht gegangen. Behebung: Die Prüfung
  (Lease-Erneuerung, Frist, Beenden) läuft jetzt auf einem eigenen Betriebssystem-Thread mit einfachen Thread-Wartezeiten und
  fragt die Datenbank über einen eigenen kleinen Thread; sie nutzt weder die Worker der Laufzeit noch den Verbindungspool.
  `/api/health` sagt außerdem nicht mehr `leader`, sobald die Lease abgelaufen ist (ein Knoten, der nur nach einer Übernahme
  wartet, sagt weiter `leader`). Mit der Behebung sieht derselbe Test den Knoten nach etwa 9 s gehen. Die Laborszenarien wurden
  nicht erneut ausgeführt (das Programm für das Labor lässt sich in einer Docker-Maschine mit 6 GB nicht bauen); führen Sie diese
  beiden Szenarien zur Bestätigung erneut aus, mit einer größeren Docker-Maschine für den Bau des Labors. Während die Verbindung
  schweigt, antwortet die Konsole des Knotens vielleicht selbst nicht (ihre Worker warten auf die tote Verbindung); für einen Load
  Balancer zählt auch das als nicht Leader.
* *Ein stiller Verlust des Leader-Rechners wird in diesem Labor erst nach etwa 2,5 Minuten bemerkt* (`s1b_cable`: 153 s), weil
  die Gegenstelle des Datenbankservers HAProxy und Toxiproxy sind, die die Sitzung halten, bis ihr eigenes Keepalive aufgibt. Die
  serverseitigen Keepalive-Einstellungen von 4.4 (etwa 25 s) lassen sich hier nicht testen; ein Lauf auf einem verwalteten Dienst
  kann es.
* *Noch nicht getan:* der Lauf auf einem gemieteten verwalteten PostgreSQL-Dienst mit einem Dauerlauf und der Messung
  mit 10, 50 und 100 Mandanten. Bis
  dahin sind die Laborergebnisse oben die Grenze des Verifizierten.
* Der Aufbau prüft die Wahlmarkierung, die das Paar schreibt; er sendet keine Agentendaten, die Regel „keine verlorenen
  Agentendaten“ ist also nicht abgedeckt, und ein Dauerlauf über viele Stunden ist ein eigener Lauf (`SOAK_SECONDS` verlängert die
  Grundlinie).

Was das Labor bewusst auslässt: ein `pg_dump -n` je Mandant und eine Wiederherstellung in den eigenständigen SQLite-Pfad (die
Mandantenschritte haben eigene Tests), eine Point-in-Time-Wiederherstellung des Anbieters und alles, was zu einem verwalteten Dienst
gehört.

## PostgreSQL-Verbindungseinstellungen

Eine durch eine Netzaufteilung, eine Firewall oder eine tote Gegenstelle verstummte PostgreSQL-Verbindung meldet von selbst keinen
Fehler. Ohne Grenzen würde ein von der Datenbank abgeschnittener Leader auf die TCP-Aufgabezeit des Betriebssystems warten, oft
viele Minuten, und der Standby könnte inzwischen nicht übernehmen. Jede DENIS-Verbindung trägt daher diese Grenzen. Ändern Sie eine
über ihre Umgebungsvariable (Sekunden; `0` schaltet die Grenze ab) oder durch Nennen desselben libpq-Parameters in
`--database-url`, das immer gewinnt (`keepalives_idle`, `keepalives_interval`, `keepalives_retries`, `connect_timeout`,
`tcp_user_timeout` und `options=-c statement_timeout=...`).

| Einstellung | Variable | Standard | Was sie begrenzt |
|---|---|---|---|
| Verbindungszeitlimit | `DENIS_PG_CONNECT_TIMEOUT_SECS` | 10 | Das Öffnen einer Verbindung zu einem Server, der nicht antwortet |
| TCP-Keepalive Leerlauf / Intervall / Versuche | `DENIS_PG_KEEPALIVE_IDLE_SECS`, `DENIS_PG_KEEPALIVE_INTERVAL_SECS`, `DENIS_PG_KEEPALIVE_RETRIES` | 10 / 5 / 3 | Eine stumme Gegenstelle auf einer untätigen Verbindung wird nach etwa 25 s bemerkt |
| TCP User Timeout (Linux) | `DENIS_PG_TCP_USER_TIMEOUT_SECS` | 20 | Geschriebene, nie bestätigte Daten |
| Anweisungszeitlimit | `DENIS_PG_STATEMENT_TIMEOUT_SECS` | 120 | Eine Abfrage, die auf dem Server läuft oder stockt; DENIS hört auch 30 s später auf zu warten |
| Sperrwartezeitlimit | `DENIS_PG_LOCK_TIMEOUT_SECS` | 30 | Das Warten auf eine Sperre, die eine andere Sitzung hält |
| Zeitlimit für Leerlauf in Transaktion | `DENIS_PG_IDLE_IN_TRANSACTION_TIMEOUT_SECS` | 60 | Eine offen gelassene Transaktion |
| Anweisungszeitlimit der Leader-Lock-Sitzung | `DENIS_PG_LOCK_SESSION_STATEMENT_TIMEOUT_SECS` | 5 | Die eigenen Anweisungen der Leader-Sperre (Leerlauf in Transaktion dort das Doppelte; DENIS hört 3 s später auf zu warten) |

Hört DENIS auf, auf einen Aufruf zu warten, der noch hinter anderen in der Warteschlange seiner Verbindung stand (ein stockender
Server), wird der Aufruf zurückgenommen und läuft nie später (seit 4.6.2): Ein dafür gemeldeter Fehler bedeutet, dass er nicht
ausgeführt wurde. Ein bereits gestarteter Aufruf wird vom Anweisungszeitlimit des Servers beendet; DENIS meldet ihn als Fehler, der
dennoch geschrieben worden sein kann.

Datenbankmigrationen beim Start heben die Grenzen für Anweisungen und Sperren für ihre eigene Transaktion auf, weil eine Migration
lang sein und auf den anderen Knoten warten kann.

### Tote Gegenstellen (4.4)

Die Einstellungen oben lassen DENIS einen toten Datenbankserver bemerken. Das Umgekehrte braucht die Hilfe des Servers: Verliert
ein DENIS-Rechner den Strom oder wird sein Netzwerkkabel gezogen, erreicht kein TCP-Reset die Datenbank, und der Server behält die
Sitzungen dieses Rechners, und mit ihnen die Leader-Sperre, bis zu seiner eigenen TCP-Aufgabe (bei den Linux-Vorgaben etwa zwei
Stunden; dokumentiertes PostgreSQL-Verhalten: `tcp_keepalives_idle = 0` bedeutet den Wert des Betriebssystems). Der Standby kann
inzwischen nicht übernehmen. Deshalb setzt jede DENIS-Sitzung direkt nach dem Verbinden auch die serverseitigen Gegenstücke
derselben Werte: `tcp_keepalives_idle`, `tcp_keepalives_interval` und `tcp_keepalives_count` (aus den drei Keepalive-Variablen
oben), `tcp_user_timeout` (aus `DENIS_PG_TCP_USER_TIMEOUT_SECS`, in Millisekunden) und `client_connection_check_interval` (5 s;
PostgreSQL 14 und neuer). Mit den Vorgaben verwirft der Server die Sitzung eines verschwundenen Rechners nach etwa 25 s.

Ein Server oder Pooler, der eine dieser Einstellungen ablehnt, hält DENIS nicht auf: Diese Einstellung wird übersprungen, und eine
Warnung nennt sie im Protokoll („did not accept these session settings“), weil eine tote Gegenstelle dann später bemerkt wird. Ein
Wert `0` beim User Timeout schaltet diesen und die Verbindungsprüfung ab.

Zwei weitere Verbindungsregeln (4.4). Eine Sitzung wird nur auf einem Server akzeptiert, der Schreibzugriffe annimmt
(`target_session_attrs=read-write`): Nach einem verwalteten Failover wird ein DNS-Name, der noch zum alten, jetzt nur lesbaren
Server führt, abgelehnt statt genutzt; nennen Sie `target_session_attrs` in der URL, um das zu ändern. Und eine Pool-Verbindung, die
der Server geschlossen hat (ein Neustart, `pg_terminate_backend`, ein Proxy, der untätige Sitzungen abräumt), wird von ihrem Worker
neu geöffnet: Der Aufruf, der die tote Verbindung traf, scheitert, die Verbindung wird sofort ersetzt, und eine untätige Verbindung
wird alle 15 Sekunden geprüft. Die Leader-Lock-Sitzung ist die Ausnahme: Sie wird nie neu geöffnet, denn ihr Tod ist der Verlust
der Sperre.

Wie sicher: **verifiziert** gegen PostgreSQL 16.15 in einem Container (`SHOW` jeder Einstellung auf der Lock-Sitzung und auf der
Pool-Sitzung, ein beendetes Pool-Backend, das zurückkam, eine beendete Lock-Sitzung, die tot blieb). Die Zahl 25 s ist aus den
Einstellungen berechnet; sie wurde nicht mit einem echten Stromausfall auf zwei Rechnern gemessen.

## Was mit dem alten Leader geschieht

Der Leader prüft einmal pro Sekunde, dass er die Führung noch hält. Jede gute Antwort erneuert eine lokale Lease von drei Sekunden.
Sagt die Antwort, dass ein anderer Knoten führt, ist sie ein Fehler oder trifft sie nicht innerhalb von etwa 10 Sekunden ein (30
Sekunden, wenn `DENIS_PG_LOCK_SESSION_STATEMENT_TIMEOUT_SECS` auf `0` steht; die Schreibvorgänge eines solchen Knotens lehnt die
Datenbank inzwischen ab), gibt der Knoten die Lease auf und beendet sich; Ihr Dienstverwalter startet ihn wieder als Standby. Diese
Prüfung läuft auf einem eigenen Thread, getrennt von der Arbeit der Konsole und der Aufgaben, sodass eine verstummte
Datenbankverbindung sie nicht verzögern kann. Ist die Lease abgelaufen, antwortet `/api/health` nicht mehr `leader`, schon bevor
der Prozess sich beendet hat.

**Die Uhren der Lease (4.6.2).** Die Lease wird an zwei Uhren des Knotens gemessen und endet, sobald eine von beiden das sagt:

* eine Uhr, die nie zurückgeht und weiterzählt, während der Rechner angehalten ist (`CLOCK_BOOTTIME` unter Linux,
  `CLOCK_MONOTONIC` unter macOS). Vor 4.6.2 war es eine Uhr, die stehen bleibt, während der Rechner schläft, sodass ein
  angehaltener und fortgesetzter Leader seine alte Lease für den Rest ihrer drei Sekunden als gültig ansah;
* die Wanduhr. Eine von ihrem Host pausierte virtuelle Maschine sieht während der Pause keine der beiden Uhren laufen (beste
  Vermutung: So stellen KVM und VMware einem pausierten Gast die Zeit dar). Wird die Wanduhr beim Fortsetzen richtig gestellt
  (Zeitsynchronisation des Hypervisors, chrony oder NTP), ist die Lease sofort abgelaufen, und der Knoten sendet nichts, bis zu
  seiner nächsten guten Prüfung. Eine zurückgestellte Wanduhr verlängert die Lease nie; eine vorgestellte pausiert die externen
  Wirkungen des Knotens für bis zu eine Sekunde, bis zur nächsten Prüfung.

Jede Prüfung liest auch die eigene Uhr der Datenbank (`clock_timestamp()`). Ist die Uhr der Datenbank zwischen zwei Prüfungen um
mehr als die Lease (drei Sekunden) weiter gelaufen, als die eigene Uhr des Knotens sah, stand der Knoten inzwischen still: Das
Protokoll sagt „this node stood still for about N s while the database's clock went on“. Der Knoten bleibt in diesem Fall Leader,
weil niemand übernommen hat (die Prüfung fand dieselbe Leader-Markierung). Was bleibt: Ein pausierter Knoten, dessen Wanduhr beim
Fortsetzen nicht richtig gestellt wird, kann bis zu seiner ersten Prüfung nach dem Fortsetzen noch für den Rest seiner Lease
(höchstens drei Sekunden) handeln; seine Schreibvorgänge in die Datenbank werden inzwischen abgelehnt, wenn ein anderer Knoten
übernommen hat. Mit von den Tests verstellten Uhren getestet; eine echte pausierte virtuelle Maschine wurde mit dieser Version nicht
gemessen (Szenario `s5b_paused_leader` im Labor).

Alles, was außerhalb der Datenbank wirkt, prüft die Lease unmittelbar vor dem Handeln: das Senden einer Benachrichtigung (jeder
Kanal und der Webhook), das Gruppieren einer Warnung zu einem Vorfall und die Benachrichtigung darüber, der Export nach OpenObserve,
die Weitergabe an einen MSP und das Verschieben der Position, die jeder davon führt. Ein Knoten, dessen Lease abgelaufen ist, tut
nichts davon. Ein Knoten, der die Führung verlor, kann also höchstens etwa drei Sekunden nach seiner letzten guten Prüfung noch
etwas senden, selbst wenn seine Verbindung zur Datenbank still gestorben ist. Ein Knoten, der gerade übernommen hat, wartet vier
Sekunden, bevor er selbst etwas sendet oder verschiebt (Konsole und die Aufnahme der Agenten arbeiten sofort), damit der alte
Leader bis dahin aufgehört hat. Seit 4.4 lehnt die Datenbank außerdem die Schreibvorgänge dieses Knotens ab, sobald ein anderer
Knoten übernommen hat ([die Schreibsperre](#die-schreibsperre-44)).

## Zustellung: mindestens einmal, nicht genau einmal

Benachrichtigungen und Exporte werden **mindestens einmal** zugestellt:

* **Kanalnachrichten gehen durch eine Warteschlange in der Datenbank (4.4).** Eine Nachricht wird im selben Schritt dort
  geschrieben, der die Position des Kanals verschiebt, und nur der Leader sendet. Jedes Senden wird vermerkt, nachdem der Empfänger
  es angenommen hat. Hält der Leader dazwischen an (ein Absturz, eine verlorene Lease), findet der nächste Leader die Nachricht noch
  als „wird gesendet“ markiert, wartet, bis der Anspruch veraltet (zwei Minuten), und sendet sie erneut **mit demselben Schlüssel**
  (der Header `Idempotency-Key` eines Webhooks, eine feste E-Mail-`Message-ID`, das Jira-Label oder die ServiceNow-Zeile, die einen
  erneuten Versuch das Ticket finden lässt). Den verspäteten Vermerk des alten Leaders, er habe zugestellt, lehnt die
  Datenbanksperre ab. Exporte (Syslog, Elasticsearch, OpenObserve) führen ihre eigene Position in der Datenbank und verschieben sie
  erst, nachdem das Ziel den Stapel angenommen hat.
* Ein Knoten kann die Lease-Prüfung bestehen, kurz darauf die Führung verlieren und trotzdem das eine begonnene Senden beenden,
  während der neue Leader dieselbe Warnung sendet.
* **Datenbankschreibvorgänge sind seit 4.4 gesperrt** (siehe [Die Schreibsperre](#die-schreibsperre-44) unten): Ein Schreiben eines
  Knotens, der nicht mehr Leader ist, lehnt die Datenbank selbst ab und speichert nichts. Mindestens einmal bleibt alles, was die
  Datenbank verlässt (eine schon unterwegs befindliche Nachricht, ein schon gesendeter Export), weil eine Datenbank eine Nachricht
  nicht zurücknehmen kann.

Wo ein Duplikat zählt, machen Sie den Empfänger tolerant dafür: Der generische Webhook trägt die ID der Warnung, und jedes
exportierte Dokument hat eine stabile ID. Warnungen, die älter als 24 Stunden sind, werden nie gesendet, was begrenzt, wie alt eine
wiederholte Nachricht sein kann. Die automatische Durchsetzung läuft auf einem Paar nur auf dem Leader. Die Sperre schließt die
Datenbankseite eines Leaders, der seine Lease mitten in einem Schreiben verlor, aber eine an einen Switch, eine Firewall oder ein
anderes Gerät schon gesendete Aktion kann nicht zurückgerufen werden; behandeln Sie daher die
[Automatisierung](enforcement.md#automatisierung) auf einem Paar mit Vorsicht, solange Hochverfügbarkeit experimentell ist. Seit
4.5.2 fragen die Connectoren für ASA, FMC, FDM, Check Point, UniFi und FortiGate, seit 4.5.3 Palo Alto, seit 4.6.0 MikroTik und
RADIUS CoA und seit 4.6.2 jeder andere Connector unmittelbar vor jeder Anfrage, die etwas ändert, erneut nach der Lease, auch nach
einem Warten oder einer Wiederholung (eine Ratenbegrenzungspause, eine neue Anmeldung, das Warten zwischen zwei Aufgaben des
Herstellers), sodass ein Knoten, der die Lease verlor, nichts mehr sendet, das Aufheben eingeschlossen; eine schon gesendete
Anfrage liest der neue Leader zurück. Seit 4.6.2 fragt dieselbe Frage auch den Notschalter und die Aktualisierungssperre für eine
Anfrage, die anwendet oder verlängert (nie für das Aufheben). Was jeder Connector als eine Anfrage zählt, steht in
[Durchsetzung › Aktive Reaktionen](enforcement.md#aktive-reaktionen). Die Schreibtests eines Switches fragen sie auch vor jedem SET (seit 4.7.0).

## Die Schreibsperre (4.4)

**Status: experimentell.** Sie lief gegen PostgreSQL 16 in einem Testcontainer, mit zwei Prozessen auf einem Rechner. Sie wurde
nicht auf verwaltetem oder geclustertem PostgreSQL ausprobiert.

Vor 4.4 fragte nur der Code, der etwas sendet, „bin ich noch der Leader“ (die Lease oben); die Datenbank nahm ein Schreiben von jeder
Verbindung an. Ein Leader, dessen Lock-Sitzung allein gekappt wurde oder der eine Weile pausiert war, konnte noch ein Schreiben
beenden, nachdem der andere Knoten übernommen hatte, und ein verschobener Cursor oder eine überschriebene Zeile konnten folgen.
Jetzt:

* Jede DENIS-Tabelle (eine feste Liste von etwa achtzig, dieselbe im Hauptschema, in einem Mandantenschema und im Control-Schema) hat
  einen Trigger, der einmal je Schreibanweisung läuft und die **Leader-Markierung** der Verbindung mit der in der Datenbank
  vergleicht. Die Markierung ist die Wahlnummer plus ein bei jeder Übernahme zufällig gewähltes Token. Das Token zählt, wenn die
  Datenbank selbst in der Zeit zurückging (eine Replik, die ihren letzten Commit verlor, wurde befördert): Die Nummer kann sich dann
  wiederholen, das Token nicht.
* Ein Knoten setzt seine Markierung auf jede seiner Datenbankverbindungen, wenn er sie öffnet, und erneut, wenn er eine neu öffnet.
  Eine Verbindung ohne Markierung kann nicht schreiben. Lesen wird nie abgelehnt.
* Ein übernehmender Knoten wartet, bis die offenen Schreibtransaktionen des vorherigen Leaders beendet sind (höchstens etwa
  zweieinhalb Minuten; das eigene Anweisungslimit des vorherigen Leaders sind zwei Minuten), und hält dann seine Markierung fest. Ab
  diesem Moment wird jedes Schreiben mit der alten Markierung abgelehnt: Nichts, was der alte Leader nach der Übernahme schreibt,
  wird gespeichert, und ein schon laufendes Schreiben ist beendet, bevor der neue Leader etwas liest.
* Ein abgelehntes Schreiben kommt als `this node is not the HA leader` zurück. Die Lease des alten Leaders wird sofort entzogen, und
  der Prozess beendet sich, ohne auf seine nächste Prüfung zu warten. Eine Webanfrage oder ein Agentenbericht, der auf die Ablehnung
  trifft, erhält HTTP `503` mit `Retry-After`, keinen internen Fehler: Ein Agent behält den Stapel und sendet ihn erneut an den Knoten,
  der jetzt führt, und ein wiederholter Stapel wird nicht zweimal angewendet.

Was Sie sehen könnten und was zu tun ist:

* `denis user ...`, `denis secrets ...` und die anderen Befehlszeilenwerkzeuge, die eine PostgreSQL-Installation ändern, nehmen
  jetzt zuerst die Leader-Sperre. Während ein DENIS-Knoten führt, brechen sie mit „a DENIS node is running as the HA leader“ ab:
  Stoppen Sie DENIS zuerst auf beiden Knoten. Ihre Schreibvorgänge umgehen die Sperre absichtlich, und der nächste Start des Leaders
  protokolliert, dass die Datenbank bei abgeschalteter Sperre geändert wurde.
* Ein Betreiber, der Daten von Hand in `psql` ändern muss, tippt zuerst `SET denis.fence_exempt = 'maintenance';` (jeder andere Wert
  ist keine Ausnahme) und sollte das nur bei gestopptem DENIS tun. Ohne das wird das Schreiben mit SQLSTATE `DN001` und einer Meldung
  abgelehnt, die diese Einstellung nennt. Ein Backup von der Seite *Backups* einer PostgreSQL-Installation (eine reine
  SQL-Datei) setzt es vor ihren Einstellungszeilen selbst, sodass sie mit
  `psql -v ON_ERROR_STOP=1 --dbname=<empty database> < <file>` wiederhergestellt werden kann; die Datei legt das Schema `public` an,
  löschen Sie also zuerst das, das eine neue Datenbank mitbringt (`DROP SCHEMA public;`). Auf PostgreSQL 16 verifiziert
  (Testlauf 4.5.0). Seit 4.6.2 läuft dieses Backup auf einer eigenen Datenbankverbindung, und die Transaktion, die seinen
  Schnappschuss hält, ist vom Limit für Leerlauf in Transaktion ausgenommen (`DENIS_PG_IDLE_IN_TRANSACTION_TIMEOUT_SECS`, 60 s):
  Zuvor schlug ein Backup, dessen `pg_dump` länger als dieses Limit (oder länger als das Aufruflimit von 150 s) dauerte, im letzten
  Schritt fehl, und seine Datei wurde entfernt. Ein Backup darf jetzt bis zu sechs Stunden dauern. Auf PostgreSQL 16 in einem
  Container mit einem durch eine Sperre mehr als eine Minute aufgehaltenen Dump verifiziert und wiederhergestellt.
  Seit 4.7.0 hat jeder Teil dieses Backups eine eigene Zeit: 5 Minuten für die Verbindung (ihr Schnappschuss und die
  Einstellungszeilen), sechs Stunden für `pg_dump`, 10 Minuten für das Aufräumen danach (die Prüfung, dass der Dump vollständig ist,
  die Einstellungszeilen, das Schreiben auf die Platte). `pg_dump` wird so gestoppt, dass die Zeit fürs Aufräumen noch übrig ist,
  und ein fehlgeschlagenes Backup sagt in der Antwort der Konsole und in der Mitteilung eines geplanten Backups, welcher Teil
  fehlschlug oder die Zeit überschritt (`backup stage: connection`, `backup stage: external command (pg_dump)` oder
  `backup stage: cleanup`). Die Datei selbst ist unverändert. Noch nicht gegen einen echten Server ausgeführt: kompiliert, und die
  Teile, die keine Datenbank brauchen, getestet.
* **Geben Sie DENIS ein eigenes Schema oder eine eigene Datenbank.** Die Sperre wird nur an die DENIS-Tabellen gehängt, nie an eine
  Tabelle einer anderen Anwendung, aber DENIS setzt trotzdem voraus, dass ihm sein Schema gehört (es ändert dessen Tabellen bei jedem
  Upgrade). Teilen Sie das Schema nicht mit einer anderen Anwendung. Die Datenbankrolle eines Mandanten hat überhaupt kein Recht an
  der Wahltabelle oder an den Knotennotizen: Die Trigger-Funktion läuft als die Rolle, die das Hauptschema migriert.
* Die Notiz des Standby über einen verweigerten Start (eine andere `secrets.key`) wird in der Tabelle `ha_node_notes` gehalten, die
  die Sperre nicht abdeckt, weil ein Standby die anderen Tabellen nicht schreiben darf.
* Die Kosten sind ein Trigger-Aufruf je Schreibanweisung. Auf PostgreSQL 16.15 in einem Container auf einem ausgelasteten Laptop
  gemessen: Ein Einzelzeilen-Insert dauerte 663 µs ohne Trigger und 670 µs mit ihm (+1,0 %); ein gespeicherter Aufruf, der einfügt,
  aktualisiert und committet, dauerte 2.988 µs und 2.969 µs (der Unterschied liegt unter dem Rauschen des Platten-Flush); ein
  Insert mit 50 Zeilen dauerte 1.236 µs und 1.233 µs. Auf einem echten Server sind die Zahlen andere; der Trigger selbst fügt je
  Anweisung ein paar Mikrosekunden hinzu.

## Ein Paar auf 4.7 aktualisieren

4.7.0 fügt Schema V77 hinzu und versiegelt das Client-Secret des Single Sign-on. Der Leader wendet V77 an und versiegelt dann das
Geheimnis; diese eine Transaktion hebt auch den Kompatibilitätsboden an, sodass eine Datenbank mit Single Sign-on danach nicht von
4.6.x geöffnet werden kann (auf PostgreSQL lehnt ein älteres Programm ohnehin jede neuere Schemanummer ab). Ein Standby schreibt
nichts und liest das Geheimnis erst, wenn er führt. Aktualisieren Sie zuerst den Leader, dann den Standby; starten Sie auf einem
Knoten nie 4.6.x, sobald ein 4.7-Knoten gestartet ist. Erstellen Sie zuerst den `pg_dump` und sichern Sie `secrets.key`, wie unten
für 4.4. Eine in die Probezeit versetzte Bedrohungsliste hebt den Boden auf dieselbe Weise an
([Betrieb](operations.md#v76-zurückrollen)). 4.7.0 folgt unmittelbar auf 4.6.2, und 4.6.2 auf PostgreSQL lehnt jedes Schema über
seinem eigenen (72) ab, der Weg zurück dorthin ist also: beide Knoten stoppen, dann den vor der Aktualisierung gemachten Dump
wiederherstellen. `denis secrets undo-v77 --database-url ...` ([Betrieb](operations.md#v77-zurückrollen)) führt die Datenbank nur
auf V76 zurück, was 4.6.2 immer noch ablehnt; ohne den Dump weiter zurückzugehen bedeutet die Handschritte von „Rolling back V76“
bis „Rolling back V73“ auf jedem Schema.

## Ein Paar auf 4.4 aktualisieren

4.4 ändert drei Dinge, die ein älteres Programm nicht lesen kann. Lesen Sie dies vor der Aktualisierung und aktualisieren Sie zuerst
ein Testpaar.

* **Das Datenbankschema** geht auf Version 60 (58: die Schreibsperre; 59: die Zustellwarteschlange; 60: die Aufteilung einer
  Hardwareadresse). Ein älteres Programm lehnt es ab („newer than this build“).
* **Das Format der gespeicherten Geheimnisse** ändert sich beim ersten Start des Leaders von `enc1:` auf `enc2:`. Das ist eine
  Einbahnstraße: Ein älteres Programm kann `enc2:` nicht lesen (Einzelheiten und die zwei Wege zurück:
  [Sicherheit](security.md#das-format-der-geheimnisse-aktualisieren-44)).
* **Die Mandanten** bleiben in ihren SQLite-Dateien, bis Sie sie umziehen. Nichts zieht von selbst um.

**1. Zuerst ein Backup machen. Das ist Ihre Aufgabe; DENIS ersetzt sie nicht.** Die Aktualisierung behält auch ihre eigene Kopie, aber machen
Sie Ihre vor dem Start:

```
PGPASSWORD="$DENIS_DATABASE_PASSWORD" pg_dump --format=custom --file=denis-before-4.4.dump "$DENIS_DATABASE_URL"
sha256sum <data directory>/secrets.key     # the same value must come out on both nodes
denis secrets key-export --to /safe/place/denis-master-key.json   # a copy of the key under a passphrase, kept apart from the dump
```

Ein Dump ohne die passende `secrets.key` kann die gespeicherten Zugangsdaten nicht zurückgeben, und der Schlüssel
gehört getrennt vom Dump. Liegen Mandanten in der Datenbank, deckt dieser Dump nur dann alle Schemas ab, wenn die
Login-Rolle ein Superuser ist. Bei einer gewöhnlichen Login-Rolle fügen Sie `--schema=public --schema=denis_control`
hinzu und sichern jeden Mandanten einzeln: `pg_dump --role=denis_t_<id> --schema=t_<id>` (`-` in der ID ist `_` in der
Rolle; ohne `--role` wird eine gewöhnliche Login-Rolle abgelehnt).

**2. Aktualisieren Sie beide Knoten** (oder folgen Sie Ihrer eigenen rollierenden Reihenfolge, aber lassen Sie nie 4.3 auf dem zweiten
Knoten laufen, sobald der erste Knoten auf 4.4 die Geheimnisse umgestellt hat). Der erste Start von 4.4 auf dem Leader wendet das
Schema an und stellt als Leader die Geheimnisse in einer Transaktion um (alle oder keines; geht es nicht, startet er im alten Format,
und die Zustandsseite sagt, warum). `denis secrets migrate --dry-run --database-url ...` zeigt vorab die Anzahlen.

**3. Zurückgehen.** Stoppen Sie DENIS zuerst auf **beiden** Knoten (unten). Dann entweder:

* **Den Dump wiederherstellen**, zusammen mit der `secrets.key`, zu der er gehört, und die ältere Version starten. Das ist der
  einfache Weg und deckt Schema und Geheimnisse zusammen ab. Oder
* **Die Änderungen an Ort und Stelle rückgängig machen**, in dieser Reihenfolge, dann die ältere Version starten:

  ```
  denis secrets downgrade-envelope --database-url postgres://denis@db.example/denis   # enc2: back to enc1:, deletes the data key
  # schema 59 -> 58: the two statements of "Rolling back V59" in Operations
  denis db undo-v58 --database-url postgres://denis@db.example/denis                  # schema 58 -> 57
  ```

  (das Passwort in `DENIS_DATABASE_PASSWORD`; fügen Sie `--dry-run` zu `downgrade-envelope` hinzu, um zuerst die Anzahlen zu sehen).
  Das Zurückrollen von V59 von Hand ist in [Betrieb](operations.md#v59-zurückrollen) beschrieben: Es entfernt die wartenden
  Zustellnachrichten und sonst nichts. `denis db undo-v58` wird abgelehnt, solange ein Knoten führt und solange die Datenbank auf
  Version 59 ist.

`denis db undo-v58` löscht den Trigger aus jeder Tabelle, die Funktionen `denis_fence()` und `denis_fence_attach()`, die Tabelle
`ha_node_notes` und die Spalte `ha_leader_epoch.token` und setzt die Schemaversion in einer Transaktion auf 57 zurück; keine Daten
werden angefasst. Dieselben Schritte von Hand:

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

Der nächste Start von 4.4 wendet die Versionen erneut an. Auf PostgreSQL umgezogene Mandanten: Die SQLite-Dateien wurden nie
geändert, sodass das Zurückgehen auf SQLite „ohne `--database-url` starten“ ist (was seither auf PostgreSQL getan wurde, steht nicht
darin; siehe unten).

### Beide Knoten für ein Befehlszeilenwerkzeug stoppen

Die Werkzeuge, die eine PostgreSQL-Installation ändern (`denis user ...`, `denis secrets ...`, `denis db undo-v58`,
`denis tenant ...`, `denis operator ...`), nehmen die Leader-Sperre und werden abgelehnt, solange ein Knoten führt. Stoppen Sie zuerst
den Standby, dann den Leader, prüfen Sie, dass keiner antwortet, führen Sie das Werkzeug aus und starten Sie dann wieder den ersten
und dann den zweiten Knoten:

```
# on each node (systemd; OpenRC: rc-service denis stop; Docker: docker stop <container>)
sudo systemctl stop denis
# check from anywhere: both must refuse the connection or time out
curl -sk --max-time 3 https://node-a:8443/api/health; curl -sk --max-time 3 https://node-b:8443/api/health
# run the tool on one node with its own --database-url and --data-dir, then:
sudo systemctl start denis     # on the node that was leader first, then on the other
```

Hinter einem Load Balancer ist die gemeinsame Adresse für die Zeit zwischen den beiden Stopps und dem ersten Start nicht erreichbar;
planen Sie das für einen ruhigen Moment ein. Agenten behalten ihre Stapel und senden sie erneut.

Führen Sie kein eigenes `pg_dump` der Datenbank aus, während DENIS sich aktualisiert: Die Aktualisierung wartet auf
die Sperren, die der Dump hält, und der Dump kann den Stand einer halben Aktualisierung enthalten. Machen Sie ihn
vorher oder nachher.

## Das Control-Schema und die Mandantenschemas auf PostgreSQL (4.4)

**Status: experimentell.** Mandanten auf PostgreSQL bleiben experimentell, bis sie mit 10, 50 und 100 Mandanten auf einem
verwalteten Cluster gemessen wurden; diese Zahlen gibt es noch nicht. Alles hier ist gegen PostgreSQL 16 in einem Container getestet,
mit zwei DENIS-Prozessen auf einem Rechner.

**Was sich für eine Installation ändert.** Nichts, sofern sie nicht mit `--database-url` läuft. Damit hält `denis run` den
Control Store (Mandanten, Konsolen-Hostnamen, Operatoren und entfernte Kunden des MSP, Verbindungsschlüssel) im Schema
`denis_control` und jeden Mandanten in seinem eigenen Schema, alle auf dem einen Verbindungspool (`--pg-pool-size`, Standard 8, 1 bis
64; er wächst nicht mit der Zahl der Mandanten), und `control.db` und `tenants/<id>.db` werden nicht gelesen. Beide Knoten eines
Paars betreiben dann dieselben Mandanten: Der Leader lädt jeden Mandanten, der übernehmende Knoten lädt sie aus denselben Schemas.
Ein Mandant, dessen Schema fehlt oder dessen Tabellen nicht auf den neuesten Stand gebracht werden können, wird nicht geladen und
antwortet 503; jeder andere Mandant startet, und das Protokoll nennt den Grund.

**Von SQLite-Mandanten dorthin.** Stoppen Sie DENIS und führen Sie dann `denis tenant move-to-postgres --database-url
...` aus (fügen Sie zuerst `--dry-run` hinzu: Es liest, meldet Tabellen, Zeilen und Probleme und ändert nichts). Es
kopiert `control.db` in das Control-Schema und jede `tenants/<id>.db` in das Schema des Mandanten (zuerst angelegt und
migriert, dann befüllt), eine Transaktion je Tabelle, und prüft dann jede Tabelle erneut: Zeilenzahl und Prüfsumme
über alle Werte auf beiden Seiten. Geheimnisse bleiben genau wie gespeichert versiegelt, und kein Wert wird
ausgegeben. Die SQLite-Dateien werden nur gelesen. Der Befehl kann nach einer Unterbrechung erneut ausgeführt werden
und setzt bei den noch nicht fertigen Tabellen fort; bis er fertig ist, lädt `denis run` diesen Mandanten nicht
(`tenant_move_unfinished`, 4.10.1); ein Mandant, der auf PostgreSQL schon eigene Daten hält, wird nicht überschrieben,
sofern Sie nicht `--replace-target` angeben (was diese Daten vernichtet; mit `--dry-run` führt es auf, was gelöscht
würde). Ein Mandant, dessen Datei nicht da ist, hält den Umzug an; fügen Sie `--without-missing` hinzu, wenn er nie
gestartet wurde, dann bekommt er ein leeres Schema. `default` wird nicht umgezogen: Es ist die
eigene Datenbank der Installation (`public`) und wird von diesem Befehl nicht angefasst.

* **`control.db` bleibt die Quelle, bis die Kopie verifiziert ist.** `denis run --database-url` verweigert den Start, solange eine
  `control.db` im Datenverzeichnis Mandanten, Operatorkonten, entfernte Kunden oder MSP-Schlüssel enthält, die noch nicht in der
  Datenbank sind, mit dem auszuführenden Befehl. Behalten Sie die Dateien nach dem Umzug eine Weile; sobald Sie sich auf PostgreSQL
  verlassen, benennen Sie `control.db` um (zum Beispiel `control.db.moved`), damit sie nicht mit der aktiven verwechselt werden kann.
* **Zurückrollen.** Die SQLite-Dateien wurden nie geändert: Stoppen Sie DENIS, starten Sie es ohne `--database-url`,
  und es läuft wie zuvor aus ihnen (was seither auf PostgreSQL getan wurde, ist nicht darin). Um das Kopierte zu
  entfernen: `denis tenant delete <id> --yes --leave-actions-in-force --database-url ...` löscht Schema und Rolle
  eines Mandanten (die kopierten Aktionen gehören der SQLite-Seite, die sie aufhebt); `DROP SCHEMA denis_control
  CASCADE` löscht das Control-Schema. `denis tenant move-to-postgres --replace-target` kopiert von vorn.
* **Die Befehlszeilenwerkzeuge brauchen DENIS auf beiden Knoten gestoppt**, wenn `--database-url` angegeben ist
  (`denis tenant add | delete | list | suspend | resume | limit | set-hosts`, `denis operator ...`, `denis secrets
  ...`): Sie nehmen die Leader-Sperre und schreiben bei abgeschalteter Schreibsperre, wie `denis user`, und werden
  abgelehnt, solange ein Knoten führt. Auf einer SQLite-Installation erreicht `denis tenant suspend` ein laufendes
  DENIS innerhalb von Sekunden; auf einer PostgreSQL-Installation braucht es in dieser Version das Anhalten. `denis
  msp` und `denis msp-link` funktionieren auf einer PostgreSQL-Installation noch nicht und sagen das. `denis tenant
  export` und `import` funktionieren für SQLite-Mandanten; für einen PostgreSQL-Mandanten verwenden Sie `pg_dump
  --role=denis_t_<id> -n t_<id>`.
* **Was auf der Platte jedes Knotens bleibt.** Die Hintergrunddateien der Mandanten (die hochgeladenen Backups ihrer
  Agenten unter `<data dir>/tenants/<id>/`) sind Dateien, keine Zeilen: Nach einem Failover hat der neue Leader die
  des alten nicht. Kopieren Sie diesen Ordner selbst an einen anderen Ort.
* **Einen Mandanten anlegen** (`denis tenant add <id> --name ... --database-url ...`) legt sein Schema und seine Rolle an und
  erzeugt sofort seine Tabellen. Eine Login-Rolle ohne `CREATEROLE` wird abgelehnt, bevor etwas registriert wird, mit dem genauen
  `ALTER ROLE ... CREATEROLE`, das einmal als Superuser auszuführen ist. Eine Superuser-Login-Rolle funktioniert, und der Befehl
  warnt, dass die Mandanten dann allein durch den Schemawechsel des Programms getrennt werden.

**Das Control-Schema `denis_control`.** Dieselben Daten wie `control.db` (Mandanten und ihre Konsolen-Hostnamen, die Operatoren des MSP
mit Mitgliedschaften, Sitzungen, zweiten Faktoren, Übergabecodes, entfernte Kunden, Signaturschlüssel der Verbindungen und
MSP-Einstellungen), gehalten im Schema `denis_control` der Datenbank der Installation, sodass beide Knoten eines Paars dieselben
Mandanten und Operatoren sehen. Es hat eine eigene kleine Versionsreihe (`C1`, `C2`, ...), getrennt von der Schemaversion der
Datentabellen. Jede Tabelle hat die Schreibsperre des vorherigen Abschnitts: Ein Knoten, der nicht mehr Leader ist, kann sie nicht
schreiben.

* Wieder entfernen: `DROP SCHEMA denis_control CASCADE;` entfernt das Schema vollständig und berührt sonst nichts. Die lokale
  `control.db` bleibt die maßgebliche Quelle, bis eine Kopie nach PostgreSQL gemacht und geprüft wurde; behalten Sie sie.
* Versiegelte Werte darin (die Authenticator-Geheimnisse der Operatoren, die MSP-Verbindungsschlüssel) bleiben unter dem geheimen
  Schlüssel der Installation versiegelt, nie im Klartext. Nach einem Schlüsselwechsel werden die beiden Tabellen neu geschrieben,
  damit die ersetzten Werte nicht in den Tabellendateien bleiben.
* Machen Sie vor dem Upgrade das Backup, das der vorherige Abschnitt verlangt; das neue Schema wird beim nächsten Start angelegt.

**Ein Schema und eine Rolle je Mandant.** Ein Mandant `acme` lebt im Schema `t_acme`, das der Datenbankrolle `denis_t_acme` gehört.
`default` bleibt in `public` (nichts wird umgezogen). Das Programm erreicht jeden Mandanten über denselben kleinen Satz von
Datenbankverbindungen (standardmäßig 8, von allen Mandanten geteilt, sodass die Zahl der Verbindungen nicht mit der Zahl der
Mandanten wächst). Vor jeder Arbeit wechselt die Verbindung auf Schema und Rolle des Mandanten; der Suchpfad einer
Mandantenverbindung führt nur sein eigenes Schema auf, sodass eine fehlende Tabelle ein Fehler ist und nie auf die Tabelle eines
anderen Mandanten zurückfällt, und die zwischengespeicherten Anweisungen einer Verbindung werden bei jedem Wechsel verworfen.

* Der Datenbankbenutzer in `--database-url` muss eine **gewöhnliche Rolle mit `CREATEROLE`** sein (kein Superuser). Er besitzt
  nichts in den Mandantenschemas und ist Mitglied der Mandantenrollen, ohne deren Rechte zu nutzen, sofern er nicht wechselt
  (PostgreSQL 16: `WITH INHERIT FALSE`). Eine Sitzung, die den Wechsel vergisst oder auf einen anderen Mandanten wechselt, wird dann
  von der Datenbank abgelehnt („permission denied“). Auf PostgreSQL vor 16 muss der Benutzer `NOINHERIT` sein
  (`ALTER ROLE denis NOINHERIT`); sonst wird das Anlegen eines Mandanten mit genau diesem Befehl abgelehnt. Ein Superuser ignoriert
  all das: Es funktioniert, aber die Mandanten werden nur durch den Wechsel des Programms getrennt, und das Programm sagt das.
* Eine Rolle gehört zum ganzen PostgreSQL-**Server**, nicht zu einer Datenbank. Zwei DENIS-Datenbanken auf einem
  Server (etwa eine Test- und eine Produktionsdatenbank), die einen Mandanten mit derselben ID haben, teilen sich
  seine Rolle: Beim Anlegen des zweiten wird das gesagt, und das Löschen eines Mandanten entfernt sein Schema und
  behält die Rolle, solange die andere Datenbank sie noch benutzt (4.10.1). Nehmen Sie für eine Testinstallation einen
  eigenen Server oder andere Mandanten-IDs.
* Darf der Datenbankbenutzer keine Rollen anlegen (manche verwaltete Dienste), wird das Anlegen eines Mandanten mit einer klaren
  Meldung abgelehnt. Einen schwächeren Modus, der es trotzdem tut, gibt es nicht.
* Jedes Mandantenschema hat seine eigene Kopie der Datentabellen und seine eigene `schema_version` und die Schreibsperre auf jeder
  Tabelle. Das Hauptschema (`public`) muss zuerst auf Schemaversion 58 oder neuer sein: Die Sperrfunktion, die Wahltabelle und die
  Notizen des Standby existieren einmal, dort.
* Backups: Das Backup eines Mandanten ist ein `pg_dump --role=denis_t_acme --schema=t_acme`. Die Kopie, die DENIS vor
  einer Aktualisierung nimmt, enthält `public` und das Control-Schema `denis_control`; jedes Mandantenschema `t_<id>`,
  das seiner Rolle `denis_t_<id>` gehört, ist ein eigenes Archiv im Ordner `<copy>.tenants` daneben (4.10.1; davor
  lagen sie in der Kopie selbst, was einen Superuser braucht). Die Archive werden nacheinander erstellt, sodass zwei
  Mandanten einige Minuten auseinanderliegen können; jedes ist in sich konsistent. Wie man sie wiederherstellt:
  [Aktualisierungen](updates.md). Die Schemas anderer Anwendungen in derselben Datenbank sind nicht darin. Das
  Entfernen eines Mandanten löscht sein Schema und seine Rolle endgültig (früher gemachte Backups enthalten seine
  Daten noch).
* PgBouncer im Transaktionsmodus funktioniert nicht mit DENIS (Sitzungssperren und Sitzungseinstellungen); verwenden Sie
  Sitzungs-Pooling oder eine direkte Verbindung.
* Zahlen für viele Mandanten (10, 50, 100) wurden nicht gemessen, und keine werden zugesagt.

<!-- source-sha256: d31e19ae69546cfa2e2d1d0455ffcdac483219bbba3dc474fb04edbd15f7aad4 -->
