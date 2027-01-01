# Autopilot (experimentell)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/autopilot.md).*

<!-- autopilot-experimental -->
**Autopilot ist experimentell.** Er kann echte Bedrohungen übersehen und Sie wegen Dingen unterbrechen, die
sich als harmlos herausstellen. Er ersetzt keine Sicherheitsfachleute. Wenn ein KI-Modell verwendet wird, können seine
Erklärungen und Vorschläge falsch sein. Standardmäßig sperrt Autopilot nicht selbst ein Gerät und ändert nicht selbst Ihr
Netzwerk: Alles, was etwas ändern würde, wartet auf Ihre Zustimmung, und eine Sperre verlangt Ihr
Passwort oder Ihren Passkey in der Konsole. Die einzige Ausnahme ist eine eigene Option, die standardmäßig aus ist, die
Sie selbst einschalten müssen und die hochgradig experimentell ist: [Autopilot darf sperren](#autopilot-darf-sperren-experimentell). Warnungen geringer Bedeutung legt Autopilot nur selbst ab, wenn
Sie es erlauben, und Sie können jede einzelne sehen und rückgängig machen. Bevor Sie Autopilot handeln lassen, prüfen Sie den
Bericht aus dem Schattenmodus darüber, was er getan hätte.
<!-- /autopilot-experimental -->

Autopilot liest die Warnungen, die DENIS auslöst, sortiert sie in die wenigen, die Sie jetzt brauchen, und die vielen, die
warten können, erklärt jede in klarer Sprache und fragt Sie, eine konkrete Frage nach der anderen, bevor
er etwas ändert. Antworten können Sie aus der Konsole oder, sobald Sie ein Telefon gekoppelt haben, vom Telefon aus.

Er ist eine Schicht auf dem ruhigen Warnungsstrom ([Erkennungsregeln](detection-rules.md) und
[Warnungen](alerting.md) beschreiben, was DENIS ohnehin ruhig hält und warum). Der ruhige Strom leistet den größten Teil
der Rauschminderung selbst. Was Autopilot hinzufügt: Die wenigen übrigen Einträge kommen erklärt an, mit
einer vorgeschlagenen Antwort, und Routinefragen („Ist dieses neue Telefon Ihres?“, „Ist dieser Anbieter für diese
Kamera normal?“) brauchen die Konsole nicht mehr.

## Was er nicht ist

* Er ist **keine Firewall, kein Virenscanner und keine Garantie**. DENIS sieht den Datenverkehr, der seine
  Schnittstelle erreicht, und die Geräte, die dem Netzwerk beitreten; es sieht nicht, was auf einem Gerät läuft.
* Er **sperrt standardmäßig nichts**. Die Vorschläge von Autopilot enthalten keine Sperraktion. Wenn eine Richtlinie, die DENIS für Sie
  beobachten soll, immer wieder verletzt wird, kann DENIS eine Sperre vorschlagen (siehe
  [Zonen und Richtlinien](segmentation.md)); Autopilot leitet diesen Vorschlag nur weiter und verlinkt zur
  eigenen Sperrprüfung der Konsole, wo eine Sperre Ihr Passwort oder Ihren Passkey braucht. An einem
  Sperrvorschlag ist in keiner Weise eine KI beteiligt. Es gibt eine eigene, standardmäßig ausgeschaltete Ausnahme, die Sie sich erst verdienen und
  selbst einschalten müssen: [Autopilot darf sperren (experimentell)](#autopilot-darf-sperren-experimentell).
* Er ist **nicht „KI zuerst“**. Alles funktioniert ohne KI-Modell, mit den eigenen Regeln von DENIS. Ein KI-Modell, falls
  Sie eines wählen, hilft nur beim Ordnen, Formulieren und Auswählen unter Optionen, die DENIS selbst erstellt hat.
* Er macht das Netzwerk **nicht „sicher“** und sagt Ihnen nicht, dass alles in Ordnung ist. Ein ruhiges Telefon
  bedeutet, dass Sie nichts gebraucht hat, nicht, dass nichts passiert ist.

## Die drei Modi

Den Modus wählen Sie unter **Einstellungen → Autopilot** (Reiter *Modus*; die anderen Reiter sind *Schattenbericht*, *Freigabe per Telefon* und *Modell*). Jedes Bedienelement auf dieser Seite erklärt sich selbst.

| Modus | Was er tut | Was er nicht tut |
|---|---|---|
| **Aus** (der Standard bei jeder Installation) | Nichts. | Entscheidet nichts, schlägt nichts vor, sendet nichts. |
| **Schatten** | Beobachtet und protokolliert, was er getan *hätte*: bei welchen Warnungen er Sie unterbrochen hätte, welche er in die Zusammenfassung gelegt hätte, was er vorgeschlagen hätte. Zeigt Ihnen einen Bericht. | Ändert nichts, legt nichts ab, sendet keine Nachricht, und ein Schattenvorschlag lässt sich nicht anwenden. |
| **Aktiv** | Handelt innerhalb der erlaubten Maßnahmenklassen, unten. | Sperrt nie, es sei denn, Sie haben zusätzlich [Autopilot darf sperren](#autopilot-darf-sperren-experimentell) eingeschaltet. Jede Aktion hat einen Audit-Eintrag und ein Rückgängig, außer wenn sie nur eine Tatsache bestätigt hat (die Tabelle unten). |

Das Einschalten von Autopilot beginnt immer im Schattenmodus. Um von Schatten zu Aktiv zu wechseln, brauchen Sie alles Folgende:

* mindestens **7 Tage** im Schattenmodus, an denen DENIS wirklich beobachtet hat (eine Pause und ein gestoppter Dienst zählen nicht; für ein Unternehmen werden 14 empfohlen; das Minimum lässt sich anheben, nicht senken),
* den **Schattenbericht geöffnet** zu haben während dieser Schattenphase (er zählt, ebenso seine Übereinstimmungszahl für
  das automatische Ablegen, nur, wenn er von einem Administrator geöffnet wurde, der für die ganze Installation entscheiden darf: nicht über ein API-Token, eine MSP-Verbindung oder ein auf einige Standorte beschränktes Konto),
* eine aktuelle **Bestätigung des Haftungshinweises** (er fragt erneut, wenn sich sein Wortlaut ändert: Der Wortlaut hat sich in 4.1.0 geändert, sodass eine früher gegebene Bestätigung erneut gegeben werden muss),
* Ihr Passwort (oder einen Passkey).

Ändert sich der Haftungshinweis, während Autopilot aktiv ist (oder enthält eine wiederhergestellte Datenbank eine ältere Bestätigung), beobachtet Autopilot
nur, wie im Schattenmodus, bis er erneut bestätigt ist: Er legt nichts ab, sendet keine Frage und sperrt nie.
Die Übersicht sagt das.

Das Umschalten auf Aus ist immer ein Klick, aus jedem Modus. Eine **Pausieren** (1 bis 72 Stunden, aus der Konsole oder
aus jeder Autopilot-Nachricht) wirkt so lange wie Aus und kehrt dann zurück; ein vorzeitiges Fortsetzen geht nur in der Konsole.

## Die Schattenwoche

Lassen Sie ihn mindestens eine Woche im Schattenmodus. Der Schattenbericht vergleicht, was Autopilot getan hätte, mit dem,
was Sie tatsächlich getan haben:

* die Unterbrechungen, die er jeden Tag gemacht hätte, jede mit „Sie haben sich das N Stunden später angesehen“,
* wie viele der Warnungen, die er abgelegt hätte, Sie selbst als erwartetes Verhalten oder Fehlalarm bestätigt
  haben (die **Übereinstimmung**), und die Warnungen, auf die Sie reagiert haben und die er abgelegt oder dem
  Wochenbericht überlassen hätte (die **Fehlschläge**; jeder ist aufgeführt),
* die Fragen, die er gestellt hätte, und ob Sie später dasselbe von Hand getan haben,
* was die KI gekostet hat und wie oft ihre Antworten abgelehnt wurden.

Das automatische Ablegen (unten) lässt sich erst einschalten, wenn die Übereinstimmung **95 %** oder besser ist, über
mindestens 10 Warnungen, die Sie selbst geschlossen haben, im Bericht über die ganze Schattenzeit (nicht über ein
kürzeres Zeitfenster, das Sie gewählt haben). Zeigt ein späterer Bericht weniger, legt das automatische Ablegen nichts
ab, bis der Wert wieder erreicht ist.

## Was er entscheidet: vier Körbe

Jede Warnung oder Gruppe zusammengehöriger Warnungen über ein Gerät geht in einen dieser:

1. **Sofort melden**: eine Nachricht auf Ihr Telefon, innerhalb von etwa einer Minute.
2. **Tägliche Zusammenfassung**: eine Nachricht pro Tag zu Ihrer Zusammenfassungszeit (standardmäßig 08:00). Sie umfasst die Zeit seit der
   vorigen Zusammenfassung (mindestens 24 Stunden, höchstens 7 Tage), sodass eine späte oder ausgefallene nichts auslässt.
   Eine, die kein Kanal angenommen hat, wird innerhalb der nächsten 24 Stunden erneut gesendet, nach fünf Minuten und dann seltener.
3. **Wochenbericht**: ein Abschnitt des Wochenberichts.
4. **Abgelegt**: mit einer Begründung bestätigt, sichtbar und rückgängig zu machen (nur mit eingeschaltetem automatischem Ablegen, siehe unten).

DENIS berechnet ohne jede KI für jede Gruppe eine **Untergrenze** (den leisesten erlaubten Korb) und eine **Obergrenze**
sowie einen Standard. Diese unterbrechen immer, gleich zu welcher Zeit oder was die KI sagt:

* Warnungen einer Art, die nie als Routine behandelt wird (Treffer auf Bedrohungslisten, Rogue-DHCP oder Router-Ankündigungen, ein geänderter Resolver, Auffächern auf viele Hosts, Sweeps, industrielle Befehle und Schreibzugriffe,
  Segmentierungsverstöße, ein Konflikt mit der Gateway-Adresse und so weiter; die Liste ist die eigene des ruhigen Stroms),
* eine sehr hohe Punktzahl (90 oder mehr), ein Vorfall, der jetzt Aufmerksamkeit braucht, ein offener Sperrvorschlag,
* ein neues Gerät mit Herstelleradresse, sobald der Standort seinen ersten Tag hinter sich hat,
* jeder neue Anbieter für ein Gerät, das Sie als sensibel markiert haben.

Ein KI-Modell kann andere Warnungen zwischen Unter- und Obergrenze verschieben, nie unter die Untergrenze und nie
über die Obergrenze, und sein Anheben ist pro Tag begrenzt. **Ruhezeiten** (standardmäßig 22:00 bis 07:00)
halten alles zurück außer dem, was unterbrechen muss.

## Was er tun darf: Maßnahmenklassen

Autopilot schlägt immer nur Aktionen aus einer geschlossenen Liste vor, die DENIS aus Tatsachen baut, die es kennt. Jede hat eine Klasse, die festlegt, wie viel Nachweis sie von Ihnen braucht. In dieser Version schlägt Autopilot vor: ein Gerät bestätigen, einen Anbieter für ein Gerät erlauben, niedrige Warnungen ablegen, einen Cluster als erwartet bestätigen und einen Link zu einem Sperrvorschlag. 

| Klasse | Was | Wer entscheidet | Vom Telefon | Rückgängig |
|---|---|---|---|---|
| 1 Ablegen | `low`-Warnungen bestätigen, die Sie schon als erwartet bezeichnet haben, bei Routinearten von Geräten | Autopilot, **nur wenn** das automatische Ablegen an ist und die Übereinstimmungsschranke erreicht wurde | entfällt | 30 Tage, in der Zusammenfassung aufgeführt |
| 2 Tatsachen bestätigen | „Ist dieses Gerät Ihres?“ | Sie | ein Tipp | Gerät bearbeiten |
| 3b Als normal akzeptieren | einen Anbieter für ein Gerät erlauben; eine Häufung als erwartet bestätigen | Sie | Tipp **und** Ihr Passwort oder Passkey auf dem Telefon | 30 Tage |
| 4 Durchsetzen | **keine**: Autopilot verlinkt nur zur Sperrprüfung der Konsole (außer die eigene, standardmäßig ausgeschaltete Option [Autopilot darf sperren](#autopilot-darf-sperren-experimentell) ist eingeschaltet) | ein Administrator in der Konsole | nur Link, keine Freigabe-Schaltfläche | das eigene Aufheben der Sperrprüfung |

Eine **Ablehnungsliste** wird geprüft, wenn eine Option erstellt wird, und erneut, wenn sie angewendet wird. Unter anderem dämpft, legt ab oder erlaubt Autopilot nie: eine Art, die nie Routine ist, eine Warnung, die eine Notausstiegs-Schranke getroffen hat (ein riskanter Port, eine große erste Übertragung an einen neuen Anbieter, ein Treffer auf einer Bedrohungsliste), eine Warnung, die zu einem Vorfall gehört, der Aufmerksamkeit braucht, das Gateway, den DENIS-Host oder ein Industriegerät; er legt nie etwas oberhalb von `low` ab; er arbeitet nie an mehr als einem Gerät auf einmal; er erstellt nie eine Ausnahme, die Warnungen verwirft; er deaktiviert nie eine Regel, setzt kein Gewicht auf null, senkt nicht die Punktzahl einer Regel und hebt keine Mindestpunktzahl an; und er unternimmt nichts an einem Gerät, dessen Name wie eine Anweisung an ein KI-System aussieht (außer es zu bestätigen).

Bevor eine freigegebene Aktion angewendet wird, prüft Autopilot erneut, dass die Warnungen noch existieren und noch
offen sind, dass nichts Schwerwiegenderes hinzugekommen ist, dass das Gerät noch existiert und dass die Aktion die ist,
nach der Sie gefragt wurden. Hat sich etwas geändert, wird nichts angewendet und Sie werden gebeten, erneut nachzusehen.

### Stille Ausnahmen („als normal akzeptiert“)

Wenn Sie etwas für ein Gerät als normal akzeptieren, **verwirft** DENIS die Warnungen **nicht**. Es speichert sie
als stille Einträge (`info`, mit der Begründung „you accepted this as normal“) und führt sie in der täglichen
Zusammenfassung auf, sodass nichts verschwindet und ein Rückgängig etwas bedeutet. Das gilt nie für eine Art, die nie
Routine ist. Die Regel gilt 180 Tage, dann werden Sie erneut gefragt. Die Seite **Regeln** führt jede mit
ihrem Ablaufdatum und der Freigabe auf, aus der sie stammt, und lässt einen Administrator sie jederzeit entfernen; das
Entfernen wird protokolliert.

## Ein KI-Modell verwenden (optional)

Autopilot verwendet den KI-Anbieter, den Sie bereits unter **Einstellungen → KI-Funktionen** eingerichtet haben (ein Cloud-Anbieter mit Ihrem
eigenen Schlüssel oder ein lokales Modell wie Ollama). Er hat seinen **eigenen Ein/Aus-Schalter**, getrennt von den Schaltflächen
an Warnungen, und tut nichts, solange nicht sowohl der KI-Schalter als auch der von Autopilot an sind. Ohne Anbieter
arbeitet Autopilot nur mit Regeln, und das ist ein unterstützter Modus, kein Fehlerzustand.

Was das Modell tut: Es ordnet und formuliert die Warnungen, die nicht unterbrechen müssen, führt Häufungen über ein
Gerät oder einen Vorfall zusammen, erklärt, wählt **höchstens eine** der von DENIS angebotenen Optionen (per Nummer) und darf
einen kurzen Satz für die Zusammenfassung schreiben. Was es nicht kann: eine Aktion benennen, die Grenzen verlassen, die
DENIS gesetzt hat, einen Sperrvorschlag anfassen oder etwas ändern. Seine Antwort muss einem festen Format entsprechen; ein
erfundener Wert (eine unbekannte Warnung, ein Korb außerhalb des erlaubten Bereichs, eine Option, die niemand angeboten hat, ein
Link, eine Adresse, die DENIS ihm nicht gegeben hat, die Behauptung, etwas sei gesperrt worden) verwirft die ganze
Antwort, und DENIS entscheidet nach seinen eigenen Regeln. Nach fünf abgelehnten Antworten an einem Tag bleibt der Anbieter
bis zum nächsten Tag in Ruhe, und ein fehlschlagender Anbieter wird nach 1, 5, 15 und dann 60 Minuten erneut versucht.

### Was Ihr Netzwerk verlässt

Ein **lokales Modell** sieht, was es braucht, auf Ihrem eigenen Rechner. Ein **Cloud-Modell** ist **standardmäßig aus**; wenn
Sie es einschalten, wählen Sie je Datenart, was hinausgehen darf:

| Daten | Cloud-Standard | Gesendet als |
|---|---|---|
| Geräterolle, Ruheprofil, Kennzeichen „sensibel“ | an | `camera`, `iot_cloud` ... |
| Fakten zur Warnung (Art, Schweregrad, Punktzahl, Anzahlen, Alter, Begründungscodes, Bytes) | an | Zahlen und Codes |
| Identität des Anbieters (AS-Nummer und Organisation) | an | die AS-Nummer und ihr Name |
| **Gerätenamen** | **aus** | ist es aus, eine Nummer: „device D3“ |
| **Netzwerknamen** (Hostnamen, DNS-Namen) | **aus** | nicht gesendet |
| **Domains der Anbieter** | **aus** | nicht gesendet |
| **öffentliche Adressen** | **aus** | nicht gesendet (stattdessen ein AS und ein Land) |
| MAC-Adressen, private Adressen, Pakete, Zugangsdaten, Notizen, Benutzernamen | **nie** | nie |

Gesendete Namen werden durch kurze Verweise (`D3`, `S1`) ersetzt, und DENIS setzt die echten Namen nur
auf Ihrem eigenen Bildschirm wieder ein, nachdem es die Antwort geprüft hat. **Einstellungen → Autopilot** zeigt genau, was ein Aufruf
enthalten würde, und die echte Eingabe des letzten Aufrufs (7 Tage aufbewahrt).

Ein Gerät in Ihrem Netzwerk kann seinen Namen selbst wählen, deshalb werden Namen als feindlicher Text behandelt: Sie werden
bereinigt (Steuer-, bidirektionale und Null-Breite-Zeichen entfernt, nur einfache Zeichen behalten,
gekürzt), in einem eigenen Feld gehalten und nie Teil einer Anweisung, und ein Name, der wie eine
Anweisung an eine KI aussieht („ignore previous instructions...“), wird gar nicht gesendet, seine Warnungen werden nur nach
Regeln entschieden, und die Zusammenfassung sagt, dass dieses Gerät einen solchen Namen ankündigt. Das Modell kann nichts tun, worum
ein Name bitten könnte, weil alles, was es zurückgibt, gegen Grenzen geprüft wird, die es nicht kontrolliert.

Budgets pro Tag (anpassbar): 30 Aufrufe und 150.000 Tokens. Über dem Budget macht Autopilot mit Regeln weiter
und sagt das in der Zusammenfassung.

## Vom Telefon antworten

Ein Vorschlag wird mit einem **einmal verwendbaren Freigabe-Token** gesendet: eines je Frage und je Antwort (freigeben,
ablehnen, zurückstellen, mehr erfahren, pausieren), 12 Stunden gültig (nicht länger als die Frage selbst), an
genau diese Aktion gebunden, sodass ein Freigabe-Token nicht ablehnen kann und ein Token nicht für eine andere
Aktion wiederverwendet werden kann. Das Öffnen des Links zeigt nur die Frage: **Ein Link handelt nie** (ein Link-Scanner oder eine Vorschau
kann nichts freigeben); die Antwort ist eine eigene Anfrage. Hat sich die Frage geändert, nachdem das Token
erstellt wurde, funktioniert das Token nicht mehr. Das Widerrufen eines Telefons macht jedes ausgegebene Token ungültig und
widerruft außerdem das Push-Abonnement jeder installierten Web-App (koppeln Sie die Web-App erneut, indem Sie abonnieren).

Eine Frage mit ihren Tokens geht an die gekoppelten Kanäle und nur an die installierte Web-App des
Administrators, an den die Telefone gebunden sind (der zuletzt gekoppelt hat). Ein Tipp auf einem Telefon wird als dieser
Administrator beantwortet, deshalb funktioniert er nur, solange dieses Konto ein aktivierter Administrator ohne Standortbeschränkung ist;
andernfalls wird jeder Tipp abgelehnt und nichts verbraucht. Nachrichten ohne Tokens (die Zusammenfassung, eine
Unterbrechung) gehen weiterhin an jede installierte Web-App.

* Klasse 2: das Token allein (ein Tipp).
* Klasse 3b: das Token **und** Ihr Passwort oder Passkey auf dem Telefon.
* Klasse 4: nie vom Telefon.

Telefone werden mit einem Einmalcode aus der Konsole gekoppelt. Werden die Telefone eines Kontos entzogen, verliert es auch das Recht, vom Telefon aus zu genehmigen; wird wieder eines gekoppelt, erhält es das Recht zurück (4.10.1). Wege: ntfy (funktioniert hinter NAT, kein offener Port nötig), die installierte Web-App mit Web Push und ein Telegram-Bot. ntfy-Nachrichten haben nur auf einem zugriffsgeschützten Thema Schaltflächen und mit einem eigenen **Antwort-Token** (seit 4.10.1): ein zweites Zugriffstoken, auf Ihrem ntfy-Server erstellt, das nur in das Antwortthema schreiben darf (*Ein Telefon koppeln*, *Antwort-Token eingeben*). Jeder, der eine Nachricht lesen kann, kann das Token in ihren Schaltflächen lesen, daher setzt DENIS dort nie das Token des Kanals selbst ein. Ohne Antwort-Token trägt eine Nachricht nur den Details-Link; eine vor 4.10.1 erstellte Kopplung hat keines, bis Sie es eingeben.

Wird ein Konto deaktiviert oder gelöscht oder verliert es die Administratorrolle, werden die ntfy- und Telegram-Kopplungen, die es
erstellt hat, zusammen mit seinen Web-App-Abonnements entfernt (seit 4.10.1). Eine vor 4.10.1 erstellte Kopplung sagt nicht, wer sie
erstellt hat, und wird dann ebenfalls entfernt: koppeln Sie erneut.

Nachrichten werden an die gekoppelten ntfy-Themen, Web-Push-Abonnements und Telegram-Chats gesendet und an jeden
Kanal, dessen Richtlinie *autopilot* ist. Hat einer dieser Kanäle eine Stunde lang nicht zugestellt, geht eine
Unterbrechung auch an die anderen Kanäle, die wichtige oder Autopilot-Warnungen annehmen, sodass ein defekter Kanal
nie Schweigen bedeutet. Der Telegram-Bot schreibt nur auf Englisch. Die Zustellung ist gegen lokale Simulationen von
ntfy, Web Push und der Telegram-Bot-API getestet; Hin-und-zurück-Läufe mit echten Telefonen sind noch nicht
verifiziert (siehe unten).

## Fragen im Zeitverlauf

* Ein Vorschlag gehört zu dem Modus, in dem er entstand. Ändert sich der Modus (Schatten zu Aktiv oder zurück), werden die
  wartenden Vorschläge der anderen Art als *abgelöst* markiert und die Frage wird im geltenden Modus erneut
  gestellt; im Schattenmodus kann nichts freigegeben werden.
* Bekommt eine Häufung neue Warnungen, ersetzt eine neue Frage zu denselben Warnungen die ältere (die ältere
  ist *abgelöst*), sodass nur eine wartet.
* Wenn Warnungen einen Cluster nur verlassen (Sie bestätigen eine, eine wird älter, als Autopilot zurückblickt, das
  Fenster eines Vorfalls endet), wurde der Rest schon gemeldet: Es gibt keine zweite Nachricht, und eine Frage, die
  noch wartet, bleibt so, wie sie gestellt wurde (4.10.1). Eine neue Warnung, eine höhere Priorität oder eine Änderung
  des Vorfalls ist eine neue Nachricht.
* Ein Sperrvorschlag, der immer wieder passt, ist eine Entscheidung und eine Nachricht, nicht eine je Beobachtung.
* Ein freigegebener Vorschlag, dessen Anwendung mittendrin angehalten wurde (ein Neustart, eine verlorene Lease), wird nach
  10 Minuten als *fehlgeschlagen* mit dem Vermerk „stopped while being applied: check“ markiert; wenn das Getane zurückgenommen
  werden kann (bestätigte Warnungen, eine stille Ausnahme, ein Profil, eine Regeländerung), behält er sein **Rückgängig** für die
  üblichen 30 Tage.
* Das Rückgängigmachen einer Regeländerung, die einen zuvor nicht gesetzten Wert gesetzt hat, wird nicht angeboten (bearbeiten Sie stattdessen die Regel):
  Es wird nie halb rückgängig gemacht. Das Rückgängigmachen eines erlaubten Anbieters lässt ihn erlaubt, wenn eine Person ihn
  seither erlaubt hat oder wenn DENIS ihn seither aus dem eigenen Datenverkehr des Geräts gelernt hat.
* Eine Unterbrechung, die den Kanälen nicht übergeben werden konnte (zum Beispiel weil DENIS in diesem
  Moment neu startete), wird von der Aufräumarbeit innerhalb weniger Minuten einmal gesendet.
* Die Grenze für das automatische Ablegen zählt die Warnungen, die Autopilot heute wirklich abgelegt hat.

## Notschalter, Pause und Grenzen

* **Aus** stoppt die Schleife. Ausstehende Tokens werden abgelehnt (außer ablehnen und pausieren), und die Konsole
  zeigt, dass Autopilot aus ist.
* **Pausieren** und **Fortsetzen** wie oben. Jede Pause wird im Audit-Protokoll angekündigt.
* Grenzen pro Tag (innerhalb von Schranken anpassbar): 10 Unterbrechungen (weitere werden zu einer Nachricht „mehrere Dinge
  brauchen Sie“ pro Stunde gebündelt; unterbrechungspflichtige Warnungen werden nie zurückgehalten), 3 von der
  KI angehobene Unterbrechungen, 5 gesendete Fragen (weitere warten in der Konsole), 200 automatisch abgelegte Warnungen; 10 Antworten der Klasse 3b vom
  Telefon pro Woche. Eine Frage, die Sie abgelehnt haben oder verfallen ließen, wird 7 Tage lang nicht erneut gestellt, außer sie ändert sich.

## Privatsphäre und Datenschutz

Autopilot speichert seine Entscheidungen (welche Warnungen, welcher Korb, warum und wer geantwortet hat) in der eigenen
Datenbank von DENIS, mit derselben Aufbewahrung wie Warnungen. Gerätenamen, Adressen und Verhaltensmuster sind
personenbezogene Daten. Für einen Haushalt gilt normalerweise die Haushaltsausnahme. Ein Unternehmen oder ein Managed-Service-Anbieter ist der Verantwortliche für die Gerätedaten seiner Mitarbeiter und Gäste: Namen oder Adressen
an ein Cloud-Modell zu senden, macht diesen Anbieter zu einem Auftragsverarbeiter, was einen Auftragsverarbeitungsvertrag, eine Übermittlungsgrundlage für Anbieter außerhalb der EU und ein Verzeichnis der Verarbeitungstätigkeiten braucht. Der Beitrag von DENIS ist, minimale Daten zum
Standard zu machen, genau zu zeigen, was gesendet wird, und ein lokales Modell zu einer vollwertigen Wahl zu machen. Das Überwachen der
Geräte von Beschäftigten kann in manchen Ländern die Zustimmung des Betriebsrats erfordern. Prüfen Sie Ihre eigene Lage;
diese Seite ist keine Rechtsberatung, und DENIS kontrolliert die eigene Aufbewahrung eines Anbieters nicht.

## Autopilot darf sperren (experimentell)

**Hochgradig experimentell. Standardmäßig aus. Er kann sich irren, und eine falsche Sperre kann ein Gerät abschneiden, das Ihr Unternehmen braucht.**
Dies ist eine von allem oben Genannten getrennte Option, sie gehört zu keinem Modus und lässt sich nur unter
*Einstellungen → Reaktionsrichtlinie → Automatisierung* unter „Autopilot blockieren lassen“ einschalten. Lesen Sie auch die [Seite zur Durchsetzung](enforcement.md#automatisierung):
Dies ist Stufe (c) der Automatisierung.

**Was er tut.** Wenn eine *Regel oder ein Detektor* einen Befund hohen (`high`) Schweregrads über genau ein gewöhnliches Gerät meldet und
die eigenen Regeln von Autopilot ihn unter „Sofort melden“ einordnen, darf Autopilot DENIS bitten, dieses Gerät **unter Quarantäne zu stellen** (der Standard) oder
zu sperren, für begrenzte Zeit. Die Aktion geht denselben Weg wie eine Sperre, die Sie selbst starten: derselbe Plan,
dieselben Prüfungen, der Notschalter, die Stundengrenze, das Journal und das Audit-Protokoll.

**Was er nie tut.**

* Er handelt nie nach der Meinung des Modells: Der Auslöser ist der Schweregrad einer Regel oder eines Detektors, und
  das KI-Modell wird zu einer Warnung, die sofort gemeldet werden muss, nicht befragt, sodass seine Antwort eine
  automatische Sperre weder auslösen noch aufhalten kann.
* Er greift nie bei OT-Geräten, Netzwerk- oder Server-Infrastruktur, dem Gateway, DENIS selbst, einem Gerät, das Sie als
  sensibel markiert haben, oder bei etwas ein, was die Schutzregeln ablehnen (Uplinks, geschützte Adressen, die Adresse, von der Sie angemeldet sind).
* Ein Sperrvorschlag einer Regel wird nicht weiter ausgeführt, als die Regel selbst handeln würde (4.6.1): Ihre Reaktion steht auf
  automatisch reagieren und ist aktiv, sie ist keine industrielle (OT-)Regel, sie wurde in den letzten 24 Stunden nicht bearbeitet, eine IT-Regel
  hat mindestens zweimal im Abstand von mindestens 10 Minuten gepasst, und der Vorschlag ist noch offen und nicht mit „Jetzt nicht“ zurückgestellt. Eine Regel, die
  auf eine Person warten soll, behält eine Person im Ablauf.
* Ein Gerät je Aktion. Er sperrt nie einen Datenfluss, schaltet nie einen Port ab und beendet nie Sitzungen.
* Er kann kein Gerät, keinen Konnektor, keine Adresse, keine Zeit und keine Einstellung nennen. Die Antwort des Modells ist ein geschlossenes Formular: eine
  Vorschlags-ID und höchstens eine Aktion, die Sie bereits erlaubt haben. Alles andere darin wird abgelehnt und ins Audit-Protokoll geschrieben.
  DENIS selbst berechnet, was zu tun ist, an welchem Gerät, über welchen der Konnektoren, die Sie gewählt haben, und wie lange.
* Er sperrt nie, solange Autopilot im Schattenmodus, pausiert oder aus ist. Nachdem Autopilot ausgeschaltet oder in den Schattenmodus
  und zurück auf aktiv gestellt wurde, sperrt er erst wieder, wenn jemand „Autopilot blockieren lassen“ erneut einschaltet (Phrase und
  Passwort); eine Pause braucht das nicht. Der Automatisierungskasten sagt, warum er nicht sperrt.
* Er handelt nur bei einem Befund, der in den **letzten 15 Minuten** gesehen wurde: Eine ältere, spät entschiedene Warnung (nach einer Pause, einem
  Neustart oder Moduswechsel) bleibt einer Person überlassen.
* Jede Sperre endet von selbst nach höchstens **24 Stunden** (standardmäßig 1 Stunde). Sie ist nie dauerhaft.
* Höchstens **2 Sperren pro Stunde**, 6 pro Tag und eine je Gerät alle 3 Tage. Diese zählen auch gegen die Stundengrenze
  aller Durchsetzung und die Grenze der automatischen Durchsetzung durch Regeln. Ein Plan mit irgendeiner Warnung wird nicht ausgeführt.

**Was Sie brauchen, bevor Sie es einschalten können.** All dies, jedes Mal, und der Server prüft jedes davon im Moment
jeder Sperre erneut:

1. Die automatische Durchsetzung durch Regeln ist an (Stufe (b)). Wird sie ausgeschaltet, wird dies im selben Moment ausgeschaltet.
2. Autopilot ist an und **aktiv** (nicht nur Schatten) und hat seine Schattenphase durchlaufen.
3. **Mindestens 7 Tage** an „hätte gesperrt“-Einträgen. Jedes Mal, wenn Autopilot etwas gesperrt hätte, im Schattenmodus
   oder solange diese Option aus ist, schreibt er einen Eintrag und nichts weiter (einen je Gerät und Tag). Um sie zu sammeln, brauchen Sie
   einen eingerichteten Konnektor und beide Laborschalter eingeschaltet, während Autopilot im Schattenmodus ist.
4. **Mindestens 10** dieser Einträge, **von einer Person beurteilt**. Seit 4.1.2 zählt nur eine ausdrückliche Antwort als Zustimmung: Unter
   dem Schattenbericht führt *Hätten Sie es blockiert?* die Einträge auf, und **Ja, blockieren** stimmt zu (`POST
   /api/autopilot/would-enforce/{id}/judgement`, ein Administrator in der Konsole, protokolliert; eine spätere Antwort ersetzt die
   frühere). **Nein, nicht blockieren**, das Bestätigen einer seiner Warnungen als *Fehlalarm* oder *erwartetes Verhalten* oder
   das Rückgängigmachen einer Autopilot-Sperre zählen als Widerspruch, und ein Widerspruch wiegt schwerer als ein „Ja“. Warnungen als *gelöst* zu schließen
   (einzeln, gesammelt oder mit ihrem Vorfall) und das Gerät von Hand zu sperren sind Aufräumarbeit und zählen für keines.
   Eine Warnung, die Autopilot selbst geschlossen hat, sagt nichts.
5. **Mindestens 95 %** der beurteilten Einträge stimmen überein. Die Zahlen stehen in der Statuszeile des Autopilot-Bildschirms und im
   Automatisierungskasten.
6. Ihr Konto hat die Berechtigung zum Sperren und zur Quarantäne, beide Laborschalter und der Notschalter sind an, und Sie
   geben die Phrase **LET AUTOPILOT BLOCK** und Ihr Passwort ein. API-Tokens, `--insecure-no-auth` und auf einige
   Standorte beschränkte Konten können es nicht einschalten.

**Es schaltet sich selbst aus** (und bleibt aus, bis eine Person es wieder einschaltet), wenn der Administrator, der es erlaubt hat,
weg, deaktiviert oder eingeschränkt ist oder eine Berechtigung verliert. Ein Datenbanklesen, das während dieser Prüfung fehlschlägt, ist keine verlorene
Berechtigung: In diesem Moment wird nichts getan, nichts ausgeschaltet, und die nächste Prüfung entscheidet. Es hört auf zu handeln, ohne sich auszuschalten, wenn die Übereinstimmung wieder unter 95 %
fällt, wenn Autopilot den aktiven Modus verlässt oder wenn ein Laborschalter oder der Notschalter ausgeht.

**Jede Sperre wird auf jedem Benachrichtigungskanal mit einem Link „Rückgängig“ angekündigt.** Der Link öffnet nur die Konsole; die Schaltfläche
Rückgängig dort hebt die Sperre als Sie auf. Das Audit-Protokoll hat `nac.automation.autopilot.run` für jede Sperre (die Entscheidung, die
Regel oder Warnung dahinter, die Vorschlags-ID und die Übereinstimmungszahlen) und `nac.automation.autopilot.refused` für jede
Ablehnung, einschließlich jedes abgelehnten Vorschlags.

## Was Autopilot nicht kann

* Datenverkehr sehen, der nicht durch die Schnittstelle von DENIS geht, verschlüsseltes DNS, den Inhalt verschlüsselten Verkehrs oder
  irgendetwas auf einem Gerät selbst.
* Einen Angriff sicher stoppen. Er sagt es Ihnen, kann eine Sperre vorschlagen, und nur wenn Sie die experimentelle Option oben einschalten, kann er ein Gerät für begrenzte Zeit unter Quarantäne stellen.
* Ihre Absicht kennen: Ein neuer Anbieter kann ein Firmware-Update oder eine Übernahme sein.
* Einen langsamen, mengenmäßig kleinen Missbrauch eines Anbieters bemerken, den ein Gerät bereits nutzt.
* Arbeiten, während DENIS, sein Host oder der Weg zu Ihrem Telefon ausgefallen ist.
* Jedes Mal recht haben. KI-Erklärungen können falsch sein, und die Regeln haben ihre eigenen Restrisiken.
* Patches, Backups, starke Passwörter oder eine fachliche Bewertung ersetzen.

## Verifiziert und nicht verifiziert

Durch automatisierte Tests in diesem Release verifiziert: die Modusregeln (zuerst Schatten, Mindesttage, Bericht
angesehen, Bestätigung); jede Zeile der Ablehnungsliste; die geschlossene Liste der Aktionen (es gibt keine
Durchsetzungsvariante, und der Ausführer bindet keinen Durchsetzungscode ein); Freigabe-Tokens (Fälschung, Wiederholung,
falsches Verb, geänderte Aktion, Ablauf, Widerruf); das geschlossene KI-Antwortformat mit harten Fehlern bei
allem Erfundenen; Prompt-Injection-Namen an jeder Stelle, mit einem Modell, das ihnen gehorcht; die Schalter für die
Datenklassen (was gesendet wird, ist in geprüften Dateien festgeschrieben); Budgets, Backoff und Rückfallwege; der Schattenmodus,
der nichts ändert; Rückgängig für jede Aktion; ein synthetisches Heimnetzwerk über 14 Tage mit 14 eingeschleusten Angriffen, in
dem Autopilot keinen verpasste, bei jedem unterbrechungspflichtigen Angriff innerhalb eines Takts unterbrach und an ruhigen Tagen im Mittel
höchstens eine Unterbrechung pro Tag auslöste; die Datenbankmigration auf SQLite und PostgreSQL 16.

**Noch nicht verifiziert**: eine Schattenwoche in einem echten Netzwerk (die Zahlen oben stammen aus einem synthetischen);
Hin-und-zurück-Läufe mit echten Telefonen unter Android und iOS; der Prompt-Injection-Korpus gegen jeden echten KI-Anbieter
und jedes lokale Modell; eine externe Prüfung des Freigabeprotokolls und der Abwehr gegen Injection; die Zustellung
über die echten Dienste ntfy, Web Push und Telegram (getestet ist nur gegen lokale Simulationen);
[Autopilot darf sperren](#autopilot-darf-sperren-experimentell) auf echten Geräten. Deshalb bleibt die Kennzeichnung
„experimentell“.

## Selbst messen: das Replay-Werkzeug

`denis autopilot-replay export.jsonl` führt die echte Entscheidungsschleife über einen anonymisierten Export von Warnungen
mit simulierter Uhr und simuliertem Besitzer aus und gibt die Unterbrechungen pro Tag, die verpassten eingesetzten
Angriffe, die gestellten Fragen und den Anteil aus, den Sie rückgängig gemacht hätten. Es ist schreibgeschützt: Es verwendet eine
Wegwerf-Datenbank im Speicher und gibt auf den Bildschirm aus. Optionen: `--provider none|fake|obedient|local`
(nur Regeln; ein braves Scheinmodell; ein Scheinmodell, das feindlichen Namen gehorcht; ein echter lokaler Server mit
`--local-url` und `--local-model`), `--owner never|approve|deny|approve-undo`, `--mode shadow|active`,
`--auto-file`, `--quiet-hours`, `--json`.

Jede Zeile des Exports ist eine Warnung: `{"ts": 1800000000, "type": "new_destination", "severity": "medium",
"score": 55, "asset": {"id": 3, "type": "camera", "name": "cam-3"}, "site": null, "details": {},
"seed": {"name": "camera exfiltrates", "must": false}}`. Eine Zeile mit `seed` ist ein eingeschleuster Angriff, den das
Replay nicht verpassen darf. Geben Sie einen echten Export nie unverändert weiter: Entfernen Sie zuerst Namen und Adressen.

## Siehe auch

[Warnungen](alerting.md) zu Kanälen und zur Richtlinie „nur wichtige“, [Sicherheit](security.md) zum
Freigabeprotokoll, [API](api.md) zu den Routen `/api/autopilot`, [Erkennungsregeln](detection-rules.md)
zu Ausnahmen und den Regeln, die die Warnungen auslösen.

<!-- source-sha256: 8469d80c4a6d2d5ef0e87f4c0feb91fe427003cf6a6b369a7e5e3adc08e59086 -->
