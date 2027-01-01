# Abdeckung der Kontrollen und Verlauf der Sicherheitslage

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/coverage.md).*

**Befunde → Abdeckung** zeigt, welche Ihrer Geräte Ihre Verwaltungs-, Verzeichnis-, Scan- und
Endpunktschutz-Werkzeuge kennen, zugeordnet nach Name oder Adresse. **Befunde → Sicherheitslage** hält die
Zahlen, die DENIS ohnehin anderswo zeigt, einmal am Tag fest, sodass Sie sehen, ob sich die Lage verbessert,
und lässt einen Administrator für jede davon ein Ziel setzen.

DENIS installiert keine Agenten, prüft nicht, ob ein Endpunktschutzprodukt tatsächlich funktioniert,
und entscheidet Ihre Richtlinie nicht. Es zeigt, wo die Werkzeuge, für die Sie ohnehin bezahlen, nicht hinreichen, und es
sagt ausdrücklich, wann es das nicht feststellen kann. Diese Unterscheidung ist der Sinn der ganzen Seite:

* **Nicht verwaltet** bedeutet: DENIS hat dieses Gerät in dem Werkzeug gesucht und nicht gefunden. Die Zelle
  sagt immer, wonach gesucht wurde: „No device called reception-pc in Intune (synced 3 hours ago)“.
* **Keine Zuordnung** bedeutet: DENIS hatte nichts, womit es das Gerät suchen konnte (kein brauchbarer Name, keine Adresse). Das ist
  *keine* Lücke und löst nie einen Befund über eine fehlende Kontrolle aus; es ist etwas, das Sie in Ihren
  Einträgen korrigieren sollten.

Jede Integration, auf der diese Seite beruht, ist **experimentell** (siehe das Kennzeichen *Experimentell* auf jeder
Quellenkarte). Was geprüft wurde und wogegen, steht unter [was verifiziert wurde](nac/validation.md).

## Kontrollen und Quellen

| Kontrolle | Beantwortet von | Abgedeckt, wenn der passende Eintrag… | Fehlerhaft, wenn… | Gilt für |
|---|---|---|---|---|
| **MDM** | Intune, Jamf Pro | existiert und aktuell ist | Intune es als nicht konform meldet (ein Gerät, das Intune noch nicht beurteilt hat oder das in seiner Karenzzeit ist, zählt nicht) | Computer, Laptops, Mini-PCs, Thin Clients, Telefone, Tablets |
| **Verzeichnis** | Entra ID, Active Directory | existiert und aktuell ist | der Entra-Eintrag nur *registriert*, nicht beigetreten ist | Computer, Laptops, Mini-PCs, Thin Clients, Server, virtuelle Maschinen, Datenbankserver, Hypervisoren |
| **Schwachstellen-Scan** | Nessus / Tenable.io | der Scanner einen aktuellen Scan der Adresse des Geräts hat, auch einen, der nichts gefunden hat (4.11.0) | der neueste Scan älter als die Grenze ist (standardmäßig 30 Tage) | jedes Gerät mit Adresse, außer Industriegeräten (unten) |
| **Endpunktschutz (EDR)** | Microsoft Defender for Endpoint | existiert, aktuell und onboarded ist | der Sensor nicht aktiv ist | Computer, Laptops, Mini-PCs, Thin Clients, Server, virtuelle Maschinen, Datenbankserver |

Cloud-Inventar (Azure, AWS, GCP) wird als Kontext am Gerät gezeigt, ist aber keine Kontrolle. Besitzer
und Prüfstatus eines Geräts bleiben Befunde (`critical_no_owner`, `unreviewed`), keine Matrixspalten.

**Defender und die gemeinsame Anmeldung (4.10.1).** Wenn der Defender-Import die Anmeldung der Entra-ID-Quelle
benutzt, muss seine API-Adresse ein Microsoft-Defender-Host sein (`*.securitycenter.microsoft.com`,
`*.security.microsoft.com` oder dieselben Namen unter `microsoft.us`); eine gespeicherte Einstellung mit einer anderen
Adresse synchronisiert nicht mehr und sagt das auch. Mit eigenen Zugangsdaten darf jede `https://`-Adresse verwendet
werden.

