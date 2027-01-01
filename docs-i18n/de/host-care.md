# Den Computer betreuen (Experimentell)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/host-care.md).*

DENIS kann den Linux-Computer, auf dem es läuft, über einen kleinen separaten Dienst betreuen, den **Host-Helfer**. DENIS selbst
läuft nie als root und erhält nie das Recht, den Computer zu ändern: Es darf nur den Host-Helfer, über einen lokalen Socket, um
eine aus einer festen Liste von Operationen bitten. Der Host-Helfer führt keinen Befehlstext, keine Shell und keinen vom Aufrufer
gewählten Unit-Namen, Pfad oder Paketnamen aus.

Diese Seite beschreibt, was Version 4.8.0 auf die Platte legt, was DENIS selbst über den Host-Helfer mitteilt, und die ersten
Operationen: **die Aktualisierungen des Betriebssystems** (die Liste ansehen, die Paketliste aktualisieren, angehakte
Sicherheitsupdates installieren; Ubuntu und Debian), **die Neustarts** des DENIS-Dienstes und des Computers und **die CPUs, die
DENIS nutzen darf**, der **abgesicherte automatische Neustart**, **wer über einen MSP anfragen darf**, **die Änderung der
Verwaltungsadresse** mit ihrem Rückweg und **das Ausschalten des Computers**. Jede Operation, die den Computer ändert, ist
Experimentell: standardmäßig aus und nur möglich, solange der Schalter „Den Computer betreuen“ eingeschaltet ist. Die Konsole
zeigt sie unter **Einstellungen, Dieser Computer** (unten); die Antworten stehen in der [API](api.md).

## Was das Installationsprogramm auf die Platte legt

Auf einem systemd-Rechner (Ubuntu, Debian und andere systemd-Distributionen) schreibt `install.sh` ab Version 4.8.0 außerdem:

| Pfad | Was es ist |
|---|---|
| `/usr/local/libexec/denis/denis-host-helper` | eine Kopie des gerade verifizierten Programms, Eigentümer root (Modus 755). Sie ist getrennt von `/usr/local/lib/denis/denis`, das dem DENIS-Dienstbenutzer gehört, damit DENIS sich selbst aktualisieren kann; die eigene Aktualisierung von DENIS fasst die Kopie des Host-Helfers nie an. Ein erneuter Lauf von `install.sh` ersetzt sie. |
| `/etc/systemd/system/denis-host-helper.socket` | der Socket `/run/denis-host-helper/helper.sock`, Eigentümer root, Gruppe `denis`, Modus 0660 |
| `/etc/systemd/system/denis-host-helper.service` | der Host-Helfer selbst, nur über seinen Socket gestartet, als root, mit eigenem Zustandsordner `/var/lib/denis-host-helper` (Modus 0700) |
| `/etc/systemd/system/denis-host-helper-revert.service` | (4.8.0 E8) der dritte Rückweg einer Änderung der Verwaltungsadresse: Beim nächsten Start des Computers, bevor das Netzwerk startet, legt er die alten Netzwerkeinstellungen zurück, solange eine Änderung noch wartet. Er tut nichts, sofern `/var/lib/denis-host-helper/address/pending.json` nicht existiert; der Host-Helfer aktiviert ihn nur, solange eine Änderung wartet |

Die Units sind **ausgeschaltet**: Das Installationsprogramm aktiviert und startet sie nicht, und nichts in DENIS tut es. Unter
OpenRC (Alpine) und mit `--no-service` wird nichts davon geschrieben.

## Ein- und Ausschalten

Das Einschalten braucht root auf dem Computer, einen Befehl und keinen Neustart von DENIS:

```
sudo systemctl enable --now denis-host-helper.socket
```

Ausschalten:

```
sudo systemctl disable --now denis-host-helper.socket denis-host-helper.service
```

Ein eingeschalteter Host-Helfer antwortet mit seiner Version, der Liste seiner Operationen und der Liste seiner Jobs; er ändert
nichts, bis „Den Computer betreuen“ in DENIS eingeschaltet ist und eine Person mit dem Passwort um eine Operation bittet.

## Wer ihn nutzen darf

* Den Socket können nur root und die Mitglieder der Gruppe `denis` öffnen (Modus 0660).
* Bei jeder Verbindung fragt der Host-Helfer den Kernel, wer der Aufrufer ist, und bedient nur den DENIS-Dienstbenutzer (oder
  root) aus einem Prozess des DENIS-Dienstes (`denis.service`). Jeder andere wird abgelehnt, bevor die Anfrage gelesen wird.
* Eine Anfrage ist höchstens 64 KiB groß, muss innerhalb von 10 Sekunden eintreffen und wird streng dekodiert: Eine unbekannte
  Operation oder ein unbekanntes Feld wird abgelehnt, nie ignoriert. Höchstens vier Verbindungen sind gleichzeitig offen.
* Der Host-Helfer traut nie seiner Umgebung: Er nimmt nur den Socket, den systemd übergibt, und prüft, dass es der Socket oben
  ist.

## Jobs

Jede Operation, die den Computer ändern wird, ist ein **Job** mit dauerhafter ID. Der Host-Helfer führt ein eigenes Protokoll der
200 neuesten Jobs in `/var/lib/denis-host-helper/jobs/` (je eine Datei, ganz oder gar nicht geschrieben), sodass DENIS das
Ergebnis eines Jobs nach einer verlorenen Verbindung oder nach einem Neustart von DENIS selbst finden kann. Erneutes Fragen mit
derselben Anfrage-ID antwortet mit dem bereits angelegten Job; es startet nie einen zweiten.

## Was DENIS darüber sagt

DENIS betrachtet den Host-Helfer ohne eigenes Recht: Dateien, die jeder Benutzer lesen darf, und ein `hello` über den Socket. Es
tut das alle 30 Sekunden, solange die Seite fragt, sonst alle 5 Minuten, und schreibt einen Audit-Eintrag (`host.helper.state`,
von und nach), wenn sich der Zustand ändert. Nach dem Ausführen des Befehls wird von der Person nichts verlangt: Der Zustand
ändert sich von selbst.

| Zustand | Woran DENIS es erkennt | Nächster Schritt |
|---|---|---|
| `not_available` (Grund `not_linux`, `container` oder `no_systemd`) | kein Linux; ein Container (`/.dockerenv`, `/run/.containerenv`, der Name eines Containers in `/proc/1/cgroup`); kein systemd (OpenRC) | keiner: In DENIS fehlt nichts |
| `not_installed` | keine Unit-Datei in `/etc/systemd/system` oder `/usr/lib/systemd/system` | das Installationsprogramm erneut als root ausführen; es behält Daten und Einstellungen und legt den Host-Helfer ausgeschaltet auf die Platte |
| `installed_off` | eine Unit-Datei ist da; der Socket fehlt, oder nichts lauscht darauf | `sudo systemctl enable --now denis-host-helper.socket` (so beginnt jede Installation, kein Fehler) |
| `not_answering` (Grund `no_answer` oder `bad_answer`) | der Socket nimmt an, aber innerhalb von 5 Sekunden keine gültige Antwort auf `hello`, 3-mal versucht | `systemctl status denis-host-helper.socket denis-host-helper.service` |
| `not_answering` (Grund `not_allowed` oder `refused`) | der Socket lässt den DENIS-Dienstbenutzer nicht herein, oder der Host-Helfer akzeptiert den Aufrufer nicht | `id denis; ls -l /run/denis-host-helper/helper.sock`; ein erneuter Lauf des Installationsprogramms schreibt die Units neu |
| `running` | `hello` mit der Protokollversion beantwortet, die DENIS spricht | keiner; ein älterer Host-Helfer wird mit dem, was ihm fehlt, angezeigt, und das Installationsprogramm aktualisiert ihn. Seit 4.10.1 wird ein Host-Helfer, der älter als dieses DENIS ist, auch dann als älter genannt, wenn er alles anbietet: Eine Aktualisierung von DENIS ersetzt ihn nicht, daher fehlt, was seitdem in ihm korrigiert wurde, bis root das Installationsprogramm erneut ausführt |
| `cannot_tell` | die Prüfung selbst ist fehlgeschlagen (ein nicht lesbarer Unit-Ordner, ein unerwarteter Fehler) | der Statusbefehl; nichts wird angenommen, und von einem Host-Helfer, über den DENIS nichts sagen kann, wird nichts verlangt |

