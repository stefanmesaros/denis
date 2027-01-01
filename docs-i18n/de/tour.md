# Die Konsole, Reiter für Reiter

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/tour.md).*

Alles, was DENIS zeigt oder tut, in der Reihenfolge, in der Sie ihm begegnen. Reiter, die nur ein Administrator sieht, sind markiert.
Adressen wie `#rules` oder `#device/12` können als Lesezeichen gespeichert oder in eine Nachricht eingefügt werden.
Ein kleines rundes **i** nach einer Überschrift, einer Beschriftung oder einem Kontrollkästchen öffnet direkt darunter eine kurze Erklärung (Klick, Eingabe- oder
Leertaste); Escape oder ein zweiter Klick schließt sie, und das Öffnen einer anderen schließt die erste. Wo es mehr zu sagen gibt, endet die
Erklärung mit *Mehr in der Dokumentation*.

## Einrichtungsassistent (erster Start)

Für einen Administrator ist der **Einrichtungsassistent** der erste Menüeintrag, bis jemand ihn als erledigt markiert (seit 4.6.0 ist er eine Seite:
der Schnellstart und die Checkliste des Einrichtungsassistenten früherer Versionen zusammen). Bei einer neuen Installation fragt er, woher DENIS
Ihr Netzwerk bekommen soll (ein Controller oder eine Firewall, die es liest, das eigene Netzwerk dieser Maschine, ein Mirror-Port, Beispieldaten),
kann einen Controller mit einem Nur-Lese-Schlüssel auslesen, richtet eine E-Mail-Adresse mit optionaler **Wochenübersicht** ein (nur auf Englisch,
Zahlen ohne Adressen) und zeigt eine Checkliste erster Schritte (Erfassung läuft, eine Geräteliste, jemand wird über
Warnungen informiert, ein Switch nur lesend mit seinen Verkehrs- und Fehlerzählern, die erste Untersuchung), jeder erledigt, offen oder übersprungen,
dann einen ersten Blick: Geräte, unbekannte Geräte, was DENIS nicht sieht und was an und aus ist. **Einrichtungsassistenten als erledigt
markieren** entfernt ihn aus dem Menü; *Einstellungen → System → Einrichtungsassistent → Einrichtungsassistent öffnen* holt ihn zurück. Details:
[Schnellstart](quickstart.md#2a-der-einrichtungsassistent-ihr-erster-blick-auf-das-netzwerk).

Zwei Ergänzungen aus 4.6.0, denen Sie begegnen können: die Liste **Braucht Aufmerksamkeit** der Übersicht (einschließlich der Markierungen des [Port-Zustands](switches.md#auf-der-übersicht-und-der-seite-zustand),
Experimentell) und, wenn [RADIUS-Accounting](radius-accounting.md) eingerichtet ist (Experimentell), die **Netzwerkanmeldungen**
im Gerätefenster (Abschnitt Netzwerk) und die Seite *Netzwerk → Anmeldungen*.

## MSP-Ansicht (optional)

Standardmäßig aus. Ein Administrator schaltet sie unter **Einstellungen → Erscheinungsbild → MSP-Ansicht** für
Installationen ein, die
mehr als ein paar Standorte verwalten — ein MSP mit mehreren Kunden oder ein Unternehmen mit mehreren
Niederlassungen. Eine Zeile je Standort (das lokale Netzwerk und jeder entfernte Agent, den Sie sehen dürfen, unter Beachtung Ihres
eigenen Standortzugriffs): Online-Status, Geräteanzahl, offene Warnungen nach Schweregrad, Zeit der letzten Meldung. Klicken Sie auf eine
Zeile, um die Geräte dieses Standorts zu öffnen.

## Kopfzeile

Produktname und Logo (Ihres, siehe [Branding](branding.md)), eine Statuspille (ein Punkt plus „sweep 3m ago“ oder
„sweeping…“, mit einem Chip „export ok“ / „export FAILING“, wenn ein Export konfiguriert ist; mit der Maus darüber zeigt sich der ganze
Satz — Modus, Netzwerk, Geräte, letzter Durchlauf, Zustand der Exporte —, auch auf der Seite [Zustand](#zustand) angezeigt),
die **Sprachauswahl**, der Knopf für das **Farbschema** (auto / Tag / Nacht), Ihr Name (Klick darauf für [Mein Konto](#mein-konto)),
**Hilfe** (diese Dokumentation, mit einem Suchfeld auf jeder Seite: drücken Sie `/`, um es zu erreichen, siehe [Überblick](index.md)), **Abmelden** und **Jetzt scannen** (sofortiger Durchlauf und Portscan; im Nur-Passiv-Modus deaktiviert).
**Gerät suchen** ist ein Feld in der Kopfzeile jeder Seite (auf einem schmalen Bildschirm ein Lupen-Knopf; drücken Sie `/`, um es zu erreichen,
wenn Sie nicht gerade in ein anderes Feld schreiben). Es findet nur Geräte, nach Name, Hostname, beliebiger Adresse oder Hardwareadresse
(eine Hardwareadresse kann mit oder ohne Doppelpunkte, in beliebiger Schreibweise eingegeben werden; ab vier Ziffern), und listet die acht besten
Treffer mit Typ, Adresse, Hardwareadresse und einem Online-Punkt: zuerst eine exakte Adresse, dann Namen, die mit dem
Getippten beginnen, dann den Rest. Pfeiltasten bewegen, **Eingabe** oder ein Klick öffnet das Gerät in seinem großen Fenster, und die letzte
Zeile, *Alle N unter Geräte anzeigen*, öffnet die Seite Geräte mit ausgefüllter Suche. **Escape** schließt die Liste, dann
leert es das Feld. Sie sehen nur die Geräte der Standorte, die Sie sehen dürfen. Es durchsucht die Liste, die die Konsole schon
geladen hat, fragt den Server also beim Tippen nichts.
**DENIS fragen** erscheint neben *Jetzt scannen*, wenn diese KI-Funktion an ist ([Einstellungen → KI-Funktionen](#einstellungen-administratoren)): ein
schwebendes Fragefeld, das offen bleibt, während Sie zwischen Seiten wechseln. Es tut fünf Dinge, jeweils aus den eigenen
echten Daten oder der echten Dokumentation von DENIS beantwortet — nie aus dem, was das Modell ohnehin über Netzwerke im Allgemeinen „weiß“:

* **Aktuelle Warnungen durchsuchen.** *„Gibt es heute Warnungen hohen Schweregrads?“*, *„neue Ziele aus dem Finanz-VLAN
  diese Woche“* — ein Ersatz in Klartext für die eigenen Filter der Seite Warnungen.
* **Ein Ziel im Verlauf jedes Geräts suchen.** *„Hat je etwas mit 203.0.113.9 gesprochen?“*, *„welche
  Geräte haben 10.0.5.0/24 kontaktiert?“* — durchsucht die gelernte Baseline jedes Geräts und seine erfassten
  [Beziehungen](concepts.md#beziehungen-und-der-abschnitt-untersuchen), nicht nur aktuelle Warnungen. Eine IP-Adresse,
  ein CIDR-Bereich oder, wo passives DNS eingeschaltet ist, ein Domainname ([die Domainsuche](passive-dns.md#die-domainsuche)).
* **Navigieren.** *„Bring mich zur Netzwerkkarte“*, *„öffne die SSO-Einstellungen“*, *„zeig mir die OT-Geräte“* — springt direkt
  dorthin, wie das Eintippen der Adresse, ohne danach etwas zu lesen.
* **Fragen zu Anleitungen und Konfiguration beantworten**, aus genau dieser Dokumentation. *„Wie füge ich einen Switch hinzu?“*, *„wie
  richte ich Single Sign-on ein?“* — aus der einen echten Seite beantwortet, die es behandelt, nie geraten.
* **Sagen, was es kann**, wahrheitsgemäß und aus den eigenen Funktionsschaltern dieser Installation: *„was kannst du?“* listet
  genau die fünf Dinge oben plus die Klick-KI-Funktionen (Bewertung, Verhaltenserklärungen, Vorfallsfolgen …), die für Sie
  tatsächlich eingeschaltet sind, nie mehr.

Es ändert nie eine Einstellung, bestätigt keine Warnung und führt von sich aus keine Aktion aus — es schlägt nur nach, navigiert
oder beschreibt, was wirklich da ist. Ein gelbes Banner erscheint, solange der **Wartungsmodus** Benachrichtigungen stummschaltet; ein blaues,
solange Demodaten geladen sind oder eine Aktualisierung verfügbar ist.

Das Menü links listet *Übersicht* (mit *Einrichtungsassistent* darüber, bis er als erledigt markiert ist, und *MSP-Ansicht* auf der Konsole eines MSP),
*Geräte* (die Ansichten *Im Netzwerk* und *Geplant*), *Warnungen*, *Vorfälle*, *Befunde* (Befunde, Reihenfolge der
Arbeit, Abdeckung, Sicherheitslage) und *Netzwerk* (Karte, Ausstattung, Adressen, Dienstprüfungen,
Anmeldungen, Protokollmeldungen, Konfigurationsänderungen, Reaktion, Netzwerkeinrichtung; die Zahl neben *Netzwerk* sind die Reaktionen, die DENIS in Kraft hat), dann die Gruppen
*Aufzeichnungen* (Datenverkehr, Ereignisse, Audit-Protokoll), *Segmentierung* (Zonen, OT), *Governance* (Compliance, Berichte, Software, KI-Dienste) und *Verwalten* (Regeln, Standorte, Benutzer, Zustand,
Einstellungen; die Alarmkanäle sind unter *Einstellungen → Benachrichtigungen*). Der Knopf oben im Menü (und der Knopf ☰ in der Kopfzeile) klappt es zu einer
**Symbolleiste** ein, um der Seite mehr Breite zu geben: Nur die Symbole bleiben, beim Zeigen auf ein Symbol oder Anspringen per Tabulator erscheint der Name der Seite neben der Leiste, die Zahlen, die
Aufmerksamkeit brauchen (offene Warnungen, Vorfälle, Befunde, Zustand), werden kleine Abzeichen am Symbol, und die Gruppenüberschriften werden dünne Linien. Die geöffnete Seite
listet ihre eigenen Unterseiten (zum Beispiel die zwölf Kategorien der *Einstellungen*) im selben Hinweis. Die Wahl wird je Person in diesem Browser und auf dem Server gespeichert,
folgt Ihnen also in einen anderen Browser; das Menü startet ausgeklappt. Auf einem Telefon behält das Menü sein eigenes Verhalten. Die *Einstellungen* haben zwölf Kategorien, unten
[aufgeführt](#einstellungen-administratoren).

**Das Seitenmuster (4.10.0).** Jede Seite der Konsole teilt ein Layout (zuerst Warnungen, Geräte, Befunde, Einstellungen und die Übersicht, mit 4.10.0 auch der Rest: Vorfälle, Netzwerk, Regeln, OT, Compliance, Berichte, Software, KI-Dienste, Ereignisse, Audit-Protokoll, Standorte, Benutzer, Zonen, Zustand, Geplante Geräte, das Benachrichtigungszentrum und Mein Konto): ein Kopf mit Titel und Anzahl, eine Zeile,
die sagt, was die Seite ist, eine Statuszeile und der Hauptknopf der Seite rechts; dann eine Zeile mit Bedienelementen; dann die Liste oder die Karten, mit 12 px Abstand.
Listen scrollen ab 1024 px Breite nie seitwärts (die Abdeckungsmatrix mit festgehaltener erster Spalte und die Seite Datenverkehr sind die zwei Ausnahmen): Eine Spalte,
die nicht passt, weicht und sagt das unter der Tabelle; wenn keine Spalte mehr weichen kann, brechen die Zellen um, und eine Überschrift bricht nie innerhalb eines Wortes. Hinweise (Lizenz, Aktualisierung, Demo, Regelvorschlag …) sind höchstens **eine Zeile**: der dringendste,
mit *N weitere Hinweise*, das den Rest öffnet. Die Zeile, die Warnung, Vorfall und Befund erklärt, kann dauerhaft geschlossen werden (je Person gespeichert). **DENIS fragen** kann zu jeder dieser Seiten über ihren Namen springen.

## Übersicht

![Die Übersicht mit Demodaten: das linke Menü mit der Gruppe Aufzeichnungen (Datenverkehr, Ereignisse,
Audit-Protokoll), die Zahlen offener Vorfälle, offener Warnungen und Geräte, was Aufmerksamkeit braucht, die größten
Gefährdungen und die Trends](../../docs/img/dashboard.png)

Der Startbildschirm und das Erste, was Sie nach der Anmeldung sehen. Er beantwortet von oben nach unten: Braucht mich etwas
jetzt, was ist es, und was hat dieses Netzwerk getan. Alles steht auf der Seite; nur die Trends sind auf einem
Bildschirm unter 1.000 px Höhe eingeklappt (ein Klick auf *Trends* öffnet sie; auf einem höheren Bildschirm sind sie offen).

* **Hinweise**, je eine Zeile: die Lernphase, neue wartende Regeln, Autopilot (Experimentell).
* **Sechs Zahlen**, immer dieselben sechs: offene Vorfälle (und wie alt der neueste ist), offene Warnungen (wie viele hohe und
  mittlere), Geräte mit hohem Risiko (von allen), zu prüfende Befunde (nach Schweregrad), Prüfung nötig (und die neuen Geräte der
  letzten 24 Stunden), Geräte (jetzt online und offline). Jede ist ein Link zu ihrer gefilterten Liste. Rot ist offenen
  Vorfällen und einer offenen hohen Warnung vorbehalten, Bernstein stehender Arbeit, und eine Farbe kommt immer mit einem Zeichen und einem Wort. Eine noch nicht bekannte
  Zahl ist ein grauer Balken; eine, die nicht gelesen werden konnte, sagt „nicht bekannt“, nie 0.
* **Braucht Aufmerksamkeit**, direkt unter den sechs Zahlen (4.10.0): was einen Menschen braucht, in Gruppen (Sicherheitsvorfälle, Störungen, Überwachung, Datenlücken, Hinweise), eine
  Zeile je Punkt: der Schweregrad als Wort und Zeichen, was es ist (ein Vorfall mit seiner Nummer, seinem Titel, Gerät und der Zahl der
  Warnungen), sein Zustand, seit wann, und **Öffnen**. Ein Klick auf die Zeile zeigt die Details: wo, seit wann, woher DENIS
  es weiß, und den nächsten Schritt. Höchstens drei Zeilen je Gruppe und insgesamt sieben werden angezeigt; **Alle anzeigen** öffnet eine Gruppe. Die
  Zeile über DENIS selbst („DENIS itself: 1 problem. Open Health“) steht rechts neben der Überschrift.
* **Zusammenfassung**: gestern in einem Satz und die Fakten, die keine Zahlen sind (was heute noch zu prüfen ist, die
  nicht erreichten Ziele der Sicherheitslage, die meldenden Standorte, die OT-Geräte). Ist ein KI-Anbieter konfiguriert und **Einstellungen → KI-Funktionen →
  KI-Zusammenfassung auf der Übersicht** an, sitzt rechts ein Schalter **KI | Fakten** mit vorausgewählter KI; Ihre Wahl wird in
  diesem Browser gemerkt. Der KI-Text wird nur geschrieben, wenn sich die Warnungen ändern, nie beim Laden einer Seite, und steuert nie die Alarmierung.
  Ist KI aus, gibt es keinen Schalter, und nichts erwähnt KI.
* **Ein Panel mit drei Listen**: **Größte Gefährdungen heute** (die Geräte mit einer ernsten stehenden Tatsache, jedes mit seinem
  stärksten Grund; [wie geordnet wird](concepts.md#größte-gefährdungen-heute); das Gerätefenster zeigt jeden Grund),
  **Aktuelle Warnungen** und **zu prüfende Befunde**. Die drei Spalten haben dieselbe Zahl von Zeilen (zwei bis fünf),
  sodass eine kurze Liste nie eine Lücke lässt; **Alle anzeigen** öffnet die ganze Seite.
* **Trends** (unter 1.000 px Bildschirmhöhe eingeklappt; die Überschrift öffnet sie), mit dem Zeitraum rechts in der ersten Zeile darin (standardmäßig die letzten 24 Stunden, 7 Tage, 30 Tage): **Geräte
  online** (mit den Geräten im Register als gestrichelte Linie; der Raum dazwischen ist offline), **Neue Geräte**,
  **Geräte nach Typ** (ein Streifen; ein Teil oder seine Legende öffnet Geräte mit diesem Typ, und **OT-Geräte** öffnet die Seite
  OT), **Datenverkehr** (außerhalb des Netzwerks empfangen und gesendet; benötigt `--flows`) und **Ausgelöste Warnungen**, dann **Geräte mit dem meisten
Datenverkehr** und **Sicherheitslage**. Meistgenutzte Geräte sind Summen seit der eigenen Verkehrs-Baseline jedes Geräts, kein Zeitraum (mit der Maus über
  einem Balken sehen Sie den eigenen Beginn dieses Geräts); das Gateway und dieser Überwachungsrechner werden automatisch ausgelassen, und **×** blendet
  ein Gerät für alle aus. Die Sicherheitslage ist immer 30 Tage.

Ein Zeitdiagramm ist ein Bedienelement: Zeigen Sie darauf, tippen Sie darauf oder erreichen Sie es mit **Tab** und wählen Sie eine Zeit mit **←**, **→**, **Pos1**
und **Ende**. Die Zeile unter dem Diagramm nennt diese Zeit, ihren Wert und was ein Klick öffnet. Ein Balken von **Neue Geräte** öffnet
Geräte, beschränkt auf die damals erstmals gesehenen Geräte, und ein Balken von **Ausgelöste Warnungen** öffnet die Seite Warnungen, beschränkt auf die damals
ausgelösten Warnungen (jeweils mit einem Chip, der das sagt; ein Mausklick öffnet sofort, ein Tipp zeigt zuerst die Zeile mit ihrem Link, **Eingabe**
öffnet per Tastatur). Die Balken dieser zwei Diagramme werden aus den Zeiten des ersten Sehens der Geräte und den eigenen Zeiten der Warnungen gezählt,
so wie die Listen beschränkt werden, sodass Balken und Liste dieselbe Zahl nennen. **Als Liste anzeigen** darunter listet jede
Zeit, die nicht leer ist. Ein vergangener Punkt von **Geräte online** und ein Balken von **Datenverkehr** öffnen nichts und sagen warum:
Für eine vergangene Zeit werden nur die Zahlen behalten, nicht welche Geräte online waren oder welches Gerät die Bytes gesendet hat (Meistgenutzte Geräte
zeigt die Geräte).

Die Teile der Trends werden gelesen, wenn sie in die Nähe des Bildschirms kommen, und erneut höchstens einmal pro Minute, solange sie darauf sind und
der Browser-Tab nicht verborgen ist (ein anderer Zeitraum oder Standort wird sofort gelesen); die KI-Zusammenfassung wird ebenfalls höchstens einmal pro
Minute gelesen. Die Zahlen und Braucht Aufmerksamkeit folgen der üblichen Aktualisierung der Konsole. Ein Teil, der nicht gelesen werden konnte, sagt das,
mit **Erneut versuchen**, und behält, was er zuvor zeigte: Er wird nie als leer oder ausgeschaltet dargestellt.

![Meistgenutzte Geräte](../../docs/img/top-talkers.png)

Die Zahlen und Listen werden aus dem Zustand gezeichnet, den die Konsole ohnehin hat; die Trends kosten erst eigene Anfragen, wenn Sie
zu ihnen scrollen. Jeder andere Reiter ist weiterhin einen Klick in der Seitenleiste entfernt.

## Tabellen: Spalten

Jede Tabelle mit vier oder mehr Spalten hat darüber einen Knopf **Spalten**. **Kreuzen Sie** die Spalten an, die Sie sehen wollen,
**verschieben** Sie sie mit den Pfeilen (oder indem Sie eine Überschrift auf eine andere ziehen) und **ändern Sie die Breite** einer Spalte, indem Sie den rechten Rand
ihrer Überschrift ziehen (beim Zeigen auf die Überschrift erscheint dort eine dünne Linie; Doppelklick auf den Rand passt die Spalte an ihren Inhalt an, oder verwenden Sie darauf die linke und rechte Pfeiltaste). **Spalten zurücksetzen** stellt alles wieder her.
Ihre Wahl wird **nur in diesem Browser** je Tabelle gespeichert: Sie ändert nicht, was andere sehen, und das Löschen der
Websitedaten des Browsers setzt sie zurück. Das Sortieren über eine Überschrift funktioniert wie bisher, und das Layout bleibt, während die Listen aktualisiert werden.

Eine Liste scrollt nie seitwärts (die Seite [Datenverkehr](traffic.md) ist die einzige, absichtliche Ausnahme): Passen die gewählten Spalten nicht in die Bildschirmbreite, werden die unwichtigsten
zuerst ausgelassen (bei Geräte: Betriebssystem-Vermutung, Typ, MAC, offene Ports, Standort, zuletzt gesehen, Hersteller und Risiko, dann IP), und eine
Zeile unter der Liste nennt sie; auf einem breiteren Bildschirm kommen sie zurück. Von Hand geänderte Spaltenbreiten bleiben, wie Sie sie gesetzt haben.

## Geräte

![Geräte](../../docs/img/devices.png)

Jedes gefundene Gerät. Spalten: Online-Punkt, Risikobewertung, IP, MAC, Hersteller, Name (mit Symbol), Typ, Standort,
vermutetes Betriebssystem, offene Ports, zuletzt gesehen. Klicken Sie auf eine Überschrift zum Sortieren; tippen Sie in das Filterfeld, um IPs, MACs,
Namen, Besitzer, Seriennummern, Tags und mehr zu durchsuchen. Ein Gerät mit mehr als einer Adresse zeigt die anderen in einer zweiten Zeile
unter seiner IP (auf Passlänge gekürzt; zeigen Sie darauf, um alle zu lesen).

* **Gruppieren nach** (Typ, Standort oder Besitzer) teilt die Liste in Abschnitte mit jeweils eigener Anzahl; ein Gerät ohne Eintrag
  in diesem Feld fällt in eine Gruppe „nicht gesetzt“ am Ende. Das Sortieren funktioniert weiterhin innerhalb jeder Gruppe.
* **Filter** kombiniert mehrere Bedingungen gleichzeitig (Typ **und** Standort **und** Hersteller **und** Besitzer **und** eine
  Teilzeichenfolge der Betriebssystem-Vermutung) — ein Abzeichen am Knopf zeigt, wie viele gesetzt sind; **Filter zurücksetzen** setzt sie zurück.
* **nur online** blendet stille Geräte aus; **Prüfung nötig** zeigt die [Prüfliste](asset-management.md#die-prüfliste). Beide sowie **Von keinem Werkzeug
  verwaltet** unten sitzen im Aufklappfeld **Filter**, sodass die Bedienzeile ab 1280 px Breite eine Zeile ist; das Abzeichen bei **Filter** zählt sie zusammen mit den anderen Bedingungen.
* **Von keinem Werkzeug verwaltet** beantwortet *Was ist in meinem Netzwerk, das nichts verwaltet?* aus dem, was DENIS schon weiß: die
  Geräte, die kein Verwaltungs-, Verzeichnis-, Scan- oder Endpoint-Werkzeug meldet und die kein von DENIS gelesener Switch oder Connector kennt. Es sagt
  *Nicht feststellbar*, wo ein Werkzeug nicht gefragt werden konnte, und nennt ein solches Gerät nie verwaltet oder nicht verwaltet
  ([Details](coverage.md#von-keinem-werkzeug-verwaltet)).

![Von keinem Werkzeug verwaltet](../../docs/img/not-managed.png)

* **Devices CSV** und **CSV importieren** sind Knöpfe nebeneinander; **+ Gerät hinzufügen** fügt eines von Hand hinzu.

Gruppierung und Filter gelten je Browser, wie die Tabellenspalten; sie schränken ein, was angezeigt, nicht was exportiert wird (**Devices
CSV** exportiert immer jedes Gerät).

**Geplante Geräte** (4.8.0). Ein bestelltes, aber noch nicht im Netzwerk befindliches Gerät ist ein *geplantes Gerät*, ein eigener Eintrag
getrennt vom Register. Die Ansicht Geplant hat einen eigenen Kopf (die Anzahl und rechts **+ Geplantes Gerät hinzufügen**, **CSV importieren …**, **CSV-Vorlage** und **CSV exportieren**); das erste Bedienelement der
Zeile darunter ist ein Umschalter aus zwei Knöpfen, **Im Netzwerk** und **Geplant**; die Ansicht Geplant listet sie nach Status oder nach erwartetem Datum, und die Gerätetabelle listet nie eines. Die Adressen sind `#assets`,
`#assets/planned`, `#assets/planned/arrivals` und `#assets/planned/import`. Details: [Asset-Management](asset-management.md#geplante-geräte).

Die **Risikobewertung** (0–100) wird auf der Geräteseite Faktor für Faktor erklärt: exponierte Dienste (Telnet, RDP …),
wie gut das Gerät identifiziert ist, und seine offenen Warnungen. Geräte, die Sie als *kritisch* einstufen, wiegen schwerer.

### Ein Gerät

![Das große Gerätefenster mit Demodaten: der Abschnitt Übersicht mit der Priorität, warum es eine der größten Gefährdungen ist, Befunden und Geräteinformationen; die anderen Abschnitte sind Warnungen und Vorfälle, Netzwerk, Datenverkehr und Verlauf](../../docs/img/device-detail.png)

Alles, was DENIS weiß: Ihre Daten (Besitzer, Seriennummer, Garantie …), was es *entdeckt* hat, und die **Belege
hinter jeder Vermutung** („Warum diese Vermutung“), IP-Verlauf, offene Ports, die gelernte **Verkehrs-Baseline** (übliche
Ziele, Ports, Volumen, aktive Stunden), seine Warnungen und der **Änderungsverlauf** Ihrer Bearbeitungen. Ein Gerät auf der
Liste Größte Gefährdungen der Übersicht bekommt außerdem in seiner Übersicht einen Abschnitt **Warum dies eine der größten Gefährdungen ist**, Zeile für Zeile.

Ein Klick auf ein Gerät öffnet es in einem **großen Fenster** mit fünf Abschnitten links (Übersicht, Warnungen und Vorfälle, Netzwerk, Datenverkehr, Verlauf; Beweise und Quellen sind zwei Karten am Ende der Übersicht, offen, bis Sie sie schließen; die Karten stehen in zwei Spalten ohne Lücken, Datenverkehr ist eine Spalte; Datenverkehr und Netzwerk werden von Hand gelesen, bis Sie ein Intervall für die automatische Aktualisierung wählen, dasselbe Menü wie auf der Seite Datenverkehr); Escape oder **×** schließt es, und **Zurück** und **Weiter** (Tasten **K** und **J**) bewegen sich durch die Liste, aus der es geöffnet wurde. Das Symbol am Anfang einer Zeile (oder Umschalt mit Klick) zeigt stattdessen eine schmalere **schnelle Seitenleiste** neben der Liste; erneutes Drücken schließt sie. Selten verwendete Aktionen (dasselbe Gerät wie …, aufteilen, Zusammenführung aufheben, Löschen) sind unter **Mehr**. Auf einem Telefon öffnet ein Tipp das Fenster im Vollbild. Details: [Ein Gerät öffnen](asset-management.md#ein-gerät-öffnen).

Der Abschnitt **Verlauf** ist eine Liste von allem, was DENIS über das Gerät weiß, neueste zuerst: seine Adressen, die Switch-Ports
und VLANs, in denen es gesehen wurde, erste Kontakte, Warnungen, Vorfälle und was an ihm getan wurde. Wählen Sie eine Gruppe oder einen Zeitraum zum Einschränken;
dafür wird nichts gespeichert, es wird aus dem gelesen, was DENIS schon führt ([Details](asset-management.md#der-abschnitt-verlauf)). Das
Suchfeld beantwortet auch *Wer hatte damals diese Adresse*: Tippen Sie `10.0.20.15 @ 2026-10-21 14:02`.

![Der Abschnitt Verlauf des großen Gerätefensters: Adressen, Kontakte, Warnungen, Vorfälle und Reaktionen des Geräts in zeitlicher Reihenfolge, mit Filtern über der Liste](../../docs/img/device-timeline.png)

### Ein Gerät bearbeiten

![Ein Gerät bearbeiten](../../docs/img/edit-asset.png)

Name, Symbol, Gerätetyp, Status, Kritikalität, Besitzer, Abteilung, Standort, Zone, Purdue-Ebene, Inventarnummer, Seriennummer,
Modell, Lieferant, Kauf- und Garantiedaten, Tags und Ihre eigenen Felder. **Benachrichtigungen stumm
bis** stoppt Chat-/E-Mail-Warnungen zu diesem einen Gerät bis zu einem Datum (für einen Prüfstand oder geplante Arbeiten); Warnungen erscheinen
weiter in der Konsole. Das Speichern markiert das Gerät als geprüft. Die Erkennung überschreibt nie, was Sie getippt haben.

Die Symbolzeile zeigt das aktuelle Symbol mit **Ändern …** direkt daneben; das öffnet ein Fenster mit allen über 120 Symbolen nach Art gruppiert und einem Suchfeld, und **automatisch** lässt DENIS nach dem Gerätetyp wählen. Die Wahl eines Symbols setzt den passenden Gerätetyp; der Gerätetyp ist eine Liste (erster Eintrag: *Automatisch (erkannt: …)*).

![Ein Symbol wählen](../../docs/img/icon-picker.png)

## Warnungen

![Die Seite Warnungen mit Demodaten: ihre eigene Seite im Menüpunkt Warnungen, mit den offenen Warnungen, ihrer Bewertung, Art, dem Gerät und was geschah, und einem Link zum Vorfall, zu dem eine Warnung gehört](../../docs/img/alerts.png)

**Warnungen** ist die Liste jedes Signals; die Zahl daneben im Menü sind die offenen Warnungen (nicht bestätigt, nicht
leise; auch alte, bis zu 1.000, danach sagt die Seite, dass es mehr gibt), in schlichter Farbe, weil eine Warnung
allein kein Ruf nach einem Menschen ist. Der Kopf der Seite sagt, wie viele offen sind und wie viele davon zu einem
Vorfall gehören, mit einem Link zu [Vorfälle](#vorfälle). Jede Warnung ist **eine Zeile aus zwei Zeilen** (54 px):
Schweregrad und Bewertung, der eine Satz (mit dem Chip *Vorfall #N*), dann Gerät, Art und Zeit und **Bestätigen**; die
Gründe hinter der Bewertung stehen im Warnungsdialog, nicht in der Zeile. *Kompakte Zeilen* (ein Schalter in der
Bedienzeile, je Person gespeichert) macht daraus eine Zeile von 36 px. Die Sortierung ist ein Menü in der Bedienzeile
(Prioritätsreihenfolge, neueste, höchste Bewertung, Art, Gerät, was geschah). Eine Zeile, die zu einem Vorfall gehört,
trägt einen Chip *Vorfall #N*, der ihn öffnet; **Nur Warnungen außerhalb von Vorfällen** blendet diese Zeilen aus.
Wartende Reaktionen und die Fragen von Autopilot erscheinen in Karten oben auf dieser Seite.

Dinge, die sich geändert haben, bewertet von 0 bis 100 (hoch ≥ 70, mittel ≥ 50, niedrig ≥ 30; unter der Mindestbewertung wird ein Ereignis nur
protokolliert). Klicken Sie auf eine Warnung für die ganze Geschichte:

![Eine Warnung](../../docs/img/alert-dialog.png)

der Name der Regel als Titel, der eine Satz, die Fakten (Gerät, Ziel, was gesehen wurde, wie oft vorher), drei Zeilen
Orientierung (*Wenn es echt ist*, *Normal, wenn*, *Nächster Schritt*) und geschlossene Abschnitte für *Untersuchen*, *Bewertung und Regeldetails*
und *Benachrichtigungen* ([das Layout](alerting.md#der-warnungsdialog)). **Bestätigen** Sie eine Warnung, wenn sie bearbeitet ist,
mit einer optionalen Begründung (behoben / Fehlalarm / erwartetes Verhalten); bestätigte Warnungen zählen nicht mehr
zur Risikobewertung eines Geräts. Kreuzen Sie mehrere Zeilen an, um sie gemeinsam zu bestätigen, oder **Alle bestätigen**. Dieselbe
Art von Warnung, die sich beim selben Gerät wiederholt, wird zu einer Zeile gefaltet („×12, wiederkehrend seit …“), die sich beim Klick aufklappt.
**Mehr → Diese Regel für dieses Gerät stummschalten…** (Administratoren; vor 4.6.0 *Nie wieder dafür alarmieren*) stoppt diese Regel
für dieses Gerät ohne Umweg über die Seite Regeln; spätere Warnungen werden für die gewählte Zeit nicht gespeichert.
**Das ist normal…** (editors und Administratoren) schließt die Warnung als erwartetes Verhalten und hält spätere Warnungen dieser Art
für die gewählte Zeit (standardmäßig 90 Tage) aus der Warnungsliste, für diese Regel bei diesem Gerät, für dieses Gerät und
Ziel oder für alles Gewöhnliche auf dem Gerät. Nichts wird gelöscht: Die leisen Warnungen werden weiterhin gespeichert und gezählt,
und ein Administrator entfernt die Ausnahme unter *Regeln → Unterdrückt durch „Das ist normal“*
([Details](detection-rules.md#das-ist-normal-und-wie-nützlich-jede-regel-ist)).

![Das ist normal](../../docs/img/this-is-normal.png)

Ist ein KI-Anbieter konfiguriert, erscheint im Dialog **KI um eine Einschätzung bitten** (vor 4.6.0 *Mit KI bewerten und
erklären*): Ein Klick liefert die eigene Risikoschätzung und Einordnung der KI, ihre Begründung und was sie zu prüfen vorschlägt, dazu —
bei Warnungen über eine Abweichung von der eigenen Baseline eines Geräts — eine Erklärung der Verhaltensänderung. Die Antwort ist ein geschlossenes Panel,
dessen Kopfzeile das Risiko in Worten nennt; sie verschiebt nie die Fakten. Die eigene Orientierung von DENIS sagt, was die Warnung bedeutet und was
passiert, wenn sie ignoriert wird, daher werden die KI-Fassungen dieser beiden nicht angezeigt. Der KI wird gesagt, welcher Art jede Adresse der
Warnung ist (dieses Gerät, privat und ob in einem überwachten Netz, oder öffentlich), sodass sie eine private Adresse nicht
extern nennt.
Editors können unter dieser Antwort weiter über die Warnung sprechen (*Eine Frage zu dieser Meldung stellen…*, bis zu sechs Fragen je Gespräch): Wählen Sie eine vorgeschlagene
Frage oder tippen Sie eine und fügen Sie **Was ich weiß** hinzu — eine Tatsache, die nur Sie haben, etwa „das Telefon hat sich direkt danach
ausgeschaltet“ —, die mit der Frage als unbestätigte Behauptung gesendet wird und nie die eigene Schwere oder Bewertung von DENIS ändert.
**Was an … gesendet wird** (mit dem Namen des Anbieters) zeigt den exakten Text, bevor er geht. Das Gespräch wird beim Schließen der Warnung nicht gespeichert;
haken Sie *Zusätzlich als Notiz an der Warnung speichern* an (oder verwenden Sie *Nur Notiz speichern*), um Ihre Notiz unter *Verlauf* abzulegen, wo
jeder sie liest, der die Warnung sehen darf. **In „DENIS fragen“ fortfahren** nimmt die Warnung in das Panel DENIS fragen mit.
**Warnungen-CSV** (ein Knopf neben *Bestätigte anzeigen*) exportiert die Liste. Ein Balken von **Ausgelöste Warnungen** in der Übersicht öffnet
die Seite Warnungen, beschränkt auf die in dieser Zeit ausgelösten Warnungen, bestätigte ebenfalls angezeigt, mit einem Chip **Ausgelöst {from} – {to}**
(**×** löscht ihn); die Adresse ist `#alerts/time/<since>-<until>` (Unix-Sekunden, das Ende nicht eingeschlossen), und eine Zeit,
die älter ist als die Warnungen, die die Konsole hält, wird vom Server gelesen.

Ein Warnungsdialog für eine Warnung, die zu einem Vorfall gehört, beginnt mit **Teil von Vorfall #N: Titel (Status).**
und einem Link **Vorfall öffnen**. **Diese N Warnungen in der Liste Warnungen anzeigen** in einem Vorfall (Adresse
`#alerts/incident/<id>`) beschränkt die Liste auf die Warnungen dieses Vorfalls, bestätigte ebenfalls angezeigt, mit
einem Chip **Vorfall #N** (**×** löscht ihn). Die Adressen `#alerts/<id>` und `#incidents/<id>` sind Kurzformen von
`#alert/<id>` und `#incident/<id>`; jede früher funktionierende Adresse funktioniert noch. Eine Warnung, die nicht in
der geladenen Liste ist, wird unter den neuesten 10.000 gesucht; wird sie dort nicht gefunden, sagt eine Meldung das
(4.10.1).

**Untersuchen**, ein einklappbarer Abschnitt im selben Dialog, zeigt die Warnung im Zusammenhang: die anderen Ereignisse des Geräts eine
Stunde davor und danach, was DENIS zwischen dem Gerät und der Gegenstelle der Warnung aufgezeichnet hat, welche anderen Geräte dieselbe
Gegenstelle kontaktiert haben und der Vorfall, zu dem sie gehört. Verkehr zwischen zweien Ihrer eigenen Geräte erscheint dort nur bei
eingeschaltetem Ost-West-Verkehr (Einstellungen → Erfassung → Netzwerkschnittstelle; standardmäßig aus). Jede Beziehungszeile sagt, wer die Verbindung
geöffnet hat (**Geöffnet von**: dieses Gerät, die Gegenseite oder unbekannt, bestätigt oder vermutet, mit Tooltip), und ihr
Pfeil folgt dem, oder zeigt in beide Richtungen, wenn es unbekannt ist. Siehe
[Beziehungen](concepts.md#beziehungen-und-der-abschnitt-untersuchen).

Eine Warnung über eine **Verbindung aus dem Internet** (`inbound_from_public`) hat im Dialog einen eigenen Abschnitt mit den
Belegen je Quelle: Adresse, Name, Land, Netz, Markierung aus Bedrohungsliste, Dienst und Port, Versuche und abgeschlossene
Handshakes, erstmals und zuletzt gesehen, Bytes in jede Richtung und die anderen erreichten Geräte. Administratoren können den Port von dort mit einem Klick als
erwartet markieren; das Quellnetz wird durch **Diesen Anbieter für dieses Gerät erlauben** abgedeckt. Siehe
[Erkennungsregeln](detection-rules.md#inbound_from_public-eine-öffentliche-adresse-hat-sich-nach-innen-verbunden-braucht---flows).

Jede in der Warnung erwähnte öffentliche IP-Adresse bekommt ihren eigenen Abschnitt **Netzwerkkontext**: die Adresse, ihr Land/ASN/ISP
(oder „private“/„loopback“ usw. für eine nicht öffentliche), Reverse-DNS-Hostname und — per Klick — ein volles Detail-Panel mit Koordinaten, Verbindungstyp und welche GeoIP-Datenbank geantwortet hat. Siehe
unten [IP-Anreicherung](#ip-anreicherung), woher diese Daten kommen und wie man sie konfiguriert. Derselbe Abschnitt
erscheint auf der Seite Ereignisse (identischer Dialog) und, für den Verlauf einer Adresse, im eigenen Panel eines Geräts.

## Vorfälle

![Die Seite Vorfälle mit einem geöffneten Vorfall: sein Zustand, der Zeitverlauf seiner Warnungen, die beteiligten Geräte und die Knöpfe zum Bestätigen oder Abschließen](../../docs/img/incidents.png)

**Vorfälle** ist eine eigene Seite im Menü, direkt nach Warnungen (die rote Zahl daran zählt die offenen Vorfälle, die einen
Menschen brauchen: *Jetzt handeln* oder *Heute untersuchen*). Zusammengehörige Warnungen werden zu einem Vorfall mit eigener Priorität gruppiert (*Jetzt handeln* /
*Heute untersuchen* / *Prüfen* / *Kann warten*), sodass ein Gerät, das mehrere Stufen von Problemen durchläuft, eine Zeile zum Bearbeiten ist
statt mehrerer, die über die Seite [Warnungen](#warnungen) verstreut sind. Die Zeile oben sagt, wie viele offen sind und wie sie
eingestuft sind; die Knöpfe darunter (*Offen*, *Bestätigt*, *Behoben*, *Alle*, jeweils mit Anzahl, auf dem Telefon eine Liste) wählen, welche
aufgelistet werden. Eine Warnung, die für sich bleibt, bleibt einfach unter Warnungen — Vorfälle verbergen oder ersetzen dort nie etwas. Eine
Reaktion, die auf Ihre Freigabe wartet, bleibt auf der Seite Warnungen; solange eine wartet, sagt eine Zeile unter Vorfälle das und verlinkt
darauf. Klicken Sie auf einen Vorfall für seinen Zeitverlauf, die beteiligten Geräte, die Befunde zu diesen Geräten und, mit konfiguriertem KI-Anbieter,
**Folgen mit KI bewerten**; unter dem Zeitverlauf öffnet **Diese N Warnungen in der Liste Warnungen anzeigen** die Warnungen,
beschränkt auf diesen Vorfall (`#alerts/incident/<id>`). Ein Vorfall wird in drei Schritten bearbeitet (*Offen*, *Bestätigt*,
*Behoben*), jeder mit wer und wann festgehalten; **Abschließen…** braucht eine Begründung, und nichts, was Sie an einem Vorfall tun, schließt je
einen Befund. Alle Details, einschließlich dessen, was die Gruppierung auslöst und wie Vorfälle Ihre Benachrichtigungskanäle erreichen, unter
[Vorfälle](incidents.md).

## Befunde

![Befunde](../../docs/img/findings.png)

Die Seite öffnet mit den Befunden (den ersten 30, dann **30 weitere zeigen**), dann **Arbeitsposten**, dann den akzeptierten Risiken. Die Zeit, nach der DENIS eine
Behebung im Verhalten bestätigt, ist ein Link im Kopf der *Arbeitsposten* (Administratoren), keine Einstellung auf der Seite.

Jeder Befund ist eine Zeile: sein Schweregrad, sein Titel mit der Zahl der Geräte und dem Datum, an dem er erstmals gesehen wurde, eine Zeile Beleg und die Knöpfe **Erneut prüfen** und
**Dieses Risiko akzeptieren …**. **Details** öffnet, warum es wichtig ist, was zu tun ist, die Belege für jedes Gerät, die Geräte-Chips und die Vorfälle, die sie betrafen.

Stehende Schwächen und Ordnungsprobleme, die bleiben, bis Sie die Ursache beheben: Telnet oder RDP offen, ein als
*verloren* markiertes Gerät noch im Netzwerk, kritische Geräte ohne Besitzer, Geräte, die niemand geprüft hat, ablaufende
Garantien. Geräte mit demselben Problem werden gruppiert, jedes mit warum es wichtig ist und was zu tun ist
([Liste](detection-rules.md#befunde-bestehende-probleme-mit-behebung)).

Befunde zu Softwareversionen (Support beendet, ein bekanntermaßen ausgenutzter Bereich) listen je Gerät das Produkt, die aus dessen Banner
gelesene Version und was das bedeutet ([Details](detection-rules.md#softwareversionen-supportende-und-bekannte-exploits)).

Jeder Befund hat zwei Knöpfe. **Erneut prüfen** (Editoren und Administratoren) schaut noch einmal: DENIS scannt die
Geräte sofort und sagt Ihnen, Gerät für
Gerät, ob das Problem weg ist. **Dieses Risiko akzeptieren …** (Administratoren) hält die Entscheidung fest, damit zu
leben, mit einer
Begründung und meist einem Enddatum; das Gerät verlässt den Befund und erscheint unten unter **akzeptierte Risiken**, mit wer
es warum akzeptiert hat ([Details](detection-rules.md#eine-behebung-prüfen-und-ein-risiko-akzeptieren)).

![Akzeptierte Risiken](../../docs/img/accepted-risks.png)

**Reihenfolge der Arbeit** (4.11.0), die zweite Ansicht der Seite, ordnet das Offene in vier Spuren: *Zuerst beheben*,
*Prüfen*, *Planen* und *Behebung bestätigen*. Jede Zeile sagt, warum sie steht, wo sie steht, und Geräte, die eine
einzige Änderung beheben würde, stehen in einer Zeile ([wie die Spuren entschieden
werden](concepts.md#reihenfolge-der-arbeit)). **Abdeckung** und **Sicherheitslage** sind in [Kontrollabdeckung und
Verlauf der Sicherheitslage](coverage.md) beschrieben.

## Regeln

![Regeln](../../docs/img/rules.png)

Jede Erkennung mit dem, was sie tut, was sie braucht, ob sie an ist, ihrem Gewicht (`0` = aus, `2` = doppelt so laut),
ihren Schwellenwerten und einer eigenen Mindestbewertung, dazu **Ausnahmen** (Geräte, Gerätetypen, Tags oder Netze, bei denen eine Regel
still bleibt), Ihre eigenen **IT-Regeln** (welche Geräte mit welchen Adressen und Ports sprechen dürfen) und Ihre eigenen
**OT-Regeln**. Die Seite zeigt IT und dann OT; in jedem kommen Ihre eigenen Regeln zuerst, und die eingebauten folgen in
thematischen Gruppen, geschlossen, sofern sie nicht in den letzten 7 Tagen gewarnt haben. Eine Leiste oben sucht (`/`), filtert und hat ein
Menü **+ Neue Regel**; der Schalter einer Regel speichert sofort, Leiser / Normal / Lauter und die Schwellenwerte laufen über eine Speicherleiste.
**+ Neue IT-Regel** und **+ Neue OT-Regel** öffnen einen Dialog, der sich wie ein Satz liest, mit Vorlagen, einer Vorschau dessen, was die Regel getan hätte, und einem Rückgängig
nach dem Speichern ([Details](detection-rules.md#ihre-eigenen-regeln-it-regeln-und-ot-regeln)). Jeder darf die Seite lesen;
Administratoren ändern sie. Änderungen gelten
innerhalb von Sekunden, überstehen Neustarts und werden ins Audit-Protokoll geschrieben ([Details](detection-rules.md)). Administratoren
finden hier außerdem **Lernmodus fortsetzen** und **Alle gelernten Baseline-Daten vergessen** und können die Regel-Einstellungen als Datei exportieren und anderswo importieren.

Zwei weitere Abschnitte sitzen über der Liste. **Unterdrückt durch „Das ist normal“** listet, was der Knopf oben ruhig gehalten hat, mit der Möglichkeit,
jede Ausnahme zurückzunehmen. **Wie nützlich ist jede Regel** zählt je Regel, wie viele Warnungen sie ausgelöst hat und was aus ihnen wurde
(bearbeitet, als normal markiert, automatisch geschlossen, darauf reagiert, nach einer Woche noch offen), für 30 oder 90 Tage, mit CSV; es
zählt nur, nichts verlässt das System, und eine Regel, auf deren Warnungen selten reagiert wird, bekommt den Vorschlag, sie zu beruhigen
([Details](detection-rules.md#das-ist-normal-und-wie-nützlich-jede-regel-ist)). Der Kasten **Leistungsschutz** oben sagt,
was DENIS tut, wenn eine Regel die Erkennung verspätet: diese Regel pausieren und es sagen (Standard für Ihre eigenen IT-Regeln und die
neueren eingebauten) oder weiterlaufen lassen; bei industriellen Regeln wird nur gewarnt, sofern Sie nicht anders wählen
([Details](detection-rules.md#wenn-die-erkennung-überlastet-ist)).

![Wie nützlich ist jede Regel](../../docs/img/rule-outcomes.png)

Die Seite hat eine zweite Ansicht, **Ausnahmen, akzeptierte Risiken & Baseline** (ein Untereintrag im Menü): jede Stelle, an der
einer Regel oder einem Befund gesagt wurde, still zu bleiben, und jedes gelernte Baseline-Ziel, nach Gerät gruppiert in
einer durchsuchbaren Liste. Etwas hier zu entfernen wirkt genau wie das Entfernen dort, wo es hinzugefügt wurde.

## Compliance

![Compliance](../../docs/img/compliance.png)

Wie vollständig Ihr Register ist (geprüft, typisiert, zugeordnet, eingestuft, Purdue-Ebenen) und wie die Fähigkeiten von DENIS zu den
Kontrollen von **CIS Controls v8**, **NIST CSF 2.0**, **IEC 62443-3-3**, **NIST SP 800-82** (über seine NIST-SP-800-53-Kontrollen), **ISO/IEC 27001:2022 Annex A**, **NIS2 Article 21**, **DORA**, **PCI DSS v4.0**, der
**HIPAA Security Rule**, **SOC 2** (Trust Services Criteria) und **CMMC 2.0** (über NIST SP 800-171) passen: was
vorhanden, teilweise oder noch nicht ist, und warum. Es ist ein Nachweis für Ihre eigene Bewertung, keine Zertifizierung. Drucken Sie die Seite,
um sie aufzubewahren. Seit 4.5 zählen die Überwachungskontrollen nur dann als vorhanden, während der Detektor tatsächlich läuft (wenn er
seine reguläre Prüfung zuletzt nicht durchgeführt hat, sagen sie *teilweise*, mit dem Grund). Eine Kontrolle ohne Beleg zur Beurteilung
sagt **nicht bewertet** mit dem Grund, nie *umgesetzt*: auf einer Konsole, die noch kein Gerät gesehen hat (keine laufende Erfassung
und kein Standort, der Daten geliefert hat), jede Kontrolle, die darauf beruht, was gesehen wird, und die Segmentierung, wenn es kein industrielles
Gerät und keine Zone oder Richtlinie zu beurteilen gibt (vor 4.5 sagte sie *umgesetzt*). Die Kontrollen, die auf Einstellungen beruhen (das Audit-Protokoll, der zweite Anmeldeschritt, die Warnungszustellung), behalten ihren Status. Eine Kennzahl ohne etwas zu zählen zeigt *n/a* statt
100 %. Die Gruppenüberschriften zählen *umgesetzt* unter den bewerteten Kontrollen und nennen die nicht bewerteten gesondert. Derselbe
Status steht in der API (`not_applicable` und `not_applicable: true` bei einer Kennzahl) und in gespeicherten Berichten.

## Netzwerk

*Netzwerk* ist eine Gruppe im linken Menü mit neun Seiten: **Karte**, **Ausstattung**, **Adressen**,
**Dienstprüfungen**, **Anmeldungen**, **Protokollmeldungen**, **Konfigurationsänderungen**, **Reaktion** und
**Netzwerkeinrichtung** ([Dienstprüfungen](service-checks.md), [RADIUS-Accounting](radius-accounting.md) und
[Konfigurationsänderungen](config-changes.md) beschreiben drei davon).

**Karte** zeichnet Ihre Ausstattung (Switches, Firewalls, Router, Access Points, Controller) mit den Kabeln dazwischen, die Internetseite
oben, und die Geräte unter jedem Switch-Port oder Access Point; ab 40 Geräten an einem Standort werden sie zu einem Kasten gruppiert, den Sie öffnen können.
Verschieben und zoomen Sie mit der Maus, einer Trackpad-Zweifingergeste oder den Knöpfen +/-; **Einpassen** zeigt alles; ziehen Sie einen Kasten, um ihn zu platzieren; **Auf der Karte ausblenden**
entfernt Störendes (nichts wird gelöscht); Suche, Filter und eine Minikarte halten einen großen Standort benutzbar; **Vollbild** gibt der Karte das ganze
Fenster. Klicken Sie auf einen Kasten für seine Details, Ports und die Aktionen, die Sie daran ausführen dürfen. Jedes Kabel sagt, woher DENIS es kennt: bestätigt (die
Ausstattung kündigt es über LLDP oder CDP an), eine beste Vermutung aus den Weiterleitungstabellen oder von Hand gesetzt ([Details](switches.md)).
Administratoren speichern das Layout für alle (es speichert sich von selbst); alle anderen können die Karte für die eigene Ansicht umordnen.
Eine Suche zeigt ein Gerät aus einer geschlossenen Gruppe oder an einem ausgeblendeten Kasten nur vorübergehend: Das gespeicherte Layout bleibt gleich.
Das Bild zeigt ein erzeugtes Beispielnetz mit seinen Gruppen: Der Kasten *18 Wi-Fi clients* ist ausgewählt, unter dem Access
Point, an dem sie sind, und das Seitenpanel listet sie auf.

![Die Netzwerkkarte, mit einer Gruppe von WLAN-Clients unter ihrem Access Point](../../docs/img/network-map.png)

Mit der Tastatur springen Sie per Tab zu einem Kasten und drücken Eingabe, um ihn auszuwählen, dann bewegen ihn die Pfeiltasten um 10 px (Umschalt: 50). Auf einem Touchscreen verschiebt ein Finger (oder zieht einen Kasten), zwei Finger zoomen. Sind mehr als 1.500 Geräte gleichzeitig geöffnet, werden die Geräte auf einer Zeichenfläche unter der Karte gezeichnet, damit sie schnell bleibt; sie lassen sich weiterhin anklicken, ziehen und mit den Pfeiltasten bewegen, aber ein so gezeichnetes Gerät hat keinen Tooltip und ist nicht in der Tab-Reihenfolge der Tastatur (verwenden Sie das Suchfeld).

**Ausstattung** ist eine Tabelle: jeder Switch, den DENIS liest, und jede Firewall, jeder Controller oder jede Cloud-Plattform, über die es handelt, mit Zustand
in Worten, wann zuletzt gelesen und was DENIS damit tun kann. Öffnen Sie eine Zeile für die Ports als Raster; eine Controller-Zeile (UniFi, Meraki)
klappt in die von ihr verwalteten Access Points und Switches auf, nur lesend, mit der Zahl der Clients an jedem. Die Markierung *Experimentell* kennzeichnet ein
Produkt, über das DENIS ohne die Lab-Einstellungen noch nicht handeln kann ([was verifiziert
wurde](nac/validation.md)). Ein Administrator der gesamten Installation kann dort die Konfigurationsdateien eines
Geräts verschlüsselt aufbewahren (**Konfigurationsdateien…**, 4.11.0; [Einzelheiten](config-files.md)).

![Ausstattung](../../docs/img/equipment.png)

**Adressen** listet Ihre überwachten Netze mit der Zahl ihrer Adressen, mit denen in den letzten 7, 30, 90 oder 365 Tagen ein Gerät gesehen wurde, wie
viele ohne Eintrag sind und wo DENIS es nicht sagen kann; *Adressen anzeigen* öffnet die Liste eines Netzes
([was „ohne Eintrag“ bedeutet](asset-management.md#adressen-ihrer-netze)).

![Eine geöffnete Controller-Zeile: der Access Point, den er verwaltet, und wie viele Clients er trägt](../../docs/img/network-equipment.png)

**+ Gerät hinzufügen…** beginnt mit dem Produkt: DENIS fragt dann nur nach dem, was dieses Produkt braucht, testet die Verbindung und sagt,
was es damit tun kann (die Kabel lesen, Geräte Ports zuordnen, blockieren, unter Quarantäne stellen, Sitzungen beenden). Tippen Sie einen Hersteller oder ein Produkt in
das Suchfeld oder wählen Sie eine Karte; ein Gateway, das DENIS schon gesehen hat, wird oben vorgeschlagen. *Any switch with SNMP* liest jeden verwalteten
Switch mit den Standardtabellen; seine Port-Aktionen sind Experimentell. *Ich weiß es nicht* fragt eine Adresse, was sie ist (SNMP, ihre Web-Seite, LLDP); auf einer nur passiv gestarteten Konsole sagt sie vorher, dass die Abfrage diese Adresse trotzdem kontaktiert (eine ausdrückliche,
im Audit erfasste Aktion, nicht abgelehnt).

![Ausstattung hinzufügen: das Produkt wählen](../../docs/img/network-add-equipment.png)

**Netzwerkeinrichtung** ist die geführte Einrichtung in sieben Schritten: *Entdecken* (was DENIS schon passiv gefunden hat), *Gateway bestätigen*, *Ausstattung hinzufügen*,
*Dasselbe Gerät?* (Schnittstellen einer Maschine), *Kabel, bei denen DENIS unsicher ist*, *Schreib-Zugangsdaten* und *Probelauf*. Jeder Schritt kann
später erneut betreten werden. Ein Connector, dessen Test ihn nicht wirklich ausprobieren konnte (*Vor einer echten Aktion nicht testbar*), lässt *Schreib-Zugangsdaten* auf Sie warten: DENIS kann noch nicht darüber handeln. Nichts wird in die Ausstattung geschrieben, bevor Sie einen eigenen Knopf drücken, und der Probelauf fragt nur, was möglich ist.

![Einrichtung in sieben Schritten](../../docs/img/network-setup.png)

**Reaktion** beginnt mit einer Leiste: ob die Durchsetzung an ist, das stündliche Limit, was Ihr Konto darf und ob experimentelle Aktionen
erlaubt sind. Darunter stehen jede geltende Reaktion (*Derzeit von DENIS blockiert*, mit **Aufheben …**, **Verlängern** und **Details**), die
auf Ihre Freigabe wartenden Reaktionen und die Nicht-anfassen-Geräte ([Durchsetzung](enforcement.md)). Das Bild verwendet Ersatzdaten, weil eine Demonstrationskonsole die Durchsetzung nie einschaltet.

![Netzwerk → Reaktion: die Leiste, die geltenden Reaktionen und die Nicht-anfassen-Geräte](../../docs/img/network-response.png)

## Zonen

Wie Ihr Netzwerk aufgeteilt sein soll und ob der Verkehr sich daran hält ([Zonen und Richtlinien](segmentation.md)). Jeder
mit Konsolenzugriff darf hinsehen; Administratoren erstellen und bearbeiten. Drei Ansichten:

* **Matrix** (Standard) — jedes Zonenpaar mit dem, was im gewählten Fenster zwischen ihnen lief (letzter Tag, 7 Tage oder
  30 Tage): ein Verstoß, ungeprüfter Verkehr, erlaubt oder nichts gesehen. Klicken Sie auf eine Zelle für das, was dahinter steckt, und, als
  Administrator, um dieses Paar zu erlauben oder zu verbieten.
* **Zonen** — die benannten Gerätegruppen mit Vertrauensstufe, Standardwerten für eingehend und ausgehend und wie viele Geräte
  jede enthält; *Zone hinzufügen…* (Administratoren).
* **Richtlinien** — die Zonenrichtlinien und Erlaubnislisten sowie Ihre IT- und OT-Regeln, die eine Zone verwenden, jeweils mit Verlauf.

Nichts hier blockiert etwas von selbst. Eine Richtlinie kann das Blockieren nur speisen, wenn ein Administrator sie zusätzlich für die
automatische Durchsetzung markiert, die experimentell und standardmäßig aus ist ([Durchsetzung, Automatisierung](enforcement.md#automatisierung)).

## OT

![OT](../../docs/img/ot.png)

Für Industrienetze ([OT-Leitfaden](ot-guide.md)): Industriegeräte mit Purdue-Ebene, Zone und den
Protokollen, die sie sprechen (S = beantwortet Anfragen, C = sendet sie), die **Kommunikationsmatrix** (wer mit wem über
Modbus, S7, EtherNet/IP, DNP3, BACnet, OPC UA, IEC 104 spricht, mit Zahlen von Lese-, Schreib- und Steuerbefehlen) und
die Funktionen, die jeder Pfad verwendet (**Gesehene Befehle**: Klick auf einen, um benachrichtigt zu werden, wann immer er gesendet wird) sowie die offenen OT-Warnungen.
Filtern Sie auf *writes / control commands only*, um zu sehen, wer einen Prozess ändern kann.
Unter der Matrix importiert *Engineering-Datei (IEC 61850 SCL)* die SCL-Datei einer Station (Administratoren) und zeigt, welche beobachteten
Publisher und Server darin sind und welche projektierten IEDs nicht gesehen wurden ([OT-Leitfaden](ot-guide.md#scl-import-engineering-datei-nach-iec-61850)).

## Software

Jedes Produkt und jede Version, die DENIS aus einem Dienst-Banner gelesen hat (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), nach
Software statt nach Gerät gruppiert, mit einem Status je Zeile: bekanntermaßen ausgenutzt, Support-Ende, Support-Ende bald oder
kein bekanntes Problem — dieselben Daten, die die Seite Befunde prüft, über die ganze Flotte gesehen. Klicken Sie auf eine Geräteanzahl, um zu sehen, welche
Geräte diese Version ausführen.

## KI-Dienste

Eine Seite der Gruppe *Governance*, direkt nach *Software* (4.8.0; die Adressen sind `#ai-services` und
`#ai-services/<service id>`, die einen Dienst aufgeklappt öffnet). Jeder Leser darf sie öffnen. Sie beantwortet *Welche KI-Dienste nutzen
die Geräte in meinem Netzwerk, und was habe ich zu jedem entschieden?* Es ist keine Label-Funktion: Es ist eine Aufzeichnung per Opt-in, wie
Passive DNS, und trägt keine Markierung *Experimentell*.

* **Eine Zeile je KI-Dienst**, der im gewählten Zeitraum (7 oder 30 Tage) genutzt wurde: der Dienst mit Anbieter und Art und
  ob die Zeile der Liste *dokumentiert* oder eine *beste Vermutung* ist, **Ihre Entscheidung**, die Zahl der Geräte, Benutzer, Standorte, erstmals
  und zuletzt gesehen, die Tage der Nutzung (ein Streifen aus Tagen mit seinem Satz) und die gesendeten und empfangenen Bytes. Bytes sind
  mit **≈** markiert: Sie werden über die von einem Gerät nachgeschlagene Adresse gezählt, sind also eine beste Vermutung, und die Seite sagt *nicht gezählt*,
  solange das Verfolgen von Verbindungen aus ist. Klicken Sie auf einen Dienstnamen, um die Geräte aufzuklappen, die ihn genutzt haben, mit Standort, Abteilung,
  Typ, Tagen, Bytes und wie DENIS sie sah (DNS-Antwort oder TLS-Servername), und einem Link, der das Gerätefenster öffnet.
* **Ihre Entscheidung** ist *Erlaubt*, *Nicht erlaubt* oder *Nicht geprüft*, jede mit Zeichen, Wort und Rahmenform, nie nur
  Farbe. Ein Administrator der gesamten Installation ändert sie in der Zeile (sie speichert sofort, ein Hinweis bietet **Rückgängig**; mit
  gewähltem Standort ändert sie die eigene Entscheidung dieses Standorts, und *Wie überall* entfernt sie); alle anderen sehen sie. Eine Entscheidung
  ändert Warnungen, nicht den Verkehr: Nichts wird blockiert. Die Seite funktioniert für die Entscheidungen auch, wenn die Übersicht aus ist.
* **Filter**: Suche (Dienst oder Anbieter), der Zeitraum, Standort, Abteilung, Gerätetyp und die Entscheidung.
  **CSV exportieren** ergibt eine Zeile je Gerät, Dienst und Tag ([API](api.md)).
* **Gemeinsam genutzte Namen (können KI enthalten)** und **Auf der Liste, in diesem Zeitraum nicht gesehen** sind eingeklappte Listen unter der Tabelle. Die ersten
  sind Namen, die Microsoft 365 oder Google mit anderen Diensten teilen: aufgeführt, nie gezählt.
* **Benutzernamen** werden nur einer Person gezeigt, der die Identitätseinstellung das erlaubt (*Netzwerk → Anmeldungen → Einrichtung*); ein API-Token und ein
  MSP-Techniker sehen sie nie, und kein Bericht enthält einen.
* **Was sie nicht sehen kann**, in jedem Zustand der Seite: DENIS sieht, dass ein Gerät mit einem KI-Dienst gesprochen hat, nie, was gesagt wurde;
  ein Gerät, das die nachgeschlagenen Namen verbirgt (DNS over HTTPS, Encrypted Client Hello, ein VPN), fehlt, es ist nicht null; der KI-Teil
  einer Suite und ein Assistent in einer App erzeugen keinen eigenen Verkehr; die Liste ist kurz und belegt, nicht vollständig.

Im **Gerätefenster** trägt die Übersicht, solange die Übersicht an ist, die Zeile **KI-Dienste** (bis zu drei, zum Beispiel „ChatGPT
(daily), Anthropic API (3 days)“, jeder ein Link zu seiner Zeile hier, dann „and 2 more“), und Datenverkehr trägt die Karte **KI-Dienste**: je
Dienst Ihre Entscheidung, die Tage, die Tagesstunden in Worten (mit einem Streifen daneben, nie nur Farbe), die Bytes mit **≈**
(beste Vermutung), wie DENIS es sah, und ein Link zur offenen Warnung, wenn an einem Tag 20 MB oder mehr gesendet wurden. Ist sie aus, sagt die Übersicht
„nicht aufgezeichnet (die KI-Nutzungsübersicht ist aus)“ mit einem Link zu *Einstellungen → Daten*, und Datenverkehr zeigt nichts. Ein Gerät, das als
KI-Server antwortete (zum Beispiel Ollama), hat außerdem in der Übersicht die Karte **KI-Server auf diesem Gerät**: der Dienst, **✓ durch seine
Antwort bestätigt** oder **≈ (Port-Schätzung)** und, wenn das Internet ihn erreicht hat, der Befund aus der offenen Warnung mit einem Link zur Warnung (DENIS
ändert den Server nicht). Ein bestätigter ist auch ein [Befund](detection-rules.md#ki-server-als-befunde) (4.11.0).
Die **Übersicht** hat eine Karte **KI in Ihrem Netzwerk** (dritte Karte der letzten Reihe) nur solange die Übersicht
an ist: wie viele Geräte diese Woche wie viele KI-Dienste genutzt haben, und je Dienst **Das ist in Ordnung** (Administratoren; Erlaubt für das ganze
Netzwerk, mit **Rückgängig**), *Sie haben gesagt, das ist in Ordnung*, *Sie haben Nein gesagt* oder *Noch nicht entschieden*, und **Anzeigen für** die Geräte einer Person.

Der Schalter und die Aufbewahrungszeit der Zeilen sind unter *Einstellungen → Daten → KI-Nutzungsübersicht* (`#settings/data/ai-use`), standardmäßig
aus, mit einem Dialog, der klar sagt, dass dies eine Aufzeichnung ist, wer was genutzt hat, und in einem Unternehmen eine Überwachung der Mitarbeitenden.
Noch nichts über KI-Verkehr ist in einem echten Netzwerk verifiziert. Mehr: [KI-Sichtbarkeit](ai-visibility.md#die-ki-nutzungsübersicht).

## Datenverkehr

Eine Liste dessen, womit alle Geräte gesprochen haben, neueste zuerst (Gruppe *Aufzeichnungen*, vor *Ereignisse*): eine Verbindungsbeziehung je
Gerät, entfernter Adresse, Transport und Dienstport und die von Geräten nachgeschlagenen Namen. Filtern Sie nach Adresse, Bereich, Port,
Transport, Richtung oder Name; **Aktualisieren** oder **Automatisch aktualisieren**; wählen und ordnen Sie die Spalten, und ziehen Sie den Rand einer Überschrift, um die
Breite einer Spalte zu ändern (Doppelklick passt sie an ihren Inhalt an; dies ist die eine Liste, die seitwärts scrollt, wenn ihre Spalten breiter als das Fenster sind). Klicken Sie auf eine Zeile
(oder drücken Sie Eingabe darauf) für einen Dialog mit jedem Feld des Datensatzes, auch denen ausgeblendeter Spalten, jedes mit einem Knopf Kopieren. Eine Zeile ist eine Beziehung, nicht
eine Verbindung. Details und Grenzen: [Datenverkehr](traffic.md).

## Ereignisse

Jedes Ereignis, auch die niedrig bewerteten, die nie zu Warnungen wurden. Nützlich, wenn Sie sich fragen: *„Hat es das
bemerkt?“* Klicken Sie auf eine Zeile für die ganze Geschichte.

## Zustand

![Zustand](../../docs/img/health.png)

Die Seite **Zustand** (in der Gruppe *Verwalten*) beantwortet „Ist DENIS selbst in guter Verfassung?“. Probleme kommen zuerst, in einfachen Worten: die
Erfassung läuft nicht, Pakete werden verworfen (DENIS zu langsam für den Verkehr, oder ein Mirror-Port führt mehr, als
eine Maschine verarbeiten kann), ein Netzwerkdurchlauf ist verspätet, die Festplatte mit der Datenbank ist fast voll oder es gibt keine
aktuelle Sicherung, und auch die leiseren, bei denen DENIS arbeitet, aber Daten fehlen: der Paket-Parser ist bei einem Paket abgestürzt,
die Uhr eines entfernten Agenten geht so falsch, dass seine Datensätze verworfen werden, ein Switch konnte nur teilweise gelesen werden, Warnungsbenachrichtigungen
wurden verworfen ([Betrieb](operations.md#warnungen-der-zustandsseite-die-auf-daten-zeigen-die-sie-nicht-sehen-können)). Das Menü zeigt, wie viele Probleme es gibt. Darunter: Version und Laufzeit, Datenbankgröße (und wie viel
davon frei ist), freier Speicherplatz, verworfene Pakete, der letzte Durchlauf und wie viele Zeilen jede Tabelle hält (was man sich ansieht,
wenn die Datenbank größer als erwartet ist). **Überwachung von Internetverbindungen** zählt die Pakete, die die Erfassung übersprungen hat, wenn ein
Schub von Internet-Scans seine Grenzen je Fenster erreicht hat (normalerweise null).

**Was DENIS nicht sehen kann** ist ein Abschnitt dieser Seite (standardmäßig offen): je Erfassungsschnittstelle, was ankam und was unterwegs verloren ging oder
nicht gelesen werden konnte, die Netze und VLANs, die DENIS beobachten sollte, gegenüber den tatsächlich gesehenen, und je Problem ein einfacher Satz
Rat. Jede Zeile sagt, ob es *gemessen*, *geschätzt* oder *nicht messbar* war; die Seite behauptet nie,
alles zu sehen ([Details](visibility.md)). Die Zahlen im Bild sind für das Beispiel erfunden. **Erkennungsregeln** weiter unten zeigt,
was jede Erkennung kostet und welche Regeln wegen zu großer Langsamkeit pausiert wurden ([Details](operations.md#was-jede-erkennungsregel-kostet)).

![Was DENIS nicht sehen kann](../../docs/img/visibility.png)

Der Abschnitt **Übersicht** eines Geräts hat einen Schalter, **Bei jeder Verbindung aus dem Internet melden**, für ein Gerät, das nie von außen
erreichbar sein darf; und **Letzte Verbindungen** (Datenverkehr) zeigt je Adresse und Dienst, wer den Verkehr eröffnet hat
(**Geöffnet von**) und was die Verbindung war, auf einer von drei Sicherheitsstufen: durch Inhalt bestätigt, Port-Vermutung oder
nicht entschieden ([Details](connection-protocols.md)).

**Dieser Computer** (4.8.0, ein Abschnitt dieser Seite): die Zahlen der Maschine, auf der DENIS läuft (Prozessornutzung, Arbeitsspeicher, Swap, Festplatten,
Netzwerkschnittstellen und die Uhr), aus dem Betriebssystem gelesen, mit einem Link zu *Einstellungen → System*, wo der Computer und
seine Pflege sind. **Optionale Aufzeichnung** listet die standardmäßig ausgeschalteten Aufzeichnungen, je eine Zeile mit Zustand und einer Zahl
(Ost-West-Verkehr, Passive DNS, die Überwachung von Internetverbindungen, die mitgelieferten Listen und die KI-Nutzungsübersicht, mit einem Link zur
Einstellung).

Die Backups selbst (das tägliche, *Jetzt sichern*, die Liste zum Herunterladen oder Löschen) stehen unter
*Einstellungen → Daten → Backups* ([Betrieb](operations.md#backup-und-wiederherstellung)); diese Seite zeigt, wie
viele es gibt und wie alt das neueste ist.

## Standorte

![Standorte](../../docs/img/sites.png)

Der lokale Collector und jeder entfernte **Agent**, der an diesen Master berichtet (nur ausgehende Verbindungen). Ein
Administrator stellt hier je Agent ein **Token** aus und widerruft es und kann **einen Standort löschen** samt jedem
Gerät, das er gemeldet hat (die Standort-ID muss zur Bestätigung erneut eingetippt werden; seit 4.5 wird dabei das Agenten-Token des Standorts widerrufen, sodass der
laufende Agent den Standort bei seiner nächsten Meldung nicht zurückbringt, sofern nicht *Agenten-Token behalten* angehakt ist). Jeder Agent zeigt
seine Version, **veraltet**, wenn er älter als der Master ist, das Ergebnis seiner letzten Aktualisierung, wie seine
letzte Meldung verschlüsselt war (4.11.0), und, für einen Administrator,
einen Knopf **Aktualisierung** (und **Alle veralteten aktualisieren** über der Tabelle); wie Agenten aktualisiert werden, wird unter *Einstellungen →
System → Aktualisierungen für entfernte Agenten* festgelegt ([Aktualisierungen](updates.md#entfernte-agenten-aktualisieren)). Siehe
[Bereitstellung](deployment.md#mehrere-standorte-agenten).

## Alarmierung (Administratoren)

*Einstellungen → Benachrichtigungen.*

![Alarmierung](../../docs/img/alerting.png)

Wohin Warnungen außerhalb der Konsole gehen: Slack, Microsoft Teams, Discord, PagerDuty, Pushover, ntfy, E-Mail, Jira, ServiceNow und ein signierter Webhook, jeder
mit seiner eigenen Mindestbewertung, seiner eigenen Wahl **Zustellung** (jede Warnung einzeln oder zu
[Vorfällen](incidents.md#abschalten-und-vorfälle-nach-außen-senden) gruppiert), einem Knopf **Test** und Live-Zustellstatus.
Der **Wartungsmodus** schaltet alles für 30 Minuten bis 7 Tage stumm, und **Zusammenhängende Warnungen zu Vorfällen zusammenfassen** (standardmäßig
an) schaltet die Korrelation selbst netzweit ein oder aus ([Details](alerting.md)).

## Benutzer (Administratoren)

![Benutzer](../../docs/img/users.png)

Konten und Rollen (*viewer* liest, *editor* bearbeitet außerdem Geräte und bestätigt Warnungen, *admin* verwaltet außerdem
Benutzer, Einstellungen und Regeln) und **API-Token** für Skripte und Grafana.

**API-Token (4.3)** erreichen nur die Bereiche, die Sie ankreuzen (Geräte, Warnungen, Netzwerk, Berichte, Metriken und so weiter), jeweils auf *Read* oder
*Lesen und ändern*, und verwalten nie etwas. Ein Token läuft ab (standardmäßig 90 Tage; *Läuft nie ab* ist erlaubt, mit
Warnung), kann später **eingeengt**, aber nie erweitert, **rotiert** (der alte Wert funktioniert für eine von Ihnen gewählte Kulanzzeit weiter)
und **widerrufen** werden. *Handelt als* lässt ein Token als Dienstkonto arbeiten (ein dafür angelegtes viewer- oder editor-Konto), mit dessen
Standortzugriff, sodass ein Token auf bestimmte Standorte begrenzt werden kann. Das Token selbst wird einmal beim Erstellen angezeigt ([API](api.md#api-token-für-skripte-und-integrationen)).

![API-Token: das Formular und die zwei als Beispiel erstellten Token](../../docs/img/tokens.png)

**Standorte** (je Benutzer) legt fest, welche Standorte — das lokale Netzwerk oder ein entfernter Agent — diese Person sehen oder ändern darf:
**Voller Zugriff**, **Nur lesen** oder **Kein Zugriff**. Standardmäßig ist nichts gesetzt, was überall vollen Zugriff bedeutet,
wie bevor es das gab; ein Administrator beschränkt einen Benutzer nur, indem er dies öffnet und anders wählt.
Nützlich für einen MSP, dessen Techniker nur ihre eigenen Kunden sehen sollen, oder um einen sensiblen Standort
ganz aus dem Blick eines viewers zu halten.

![Die Konsole eines Standortadministrators: kein Benutzer und kein Audit-Protokoll im Menü](../../docs/img/site-admin.png)

**Standortadministratoren (4.3).** Ein Administrator mit *Nur lesen* oder *Kein Zugriff* auf irgendeinem Standort ist nur für
seine anderen Standorte Administrator, in der Liste mit *nur eigene Standorte* markiert. Er sieht und ändert nur die Standorte, die er ändern darf, handelt
(planen, anwenden, rückgängig machen, verlängern) nur über an diese Standorte gebundene Switches und Connectoren und nur an einem Gerät, das DENIS
dort kennt, kann die Durchsetzung aus-, aber nicht einschalten und bestätigt Identitätsfragen (Verknüpfungen, Vorschläge, eine gemeinsame Hardwareadresse) für seine eigenen Zeilen. Benutzer, Audit, Einstellungen der gesamten Installation, Regeln, Autopilot, Zusammenschlüsse sowie das Hinzufügen oder
Binden von Ausstattung bleiben den Administratoren der gesamten Installation; der Server lehnt sie ab (`403`), die Konsole
blendet Benutzer und Audit aus. Ein Standort ohne Eintrag für das Konto zählt als voller Zugriff, auch ein später hinzugefügter Standort (ein
neuer Agent): Geben Sie einem Standortadministrator *Kein Zugriff* auf jeden Standort, den er nicht verwalten soll, und prüfen Sie seine Einträge, wann immer
ein Standort hinzukommt. Mindestens ein aktivierter Administrator der gesamten Installation bleibt immer: Den letzten zu beschränken,
herabzustufen oder zu deaktivieren, wird abgelehnt. Wird dieser Zustand dennoch erreicht (eine Wiederherstellung), sagt die Seite Zustand das, und
`denis user sites-clear <name>` auf dem Server hebt die Standortbeschränkungen eines Kontos auf.

*Aktualisieren von 4.2 oder älter:* Vor 4.3 änderte der Standortzugriff eines Administrators nichts; ab dem ersten Start von 4.3
ist ein Administrator mit *Nur lesen* oder *Kein Zugriff* auf einem Standort ein Standortadministrator. Die Seite Zustand nennt diese Konten
30 Tage lang (Administratoren der gesamten Installation; andere Leser sehen, wie viele). Würde jeder aktivierte Administrator
einer werden, behält der älteste Administrator die gesamte Installation: Seine Einträge *Nur lesen* und *Kein Zugriff* werden
entfernt, und das Audit-Protokoll zeigt es. Prüfen Sie nach der Aktualisierung die Seite Benutzer.

## Einstellungen (Administratoren)

![Einstellungen → System mit Demodaten: die Lizenz, Aktualisierungen und wie entfernte Agenten aktualisiert werden; die anderen Kategorien sind im Untermenü unter Einstellungen](../../docs/img/settings.png)

Alles über die Installation, was nicht Personen betrifft, in zwölf Kategorien, als Untermenü unter
*Einstellungen* angezeigt: System, Dieser Computer, Benachrichtigungen, Anmeldung & Sicherheit, Erfassung, Reaktionsrichtlinie, Daten, Integrationen, KI-Funktionen, Autopilot,
MSP und Branding. (Vor 4.9.0 war *Dieser Computer* Teil von *System*, und *MSP* und *Erscheinungsbild* waren drei Kategorien namens *MSP-Verwaltung*, *MSP-Kunden* und *Branding & MSP*; jede alte Adresse öffnet weiterhin die richtige Stelle.) Unter *MSP* listet *Techniker* (4.10.0) die Techniker des MSP: einen hinzufügen
(sein Passwort wird einmal angezeigt), die Kunden wählen, die er öffnen darf, ihn deaktivieren, ihm ein neues Passwort geben oder seine zweiten
Schritte entfernen; Änderungen, die Zugriff geben, fragen *Bestätigen Sie, dass Sie es sind* (Ihr Passwort und ein Code Ihrer Authenticator-App). Darüber listet *Diesen
DENIS als MSP einrichten* (4.10.0, Teil 2), was ein MSP braucht, jede Zeile erledigt, offen, braucht Aufmerksamkeit oder DENIS
kann es nicht sagen, mit *Jetzt testen*; darunter arbeitet die Kundenliste mit Ihrer eigenen Konsolensitzung (keine Operator-Anmeldung):
einen Kunden mit einer Einladung hinzufügen und zusehen, wie er auf den Kunden wartet (*Wartet auf den Kunden (noch 23 h)*, die versuchten falschen
Wörter, *Gekoppelt*), Technikern Zugriff geben, sperren, entfernen, die Portal-Domain setzen und den Signaturschlüssel rotieren.

* **System** — Lizenz, Aktualisierungen (prüfen, jetzt oder später installieren, Vorabversionen einschließen und „Wenn
  GitHub nicht erreichbar ist, usedenis.com versuchen“; das Ergebnis der zweiten Signatur des Release, 4.11.0), wie
  entfernte Agenten aktualisiert werden (standardmäßig von Hand, automatisch, aus dem Internet oder von diesem
  Master), neu starten / herunterfahren und der Einrichtungsassistent (die Seite für den ersten Start, die Sie hier erneut öffnen können).
* **Dieser Computer** — die Maschine, auf der DENIS läuft, **Den Computer betreuen** (der Host-Helfer: sein Schalter,
  die Aktualisierungen des Betriebssystems, Neustarts, die CPUs, die DENIS verwenden darf, und die Host-Aufträge; Experimentell, standardmäßig aus,
  [Details](host-care.md)) und das **Diagnosepaket** (eine auf diesem Computer erzeugte Datei, nachdem Sie genau gesehen haben, was sie enthält, mit ausgelassenen Adressen, sofern Sie sie nicht ankreuzen).
* **Benachrichtigungen** — die Kanäle, an die Warnungen gesendet werden ([Alarmierung](alerting.md)).
* **Anmeldung & Sicherheit** — wer einen zweiten Schritt verwenden muss, reine Passkey-Anmeldung, Single Sign-on (OIDC), das HTTPS-Zertifikat (die lokale CA herunterladen oder ein eigenes verwenden).
* **Erfassung** — was DENIS sieht: die Erkennungs- und Mirror-Schnittstellen und der Agenten-Listener (unter *Erweitert*: Ost-West-Verkehr,
  Passive DNS und IEC-61850-Sampled-Values, jeweils standardmäßig aus), doppelte Pakete (standardmäßig gezählt), **Getrennte Netze**
  (unten), beobachtete VLANs, überwachte Netze und aktives Abfragen, Zertifikate und Webseiten, der Test der
  Verbindungsstabilität, **Stille Ziele** (4.11.0, experimentell, standardmäßig aus;
  [Einzelheiten](quiet-targets.md)), die Netzwerkintelligenz (GeoIP / Reverse-DNS) sowie unter Linux die Karte
  **Aufnahmeverfahren und Worker** (AF_PACKET-Ring oder libpcap, wie viele Capture-Worker je Schnittstelle und seit
  4.9.0 die Prozessorkerne, die die Capture-Threads verwenden dürfen; siehe
  [Bereitstellung](deployment.md#mitschnitt-backend-der-af_packet-ring-unter-linux) und [Processor cores for
  capture](deployment.md#prozessorkerne-für-den-mitschnitt)). Die Switches und Connectoren sind unter *Netzwerk →
  Ausstattung*.
* **Reaktionsrichtlinie** — was DENIS tun darf: der Schalter, der Administratoren das Blockieren eines Geräts erlaubt (standardmäßig aus), sein stündliches Limit,
  die Lab-Einstellungen für experimentelle Aktionen und die Automatisierung. Was in Kraft ist, steht unter *Netzwerk → Reaktion*
  ([Details](enforcement.md)).
* **Daten** — die Backups, ihr Zeitplan und ihre Verschlüsselung mit einer Passphrase (4.11.0;
  [Einzelheiten](operations.md#backup-und-wiederherstellung)), Datenaufbewahrung, der **Platz für
  Verbindungsdatensätze** und die Karte **Verbindungszeilen** (der Schalter *Jede Verbindung aufzeichnen*, die
  Grenze neuer Datensätze pro Sekunde, was aufgezeichnet wird und was verloren geht, *Alle Verbindungszeilen löschen*;
  [Details](operations.md#verbindungszeilen)), die **KI-Nutzungsübersicht** (4.8.0: der Schalter, standardmäßig aus,
  mit seinem Dialog über Mitarbeiterüberwachung, die Aufbewahrungszeit der Zeilen und *Alle KI-Nutzungsdaten löschen*;
  die Seite ist *KI-Dienste*), die Softwareversionsdaten (Aktualisierungen zu Support-Ende, bekanntermaßen
  Ausgenutztem und EPSS, eigene
  CVEs), Quellen der Bedrohungslisten (die automatisch abgerufenen Sperrlisten von abuse.ch, Spamhaus und Tor-Exits, jede unabhängig planbar, und
  der kostenlose **abuse.ch Auth-Key**, den ThreatFox braucht) und Demodaten: ein fiktives Unternehmen zum Erkunden laden, es entfernen oder **Alle Daten löschen**, wenn Sie bereit
  für das echte Netzwerk sind ([Details](operations.md#demodaten-und-ein-sauberer-neustart-alle-daten-löschen)).

  ![Einstellungen → Daten → Verbindungszeilen: der Schalter Jede Verbindung aufzeichnen, die Grenze neuer Datensätze pro Sekunde und Alle Verbindungszeilen löschen](../../docs/img/settings-connection-lines.png)
* **Integrationen** — SIEM-/Protokollexport, CMDB-Import (Entra ID, Intune, Active Directory, Jamf Pro, Azure, AWS,
  GCP) und der Schwachstellenscanner (Nessus). Der **Syslog-Empfang** (4.8.0, Experimentell, standardmäßig aus: DENIS empfängt
  die Protokollzeilen, die Ihre Ausstattung sendet, listet und durchsucht sie und warnt bei einem gemeldeten Schub fehlgeschlagener Anmeldungen oder einer
  Konfigurationsänderung; [Details](syslog-input.md)) liegt seit 4.9.0 unter *Netzwerk → Protokollmeldungen*; Integrationen behält eine Verweiszeile dorthin.
* **KI-Funktionen** (vor 4.8.0 hieß der Menütext „AI“; die Adresse `#settings/ai` ist unverändert) — die optionalen KI-Funktionen mit eigenem Schlüssel,
  jede mit eigenem Schalter, danach gruppiert, wann sie den Anbieter aufrufen (nur bei Ihrem Klick oder im Hintergrund), und ihre Nutzungszähler. Es geht um die KI, die DENIS selbst verwendet, und sagt, wo man
  *KI-Dienste* findet. Darunter ist die **MCP-Karte** (4.8.0, Experimentell): Assistenten, die DENIS über das Model
  Context Protocol lesen, mit eigenem Schalter, der einzutippenden Phrase und dem Passwort ([Details](mcp.md)).
* **Autopilot** (mit *Experimentell* markiert) — der Modus (standardmäßig aus, Schatten, aktiv), der Schattenbericht, was er selbst
  tun darf, Antworten vom Telefon und das optionale KI-Modell ([Autopilot](autopilot.md)).
* **MSP** — das Koppeln dieser Installation mit einem MSP über eine Einladung, die Stufe, die der MSP
  bekommt, Mitfreigabe, *Was der MSP getan hat*, *Trennen* und *Verknüpfung aufheben* ([MSP-Verwaltung](msp-management.md)); auf der eigenen Konsole eines MSP auch seine Kunden und wie sie eingerichtet sind.
* **Erscheinungsbild** — Name, Logo, Farbe, Standardthema und Sprache; die MSP-Ansicht.

Direktlinks wie `#settings/tls` öffnen weiterhin die richtige Kategorie.

**Sich in den Einstellungen zurechtfinden (4.10.0).** Jeder Kasten der Einstellungen ist eine Karte mit sichtbarem Rand und Titel; Textspalten enden bei
etwa 70 Zeichen und eine Karte bei 880 Pixeln, sodass sich eine lange Seite wie ein Stapel Karten liest. Über den Karten:

* der Titel nennt die Kategorie, in der Sie sind (*Einstellungen · Daten*);
* **Einstellung suchen…** durchsucht alle Kategorien auf einmal, nach den Wörtern der Kategorienamen, Kartentitel und Feldbeschriftungen, in der Sprache
  der Konsole (Akzente und Groß- und Kleinschreibung spielen keine Rolle; jedes getippte Wort muss im Text vorkommen). Pfeiltasten und Eingabe wählen ein Ergebnis, Escape leert das
  Feld; das Ergebnis öffnet seine Kategorie und bringt die Karte oder das Feld in Sicht, zwei Sekunden lang markiert. Es findet, was die Seite schon zeigt:
  Die Karten, die DENIS beim Öffnen ihrer Kategorie vom Server zeichnet (der Platz für Verbindungsdatensätze, die KI-Listen, MSP, MCP), werden über ihre
  Titel gefunden, bis diese Kategorie einmal geöffnet wurde, und ihre Felder danach;
* **Auf dieser Seite** ist eine Reihe von Links zu den Karten der angezeigten Kategorie (auf einer Seite mit nur einer Karte, etwa Benachrichtigungen, zu den Teilen darin).
  Auf Autopilot, das Reiter hat, wird sie nicht angezeigt.

**Autopilot hat vier Reiter**: *Modus* (der Modus, was auf Sie wartet, die Aktionsklassen und Grenzen, die Schutz-Checkliste und die geführte Einrichtung),
*Schattenbericht* (der Bericht und das Entscheidungsprotokoll), *Freigabe per Telefon* (Kanäle, Telefon, Ruhezeiten und das tägliche Briefing) und *Modell* (das optionale KI-Modell und was diese Maschine verlassen darf). Die Statuszeile, der Hinweis Experimentell, die Pause und der Knopf **Autopilot ausschalten** bleiben über den Reitern,
welcher Reiter auch offen ist. Die Adressen sind `#settings/autopilot` (Modus), `#settings/autopilot/report`, `#settings/autopilot/phone` und
`#settings/autopilot/model`; die alte Adresse `#settings/autopilot` öffnet weiterhin Autopilot.

**Getrennte Netze.** Schnittstellen, die dasselbe Netzwerk sehen, teilen eine VLAN-Nummerierung und einen Adressbereich. Wenn ein DENIS
Mirrors zweier Werke beobachtet, die beide VLAN 10 und 10.0.0.0/24 verwenden, geben Sie den Schnittstellen des zweiten Werks hier einen Netznamen: Das
gleiche VLAN und die gleiche Adresse sind dann ein anderes Netz, kein Konflikt ([Details](concepts.md#standorte-agenten-und-der-master)). Den Namen leer
zu lassen bedeutet *dasselbe Netz wie die anderen Schnittstellen des Standorts*; es lockert nie eine Durchsetzungsprüfung.

![Einstellungen → Erfassung → Getrennte Netze](../../docs/img/settings-capture-networks.png)

**Der abuse.ch-Schlüssel.** Die ThreatFox-Liste (Adressen von Malware-Servern und seit 4.3 Domainnamen) und seit 4.4 die URLhaus-Liste brauchen einen kostenlosen Auth-Key aus Ihrem
abuse.ch-Konto (ein Schlüssel für beide). Fügen Sie ihn unter *Einstellungen → Daten → Quellen für Bedrohungslisten* ein: Er wird verschlüsselt gespeichert, nur an threatfox-api.abuse.ch und urlhaus-api.abuse.ch gesendet
und nie wieder angezeigt (der Kasten zeigt nur, ob einer gespeichert ist). Ohne Schlüssel wird keine abgerufen, und der Kasten sagt das.
Das Bild zeigt den Kasten ohne Schlüssel.

![Einstellungen → Daten → Quellen der Bedrohungslisten: der Kasten für den abuse.ch-Schlüssel ohne Schlüssel](../../docs/img/settings-abusech.png)

**Ihre eigenen Listen.** Unter den eingebauten Quellen fügt ein Administrator unter *Einstellungen → Daten → Quellen für Bedrohungslisten → Ihre eigenen Listen*
eigene Listen von Adressen, Netzen, Domainnamen und Webadressen hinzu: eine Datei auf einem Webserver, einen TAXII-2.1-Server (jede angekreuzte
Sammlung wird zu einer Liste), einen MISP-Feed, eingefügten Text oder eine hochgeladene Datei, so viele Sie möchten. Jede Liste zeigt Zustand, letzten Abruf,
Einträge nach Art, Aktion, nächsten Abruf und Speicher und hat **Test** (ändert nichts), **Jetzt aktualisieren**, **Bearbeiten…** und **Löschen**;
Zugangsdaten sind nur schreibbar. Die Seite, die Dialoge und was jeder Schalter kostet, sind in [Bedrohungslisten](threat-lists.md#die-oberfläche-verwenden) beschrieben.

## IP-Anreicherung

![Netzwerkintelligenz](../../docs/img/network-intelligence.png)

Jede öffentliche IP-Adresse, die die Konsole zeigt (Warnungen, Ereignisse, die Letzten Verbindungen und der IP-Verlauf eines Geräts), bekommt
Flagge, AS-Organisation, ASN und Reverse-DNS-Hostnamen direkt daneben — ohne zusätzlichen Klick. Die Flagge kommt zuerst,
mit dem Ländernamen als Tooltip statt ausgeschrieben; der Reverse-DNS-Hostname, meist der mit Abstand
längste Teil, steht in einer eigenen Zeile darunter. Eine private, Loopback-, Link-Local-, Multicast- oder reservierte Adresse wird
überhaupt nie geolokalisiert, nur als solche eingeordnet. Ein Klick auf die Adresse selbst öffnet weiterhin ein volles Detailpanel mit
Koordinaten, Verbindungstyp und welche GeoIP-Datenbank geantwortet hat.

Unter *Einstellungen* → **Erfassung** → **Netzwerkintelligenz**:

* **Reverse-DNS**: standardmäßig an (Resolver `1.1.1.1`, sekundär `1.0.0.1`, 2000 ms Timeout) — ändern Sie
  Resolver und Timeout oder schalten Sie es ganz aus.
* **GeoIP-Datenbank**: standardmäßig **DB-IP Lite** (kostenlos, [CC BY 4.0](https://db-ip.com)), oder verweisen Sie auf Ihre eigene(n)
  `.mmdb`-Datei(en) im MaxMind-Format, wenn Sie eine lizenzierte Datenbank haben — DENIS verteilt nie eine für Sie.
  **Automatisch aktualisieren** ist standardmäßig an (monatlich) — DB-IP Lite lädt und installiert seine eigene aktuelle Ausgabe
  selbst, sodass eine frische Installation nie darauf warten muss, dass jemand einen Knopf bemerkt. Wählen Sie Täglich/Wöchentlich/
  Monatlich oder schalten Sie es auf nur bei Bedarf („Jetzt aktualisieren“). Anbieter/Version/Datum der letzten Aktualisierung werden live angezeigt,
  und ein Speichern der Einstellungen wirkt sofort, ohne Neustart.
* **Cache**: GeoIP-Antworten werden standardmäßig 30 Tage, Reverse-DNS-Antworten 24 Stunden gehalten — beides einstellbar.
  Dieselbe Adresse wird nie zweimal abgefragt, solange ihre zwischengespeicherte Antwort frisch ist, egal wie viele Warnungen sie erwähnen.
* Nichts davon bremst oder blockiert je die Geräteerkennung, Alarmierung oder Ereignisverarbeitung: Die Anreicherung geschieht
  im Hintergrund, und eine Seite mit Warnungen zeigt, was schon bekannt ist, statt auf eine Abfrage zu warten.
* **Vorausschauend abgefragt (4.9.0)**: Alle 5 Minuten nimmt DENIS die externen Adressen, die Ihre Geräte in der
  letzten Stunde am meisten verwendet haben (höchstens 500, die von den meisten Geräten verwendeten zuerst), und fragt die ab, die nicht frisch im Cache sind, sodass die
  Seite Datenverkehr und die API Name, Land und Netzbetreiber meist schon dort vorfinden. Nur öffentliche Adressen werden
  abgefragt, über dieselbe Warteschlange, denselben Resolver, dieselbe Ausgangsregel und dieselben Cache-Zeiten wie oben; mit ausgeschaltetem Reverse-DNS und ohne
  GeoIP-Datenbank tut es nichts. Es läuft als eigene Hintergrundaufgabe, nie im Erfassungspfad (Capture-Worker,
  Flow-Spur, Detektor). `GET /api/ip-enrichment` zeigt, wann es zuletzt lief (`last_warm_at`) und wie viele Adressen es
  abgefragt hat (`warmed`).

## Benutzer: zweiter Schritt und Anmeldung & Sicherheit

Die Seite *Benutzer* zeigt, wie sich jede Person anmeldet (Authenticator-App, Passkeys), und **Zurücksetzen** entfernt nach einem verlorenen Telefon
die Authenticator-App einer Person. Unter *Einstellungen* → **Anmeldung & Sicherheit** kann ein Administrator einen zweiten
Schritt für Administratoren oder für alle verlangen und, getrennt davon, **nur Passkey** verlangen (sobald eine betroffene Person einen
hinzugefügt hat, öffnet ihr Passwort keine Sitzung mehr).

## Audit-Protokoll (Administratoren)

![Audit-Protokoll](../../docs/img/audit.png)

Jede Anmeldung, Änderung, jeder Benutzer-, Token-, Kanal- und Regeleintrag mit wer es getan hat, filterbar nach Text
und nach Zeitraum. Die neuesten 2.000 Einträge des Zeitraums werden auf einmal gelesen; **Ältere Einträge laden**
unter der Tabelle liest die nächsten 2.000 (4.10.1).

## Mein Konto

![Mein Konto](../../docs/img/account.png)

Klicken Sie auf Ihren Namen in der Kopfzeile. Jeder Kasten auf der Seite ist eine Karte. Hier ändern Sie Ihr **Passwort** und verwalten Ihre **Passkeys**: Anmelden mit
Fingerabdruck, Gesicht, Geräte-PIN oder Sicherheitsschlüssel statt eines Passworts, einer je Gerät ([Details](security.md#passkeys)),
und eine **Authenticator-App** als zweiter Schritt nach dem Passwort, mit Wiederherstellungscodes ([Details](security.md#authenticator-app-totp)).

## Berichte

![Berichte](../../docs/img/reports.png)

Die Seite **Berichte** (*Governance*) bewahrt Momentaufnahmen Ihres Netzwerks auf dem DENIS-Server auf. Ein Bericht ist eine eigenständige
Seite: Zusammenfassung, Compliance-Überblick, Befunde, akzeptierte Risiken, Trends, Geräte nach Risiko, Warnungen und Lebenszyklus. Er
trägt Ihr Branding. **Öffnen** Sie ihn, **Herunterladen** Sie ihn als eine HTML-Datei oder drucken Sie ihn (oder speichern als PDF), um ihn einem
Kunden oder Auditor zu geben.

* **Jetzt einen Bericht erstellen** (editors und Administratoren) für die letzten 7 Tage bis zu einem Jahr. Der
  Bericht wird gespeichert, sodass der des letzten Monats nächsten Monat noch da ist, genau wie er war. Ist er fertig,
  sagt die Seite das mit einer Schaltfläche **Öffnen**; kein Fenster öffnet sich von selbst.
* **Planen** (Administratoren): jede Woche oder jeden Monat, über einen von Ihnen gewählten Zeitraum, optional als
  Link per E-Mail, wenn er fertig ist. Die Liste sagt unter jedem geplanten Bericht, ob er per E-Mail gesendet wurde („E-mailed to 3“) oder warum nicht
  (keine öffentliche URL, kein E-Mail-Kanal oder der Fehler des Mailservers); je Bericht wird ein Versuch gemacht. DENIS behält die neuesten N geplanten Berichte und entfernt ältere; von den von
  Hand erstellten behält es die neuesten 500 (*Die neuesten von Hand erstellten Berichte behalten*, 1 bis 1.000; 50 vor 4.7.0), jede Art für sich. Die ältesten jenseits dieser Zahlen werden entfernt, wenn ein neuer Bericht gespeichert wird (auch beim ersten Mal nach einer Aktualisierung, wenn mehr als 500 von Hand erstellte Berichte gespeichert sind), und jede solche Entfernung ist ein Eintrag im Audit-Protokoll (`report.prune`: wie viele und die Grenze). Das Löschen eines Berichts ist eine Aktion eines Administrators und geht ins Audit-Protokoll.
* **Teilen …** (Administratoren) schaltet einen Link ein, der den Bericht **ohne Anmeldung** öffnet — der Dialog sagt das
  offen; **Freigabe beenden** macht ihn sofort ungültig.
* Ist *Einstellungen → KI-Funktionen → Sicherheitsberichte* an, trägt ein gespeicherter Bericht auch eine kurze von KI geschriebene Zusammenfassung; der Live-Bericht `/report` nie.
* Ein gespeicherter Bericht trägt außerdem den Abschnitt **AI use** (4.8.0; nach Alerts): die genutzten KI-Dienste, Ihre Entscheidung zu jedem, so wie
  sie an jenem Tag stand, die Uploads über dem Schwellenwert und die gefundenen KI-Server. Er ist eingefroren wie der Rest, enthält keinen Benutzernamen und wird ausgelassen, wenn es nichts zu sagen gibt ([KI-Sichtbarkeit](ai-visibility.md#in-einem-gespeicherten-bericht)).
* Berichte werden in der Datenbank von DENIS gehalten, sind also in Sicherungen enthalten, und **Alle Daten löschen** entfernt auch sie.

`/report?days=7` liefert weiterhin einen Live-Bericht, der nicht gespeichert wird (siehe die [API](api.md)).

<!-- source-sha256: 85415dbe1cdda7bbf9f060c5e7198d7f0dbc3bb9eb29228f45b8bd39c91c1a49 -->