**Wie die Importe laufen (4.5.0).** Jeder Import (Active Directory, Jamf Pro, Defender for Endpoint, Azure, AWS, GCP und
seit 4.6.2 auch der Import Entra ID / Intune, ebenfalls für *Jetzt synchronisieren* und nur auf dem HA-Leader)
führt den Datensatz seines letzten Laufs: wann er zuletzt versucht wurde, wann er zuletzt gelang, sein letzter Fehler und wie viele Läufe in
Folge fehlgeschlagen sind. Die Einstellungs-API des Imports gibt ihn zurück (`last_run`, siehe [API](api.md)), sodass eine ständig fehlschlagende Synchronisierung
sichtbar ist und nicht nur im Serverprotokoll. Es läuft immer nur eine Synchronisierung einer Quelle; ein *Jetzt synchronisieren*, während die geplante läuft, antwortet
„A sync of this source is already running“. Die geplante Synchronisierung ist ein Intervall nach dem letzten guten Lauf fällig, auch wenn
dieser Lauf nichts fand (früher startete sie jede Stunde erneut), und wird nach einem Fehlschlag bei der nächsten stündlichen Prüfung erneut versucht.
Sie läuft nur auf dem HA-Leader. Eine Auflistung, die vorzeitig endet, wird nicht als vollständig genommen: Einer Seite ohne Zeilen, die
trotzdem eine nächste Seite nennt, wird gefolgt; eine Auflistung länger als die Seitengrenze, eine leere Jamf-Seite vor der gemeldeten Gesamtzahl
und ein Link zur nächsten Seite an eine andere Adresse als die konfigurierte beenden die Synchronisierung mit einem Fehler, und nichts aus dieser Quelle
wird importiert oder entfernt. Die Jamf-Serveradresse muss `https://` sein, und eine GCP-Schlüsseldatei muss Googles eigenen
Token-Endpunkt `https://…googleapis.com` nennen. Seit 4.6.2 wird die Active-Directory-Suche seitenweise ausgeführt (500 Objekte pro Seite), sodass eine
Domäne mit mehr Computern, als der Domänencontroller in einer Antwort liefert (standardmäßig 1.000), importiert wird; mehr
als 200.000 Computerobjekte unter dem Basis-DN beenden die Synchronisierung mit einem Fehler. Seit 4.7.0 wird eine `ldap://`-Adresse (nicht
`ldaps://`) mit einer Warnung in der Konsole akzeptiert: Das Bind-Passwort geht bei jeder Synchronisierung im Klartext über das Netzwerk. Die
Einstellung **Ich akzeptiere eine unverschlüsselte ldap://-Adresse** blendet nur diese Warnung aus; sie ändert sonst nichts. Die Importe schreiben die gemeinsame Tabelle nacheinander,
sodass ein Import nie Zeilen entfernt, die ein anderer in diesem Moment speichert.

Eine Quelle verwaltet nur manche Plattformen: Jamf Apple; Active Directory Windows; Defender alles außer
Android. DENIS liest die Plattform aus seiner Vermutung zum Betriebssystem (oder der von Ihnen eingetragenen).
Ist die Plattform bekannt und kein für die Kontrolle eingeschaltetes Werkzeug verwaltet sie, steht in der Zelle
**Aus**, nicht Nicht verwaltet. Ist die Plattform unbekannt, zählt jedes Werkzeug.

Außerhalb der Matrix stehen der eigene Host von DENIS, zusammengeführte Duplikate und Geräte mit dem Status
*retired*, *lost* oder *stolen*.

## Die neun Zustände einer Zelle

In dieser Reihenfolge beurteilt; der erste zutreffende gewinnt.