Der Befehl wird nur einem lokalen Administrator der gesamten Installation angezeigt; einem MSP-Operator wird gesagt, dass jemand
mit root auf dem Computer des Kunden es tun muss.

DENIS traut der Antwort des Host-Helfers nie so, wie sie kommt: Eine Antwort ist höchstens 64 KiB groß, muss innerhalb ihrer Zeit
eintreffen, muss die beantwortete Anfrage nennen, und jedes Feld, das DENIS liest, wird auf Typ, Form und Länge geprüft. Ein Feld,
das ein neuerer Host-Helfer hinzufügt, wird ignoriert; alles andere, das nicht passt, zählt als „antwortet nicht“.

## Der Schalter „Den Computer betreuen“

Ein installationsweiter Schalter (`host.care.lab`), aus, sofern ihn nicht ein Administrator der gesamten Installation an der
eigenen Konsole des Kunden einschaltet: Der Host-Helfer muss antworten, die eingetippte Phrase `look after <host name>` und das
Passwort werden verlangt. Das Ausschalten braucht das Passwort, storniert jeden geplanten Computerauftrag und schaltet den
automatischen Neustart (unten) im Host-Helfer aus. Beides wird ins Audit-Protokoll geschrieben (`host.gate`; beim automatischen
Neustart auch `host.auto_restart.set` mit dem Grund `gate_off`). Antwortet der Host-Helfer in diesem Moment nicht, sagt die
Antwort das (`auto_restart: still_on`), die Konsole warnt, und DENIS fragt den Host-Helfer bei jedem Durchlauf erneut, solange der
Schalter aus ist. Lesen (der Zustand, die Computeraufträge) braucht den Schalter nicht; jede Operation, die den Computer ändert,
schon, und bei ausgeschaltetem Schalter ist auch der automatische Neustart aus. Das Ausschalten des automatischen Neustarts ist
ein Rückweg und braucht nur das Passwort, nicht den Schalter. Ein MSP kann den Schalter nie ändern.

## Computeraufträge in DENIS

Neben dem eigenen Protokoll des Host-Helfers führt DENIS je Computerauftrag eine Zeile (`host_jobs`), mit einer eigenen Nummer
(`hj_` und 16 Zeichen), mit der eine Person den Auftrag aus jeder Sitzung, nach jeder verlorenen Verbindung oder jedem Neustart
findet. DENIS schreibt zuerst seine Zeile und fragt dann. Ein Auftrag ist `scheduled`, `sent`, `running`, `succeeded`, `failed`,
`refused`, `cancelled`, `waiting_confirmation` oder `reverted`, und jede Änderung wird gegen eine feste Tabelle erlaubter
Änderungen geprüft, in derselben Transaktion wie ihr Audit-Eintrag geschrieben (`host.job.requested`, `host.job.refused`,
`host.job.started`, `host.job.ended`).

**Nicht feststellbar.** Wenn DENIS eine Anfrage gesendet und die Antwort verloren hat (eine verlorene Verbindung,
DENIS selbst neu gestartet), ist der Auftrag `unknown`: Er ist weder erledigt noch fehlgeschlagen. Beim Start von
DENIS und jede Minute, solange ein Auftrag offen ist, fragt DENIS das Protokoll des Host-Helfers nach der Anfrage-ID
und bewegt die Zeile nach dem, was es findet. Eine verlorene Anfrage sendet es nie von selbst erneut, sodass eine
Anfrage, deren Prüfungen veraltet sind, nicht später laufen kann. Ein Auftrag, den der Host-Helfer nachweislich nie
erhalten hat (er ist nicht in seinem Protokoll und wäre noch da, wäre er angelegt worden), endet `refused` mit dem
Grund `helper_never_received`; ein Auftrag, über den DENIS nichts sagen kann, bleibt `unknown`, mit dem Grund: Der
Host-Helfer antwortet nicht, oder er antwortet und hat keinen Eintrag zu dem Auftrag (`helper_record_lost`). Nach 30
Tagen fragt DENIS nicht mehr nach einem solchen Auftrag. Auch eine Änderung der Verwaltungsadresse, die auf eine
Bestätigung wartet, wird `unknown`, wenn der Host-Helfer 15 Minuten nach Ablauf ihrer Bestätigungszeit keinen Eintrag
dazu hat; von da an hindert sie niemanden mehr daran, eine andere Änderung zu verlangen. Hat der Computer einen
anderen Hostnamen bekommen, werden seine geplanten Aufträge unter dem alten Namen abgelehnt und die gesendeten werden
`unknown` (`computer_renamed`); das geschieht beim Start von DENIS, und nicht in einem Paar aus zwei Computern, wo der
andere Name der andere Computer ist. Die einzige Wiederholung einer Anfrage geschieht innerhalb der Anfrage selbst,
direkt nach einer verlorenen Antwort, mit derselben Anfrage-ID und nur, solange der Host-Helfer diese ID noch erkennen
würde (weniger als 200 Jobs seither).

Ein geplanter Auftrag kann storniert werden, bis er gesendet ist (`POST /api/host/jobs/{job_uid}/cancel`); das braucht
kein Passwort und keinen Schalter, weil eine Stornierung der Rückweg eines Plans ist. DENIS behält die neuesten 1.000
Zeilen; eine ältere Zeile, die beendet ist oder nach der DENIS nicht mehr fragt, wird entfernt, wenn eine neue
geschrieben wird.

## In der Konsole: Einstellungen, Dieser Computer

Die Karte **Den Computer betreuen** (mit dem Etikett Experimentell) zeigt immer **einen Zustand des Host-Helfers und einen
nächsten Schritt**. Der Zustand ist eine Plakette und ein Satz:

| Plakette | Zustand | Was die Karte sagt und der eine nächste Schritt |
|---|---|---|
| Hier nicht verfügbar | `not_available` | warum (ein Container, kein systemd, kein Linux) und dass in DENIS nichts fehlt; kein Schritt |
| Nicht installiert | `not_installed` | DENIS wurde vor 4.8.0 oder mit `--no-service` installiert; der Befehl des Installationsprogramms mit **Kopieren** |
| Installiert, ausgeschaltet | `installed_off` | so beginnt jede Installation, kein Fehler; was das Einschalten erlaubt; der eine Befehl `sudo systemctl enable --now denis-host-helper.socket` mit **Kopieren**. Die Seite ändert sich von selbst innerhalb einer halben Minute |
| Eingeschaltet | `running` | die Version des Host-Helfers gegenüber der von DENIS, was er in Worten anbietet und (älterer Host-Helfer) was ihm fehlt, mit dem Befehl des Installationsprogramms; dann der Schalter |
| Eingeschaltet, antwortet nicht | `not_answering` (`no_answer`, `bad_answer`) | inzwischen kann nichts erfragt werden, und ein laufender Auftrag zeigt „Nicht feststellbar“; der Statusbefehl |
| Eingeschaltet, weist DENIS ab | `not_answering` (`not_allowed`, `refused`) | der Socket oder der Host-Helfer lässt den DENIS-Dienstbenutzer nicht herein; nichts wurde geändert; der Befehl zur Zugriffsprüfung |
| Nicht feststellbar | `cannot_tell` | die Prüfung selbst ist fehlgeschlagen; der Host-Helfer wird als nicht nutzbar behandelt, und nichts wird angenommen; der Statusbefehl |

