# Asset-Management

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/asset-management.md).*

DENIS führt zwei Arten von Informationen über ein Gerät, bewusst getrennt:

* **Entdeckt**: was das Netzwerk zeigt (MAC, IPs, Hostnamen, Ports, Fingerabdrücke). Es aktualisiert sich selbst.
* **Eingetragen**: was Sie wissen (Name, Besitzer, Seriennummer …). DENIS **überschreibt es nie**, wie oft das
  Gerät auch erneut gescannt wird.

Wo beide nicht übereinstimmen, *gewinnt Ihr Wert*: Ein korrigierter Gerätetyp oder ein korrigiertes Betriebssystem wird in der Liste, der Risikobewertung,
in Exporten und Berichten verwendet (die ursprüngliche Vermutung bleibt als „Die Erkennung vermutete: …“ sichtbar).

## Ein Gerät öffnen

Eine Regel: **Ein Klick auf ein Gerät öffnet das große Gerätefenster**, wo auch immer das Gerät angezeigt wird (die Listen Geräte und OT-Geräte,
Größte Gefährdungen in der Übersicht, ein Link in einer Warnung, einem Vorfall, einem Befund oder auf der Karte). Das Fenster zeigt alles
über das Gerät in fünf Abschnitten links (Übersicht, Warnungen und Vorfälle, Netzwerk, Datenverkehr, Verlauf), darüber der
Name des Geräts, die Chips und die Aktionsleiste. **Beweise** (warum DENIS das Gerät für das hält, was es ist, offene Ports,
Fingerabdruck) und **Quellen** (welche Collectoren es gesehen haben, Verzeichnis-, Geräteverwaltungs- und Scanner-Einträge) sind zwei Karten am
Ende der Übersicht, jede mit einer einzeiligen Zusammenfassung; sie sind offen, und Sie können eine durch Drücken auf ihre Überschrift schließen. Die
Adressen `#device/<id>/evidence` und `#device/<id>/sources` öffnen die Übersicht und bringen diese Karte in den sichtbaren Bereich. Escape, das **×**
oder die Zurück-Taste des Browsers schließt
es.

* **Wie die Karten angeordnet sind.** In Übersicht, Warnungen und Vorfälle und Netzwerk stehen die Karten in zwei Spalten (eine Spalte,
  wenn das Fenster schmaler als etwa 870 Pixel ist). Eine Karte geht in die bisher kürzere Spalte, sodass eine kurze Karte
  nie eine weiße Lücke neben einer hohen lässt. Die Reihenfolge der Karten ist auf jedem Gerät dieselbe: zuerst, ob es ein
  Problem ist (Priorität, dann Geräteinformationen, die Gründe, Befunde), dann die Details, dann die Einstellungen des Geräts. Die
  Karten werden platziert, wenn ein Abschnitt angezeigt wird, noch einmal, wenn er fertig gelesen hat, und wenn die Fenstergröße geändert wird; sie
  bewegen sich nicht, wenn ein Abschnitt aktualisiert wird, wenn Sie eine Karte öffnen oder schließen oder während Sie in einer arbeiten. Die Karte **Warnungen** ist
  eine Karte in voller Breite, weil jede Warnung ein Satz ist. **Datenverkehr** ist eine Spalte mit Karten in voller Breite.
* **Datenverkehr und Netzwerk: Die automatische Aktualisierung ist aus.** Diese zwei Abschnitte werden beim Öffnen gelesen und erneut, wenn Sie
  **Aktualisieren** drücken (die Zeile daneben sagt, wann gelesen wurde, „Gelesen um …“). Unter Netzwerk liest **Aktualisieren** jede Karte des
  Abschnitts, einschließlich *Spricht in diesem Netz mit*. Drücken Sie **Automatisch aktualisieren: Aus**, um dasselbe Menü wie auf der Seite Datenverkehr zu öffnen
  (Aus, 5 s, 10 s, 30 s, 1 min, 5 min); der Abschnitt wird sofort gelesen und dann erneut jeweils ein Intervall, nachdem das letzte Lesen
  geendet hat. Wählen Sie ein anderes Intervall, um es zu ändern, oder **Aus**, um zu stoppen. Während es aus ist, wird im Abschnitt nichts im
  Hintergrund gelesen; auf ein noch ausstehendes Lesen wird gewartet (Lesevorgänge überlappen nie; eines ohne Antwort nach 45 Sekunden wird aufgegeben, und die
  Karte sagt *Server nicht erreichbar*), und es wird nichts gelesen, solange der Browser-Tab
  verborgen ist, ein anderer Abschnitt angezeigt wird oder nachdem das Fenster geschlossen ist. Die Wahl gehört zum offenen Fenster, eine Wahl
  für beide Abschnitte (ein Timer, derjenige, der den Abschnitt liest, den Sie sehen): Sie ist für jedes Gerät wieder aus
  (auch nach **Zurück** oder **Weiter**) und wenn das Fenster geschlossen wird. Während es an ist, bleibt eine Karte unter dem Zeiger oder mit
  markiertem Text, wie sie ist, bis Sie weggehen. Die Tabelle **Letzte Verbindungen** behält ihre Sortierung, ihren Chip und
  „Mehr anzeigen“, wenn der Abschnitt erneut gelesen wird. Kopfzeile, Chips und das Band über den Abschnitten (was auf dem
  Gerät in Kraft ist) werden weiterhin alle 10 Sekunden aktualisiert, egal welcher Abschnitt angezeigt wird.
* **Das Symbol am Anfang einer Zeile** (Geräte, OT-Geräte und jede Zeile der Größten Gefährdungen) schaltet die **schnelle Seitenleiste**
  ein und aus: eine schmale Zusammenfassung neben der Liste (Priorität, die neuesten Warnungen, offene Befunde, wo das Gerät angeschlossen ist,
  wichtige Fakten und die Aktionsleiste). Das Symbol erscheint gedrückt, solange seine Seitenleiste offen ist; drücken Sie es erneut oder Escape,
  um sie zu schließen. Das Symbol einer anderen Zeile verschiebt die Seitenleiste auf dieses Gerät. Ein Klick auf eine Zeile (nicht auf das Symbol) öffnet stattdessen das große
  Fenster, und die Seitenleiste schließt sich. Die Seitenleiste schließt sich auch, wenn Sie die Seite verlassen oder die Zeile die Liste verlässt
  (ein Filter). Sie hat keine Adresse.
* **Umschalt** mit einem Klick auf eine Zeile (oder Umschalt+Eingabe auf ihren Namen) tut dasselbe wie das Symbol.
* **Auf einem Telefon** (640 Pixel Breite oder weniger) wird das Symbol nicht angezeigt, und es gibt keine schnelle Seitenleiste: Ein Tipp öffnet das große
  Fenster im Vollbild.
* **Die Adresse.** Ein offenes Fenster hat eine Adresse, `#device/<id>` oder `#device/<id>/<section>`, wobei der Abschnitt
  `overview`, `activity` (Warnungen und Vorfälle), `network`, `traffic`, `evidence`, `history` oder `sources` ist. Ohne
  Abschnitt oder mit einem Namen, den DENIS nicht kennt, öffnet es die Übersicht. Das Öffnen einer Adresse oder das Neuladen der Seite darauf
  öffnet das Fenster. Das Schließen kehrt zu der Seite zurück, von der Sie kamen.