| Zustand | Bedeutung |
|---|---|
| **entfällt** | die Kontrolle gilt für diese Geräteart nicht (eine Kamera hat kein MDM) |
| **Aus** | kein Werkzeug für diese Kontrolle ist eingeschaltet, oder keines verwaltet die Plattform dieses Geräts |
| **Unbekannt** | jedes eingeschaltete Werkzeug der Kontrolle ist veraltet (seit dem doppelten Intervall plus einer Stunde nichts synchronisiert) oder wurde nie synchronisiert. Die Zelle sagt, seit wann. Beim Scannen auch, wenn der Scanner das Gerät hat, aber kein Datum des Scans nennt (4.11.0): Dasselbe Ergebnis erneut zu importieren macht den Scan nicht aktuell |
| **Abgedeckt** | ein aktuelles Werkzeug hat einen Eintrag, der zum Gerät passt |
| **Fehlerhaft** | abgedeckt, aber das Werkzeug sagt, dass etwas nicht stimmt (siehe Tabelle oben). Wo mehrere Werkzeuge passen (Intune und Jamf), gewinnt jedes Abgedeckt |
| **Ausgenommen** | ein Administrator hat das Risiko des Befunds akzeptiert, den diese Zelle auslösen würde, deshalb wird die Zelle so gezeigt und separat gezählt |
| **Mehrdeutig** | der Name, unter dem das Gerät bekannt ist, passt in mindestens einem aktuellen Werkzeug zu mehr als einem Gerät oder Eintrag, deshalb wurde er keinem zugeordnet |
| **Keine Zuordnung** | das Gerät hat keinen brauchbaren Namen (nur einen automatischen, eine UUID, `localhost`, einen Herstellerstandard) und keine Adresse, um es nachzuschlagen |
| **Nicht verwaltet** | DENIS konnte das Gerät nachschlagen, und kein Eintrag passte |

Der **Abdeckungsprozentsatz** einer Kontrolle ist abgedeckt ÷ (abgedeckt + fehlerhaft + nicht verwaltet). Keine Zuordnung,
mehrdeutig, unbekannt, ausgenommen und entfällt liegen außerhalb und werden daneben gezeigt, nie verborgen: Die Zahl gilt
für das, was geprüft werden konnte.

Industriegeräte (OT) lesen sich beim Scannen als **entfällt**, sofern ein Administrator nicht *Industrielle
(OT-)Geräte beim Schwachstellen-Scan mitzählen* unter *Abdeckungs-Einstellungen* auf der Seite Abdeckung anhakt: Aktives
Scannen kann empfindliche Steuerungen stören. Dasselbe Kästchen legt fest, wie alt ein Scan sein darf (1 bis 365 Tage).

## Wie ein Gerät einem Eintrag zugeordnet wird

Eine Zuordnung bedient die Abdeckungsansicht und jeden Import, sodass die CMDB-Seite, das Gerätepanel und die
Matrix übereinstimmen. Die erste Regel, die entscheidet, gewinnt:

1. **Adresse** (bei Einträgen mit Adresse, etwa einem Scanner-Host): Genau ein Gerät hat sie derzeit.
   Defender-Einträge sind seit 4.10.1 anders: Ihre Adresse ist die, an der der Computer zuletzt war, vielleicht ein
   Heimnetz. Deshalb entscheiden zuerst ihre Namen, und die Adresse zählt nur, wenn kein Name ein Gerät findet und
   Defender den Computer dort innerhalb des letzten Tages gesehen hat.
2. **Vollständiger Name**, exakt (Groß-/Kleinschreibung und ein abschließender Punkt ignoriert): genau ein Gerät und genau ein Eintrag in diesem Werkzeug.
3. **Kurzname**: das erste Label eines Namens (`reception-pc` aus `reception-pc.contoso.local`), wenn er
   von genau einem Gerät und einem Eintrag getragen wird. Eine so entstandene Zuordnung ist mit „nach Kurzname zugeordnet“ beschriftet.
   Active Directory speichert vollqualifizierte Namen, während DHCP meist den kurzen ankündigt, sodass
   eine AD-Quelle ohne diese Regel fast nie passen würde.
