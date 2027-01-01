# Aktualisierungen

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/updates.md).*

DENIS kann Ihnen sagen, wenn eine neue Version erschienen ist, Ihnen zeigen, was sich geändert hat, und sie für Sie installieren: **jetzt oder zu einem Zeitpunkt, den Sie
wählen**, mit vorherigem Backup und ohne Ihre Daten anzutasten. **Sicherheitsaktualisierungen installieren sich von selbst** (bei einer neuen Installation
seit 4.2 standardmäßig an, mit einem Schalter abschaltbar): siehe
[Automatische Sicherheitsaktualisierungen](#automatische-sicherheitsaktualisierungen).

## So funktioniert es für Sie

1. Alle paar Stunden fragt DENIS GitHub, ob es ein neueres **Release** gibt. Falls ja, erscheint unter der Kopfzeile eine Leiste:
   *„DENIS 4.11.0 ist verfügbar. Was ist neu“* (jeder sieht sie; installieren können nur Administratoren).
2. **Was ist neu** öffnet das Änderungsprotokoll und Ihre Wahlmöglichkeiten:
   * **Jetzt installieren**: Eine Fortschrittsliste zeigt jeden Schritt; die Seite lädt mit der neuen Version neu.
   * **Planen**: Wählen Sie einen Zeitpunkt (zum Beispiel heute Nacht um 03:00); DENIS installiert dann.
   * **In 3 Tagen erinnern** oder **Diese Version überspringen**.
3. **Einstellungen → System → Aktualisierungen** zeigt die aktuelle Version, wann DENIS zuletzt geprüft hat, und **Jetzt nach Aktualisierungen suchen**.

## Was bei einer Installation geschieht und warum sie sicher ist

| Schritt | Einzelheit |
|---|---|
| Prüfen | Die Prüfsummenliste des Releases muss eine gültige **Signatur** mit einem der [beiden Release-Schlüssel](#die-zwei-release-schlüssel) des Projekts tragen (die öffentlichen Schlüssel sind in Ihr DENIS eingebaut). Eine Datei, die nicht zur signierten Prüfsumme passt, wird abgelehnt. Ein kompromittiertes GitHub-Konto allein kann Ihnen keinen Code unterschieben. |
| Testen | Das neue Programm wird nach seiner Version gefragt, bevor etwas ersetzt wird; kann es auf diesem Rechner nicht laufen, hält die Aktualisierung an, ohne etwas zu ändern. |
| Sichern | **Ab 4.6.0 gehört auf SQLite die Kopie zur Migration:** Das neue Programm schreibt bei seinem ersten Start und bevor es etwas ändert eine geprüfte Kopie jeder Datenbank, die es aktualisieren wird, in den Ordner `backups` (`denis-before-<version>-<time>.db`, nur für den Eigentümer; die neuesten fünf je Ordner bleiben; Mandanten in `backups/tenants/<id>/`). Das deckt jeden Weg der Aktualisierung ab (diesen Knopf, ein Paket, ein Container-Image, eine Person, die das Programm ersetzt), und zwischen Kopie und Upgrade kann nichts geschrieben werden. Das Installationsprogramm prüft vorher nur, ob die Kopien hineinpassen, und beginnt die Aktualisierung sonst nicht: das Doppelte der Größe jeder Datenbank (mit ihrem Write-Ahead-Log), die das neue Programm aktualisiert, addiert über alle Datenbanken, deren Kopien auf dieselbe Platte gehen; eine Datenbank, die das neue Programm nicht aktualisiert, braucht keinen Platz. Das neue Programm prüft vor jeder Kopie erneut: das Doppelte der Datenbankgröße oder das Einfache, wenn eine von 4.5.x installierte Aktualisierung bereits eine Kopie dieser Datenbank besitzt (siehe [Freier Speicherplatz für eine Aktualisierung](#freier-speicherplatz-für-eine-aktualisierung)). Lässt sich die Kopie beim Start nicht erstellen, wird die Datenbank **nicht** aktualisiert, und der Start scheitert (das vorherige Programm öffnet die unberührte Datei weiterhin); `DENIS_MIGRATE_WITHOUT_COPY=1` aktualisiert ohne die Kopie, auf eigenes Risiko (die Zustandsseite sagt es). Auf PostgreSQL macht das Installationsprogramm weiterhin vor dem Wechsel einen `pg_dump` (Mandanten: je ein Archiv daneben; schlägt eines davon fehl, beginnt die Aktualisierung nicht); eine außerhalb des eingebauten Updaters durchgeführte Aktualisierung macht dort keinen, machen Sie also selbst einen. Von 4.5.x installierte Aktualisierungen machten die Kopie wie bisher im alten Programm. |
| Wechseln | Das alte Programm wird als `denis.previous` behalten, das neue nimmt seinen Platz ein, und DENIS startet **an Ort und Stelle** neu (derselbe Prozess, dieselben Argumente). |
| Bestätigen | Die Aktualisierung gilt als erledigt, wenn die neue Version mindestens eine Minute gelaufen ist **und** ihre Pflichtbestandteile funktionieren (siehe [Wie eine Aktualisierung bestätigt wird](#wie-eine-aktualisierung-bestätigt-wird)); Zeit allein bestätigt sie nicht. Bis dahin (höchstens etwa elf Minuten, nachdem die neue Version fertig gestartet ist) startet DENIS von selbst keine automatische Reaktion; siehe [Nie mitten in einer Durchsetzungsaktion](#nie-mitten-in-einer-durchsetzungsaktion). Scheitert der Start der neuen Version zweimal, kommt **automatisch die vorherige Version zurück**. Ab 4.6.0 wird die Datenbank nur dann aus ihrer Kopie zurückgespielt, wenn die vorherige Version die aktualisierte nicht verwenden kann ([Zurückgehen ohne Wiederherstellung](#zurückgehen-ohne-wiederherstellung-ab-460)); die Konsole sagt Ihnen, was passiert ist. |

### Zwei Signaturen (4.11.0)

Ab 4.11.0 trägt eine Version **zwei** Signaturen auf ihrer Prüfsummenliste: die Ed25519-Signatur des Release-Ablaufs
(`SHA256SUMS.sig`) und eine Post-Quanten-Signatur, **SLH-DSA-SHA2-256s** (FIPS 205; `SHA256SUMS.sig2`), die der
Hersteller von DENIS auf einer eigenen Maschine hinzufügt, nachdem die Version gebaut wurde. Die signierten Listen und
die Liste der Versionen auf usedenis.com bekommen eine Kopie mit beiden (`lists-v2.json`, `latest-v2.json`).

* **In 4.11.0 entscheidet die erste Signatur, wie bisher.** DENIS prüft die zweite jeder Version, die es installiert,
  und sagt das Ergebnis: unter *Einstellungen → System → Aktualisierungen*, im Protokoll und in `GET /api/update`
  (`second_signature`: `good`, `missing`, `unread` oder `bad`). Eine Version, die sie noch nicht hat oder deren zweite
  Signatur sich nicht verifizieren lässt, wird trotzdem installiert. Wenn DENIS sagt, dass eine sich nicht
  verifizieren ließ, melden Sie es bitte dem DENIS-Projekt.
* 4.11.0 prüft die erste Signatur der Listen und der Liste der Versionen und liest die Kopien mit beiden nicht.
* **Eine spätere Version wird beide verlangen**, sodass weder ein bekannt gewordenes Build-Geheimnis noch das Brechen
  eines Algorithmus genügt, um Ihnen ein Programm unterzuschieben. Geplant ist das für 4.11.1.
* **Der Installer meldet die zweite Signatur und verlangt sie nie**, und er prüft sie nur, wenn die Maschine OpenSSL
  3.5 oder neuer hat (ältere kennen den Algorithmus nicht). Die Installation von Hand bleibt daher immer möglich.
* Solange der neuesten Version noch eine ihrer Dateien fehlt, bietet die Aktualisierungsprüfung die neueste
  vollständige davor an, sodass eine Version, die gerade fertiggestellt wird, die installierbare nicht aufhält.
* DENIS 4.10 und älter prüfen nur die erste Signatur und aktualisieren wie gewohnt auf 4.11.0.
* **Eine eigene Kopie der Release-Dateien** (ein Spiegel in Ihrem Netzwerk) braucht für 4.11.0 nichts Neues. Fügen Sie
  `SHA256SUMS.sig2`, `lists-v2.json` und `latest-v2.json` hinzu, bevor Sie eine Version installieren, die sie
  verlangt.

### Die zwei Release-Schlüssel

Seit 4.10.1 akzeptiert ein DENIS eine Signatur von jedem der beiden darin eingebauten Schlüssel. Der
**Hauptschlüssel** signiert jedes Release. Der **Reserveschlüssel** signiert nichts, solange der Hauptschlüssel sicher
ist; seine private Hälfte wird offline verwahrt. Geht der Hauptschlüssel je verloren oder wird er bekannt, wird das
nächste Release mit dem Reserveschlüssel signiert und installiert sich wie jedes andere, und es akzeptiert den alten
Hauptschlüssel nicht mehr. Was diese Dokumentation über „den Release-Schlüssel“ sagt, gilt für beide: die
Aktualisierungsschaltfläche, automatische Aktualisierungen, den Ausweich-Host, entfernte Agenten, die signierten
Listen und das Installationsprogramm. Ein DENIS, das älter als 4.10.1 ist, kennt nur den Hauptschlüssel und müsste
dann von Hand mit dem Installationsprogramm aktualisiert werden. Die Schlüssel, die Lizenzen signieren, sind andere.

Ihre Daten werden durch die Aktualisierung nicht verändert: Die neue Version migriert die Datenbank vorwärts, genau wie bei jedem
manuellen Upgrade, nachdem das Backup existiert. Angeboten werden nur neuere Versionen; ein Downgrade wird nie installiert.

## Wenn eine automatische Rücknahme nicht möglich ist

### Zurückgehen ohne Wiederherstellung (ab 4.6.0)

Jede Datenbank trägt eine **Kompatibilitätsuntergrenze**: das älteste DENIS, das sie noch verwenden kann (die Einstellungszeile
`schema.min_reader`, zum Beispiel `{"schema": 65, "version": "4.6.0"}`). Die meisten Formatänderungen fügen nur Dinge hinzu (eine Tabelle, eine
Spalte mit Standardwert), die ein älteres DENIS schlicht nicht betrachtet; sie lassen die Untergrenze, wo sie ist. Nur eine Änderung, die ein
älteres DENIS falsch lesen würde, hebt sie an, und die Versionshinweise sagen, wenn ein Release das tut. Ein DENIS auf oder über der Untergrenze öffnet eine
Datenbank, auch wenn ihre Formatnummer neuer ist als seine eigene: Nichts wird migriert, die Nummer nicht geändert, eine
Warnung im Protokoll sagt es, und `GET /api/health` zeigt das Format der Datenbank, das des Programms und die Untergrenze (Feld
`ha.schema`).

Hat also eine Aktualisierung die Untergrenze nicht angehoben und die neue Version muss zurück, **wird nur das Programm getauscht: nichts wird
wiederhergestellt, und nichts seit der Aktualisierung Aufgezeichnetes geht verloren** (Warnungen, Einstellungen, die Aufzeichnung noch auf Geräten liegender Sperren). Hat
sie die Untergrenze angehoben, wird die vor dem Upgrade gemachte Kopie wie bisher zurückgespielt; alles nach dieser Kopie Aufgezeichnete ist
nicht in der wiederhergestellten Datenbank. Die Entscheidung fällt je Datenbank (die Hauptdatenbank und die jedes Mandanten), und die Rücknahmenotiz sagt für jede, ob sie behalten oder wiederhergestellt wurde. Solange eine Aktualisierung nicht bestätigt ist, sagt der Aktualisierungsstatus der API,
was es wäre (`rollback_kind`: `swap`, `restore` mit `copy_at`, dem Zeitpunkt der Kopie, oder `manual`; das
Aktualisierungsfeld der Konsole zeigt es in 4.6.0 noch nicht).

In 4.7.0 heben zwei Arten von Daten die Untergrenze in der Transaktion an, die sie schreibt (sonst tut nichts aus 4.7.0 das): ein versiegeltes
Client-Geheimnis für die einmalige Anmeldung (Single Sign-on) und eine in die Erprobung gegebene Bedrohungsliste (ein älteres DENIS kennt keine Erprobung und ließe eine solche
Liste jeden Treffer selbst sperren). Eine Datenbank, die keines von beiden enthält, behält ihre Untergrenze, und 4.6.x verwendet sie auf SQLite weiterhin;
eine, die eines enthält, wird beim Zurückgehen aus der Kopie wiederhergestellt. Ohne Wiederherstellung: Halten Sie DENIS an und führen Sie
`denis secrets undo-v77` aus ([Betrieb](operations.md#v77-zurückrollen)).

4.10.0 hebt die Untergrenze nicht an, aber eine ältere Version lehnt die Wiederherstellungscodes der Authenticator-App ab, die 4.10.0
umgewandelt oder erstellt hat (die Anmeldung mit der App selbst ist nicht betroffen):
[Wiederherstellungscodes nach dem Zurückgehen](operations.md#wiederherstellungscodes-nach-dem-zurückgehen-4100).

Grenzen, klar benannt:

* Das funktioniert zwischen zwei Versionen, die beide die Untergrenze kennen: **4.6.0 und neuer, auf SQLite**. Das Zurückgehen von 4.6.0 auf
  4.5.x funktioniert wie bisher (die Kopie wird wiederhergestellt), weil 4.5.x jede neuere Formatnummer ablehnt. Die erste Aktualisierung, die
  ohne Wiederherstellung zurückgehen kann, ist die von 4.6.0 auf die Version danach.
* **PostgreSQL:** in 4.6.0 unverändert. Die Untergrenze wird festgehalten, und ein Programm darunter wird mit einer Meldung abgelehnt, die
  die nötige Version nennt, aber ein älteres Programm lehnt eine neuere Schemanummer weiterhin ab, und es gibt **keine automatische Rückkehr nach
  einer Schemaänderung** (siehe den ersten Punkt unten).
* Dass ein älteres DENIS auf einer neueren, nur erweiterten Datenbank arbeitet, ist **mit automatisierten Tests getestet** (die gesamte Vertragsliste des Speichers läuft gegen eine solche Datenbank), noch nicht auf einer echten Installation: Der erste echte Fall ist 4.6.0 und die Version
  danach.

### Wenn es nicht von selbst zurückgehen kann

Die Starts werden gezählt, sobald das neue Programm seine Optionen gelesen, seine Sperre genommen und seine Daten
gefunden hat. Eine Version, die davor scheitert (sie lehnt zum Beispiel eine Option ab, die Sie verwenden), wird nicht
gezählt: Setzen Sie das alte Programm von Hand zurück.

Nach einem Wechsel muss das neue Programm mindestens eine Minute laufen und zeigen, dass es funktioniert (siehe unten). Scheitert der Start zweimal, setzt der dritte Start das vorherige
Programm zurück (und auf SQLite die Datenbank von vor der Aktualisierung, wenn sich ihr Format geändert hatte). Ab 4.6.1 zählt ein Start nur innerhalb von 24 Stunden
nach der Installation als gescheiterter Start, und nicht, während ein Agent läuft und auf seinen Master wartet (Zustand *confirmed pending
master*): Neustarts nach einem Stromausfall oder Reboot während eines langen Ausfalls bringen die vorherige Version nicht mehr zurück. Eine als eingeschränkt
beurteilte Version (siehe [Wie eine Aktualisierung bestätigt wird](#wie-eine-aktualisierung-bestätigt-wird)) geht beim nächsten Start dennoch zurück. Seit 4.5.0 werden zwei Fälle (und seit 4.5.2 ein dritter, zuletzt in dieser Liste)
abgelehnt, statt halb ausgeführt zu werden, und das neue Programm startet weiter:

* **PostgreSQL, das Schema wurde migriert.** Das alte Programm lehnt ein Schema ab, das neuer ist als es selbst (auch
  in 4.6.0, egal was die Kompatibilitätsuntergrenze sagt: PostgreSQL verwendet die Untergrenze noch nicht), sodass das
  Zurücksetzen beide Knoten startunfähig ließe. DENIS hält die Schemaversion vor der Aktualisierung und die fest, die
  das neue Programm nach dem Öffnen der Datenbank vorfand; weichen sie ab, setzt es das alte Programm nicht zurück.
  Die Notiz (im Aktualisierungsfeld der Konsole und bei jedem Start im Protokoll) nennt beide Versionen und den Dump
  von vor der Aktualisierung. Zum manuellen Zurückgehen: DENIS auf beiden Knoten anhalten, diesen Dump mit `pg_restore
  --clean` wiederherstellen und dann die vorherige Version starten. Der Dump enthält das Hauptschema und das
  Control-Schema. Seit 4.10.1 hat jedes Mandantenschema ein eigenes Archiv daneben, im Ordner
  `denis-before-<version>-<time>.db.tenants` (von 4.5 bis 4.10.0 waren sie im Dump selbst). Stellen Sie mit Mandanten
  in eine neue, leere Datenbank wieder her: zuerst den Dump als der Benutzer, mit dem DENIS sich verbindet, dann jedes
  `t_<id>.dump` als Datenbankadministrator mit `pg_restore --dbname=<new database>`: Seine Tabellen gehören der Rolle
  des Mandanten, die existieren muss (auf demselben Server tut sie das). Eine neue Version, die scheitert, bevor sie
  die Datenbank öffnet, wird wie bisher zurückgenommen.
* **`denis.previous` fehlt.** Nichts wird geändert (auch die Datenbank nicht), und die Notiz sagt das.
* **Eine Wiederherstellungskopie lässt sich nicht erstellen oder besteht die Prüfung nicht** (kein Platz, ein
  beschädigtes Backup, ein fehlendes Backup einer Datenbank, deren Format sich geändert hat). Seit 4.5.2 wird die
  Wiederherstellungskopie jeder Datenbank (der Standarddatenbank und jedes Mandanten) neben die Datenbank geschrieben,
  synchronisiert und mit der Integritätsprüfung von SQLite geprüft, *bevor* etwas geändert wird; scheitert eine davon,
  wird nichts geändert, das Programm nicht zurückgesetzt, und die Notiz nennt die Datenbank. Seit 4.10.1 ist ein
  Grund, der vorübergehen kann (kein Platz, eine Datenbank, in die ein anderes Programm schreibt), nicht endgültig:
  Die nächsten Starts versuchen es erneut, insgesamt fünfmal.

Sind die Kopien bereit, wird die Marke als „restoring“ neu geschrieben und das Programm zurückgesetzt; jede Datenbank wird dann
mit einem einzigen Umbenennen umgeschaltet (die ersetzte bleibt mit ihrem Write-Ahead-Log als `...failed-<time>` daneben; die
wiederhergestellte Datenbank trifft nie auf das alte Log). Die Rücknahme gilt erst als erledigt, und die Marke wird erst entfernt, wenn jede
Datenbank als zurück bestätigt ist. Ab 4.6.1 werden die Notiz und der Vermerk, der eine automatische Aktualisierung davon abhält, dieselbe
Version erneut zu installieren, geschrieben (und synchronisiert), bevor die Marke entfernt wird, und das Installationsprogramm synchronisiert das neue Programm und
`denis.previous` vor dem Wechsel auf die Platte, sodass ein Stromausfall im falschen Moment keine leere Programmdatei hinterlassen kann. Wird sie unterbrochen oder lässt sich ein Mandant nicht umschalten, bleibt die Marke, und der nächste
Start beendet die Wiederherstellung; die Notiz sagt, was noch offen ist. Die Marke hält außerdem fest, welche Datenbanken die Rücknahme
zurücksetzen will und in welchem Format jede damals war, und der Wiederholungsversuch hält sich daran:

* Eine Datenbank wird nur zurückgesetzt, wenn sie noch in dem Format ist, das sie bei Beginn der Rücknahme hatte. Eine, die seither weitergezogen ist
  (ein neueres Programm hat sie migriert), wird nie durch das Backup von vor der Aktualisierung ersetzt.
* Eine fehlende Datenbank wird nur zurückgesetzt, wenn diese Rücknahme sie selbst beiseitegelegt hat, was die Beiseite-Datei beweist (die Marke
  nennt vor dem Umbenennen die Datei, unter der die Datenbank beiseitegelegt wird, und der Wiederholungsversuch stellt eine fehlende Datenbank nur her, wenn
  diese Datei existiert und genau die geplante ist); ein gelöschter Mandant oder eine aus anderem Grund verschwundene Datenbank
  bleibt fehlend, und die Notiz sagt das, mit dem Backup, aus dem man sie von Hand wiederherstellt.
* Eine gerade beginnende Rücknahme nimmt nur eine Datenbank, die die Aktualisierung migriert hat: Ihr Format muss über dem vor der
  Aktualisierung liegen und nicht über dem, was das zurückzunehmende Programm schreibt. Eine ältere oder eine, die ein späteres Programm migriert hat, bleibt
  genau wie sie ist, und die Notiz sagt das. Unmittelbar bevor eine Datenbank beiseitegelegt wird, wird sie noch einmal geprüft (Format und
  Dateiidentität); eine seit dem Plan geänderte Datenbank bleibt unberührt.
* Das alte Programm wird erst gestartet, nachdem der Tausch geprüft ist: Die Marke hält den Hash von `denis.previous` fest, und die
  Datei am Pfad des Programms muss ihn haben. Auf einen gescheiterten Tausch (auch zusammen mit einem gescheiterten Schreiben der Marke) folgt nie
  ein Start des gerade zurückgenommenen Programms, und ein fehlendes `denis.previous` allein ist kein Beweis, dass
  das alte Programm an seinem Platz ist; der nächste Start versucht es erneut.
* Nur das zurückgenommene Programm und die Version, auf die zurückgenommen wird, beenden eine Rücknahme. Läuft eine dritte Version
  (ein dazwischen erfolgtes Paket- oder Image-Upgrade), wird die Marke mit einer Notiz verworfen, und die Datenbanken bleiben
  wie sie sind; die Backups von vor der Aktualisierung bleiben im Backup-Ordner.
* Ist das neue Programm noch an seinem Platz (das alte ließ sich nicht zurücksetzen, zum Beispiel wegen voller Platte), läuft es
  weiter, statt sich neu zu starten; nach dem dritten gescheiterten Start wird die Rücknahme mit einer Notiz aufgegeben, wie eine
  Rücknahme ohne `denis.previous`.
* **Wenn eine Datenbank nach einer Rücknahme nicht zurück ist** (4.11.0). Eine Datenbank, die beiseitegelegt wurde und deren Kopie noch
  nicht an ihren Platz gebracht werden konnte (volle Platte, eine Kopie, die weg ist), verhindert jeden Start, auch wenn es die Datenbank
  eines einzelnen Mandanten ist: DENIS würde dort eine leere anlegen. Die Notiz nennt den Platz und die Datei, als die die neuere
  Datenbank aufbewahrt wird (`...failed-<time>`). Beheben Sie die Ursache (Platz schaffen, das Backup dorthin zurücklegen, wo die Notiz es
  nennt) und starten Sie DENIS: Die Rücknahme geht weiter. Ist das Backup endgültig weg, stoppen Sie DENIS und legen Sie entweder ein
  anderes, von der vorherigen Version erstelltes Backup an den Platz der Datenbank, oder machen Sie mit der neueren Version weiter:
  Benennen Sie die aufbewahrte Datei zurück (und ihre `-wal`-Datei, falls es eine gibt) und installieren Sie das Programm der neueren
  Version erneut.
* **Rücknahme auf eine Version vor 4.5.2.** Diese Programme kennen die Marke „restoring“ nicht und entfernen sie bei ihrem
  ersten Start. Eine Datenbank, die sich nicht zurückschalten ließ (die Notiz nennt sie und ihr Backup), wird dann nicht erneut versucht: Stellen Sie
  sie von Hand aus dem in der Notiz genannten Backup wieder her, bevor Sie das ältere Programm starten.

In beiden Fällen wird die Aktualisierung nicht mehr gegen weitere Starts gezählt; sobald die Version bestätigt ist, verschwindet die Notiz.
Ein Knoten eines Paares, der nach einer Aktualisierung als Bereitschaftsknoten zurückkommt, ist bestätigt, wenn sein Zustands-Antwortdienst antwortet (nach mindestens einer Minute),
sodass Neustarts, während der andere Knoten führt, eine funktionierende Version nicht mehr zurücknehmen.

**Was eine Rücknahme prüft und meldet (4.5.3).**

* *Eine Lesung je Datenbank.* Die Rücknahme liest jede Datenbankdatei einmal (Gerät und Inode, Größe, Änderungszeit und
  SQLite-`user_version`, zusammen erfasst), entscheidet über die Eignung, erstellt die Wiederherstellungskopie, schreibt ihren Plan in die Marke
  und vergleicht unmittelbar vor dem Tausch mit genau diesem Schnappschuss. Eine Datei, die seither an die Stelle getreten ist (ein anderes
  Programm, ein Paket-Upgrade, eine manuelle Wiederherstellung), ist ein anderer Schnappschuss und bleibt unberührt, wobei die Marke behalten wird. Nach
  dem Umbenennen wird die Datei unter dem Beiseite-Namen noch einmal verglichen; eine andere, die dazwischengerutscht ist, wird zurückgesetzt. Eine als fehlend
  gesehene Datenbank wird nur mit dem Beweis der eigenen Beiseite-Datei der Rücknahme wiederhergestellt, und nur solange der Pfad noch leer ist. Was
  bleibt, ist die Zeit zwischen zwei Systemaufrufen (das Umbenennen selbst lässt sich nicht bedingt machen); führen Sie während einer laufenden Rücknahme kein anderes Programm auf
  dem Datenverzeichnis aus.
* *Das alte Programm ist das festgehaltene.* Die Installation hält den SHA-256 des Programms fest, das sie als `denis.previous` behielt; die
  Rücknahme lehnt ein `denis.previous` mit anderem Hash ab und eines, das mit dem laufenden Programm identisch ist (es gäbe nichts,
  wohin man zurückgehen könnte). Der festgehaltene Digest wird nie durch eine neuere Lesung ersetzt, auch nicht über eine fortgesetzte Rücknahme hinweg. Das Programm
  wird kurz vor dem Start noch einmal gehasht und muss weiterhin das geprüfte sein.
* *Programm und Datenbanken werden getrennt gemeldet.* Die Notiz sagt, dass das Programm zurückgesetzt wurde, und getrennt, welche Datenbanken
  wiederhergestellt wurden, und führt die auf, die die Rücknahme nicht angerührt hat, weil sie nicht beweisen konnte, dass sie von der Aktualisierung stammen
  (`DATABASES LEFT FOR MANUAL RESTORATION`, jede mit ihrem Backup). Die Liste wird auch in
  `update-manual-restore.txt` im Backup-Ordner aufbewahrt. Stellen Sie diese von Hand bei angehaltenem DENIS wieder her.
* *Grenze.* Ein DENIS älter als 4.5.2 kennt keinen Plan in der Marke und verwirft die Marke beim ersten Start (siehe oben).
  Eine Rücknahme darauf braucht das Verfahren der manuellen Wiederherstellung.

### Wie eine Aktualisierung bestätigt wird

Seit 4.5.3 ist der Ein-Minuten-Zeitgeber nur eine Untergrenze. Die Marke einer Aktualisierung wird entfernt (die Aktualisierung ist bestätigt), wenn die
laufende Version gezeigt hat, dass ihre Pflichtbestandteile funktionieren:

| Modus | Bestätigt, wenn |
|---|---|
| Kollektor (Konsole) | die Konsole auf ihrer eigenen Adresse eine Anfrage beantwortet (seit 4.10.1; bis dahin genügte ein offener Port) mit einer vollständigen HTTP-Antwort, über HTTPS, wenn sie das anbietet (ab 4.11.0; eine Verbindung, die nur geschlossen wird, ist keine Antwort), die Datenbank ein Schreiben annimmt und der Mitschnitt nicht auf jeder Schnittstelle ausgefallen ist. Ein ruhiges Netzwerk ist gesund: Kein Verkehrszähler wird betrachtet. |
| Bereitschaftsknoten eines Paares | der Zustands-Antwortdienst antwortet. |
| Agent | der erste Bericht dem Master zugestellt wurde. |

* **Ein nicht erreichbarer Master** (Verbindung abgelehnt, Zeitüberschreitung, keine Route: ein WAN-Ausfall) ist nicht die Schuld der neuen Version.
  Der Zustand des Agenten ist **confirmed pending master** (Feld `update` in `/api/health`, die Notiz in der Konsole und
  `update-status.json` im Backup-Ordner). Die Marke bleibt, **nichts wird zurückgenommen**, wie lange der Ausfall auch dauert, und
  die Version wird durch den ersten zugestellten Bericht bestätigt. Ab 4.6.1 zählt ein Neustart des Agenten in diesem Zustand (ein Stromausfall, ein
  Reboot) auch nicht als gescheiterter Start. (Vermutung: DENIS kann vom Agenten aus nicht erkennen, ob der Master
  aus einem eigenen Grund ausgefallen ist; es behandelt jeden Transportfehler gleich.) Ein Master, der geantwortet und den Bericht abgelehnt hat
  (ein abgelehntes Paket, HTTP 500, ein abgelehntes Token), ist ein gescheitertes Senden: eingeschränkt.
* **Beeinträchtigt** ist ein Pflichtbestandteil, der nach der ersten Minute ausfiel, oder einer, der nach zehn Minuten noch nicht bereit ist.
  Die Notiz in der Konsole, das Protokoll und das Zustandsfeld `update: degraded` sagen, welcher. Ist die automatische Rückkehr **an** (Standard),
  wird die Aktualisierung dann wie ein gescheiterter Start behandelt: DENIS startet einmal neu, und der Start-Wächter setzt die vorherige Version zurück.
  Mit `--auto-rollback off` wird nichts neu gestartet oder wiederhergestellt; entscheiden Sie von Hand, ob Sie zurückgehen (die Notiz nennt die Schritte).
  Eine Version, die sich später erholt, wird bestätigt.
* Die Bestätigung ist an die Aktualisierung gebunden, für die sie begonnen wurde (beide Versionen und die festgehaltenen Digests des alten und des neuen
  Programms); eine Marke einer anderen Aktualisierung wird von ihr nie entfernt. Eine Marke, die da ist und nicht
  gelesen werden kann, gilt nicht als abgeschlossene Aktualisierung (4.11.0): Sie bleibt und wird erneut angesehen.
  Ein Zustand, der nicht in `update-status.json` geschrieben werden konnte, wird beim nächsten Nachsehen geschrieben.
* **Bis zur Bestätigung startet DENIS von selbst keine automatische Reaktion** (Haltepunkt (b), siehe
  [Nie mitten in einer Durchsetzungsaktion](#nie-mitten-in-einer-durchsetzungsaktion)); Aufhebungen und Abläufe
  laufen, und eine Person kann weiterhin sperren, sofern das Zurückgehen von der Aktualisierung nicht die Datenbank aus ihrer Kopie zurückspielen würde (dann
  wartet ab 4.6.1 auch eine neue Sperre von Hand). Der Haltepunkt endet bei der Bestätigung oder spätestens elf Minuten, nachdem die
  Bestätigung begann (die zehn Minuten der Frist plus ein Puffer). Diese Minuten zählen ab dem Moment, in dem die neue
  Version fertig gestartet ist (ihre Datenbanken kopiert und aktualisiert, jeder Mandant geladen), demselben Moment, ab dem die Zehn-Minuten-Frist
  zählt: Bis zur Durchsicht von 4.6.0 zählte der Haltepunkt ab dem Start des Prozesses, sodass ein Start von mehr
  als einer Minute (große Datenbanken zu kopieren und zu aktualisieren) den Haltepunkt vor der Frist beendete, während die Version noch
  zurückgenommen und ihre Datenbank aus der Kopie wiederhergestellt werden konnte, was die Aufzeichnung einer dazwischen begonnenen Reaktion verlöre. Eine
  Version, die nie so weit kommt (ein hängender Start), beendet den Haltepunkt 30 Minuten nach ihrem Start.

### Freier Speicherplatz für eine Aktualisierung

Jede Datenbank, die eine Aktualisierung aktualisiert, wird zuerst kopiert (auf SQLite, siehe *Sichern* oben). Vor dem Wechsel verlangt das Installationsprogramm,
dass **das Doppelte** der Größe jeder solchen Datenbank und ihres Write-Ahead-Logs (der Datei `-wal` daneben) frei ist, addiert
über alle Datenbanken, deren Kopien auf dieselbe Platte gehen; eine Datenbank, deren Format das neue Programm nicht ändert, braucht keinen
Platz (das neue Programm sagt, auf welches Format es aktualisiert). Das Doppelte, weil eine Kopie einer Datenbank, in die noch geschrieben wird,
während ihrer Erstellung wachsen kann und die Platte danach noch Platz für die Datenbank selbst haben muss.

Bei seinem ersten Start prüft das neue Programm erneut, Datenbank für Datenbank: das Doppelte der Größe oder das **Einfache**, wenn die laufende
Aktualisierung von DENIS 4.5.x installiert wurde und dessen Installationsprogramm bereits eine vollständige Kopie genau dieser Datenbank in ihrem jetzigen
Format hält. Warum: Ein Installationsprogramm von 4.5.x machte diese Kopie vor dem Wechsel, ohne den Platz zu prüfen, sodass eine Platte mit dem Ein- bis Dreifachen
der Datenbankgröße frei sonst jeden Start der neuen Version scheitern ließe und der Start-Wächter 4.5.x zurücksetzen würde.
Mit der Einfach-Regel passt die Kopie, die dieser Start macht, noch hinein; läuft die Platte während der Kopie voll, wird die Kopie entfernt und die
Datenbank nicht aktualisiert (sie scheitert sicher). (Durch die Tests dieses Builds verifiziert, mit simuliertem freiem Platz.)

### Die automatische Rückkehr ausschalten

Manche Betreiber wollen von Hand wiederherstellen. `denis run --auto-rollback off` (auch `denis agent`; Umgebung
`DENIS_AUTO_ROLLBACK=off`) schaltet die automatische Rückkehr zur vorherigen Version aus. **Der Standard ist an** (unbeaufsichtigte
Installationen verlassen sich darauf). Aus: Scheitert der Start einer frisch installierten Version zweimal, wird nichts wiederhergestellt und kein altes Programm
gestartet; die Aktualisierungsmarke bleibt genau so, wie die Installation sie schrieb, Protokoll und Konsole zeigen (bei jedem Start) eine Notiz
mit den Schritten zum manuellen Zurückgehen (DENIS anhalten, `denis.previous` als Programm zurücklegen, das Backup der
Datenbank wiederherstellen, das die Notiz nennt), und die neue Version startet weiter. Eine bereits begonnene Rücknahme wird trotzdem zu Ende geführt,
damit keine Datenbank halb zurückgesetzt bleibt. Entfernen Sie die Einstellung und starten Sie neu, damit DENIS wieder selbst zurückkehrt. Die Einstellung wird
von der Befehlszeile oder der Umgebung gelesen, weil der Wächter läuft, bevor die Datenbank geöffnet wird.

## Automatische Sicherheitsaktualisierungen

**Automatische Sicherheitsaktualisierungen sind standardmäßig an, und Sie können sie abschalten:** *Einstellungen → System → Aktualisierungen →
Sicherheitsupdates automatisch installieren* (nur Administratoren, eine Einstellung für die gesamte Installation, auditiert als
`update.auto` mit dem Wert davor und danach).

Sicherheitsaktualisierungen sind immer kostenlos.

**Was von selbst installiert wird.** Ein stabiles Release **der laufenden Versionslinie**: bei 4.2.1 die Releases 4.2.2,
4.2.3 und so weiter; bei 4.1.6 das 4.1.7. Das sind die Releases, die Korrekturen für die Linie enthalten, Sicherheitskorrekturen eingeschlossen.
**Nie von selbst:** eine neue Neben- oder Hauptversion (4.3.0 oder eine neue Hauptversion), eine Vorabversion (auch bei eingeschalteten Vorabversionen;
ein Release zählt als solche, wenn sein Tag ein `-` enthält oder GitHub es als Vorabversion markiert), eine übersprungene Version oder eine
Version, die nach der Installation zurückgenommen werden musste (automatisch oder von Hand). Diese werden wie bisher in der Aktualisierungsleiste angeboten und warten auf Sie.

**Genau die gewählte Version.** Die automatische Installation setzt das gewählte Release ein und nichts anderes. Kann
GitHub die Dateien dieses Releases nicht liefern, wird usedenis.com nur verwendet, wenn es genau diese Version anbietet; sonst
scheitert der Versuch ohne Änderung und wird später wiederholt. Es nimmt nie stattdessen eine andere Version vom Ersatzhost.

**Einen Patch überspringen.** *Diese Version überspringen* im Aktualisierungsfenster gilt für das dort angebotene Release. Bietet die Aktualisierungsleiste eine neuere Linie an (4.3.0) und ist ein Patch der laufenden Linie (4.2.4) derjenige, der von selbst installiert würde, kann dieser
Patch nicht für sich übersprungen werden: Schalten Sie die automatischen Sicherheitsaktualisierungen aus oder wählen Sie ein tägliches Fenster, um ihn zurückzuhalten.

**Wie.** Genau die Schritte einer manuellen Installation, nichts ausgelassen oder abgeschwächt: Die Signatur von `SHA256SUMS` muss
mit dem ins Programm eingebauten Release-Schlüssel bestätigt werden, die signierte Liste muss die Liste des zu installierenden Releases sein
(ab 4.6.1 ist ihre erste Zeile `# denis-release <version>`; eine Liste ab 4.6.1 ohne diese Zeile oder mit einem anderen
Release wird abgelehnt, während eine Liste eines älteren Releases, signiert bevor es die Zeile gab, weiterhin genommen wird), die Datei muss
zur signierten Prüfsumme passen, das neue Programm muss seine Version melden, die Datenbank wird gesichert, das alte Programm behalten, und die vorherige Version kommt von
selbst zurück, wenn die neue nicht startet. DENIS sucht mit seiner regelmäßigen Prüfung (alle sechs Stunden und sofort,
wenn Sie die Einstellung einschalten) nach einem Release; ist das neueste Release auf GitHub eine neue Nebenversion, liest es die Release-Liste von GitHub,
um das neueste Release der laufenden Linie zu finden (von usedenis.com ist nur das neueste stabile Release verfügbar, sodass
bei nicht erreichbarem GitHub ein Patch einer älteren Linie erst bei der nächsten Prüfung gefunden wird, die GitHub erreicht).

**Wann.** Standardmäßig wird ein geeignetes Release **installiert, sobald es gefunden wird**. Unter *Wann* können Sie stattdessen
**Nur innerhalb eines täglichen Zeitfensters** wählen und die Stunden angeben (von, bis; die Ortszeit dieses Servers, zum Beispiel 2 bis 5; ein
Fenster darf über Mitternacht gehen, 22 bis 4): Ein außerhalb des Fensters gefundenes Release wartet auf dessen nächste Öffnung. Das Fenster
zählt nur für die automatischen Sicherheitsaktualisierungen. (Der Knopf *Planen* im Aktualisierungsfenster, den es schon vorher gab,
installiert eine angebotene Version einmal zu einem Zeitpunkt Ihrer Wahl; er bleibt wie er ist und ist der Weg, eine neue Nebenversion zeitlich zu steuern.)
Das Ändern von *Wann* wird als `update.auto_timing` mit dem Wert davor und danach auditiert. Eine Änderung des Schalters und von
*Wann* in einem Speichern wird als Ganzes geprüft und gemeinsam gespeichert oder gar nicht. In der Nacht, in der die Sommerzeit beginnt, öffnet ein Fenster,
dessen Stunde durch die Zeitumstellung übersprungen wird (2 bis 3 in Mitteleuropa), stattdessen in der Stunde nach dem Sprung; in der
Nacht, in der sie endet, ist die wiederholte Stunde nur eine weitere Stunde.

### Nie mitten in einer Durchsetzungsaktion

Eine Aktualisierung hält die Durchsetzung auf zwei Arten an, getrennt benannt (4.6.0):

| | Haltepunkt (a): der Tausch | Haltepunkt (b): nicht bestätigt |
|---|---|---|
| Wie lange | Sekunden: von kurz bevor das Programm ersetzt wird, bis das neue läuft | Minuten: von dem Moment, in dem das Installationsprogramm den Platz prüft, bis zum Wechsel, und in der neuen Version von ihrem Start bis zur Bestätigung der Aktualisierung, **höchstens etwa elf Minuten nach Abschluss des Starts** (30 Minuten nach dem Start, falls der Start nie abschließt) |
| Was wartet | jedes Schreiben auf ein Gerät: eine Sperre, eine Quarantäne, eine Portänderung, ihre Entfernung, ein Ablauf, eine Verlängerung, *Port aktivieren*, der Switch-Schreibtest | was DENIS selbst startet und kein Rückgängigmachen ist: eine automatische Sperre durch eine Regel oder den Autopilot, eine automatische Verlängerung einer Sperre, die erneute Registrierung bei Palo Alto. Ab 4.6.1 auch eine **neue** Sperre, Quarantäne oder ein abgeschalteter Port durch eine Person, aber nur, solange das Zurückgehen von der Aktualisierung die Datenbank aus ihrer Kopie zurückspielen würde (der Aktualisierungsstatus sagt `rollback_kind: restore`) |
| Was immer läuft | Lesungen | **eine Aufhebung, ein Ablauf, *Port aktivieren*, eine Verlängerung, eine Prüfung eines Geräts** und eine neue Änderung einer Person, solange das Zurückgehen nur das Programm tauschen würde |
| Laufende Aktionen | wird gewartet, bis zu eine Minute (eine neue Sperre, eine Quarantäne oder ein von Hand abgeschalteter Port wartet so lange, eine Aufhebung nicht, 4.10.1); sonst hält die Aktualisierung an, ohne etwas zu ändern. Eine automatische Aktualisierung versucht es nach 15 Minuten erneut, eine geplante 10 Minuten später (insgesamt drei Versuche); eine von Hand gestartete wird von Hand erneut gestartet | wird nicht gewartet: Er stoppt nur neue |
| Was Sie sehen | „DENIS installiert eine Aktualisierung und startet gleich neu“ (Code `updating`) | bei einer automatischen Reaktion: „DENIS wurde vor wenigen Minuten aktualisiert und hat die neue Version noch nicht bestätigt. Es startet bis dahin keine Reaktionen von selbst. Eine Person kann dies weiterhin von Hand anwenden, sofern das Zurückgehen von der Aktualisierung die Datenbank nicht aus ihrer Kopie zurückspielen würde.“ (Code `update_unconfirmed`); bei einer neuen Änderung einer Person, während das Zurückgehen die Kopie wiederherstellen würde: „... Wird die Aktualisierung jetzt zurückgenommen, spielt DENIS seine Datenbank aus der vor der Aktualisierung gemachten Kopie zurück und würde diese Änderung vergessen, während das Gerät sie behält, deshalb warten neue Sperren, Quarantänen und abgeschaltete Ports, bis die Aktualisierung bestätigt ist (höchstens etwa elf Minuten). Aufhebungen und Abläufe laufen weiterhin. Nichts wurde geändert; versuchen Sie es nach der Bestätigung erneut.“ (Code `update_unconfirmed_restore`) |

Haltepunkt (a) ist der Haltepunkt früherer Versionen; eine in diesen Sekunden abgelehnte Aufhebung läuft beim nächsten Durchgang des
Ablauf-Jobs erneut. Haltepunkt (b) gibt es, damit eine Version, die noch nicht gezeigt hat, dass sie funktioniert, Ihr Netzwerk nicht von selbst verändert: Wird
sie zurückgenommen, hat sie keine automatische Reaktion gestartet. Eine von ihr abgelehnte automatische Reaktion wird nicht eingereiht; sie wird
als nicht angewendet festgehalten, und der nächste Treffer nach der Bestätigung handelt. Er endet, wenn die Aktualisierung bestätigt ist, wenn eine automatische
Rückkehr nicht mehr geschehen kann oder in jedem Fall etwa elf Minuten nach Abschluss des Starts (30 Minuten nach dem Start, falls er nie abschließt); in den letzten beiden Fällen sagt die Zustandsseite, dass
automatische Reaktionen wieder aufgenommen wurden, obwohl die Aktualisierung nicht bestätigt ist. `GET /api/health` zeigt den geltenden Haltepunkt
(`ha.update_hold`: `swap` oder `unconfirmed`), ebenso der Aktualisierungsstatus (`update_hold`). Warnungen und Benachrichtigungen sind
von keinem der Haltepunkte betroffen.

**Warum auch die neue Sperre einer Person wartet (4.6.1).** Hat die neue Version eine Datenbank aktualisiert, spielt das Zurückgehen
diese Datenbank aus der kurz vor dem Upgrade gemachten Kopie zurück. Alles nach der Kopie Aufgezeichnete ist aus DENIS verschwunden,
aber eine Sperre, eine Quarantäne oder ein abgeschalteter Port aus diesen Minuten bleibt auf dem Gerät: DENIS wüsste nichts mehr davon,
würde sie nicht anzeigen und nicht beenden. Bis 4.6.0 warnte nur der Ablehnungstext davor; ab 4.6.1 wird eine solche Änderung abgelehnt, ohne dass etwas
geändert wird (kein Datensatz, keine Anfrage an das Gerät), solange diese Rücknahme noch möglich ist, und sie kann erneut vorgenommen werden, sobald
die Aktualisierung bestätigt ist. Eine Aufhebung, ein Ablauf, *Port aktivieren* und eine Verlängerung werden nie angehalten: Rückgängigmachen muss immer
möglich sein. Solange das Zurückgehen nur das Programm tauschen würde (das Datenbankformat änderte sich nicht, oder die vorherige Version kann
die aktualisierte lesen), geht durch das Zurückgehen nichts verloren, und die Änderung einer Person läuft wie bisher. Zwei Fälle sind nicht abgedeckt:
Mit `--auto-rollback off` vergisst nach Ende von Haltepunkt (b) eine von Hand gestartete Rücknahme, die die Kopie wiederherstellt, weiterhin,
was dazwischen angewendet wurde (prüfen Sie danach das Gerät); und eine PostgreSQL-Installation, deren Schema sich geändert hat, wird
von Hand aus ihrem Dump wiederhergestellt (`rollback_kind: manual`), sodass dort dasselbe gilt. (Durch Tests dieses
Builds verifiziert; nicht bei einer echten Aktualisierung erprobt.)

(4.6.0 fügt Haltepunkt (b) und seine zwei Klassen hinzu; ob ein Durchsetzungsaufruf automatisch oder der einer
Person ist, entscheidet die Durchsetzungsschleuse danach, wer ihn gestartet hat: Eine Regel, der Autopilot oder eine automatische Verlängerung ist
automatisch, das Anwenden oder Genehmigen durch eine Person nicht; durch Lesen des Codes dieses Builds verifiziert.)

**Was Ihnen mitgeteilt wird** (die Glocke und Ihre Benachrichtigungskanäle nach deren Mindeststufe):

| Was geschah | Hinweis |
|---|---|
| Installiert | *Update X wurde installiert* (info), mit der Version davor und „automatisch installiert“ |
| Vor jedem Ersetzen gescheitert (Download, Signatur, Test des neuen Programms) | *Automatische Aktualisierung auf X gescheitert* (hoch), mit dem Grund. Nichts geändert; nach einem Tag erneut versucht |
| Die neue Version startete nicht, und die vorherige kam zurück | *Update X startete nicht und wurde zurückgenommen* (hoch); seit 4.10.1 *Update X hat nicht funktioniert und wurde zurückgenommen*, wenn sie startete und als [beeinträchtigt](#wie-eine-aktualisierung-bestätigt-wird) beurteilt wurde, mit dem Grund. Diese Version wird nicht erneut automatisch versucht; installieren Sie sie von Hand, sobald die Ursache bekannt ist |
| Die neue Version startete nicht, und die vorherige konnte nicht zurückkehren | Das Aktualisierungsfeld der Konsole und das Protokoll sagen warum (siehe [Wenn eine automatische Rücknahme nicht möglich ist](#wenn-eine-automatische-rücknahme-nicht-möglich-ist)); die neue Version läuft weiter |
| Ein als Sicherheitskorrektur markiertes Release, das nicht von selbst installiert wird (automatische Aktualisierungen aus, oder es beginnt eine neue Linie) | *Sicherheitsupdate X ist verfügbar* (hoch). Auch für ein Sicherheitsrelease der laufenden Linie, während die Aktualisierungsleiste eine neuere Linie anbietet |

**Eine neue und eine bestehende Installation.** Eine von DENIS 4.2 oder neuer angelegte Datenbank beginnt mit **eingeschalteten** automatischen Sicherheitsaktualisierungen. Eine vorher bestehende Installation behält ihr Verhalten: Sie bleiben **aus**, bis ein Administrator
wählt, und DENIS fragt einmal (ein Hinweis in der Glocke, ein Banner und die Frage mit *Einschalten* und *Ausgeschaltet lassen* unter
*Einstellungen → System → Aktualisierungen*). Nichts wird ohne diese Wahl eingeschaltet. Der Standard wird beim ersten Start
entschieden, der nach Aktualisierungen sucht: Ein mit `--no-update-check` gestartetes Programm entscheidet und speichert nichts (sofern nicht
`--auto-security-updates` angegeben ist), zeigt die automatischen Sicherheitsaktualisierungen als aus und weist seine Agenten nicht ihretwegen zum Aktualisieren
an. Kann die gespeicherte Wahl beim Start nicht gelesen werden (ein Datenbankfehler), wird nichts entschieden oder gespeichert und
nichts installiert, bis sie gelesen werden kann; ein nicht verständlicher gespeicherter Wert gilt als aus, bis ein
Administrator erneut wählt.

**Solange sie aus sind,** zeigt die Zustandsseite einen Hinweis, „Sicherheitsupdates werden nicht automatisch angewendet“, mit einem
Link zur Einstellung; *Für 30 Tage ausblenden* versteckt ihn für 30 Tage. Sie sagt es auch, wenn sie an sind, aber diese
Installation ihr eigenes Programm nicht ersetzen kann (siehe die Voraussetzungen unten). `--no-update-check` bedeutet weiterhin, dass nichts
kontaktiert wird und dann auch nichts installiert wird; der Hinweis wird für einen solchen Build nicht gezeigt.

**Sicherheitsreleases.** Der Betreuer markiert ein Release, das ein Sicherheitsproblem behebt (der Release-Prozess des Betreuers): Es
trägt dann eine Datei `SECURITY-RELEASE`, und die Konsole zeigt es als Sicherheitsaktualisierung. Auf usedenis.com ist die Markierung Teil
der signierten Liste dessen, was der Host bereithält; auf GitHub ist es das Vorhandensein dieser Datei unter den Dateien des Releases, was
nicht gegen eine Signatur geprüft wird. In beiden Fällen ist die Markierung nur ein Etikett: Sie macht den Hinweis lauter und entscheidet nie,
was installiert wird; ob sich ein Release von selbst installiert, hängt allein von seiner Versionslinie ab, und jede Installation wird
wie immer mit dem Release-Schlüssel geprüft.

**Entfernte Agenten** folgen der Wahl des Masters über ihre eigenen Aktualisierungsmodi (siehe
[Entfernte Agenten aktualisieren](#entfernte-agenten-aktualisieren)): Solange kein Modus für sie gespeichert wurde, folgen sie dem Master
innerhalb seiner Versionslinie, solange die automatischen Sicherheitsaktualisierungen an sind, und warten auf Sie, solange sie aus sind.

**Für skriptgesteuerte Installationen:** `denis run --auto-security-updates on|off` (oder `DENIS_AUTO_SECURITY_UPDATES`) setzt die
Wahl beim Start, solange kein Administrator in der Konsole gewählt hat: Eine damit gestartete bestehende Installation wird
nicht gefragt, und ein späterer Start mit dem anderen Wert ändert sie. **Sobald ein Administrator die Wahl in der
Konsole speichert, hat die gespeicherte Wahl Vorrang**, wie bei den anderen in der Datenbank gehaltenen Einstellungen (`--update-channel` funktioniert
genauso). Ohne den Schalter beginnt eine neue Installation mit eingeschalteten, und eine bestehende wird gefragt.

**Ein Knotenpaar (PostgreSQL).** Nur der Leader installiert von selbst. Ein Bereitschaftsknoten führt den Updater
nicht aus, solange er wartet: Er behält die alte Version, bis Sie ihn von Hand aktualisieren (`denis update` auf
diesem Computer) oder bis er Leader wird; dann folgt er einer Version, die der andere Knoten sechs Stunden betrieben
hat. Aktualisieren Sie den Bereitschaftsknoten bald nach dem Leader: Eine Version, die die Datenbank geändert hat,
kann einen älteren Bereitschaftsknoten am Übernehmen hindern. Auf dem Paar beginnt höchstens eine automatische
Installation innerhalb von sechs Stunden, unabhängig von der Version, und der Beginn wird mit Compare-and-Set in der
gemeinsamen Datenbank festgehalten, sodass die beiden Knoten nie beide eine beginnen können. Diese Reihenfolge ist
durch Tests abgedeckt; an einem echten Paar wurde sie nicht erprobt.

**Kunden eines MSP.** Die Einstellung gehört zur Installation, wie die anderen Aktualisierungseinstellungen (die Konsole eines Kunden
kann sie nicht ändern). Die Agenten eines Kunden folgen ihr genauso wie die eigenen Agenten der Installation, bis der
Administrator des Kunden in seiner Konsole einen Modus speichert; sein gespeicherter Modus hat immer Vorrang, und die Konsole zeigt, welchen
Modus sie erben, solange keiner gespeichert ist.

## Upgrade auf 4.11

* **Machen Sie zuerst ein Backup.** Die Datenbank bekommt zwei neue Tabellen (Schema 92). Auf SQLite öffnen 4.6.0 und
  neuer sie weiterhin ([Zurückgehen ohne Wiederherstellung](#zurückgehen-ohne-wiederherstellung-ab-460)); auf
  PostgreSQL lehnt eine ältere Version sie ab, bis die Schritte in [Betrieb](operations.md#v92-zurückrollen) getan
  sind.
* **MSPs: zuerst Ihre eigene Konsole, dann die Kunden und die Agenten.** Ein Kunde mit 4.11.0 koppelt nur mit einer
  Einladung (`dml3.`) und nur über `https://`. `denis msp customer add` erstellt jetzt eine Einladung: Ein Skript, das
  die Ausgabe liest, findet einen anderen Code. Bestehende Verbindungen funktionieren weiter
  ([MSP-Verwaltung](msp-management.md)).
* **Ein MSP mit Vollzugriff kann gespeicherte [Konfigurationsdateien](config-files.md) lesen**, mit den Passwörtern
  darin.
* **Agenten:** Aktualisieren Sie auch sie, damit ihre Standorte die Erkennung von DNS und der anderen Protokolle am
  Inhalt und die Beobachtung stiller Ziele bekommen.
* **EPSS-Bewertungen kommen nicht mehr mit DENIS.** Bis zum ersten täglichen Abruf gibt es keine
  ([Einzelheiten](detection-rules.md#softwareversionen-supportende-und-bekannte-exploits)).
* **Aus, bis Sie es einschalten:** die Regel `bittorrent_use`, [stille Ziele](quiet-targets.md) (experimentell) und
  [verschlüsselte Backups](operations.md#backup-und-wiederherstellung).

## Upgrade auf 4.4

Sichern Sie vor der Aktualisierung die DENIS-Datenbank und die Datei `secrets.key`; die Aktualisierung macht zwar ein eigenes Backup, machen Sie aber
Ihres. Beim ersten Start ändert 4.4 das Format gespeicherter Passwörter und Schlüssel in einem Schritt, und 4.3 kann es nicht lesen, sodass
der übliche Rückweg (das von der Aktualisierung gemachte Backup wiederherstellen) der sichere ist. Befehle für die anderen Rückwege und die
Reihenfolge der Schritte bei einem PostgreSQL-Paar stehen unter [Hochverfügbarkeit](high-availability.md#ein-paar-auf-44-aktualisieren) und
[Betrieb](operations.md); `denis secrets migrate --dry-run` zeigt, was umgewandelt würde, ohne es zu tun. Lesen Sie Folgendes,
bevor Sie eine Produktivinstallation aktualisieren:

* **Gespeicherte Geheimnisse ändern ihr Format (einseitig).** Jeder Kunde bekommt einen eigenen Datenschlüssel unter dem Hauptschlüssel; siehe
  [Schlüsselverwaltung](key-management.md). Das Rotieren des Datenschlüssels oder des Hauptschlüssels und das Aufbewahren einer Passphrasen-Kopie des
  Hauptschlüssels funktionieren, während DENIS läuft.
* **Das Datenbankschema geht auf Version 60.** Ein älteres Programm lehnt eine Datenbank ab, für die es nicht gebaut wurde.
* **Neue Erkennungen kommen ausgeschaltet.** Nach dem Upgrade warten die neuen Regeln auf der Seite Regeln auf Ihre Entscheidung; nichts
  Neues alarmiert, bis Sie es einschalten ([Erkennungsregeln](detection-rules.md)). Zählungen und Abfolgen in eigenen Regeln sind Experimentell und standardmäßig aus.
* **Die Lizenzierung zählt die in den letzten 30 Tagen gesehenen Geräte**, in den Stufen DENIS 500, DENIS 5000 und DENIS 20000
  ([Lizenzierung](licensing.md)).
* **Die MSP-Verwaltung ist nicht mehr als Experimentell markiert.** Regeln, die ein MSP Ihnen schickt, sind *nicht
  erlaubt*, bis Sie die Einstellung ändern (die anderen Möglichkeiten sind *frag mich* und *neue Regeln sofort
  übernehmen*; sie kommen ausgeschaltet an) ([MSP-Verwaltung](msp-management.md)).
* **Mitgelieferte Listen können sich selbst aktualisieren; standardmäßig aus.** Die abuse.ch-Listen verwenden die aktuellen ThreatFox- und
  URLhaus-Schnittstellen mit Ihrem Auth-Key.
* **Warnungen und Hinweise gehen durch eine dauerhafte Warteschlange.** Ein ausgefallener Empfänger, ein Neustart oder ein Failover verliert keine
  Nachricht mehr; sie kann zweimal ankommen, nie keinmal ([Hochverfügbarkeit](high-availability.md#zustellung-mindestens-einmal-nicht-genau-einmal)).
* **Adressräume werden von Ihnen deklariert.** Nichts ändert sich, bis Sie sie unter *Einstellungen → Erfassung* deklarieren
  ([Konzepte](concepts.md#was-ein-gerät-ist-standort-vlan-mac)).

## Bekannte Grenzen in 4.4.0

Was 4.4.0 nicht tut oder nicht nachgewiesen hat, damit hier nichts überrascht:

* **PostgreSQL und Hochverfügbarkeit sind Experimentell.** Das Paar, der Schreibzaun und Mandanten auf PostgreSQL wurden mit
  PostgreSQL 16 in Containern, mit zwei Prozessen auf einem Rechner und in einem lokalen Fehlerlabor getestet. Sie wurden nicht auf einem verwalteten
  PostgreSQL-Dienst ausgeführt, nicht über viele Stunden, und nichts wurde mit 10, 50 oder 100 Mandanten gemessen. Zwei Laborszenarien (eine
  halboffene Verbindung zur Datenbank) sind behoben, aber noch nicht im Labor bestätigt ([Einzelheiten](high-availability.md#wo-die-dinge-stehen)).
* **Neue Connectors sind Experimentell:** TP-Link Omada, MikroTik Wi-Fi und Cisco Catalyst 9800 wurden in 4.4.0 nicht an echter
  Hardware erprobt. Seit 4.4.2 ist TP-Link Omada an einem echten Controller verifiziert und trägt kein Etikett. Azure bleibt Experimentell. Das Sperren über UniFi Wi-Fi, die Cisco-Firewalls FDM und FMC (virtuell) und AWS wurden in
  einem Labor getestet und tragen kein Etikett ([Validierung](nac/validation.md)). Hyper-V und NSX sind nur lesend.
* **Drei neue Erkennungen sind Experimentell** (Name-Poisoning und Industrienetze), ebenso Zählungen und Abfolgen in
  eigenen Regeln.
* **Eine Aufteilung einer Hardwareadresse** wird von einem Administrator bestätigt; Warnungen, Baselines und Flows je aufgeteiltem Gerät sind noch
  nicht umgesetzt.
* **Dimensionierung:** Es gibt noch keine gemessene Dimensionierungstabelle; jede Zahl ist eine Schätzung.
* **Die Startseite** wurde nicht von externen Testern gestoppt, daher wird nicht behauptet, wie lange sie braucht.

## Upgrade auf 4.3

DENIS macht zuerst das übliche Backup und migriert die Datenbank beim Start vorwärts; eine von 4.3 aktualisierte Datenbank lässt sich
möglicherweise nicht mit einem älteren Programm öffnen; um zurückzugehen, stellen Sie das Backup wieder her, das die Aktualisierung gemacht hat. Lesen Sie Folgendes, bevor Sie eine
Produktivinstallation aktualisieren:

* **Administratoren, die auf bestimmte Standorte beschränkt sind, werden Standortadministratoren.** Vor 4.3 änderte der Standortzugriff eines
  Administrators nichts. Ab dem ersten Start von 4.3 ist ein Administrator mit *nur lesen* oder *kein Zugriff* auf einen Standort ein
  **Standortadministrator**: Er verwaltet nur die Standorte, die er ändern darf, und sieht *Benutzer*, *Audit-Protokoll* und die
  Einstellungen der gesamten Installation nicht mehr. Das geschieht automatisch. Die Seite *Benutzer* markiert solche Konten mit *nur eigene Standorte*,
  und die Zustandsseite nennt sie 30 Tage lang. Mindestens ein Administrator der gesamten Installation bleibt immer: Wäre jeder aktive
  Administrator ein Standortadministrator geworden, behält der älteste die gesamte Installation (seine Beschränkungen werden entfernt,
  und das Audit-Protokoll sagt es). Sollte Ihnen je keiner bleiben (ein wiederhergestelltes Backup, eine Datenbankänderung), warnt die Zustandsseite, und auf
  dem Server entfernt `denis user sites-clear <name>` die Standortbeschränkungen eines Kontos
  ([Einzelheiten](tour.md#benutzer-administratoren), [Befehl](deployment.md#benutzer-und-rollen)). Prüfen Sie nach der
  Aktualisierung die Seite *Benutzer*.
* **Das Lesen der Clients eines Controllers ist nur für neue Connectors an.** Ein neuer UniFi- oder Meraki-Connector liest die
  Clients, die sein Controller sieht (nur lesend), und zeigt sie auf der Karte. Ein vor 4.3 angelegter UniFi-Connector liest nichts, bis
  ein Administrator in den Einstellungen des Connectors *Clients lesen, die dieser Controller sieht (nur lesend)* anhakt
  ([UniFi](nac/unifi.md#sichtbarkeit-der-clients-nur-lesend-43), [Meraki](nac/meraki.md#sichtbarkeit-der-clients-nur-lesend-43-experimentell)).
* **Die Liste bekannt bösartiger Domains braucht einen kostenlosen abuse.ch-Schlüssel.** ThreatFox führt jetzt auch Malware-Domains, und abuse.ch verlangt
  für diese Downloads einen Auth-Key. Erstellen Sie einen in Ihrem abuse.ch-Konto und fügen Sie ihn unter *Einstellungen → Daten → Quellen für
  Bedrohungslisten* ein; er wird verschlüsselt gespeichert und nie wieder angezeigt. Ohne Schlüssel wird ThreatFox nicht abgeholt (die vorhandenen Listen
  bleiben), und das Feld sagt das. Die anderen Listen brauchen keinen Schlüssel.
* **Kontakt mit einem Tor-Exit-Relay ist jetzt eine eigene Warnung**, `anonymizer_contact` (mittel), nicht mehr ein `threat_list_match`.
  Eine für die alte Warnung angelegte Ausnahme deckt die neue nicht ab.
* **API-Token behalten, was sie hatten.** Ein vor 4.3 erstelltes Token behält jeden Bereich, den seine Rolle erlaubt. Schränken Sie es unter *Benutzer →
  API-Token* ein, wenn Sie möchten; neue Token sind auf die angehakten Bereiche beschränkt und laufen nach 90 Tagen ab, sofern Sie nichts
  anderes wählen ([API](api.md#api-token-für-skripte-und-integrationen)).
* **Das Menü Netzwerk hat sich geändert.** *Topologie*, *Switches* und die Connectors sind jetzt *Netzwerk → Karte*, *Ausstattung*, *Reaktion*
  und *Einrichtung*; die alten Adressen öffnen weiterhin die richtige Seite. *Einstellungen → Netzwerk* ist *Einstellungen → Erfassung*, und *Einstellungen →
  Durchsetzung* ist *Einstellungen → Reaktionsrichtlinie*.
* **Der CSV-Import prüft den Standortzugriff.** Jede Zeile eines Imports wird gegen die Standorte geprüft, die das importierende Konto ändern darf.
* **Neue Erkennungen lernen zuerst.** Mehrere der 40 neuen Erkennungen lernen einen Tag lang, was normal ist, bevor sie alarmieren, und
  einige brauchen etwas außer der Regel (Verkehrsanalyse, passives DNS, einen Mirror-Port, einen Zeitplan): siehe
  [die in 4.3 hinzugefügten Regeln](detection-rules.md#die-in-43-hinzugekommenen-regeln-auf-einen-blick).

## Bekannte Grenzen in 4.3.0

Was 4.3.0 nicht tat oder nicht nachgewiesen hatte. Spätere Versionen haben mehreres davon geändert (der Konnektor für
Cisco Catalyst 9800 und deklarierte Adressräume kamen zum Beispiel mit 4.4); die Seite jeder Funktion sagt, was jetzt
gilt.

* **Nicht in 4.3.0:** Cisco Catalyst 9800 und andere WLAN-Controller (nur UniFi und Meraki werden gelesen); Adressräume
  und VRF (dieselbe Adresse in zwei Routing-Domänen: *Getrennte Netze* deckt nur Erfassungsschnittstellen ab, und eine in zwei Netzen
  gesehene Hardwareadresse wird markiert, nicht aufgeteilt); die Layer-2-Karte im Panel eines Geräts.
* **Meraki ist nur lesend und nur gegen einen Simulator getestet.** Sein Client-Lesen ist als *Experimentell* markiert. Bei UniFi wurden
  die Hardwareadresse des Clients und sein Kennzeichen kabelgebunden oder drahtlos an einem echten Controller geprüft; die Felder Access Point, SSID,
  VLAN, Signal, Switch und Port nicht.
* **Die allgemeine SNMP-Steuerung ist Experimentell.** Jeder verwaltbare Switch lässt sich mit Standard-SNMP lesen; das Abschalten eines Ports und das
  Verschieben ins Quarantäne-VLAN auf einem Switch, der kein Cisco Catalyst ist, sind standardmäßig aus, brauchen zuerst einen Schreibtest
  und wurden nur gegen simulierte Switches erprobt. Kein Switch-Modell ist validiert.
* **Die Validierung der Durchsetzung ist unverändert:** Was an echter Hardware erprobt wurde, steht auf der
  [Validierungsseite](nac/validation.md); jeder andere Connector ist Experimentell.
* **PostgreSQL:** Der PostgreSQL-Code von 4.3 (die neuen Tabellen und Einstellungen auf einer gemeinsamen Datenbank) ist kompiliert und geprüft,
  aber noch nicht gegen eine Produktivdatenbank ausgeführt. Erproben Sie 4.3.0 an einem Testpaar vor einem produktiven
  ([Hochverfügbarkeit](high-availability.md)).
* **Was DENIS nicht sehen kann**, erhält in dieser Version die Mitschnittzähler entfernter Standorte nicht; für sie heißt es *nicht gemessen*
  ([Einzelheiten](visibility.md#entfernte-standorte)).
* **Standortadministratoren** fügen in der Konsole keine Ausstattung hinzu und bearbeiten keine, und sie können die Einstellungen der gesamten
  Installation nicht ändern.
* **Erkennungen:** Die Portliste der Fernzugriffswerkzeuge wurde nicht gegen die Herstellerdokumentation geprüft; die
  Regel für Industrieverkehr außerhalb der Zeiten tut nichts, bis ein Zeitplan gesetzt ist; S7comm-plus-Uploads (TIA Portal) werden nicht gesehen.

## Voraussetzungen und Grenzen

* Das Programm muss in einem Ordner liegen, in den der DENIS-Benutzer schreiben kann. `install.sh` richtet das für Sie ein: Das Programm liegt
  unter `/usr/local/lib/denis/denis` (im Besitz des Benutzers `denis`, mit einem bequemen Symlink unter `/usr/local/bin/denis`),
  und `ReadWritePaths` der systemd-Unit erlaubt das Schreiben dort und nirgends sonst. Das macht die Aktualisierung mit einem Klick
  unter `ProtectSystem=strict` möglich. Eine Installation aus der Zeit vor diesem Aufbau (das Programm
  direkt unter `/usr/local/bin/denis`, im Besitz von root) kann sich noch nicht selbst aktualisieren: Die Konsole sagt das und verlinkt das
  Release für eine manuelle Aktualisierung — führen Sie **einmal** `sudo bash install.sh` aus, um sie in den neuen Aufbau umzuziehen (siehe
  [Bereitstellung](deployment.md#installation-auf-einem-linux-server-ein-dauerhafter-dienst)); jede Aktualisierung danach geht mit einem Klick.
* Eine PostgreSQL-Installation (der Build `denis-pg-*` eines Releases, für Hochverfügbarkeit, ab 4.2.1) aktualisiert sich auf die Datei `denis-pg-*` des neuen Releases, mit derselben signierten Liste geprüft, und nie auf den Standard-Build: Der Dateiname trägt die Variante. `denis --version` zeigt dafür `(postgresql)`. Eine Standardinstallation wählt nie die PostgreSQL-Datei. Ein PostgreSQL-Programm, das Sie selbst aus dem Quellcode von 4.2.1 auf einer anderen Plattform als statischem Linux gebaut haben, hat keine Release-Datei und bekommt keine Aktualisierungen angeboten (die Konsole sagt das und verweist auf `install.sh --postgres`). **Eine von Hand aus 4.2.0 oder früher gebaute PostgreSQL-Installation darf den Aktualisieren-Knopf der Konsole nicht verwenden:** Das ältere Programm kennt die Variante nicht, würde den Standard-Build des neuen Releases nehmen und dann `--database-url` ablehnen, bis der Start-Wächter ihn zurücknimmt. Wechseln Sie einmal mit `sudo bash install.sh --postgres`; jede spätere Aktualisierung kann die mit einem Klick sein. Der PostgreSQL-Build sichert die Datenbank vor der Aktualisierung mit `pg_dump`: Ohne dieses Programm (den PostgreSQL-Client der Version Ihres Servers) sagt die Konsole das und bietet die Aktualisierung nicht an.
* Ein Build ohne Release-Schlüssel (ein selbst kompilierter Build, bevor einer gesetzt wurde) kann neue Versionen *sehen*, aber nicht
  installieren.
* Agenten an entfernten Standorten sind getrennte Programme. Sie werden vom Master aus aktualisiert, im von Ihnen gewählten Modus (bis Sie
  wählen, folgen sie den automatischen Sicherheitsaktualisierungen des Masters), oder von Hand
  ([Entfernte Agenten aktualisieren](#entfernte-agenten-aktualisieren)). Der Master zeigt die Version jedes Agenten unter **Standorte**.
* Aktualisierungen kommen von `https://github.com/<owner>/<repo>/releases`. Nur wenn GitHub nicht erreichbar ist, versucht DENIS
  stattdessen `https://usedenis.com` ([unten](#wenn-github-nicht-erreichbar-ist)); nirgends sonst.

## Vorabversionen (für Tester)

DENIS wird in zwei Arten von Releases veröffentlicht. Ein **stabiles** Release ist das, was alle bekommen. Bevor eine Version
stabil wird, wird sie als **Vorabversion** veröffentlicht (ein *Release-Kandidat*, getaggt wie `v4.1.0-rc.1`, oder eine *Beta*): derselbe
Code, der stabil wird, wenn er sich bewährt, für Leute, die ihn zuerst probieren wollen. **Standardmäßig bietet Ihre Installation nur
stabile Releases an**, und nichts Folgendes ändert das.

Tester können sich anmelden: **Einstellungen → System → Aktualisierungen → Vorabversionen einbeziehen (Beta/Release-Kandidaten)**
(nur Administratoren, standardmäßig aus, eine Einstellung für die gesamte Installation; die Konsole hält im Audit-Protokoll fest, wer sie wann geändert hat,
als `update.channel`). Sie gilt bei der nächsten Prüfung (oder drücken Sie **Jetzt nach Aktualisierungen suchen**).
Solange sie an ist oder eine Vorabversion installiert ist, zeigt das Feld **Beta-Kanal**, und eine Vorabversion im Aktualisierungsfenster ist neben ihrer Version als **Vorabversion** markiert, mit ihren Versionshinweisen von GitHub und einer Warnung.

**Wer sie einschalten sollte:** Leute, die DENIS testen und bereit sind, zu berichten, was sie finden (siehe den
[Leitfaden für Community-Tests](community-testing.md)); kein Produktivnetz, in dem Sie sich kein Problem leisten können.

**Die Warnung, vollständig:**

* eine Vorabversion ist zum Testen und kann Fehler enthalten;
* eine Datenbank, die eine Vorabversion aktualisiert hat, lässt sich mit einem älteren Programm ab 4.6.0 öffnen, **außer die Vorabversion hat die
  Kompatibilitätsuntergrenze angehoben** (die Versionshinweise sagen, wann; [Zurückgehen ohne Wiederherstellung](#zurückgehen-ohne-wiederherstellung-ab-460));
  mit einem Programm vor 4.6.0 lässt sie sich nicht öffnen;
* das automatische Backup, das DENIS vor jeder Aktualisierung macht, ist der Rückweg (unten);
* bitte melden Sie Probleme auf GitHub.

**Alles Übrige ist wie bei einer stabilen Aktualisierung:** Derselbe Release-Schlüssel signiert sie, dieselben
Prüfungen laufen (Signatur, Prüfsumme, das neue Programm wird nach seiner Version gefragt, ein geprüftes
Datenbank-Backup, automatische Rücknahme, wenn es nicht startet), und Verschieben, Überspringen und Planen gelten je
Version. Erscheint vor der geplanten Zeit eine neuere Version, wird der Plan aufgehoben, und ein Hinweis sagt das; ein
Versuch, der fehlschlug, weil eine Netzwerkaktion lief oder der Download nicht antwortete, wird zehn Minuten später
wiederholt, insgesamt drei Versuche (4.10.1).

**Wie die neueste Version gewählt wird.** Bei ausgeschalteter Einstellung fragt DENIS GitHub nach dem *latest*-Release, genau wie
bisher, und eine Vorabversion wird nie angeboten. Bei eingeschalteter liest DENIS die Liste der Releases, ignoriert Entwürfe und bietet
die nach Versionsreihenfolge neueste an: `4.1.0` ist neuer als `4.1.0-rc.2`, das neuer ist als `4.1.0-rc.1` (und `rc.10`
ist neuer als `rc.2`). Eine Version zählt erst, wenn ihre signierte Prüfsummenliste veröffentlicht ist. Ein Downgrade wird nie
angeboten.

**Wenn die endgültige stabile Version erscheint.** Betreiben Sie `4.1.0-rc.2` und `4.1.0` wird veröffentlicht, wird `4.1.0` als
normale Aktualisierung angeboten, **egal ob die Einstellung an ist**: Ein stabiles Release ist immer neuer als seine eigenen Kandidaten. Installieren Sie
es, und Sie sind zurück im stabilen Kanal. Danach werden bei ausgeschalteter Einstellung keine weiteren Vorabversionen angeboten.

**Zurück zum Stabilen ohne neueres stabiles Release.** Schalten Sie die Einstellung aus (eine angebotene Vorabversion wird sofort
zurückgezogen und eine dafür geplante Installation abgebrochen). Ein bereits installiertes Programm bleibt, bis Sie es ersetzen:
Halten Sie DENIS an, stellen Sie das automatische Backup aus dem Ordner `backups` wieder her (`denis-before-<version>-<time>.db`, gemacht kurz
bevor die Vorabversion installiert wurde; siehe [Betrieb](operations.md#backup-und-wiederherstellung)), legen Sie das vorherige Programm
zurück (die Aktualisierung hat es als `denis.previous` behalten, oder installieren Sie das stabile Release mit `install.sh` neu) und starten Sie DENIS.
Daten, die gesammelt wurden, während die Vorabversion lief, sind nicht in diesem Backup.

**Befehlszeile:** `denis run --update-channel prerelease` (oder `DENIS_UPDATE_CHANNEL=prerelease`; der Standard ist
`stable`) schaltet die Einstellung beim Start für eine neue Installation ein. Sobald ein Administrator die Einstellung in der
Konsole gespeichert hat, **hat die gespeicherte Wahl Vorrang**, wie bei den anderen in der Datenbank gehaltenen Einstellungen.

**Agenten.** Der Kanal gilt für Agenten nicht eigenständig: Ein Agent wird auf die Version seines Masters gebracht, nie
darüber hinaus, sodass ein Master auf einer Vorabversion seine Agenten nur dann auf diese Vorabversion bringt, wenn Sie es verlangen (oder wenn der automatische Modus
an ist). Siehe [Entfernte Agenten aktualisieren](#entfernte-agenten-aktualisieren).

## Wenn GitHub nicht erreichbar ist

Manche Netzwerke sperren GitHub, und eine gemeinsam genutzte Adresse kann von ihm ratenbegrenzt werden. Scheitert die normale Versionsprüfung oder der
Download, versucht DENIS einen zweiten Host, `https://usedenis.com`. Er wird **nur verwendet, wenn GitHub scheitert**, für die
Versionsprüfung wie für den Download, und nie, solange GitHub antwortet.

Für den zweiten Host gelten genau dieselben Regeln wie für GitHub:

* **Der Release-Schlüssel entscheidet.** Der Host veröffentlicht eine Liste dessen, was er bereithält (`latest.json`), mit demselben
  Release-Schlüssel signiert, und für jede Version dieselbe signierte `SHA256SUMS`. DENIS prüft beide mit dem ins Programm
  eingebauten Schlüssel. Eine Datei, die nicht bestätigt wird oder deren Prüfsumme nicht die signierte ist, wird abgelehnt; ein
  kompromittierter Host kann ebenso wenig Code unterschieben wie ein kompromittiertes GitHub-Konto.
* **Nur neuere Versionen**, **nur HTTPS**, eine Größengrenze für alles und **keine Weiterleitungen**: Eine Antwort, die
  auf einen anderen Host weiterleitet, wird abgelehnt, nicht verfolgt.
* **Die Regeln für ausgehende Verbindungen eines Kunden werden beachtet.** Bei einer MSP-Installation wird die Verbindung unter der
  eigenen Ausgangsrichtlinie des Mandanten hergestellt (`egress.allow`, siehe [Mandantenfähigkeit](multi-tenancy.md)), wie jede andere Verbindung, die DENIS
  im Auftrag eines Kunden herstellt.

Ist die neueste Version des Hosts älter als die, die GitHub angeboten hat, installiert DENIS sie nicht: Die Konsole zeigt
„usedenis.com liegt hinter GitHub“, sodass ein veralteter Spiegel bemerkt wird, statt stillschweigend nichts zu tun. (Der Host wird erst
nach dem Scheitern von GitHub nach seiner Version gefragt, sodass dies erscheint, wenn GitHub einmal antwortete und danach scheiterte, zum Beispiel
beim Download.)

**Die Einstellung:** *Einstellungen → System → Aktualisierungen → Wenn GitHub nicht erreichbar ist, usedenis.com versuchen*, nur Administratoren,
**standardmäßig an**, eine Einstellung für die gesamte Installation (auditiert als `update.mirror`). Beim Upgrade auf 4.1 erscheint ein
einmaliger Hinweis darauf; das Lesen des Hinweises oder das Treffen der Wahl schließt ihn. `--update-mirror ""` (oder
`DENIS_UPDATE_MIRROR=`) entfernt den Ersatz vollständig; `--no-update-check` bedeutet weiterhin, dass nichts kontaktiert wird.

Hat der Ersatz geantwortet, sagt die Konsole das („GitHub war nicht erreichbar, daher hat usedenis.com geantwortet“), und das
Aktualisierungsfenster zeigt, woher die Version kam.

## Entfernte Agenten aktualisieren

Ein Agent ist ein eigenes Programm in einem anderen Netzwerk, mit eigener Kopie des Release-Schlüssels. Er **verändert sich nie selbst,
sofern der Administrator des Masters es nicht erlaubt**, und er prüft jedes Release selbst, egal was der Master sagt. Die
Antwort des Masters auf den Bericht des Agenten ist die einzige Stelle, von der ein Befehl gelesen wird: dieselbe Verbindung, die der Agent ohnehin
nutzt, zur Master-Adresse, mit der er gestartet wurde, mit der CA und dem Token, die er schon hat. Auf dem Agenten wird nichts geöffnet.

**Einstellungen → System → Aktualisierungen für entfernte Agenten** (Administratoren; eine Wahl je Kunde bei einer MSP-Installation):

| Modus | Was geschieht |
|---|---|
| **Von Hand** | Unter **Standorte** zeigt ein Agent, der älter als der Master ist, **veraltet**, das Ergebnis seiner letzten Aktualisierung und für einen Administrator einen Knopf **Aktualisierung** (und **Alle veralteten aktualisieren** über der Tabelle). Der Master merkt sich die Anforderung und beantwortet den nächsten Bericht des Agenten (innerhalb etwa einer Minute) mit „aktualisiere auf Version X“. |
| **Automatisch** | Der Master gibt jedem Agenten, der älter als der Master ist, ohne Klick denselben Befehl. Zurück auf *Von Hand*, um es zu stoppen. Ein gescheiterter Versuch wird einen Tag in Ruhe gelassen, bevor er wiederholt wird. |
| **Nur Sicherheitsupdates** (4.2) | Derselbe Befehl, aber nur an einen Agenten in der eigenen Versionslinie des Masters (ein Agent auf 4.2.1, wenn der Master 4.2.3 ausführt; nicht einer auf 4.1.x), und nur, solange der Master ein stabiles Release ausführt. Ein gescheiterter Versuch wartet wie oben einen Tag. |

**Bis Sie einen Modus speichern,** folgen die eigenen Agenten der Installation den [automatischen Sicherheitsaktualisierungen](#automatische-sicherheitsaktualisierungen) des Masters: *Nur Sicherheitsupdates*, solange diese an sind, *Von Hand*, solange sie aus sind (sodass eine
Installation, die vor 4.2 bestand und sie nicht eingeschaltet hat, sich genau wie zuvor verhält). Sobald Sie einen Modus speichern, bleibt er
wie gespeichert, und die Konsole sagt, welcher Modus geerbt wird, solange keiner gespeichert ist. Das gilt auch für die Konsole eines Kunden
bei einer MSP-Installation: Seine Agenten folgen der Wahl der Installation, bis der Administrator des Kunden einen
eigenen Modus speichert, der immer Vorrang hat. Der Befehl,
den ein Agent erhält, ist in jedem Modus derselbe, sodass Agenten von 4.1 ihn verstehen.

Agenten werden immer auf **die Version des Masters** gebracht, nie darüber hinaus: Aktualisieren Sie zuerst den
Master, dann seine Agenten. Seit 4.10.1 gilt das auch, wenn GitHub nicht erreichbar ist und der Agent usedenis.com
verwendet: Bietet dieser Host nicht genau die Version an, wird nichts installiert und der Versuch als fehlgeschlagen
angezeigt. Eine geplante Installation wird ebenso an ihre Version gebunden.

**Woher der Agent die neue Version bekommt** (dieselbe Seite):

| Quelle | Was geschieht |
|---|---|
| **Aus dem Internet** (Standard) | Der Agent lädt das signierte Release selbst herunter: von GitHub und, wenn die obige Ersatz-Einstellung an ist, von usedenis.com, wenn GitHub nicht erreichbar ist. |
| **Von diesem Master** | Für Standorte ohne Internetzugang. Der Master lädt das Release selbst herunter, prüft es genau wie für seine eigene Aktualisierung, bewahrt es auf und gibt es nur den Agenten, die Sie zum Aktualisieren aufgefordert haben, mit deren eigenem Token authentifiziert, über dieselbe Verbindung. Nichts wird an einen nicht aufgeforderten Agenten, an einen Agenten eines anderen Kunden oder für eine andere Plattform als die vom Agenten gemeldete ausgeliefert. Der Agent prüft die Signatur vor der Installation erneut. Jeder Agent darf einige Builds pro Stunde abholen, und der Master behält je Kunde nur seine eigene Version (höchstens 1,5 GB). |

**Was der Agent tut**, mit demselben Code wie die Aktualisierung des Masters: Er lädt die Dateien herunter, prüft die Signatur von
`SHA256SUMS` gegen den in den Agenten eingebauten Release-Schlüssel, prüft den SHA-256 des Programms gegen diese Liste, fragt das neue
Programm nach seiner Version, behält eine Kopie des alten Programms und seiner eigenen Datenbank, wechselt, startet an Ort und Stelle neu und setzt
die alte Version von selbst zurück, wenn die neue nicht startet. Er **lehnt ab**:

* jede Version, die nicht streng neuer als seine eigene ist (ein Befehl kann nie herabstufen);
* alles, dessen Signatur oder Prüfsumme nicht bestätigt wird oder das für eine andere Plattform gebaut ist;
* alles, wenn er mit `--no-self-update` gestartet wurde (der eigene Schalter des Standorts, auch `DENIS_AGENT_NO_SELF_UPDATE=1`).

Scheitert eine Aktualisierung, läuft der Agent mit seiner alten Version weiter und meldet den Fehler; der Master zeigt ihn unter **Standorte**
und drängt dieselbe Version nicht erneut auf. Wurde der Agent gestoppt oder neu gestartet, während er die neue Version noch herunterlud oder
prüfte (bevor sein Programm ersetzt wurde), sagt er das nach dem Start („wurde nicht beendet ... nichts
geändert“), und die Aktualisierung kann erneut verlangt werden (seit 4.6.1; vorher las sich das wie „installiert, läuft aber noch die
alte Version“).

**Manuelle Aktualisierung nötig.** Wo ein Agent sein eigenes Programm nicht ersetzen kann, sagt er das, statt es zu versuchen, und die Konsole
zeigt **Manuelle Aktualisierung nötig** mit dem Grund:

* der Ordner des Programms ist für den Benutzer des Agenten nicht schreibbar, zum Beispiel eine systemd-Unit mit `ProtectSystem=strict`
  und ohne Eintrag `ReadWritePaths=` für diesen Ordner (der Aufbau, den `install.sh` für den Master einrichtet, erlaubt es; ein
  anders installierter Agent vielleicht nicht);
* das Programm trägt Dateifähigkeiten (`setcap`), die eine aktualisierte Datei verlöre (verwenden Sie stattdessen systemds
  `AmbientCapabilities`);
* für die Plattform ist kein signiertes Release veröffentlicht (zum Beispiel Windows), oder der Build hat keinen Release-Schlüssel.

Eine Anforderung, die gestellt wurde, bevor der Agent das sagte, wird mit seinem nächsten Bericht zurückgezogen, unabhängig von der Quelle des Builds, sodass der
Agent nicht für immer als **angefordert** angezeigt wird (seit 4.6.1; eine Anforderung für den Download aus dem Internet blieb früher,
bis jemand Abbrechen drückte).

Ein Agent älter als 4.1 meldet diesen Zustand nicht und kann keinen Befehl annehmen: Der Master zeigt „älter als 4.1“, und
Sie aktualisieren ihn einmal von Hand; jede spätere Aktualisierung kann aus der Konsole erfolgen.

## Datenschutz und das Abschalten

Die Prüfung sendet alle sechs Stunden eine anonyme HTTPS-Anfrage an `api.github.com` (bei eingeschalteten Vorabversionen die Release-Liste statt des neuesten Releases); GitHub sieht Ihre Adresse, nichts
über Ihr Netzwerk oder Ihre Daten. **Nur wenn GitHub nicht erreichbar ist**, geht dieselbe Prüfung oder der Download an
`usedenis.com`, das dann ebenso Ihre Adresse sieht und sonst nichts. Ein Agent, dem die Aktualisierung befohlen wird, kontaktiert dieselben
Hosts einmal für diese Aktualisierung (oder nur seinen Master, wenn die Quelle der Master ist). Um GitHub oder den
Ersatzhost nie zu kontaktieren (air-gapped, oder Sie aktualisieren lieber von Hand; dann wird auch nichts automatisch installiert):

```bash
denis run --no-update-check      # or DENIS_NO_UPDATE_CHECK=1
```

## Von Hand

Laden Sie `denis-<platform>` und `SHA256SUMS` aus dem Release herunter, vergleichen Sie `sha256sum`, machen Sie ein Backup
(`denis backup FILE`), halten Sie DENIS an, ersetzen Sie die Programmdatei, starten Sie es. Siehe [Betrieb](operations.md#upgrades).

## Details aus der Konsole

Erklärungen, die früher auf den Bildschirmen der Konsole standen. Die Konsole zeigt eine Kurzfassung hinter dem kleinen (i)-Knopf nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Agenten in anderen Netzwerken sind eigene Programme. Bis Sie hier einen Modus wählen, folgen sie den automatischen Sicherheitsaktualisierungen dieses Masters: an, ein Agent in der Versionslinie dieses Masters wird auf dessen Version gebracht; aus, mit ihnen geschieht nichts, bis Sie unter Standorte bei einem Agenten auf Aktualisierung drücken. Ein Agent wird immer auf die Version dieses Masters gebracht, nie darüber hinaus, und prüft die Signatur jedes Releases selbst, bevor er etwas installiert.

<!-- source-sha256: f013a9a5813a87243a5ea4725d78ca5cf316137a34e71327f2cbb8660e2c0f51 -->