* **Zurück und Weiter.** Wurde das Fenster aus einer Liste geöffnet, zeigen **Zurück** und **Weiter** (Tasten **K** und **J**) das
  Gerät davor und danach in dieser Liste, so wie sie beim Öffnen des Fensters sortiert und gefiltert war, mit seiner Position
  („3 of 40“). An den Enden wird nicht umgebrochen. Ein Fenster, das aus einem Link in einer Warnung oder aus einer eingefügten Adresse geöffnet wurde, hat keine
  Liste und keine solchen Knöpfe.
* **Selten verwendete Aktionen sind unter Mehr.** Die Aktionsleiste zeigt **Gerät bearbeiten**, **Als bekannt markieren** (wenn das Gerät
  geprüft werden muss), **Reagieren …** und **Ausnahmen & Baseline**. Unter **Mehr**: *Das ist dasselbe Gerät wie …*, die Markierungen und
  Trennungen einer von mehreren Geräten verwendeten Hardwareadresse, *Zusammenführung aufheben* und **Löschen**. Welche davon Sie sehen, hängt von
  Ihrer Rolle ab; eine Person, die nichts ändern darf, sieht keine davon. In der schnellen Seitenleiste ist **Ausnahmen & Baseline** ebenfalls unter
  **Mehr**.
* Wenn sich das große Fenster zum ersten Mal in einem Browser öffnet, erklärt eine Zeile unter seiner Kopfzeile das Symbol; **Verstanden** beendet sie in
  diesem Browser dauerhaft.

**Was eine Verbindung war.** Im Abschnitt **Datenverkehr** nennen die Liste *Letzte Verbindungen* (vor 4.8.0 *Letzte Ziele*) und unter
**Netzwerk** *Spricht in diesem Netz mit* das Protokoll jeder Verbindung auf einer von drei Stufen, die nie vermischt werden:
**durch Inhalt bestätigt** (DENIS hat es in den ersten Paketen erkannt, auf jedem Port), **Portvermutung** (die Portnummer gehört meist
zu einem Protokoll; ein Hinweis, nie ein Protokoll) und **nicht entschieden**. Warnungen, die ein nur vom Port bekanntes Protokoll nennen,
tragen die Markierung *(Port-Schätzung)*. Die Stufen, die Gründe und die Grenzen stehen auf [Was eine Verbindung war](connection-protocols.md).

## Ein Gerät, mehrere Schnittstellen

Ein Laptop im WLAN und in seiner Dockingstation oder ein Server mit zwei Netzwerkkarten hat mehrere Hardwareadressen.
**Das ist dasselbe Gerät wie …** (unter **Mehr**), ein Vorschlag, den ein Administrator bestätigt, oder die eigene
Meldung des Geräts verknüpft sie zu einem Gerät: eine Zeile in der Liste, ein Risiko, ein Satz Befunde. **Verknüpfung
aufheben** (oder *Zusammenführung aufheben* im Fenster des Geräts) macht eine Hardwareadresse wieder zu einem eigenen
Gerät.

**Was das Aufheben einer Verknüpfung zurückgibt** (ab 4.11.0). Die Befunde, die die Schnittstelle beim Verknüpfen
hatte, gehen an sie zurück, samt der Arbeit daran: Verantwortlicher, Notizen, Fälligkeit, Zustand und Ticket, auch
das, was seitdem getan wurde. Hatten beide denselben Befund, wurden die zwei Arbeitsaufgaben beim Verknüpfen
zusammengelegt; das Aufheben trennt sie: Das Gerät behält seine eigene Aufgabe, und die Schnittstelle bekommt ihre so,
wie sie beim Verknüpfen war, mit ihrem Ticket. Ein Befund, der nach dem Verknüpfen am Gerät erschien, bleibt beim
Gerät, ebenso die Arbeit daran; gehört er zur Schnittstelle, findet DENIS ihn dort von selbst wieder. Warnungen ziehen
nie um. Bei einer Verknüpfung von vor 4.11.0 hat DENIS nicht festgehalten, woher die Befunde kamen, deshalb bleiben
ihre Befunde und die Arbeit daran wie zuvor beim Gerät. *Zusammenführen* zweier Einträge eines Geräts, das seine
Hardwareadresse gewechselt hat, ist etwas anderes und lässt sich nicht rückgängig machen.

**„Das können zwei Geräte sein“** (ab 4.11.0). Wenn ein Gerät mit mehreren Schnittstellen mindestens 30 Tage still war
und dann nur eine seiner Schnittstellen auftaucht, mit einer IPv4-Adresse, die sie erst dann bekam, zeigt sein Fenster
eine Warnung, mit **Zusammenführung aufheben** für einen Administrator: Ein anderes Gerät kann die Adresse oder den
Netzwerkadapter übernommen haben (ein Laptop, der die Adresse eines abgeschalteten Servers bekam). *Netzwerk →
Netzwerkeinrichtung*, Schritt *Dasselbe Gerät?*, führt dieselben Geräte auf. DENIS warnt nur; es hebt eine
Zusammenführung nie von selbst auf. Die Warnung endet, wenn eine andere Schnittstelle des Geräts wieder gesehen wird,
wenn die aktive einen Tag lang nicht gesehen wird, wenn Sie die Zusammenführung aufheben oder wenn Sie die
Schnittstellen erneut verknüpfen.

**Was DENIS wegen dessen, was das Gerät zeigt, auslässt** (ab 4.11.0). Ein Gerät, das wie ein Industriegerät aussieht
(nach Protokoll, Hersteller oder Typ), wird nie angepingt, auf Ports gescannt oder abgefragt. Bei einem Gerät, das wie
ein Router aussieht, meldet DENIS nicht, dass seine Hardwareadresse in mehreren Netzen auftaucht; gescannt wird es wie
jedes andere Gerät. Ein Gerät kann beides vortäuschen, deshalb sagt das Fenster, wenn eines von beiden zutrifft, und
warum. Bei einem Router erscheint der Hinweis nicht, wenn DENIS selbst ihn als Gateway erkannt hat oder eine Person
seinen Typ festgelegt hat. Der Hinweis ändert nichts daran, was gescannt wird.

## Ein Gerät bearbeiten

Öffnen Sie ein Gerät (Klick auf seine Zeile) → **Gerät bearbeiten** (benötigt die Rolle *editor*).