4. Ein von mehreren Geräten oder Einträgen getragener Name ist **mehrdeutig**, und der Eintrag passt zu keinem davon.
5. Sonst keine Zuordnung.

Nichts ist unscharf: keine Editierdistanz, kein Teilstring, kein Präfix über das erste Label hinaus. Die Namen eines Geräts
sind die, die es ankündigt (DHCP, mDNS), und zuletzt der im Register eingetragene Name. Ein in das Register
getippter Name ist nie die einzige Grundlage für „Nicht verwaltet“: Ein Gerät, das keinen eigenen Namen ankündigt,
liest sich als Keine Zuordnung. Einträge, die auf kein Gerät passen, stehen unter **In Ihren Werkzeugen, von DENIS nicht gesehen**
(für Benutzer, die jeden Standort sehen dürfen); sie sind oft legitim (ein abwesender Laptop, ein Netzwerk, das DENIS
nicht überwacht) und werden nie als Lücken gezählt.

## Von keinem Werkzeug verwaltet

Die Frage, die ein Sicherheitsverantwortlicher zuerst stellt: *Was ist in meinem Netzwerk, das nichts verwaltet?* Unter Geräte beantwortet die
Schaltfläche **von keinem Werkzeug verwaltet** (und eine Kachel auf der Übersicht und der erste Schritt des Einrichtungsassistenten) sie
aus dem, was DENIS schon weiß. Vom Netzwerk oder Ihren Werkzeugen wird nichts Neues verlangt.

![Von keinem Werkzeug verwaltet](../../docs/img/not-managed.png)

Jedes Gerät bekommt eine von fünf Antworten, hergeleitet aus seinen Zellen und dem, was es sonst verwaltet:

| Antwort | Was sie bedeutet |
|---|---|
| **Verwaltet** | Eine Kontrolle hat das Gerät (abgedeckt, oder ein Werkzeug meldet ein Problem damit), oder jemand hat es von Hand erfasst, oder DENIS liest es selbst über einen Switch oder Konnektor, der in den letzten 7 Tagen geantwortet hat. |
| **Nicht verwaltet** | Jede Kontrolle, die gefragt werden konnte, wurde gefragt, und das Gerät ist nicht dort. Mindestens eine Kontrolle hat es gesucht und nicht gefunden, und keine der anderen konnte nicht suchen. |
| **Nicht feststellbar** | Mindestens eine Kontrolle konnte nicht suchen (kein brauchbarer Name, ein mit einem anderen Gerät geteilter Name, eine veraltete Quelle), oder ein mit dem Gerät verbundener Switch oder Konnektor wurde länger nicht gelesen. DENIS nennt das nie verwaltet und nie „nicht verwaltet“. Es wird so groß wie „nicht verwaltet“ angezeigt: Einen Namen zu korrigieren ist meist der nächste Schritt. |
| **Kein Werkzeug verbunden** | Für keine auf das Gerät zutreffende Kontrolle ist ein Werkzeug eingeschaltet. Die ehrliche Antwort für eine Installation ohne Integrationen. |
| **Kein Werkzeug zutreffend** | Keine der vier Kontrollen gilt für diese Art von Gerät (zum Beispiel eine SPS). |

Ein akzeptiertes Risiko (eine Zelle *Ausgenommen*) wird nach dem beurteilt, was es verbarg: Ein akzeptiertes „nicht verwaltet“ bleibt „nicht verwaltet“ und wird
als *Risiko akzeptiert* gezählt; ein akzeptierter Problembericht bedeutet weiterhin, dass ein Werkzeug das Gerät hat. Ein Gerät, das eine Person als
**geprüft** markiert hat (Geräte, „Alle angezeigten als bekannt markieren“), verlässt die Liste und wird separat gezählt; „include reviewed“ holt es zurück.

