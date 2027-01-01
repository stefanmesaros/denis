# Betrieb: Backup, Demodaten, Überwachung, Upgrades

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/operations.md).*

## Backup und Wiederherstellung

**In der Konsole** (*Einstellungen → Daten → Backups*, Administratoren): DENIS sichert seine eigene Datenbank **jeden Tag** und behält die
neuesten 7 (den Zeitplan in der Karte *Backup-Zeitplan* darunter ändern oder abschalten, bis zu 60 behalten). *Jetzt sichern* erstellt eines von Hand; jedes Backup kann
**heruntergeladen** oder gelöscht werden. Sie werden in den Ordner `backups` neben der Datenbank geschrieben (`/var/lib/denis/backups/`
beim Layout des Installationsprogramms), benannt `denis-auto-…`, `denis-manual-…`; die vor einer Aktualisierung erstellten Kopien
(`denis-before-…`) werden ebenfalls aufgeführt, aber um diese kümmert sich der Updater. Automatisch entfernt werden immer nur geplante
Backups. DENIS verweigert ein Backup, wenn die Festplatte es nicht fassen könnte, und die Zustandsseite warnt, wenn das
neueste Backup zu alt ist. Ein Backup auf derselben Festplatte überlebt die Festplatte nicht: Holen Sie einige Kopien anderswohin, oder lassen Sie DENIS seine Backups auf
eine andere Festplatte des Computers schreiben ([unten](#backups-auf-einer-anderen-festplatte-4100-experimentell)). Ein Backup wird unter einem eigenen temporären
Namen (`….partial`) geschrieben und bekommt seinen richtigen Namen erst, wenn es vollständig ist und die Geheimnisse der Integrationen entfernt sind; zwei
in derselben Sekunde gestartete Backups (zwei Klicks oder ein Klick und der Zeitplan) bekommen je eine eigene Datei (die zweite
heißt `…-2.db`), und ein Backup ersetzt nie eine schon vorhandene Datei. Kann der Ordner direkt nach der Benennung eines Backups nicht
auf die Festplatte geschrieben werden, bleibt das Backup und wird als auf der Festplatte nicht bestätigt markiert: Bei einem mit **Jetzt sichern** erstellten Backup
sagt die Konsole, dass es nach einem Stromausfall fehlen kann (prüfen Sie die Liste nach dem nächsten Start); ein geplantes Backup
schreibt nur eine Warnung ins Protokoll (keine Meldung in der Konsole, keine Zeile in der Zustandsseite). Scheitert es
mittendrin (etwa weil die Festplatte voll wird), wird die unfertige Datei entfernt, und eine durch Absturz oder Stromausfall zurückgelassene wird nie
aufgeführt, nie als letztes geplantes Backup gezählt, nie zu einem MSP hochgeladen und vom Backup-Auftrag beim
nächsten Start entfernt (samt der Journaldatei, die SQLite daneben hinterlassen kann). Die Liste bietet nie eine unvollständige Kopie zur Wiederherstellung an. Eine beim Start beschädigte Datenbankdatei wird mit ihrem Pfad gemeldet.

**Wer die Kopien lesen kann (4.10.0).** Unter Linux und macOS wird jede Kopie einer Datenbank, die DENIS im Ordner `backups` erstellt,
nur für den DENIS-Benutzer lesbar und schreibbar angelegt (Modus `0600`), ebenso die Kopien, die ein Mandantenimport und das
automatische Rollback einer Aktualisierung an ihren Platz legen. Der Ordner `backups` und die Ordner darin werden
mit Modus `0700` angelegt, und jeder Start setzt einen vorhandenen Ordner `backups`, `backups/tenants` und die Ordner darin sowie den
Ordner `backups` jedes Mandanten wieder auf `0700`. Ein Ordner, den es nicht ändern kann (ein Verweis an einen anderen Ort, ein anderer Eigentümer, ein Dateisystem
ohne Modi), wird im Protokoll genannt, und der Start geht weiter. Ein Auftrag eines anderen Benutzers, der Backups abholt, muss als
DENIS-Benutzer oder als root laufen.

**Verschlüsselte Backups (4.11.0).** Unter *Einstellungen → Daten → Backup-Zeitplan* kann ein Administrator eine
Passphrase setzen (mindestens 12 Zeichen, mit dem eigenen Passwort des Administrators). Bis dahin ist es aus. Mit ihr:

* Jedes neue geplante oder von Hand ausgelöste Backup ist verschlüsselt (AES-256-GCM) und heißt `denis-….denisbk`.
  DENIS liest die fertige Datei zurück, bevor sie als Backup zählt. Ältere unverschlüsselte Backups bleiben, wie sie
  sind; löschen Sie sie, wenn Sie sie nicht mehr brauchen.
* **Diese Installation öffnet ihre eigenen Backups ohne die Passphrase**: Der Schlüssel liegt, mit `secrets.key`
  versiegelt, in der Datenbank. **Jeder andere Computer braucht die Passphrase.** DENIS speichert sie nicht, und
  niemand kann sie wiederherstellen: Schreiben Sie sie auf und bewahren Sie sie getrennt von den Backups auf. Eine
  neue Passphrase gilt für neue Backups; ältere behalten die, mit der sie erstellt wurden.
* **Wiederherstellen:** `denis restore denis-….denisbk` wie unten. Es fragt nach der Passphrase, wenn der Schlüssel
  nicht auf diesem Computer ist. Ist die `secrets.key` dieser Installation vorhanden, geht das Verschlüsseln danach
  von selbst weiter, mit der Passphrase, die hier vor der Wiederherstellung galt; die Passphrase einer älteren Datei
  öffnet nur diese Datei. Ein unverschlüsseltes Backup aus der Zeit vor der Verschlüsselung wiederherzustellen
  schaltet sie nicht ab.
* **Wenn der Schlüssel fehlt** (weil zum Beispiel die unverschlüsselte Kopie einer Datenbank von Hand an ihren Platz
  gelegt wurde), macht DENIS **kein Backup** und sagt das auf der Seite Zustand (`backup_key_missing`), bis Sie wieder
  eine Passphrase setzen oder die Verschlüsselung ausschalten. Es weicht nie auf ein unverschlüsseltes Backup aus.
* **Auch die an einen MSP gesendete Kopie** (`--backup-upstream`) geht verschlüsselt hinaus: Der MSP kann sie
  aufbewahren und zurückgeben, aber nicht lesen. Der MSP braucht DENIS 4.11.0 oder neuer; ein älteres lehnt die Datei
  ab, und DENIS sendet stattdessen nichts Unverschlüsseltes.
* **Nicht verschlüsselt:** die Kopien, die DENIS vor einer Aktualisierung macht (`denis-before-…`, der Weg zurück muss
  ohne eine Person funktionieren), und `denis backup` auf der Befehlszeile.
* **Zurück zu 4.10** beendet die Verschlüsselung: Jene Version macht unverschlüsselte Backups und sendet
  unverschlüsselte an einen MSP. Schalten Sie vorher den Zeitplan und das Hochladen ab, wenn das wichtig ist. DENIS
  vor 4.11.0 listet eine `.denisbk`-Datei weder auf noch stellt es sie wieder her. `denis backup-decrypt FILE.denisbk
  OUT.db` schreibt eine unverschlüsselte Kopie; behandeln Sie sie wie die Datenbank.
* Ein verschlüsseltes Backup braucht, während es erstellt wird, Platz für eine weitere Kopie der Datenbank.

**Verbindungszeilen sind nicht Teil eines Backups (4.9.0).** Jedes Backup, geplant oder von Hand, lässt die Zeilen der
[Verbindungszeilen](#verbindungszeilen) (`connection_lines`) und den Vermerk über verlorene (`connection_line_loss`) weg; die
Tabellen selbst sind darin. Eine wiederhergestellte Datenbank hat daher leere Verbindungszeilen und beginnt ab diesem
Zeitpunkt wieder, sie aufzuzeichnen; jede andere Zeile (Geräte, Warnungen, Beziehungen, Namen, Einstellungen) ist wie zuvor im Backup, und der
Hinweis einer wiederhergestellten Datenbank sagt das. Auf SQLite wird die Kopie Tabelle für Tabelle aus einer Momentaufnahme der Datenbank gebaut
(so wie SQLites eigenes `VACUUM` arbeitet), und die Zeilen der zwei Tabellen werden nie gelesen oder geschrieben, sodass die Datei keine davon
enthält und die Zeilen während des Backups keinen Platz brauchen; auf PostgreSQL wird `pg_dump` mit
`--exclude-table-data` für die zwei Tabellen ausgeführt. Ein Backup braucht das Zweifache der Größe der Datenbank **ohne** ihre Verbindungszeilen frei auf der Festplatte des Backups (die Kopie und ihre Verdichtung, sobald die Geheimnisse entfernt sind); Zeilen an ihrer Platzgrenze lassen kein Backup ablehnen.

**Ein Backup, während DENIS weiter aufzeichnet (SQLite, seit 4.5.4).** Die Kopie wird über eine eigene Datenbankverbindung gelesen,
sodass Erfassung, Erkennung und Konsole währenddessen weiterschreiben; vor 4.5.4 wartete jeder Schreibvorgang auf die ganze Kopie
(bei 374 MiB gemessen: der längste Schreibvorgang 2,7 bis 8,5 s). Was es stattdessen kostet: Das Write-Ahead-Log der Datenbank (die
Datei `denis.db-wal` daneben) kann erst in die Datenbank zurückgeführt werden, wenn die Kopie beendet ist, wächst also um das, was
inzwischen geschrieben wird, und braucht diesen Platz auf der Festplatte; die Schreibvorgänge nach der Kopie führen es zurück, und die Datei wird
wieder auf 32 MiB gekürzt. Die Zustandsseite
nennt eine Kopie, die 10 Minuten oder länger dauerte oder ein Log von 1 GiB oder mehr hinterließ, und ein Log, das gerade 1 GiB oder mehr groß ist.
Ein scheiterndes geplantes Backup (etwa weil die Festplatte während der Kopie voll wird) entfernt nichts: Ältere Backups werden erst
nach Fertigstellung eines neuen aufgeräumt, sodass das letzte gute Backup bleibt, so oft der Versuch auch scheitert.

Von der Kommandozeile:

```bash
sudo -u denis denis backup /safe/place/denis-2026-09-21.db --db /var/lib/denis/denis.db   # a verified copy, made while DENIS keeps running
```

* Die Kopie ist konsistent (eine Momentaufnahme), wird **auf Integrität geprüft**, bevor der Befehl Erfolg meldet, und ist nur für
  ihren Eigentümer lesbar. Sie enthält Passwort-Hashes und Benachrichtigungsgeheimnisse: Bewahren Sie sie wie ein Geheimnis auf. Seit 4.9.0 trägt sie
  auch den Control Store, wenn `control.db` im Ordner von `--db` liegt (siehe unten).
* Der Befehl weigert sich, eine vorhandene Datei zu überschreiben.
* Auf einem vom Installationsskript eingerichteten Server läuft es als Benutzer `denis`, also muss dieser Benutzer in den Ordner schreiben dürfen.
* Planen Sie ihn, zum Beispiel als nächtlichen Cron-Job des Benutzers `denis` (`sudo crontab -u denis -e`) oder als systemd-Timer:

```bash
0 2 * * *  /usr/local/bin/denis backup /backups/denis-$(date +\%F).db --db /var/lib/denis/denis.db && find /backups -name 'denis-*.db' -mtime +14 -delete
```

**Mit mehreren Mandanten** ([Mandantenfähigkeit](multi-tenancy.md)): Das Backup der Konsole, `denis backup` und das Aktualisierungsbackup decken je eine Datenbank ab. Das automatische Backup vor einer Aktualisierung (und ihr automatisches Rollback) deckt außerdem **jede**
Mandantendatenbank unter `tenants/` ab, aufbewahrt in `backups/tenants/<id>/`. Um einen Mandanten von Hand zu sichern, verwenden Sie
`denis tenant export <id> --to <file>`. Die Datenbank eines Mandanten ist mit seiner Mandanten-ID gestempelt: Das Wiederherstellen der Datei eines Mandanten
in den Platz eines anderen wird beim Start abgelehnt (dieser Mandant antwortet 503, und das Protokoll sagt warum), und das Importieren einer Datei
als Mandant stempelt sie neu. Unter dem Schlüssel einer anderen Installation versiegelte Geheimnisse werden beim Import verworfen und neu eingegeben.

**Der Control Store ist Teil eines Backups (4.9.0).** `control.db` im Datenverzeichnis enthält die MSP-Operatoren und ihre
zweiten Faktoren, die entfernten Kunden des MSP und seinen Signaturschlüssel der Verbindung, die Mandanten und ihre Hostnamen und die MSP-Einstellungen ([Mandantenfähigkeit](multi-tenancy.md)). Bis 4.8 enthielt ihn kein Backup: Nach einer verlorenen Festplatte musste jeder Kunde erneut
koppeln, und jeder Operator wurde neu angelegt. Jedes auf dieser Maschine bleibende Backup der eigenen Datenbank der Installation auf SQLite
(geplant, *Jetzt sichern* und `denis backup`) trägt jetzt eine Momentaufnahme davon innerhalb der Backup-Datei (sodass ein
Download weiterhin eine Datei ist):

* Sie wird genauso erstellt wie die Datenbankkopie (`VACUUM INTO`, eine konsistente Momentaufnahme, während DENIS weiterläuft, nie
  eine Kopie der laufenden Datei) und geprüft (`integrity_check`), mit einem SHA-256, den eine Wiederherstellung prüft.
* Dieselben Regeln wie für die Kopie der Datenbank selbst, nie schwächer: Die Authenticator-Apps der Operatoren und der Signaturschlüssel der Verbindung
  bleiben **mit dem `secrets.key` dieser Installation versiegelt**, der in keinem Backup ist (genau wie die Authenticator-Apps der
  Konten der Datenbank); Anmeldesitzungen der Operatoren und die einmaligen Portal-Übergabecodes werden weggelassen, und die Kopie wird
  verdichtet, sodass die entfernten Zeilen nicht in freien Seiten bleiben. Passwort-Hashes der Operatoren sind darin, wie die der Benutzer im
  Datenbankteil: Bewahren Sie ein Backup wie ein Geheimnis auf.
* **Nur eine Person mit einem Konto dieser Konsole kann ein solches Backup herunterladen** (4.10.1): Ein MSP-Techniker, der in der
  Konsole der Installation selbst arbeitet, wird abgelehnt (`msp_admin_person_only`), weil die Passwort-Hashes der anderen Techniker darin sind.
  Auf PostgreSQL gilt dasselbe für die vor einer Aktualisierung erstellten Kopien.
* **Die mit `--backup-upstream` an einen MSP gesendete Kopie enthält ihn nie.** Bevor das neueste Backup hochgeladen wird, erstellt DENIS
  eine Kopie davon ohne den Control-Teil und verdichtet diese Kopie (`secure_delete`, `VACUUM`), sodass kein Operator, kein
  Passwort-Hash, kein versiegelter Wert und keine Kundenverbindung in den Bytes ist, die das Haus verlassen, nicht einmal in einer freien Seite; das lokale
  Backup behält seinen Teil. Eine Wiederherstellung der Kopie beim MSP bringt nur die Datenbank zurück und lässt `control.db` wie es ist:
  Stellen Sie die Operatoren und Kundenverbindungen aus Ihrem eigenen lokalen Backup wieder her.
* Das Backup eines Mandanten, ein Mandantenexport (`denis tenant export`) und das Diagnosepaket enthalten ihn nie; ein Backup einer als
  Mandant importierten Installation (`denis tenant import`) verliert beim Import seinen Control-Teil. Die vor einer
  Aktualisierung erstellte Kopie (`denis-before-…`) enthält ihn auch nicht: Sie ist die Rollback-Kopie einer Datenbankdatei, und ein
  automatisches Rollback legt `control.db` nie zurück (ein älteres DENIS öffnet eine neuere `control.db`).
* Ein Backup braucht auch dafür Platz: das Zweifache der Datenbank ohne ihre Verbindungszeilen **plus das Zweifache** des Control Store.
* **Ein Control Store, der nicht erfasst werden kann, stoppt das Backup der Datenbank nicht.** Scheitert die Momentaufnahme
  (`control.db` beschädigt, unlesbar, länger als 10 Sekunden beschäftigt oder größer als die 256 MiB, die eine Wiederherstellung liest), wird das
  Backup ohne den Control-Teil erstellt, und das geschieht nie still: Die Backup-Datei hält es fest (mit dem Grund), die
  Antwort von *Jetzt sichern* trägt `control_part: "missing"`, `denis backup` sagt es, das Audit-Protokoll hat
  `backup.control_part_missing` mit dem Namen des Backups und dem Grund, und die Zustandsseite zeigt die Warnung
  `backup_without_control_part`, bis ein Backup den Control Store wieder trägt. Eine Wiederherstellung eines solchen Backups stellt die
  Datenbank wieder her, lässt `control.db` wie es ist und sagt, warum der Teil fehlt.
* **PostgreSQL:** Die Control-Daten sind das Schema `denis_control` in der Datenbank selbst, es wird also nichts zu einer Backup-Datei hinzugefügt. Die vor einer Aktualisierung erstellte Kopie dumpt `denis_control` mit allem anderen; das Backup der Konsole (und damit die mit `--backup-upstream` gesendete Kopie) dumpt nur das eigene Schema des Speichers, sodass **`denis_control` nicht darin ist**: Auf PostgreSQL werden die Control-Daten durch den Dump vor einer Aktualisierung und durch das eigene Backup der Datenbank gehalten (zum Beispiel das des verwalteten Dienstes). Seit 4.10.1 wird das Konsolen-Backup einer PostgreSQL-Installation überhaupt nicht an einen MSP gesendet, siehe [Bereitstellung](deployment.md#msp-eine-kopie-der-backups-eines-kunden-aufbewahren). Das ist dokumentiert, in 4.9.0 nicht geändert, und das Backup von `denis_control` auf PostgreSQL wurde nicht auf einem echten PostgreSQL-Server ausgeführt.

**Mit `denis restore` wiederherstellen (4.9.0)**, DENIS gestoppt. Führen Sie es als der Benutzer aus, unter dem der Dienst läuft: bei der paketierten
Installation (der Dienst läuft als `denis`):

```bash
sudo systemctl stop denis
sudo -u denis denis restore /var/lib/denis/backups/denis-manual-20261216T020000Z.db --db /var/lib/denis/denis.db
```

(Alpine mit OpenRC: `rc-service denis stop`, dann `su -s /bin/sh denis -c 'denis restore … --db /var/lib/denis/denis.db'`.)
Die Backup-Datei muss für diesen Benutzer lesbar sein (kopieren Sie eine von anderswo nach `/var/lib/denis/backups/` und
führen Sie `chown denis:` darauf aus).

* **Der Benutzer.** Von root (oder einem anderen Benutzer) auf Daten ausgeführt, die dem Dienstbenutzer gehören, wird die Wiederherstellung abgelehnt, bevor
  irgendetwas angefasst wird (`restore_wrong_user`), mit dem stattdessen auszuführenden Befehl: Die Dateien, die sie ablegen würde, würden
  root gehören, nur für root lesbar, und der Dienst könnte sie nicht öffnen. Eine Ablehnung `run_lock_invalid` (eine Sperrdatei
  eines anderen Benutzers, oder eine, die andere lesen dürfen) hat meist dieselbe Ursache: Führen Sie den Befehl als Dienstbenutzer aus, entfernen Sie
  die Sperrdatei nicht.
* **Das Datenverzeichnis.** Die Wiederherstellung verwendet dasselbe Datenverzeichnis wie `denis run`: `--data-dir`, sonst `DENIS_DATA_DIR`,
  sonst den Ordner der Datenbank. Bekommt der Dienst sein Datenverzeichnis aus `/etc/denis/env` (`DENIS_DATA_DIR`) oder
  von seiner Kommandozeile, geben Sie denselben Ordner mit `--data-dir` an (diese Datei liest keine Shell). Wird der Ordner
  nur aus dem Ordner der Datenbank genommen und enthält weder `control.db` noch `secrets.key` neben einer vorhandenen Datenbank,
  ist es nicht der Ordner, den der Dienst verwendet, und die Wiederherstellung hält an (`restore_data_dir_unsure`): Nennen Sie ihn mit `--data-dir`.
* **PostgreSQL.** Ist `DENIS_DATABASE_URL` gesetzt, wird die Wiederherstellung abgelehnt (`restore_postgres`): Eine PostgreSQL-Installation
  wird mit `pg_restore --clean` wiederhergestellt (wie unter [Aktualisierungen](updates.md)), und eine in ihren Datenordner geschriebene SQLite-`control.db`
  würde den nächsten Start stoppen. Ohne diese Variable kann der Befehl den Datenordner einer PostgreSQL-Installation nicht erkennen:
  Führen Sie ihn dort nicht aus.
* Abgelehnt, solange ein DENIS auf diesen Daten läuft (`already_running`). Er hält die Ausführungssperre, bis er fertig ist, sodass inzwischen
  keines startet.
* Alles wird **geprüft, bevor etwas ersetzt wird**: eine SQLite-Datei (`backup_unreadable`), keine Sicht, kein Trigger, keine virtuelle Tabelle oder berechnete Spalte, die nicht die eigene von DENIS ist (`backup_schema_unknown`, seit 4.10.1), `integrity_check` (`backup_damaged`), eine DENIS-Datenbank (`backup_not_denis`) eines Schemas, das diese Version kennt (`backup_too_new`), die eigene Datenbank der Installation und nicht die eines Mandanten (`backup_of_a_tenant`: importieren Sie diese mit `denis tenant import`); und der Control-Teil: seine Prüfsumme, `integrity_check`, die Tabellen eines Control Store (`control_part_damaged`) sowie ein Format und Schema, das diese Version kennt (`control_part_too_new`). Eine Ablehnung ändert nichts.
* Die Backup-Datei darf keine der Dateien sein, die die Wiederherstellung ersetzt oder schreibt (die Datenbank, `control.db`, ihre
  `-wal` und `-shm`, `restore.journal`, `restore.staging` oder eine vorbereitete oder aufbewahrte Datei einer auf halbem Weg
  angehaltenen Wiederherstellung): Eine solche Wiederherstellung wird abgelehnt, bevor etwas angefasst wird (`restore_input_collides`); kopieren Sie das Backup zuerst unter einen anderen
  Namen.
* Beide Dateien werden zuerst neben ihre Ziele unter Namen geschrieben, die nur zu dieser Wiederherstellung gehören
  (`denis.db.restoring-<time>-<process>`, `control.db.restoring-<time>-<process>`; eine Datei, die Sie
  `denis.db.restoring` genannt haben, wird nie angefasst), in `restore.staging` im Datenverzeichnis aufgeführt, bevor jede entsteht. Eine vor
  ihrem Journal angehaltene Wiederherstellung lässt sie zurück; die nächste Wiederherstellung entfernt genau die Dateien, die diese Liste nennt (eine Liste,
  die nicht gelesen werden kann, wird entfernt und ihre Dateien bleiben, was im Protokoll steht). Erst dann werden die vorhandenen
  Dateien (mit ihren `-wal` und `-shm`) in `denis.db.before-restore-<time>` und
  `control.db.before-restore-<time>` umbenannt, **aufbewahrt**, und die wiederhergestellten an ihren Platz umbenannt. Löschen Sie die aufbewahrten Dateien, sobald das
  wiederhergestellte DENIS funktioniert; bis dahin lässt sich die Wiederherstellung durch Zurückbenennen rückgängig machen (DENIS gestoppt).
* Ein Fehler während der Umbenennungen legt jede Datei sofort zurück. Wird die Wiederherstellung auf halbem Weg angehalten (Stromausfall, Kill),
  bleibt die Datei `restore.journal` im Datenverzeichnis, und `denis run` verweigert den Start (`restore_unfinished`):
  `denis restore --undo` legt jede Datei zurück, die da war, oder ein erneutes `denis restore` macht die angehaltene zuerst
  rückgängig und stellt dann wieder her. Das Journal nennt jede Datei mit vollem Pfad, sodass `--undo` aus jedem Ordner funktioniert. Liegt die
  Datenbank weder unter ihrem eigenen noch unter dem aufbewahrten Namen, ändert `--undo` nichts, behält das Journal und
  wird abgelehnt (`restore_undo_files_missing`), auch wenn die `-wal`-Datei fehlt, die zu einer schon beiseitegelegten
  Datenbank gehörte (ihre letzten Änderungen stehen vielleicht nur dort): Legen Sie die Dateien `*.before-restore-*`
  von Hand zurück (jede über den Namen vor
  `.before-restore`) und löschen Sie dann `restore.journal`.
* Wurde alles abgelegt, aber `restore.journal` ließ sich danach nicht löschen, sagt die Antwort, dass die Wiederherstellung
  abgeschlossen ist (`restore_journal_left`): Löschen Sie `restore.journal` von Hand. Führen Sie dann **nicht** `--undo` aus: Es würde die alten
  Dateien zurücklegen.
* **Ein Backup ohne Control-Teil** (vor 4.9.0 erstellt, oder `denis-before-…`) stellt nur die Datenbank wieder her und lässt die
  aktuelle `control.db` wie sie ist; der Befehl sagt das.
* **Was der Control-Teil zurückbringt und was er wegnimmt (ein Punkt ohne Rückweg, sobald die aufbewahrten Dateien gelöscht sind).** Die
  Operatoren, ihre Mitgliedschaften und zweiten Faktoren, die entfernten Kunden, die Signaturschlüssel der Verbindung, die Mandanten und ihre Hostnamen und die MSP-Einstellungen sind die des Backups. Seither gelöschte Operatoren kommen zurück (prüfen Sie sie, wie die Benutzer
  des Datenbankteils); seither hinzugefügte Operatoren, Kunden und Mandanten sind weg. Ein nach dem Backup gekoppelter Kunde muss erneut
  koppeln; nach einer Schlüsselrotation seit dem Backup müssen Kunden, die schon dem neueren Schlüssel folgen, erneut koppeln. Niemand ist
  angemeldet. Der Befehl führt die Mandanten auf, die der wiederhergestellte Speicher nennt, deren Datenbank nicht in `tenants/` liegt: Der nächste Start
  von DENIS legt für jeden eine **neue, leere** Datenbank an (ihre Daten sind nicht darin), legen Sie also die Datei des Mandanten als
  `tenants/<id>.db` zurück, bevor Sie DENIS starten, oder entfernen Sie den Mandanten (`denis tenant delete <id>`). Er führt auch Mandantendatenbanken in `tenants/` auf, die der wiederhergestellte Speicher nicht nennt: Sie bleiben, wie sie sind; um eine zurückzubringen, verschieben Sie sie
  zuerst aus `tenants/` heraus, dann `denis tenant import <id> <file>` (der Import lehnt eine Datei ab, die schon an ihrem eigenen
  Ziel liegt).
* **Auf den Schlüssel einer anderen Installation** (eine neue Maschine ohne den alten `secrets.key`): Versiegelte Werte werden behalten, nie
  entfernt und nie im Klartext geöffnet. Ein Operator, dessen Authenticator-App sich nicht öffnet, kann sich nicht mit einem Code anmelden (der
  zweite Schritt wird nie übersprungen), bis `denis operator reset-factors <name>`, dann richtet er seine App neu ein; Passkeys funktionieren weiter.
  Ein Signaturschlüssel der Verbindung, der sich nicht öffnet, signiert nichts: Legen Sie den alten `secrets.key` zurück, oder führen Sie
  `denis msp key rotate --revoke-old` aus und koppeln Sie jeden Kunden erneut. Der Befehl, das Protokoll und der Audit-Eintrag
  `control.secrets.reentry_required` (in der wiederhergestellten Datenbank) nennen die Operatoren und zählen die Schlüssel; jede Wiederherstellung
  schreibt den Audit-Eintrag `backup.restore`. Ohne jeden `secrets.key` im Datenverzeichnis sagt der Befehl, dass er
  nicht erkennen kann, ob sich die versiegelten Werte öffnen; legen Sie den Schlüssel der Installation **vor** dem Start zurück: Ein Start ohne
  `secrets.key` erzeugt einen neuen Schlüssel, wenn die Datenbank keinen versiegelten Wert enthält, und die versiegelten Werte des wiederhergestellten Control Store
  lassen sich dann nicht öffnen (Operatoren brauchen `denis operator reset-factors`, Verbindungsschlüssel signieren nichts).
* Die aufbewahrten Dateien `*.before-restore-<time>` enthalten alles, was Datenbank und Control Store enthielten, Anmeldesitzungen
  eingeschlossen, und DENIS führt sie nirgends auf oder zählt sie: Löschen Sie sie, sobald das wiederhergestellte DENIS funktioniert.

**Durch Kopieren der Datei wiederherstellen** (nur die Datenbank, wie vor 4.9.0): DENIS stoppen (nie über die Datenbank eines laufenden DENIS kopieren), `denis.db-wal` und `denis.db-shm`
neben der Datenbank löschen, falls vorhanden (sie gehören zur ersetzten Datenbank, und SQLite würde sie auf die
wiederhergestellte Datei anwenden), das Backup über die Datenbankdatei (`denis.db`) kopieren, DENIS starten. Das lässt `control.db` wie es ist:
Der Control-Teil in der kopierten Datei wird nicht verwendet (`denis restore` verwendet ihn). Eine Wiederherstellung bringt die Konten
und Token so zurück, wie sie beim Erstellen des Backups waren: Prüfen Sie danach die Benutzer. API-Token, Agenten-Token und Einladungen, die
nach dem Erstellen der Kopie widerrufen wurden, werden beim Start erneut widerrufen (siehe das Widerrufsjournal unten).

**Sperren der alten Sperranfrage in einer wiederhergestellten Kopie (4.9.0).** Ein von 4.6 oder früher erstelltes Backup kann noch geltende Sperren
enthalten, die durch die eigene Sperranfrage eines Connectors gesetzt wurden. Beim Start nach der Wiederherstellung wandelt DENIS UniFi-Client-Sperren in gewöhnliche Aktionen um und markiert jeden anderen solchen Datensatz als *braucht Aufmerksamkeit*; die Zustandsseite nennt jeden (Datensatznummer,
was er sperrt, Connector). DENIS hebt diese nicht mehr selbst auf: Heben Sie die Sperre am Gerät von Hand auf und schließen Sie dann den
Datensatz unter *Netzwerk* → *Reaktion* → *Derzeit von DENIS blockiert* mit *Von Hand gelöst* (ein Grund, Ihr Passwort und der
Haken). Siehe [Aktionen ohne Endzeit](enforcement.md#aktionen-ohne-endzeit-470).

Was eine Wiederherstellung nicht zurückbringen kann und was DENIS bemerkt (4.5):

* **Keine Sitzungen.** Ein Backup enthält keine Anmeldesitzungen (sie werden aus der Kopie weggelassen), sodass eine wiederhergestellte
  Datei niemanden anmeldet.
* **Eine ältere Kopie wird erkannt.** DENIS führt eine Generationsnummer in der Datenbank und in der Datei `db-generation` des Datenverzeichnisses und zählt sie bei jedem Start und jedes Mal weiter, wenn eine Zugangsberechtigung entzogen wird (ein API- oder Agenten-Token widerrufen, ein Benutzer deaktiviert, herabgestuft oder gelöscht, ein Passwort zurückgesetzt oder geändert, ein Passkey oder eine Authenticator-App entfernt). Findet ein Start die Datenbank hinter dem Datenverzeichnis (eine ältere Kopie wurde zurückgelegt), endet jede Sitzung, ebenso jeder Link zu einem freigegebenen Bericht (seit 4.10.1: Ein seit der Kopie beendeter würde wieder funktionieren; legen Sie die benötigten neu an), das Protokoll sagt das mit einem Fehler, das Audit-Protokoll hat `store.restore_detected`, und die Einstellung `store.restored_from_older_copy` hält fest, wann; die Zustandsseite zeigt es 30 Tage. Prüfen Sie dann, was die Kopie zurückgebracht hat: Gelöschte Benutzer und entfernte Passkeys oder Authenticator-Apps sind wieder da, verwendete Wiederherstellungscodes funktionieren wieder. Widerrufen oder entfernen Sie sie noch einmal. Eine Wiederherstellung in ein frisches Datenverzeichnis (keine Datei `db-generation`) wird nicht erkannt. Ein von DENIS erstellter PostgreSQL-Dump lässt die Sitzungen ebenfalls weg (die Tabelle ist da, leer).
* **Widerrufene Token und Einladungen bleiben widerrufen (4.5.2).** Jeder Widerruf eines API-Tokens, eines Agenten-Tokens (auch des durch
  eine Rotation oder eine wiederholte Einrichtung entzogenen) oder einer Einladung (widerrufen, beansprucht, alle Verwendungen aufgebraucht) wird zusätzlich an
  `revoked.journal` im Datenverzeichnis angehängt, **außerhalb der Datenbank und damit außerhalb jedes Backups**. Es enthält eine Zeile je
  Widerruf: die Art, den SHA-256, den die Token-Tabelle schon führt (oder den der Einladungs-ID), die Zeit und ein abschließendes
  `ok`; nie ein Token. Eine Zeile wird nur gelesen, wenn sie vollständig ist (alle Felder, das `ok`, der Zeilenumbruch): Eine durch einen
  Absturz oder eine volle Festplatte abgeschnittene Zeile wird ignoriert. Die Zeile wird **vor** dem Festschreiben des Widerrufs in der Datenbank geschrieben, sodass ein Absturz
  eine Zeile ohne Widerruf hinterlassen kann (harmlos), aber keinen Widerruf ohne Zeile; kann das Journal nicht geschrieben werden,
  geht der Widerruf trotzdem durch, und die Zustandsseite sagt das.
  Die Datei ist privat (Modus 600), wird nur angehängt und auf die neuesten 10.000 Widerrufe gehalten. Anhängen und Neuschreiben
  nehmen daneben eine Sperrdatei (`revoked.journal.lock`), sodass Konsole und ein Kommandozeilenwerkzeug gleichzeitig laufen können. Bei jedem
  Start öffnet DENIS sie nur, wenn sie eine reguläre Datei des DENIS-Benutzers (oder von root) ist, die sonst niemand lesen oder schreiben kann (nie
  über einen Verweis), liest sie und widerruft erneut, was die Datenbank offen hat; das Protokoll sagt das mit einem Fehler, und das Audit-Protokoll hat `tokens.revocations_reapplied` mit den Zahlen. Ein Token, dessen erneuten Widerruf die Datenbank ablehnte, wird **abgelehnt**,
  bis ein späterer Start es schafft, und Zustandsseite und Audit-Protokoll (`tokens.revocation_replay_incomplete`) sagen das; ein Journal, das
  nicht gelesen werden kann oder ungültig ist, erscheint genauso in Zustandsseite und Audit-Protokoll (die Zugangsberechtigungen, die es genannt hätte, sind dann
  nicht bekannt: Prüfen Sie die Token). `denis serve` und `denis demo`, die eine Kopie zum Ansehen öffnen, spielen das Journal ebenfalls ab. Ein
  nach dem Backup widerrufenes Token wird also erneut widerrufen, nachdem Sie das Backup wiederhergestellt haben. Was es **nicht** abdeckt: eine Wiederherstellung in ein
  Datenverzeichnis ohne das Journal (eine frische Maschine; kopieren Sie `revoked.journal` zusammen mit `secrets.key`, wenn Sie das
  Datenverzeichnis verschieben), Widerrufe, die älter als die neuesten 10.000 sind, Token, deren Gültigkeit nur durch eine Rotation verkürzt wurde, einen
  mehrfach verwendbaren Anmeldecode, der einige, aber nicht alle Male verwendet wurde, und (in 4.5.2) die Zeile einer geschlossenen Einladung, die
  direkt nach dem Speichern der Einladung geschrieben wird. Gelöschte Benutzer, Passkeys, Authenticator-Apps und Wiederherstellungscodes sind auch nicht im
  Journal (siehe oben).
  Das Journal wird von der Konsole und den Kommandozeilenwerkzeugen geschrieben, die etwas widerrufen (`denis agent-token`,
  `denis user`, `denis msp ...`; sie finden das Datenverzeichnis über `--data-dir` oder den Ordner von `--db`; ein Prozess, der
  es nicht kennt, sagt es einmal im Protokoll), und es wird beim Öffnen eines Mandanten auf dessen Datenbank angewendet, nicht
  nur auf die Standarddatenbank. **Auf einem PostgreSQL-Paar hat jeder Knoten sein eigenes `revoked.journal`**: Ein über
  Knoten A vorgenommener Widerruf steht nur in der Datei von A, und eine Datenbank-Wiederherstellung gefolgt von einem Start auf B würde ihn nicht kennen. Bevor Sie
  einen PostgreSQL-Dump wiederherstellen, führen Sie die zwei Dateien in beide Knoten zusammen. In einem Ordner mit `a/revoked.journal` und `b/revoked.journal`
  (Kopien der Dateien beider Knoten) führen Sie
  `cat a/revoked.journal b/revoked.journal | sort -k4,4nr | awk '!seen[$2 " " $3]++' | sort -k4,4n > merged`
  aus (neueste Zeit je Widerruf behalten, älteste zuerst), kopieren `merged` auf jedem Knoten über `revoked.journal` und setzen den Modus 600.
  DENIS tut das nicht selbst: Jede in der Datenbank
  gehaltene Kopie würde durch genau die Wiederherstellung zurückgerollt, die sie überleben soll. Eine durch volle Festplatte oder Absturz abgeschnittene Zeile wird
  vor dem Schreiben der nächsten mit einem Zeilenumbruch abgeschlossen (und bleibt ignoriert), ein Byte, das kein Text ist, kostet nur seine eigene Zeile,
  und ein Journal, das nicht gelesen werden kann, wird beim Start als Fehler protokolliert.
  **Was das Journal garantiert und was ein Betreiber sieht (4.5.3).**
  * *Absichtlich zuerst das Journal.* Die Zeile wird geschrieben, bevor der Widerruf festgeschrieben wird. Scheitert dann das Festschreiben (oder der
    Prozess stirbt dazwischen), bleibt die Zeile gültig, und der nächste Start widerruft das Token, obwohl der Widerruf
    nie festgeschrieben wurde. Das ist die Wahl „im Zweifel geschlossen“: Ein Widerruf geht nie durch eine Wiederherstellung verloren. Sie sehen es: Das Token
    funktioniert bis zu diesem Start, und der Audit-Eintrag `tokens.revocations_reapplied` des Starts hat
    `restore_detected: false` (`true` nur, wenn der Start auch eine ältere Datenbankkopie erkannt hat). Haben Sie ein Token
    neu ausgestellt und der Ersatz wurde nie zugestellt, wiederholen Sie die Neuausstellung nach einem solchen Start.
  * *Ein Widerruf, der nicht ins Journal geschrieben werden konnte* (volle Festplatte, falsche Rechte oder ein anderer Prozess hält die Sperre
    länger als 5 Sekunden), wird trotzdem vorgenommen, weil ein gestohlenes Token immer widerrufbar sein muss. Er geschieht nie still: Das Protokoll hat
    einen Fehler, die Zustandsseite warnt bis zum Neustart von DENIS, der Audit-Eintrag des Token-widerrufenden Konsolenaufrufs hat
    `journaled: false`, und die Antwort trägt den Header `X-Denis-Journal: not-written`. Dieses Token ist NICHT gegen eine
    Wiederherstellung geschützt, bis es erneut mit schreibbarem Journal widerrufen wird.
  * *Die Sperre ist begrenzt.* `revoked.journal.lock` wird geöffnet, ohne einem Verweis zu folgen (es muss eine reguläre Datei des
    DENIS-Benutzers sein, Modus 600, ein Name; alles andere wird mit Fehler abgelehnt, nie abgewartet), und wird auf jeder Plattform höchstens 5
    Sekunden abgewartet (`flock` unter Unix, `LockFileEx` unter Windows). Ein angehaltener oder hängender Prozess, der sie hält, verzögert einen
    Widerruf höchstens um diese Sekunden; der Start wartet nie darauf, weil das Abspielen das Journal nur liest und eine
    bereits im Journal stehende Zeile nicht erneut geschrieben wird.
  * *Das Abspielen zu wiederholen ist sicher.* Zweimal zu starten, ändert beim zweiten Mal nichts: kein zweiter Audit-Eintrag, keine zweite
    Journalzeile.
  * *Die Verdichtung* behält die neuesten 10.000 verschiedenen Widerrufe **nach Zeit** (bei Gleichstand gewinnt die spätere Zeile), schreibt sie älteste
    zuerst und spült dann den Ordner; ein aus zwei Knoten in beliebiger Reihenfolge zusammengeführtes Journal behält die richtigen Zeilen.
  * *Ein Abspielen, das seine Vollständigkeit nicht beweisen kann,* wird gezeigt, nie als sauber angenommen: Zustandsseite und der Audit-Eintrag
    `tokens.revocation_replay_incomplete` sagen es, wenn das Journal nicht gelesen werden kann, wenn eine Zugangsberechtigung nicht erneut
    widerrufen werden konnte (sie wird abgelehnt, bis es geht, je Speicher; das Bootstrap-Token einer Einladung eingeschlossen) oder wenn die Einladungsdatensätze nicht vollständig gelesen werden konnten (`invitations_unverified`). **Was dann zu tun ist:** Beheben Sie die im Protokoll genannte Ursache (Eigentümer
    und Modus der Datei, die Datenbank), starten Sie DENIS neu und prüfen Sie, dass die Warnung weg ist. Solange sie nicht weg ist, behandeln Sie
    jedes Token und jeden Anmelde-/Kopplungscode als möglicherweise nach einer Wiederherstellung offen: Widerrufen und stellen Sie die API- und Agenten-Token
    neu aus, auf die Sie sich verlassen, und löschen Sie die offenen Anmelde- und Kopplungscodes (Standorte, Agent hinzufügen), die Sie nicht erkennen. Ist das Journal
    endgültig verloren, gibt es nichts abzuspielen: Prüfen Sie die Token von Hand.
* **Der geheime Schlüssel.** `secrets.key` ist nicht in den Datenbank-Backups. Fehlt er beim Start und die Datenbank enthält
  mit einem Schlüssel versiegelte Werte (Zugangsdaten der Integrationen, Geheimnisse der Authenticator-Apps, den Datenschlüssel), verweigert DENIS den Start
  und sagt das, statt einen neuen Schlüssel zu erzeugen, der keinen davon öffnen könnte (4.5; vorher wurde still ein neuer Schlüssel erzeugt).
  Legen Sie den `secrets.key` der Installation zurück ins Datenverzeichnis (Modus 0600) und starten Sie erneut. Eine Datenbank ohne
  Versiegeltes bekommt wie bisher beim ersten Start einen neuen Schlüssel. Testen Sie eine Wiederherstellung einmal,
bevor Sie sie brauchen: `denis serve --db /backups/denis-2026-09-21.db` öffnet ein Backup in einer Konsole, **ohne
irgendetwas zu erfassen**, sodass Sie es sicher prüfen können (siehe unten).

## Die Daten auf einer anderen Festplatte halten: `denis storage` (4.10.0, experimentell)

DENIS hält seine Daten in einem Ordner (paketiert: `/var/lib/denis`). `denis storage` kann die Daten in einen Ordner auf einer anderen
Festplatte desselben Computers verschieben und zurück. **Das Verschieben der Daten ist experimentell**: Nichts wird verschoben, bis ein Administrator das
Verschieben mit einer eingetippten Phrase und einem Passwort verlangt. Es geht in der Konsole ([unten](#speicher-in-der-konsole-einstellungen-daten-speicher-und-datenträger)), mit der
Kommandozeile oder mit der [API](api.md#speicher-4100-experimentell). Es wurde mit einem Anhalten nach jedem Schritt
des Verschiebens getestet, aber noch nicht auf echter Hardware mit zweiter Festplatte.

Was verschoben wird: `denis.db`, `control.db`, die Datenbanken und Ordner der Mandanten, `backups`, GeoIP-Dateien und die Agenten-Builds.
Was im bisherigen Ordner bleibt (dem *Systemordner*): `secrets.key`, der Widerrufsvermerk, das Zertifikat und die
kleine Datei `storage.json`, die sagt, wo die Daten sind. Der Schlüssel liegt daher nie auf der Festplatte, deren Werte er öffnet.

```bash
denis storage status                      # where everything is, how the last move ended, which old copies are kept
denis storage move --to /mnt/disk2/denis  # DENIS makes /mnt/disk2/denis/denis-data
denis storage move --to home              # back to the system folder
denis storage backups --to /mnt/disk2/denis  # only the backups, see below
denis storage cancel                      # take back a move that has not begun
denis storage use-old-copy                # the other disk is lost: use the copy the move left
denis storage remove-old-copy             # delete the old copies
```

Führen Sie die Befehle als der Benutzer aus, unter dem DENIS läuft, mit demselben `--db` (und `--data-dir`) wie der Dienst:
`sudo systemctl stop denis`, dann `sudo -u denis denis storage move --to /mnt/disk2/denis --db /var/lib/denis/denis.db`.
Bekommt der Dienst sein Datenverzeichnis aus `/etc/denis/env` (`DENIS_DATA_DIR`), geben Sie diesen Ordner mit `--data-dir` an: Keine Shell liest
diese Datei. `storage move` und `storage backups` halten an, wenn der Ordner keinen `secrets.key` enthält (`storage_data_dir_unsure`), weil er dann nicht
der vom Dienst verwendete Ordner ist. Die von `install.sh --storage` ausgegebenen Befehle haben den richtigen Ordner.

* **Vorher.** Erstellen Sie ein Backup und bereiten Sie die Festplatte vor (nächster Teil). Netzlaufwerke, FAT, exFAT und NTFS sowie Dateisysteme im Arbeitsspeicher werden abgelehnt. Ohne die Vorbereitung darf der paketierte systemd-Dienst nicht auf die Festplatte schreiben, und DENIS startet nach dem Verschieben nicht (`storage_read_only`). Der [automatische Neustart](host-care.md) kann eingeschaltet bleiben: DENIS sagt ihm zu Beginn seines Starts, dass es startet, und er wartet, bis DENIS läuft (seit 4.10.1).
* **Währenddessen.** DENIS ist gestoppt und überwacht das Netzwerk nicht, während die Daten kopiert werden: Minuten, je nach Größe. Jede
  Datei wird mit ihrer Quelle verglichen und jede Datenbank geprüft, bevor die Kopie verwendet wird. Die Änderung selbst ist ein Schreibvorgang von
  `storage.json`. Scheitert das Verschieben oder verliert der Computer den Strom, macht DENIS mit den Daten dort weiter, wo sie waren; `status` und das
  Audit-Protokoll (`storage.moved`, `storage.move_failed`) sagen, wie es endete. Auch die anderen Änderungen werden auditiert, aus Kommandozeile und API: `storage.move_cancelled`,
  `storage.old_copy_removed`, `storage.backup_place_changed` und `storage.move_requested` für ein per API verlangtes Verschieben. Ein unterbrochenes Verschieben wird nicht von selbst wiederholt.
* **Nachher.** Die alte Kopie bleibt unter anderen Namen (`denis.db.moved-<time>` und so weiter), bis Sie sie löschen. Sie ist von der ersten
  Minute an veraltet. Unter den alten Namen `denis.db` und `control.db` liegt jetzt eine kurze Textdatei. Lassen Sie sie dort: Sie sorgt dafür, dass
  ein DENIS, das `storage.json` nicht findet, oder eine ältere Version anhält, statt mit einer leeren Datenbank zu starten.
  Ein zweites Verschieben wartet, bis alle Dateien der letzten alten Kopie ihre anderen Namen haben (`storage_old_copy_not_aside`). Jeder Start von DENIS versucht
  dies erneut, und sein Protokoll sagt, was im Weg ist. Lag die alte Kopie auf einer endgültig verlorenen Festplatte, legen Sie einen leeren Ordner unter dem Pfad an, wo sie war,
  und führen Sie `denis storage remove-old-copy` aus.
* **Die Festplatte ist nicht da.** DENIS startet nicht (`storage_not_mounted`) und schreibt nichts auf die Systemfestplatte. Hängen Sie die Festplatte ein
  und starten Sie erneut. Ist die Festplatte verloren, stellen Sie ein Backup wieder her oder führen Sie `denis storage use-old-copy` aus: Alles seit dem
  Verschieben Aufgezeichnete fehlt in dieser Kopie. Nach diesem Zeitpunkt gesetzte Sperren und Quarantänen sind ihr nicht bekannt: Prüfen Sie sie am Gerät.
  Lagen die Daten im Systemordner, als Sie eine alte Kopie auf einer anderen Festplatte verwenden, wird das, was dort war, als neue alte Kopie aufbewahrt.
* **Die Festplatte verschwindet, während DENIS läuft.** DENIS prüft die Festplatte seiner Daten jede Minute. Ist sie weg (drei Prüfungen in Folge, 5 Sekunden auseinander, oder
  keine Antwort), schreibt DENIS einen Fehler mit dem Code `storage_lost` ins Protokoll, sendet eine Nachricht an jeden aktivierten Benachrichtigungskanal und stoppt mit einem Fehler, sodass an ihrer Stelle nichts auf die Systemfestplatte geschrieben wird. Die Nachricht ist ein Versuch: Sie wird aus Einstellungen gesendet, die DENIS
  im Speicher hält, hat 10 Sekunden und wird nicht wiederholt. Sie ignoriert die Mindestbewertung eines Kanals, seine Richtlinie und den Wartungsmodus. Eine Änderung der
  Kanäle zählt dafür innerhalb einer Minute. Vom Verlust bis zum Ende dauert es weniger als zwei Minuten, weniger als drei, wenn die
  Festplatte hängt. Ein Dienstverwalter, der DENIS neu startet, erhält `storage_not_mounted`, bis die Festplatte zurück ist.
  Es gibt keinen Audit-Eintrag, weil das Audit-Protokoll auf dieser Festplatte liegt. Ein Agent (`denis agent`) stoppt genauso ohne eigene Nachricht;
  sein Master meldet, dass er verstummt ist.
* **Die Festplatte wurde schreibgeschützt, während DENIS läuft.** DENIS läuft weiter, kann aber nichts speichern; die Zustandsseite sagt das (`storage_read_only`).
* **Rückkehr zu einer Version vor 4.10.0.** Verschieben Sie die Daten zuerst nach Hause. Die ältere Version kann `storage.json` nicht lesen; sie hält an
  der Textdatei an.
* **PostgreSQL.** Die Datenbank liegt auf ihrem Server, die Daten können also nicht wegverschoben werden (`storage_database_external`). Daten, die vor
  dem Wechsel zu PostgreSQL verschoben wurden, können zurückverschoben werden; geben Sie `--database-url` an und stoppen Sie jeden Knoten, der den Ordner verwendet.
* **Nicht verschoben:** eine Datenbank, die nicht im Datenordner selbst liegt (`storage_database_elsewhere`), die von einer Wiederherstellung aufbewahrten Dateien
  (`*.before-restore-*`) und alles, was DENIS nicht erstellt hat. Verweise im Datenordner werden abgelehnt (`storage_source_not_plain`).
  Nach einem Verschieben von einer anderen Festplatte liegen solche Dateien im Ordner der alten Kopie und werden mit ihr gelöscht.

### Speicher in der Konsole: Einstellungen, Daten, Speicher und Datenträger

Ein Administrator der gesamten Installation, an ihrer Hauptkonsole angemeldet (nicht mit einem API-Token, nicht über einen MSP, nicht an der Konsole eines
Mandanten), sieht die Karte **Speicher und Datenträger** unter Einstellungen, Daten (Adresse `#settings/storage`; die Suche in den Einstellungen
findet sie). Sie zeigt für Daten und Backups, wo sie sind, die Festplatte (Dateisystem, freier Platz), die von DENIS verwendete Größe,
Probleme, ein verlangtes Verschieben, wie das letzte endete, die alten Kopien, die früheren Speicherorte der Backups und die
anderen Festplatten des Computers. Eine Größe oder Anzahl, die DENIS nicht lesen kann, wird als *unbekannt* gezeigt, nie als keine.

* **Prüfen** (in jedem Dialog) führt dieselben Prüfungen wie eine Änderung aus und ändert nichts.
* **Daten auf einen anderen Datenträger verschieben** und **Daten auf den Systemdatenträger zurückverschieben** (Experimentell) verlangen die im
  Dialog gezeigte Phrase und Ihr Passwort (ein Konto mit Single Sign-on oder nur mit Passkey braucht stattdessen eine Anmeldung der letzten 10
  Minuten). DENIS startet neu und kopiert die Daten; die Seite wartet und sagt, wie es endete. **Verschiebung abbrechen** nimmt ein noch nicht
  begonnenes zurück. **Alte Kopien entfernen** löscht sie endgültig.
* **Sicherungen auf einem anderen Datenträger speichern** und **Sicherungen wieder bei den Daten speichern** wirken sofort.
* Bereiten Sie zuerst die Festplatte vor (nächster Teil); die Karte nennt den Installationsbefehl, wenn keine brauchbare Festplatte aufgeführt ist.

Unter Einstellungen, Daten, Backups ist ein Backup von einem früheren Ort markiert, und die Liste sagt, wenn ein Ort nicht gelesen werden kann. Die
Warnungen der Zustandsseite zu den Festplatten haben eine Schaltfläche, die die Karte öffnet.

### Die Festplatte vorbereiten: `install.sh --storage` (4.10.0)

Weder DENIS noch sein Installationsprogramm formatiert, partitioniert oder hängt eine Festplatte ein. Das ist Ihr Teil, einmal:

1. Legen Sie ein Dateisystem auf die Festplatte (zum Beispiel ext4 oder xfs) und den Ordner an, an dem sie eingehängt wird: `sudo mkdir -p /mnt/disk2`.
2. Fügen Sie sie mit ihrer UUID zu `/etc/fstab` hinzu (`lsblk -f` zeigt sie), mit `nofail`, sodass der Computer auch ohne die Festplatte startet:
   `UUID=<uuid> /mnt/disk2 ext4 defaults,nofail,x-systemd.device-timeout=30s 0 2`
3. `sudo systemctl daemon-reload && sudo mount /mnt/disk2`, dann muss `findmnt /mnt/disk2` die Festplatte zeigen.
4. Mit dem [Installationsprogramm](deployment.md) von 4.10.0 oder neuer: `sudo bash install.sh --storage /mnt/disk2/denis`

Schritt 4 legt den Ordner an, gibt ihn dem Benutzer `denis` (Modus 700) und lässt mit systemd den Dienst dort über das
Drop-in `/etc/systemd/system/denis.service.d/storage.conf` schreiben. DENIS wird neu gestartet, falls es läuft. Wo DENIS 4.10.0 oder neuer installiert ist, wird nichts
heruntergeladen oder aktualisiert; ein älteres DENIS oder ein Computer ohne eines bekommt wie üblich die Installation oder Aktualisierung. Keine Daten werden verschoben:
Das Installationsprogramm gibt die Befehle des nächsten Schritts aus. `--dry-run` prüft nur. Führen Sie es für eine zweite Festplatte erneut aus; spätere Aktualisierungen behalten das Drop-in.

* **Welcher Ordner.** Der volle Pfad, auf einer eingehängten Festplatte, die nicht die Systemfestplatte ist. Nur der letzte Ordner des Pfads wird angelegt. Geben Sie
  den Einhängepunkt selbst an, bekommt DENIS darin den Ordner `denis`. Jeder Ordner darüber muss root gehören, nur für root schreibbar sein
  und anderen den Durchgang erlauben (Modus 755). Abgelehnt: ein Verweis irgendwo im Pfad, Ordner des Systems, `/home`, `/tmp` und `/run` (der
  Dienst sieht sie nicht wie Sie), Anführungszeichen, `\`, `%`, `$` und Backticks im Pfad und ein Ordner mit fremden Dateien. Ein Leerzeichen
  im Pfad ist möglich.
* **Ist die Festplatte beim Start des Computers nicht da.** Der Dienst wartet auf das Einhängen und startet dann trotzdem: Ohne die Festplatte
  der Backups läuft DENIS, und nur die Backups scheitern; ohne die Festplatte der Daten verweigert DENIS selbst, und das Protokoll sagt warum. Führen Sie
  nach dem Einhängen `sudo systemctl reset-failed denis; sudo systemctl restart denis` aus, damit der Dienst darauf schreiben darf.
* **Von Hand** (eine Installation ohne Installationsprogramm): `sudo install -d -o denis -g denis -m 700 /mnt/disk2/denis` und
  `sudo systemctl edit denis` mit `[Service]` und `ReadWritePaths=-/mnt/disk2/denis`, dann ein Neustart.
* **OpenRC (Alpine), `--no-service`:** Der Ordner genügt. **Docker:** siehe [Docker](docker.md#daten-oder-sicherungen-auf-einer-anderen-festplatte).
* **Deinstallieren.** `--uninstall` behält alles. `--uninstall --purge` löscht `/var/lib/denis` mit dem Schlüssel und **lässt und
  nennt**, was auf anderen Festplatten liegt, sowie einen eigenen Systemordner (`DENIS_DATA_DIR` in `/etc/denis/env`). Nur `--uninstall --purge --purge-storage` löscht auch dort die Ordner von DENIS (`denis-data`,
  `denis-backups` und alte Kopien, keine andere Datei). Ist eine der Festplatten nicht eingehängt oder ein Ordner gehört nicht zu dieser Installation, hält es an, bevor
  etwas entfernt wird.
* **Eine ältere Version.** Das Installationsprogramm lehnt `--version` vor 4.10.0 ab, solange die Daten auf einer anderen Festplatte liegen: Verschieben Sie sie zuerst zurück.

Wie sicher: Die Schritte des Installationsprogramms wurden mit Ersatzprogrammen für die Befehle des Systems getestet. Wie sich systemd mit einer beim Start
fehlenden oder langsamen Festplatte verhält, ist eine Vermutung, bis es auf echter Hardware geprüft ist.

### Backups auf einer anderen Festplatte (4.10.0, experimentell)

Die Backups können auf eine eigene Festplatte gehen; die Daten bleiben, wo sie sind, und DENIS läuft weiter:

```bash
denis storage backups --to /mnt/disk2/denis   # DENIS makes /mnt/disk2/denis/denis-backups (also: Settings, Data, Storage and disks)
denis storage backups --to home               # new backups go to the data's own folder again
denis storage status                          # the place in use, and the places used before
```

Es ist experimentell, weil es noch nicht auf echter Hardware mit zweiter Festplatte geprüft wurde. Für den Ordner gelten die Regeln
eines Verschiebens der Daten (eingehängt, leer, dem Benutzer gehörend, unter dem DENIS läuft, Modus 700, ein lokales Dateisystem, nicht die Systemfestplatte).
Bereiten Sie auch hier zuerst die Festplatte vor (`sudo bash install.sh --storage /mnt/disk2/denis`, der Teil oben);
ohne das darf der paketierte systemd-Dienst dort womöglich nicht schreiben: Jedes Backup scheitert, und die Zustandsseite sagt das.

* **Was dorthin geht.** Jedes ab dann erstellte Backup, von Hand oder nach Zeitplan: das eigene der Installation (SQLite oder ein
  PostgreSQL-Dump), die jedes Mandanten (`denis-backups/of-tenants/<tenant>/`) und, auf einem MSP, die von Kunden und
  Agenten hochgeladenen Backups (`denis-backups/from-agents/<agent>/`). `denis backup <file>` schreibt wie bisher in die von Ihnen genannte Datei.
* **Was bleibt.** Die Kopien vor einer Aktualisierung oder Migration (`denis-before-…`) bleiben im Ordner `backups` der Daten: Die
  Rückkehr zur früheren Version muss ohne die andere Festplatte funktionieren. Vorhandene Backups werden nicht kopiert oder gelöscht. Die Konsole
  führt sie weiterhin auf, lädt sie herunter und löscht sie. Der Zeitplan zählt und entfernt nur das am verwendeten Ort, sodass die Backups eines
  früheren Orts bleiben, bis eine Person sie löscht. Das erste geplante Backup am neuen Ort entsteht bei der nächsten Prüfung, innerhalb
  von etwa 15 Minuten. Die Grenze für hochgeladene Backups zählt nur den verwendeten Ort.
* **Die Festplatte ist nicht da oder wurde schreibgeschützt.** DENIS startet und überwacht das Netzwerk wie bisher. Es wird kein Backup erstellt, und
  **keines wird an einen anderen Ort geschrieben**; unter dem leeren Einhängeordner wird nichts angelegt. *Jetzt sichern* antwortet
  `backup_place_unavailable`, ein geplantes Backup wird als gescheitert gemeldet und alle 15 Minuten erneut versucht, ein Upload wird
  mit `503` abgelehnt, das Audit-Protokoll bekommt `backup.failed`, und die Zustandsseite warnt (`backup_place_unavailable`). Die Liste zeigt, was an den
  lesbaren Orten ist. Schließen Sie die Festplatte an oder ändern Sie den Ort; beides braucht keinen Neustart.
* **Wiederherstellen.** `denis restore <file>` nimmt jede Backup-Datei von jeder Festplatte und braucht den Backup-Ort nicht.
* **Auf derselben Festplatte wie die Daten.** Wurden die Daten auf eine andere Festplatte verschoben, meint `--to home` den Ordner `backups` der Daten auf dieser
  Festplatte. Der Befehl sagt es, wenn der gewählte Ordner auf derselben Festplatte wie verschobene Daten liegt: Ein solches Backup überlebt die Festplatte nicht.
* **Zwei Knoten (PostgreSQL).** Der Ort gehört zu einem Computer. Führen Sie den Befehl auf jedem Knoten aus.
* **Rückkehr zu einer Version vor 4.10.0.** Die ältere Version liest `storage.json` nicht: Sie schreibt Backups wieder in den eigenen Ordner der Daten und
  führt die auf der anderen Festplatte nicht auf.

## Eine Datenbank ansehen, ohne zu erfassen: `denis serve`

```bash
denis serve --db copy.db --listen 127.0.0.1:8080
```

Eine Konsole über eine vorhandene Datenbank mit **keiner Erfassung, keinem Abtasten und keiner Erkennung**: zum Prüfen eines Backups, zum
Durchsehen von Daten auf einer anderen Maschine, für Schulung und Vorführungen. Lesen und Bearbeiten des Geräteregisters funktioniert;
die laufende Erkennung nicht.

## Demodaten und ein sauberer Neustart (alle Daten löschen)

**Einstellungen → Daten → Demodaten und Zurücksetzen** (Administratoren) hat drei Schaltflächen:

* **Demodaten laden**: ein fiktives Unternehmen, damit Sie jeden Bildschirm erkunden können. Als Demo markiert; vom
  Sammler und den Detektoren ignoriert; ein Banner sagt, dass sie geladen sind. (API: `POST /api/demo`; Kommandozeile: `denis demo load`.)
* **Demodaten entfernen**: löscht nur die Demodatensätze. (`DELETE /api/demo`; `denis demo remove`.)

  Das Laden der Demo auf einer Konsole, die schon echte Daten enthält, ist sicher, und das Entfernen nimmt nur, was sie hinzugefügt hat:

* **Switches**: Die drei Demo-Switches werden nur hinzugefügt, wenn die Switch-Liste leer ist. Eine Konsole mit Switches behält ihre Liste, ihre SNMP-Communitys und ihre Topologie genau wie zuvor (sie hat dann keine Demo-Switch-Topologie). Das Entfernen nimmt genau die drei Demo-Switches und ihre Topologie heraus; ein inzwischen hinzugefügter Switch bleibt. Die Demo-Switches haben außerdem eine Woche erfundener Portwerte für die [Portgesundheit](switches.md) (seit 4.10.1); sie bleiben deaktiviert, sodass nichts gelesen wird, und es wird kein Hinweis ausgelöst. Sie werden mit den Switches entfernt.
  * **Netzwerkanmeldungen und geplante Geräte** (4.10.1): einige erfundene [RADIUS-Sitzungen](radius-accounting.md) von Demo-Computern (der Empfänger bleibt aus) und drei [geplante Geräte](asset-management.md) an den Demo-Standorten. Beides wird
    mit den Demo-Standorten entfernt.
  * **Fernzugriffswarnungen** (4.10.0 „Erkannt durch“): ein am Inhalt einer Verbindung erkanntes Werkzeug und eines nur
    an seinem Port erkanntes, was eine Vermutung ist.
  * **Verlauf der Sicherheitslage**: Die sechzig Tage Demo-Verlauf werden nur für Tage geschrieben, die noch keine Stichprobe haben; ein Tag
    mit echter Stichprobe behält sie (nur die eigenen Zeilen der Demo-Standorte kommen hinzu). Solange die Demo geladen ist, zählt die tägliche Stichprobe
    die Demogeräte nur in den Zeilen der Demo-Standorte; die Zeile „jeder Standort“ zählt die echten Geräte (auf einer Konsole
    mit nichts als der Demo zählt sie die Demo). Das Entfernen nimmt nur die Zeilen der Demo, auch die der Tage, an denen die Demo
    geladen war.
  * **Berichte und die Compliance-Übersicht**: Demogeräte, ihre Standorte und Warnungen werden weggelassen, wenn echte Geräte
    vorhanden sind. Auf einer Konsole mit nichts als der Demo zeigt ein Bericht die Demo, sagt oben „Demo data.“, und sein
    Titel endet mit „(demo data)“.
  * Die zwei Standorte der Demo werden von der Zeile „Agentenberichte“ der Zustandsseite nicht gezählt.
  * **Verkehr**: Die Demo füllt die [Verkehrsseite](traffic.md) und den Verkehrsabschnitt ihrer Geräte (etwa zweihundert
    Verbindungszeilen, die daraus entstehenden Beziehungen und nachgeschlagene Namen, über die letzten fünf Tage, für die
    Laptops, die Datei- und ERP-Server, eine Kamera, den Drucker und die Firewall). Die externen Adressen sind die
    Dokumentationsbereiche (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`), und die Namen enden auf `.example`, sodass
    nichts nachgeschlagen oder irgendwohin gesendet wird; die Zeilen werden nur in die Datenbank geschrieben, und die Detektoren sehen sie
    nie, sodass sie keine Warnung auslösen. Sie gehören zu Demogeräten, und **Demodaten entfernen** löscht genau diese Zeilen
    (die Verbindungszeilen der Demo je Gerät, die Beziehungen und Namen mit dem Gerät); Zeilen echter Geräte bleiben.

  Hält ein Entfernen auf halbem Weg an (ein Datenbankfehler), zeigt die Demo weiterhin als geladen; drücken Sie erneut **Demodaten entfernen**,
  um abzuschließen: Jeder Schritt nimmt nur, was noch da ist.
* **Alle Daten löschen**: wenn Sie mit dem Erkunden fertig sind oder von einem Test zum echten Netzwerk wechseln. Es löscht **jedes Gerät, jede Bearbeitung, Warnung, Baseline, Kommunikationsdatensätze, Trendstichproben und entfernte Standorte** sowie (seit 4.6.2) die importierten Verzeichnis-, Cloud- und Scannerzeilen, die Verbindungstests, den Verlauf zusammengeführter Geräte und den Zwischenspeicher der Adressauflösungen sowie (seit 4.10.1) die Zeilen, die Geräte an den Syslog-Empfang gesendet haben, die stündlichen Erfassungszähler und das, was für geplante Geräte gefunden wurde; es vergisst, was gelernt wurde (einschließlich der bekannten DHCP-, DHCPv6- und Router-Advertisement-Server, Sweeper, Adresspaare und der eigenen Lernuhren der Regeln) und beginnt eine **neue Lernphase**. Es behält Benutzerkonten und Anmeldemethoden (Passkeys, API-Token), Benachrichtigungskanäle, Branding, Regeleinstellungen, Zonen und Richtlinien, Bedrohungslisten, die von Ihnen eingegebenen geplanten Geräte, die Dienstprüfungen und ihre Ergebnisse, den Verlauf der Durchsetzungsaktionen, das Entscheidungsprotokoll, Agenten-Token und das **Audit-Protokoll** (das festhält, dass das Löschen stattfand und wer es tat). Sie müssen zur Bestätigung `ERASE ALL DATA` eintippen. **Es kann nicht rückgängig gemacht werden: Erstellen Sie zuerst ein Backup.** (`POST /api/data/erase` mit `{"confirm": "ERASE ALL DATA"}`; bei gestopptem DENIS `denis erase --yes`, was auch Gelerntes vergisst. Seit 4.6.1 verweigert `denis erase`, solange DENIS auf dieser Datenbank läuft, und seit 4.10.1 auch, wenn es unter `--db` gar keine Datenbank gibt, und auf einer PostgreSQL-Installation, wo es die Konsole tut.)

**Ein DENIS je Datenbank (4.6.1).** `denis run` auf SQLite und `denis agent` halten eine Sperre, solange sie laufen:
`denis-run.lock` im Datenordner und `<database>.run.lock` neben der Datenbankdatei. Ein zweites `denis run` auf demselben
Datenordner oder derselben Datenbankdatei hält sofort mit „another DENIS process is already running on this data“ an und
ändert nichts. Die Sperre ist eine Betriebssystemsperre auf einer offenen Datei, sodass sie verschwindet, wenn der Prozess auf irgendeine Weise endet (auch
durch Absturz oder Stromausfall); die Dateien bleiben und werden wiederverwendet. Auf einem Dateisystem, das nicht sperren kann (einige Netzwerkfreigaben), protokolliert DENIS
eine Warnung und startet ohne die Prüfung; die Befehle, die ein gestopptes DENIS brauchen (`denis erase`, `denis demo`,
`denis tenant remove` und von `denis secrets`: `migrate`, `downgrade-envelope`, `rotate-master` und `undo-v77`), lehnen dort ab 4.11.0
ab („cannot tell whether DENIS is running on this database“), weil nichts sagt, ob es läuft. Das ist Absicht: Stoppen Sie DENIS,
verschieben Sie den ganzen Datenordner auf einen Datenträger, der Dateisperren bietet (einen lokalen), und führen Sie den Befehl dort aus. Ein PostgreSQL-Paar nimmt keine solche Sperre (seine Knoten dürfen sich einen Ordner teilen; die
Leader-Sperre in der Datenbank entscheidet). Kann DENIS seine Stopp-Signale (SIGTERM, Strg-C) nicht einrichten, sagt das Protokoll das, und es
läuft weiter; vor 4.6.1 sah das wie ein sauberer Stopp gleich nach dem Start aus.

## Aufbewahrung

Jede Tabelle der Datenbank hat eine erklärte Regel, wie lange ihre Zeilen aufbewahrt werden (4.6.2): *Einstellungen → Daten → Datenaufbewahrung → Was wie lange aufbewahrt wird* führt sie auf, `GET /api/retention` liefert sie als `tables[]`, und die Zusammenfassung steht
unter [Bereitstellung](deployment.md#daten-backup-und-aufbewahrung). Das Audit-Protokoll, der Segmentierungsverlauf und Gerätezusammenführungen werden
für immer aufbewahrt: Nichts löscht sie bisher. Von den Verbindungstests werden die neuesten 200 behalten.

*Einstellungen → Daten → Datenaufbewahrung* (Administratoren) legt fest, wie lange Ereignisse, Warnungen und Trendstichproben
aufbewahrt werden (1 bis 1095 Tage), bevor DENIS sie selbst löscht, innerhalb der Stunde, ohne Neustart. Bis dort ein Wert gespeichert ist,
gilt die Option `--retention-days` (Standard 90). Das Geräteregister, Baselines, akzeptierte Risiken
und das Audit-Protokoll werden von der Aufbewahrung nicht berührt; gespeicherte Berichte behalten die neuesten, geplante nach der Zahl des
Zeitplans und von Hand erstellte 500, sofern ein Administrator keine andere Zahl wählt (4.6.2, *Berichte*; 50 vor 4.7.0). Dieselbe Seite legt fest, wie lange das **Entscheidungsprotokoll** aufbewahrt wird (wer
welche Warnung oder welchen Vorfall wann und warum bestätigt, gelöst oder wieder geöffnet hat): standardmäßig 1095 Tage (3 Jahre), 90 bis 3650
Tage, oder 0, um es für immer zu behalten. Es ist unabhängig von der Frist oben, sodass eine Entscheidung auch lesbar ist, nachdem ihre Warnung
gelöscht wurde. Nichts anderes entfernt Zeilen des Entscheidungsprotokolls: nicht das Löschen oder Zusammenführen eines Geräts, nicht *Alle Daten löschen*
(die Zeilen enthalten außer dem Benutzernamen und der von einer Person getippten Notiz keine personenbezogenen Daten).

Eine Warnung, die zu einem noch von niemandem gelösten Vorfall gehört, und dieser Vorfall werden bis zu ein Jahr über die
Frist hinaus aufbewahrt, sodass eine langsame Untersuchung ihre Belege nicht verliert; nach diesem Jahr gehen sie wie alles andere. Das gilt auf
SQLite und seit 4.5 auch auf PostgreSQL (vorher löschte PostgreSQL sie zur Frist). Jedes stündliche Aufräumen ist ein eigener
Schritt: Ein gescheiterter (zum Beispiel ein Zeitlimit einer Anweisung beim ersten großen Aufräumen auf PostgreSQL) wird als
„pruning ... failed“ ins Protokoll geschrieben, und die anderen laufen weiter; er wird in der nächsten Stunde erneut versucht. Auf PostgreSQL laufen die Löschungen in Blöcken
von 2.000 Zeilen, wie auf SQLite.

Das Verzeichnis der empfangenen Agentenberichte (4.5.4) behält seine eigenen 7 Tage, was auch immer die Frist oben ist; je Standort höchstens
2.000 Zeilen vollständig angewendeter Berichte und höchstens 20.000 der anderen (seit 4.6.0: die angewendeten Zeilen
verdrängen die Lücken nicht mehr) ([Lücken in dem, was ein entfernter Standort berichtet hat](#lücken-in-dem-was-ein-entfernter-standort-berichtet-hat)).

Der Verlauf des Port-Zustands der Switches (4.6.0: die Verkehrs- und Fehlerstichproben jedes Ports und der Vermerk jeder
Ablesung eines Switches) hat eine eigene Frist: standardmäßig 8 Tage, 1 bis 30, stündlich blockweise aufgeräumt. Er wird
unter *Datenaufbewahrung* in der Konsole oder über `port_history_days` von `PUT /api/retention` gesetzt. Ein von Hand gespeicherter Wert außerhalb von 1 bis 30 gilt als 8. Eine Einstellungszeile, die nicht
gelesen werden kann, räumt in dieser Stunde nichts auf. Die offenen Zustände (eine beobachtete Verbindung, die unten ist) werden nie nach Alter aufgeräumt. Bei 50
Switches mit 48 Ports, alle 5 Minuten gelesen, sind 8 Tage etwa 200 bis 400 MB (Vermutung, noch nicht gemessen); siehe
[Switches](switches.md#verlauf-und-seine-größe).

### Platz für Verbindungsdatensätze

*Einstellungen → Daten → Speicherplatz für Verbindungsaufzeichnungen* (4.9.0, Administratoren der gesamten Installation) begrenzt den Festplattenplatz,
den die Verbindungsdatensätze belegen dürfen: die [Verbindungszeilen](#verbindungszeilen) (`connection_lines`, 4.9.0), die Beziehungen
(`edges`) und die nachgeschlagenen Namen (`dns_names`), die die Seite [Verkehr](traffic.md) und das Fenster jedes Geräts zeigen. Wenn
sie mehr als die Grenze belegen, löscht DENIS zuerst die ältesten Datensätze, bis sie weniger als 90 % davon belegen: **die ältesten
Verbindungszeilen zuerst** (nach ihrem Beginn), und Beziehungen und Namen (nach dem letzten Sehen) erst, wenn keine Zeile mehr
übrig ist, die gelöscht werden darf, sodass „dieses Gerät hat mit dieser Adresse gesprochen“ auch beantwortbar bleibt, nachdem die Zeilen weg sind. Die Aufbewahrungsfrist oben gilt
weiterhin: Welche Grenze zuerst erreicht wird, löscht. Nicht erfasst: die industriellen Gespräche (mit ihrem Gerät aufbewahrt),
die Baselines, die Warnungen.

* **Der Wert.** 1 bis 2.000 GB (1 GB = 10^9 Bytes). Standard ist der kleinere von 10 GB und 10 % der Festplatte, auf der die
  Datenbank liegt (10 GB auf PostgreSQL, dessen Festplatte DENIS nicht sehen kann). Ein Speichern, das die Grenze **erhöht** (oder das erste
  Speichern), wird abgelehnt (`record_space_above_free`), wenn die Grenze über 85 % dessen liegt, was die Datensätze jetzt belegen plus den freien
  Platz dieser Festplatte, sodass die Datensätze nie den letzten Platz belegen; auf PostgreSQL wird nur der Bereich geprüft. Ein Speichern,
  das die gespeicherte Grenze beibehält oder senkt, wird nicht gegen die Festplatte geprüft, sodass auf einer vollen Festplatte der Schalter *Jede
  Verbindung aufzeichnen* weiterhin ausgeschaltet und die Grenze gesenkt werden kann.
* **Eine von einer Version ohne die Einstellung aktualisierte Installation warnt nur.** Der erste Durchlauf nach der Aktualisierung schreibt den
  Standard mit dem Modus `warn`, wenn die Datenbank bereits einen Datensatz oder eine Warnung enthält, die älter als ein Tag ist: Die Zustandsseite zeigt einen Hinweis
  und ab 90 % der Grenze eine Warnung, und es wird nichts wegen des Platzes gelöscht, bis ein Administrator die
  Einstellung mit der Schaltfläche *Älteste löschen, wenn voll* bestätigt; *Speichern* behält den Modus, den die Karte zeigt, und bestätigt
  das Löschen nicht. Eine neue Installation beginnt mit `delete`.
* **Wann es läuft.** Stündlich nach dem Aufräumen nach Zeit, und früher, wenn der Kanten-Schreibvorgang seit dem letzten
  Durchlauf 100.000 Zeilen oder 1.000.000 Verbindungszeilen geschrieben hat, im selben Hintergrundauftrag wie das stündliche Aufräumen (nie auf
  dem Erfassungsweg). Es löscht in Blöcken von höchstens 2.000 Zeilen, jeder Block eine kurze Transaktion mit 15 ms Pause
  danach, höchstens 2.500 Blöcke Zeilen und 200 Blöcke Beziehungen und Namen je Durchlauf; der Rest wartet auf den
  nächsten. Die Zeilen eines gelöschten Geräts werden vom Durchlauf in denselben Blöcken gelöscht, nicht beim Löschen des Geräts selbst
  (es können Millionen sein). Die Zeilen eines Geräts, das in ein anderes **zusammengeführt** wurde (zwei Datensätze eines Geräts), werden
  vom selben Durchlauf in denselben Blöcken dem Gerät zugeordnet, in das es aufgegangen ist, statt gelöscht zu werden. Ein Neustart mittendrin verliert nichts: Ein Block wird ganz oder gar nicht gelöscht, und der nächste
  Durchlauf beginnt wieder bei den ältesten.
* **Nie wegen des Platzes gelöscht:** die Beziehung zwischen einem Gerät und der Gegenstelle einer nicht
  bestätigten Warnung oder einer Warnung eines von niemandem gelösten Vorfalls, und die nachgeschlagenen Namen dieses Geräts für diese
  Adresse. Eine Verbindungszeile dieses Geräts und dieser Gegenstelle wird nur behalten, wenn sie innerhalb von 7 Tagen vor bis 1 Tag
  nach einer solchen Warnung begann (sonst würde ein gesprächiges Paar mit einer nie bestätigten Warnung Millionen Zeilen behalten, und die
  Grenze würde nichts mehr bedeuten); die Zustandsseite warnt (`record_space_protected`), wenn die behaltenen Zeilen mehr als 20 % der
  Grenze belegen. Liegen die behaltenen Zeilen allein über dem Ziel des Durchlaufs (90 % der Grenze), könnte das Löschen von Beziehungen und Namen
  die Datensätze nicht unter die Grenze bringen, deshalb löscht der Durchlauf keine davon dafür: Die Datensätze bleiben über der Grenze,
  bis Warnungen bestätigt, Vorfälle gelöst oder die Zeilen durch die Zeitaufbewahrung entfernt werden. Die Zeitaufbewahrung
  entfernt sie alle, wenn ihre Frist endet.
* **Die Festplatte.** Der Durchlauf prüft jedes Mal den freien Platz der Festplatte der Datenbank. Füllt ein anderes Programm diese Festplatte,
  schrumpft der Platz, den die Datensätze belegen dürfen (85 % dessen, was sie belegen, plus das Freie), und im Modus `delete` gehen die
  ältesten früher; die Zustandsseite sagt das (`record_space_disk`). Auf SQLite zählen die Bytes in der Datenbankdatei, die
  nichts enthalten (ihre freien Seiten und der ungenutzte Teil der Seiten der Datensätze), ebenfalls als frei: Ein Löschen lässt sie dort für
  neue Datensätze, während der freie Platz der Festplatte gleich bleibt, sodass ein Durchlauf, der einmal gelöscht hat, nicht erneut löscht, wenn
  nichts Neues geschrieben wurde. Im Modus `warn` wird nichts gelöscht, und die Zustandsseite warnt.
* **Die Uhr.** Wenn die Uhr dieses Computers zurückging, sähen die seither geschriebenen Datensätze am ältesten aus. DENIS erkennt das an den Datensätzen: Tragen mehr als 20 einer Art (Beziehungen, nachgeschlagene Namen, Verbindungszeilen) und mehr als einer von 20 davon eine Zeit mehr als 10 Minuten nach der Uhr, wird nichts wegen des Platzes gelöscht, bis die Uhr aufgeholt hat, und die Zustandsseite sagt das (`record_space_clock`). Weniger solche Datensätze (einmal mit falscher Uhr geschrieben) halten den Durchlauf nicht an: Sie bleiben, und die ältesten der übrigen werden gelöscht. Eine Beziehung oder ein Name, den ein Agent mit vorgehender Uhr meldet, wird mit der Zeit dieses Computers gespeichert.
* **Wie gemessen wird.** Auf SQLite die Seiten der Beziehungen und Namen und ihrer Indizes (SQLites Tabelle `dbstat`),
  über eine eigene Verbindung gelesen, sodass die Schreibvorgänge der Erfassung nicht warten, während jede Seite durchgegangen wird. Die
  Verbindungszeilen werden genauso gemessen, solange sie unter etwa 256 MB liegen; darüber werden sie **geschätzt** (die
  bei der letzten genauen Messung gezählten Zeilen plus die seither geschriebenen minus die vom Durchlauf seither gelöschten, mal die
  Bytes, die eine Zeile damals brauchte; die genaue Messung wird einmal am Tag wiederholt), und die Ablesung sagt das. Ein Durchlauf löscht nie
  auf eine Schätzung hin: Liegt die Schätzung über der Grenze, werden die Zeilen zuerst genau gemessen, und nur dieser Wert
  entscheidet, was gelöscht wird. Gelöschte Datensätze geben Seiten
  in der Datenbank frei, die neue Datensätze wiederverwenden; die Datei schrumpft nicht (ein `VACUUM` bei gestopptem DENIS gibt den Platz an
  die Festplatte zurück). Auf PostgreSQL `pg_total_relation_size` der drei Tabellen im Schema des Mandanten, Indizes eingeschlossen;
  gelöschte Zeilen zählen, bis Autovacuum gelaufen ist, was das 90-%-Ziel berücksichtigt.
* **Die Zustandsseite** zeigt die Zeile *Speicherplatz für Verbindungsaufzeichnungen* unter *Hintergrundarbeit* (belegt von der Grenze, ältester Datensatz,
  letzte Löschung wegen des Platzes) und die Hinweise oben. `GET /api/retention/connection-records` liefert dieselben
  Werte; `PUT` setzt den Wert ([API](api.md)). Mit den Grenzen je Gerät für Beziehungen und Namen (512 Beziehungen und
  1.024 Namen je Gerät) wird der Standard durch sie selten erreicht; die Verbindungszeilen füllen ihn.

### Verbindungszeilen

Seit 4.9.0 zeichnet DENIS eine **Verbindungszeile** auf: eine gespeicherte Zeile je Aktivitätsphase eines Geräts mit einem entfernten Dienst
(Gerät, Gegenstelle, Transport, Dienstport, Beginn, Dauer, Bytes und Pakete, das aus dem Inhalt gelesene Protokoll).
Eine Phase endet nach 60 Sekunden Stille ihres Dienstes und wird nach einer Stunde getrennt (die nächste Zeile sagt, dass sie sie fortsetzt). Die
Zeilen entstehen aus den Zehn-Sekunden-Verkehrsfenstern, die die Analyse bereits hat, nach der Erfassung. Das eine, was die Erfassung
dafür hinzufügt, ist ein Vermerk des **Quellports**: beim ersten Paket jedes Geräts, jeder Gegenstelle, jedes Transports und Dienstports in einem Fenster der Port auf der Seite des Clients (der eigene Port des Geräts, wenn es die Verbindung geöffnet hat, der der Gegenstelle,
wenn diese es tat). Eine Zeile nimmt den Quellport ihres ersten Pakets und trägt den Hinweis *weitere Quellports
möglich*, weil die späteren Pakete nicht verglichen werden (dokumentiert). Der Vermerk wird nur gemacht, solange Zeilen aufgezeichnet werden,
kostet für die anderen Pakete nichts und ändert nichts an dem, was die Erfassung sonst aufzeichnet. Vor diesem Vermerk geschriebene Zeilen,
Zeilen des Verkehrs zwischen zwei Geräten und Zeilen von Agenten haben keinen Quellport. Die Richtung einer Zeile ist
nur bei Verkehr zwischen zwei Geräten bekannt (bestätigt, wenn der Handshake gesehen wurde). Die Seite [Verkehr](traffic.md) führt sie auf (*Verbindungen*).

* **Nur solange die Platzeinstellung die ältesten löscht.** Zeilen werden nur aufgezeichnet, solange *Platz für Verbindungsdatensätze*
  im Modus `delete` ist und sein Schalter *Jede Verbindung aufzeichnen* an ist (Standard). Eine von einer Version ohne die Einstellung
  aktualisierte Installation, die nur warnt, zeichnet **keine** Zeilen auf, bis ein Administrator die Einstellung bestätigt, sodass
  sie ihre Festplatte nicht füllen kann; die Zustandsseite sagt das (`connection_lines_not_confirmed`).
* **Erfassung und Warnungen warten nie auf sie.** Die Analyse übergibt die Datensätze jedes Fensters an eine Warteschlange von höchstens
  131.072 Elementen und macht weiter; ein Schreiber im Hintergrund schreibt sie alle 2 Sekunden in kurzen Transaktionen (500 Zeilen je
  Transaktion). Ist die Warteschlange voll, geht ihr **ältestes** Element, sodass die Liste immer bis zur Gegenwart reicht und die Lücke
  ein Stück der Vergangenheit ist. Pro Sekunde werden höchstens *n* neue Zeilen genommen (`lines_per_second`, standardmäßig 2.000, 100 bis
  50.000); was darüber liegt, wird als verloren gezählt. Eine 30 Sekunden nach ihrem Beginn noch offene Zeile wird offen geschrieben und
  einmal beim Ende aktualisiert. Wenn DENIS stoppt, wird geschrieben, was noch in der Warteschlange ist, und eine offene Zeile wird offen geschrieben
  und bleibt offen (ihr Ende wurde nicht gesehen); dieses letzte Schreiben hat 3 Sekunden, und was es bis dahin nicht schreiben konnte, wird als
  verloren gezählt (`shutdown`).
* **Jeder Verlust wird mit Grund und Zeit gezählt:** `queue_full`, `rate`, `write_failed` (eine gescheiterte Transaktion wird nicht wiederholt), `device_unknown` (ein noch nicht gespeichertes Gerät, das auch keine Beziehung bekommt), `window_dropped` (ein von der Analyse nie beurteiltes Verkehrsfenster), `shutdown` (DENIS stoppte, bevor das letzte Schreiben endete), `paused` (Datensätze, die während der Pause des Schreibers eintrafen). Sie werden je Minute und Grund aufbewahrt (`connection_line_loss`), sodass die Antwort der Verkehrsseite sagt, wo Datensätze fehlen (`lost`). Ein Verlust wird vom nächsten Lauf des Schreibers (innerhalb von etwa 2 Sekunden) geschrieben, auch wenn kein Datensatz folgt. Nach drei gescheiterten Schreiberläufen in Folge pausiert die Aufzeichnung fünf Minuten (`connection_lines_paused`), und das tut sie auch, bevor sie schreibt, solange die Festplatte einer SQLite-Datenbank weniger als 1 GiB frei hat; die Datensätze dieser Minuten werden als `paused` verloren gezählt.
* **Was die Zähler zählen.** `offered` zählt die an die Warteschlange übergebenen **Fensterdatensätze** (einen je Gerät, Dienst
  und Zehn-Sekunden-Fenster; keine Zeilen und nicht die Fensterende-Markierungen, die die Warteschlange auch trägt). Jeder beginnt entweder eine
  Zeile (`started`, was auch die Zeile zählt, die eine nach einer Stunde getrennte Zeile fortsetzt), wird in eine schon offene Zeile
  gefaltet (`merged`), liegt über der Rate (`rate`), fällt aus einer vollen Warteschlange (`queue_full`) oder wartet noch in der Warteschlange,
  sodass `offered = started + merged + rate + queue_full + queued`. `written` zählt eingefügte Zeilen (eine über
  mehrere Fenster offene Zeile ist eine Zeile); `device_unknown` und `window_dropped` sind Datensätze, die die Warteschlange nie erreichten.
* **Die Zustandsseite** zeigt die Zeile *Verbindungszeilen* (geschrieben, Warteschlange, offene Zeilen, in der letzten Stunde und seit dem Start nach
  Grund verloren, letzter Verlust) und die Warnung `connection_lines_lost`, wenn in der letzten Stunde Datensätze verloren gingen;
  `/metrics` hat `denis_connection_lines_offered_total` (Fensterdatensätze, wie `offered`),
  `denis_connection_lines_started_total`, `denis_connection_lines_merged_total`, `denis_connection_lines_written_total`,
  `denis_connection_lines_lost_total{reason}` und `denis_connection_lines_queue_items`.
* **Größe und Backups.** Eine Zeile braucht auf SQLite etwa 100 Bytes mit ihren zwei Indizes (an synthetischen Zeilen gemessen): 1.000
  neue Verbindungen pro Sekunde sind etwa 0,36 GB pro Stunde. Die Zeilen sind in der Hauptdatenbank, aber **nicht in ihren Backups**
  ([Backup und Wiederherstellung](#backup-und-wiederherstellung)): Eine Wiederherstellung beginnt sie leer. Sie werden für die allgemeine Aufbewahrungsfrist behalten und durch die Platzgrenze früher gelöscht,
  vor Beziehungen und Namen.
* **Wer sie liest.** Dieselben Personen wie die Verkehrsseite; nie ein API-Token. Die Zeilen eines Geräts werden nach dem
  Gerät gelöscht (durch den Platz-Durchlauf). Um die Aufzeichnung zu stoppen, schalten Sie *Jede Verbindung aufzeichnen* aus (`PUT
  /api/retention/connection-records` mit `"lines": false`); das Aufgezeichnete bleibt, bis die Aufbewahrung oder die Platzgrenze es entfernt.
* **Die Karte in den Einstellungen.** *Einstellungen → Daten → Verbindungszeilen* (ein Administrator der gesamten Installation) hat den Schalter *Jede Verbindung aufzeichnen*, das Feld *Höchstens so viele neue Datensätze pro Sekunde* (100 bis 50.000) und ein **Speichern**. Darüber sagt sie in Worten, was DENIS gerade tut: *Zeichnet auf*, *Pausiert* (nach wiederholten Schreibfehlern oder solange die Festplatte fast voll ist, für fünf Minuten) oder *Aus* mit dem Grund (ausgeschaltet, die Platzeinstellung warnt nur und ist noch nicht bestätigt, oder noch nicht entschieden). Darunter stehen die Zähler der Zustandsseite (geschrieben, begonnen, in eine offene Zeile gefaltet, wartend, angeboten, offen, seit dem Start nach Grund und in der letzten Stunde verloren). Speichern sendet die Platzgrenze und den Modus, wie sie gespeichert sind, und ändert keinen davon, mit der Revision der gelesenen Einstellung: Hat ein anderer Administrator die Einstellung dazwischen gespeichert, wird das Speichern abgelehnt (`record_space_changed`) und nichts überschrieben; lesen Sie die Karte erneut und speichern Sie noch einmal. Eine Obergrenze, die keine ganze Zahl von 100 bis 50.000 ist (leer, eine Dezimalzahl), wird am Feld angezeigt, und nichts wird gesendet. Zwei Speichervorgänge lassen die Aufzeichnung nie in einem anderen als dem gespeicherten Zustand: Ein Speichern und das folgende Umschalten der Aufzeichnung sind ein Schritt je Mandant. Sie kann nicht verwendet werden, bevor die Platzeinstellung entschieden ist. Die Karte sagt auch, dass die Zeilen in der Hauptdatenbank sind, auf den Platz für Verbindungsdatensätze zählen und nicht in den Backups sind.
* **Alle auf einmal löschen.** *Einstellungen → Daten → Verbindungszeilen → Alle Verbindungszeilen löschen* (ein
  Administrator der gesamten Installation; nie ein API-Token, nie über den MSP-Kanal) löscht nach einer Bestätigung jede bis dahin geschriebene Zeile
  und den bis dahin gezählten Verlustvermerk, **einschließlich der für Warnungen und Vorfälle behaltenen Zeilen**
  (es ist ein ausdrückliches Löschen, nicht die Platzgrenze). Die [bereits mit Warnungen aufbewahrten Datensätze](alerting.md#die-verbindungen-hinter-einer-warnung)
  bleiben (4.10.0). Es kann nicht rückgängig gemacht werden. Es läuft im Hintergrund in Blöcken von 2.000
  mit 15 ms Pause, sodass Aufzeichnung und Erfassung weiterlaufen; wenn es geendet hat, wird es als
  `connection_lines.delete_all` mit der Zeilenzahl auditiert, und die Zustandsseite zeigt den Platz wieder (die Anfrage selbst wird
  sofort auditiert, `connection_lines.delete_all.started`, sodass ein Anhalten vor dem Ende sie festhält). Beziehungen und nachgeschlagene Namen
  bleiben. Seine Grenze ist fest, wenn es beginnt: Der Verlustvermerk wird sofort geleert, in derselben Transaktion, die
  die neueste Zeile vermerkt, sodass während des Laufs geschriebene Zeilen und verlorene Datensätze bleiben (auch eine zu einer schon vorhandenen Minute hinzugefügte
  Zahl). Eine vor Beginn des Löschens abgebrochene Anfrage (der Browser ging weg) blockiert die
  nächste nicht.

Vier weitere Fristen gehören zu den Zustandsfunktionen von 4.6.0. Jede ist ein Schlüssel der gespeicherten Aufbewahrungseinstellung, hat eigene
Grenzen und einen Standard und wird für sich gelesen: Ein Wert außerhalb des Bereichs gilt als Standard dieses Schlüssels und lässt nie einen
anderen zurückfallen. Die Standards sind eine Vermutung, nicht gemessen. Eine Einstellungszeile, die nicht gelesen werden kann, räumt in diesem
Zyklus nichts auf. **Alle fünf lassen sich unter *Datenaufbewahrung* in der Konsole und über `PUT /api/retention` (Administratoren) setzen; ein Speichern behält die nicht angegebenen Schlüssel.**

| Schlüssel | Was er behält | Bereich | Standard |
|---|---|---|---|
| `port_history_days` | rohe Verkehrs- und Fehlerstichproben der Switchports | 1 bis 30 Tage | 8 |
| `port_rollup_days` | die Stundenwerte von Ports und Switches (lange Historie, bis zu ein Jahr) | 30 bis 400 Tage | 90 |
| `check_history_days` | die rohen Läufe der [Dienstprüfungen](service-checks.md) | 1 bis 30 Tage | 8 |
| `check_rollup_days` | die Stundenwerte der Dienstprüfungen | 30 bis 800 Tage | 400 |
| `config_history_days` | die Ereignisse der [Konfigurationsänderungen](config-changes.md) | 30 bis 1.825 Tage | 400 |

Rohe Portstichproben werden nur für Stunden gelöscht, die schon zusammengefasst sind (siehe [Switches](switches.md#verlauf-und-seine-größe)).
Die stündlichen Porttabellen sind auf 5.000.000 Zeilen und die Konfigurationsereignisse auf 100.000 Zeilen begrenzt, die ältesten gehen
zuerst.

Ohne Zeitgrenze aufbewahrt (dokumentiert, von keiner Frist aufgeräumt): das Audit-Protokoll, der Vermerk zusammengeführter Geräte (er ordnet der alten ID eines zusammengeführten Geräts die neue zu), der Verlauf der
Segmentierungsänderungen sowie widerrufene API-Token, Agenten-Token und Push-Abonnements. Sie wachsen mit dem, was Menschen tun, nicht
mit dem Verkehr. Von den Ergebnissen von Hand ausgeführter Verbindungstests werden die neuesten 200 behalten, die ältesten gehen zuerst.

## Das MCP-Aufrufprotokoll (4.8.0, experimentell)

Sind KI-Assistenten (MCP) eingeschaltet, ist jeder Werkzeugaufruf eine Zeile in `<data directory>/tenants/<customer id>/mcp-calls/calls-<day>-<start>-<random>.jsonl` (`default` für eine Installation ohne Kunden; Ordnermodus 700, Dateimodus 600). Eine neue Datei beginnt bei jedem Start von DENIS, beim UTC-Tageswechsel und bei 8 MiB. Dateien werden gelöscht, wenn sie älter als die Aufbewahrung auf der Karte sind (standardmäßig 90 Tage, 7 bis 730), und, älteste zuerst, wenn der Ordner des Kunden 256 MiB überschreitet; jede Löschung ist eine Audit-Zeile `mcp.log_pruned`. Ein gewöhnliches Stoppen von DENIS schließt die offene Datei mit einer Audit-Zeile `mcp.log_closed`; eine Datei, die ein abgestürzter Prozess offen ließ, wird beim nächsten Start geprüft und geschlossen (`unclean: true`, wenn ihre letzte Zeile abgeschnitten war).

**Die Aufrufdateien sind nicht in einem Datenbank-Backup**, und eine Wiederherstellung bringt sie nicht zurück. Nehmen Sie den Ordner in Ihr Dateibackup auf, wenn Sie sie behalten wollen. Kann der Ordner nicht beschrieben werden (kein Platz, falscher Eigentümer oder Modus, ein Verweis an seiner Stelle),
werden Werkzeugaufrufe mit `mcp_log_unavailable` abgelehnt, und die Zustandsseite sagt das; sonst ist in DENIS nichts betroffen. Einzelheiten:
[KI-Assistenten (MCP)](mcp.md#das-protokoll-jedes-aufrufs).

## Der RADIUS-Accounting-Empfänger (4.6.0, experimentell)

Der einzige eingehende UDP-Port von DENIS; standardmäßig aus. Was er annimmt und warum es sicher ist, ihn aus zu lassen, steht unter
[Sicherheit](security.md#der-radius-accounting-empfänger-460-experimentell). Wie man ihn auf DENIS und auf den Geräten einrichtet, steht unter
[RADIUS-Accounting](radius-accounting.md).

* **Einschalten.** Ein Administrator listet die Quellen (je eine IP-Adresse und ein gemeinsames Geheimnis von mindestens 16
  Zeichen, höchstens 64 Quellen), wählt die Lausch-Adresse (zum Beispiel die Adresse dieser Maschine und Port
  1813) und schaltet den Empfänger ein; das verlangt erneut das Passwort und wird auditiert. Sofort (deutlich unter einer Sekunde) sagt das
  Dienstprotokoll `RADIUS accounting: receiving on udp <address> from <n> source(s)`. Richten Sie dann das Gerät auf
  diese Adresse als zusätzlichen Accounting-Server. Ihre Firewall muss UDP von den gelisteten Quellen zu diesem Port durchlassen.
* **Wenn er die Adresse nicht öffnen kann** (belegt, keine Adresse dieser Maschine, `0.0.0.0` ohne die ausdrückliche Wahl),
  sagt das Protokoll einmal `RADIUS accounting: cannot listen on udp ...` mit dem Grund; DENIS läuft weiter und versucht es alle
  paar Sekunden erneut.
* **Das Ändern einer Quelle oder eines Geheimnisses** wirkt sofort (deutlich unter einer Sekunde): Der Empfänger stellt den Empfang ein, speichert
  und beantwortet die schon empfangenen Datensätze (höchstens zwei Sekunden lang) und öffnet seinen Port wieder mit der neuen
  Liste. Während dieses Neustarts gesendete Datensätze sendet das Gerät erneut.
* **Das Abschalten** braucht kein Passwort; der Port wird sofort (deutlich unter einer Sekunde) geschlossen, nachdem die schon
  empfangenen Datensätze gespeichert und beantwortet sind. Schon aufgezeichnete Sitzungen bleiben,
  veralten, wenn nichts gehört wird, und enden nach sieben Tagen Stille von selbst.
* **Aufbewahrung.** Beendete Sitzungen werden `history_days` (standardmäßig 30, 1 bis 365) aus den eigenen Einstellungen des Empfängers aufbewahrt,
  und über 200.000 Zeilen gehen die ältesten beendeten zuerst; offene Sitzungen werden nie aufgeräumt. Der stündliche Aufbewahrungsdurchlauf tut
  das (höchstens 10.000 Zeilen je Durchlauf); eine Einstellungszeile, die nicht gelesen werden kann, löscht in dieser Stunde nichts.
* **Nach einer Wiederherstellung** sind die gemeinsamen Geheimnisse nicht im Backup: Geben Sie jedes erneut ein, sonst werden die Datensätze dieser Quelle nicht
  gelesen (sie werden verworfen und gezählt).
* **Hochverfügbarkeit:** Nur der führende Knoten führt Aufträge aus, deshalb lauscht nur er (Vermutung, dass nichts weiter nötig ist:
  Das Gerät muss an die Adresse senden, die dem Leader folgt; nicht auf einem Paar getestet).
* **4.6.0: nur die Hauptinstallation.**

## DENIS selbst überwachen (Prometheus)

`GET /metrics` liefert Zahlen und Zustand im Prometheus-Textformat: Geräte (gesamt, online, nach Typ), offene
Warnungen nach Schweregrad, Befunde nach Schweregrad, verbleibende Lernzeit, entfernte Standorte und wann jeder zuletzt berichtete,
scheiternde Exporte und Benachrichtigungskanäle, Wartungsmodus, Laufzeit. Es enthält **keine Gerätenamen, Adressen oder
Warnungstexte**. Es wird jeweils ein Abruf berechnet: Ein Abruf, der während der Berechnung eines anderen eintrifft, wartet darauf und bekommt
denselben Text.

Es braucht dieselbe Anmeldung wie die Konsole. Die Zahlen umfassen jeden Standort, deshalb bekommt sie nur, wer jeden Standort lesen
darf: Eine von einem Standort ausgeschlossene Person oder ein von ihr erstelltes Token erhält `403`. Erstellen Sie für Prometheus ein **API-Token eines Betrachters**
(*Benutzer* → API-Token) als Konto, das jeden Standort liest, und geben Sie es als Bearer-Token an:

```yaml
scrape_configs:
  - job_name: denis
    scheme: https
    authorization:
      credentials: dnt_…            # the token, ideally from a file: credentials_file
    static_configs:
      - targets: ["denis.example.com"]
```

Nützliche Warnungen: `denis_channel_failing == 1` (ein Benachrichtigungskanal ist defekt; das Label `channel` ist der Name des Kanals, und seit 4.6.2 trägt das Label `channel_id` seine ID wie in den Einstellungen), `denis_metrics_section_failed` (4.10.1: Ein Teil der Messwerte, benannt durch das Label `section`, konnte nicht gelesen werden und fehlt in diesem Abruf), `denis_export_failing == 1` (das Label `export` sagt, welcher: `openobserve` oder `siem`), `denis_site_last_report_age_seconds > 900` (ein entfernter Standort ist verstummt), `denis_alerts_unacknowledged{severity="high"} > 0`, `denis_health_warnings > 0` (die Zustandsseite hat etwas zu sagen: Sie zählt jede Warnung, die die Seite für einen Administrator aller Standorte aufführt, seit 4.6.2 einschließlich RADIUS, Dienstprüfungen, Konfigurationsüberwachung, MSP-Verbindung, lauter Regeln und Aktualisierungen; `denis_health_warnings_by_level{level="warning"}` zählt nur die, die das Zustandsabzeichen rot färben, und `{level="advisory"}` die Pflegehinweise), `denis_channels_unreadable == 1` (seit 4.6.2: Die gespeicherten Benachrichtigungskanäle können nicht gelesen werden, zum Beispiel nach einer Wiederherstellung mit einem anderen geheimen Schlüssel, sodass keine Benachrichtigung gesendet wird; der Abruf geht ohne die Messwerte der Kanäle weiter), `denis_backup_age_seconds > 172800` (seit zwei Tagen kein Backup), steigendes `denis_capture_dropped_packets` (die Erfassung kommt nicht mit). Außerdem geliefert: `denis_database_bytes`, `denis_disk_free_bytes`.

Messwerte und Zähler für die Bedingungen im nächsten Abschnitt: `denis_capture_parser_panics`, `denis_panics_caught_total{stage="capture_parse|capture_thread|flow_detection|new_asset_detection|detector_tick|agent_ingest"}` (jede Panik, die DENIS abgefangen und überstanden hat; alles über 0 ist ein zu meldender Fehler; Zähler des ganzen Prozesses wie dieser führen ihre Werte nur auf der eigenen Konsole der Installation; die Konsole eines Mandanten führt sie ohne Wert), `denis_signal_buffer_saturated`, `denis_clock_skewed_agents`, `denis_snmp_incomplete_switches`, `denis_notifications_dropped` und für die industriellen Layer-2-Decoder `denis_ot_sv_sampled_out_total` (durch die Ein-pro-Sekunde-Stichprobe übersprungene Sampled-Values-Frames) und `denis_ot_l2_appid_refused_total` (abgelehnte Steuerblöcke, weil ein Gerät schon die höchste Zahl hält), sowie für IP-Fragmente industriellen Verkehrs `denis_ot_fragments_reassembled_total`, `denis_ot_fragments_dropped_total{reason="timeout|limit|overlap|oversize|tiny|malformed|truncated"}`, `denis_ot_fragments_duplicate_total` und `denis_ot_checksum_mismatch_total{reassembled="false|true"}` (industrielle Nachrichten mit falscher TCP-/UDP-Prüfsumme, trotzdem dekodiert; siehe die Grenzen im OT-Leitfaden). Seit 4.6.2 außerdem `denis_industrial_decoding` (`1`, solange die eigene Erfassung dieser Konsole die Industrieprotokolle dekodiert, `0`, solange das ausgeschaltet ist), `denis_new_asset_queue_depth` (Geräteschreibvorgänge, die auf die Erkennung neuer Geräte warten; jenseits seiner Obergrenze behalten die neueren nur ihre neuen Geräte) mit `denis_new_asset_queue_trimmed_total` (Schreibvorgänge, deren andere Signale verworfen wurden, weil die Erkennung neuer Geräte zu weit zurücklag). Seit 4.7.0 ist die Warteschlange auch nach Größe begrenzt: `denis_new_asset_queue_bytes` (die geschätzten Bytes der wartenden Schreibvorgänge; jenseits von geschätzt 64 MiB behalten die neueren nur ihre neuen Geräte, wie jenseits von 512 Schreibvorgängen; der Wert ist eine Schätzung, keine harte Grenze des Speichers der Warteschlange), `denis_new_asset_queue_trimmed_by_bytes_total` (von den gekürzten die nach Größe gekürzten) und `denis_new_asset_queue_dropped_total{kind="signals|signals_v6|identity"}` (die von den gekürzten verworfenen Datensätze). Außerdem `denis_topology_ambiguous_mac_total` (eine an einem an keinen Standort gebundenen Switch gesehene Hardwareadresse, die Geräte von zwei oder mehr Standorten teilen: Es wurde nichts daran angehängt).

Für die von DENIS gelesenen Switches (4.6.0, Port-Zustand): `denis_switch_read_fail_streak{switch="<id>"}`, aufeinanderfolgende
gescheiterte Versuche, einen Switch von diesem Server zu lesen (es sagt, dass dieser Server keine Antwort bekam, nicht, dass der Switch unten ist; eine Stichprobe je
Switch der Liste), und `denis_switch_read_lag_seconds{switch="<id>"}`, wie spät die neueste geplante Ablesung eines
Switches nach ihrem Fälligkeitszeitpunkt begann (keine Stichprobe für einen Switch ohne geplante Ablesung). Das Label ist die ID des Switches,
nie seine Adresse oder Community. Nützliche Warnungen: `denis_switch_read_fail_streak >= 3` (der Punkt, an dem „nicht lesbar“
öffnet), `denis_switch_read_lag_seconds > 600` (beim Standardintervall von 5 Minuten: mehr als zwei Intervalle zu spät, wie
die Warnung der Zustandsseite). Siehe [Switches lesen](#switches-lesen-port-zustand-460).

Für Dienstprüfungen (4.6.0): `denis_checks_runs_total{outcome}` (Läufe seit dem Start nach Ergebnis: `ok`, `slow`, `wrong_answer`,
`warning`, `no_answer`, `not_run`), `denis_checks_state{state}` (wie viele Prüfungen in jedem der vier Zustände sind, keine
Stichprobe je Prüfung), `denis_checks_skipped_total` (Läufe, die warteten, weil zu viele liefen) und
`denis_checks_last_pass_seconds` (Sekunden, seit der Auftrag zuletzt einen Durchlauf beendete; keine Stichprobe vor dem ersten; ein stetig
wachsender Wert heißt, der Auftrag ist stehengeblieben). Für Konfigurationsänderungen: `denis_config_events_total{kind}` (`changed`,
`saved`, `restart_unsaved`, `log_reset`) und `denis_config_unsaved` (Switches mit nicht gespeicherten Änderungen). Namen und Adressen sind
nie Labels.

Je Erfassungsschnittstelle (Label `iface`): `denis_capture_dropped_packets_by_iface` (zwischen Kernel und DENIS verworfen) und `denis_capture_if_dropped_packets` (von der Netzwerkkarte oder ihrem Treiber verworfen, bevor die Erfassung sie sah; das ungelabelte `denis_capture_dropped_packets` bleibt als Summe), `denis_capture_unparsed_frames_total` (IPv4-, ARP- oder IPv6-Frames, deren Header nicht gelesen werden konnte), `denis_capture_truncated_frames_total` (von der Erfassung gekürzte Frames) und `denis_capture_oversize_frames_total` (längere Frames, als das Netz trägt: Die Karte führt Pakete zusammen, siehe [Bereitstellung, Empfangs-Offload](deployment.md#receive-offload-grolro-auf-der-erfassungsschnittstelle)) und, solange IPv6 ausgeschaltet ist, `denis_capture_ipv6_while_off_packets` (IPv6-Pakete in der letzten 10-Sekunden-Stichprobe). `denis_ot_unclassified_segments_total` zählt TCP-Segmente auf einem industriellen Port, die kein Decoder erkannt hat (bei CODESYS und HART-IP zählt auch das zweite Segment einer längeren Nachricht, weil DENIS ihre Nachrichten nicht über Segmente hinweg verfolgt).

Doppelte Pakete je Erfassungsquelle (Label `source`, der Schnittstellenname; 4.3): Eine SPAN-Sitzung, die beide Richtungen zweier Ports spiegelt, gibt DENIS jedes Paket zwischen ihnen zweimal. DENIS zählt solche Kopien und entfernt keine (Einstellungen → Erfassung → Doppelte Pakete, standardmäßig an, sofort angewendet). `denis_capture_dedup_checked_total` (betrachtete IPv4-, IPv6- und industrielle Layer-2-Frames), `denis_capture_duplicates_total` (Kopien eines gewöhnlichen Pakets innerhalb des Fensters, standardmäßig 2 ms), `denis_capture_ot_duplicates_total` (Kopien eines industriellen Frames: GOOSE, Sampled Values, PROFINET oder ein industrieller Port, getrennt gezählt und nie zu entfernen) und `denis_capture_dedup_evicted_total` (Einträge, die die feste Tabelle von 65.536 je Quelle aufgab, während sie noch im Fenster waren); `denis_capture_dedup_observing` ist 1, solange gezählt wird. Eine Kopie ist dasselbe IP-Paket (TTL oder Hop-Limit, DSCP/ECN, die Header-Prüfsumme und der VLAN-Tag dürfen abweichen: dasselbe Paket auf beiden Seiten eines Routers gesehen), mit demselben L4-Header und denselben ersten 64 Nutzdaten-Bytes. Eine TCP-Neuübertragung kommt meist Hunderte Millisekunden später und ist keine Kopie. Bei eingeschaltetem Entfernen werden Pakete, deren Bytes nicht beweisen können, dass sie Kopien sind, gezählt, aber nie entfernt: jedes IPv6-Paket, IPv4 mit Paket-ID 0, UDP ohne Prüfsumme mit mehr als 64 Bytes, TCP-Segmente ohne Nutzdaten und IP-Fragmente. Die Zustandsseite warnt (`W_DUPLICATES`), wenn mehr als 5 % der in der letzten Minute auf einer Schnittstelle empfangenen Pakete Kopien waren, sofern die Schnittstelle sie nicht entfernt. Seit 4.3.0 kann ein Administrator das Entfernen je Schnittstelle einschalten (`denis_capture_dedup_removed_total`: vor dem Parsen entfernte Frames, nie ein industrieller) und Kopien über die Erfassungsschnittstellen eines DENIS zusammenführen (`denis_capture_dedup_merged_total` und je Paar `denis_capture_dedup_merged_pair_total{source,kept}`); siehe [Doppelte Pakete von einem Spiegel](deployment.md#doppelte-pakete-von-einem-mirror). Ein Sicherheitsventil schaltet das Entfernen zurück auf Zählen (`W_DEDUP_AUTO_OFF`, auditiert als `capture.dedup.auto_off`). Die Kosten werden gemessen mit `cargo run --release --example capture_dedup_bench`.

### Wenn die Datenbank nicht mithalten kann

DENIS schreibt alle zwei Sekunden in die Datenbank, was es über Geräte gelernt hat. Dieser Schreibvorgang läuft auf einem eigenen
Thread, sodass eine langsame Festplatte oder Datenbank DENIS nicht am Lesen von Paketen hindert: Beobachtungen werden weiter aufgenommen, und
die geänderten Geräte werden in der nächsten Runde geschrieben (mehrere Änderungen eines Geräts werden zu einem Schreibvorgang). Läuft der
Schreibvorgang noch, wenn die nächste Runde fällig ist, wird sie übersprungen und gezählt. Nur wenn sich die Warteschlange zwischen
Erfassung und dem Rest von DENIS füllt, muss die Erfassung warten, und dann kann die Netzwerkkarte Pakete
verwerfen.

Diese Zähler machen das sichtbar, getrennt von den vom Kernel verworfenen Paketen (`denis_capture_dropped_packets`):

| Metrik | Bedeutung |
|---|---|
| `denis_capture_not_read_total{reason}` | Was die Erfassung nicht an das Inventar und die Regeln weitergereicht hat. `sender`: Ein Gerät nannte in fünf Sekunden mehr Adressen, als von einem Gerät gelesen werden (Ansprüche auf die Adresse eines Routers werden immer gelesen). `full`: mehr Absender, als gleichzeitig behalten werden, wie bei einer Flut erfundener Adressen. `ipv6_chain`: ein IPv6-Paket mit mehr als 16 Erweiterungsheadern; sein Flow wird ohne Ports behalten. |
| `denis_observation_queue_full_total` | Wie oft die Erfassung warten musste, weil die Warteschlange zum Rest von DENIS voll war. Steigend: Datenbank oder Festplatte sind für den Verkehr zu langsam. |
| `denis_flow_windows_dropped_total` | Nicht beurteilte Zehn-Sekunden-Verkehrsfenster, weil die Erkennung eine Minute lang keines nahm (hängt, nicht langsam). Jedes fehlt in den Verkehrsansichten und wird als Abdeckungslücke festgehalten. Seit 4.8.0 wartet ein Fenster zuerst auf Platz. |
| `denis_flow_windows_waited_total` | Verkehrsfenster, die auf Platz warteten, weil die Erkennung 256 Fenster zurücklag (4.8.0). Solange ein Fenster wartet, wartet auch die Erfassung. |
| `denis_analysis_gaps_total`, `denis_analysis_late_items_total` | Seit dem Start festgehaltene Abdeckungslücken (nicht analysierte Zeiträume: verloren gegangene Frames, bevor die Erfassung sie las, eine hängende oder gestoppte Erfassung, eine ausgeschaltete Schnittstelle, ein nicht beurteiltes Fenster; die Zustandsseite führt die neuesten auf) und Beobachtungen einer hängenden Erfassung, die eintrafen, nachdem die Analyse ihre Zeit passiert hatte (trotzdem analysiert). |
| `denis_flow_detection_windows_total`, `denis_flow_detection_seconds_last`, `denis_flow_detection_seconds_max`, `denis_flow_detection_seconds_sum` | Von den Erkennungsregeln geprüfte Verkehrsfenster und wie lange das letzte, das langsamste und alle dauerten. Die Erkennung läuft auf eigenem Thread, sodass eine langsame Prüfung Warnungen verzögert, die Erfassung aber nie stoppt. |
| `denis_flow_window_lag_seconds`, `denis_flow_window_queue_depth` | Wie spät das letzte Verkehrsfenster geprüft wurde (Sekunden nach seinem Schließen, ab der Erfassungszeit seiner Pakete gemessen) und wie viele Fenster warteten. Ein stetig wachsender Rückstand heißt, die Erkennung ist langsamer als der Verkehr; bei 256 wartenden Fenstern warten weitere auf Platz und mit ihnen die Erfassung. |
| `denis_analysis_delay_seconds` | Wie weit die Analyse hinter dem Netz liegt: jetzt minus die Erfassungszeit, bis zu der der Sammler analysiert hat (0, wenn seit 30 Sekunden kein Paket erfasst wurde). Normalerweise nahe null; wächst, während DENIS nach einem Schub aufholt. DENIS beurteilt jedes Paket nach seiner Erfassungszeit, sodass eine Verzögerung Warnungen später, nicht anders machen soll; ein Verkehrsfenster, das die Erkennung nicht innerhalb einer Minute nahm (`denis_flow_windows_dropped_total`), fehlt und wird als Lücke festgehalten, und Berichte entfernter Agenten werden nach der eigenen Uhr des Servers beurteilt. Bei mehreren Erfassungsschnittstellen wird zur am weitesten zurückliegenden gemessen. |
| `denis_ot_conversations_dropped_total`, `denis_ot_control_conversations_dropped_total` | Nicht gezählte industrielle Nachrichten, weil die Gesprächstabelle eines Zehn-Sekunden-Fensters voll war, und wie viele davon Steuerbefehle waren (zuerst behalten, also normalerweise null). Die Zustandsseite warnt, solange die erste über null ist. |
| `denis_ot_stream_carried_total`, `_completed_total`, `_gaps_total`, `_oversize_total`, `_duplicates_total`, `_capped_total`, `_evicted_total` | Was die Nachrichtenverfolgung der Industrieprotokolle tat: unvollständige Nachrichten für das nächste TCP-Segment gehalten und vervollständigt, durch fehlende oder außer Reihenfolge eingetroffene Pakete verlorene Fortsetzungen, zu lange Nachrichten, exakte doppelte Segmente ignoriert, Segmente mit mehr Nachrichten als gelesen werden, und wegen zu vieler offener vergessene Verbindungszustände. Die Zustandsseite warnt bei jedem capped oder evicted und bei tausend Lücken oder zu langen Nachrichten. |
| `denis_db_flush_total`, `denis_db_flush_failures_total`, `denis_db_flush_overruns_total` | Ausgeführte und gescheiterte Geräte-Schreibvorgänge (deren Zeilen behalten und wiederholt werden) und übersprungene Runden, weil der vorherige noch lief. |
| `denis_db_flush_seconds_last`, `denis_db_flush_seconds_max`, `denis_db_flush_seconds_sum` | Wie lange der letzte, der langsamste und alle Geräte-Schreibvorgänge dauerten. Ein Schreibvorgang regelmäßig nahe zwei Sekunden ist das Zeichen, nach der Festplatte zu sehen. |
| `denis_inventory_flush_snapshot_seconds_last`, `denis_inventory_flush_snapshot_seconds_max` | Wie lange DENIS die Geräteliste gesperrt hielt, um die geänderten Geräte für einen Schreibvorgang zu kopieren (der letzte und längste seit dem Start). Solange es sie hält, werden keine Beobachtungen aus der Warteschlange genommen; eine Kopie, die auf einem belebten Spiegel regelmäßig über einigen Dutzend Millisekunden liegt, ist eine Meldung wert. |
| `denis_capture_busy_ratio{iface}` | Der Zeitanteil, den der Arbeiter jeder Erfassungsschnittstelle mit Paketen statt mit Warten auf das nächste verbringt (0 bis 1, aus einem von 1.024 Paketen geschätzt; 0 nach einer ruhigen halben Sekunde). Nahe 1 kommt der Arbeiter mit der Schnittstelle nicht mit, und der Kernel verwirft Pakete: Vergleichen Sie mit `denis_capture_dropped_packets_by_iface`. |
| `denis_capture_worker_packets_total{iface,worker}`, `denis_capture_worker_dropped_total{iface,worker}`, `denis_capture_worker_busy_ratio{iface,worker}`, `denis_capture_worker_queue_wait_seconds_total{iface,worker}` | 4.8.0: je Erfassungsarbeiter einer Schnittstelle (einer mit einem Arbeiter; mehrere mit `--capture-workers`, siehe [Erfassungsarbeiter](deployment.md#mitschnitt-worker-eine-schnittstelle-von-mehreren-prozessorkernen-gelesen-linux)): seit dem Öffnen der Schnittstelle gelesene und von seinem Ring verworfene Frames, sein Auslastungsanteil und die Zeit, die er auf Platz in der Beobachtungswarteschlange wartete. Ein Arbeiter nahe 1, während die anderen untätig sind, heißt, der Verkehr landet auf einem Adresspaar. |

### Was jede Erkennungsregel kostet

Jede Erkennungsregel wird je Lauf gemessen: ein Zehn-Sekunden-Verkehrsfenster einer Erfassungsschnittstelle, ein Schreibvorgang der
Geräteliste (alle zwei Sekunden) oder ein Bericht eines Agenten. Die Messung sind zwei Uhrablesungen je Regel und
Lauf (je Gerät bei den Verkehrsregeln), nie je Paket, und sie wird in einfachen Zählern gehalten; die Erfassungs-Threads sind
nicht beteiligt. Die Zustandsseite zeigt sie unter **Erkennungsregeln** (Zeit je Lauf, die längste der letzten fünf
Minuten, das Budget, die letzte Warnung und der Zustand jeder Regel), und `/metrics` exportiert sie mit dem Label `rule`:

| Metrik | Bedeutung |
|---|---|
| `denis_rule_evaluations_total{rule}` | Läufe, in denen die Regel geprüft wurde. |
| `denis_rule_records_total{rule}` | Untersuchte Datensätze (Verkehr, DNS, industrielle oder Ost-West-Datensätze, Signale, Geräte). |
| `denis_rule_eval_seconds_total{rule}` | Die insgesamt benötigte Zeit. |
| `denis_rule_window_seconds_last{rule}`, `denis_rule_window_seconds_max{rule}` | Die Zeit ihres letzten Laufs und der längste Lauf der letzten fünf Minuten. |
| `denis_rule_budget_seconds{rule}` | Ihr Budget je Lauf (siehe unten). |
| `denis_rule_errors_total{rule}` | Im Code der Regel abgefangene Fehler. Ihr Ergebnis für diese Daten ist verloren; die anderen Regeln laufen weiter. |
| `denis_rule_skipped_total{rule}` | Läufe, in denen sie übersprungen wurde, weil sie pausiert ist. |
| `denis_rule_budget_trips_total{rule}` | Wie oft sie pausiert oder gewarnt wurde, weil sie zu langsam war. |
| `denis_rule_paused{rule}` | 1, solange sie pausiert ist (nur für die pausierbaren Regeln). |
| `denis_rule_alerts_total{rule}` | Seit dem Start ausgelöste Warnungen (jede Regel, auch die periodischen). |
| `denis_detection_breaker_enabled` | 1, solange eine eingebaute IT-Regel, die zu langsam ist, pausiert werden darf (Einstellung für eingebaute IT-Regeln `pause_rule`). |
| `denis_detection_breaker_own_enabled` | 1, solange eine eigene Regel (IT) pausiert werden darf (Einstellung für eigene Regeln `pause_rule`). |
| `denis_detection_breaker_industrial_enabled` | 1, solange eine nicht sicherheitskritische industrielle Regel pausiert werden darf (Einstellung für industrielle Regeln `pause_rule`). |

Einige Regeln teilen sich ein Stück Code, das dann einmal gemessen wird, unter dem Namen dieses gemeinsamen Teils:
`flow_baselines` (neues Ziel, neues Ziel über IPv6, neuer Port, Volumen, ungewöhnliche Zeiten, Industrieprotokoll
ins Internet), `passive_dns` (DNS-Resolver geändert), `ot_conversations` (alle Regeln für industrielle Gespräche,
Ihre eigenen OT-Regeln eingeschlossen), `link_signals` (ARP-, NDP-, DHCP- und Router-Advertisement-Regeln, Host-Sweeps), `identity`
(Fingerabdruck geändert, GOOSE-Konflikt) und `new_device` (neue Geräte und die Schubregel). Die nach Zeitplan laufenden
Regeln (Gerät stumm, Agent offline, die Switch-Regeln) werden gezählt, wenn sie eine Warnung auslösen, aber nicht gemessen.

**Budgets.** Jede Regel hat ein Budget je Lauf, durch ihre Kostenklasse in einer Tabelle gesetzt (`src/detect/meter.rs`,
`RULE_TABLE`), mit den Zahlen der Leistungsanalyse:

| Kostenklasse | Budget je Lauf | Verwendet von |
|---|---|---|
| günstig | 1 ms | neuen Regeln mit fester Arbeitsmenge je Datensatz |
| mittel | 5 ms | neuen Regeln, die Zustand über die Zeit halten |
| Kunde | 50 ms | allen Ihren eigenen IT-Regeln zusammen (`it_watch`), allen Ihren eigenen OT-Regeln zusammen |
| eingebaut | 250 ms | den Regeln von DENIS 4.2 und früher und den gemeinsamen Teilen oben |

### Wenn eine Regel pausiert oder die Erkennung überlastet ist

Eine Regel **löst aus**, wenn ein einzelner Lauf in **3 ihrer letzten 6 Läufe** (Läufe, in denen sie nicht geprüft wurde, zählen nicht)
mehr als das **4-Fache** ihres Budgets braucht. Ein langsamer Lauf, etwa nach einem Verkehrsschub, löst sie nie aus.

**Was dann geschieht, wählen Sie** (Seite Regeln, das Kästchen **Leistungsschutz** oben; Administratoren ändern es,
und es wird auditiert, alle anderen lesen es; die Zustandsseite, Erkennungsregeln, verlinkt darauf mit **Schutzeinstellungen ändern** und hat keine zweite Kopie der Bedienelemente). Es gibt drei Einstellungen, eine je Regelart, jede mit einer
Erklärung in klarer Sprache und einem (i)-Hinweis:

| Zeile auf der Seite Regeln | Einstellung | Wahlmöglichkeiten | Standard |
|---|---|---|---|
| **Eingebaute IT-Regeln** (die mit DENIS gelieferten Regeln) | `detection.overload_policy` | **Die Regel pausieren, die die Erkennung überlastet (empfohlen: schützt die Paketaufzeichnung)** (`pause_rule`), oder **Alle Regeln weiterlaufen lassen und in Kauf nehmen, dass Pakete verloren gehen können** (`accept_drops`) | `pause_rule` |
| **Ihre eigenen IT-Regeln** (die von Ihnen definierten Netzwerkregeln, `it_watch`) | `detection.overload_policy_own` | dieselben zwei | `pause_rule`, und bis gespeichert, folgt sie der Einstellung für eingebaute |
| **Industrielle (OT-)Regeln** (fortgeschritten: jede `ot_*`-Regel, auch die selbst definierten, `ot_command_watch`) | `detection.overload_policy_ot` | **Eine industrielle Regel nie pausieren, nur warnen** (`warn_only`), oder **Eine industrielle Regel pausieren, die nicht sicherheitskritisch ist** (`pause_rule`, mit deutlicher Warnung und vorheriger Rückfrage) | `warn_only` |

Warum pausieren: Eine Regel, die viel langsamer als ihr Budget ist, verzögert alle Erkennung; fällt die Erkennung weit genug
zurück, werden Verkehrsfenster verworfen, und die Erfassung muss warten, sodass der Kernel Pakete verwirft. Das Pausieren der einen langsamen
Regel hält die Erfassung vollständig. Warum weiterlaufen lassen: Eine pausierte Regel findet nichts, und manche Standorte verlieren lieber
Pakete als eine Regel. **Eine pausierte industrielle Regel schützt Ihr industrielles Netzwerk nicht mehr**: Deshalb wird vor industriellen
Regeln nur gewarnt, außer Sie stimmen zu, und die Konsole fragt dann noch einmal.

**Der Umfang des Pausierens.** Egal, was die Einstellungen sagen, diese Regeln werden **nie pausiert**, nur gewarnt:

* jede Regel, die nie stumm ist (`quiet::NEVER_QUIET`): Bedrohungsliste, fremdes DHCP und Router-Advertisements, DHCP-Optionen, DHCP-Erschöpfung, Änderungen des DNS-Resolvers, Sweeps und Fan-out, Segmentierung, neues Gerät an einem überwachten Port,
  Änderungen des Fingerabdrucks, gelistete Namen (`dns_threat_domain`), Namen, Webadressen und Adressen der von Ihnen hinzugefügten Listen (`threat_list_domain`, `threat_list_url`, `threat_list_address`, 4.5), ein exponierter Dienst, gefolgt von einem Abruf
  (`inbound_then_fetch`), und die industriellen Befehls-, Schreib- und Unerwarteter-Schreiber-Regeln, Ihre eigenen OT-Regeln und GOOSE-Konflikte;
* die sicherheitskritischen Regeln (`NEVER_PAUSED` in `src/detect/meter.rs`): `ot_program_upload`, `ot_concurrent_masters`,
  `ot_identity_changed`, `dns_threat_domain`, `inbound_then_fetch` und `lifecycle_device_seen`;
* die Regeln, aus denen eine solche Regel gebaut ist (`FEEDS` in `src/detect/meter.rs`): Das Pausieren einer würde sie aushungern, während die Zustandsseite
  sie noch als laufend zeigt. Heute hält das `inbound_bruteforce` und `anonymizer_contact` am Laufen (sie speisen
  `inbound_then_fetch`);
* jede eingebaute Regel von 4.2 und früher und jeder gemeinsame Durchlauf (Kostenklasse `builtin`): `lan_scan`, `outbound_fanout`,
  `inbound_from_public`, `new_device` und der Schub neuer Geräte, die Verkehrs-Baselines und die anderen werden gemessen und
  gewarnt, nie pausiert;
* ein gemeinsamer Durchlauf, der eine dieser Regeln misst, weil sein Pausieren auch diese Regel verstummen ließe: die industriellen
  Gespräche (`ot_conversations`), passives DNS (`passive_dns`, es misst den Resolverwechsel), die Verbindungssignale
  (`link_signals`, DHCP und Router-Advertisements) und Identität (`identity`, Fingerabdruck und GOOSE);
* die Regeln, die nicht für sich gemessen werden (sie werden mit ihrem Durchlauf pausiert oder nicht), und die periodischen Regeln.

Was heute pausiert werden darf: mit den Standardwerten **Ihre eigenen IT-Regeln** (`it_watch`, als Ganzes) und die IT-Regeln von 4.3,
die nicht auf der Nie-pausieren-Liste stehen (`iot_initiates_admin`, `admin_into_critical`, `remote_access_tool`,
`dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `admin_spread`, `new_admin_listener`,
`daily_upload_new_owner`). Mit der industriellen Einstellung `pause_rule` auch jede industrielle Regel von 4.3, die nicht auf
der Nie-pausieren-Liste steht (`ot_new_function` und die Regeln des zweiten industriellen Pakets). Ein Durchlauf, der Regeln mehrerer Arten misst, wird nur pausiert, wenn jede betroffene Einstellung es erlaubt. Jede
Einstellung regelt nur ihre eigenen Regeln: Mit `accept_drops` für Ihre eigenen IT-Regeln können die eingebauten IT-Regeln weiterhin
pausiert werden und umgekehrt; die industrielle Einstellung ändert nie, was mit einer IT-Regel geschieht. Die Zustandsseite zeigt das Urteil jeder Regel (`may_pause` und `not_paused`: `never` oder `policy`).

**Der Schalter von 4.3.0.** Installationen, die in 4.3.0 den Schutzschalter abgeschaltet haben (`detection.breaker` = `off`), behalten diese
Wahl: Ohne gespeichertes `detection.overload_policy` gilt `off` als `accept_drops`, für die eingebauten und Ihre eigenen IT-Regeln. Ebenso meinte `detection.overload_policy` in 4.3.0 die eingebauten **und** Ihre eigenen IT-Regeln und tut es
noch, bis `detection.overload_policy_own` gespeichert wird (beim ersten Mal, wenn ein Administrator einen Wert für Ihre eigenen
Regeln wählt); danach sind beide unabhängig. Das Speichern der Einstellungen hält `detection.breaker` im Gleichklang, und
`PUT /api/rules/breaker` funktioniert weiterhin (es setzt beide IT-Einstellungen, die industrielle bleibt).

**Was zählt.** Eine Regel wird nach ihrer eigenen Arbeit beurteilt: der Prozessorzeit des Erkennungs-Threads während ihres Laufs, ohne
die Wartezeit (auf die Datenbank, während ein anderer Teil von DENIS hineinschreibt, auf die Festplatte) und ohne das Laden von
Gerätedetails, die jede spätere Regel des Fensters ebenfalls nutzt. Die Zustandsseite zeigt die volle Zeit, die ein Lauf dauerte. Eine langsame oder beschäftigte
Datenbank lässt eine Regel also nie langsam aussehen, und eine Regel, die wirklich zu lange rechnet, löst trotzdem aus. Als zweite Sicherung löst eine Regel
auch aus, wenn die volle Zeit eines Laufs das 20-Fache ihres Budgets und mindestens eine Sekunde beträgt, in drei ihrer letzten sechs
Läufe: Eine Regel, die die Erkennung durch Warten aufhält, wird auch erfasst, während gewöhnliches Warten weit unter dieser Grenze bleibt.

Eine auslösende Regel wird **pausiert**, wenn die Einstellungen es erlauben: DENIS überspringt sie ab dem nächsten Lauf, sodass eine langsame Regel
nicht die ganze Erkennung verspätet, und jede andere Regel läuft weiter. Eine pausierte Regel findet nichts. Deshalb
ist die Pause nie still: Sie wird ins Protokoll und Audit-Protokoll geschrieben (`rule.paused_performance`, durch
`denis`), die Zustandsseite warnt („Die Erkennungsregel ... wurde automatisch pausiert ...“, mit der benötigten Zeit und
ihrem Budget), die Seite Regeln markiert die Regel **Pausiert: zu langsam** (sie bleibt in Ihren Einstellungen an) und bietet in ihren Details **Erneut ausführen** an, und `denis_rule_paused{rule}` ist 1. Die Pause wird gespeichert und
übersteht einen Neustart. Nach 30 Minuten wird eine pausierte Regel **erneut versucht**: Sie läuft für einige Arbeitseinheiten, und bleiben drei
in Folge innerhalb der Grenze, läuft sie wieder von selbst (protokolliert und auditiert als `rule.resumed_automatically`, durch
`denis`). Ein Testlauf mit viel weniger Datensätzen als dem Lauf, der sie pausierte (ein ruhiges Fenster), zählt in keine Richtung.
Ein Testlauf über der Grenze pausiert sie wieder und verdoppelt die Wartezeit bis zum nächsten Versuch (1 Stunde, dann höchstens 2
Stunden); eine innerhalb von zwei Stunden nach selbstständigem Weiterlaufen erneut pausierte Regel wartet genauso länger. Eine Regel, die
wirklich zu langsam ist, kostet also einen Lauf je Versuch und pendelt nicht zwischen pausiert und laufend. Ein Administrator kann sie jederzeit mit **Wieder einschalten** in der Zeile der Regel unter Zustandsseite,
Erkennungsregeln, oder **Erneut ausführen** in den Details der Regel auf der Seite Regeln wieder einschalten (beides `POST /api/rules/paused/{rule}/resume`, auditiert als `rule.resumed`); die Regel beginnt dann mit
sauberem Verlauf. Finden Sie vor dem Wiedereinschalten heraus, warum sie langsam war: Bei Ihren eigenen IT-Regeln ist es meist eine sehr große Zahl
von Regeln oder gelisteten Netzen und Ports.

Eine Regel, die auslöst und nicht pausiert werden darf, läuft weiter und wird auf der Zustandsseite gewarnt: „Die Erkennungsregel ... ist zu
langsam ...“ (nie pausiert) oder „... Sie läuft wegen der Überlasteinstellung weiter ...“ (eine Einstellung hält sie).

**Das Ändern einer Einstellung** wirkt sofort (`PUT /api/rules/overload-policy` mit `detection_overload_policy`,
`detection_overload_policy_own` und/oder `detection_overload_policy_ot`; ein unbekannter Wert wird abgelehnt und nichts
geändert; auditiert als `rule.overload_policy` mit den Werten davor und danach und einem Hinweis an die Administratoren). Es
pausiert nichts sofort. Eine pausierte Regel, die die neuen Einstellungen nicht mehr pausieren lassen (zum Beispiel eine industrielle
Regel nach `warn_only` oder eine eingebaute IT-Regel nach `accept_drops`), läuft mit der nächsten Arbeitseinheit wieder, auditiert als
`rule.resumed_automatically` mit dem Grund `setting`; dasselbe geschieht mit einer gespeicherten Pause beim Start. Die Einstellungen werden
im Einstellungsspeicher gehalten (`detection.overload_policy`, `detection.overload_policy_own`,
`detection.overload_policy_ot`), die pausierten Regeln in `detection.paused_rules`.

**Benachrichtigungen.** Außer in der Zustandsseite informiert DENIS die Administratoren über die Glocke und jeden von Ihnen eingerichteten Benachrichtigungskanal (Slack, Teams, E-Mail, ...; Mindestbewertung, Wartungsmodus und Obergrenze jedes Kanals gelten wie bei jedem
Hinweis). Drei Ereignisse:

| Ereignis | Wann | Schweregrad |
|---|---|---|
| `rule_paused` | der Schutzschalter hat eine Regel pausiert | Warnung (eine industrielle Regel: hoch) |
| `rule_over_budget` | eine Regel löste aus und wurde nur gewarnt (nie pausiert, oder durch eine Einstellung laufen gelassen) | Warnung |
| `overload_packet_loss` | es ging Verkehr verloren, während die Erkennung weit zurücklag: mindestens 5 Minuten lang hatte jede Stichprobe (alle 30 s) einen Erkennungsrückstand von 60 s oder mehr oder 64 oder mehr wartende Verkehrsfenster, und in mindestens zwei dieser Intervalle wurden Pakete verworfen (Kernel oder Schnittstelle) oder Verkehrsfenster verworfen (eine Erfassung, die nur warten musste, hat dadurch nichts verloren; die Meldung nennt auch diese Zahl) | hoch |

Jede Meldung nennt die Regel, die Zeit eines Laufs und ihr Budget, die entscheidende Überlasteinstellung (die für
eingebaute IT-Regeln, für Ihre eigenen IT-Regeln oder für industrielle Regeln) und was zu tun ist (die Regel unter Zustandsseite,
Erkennungsregeln, wieder aktivieren; oder die Einstellung auf der Seite Regeln, Leistungsschutz, ändern). Sie enthält keine Geräte-, Adress- oder Standortdaten. **Höchstens eine Meldung je Regel und Ereignis alle 6 Stunden** (und eine je 6 Stunden für den Paketverlust): Eine Wiederholung
innerhalb dieser Zeit wird nur am Glockeneintrag der schon gesendeten Meldung gezählt, und die nächste Meldung nach den 6
Stunden sagt, wie oft es dazwischen geschah. Eine pendelnde Regel (pausiert, wieder aktiviert, erneut pausiert) erreicht Ihre Kanäle daher
höchstens viermal am Tag. Die Paketverlust-Meldung wird beim Beginn der Bedingung gesendet, nicht bei jeder
Stichprobe, solange sie andauert. Die Abklingzeit wird in `detection.overload_notices` gehalten (ein Neustart setzt sie nicht zurück).

Die Schwellen sind Konstanten in `src/detect/meter.rs`: `TRIP_FACTOR` = 4, `TRIP_WINDOWS` = 3, `TRIP_OF_LAST` = 6
und die Klassenbudgets oben. Ein Fehler (Panik) innerhalb einer Regel wird abgefangen und gezählt
(`denis_rule_errors_total`); die anderen Regeln dieses Laufs laufen weiter.

Die Zustandsseite warnt (eine Stunde lang nach dem letzten Auftreten), wenn die Erfassung warten musste („Die Paketerfassung musste
N-mal warten ...“) oder wenn Verkehrsfenster verworfen wurden („N Verkehrsfenster ... wurden verworfen ...“). Beides verschwindet, wenn die Ursache
aufhört; ein Neustart setzt die Zähler zurück.

Pflege-Löschungen (das stündliche Entfernen alter Ereignisse, Trendstichproben, Beziehungen, Namen und Switch-Verlauf)
laufen in Blöcken von 2.000 Zeilen mit kurzer Pause dazwischen, sodass sie die Datenbank nicht mehr für die ganze
Löschung halten.

**Getrennte Leseverbindung (SQLite).** Jede Datenbank (der Standardstandort und jeder Mandant, jeder seine eigene) hat eine zweite, nur lesende Verbindung, die die Listen- und Detailabfragen der Konsole verwenden (das Register, Warnungen, Vorfälle, Beziehungen, Trendstichproben, Audit, Switch-Verlauf, Namen). Eine lange Konsolenabfrage verzögert die Schreibvorgänge nicht, und diese verzögern sie nicht. Sie sieht jede festgeschriebene Änderung. Eine Abfrage darauf, die länger als 60 Sekunden dauert, wird angehalten (`503 read_too_long`), sodass eine Abfrage die Konsole nicht für alle aufhalten oder verhindern kann, dass das Write-Ahead-Log zurückgefaltet wird. Sie ist seit 4.10.1 standardmäßig an (vorher musste man sie einschalten); `DENIS_SQLITE_READ_CONNECTION=0` vor dem Start von DENIS nimmt sie weg. Sie hat auf PostgreSQL keine Wirkung.

## Was die vier Zustände bedeuten

Seit 4.6.0 wird alles, was DENIS von diesem Server aus überwacht (ein Switch, ein Port, eine [Dienstprüfung](service-checks.md), die
[Konfiguration](config-changes.md) eines Switches), in einem von vier Zuständen gezeigt, aus einer Stelle im Programm, sodass
Übersicht, Zustandsseite und die Geräteseiten nie Verschiedenes sagen. Jeder Zustand wird **von diesem Server aus** beurteilt und
reist mit der Zeit, zu der er beurteilt wurde, und seit wann er gilt.

| Zustand (Code) | Angezeigt als | Bedeutet |
|---|---|---|
| `healthy` | In Ordnung | dieser Server hat es innerhalb des letzten erwarteten Intervalls beurteilt und nichts Falsches gefunden |
| `degraded` | Beeinträchtigt | es hat diesem Server geantwortet, und etwas daran stimmt nicht: eine geltende Bedingung, eine falsche Antwort, eine langsame Antwort, ein bald ablaufendes Zertifikat, nicht gespeicherte Konfigurationsänderungen |
| `not_reachable` | Von diesem Server nicht erreichbar | dieser Server hat gefragt und von der Sache selbst keine Antwort bekommen. Es heißt immer „von diesem Server“. Es heißt nie „down“ oder „offline“, weil ein anderer Ort es noch erreichen kann |
| `unknown` | Nicht bekannt | es kann jetzt nicht beurteilt werden: noch nicht gefragt, das letzte Urteil ist älter als erlaubt, dieser Server konnte selbst nicht fragen (keine Berechtigung für Ping, eigener Resolver ausgefallen, seine Hauptschnittstelle scheitert; ein Switch, den die Richtlinie für ausgehende Verbindungen des Mandanten nicht erlaubt, Grund `not_allowed`), oder ein gespeicherter Zustand, den dieses Programm nicht kennt |

* **Warum?** Neben einem Zustand, der nicht *In Ordnung* ist, in den Tabellen der Zustandsseite, bei Konfigurationsänderungen und Dienstprüfungen,
  öffnet *Warum?* ein kleines Feld: den Grund, den der Server nennt, seit wann, wo und wann er beurteilt wurde, und die Wege zu
  den Messwerten in der Zustandsseite und zur Einrichtung dieser Überwachung.
* **Es gibt keinen fünften Zustand.** „Offline“ und „down“ gibt es als Zustände im Programm nicht (verifiziert: Kein Codeweg kann
  sie erzeugen, und ein Test durchsucht die Formulierungen).
* **Keine Daten heißt *Nicht bekannt*, nie „offline“.** Etwas, das nichts überwacht (Zustand für einen Switch ausgeschaltet, eine
  deaktivierte Prüfung, ein Switch mit ausgeschalteter Überwachung), ist *Nicht bekannt* und wird grau als „Nicht überwacht“ gezeigt; das ist nie ein
  Eintrag von *Braucht Aufmerksamkeit*. Etwas Eingeschaltetes, das noch nicht beurteilt wurde, ist ebenfalls *Nicht bekannt*.
* **Ein zu altes Urteil ist *Nicht bekannt*.** Nach drei Intervallen (eine Prüfung: drei Intervalle plus ihre Zeitgrenze) wird der
  letzte Zustand nicht mehr als aktuell gezeigt, sodass ein angehaltener Auftrag oder ein übernehmender Bereitschaftsknoten nie ein altes „In Ordnung“ zeigt.
  Ein Urteil, das weiter in der Zukunft der Uhr dieses Servers datiert ist als dieses Alter (mindestens 10 Minuten), ist ebenfalls *Nicht bekannt*:
  Die Uhr wurde danach zurückgestellt (siehe „Wenn die Uhr des Servers zurückgestellt wird“ in
  [switches.md](switches.md)), und es sagt nichts über jetzt.
* **Wenn etwas *Nicht erreichbar* ist, wird inzwischen nicht beurteilt, was darunter hängt.** Die Ports eines nicht lesbaren Switches
  werden zu einem Eintrag „Überwachungsverlust“ zusammengefasst, nicht als eigene Fehler aufgeführt.
* **„Dieser Server kann nicht prüfen“ ist nicht „Nicht erreichbar“.** Das erste heißt, keine Frage hat diesen Server verlassen (zum Beispiel darf er
  kein Ping senden): *Nicht bekannt*. Das zweite heißt, eine Frage wurde gesendet und nichts kam zurück.
* **Der Zustand ist überall gleich.** Ein unbekannter gespeicherter Wert gilt als *Nicht bekannt*, nie als *In Ordnung*.

## Die Zustandsseite

Die Zustandsseite beantwortet eine Frage: Kann DENIS sehen, aufzeichnen und Ihnen berichten? Was in Ihrem Netzwerk selbst falsch ist (ein Vorfall, eine
ausgefallene Verbindung, eine scheiternde Prüfung), steht unter **Braucht Aufmerksamkeit** in der Übersicht; jede der zwei Seiten trägt
eine Zeile, die auf die andere zeigt. Seit 4.6.0 hat die Seite fünf Teile, immer in dieser Reihenfolge:

1. **Das Urteil**: „Alles, was DENIS braucht, funktioniert.“ oder die Zahl der Probleme und Hinweise, und wann die Zustandsseite gelesen wurde.
2. **Probleme** (`#health/problems`), nur wenn es eines gibt, in Gruppen: *Netzwerkanmeldungen*, *Dienstprüfungen*,
   *Konfigurationsänderungen*, *Switches* und *DENIS selbst* (alles Übrige, Festplatte und Backups eingeschlossen). Ein **Problem**
   braucht einen Blick; ein **Hinweis** ist Pflege und färbt das Menüabzeichen nicht rot. Jeder hat seinen Weg dorthin, zum
   Beispiel *Anmeldungen öffnen*, was Netzwerk → Anmeldungen auf dem Reiter Einrichtung öffnet. Seit 4.7.0 hat die Liste die Form von
   Braucht Aufmerksamkeit: eine Zeile je Eintrag (auf den Satz klicken, um alles zu lesen), höchstens drei Zeilen je Gruppe mit
   **Alle anzeigen**, und zwei Schaltflächen über den Gruppen, **Probleme** und **Hinweise**, die jede Art zeigen oder verbergen. Solange es
   ein Problem gibt, sind die Hinweise verborgen, bis Sie **Hinweise** drücken; die Zeile neben den Schaltflächen sagt, wie viele nicht gezeigt werden.
3. **Überwachung** (`#health/monitoring`): eine Zeile je Funktion, auch für eine ausgeschaltete: *Erfassung*, *Lesungen der Switches*, *Dienstprüfungen*, *Netzwerkanmeldungen*, *Konfigurationsänderungen* und *Syslog-Empfang*, jede mit ihrem Zustand in Worten und einer Zeile. Eine ausgeschaltete Funktion sagt grau **Aus** mit **Einrichten**: Aus ist eine Entscheidung, kein Fehler. Eine Zeile öffnet die Detailtabelle dieser Funktion (`#health/capture`, `#health/switches`, `#health/checks`, `#health/sign-ins`, `#health/config`, `#health/syslog-in`); eine Zeile, deren Funktion nicht arbeiten kann (ein von diesem Server nicht erreichbarer Switch, ein Empfänger, der nicht lauschen kann), öffnet sich selbst.
4. **Dieser Server** (`#health/server`): Version, Datenbank, freier Festplattenplatz, Backups, verworfene Pakete, der letzte Netzwerkscan;
   die optionale Aufzeichnung (Ost-West-Verkehr, passives DNS, die Internetverbindungs-Überwachung, die mitgelieferten Listen) mit dem Ort,
   an dem jede eingestellt wird; *Was DENIS nicht sehen kann* (eine Zeile, wenn nichts zu berichten ist, sonst von selbst offen)
   und *Erkennungsregeln*.
5. **Hintergrundarbeit** (`#health/jobs`): periodische Aufträge, Dienste und überwachte Aufgaben (von selbst offen, wenn eine einen
   Fehler hat), was in der Datenbank ist, und die eigene Statuszeile dieser Konsole.

Die Seite wird jede Minute neu gelesen, solange sie offen ist. Was Sie geöffnet haben, bleibt offen, und die Seite bewegt sich nicht.

Keine Tabelle der Seite scrollt seitwärts. Passt eine Tabelle nicht in die Bildschirmbreite, werden ihre unwichtigsten Spalten
zuerst weggelassen (bei den Switch-Ablesungen: Prozessor, Speicher, abgefragte Ports, dann die übrigen Werte), und eine Zeile unter
der Tabelle nennt die nicht gezeigten Spalten; auf einem breiteren Bildschirm kommen sie zurück. Auf einem Telefon ist jede Tabellenzeile eine
kurze Karte: der Name in der ersten Zeile, die Hauptwerte in der zweiten.

## Die eigenen Werte des Computers (4.8.0)

DENIS liest, wie es dem Computer geht, auf dem es läuft, aus den Dateien, die Linux jedem Benutzer anbietet (`/proc` und `/sys`). Es
braucht keine zusätzlichen Rechte, schreibt nichts und sendet nichts. Die neueste Ablesung wird im Speicher gehalten, und jeder Aufrufer bekommt
diese; eine Anfrage lässt DENIS nie die Maschine lesen. Ein Administrator der gesamten Installation liest sie mit
`GET /api/host/figures` (ein API-Token nie; die Konsole eines Mandanten antwortet `404` mit dem Code `not_available_here`;
in der ersten Sekunde nach einem Start ist die Antwort `503` mit `host_figures_not_ready`).

Was sie enthält und woher es kommt:

* **Prozessor**: Auslastung in Prozent des ganzen Computers, jeder logischen CPU und der am stärksten ausgelasteten (aus zwei Ablesungen, sodass
  die erste keine hat); die Lastmittelwerte; bei einem hybriden Intel-Prozessor, welche CPUs *Leistungs-* und welche
  *Effizienzkerne* sind (`/sys/devices/cpu_core` und `cpu_atom`; anderswo „nicht angeboten“, nie aus Frequenzen geraten); die
  Frequenz jeder CPU; und ob der Kernel die Frequenz begrenzt hat (seine Drosselzähler, nur Intel).
* **DENIS selbst**: seine CPU (100 ist eine ganze CPU), residenter und Spitzenspeicher, Threads und die CPUs, die es verwenden darf.
* **Speicher**: gesamt, verfügbar, belegter Swap und die pro Sekunde ein- und ausgelagerten Seiten.
* **Freier Platz** des Datenbankordners und des Backup-Ordners (eine Zeile, wenn beide auf einem Dateisystem liegen).
* **Laufzeit** des Computers und des DENIS-Prozesses, getrennt.
* **Temperaturen und Lüfter**, wo `hwmon` oder die Thermalzonen sie anbieten (Prozessor, jede NVMe-Festplatte); viele kleine
  Computer bieten keinen Lüfter.
* **Zeitsynchronisation**: ob die Uhr synchronisiert ist, ohne Rechte aus dem Kernel gelesen (mit dem geschätzten
  Fehler), sonst aus der Markierungsdatei des Zeitdienstes.
* **Netzwerkschnittstellen**: Verbindung, Geschwindigkeit, Duplex, Treiber und MTU (nicht `lo`), höchstens 64, echte Adapter zuerst; und die
  eigenen Zähler der Karte als Raten: `card_rx_per_s` (von der Karte empfangene Frames, `statistics/rx_packets`, ob
  DENIS sie gelesen hat oder nicht) und `card_dropped_per_s` (`rx_dropped`, `rx_missed_errors` und `rx_fifo_errors` zusammen, die
  der Treiber anbietet). Ein zurückgegangener Zähler (der Treiber wurde neu geladen) ergibt `first_sample`, nie eine negative Rate.
* **Umgebung**: Betriebssystem und Version, Kernel, Prozessormodell, Gesamtspeicher, der Hostname und die Maschine
  (Hersteller und Produkt aus `/sys/class/dmi/id`, nie eine Seriennummer; Platzhalter wie „To Be Filled By O.E.M.“ sind
  kein Name; in einem Container `container`). `scope` sagt, ob die Werte einen `host`, eine `virtual_machine` oder einen
  `container` beschreiben.
* **Neustart gewünscht** (`reboot_wanted`): `/run/reboot-required` existiert. Diese Datei führen die Paketwerkzeuge von Debian
  und Ubuntu; auf einem System ohne deren Paketdatenbank sagt der Wert `not_offered` (Vermutung: Solche Systeme führen
  die Datei nicht), in einem Container `container`.
* **Die Diagrammreihe** enthält die letzten 120 Ablesungen (10 Minuten): die Auslastung des ganzen Computers und der am stärksten ausgelasteten CPU
  sowie die Erfassung von DENIS als `packets_per_s` und `losses_per_s` (empfangene Frames und vom Kernel oder der
  Schnittstelle verworfene Frames pro Sekunde: die Zähler, die die Zustandsseite zeigt). Die zwei Erfassungslisten werden weggelassen, solange irgendein Punkt der 10
  Minuten keine solche Rate hat (die Erfassung wurde neu gestartet, DENIS hat keine Erfassung), sodass die Konsole dann ihre eigene zeichnet.

### Probleme des Computers in der Zustandsseite (4.8.0)

Fünf Probleme werden aus diesen Werten beurteilt und für jeden, der die Zustandsseite liest, unter deren Warnungen aufgeführt (die
Werte selbst bleiben den Administratoren der gesamten Installation vorbehalten). Jedes wird bei jeder Ablesung, alle 5 Sekunden, nach derselben Regel
gesetzt und gelöscht: Es gibt kein Einrasten, und die erste nicht passende Ablesung löscht es.

| Code | Gesetzt, solange | Stufe |
|---|---|---|
| `host_clock_unsynchronised` | die Uhr sagte in jeder Ablesung der letzten 15 Minuten „nicht synchronisiert“ (eine Ablesung, die es nicht erkennen kann, beginnt die Zählung neu), und der Computer läuft seit mehr als 15 Minuten | Problem |
| `host_capture_not_reading` | auf einer Erfassungsschnittstelle 3 Minuten in Folge: Die Verbindung steht, `rx_packets` der Karte wuchs, der eigene Empfangszähler des Erfassungs-Sockets wuchs (Frames, die den Kernel-Filter von DENIS passierten), DENIS las keinen Frame darauf, und DENIS wartete nicht auf eine volle Warteschlange (weder die Arbeiter dieser Schnittstelle noch ein anderer Erzeuger); eine Lücke von mehr als 90 Sekunden zwischen zwei Ablesungen beginnt die Zählung neu | Problem |
| `host_swap_pressure` | Auslagern über 0 Seiten pro Sekunde in jeder Ablesung der letzten 5 Minuten, und der eigene Speicher von DENIS wuchs über die letzten 10 Minuten um mehr als 10 % | Problem |
| `host_backup_space_low` | die Backups liegen auf einem anderen Dateisystem als die Datenbank, und es hat unter 1 GB oder unter 10 % frei (die Grenze der Warnung der Datenbankfestplatte) | Problem |
| `host_restart_wanted` | `/run/reboot-required` existiert | Hinweis |

Wenn 90 Sekunden lang nichts gelesen wurde (eine nicht antwortende Festplatte der Backups kann das Lesen aufhalten), werden diese fünf
nicht mehr anhand der alten Zahlen beurteilt; die Zustandsseite sagt das stattdessen mit `host_figures_old` (seit 4.10.1).

`host_clock_unsynchronised` liest das eigene Kennzeichen des Kernels (`adjtimex`). Eine virtuelle Maschine, deren Uhr die
Werkzeuge des Hypervisors stellen (Hyper-V-Zeitsynchronisation, VMware Tools), ohne NTP-Dienst kann dieses Kennzeichen behalten, obwohl ihre
Zeit stimmt (Vermutung, aus der Art, wie diese Werkzeuge die Uhr stellen); die Warnung sagt „der Kernel meldet“, und auf einer solchen
Maschine vergleichen Sie die Zeit mit einer anderen Quelle, bevor Sie NTP einschalten, damit sich die beiden nicht bekämpfen.

`host_capture_not_reading` verwendet dieselbe Regel wie der abgesicherte automatische Neustart des Host-Helfers („Erfassung hängt“, eine
Funktion, `src/host/stuck.rs`), sodass Zustandsseite und Schutz nie widersprechen. Es ersetzt nicht die Warnung, dass die Erfassung
gar nicht läuft. Eine ruhige Leitung (auch die Karte zählt keine Frames) ist nie dieses Problem, ebenso wenig eine Leitung, deren Frames der eigene Kernel-Filter von DENIS absichtlich weglässt (IPv6 ohne `--ipv6`, GOOSE oder Sampled Values bei ausgeschalteten Schaltern, der meiste
Verkehr, solange Verbindungen aus sind): Dort empfängt der Socket nichts, und ein Neustart würde nichts ändern. Dass der Zähler des
Sockets nur Frames zählt, die den Filter passiert haben, ist eine Vermutung aus dem Code des Kernels, noch nicht auf einem laufenden
Linux-Computer geprüft. Temperatur, Drosselung, ein
ausgelasteter Prozessor, die Lastmittelwerte und bloß belegter Swap werden gezeigt, nicht beurteilt. Der Speicher, den diese Regeln halten, ist
begrenzt: zwei Zeiten, höchstens 121 Ablesungen des Speichers von DENIS und ein kleiner Zustand je Erfassungsschnittstelle (höchstens 64). Die
„seit“-Zeit der Uhr und einer hängenden Erfassung ist, was DENIS seit seinem Start gesehen hat, also mindestens so lang.

Dokumentierte Regeln; gegen feste Ablesungen in den Tests verifiziert, noch nicht auf einem laufenden Linux-Computer.

Jeder Wert ist `{"available": true, "value": ...}` oder `{"available": false, "why": ...}`; ein nicht messbarer Wert
ist nie null. Die Gründe: `not_linux` (der Sammler liest nur Linux-Dateien; auf einem anderen System sagt das jeder
Wert), `not_offered` (die Datei existiert nicht: kein Sensor, keine Treiberunterstützung, ein älterer Kernel),
`needs_rights` (die Datei existiert, und dieser Benutzer darf sie nicht lesen), `cannot_tell` (der Text ließ sich nicht parsen; das Dienstprotokoll
nennt die Datei einmal), `container`, `first_sample` (eine Rate braucht zwei Ablesungen) und `no_link`.

Zwei Regeln zu Adaptern. **Eine Schnittstelle ohne Verbindung hat keine Geschwindigkeit**: Ein Treiber zeigt weiter seinen letzten oder Standardwert
(ein `r8152`-USB-Adapter ohne Kabel sagt weiterhin 10 Mb/s), deshalb werden Geschwindigkeit und Duplex nur bei stehender Verbindung angegeben,
und die Antwort sagt `no_link`; eine abgeschaltete Schnittstelle sagt `admin_down`. **Eine Geschwindigkeit, die der Treiber als
festen Wert meldet,** ist mit `speed_basis: "reported_by_driver"` markiert (nicht ausgehandelt): USB-Netzwerkklassenadapter wie
`cdc_ncm`, `cdc_ether` und `rndis_host` (ein `cdc_ncm`-Adapter zeigt 1000 Mb/s Halbduplex, was auch immer die echte Verbindung ist),
die Adapter einer virtuellen Maschine, virtuelle Geräte ohne eigenes `device` und Halbduplex bei 1000 Mb/s oder
mehr, was als ausgehandelte Verbindung nicht existiert. Jede andere Geschwindigkeit ist `negotiated` (Vermutung: Die Dateien sagen nicht,
ob Autonegotiation an ist).

**In einem Container** sind die Prozessorwerte die des Hosts (`cpu.scope` ist `host`), und `cpu.limit_cores` gibt die
eigene CPU-Grenze des Containers an, wenn er eine hat. Der Speicher wird gegen die Speichergrenze des Containers gemessen (`memory.scope` ist
`cgroup_limit`; Swap sagt `container`); ohne Grenze ist es der des Hosts (`memory.scope` ist `host`). Temperaturen,
Lüfter, Frequenzen und Drosselung beschreiben den Host und sagen `container`.

Dokumentierte Kernel-Dateien; nur gegen aufgezeichnete Verzeichnisbäume in den Tests verifiziert, noch nicht auf einem laufenden Linux-Computer.

### Wo die Konsole sie zeigt (4.8.0)

Ein Administrator der gesamten Installation sieht die Werte an zwei Stellen. Andere sehen nichts davon, und eine Installation ohne
Sammler (die Konsole eines Mandanten) sagt das in einer Zeile, statt ein Feld zu zeigen.

**Zustandsseite, Dieser Server, „Dieser Computer“** (alle 10 Sekunden neu gelesen, solange die Zustandsseite offen ist, und mit der minütlichen Ablesung):

* Karten: Prozessorauslastung (mit der am stärksten ausgelasteten CPU, den Lastmittelwerten, dem eigenen Anteil von DENIS an einer CPU und einem Hinweis, wenn der Kernel
  die Frequenz seit der letzten Ablesung begrenzt hat), belegter Speicher, belegter Swap, freier Platz (eine Karte für Datenbank und
  Backups oder je eine), wie lange der Computer und DENIS laufen (getrennt), die Temperatur (der heißeste Sensor)
  und ob die Uhr synchronisiert ist.
* Ein Diagramm der letzten 10 Minuten mit drei Bändern auf einer Zeitachse: *Pakete pro Sekunde* (Linie), *Am stärksten ausgelastete CPU* in
  Prozent (Linie, fest 0 bis 100) und *Verlorene Pakete pro Sekunde* (Balken, nur über null). Jedes Band hat seine eigene
  Skala und seinen aktuellen Wert; es gibt keine zweite Achse. Ein Satz unter dem Diagramm liest es („In den letzten 10 Minuten ging kein Paket verloren.“
  oder „Pakete gingen vor 2 Min. für 10 s verloren. Die am stärksten ausgelastete CPU lag damals bei 97 %. Eine CPU war die Grenze, nicht
  der ganze Computer.“), weil Verluste neben der am stärksten ausgelasteten CPU die Frage sind, die die gemeinsame Achse beantwortet. Ein Server, der
  `series.packets_per_s` und `series.losses_per_s` füllt, macht das Diagramm beim Öffnen der Seite voll; ein älterer Server
  nicht, und die Seite zeichnet diese zwei Bänder dann aus den Zählern, die die Zustandsseite ohnehin liest (empfangene Frames und
  von der Erfassung von DENIS oder der Netzwerkkarte verworfene), aufgenommen, solange die Seite offen ist, sodass sie leer beginnen und sich füllen. Ein
  Neustart, eine entfernte Schnittstelle oder eine Lücke von mehr als anderthalb Minuten beendet die Linie; sie zeichnet nie eine Spitze.
* *CPU pro Kern* folgt eine Zeile „DENIS darf verwenden: CPU 0 bis 15 (alle).“ aus den CPUs, auf denen der Prozess laufen darf.
* *CPU pro Kern*: eine Zeile je logischer CPU mit ihrer Auslastung in Prozent (ein Kern bei 90 % oder mehr ist markiert, und die Zahl wird
  immer geschrieben), ihrer Frequenz, wo angeboten, und **P** oder **E** für Leistungs- und Effizienzkerne, wo der
  Kernel sagt, welche. Wo er das nicht tut, werden keine Buchstaben geraten, und der Grund steht einmal da.
* *Netzwerkschnittstellen*: zuerst die Schnittstellen, auf denen DENIS erfasst (Verbindung, Geschwindigkeit, Treiber, wann der letzte Frame kam, **Karte
  empfängt**, **DENIS liest** und **Nicht gelesen**, alles in Frames pro Sekunde), die anderen in einem einklappbaren Bereich. Eine Schnittstelle **ohne
  Verbindung zeigt „Keine Verbindung“**, nie eine Geschwindigkeit. Eine vom Treiber als fester Wert gemeldete Geschwindigkeit steht als **„(vom
  Treiber gemeldet)“**, und eine Zeile unter der Tabelle sagt, dass sie nicht verrät, was ausgehandelt wurde. Unter einer Erfassungsschnittstelle erscheint
  gegebenenfalls einer von zwei Sätzen: **eine ruhige Leitung** (auch die Karte zählt keine Frames; nie ein Fehler) oder **die Karte
  zählt Frames, die DENIS nicht liest** (der Fehler: Die Erfassung auf dieser Schnittstelle hängt vielleicht). Die zwei Zähler werden kurz
  nacheinander gelesen, sodass ein kleiner Unterschied kein Fehler ist. Die zwei Spalten erscheinen nur, wenn der Server den Zähler der
  Karte hat (`interfaces[].card_rx_per_s`).
* *Last pro Erfassungs-Worker*: Schnittstelle, Arbeiter, Frames pro Sekunde, seine CPU („38 % einer CPU“) und ob er auf
  die Analyse gewartet hat („wartet jetzt“, „seit dem Start 6-mal gewartet“ oder „nein“). Nur gezeigt, wenn eine Schnittstelle mehr als
  einen Arbeiter hat.
* Die Temperaturkarte sagt in einer zweiten Zeile, ob sich der Prozessor seit der letzten Ablesung selbst gedrosselt hat.

Jeder nicht verfügbare Wert zeigt statt einer Zahl seinen Grund in Worten, nie null: Die Gründe sind die der
Tabelle oben (*Nur unter Linux*, *Dieser Computer bietet es nicht an*, *Dieser Computer lässt DENIS es nicht lesen*,
*DENIS konnte es nicht lesen*, *In einem Container nicht gezeigt*, *Messe*). In der ersten Sekunde nach einem Start sagt das Feld, dass die
Werte noch nicht bereit sind, und versucht es erneut. In einer virtuellen Maschine oder einem Container sagt eine Zeile, was die Werte beschreiben.

**Einstellungen, Dieser Computer**: Betriebssystem und Version, Kernel, Prozessor und Zahl der
logischen CPUs, installierter Speicher, ob DENIS auf einem Computer, einer virtuellen Maschine oder einem Container läuft, die Netzwerkadapter mit ihren Treibern und eine Liste der Werte, die dieser Computer nicht anbietet, je mit Grund. Wird beim
Öffnen der Seite gelesen.

Gegen aufgezeichnete Verzeichnisbäume in den Tests der Konsole verifiziert (`tools/host-panel-test.mjs`); noch nicht auf einem laufenden
Linux-Computer mit echtem Browser angesehen.

## Warnungen der Zustandsseite, die auf Daten zeigen, die Sie nicht sehen können

Die Zustandsseite führt zuerst Probleme in klaren Worten auf, und `denis_health_warnings` zählt sie. Ein Teil der
Datenbank, der beim Aufbau der Seite nicht gelesen werden kann, wird genannt („Ein Teil der Datenbank konnte für diese Seite nicht gelesen werden“),
nie als „nichts falsch“ gezeigt; seit 4.6.2 gilt das für jedes Lesen der Seite. Können die Durchsetzungsaktionen nicht
gelesen werden, sagt die Seite, dass DENIS nicht erkennen kann, ob Ports deaktiviert oder Aktionen überfällig oder nicht entfernt sind, und
können die Benachrichtigungskanäle nicht gelesen werden, sagt sie das ebenfalls. Diese bedeuten, dass DENIS arbeitet, aber ein Teil
dessen fehlt, was es sehen sollte:

| Warnung sagt | Bedeutung und was zu tun ist |
|---|---|
| Der Paketparser ist bei N Paketen abgestürzt | Der Parser fing bei einem Paket eine Panik ab, übersprang es und machte weiter, sodass dieses Paket nicht analysiert wurde. Ein ungewöhnliches oder absichtlich fehlerhaftes Paket kommt vielleicht an der Erkennung vorbei. Behalten Sie das Dienstprotokoll und melden Sie es; ein Neustart beseitigt die Ursache nicht. |
| Entfernte Agenten senden Datensätze mit einer Zeit, der DENIS nicht trauen kann | Die Uhr eines Agenten geht mehr als 1 Stunde vor gegenüber dem Master, oder seine Datensätze sind älter als 7 Tage; diese Datensätze werden verworfen. Die Warnung nennt jeden Agenten, wie viele Datensätze verworfen wurden und wann. Stellen Sie die Zeit auf dieser Maschine (NTP einschalten); sie wird wieder angenommen. Gezeigt, solange in der letzten Stunde verworfen wurde. |
| Einige Switches gaben nur einen Teil ihrer SNMP-Tabellen zurück | Eine Tabelle war zu groß, um innerhalb der Sicherheitsgrenzen gelesen zu werden (Zeilen, Zeit oder Bytes). Ports, MAC-Adressen oder Nachbarn können in der Topologie fehlen, sodass ein Gerät ausgesteckt aussehen kann. Die Switch-Karte zeigt „Unvollständige Daten“ und nennt die Tabellen. |
| Der Signalpuffer der Erfassung war N-mal voll | Zwischen zwei Prüfungen kamen mehr ARP- und DHCP-Signale an, als der Puffer fasst (zum Beispiel eine DHCP-Flut oder ein Sweep). Adresskonflikte und gefälschte ARP- oder DHCP-Server werden vor Routineanfragen behalten, sodass Verworfenes meist Routine war. |
| Die Paketerfassung musste N-mal warten | Die Warteschlange der zu speichernden Beobachtungen lief voll, sodass die Erfassung kurz keine Pakete las und die Netzwerkkarte einige verworfen haben kann. Datenbank oder Festplatte sind zu langsam: siehe [Wenn die Datenbank nicht mithalten kann](#wenn-die-datenbank-nicht-mithalten-kann). Eine Stunde gezeigt. |
| N Verkehrsfenster wurden verworfen | Zehn-Sekunden-Verkehrszusammenfassungen wurden verworfen, weil der speichernde Teil zurücklag; diese Verbindungen fehlen in den Verkehrsansichten. Gleiche Ursache, gleicher Abschnitt. Eine Stunde gezeigt. |
| Kein Backup: Der Ort für Backups auf einer anderen Festplatte ist nicht nutzbar (4.10.0) | Die mit `denis storage backups --to` gewählte Festplatte ist nicht eingehängt, schreibgeschützt oder enthält den Ordner einer anderen Installation; ändern Sie den Ort unter Einstellungen, Daten, Speicher und Datenträger, wenn die Festplatte weg ist. Die Warnung nennt die Ursache (`storage_not_mounted`, `storage_read_only`, `storage_marker_mismatch`). DENIS läuft weiter und schreibt anderswo kein Backup. Siehe [Backups auf einer anderen Festplatte](#backups-auf-einer-anderen-festplatte-4100-experimentell). |
| Die Festplatte mit den Daten von DENIS ist jetzt schreibgeschützt (4.10.0) | Die Festplatte, auf die die Daten verschoben wurden (`denis storage move`), wurde während des Laufs schreibgeschützt, oft nach einem Fehler der Festplatte. Nichts wird gespeichert. Code `storage_read_only`. Siehe [Die Daten auf einer anderen Festplatte halten](#die-daten-auf-einer-anderen-festplatte-halten-denis-storage-4100-experimentell). |
| N Benachrichtigungen konnten in der letzten Stunde nicht zugestellt werden | Der Empfänger lehnte sie ab, oder die Warnung war beim möglichen Senden schon zu alt. Sie werden aufgegeben, unter Einstellungen → Benachrichtigungen → Zustellungen aufgeführt und können von dort erneut gesendet werden. |
| Benachrichtigungen für einen Kanal warten seit N | Die älteste Meldung eines Kanals wartet seit mehr als 15 Minuten, weil der Empfänger nicht erreichbar ist oder sie nicht annimmt. Sie werden automatisch erneut gesendet. |
| N Benachrichtigungen wurden nicht eingereiht, weil zu viele warteten | Ein lange ausgefallener Kanal erreichte 1.000 wartende Meldungen (20.000 für alle Kanäle); die Warnungen sind weiterhin in der Konsole. |
| Agentenberichte (eine Dienstzeile) | Agenten sind angemeldet, aber seit 6 Stunden hat keiner berichtet. Hinweis. Die zwei Demo-Standorte zählen nicht. |
| Das Speichern von Geräten und Sichtungen (oder Ost-West-Verbindungen oder passiven DNS-Namen) in die Datenbank ist N-mal gescheitert | Ein Datenbank-Schreibvorgang scheiterte in den letzten 15 Minuten: Was damals gesehen wurde, ist nicht gespeichert. Prüfen Sie den freien Festplattenplatz und die Datenbank (auf PostgreSQL: Nimmt der Primärknoten Schreibvorgänge an?); das Dienstprotokoll nennt den Fehler. Solange Schreibvorgänge scheitern, wird die Dienstzeile **Datenbankschreibvorgänge** nach dem letzten ohne neuen Fehler gelaufenen Schreibvorgang beurteilt. |
| Das letzte Backup brauchte *Zeit* zum Kopieren der Datenbank, und das Write-Ahead-Log der Datenbank … wuchs inzwischen auf *Größe* (4.5.4) | Hinweis, SQLite. Das letzte Backup seit dem Start von DENIS dauerte 10 Minuten oder länger, oder die Datei `denis.db-wal` erreichte währenddessen 1 GiB. Die Aufzeichnung lief während der Kopie weiter; das Log wird danach zurückgeführt. Prüfen Sie den freien Platz: Das Log braucht ihn bei jedem Backup. Gezeigt, bis DENIS neu startet oder das nächste Backup schnell und klein ist. |
| Diese Mandanten konnten beim Start von DENIS nicht geladen werden und laufen nicht (4.6.1) | Ein MSP-Master mit Mandanten: Ein Mandant, dessen Datenbank oder Einstellungen beim Start nicht geöffnet werden konnten, läuft nicht, und seine Konsole und Agenten bekommen HTTP 503, bis DENIS neu gestartet wird. Das Protokoll sagt je Mandant warum (Code `tenants_not_loaded`). |
| Diese suspendierten Mandanten laufen nicht, weil ihre Datenbankdatei fehlt (4.10.1) | Ein suspendierter Mandant wird beim Start geladen, sodass seine zeitlich begrenzten Durchsetzungsaktionen trotzdem enden. Ist seine Datenbankdatei nicht da, legt DENIS keine leere an ihrer Stelle an: Legen Sie die Datei zurück oder schließen Sie die Festplatte an, auf der sie liegt, und starten Sie DENIS neu (Code `tenant_database_missing`). Sind die Daten endgültig weg, beginnen `denis tenant resume <id>` und ein Neustart mit einer leeren Datenbank. |
| DENIS konnte beim Start seinen Control Store … nicht anlegen (4.9.0, Code `control_store_not_durable`) | `control.db` konnte beim Start im Datenverzeichnis nicht angelegt werden (ein Ordner, in den DENIS nicht schreiben darf, seine Rechte). DENIS läuft weiter, aber jede Änderung an Operatoren, MSP-Kunden, Mandanten und dem MSP-Signaturschlüssel wird abgelehnt (`503 control_store_not_durable`), statt bis zum nächsten Neustart nur im Speicher gehalten zu werden. Geben Sie dem DENIS-Dienst Schreibzugriff auf sein Datenverzeichnis und starten Sie DENIS neu. Siehe [Mandantenfähigkeit](multi-tenancy.md#msp-operatorkonten). |
| Die industrielle Dekodierung ist auf diesem Sammler ausgeschaltet (4.6.2) | Ein Hinweis, kein Problem: Jemand hat sie unter *Einstellungen → Erfassung → Netzwerkschnittstelle → Erweitert → Industrieprotokolle* abgeschaltet oder DENIS mit `--industrial-decoding=false` gestartet. Industrieprotokolle werden nicht dekodiert, und die industriellen Regeln sehen nichts Neues; Verkehrszählung, LLDP und CDP sind nicht betroffen. Der Hinweis verlinkt die Einstellung und verschwindet, sobald das Dekodieren wieder an ist (Code `industrial_decoding_off`; `/metrics` `denis_industrial_decoding 0`). |
| Das Write-Ahead-Log der Datenbank … ist *Größe* (4.5.4) | Hinweis, SQLite. `denis.db-wal` ist jetzt 1 GiB oder größer. Es wird zurückgeführt, wenn nichts einen älteren Stand der Datenbank liest; bleibt es so groß, suchen Sie ein Programm, das die Datenbank offen hält (ein anderer `denis`-Befehl, ein Kopier- oder Backup-Werkzeug), und prüfen Sie den freien Platz. |
| Ein Teil der Datenbank konnte für diese Seite nicht gelesen werden | Die Zustandsseite konnte die Datenbankstatistik oder die Backup-Einstellungen nicht lesen. Alles andere wird weiterhin gezeigt; die Werte, die die Datenbank brauchen, sind leer. |
| *Auftrag*: die letzten N Versuche sind gescheitert | Ein periodischer Auftrag (Befunde, Stichproben zur Sicherheitslage, geplante Berichte, Dienstprüfung, Mandantengrenzen aus dem Control Store, Wartungseinstellung für Benachrichtigungen; Hinweis bei Schwachstellendaten, GeoIP-Datenbankaktualisierung, Entra-ID- und Intune-Import, Import des Schwachstellenscanners und seit 4.5 den Importen von Active Directory, Jamf Pro, Microsoft Defender, AWS, Azure und Google Cloud) ist dreimal in Folge gescheitert. Was er aktuell hält, stammt von seinem letzten abgeschlossenen Lauf. Der Fehler steht in der Warnung und unter **Hintergrundarbeit**. |
| Die Regel *X* ist eingeschaltet, aber diese Version von DENIS kann sie nicht ausführen (4.10.1) | Die Regel wurde von einer anderen Version gespeichert oder außerhalb der Konsole geändert, und ihre Bedingungen sind hier nicht gültig. Sie löst nichts aus. Öffnen Sie sie unter Regeln, korrigieren Sie, was der Editor nennt, und speichern Sie, oder schalten Sie sie aus. |
| Die Liste der Hardwareadressen, die als von mehr als einem Gerät genutzt markiert sind, kann nicht gelesen werden (4.10.1) | Die gespeicherte Einstellung ist beschädigt, oder die Datenbank hat nicht geantwortet. DENIS kann nicht sagen, welche Hardwareadressen geteilt werden, und lehnt daher jede Aktion ab, die ein Gerät anhand seiner Hardwareadresse benennt. Eine Aktion auf einen Switch-Port oder eine Adresse funktioniert weiterhin. Bleibt die Warnung, obwohl die Datenbank funktioniert, stellen Sie die Einstellung aus einem Backup wieder her. |
| Die gespeicherte Kopie einer Bedrohungsliste kann nicht gelesen werden (4.10.1) | Die gespeicherte Liste ist beschädigt. DENIS gleicht nichts mit dieser Liste ab; die anderen Listen funktionieren weiter. Aktualisieren Sie sie unter Einstellungen, Daten, Quellen für Bedrohungslisten. DENIS holt sie auch beim nächsten Nachsehen, alle 6 Stunden, von selbst neu. |
| Die Lernphase des gesamten Netzwerks ist seit … pausiert (4.10.1, Code `learning_paused`) | Jemand hat auf der Seite Regeln *Lernmodus neu starten* pausiert. Eine Pause hält den Countdown an, nicht die Stille: DENIS löst für kein Gerät eine Warnung aus, bis eine Person die Phase fortsetzt oder beendet. Nach 7 Tagen sagt das auch die Liste *Braucht Aufmerksamkeit* des Dashboards. |
| Der Hintergrundauftrag *X* ist N-mal in Folge gescheitert (4.5) | Einer der Aufträge, die Arbeitsaufgaben abgleichen oder verbundene Geräte zusammenführen, scheitert immer wieder. Der Fehler steht in der Warnung; das Dienstprotokoll hat mehr. |
| Der Hintergrundauftrag *X* läuft seit … ohne fertig zu werden (4.10.1) | Ein Lauf eines Hintergrundauftrags dauert mehr als sechs Stunden, sodass der Auftrag nicht erneut startet. Das Dienstprotokoll nennt, was er zuletzt tat; ein Neustart des DENIS-Dienstes startet ihn neu. |
| Passkeys sind auf dieser Konsole aus / Die gespeicherten Passkeys wurden für *alt* erstellt (4.5) | Beim Start gesagt und auf der Seite behalten: Die Anmelderichtlinie verlangt Passkeys, aber sie können bei diesem Start nicht verwendet werden (kein `--public-url` oder eine neue öffentliche Adresse). Auf Passkeys beschränkte Konten melden sich mit ihrem Passwort an, bis Passkeys wieder funktionieren; `denis user reset-passkeys <name>` entfernt die alten Passkeys eines Kontos. Seit 4.7.0 auch, wenn die Passkey-Richtlinie aus ist, aber die Richtlinie *zweiter Schritt erforderlich* Konten erfasst, deren einziger zweiter Schritt ein Passkey ist (keine Authenticator-App): Sie melden sich nur mit ihrem Passwort an, solange Passkeys aus sind. Auch ein Konto, dessen Authenticator-App nicht gelesen werden kann, wird gezählt (DENIS kann nicht erkennen, dass es eine hat). Nur ein Hinweis; die Anmeldung verhält sich wie bisher. |
| Diese Datenbank ist älter als die, die diese Installation zuletzt betrieb (4.5) | Beim Start wurde eine Wiederherstellung aus einer älteren Kopie erkannt (siehe oben). 30 Tage gezeigt. |
| Der Bereitschaftsknoten *Host* läuft mit DENIS *Version* … (4.5) | Der Bereitschaftsknoten eines PostgreSQL-Paars kann das Schema der Datenbank nicht öffnen und würde nicht übernehmen. Aktualisieren Sie ihn. |
| Der Export nach *Ziel* hat seit *Alter* nicht funktioniert / Die gespeicherten SIEM-Exporteinstellungen bestehen die Prüfungen dieser Version nicht (4.5) | Der SIEM- oder OpenObserve-Export ist seit 15 Minuten gescheitert, oder seine gespeicherten Einstellungen bestehen eine Prüfung dieser Version nicht (der Export läuft wie eingerichtet weiter). |
| Die gespeicherten Einstellungen des SIEM-Exports können nicht gelesen werden (4.11.0) | DENIS kann nicht lesen, was gespeichert ist, also wird nichts gesendet. Das wird sofort gezeigt, auch wenn der Export aus war. Geben Sie die Einstellungen erneut ein und speichern Sie sie. |
| Die lokale TLS-Zertifizierungsstelle in *Verzeichnis* kann nicht gelesen werden (4.5) | `ca.pem`/`ca.key` sind da, lassen sich aber nicht öffnen; sie werden nicht von selbst ersetzt (Agenten binden sie fest). Stellen Sie sie wieder her, oder löschen Sie beide, um eine neue zu erzeugen. |
| N Geräte wurden aus der Datenbank gelöscht, während die Erkennung sie noch führte / N Geräte … wurden entfernt (4.5, Hinweis) | Das laufende Geräteregister verwarf Zeilen, die die Datenbank nicht mehr hatte, oder der Alterungsdurchlauf eines fast vollen Standorts entfernte Geräte, auf die nichts verwies. Wieder gesehen, kommen sie als neue Geräte zurück. |
| Berichte dieser Agenten gingen verloren / Entfernte Agenten verwarfen N Verbindungsdatensätze / Zwei Sammler melden sich als derselbe Agent (4.5) | Eine Lücke in der Berichtsfolge eines Agenten (seit 4.5.4 aus dem Stapelverzeichnis gelesen, sodass ein Neustart des Masters sie nicht löscht; einen Tag mit der Zahl der Berichte und dem Alter der letzten Lücke gezeigt), Datensätze, die seine vollen Puffer verdrängten, während der Master sie nicht annehmen konnte, oder zwei Prozesse mit einer Agenten-ID (eine geklonte Maschine). |
| Berichte dieser Standorte wurden auf diesem Master unterbrochen / scheiterten jedes Mal und wurden beiseitegelegt / wurden von diesem Master abgelehnt (4.5.4) | Ein Teil oder alles eines von einem entfernten Standort gesendeten Berichts ist nicht in dieser Datenbank. Jede Warnung nennt die Standorte mit einer Zahl und dem Alter des neuesten Falls, einen Tag lang; **Standorte** führt jeden Fall der letzten 7 Tage mit Zeitspanne und Grund auf. Siehe [Lücken in dem, was ein entfernter Standort berichtet hat](#lücken-in-dem-was-ein-entfernter-standort-berichtet-hat). |
| DENIS konnte diese Switches N-mal in Folge von diesem Server nicht lesen (4.6.0) | Drei oder mehr aufeinanderfolgende Versuche, einen eingeschalteten Switch zu lesen, sind gescheitert. Dieser Server bekommt keine Antwort; das sagt nicht, dass der Switch unten ist. Prüfen Sie Adresse, SNMP-Zugangsdaten und die Route von diesem Server ([Fehlerbehebung](troubleshooting.md)). |
| Die gespeicherte Adresse dieser Integrationen enthält einen Benutzernamen oder ein Passwort: … (4.10.0, Code `address_with_credentials`) | Die Integration wurde gespeichert, bevor DENIS eine solche Adresse ablehnte. Sie funktioniert weiter. Öffnen Sie jede unter *Einstellungen*: Die Adresse wird ohne diesen Teil gezeigt. Geben Sie die Zugangsdaten in die dafür vorgesehenen Felder ein, speichern Sie und ändern Sie das Passwort, weil frühere Backups und Kopien es enthalten können. |
| N von DENIS über einen nicht mehr verwendeten Weg ausgeführte Aktionen haben keine Endzeit (4.7.0, Code `nac_no_end`) | Zwei Arten von Datensätzen, die kein Auftrag beendet: Ablauf- und Abgleichauftrag lassen sie, sodass nur eine Person sie beenden kann. Switchports, die die erste Portsteuerung (4.0 und 4.1) abgeschaltet hat, und Sperren über die eigene Sperranfrage eines Connectors (bis 4.6, in der Liste als „Alte Sperranfrage“ markiert). Der Hinweis zählt die noch geltenden Datensätze nach Art und Connector. Heben Sie Portaktionen unter *Netzwerk* → *Reaktion* → *Derzeit von DENIS blockiert* auf; wo DENIS das nicht mehr kann (der Switch wurde entfernt, hat keine Schreib-Zugangsdaten oder eine andere Adresse, oder der Port wurde umbenannt), schließen Sie den Datensatz mit *Von Hand gelöst*. Sperren der alten Sperranfrage werden seit 4.9.0 am Gerät von Hand aufgehoben und dann mit *Von Hand gelöst* geschlossen. Der Hinweis direkt davor in der Liste, „N Durchsetzungsaktionen von DENIS sind in Kraft“ (Code `nac_ports_disabled`), zählt jede geltende Aktion jeder Art und endet, wenn jede endet. |
| Datensatz N: DENIS kann die durch eine alte Sperranfrage über … gesetzte Sperre von … nicht aufheben / hebt sie nicht mehr auf (4.9.0, Codes `nac_old_row_manual_release`, `nac_old_row_connector_gone`, `nac_old_row_no_target` und `nac_old_row_other_destination`) | Eine Warnung je Datensatz (höchstens zehn), den die Startprüfung von 4.9.0 noch in Kraft fand und den DENIS nicht aufhebt: Seit 4.9.0 hebt es keinen davon auf (`nac_old_row_manual_release`; UniFi-Client-Sperren werden stattdessen in gewöhnliche Aktionen umgewandelt), und drei Fälle nennt es für sich: Der Connector wurde entfernt oder ist eine Art, die diese Version nicht kennt (`nac_old_row_connector_gone`), der Datensatz sagt nicht, was gesperrt wurde (`nac_old_row_no_target`), oder ein UniFi-Datensatz nennt einen anderen Controller oder Standort als der Connector jetzt oder sagt nicht, welchen (`nac_old_row_other_destination`: Entfernen Sie die Sperre auf dem Controller und Standort, wo sie gesetzt wurde). Entfernen Sie die Sperre am Gerät von Hand (der von DENIS angelegte Eintrag hat einen Namen oder Kommentar, der mit `DENIS` beginnt) und schließen Sie dann den Datensatz unter *Netzwerk* → *Reaktion* → *Derzeit von DENIS blockiert* mit *Von Hand gelöst* (Passwort, Grund und Haken). Die Warnung verschwindet, wenn der Datensatz geschlossen ist. Siehe [Aktionen ohne Endzeit](enforcement.md#aktionen-ohne-endzeit-470). |
| Switch-Ablesungen sind verspätet (4.6.0) | Die neueste geplante Ablesung eines Switches begann mehr als zwei Intervalle nach Fälligkeit. Die Switches werden nacheinander gelesen, sodass ein langsamer oder stummer die anderen verzögert. |
| Die Verkehrszähler von … wurden bei einigen Ablesungen weggelassen (4.6.0) | Bei mindestens 3 der letzten 12 Ablesungen eines Switches brauchten die Zähler länger als ihre 5 Sekunden und wurden übersprungen. Portliste und Topologie wurden trotzdem gelesen. |
| … bietet keine Verkehrszähler, die DENIS verwenden kann (4.6.0) | Port-Zustand ist an, und die neueste Ablesung des Switches fand gar keinen Byte-Zähler (weder 64- noch 32-Bit). Ein Port, dessen einzige Zähler 32-Bit sind und für seine Geschwindigkeit bei diesem Intervall zu klein, sagt in seiner eigenen Zeile „Von diesem Switch nicht angeboten“, ohne diese Warnung. |
| … wird nicht gelesen: *Grund* (4.6.0) | Der neueste Versuch aus dem letzten Intervall wurde durch eine Richtlinie dieser Installation nicht erlaubt (die Richtlinie für ausgehende Verbindungen des Mandanten). |
| Dienstprüfungen (4.6.0, Codes `checks_job_stalled`, `checks_late`, `checks_icmp_not_permitted`, `checks_store_failing`; Hinweis: `checks_passive_only`, `checks_near_limit`) | Der Auftrag hat seit Minuten keinen Durchlauf beendet; Prüfungen laufen verspätet; dieser Server darf kein Ping senden (geben Sie dem Dienst `CAP_NET_RAW` oder setzen Sie `net.ipv4.ping_group_range`); die Prüfungen können nicht aus der Datenbank gelesen werden; dieser Server wurde rein passiv gestartet; 90 oder mehr von höchstens 100 Prüfungen sind gelistet. Jeder ist in [Dienstprüfungen](service-checks.md#zustandswarnungen-der-dienstprüfungen) erklärt. |
| Konfigurationsänderungen (4.6.0, Codes `config_partial`, `config_read_failing`; Hinweis: `config_not_supported`) | Nur ein Teil der Konfigurations-Zeitstempel eines Switches konnte gelesen werden; sie konnten mehr als 3 Ablesungen lang nicht gelesen werden; der Switch bietet keine. Nichts Ungelesenes wird verglichen. Siehe [Konfigurationsänderungen](config-changes.md#zustandswarnungen-und-zustände). |

Diese Zeilen der Zustandsseite werden von den Prüfungen und der Konfigurationsüberwachung selbst erzeugt und auf der Zustandsseite wie in der Konsole gezeigt; ihre Codes ändern sich nicht. Die anderen in 4.6.0 neuen Warnungen tragen ebenfalls einen stabilen `code` (seit der 4.6.0- Überprüfung): `switch_unreadable`, `switch_reads_late`, `switch_counters_skipped`, `switch_counters_not_offered`, `switch_not_allowed`, `db_migrated_without_copy`, `backup_copy_heavy`, `db_wal_large`, `east_west_capped`, `passive_dns_capped`, `flows_unchecked`, `nac_unlisted_moves`, `nac_ports_disabled`, `nac_no_end` (4.7.0), `nac_old_row_connector_gone` und `nac_old_row_no_target` (4.9.0), `nac_plain_credentials`, `nac_invalid_config`, `address_with_credentials`, `msp_mirror_not_sending` und `storage_read_only` (4.10.0), `agent_batch_interrupted`, `agent_batch_set_aside`, `agent_batch_refused`, `agent_batches_dropped`, `agent_batches_lost`. Die Probleme des Computers (4.8.0) sind `host_clock_unsynchronised`, `host_capture_not_reading`, `host_swap_pressure`, `host_backup_space_low` , `host_restart_wanted` (Hinweis) und `host_figures_old` (4.10.1); siehe [Probleme des Computers in der Zustandsseite](#probleme-des-computers-in-der-zustandsseite-480). Ein Skript vergleicht den Code, nie den Satz.

Eine Person, die nur einige Standorte lesen darf, sieht die Warnungen, die Agenten nennen (verlorene, unterbrochene,
beiseitegelegte, abgelehnte oder am Standort aufgegebene Berichte, verworfene Verbindungsdatensätze, zwei Sammler als ein Agent), nur für diese Standorte;
die anderen werden weggelassen, nicht gezählt. Die Zahl der Zustandsänderungen der Durchsetzung außerhalb der Zustandstabelle von DENIS wird auf
der Zustandsseite gezeigt, aber nicht für das Menüabzeichen gezählt.

**Zustandstabellen.** Für jeden Status, den DENIS führt (eine Durchsetzungsaktion, die Aktualisierungsmarkierung, ein Autopilot-Vorschlag, ein Identitätsvorschlag, das Senden eines Hinweises, eine Arbeitsaufgabe, ein Mandant, eine Meldung in der Zustellwarteschlange), gibt es die erlaubten Änderungen in einer Tabelle. Seit 4.7.0 wird eine Durchsetzungsaktion nicht durch eine Änderung vorwärtsbewegt, die ihre Tabelle nicht aufführt: Nichts wird geschrieben, und das Protokoll sagt das mit dem Code `unlisted_move`. Ein Aufheben, ein Ablauf oder eine Prüfung, die die Änderung weg findet, wird nie abgelehnt; steht sie nicht in der Tabelle, wird sie geschrieben, im Zustandsprotokoll der Aktion markiert und wie bisher auf der Zustandsseite gezählt. Seit 4.10.1 folgen Autopilot-Vorschläge, Identitätsvorschläge, Hinweise, Arbeitsaufgaben und Mandanten derselben Regel: Eine Änderung, die ihre Tabelle nicht aufführt, wird abgelehnt und mit diesem Code protokolliert. Die Aktualisierungsmarkierung ist die Ausnahme: Eine nicht aufgeführte Änderung wird geschrieben und als `error` protokolliert, weil eine Ablehnung dort eine Aktualisierung oder eine Rückkehr zur früheren Version auf halbem Weg anhalten könnte. Zum Nachsehen: `grep unlisted_move` im Dienstprotokoll (`journalctl -u denis` unter Linux). Eine Meldung in der Zustellwarteschlange wurde schon durch die Datenbankanweisungen selbst nur entlang ihrer Tabelle bewegt; seit 4.7.0 kann eine gerade gesendete Meldung nur vom sendenden Knoten aufgegeben werden (in einem Paar kann ein Knoten, dessen Anspruch vom anderen übernommen wurde, dessen Senden nicht mehr beenden).

**Hintergrundarbeit** (unten auf der Zustandsseite, eingeklappt) führt jeden periodischen Auftrag mit seinem letzten abgeschlossenen Lauf,
seinem letzten Versuch und letzten Fehler auf; jede Dienstzeile mit Status und letzter guter Zeit; und jede überwachte Aufgabe
mit Zustand, Neustarts und letztem Fehler. Die periodischen Aufträge halten ihre Aufzeichnung in der Datenbank (Einstellungen `jobrun.<job>`),
sodass sie einen Neustart übersteht. Kann die Zustandsseite selbst nicht gelesen werden (`/api/system` scheitert), sagt die Seite „Die Zustandsseite konnte
nicht gelesen werden“ mit dem Grund, und das Menüabzeichen zeigt **!**, statt die letzte gute Seite zu behalten.

Diese Warnungen verschwinden, wenn die Ursache aufhört. Ein Neustart löscht die Zähler (nicht die Ursache).

## Switches lesen (Port-Zustand, 4.6.0)

Der Port-Zustand ist experimentell; was er liest und zeigt, steht unter [Switches](switches.md#portzustand-datenverkehr-fehler-und-neustarts-experimentell-460).
Für die Person, die DENIS betreibt:

* **Die Tabelle *Switch-Ablesungen* der Zustandsseite** hat eine Zeile je Switch der Liste: seinen Port-Zustand (an, aus oder
  für einen Switch von vor 4.6.0 nicht entschieden), die letzte und letzte gute Ablesung, wie spät die neueste geplante begann,
  Fehlschläge in Folge, die benötigte Zeit, was aus den Zählern wurde (gelesen, teilweise, übersprungen, nicht angeboten, noch
  nicht fällig, aus), die abgefragten Ports und die letzten 24 Stunden (gescheitert, übersprungen, nicht erlaubt). Sie wird aus einer Zeile je
  Leseversuch eines Switches gebaut (Tabelle `switch_polls`), geschrieben für jeden Switch mit Port-Zustand an oder aus. Sie sagt, wie
  dieser Server beim Lesen des Switches abschneidet, nie ob der Switch funktioniert.
* **Das Lesebudget.** Die Switches werden nacheinander gelesen, eine Sperre je Switch (das erneute Lesen einer Portaktion wartet auf
  dieselbe Sperre). Die Zähler werden innerhalb der Ablesung des Switches gelesen, direkt nach seiner Portliste, mit einer Zeitgrenze von
  5 Sekunden für alle und einem erneuten Versuch je Anfrage; läuft sie ab, sind die Zähler bei dieser Ablesung „übersprungen“, und
  der Rest des Switches wird wie immer gelesen. Sie werden nur gelesen, wenn die letzte Messung eines Ports mindestens 4 Minuten alt ist,
  sodass ein **Jetzt lesen** direkt nach einer geplanten Ablesung oder ein Intervall von 60 Sekunden keine zweite Messung hinzufügt. Die
  5 Sekunden und die 4 Minuten sind in 4.6.0 fest.
* **Zurückweichen.** Ein Switch, der drei geplante Ablesungen in Folge scheiterte, wird nur jedes zweite Intervall gelesen, bis eine
  Ablesung gelingt; ein erfolgreiches **Jetzt lesen** setzt ihn sofort auf den normalen Plan zurück. Eine Ablesung, die die Richtlinie für ausgehende Verbindungen
  des Mandanten nicht erlaubt, schreibt höchstens eine Zeile „nicht erlaubt“ je Intervall.
* **Hochverfügbarkeit.** Nur der aktive Knoten liest Switches; ein Knoten, der seine Lease verliert, während ein Switch antwortet, schreibt
  nichts von dieser Ablesung.
* **Zusätzliche Ablesungen (4.6.0).** Mit Port-Zustand an fragt eine Ablesung auch nach Prozessor-, Speicher- und PoE-Werten und, mit eingeschalteter
  Konfigurationsüberwachung eines Cisco-Switches, nach drei Zeitstempeln. Sie laufen in einer eigenen Phase mit 3-Sekunden-Grenze,
  die innerhalb der Zeit liegt, die die Zähler schon hatten (sodass die Sperre je Switch nicht länger als zuvor gehalten wird), ein erneuter Versuch
  je Anfrage, und jede Tabelle auf 256 Zeilen begrenzt. Haben die Zähler ihre ganze Zeit verbraucht, werden die Zusätze bei dieser
  Ablesung übersprungen („nicht bekannt“, nie 0 %). Sie lassen die Ablesung nie scheitern. Siehe [Switches](switches.md#gerätewerte-prozessor-speicher-laufzeit-460).
* **Die stündliche Verdichtung** läuft im stündlichen Aufbewahrungszyklus auf dem aktiven Knoten, höchstens 48 Stunden je Switch und Durchlauf. Ein Fehlschlag wird ins Protokoll geschrieben und in der nächsten Stunde erneut versucht; die von ihr abgedeckten Rohstichproben bleiben, bis sie gelingt. Sind gespeicherte Stunden (von Ports oder Dienstprüfungen) neuer als die Uhr dieses Computers, weist eine Zeile im Protokoll darauf hin, die Uhr zu prüfen, und die Verdichtung läuft ab der neuesten Stunde vor der Uhr weiter. Von den neueren Stunden werden diejenigen, deren Rohstichproben noch aufbewahrt werden, entfernt und neu summiert, wenn ihre Zeit kommt; die anderen bleiben, sodass eine nachgehende Uhr keinen Verlauf verliert.
* **Metriken**: `denis_switch_read_fail_streak` und `denis_switch_read_lag_seconds`, siehe
  [DENIS selbst überwachen](#denis-selbst-überwachen-prometheus).
* **Backup und Wiederherstellung.** Die Tabellen des Port-Zustands (`port_samples`, `port_last`, `switch_polls`,
  `infra_conditions` und seit 4.6.0 `port_link_changes`, `poe_ports`, `port_hourly`, `switch_hourly`) sind Teil der Datenbank und jedes Backups; sie enthalten keine Zugangsdaten (der Fehlertext einer
  Ablesung wird ohne Geheimnisse gespeichert). Die SNMP-Communitys und SNMPv3-Passwörter werden wie die anderen
  Integrationsgeheimnisse aus Backups weggelassen: Geben Sie sie nach einer Wiederherstellung erneut ein, sonst scheitern die Ablesungen dieser Switches, und „nicht lesbar“
  öffnet nach drei davon (Vermutung, was ein Betreiber sieht; nicht erprobt). Der wiederhergestellte Verlauf endet zum Zeitpunkt
  des Backups: Ist die Lücke länger als drei Intervalle (mindestens eine Stunde), zeigt die erste Ablesung nach der Wiederherstellung
  „Nicht bekannt: zu lange seit der vorherigen Ablesung“ statt eines Mittelwerts darüber, und die Ablesung danach wird wieder
  gemessen. Die Bedingungen sind wie zum Zeitpunkt des Backups und werden ab der nächsten Ablesung neu beurteilt.
* **Alle Daten löschen** löscht die vier Tabellen mit dem restlichen Geräteregister; das Entfernen eines Switches aus der Liste löscht seine
  Zeilen; das stündliche Aufräumen behält die [Frist des Portverlaufs](#aufbewahrung).
* **Zurückgehen.** Schema V66 behält die Kompatibilitätsuntergrenze: Auf SQLite öffnet ein Build, der die Untergrenze kennt, aber bei V65 aufhört,
  eine Datenbank mit den Port-Zustandstabellen, wie sie ist, und lässt sie und ihre Zeilen in Ruhe, sodass das Zurückgehen ein Programmtausch ist und der
  Verlauf für die nächste Aktualisierung noch da ist ([Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)).
  Auf PostgreSQL lehnt ein Build unter der Schemanummer der Datenbank sie in 4.6.0 ab, egal was die Untergrenze sagt, und der Rückweg
  ist der vor der Aktualisierung erstellte Dump. Um die Tabellen von Hand zu entfernen, siehe [V66 zurückrollen](#v66-zurückrollen) und, für die späteren Tabellen, [V68](#v68-zurückrollen).

## Dienstprüfungen und Konfigurationsänderungen (4.6.0, experimentell)

Beide sind experimentell und aus, bis ein Administrator eine Prüfung hinzufügt oder die Überwachung für einen Switch einschaltet. Was sie tun, steht unter
[Dienstprüfungen](service-checks.md) und [Konfigurationsänderungen](config-changes.md). Für die Person, die DENIS betreibt:

* **Hochverfügbarkeit.** Nur der aktive Knoten führt Prüfungen aus, liest die Switches und löst ihre Hinweise aus. Ein Ergebnis, das
  eintrifft, nachdem ein Knoten seine Lease verloren hat, wird verworfen, nicht geschrieben.
* **Rein passiv.** Ein mit `--passive-only` gestarteter Server führt keine Prüfungen aus (die Zustandsseite sagt das); er liest weiterhin einen Switch, den
  ein Administrator eingerichtet hat, und diese Ablesung trägt die Konfigurations-Zeitstempel, wenn die Überwachung an ist.
* **Was eine Prüfung sendet.** Nur an die gelisteten Ziele, von den eigenen Adressen dieses Servers, siehe
  [Sicherheit](security.md#dienstprüfungen-460-experimentell). Planen Sie eine Firewall-Regel für ICMP, die gelisteten TCP-Ports und DNS
  von diesem Server, wenn Sie ausgehenden Verkehr filtern.
* **Backup und Wiederherstellung.** Die Tabellen der Prüfungen (`check_runs`, `check_state`, `check_hourly`) und der Konfigurationsänderungen
  (`config_state`, `config_events`) sind Teil der Datenbank und jedes Backups. Die Liste der Prüfungen ist eine Einstellung
  (`checks.list`) und Teil der Einstellungen; die industrielle Einstellung ist `checks.ot_policy`. Kein Passwort, Geheimnis und keine
  Konfiguration ist darin. Nach einer Wiederherstellung laufen die Prüfungen ab ihrer nächsten Fälligkeit wieder, und die erste Ablesung
  der Konfiguration eines Switches nach einer Wiederherstellung ist wieder eine erste (sie erzeugt kein Ereignis).
* **Alle Daten löschen** löscht die Tabellen beider; das Entfernen einer Prüfung oder eines Switches löscht seine Zeilen.
* **Zurückgehen.** Die Schemas V68, V69, V70, V71 und V72 behalten die Kompatibilitätsuntergrenze: Ein 4.6.0-Build, der sie nicht kennt,
  nutzt eine solche Datenbank, wie sie ist, und lässt die neuen Tabellen, Spalten und Indizes in Ruhe (siehe [Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)).
  Um sie von Hand zu entfernen: [V72](#v72-zurückrollen), [V71](#v71-zurückrollen), [V70](#v70-zurückrollen), [V69](#v69-zurückrollen), [V68](#v68-zurückrollen).

## Ist es Ihre Verbindung oder DENIS?

Die Symbolschaltfläche neben **Jetzt scannen** in der Kopfzeile öffnet einen 10 bis 20 Sekunden langen **Test der
Verbindungsstabilität**, keinen Geschwindigkeitstest. Er misst Paketverlust, Jitter und Latenz auf zwei Strecken zugleich: der
eigenen Verbindung dieses Browsers zu DENIS und der eigenen Verbindung von DENIS zu Ihrem Gateway oder einem öffentlichen Resolver
(Ihre Wahl, in den Einstellungen des Tests; wählen Sie „nur Gateway“ in einem Netz ohne Internetzugang). Weil beide Strecken gemessen werden, kann das Ergebnis sagen, *welche Seite* instabil war, nicht nur, dass
etwas instabil war.

Das Ergebnis bewertet die Verbindung getrennt für das Surfen im Web, einen Videoanruf und 1080p-/4K-Streaming: Jedes hat eine andere Toleranz für Verlust und Jitter, sodass eines oft gut ist, während ein anderes grenzwertig oder schlecht ist, jeweils mit der konkreten Zahl, die es ausgelöst hat. Es sagt auch, ob die eigene jüngste Netzwerkaktivität von DENIS (ein Sweep oder Scan) sich mit dem Test überschnitten und ihn messbar verschlechtert, keine Wirkung gehabt oder gar nicht stattgefunden hat (auch ein Sweep, der beim Beginn des Tests bereits lief, zählt): die Frage, für die diese Funktion da ist. Jedes Ergebnis wird gespeichert und auf der Zustandsseite mit kurzem Verlauf gezeigt, sodass mit der Zeit ein Muster über Tests sichtbar wird (ein Sweep korreliert immer mit Problemen, etwa).

## Eine Behebung verfolgen: Arbeitsaufgaben

Ein Befund oder ein Eintrag der Top-Risiken kann in eine **Arbeitsaufgabe** verwandelt werden (*Behebung verfolgen…*, aus dem Gerätefeld oder der Seite Befunde): ein Verantwortlicher, ein Status, ein Fälligkeitsdatum und Notizen sowie optional ein verknüpftes Jira- oder ServiceNow-Ticket (DENIS kann es anlegen, oder Sie verknüpfen ein bestehendes von Hand). Wurde ein Ticket angelegt, aber seine Antwort ging verloren, findet und verknüpft der nächste Versuch dieses Ticket, statt ein zweites anzulegen (seit 4.10.1). DENIS bestätigt die Behebung selbst, durch eine von drei Methoden, je nachdem, was für den Befund sinnvoll ist: erneutes Scannen des Geräts, Prüfen, dass der zugrunde liegende Datensatz einfach weg ist, oder Beobachten, dass es für eine festgelegte Zahl von Stunden keinen weiteren passenden Kontakt gab (standardmäßig 24, von einem Administrator änderbar), während das Gerät online bleibt. Eine bestätigte Behebung wird 30 Tage beobachtet und öffnet sich automatisch wieder, wenn das Problem zurückkehrt.

Eine aus den *Zugehörigen Befunden* eines [Vorfalls](incidents.md#zugehörige-befunde) erstellte Arbeitsaufgabe merkt sich, aus welchem Vorfall sie
verfolgt wurde („Aus Vorfall #12“, ein Link), und behält das, auch wenn der Vorfall später gelöst wird oder veraltet; eine
aus der Seite Befunde oder einem Gerätefeld erstellte hat keinen.

## Was DENIS tut, während eine Funktion aus ist (4.6.2)

Eine ausgeschaltete oder unbeschäftigte Funktion tut im Hintergrund nicht mehr als einen kurzen Blick ab und
zu. Gemessen mit einem Test, der die Hintergrundaufträge einer neuen Installation (kein Kanal, kein Switch, keine Durchsetzungsaktion, Autopilot aus, keine MSP-Verbindung) zehn simulierte Minuten lang laufen lässt: etwa 420 Datenbankzugriffe statt etwa 1.640
(verifiziert durch den Test `idle_cost_tests`; er scheitert, wenn ein Auftrag wieder betriebsamer wird). Was Sie bemerken können:

| Auftrag | Im Leerlauf | Wann er zu arbeiten beginnt |
|---|---|---|
| Benachrichtigungen | die wartenden Hinweise werden trotzdem gesendet; die Geräteliste wird nur gelesen, wenn ein Kanal neue Warnungen hat | unverändert |
| Zustell-Postausgang | ein leerer Postausgang wird einmal pro Minute statt alle 5 Sekunden angesehen | sofort, wenn DENIS eine Meldung einreiht; ein wartender Wiederholungsversuch behält die 5 Sekunden |
| Zeitlich begrenzte Durchsetzungsaktionen | ohne Aktion im Protokoll ein Lesen alle 30 Sekunden und kein Schreiben (4.7.0; vorher alle 10 Sekunden) | der Auftrag wird geweckt, wenn eine Aktion ein Ende oder ein früheres bekommt, und schläft bis zum frühesten Ende; eine Aktion endet innerhalb von 10 Sekunden nach Fälligkeit, höchstens 30 |
| Autopilot (aus) | das Aufräumen läuft einmal pro Stunde statt jede Minute | wieder jede Minute, solange noch ein früherer Vorschlag offen, zurückgestellt oder genehmigt ist, sodass er weiterhin rechtzeitig endet |
| Antworten vom Autopilot-Telefon (ntfy) | einmal pro Minute abgefragt, solange Autopilot aus ist oder kein gekoppelter ntfy-Kanal genehmigt | alle 5 Sekunden, sobald einer es tut |
| Switch-Abfragen | ohne gelisteten Switch ein Lesen der Liste alle 30 Sekunden und ein voller Durchlauf alle 10 Minuten | ein in der Liste gespeicherter Switch wird beim nächsten Durchlauf gelesen |
| MSP-Verbindung | ohne Verbindung oder bei ausgeschalteter wird die Verbindung alle 10 statt 2 Sekunden gelesen | eine Kopplung in der Konsole verbindet sofort, eine aus der Kommandozeile innerhalb von 10 Sekunden |

## Wie groß kann eine Installation sein?

Auf einem Laptop gemessen (8 Kerne, SQLite, Release-Build, ein synthetischer Standort), nicht auf einem Server und ohne echte Browser, lesen Sie es also als Größenordnung:

| Geräte in einer Datenbank | Gleichzeitige Konsolenbenutzer | Ergebnis |
|---|---|---|
| bis 10.000 | bis 4 | komfortabel: Der 2-Sekunden-Schreibzyklus ist in unter 0,2 s fertig, und Konsolenseiten antworten in deutlich unter einer Sekunde |
| bis 1.000 | 16 | komfortabel |
| 10.000 | 16 | der Schreibzyklus dauert bis 1,9 s (der ganze Zyklus) und Seiten bis 1,3 s |
| 50.000 | 1 gelegentlicher Benutzer | der Schreibzyklus dauert 1,1 s, höchstens 1,9 s; mit vier Benutzern fällt er zurück. Nicht unterstützt |

Diese Werte stammen aus der Zeit vor 4.10.1, als alle Arbeit sich eine Datenbankverbindung teilte: Eine langsame Seite (eine Geräteliste bei
50.000 Geräten dauert 0,25 bis 0,45 s, ein Bericht bis 1,5 s) hielt die Schreibvorgänge dahinter auf. Die Engine selbst war nicht die Grenze. Seit
4.10.1 haben die Lesevorgänge für Listen und Einzelansichten ihre eigene Verbindung (oben), sodass sie die Schreibvorgänge nicht mehr aufhalten; die
Tabelle wurde nicht neu gemessen. Ein Pool aus mehreren Leseverbindungen ist nicht gebaut (ein Prototyp im Testaufbau hielt den Schreibzyklus mit 16
Benutzern bei 50.000 Geräten bei 0,3 bis 0,4 s). Getrennte Datenbanken (eine je Mandant) haben getrennte Verbindungen; mehrere Standorte in einer
Datenbank wurden nicht gemessen.

**Mit laufender Erfassung (4.5.1).** Eine zweite Messreihe ließ die ganze Kette gleichzeitig auf demselben Laptop laufen: synthetischer Verkehr von 35.000 Frames pro Sekunde, der Detektor, der 2-Sekunden-Schreibzyklus und lesende Konsolen (einzelne Läufe von 60 Sekunden auf einer beschäftigten Maschine, sodass Unterschiede unter etwa 30 % Rauschen sind):

| Geräte | Lesende Konsolen | Längster Schreibzyklus | Geräteliste (95. Perzentil) | Speicherspitze |
|---|---|---|---|---|
| 20.000 | 0 / 4 / 16 | 0,6 / 1,1 / 1,9 s | - / 0,26 / 0,53 s | 0,6 / 1,2 / 1,4 GB |
| 30.000 | 0 / 4 / 16 | 0,9 / 1,2 / 2,3 s | - / 0,35 / 0,79 s | 0,8 / 1,9 / 2,0 GB |

In keinem dieser Läufe ging ein Frame verloren. Vor 4.5.1 war der längste Schreibzyklus bei diesen Größen 3,3 bis 3,9 s, weil er hinter langen Schreibvorgängen von Verbindungen und passiven DNS-Namen und hinter dem periodischen Speichern des Detektors wartete; diese gehen jetzt in kleinen Schritten in die Datenbank. Bei 149.000 Frames pro Sekunde und 50.000 Geräten wurde derselbe Aufbau mit 4.5.1 nicht wiederholt und ist aus den 4.5.0-Werten zu lesen, wo er dort ins Stocken geriet. **Verifiziert bis 30.000 Geräte bei 35.000 Frames pro Sekunde. Lesen Sie es als die größte Größe, für die gezeigt wurde, dass eine SQLite-Installation auf diesem Laptop damit zurechtkommt; darüber ist nichts gemessen.** Die lesenden Konsolen dieses Tests laden bei jedem Aufruf die ganze Geräteliste, wie eine ungedeckelte Konsole, und jede Dekodierung ist groß: Planen Sie 2 GB oder mehr Speicher für 30.000 Geräte mit mehreren Personen in der Konsole. Die Status- und Risikoaufrufe der Konsole, die 4.5.1 liest, ohne jedes Gerät zu dekodieren, bleiben in einem getrennten Test nur des Servers bei etwa 0,1 bis 0,3 GB.

**Was diese Tabelle ist, in klaren Worten.** Sie stammt aus einem synthetischen Testaufbau, nicht aus einem echten Netz, und die Zahlen sind eine Orientierung, kein Versprechen:

* Der Verkehr sind **erzeugte, an den Erfassungsarbeiter übergebene Frames**. Keine Netzwerkkarte, kein Treiber und kein Kernel waren beteiligt, sodass „kein Frame ging verloren“ heißt, dass *innerhalb von DENIS* kein Frame verloren ging. Verlust im Kernel oder Treiber auf einer echten Schnittstelle wird nicht gezählt: Der Aufbau hat nur die eigenen Softwarezähler von DENIS.
* Die **DNS-Beobachtungen werden vor dem Detektor eingespeist**, nicht aus Paketen geparst.
* Die **lesenden Konsolen rufen den Speicher direkt auf, nicht über HTTP**. In ihrer Zeit steckt kein Webserver, TLS, keine Anmeldung und kein Browser, sodass echte Seiten langsamer als die Werte sind.
* **„Längster Schreibzyklus“ ist die Zeit des Datenbank-Schreibvorgangs selbst** (`FlushPlan::write`, der Schritt, der die geänderten Geräte speichert), nicht der ganze Zyklus mit Detektor und Stichproben darum.
* Jede Zelle ist ein **einzelner Lauf von 60 Sekunden** auf einem Laptop, der anderes tat. Unterschiede unter etwa 30 % sind Rauschen; lesen Sie nicht eine Zelle gegen eine andere als Trend.

**PostgreSQL ist keine Beschleunigung für einen Standort.** Es bleibt die Wahl für Hochverfügbarkeit. Das Schreiben eines geänderten Geräts ist ein
Rundlauf, und PostgreSQL schreibt einmal je Block fest: Der Schreibzyklus (`FlushPlan::write`) übergibt die geänderten Geräte dem Speicher
in Blöcken von bis zu 500 (`save_assets_batch`), und PostgreSQL schreibt jeden Block als eine Transaktion fest (etwa 4 ms je
Rundlauf gegenüber 0,1 ms auf SQLite). Die gemessenen Werte stammen jedoch von **davor**: Sie wurden genommen,
als der Schreibzyklus noch einmal je Gerät festschrieb, auf dem Testaufbau (PostgreSQL in Docker auf einem Laptop, also langsamer als ein nativer
Server): 1,5 s bei 10.000 Geräten ohne Benutzer und über dem 2-Sekunden-Zyklus bei 50.000. Der Blockschreibvorgang wurde **nicht
erneut gemessen**, sodass die Schätzung von etwa 5.000 Geräten je Standort auf PostgreSQL **die alte Messung auf dem alten Schreibweg** ist; sie ist heute vermutlich vorsichtig und auf Server-Hardware nicht verifiziert.

### Lücken in dem, was ein entfernter Standort berichtet hat

Ein entfernter Agent sendet seine Beobachtungen in nummerierten Berichten und sendet einen Bericht erneut, bis der Master ihn bestätigt.
Seit 4.5.4 schreibt der Master eine Zeile je Bericht in ein Verzeichnis (Tabelle `agent_batches`): welcher Standort, welcher Lauf und welche Nummer,
der SHA-256 des Bodys, die Zeitspanne seiner Datensätze und **wie weit der Master damit kam**. Der Bericht selbst wird
nicht gespeichert. Das Verzeichnis macht diese Fälle sichtbar und begrenzt:

| Was geschah | Was der Master tut | Was Sie sehen |
|---|---|---|
| Der Master stoppte oder scheiterte beim Anwenden eines Berichts (ein Absturz, ein Neustart, ein Datenbankfehler) | Der Agent sendet den Bericht erneut. Der Master macht hinter dem zuletzt begonnenen Teil weiter. Der beim Stopp begonnene Teil wird **nicht erneut angewendet** (er kann nicht erkennen, ob er fertig wurde, und nichts wird je doppelt gezählt); alles danach wird angewendet. | Der Bericht wird als unvollständig mit dem fehlenden Teil aufgeführt (zum Beispiel „Verbindungsdatensätze“). Stoppte er, bevor ein zählender Teil begonnen war, wendet das erneute Senden alles an, und nichts wird aufgeführt. |
| Der Master stoppte, und der Agent sandte den Bericht nie erneut (er gab auf oder wurde neu installiert) | Nach 6 Stunden ohne erneutes Senden wird der Bericht geschlossen. | Als „unterbrochen und nicht erneut gesendet“ ab dem Teil aufgeführt, an dem er stoppte. Davor, ab 10 Minuten, als „wartet darauf, dass der Standort erneut sendet“. |
| Ein Bericht scheiterte 10-mal in Folge an einem Programmfehler (Panik), auch über Neustarts des Masters hinweg | Er wird beiseitegelegt: Der Agent wird angewiesen, ihn zu verwerfen, und nichts mehr davon wird angewendet. Ein Fehler innerhalb eines zählenden Teils kostet nur diesen Teil: Das erneute Senden lässt ihn weg und wendet den Rest an. | Als „beiseitegelegt“ aufgeführt. Behalten Sie das Dienstprotokoll und melden Sie es. |
| Berichte kamen nie an (der Agent verwarf sie: Der Master war zu lange weg, ein Bericht war zu groß oder wurde abgelehnt) | Der nächste eintreffende Bericht zeigt das Loch in den Nummern. | Als „N Berichte kamen nie an“ aufgeführt, mit der Zeitspanne zwischen dem Bericht davor und danach. |
| Ein zweiter, anderer Body kam unter einer schon vergebenen Nummer an | Er wird abgelehnt (eine Nummer, ein Body). War der erste Body noch unfertig, wird er als unvollständig geschlossen. | Als „abgelehnt“ aufgeführt. Zwei Sammler mit der Konfiguration eines Agenten (eine geklonte Maschine mit ihrer Warteschlange) sind die übliche Ursache. |

Wo: **Standorte** zeigt „Unvollständige Daten: N“ unter der Zeit des letzten Berichts eines Standorts, mit einer Zeile je Fall (Zeitspanne, Grund,
Berichtsnummer) für 7 Tage; die **Zustandsseite** warnt einen Tag lang; die Glocke bekommt je Standort einen Hinweis der Kategorie *Agent* (höchstens
einen pro Stunde, Wiederholungen gezählt), der wie jeder Hinweis Ihren Benachrichtigungskanälen folgt. Die Zeit des „letzten Berichts“ eines Standorts
allein sagt Ihnen das nicht: Ein Standort kann alle paar Sekunden berichten und trotzdem eine Lücke haben.

Was dies nicht tut (dokumentiert): Es bringt den fehlenden Teil nicht zurück und macht den eigenen Speicher des Detektors
nicht dauerhaft. Volumen- und Baseline-Zählungen werden im Arbeitsspeicher gehalten und nach dem Zeitplan des Detektors gespeichert, wie bei der lokalen
Erfassung, sodass ein Absturz des Masters für Berichte, die das Verzeichnis als angewendet führt, einige Minuten davon verlieren kann. Ein Schritt, dessen
Abschluss nicht geschrieben werden konnte (die Datenbank war in dem Moment weg), gilt als unterbrochen: Das Verzeichnis irrt
auf der Seite von „unvollständig“, nie auf der Seite des doppelten Zählens.

Verzeichniszeilen werden 7 Tage nach ihrer letzten Änderung aufbewahrt und stündlich aufgeräumt. Je Standort werden höchstens die neuesten 2.000 Zeilen
vollständig angewendeter Berichte behalten (bei einem Bericht alle 15 Sekunden etwa 8 Stunden; sie dienen nur dazu, ein erneutes Senden zu erkennen)
und höchstens die neuesten 20.000 der anderen, sodass eine Lücke ihre 7 Tage gelistet bleibt (seit 4.6.0; vorher zählten die angewendeten
Zeilen gegen dieselben 2.000 und verdrängten eine Lücke nach etwa 8 Stunden). Bei etwa 150 Bytes je Zeile sind das
höchstens etwa 3 MB je Standort (Vermutung, nicht gemessen). Das Löschen eines Standorts löscht seine Zeilen. **Standorte** und die **Zustandsseite**
lesen höchstens 100 Fälle je Standort (Standorte führt die neuesten 20 auf), sodass ein Standort mit vielen abgelehnten Berichten die
anderen nicht verdeckt; kann das Verzeichnis nicht gelesen werden, führt **Standorte** die Standorte trotzdem auf und sagt, dass es nicht erkennen kann, was
fehlt.

## Upgrades

DENIS kann sich aus GitHub-Releases (oder, wenn GitHub nicht erreichbar ist, vom Ausweich-Host) selbst aktualisieren, mit einem
Backup zuvor, und kann seine entfernten Agenten aus der Konsole aktualisieren ([Aktualisierungen](updates.md)). Von Hand aktualisieren:

1. Erstellen Sie ein Backup (oben).
2. Ersetzen Sie das `denis`-Binary und starten Sie den Dienst neu. Bei einem mit `install.sh` installierten Linux-Dienst führen Sie einfach
   das neueste `install.sh` erneut aus: Es tut beide Schritte ([Bereitstellung](deployment.md#installation-auf-einem-linux-server-ein-dauerhafter-dienst)).

Die Datenbank wird an Ort und Stelle aktualisiert, in einer Transaktion je Start, auf SQLite wie auf PostgreSQL (4.5; vorher schrieb SQLite
jeden Schritt einzeln fest): Ein scheiternder Schritt oder ein Absturz mitten im Upgrade lässt die Datenbank auf der Version, die sie
vor dem Start hatte, die das vorher laufende Programm weiterhin öffnen kann. Ein Schritt kann zweimal laufen: Eine Spalte, Tabelle oder ein Index, den er
hinzufügt und der schon da ist (eine von Hand auf eine ältere Version zurückgesetzte Datenbank), wird ausgelassen, statt den Start scheitern zu lassen.

**Eine Datenbank, die neuer als das Programm ist** (4.6.0, SQLite): Es hängt von ihrer Kompatibilitätsuntergrenze ab, dem ältesten DENIS, das
sie noch nutzen kann ([Aktualisierungen](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)).

* Die Untergrenze erlaubt dieses Programm: Die Datenbank wird geöffnet und wie sie ist verwendet. Nichts wird migriert, und die Formatnummer
  wird nicht geschrieben; eine Warnung im Protokoll sagt das, und `GET /api/health` zeigt `ha.schema` (`version` über `build`).
* Die Untergrenze liegt über diesem Programm, oder die Datenbank hat keine lesbare Untergrenze: Sie wird abgelehnt, bevor irgendetwas in der Datei
  geändert wird (nicht einmal ihr Journalmodus), mit einer Meldung, die die Wörter behält, nach denen Werkzeuge suchen, und die benötigte Version nennt:
  `database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way
  this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with
  its secrets.key`. Ein Programm vor 4.6.0 lehnt jede neuere Formatnummer ab. Auf PostgreSQL wird eine neuere Schemanummer in
  4.6.0 abgelehnt, egal was die Untergrenze sagt.

**Die Kopie vor einem Upgrade** (4.6.0, SQLite). Das Programm, das eine Datenbank aktualisiert, schreibt zuerst eine geprüfte Kopie davon,
genau wie sie war, nach `<data dir>/backups/` (Mandanten: `backups/tenants/<id>/`; eine von einem Befehl ohne
Datenverzeichnis geöffnete Datenbank: ein Ordner `backups` daneben), benannt `denis-before-<version>-<time>.db`, nur für den Eigentümer. Die neuesten fünf je
Ordner werden behalten; `pre-migration.json` im selben Ordner hält fest, welche Kopie zu welchem Upgrade gehört. Es hält während des
Upgrades eine Sperre (`.pre-migration.lock`): Ein zweites DENIS-Programm, das dieselbe Datenbank upgraden will, wartet bis zu zwei
Minuten und hält dann mit „another DENIS program is upgrading this database“ an. Schreibt ein anderes Programm zwischen
Kopie und Upgrade in die Datenbank, wird die Kopie erneut erstellt; nach drei Runden hält der Start mit „another
DENIS program is writing to this database“ an, und nichts wird geändert (stoppen Sie zuerst das andere Programm). Ist nicht das Zweifache
der Datenbankgröße in diesem Ordner frei, oder scheitert die Kopie ihre Prüfung, wird **die Datenbank nicht upgegradet, und der Start
scheitert**; das vorher laufende Programm öffnet sie weiterhin. `DENIS_MIGRATE_WITHOUT_COPY=1` (nur Umgebung) upgradet ohne
die Kopie, auf eigene Gefahr: Die Rückkehr zur vorherigen Version kann diese Datenbank dann nicht wiederherstellen, und Zustandsseite und
Protokoll sagen das. Keine Kopie wird von einer neuen, einer im Speicher liegenden oder aktuellen Datenbank gemacht, von einem Import oder einer
geöffneten Backup-Kopie oder auf PostgreSQL (erstellen Sie vor einer Aktualisierung außerhalb des eingebauten Updaters selbst ein `pg_dump`).

**Von 4.4 zurückgehen.** Schema V57 (4.4, die Zählungen des Testmodus, den 4.4.1 entfernt hat: Keine Regel lässt sich mehr in den Test setzen, die Spalte bleibt) fügt eine Spalte hinzu, `rule_outcomes_daily.trial`
(`INTEGER`/`BIGINT NOT NULL DEFAULT 0`, auf SQLite und PostgreSQL gleich), und nichts sonst; die Testdatensätze selbst
liegen in den gespeicherten Regeln (Einstellung `rules`, Feld `rule_modes`), was keine Migration braucht. Ein Rollback auf 4.3 heißt daher,
das vor der Aktualisierung erstellte Backup wiederherzustellen (die Aktualisierung tut das selbst, wenn sie scheitert); eine schon auf V57 stehende Datenbank wird
von 4.3 abgelehnt („newer than this build“) statt geöffnet. Müssen Sie 4.3 ohne Backup auf einer V57-Datenbank betreiben, ist die
Spalte für 4.3 harmlos und kann bleiben; um das Schema von Hand zurückzubringen, stoppen Sie DENIS und setzen es auf 56: SQLite
`PRAGMA user_version = 56;`, PostgreSQL `UPDATE schema_version SET version = 56;`. Eine spätere erneute Installation von 4.4 oder neuer
upgradet diese Datenbank wie üblich (ab 4.5 lässt SQLite die schon vorhandene Spalte aus; 4.4 selbst
hielt mit „duplicate column name: trial“ an, gehen Sie also direkt auf 4.5 oder löschen Sie die Spalte zuerst). Sonst ändert sich nichts, und die Testdatensätze in den Regeln werden von 4.3 ignoriert (es würde eine Regeldatei mit ihnen ablehnen, weshalb ein Regelexport sie nie
enthält). Regeln, die im Test waren, lösen dann einfach wie gewohnt ihre Warnungen aus: Nichts bleibt verborgen.

**Erstellen Sie vor der Aktualisierung auf 4.4 ein Backup; zwei weitere Änderungen kann 4.3 nicht lesen.** Neben V57 und V59 (unten) fügt 4.4 V58 auf
PostgreSQL hinzu (den Schreibzaun; `denis db undo-v58`) und ändert beim ersten Start das Format der gespeicherten Geheimnisse
(`enc1:` zu `enc2:`, in eine Richtung; `denis secrets downgrade-envelope` wandelt zurück). Die Reihenfolge der Schritte für ein PostgreSQL-Paar, die Backup-Befehle und wie man beide Knoten stoppt, stehen unter
[Hochverfügbarkeit](high-availability.md#ein-paar-auf-44-aktualisieren); die Geheimnisse unter
[Sicherheit](security.md#das-format-der-geheimnisse-aktualisieren-44). Der einfachste Rückweg bleibt derselbe: die vor der
Aktualisierung erstellte Kopie zusammen mit ihrem `secrets.key` wiederherstellen.

**Rückwege ab V65.** Ab dem Schritt nach V65 braucht ein Schemaschritt, der die Kompatibilitätsuntergrenze behält, kein Verfahren
von Hand: Die vorherige Version (4.6.0 oder neuer) öffnet die Datenbank, wie sie ist, sodass Zurückgehen **das Starten der vorherigen
Version** ist. Die Schritte V66 bis V76 behalten die Untergrenze (`src/store/compat.rs`), und jeder hat unten trotzdem einen Abschnitt „Vnn zurückrollen“, um das von ihm Hinzugefügte von Hand zu entfernen; ein Schritt, der die Untergrenze anhebt, hat immer einen, und die Versionshinweise sagen, welcher.
V77 (4.7.0) behält die Untergrenze ebenfalls, aber bei einer Datenbank, die ein versiegeltes Single-Sign-on-Client-Secret oder eine Bedrohungsliste enthält, die
in den Test gesetzt wurde, wird ihre Untergrenze in derselben Transaktion angehoben: Eine ältere Version lehnt diese Datenbank ab, und die
Untergrenze bleibt angehoben, nachdem der Test endet. Der Rückweg ist die Wiederherstellung oder `denis secrets undo-v77` („V77 zurückrollen“
unten).
Vor V65 (die Schritte unten) hat jeder Schritt sein eigenes Verfahren.

### V59 zurückrollen

Schema V59 (4.4, dauerhafte Zustellung von Warnungen) fügt zwei Tabellen hinzu und nichts sonst: `deliveries` (eine Zeile je Meldung an einen
Kanal: ihr Zustand, Wiederholungen und der gesendete Text, nie eine URL, ein Schlüssel oder Token) und `delivery_events` (welche Warnungen eine
Zeile trägt). Es ändert keine bestehende Tabelle, kann also für sich zurückgenommen werden. Ein Build, der V59 nicht kennt, lehnt
die Datenbank ab („newer than this build“); das vor der Aktualisierung erstellte Backup wiederherzustellen, ist der einfache Rückweg. Um
von Hand zurückzugehen, stoppen Sie zuerst DENIS auf jedem Knoten (auf einer schon auf V60 stehenden Datenbank nehmen Sie zuerst V60 zurück, „V60 zurückrollen“
unten), dann:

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

Was verloren geht: die noch auf das Senden wartenden Meldungen (eingereiht oder in Wiederholung) und der Verlauf dessen, was
zugestellt, gescheitert oder aufgegeben wurde. Warnungen, Vorfälle, Geräte und Einstellungen werden nicht angefasst, ebenso wenig die Kanalzeiger, sodass ein Build ohne den Postausgang von ihnen weitermacht und sendet, was neuer als der Zeiger ist. Eine Meldung, die auf
einen ausgefallenen Empfänger wartete, wird nach dem Rollback nicht gesendet, außer ihre Warnung ist noch neuer als der Zeiger. Der
nächste Start eines 4.4-Builds mit V59 legt die zwei Tabellen wieder leer an. Auf PostgreSQL lehnt `denis db undo-v58` eine
Datenbank auf Version 59 ab: Führen Sie zuerst die obigen Schritte aus. Die Befehle wurden gegen eine echte SQLite-Datei und ein echtes
PostgreSQL 16 in den Tests ausgeführt (`store/sqlite/tests_v59.rs`, `store/pg/tests/deliveries_tests.rs`).

### V60 zurückrollen

Schema V60 (4.4, das echte Aufteilen einer Hardwareadresse) fügt eine Spalte hinzu, `assets.l2_domain` (jede vorhandene Zeile bekommt
den leeren Wert), und ersetzt den eindeutigen Schlüssel einer Gerätezeile, `(Standort, Hardwareadresse)`, durch `(Standort, Netz, Hardwareadresse)`. Sonst ändert sich nichts. Ein Build, der V60 nicht kennt, lehnt die Datenbank ab („newer than this build“);
das vor der Aktualisierung erstellte Backup wiederherzustellen, ist der einfache Rückweg. Um von Hand zurückzugehen, stoppen Sie zuerst DENIS auf jedem Knoten.
Hat ein Administrator eine Hardwareadresse aufgeteilt, gibt es zusätzliche Zeilen (`l2_domain` ist nicht leer), und der alte Schlüssel würde
sie ablehnen: Machen Sie zuerst in der Konsole jede Aufteilung rückgängig (Gerätefenster, **Mehr**, *Trennung rückgängig machen*) oder prüfen Sie, dass keine mehr da ist:

```sql
SELECT COUNT(*) FROM assets WHERE l2_domain <> '';   -- must be 0
```

Auf einer Datenbank mit V61 oder neuer nehmen Sie zuerst die neueren Schritte zurück, die neuesten zuerst; insbesondere entfernt „V72 zurückrollen“
den Index `assets_agent_mac_dom`, der `l2_domain` nennt (SQLite weigert sich, die Spalte zu löschen, solange er existiert).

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

Was verloren geht: nichts außer dem Netz der Zeilen (alle sind wieder die ursprünglichen Zeilen). Die Einstellung
`identity.mac_split` bleibt in der Einstellungstabelle und wird von einem Build ohne V60 ignoriert. Der nächste Start eines 4.4-Builds
mit V60 fügt die Spalte wieder leer hinzu. Auf PostgreSQL lehnt `denis db undo-v58` eine Datenbank auf Version 60 ab: Führen Sie zuerst
die obigen Schritte aus, dann V59 wie dort beschrieben zurücknehmen. Die Schritte wurden gegen eine echte SQLite-Datei in den Tests ausgeführt
(`store/sqlite/tests_v60.rs`); die PostgreSQL-Migration wird durch die gemeinsamen Speicher-Konformitätsfälle abgedeckt.

### V61 zurückrollen

Schema V61 (4.5, Bedrohungslisten des Administrators) fügt zwei Tabellen hinzu und nichts sonst: `threat_lists` (eine Zeile je Liste: ihre
Quelle, Aktion, Aktualisierungs- und Alterseinstellungen, der Name ihrer versiegelten Zugangsdaten und der Status ihres letzten Abrufs, nie die
Zugangsdaten) und `threat_list_entries` (die Einträge jeder Liste). Es ändert keine bestehende Tabelle, kann also
für sich zurückgenommen werden. Ein Build, der V61 nicht kennt, lehnt die Datenbank ab („newer than this build“); das vor
der Aktualisierung erstellte Backup wiederherzustellen, ist der einfache Rückweg. Um von Hand zurückzugehen, stoppen Sie zuerst DENIS auf jedem Knoten, dann:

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

Was verloren geht: jede Liste des Administrators und ihre Einträge. Die versiegelten Zugangsdaten bleiben in der Einstellungstabelle
(`threat_list.credential.<id>`) und werden von einem älteren Build ignoriert; löschen Sie sie mit
`DELETE FROM settings WHERE key LIKE 'threat_list.credential.%'`, wenn Sie sie nicht behalten wollen. Die Einstellungszeile
`threat_lists` (die globalen Schalter) wird ebenfalls ignoriert. Der nächste Start eines 4.5-Builds legt die Tabellen wieder leer an. Auf
PostgreSQL lehnt `denis db undo-v58` eine Datenbank auf Version 61 ab (auf Version 62 nehmen Sie zuerst V62 zurück, unten): Führen Sie zuerst die obigen Schritte aus. Die SQLite-Schritte sind
in `store/sqlite/tests_v61.rs` gegen eine echte Datei ausgeführt.

### V62 zurückrollen

Schema V62 (4.5, die Konsole der Bedrohungslisten) fügt eine Spalte hinzu, `threat_lists.csv_column` (die Spalte einer CSV-Liste, die
den Indikator enthält; leer heißt die erste Spalte). Sonst ändert sich nichts. Ein Build, der V62 nicht kennt, lehnt die Datenbank ab
(„newer than this build“); das vor der Aktualisierung erstellte Backup wiederherzustellen, ist der einfache Rückweg. Um von Hand zurückzugehen, stoppen Sie
DENIS zuerst auf jedem Knoten, dann:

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

Was verloren geht: die Spaltenwahl jeder CSV-Liste (diese Listen lesen wieder ihre erste Spalte). Um weiter zurückzugehen,
machen Sie mit „V61 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v62.rs` gegen eine echte Datei ausgeführt.

### V63 zurückrollen

Schema V63 (4.5.4, das Verzeichnis der empfangenen Agentenberichte) fügt eine Tabelle hinzu, `agent_batches`, mit drei Indizes und
nichts sonst: Keine bestehende Tabelle ändert sich. Ein Build, der V63 nicht kennt, lehnt die Datenbank ab („newer than this
build“); das vor der Aktualisierung erstellte Backup wiederherzustellen, ist der einfache Rückweg. Um von Hand zurückzugehen, stoppen Sie DENIS zuerst auf jedem
Knoten, dann:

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

Was verloren geht: das Verzeichnis (welche Berichte in den letzten 7 Tagen unterbrochen, abgelehnt wurden oder nie ankamen). Kein Gerät,
keine Warnung oder Einstellung wird angefasst; der ältere Build bestätigt dann einen erneut gesendeten Bericht wie zuvor allein an seiner Nummer.
Der nächste Start eines 4.5.4-Builds legt die Tabelle wieder leer an (auf einer Datenbank mit V73 geht die Spalte
`step_list` der Tabelle mit). Um weiter zurückzugehen, machen Sie mit „V62 zurückrollen“ weiter.
Auf PostgreSQL lehnt `denis db undo-v58` eine Datenbank auf Version 63 ab: Führen Sie zuerst die obigen Schritte aus. Die SQLite-Schritte sind in `store/sqlite/tests_v63.rs` gegen eine echte Datei ausgeführt.

### V64 zurückrollen

Schema V64 (4.5.4) fügt zwei Tabellen hinzu, `agent_outbox` und `agent_outbox_dropped`: die Festplatten-Warteschlange, in der ein entfernter Agent
seine Berichte hält, bis der Master sie bestätigt hat (siehe
[Ein Standort sammelt weiter, während der Master weg ist](deployment.md#ein-standort-sammelt-weiter-während-der-master-nicht-erreichbar-ist)).
Sie werden in jeder Datenbank angelegt und bleiben auf einem Master leer. Sonst ändert sich nichts. Ein Build, der V64 nicht kennt,
lehnt die Datenbank ab („newer than this build“). Um von Hand zurückzugehen, stoppen Sie DENIS zuerst, dann:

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

Was verloren geht: auf einem Agenten die noch auf den Master
wartenden Berichte und die Zählung derer, die die Warteschlange schon aufgegeben hatte; senden Sie sie möglichst zuerst (starten Sie den Agenten bei
erreichbarem Master und warten Sie, bis das Protokoll nicht mehr sagt, dass Berichte warten). Auf einem Master geht nichts verloren: Die Tabellen
sind dort leer. Der nächste Start eines 4.5.4-Builds legt die Tabellen wieder leer an. Um weiter zurückzugehen, machen Sie mit
„V63 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v64.rs` gegen eine echte Datei ausgeführt.

### V65 zurückrollen

Schema V65 (4.6.0) ist ein Markierungsschritt: Es ändert keine Tabelle. Seine einzige Wirkung ist eine Einstellungszeile, `schema.min_reader`
(`{"schema": 65, "version": "4.6.0"}`, die Kompatibilitätsuntergrenze), in derselben Transaktion auf SQLite und
PostgreSQL geschrieben (auf PostgreSQL im Hauptschema und in jedem Mandantenschema). V65 hebt die Untergrenze an: Ein Build, der
V65 nicht kennt, lehnt die Datenbank ab („newer than this build“). Um von Hand zurückzugehen, stoppen Sie DENIS zuerst, dann:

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

Es geht nichts verloren. Der nächste Start eines 4.6.0-Builds schreibt die Zeile wieder. Um weiter zurückzugehen, machen Sie mit
„V64 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v65.rs` gegen eine echte Datei ausgeführt.

### V66 zurückrollen

Schema V66 (4.6.0) fügt vier Tabellen für den Zustand der von DENIS gelesenen Switches hinzu: `port_samples` (der Verkehrs- und Fehlerverlauf jedes Ports), `port_last` (die letzte Ablesung jedes Ports), `switch_polls` (eine Zeile je Leseversuch eines
Switches) und `infra_conditions` (die offenen Fehler, etwa eine beobachtete Verbindung, die unten ist), sowie einen Index auf den
Benachrichtigungen (`notifications_open`). Sonst ändert sich nichts, und V66 behält die Kompatibilitätsuntergrenze: Ein 4.6.0-Build, der
V66 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab; siehe [Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)),
er schreibt und räumt nur die vier Tabellen nicht auf. Um sie dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit
V67 oder neuer nehmen Sie diese zuerst zurück, die neuesten zuerst, bis „V67 zurückrollen“), dann:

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

Was verloren geht: der Portverlauf und der Vermerk der Switch-Ablesungen; ein offener Verbindungs- oder Switch-Fehler wird vergessen, und sein Hinweis
bleibt im Benachrichtigungszentrum als offen markiert (nichts schließt ihn mehr). Der nächste Start eines Builds mit V66
legt die Tabellen wieder leer an. Um weiter zurückzugehen, machen Sie mit „V65 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v66.rs` gegen eine echte Datei ausgeführt.

### V67 zurückrollen

Schema V67 (4.6.0) fügt eine Tabelle für RADIUS-Accounting hinzu: `radius_sessions`, eine Zeile je Netzwerkanmeldung,
die die gelisteten Switches, Controller oder RADIUS-Server gemeldet haben (wer sich angemeldet hat, von welcher
Hardwareadresse, an welchem Zugangsgerät und Port, seit wann und wie sie endete), mit ihren Indizes. Sonst ändert sich
nichts, und V67 behält die Kompatibilitätsuntergrenze: Ein 4.6.0-Build, der V67 nicht kennt, nutzt eine solche
Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab; siehe [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)), er schreibt, räumt und zeigt nur die
Tabelle nicht. Um sie dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V68 oder neuer
nehmen Sie diese zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88
zurückrollen“, „V87 zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“,
„V82 zurückrollen“, „V81 zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“, „V77
zurückrollen“, „V76 zurückrollen“, „V75 zurückrollen“, „V74 zurückrollen“, „V73 zurückrollen“, „V72 zurückrollen“,
„V71 zurückrollen“, „V70 zurückrollen“, „V69 zurückrollen“, „V68 zurückrollen“), dann:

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

Das Löschen der Tabelle löscht ihre Indizes mit. Was verloren geht: der Vermerk der Netzwerkanmeldungen (die offenen und der
Verlauf der beendeten). Im Netz ändert sich nichts, und ein gesendetes Disconnect bleibt in der Liste der Aktionen.
Der nächste Start eines Builds mit V67 legt die Tabelle wieder leer an; die Zugangsgeräte füllen sie mit ihren nächsten
Accounting-Datensätzen wieder. Um weiter zurückzugehen, machen Sie mit „V66 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v67.rs` gegen eine echte Datei ausgeführt.

### V68 zurückrollen

Schema V68 (4.6.0) erweitert den Zustand der von DENIS gelesenen Switches: sechs Spalten in `switch_polls` (Prozessor,
Speicher, Power-over-Ethernet-Versorgung und welche Quelle geantwortet hat), zwei in `port_last` (wie oft sich eine
Verbindung änderte und wann zuletzt) und vier Tabellen: `port_link_changes` (eine Zeile je Ablesung, in der sich die
Verbindung eines Ports änderte), `poe_ports` (der neueste Zustand jedes PoE-Ports), `port_hourly` und `switch_hourly`
(die Stundenwerte, die einen langen Verlauf klein halten). Sonst ändert sich nichts, und V68 behält die
Kompatibilitätsuntergrenze: Ein 4.6.0-Build, der V68 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite;
auf PostgreSQL lehnt ein älterer Build sie ab; siehe [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)); er lässt die neuen Spalten leer und
schreibt und räumt die vier Tabellen nicht auf. Um die Tabellen dennoch von Hand zu entfernen, stoppen Sie DENIS
zuerst (auf einer Datenbank mit V69 oder neuer nehmen Sie diese zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“,
„V90 zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“, „V87 zurückrollen“, „V86 zurückrollen“, „V85
zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“, „V82 zurückrollen“, „V81 zurückrollen“, „V80 zurückrollen“,
„V79 zurückrollen“, „V78 zurückrollen“, „V77 zurückrollen“, „V76 zurückrollen“, „V75 zurückrollen“, „V74
zurückrollen“, „V73 zurückrollen“, „V72 zurückrollen“, „V71 zurückrollen“, „V70 zurückrollen“, „V69 zurückrollen“),
dann:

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

Die acht hinzugefügten Spalten bleiben: SQLite kann eine Spalte nicht in jeder von DENIS unterstützten Version entfernen, und ein Build ohne V68
nennt sie nie. Das Löschen von `port_hourly` löscht seinen Index. Was verloren geht: der Stundenverlauf von Ports und Switches, der
Vermerk der Verbindungswechsel und die Zustände der PoE-Ports. Im Netz ändert sich nichts. Der nächste Start eines Builds mit V68
legt die Tabellen wieder leer an und findet die Spalten vor, wie sie waren. Um weiter zurückzugehen, machen Sie mit „V67
zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v68.rs` gegen eine echte Datei ausgeführt.

### V69 zurückrollen

Schema V69 (4.6.0) fügt drei Tabellen für die Dienstverfügbarkeitsprüfungen hinzu: `check_runs` (eine Zeile je Lauf
einer Prüfung: wann, das Ergebnis, ein Grundcode und Zahlen wie die Antwortzeit, nie vom Ziel gesendeter Text),
`check_state` (der Zustand jeder Prüfung und wann sie fällig ist) und `check_hourly` (die Stundenwerte). Die Prüfungen
selbst sind eine Einstellung (`checks.list`), keine Tabelle, und bleiben. Sonst ändert sich nichts, und V69 behält die
Kompatibilitätsuntergrenze (SQLite; auf PostgreSQL lehnt ein älterer Build eine neuere Datenbank ab). Um die Tabellen
dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V70 oder neuer nehmen Sie diese
zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“,
„V87 zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“, „V82
zurückrollen“, „V81 zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“, „V77 zurückrollen“,
„V76 zurückrollen“, „V75 zurückrollen“, „V74 zurückrollen“, „V73 zurückrollen“, „V72 zurückrollen“, „V71
zurückrollen“, „V70 zurückrollen“), dann:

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

Was verloren geht: die Ergebnisse und der Verlauf der Prüfungen; ein offener Hinweis einer Prüfung bleibt im
Benachrichtigungszentrum als offen markiert (nichts schließt ihn mehr). Die Liste der Prüfungen bleibt. Der nächste Start eines Builds mit V69 legt
die Tabellen wieder leer an, und die Prüfungen laufen ab ihrer nächsten Fälligkeit wieder. Um weiter zurückzugehen, machen Sie mit „V68
zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v69.rs` gegen eine echte Datei ausgeführt.

### V70 zurückrollen

Schema V70 (4.6.0) fügt zwei Tabellen für die Verfolgung von Konfigurationsänderungen hinzu: `config_state` (je
beobachtetem Gerät das Ergebnis der neuesten Erfassung und die eigenen Zeitstempel des Geräts, gegen die verglichen
wird) und `config_events` (eine Zeile je Änderung, Speicherung oder Neustart mit nicht gespeicherten Änderungen), mit
zwei Indizes. Keine Konfiguration, kein Befehl und kein Benutzername wird gespeichert. Sonst ändert sich nichts, und
V70 behält die Kompatibilitätsuntergrenze (SQLite; auf PostgreSQL lehnt ein älterer Build eine neuere Datenbank ab).
Um die Tabellen dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V71 oder neuer nehmen
Sie diese zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88
zurückrollen“, „V87 zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“,
„V82 zurückrollen“, „V81 zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“, „V77
zurückrollen“, „V76 zurückrollen“, „V75 zurückrollen“, „V74 zurückrollen“, „V73 zurückrollen“, „V72 zurückrollen“,
„V71 zurückrollen“), dann:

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

Das Löschen der Tabellen löscht ihre Indizes mit. Was verloren geht: der Vermerk der Konfigurationsänderungen und der Zustand, gegen den jedes
Gerät verglichen wurde; die nächste Erfassung nach dem Upgrade ist dann wieder eine erste (sie erzeugt kein Ereignis). Im Netz ändert sich nichts. Um weiter zurückzugehen, machen Sie mit „V69 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v70.rs` gegen eine echte Datei ausgeführt.

### V71 zurückrollen

Schema V71 (4.6.0) fügt drei Indizes hinzu und nichts sonst: `radius_sessions_heard` (der Sitzungszeit-Auftrag, der nach der eigenen
Uhr von DENIS urteilt), `radius_sessions_last` (die Reihenfolge der Liste Anmeldungen) und `config_events_detected` (das Entfernen
alter Konfigurationsereignisse). Keine Tabelle, Spalte oder Zeile ändert sich, und V71 behält die Kompatibilitätsuntergrenze: Ein Build, der
V71 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab). Um die Indizes dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst, dann:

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

Es geht nichts verloren: Nur diese Lesezugriffe werden auf einer großen Tabelle langsamer. Der nächste Start eines
Builds mit V71 legt die Indizes wieder an. Auf einer Datenbank mit V72 oder neuer nehmen Sie diese zuerst zurück („V92
zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“, „V87 zurückrollen“,
„V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“, „V82 zurückrollen“, „V81
zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“, „V77 zurückrollen“, „V76 zurückrollen“,
„V75 zurückrollen“, „V74 zurückrollen“, „V73 zurückrollen“, „V72 zurückrollen“). Um weiter zurückzugehen, machen Sie
mit „V70 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v71.rs` gegen eine echte Datei
ausgeführt.

### V72 zurückrollen

Schema V72 (4.6.1) fügt sechs Indizes hinzu und nichts sonst: `assets_agent_mac_dom` (das Finden eines Geräts über seine Hardwareadresse,
einmal je Adresse bei jeder Switch-Ablesung), `state_log_ts` (das Entfernen alten Zustandsverlaufs), `sessions_expires` (das
Entfernen abgelaufener Anmeldungen), `asset_sightings_collector` (die Geräte, die ein Sammler zuletzt gesehen hat),
`deliveries_state_updated` (das Entfernen alter Zustellungen und die Zählung der aufgegebenen) und
`nac_action_steps_open` (die noch auf das Gerät wartenden Reaktionsverlängerungen). Keine Tabelle, Spalte oder Zeile ändert sich, und V72
behält die Kompatibilitätsuntergrenze: Ein Build, der V72 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein
älterer Build sie ab). Um die Indizes dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst, dann:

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

Es geht nichts verloren: Nur diese Lesezugriffe werden auf einer großen Tabelle langsamer. Der nächste Start eines
Builds mit V72 legt die Indizes wieder an. Auf einer Datenbank mit V73 oder neuer nehmen Sie diese zuerst zurück („V92
zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“, „V87 zurückrollen“,
„V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“, „V82 zurückrollen“, „V81
zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“, „V77 zurückrollen“, „V76 zurückrollen“,
„V75 zurückrollen“, „V74 zurückrollen“, „V73 zurückrollen“). Um weiter zurückzugehen, machen Sie mit „V71
zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v72.rs` gegen eine echte Datei ausgeführt.

### V73 zurückrollen

Schema V73 (4.7.0) fügt eine Spalte hinzu und nichts sonst: `agent_batches.step_list`, die Schritte einer Zeile des Verzeichnisses der
empfangenen Agentenberichte (welche Teile fertig sind, welche fehlen) als kurze Liste neben dem Grund der Zeile, der seine
alte Form behält. Keine Tabelle, kein Index und keine Zeile ändert sich, und V73 behält die Kompatibilitätsuntergrenze: Ein Build, der V73 nicht kennt,
nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab). Seine neuen Zeilen lassen die Spalte leer,
und eine von ihm geänderte Zeile wird wieder nach ihrem Grund gelesen (die Liste trägt eine Kopie des Zustands und des Grunds, für die sie geschrieben wurde,
und wird nicht verwendet, wenn sie abweichen). Um die Spalte dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst, dann:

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

Es geht nichts verloren, was Menschen sehen: Die Seite Standorte, die Zustandsseite und die Hinweise lesen dieselben
Teile aus dem Grund. Der nächste Start eines Builds mit V73 fügt die Spalte wieder leer hinzu; davor geschriebene
Zeilen werden nach ihrem Grund gelesen. Auf einer Datenbank mit V74 oder neuer nehmen Sie diese zuerst zurück („V92
zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“, „V87 zurückrollen“,
„V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“, „V82 zurückrollen“, „V81
zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“, „V77 zurückrollen“, „V76 zurückrollen“,
„V75 zurückrollen“, „V74 zurückrollen“). Um weiter zurückzugehen, machen Sie mit „V72 zurückrollen“ weiter. Die
SQLite-Schritte sind in `store/sqlite/tests_v73.rs` gegen eine echte Datei ausgeführt.

### V74 zurückrollen

Schema V74 (4.7.0) fügt eine Tabelle und ihren Index hinzu und nichts sonst: `msp_frame_receipts`, eine Zeile je Änderungsanforderung, die die
MSP-Verbindung in der letzten Stunde ausgeführt hat (Verbindung, Anforderungs-ID, eine einmalige Nummer der Anforderung, ihre Zeit), sodass dieselbe
Anforderung nach einem Neustart oder einem Wechsel des aktiven Knotens nicht zweimal ausgeführt wird (`msp_frame_receipts_ts` dient dem
Entfernen alter Zeilen). Keine andere Tabelle ändert sich, und V74 behält die Kompatibilitätsuntergrenze: Ein Build, der V74 nicht kennt,
nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab) und schreibt und prüft keine
Quittungen. Um die Tabelle dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst, dann:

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

Das Löschen der Tabelle löscht ihren Index mit. Was verloren geht: die Quittungen der letzten Stunde; ein Build mit
V74, der auf dem Ergebnis startet, legt die Tabelle wieder leer an und kennt die Anforderungen dieser Stunde nicht
(ihre Frames werden ohnehin abgelehnt, sobald sie älter als zwei Minuten sind). Auf einer Datenbank mit V75 oder neuer
nehmen Sie diese zuerst zurück („V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88
zurückrollen“, „V87 zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“,
„V82 zurückrollen“, „V81 zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“, „V77
zurückrollen“, „V76 zurückrollen“, „V75 zurückrollen“). Um weiter zurückzugehen, machen Sie mit „V73 zurückrollen“
weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v74.rs` gegen eine echte Datei ausgeführt.

### V75 zurückrollen

Schema V75 (4.7.0) fügt die gespeicherte Revision des Geräteregisters hinzu und nichts sonst: einen Wert, der sich ändert, sobald eine
Zeile von `assets` oder `asset_meta` (ein Gerät oder seine Details) hinzugefügt, geändert oder entfernt wird, durch wen auch immer sie geschrieben wird, bewegt von
Triggern der Datenbank selbst. Auf SQLite ist es eine Einstellungszeile, `devices.revision` (sechzehn Zufallsbytes); auf
PostgreSQL eine Sequenz, `devices_revision_seq`, die ein Schreibvorgang bewegt, ohne eine Zeile zu sperren, sodass Schreiber des
Registers nie deswegen aufeinander warten. Das MSP-Relay (`denis run --report-to`) liest sie bei jedem Zyklus und
lässt, solange es der Wert ist, den es beim letzten Zyklus sah, das Lesen des ganzen Registers aus: Nichts, was es senden würde, hat sich
geändert. Keine Tabelle oder Spalte ändert sich, und V75 behält die Kompatibilitätsuntergrenze: Ein Build, der V75 nicht kennt, nutzt eine solche
Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab); seine Schreibvorgänge ins Register lösen die Trigger aus,
die nur diese Revision ändern. Um sie dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst, dann (die Trigger zuerst):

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

Es geht nichts verloren: Ohne die Zeile (SQLite) oder die Sequenz (PostgreSQL) liest ein Relay bei jedem
Zyklus das ganze Register, wie vor 4.7.0, und sendet dieselben Geräte. Auf SQLite löschen Sie die Zeile nicht, solange die Trigger bleiben: Sie ist
harmlos (die Trigger ändern dann nichts), und das Relay liest das Register bei jedem Zyklus, bis zum nächsten Start eines
Builds mit V75, der die Zeile wieder schreibt, wenn die Trigger da sind (seit 4.7.0; ohne sie schreibt er nichts).

**Was V75 auf SQLite kostet.** Jede geschriebene Zeile von `assets` oder `asset_meta` (ein gesehenes Gerät, geänderte
Details) schreibt auch die eine Einstellungszeile neu, in derselben Transaktion, ob ein Relay läuft oder nicht: eine
weitere indizierte Aktualisierung einer kleinen Zeile je geschriebener Gerätezeile (Vermutung: je einige
Mikrosekunden; auf SQLite nicht gemessen). Weil das `last_seen` eines Geräts bei jeder Sichtung geschrieben wird,
bewegt ein Netz mit aktiven Geräten die Revision zwischen den meisten Relay-Zyklen, sodass das übersprungene Lesen vor
allem einem ruhigen Register hilft. Die Trigger auf die vom Relay gesendeten Spalten einzuschränken, braucht einen
neuen Schemaschritt und ist geplant, nicht erledigt. Auf PostgreSQL löschen Sie die Trigger und die Funktion vor der
Sequenz: Ein Schreibvorgang des Registers scheitert, solange ein Trigger eine nicht mehr vorhandene Sequenz nennt. Um
weiter zurückzugehen, machen Sie mit „V74 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v75.rs` gegen eine echte Datei ausgeführt. Auf einer Datenbank mit V76 oder neuer nehmen Sie diese
zuerst zurück („V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“,
„V87 zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“, „V82
zurückrollen“, „V81 zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“, „V77 zurückrollen“,
„V76 zurückrollen“).

### V76 zurückrollen

Schema V76 (4.7.0) fügt den Test einer Bedrohungsliste hinzu, die selbst sperrt: die Spalte `threat_lists.trial` (der Zustand
des Tests), die Spalte `nac_rule_trial.list_id` (zu welcher Liste ein Datensatz „hätte gesperrt“ gehört; ein solcher Datensatz
hat `policy_id` 0) und den Index `nac_rule_trial_list`. Wenn der Schritt läuft, macht er jede Liste, die selbst sperrt, scharf,
eingeschaltet oder nicht, sodass sie ohne Test weiter wie zuvor arbeitet (`{"started_at":0,"live_at":0,"live_by":"upgrade"}`;
nur Listen ohne Test werden geschrieben). Der Schritt selbst behält die Kompatibilitätsuntergrenze: Ein Build, der
V76 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab), und lässt jede Liste, die selbst
sperrt, wie zuvor handeln. **Eine Liste in ihrem Test ist anders:** Ein älterer Build kennt keinen Test und würde jeden Treffer
selbst sperren. Deshalb **hebt** seit 4.7.0 das Speichern, das die erste Liste in einen noch nicht scharfgestellten Test setzt (die Wahl „selbst
sperren“ oder eine Änderung, was eine solche Liste sperrt), **die Untergrenze** in derselben Transaktion auf `{"schema": 76, "version": "4.7.0"}`
an, und 4.6.x lehnt die Datenbank ab, bevor es etwas ändert (`database schema v77 is newer than this build
(v72) and needs DENIS 4.7.0 or newer ...`); das Rollback des eingebauten Updaters stellt dann die vor der
Aktualisierung erstellte Kopie wieder her. Eine scharfgestellte Liste (durch eine Person oder durch das Upgrade) hebt sie nicht an, und eine Datenbank ohne Liste im Test behält
ihre Untergrenze. Die angehobene Untergrenze bleibt, wenn der Test endet; die Rückwege sind die Wiederherstellung oder `denis secrets undo-v77`
(„V77 zurückrollen“), das jede Liste, die selbst sperrt, auf `prepare_block` zurücksetzt (ihre Sperren warten auf
eine Person), außer ihr gespeicherter Test ist lesbar und nennt eine Scharfstellzeit (eine Liste im Test, eine ohne Testtext und eine, deren Text nicht gelesen werden kann, gehen alle zurück), und die Untergrenze in einer Transaktion senkt. Um die Spalten dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (und auf einer
Datenbank mit V77 nehmen Sie zuerst V77 zurück), dann:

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

Was verloren geht: der Zustand des Tests jeder Liste; eine Liste, die in ihrem Test war, bereitet Sperren für eine Person vor. Die „hätte gesperrt“-Datensätze der Listen bleiben als Zeilen mit
`policy_id` 0, die keine Regel liest, und gehen mit dem 90-Tage-Entfernen. Ein Build mit V76, der auf dem Ergebnis startet, führt V76
erneut aus: Jede Liste, die selbst sperrt, wird wieder scharfgestellt, auch eine, die in ihrem Test war (ihre Testdatensätze bleiben,
ungelesen). Um weiter zurückzugehen, machen Sie mit „V75 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_list_trial.rs` gegen eine echte Datei ausgeführt.

### V77 zurückrollen

Schema V77 (4.7.0) ändert auf SQLite keine Tabelle (ein Markierungsschritt). Auf PostgreSQL fügt es einen Index hinzu, `imported_vulns_external_id_c`,
damit die Seite importierter Scanner-Befunde unabhängig von der Kollation der Datenbank in Byte-Reihenfolge aus dem Index gelesen wird; keine
ältere Version nutzt ihn, und er ändert keine Zeile. Ab diesem Schritt wird das Client-Secret der Single-Sign-on-Einstellungen
(die Einstellungszeile `sso`, Feld `client_secret`) versiegelt wie alle anderen Zugangsdaten gespeichert ([Sicherheit](security.md#das-client-secret-des-single-sign-on-im-ruhezustand-470)).
Der Schritt selbst behält die Kompatibilitätsuntergrenze. Das Secret wird beim ersten Start nach dem Upgrade versiegelt (in einem Paar: vom
Leader) oder beim Speichern in der Konsole, und **diese Transaktion hebt die Untergrenze** auf
`{"schema": 77, "version": "4.7.0"}` an, weil eine ältere Version den versiegelten Text für das Secret selbst halten würde. Scheitert das
Versiegeln, ändert sich nichts: Das Secret bleibt im Klartext und funktioniert, und der nächste Start versiegelt es.

**Ohne Single Sign-on** (oder ohne Client-Secret) und auf den eigenen Datenbanken von Agenten und Mandanten wird nichts versiegelt,
und die Untergrenze bleibt, wo sie war: Auf SQLite nutzt 4.6.x eine solche Datenbank wie zuvor, außer eine Bedrohungsliste ist in ihrem Test
(„V76 zurückrollen“). Auf PostgreSQL lehnt 4.6.x ohnehin jede neuere Schemanummer ab (4.6.2, die Version vor 4.7.0, ist bei
72). Ein Rückgängigmachen des Secrets ist nicht nötig.

**Mit Single Sign-on** lehnt 4.6.x die Datenbank ab, sobald das Secret versiegelt ist, bevor es etwas ändert (4.6.2):
`database schema v77 is newer than this build (v72) and needs DENIS 4.7.0 or newer: a newer DENIS upgraded it in a way
this version cannot read. Run that version or a newer one, or restore the backup taken before the update together with
its secrets.key`. **Was Sie verlieren, wenn Sie danach auf 4.6.x bleiben:** nichts von Ihren Daten, aber die ältere
Version kann auf dieser Datenbank gar nicht starten. Nehmen Sie einen der zwei Rückwege:

1. **Stellen Sie die vor dem Upgrade erstellte Kopie wieder her** (SQLite: `backups/denis-before-<version>-<time>.db`, die der
   eingebaute Updater beim Rollback selbst wiederherstellt; PostgreSQL: das vor der Aktualisierung erstellte `pg_dump`),
   zusammen mit ihrem `secrets.key`. Seit dem Upgrade gemachte Änderungen gehen verloren.
2. **An Ort und Stelle rückgängig machen.** Stoppen Sie DENIS (in einem Paar: beide Knoten), erstellen Sie ein Backup und führen Sie dann einmal je Datenbank aus:

   ```
   denis secrets undo-v77 --dry-run --db /var/lib/denis/denis.db     # shows what it would do, writes nothing
   denis secrets undo-v77 --db /var/lib/denis/denis.db               # or --database-url (password in DENIS_DATABASE_PASSWORD)
   ```

In einer Transaktion schreibt es das Client-Secret im Klartext zurück (dafür braucht es `secrets.key` im
Datenverzeichnis; ohne versiegeltes Secret braucht es keinen Schlüssel), setzt jede Bedrohungsliste, die selbst
sperrt, auf `prepare_block` zurück, außer ihr gespeicherter Test ist lesbar und nennt eine Scharfstellzeit (eine Liste
im Test, eine ohne Testtext und eine, deren Text nicht gelesen werden kann, gehen zurück; ihre Sperren warten auf eine
Person; „V76 zurückrollen“), setzt die Untergrenzenzeile auf `{"schema": 65, "version": "4.6.0"}`, das Schema auf
Version 76 zurück und fügt den Audit-Eintrag `secrets.undo_v77` hinzu (mit den IDs dieser Listen). Eine Datenbank, die
nicht bei 77 ist, bleibt unberührt. Ab 4.8.0 ist eine Datenbank bei 78 oder neuer: Nehmen Sie diese zuerst zurück
(„V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“, „V87
zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“, „V82 zurückrollen“,
„V81 zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“, „V78 zurückrollen“), dann führen Sie den Befehl aus. Die
letzte Zeile eines abgeschlossenen Rückgängigmachens hängt von der Datenbank ab: Auf SQLite sagt sie, die vorherige
Version zu starten; auf PostgreSQL sagt sie, die vorherige Version starte noch nicht (4.6.2 akzeptiert höchstens
Schema 72), und nennt die zwei Wege weiter, die Wiederherstellung des vor der Aktualisierung erstellten `pg_dump` oder
die Schritte „V76 zurückrollen“ bis „V73 zurückrollen“ auf dem Hauptschema und auf jedem Mandantenschema. Auf SQLite
verweigert es, solange ein `denis run` oder `denis agent` die Datei benutzt (`already_running`), und ab 4.11.0 auf
einem Dateisystem ohne Dateisperren ([Ein DENIS je
Datenbank](#demodaten-und-ein-sauberer-neustart-alle-daten-löschen)), und hält die Lauf-Sperre der Datei, bis es
fertig ist. Sonst geht nichts verloren. Auf PostgreSQL bleibt der Befunde-Index von V77 (harmlos; das SQL unten löscht
ihn). Die Datenbanken von Mandanten und Agenten enthalten kein Single-Sign-on-Secret; führen Sie auf ihnen den Befehl
(`--db`) oder das SQL unten aus, wenn sie eine Liste im Test enthalten, oder um ihre Schemanummer zurückzusetzen.
Starten Sie 4.7.0 oder neuer **nicht** erneut darauf, außer Sie wollen, dass wieder versiegelt wird.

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

Es gibt kein 4.6.3: 4.7.0 folgt direkt auf 4.6.2. Danach öffnen 4.6.0 bis 4.6.2 die Datenbank **auf SQLite** als eine neuere
Datenbank, die ihre Untergrenze erlaubt. **Auf PostgreSQL** lehnt 4.6.x jede Schemanummer über seiner eigenen ab (4.6.2: 72), sodass der
Befehl allein keine Version erreicht, die startet: Der praktische Rückweg ist das vor der Aktualisierung erstellte `pg_dump`;
ohne es machen Sie von Hand mit „V76 zurückrollen“, „V75 zurückrollen“, „V74 zurückrollen“ und „V73 zurückrollen“ auf
dem Hauptschema und jedem Mandantenschema weiter. Auf SQLite machen Sie, um weiter zurückzugehen, mit „V76 zurückrollen“ weiter. Der Befehl ist gegen eine echte Datei in `store/sqlite/tests_v77.rs` und gegen
PostgreSQL in `store/pg/tests/floor_tests.rs` getestet.

### V78 zurückrollen

Schema V78 (4.8.0) fügt zwei Tabellen für geplante Geräte hinzu (Geräte, die bestellt, aber noch nicht im Netz sind,
[Asset-Management](asset-management.md#geplante-geräte)): `planned_devices` (eine Zeile je geplantem Gerät: was
eingegeben wurde, sein Zustand, das Gerät, mit dem es verknüpft ist, und was die Verknüpfung in es kopiert hat) und
`planned_suggestions` (die vom Abgleichauftrag gefundenen Kandidaten, über die eine Person entscheidet, und die von
einer Person abgelehnten oder getrennten Paare), mit ihren Indizes. Sonst ändert sich nichts, und V78 behält die
Kompatibilitätsuntergrenze: Ein 4.7.x-Build, der V78 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite;
auf PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)), er kennt nur die geplanten Geräte nicht. Um
die Tabellen dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V79 oder neuer nehmen
Sie diese zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88
zurückrollen“, „V87 zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“, „V84 zurückrollen“, „V83 zurückrollen“,
„V82 zurückrollen“, „V81 zurückrollen“, „V80 zurückrollen“, „V79 zurückrollen“), dann:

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

V78 fügt auch einen eindeutigen Index hinzu, `planned_devices_linked` (ein zugeordneter Datensatz je Gerät). Die Listen von `origin`, `state` und der `rule` des Vorschlags sind CHECK-Constraints der zwei Tabellen: Ein neuer Wert braucht später einen Neuaufbau der Tabelle auf SQLite, ist also keine additive Änderung; die Zustandstabelle im Code entscheidet über einen Übergang.

Was verloren geht: jedes geplante Gerät und jeder Vorschlag und abgelehnte Paar. Was eine Verknüpfung in ein Gerät geschrieben hat (Name,
Eigentümer und so weiter, wo das Gerät keine hatte), bleibt am Gerät: Es sind ab dann die eigenen Daten des Geräts und können wie
jeder andere Eintrag korrigiert werden. Kein Gerät, keine Adresse, keine Warnung und kein Verlauf wird angefasst. Der nächste Start eines Builds mit V78
legt die Tabellen wieder leer an. Um weiter zurückzugehen, machen Sie mit „V77 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v78.rs` gegen eine echte Datei ausgeführt.

### V79 zurückrollen

Schema V79 (4.8.0) fügt eine Tabelle hinzu, `host_jobs`: den Vermerk von DENIS darüber, worum es den Host-Helfer gebeten hat ([Den
Computer pflegen](host-care.md)), eine Zeile je Host-Auftrag mit Nummer, Zustand, wer gefragt hat und was zurückkam, und einen Index.
Sonst ändert sich nichts, und V79 behält die Kompatibilitätsuntergrenze: Ein Build, der V79 nicht kennt, nutzt eine solche Datenbank, wie sie ist
(SQLite; auf PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)),
er kennt nur die Host-Aufträge nicht. Der Zustand einer Zeile hat keinen CHECK-Constraint, sodass ein von einer späteren Version hinzugefügter Zustand keinen
Neuaufbau der Tabelle braucht. Um die Tabelle dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V80 oder neuer nehmen Sie diese
zuerst zurück), dann:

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

Was verloren geht: der Vermerk der Host-Aufträge (der Host-Helfer führt seinen eigenen Vermerk seiner 200 neuesten Aufträge, der nicht angefasst wird).
Kein Gerät, keine Warnung und keine Einstellung wird angefasst. Der nächste Start eines Builds mit V79 legt die Tabelle wieder leer an. Um weiter
zurückzugehen, machen Sie mit „V78 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v79.rs` gegen eine echte Datei ausgeführt.

### V80 zurückrollen

Schema V80 (4.8.0) fügt eine Tabelle hinzu, `syslog_messages`: die Zeilen, die der Syslog-Empfang von den von einem
Administrator gelisteten Absendern empfangen hat, mit vier Indizes. Sonst ändert sich nichts, und V80 behält die
Kompatibilitätsuntergrenze: Ein Build, der V80 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf
PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)), er zeigt nur die Syslog-Zeilen nicht. Art,
Transport und Format einer Zeile haben keinen CHECK-Constraint, sodass ein von einer späteren Version hinzugefügter
Wert keinen Neuaufbau der Tabelle braucht. Um die Tabelle dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf
einer Datenbank mit V81 oder neuer nehmen Sie diese zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90
zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“, „V87 zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“,
„V84 zurückrollen“, „V83 zurückrollen“, „V82 zurückrollen“, „V81 zurückrollen“), dann:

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

Was verloren geht: die gespeicherten Syslog-Zeilen. Die von den zwei Syslog-Regeln ausgelösten Warnungen bleiben (eine Warnung behält ihre eigenen Belege); kein
Gerät und keine Einstellung wird angefasst, und die Einstellungszeile des Empfängers bleibt. Der nächste Start eines Builds mit V80 legt die Tabelle
wieder leer an. Um weiter zurückzugehen, machen Sie mit „V79 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v80.rs` gegen eine echte Datei ausgeführt.

### V81 zurückrollen

Schema V81 (4.8.0) fügt `syslog_messages` eine Spalte und einen Index hinzu: `text_no_names`, den Text jeder gespeicherten Zeile,
bei dem der von einem Erkenner gelesene Benutzername durch `[hidden]` ersetzt ist (leer, wenn die Zeile keinen solchen Namen enthielt), und
`syslog_messages_no_names_todo`, einen Index über die Zeilen, die ihn noch nicht haben. Eine Person oder ein Token, das keine Benutzernamen sehen darf, durchsucht diese Spalte statt des Textes (siehe [Syslog-Empfang](syslog-input.md)). Sonst ändert sich nichts, und V81 behält
die Kompatibilitätsuntergrenze: Ein Build, der V81 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer
Build sie ab). Seine neuen Zeilen lassen die Spalte leer; der stündliche Aufbewahrungsdurchlauf eines Builds mit V81 füllt sie. Um
die Spalte dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst, dann:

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

Der Index geht zuerst, weil er die Spalte nennt. Was verloren geht: nur der gespeicherte Text ohne Namen; die Zeilen bleiben.
Der nächste Start eines Builds mit V81 fügt Spalte und Index wieder hinzu, und der Aufbewahrungsdurchlauf füllt die Spalte wieder
in Stapeln; bis eine Zeile gefüllt ist, findet eine Suche durch jemanden, der keine Namen sehen darf, sie nur, wenn DENIS keine typisierten
Felder daraus gelesen hat. Um weiter zurückzugehen, machen Sie mit „V80 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v81.rs` gegen eine echte Datei ausgeführt.

### V85 zurückrollen

Schema V85 (4.10.0) fügt zwei Tabellen hinzu und nichts sonst: `alert_evidence`, eine Zeile je Warnung, die eine
Gegenseite nennt, mit [dem Vermerk ihrer Verbindungen](alerting.md#die-verbindungen-hinter-einer-warnung), und
`alert_evidence_state`, eine Zeile, die sagt, wie weit der Auftrag, der sie schreibt, gekommen ist. Keine ältere
Tabelle ändert sich, und V85 behält die Kompatibilitätsuntergrenze: Ein Build, der V85 nicht kennt, nutzt eine solche
Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)). Er schreibt keine Vermerke, und eine von
ihm gelöschte Warnung nimmt ihren Vermerk mit. Um die Tabellen dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst
(auf einer Datenbank mit V86 oder neuer nehmen Sie diese zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90
zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“, „V87 zurückrollen“, „V86 zurückrollen“), dann:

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

Was verloren geht: die gespeicherten Vermerke der Verbindungen hinter den Warnungen. Die Warnungen, die Verbindungszeilen und die nachgeschlagenen
Namen bleiben. Der nächste Start eines Builds mit V85 legt die Tabellen wieder leer an; er schreibt Vermerke nur für neue Warnungen. Um
weiter zurückzugehen, machen Sie mit „V84 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v85.rs` gegen eine echte, gefüllte Datei ausgeführt.

### V86 zurückrollen

Schema V86 (4.10.0) fügt vier Spalten hinzu und nichts sonst. Auf `connection_lines`: `packets_out` (die vom Gerät
gesendeten Pakete) und `tcp_seen` (welche TCP-Segmente in jeder Richtung gesehen wurden). Auf `dns_names`: `ttl` (die
kleinste Lebensdauer in der neuesten Antwort, in Sekunden) und `chain` (die CNAME-Namen, die zur Adresse führten).
Eine leere Spalte heißt „nicht aufgezeichnet“, wie in jeder Zeile von davor. V86 behält die
Kompatibilitätsuntergrenze: Ein Build, der V86 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf
PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)) und lässt die Spalten leer. Um sie dennoch
von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V87 oder neuer nehmen Sie diese zuerst
zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“, „V87
zurückrollen“), dann:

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

Was verloren geht: nur diese vier Werte; die Verbindungszeilen, die Namen und die mit Warnungen aufbewahrten Vermerke bleiben. Der nächste
Start eines Builds mit V86 fügt die Spalten wieder leer hinzu. Um weiter zurückzugehen, machen Sie mit „V85 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v86.rs` gegen eine echte, gefüllte Datei ausgeführt.

### V87 zurückrollen

Schema V87 (4.10.1) fügt eine Tabelle hinzu und nichts sonst: `sign_in_addresses`, die Adressen, von denen sich jedes Konto in den
letzten 30 Tagen angemeldet hat (höchstens 8 je Konto), die die [Anmeldegrenzen](security.md#anmeldegrenzen-und-sperren) verwenden. V87 behält
die Kompatibilitätsuntergrenze: Ein Build, der V87 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build
sie ab, [Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)). Er hält die bekannten Adressen
nur im Speicher, und ein Konto, das er löscht, nimmt seine Zeilen mit. Um die Tabelle dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer
Datenbank mit V88 oder neuer nehmen Sie diese zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90
zurückrollen“, „V89 zurückrollen“, „V88 zurückrollen“), dann:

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

Was verloren geht: nur diese Adressen; die Konten und alles andere bleiben. Der nächste Start eines Builds mit V87 legt die
Tabelle wieder leer an und füllt sie, wenn sich Personen anmelden. Um weiter zurückzugehen, machen Sie mit „V86 zurückrollen“ weiter. Die SQLite-Schritte
sind in `store/sqlite/tests_v87.rs` gegen eine echte, gefüllte Datei ausgeführt.

### V88 zurückrollen

Schema V88 (4.10.1) fügt eine Spalte hinzu und nichts sonst: `switch_polls.poe_limit_pct`, wie nah die der eigenen
Nutzungsschwelle nächste [PoE-Gruppe](switches.md) bei einer Ablesung an ihr war, in Prozent dieser Schwelle. Eine leere Spalte
heißt „nicht bekannt“, wie in jeder Zeile von davor. V88 behält die Kompatibilitätsuntergrenze: Ein Build, der V88 nicht kennt, nutzt
eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)) und lässt die Spalte leer. Um sie dennoch von Hand zu entfernen,
stoppen Sie DENIS zuerst (auf einer Datenbank mit V89 oder neuer nehmen Sie diese zuerst zurück: „V92 zurückrollen“,
„V91 zurückrollen“, „V90 zurückrollen“, „V89 zurückrollen“), dann:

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

Was verloren geht: nur dieser Wert der letzten Ablesungen. Der nächste Start eines Builds mit V88 fügt die Spalte wieder leer hinzu, und
`poe_budget` wird nach drei Ablesungen wieder beurteilt. Um weiter zurückzugehen, machen Sie mit „V87 zurückrollen“ weiter. Die SQLite-Schritte
sind in `store/sqlite/tests_v88.rs` gegen eine echte, gefüllte Datei ausgeführt.

### V89 zurückrollen

Schema V89 (4.10.1) fügt einen Index hinzu und nichts sonst: `syslog_messages_entry`, die gespeicherten [Syslog-Zeilen](syslog-input.md)
nach Absendereintrag, sodass die Zeilenobergrenze die ältesten Zeilen des Eintrags nehmen kann, der mehr als seinen Anteil hält. V89 behält die
Kompatibilitätsuntergrenze: Ein Build, der V89 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build
sie ab, [Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)). Um ihn dennoch von Hand
zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V90 oder neuer nehmen Sie diese zuerst zurück: „V92
zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“), dann:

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

Was verloren geht: nichts; ein Index enthält keine eigenen Daten. Der nächste Start eines Builds mit V89 legt ihn wieder an. Um weiter
zurückzugehen, machen Sie mit „V88 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v89.rs` gegen eine echte, gefüllte Datei ausgeführt.

### V90 zurückrollen

Schema V90 (4.10.1) fügt drei Spalten und einen Index hinzu: `switch_hourly.cpu_n`, `mem_n` und `poe_n`, für wie viele Ablesungen eines
[Switches](switches.md) die Stundenmittelwerte von Prozessor, Speicher und PoE stehen, und `agent_outbox_weight`, Zeit und
Größe jeder Meldung in der Warteschlange eines entfernten Agenten. Eine leere Spalte heißt „nicht bekannt“, wie in jeder Zeile von davor: Die
Diagramme gewichten eine solche Stunde dann wie zuvor nach ihren beantworteten Ablesungen. V90 behält die Kompatibilitätsuntergrenze: Ein Build,
der V90 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen
ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)). Um sie dennoch von Hand zu entfernen,
stoppen Sie DENIS zuerst (auf einer Datenbank mit V91 oder neuer nehmen Sie diese zuerst zurück: „V92 zurückrollen“,
„V91 zurückrollen“), dann:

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

Was verloren geht: nur diese Zählwerte; die Mittelwerte bleiben. Um weiter zurückzugehen, machen Sie mit „V89 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v90.rs` gegen eine echte, gefüllte Datei ausgeführt.

### V91 zurückrollen

Schema V91 (4.11.0) fügt eine Tabelle hinzu, `equipment_config_files`: die [Konfigurationsdateien](config-files.md),
die zu einem Gerät der Ausstattung gespeichert sind, komprimiert und verschlüsselt. Ihr Schlüssel ist die
Einstellungszeile `config_files.key`, die nur existiert, solange es eine Datei gibt. V91 behält die
Kompatibilitätsuntergrenze: Ein Build, der V91 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf
PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)). Er zeigt die Dateien nicht, und er
**lehnt** `denis secrets rotate`, einen Wechsel des Datenschlüssels und `denis secrets downgrade-envelope` **ab**,
solange die Zeile `config_files.key` da ist, weil er nicht weiß, was diese versiegelte Zeile ist; durch die Ablehnung
wird nichts geändert. Löschen Sie die Dateien vorher in der Konsole von 4.11.0 (die Zeile verschwindet mit der
letzten), oder entfernen Sie beides von Hand: Stoppen Sie DENIS zuerst (auf einer Datenbank mit V92 nehmen Sie diese
zuerst zurück: „V92 zurückrollen“), dann:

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

Was verloren geht: jede gespeicherte Konfigurationsdatei. Laden Sie die noch benötigten vorher herunter. Um weiter
zurückzugehen, machen Sie mit „V90 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v91.rs` gegen
eine echte, gefüllte Datei ausgeführt.

### V92 zurückrollen

Schema V92 (4.11.0) fügt eine Tabelle hinzu, `finding_origins`: von welcher Schnittstelle jeder Befund eines
[verknüpften Geräts](asset-management.md#ein-gerät-mehrere-schnittstellen) kam und welchen Arbeitspunkt er hatte,
sodass *Verknüpfung aufheben* beides zurückgibt. Sonst ändert sich nichts, und V92 behält die
Kompatibilitätsuntergrenze: Ein Build, der V92 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf
PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)). Er verknüpft und löst wie zuvor: Die
Befunde und die Arbeit bleiben beim Gerät, und ein Eintrag zu einer Verknüpfung, die er beendet hat, wird später nicht
verwendet. Um die Tabelle dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst, dann:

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

Was verloren geht: nur diese Einträge, mit den Kopien der Arbeitspunkte, die bei einer Verknüpfung mit denen des
Geräts zusammengelegt wurden: Eine später gelöste Schnittstelle lässt ihre Befunde und die Arbeit daran beim Gerät.
Die Befunde und die Arbeitspunkte selbst bleiben. Um weiter zurückzugehen, machen Sie mit „V91 zurückrollen“ weiter.
Die SQLite-Schritte sind in `store/sqlite/tests_v92.rs` gegen eine echte, gefüllte Datei ausgeführt.

### V84 zurückrollen

Schema V84 (4.9.0) fügt die gespeicherte Revision der Verkehrsdatensätze hinzu und nichts sonst: einen Wert, der sich
ändert, sobald eine Beziehung, ein nachgeschlagener Name oder eine Verbindungszeile gelöscht wird (Aufbewahrung, ein
gelöschtes Gerät, das Löschen des Verbindungsverlaufs) und sobald ein verlorener Verbindungsdatensatz gezählt wird,
durch wen auch immer er geschrieben wird, bewegt von Triggern der Datenbank selbst. Auf SQLite ist es eine
Einstellungszeile, `traffic.revision` (sechzehn Zufallsbytes); auf PostgreSQL eine Sequenz, `traffic_revision_seq`,
die ein Schreibvorgang bewegt, ohne eine Zeile zu sperren. Das automatische Aktualisieren der Verkehrsseite vergleicht
sie, sodass ein gelöschter Datensatz nie mit „unverändert“ beantwortet wird. Keine Tabelle oder Spalte ändert sich,
und V84 behält die Kompatibilitätsuntergrenze: Ein Build, der V84 nicht kennt, nutzt eine solche Datenbank, wie sie
ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne
Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)); seine Löschungen lösen die Trigger aus, die
nur diese Revision ändern. Um sie dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V85
oder neuer nehmen Sie diese zuerst zurück: „V92 zurückrollen“, „V91 zurückrollen“, „V90 zurückrollen“, „V89
zurückrollen“, „V88 zurückrollen“, „V87 zurückrollen“, „V86 zurückrollen“, „V85 zurückrollen“), dann (die Trigger
zuerst):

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

Es geht nichts verloren: Ohne die Zeile (SQLite) oder die Sequenz (PostgreSQL) liest jedes automatische Aktualisieren der Verkehrsseite
die Zeilen, wie ein Klick auf **Aktualisieren**. **Was V84 auf SQLite kostet:** Jede gelöschte Zeile einer Beziehung, eines Namens oder einer Verbindung (ein
Aufbewahrungsdurchlauf, ein gelöschtes Gerät) und jede gezählte verlorene Minute schreibt auch die eine Einstellungszeile neu, in derselben
Transaktion (Vermutung: einige Mikrosekunden je Zeile; nicht gemessen). Ein neuer Datensatz löst keinen Trigger aus. Um weiter zurückzugehen,
machen Sie mit „V83 zurückrollen“ weiter. Die SQLite-Schritte sind in `store/sqlite/tests_v84.rs` gegen eine echte Datei ausgeführt.

### V83 zurückrollen

Schema V83 (4.9.0) fügt zwei Tabellen und drei Spalten hinzu. `connection_lines` hält den Vermerk jeder Verbindung (eine Zeile
je Verbindung oder Aktivitätsphase: Gerät, Gegenseite, Ports, Beginn, Dauer, Bytes, wenn sie erkennbar sind), mit zwei
Indizes; `connection_line_loss` zählt je Minute und Grund die nicht geschriebenen Datensätze. `edges` bekommt drei
nullbare Spalten, `protocol`, `protocol_why` und `port_basis`. Nichts, was ein älteres Programm liest, ändert sich, und V83 behält
die Kompatibilitätsuntergrenze: Ein Build, der V83 nicht kennt, nutzt eine solche Datenbank, wie sie ist (SQLite; auf PostgreSQL lehnt ein älterer
Build sie ab, [Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)). Er schreibt,
löscht und räumt Verbindungszeilen nicht auf, sodass der von ihnen belegte Platz belegt bleibt (und in jedem Backup ist), bis ein Build mit V83
wieder läuft oder die Tabellen gelöscht werden. Um sie von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V84 oder neuer nehmen Sie
diese zuerst zurück), dann:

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

Das Löschen einer Tabelle löscht ihre Indizes mit. Die Datei schrumpft nicht: Die frei gewordenen Seiten werden wiederverwendet oder durch
`VACUUM` zurückgegeben. Was verloren geht: die Verbindungszeilen, der Vermerk dessen, was verloren ging, und das auf Beziehungen gespeicherte Protokoll. Die
Beziehungen selbst bleiben, und im Netz ändert sich nichts. Der nächste Start eines Builds mit V83 legt die Tabellen
und Spalten wieder leer an. Um weiter zurückzugehen, machen Sie mit „V82 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v83.rs` gegen eine echte, gefüllte Datei ausgeführt.

### V82 zurückrollen

Schema V82 (4.8.0) fügt eine Tabelle hinzu, `ai_use_daily`: die KI-Nutzungsübersicht, eine Zeile je Gerät, KI-Dienst und Tag
(Verbindungen, Bytes hinaus und hinein, erste und letzte Zeit), mit zwei Indizes. Kein Domainname, keine Adresse und kein Benutzername ist darin.
Sonst ändert sich nichts, und V82 behält die Kompatibilitätsuntergrenze: Ein Build, der V82 nicht kennt, nutzt eine solche Datenbank, wie sie
ist (SQLite; auf PostgreSQL lehnt ein älterer Build sie ab, [Zurückgehen ohne Wiederherstellung](updates.md#zurückgehen-ohne-wiederherstellung-ab-460)),
er zeichnet nur die KI-Nutzung nicht auf und zeigt sie nicht. Die zwei Einstellungsschlüssel (`ai_use.enabled`, `ai_use.retention_days`) werden
von einem älteren Programm ignoriert. Um die Tabelle dennoch von Hand zu entfernen, stoppen Sie DENIS zuerst (auf einer Datenbank mit V83 oder neuer nehmen Sie diese
zuerst zurück), dann:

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

Was verloren geht: die Zeilen der KI-Nutzungsübersicht. Die Warnungen der Regeln für KI-Dienste bleiben (eine Warnung behält ihre eigenen Belege),
und die Entscheidungen je KI-Dienst sind eine Einstellung und bleiben; kein Gerät wird angefasst. Der nächste Start eines Builds mit V82
legt die Tabelle wieder leer an. Um weiter zurückzugehen, machen Sie mit „V81 zurückrollen“ weiter. Die SQLite-Schritte sind in
`store/sqlite/tests_v82.rs` gegen eine echte Datei ausgeführt.

### Der Zustell-Postausgang hat keinen Schalter

Seit 4.4 werden die Kanalmeldungen (der Warnungsstrom, gruppierte Vorfälle) im selben Datenbankschritt in den Postausgang geschrieben,
der den Zeiger des Kanals bewegt, und ein Sender verschickt sie mit Wiederholungen; ein ausgefallener Empfänger, ein Neustart oder ein
Failover verliert keine Meldung mehr, und eine Meldung wird mindestens einmal gesendet, nie genau einmal (nach einem Absturz zwischen dem
Senden und dem Vermerk, dass gesendet wurde, kann der Empfänger sie zweimal bekommen, mit demselben `Idempotency-Key` auf einem generischen Webhook).
Es gibt keine Einstellung, den Postausgang abzuschalten, und keinen zweiten, direkten Sendeweg: Ein Schalter, der nur den Sender stoppt,
würde Meldungen ungesendet anhäufen lassen. Der Rückweg ist das Rollback oben (die Zeiger werden nicht angefasst, sodass ein älterer
Build von ihnen weitermacht). Hinweise (Durchsetzungsaktionen, MSP-Sitzungen, Connector- und Erfassungsprobleme) gehen durch
denselben Postausgang, eine Zeile je Kanal, sodass ein ausgefallener Kanal für sich wiederholt wird und die anderen nicht aufgehalten werden.
Durchsetzungs- und MSP-Meldungen werden je Kanal in eigener Spur vor dem Warnungsstrom gesendet: Eine Warnung, die immer wieder
scheitert, verzögert sie nie, und sie werden nie in eine Zusammenfassung gefaltet. Die Werte stehen auf
`/metrics` (`denis_delivery_queued`, `denis_delivery_oldest_seconds`, `denis_delivery_dead_total`,
`denis_delivery_dropped_total`, `denis_delivery_attempts_total`) und als Warnungen der Zustandsseite.

In der Konsole zeigt *Einstellungen → Benachrichtigungen* dieselben Werte je Kanal (wartende Meldungen und das Alter der
ältesten, in 24 Stunden zugestellt und aufgegeben, der letzte Erfolg und Fehler, aus der Datenbank, sodass sie einen
Neustart überstehen). **Nicht zugestellte erneut senden** auf einem Kanal und **Erneut senden** auf einer Zeile der Liste *Zustellungen* reihen
eine aufgegebene Meldung erneut ein (Warnungen bis 7 Tage alt); beides wird auditiert. Der SIEM-Vorfallsstrom und der Kommandozeilen-Webhook sind Kanäle derselben Warteschlange. Eine Meldung wird 30 Tage nach der Zustellung und 90 Tage nach dem Aufgeben
behalten; wartende Meldungen werden nie nach Anzahl aufgeräumt.

### Control-Schema C2 zurückrollen (4.10.0)

4.10.0 fügt den Operatoren des MSP im Control Store eine Spalte hinzu: `must_change` (ein Techniker, der in der Konsole angelegt wurde oder ein neues
Passwort bekam, muss zuerst ein eigenes wählen). Es ist Version 8 der SQLite-`control.db` und das Control-Schema `C2` von PostgreSQL (`denis_control`). Der Schritt ist additiv und läuft schadlos erneut.

* **SQLite:** nichts zu tun. Ein älteres DENIS öffnet eine `control.db` der Version 8, liest und schreibt die Spalte nicht und
  arbeitet weiter (getestet: `schema_v8_adds_the_password_change_flag_runs_twice_and_an_older_build_still_works`). Ein
  Techniker, der sein Passwort noch ändern musste, kann sich dann mit dem Einmalpasswort anmelden, ohne gefragt zu werden.
  Ein Control Store aus einem 4.10.0-Backup wird von einem älteren Restore abgelehnt (seine Version ist höher); stellen Sie ihn mit 4.10.0 wieder her.
* **PostgreSQL:** Ein älteres DENIS lehnt ein neueres Control-Schema als sein eigenes ab (`C2`, neuer als dieser Build). Stoppen Sie DENIS
  auf jedem Knoten, entfernen Sie dann die Spalte und setzen Sie die Markierung zurück:

  ```
  ALTER TABLE denis_control.operators DROP COLUMN IF EXISTS must_change;
  UPDATE denis_control.schema_version SET version = 1;
  ```

  Dann starten Sie das ältere DENIS. (dokumentiert; der PostgreSQL-Schritt wurde kompiliert, in dieser Änderung nicht gegen einen Server ausgeführt.)

### Control-Schema C3 zurückrollen (4.10.1)

4.10.1 fügt dem Control Store eine Tabelle hinzu: `operator_addresses`, die Adressen, von denen sich ein MSP-Techniker in den letzten
30 Tagen angemeldet hat (höchstens 8 je Techniker). Es ist die Version 9 der SQLite-Datei `control.db` und das Control-Schema `C3` von
PostgreSQL (`denis_control`). Der Schritt ist additiv und läuft ohne Schaden erneut.

* **SQLite:** nichts zu tun. Ein älteres DENIS öffnet eine `control.db` der Version 9, liest und schreibt die Tabelle nicht und arbeitet
  weiter. Ein Control Store aus einem 4.10.1-Backup wird von einer älteren Wiederherstellung abgelehnt (seine Version ist höher); stellen Sie ihn mit
  4.10.1 wieder her.
* **PostgreSQL:** Ein älteres DENIS lehnt ein neueres Control-Schema als sein eigenes ab (`C3`, neuer als dieser Build). Stoppen Sie DENIS auf
  jedem Knoten, entfernen Sie dann die Tabelle und setzen Sie die Markierung zurück:

  ```
  DROP TABLE IF EXISTS denis_control.operator_addresses;
  UPDATE denis_control.schema_version SET version = 2;
  ```

  Starten Sie dann das ältere DENIS (um vor 4.10.0 zu gehen, machen Sie mit „Control-Schema C2 zurückrollen“ weiter). (dokumentiert; der
  PostgreSQL-Schritt wurde kompiliert, in dieser Änderung nicht gegen einen Server ausgeführt.)

### Control-Schema C4 zurückrollen (4.10.1)

4.10.1 fügt dem Control Store eine zweite Tabelle hinzu: `remote_used_hosts`, die Portalnamen, die verbunden gewesene Kunden aufgegeben
haben; ein solcher Name wird nie einem anderen Kunden gegeben. Es ist die Version 10 der SQLite-Datei `control.db` und das Control-Schema
`C4` von PostgreSQL (`denis_control`). Der Schritt ist additiv und läuft ohne Schaden erneut.

* **SQLite:** nichts zu tun. Ein älteres DENIS öffnet die Datei, liest die Tabelle nicht und arbeitet weiter; ein Name, der freigegeben wird,
  während das ältere DENIS läuft, wird nicht aufbewahrt.
* **PostgreSQL:** Stoppen Sie DENIS auf jedem Knoten, entfernen Sie dann die Tabelle und setzen Sie die Markierung zurück (die aufbewahrten Namen gehen verloren):

  ```
  DROP TABLE IF EXISTS denis_control.remote_used_hosts;
  UPDATE denis_control.schema_version SET version = 3;
  ```

  Starten Sie dann das ältere DENIS (um vor 4.10.1 zu gehen, machen Sie mit „Control-Schema C3 zurückrollen“ weiter). (dokumentiert; der
  PostgreSQL-Schritt wurde kompiliert, in dieser Änderung nicht gegen einen Server ausgeführt.)

### Wiederherstellungscodes nach dem Zurückgehen (4.10.0)

4.10.0 speichert die Wiederherstellungscodes der Authenticator-App in neuer Form und wandelt die vorhandenen etwa eine Minute nach
seinem Start um (nach einer Aktualisierung: sobald die neue Version bestätigt ist). Es gibt keinen Schemaschritt, und die Kompatibilitätsuntergrenze bleibt, sodass
ein älteres DENIS die Datenbank öffnet, aber die neue Form nicht kennt: Es **lehnt** jeden umgewandelten Wiederherstellungscode
und jeden mit 4.10.0 erzeugten ab. Nichts wird durchgelassen, was nicht durchgelassen werden sollte.

* **Nicht betroffen:** das Passwort mit einem Code aus der App, Passkeys, Single Sign-on.
* **Eine Aktualisierung, die vor der Bestätigung von selbst zurückgeht**, hat nichts umgewandelt; nur in diesen
  Minuten mit 4.10.0 erzeugte Codes werden danach abgelehnt.
* **Bevor Sie von Hand zurückgehen:** Stellen Sie sicher, dass sich mindestens ein Administrator mit der App oder einem Passkey anmelden kann, nicht nur
  mit einem Wiederherstellungscode.
* **Nach dem Zurückgehen:** Jeder, der Wiederherstellungscodes will, erzeugt neue (*Mein Konto* → *Neue Wiederherstellungscodes*, mit dem
  Passwort und einem Code aus der App). Jemand ohne die App wird von einem Administrator zurückgesetzt (*Benutzer* → *Zurücksetzen*) oder auf dem
  Host mit `denis user reset-mfa <name>`. Die nächste Aktualisierung auf 4.10.0 oder neuer wandelt solche Codes wieder um; umgewandelte Codes, die
  nicht verwendet oder ersetzt wurden, funktionieren dort wieder.
* **Das Wiederherstellen der vor der Aktualisierung erstellten Kopie** bringt die Codes zurück, wie sie damals waren, auch für die ältere Version. Seit
  dieser Kopie verwendete Codes funktionieren wieder.
* **Hochverfügbarkeitspaar:** Aktualisieren Sie beide Knoten. Übernimmt ein Knoten mit älterer Version, lehnt er Wiederherstellungscodes ab,
  bis wieder ein Knoten mit 4.10.0 führt.

Es gibt keinen Befehl, der die Codes zurückwandelt: Die frühere Form lässt sich nicht aus der neuen ausrechnen.

## Die Bedrohungsliste auffrischen

`--threat-list bad-ips.txt` wird neu gelesen, sobald sich die Datei ändert, sodass das Auffrischen ein Cron-Job ist, der die
Datei ersetzt (unter einem temporären Namen schreiben und umbenennen, damit DENIS nie eine halb geschriebene Datei liest). Ist die neue Datei kaputt,
behält DENIS die alte Liste und protokolliert eine Warnung. Für die öffentlichen Sperrlisten (abuse.ch Feodo Tracker, ThreatFox und URLhaus, Spamhaus DROP und
ASN-DROP, die Tor-Exit-Liste) kann DENIS selbst abrufen und
auffrischen, per Opt-in unter *Einstellungen* → **Daten** → **Quellen für Bedrohungslisten**, siehe
[Erkennungsregeln › `threat_list_match`](detection-rules.md#threat_list_match-kontakt-mit-einer-bekannt-schädlichen-adresse-braucht---flows-und-eine-bedrohungsliste).

## Protokolle

DENIS protokolliert nach Standardfehler (systemd: `journalctl -u denis`). `RUST_LOG=debug` fügt Details hinzu. Geheimnisse (Webhook-URLs, Schlüssel, Passwörter, Tokens) werden nie protokolliert.

## Details aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen standen. Die Konsole zeigt eine kurze Fassung hinter der kleinen (i)-Schaltfläche nach der Beschriftung, die sie erklärt; „Mehr in der Doku“ darin führt hierher.

* Zustandsseite: Probleme kommen zuerst, in Gruppen. Dann eine Zeile für jede Funktion, auch für die ausgeschalteten, dann dieser Server und seine Hintergrundarbeit. Siehe [Die Zustandsseite](#die-zustandsseite).
* Wie oft das neueste lokale Backup zusätzlich an Ihr konfiguriertes Backup-Ziel übertragen wird, unabhängig vom Zeitplan oben.
* 1 bis 1095 Tage (3 Jahre). 180 Tage (6 Monate) sind ein vernünftiger Standard; ein belebtes Netz mit eingeschalteter Verbindungsaufzeichnung kann über lange Zeiträume eine große Datenbank erzeugen, halten Sie dies also so kurz, wie Ihr Berichtsbedarf erlaubt.

<!-- source-sha256: 4b721f56c2d7ce125b39191f5d635ecda4598cb74fff906281199dc509523db6 -->