| Feld | Zweck |
|---|---|
| Name | wird überall anstelle des entdeckten Hostnamens angezeigt |
| Symbol | über 120 Symbole in zehn Gruppen (Computer, Netzwerk, Büro, Video und Audio, Smart Home, Haushaltsgeräte und Roboter, Energie, Industrie …). Der Knopf **Ändern …** steht direkt neben dem Symbol und öffnet ein durchsuchbares Fenster („robot“ findet den Staubsauger, den Rasenmäher und den Industrieroboter); *automatisch* wählt das Symbol passend zum Gerätetyp. Die Wahl eines Symbols setzt auch den passenden Gerätetyp |
| Gerätetyp | eine Liste von über 120 Typen, nach Namen sortiert. Der erste Eintrag, **Automatisch (erkannt: …)**, folgt weiter dem, was die Erkennung findet; wählen Sie einen anderen, um eine falsche Vermutung zu korrigieren (das Symbol folgt, sofern Sie nicht eines von Hand gewählt haben). Die Wahl eines Symbols trägt den dazugehörigen Typ ein |
| Betriebssystem, Hersteller | eine falsche Vermutung korrigieren (Freitext) |
| Status | `active`, `spare`, `retired`, `lost`, `stolen` |
| Kritikalität | `low`, `normal`, `high`, `critical`: wie stark die Warnungen dieses Geräts in sein Risiko eingehen |
| Besitzer, Abteilung, Standort | wer verantwortlich ist und wo es ist |
| Zone / Zelle, Purdue-Ebene | Netzwerkzone; Purdue-Ebene (0–5, 3.5 = DMZ) für Industrieanlagen |
| Inventarnummer, Seriennummer, Modell, Lieferant | Inventarkennungen |
| Kaufdatum, Preis, Garantie bis | Lebenszyklus |
| Benachrichtigungen stumm bis | keine Chat-/E-Mail-/PagerDuty-Warnungen zu diesem Gerät bis zum Ende dieses Datums (Warnungen erscheinen weiter in der Konsole) |
| Tags | freie Bezeichner (klein geschrieben gespeichert) |
| Notizen | Freitext |
| Eigene Felder | beliebige Name/Wert-Paare, die Sie brauchen („Kostenstelle“, „VLAN“ …) |

Leeren Sie ein Feld, um es zu löschen. Jede Änderung wird mit **wer, wann, alter Wert → neuer Wert** festgehalten und im
Reiter **Verlauf** der Geräteseite angezeigt (Administratoren sehen auch die globale Seite **Audit-Protokoll**).

## Die Prüfliste

Die Erkennung findet Geräte; nur ein Mensch kann sagen: *„Ja, das gehört hierher.“* Jedes Gerät beginnt als **nicht geprüft**.
Kreuzen Sie im Reiter Geräte **Prüfung nötig** an, um sie zu sehen (die Zahl in Klammern ist ihre Anzahl). Neuankömmlinge tragen außerdem in den
ersten zwei Wochen eine kleine Markierung **neu**.

* Öffnen Sie ein Gerät und drücken Sie **Als bekannt markieren**, oder **Gerät bearbeiten** und speichern (das Speichern markiert es als geprüft).
* Eine ganze Liste akzeptiert? Filtern, dann **Alle angezeigten als bekannt markieren**.
* Von Hand hinzugefügte Geräte zählen als geprüft.

Der Reiter **Befunde** listet die noch wartenden Geräte, und der Reiter **Compliance** misst, wie viel des Registers ein
Mensch angesehen hat, was ein Auditor fragt („Wie gehen Sie mit nicht autorisierten Assets um?“).

## Geräte, die (noch) nicht im Netzwerk sind

**+ Gerät hinzufügen** registriert ein Gerät von Hand, für einen Ersatzlaptop im Schrank, einen ausgeschalteten Rack-Switch oder
ein Gerät, von dem Sie wissen, dass es kommt. Die MAC-Adresse ist optional:

* Mit MAC *übernimmt* DENIS den Eintrag, wenn das Gerät auftaucht, und es wird **nicht** als „neues Gerät“ gemeldet.
* Ohne MAC gibt DENIS ihm eine private Platzhalteradresse (`02:54:42:…`); Sie können später einen neuen Eintrag mit
  der echten MAC anlegen.

Von Hand angelegte Geräte sind als **manuell** markiert. Ein *admin* kann ein Gerät löschen, von Hand angelegt oder
entdeckt, auf das nichts verweist (keine Regel, Ausnahme, Überwachung, Zone oder Segmentierungsrichtlinie nennt es, es
ist nicht als Gateway bestätigt, steht nicht auf der Nicht-anfassen-Liste und ist nicht Teil eines Geräts mit mehreren
Schnittstellen, und keine Durchsetzungsaktion, keine Warnung und kein Ereignis betrifft es); ein entdecktes Gerät, das
erneut gesehen wird, kommt als neues Gerät zurück. Ein Gerät, auf das etwas verweist, wird abgelehnt (`409`, die
Antwort sagt was): Setzen Sie stattdessen seinen Status auf `retired`. Das Gerätefenster bietet einem Administrator
**Löschen** (unter **Mehr**) für jedes Gerät außer dem von DENIS selbst an und zeigt diesen Grund im Dialog, wenn das
Löschen abgelehnt wird. Das Löschen entfernt das Gerät auch aus dem Speicher der laufenden Erkennung, sodass ihr
nächstes Speichern nicht über die fehlende Zeile stolpert.

## Geplante Geräte

Ein bestelltes, aber noch nicht im Netzwerk befindliches Gerät ist ein **geplantes Gerät**: ein eigener Eintrag, getrennt vom Register.
Es ist kein Asset. Es hat keinen Platzhalter für die Hardwareadresse, wird nicht in der Lizenz gezählt, erfüllt keinen Schritt der
Seite Start, löst keine Warnung und keinen Vorfall aus, ist nie das Ziel einer Aktion und setzt nie das „erstmals gesehen“ eines Geräts. Warum: Der
Plan ist, was Sie beabsichtigen, nicht was das Netzwerk zeigt; ein eigener Eintrag hält beides auseinander, und eine Datenbank mit geplanten
Geräten bleibt für die vorige Version lesbar. Alles Folgende ist auch über die API verfügbar: [API](api.md).

**In der Konsole.** Geplante Geräte sind eine zweite Ansicht der Seite **Geräte**: Ein Umschalter aus zwei kompakten Knöpfen, **Im Netzwerk**
und **Geplant** (mit der Anzahl geplanter Geräte), ist in beiden Ansichten das erste Bedienelement in der Werkzeugleiste, neben der Suche.
Die Ansicht **Geplant** hat ein Bedienelement **Gruppe**, **Nach Status** (die Tabelle) oder **Nach erwartetem Datum** (Karten für eine Person, die vor dem
Gerät steht, siehe unten), und eine Standortauswahl, die sie mit der Gerätetabelle teilt. Die Adressen sind `#assets`, `#assets/planned` (nach
Status gruppiert), `#assets/planned/arrivals` (nach erwartetem Datum gruppiert; das war die Adresse des früheren Reiters Arrivals und funktioniert noch),
`#assets/planned/<id>` für einen Eintrag und `#assets/planned/import`. Die Gerätetabelle
listet nie ein geplantes Gerät, und ihre Zahl (`Devices (n)`) enthält nie eines. Ein Administrator, bei dem geplante Geräte auf eine
Entscheidung warten, sieht über der Gerätetabelle eine gedämpfte Zeile, „n geplante Geräte warten auf Ihre Bestätigung“, mit einem Knopf **Anzeigen**; es gibt
kein Abzeichen, weil ein Vorschlag keine Warnung ist.