Jedes Gerät hat eine Belegkarte (in der Liste und oben im Gerätepanel): seit wann und wie DENIS es gesehen hat
(DHCP, mDNS, Adresse, Switch-Port mit Alter, VLAN, aktiver Scan), wonach es aussieht und warum, mit wem es spricht
(oder dass DENIS keinen Datensatz hat, was nicht dasselbe wie „niemand“ ist; gelesen werden die neuesten 500 Verbindungen, bei
einem Gerät mit mehr ist die Zahl also „mindestens“, und ein Internetkontakt, der nicht darunter war, ist „nicht bekannt“, ein leeres
`talks_to_internet` in der CSV-Datei), eine Zeile je Kontrolle, die sagt, wonach wann
gesucht wurde, was es verwalten könnte (welche Werkzeuge zu verbinden sind und ob das Gerät als Netzwerkgerät gelesen werden kann)
und seinen Besitzer. Weisen Sie den ausgewählten Geräten aus der Liste einen Besitzer zu; es ist das gewöhnliche Besitzerfeld. Die Liste lässt sich
nach Antwort, Text, Besitzer (oder ohne Besitzer), Standort und geprüft filtern und für ein Ticket als CSV exportieren.

Wie jede Quelle hier ist dies experimentell: Prüfen Sie einige der Antworten, bevor Sie sich darauf verlassen.

## Befunde

| Befund | Schweregrad | Ausgelöst für |
|---|---|---|
| `critical_unmanaged` | mittel | ein als hoch oder kritisch eingestuftes Gerät, das in MDM oder EDR *nicht verwaltet* oder *fehlerhaft* ist |
| `not_vulnerability_scanned` | niedrig | ein Gerät, das beim Scannen *nicht verwaltet* oder *fehlerhaft* ist |
| `coverage_unmatched` | Info | ein Gerät mit *keine Zuordnung* oder *mehrdeutig* irgendwo: Namen zu korrigieren |

Keiner wird aus Unbekannt, Aus oder entfällt ausgelöst, und ein fehlender Name erzeugt nie eine Lücke. Wie jeder Befund
erhalten sie eine Instanz je Gerät, können eine Aufgabe tragen und ihr Risiko kann akzeptiert werden: Die Matrixzelle liest sich dann als **Ausgenommen**. Sie erzeugen keine Exposition.

Ein offener dieser Befunde bleibt offen, solange die Zelle **Unbekannt** ist: Ein nicht synchronisiertes Werkzeug ist keine
Behebung, deshalb wird der Befund nicht gelöst (und eine Aufgabe dazu nicht verifiziert), bis eine frische Synchronisierung das sagt.
Ebenso bleibt jeder Befund, auf den eine Aufgabe wartet, offen, solange sein Gerät eine Woche lang nicht gesehen wird: Ein
abgeschaltetes Gerät ist kein repariertes Gerät. (Ohne Aufgabe wird ein Befund eines seit
einer Woche nicht gesehenen Geräts wie zuvor gelöst.) Seit 4.5 außerdem: Eine gegen das Register geprüfte Aufgabe wird nur verifiziert, solange ihr Gerät online ist
(ein Offline-Gerät bleibt *ausstehend*, wie es die Verhaltensprüfung schon tat); seit 4.10.1 wird eine Verhaltensprüfung eines
Kontakts mit einem anderen lokalen Gerät nur verifiziert, wenn DENIS im letzten Tag Verkehr des Geräts mit lokalen Geräten
aufgezeichnet hat, weil Verkehr ins Internet darüber nichts sagt; seit 4.11.0 zählen die Tage einer Verhaltensprüfung
nur die Zeit, in der das Gerät online war und DENIS seinen Verkehr aufzeichnete, und ein erneuter Scan einer Adresse,
die das Gerät nicht mehr hat, beweist nichts (er wird an der neuen wiederholt); ein Banner-Lesen, das nichts
zurückbringt, während
der Banner-Port noch offen ist (ein Timeout), behält die zuvor gelesenen Banner, sodass `eol_software`,
`kev_software`, `ai_server_open` und
dergleichen nicht durch ein fehlgeschlagenes Lesen gelöst werden; und ein Gerät mit mehreren bekanntermaßen ausgenutzten CVEs hat eine `kev_software`-Instanz
je CVE (jede öffnet und wird einzeln behoben; die Instanzen von 4.4 und früher, eine je Gerät, werden einmal gelöst, und die
je-CVE-Instanzen öffnen an ihrer Stelle). Das „seit“ der Seite Befunde ist der Beginn der ältesten offenen Instanz dieser
Art auf den aufgeführten Geräten.