Die Seite fragt, solange sie offen ist, alle 30 Sekunden erneut, und **Jetzt prüfen** fragt sofort. Der Befehl ist ein fester Text
vom Server und wird nur einem lokalen Administrator der gesamten Installation angezeigt; einem MSP-Operator wird gesagt, dass
jemand mit root auf dem Computer des Kunden es tun muss. Wo eine Person jetzt etwas nicht tun darf, **gibt es keine ausgegraute
Schaltfläche**: Ein Satz sagt, warum (der Server entscheidet, die Konsole leitet nie selbst ein Recht ab).

Läuft der Host-Helfer, zeigt die Karte den Schalter **Den Computer betreuen** (zu Beginn aus). Das Einschalten öffnet einen Dialog
mit drei Blöcken (was passiert, was schiefgehen kann, wie es rückgängig gemacht wird), einem Häkchen, der eingetippten Phrase
`look after <host name>` und dem Passwort; der Dialog sagt klar, dass jemand, der das DENIS-Programm übernommen hat, den
Host-Helfer ohne Passwort um dieselben Dinge bitten könnte, innerhalb seiner eigenen Grenzen. Das Ausschalten verlangt das
Passwort und storniert jeden geplanten Computerauftrag. Nur ein lokaler Administrator sieht die Schaltflächen.

Unter der Karte sind die **Computeraufträge** aufgeführt, die neuesten zuerst, 25 je Seite: die Operation in Worten, der Zustand,
wer gefragt hat („anna“, „j.novak, through the MSP“, „der Host-Helfer selbst“), wann („planned for ...“ bei einem geplanten
Auftrag) und die Nummer (`hj_...`). Eine Zeile öffnet die Seite des Auftrags unter `#settings/system/job/<number>`: wer und wann,
ein Satz zum Zustand, die Prüfungen vorher, das Ende dessen, was der Computer gesagt hat, und der Verlauf mit seinen Zeiten. Wo ein
Auftrag danach Ergebnisse hat, sind **„Läuft der Computer?“** und **„Empfängt der Sensor Frames?“** zwei Antworten, eine Zeile je
Mitschnittschnittstelle, und werden nie zu einer zusammengefasst. Ein Auftrag im Zustand *Nicht feststellbar* sagt, dass DENIS die
Anfrage gesendet, die Verbindung vor der Antwort verloren hat und den Host-Helfer jede Minute erneut fragt; die Seite fragt alle 5
Sekunden erneut, solange ein Auftrag nicht zu Ende ist. **Diesen Auftrag abbrechen** wird nur gezeichnet, solange der Auftrag
geplant ist, und nur für jemanden, von dem der Server sagt, dass er darf (`may.cancel` von `GET /api/host/environment`: dieselbe
Regel wie für die Stornierungsanfrage selbst, sodass ein lokaler Administrator darf und ein MSP-Operator nur, wenn der Kunde ihn
für die aktuelle Verbindung aufgeführt hat). Die Karten für die Updates, die Neustarts, die CPUs, die DENIS nutzen darf, die
Verwaltungsadresse und das Herunterfahren stehen unter der Karte.