![Die Ansicht Geplant der Seite Geräte](../../docs/img/planned-devices.png)

![Ein geplantes Gerät mit einem Kandidaten](../../docs/img/planned-device-record.png)

* **Geplant** listet die Einträge mit einer Zusammenfassungszeile („12 geplante Geräte: 10 beobachtet, 1 wartet auf Bestätigung, 1 noch nicht gesehen“),
  einer Suche (Name, Seriennummer, Inventarnummer, Adresse, Referenz), einem Filter nach Status und sortierbaren Spalten; 100 Zeilen je Seite. Ein Status ist
  eine Form und ein Wort: *Geplant*, *Wartet auf Bestätigung* (DENIS hat einen Kandidaten gefunden), *Beobachtet* (verknüpft), *Zurückgezogen*. Ein geplantes
  Gerät, dessen Datum vergangen ist, lautet „Erwartet am {date}, noch nicht gesehen“, in derselben neutralen Darstellung wie jede Zeile: Eine verspätete Lieferung ist kein
  Fehler des Netzwerks. Auf einem Telefon ist die Tabelle eine Liste von Karten.
* **Hinzufügen und bearbeiten.** **+ Geplantes Gerät hinzufügen** (editors) öffnet ein Formular: Standort, Name, Typ, Modell, Besitzer, Abteilung, Standortangabe, woran DENIS
  es erkennen soll (erwartete Hardwareadresse, Seriennummer, Inventarnummer, erwarteter Hostname, erwartete IP-Adresse), das erwartete Datum
  mit dem Schalter für den Hinweis (er braucht ein Datum), Ihre Referenz, Notizen. Geben Sie mindestens eines von Name, Referenz, Seriennummer, Inventarnummer
  oder einer erwarteten Adresse an. Jede Meldung erscheint unter ihrem Feld. **Gerät hinzufügen** in der Gerätetabelle, **ohne Hardwareadresse**
  abgeschickt, legt kein Platzhaltergerät an: Es öffnet dieses Formular mit den Feldern, die beide Formulare teilen, und nennt die, die ein Plan nicht
  behält (Kritikalität, Status, Tags, eigene Felder und Ähnliches), die nach der Verknüpfung am Gerät zu setzen sind. Mit Adresse
  ist **Gerät hinzufügen** unverändert.
* **Der Eintrag** öffnet sich in einem Dialog: der Plan, woher er kam (eingetippt, importiert, über die API erstellt) und, bei einem verknüpften
  Eintrag, das Gerät, mit dem er verknüpft ist, mit einer Tabelle dessen, was der Plan sagt, was das Gerät zeigt (*gleich* oder *abweichend*, in Worten) und
  woher der Wert des Geräts kam; was die Verknüpfung in das Gerät geschrieben hat; und die jetzt bestehenden Unterschiede (angezeigt, nie aufgelöst).
  **Widerrufen** (bei einem geplanten oder wartenden Eintrag) fragt zuerst und kann mit **Wiederherstellen** rückgängig gemacht werden; **Löschen** (ein Administrator, bei einem
  geplanten oder zurückgezogenen Eintrag) sagt, dass es nicht rückgängig gemacht werden kann und dass der ganze Eintrag im Audit-Protokoll bleibt. Bei einem verknüpften Eintrag sind beide
  sichtbar, aber deaktiviert, mit dem Grund „Machen Sie zuerst die Verknüpfung rückgängig.“. Das Gerätefenster eines verknüpften Geräts zeigt „Geplant als: {name}“ und einen
  Knopf zum Plan.
* **Ein Vorschlag** (Standortadministratoren) zeigt den Kandidaten mit derselben Tabelle und, vor den Knöpfen, welche Felder ein „Ja“ in das Gerät
  schreiben würde („wo das Gerät keine hat; nichts, was das Netzwerk zeigte, wird geändert“). **Ja, das ist das Gerät** verknüpft das Paar
  und schließt die anderen Vorschläge des Eintrags; **Nicht dieses Gerät** wird gemerkt und nicht erneut vorgeschlagen. Editors und Leser sehen, wer
  entscheidet, anstelle der Knöpfe. **Mit einem Gerät verknüpfen ...** verknüpft einen Eintrag von Hand: Es listet die freien Geräte des Standorts des Eintrags (höchstens 50,
  durchsuchbar), zeigt den Vergleich mit den Abweichungen zuerst und sagt, was geschrieben wird, bevor Sie bestätigen.
* **Verknüpfung aufheben** (Administratoren) sagt zuerst, was passiert: Der Plan geht auf *Geplant* zurück, welche kopierten Felder zurückgesetzt werden,
  weil sie noch so sind, wie die Verknüpfung sie geschrieben hat, welche bleiben, weil eine Person sie seither geändert hat, und dass DENIS das Paar nicht von selbst
  erneut verknüpfen wird. Danach sagt der Hinweis, was der Server getan hat.
* **Nach erwartetem Datum** ist für eine Person, die mit einem Telefon vor dem Gerät steht: dieselben Einträge als Karten, nach erwartetem Tag gruppiert:
  heute, diese Woche, früher erwartet und noch nicht gesehen, später, ohne Datum, kürzlich beobachtet (die letzten 7 Tage), früher beobachtet und
  zurückgezogen (die letzten zwei Gruppen sind zu Beginn geschlossen). Suche und der Filter **Anzeigen** wirken wie in der Tabelle. **Es ist da: Hardware-Adresse eingeben**
  nimmt die Adresse vom Etikett des Geräts und speichert nur das; DENIS verknüpft das Gerät, wenn es genau diese
  Adresse sieht, und die Karte sagt „Wartet darauf, dass DENIS {address} im Netzwerk sieht …“, bis es das tut. Es gibt keinen Knopf, der ein
  Gerät als angekommen markiert: Der Plan ist nie ein Beleg. Ein Eintrag mit Kandidat zeigt **Prüfen und bestätigen** (ein Administrator) oder sagt,
  dass ein Administrator bestätigt. **Kommt nicht: zurückziehen** ist der Ausweg für einen Eintrag, der nicht ankommen wird.
* **CSV.** **CSV-Vorlage** und **CSV exportieren** laden die Dateien herunter; **CSV importieren ...** (editors) öffnet einen Dialog mit drei Schritten: die
  Datei wählen (über 5 MB wird abgelehnt, bevor etwas gesendet wird), *Vorschau* (Zahlen, dann zuerst die Zeilen, die Aufmerksamkeit brauchen: was
  erstellt, geändert oder unverändert gelassen würde, mit altem und neuem Wert jeder Änderung, noch wird nichts geschrieben), *Anwenden*. Eine Zeile ohne Schlüssel
  wird ausgelassen, sofern Sie nicht **Trotzdem anlegen** dafür wählen (oder für alle solchen Zeilen); jede Wahl erzeugt eine neue Vorschau, weil der
  Digest der Vorschau sie einschließt. Zeilen mit einem Konflikt oder Fehler werden benannt und nicht importiert; der Rest wird angewendet. Hat sich ein geplantes Gerät oder
  die Datei seit der Vorschau geändert, wird nichts importiert, und der Dialog sagt es, mit **Vorschau erneut erstellen**.