Der Import Entra ID / Intune ist nach seiner eigenen letzten Synchronisierung fällig: Active Directory, Jamf, Defender
und die Clouds halten ihre Zeilen in derselben Tabelle, synchronisieren aber in eigenen Intervallen und verzögern ihn
nicht. Der Import des Schwachstellen-Scanners holt zuerst alles und speichert es erst, wenn der ganze Download
geklappt hat, sodass eine halb fehlschlagende Synchronisierung die vorherigen Zeilen behält (und bei der nächsten
stündlichen Prüfung erneut versucht wird); ein Fund wird erst geschlossen, wenn **derselbe Scan** erneut gelaufen ist
und ihn nicht mehr aufführt (4.10.1; vorher ersetzte der neueste Scan beliebiger Art, der den Host aufführte, alles).
Ein Erkennungsscan oder ein Scan eines einzelnen Plugins lässt die Ergebnisse eines vollständigen Scans daher nicht
mehr behoben aussehen. Die Folge: Ein Problem, das Sie behoben haben, bleibt offen, bis der Scan, der es gefunden hat,
erneut läuft oder bis Sie diesen Scan auf dem Scanner löschen. Ein Fund, den mehrere Scans aufführen, wird einmal
gezeigt, mit dem Datum des neuesten. DENIS liest die 20 zuletzt abgeschlossenen Scans; die Funde eines aufgeführten
Scans, der gerade läuft oder nicht gelesen wurde, bleiben, wie sie waren.

## Verlauf der Sicherheitslage

