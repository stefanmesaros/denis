# Schnellstart

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/quickstart.md).*

Von null zu einem funktionierenden, nützlichen DENIS in etwa einer Stunde. Jeder Schritt sagt, *warum*, damit Sie überspringen können, was Sie nicht brauchen.

## 1. Was Sie brauchen

* **macOS oder Linux** (Ubuntu 22.04+ für einen Server empfohlen). Es gibt noch keine Windows-Version: Eine `denis.exe`
  kann mit dem Npcap SDK aus dem Quellcode gebaut werden und wurde auf einer echten Windows-11-Maschine ausgeführt, aber
  es gibt keinen Installer und keinen Dienst-Wrapper.
* **Berechtigung zum Mitschneiden von Paketen:**
  * Linux: als root ausführen oder einmalig erteilen: `sudo setcap cap_net_raw,cap_net_admin=eip ./denis`
  * macOS: Lesezugriff auf `/dev/bpf*` (das erledigt *ChmodBPF* von Wireshark) oder mit `sudo` ausführen.
* **Wohin damit.** In einem normalen geswitchten Netzwerk sieht eine Maschine den Broadcast-Verkehr und ihren eigenen. Das
  genügt, um Geräte zu entdecken. Um auch zu sehen, wer mit wem spricht, betreiben Sie DENIS auf dem Router/der Firewall oder
  an einem **Mirror-(SPAN-)Port** ([Konzepte › Sichtbarkeit](concepts.md#sichtbarkeit-was-von-wo-aus-gesehen-werden-kann)).
* Das vorgefertigte Programm unter Linux braucht nur die Laufzeitbibliothek libpcap (`libpcap0.8`; `libpcap0.8t64` auf Ubuntu 24.04),
  die die meisten Systeme haben. Beachten Sie, dass ein aus der Konsole aktualisiertes Programm seine Mitschnittberechtigung nur
  behält, wenn der Updater die Datei an Ort und Stelle ersetzen kann; führen Sie nach einem manuellen Ersetzen `setcap` erneut aus.
* Zum Bauen aus dem Quellcode: Rust (stable) und die libpcap-Header (`sudo apt install build-essential libpcap-dev`).

## 2. Herunterladen und starten

**Auf einem Linux-Server, auf dem DENIS dauerhaft laufen soll**, verwenden Sie den Installer: Er braucht keinen Compiler und erledigt alles
(Signaturprüfung, Dienst, freier Port, erstes Passwort): siehe [Bereitstellung](deployment.md#installation-auf-einem-linux-server-ein-dauerhafter-dienst).

**Um es auf einem Mac oder Linux-Rechner auszuprobieren**, laden Sie das Programm für Ihre Plattform von der Seite
[Releases](https://github.com/stefanmesaros/denis/releases) herunter (`denis-aarch64-apple-darwin` für einen Mac mit Apple Silicon,
`denis-x86_64-apple-darwin` für Intel, `denis-x86_64-unknown-linux-gnu` oder `denis-aarch64-unknown-linux-gnu` für Linux),
prüfen Sie es gegen `SHA256SUMS` auf dieser Seite (`shasum -a 256 denis-…`) und starten Sie es:

```bash
chmod +x denis-aarch64-apple-darwin          # your file name
xattr -d com.apple.quarantine denis-aarch64-apple-darwin 2>/dev/null   # macOS: allow a file downloaded in a browser
./denis-aarch64-apple-darwin run
```

(oder bauen Sie es selbst: `cargo build --release`, dann `./target/release/denis run`; eine Datei, Konsole und Dokumentation
inbegriffen.) Nur ein Programm kann einen Port verwenden: Ist **8080 belegt**, meldet DENIS `Address already in use` und beendet sich; starten
Sie es mit einem anderen, `./denis run --listen 127.0.0.1:9000`, und öffnen Sie unten diesen Port statt 8080.

Der erste Start erstellt einen Administrator mit einem **Einmalpasswort** und sagt, wo es steht. Das Passwort wird in
die Datei `first-admin-password` im Datenordner geschrieben (dem Ordner der Datenbank: oben der aktuelle Ordner), nur von
Ihrem Konto lesbar; DENIS selbst schreibt es nie auf den Bildschirm oder ins Protokoll (die Installer `install.sh` und
`install.ps1` lesen die Datei und zeigen es einmal auf dem Terminal der installierenden Person an):

```
  FIRST START: created the administrator account   admin
  Its one-time password is in ./first-admin-password (DENIS never writes it to its output or its log).
```

```bash
cat first-admin-password
```

Öffnen Sie **https://localhost:8080** (DENIS verwendet standardmäßig HTTPS; Ihr Browser warnt einmal wegen des Zertifikats, das DENIS erstellt hat: siehe [Bereitstellung](deployment.md#die-oberfläche-sicher-erreichen-https-ist-standardmäßig-an), um ihm zu vertrauen oder ein eigenes zu verwenden). Melden Sie sich als `admin` an und wählen Sie ein eigenes Passwort (mindestens 12 Zeichen); DENIS verlangt es vor allem anderen und
entfernt dann die Datei. Später verloren? `denis user reset admin` auf demselben Rechner gibt ein neues Einmalpasswort aus.

Bei einer neuen Installation ist der erste Bildschirm der **Einrichtungsassistent**. Er ist ein kurzer Weg, und der nächste Abschnitt beschreibt ihn. Die
**Übersicht** und die Seite **Geräte** füllen sich so oder so innerhalb von Sekunden.

![Der Reiter Geräte](../../docs/img/devices.png)

## 2a. Der Einrichtungsassistent: Ihr erster Blick auf das Netzwerk

Seit 4.6.0 sind der Schnellstart (die Seite *Start* von 4.4) und der Einrichtungsassistent (die Checkliste, die früher als Fenster aufging)
**eine Seite, der Einrichtungsassistent**, mit einer Checkliste. Er ist für einen Administrator der erste Menüeintrag, bis jemand ihn als
erledigt markiert, bei einer neuen Installation und bei einer aktualisierten (wo er das Fenster ersetzt, das sich von selbst öffnete). Ein
Administrator, der sich anmeldet und nicht fertig ist, wird dorthin geführt, außer die Adresse nennt eine andere Seite oder in diesem Browser
wurde *Später erinnern* gedrückt. Sie können ihn jederzeit unter *Einstellungen → System → Einrichtungsassistent → Einrichtungsassistent öffnen* erneut öffnen.
Alte Links (`#start`, `#setup`, `#setup-guide`, `#quickstart`) öffnen ihn alle.

Bei einer neuen Installation beginnt er mit fünf Etappen: *Installation*, *Konsole öffnen*, *Netzwerk verbinden*, *Erstes Ergebnis* und
*Erste Entscheidung*, jede mit den Minuten, die sie gedauert hat.

![Die erste Frage des Einrichtungsassistenten: woher DENIS Ihr Netzwerk bekommt, mit Controller, eigenem Netzwerk, Mirror-Port und Beispieldaten zum Ankreuzen](../../docs/img/start-question.png)

1. **Woher bekomme ich mein Netzwerk?** (nur bei neuen Installationen; bei einer aktualisierten steht es hinter
   *Ändern, wie DENIS Ihr Netzwerk bekommt*.) Kreuzen Sie alles an, was Sie haben: einen **Controller oder eine
   Firewall**, die DENIS lesen kann (UniFi, Meraki, Omada, FortiGate, MikroTik, Proxmox, Hyper-V, ein
   Cisco-9800-Wireless-Controller), das **eigene Netzwerk der Maschine** (immer an), einen **Mirror-(SPAN-)Port** oder
   **Beispieldaten** (ein erfundenes Unternehmen, deutlich gekennzeichnet). Beantworten Sie dann, ob DENIS die Geräte
   in diesem Netzwerk fragen darf, wer sie sind (ARP und Ping alle fünf Minuten; Industriegeräte werden nie
   angepingt). Ihre Antworten bleiben erhalten, wenn Sie die Seite schließen. Ändern Sie sie später, geht die Seite
   von dem aus, was DENIS jetzt tut (auch wenn das in den Einstellungen geändert wurde), und das aktive Abfragen
   ändert sich nur, wenn Sie die Antwort dazu ändern (4.10.1).
2. **Controller auslesen** (falls Sie ihn angekreuzt haben). Wählen Sie das Produkt, legen Sie wie auf der Seite beschrieben einen
   Schlüssel oder ein Konto nur mit Leserechten an, drücken Sie *Verbindung testen* und dann *Speichern und lesen*. DENIS liest nur die Liste der
   Clients und Geräte; es ändert nichts am Controller, und von hier aus kann nichts etwas blockieren. Produkte, deren Auslesen nicht auf
   echter Hardware geprüft wurde, sind mit *Experimentell* markiert. Das erste Lesen dauert ein bis zwei Minuten; die Seite zeigt dann, was gelesen wurde.
3. **Wer soll von DENIS hören?** Eine E-Mail-Adresse und Ihr Mailserver. DENIS sendet nur dann eine Test-E-Mail, wenn Sie den Knopf
   drücken, und das Passwort wird verschlüsselt gespeichert. Stattdessen können Sie unter *Alarmierung* Slack, Teams oder einen Webhook verwenden.
4. **Die Checkliste.** DENIS beurteilt jeden Schritt selbst danach, was wirklich konfiguriert ist; es nimmt nie einen Klick als Beweis. Jeder
   Schritt hat einen Satz, einen Knopf und, sobald er erledigt ist, den Beweis (zum Beispiel „Die Erfassung läuft auf eth0“). Er sagt in Worten
   *erledigt*, *Offen* oder *übersprungen*. Ein Administrator kann einen Schritt überspringen (und das Überspringen zurücknehmen); die
   übersprungenen Schritte werden für die ganze Installation gespeichert. Die **ersten Schritte**, in dieser Reihenfolge, und nur die zutreffenden:
   * *Beispieldaten entfernen* (nur solange sie geladen sind).
   * *DENIS beobachtet Ihr Netzwerk*: eine Erfassungsschnittstelle läuft (nicht angezeigt auf einer Konsole, die nur eine Kopie ansieht).
   * *Ihre Geräteliste*: DENIS hat mindestens ein echtes Gerät gesehen (Beispielgeräte zählen nie).
   * *Über Warnungen informiert werden*: ein aktivierter Benachrichtigungskanal (ein Syslog- oder SIEM-Export allein sagt niemandem etwas).
   * *Einen Switch lesen (nur lesend)*, optional: ein Switch, hinzugefügt und einmal gelesen, mit einer SNMP-Community oder einem SNMPv3-Benutzer
     nur mit Leserechten. Der Schritt bietet die **Verkehrs- und Fehlerzähler** an (*Experimentell*, wie in *Netzwerk → Ausstattung*): Sie werden
     von diesem DENIS-Server über die Verwaltungsadresse des Switches gelesen, nie geschrieben; ein Switch an einem entfernten Standort braucht also
     eine Route oder ein VPN zu ihm. Nur einem Administrator der gesamten Installation angezeigt.
   * *Verkehrs- und Fehlerzähler einschalten*: nur solange für Switches von vor 4.6.0 noch keine Entscheidung zu den Zählern vorliegt.
   * *Ihre erste Untersuchung*: die erste Entscheidung (eine Warnung bestätigt, ein Gerät als bekannt markiert oder mit einem Besitzer versehen).

   Kein Schritt verlangt Zugangsdaten mit Schreibrechten: Eine reine Leseinstallation kann den ganzen Assistenten abschließen.
   Unter **Wenn Sie Zeit haben** (geschlossen, bis die ersten Schritte erledigt oder übersprungen sind): was von nichts verwaltet wird, Anmeldesicherheit,
   Ihre Kolleginnen und Kollegen, Sicherungen und Berichte, das Benennen Ihrer drei wichtigsten Geräte, das Lesen eines Controllers und eines
   Mirror-Ports (beides optional) und Ihr Branding (optional).
5. **Ihr Netzwerk auf den ersten Blick.** Drei Zahlen (Geräte, unbekannte Geräte, Geräte, die kein Verwaltungswerkzeug
   kennt), was DENIS **nicht** sieht (zum Beispiel: ohne Mirror-Port sieht es, welche Geräte existieren, nicht mit wem
   sie sprechen), und was an und aus ist (ob DENIS selbst blockiert, so wie es eingestellt ist; es ist aus, sofern
   kein Administrator es eingeschaltet hat; nichts wird an uns gesendet).

![Der erste Blick des Einrichtungsassistenten: die fünf Etappen, die Checkliste, drei Zahlen, was DENIS nicht sieht und was an und aus ist](../../docs/img/start-first-look.png)

Auf einem Telefon ist dieselbe Seite eine Spalte, mit den Karten untereinander:

![Der erste Blick des Einrichtungsassistenten auf einem Telefon, 375 Pixel breit](../../docs/img/start-phone.png)

Drücken Sie **Einrichtungsassistenten als erledigt markieren**, wenn Sie fertig sind; er verlässt dann das Menü und öffnet sich nicht mehr von selbst
(für alle). Ein unter einer früheren Version als erledigt markierter Assistent zählt als erledigt. Die Schritte sagen weiterhin, was DENIS sieht,
wenn Sie ihn erneut öffnen. Eine Person, die kein Administrator ist und die Seite öffnet (zum Beispiel von der Übersicht einer Installation
ohne Geräte aus), sieht eine kurze, schreibgeschützte Fassung: die ersten Schritte und ob jeder erledigt ist, ohne Zahlen und Knöpfe.

**Nach dem Assistenten: die Liste „Braucht Aufmerksamkeit“ in der Übersicht.** Nahe dem Anfang der **Übersicht** steht eine kurze Liste in
Gruppen, das Wichtigste zuerst: offene Sicherheitsvorfälle, Störungen (eine überwachte Switch-Verbindung, die ausgefallen ist), Überwachung (ein
Switch oder ein Standort, der nicht gelesen werden kann, eine ausgefallene Erfassungsschnittstelle), Datenlücken (die Meldungen eines Standorts sind
unvollständig) und Hinweise. Höchstens drei Zeilen pro Gruppe und insgesamt sieben werden angezeigt; **Alle anzeigen** öffnet eine Gruppe. Jede Zeile
sagt, was geschah, wo, seit wann, woher DENIS das weiß, und hat den Knopf zu der Seite, auf der Sie handeln. Ist die Liste leer,
sagt sie, was überwacht wird und was nicht (gelesene Switches, wie viele mit Verkehrszählern, überwachte Verbindungen, meldende Standorte), nicht
„alles in Ordnung“. Jede Person sieht nur die Standorte, die sie lesen darf. Ein Switch, den dieser Server nicht lesen kann, erscheint als
*Überwachung ausgefallen*: Der Zustand des Switches selbst ist dann nicht bekannt. Switch-Zeilen stammen aus dem
[Port-Zustand](switches.md#portzustand-datenverkehr-fehler-und-neustarts-experimentell-460) (Experimentell).

**Die Wochenübersicht.** Wenn Sie sie einschalten (auf der Seite Start oder unter *Alarmierung*), sendet DENIS einmal
pro Woche eine E-Mail mit Zahlen: neue und unbekannte Geräte, Warnungen nach Schweregrad, die offenen Vorfälle (wie
auf der Seite Vorfälle), was es nicht sehen konnte, und das Nächste, was zu tun ist. Sie enthält keine Geräteadressen.
Der Link darin öffnet Ihre Konsole und erfordert eine Anmeldung. Die Zusammenfassung ist **nur auf Englisch**; die
Konsole selbst ist übersetzt. *Jetzt eine senden* sendet sie sofort; Tag und Uhrzeit legen Sie selbst fest. Die Routen
dahinter sind in der [API](api.md#alle-routen) aufgeführt.

## 3. Mit Demodaten erkunden (optional)

Noch nicht in einem echten Netzwerk oder wollen Sie sich erst umsehen? Melden Sie sich als Administrator an, öffnen Sie **Einstellungen** → **Daten**
→ **Demodaten und Zurücksetzen** und drücken Sie **Demodaten laden** (oder starten Sie mit `denis demo --db demo.db load`, siehe die
README). Das füllt die Konsole mit einem fiktiven Unternehmen (ein Büro, eine Produktionshalle mit PLCs und HMIs, eine Zweigstelle):
42 Geräte, Warnungen, industrielle Kommunikation, Trends. Auf jedem Bildschirm gibt es etwas zu sehen.

Demodaten sind deutlich gekennzeichnet und werden nie mit Ihren echten Geräten vermischt: Ein Banner sagt, dass sie geladen sind, der Collector und
die Detektoren ignorieren sie, und **Demodaten entfernen** löscht genau sie und nichts anderes. Wenn Sie DENIS wirklich einsetzen wollen, entfernen Sie
sie (und wenn Sie beim Erkunden etwas bearbeitet haben, verwenden Sie an derselben Stelle **Alle Daten löschen**, um mit einem
leeren Stand zu beginnen; siehe [Betrieb](operations.md#demodaten-und-ein-sauberer-neustart-alle-daten-löschen)).

## 4. Die erste Stunde: was Sie in welcher Reihenfolge einstellen

Der [Einrichtungsassistent](#2a-der-einrichtungsassistent-ihr-erster-blick-auf-das-netzwerk) ist die kurze Fassung dieser Liste. Die Liste unten ist
dieselbe Arbeit ausführlicher.

1. **Sehen Sie an, was gefunden wurde.** Öffnen Sie **Geräte**. Jede Zeile hat ein Symbol, eine Risikobewertung, die Adresse, den
   Hersteller sowie einen geschätzten Typ und ein Betriebssystem. Klicken Sie auf ein Gerät, um zu sehen, *warum* DENIS das glaubt.
2. **Arbeiten Sie die Prüfliste ab.** Kreuzen Sie **Prüfung nötig** an (oben rechts). Jedes Gerät, das niemand angesehen hat,
   ist aufgeführt. Öffnen Sie die unbekannten; für den Rest drücken Sie **Alle angezeigten als bekannt markieren**. Von nun an fällt ein neues
   Gerät auf ([Details](asset-management.md#die-prüfliste)).

   ![Die Prüfliste](../../docs/img/review-queue.png)
3. **Beschreiben Sie Ihre wichtigen Geräte.** Öffnen Sie einen Server, ein NAS oder eine Kamera → **Gerät bearbeiten**: ein Name, ein Besitzer, ein
   Standort, eine Kritikalität (*HOCH* für Dinge, die Sie nicht verlieren dürfen). Korrigieren Sie einen falschen Gerätetyp; Ihr Wert gilt
   überall. Oder importieren Sie eine Tabelle: **Devices CSV** → bearbeiten → **CSV importieren**.
4. **Holen Sie Warnungen dorthin, wo Sie sie sehen.** *Einstellungen → Benachrichtigungen* → fügen Sie **Slack**, **Teams**, **E-Mail**,
   **PagerDuty** oder einen **Webhook** hinzu, drücken Sie **Test** ([Details](alerting.md)).
5. **Lassen Sie es lernen.** In den ersten 24 Stunden *lernt* DENIS: Neue Geräte und Ziele werden erfasst, aber es wird nicht
   gewarnt (ein Banner zeigt die verbleibende Zeit). Beurteilen Sie die Warnungen nicht, bevor das vorbei ist.
6. **Dämpfen Sie das Rauschen.** Reiter *Regeln*: jede Erkennung mit ihrem Gewicht und ihren Schwellenwerten. Eine Regel, die Ihnen zu laut ist
   (etwa neue Ziele bei Laptops), kann heruntergeregelt statt abgeschaltet werden
   ([Details](detection-rules.md)).
7. **Sichern Sie die Konsole.** Fügen Sie einen **Passkey** oder eine Authenticator-App hinzu (klicken Sie auf Ihren Namen → *Mein Konto*), legen Sie
   für jede Person ein benanntes Konto an und verlangen Sie unter *Einstellungen → Anmeldung & Sicherheit* einen zweiten Schritt. HTTPS ist bereits an
   (ein selbstsigniertes Zertifikat; vertrauen Sie der DENIS-CA oder installieren Sie Ihr eigenes, siehe
   [Bereitstellung](deployment.md#die-oberfläche-sicher-erreichen-https-ist-standardmäßig-an)).
8. **Sehen Sie sich *Befunde* und *Compliance* an.** Sie machen aus dem, was DENIS weiß, eine Aufgabenliste und Nachweise für
   ein Audit ([Rundgang](tour.md#befunde)).

## 5. Optionen, die Sie verwenden werden

```bash
denis run --passive-only            # listen only; never send a single packet (if an IDS or endpoint product flags DENIS as a port scan: security-tools.md)
denis run --flows                   # also analyse traffic (who talks to what)
denis run --profile ot              # industrial network: passive and gentle (see OT guide)
denis run --listen 127.0.0.1:9000   # another port
denis run --db /var/lib/denis/denis.db
denis run --public-url https://denis.example.com   # the address people type; enables passkeys over HTTPS
denis run --threat-list bad-ips.txt --flows        # alert on contact with known-bad addresses
denis serve --db copy.db            # look at a database (a backup, a copy) without capturing anything
sudo -u denis denis backup /safe/place/denis-backup.db --db /var/lib/denis/denis.db   # verified copy, while running (installed server)
denis --help                        # everything
```

Daten ohne die Konsole lesen: `denis list`, `denis alerts`, `denis report`. Die Dokumentation, die Sie gerade lesen, ist auch
in der Konsole (der Link *Hilfe*), mit einem Suchfeld.

**Ein zweiter Standort.** Öffnen Sie in der Konsole **Standorte** und drücken Sie **Agent hinzufügen**: DENIS erzeugt das Token und zeigt die Befehle
zum Kopieren, für Linux (`install.sh --agent`) und für Docker ([Bereitstellung](deployment.md#mehrere-standorte-agenten)). Für mehrere Agenten oder
um kein Token kopieren zu müssen, verwenden Sie daneben **Einzeilige Anmeldung**: ein Code, ein Befehl, auch für cloud-init, Docker, Ansible und systemd.

**Aktualisierungen.** DENIS bietet nur stabile Releases an und installiert sie, wenn ein Administrator den Knopf drückt, nach einer Sicherung
([Aktualisierungen](updates.md)). Tester können sich dort für Vorabversionen entscheiden.

## 6. Anhalten und wieder starten

Drücken Sie **Strg-C**. DENIS speichert alles und beendet sich; der nächste Start macht dort weiter, wo es aufgehört hat.
Um es als Dienst zu betreiben, siehe [Bereitstellung](deployment.md).

## Details aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen standen. Die Konsole zeigt eine kurze Fassung hinter dem kleinen (i)-Knopf nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Eine Checkliste dessen, was eine neue Installation normalerweise braucht: Ihr Netzwerk, Anmeldesicherheit, Benachrichtigungen, Kolleginnen und Kollegen, Sicherungen und Ihr Branding. Jeder Punkt wird grün, wenn er wirklich erledigt ist.

<!-- source-sha256: cdb8a7b1779fa81b8b542a3de04debc7ad1ffe12227c4417825f598af2af84a5 -->