Was jede Person tun darf: Leser sehen alles und laden die Vorlage und den Export herunter; editors fügen hinzu, bearbeiten, widerrufen, stellen wieder her und
importieren; Standortadministratoren und Administratoren bestätigen oder verwerfen außerdem einen Vorschlag, verknüpfen von Hand, heben eine Verknüpfung auf und löschen. Ein Bedienelement,
das die Rolle nie verwenden kann, wird nicht gezeichnet; eines, das der Status verbietet, wird deaktiviert mit dem Grund gezeichnet; bei einem Standort, den Sie lesen, aber nicht ändern dürfen,
wird die Antwort des Servers („Sie dürfen diesen Standort lesen, aber nicht ändern.“) an Ort und Stelle angezeigt. Ein API-Token verknüpft, trennt, entscheidet oder
löscht nie.

**Was ein Eintrag enthält.** Einen Namen, einen Typ, einen Besitzer, eine Abteilung, eine Standortangabe, ein Modell, eine Seriennummer, eine Inventarnummer, eine
erwartete Hardwareadresse, eine erwartete IP-Adresse, einen erwarteten Hostnamen, ein erwartetes Datum (`YYYY-MM-DD`), einen Schalter für den
Hinweis „geplant, aber nicht gesehen“, Notizen und eine optionale eigene Referenz (zum Beispiel die Bestellzeile; eindeutig innerhalb eines
Standorts). Jeder Eintrag gehört zu einem Standort und behält ihn. Höchstens 25.000 je Mandant (je Installation, wenn sie keine Mandanten hat).

**Zustände.** `planned` (wartet), `suggested` (DENIS hat einen Kandidaten gefunden, bei dem es nicht sicher sein kann, und fragt eine Person),
`matched` (mit einem Gerät verknüpft), `withdrawn` (es kommt nicht). Ein verknüpfter Eintrag wird erst zurückgezogen oder gelöscht, nachdem die Verknüpfung
aufgehoben ist; nur ein `planned`- oder `withdrawn`-Eintrag wird gelöscht (ein Administrator). „Überfällig“ ist kein Zustand, sondern ein beim Lesen
berechneter Filter: Der Eintrag ist noch `planned` oder `suggested`, sein Hinweis ist an, und seit seinem erwarteten Datum sind 7 Tage
vergangen. Vor dem Datum ist er „geplant für …“, nie ein Fehler.

**Abgleich.** Ein Auftrag (alle 5 Minuten auf dem führenden Knoten und einmal nach jeder Änderung) vergleicht die Einträge eines Standorts mit
den Geräten desselben Standorts, nie über Standorte hinweg:

* Eine **eindeutige Übereinstimmung** wird von selbst verknüpft (`linked_by` ist `auto:mac`): Genau ein Eintrag des Standorts hat die erwartete
  Hardwareadresse, genau ein Gerät des Standorts hat sie, dieses Gerät ist mit keinem anderen Eintrag verknüpft und
  nicht der Treffer eines zweiten (zwei Schnittstellen eines Geräts), das Paar wurde nie abgelehnt, und das Gerät zeigt dort, wo der Plan einen Wert hat, keinen anderen (IP-Adresse, Hostname, Seriennummer,
  Inventarnummer).
* Alles andere ist ein **Vorschlag**, den ein Administrator annimmt oder ablehnt: zwei Einträge für zwei
  Schnittstellen eines Geräts (`mac`, 4.11.0), dieselbe Hardwareadresse mit einem
  abweichenden Wert (`mac_conflict`), eine erwartete IP-Adresse, die jetzt genau ein Gerät hat (`ip`), ein erwarteter
  Hostname (der volle Name, sonst das erste Label, wenn es auf beiden Seiten eindeutig ist, `hostname`), eine
  Seriennummer, die kein Platzhalter ist und der des Geräts entspricht (`serial`), eine Inventarnummer, die der des
  Geräts entspricht (`asset_tag`). Der Vorschlag behält den Wert des Plans, den Wert des Geräts, woher der Wert des
  Geräts kam (beobachtet, vom Gerät angekündigt oder eingetippt), wann, und jeden Wert des Plans, dem das Gerät
  widerspricht (4.10.1, bei jedem dieser Gründe). Ein Eintrag hat höchstens 10 offene Vorschläge.
* Eine lokal verwaltete Hardwareadresse (dazu gehört der Platzhalter `02:54:42:...` eines ohne eine hinzugefügten
  Geräts) oder eine, die ein Administrator als von mehreren Geräten verwendet markiert hat, ist nie ein Beleg. Eine Seriennummer, die ein
  Platzhalter ist (`N/A`, `0000`, ...), nie.
* Ein Gerät, das eindeutig zu einem Plan passt, löst weiterhin die normale Warnung für neue Geräte aus: Der Plan beruhigt die Erkennung nicht.

**Die Verknüpfung.** Sie ändert keine Netzwerkdaten: Adressen, Namen, Verlauf, Baselines und Warnungen des Geräts bleiben, wie das Netzwerk
sie erzeugt hat. Die eingetragenen Felder des Plans (Name, Typ, Besitzer, Abteilung, Standort, Modell, Seriennummer, Inventarnummer) werden
**nur dort** in das Gerät kopiert, **wo das Feld des Geräts leer ist**: Was eine Person am Gerät eingetippt hat, wird nie überschrieben.
Jedes kopierte Feld wird mit seinem vorherigen Wert aufgeführt. Ein Unterschied bleibt sichtbar und wird nicht aufgelöst. Der Verlauf des Geräts
zeigt die Verknüpfung wie jede Änderung (wer: die Person oder `planned-match`).

**Der Rückweg.** Ein Administrator hebt eine Verknüpfung auf: Der Eintrag geht auf `planned` zurück, das Paar wird gemerkt (der Auftrag verknüpft
es nie wieder von selbst; eine Person kann es noch), und jedes kopierte Feld, das noch so ist, wie die Verknüpfung es geschrieben hat, wird zurückgesetzt. Ein Feld,
das jemand seither geändert hat, bleibt unberührt und wird in der Antwort genannt. Wird das verknüpfte Gerät gelöscht, geht der Eintrag von
selbst auf `planned` zurück (nichts zurückzusetzen).

**Der Hinweis „geplant, aber nicht gesehen“.** Ist der Hinweis eingeschaltet, löst ein Eintrag, der noch `planned` oder `suggested` ist, sobald sein
erwartetes Datum und 7 Tage vergangen sind, einen Hinweis in der Glocke aus (editors und Administratoren an seinem Standort; nie eine Warnung); ein Klick darauf öffnet den Eintrag (`#assets/planned/<uid>`).
Er wird (nur in der Glocke) geschlossen, wenn der Eintrag verknüpft, zurückgezogen oder gelöscht wird oder sich sein Datum ändert. Daten zählen in Tagen nach
UTC, sodass um Mitternacht der Hinweis für einen Standort weit von UTC bis zu einen Tag früher oder später kommen kann.