Einmal am Tag, kurz nach Mitternacht (nach 00:15 Ortszeit der Konsole), schreibt DENIS eine Zeile je Standort,
der Geräte hat, plus eine für alle Standorte zusammen, jede aus ihren eigenen Geräten berechnet (ein Median oder ein
Prozentsatz ist keine Summe). War die Konsole um Mitternacht aus, misst sie bei der ersten Gelegenheit
an diesem Tag; ein Tag, an dem sie durchgehend aus war, hat keine Zeile, und das Diagramm zeigt eine Lücke. Der Verlauf beginnt, wenn
die Funktion beginnt, und wird nie rekonstruiert. Zeilen werden 1.100 Tage aufbewahrt. Administratoren können
*Jetzt einen Messwert erfassen* drücken, um die heutigen Zeilen zu ersetzen, zum Beispiel nach einer großen Bereinigung. Wenn der Befunde-Job
länger als eine Stunde nicht abgeschlossen wurde (die Seite Zustand nennt ihn), wartet die tägliche Messung darauf,
statt die Zahlen des Tages zu speichern, an dem er kaputtging. Demodaten zählen nur in den eigenen Zeilen der Demo-Standorte
(siehe [Demodaten und neu beginnen](operations.md#demodaten-und-ein-sauberer-neustart-alle-daten-löschen)).

Eine Zahl, die an einem Tag nicht zutrifft, **fehlt**, nie 0: keine verifizierte Behebung in 30 Tagen oder eine
Kontrolle, für die nichts eingeschaltet ist. Es gibt keine Gesamtpunktzahl, und keine Zahl wird gegen
eine andere gewichtet.

| Kennzahl | Bedeutung | Besser |
|---|---|---|
| Geräte | Geräte im Register (nicht dieser Host, nicht zusammengeführt, nicht ausgemustert) | – |
| Geräte, die nicht identifiziert werden konnten / die niemand geprüft hat / kritisch ohne Besitzer | offene Befunde dieser Art, Risiko nicht akzeptiert | niedriger |
| Geräte mit einem Befund hohen Schweregrads | Geräte mit offenem hohem oder kritischem Befund | niedriger |
| Geräte mit bekanntermaßen ausgenutzter Schwachstelle | Geräte auf der Expositionsliste wegen einer bekanntermaßen ausgenutzten Schwachstelle | niedriger |
| Geräte mit nicht mehr unterstützter Software | offene Befunde `eol_software` | niedriger |
| Geräte auf der Expositionsliste | siehe die Übersicht | niedriger |
| Offene Vorfälle | noch nicht bestätigt | niedriger |
| Segmentierungsverstöße in den letzten 7 Tagen | Warnungen über Info | niedriger |
| Offene / überfällige Aufgaben | alles außer verifiziert / über dem Fälligkeitsdatum | niedriger |
| Median der Tage bis zu einer verifizierten Behebung | über die in den letzten 30 Tagen verifizierten Einträge | niedriger |
| Abdeckung je Kontrolle (MDM, Verzeichnis, Scan, EDR) | der Abdeckungsprozentsatz | höher |
| Nicht verwaltet / nicht nachschlagbar, je Kontrolle | die Zellen in diesen Zuständen (keine Zuordnung und mehrdeutig zusammen) | niedriger |

Ändert sich die Definition einer Zahl (oder kommt eine hinzu), erhöht DENIS seine Metrikversion, und die
Diagramme markieren den ersten Tag, der auf die neue Weise gezählt wurde, sodass eine Definitionsänderung nie mit einem Trend verwechselt wird.

## Ziele

Ein Administrator kann ein Ziel für eine Kennzahl an einem Standort (oder allen Standorten) setzen, optional mit Datum.
Ein Ziel ist **erreicht**, wenn der Wert beim Zielwert oder darunter liegt (bei einer Zahl, bei der niedriger besser ist) oder
beim Zielwert oder darüber (höher ist besser). Neben jedem Ziel zeigt DENIS den heutigen Wert, ob es erreicht ist, die
Änderung über 7 und 30 Tage und, bei einem Fälligkeitsdatum, einen einfachen Tempo-Satz aus der Geraden,
die an die letzten 30 Messwerte angepasst wird (mindestens 7 sind nötig): „At the current pace (−0.4 a day) this reaches 5
around 12 November, after the due date of 1 November.“ oder „Moving away from the target.“ oder „Not
enough history yet“. Es gibt keine Wahrscheinlichkeiten. Ziele dienen nur der Anzeige: Nichts wird benachrichtigt, wenn
eines nicht mehr erfüllt ist. Eine Zahl, die eine Größe misst (die Gerätezahl), kann kein Ziel haben.

Ziele und die Zeile „alle Standorte“ sind nur für Personen sichtbar, die jeden Standort sehen dürfen; alle anderen sehen die
Standorte, die sie lesen dürfen.

## API

Die Endpunkte sind in [der API-Referenz](api.md) aufgeführt: `GET /api/coverage`,
`GET /api/coverage/unmatched`, `GET /api/assets/{id}/coverage`, `GET /api/unmanaged`, `GET /api/export/unmanaged.csv`, `GET /api/assets?management=`, `GET`/`PUT /api/coverage/settings`,
`GET /api/posture`, `POST /api/posture/sample` und die Ziel-Endpunkte unter `/api/posture/goals`.
Die Erkennungsbefunde sind in [Erkennungsregeln](detection-rules.md) aufgeführt.

<!-- source-sha256: cd5cf80f70ccfbc831f6e41c9da3059fa39adfe35e2f83bff439d93c04e02a9f -->