**Das Passwort erneut.** Jeder Dialog, der den Computer ändert, verlangt das Passwort erneut, außer von einer Person,
die keines eingeben kann: Ein Administrator, der sich mit Single Sign-on anmeldet oder den die Passkey-Richtlinie auf
einen Passkey beschränkt, weist sich stattdessen mit einer Anmeldung aus den letzten 10 Minuten aus (seit 4.10.1
braucht Single Sign-on eine [neue Anmeldung beim Identitätsanbieter](security.md#bestätigen-mit-single-sign-on-4101))
(der Dialog sagt es und hat kein Passwortfeld; bei einer älteren Anmeldung antwortet der Server `reauth_sso`, und der
Dialog sagt, man solle sich neu anmelden). Der zweite Faktor eines MSP-Operators aus den letzten 10 Minuten zählt.
`GET /api/host/environment` sagt der Konsole, welches der drei gilt (`reauth`: `password`, `fresh_sign_in`,
`second_factor`); der Server entscheidet beim Eintreffen der Anfrage genauso.

Der abgesicherte automatische Neustart (unten) beurteilt „der Mitschnitt hängt“ nach derselben Regel wie das Problem
`host_capture_not_reading` im Zustand (siehe [Betrieb](operations.md#probleme-des-computers-in-der-zustandsseite-480)): 3 Minuten
in Folge ist die Verbindung oben, die Karte zählt Frames, der Kernel übergibt Frames, die den Mitschnittfilter von DENIS passiert
haben, an DENIS, DENIS liest keine und wartet nicht auf eine volle Warteschlange. Es ist eine Funktion in DENIS, sodass Wächter und
Zustand nie verschiedener Meinung sind.

## Aktualisierungen des Betriebssystems

Unter Einstellungen, Dieser Computer angezeigt, solange der Host-Helfer antwortet.

* **Erneut suchen** liest, was der Computer bereits weiß: Der Host-Helfer führt `apt-get --simulate upgrade` aus (eine
  Simulation: Nichts wird installiert, nichts gesperrt, kein Netzwerk genutzt), und DENIS zeigt jedes Update mit der
  installierten Version, der neuen Version und seiner Quelle. Ein Sicherheitsupdate ist eines, dessen Quellen das
  Sicherheitsarchiv von Ubuntu oder Debian enthalten (`…-security`, aus einer Quelle, die sich `Ubuntu`, `Debian` oder
  `Debian-Security` nennt; ein Drittanbieter-Repository, dessen Suite nur auf `-security` endet, ist keines). Der Name
  ist, was die eigene Release-Datei des Repositorys sagt, sodass ein Drittanbieter-Repository, das sich Ubuntu nennt,
  trotzdem zählen würde (beste Vermutung aus der Simulationsausgabe von apt; auf einer Testmaschine zu prüfen): Fügen
  Sie nur Paketquellen hinzu, denen Sie so sehr vertrauen wie der Distribution. Updates aus Ubuntu Pro (ESM) zählen
  als „Sonstige“ (ihre Quellen nennen sich anders, beste Vermutung: `UbuntuESM`, `UbuntuESMApps`), sie werden also
  ohne Häkchen aufgeführt, und ein MSP-Operator kann sie nicht installieren; installieren Sie sie auf dem Computer
  selbst. Das Suchen braucht weder den Schalter noch ein Passwort und erzeugt keinen Computerauftrag in DENIS; eine
  Liste, die vor weniger als 30 Sekunden angesehen wurde, wird stattdessen erneut gezeigt (4.10.1). Die Liste wird im
  Speicher gehalten, bis DENIS neu startet oder der Computer sie ändern soll. Updates, die der Computer selbst
  zurückhält (zurückgehalten, gesperrt oder von Ubuntu stufenweise ausgerollt), werden gezählt und nie angeboten.
* **Paketliste aktualisieren…** führt `apt-get update` auf dem Computer aus. Es nutzt das Netzwerk des Computers (seine
  Paketquellen oder seinen Proxy) und installiert nichts. Schalter ein, Passwort erneut.
* **Angehakte Sicherheitsupdates installieren…** Nur Sicherheitszeilen haben ein Häkchen. DENIS sendet die exakte
  `package=version`-Liste der angehakten Zeilen; es lehnt sofort ab, wenn eine Zeile keine Sicherheitszeile der gezeigten Liste
  ist (`host_update_items_changed`: erneut suchen und neu anhaken). Der Host-Helfer sucht dann selbst erneut und lehnt den ganzen
  Auftrag ab, bevor sich etwas ändert, wenn ein Eintrag nicht mehr aus einer Sicherheitsquelle auf genau diese Version
  aktualisierbar ist (`host_update_items_changed`), wenn die Installation ein Paket entfernen würde (`would_remove`) oder wenn sie
  ein nicht angehaktes Paket installieren oder aktualisieren würde (`would_install_other`). Er prüft erneut, ob inzwischen ein
  anderer Paketmanager gestartet ist (`package_manager_busy`), und führt erst dann
  `apt-get install --only-upgrade -y --no-remove` aus, wobei dpkg auf dem Computer geänderte Einstellungsdateien behält: Sollten
  sich die Paketlisten seit der Simulation geändert haben, hält apt an, statt ein Paket zu entfernen (dokumentiert in
  apt-get(8)). Nie `dist-upgrade`, nie `full-upgrade`, nie ein Entfernen. Die Installation läuft in einem eigenen kurzlebigen
  Dienst, `denis-host-helper-apt-<job>.service` (mit `systemd-run` gestartet), nicht im eigenen Dienst des Host-Helfers: dpkg und
  die eigenen Skripte der Pakete laufen dann ohne die Härtung des Host-Helfers (ein initramfs- oder Bootloader-Update braucht die
  Kernelmodule und die Platten) und außerhalb seiner Speichergrenze, und ein Neustart des Host-Helfers hält dpkg nicht auf halbem
  Weg an. Die Umgebung ist die feste des Host-Helfers, mit `NEEDRESTART_SUSPEND=1`, sodass needrestart während der Installation
  keinen Dienst neu startet (im README von needrestart dokumentiert): Ein Dienst, der noch eine alte Bibliothek nutzt, läuft
  weiter, bis er oder der Computer neu gestartet wird. Eine Installation, die ihre 30 Minuten überschreitet, wird gestoppt (ihr
  Dienst samt jedem gestarteten Programm beendet) und endet als *Fehlgeschlagen*; ihre Ausgabe sagt dann, dass man vor der
  nächsten Installation `sudo dpkg --configure -a` auf dem Computer ausführen soll. Ein installiertes Update wird von DENIS nicht
  zurückgenommen. Das Installieren von Updates über den Host-Helfer ist noch nicht auf einem echten Computer ausprobiert (siehe
  „Wie sicher das ist“).
* Ein Neustart, den der Computer danach wünscht (`/run/reboot-required`), und eine angebotene neue Version des Betriebssystems
  werden als Tatsachen angezeigt, nie als Fehler. DENIS bringt den Computer nie auf eine neue Version.

**Prüfungen vorher** (DENIS; auf der Seite des Auftrags aufgeführt, alle auf einmal): keine laufende Aktualisierung
von DENIS und keine geltende Aktualisierungssperre (`update_running`), kein Backup wird geschrieben
(`backup_running`), keine Aktion im Netzwerk endet innerhalb von 20 Minuten und keine wird gerade eingerichtet oder
aufgehoben (`action_expiring`); eine Aktion, deren Aufhebung fehlgeschlagen ist, wird als Warnung gezeigt und lehnt
nicht ab. Auf einer Installation mit mehreren Mandanten zählen die Aktionen aller, weil ein Neustart sie alle anhält;
wenn die Aktionen eines Mandanten nicht gelesen werden können und keine der anderen endet, sagt die Prüfung nicht
„bestanden“, sondern **„Konnte nicht geprüft werden“** (`unknown`, Grund `tenant_actions_unknown`; 4.11.0), was nicht
ablehnt. Eine
fehlgeschlagene Prüfung lehnt den Auftrag mit jedem Grund ab (`host_precheck_failed`), und vom Computer wird nichts
verlangt. Der Host-Helfer fügt seine eigenen hinzu: ein Job zur Zeit (`helper_busy`) und kein anderer Paketmanager am
Werk (`package_manager_busy`: ein gehaltenes dpkg-Lock oder apt, dpkg oder unattended-upgrades als root laufend; ein
so benannter Prozess eines anderen Benutzers zählt nicht).

**Wann**: jetzt oder zu einer Zeit, die Sie wählen (innerhalb von 30 Tagen). Ein geplanter Auftrag führt seine
Prüfungen erneut aus, wenn seine Zeit kommt, und wird abgelehnt, wenn eine fehlschlägt; er kann storniert werden, bis
er beginnt. Seit 4.10.1 wartet er, solange der Host-Helfer mit einem anderen Auftrag beschäftigt ist, wird nicht mehr
als eine Stunde nach seiner Zeit gestartet (`host_plan_missed`: DENIS oder der Computer war aus), und ein hier
geplanter Auftrag wird abgelehnt, wenn das Konto, das ihn geplant hat, weg oder deaktiviert ist oder nicht mehr
Administrator der ganzen Installation ist (`host_asker_not_authorised`). Das Ausschalten von „Den Computer betreuen“
storniert jeden geplanten Auftrag.

**Danach: zwei getrennte Ergebnisse** auf der Seite des Auftrags, einmal geschrieben, innerhalb von etwa 20 Minuten
nach dem Ende: „1. Läuft der Computer?“ (der Host-Helfer antwortet; `not_back` nach 15 Minuten ohne Antwort) und „2.
Empfängt der Sensor Frames?“ je Mitschnittschnittstelle: `receiving` (DENIS hat nach dem Auftrag einen Frame gelesen),
`quiet_line` (kein Frame, und auch die Karte zählt keinen: auf einer ruhigen Leitung normal, nie ein Fehler), `stuck`
(die Karte zählt Frames, DENIS hat 3 Minuten lang keinen gelesen), `link_down` oder `cannot_tell`. Direkt nach einem
Start von DENIS gibt es noch keine Ablesung der Schnittstellen, und eine Schnittstelle kann in einer Ablesung fehlen:
Die Antwort wartet dann und ist erst am Ende der 20 Minuten `cannot_tell`.

**Ausgabe**: Die letzten 16 KiB dessen, was apt gesagt hat, werden beim Auftrag behalten; in jeder Webadresse werden
der Benutzername, das Passwort und seit 4.10.1 auch der Pfad durch `***` ersetzt (eine private Paketquelle hat dort
oft ihr Token); nur die Pfade der Archive von Ubuntu und Debian bleiben stehen. Nichts, was DENIS gesendet hat (kein
Passwort), steht darin.

**Idempotent**: Jede Anfrage trägt eine Anfrage-ID. Ein zweiter Klick mit derselben ID beantwortet denselben Computerauftrag; eine
verlorene Antwort wird anhand der ID beim Host-Helfer nachgeschlagen und erzeugt nie eine zweite Installation. Ein Auftrag, dessen
Antwort verloren bleibt, ist „Nicht feststellbar“, bis das Protokoll des Host-Helfers sagt, wie er endete. Ein Auftrag, der lief,
als der Host-Helfer anhielt, endet `failed` mit dem Grund `interrupted`: Sehen Sie sich den Computer an, bevor Sie erneut fragen.
Bei einer Installation nennt seine Ausgabe ihren eigenen Dienst, der noch laufen oder auf halbem Weg stehen geblieben sein kann:
Sehen Sie sich `systemctl status denis-host-helper-apt-<job>.service` an und führen Sie, sobald er beendet ist,
`sudo dpkg --configure -a` aus. Ein Upgrade von DENIS mit `install.sh` startet den Host-Helfer nicht neu, solange einer seiner
Jobs läuft (eine Installation oder eine wartende Änderung der Verwaltungsadresse); es sagt das und überlässt Ihnen den Neustart.

**Von einem MSP**: Das Ansehen der Liste ist ein Lesen (Stufe Lesen genügt). Aktualisieren und Installieren brauchen alles
zugleich: die Verbindung auf der Stufe Voll, den Operator auf der Liste des Kunden für diese Verbindung, einen zweiten Faktor aus
den letzten 10 Minuten (er ersetzt das Passwort) und das jetzt offene Wartungsfenster des Kunden (sonst `host_outside_window`;
ein nicht gesetztes Fenster ist nie offen). Fenster und Liste werden nur an der eigenen Konsole des Kunden gesetzt.

Ein Auftrag, den ein MSP-Operator plant, muss für eine Zeit innerhalb des Wartungsfensters geplant werden (sonst
`host_outside_window`). Wenn seine Zeit kommt, wird er erneut nach der dann geltenden Zustimmung des Kunden beurteilt, als würde er
in diesem Moment angefragt: Die Verbindung ist die, über die er angefragt wurde, und noch auf Voll, der Operator steht noch auf
der Liste für diese Verbindung und ist nicht abgelehnt, und das Fenster ist zur geplanten Zeit offen (DENIS schaut etwa einmal pro
Minute: Bis zu 5 Minuten nach der geplanten Zeit wird das Fenster zu jener Zeit beurteilt, später zum Zeitpunkt, an dem es
schaut). Sonst wird der Auftrag abgelehnt (`host_msp_not_authorised` oder `host_outside_window`), und vom Computer wird nichts
verlangt. Eine Änderung der Zustimmung, während DENIS einen Auftrag beurteilt, lässt ihn geplant, und er wird eine Minute später
erneut beurteilt. Das Entfernen eines Operators von der Liste storniert seine geplanten Aufträge sofort (Grund
`host_msp_not_authorised`), ebenso das Trennen des MSP, sein Ausschalten oder das Herabsetzen unter Voll.

Audit: `host.job.requested`, `host.job.refused` (mit den Gründen), `host.job.started`, `host.job.ended` und `host.job.after` mit
den beiden Ergebnissen danach. Kein Passwort, keine Befehlsausgabe.

## Neustarts und die CPUs, die DENIS nutzen darf

Unter Einstellungen, Dieser Computer angezeigt, solange der Host-Helfer antwortet, unter **Neu starten und herunterfahren** und
**CPUs, die DENIS nutzen darf**. Jeder Dialog liest zuerst die Prüfungen vorher (`GET /api/host/prechecks`) und listet sie alle
auf; eine ablehnende Prüfung ersetzt die Sende-Schaltfläche durch ihre Gründe. Wo eine Person jetzt nicht fragen darf, sagt ein
Satz, warum, statt einer Schaltfläche.

* **DENIS-Dienst neu starten…** Der Host-Helfer führt `systemctl restart denis.service` aus (der Name der Unit ist im
  Host-Helfer fest; nichts an der Anfrage nennt eine Unit). In diesem Moment wird nichts überwacht; geltende Aktionen bleiben an
  den Geräten in Kraft; die Konsole verbindet sich von selbst neu. DENIS kann sich bereits selbst neu starten (Einstellungen,
  System, Neustart); dieser Weg funktioniert auch, wenn DENIS nicht antwortet, und er ist ein Computerauftrag mit seinen
  Ergebnissen danach.
* **Den Computer neu starten…** Die rote Schaltfläche. Der Host-Helfer schreibt den Neustart zuerst in sein eigenes Protokoll,
  antwortet, wartet 5 Sekunden und führt `systemctl reboot` aus. Seine Blöcke sagen, dass inzwischen nichts überwacht wird, dass
  DENIS einen nicht zurückgekommenen Computer nicht melden kann (er ist das, was fehlt) und dass der Host-Helfer den Computer
  **höchstens einmal in 24 Stunden** neu startet. Diese Grenze wird im eigenen Zustand des Host-Helfers gehalten, den DENIS weder
  schreiben noch zurücksetzen kann; ist sie ausgeschöpft, wird die Schaltfläche durch „Jetzt nicht möglich … it did so {when}“
  ersetzt. Das Häkchen „Ich erreiche diesen Computer auf anderem Weg, falls er nicht zurückkommt.“ wird verlangt. Der Auftrag
  bleibt *Läuft*, bis der Computer wieder da ist: Der nach dem Neustart gestartete Host-Helfer beendet ihn als *Erledigt*, wenn
  sich die Boot-ID geändert hat, und als *Fehlgeschlagen* (`not_restarted`), wenn nicht oder wenn der Computer 10 Minuten nach der
  Anfrage noch läuft.
* **CPUs, die DENIS nutzen darf** zeigt die jetzt für DENIS wirksamen CPUs (`Cpus_allowed_list` seines Prozesses), die
  geschriebene Menge (keine: jede CPU) und die Performance- und Effizienz-CPUs, wo der Kernel es sagt (Intel-Hybridprozessoren;
  nie geraten). **CPUs wählen…** hat ein Häkchen je Online-CPU; **Wieder alle CPUs nutzen…** entfernt die Menge. Der Host-Helfer
  prüft jede CPU gegen die Online-Liste des Computers (sonst `host_cpu_set_invalid`; auch DENIS lehnt sofort ab), schreibt eine
  feste Datei, `/etc/systemd/system/denis.service.d/50-denis-host-cpus.conf` (`[Service]` `CPUAffinity=`, für alle lesbar, damit
  DENIS sie zeigen kann), und führt `systemctl daemon-reload` aus. **Es wirkt beim nächsten Neustart des DENIS-Dienstes**, den die
  Zeile als eigenen Auftrag anbietet; mit dem Setzen startet nichts neu. Diese Menge begrenzt den ganzen Dienst. Um nur die
  Mitschnitt-Threads weiter, innerhalb dieser Menge, zu begrenzen, verwenden Sie Einstellungen → Erfassung → Prozessorkerne, die
  DENIS nutzen darf oder `--capture-cpus`
  ([Prozessorkerne für den Mitschnitt](deployment.md#prozessorkerne-für-den-mitschnitt)); DENIS nimmt die Kerne, die in beiden
  sind, und sagt es.

**Prüfungen vorher** vor einem Neustart (DENIS; alle aufgeführt, ADR 0019 Abschnitt 5): keine laufende Aktualisierung
von DENIS (`update_running`), kein Backup wird geschrieben (`backup_running`), keine Aktion im Netzwerk endet
innerhalb von 20 Minuten und keine wird gerade eingerichtet oder aufgehoben (`action_expiring`; eine Aktion, deren
Aufhebung fehlgeschlagen ist, ist eine Warnung, da ein Neustart die Abhilfe sein kann; „Konnte nicht geprüft werden“,
wenn die Aktionen eines Mandanten nicht gelesen werden können), und auf dem Leader eines
PostgreSQL-Paars das Häkchen **„der andere Knoten übernimmt“** (`ha_leader`). Dieses Häkchen wird nur angeboten, wenn
der Standby in den letzten 3 Minuten gesehen wurde; sonst wird der Neustart abgelehnt (`ha_no_standby`), weil nichts
übernehmen würde. Ein Standby, der übernehmen könnte, hinterlässt dazu einmal pro Minute eine Notiz. Ein Neustart des
Computers führt außerdem die 24-Stunden-Grenze auf (`computer_restart_limit`). Der Host-Helfer fügt seine eigenen
hinzu: ein Job zur Zeit (`helper_busy`), kein Paketmanager am Werk (`package_manager_busy`), erneut die
24-Stunden-Grenze und ein zu früh eintreffender geplanter Neustart (`too_early`). Ein Neustartprotokoll, das der
Host-Helfer nicht lesen kann, lehnt jeden Neustart des Computers ab (`restart_record_unreadable`), bis jemand mit root
es ansieht: Die Grenze schlägt sicher fehl.

**Danach: zwei getrennte Ergebnisse** auf der Seite des Auftrags. „1. Läuft der Computer?“: beim Dienst *DENIS läuft wieder* mit
der benötigten Zeit (die eigene Startnummer von DENIS hat sich geändert) oder *DENIS läuft; es wurde nicht neu gestartet*; beim
Computer *Computer läuft* mit der benötigten Zeit, wenn sich die Boot-ID von der unterscheidet, die DENIS direkt vor dem Senden
der Anfrage notiert hat, *Computer läuft; er wurde nicht neu gestartet* nach einem fehlgeschlagenen Auftrag, *Nicht
feststellbar*, wenn ein Auftrag erledigt meldet und sich die Boot-ID nicht geändert hat. „2. Empfängt der Sensor Frames?“ je
Mitschnittschnittstelle, wie bei den Updates (`receiving`, `quiet_line` nie ein Fehler, `stuck`, `link_down`, `cannot_tell`).
Die beiden werden nie zu einem zusammengefasst.

**Von einem MSP**: wie bei den Updates (die Verbindung auf Voll, der Operator auf der Liste des Kunden für diese Verbindung, ein
zweiter Faktor aus den letzten 10 Minuten statt des Passworts, das jetzt offene Wartungsfenster des Kunden). Die Prüfungen und die
CPUs sind Lesezugriffe. Audit: die Zeilen `host.job.*` mit der Operation und `host.job.after` mit den beiden Ergebnissen. Kein
Passwort.

## Der automatische Neustart

Standardmäßig aus, Experimentell. **Einstellungen, Dieser Computer → Automatischer Neustart → Einschalten…** (ein Administrator
der gesamten Installation, nur an der eigenen Konsole des Kunden, mit dem Passwort; der Schalter „Den Computer betreuen“ muss
eingeschaltet sein). **Ausschalten…** braucht nur das Passwort: Es wird auch bei ausgeschaltetem Schalter angeboten. Das
Ausschalten von „Den Computer betreuen“ schaltet auch den automatischen Neustart aus. Haken Sie die Mitschnittschnittstellen an,
die er überwacht (mindestens eine). Der Schalter wird vom Host-Helfer selbst in seinem eigenen Zustandsordner gehalten, ebenso
seine Grenzen: DENIS kann sie nicht ändern.

Der Wächter läuft **im Host-Helfer**, weil ein nicht antwortendes DENIS sich nicht selbst neu starten kann. DENIS sendet ihm alle
30 Sekunden einen Bericht (je Mitschnittschnittstelle die Frames, die sein Mitschnitt-Socket empfangen hat, und die, die DENIS
gelesen hat, ob es auf eine volle Warteschlange gewartet hat und ob ein Backup geschrieben wird, eine Aktualisierung läuft oder
eine Aktion innerhalb von 20 Minuten ausläuft oder zurückgerollt wird); der Host-Helfer liest die Karte selbst und fragt systemd,
ob der DENIS-Dienst läuft.

* **Der Mitschnitt hängt** nur nach der Regel oben (`host_capture_not_reading` im Zustand, dieselbe Funktion), auf einer von Ihnen
  angehakten Schnittstelle, 3 Minuten in Folge.
* **DENIS antwortet nicht** nur, wenn der Dienst läuft (`active`), 5 Minuten kein Bericht kam und der eigene Port von
  DENIS auf diesem Computer 3-mal im Abstand einer Minute nicht geantwortet hat. Ein von jemandem gestoppter Dienst
  wird nie neu gestartet, eine ruhige Leitung zählt nie, und Stille allein ist nie ein Grund. Lauscht DENIS nur auf
  einer anderen Adresse als Loopback oder „jeder Adresse“, gibt es keine solche Prüfung (und keinen Neustart wegen
  „antwortet nicht“). Ein Start wird nie beurteilt, wie lange der Umzug der Daten oder die Umwandlung der Datenbank
  auch dauert: DENIS sagt, dass es startet, bevor es damit beginnt (4.10.1). Der Wächter heilt daher keinen Start, der
  hängt. Der Host-Helfer selbst wird durch den ersten Aufruf von DENIS gestartet, auch nach einem Neustart des
  Computers: Bis DENIS seine erste Meldung gesendet hat, läuft der Wächter nicht, und ein DENIS, das vorher hängt,
  kann er nicht sehen.
* **Schritte**: Er startet den DENIS-Dienst neu; er wartet 10 Minuten; ist der Fehler innerhalb von 30 Minuten nach
  diesem Neustart zurück, startet er den Computer neu. Ein Neustart des Computers braucht einen Bericht von DENIS, der
  jünger als 10 Minuten ist; ein nicht antwortendes DENIS sendet keinen, sodass der Wächter bei „DENIS antwortet
  nicht“ praktisch nur den Dienst neu startet und dann zurückhält (`held_cannot_tell`), statt den Computer neu zu
  starten. Nur ein hängender Mitschnitt, bei dem DENIS noch berichtet, kann zu einem Neustart des Computers führen.
  Höchstens 3 Neustarts des Dienstes in 24 Stunden und höchstens 1 Neustart des Computers in 24 Stunden (dieselbe
  Grenze wie bei einem von einer Person verlangten Neustart). Nach einem Neustart des Computers, der den Fehler nicht
  behoben hat, hört er auf, bis eine Person ihn wieder einschaltet. Ein Neustart des Dienstes, der nicht ausgeführt
  werden konnte, zählt nicht als „der Fehler ist wieder da“ und führt daher nie zu einem Neustart des Computers; ein
  Neustart des Computers, der nicht ausgeführt werden konnte, wird innerhalb von 24 Stunden nicht erneut verlangt
  (`computer_restart_failed`).
* **Er hält zurück**, wenn der letzte Bericht von DENIS älter als 10 Minuten ist (`held_cannot_tell`), wenn dieser Bericht sagt,
  dass ein Backup geschrieben wird, eine Aktualisierung läuft oder eine Aktion bald ausläuft (`held_flags`), wenn eine Grenze
  erreicht ist (`held_limit`) und wenn die eigene Prüfung des Neustarts nein sagt (der Paketmanager ist beschäftigt, ein anderer
  Job läuft). Seit 4.10.1 wird ein nur deshalb verschobener Neustart eines DENIS, das nicht antwortet, bis eine Stunde nach
  dem letzten Bericht von DENIS erneut verlangt.

Jeder Neustart ist ein Job des Host-Helfers und ein Eintrag in seinem Protokoll, und DENIS führt ihn auch unter seinen
Computeraufträgen (angefragt von „der Host-Helfer selbst“, mit den zwei Ergebnissen danach: Läuft der Computer,
empfängt der Sensor Frames). Wenn DENIS wieder antwortet, schreibt es jeden Neustart, jedes Zurückhalten und jeden
Stopp in sein Audit-Protokoll (`host.auto_restart.fired`, von `host-helper`) und erhebt je eine Benachrichtigung. Das
Ein- oder Ausschalten wird als `host.auto_restart.asked`, bevor der Helfer gefragt wird (und erneut mit `result:
unknown`, wenn seine Antwort verloren ging, seit 4.10.1), und als `host.auto_restart.set` mit dem Wert vorher und
nachher auditiert. Ein MSP-Operator sieht die Zeile und nie eine Schaltfläche.

`GET /api/host/auto-restart` antwortet `{on, interfaces, stopped, last_fired, limits, entries, capture_interfaces, may}`;
`PUT /api/host/auto-restart` nimmt `{on, interfaces, password}` (siehe die [API](api.md)).

## Die Verwaltungsadresse

Experimentell. **Einstellungen, Dieser Computer → Verwaltungsadresse** zeigt die Schnittstelle, die die Adresse dieses Computers
trägt, ihre Adresse (fest oder per DHCP), das Gateway und die Nameserver und eine rote Schaltfläche **Adresse ändern…** für einen
Administrator der gesamten Installation an der eigenen Konsole des Kunden (nie über den MSP-Kanal), solange der Schalter „Den
Computer betreuen“ eingeschaltet ist.

**Was angeboten wird.** Nur der einfache Fall: eine netplan-Datei in `/etc/netplan`, die genau eine Ethernet-Schnittstelle unter
ihrem Namen beschreibt, mit fester IPv4-Adresse oder DHCP, einer Standardroute und Nameservern. Eine zweite Datei, Dateien in
`/run/netplan` oder `/lib/netplan`, ein Bond, eine Bridge, ein VLAN, eine zweite Schnittstelle, eine IPv6-Adresse, eine DENIS
unbekannte Einstellung oder eine Datei, die cloud-init geschrieben hat, während cloud-init das Netzwerk noch verwaltet (es kann
die Datei beim nächsten Start erneut schreiben; schalten Sie das mit `network: {config: disabled}` in
`/etc/cloud/cloud.cfg.d/` ab, von cloud-init dokumentiert), wird nicht aus DENIS geändert; die Karte sagt, warum, und die Adresse
wird auf dem Computer selbst geändert.

**Die eigenen Prüfungen des Dialogs**, jede mit ihrem Grund, wenn sie fehlschlägt: Die Schnittstelle ist keine
Mitschnittschnittstelle (`host_capture_interface`; in den ersten Sekunden nach einem Start kann DENIS das noch nicht
feststellen, `host_capture_unknown`); die Netzwerkeinstellungen sind der einfache Fall oben (`host_netplan_unknown`);
die Konsole lauscht auf jeder Adresse des Computers (`DENIS_LISTEN` ist `0.0.0.0` oder `::`), sie antwortet also auf
der neuen (`host_ip_would_cut_console`: Nur auf der alten Adresse zu lauschen würde den einzigen Weg zur Konsole
abschneiden, und auf Loopback hinter einem Reverse-Proxy oder auf einer anderen Adresse zu lauschen bedeutet, dass
eine Bestätigung nie an der neuen Adresse ankommen kann); alle drei Rückwege lassen sich einrichten
(`host_ways_back_not_ready`: führen Sie das Installationsprogramm erneut aus); keine andere Änderung wartet
(`host_address_pending`). Die eigenen Prüfungen von DENIS wie vor einem Neustart: keine laufende Aktualisierung von
DENIS (`update_running`), kein Backup wird geschrieben (`backup_running`) und keine Aktion im Netzwerk, die innerhalb
von 20 Minuten endet oder gerade eingerichtet oder aufgehoben wird (`action_expiring`). Geräte lassen oft nur die
ihnen bekannte Verwaltungsadresse zu; eine Aufhebung, die sie erreichen muss, während die Änderung wartet, könnte
scheitern, deshalb wartet die Änderung, bis diese Aktionen vorbei sind (`host_precheck_failed` mit den Gründen). Diese
Prüfungen werden beim Start der Änderung gemacht; nichts hält eine neue zeitgebundene Aktion oder eine Aufhebung
zurück, während die Änderung wartet, starten Sie also keine Aktionen und heben Sie keine auf, bis Sie die Änderung behalten
oder zurücknehmen (der Dialog sagt das). Dann das Formular (fest oder DHCP, Adresse, Präfixlänge 8 bis 30, Gateway im
selben Netz, bis zu drei Nameserver, 2, 5 oder 10 Minuten zum Bestätigen), das Häkchen „Ich kann die Konsole unter der
neuen Adresse von meinem Platz aus öffnen.“ und das Passwort.

**Was passiert.** Das Zertifikat der Konsole wird für eine feste neue Adresse von der vorhandenen Zertifizierungsstelle neu
erstellt, bevor sich irgendetwas ändert. Eine neue Stelle wird hier nie erstellt (Agenten und Browser vertrauen der vorhandenen):
Darf diese Stelle nicht für die Adresse signieren oder fehlt ihr Schlüssel (`certificate: authority_cannot_sign`) oder endet sie
innerhalb eines Jahres (`authority_expiring`; DENIS erstellt beim nächsten Start eine neue, und dann vertrauen die Agenten ihr
neu), wird nichts erstellt, und ein hochgeladenes Zertifikat bleibt unangetastet (`custom`): Der Browser warnt dann einmal an der
neuen Adresse. Der Host-Helfer behält dann eine Kopie der netplan-Datei, **scharfschaltet die drei Rückwege**, schreibt die neue
Datei und wendet sie an (`netplan generate`, `netplan apply`):

1. sein eigener Timer: Der Auftrag wartet die Bestätigungszeit ab;
2. ein Timer des Betriebssystems (`systemd-run`), der den Rückweg des Host-Helfers auch dann ausführt, wenn der Host-Helfer
   selbst angehalten ist. Er wird scharfgeschaltet, bevor die neuen Einstellungen angewendet werden, er wartet also die
   Bestätigungszeit plus 30 Sekunden plus die 4 Minuten, die `netplan generate` und `netplan apply` brauchen können: Er kommt nie
   vor der eigenen Zeit des Host-Helfers;
3. die Boot-Unit oben, nur aktiviert, solange die Änderung wartet, die beim nächsten Start des Computers die Kopie zurücklegt.

Der erste davon, der läuft, oder die Antwort einer Person entscheidet; jeder spätere findet nichts zu tun. Neue Einstellungen, die
sich nicht anwenden lassen, werden sofort zurückgenommen (der Auftrag endet als *Zurückgenommen*, `apply_failed`).

**Behalten.** Die Konsole an der alten Adresse antwortet nicht mehr. Öffnen Sie die Konsole an der neuen Adresse,
melden Sie sich an und drücken Sie **Behalten**: Nur das zählt, weil es beweist, dass die neue Adresse erreichbar ist.
Es beweist genau das und nicht mehr: Ein Browser an Ihrem Platz hat diese Konsole an der neuen Adresse erreicht. Es
beweist nicht, dass die Geräte, die DENIS erreicht (Switches, Firewalls und Controller, deren Zugriffslisten nur die
alte Adresse zulassen), DENIS noch antworten, dass Agenten oder die MSP-Verbindung DENIS erreichen oder dass der
Computer aus jedem wichtigen Netz erreichbar ist (beste Vermutung: Linux antwortet auf jeder seiner Adressen aus jedem
Netz, in dem es ist, das Erreichen der neuen Adresse vom alten Segment sagt also wenig über andere Segmente). Der
Dialog „Behalten“ sagt das. DENIS vergleicht die lokale Adresse der Verbindung, auf der die Anfrage ankam, mit der
neuen Adresse (bei DHCP: eine Adresse, die die Schnittstelle jetzt hat und keine der alten ist: Gibt der DHCP-Server
dem Computer die Adresse, die er hatte, lässt sich die Änderung nicht behalten, und die alten Einstellungen kommen
zurück; geben Sie ihm dort also eine andere Adresse oder lassen Sie die Einstellungen, wie sie sind; der Dialog sagt
das); ein „Behalten“, das anderswo ankam, wird abgelehnt (`host_keep_wrong_address`), und die Seite an der alten
Adresse zeigt statt „Behalten“ den Link zur neuen. Solange die Änderung wartet, steht auf jeder Seite der Konsole ein
Banner mit der verbleibenden Zeit. Die verbleibende Zeit wird aus der eigenen Zeit des Host-Helfers gerechnet
(`confirm_until`), nicht ab dem Öffnen der Seite. **Jetzt zur alten Adresse zurückkehren** ist von beiden Adressen aus möglich,
solange sie wartet, braucht weder Passwort noch Schalter (ein Rückweg muss immer möglich sein). Nach „Behalten“ gibt
es keinen automatischen Rückweg; Agenten, eine MSP-Verbindung und Lesezeichen, die die alte Adresse verwenden, werden
von Hand geändert.

Behält niemand sie, kehrt die alte Adresse von selbst zurück: Der Auftrag endet als *Zurückgenommen* mit dem Weg, der
es getan hat (`time_ran_out`, `way_back_timer`, `way_back_boot`, `helper_restarted` oder `person_chose`;
`way_back_command`, wenn root `denis-host-helper host-helper revert-network` von Hand ausgeführt hat oder `install.sh
--uninstall` es ausgeführt hat). *Zurückgenommen* wird nur gesagt, wenn die Schnittstelle ihre alte Adresse wieder hat
(bei DHCP: eine Adresse); dafür hat sie 20 Sekunden. Eine Einstellungsdatei, die jemand von Hand geändert hat, während
die Änderung wartete, hält den Rückweg nicht auf: Sie wird als
`/var/lib/denis-host-helper/address/changed-by-hand.yaml` aufbewahrt, und die Ausgabe des Auftrags sagt es. Scheitert
sogar das Zurücklegen der alten Einstellungen (`revert_failed`) oder kommt die alte Adresse nicht zurück
(`revert_unverified`), endet der Auftrag als *Fehlgeschlagen*, und die anderen Rückwege bleiben scharf. Die Karte sagt
es dann und bietet **Jetzt zur alten Adresse zurück** erneut an, so oft wie nötig; die Änderung lässt sich nicht mehr
behalten, und eine neue Änderung wird abgelehnt, bis die alten Einstellungen zurück sind. Der Auftrag behält sein Ende
*Fehlgeschlagen*; die Karte sagt, wann die alten Einstellungen zurückkamen und auf welchem Weg. Ist die Konsole nicht
erreichbar oder der Host-Helfer älter als 4.10.1 (die Karte zeigt dann den Befehl statt der Schaltfläche), geht root
denselben Rückweg auf dem Computer:

```
sudo /usr/local/libexec/denis/denis-host-helper host-helper revert-network
```

Audit: `host.address.applied`, `host.address.confirmed`, `host.address.reverted`, `host.address.revert_asked` (erneut
verlangt, und die alten Einstellungen waren noch nicht zurück, als der Host-Helfer antwortete), neben den Zeilen
`host.job.*`.

## Den Computer herunterfahren

Experimentell. DENIS kann den Computer ausschalten und nie einschalten. Deshalb wird **Den Computer herunterfahren** nicht angeboten, bis
**root auf dem Computer es erlaubt hat**, einmal, mit einem Befehl (standardmäßig aus; das Installationsprogramm führt ihn nie
aus, und DENIS kann es nicht):

```
sudo install -D -m 0644 /dev/null /etc/denis-host-helper/allow-shutdown
```

Der Host-Helfer lehnt jedes Herunterfahren ab, solange diese Datei fehlt, keine gewöhnliche Datei ist, nicht root gehört oder von
jemand anderem beschreibbar ist (`shutdown_not_allowed`); `sudo rm /etc/denis-host-helper/allow-shutdown` nimmt das Ja zurück.
Sein `hello` sagt, ob die Datei da ist, und die Karte zeigt einem lokalen Administrator den Befehl, solange sie es nicht ist
(`host_shutdown_not_allowed`). Das hält eine Grenze im Host-Helfer: Ein Programm, das DENIS übernommen hat, kann einen Computer
nicht ausschalten, dessen root nie ja gesagt hat. Es wird auch nicht angeboten, bis ein Administrator der gesamten Installation an
der eigenen Konsole des Kunden angegeben hat, wie der Computer wieder eingeschaltet wird (**Angeben, wie er eingeschaltet
wird…**: Wake-on-LAN, eine geschaltete Steckdose, der Management-Controller (BMC, vPro) oder eine Person vor Ort, mit Angaben für
den Kollegen, der sie braucht). DENIS prüft die Angabe nicht; sie wird mit Name und Zeit gehalten (`host.power_on`, auditiert als
`host.power_on_stated`) und im Dialog zum Herunterfahren angezeigt.

Der rote Dialog sagt, dass DENIS nichts überwacht, bis der Computer wieder eingeschaltet ist, dass Aktionen mit Endzeit erst
enden, wenn DENIS wieder läuft, dass DENIS den angegebenen Weg nie ausprobiert hat und dass es sich nicht rückgängig machen oder
stoppen lässt, sobald seine 10 Sekunden laufen. Er verlangt ein Häkchen, die eingetippte Phrase `shut down <host name>` und das
Passwort. Die Prüfungen vorher sind die eines Neustarts (ein laufendes Update oder Backup, eine innerhalb von 20 Minuten endende
Aktion, der Leader eines Paars). Der Host-Helfer schaltet den Computer 10 Sekunden nach seiner Antwort aus (`systemctl
poweroff`); der Auftrag endet als *Erledigt*, wenn der Host-Helfer nach dem Einschalten wieder startet, als *Fehlgeschlagen*
(`not_shut_down`), wenn der Computer oben blieb. Nie über den MSP-Kanal und nie automatisch. Ablehnungen:
`host_shutdown_not_allowed`, `host_power_on_not_stated`, `host_confirm_phrase`.

## Wer über einen MSP anfragen darf

**Einstellungen, Dieser Computer → Wer über einen MSP anfragen darf** zeigt jedem, der die Seite sieht, das Wartungsfenster und die
Operatoren der aktuellen Verbindung, die der Kunde zulässt; **Ändern …** wird nur dem lokalen Administrator angeboten. Siehe
[MSP-Verwaltung](msp-management.md#host-aufträge-vom-msp).

## Entfernen

`install.sh --uninstall` schaltet den Host-Helfer aus und entfernt seine Units und seine Kopie des Programms. Wartet noch eine
Änderung der Verwaltungsadresse auf ihre Bestätigung, legt es zuerst die alte Adresse zurück (der Rückweg des Host-Helfers);
gelingt das nicht, hält es mit einer Meldung an und entfernt nichts, weil die neue Adresse sonst für immer bliebe.
`install.sh --uninstall --purge` löscht außerdem seinen Zustandsordner `/var/lib/denis-host-helper` und die Zustimmungsdatei von
root `/etc/denis-host-helper/allow-shutdown`.

## Wie sicher das ist

Die Programmteile (das Anfrageformat, die Aufruferprüfung, die Jobdateien, der Client von DENIS und sein strenges Lesen der
Antworten, die Zustände, das Protokoll der Computeraufträge und das Nachsehen im Protokoll des Host-Helfers) sind getestet, gegen
den eigenen Server des Host-Helfers auf einem Test-Socket. Die Update-Operationen sind gegen einen simulierten Programmstarter und
Texte getestet, die im Format geschrieben sind, das apt ausgibt (beste Vermutung: Sie sind noch nicht von einem laufenden Ubuntu-
oder Debian-Computer mitgeschnitten, und die Simulationsausgabe von apt ist für Menschen gedachter Text; eine Zeile, die der
Host-Helfer nicht lesen kann, lehnt die ganze Operation ab). Noch kein Update wurde auf einem echten Computer installiert: Das
Installieren von Updates über den Host-Helfer ist nicht ausprobiert. Dass der eigene Dienst der Installation
(`systemd-run --wait --pipe`) die Ausgabe und den Exit-Code von apt zurückgibt, die Skripte der Pakete (initramfs, Bootloader)
ohne die Härtung des Host-Helfers ausführt, einen Neustart des Host-Helfers überlebt und dass `NEEDRESTART_SUSPEND=1`
needrestart davon abhält, Dienste neu zu starten, ist dokumentiert oder beste Vermutung, bis es auf einer Testmaschine ausprobiert
ist. Die Neustarts und die CPU-Menge sind genauso getestet, gegen einen simulierten Programmstarter und Ordner, die für den
Computer stehen: Kein Test hat `systemctl` ausgeführt, etwas neu gestartet oder eine CPU-Menge geändert. Dass `systemctl reboot`
die Datei des Jobs innerhalb der 5 Sekunden auf die Platte kommen lässt, dass `CPUAffinity=` im Drop-in beim nächsten Neustart
wirkt und die Notiz des Standbys auf einem echten PostgreSQL-Paar sind beste Vermutungen, bis sie auf einer Testmaschine
ausprobiert sind. Die Änderung der Verwaltungsadresse ist auf für die Tests geschriebenen netplan-Dateien getestet (die Datei
eines Ubuntu-Installers, DHCP, cloud-init, zwei Schnittstellen, ein Bond) mit einem simulierten Programmstarter: Kein Test hat
netplan oder systemctl ausgeführt oder eine Adresse geändert. Dass `netplan generate` vor dem Netzwerkstart für die Boot-Unit
genügt, dass der transiente Timer einen Absturz des Host-Helfers überlebt, und die Härtung, die die Unit des Host-Helfers für
`netplan apply` erlaubt, sind beste Vermutungen, bis jeder Rückweg auf einer Testmaschine ausprobiert ist. Das Herunterfahren ist
genauso getestet; Wake-on-LAN und die anderen Wege, einen Computer einzuschalten, probiert DENIS nie aus. Die systemd-Teile
(Socket-Aktivierung, die Ordnermodi, die systemd anlegt, eine Verbindung vom DENIS-Dienst unter seiner Sandbox) sind beste
Vermutungen, bis sie auf einer Testmaschine ausprobiert sind; diese Seite wird es sagen, wenn sie es sind.

<!-- source-sha256: 7638eb59e9d6f81280a5c5fa5086a017567a19c48d837f92a78969b75b0cc506 -->