**Welche Geräte und Seriennummern zählen.** Ein Gerät, das nie im Netzwerk gesehen wurde (ein von Hand hinzugefügtes Gerät, `last seen`
leer), wird nie durch eine eindeutige Übereinstimmung verknüpft; es kann trotzdem über seine Adresse, seinen Namen, seine Seriennummer oder Inventarnummer vorgeschlagen werden. Die
Seriennummern eines Geräts sind die, die eine Person in seine Felder eingetippt hat, und die, die ein Switch oder Connector für das
Gerät gemeldet hat, an das er gebunden ist (über einen authentifizierten Kanal oder durch eigene Angabe eines Administrators); der Vorschlag sagt, welche.
Eine vom Gerät gemeldete Seriennummer, die von der des Plans abweicht, macht aus einer eindeutigen Übereinstimmung einen Vorschlag. Eine verknüpfte Zeile, die
zu einer Schnittstelle eines anderen Geräts wird (die Identitätsregeln oder eine Zusammenführung), nimmt die Verknüpfung zum neuen Gerät mit.

**CSV: Vorlage, Export, Vorschau, Anwenden, erneut importieren.** `GET /api/planned-devices/template.csv` ist die Kopfzeile
(`uid, external_ref, site, name, type, owner, department, location, model, serial, asset_tag, expected_mac, expected_ip,
expected_hostname, expected_date, notice, notes`, durch Kommas getrennt, UTF-8); füllen Sie sie mit einer Zeile je Gerät aus. Der Export
(`export.csv`) hat dieselben Spalten, enthält Ihre Einträge und lässt sich ohne Änderung zurückimportieren. Ein Import besteht aus zwei Schritten. Die
**Vorschau** sagt je Zeile, was passieren würde: *create*, *update* (mit den Feldern und ihren alten und neuen Werten),
*unchanged*, *needs a decision* oder *error*, und gibt einen Digest; sie ändert nichts, und DENIS behält nichts davon. Das
**Anwenden** sendet dieselbe Datei mit diesem Digest und schreibt alles in einer Transaktion; hat sich ein geplantes Gerät oder die Datei
seit der Vorschau geändert, antwortet es `planned_import_preview_stale` und schreibt nichts, und Sie erstellen erneut eine Vorschau. Zeilen, die
eine Entscheidung brauchen oder einen Fehler haben, werden ausgelassen; der Rest wird angewendet.

*Erneutes Importieren ändert nichts zweimal.* Eine Zeile benennt ihren Eintrag über `uid`, sonst über Ihre Referenz
(`external_ref`), sonst über die Seriennummer (ein Platzhalter wie `N/A` zählt nicht), sonst über die Inventarnummer,
jeweils innerhalb des Standorts der Zeile. Dieselbe zweimal importierte Datei erzeugt also keine Duplikate, und eine
geänderte Zelle aktualisiert nur dieses Feld. Eine leere Zelle löscht nie ein Feld (löschen Sie es im Eintrag selbst),
und eine in der Datei fehlende Spalte ändert nichts. Jeder Schlüssel, den eine Zeile trägt, muss übereinstimmen: Eine
neue Referenz mit einer Seriennummer oder Inventarnummer, die schon zu einem Eintrag gehört, braucht eine Entscheidung
(es wäre ein zweiter Eintrag desselben Geräts). Eine Zeile ohne einen dieser Schlüssel würde bei jedem Import erneut
hinzugefügt: Sie braucht eine Entscheidung, und Sie können für alle solchen Zeilen oder für benannte „Trotzdem
anlegen“ wählen. Zwei Zeilen für einen Eintrag oder eine Seriennummer oder ein Tag, die sich zwei Einträge des
Standorts teilen, brauchen ebenfalls eine Entscheidung (geben Sie die `uid` an). Eine `uid`, die DENIS nicht kennt
oder die zu einem Standort gehört, den Sie nicht ändern dürfen, ist ein Fehler, mit derselben Antwort für beides. Die
Spalte site nimmt `local`, einen Standortnamen oder eine Standort-ID; eine leere Standortzelle bedeutet den lokalen
Standort (eine Zeile mit `uid` behält den Standort des Eintrags), sodass jemand, der den lokalen Standort nicht lesen
darf, sie ausfüllen muss. Sie importieren nur in Standorte, die Sie ändern dürfen; eine Zeile, die an einem Standort,
den Sie nur lesen dürfen, nichts ändert, ist einfach *unchanged*. Höchstens 5.000 Zeilen (und 64 Zellen je Zeile, 5
MiB) je Datei und 25.000 geplante Geräte je Mandant; die Zeilennummer ist die Zeile, die eine Tabellenkalkulation
anzeigt (leere Zeilen zählen mit). Zellen, die eine Tabellenkalkulation als Formel ausführen würde (beginnend mit `=`,
`+`, `-` oder `@`), werden mit einem vorangestellten Apostroph exportiert, den der Import wieder entfernt. Ein Import
wird als eine Zeile `planned.import` mit Zahlen und Digests im Audit erfasst, nie mit dem Inhalt, und weckt den
Abgleich. So erstellte Einträge haben die Herkunft `csv`. Der vorhandene **CSV importieren** der Geräte (er braucht
eine Spalte `mac`) ist unverändert.

## Adressen Ihrer Netze

*Netzwerk → Adressen* (4.10.0) zeigt für jedes Netz, das DENIS überwacht, mit welchen Adressen kürzlich ein Gerät gesehen wurde und welche
ohne Eintrag sind. Es ist ein Lesen dessen, was DENIS gespeichert hat: Nichts wird ins Netzwerk gesendet, nichts zugewiesen oder reserviert, und DENIS
liest keinen DHCP-Server. Jede angemeldete Person sieht die Netze der Standorte, die sie lesen darf.

**Was „ohne Eintrag“ bedeutet.** Eine Adresse ist *ohne Eintrag*, wenn DENIS in den letzten N
Tagen (30, sofern Sie nicht 7, 90 oder 365 wählen) keine Sichtung eines Geräts mit ihr gespeichert hat. Es bedeutet **nicht**, dass niemand sie verwendet. DENIS hört zu, also bleibt eine Adresse ohne
Eintrag, wenn ihr Gerät ausgeschaltet ist oder dort, wo DENIS es hören kann, nichts sagt, wenn es hinter einem Router sitzt oder wenn jemand
das Gerät aus dem Register entfernt hat. Prüfen Sie eine Adresse, bevor Sie sie einem Gerät geben. Die Liste unterscheidet drei Arten:

| Status | Bedeutung |
|---|---|
| Davor gesehen | ein Gerät wurde damit gesehen, aber vor längerer Zeit; Zeit und Gerät werden angezeigt |
| Geplant, nicht gesehen | keine Sichtung ist gespeichert, und ein noch nicht verknüpftes [geplantes Gerät](#geplante-geräte) erwartet sie |
| Kein Eintrag | gar nichts ist darüber gespeichert; benachbarte Adressen dieser Art sind eine Zeile |

**Wann DENIS „Nicht feststellbar“ sagt.** Dann kann es nicht einmal „seit N Tagen nicht gesehen“ sagen, und der Grund steht neben dem Netz:

* in dieser Zeit wurde in dem Netz kein Gerät gesehen, also hört DENIS es wahrscheinlich nicht;
* die Aufzeichnung ist jünger als die gewählten Tage: DENIS oder die Überwachung dieses Netzes begann später, oder seine ältesten Geräte wurden
  entfernt. Der Beginn ist die früheste noch gespeicherte Sichtung in diesem Netz, er kann also nur zu spät sein, nie zu früh;
* DENIS war in dieser Zeit mehr als 24 Stunden ausgeschaltet oder hat so lange gar kein Paket gehört (die eigenen Netze dieser
  Installation; höchstens die letzten 90 Tage);
* eine Erfassungsschnittstelle funktioniert nicht, der Agent meldet sich nicht, oder seit 24 Stunden wurde kein Gerät des ganzen Standorts gesehen;
* ein Gerät in dem Netz hat in dieser Zeit mehr als etwa 20 Adressen verwendet: DENIS behält die letzten 20 jedes Geräts;
* der Standort hält fast so viele Geräte, wie DENIS behält (45.000 von 50.000);
* IPv6: Ein Netz hat zu viele Adressen, um sie zu zählen, daher werden nur die gesehenen aufgeführt.

Ein Netz, das DENIS nur über gespiegelten Verkehr sieht, ist als solches markiert: Hinter einem Router sieht DENIS die Hardwareadresse des Routers
und kann die Geräte verpassen. Was DENIS hier nicht bemerken kann: Tage mitten im
Zeitraum, an denen ein Agent nicht lief.

**Die Zahlen.** *Adressen* ist, was Geräte in dem Netz haben können (IPv4 ohne die Netz- und die Broadcast-Adresse). Es ist die Summe
von *Gesehen* und *Ohne Eintrag*. Zwei mit einer Adresse gesehene Geräte zählen als eine Adresse; beide werden aufgeführt, das neueste zuerst. Überlappende
Netze werden jeweils für sich gezählt. Ein Gerät, das Ihre Lizenz nicht auflistet, wird ohne Namen mitgezählt, sodass seine Adresse nicht
ungenutzt aussieht. Die Netze sind die aus Einstellungen, Erfassung und, bei einem entfernten Standort, das Netz, das sein Agent meldet.

Dasselbe steht in der [API](api.md): `GET /api/network/addresses` und `GET /api/network/addresses/list`.

## Lebenszyklus und Status

* Geräte mit einer **Garantie**, die abgelaufen ist oder innerhalb von 60 Tagen abläuft, werden im Bericht unter
  *Lifecycle: needs attention* aufgeführt, und die Geräteseite zeigt einen Countdown.
* Ein Gerät mit Status **verloren** oder **gestohlen** wird im selben Abschnitt aufgeführt.
* Ausgemusterte Geräte und Ersatzgeräte werden als offline erwartet und lösen nie Warnungen „verstummt“ aus.

## Die Liste gruppieren und filtern

**Gruppieren nach** (oben im Reiter Geräte) teilt die Liste in Abschnitte nach **Typ**, **Standort** oder **Besitzer**,
jeweils mit Anzahl; Geräte ohne Eintrag in diesem Feld landen am Ende in einer Gruppe „nicht gesetzt“. **Filter**
kombiniert mehrere Bedingungen gleichzeitig — Typ, Standort, Hersteller und Besitzer (wählen Sie aus dem, was tatsächlich in Ihrem
Register steht) plus eine Teilzeichenfolge der Betriebssystem-Vermutung — sodass „Typ ist Computer, Standort ist Office 11, Betriebssystem enthält Unix“ genau
darauf einschränkt. Beides ist je Browser und ändert nur, was *angezeigt* wird; **Devices CSV** exportiert immer alles.

**Zuerst gesehen {from} – {to}**: Ein Balken von **Neue Geräte** in der Übersicht öffnet die Liste, beschränkt auf die in diesem
Zeitraum erstmals gesehenen Geräte, mit einem Chip, der das sagt; **×** auf dem Chip zeigt wieder die ganze Liste. Dieselbe Liste hat eine eigene Adresse,
`#assets/first/<from>-<to>` (Unix-Sekunden, das Ende nicht eingeschlossen), sodass sie als Lesezeichen gespeichert oder an einen Kollegen gesendet werden kann. Ein
seither gelöschtes oder zusammengeführtes Gerät ist weder im Balken noch in der Liste.

In einem großen Netzwerk wird die Liste verzögert gerendert: Ab einigen hundert Geräten laufen Filtern, Sortieren und Gruppieren weiterhin
über jedes Gerät, aber nur die Zeilen in der Nähe Ihrer Scroll-Position werden tatsächlich gezeichnet, sodass die Tabelle auch
mit Tausenden Geräten flüssig bleibt. Kleinere Netze sehen aus und verhalten sich genau wie bisher.

## CSV-Export und -Import

**Devices CSV** (ein Knopf im Reiter Geräte, neben **CSV importieren**) exportiert jedes Gerät, entdeckte und eingetragene
Spalten zusammen, unabhängig von einer gerade angewendeten Gruppierung oder Filterung.
Die Spalte `ipv6` listet die IPv6-Adressen des Geräts (neueste zuerst, durch Semikolons getrennt); sie ist leer, sofern DENIS nicht mit `--ipv6` läuft, und der Import ignoriert sie.

So **bearbeiten Sie in einer Tabellenkalkulation und importieren zurück**:

1. Exportieren, in Excel/LibreOffice/Google Sheets öffnen, die bearbeitbaren Spalten bearbeiten (`display_name`, `asset_tag`,
   `serial_number`, `owner`, `location`, `warranty_expires`, `tags`, `custom.<name>` …).
2. Als CSV speichern und auf **CSV importieren** klicken (Rolle *editor*).

Regeln:

* Die Spalte **`mac`** identifiziert das Gerät; sie ist erforderlich. Unbekannte MACs erzeugen manuelle Geräte.
* **Leere Zellen ändern nichts.** Um einen Wert zu löschen, verwenden Sie das Bearbeitungsformular.
* Spalten, die die Erkennung beschreiben (`ip`, `vendor`, `risk_score`, …), dürfen in der Datei bleiben; sie werden ignoriert.
* **`site`** ist optional: `local`, ein Standortname oder eine Standort-ID (ein Export schreibt den Namen). Er wählt das Gerät, wenn
  dieselbe MAC an mehreren Standorten bekannt ist (ohne ihn wird eine solche Zeile abgelehnt), und setzt den Standort eines neuen manuellen
  Eintrags (ohne ihn den lokalen Standort). Ein unbekannter Standort oder ein Name, den zwei Standorte teilen, ist ein Zeilenfehler. Jede Zeile wird
  gegen Ihren Zugriff auf ihren Standort geprüft: Eine Zeile für einen Standort, den Sie nur lesen dürfen, wird mit ihrem eigenen Fehler abgelehnt, und
  die anderen Zeilen werden trotzdem angewendet.
* `tags` werden durch `;` getrennt. Eigene Felder verwenden das Präfix `custom.` und behalten ihre Groß- und Kleinschreibung.
* Daten sind `YYYY-MM-DD`. `status`, `criticality`, `icon`, `purdue_level` müssen gültige Werte sein.
* Die Datei muss ≤ 5 MB und ≤ 5000 Zeilen haben. Eine Zusammenfassung zeigt, wie viele Zeilen erstellt, aktualisiert, unverändert
  gelassen wurden und welche Zeilen Probleme hatten (mit dem Grund). Gute Zeilen werden trotzdem angewendet.
* Seit 4.11.0 ist eine Zeile mit mehr Werten als Spalten ein Fehler (setzen Sie einen Wert, der ein Komma enthält, in Anführungszeichen; leere
  Zellen am Ende einer Zeile zählen nicht), und eine Datei, in der dieselbe Spalte zweimal vorkommt, wird abgelehnt.
* Dieselbe Datei zweimal zu importieren, ändert nichts.

**Sicherheit:** Namen kommen aus dem Netzwerk und können Formeln enthalten. In Exporten werden Zellen, die mit `=`, `+`,
`-` oder `@` beginnen, mit einem Apostroph versehen, sodass eine Tabellenkalkulation sie nicht ausführt; der Import entfernt ihn wieder.

## Suchen

Das Filterfeld im Reiter Geräte durchsucht IP, MAC, Name, Hersteller, Typ, Betriebssystem, Ports, Standort **und** Besitzer, Seriennummer,
Inventarnummer, Standortangabe, Abteilung, Zone, Status und Tags.

Um herauszufinden, **welches Gerät zu einem bestimmten Zeitpunkt eine Adresse hatte**, geben Sie die Adresse, ein `@` und die Zeit in dasselbe Feld ein:
`10.0.20.15 @ 2026-10-21 14:02` (Ihre Ortszeit). DENIS listet jedes Gerät, das die Adresse innerhalb von fünf Minuten um
diese Zeit verwendet hat, mit dem Zeitfenster, in dem jedes sie hatte, dem Switch-Port, an dem es damals gesehen wurde, und den Geräten, die sie
danach verwendeten. Werden mehrere Geräte aufgeführt (ein gewanderter DHCP-Lease), vergleichen Sie die Zeitfenster: DENIS wählt nie eines
für Sie aus. Ein Gerät, das Verkehr für andere weiterleitet (ein Router, eine Firewall), ist markiert, weil die Adresse zu
einer Maschine dahinter gehören kann.

## Der Reiter Verlauf

Seit 4.8.0 ist der Verlauf eines Geräts ein Abschnitt des großen Gerätefensters, kein Reiter eines Seitenpanels. Diese Überschrift bleibt,
damit ältere Links weiter funktionieren; der Text steht unter [Der Abschnitt Verlauf](#der-abschnitt-verlauf).

## Der Abschnitt Verlauf

Der Abschnitt **Verlauf** eines Geräts (der sechste in der Liste des Fensters, Adresse `#device/<id>/history`) stellt alles, was DENIS über das Gerät weiß, in eine Liste, neueste zuerst, 200 Einträge je
Seite („Ältere Einträge anzeigen“ liest die nächste Seite). Er liest die Tabellen, die DENIS bereits führt, und speichert nichts Neues:

![Der Abschnitt Verlauf eines Geräts](../../docs/img/device-timeline.png)

| Gruppe | Was sie zeigt | Woher es kommt |
|---|---|---|
| Adressen | eine Adresse wurde erstmals verwendet, zuletzt gesehen | der IPv4- und IPv6-Verlauf des Geräts |
| Port und VLAN | der Switch-Port, an dem es gesehen wurde, Wechsel, VLAN-Änderungen | die Switch-Porttabellen und das Änderungsprotokoll |
| Kontakte | erster Kontakt mit einer Gegenstelle (einmal je Tag und je Gegengerät), erstmals kontaktiert von | die Verkehrsbeziehungen |
| Warnungen und Ereignisse | Warnungen, leise Warnungen, andere Ereignisse, Änderungen des Fingerabdrucks | Ereignisse |
| Vorfälle | ein für das Gerät eröffneter Vorfall | Vorfälle |
| Reaktionen | was DENIS oder eine Person am Gerät getan hat und jeder Schritt | das Durchsetzungsjournal |
| Identität | verknüpfte Schnittstellen, zusammengeführte Kopien, Vorschläge und was entschieden wurde | Geräteverknüpfungen, Zusammenführungen, Vorschläge |
| Änderungen | Bearbeitungen, Bestätigungen und andere Zustandsänderungen | das Audit-Protokoll und das Entscheidungsprotokoll |

Jeder Eintrag sagt, woher er kommt (ein Sensor, ein Switch, ein Connector, eine Person, DENIS) und woher DENIS es weiß
(beobachtet, von einem anderen System gemeldet, abgeleitet, eingetragen oder entschieden). Ein Gerät aus mehreren Schnittstellen zeigt den
Verlauf aller. Ein Gerät an einem Standort, den Sie nicht lesen dürfen, wird nicht gefunden, und eine Gegenstelle oder ein vorgeschlagener Partner an einem solchen
Standort wird aus den Einträgen ausgelassen, wie überall sonst. Die Filterknöpfe und die Zeitraumauswahl schränken die Liste ein.

Ereignisse, Warnungen und Portbewegungen, die älter als die Aufbewahrungsfrist sind (Einstellungen → Daten → Datenaufbewahrung, 90 Tage, sofern Sie
sie nicht geändert haben), werden gelöscht, und der Abschnitt sagt das am Ende der Liste. Adressen, „erstmals gesehen“ und „zuletzt gesehen“ werden nie gelöscht.
Bei einem Gerät mit mehr als 2.000 Verkehrsbeziehungen oder 500 Bearbeitungen liest der Abschnitt die neuesten davon und sagt, dass
einige ältere womöglich nicht aufgeführt sind.
Nicht in der Liste: Änderungen des Hostnamens und Änderungen der Antwort auf „verwaltet irgendetwas dieses Gerät“, die DENIS nicht
speichert.

## Details aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen standen. Die Konsole zeigt eine kurze Fassung hinter dem kleinen (i)-Knopf nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Wer seit Beginn seiner Verkehrs-Baseline am meisten gesendet und empfangen hat — eine Live-Rangliste, kein Diagramm über die Zeit. Das Gateway und dieser Überwachungsrechner werden automatisch ausgelassen; klicken Sie bei einem Gerät auf ×, um es auch aus diesen drei Listen auszublenden.
* Gleicht die eigene Erkennung von DENIS mit dem aus diesen Quellen geholten Inventar ab — nach Hostname zugeordnet, als zusätzlicher Kontext angezeigt, nie zurückgeschrieben und nie verwendet, um die eigene per Fingerabdruck erkannte Identität eines Geräts zu überschreiben.

<!-- source-sha256: 1252202325cf8551e4308c97e419f8740b8a8fa9066fceb668a54dd79098c4de -->
