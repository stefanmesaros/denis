# KI-Sichtbarkeit

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/ai-visibility.md).*

DENIS kann Ihnen sagen, welche Geräte in Ihrem Netzwerk mit welchen KI-Diensten sprechen und welche Geräte selbst einen
KI-Server betreiben. Es tut das **nur anhand von Metadaten**: die Namen, die ein Gerät nachschlägt, den Servernamen einer
sicheren Verbindung und wie viele Bytes hinausgingen und zurückkamen. Es liest, speichert und zeigt nie, was gesagt wurde.

Diese Seite behandelt den **KI-Dienstkatalog** (die Liste der Namen, die DENIS als KI-Dienste kennt), Ihre **Richtlinie je
KI-Dienst** (die Entscheidung je Dienst, „Ihre Entscheidung“ in der Konsole) und die **Warnungen**, die beides verwenden, die
optionale **KI-Nutzungsübersicht** (welches Gerät an welchem Tag welchen KI-Dienst genutzt hat; standardmäßig aus) mit ihrer
Seite, ihren Einstellungen und ihrem Abschnitt in gespeicherten Berichten, sowie **lokale KI-Server**. Der Satz, den jeder
Bildschirm dazu trägt: **DENIS sieht, dass ein Gerät mit einem KI-Dienst gesprochen hat, nie, was gesagt wurde.**

Wo das in der Konsole liegt: **Governance, KI-Dienste** (`#ai-services`), der Schalter und die Aufbewahrung unter
**Einstellungen, Daten, KI-Nutzungsübersicht** (`#settings/data/ai-use`), eine Zeile im Gerätefenster, eine Karte in der
Übersicht, eine Zeile im Zustand und der Abschnitt „KI-Nutzung“ jedes Berichts, den Sie speichern. Die KI, die DENIS selbst
verwendet (Einstellungen, KI-Funktionen), ist etwas anderes: siehe „Die eigenen Aufrufe von DENIS“ unten.

## Was gesehen wird und was nicht

| Gesehen | Nicht gesehen |
|---|---|
| Welches Gerät einen Namen nachgeschlagen hat, der im Katalog steht (braucht [passives DNS](passive-dns.md)) | Was gesendet wurde: die Frage, die Antwort, eine Datei, ein Bild, eine Stimme |
| Den Servernamen einer sicheren Verbindung, wenn die Erfassungseinstellung für Namen auf der Leitung an ist | Welches Modell geantwortet hat |
| Wie viel ein Gerät an eine nachgeschlagene Adresse gesendet und von ihr empfangen hat (braucht `--flows`) | Welches Konto: Ein Firmenkonto und ein privates verwenden dieselben Namen |
| Welche Geräte in Ihrem Netzwerk einen KI-Server betreiben (Port-Scan) und ob das Internet ihn erreicht hat | Ob ein Name, der auch für anderes genutzt wird (eine Suite, eine Firmenwebsite), der KI-Teil war: DENIS sagt „kann KI enthalten“ und kann es nicht feststellen |
| | Durch DNS über HTTPS, Encrypted Client Hello oder ein VPN verborgene Namen |
| | Einen Assistenten, der in einer App auf dem Gerät läuft (kein Netzwerkverkehr) |
| | Was ein Agent als Nächstes getan hat: Getrennte Verbindungen sind getrennte Zeilen |

Alles an einen KI-Dienst in der Cloud ist verschlüsselt, und DENIS bricht die Verschlüsselung nicht auf. Es verspricht nicht,
zu sehen, „was an“ einen Dienst „gesendet wird“. Es sieht, dass etwas hinausging, wie viel und von welchem Gerät.

## Der Katalog

Der Katalog ist eine kurze Liste mit Quellenangaben: `data/ai_services.json`, erzeugt von `tools/ai-services/gen.py` aus
`tools/ai-services/services.tsv`. Jeder Dienst hat:

* `names`: Domainnamen. Ein Name deckt alles darunter ab (`chatgpt.com` deckt `files.chatgpt.com` ab); der spezifischste
  aufgeführte Name gewinnt, sodass ein API-Host unter einem gemeinsamen Firmennamen unterschieden wird. Der Abgleich erfolgt
  auf ganze Labels, nie auf einen Teil eines Worts.
* `kind`: `chat`, `api`, `coding`, `media`, `agent`, `suite`, `device` oder `router`.
* `ai_only`: `true`, wenn die Namen nur KI-Nutzung tragen. `false` markiert einen auch für anderes genutzten Namen. Er wird
  als „kann KI enthalten“ gezeigt und nie als KI-Nutzung gezählt.
* `basis`, `source`, `read`: wie sicher die Zeile ist, die Adresse, aus der sie stammt, und das Lesedatum.
  **dokumentiert** heißt, dass ein Hersteller- oder Standarddokument es sagt; **beste Vermutung** heißt Praxis, eine
  Drittquelle oder ein Schluss; **verifiziert** heißt an echtem Verkehr oder echten Geräten gesehen. Im Katalog ist noch
  nichts verifiziert. Eine Zeile ist so sicher wie ihr schwächster Name. Der Generator lehnt eine Zeile ohne Quelladresse
  oder Lesedatum ab.

Die Liste ist **nicht vollständig und kann es nicht sein**: Namen ändern sich, neue Dienste erscheinen, und manche verwenden
gemeinsame Namen. Der Katalog enthält die großen Dienste und die, die ihre Netzwerknamen veröffentlichen; Bild-, Sprach- und
Videodienste, die meisten Programmierwerkzeuge, Schreibassistenten, Browserassistenten, Assistenten in smarten Lautsprechern
und gehostete Agentenplattformen sind **noch nicht darin**, weil ihre Namen nicht bei jedem Anbieter gelesen wurden. Fügen
Sie sie als eigene Zeilen hinzu (unten).

Der Katalog wird mit dem Programm ausgeliefert. DENIS lädt nie eine Liste Dritter herunter. Solange Sie **Einstellungen,
Daten, „Mitgelieferte Listen automatisch aktualisieren“** eingeschaltet haben, kommt ein neuerer Katalog durch dieselbe
signierte Datei wie die anderen mitgelieferten Listen (`lists.json`, gegen den Release-Schlüssel geprüft; eine ältere oder
viel kleinere Datei wird abgelehnt und die vorherige Liste bleibt). Besteht nur der KI-Teil dieser Datei seine Prüfung nicht,
werden die anderen Listen darin trotzdem übernommen, die bisher verwendete Liste der KI-Dienste bleibt (die mitgelieferte,
wenn noch keine übernommen wurde), und der Zustand nennt den abgelehnten Teil (Code `ai_catalogue_refused`) mit dem Grund.
Ist der Schalter aus, ist der Katalog der, der mit Ihrer Version kam.

### Eigene Zeilen und das Abschalten einer mitgelieferten Zeile

`GET /api/ai-services` zeigt den verwendeten Katalog. `PUT /api/ai-services` (ein an der Konsole angemeldeter Administrator,
nie ein API-Token) ersetzt Ihre eigenen Zeilen und die Liste der mitgelieferten Dienste, die abgeschaltet sind:

```json
{"own": [{"name": "Our model server", "names": ["models.example.org"], "kind": "api", "ai_only": true}],
 "off": ["poe"]}
```

Die ganze Änderung wird abgelehnt, wenn irgendein Teil falsch ist. Die Antwort ist `400` mit `{error, code, detail}`:

| Code | Bedeutung |
|---|---|
| `ai_catalogue_name_invalid` | Ein Name ist keine Domain, die DENIS abgleichen kann: eine Adresse, ein einzelnes Wort oder ein öffentliches Suffix wie `co.uk`. `detail` nennt ihn. |
| `ai_catalogue_row_invalid` | Eine Zeile hat keinen Namen, keine Domain oder eine Art, die nicht zu den acht gehört. |
| `ai_catalogue_too_many` | Mehr als 40 eigene Zeilen oder 400 eigene Namen. |
| `ai_catalogue_duplicate` | Ein Name oder eine Zeile ist zweimal aufgeführt. |
| `ai_catalogue_unknown_service` | Eine abgeschaltete ID steht nicht in der mitgelieferten Liste. |

Eine Änderung wird als `ai_catalogue.change` nur mit Anzahlen, ohne Namen, ins Audit-Protokoll geschrieben. Der Katalog ist
einer je Installation: Die Konsole eines Mandanten kann ihn nicht ändern.

In der Konsole ist das die Karte **Liste der KI-Dienste** unter Einstellungen → Daten (`#settings/data/ai-list`; die Seite
KI-Dienste verlinkt mit „Liste ändern“ dorthin). Sie zeigt das Datum der Liste und woher die mitgelieferten Zeilen stammen,
Ihre eigenen Zeilen (Name, Anbieter, Art, Domainnamen) und die mitgelieferten Zeilen, die Sie abgeschaltet haben. Ein
Administrator der ganzen Installation fügt eigene Zeilen hinzu, bearbeitet und entfernt sie und schaltet eine mitgelieferte
Zeile ab und wieder an; jede Bearbeitung bleibt in der Karte, bis **Liste speichern** sie als eine Änderung sendet, sodass
eine Ablehnung alles so lässt, wie Sie es eingegeben haben, und den Fehler in einem eigenen Satz nennt. Die Grenzen
(40 eigene Zeilen, 400 Namen) sind die, die der Server angibt. Alle anderen, auch ein Standortadministrator und ein
MSP-Techniker, lesen die Karte, können sie aber nicht ändern. Im Browser wird nichts gespeichert.

### Die eigenen Aufrufe von DENIS

Wenn Sie einen Schlüssel für „Mit KI erklären“ setzen, ruft der Rechner, auf dem DENIS läuft, einen KI-Anbieter auf. Das ist
DENIS bei der Arbeit für Sie, kein in Ihrem Netzwerk genutzter KI-Dienst. Der DENIS-Host ist anhand seiner eigenen Adressen
ausgeschlossen: Ein Name, den er nachschlägt, wird nie als KI-Nutzung bewertet, welcher Name es auch sei.

### Wenn die Liste alt ist

Ist der verwendete Katalog älter als 180 Tage, zeigt der Zustand eine Warnung. Sie nennt das Alter und was zu tun ist: DENIS
aktualisieren oder die automatische Aktualisierung der mitgelieferten Listen einschalten. Sie sagt nicht, dass mit Ihrem
Netzwerk etwas nicht stimmt.

## Ihre Richtlinie je KI-Dienst

Für jeden Dienst des Katalogs treffen Sie eine von drei Entscheidungen, für den ganzen Mandanten und, wo Sie es brauchen, je
Standort:

| Entscheidung | Was DENIS tut |
|---|---|
| **Erlaubt** | Zählt die Nutzung. Nie eine Warnung wegen der Nutzung. |
| **Nicht erlaubt** | Eine Warnung (mittel) einmal je Gerät und Tag, an jedem Tag, an dem ein Gerät ihn nutzt, auch während DENIS noch lernt. |
| **Nicht geprüft** (der Standard für jeden Dienst) | Lernt still, während DENIS Ihr Netzwerk lernt; danach eine Warnung (niedrig) beim ersten Mal, dass ein Gerät ihn nutzt, dann für dieses Gerät nie wieder. |

`GET /api/ai-services/policy` (jeder angemeldete Benutzer, auch API-Token) zeigt jeden Dienst des Katalogs mit der
Entscheidung für den ganzen Mandanten, den Entscheidungen je Standort, die Sie sehen dürfen, und wer die Richtlinie wann
gespeichert hat. `PUT /api/ai-services/policy` (ein Administrator aller Standorte, an der Konsole angemeldet, nie ein
API-Token) ersetzt sie:

```json
{"services": {"openai-chatgpt": "allowed", "deepseek": "not_allowed"},
 "sites": {"branch-office-agent-id": {"openai-chatgpt": "not_allowed"}},
 "quiet_allowed_uploads": false}
```

Ein Standort wird durch seine Agent-ID benannt; `""` ist der lokale Standort. Die Entscheidung eines Standorts hat bei diesem
Dienst Vorrang vor der des Mandanten. Die ganze Änderung wird abgelehnt, wenn irgendein Teil falsch ist, mit `400` und
`{error, code, detail}`:

| Code | Bedeutung |
|---|---|
| `ai_policy_decision_invalid` | Eine Entscheidung ist nicht `allowed`, `not_allowed` oder `not_reviewed`. |
| `ai_policy_unknown_service` | Eine Dienst-ID steht nicht im verwendeten Katalog (mitgelieferte Zeilen und Ihre eigenen). |
| `ai_policy_unknown_site` | Ein Standort ist weder `""` noch die ID eines Ihrer Agenten. |
| `ai_policy_too_many` | Mehr als 64 Standorte oder mehr Entscheidungen in einem Geltungsbereich, als der Katalog Dienste hat. |
| `ai_policy_changed` (`409`) | Der Anfragekörper nannte `if_at` (das `at`, das der Aufrufer gelesen hat), und die gespeicherte Richtlinie ist neuer: Jemand anderes hat sie geändert. Lesen Sie sie erneut. Ohne `if_at` wird die Richtlinie wie bisher ersetzt. |

Eine Änderung wird als `ai_policy.change` nur mit Anzahlen, ohne Dienst- oder Standortnamen, ins Audit-Protokoll geschrieben
und wirkt innerhalb von Sekunden auf die Erkennung. Die Richtlinie gehört zu jedem Mandanten: In einer MSP-Installation
entscheidet jeder Kunde seine eigene, und der Techniker des MSP kann sie lesen und nie ändern.

## Warnungen

| Regel | Wann | Braucht |
|---|---|---|
| [`ai_service_first_use`](detection-rules.md#ai_service_first_use-ein-ki-dienst-wird-zum-ersten-mal-genutzt-braucht-passives-dns-oder-die-erfassung-von-servernamen) | Ein Gerät nutzt einen KI-Dienst, bewertet nach Ihrer Richtlinie (oben). | passives DNS oder die Erfassung von Servernamen |
| [`upload_to_ai_service`](detection-rules.md#upload_to_ai_service-ein-großer-upload-zu-einem-ki-dienst-braucht---flows-und-passives-dns) | Ein Gerät sendet 20 MB oder mehr an einem Tag an einen KI-Dienst; bei einem als Erlaubt markierten Dienst erst ab 200 MB, oder nie, wenn `quiet_allowed_uploads` gesetzt ist. Beide Schwellen sind beste Vermutung und lassen sich auf der Seite Regeln ändern. | `--flows` und passives DNS |
| [`ai_service_from_unusual_device`](detection-rules.md#ai_service_from_unusual_device-ein-ki-dienst-wird-von-einem-server-oder-industriegerät-genutzt-braucht-passives-dns-oder-die-erfassung-von-servernamen) | Ein Server, NAS, Hypervisor, Speichersystem, eine Kamera, ein Drucker, ein Industriegerät oder ein Gerät auf Purdue-Ebene 3 oder darunter nutzt einen KI-Dienst. Ihre Richtlinie bringt sie nicht zum Schweigen. Wird für Industriegeräte nie stumm geschaltet. | passives DNS oder die Erfassung von Servernamen |

Wie sicher eine Warnung ist: Die Zuordnung eines Namens zu einem Dienst ist **dokumentiert** für die Zeilen, deren Grundlage
das sagt, und **beste Vermutung** für die anderen (jede Warnung nennt die Grundlage der Zeile). Dass ein Name gesehen wurde,
ist das, was DENIS beobachtet hat. Keine dieser Regeln wurde bisher an echtem Verkehr **verifiziert**.

Woran sich jede KI-Regel hält:

* **Nur Namen.** Ein Name wird im Speicher mit dem Katalog abgeglichen und vergessen; ein Name, der nicht darin steht, wird
  nie aufbewahrt. Die Regeln verwenden nur Namen, die DENIS ohnehin liest (passives DNS und der TLS-Servername, wenn die
  Erfassung von Namen auf der Leitung an ist); sie vergrößern die Erfassung nie.
* **Ein gemeinsamer Name ist nie ein Beweis.** Eine Zeile mit `ai_only: false` („kann KI enthalten“) löst nie eine Warnung
  aus. Soll ein solcher Name bewertet werden, fügen Sie eine eigene Zeile mit `ai_only: true` hinzu.
* **Keine Benutzernamen in Warnungen.** Eine Warnung geht an API-Token, den Techniker des MSP, Benachrichtigungen und
  Exporte. Welcher Benutzer hinter einem Gerät saß, zeigt das Gerätefenster unter der Identitätseinstellung
  (`identity_visible_to`), nicht die Warnung.
* **Keine Bewertung von Personen.** Die Regeln beurteilen ein Gerät und einen Dienst, nie den Charakter oder die
  Produktivität einer Person.
* **Der DENIS-Host wird nie bewertet**, ebenso wenig die Abfragen eines lokalen DNS-Servers (es sind die seiner Clients).
* **Neue Regeln werden zurückgehalten.** In einer bereits bestehenden Installation kommen sie ausgeschaltet mit der
  Markierung *Neu in 4.8.0* an; in einer neuen Installation sind `ai_service_first_use` und `upload_to_ai_service` aus, bis
  Sie sie annehmen, weil sie eine Überwachung von Menschen bei der Arbeit sind. `ai_service_from_unusual_device` ist in
  einer neuen Installation an: Sie bewertet Server und Industriegeräte, keine Menschen.

## Die KI-Nutzungsübersicht

Standardmäßig aus. Wenn ein Administrator sie einschaltet, hält DENIS **eine Zeile je Gerät, KI-Dienst und Tag** fest:
Verbindungen, Bytes hinaus und herein, wie die Namen gesehen wurden, die Stunden des Tages, in denen er genutzt wurde, sowie
den ersten und letzten Zeitpunkt. Es hält keinen Namen fest, der nicht auf der Liste der KI-Dienste steht, keine Adresse,
keinen Benutzernamen und keinen Inhalt. Warnungen zu KI-Diensten funktionieren auch ohne sie.

* **Der Tag** ist der Tag des eigenen Standorts des Geräts (seine Zeitzone) oder dieses Servers, wenn der Standort keine hat.
* **Gesehen und zugeordnet** werden auseinandergehalten. Ein Dienst wird *gesehen*, wenn ein Name auf der Liste vom Gerät
  nachgeschlagen (DNS-Antwort) oder als TLS-Servername gesendet wurde. Die Bytes werden *zugeordnet*: nach der Adresse
  gezählt, die das Gerät nachgeschlagen hat; bedient eine Adresse mehrere Namen, können also manche Bytes zu einer anderen
  Website gehören (beste Vermutung, `bytes_basis: "dns_answer_of_address"`). Solange das Verfolgen von Verbindungen aus ist,
  werden keine Bytes gezählt (`null`, nie 0).
* **Nie aufgezeichnet**: auch für anderes genutzte Namen (die Zeilen „kann KI enthalten“), der DENIS-Host, die Abfragen eines
  lokalen DNS-Servers. Server und Industriegeräte werden aufgezeichnet.
* **Grenzen**: höchstens 32 Dienste je Gerät und Tag und 500.000 Zeilen je Mandant. An der Grenze wird eine vorhandene Zeile
  weiter aktualisiert und keine neue angelegt; was übersprungen wird, wird gezählt (`limits.dropped_24h`). Ein Gerät, das die
  nachgeschlagenen Namen verbirgt (DNS über HTTPS, Encrypted Client Hello, ein VPN), fehlt hier; es steht nicht auf null.
* **Wie lange**: standardmäßig 30 Tage, 1 bis 90, nie länger als die allgemeine Aufbewahrung. **Das Ausschalten löscht
  nichts**: Nichts Neues wird aufgezeichnet, und die Zeilen altern heraus. Nur „Alle löschen“ (`DELETE /api/ai-use`) entfernt
  sie sofort; dabei wird Ihr Passwort erneut verlangt (oder, bei einem Konto ohne Passwort, eine Anmeldung aus den letzten
  zehn Minuten), und auch die noch auf das Schreiben wartenden Zeilen werden verworfen, sodass danach keine zurückkommt. Das
  Löschen eines Geräts oder das Entfernen eines Standorts entfernt die Zeilen dieser Geräte, auch die noch wartenden; das
  Zusammenführen zweier Geräte addiert die Zeilen, unter SQLite wie unter PostgreSQL; „Alle Daten löschen“ leert sie.
* **Benutzernamen** werden nie gespeichert. Sie werden beim Lesen aus den Anmeldungen (RADIUS-Accounting) des Geräts
  zugeordnet, die den Tag überschneiden, und nur einer Person gezeigt, deren Rolle mindestens die für Anmeldungen festgelegte
  ist (`identity_visible_to`; standardmäßig Bearbeiter). Ein API-Token und der Techniker des MSP sehen sie nie
  (`identity: "hidden"`); ohne Anmeldequelle sagt die Antwort `identity: "none"`. Die Zusammenfassung für die Übersicht
  enthält nie einen Benutzernamen.

**Im Gerätefenster und in der Übersicht.** Solange die Übersicht an ist, zeigt das Fenster eines Geräts, was dieses Gerät
genutzt hat. In der **Übersicht** nennt eine Zeile unter den Geräteinformationen bis zu drei KI-Dienste, jeweils als Link zu
seiner Zeile auf der Seite KI-Dienste: **täglich** heißt, dass er an 5 oder mehr der letzten 7 Tage genutzt wurde, sonst die
Zahl der Tage, an denen er im Zeitraum genutzt wurde (**3 Tage**, **1 Tag**); mehr als drei enden mit „und 2 weitere“. Unter
**Datenverkehr**, über den Verbindungen, führt die Karte **KI-Dienste** je Dienst auf: Ihre Entscheidung (ein Zeichen, das
Wort und eine Rahmenform, nie Farbe allein), die Tage, an denen er genutzt wurde, die Stunden des Tages, in denen er genutzt
wurde (immer die Worte, zum Beispiel „zwischen 08:00 und 19:00“, mit einem Streifen aus 24 Zellen daneben; keine Stunde wird
spät oder ungewöhnlich genannt), den ersten und letzten Zeitpunkt, die gesendeten und empfangenen Bytes (mit **≈**
markiert: eine beste Vermutung, nach der vom Gerät nachgeschlagenen Adresse gezählt; „nicht gezählt“, solange das Verfolgen
von Verbindungen aus ist), wie DENIS den Namen gesehen hat, und einen Link zur offenen Warnung, wenn das Gerät an einem Tag
20 MB oder mehr an den Dienst gesendet hat. Unter der Tabelle: wer in dieser Zeit auf dem Gerät angemeldet war (nur für eine
Person, die die Identitätseinstellung zulässt; sonst sagt eine Zeile, dass es verborgen ist; nichts, wenn es keine
Anmeldequelle gibt), der Satz, dass DENIS sieht, dass ein Gerät mit einem KI-Dienst gesprochen hat, und nie, was gesagt
wurde, und ein Link zu allen KI-Diensten. Solange die Übersicht aus ist, sagt die Zeile in der Übersicht „nicht aufgezeichnet
(die KI-Nutzungsübersicht ist aus)“ mit einem Link zu *Einstellungen, Daten*, und unter Datenverkehr wird nichts gezeichnet.
Die Karte **KI in Ihrem Netzwerk** der **Übersicht** (die dritte Karte der letzten Reihe) gibt es nur, solange die
KI-Nutzungsübersicht an ist: „4 Geräte nutzten diese Woche 6 KI-Dienste“, höchstens sechs Dienste mit ihren ersten Geräten
und zu jedem *Das ist in Ordnung* (ein Administrator der ganzen Installation; es setzt Erlaubt für das ganze Netzwerk, mit
**Rückgängig**), *Sie haben gesagt, das ist in Ordnung*, *Sie haben Nein gesagt* oder, für alle anderen, *Noch nicht
entschieden*. Ist einem Gerät ein Verantwortlicher zugewiesen, ergänzt **Anzeigen für** den Eintrag *Geräte von
<owner>*, und jeder Dienst trägt dann eine sachliche Zeile („An 5 der letzten 7 Tage genutzt, zuletzt …“); nichts wird
verglichen, bewertet oder blockiert. Diese Bildschirme sind nur lesende Ansichten der oben beschriebenen Aufzeichnung. Wie
sicher DENIS bei den Zahlen ist: dokumentiert für die Liste, beste Vermutung für die Bytes; an echtem Verkehr ist noch nichts
verifiziert.

| Route | Wer | Was |
|---|---|---|
| `GET /api/ai-use?days=&site=&department=&device_type=` | jeder Leser (API-Token: Bereich Inventar) | eine Zeile je im Zeitraum genutztem Dienst, mit Ihrer Entscheidung, Geräten, Benutzern, Standorten, aktiven Tagen, Bytes |
| `GET /api/ai-use/services/{id}` | jeder Leser | die Geräte eines Dienstes |
| `GET /api/ai-use/summary?days=&owner=` | jeder Leser | die Karte der Übersicht (keine Benutzernamen) |
| `GET /api/ai-use/export.csv` | jeder Leser | eine Zeile je Gerät, Dienst und Tag; höchstens 50.000 Zeilen (10.000 für ein Token) |
| `GET /api/assets/{id}/ai-use` | jeder Leser des Gerätestandorts | das Gerätefenster |
| `GET /api/ai-use/settings` | jeder Leser (Bereich Einstellungen) | der Schalter, die Aufbewahrung, was gerade aufgezeichnet wird |
| `PUT /api/ai-use/settings` | ein Administrator aller Standorte, angemeldet (nie ein Token, nie der Techniker des MSP) | `{enabled?, retention_days?}` |
| `DELETE /api/ai-use` | ein Administrator aller Standorte, mit erneutem Passwort (der Techniker des MSP auf der Stufe Admin, mit einem zweiten Faktor aus den letzten zehn Minuten) | entfernt jede Zeile |

Das Umschalten, die Aufbewahrung und das Alle-Löschen werden ins Audit-Protokoll geschrieben (`ai_use.settings`,
`ai_use.purge`, der Export als `ai_use.export`), nur mit Anzahlen. **Informieren Sie Ihre Benutzer**, bevor Sie sie
einschalten: siehe Datenschutz unten. An einem echten Netzwerk ist noch nichts zum KI-Verkehr verifiziert: Die Zahlen sind
das, was die Aufzeichnung enthält, keine von DENIS geprüfte Messung.

### Die Seite, die Einstellungen und der Zustand

* **Die Seite** (Governance, KI-Dienste; siehe den [Konsolen-Rundgang](tour.md#ki-dienste)) hat eine Zeile je im Zeitraum
  genutztem Dienst: Ihre Entscheidung, Geräte, Benutzer (nur wo Sie sie sehen dürfen), Standorte, Nutzungstage und Bytes als
  beste Vermutung gekennzeichnet. Klicken Sie auf einen Dienst, um seine Geräte auszuklappen. Ein Administrator der ganzen
  Installation setzt die Entscheidung in der Zeile; die Seite funktioniert für die Entscheidungen auch, während die
  Übersicht aus ist. Gemeinsame Namen („kann KI enthalten“) werden aufgeführt und nie gezählt. **CSV exportieren** liefert
  eine Zeile je Gerät, Dienst und Tag (Spalten in der [API](api.md)).
* **Einstellungen, Daten, KI-Nutzungsübersicht** enthält den Schalter (standardmäßig aus; das **Einschalten** fragt einmal
  nach, mit dem Satz zur Überwachung von Mitarbeitenden), die Aufbewahrungszeit der Zeilen (1 bis 90 Tage, Standard 30, nie
  länger als die allgemeine Aufbewahrung), was gerade aufgezeichnet wird, welche Namen DENIS liest (passives DNS,
  Servernamen auf der Leitung, Verfolgen von Verbindungen) und **Alle KI-Nutzungsdaten löschen**. Nur der eigene
  Administrator des Kunden kann sie ändern; ein MSP-Techniker kann es nicht.
* **Zustand** hat die Zeile „KI-Nutzungsübersicht“ (an oder aus, aufgezeichnete Zeilen und Geräte) und zwei Warnungen, von
  denen keine sagt, dass mit dem Netzwerk etwas nicht stimmt: `ai_use_no_source` (die Übersicht ist an, aber DENIS liest
  keine Namen und zeichnet deshalb nichts auf: schalten Sie passives DNS oder die Erfassung von Servernamen ein) und
  `ai_use_at_limit` (Zeilen wurden an der Grenze von 500.000 übersprungen: verkürzen Sie die Aufbewahrungszeit oder
  löschen Sie sie).

### In einem gespeicherten Bericht

Jeder Bericht, den Sie speichern (von Hand oder nach Zeitplan), bekommt den Abschnitt **KI-Nutzung** nach den Warnungen. Er
wird beim Speichern des Berichts erstellt und ist dann wie jeder andere Teil der Seite **eingefroren**: Eine später geänderte
Entscheidung oder später gelöschte Zeilen ändern einen bereits gespeicherten Bericht nicht. Der Live-Bericht („Einen
Live-Bericht ohne Speichern öffnen“) enthält ihn nicht.

* Der Zeitraum und „Entscheidungen wie beim Speichern dieses Berichts (zuletzt gespeichert von … am …)“ und das Datum der
  Liste der KI-Dienste.
* „10 Geräte nutzten 6 KI-Dienste. Entscheidungen: 2 erlaubt, 1 nicht erlaubt, 3 nicht geprüft.“ und eine Zeile je Dienst:
  Art, Entscheidung, Geräte, Nutzungstage, gesendete und empfangene Bytes (beste Vermutung oder „nicht gezählt“, solange das
  Verfolgen von Verbindungen aus ist) und wie sicher die Listenzeile ist (dokumentiert, beste Vermutung oder verifiziert).
* **Geräte je Dienst**: höchstens zehn Gerätenamen je Dienst, die meisten Tage zuerst, mit dem Standort, dann „und N weitere“.
* **Uploads über der Schwelle**: die Warnungen `upload_to_ai_service` des Zeitraums (Tag, Gerät, Dienst, Bytes an diesem
  Tag, Schwelle, Warnungsnummer und ob sie bestätigt ist).
* **KI-Server im Netzwerk**: die Geräte, auf denen der Port-Scan einen gefunden hat, wie sicher (durch seine Antwort bestätigt
  oder Port-Vermutung) und ob das Internet ihn im Zeitraum erreicht hat.
* **Was dieser Abschnitt nicht zeigen kann**: die fünf Grenzen unten und der Satz „Dies ist ein Inventar, keine Aussage über
  die Einhaltung eines Gesetzes oder Standards.“

**Nie ein Benutzername**, weil ein gespeicherter Bericht per Mail verschickt und per Link geteilt wird. Ist die Übersicht in
diesem Moment aus, besteht der Teil über die Dienste aus einem Satz, der das sagt; die Uploads und die KI-Server bleiben (sie
stammen aus Warnungen und dem Port-Scan, die ohne die Übersicht funktionieren). Gibt es gar nichts zu sagen, wird der
Abschnitt weggelassen. Ein Bericht ist so alt wie sein Datum: Die Entscheidungen und die Zahlen sind die jenes Tages.

### Wie sicher, an einer Stelle

Dieselben drei Wörter werden auf dieser Seite und in der Konsole verwendet. **dokumentiert**: ein Hersteller- oder
Standarddokument sagt es. **beste Vermutung**: Praxis, eine Drittquelle oder ein Schluss (jede Byte-Zahl ist eine, weil die
Bytes nach der vom Gerät nachgeschlagenen Adresse gezählt werden). **verifiziert**: an echtem Verkehr oder echten Geräten
gesehen. Nichts zum KI-Verkehr, zu den KI-Regeln, zur Übersicht oder zu lokalen KI-Servern ist bisher an einem echten
Netzwerk verifiziert. Die Übersicht trägt keine Kennzeichnung „Experimentell“: Sie ist Opt-in und standardmäßig aus.

### Grenzen, klar gesagt

* DENIS sieht nicht, was gesagt wurde, welches Modell geantwortet hat oder ob ein Firmenkonto oder ein privates benutzt wurde.
* Ein Gerät, das die nachgeschlagenen Namen verbirgt (DNS über HTTPS, Encrypted Client Hello, ein VPN), fehlt; es steht nicht
  auf null.
* Der KI-Teil einer Suite wird nicht gezählt; ein Assistent in einer App erzeugt keinen eigenen Verkehr.
* Die Liste der KI-Dienste ist kurz und mit Quellen versehen, nicht vollständig, und Bytes werden nach der vom Gerät
  nachgeschlagenen Adresse gezählt.
* Die Übersicht ist ein Inventar, keine Aussage über die Einhaltung eines Gesetzes oder Standards.

## Datenschutz

KI-Nutzung sind personenbezogene Daten. In einem Unternehmen ist es Überwachung von Mitarbeitenden, festzustellen, welchen
KI-Dienst eine Person wann nutzt. Viele Länder verlangen eine Rechtsgrundlage, eine Verhältnismäßigkeitsprüfung vor dem Start
und die Information der Mitarbeitenden; in manchen Ländern hat ein Betriebsrat mitzureden. **Das ist keine Rechtsberatung**:
Fragen Sie die Ihre. Was DENIS tut, um dies klein zu halten:

* Es ist **standardmäßig aus**, und das Einschalten fragt einmal nach und sagt das.
* Es hält **nur Metadaten** fest: eine Zeile je Gerät, Dienst und Tag, mit Anzahlen und Zeiten. Keinen Inhalt, keine Adresse,
  keinen Namen, der nicht auf der Liste der KI-Dienste steht, und **keinen Benutzernamen** (ein Benutzer wird erst beim Lesen
  aus Anmeldungen zugeordnet, und nur für eine Person, deren Rolle ihn sehen darf).
* Es bewahrt die Zeilen **30 Tage** auf, sofern Sie nicht 1 bis 90 wählen, und Sie können sie alle auf einmal löschen.
* Es ordnet und bewertet nie eine Person: Es gibt keine Liste der „Top-Benutzer“.
* Der Katalog enthält keine Kundendaten, und DENIS sendet zur Einordnung keine Namen oder Anzahlen an einen externen Dienst.

## KI-Server in Ihrem eigenen Netzwerk

Viele Menschen betreiben selbst einen KI-Server (Ollama, LM Studio, ComfyUI, eine Vektordatenbank, ein
Automatisierungswerkzeug). Ein solcher Server ist oft von jedem Gerät im Netzwerk erreichbar und manchmal aus dem Internet,
ohne Passwort. DENIS findet sie auf zwei Wegen und sagt Ihnen, wie sicher es ist:

| Wortlaut | Was er bedeutet | Wie sicher |
|---|---|---|
| `Ollama (port guess)` | Ein Gerät hat den Port offen, den Ollama gewöhnlich nutzt (11434). Ports lassen sich ändern, und eine Portnummer beweist nie einen Dienst. | beste Vermutung (IANA hat 11434 für Ollama registriert, der Port ist also dokumentiert; dass dieses Gerät ihn betreibt, ist eine Vermutung) |
| `Ollama, confirmed by its answer` | Der Dienst hat auf ein einzelnes schlichtes `GET /` mit `Ollama is running` im letzten Port-Scan des Geräts geantwortet. DENIS behält den Zeitpunkt des Scans zusammen mit der Antwort; wurde die Antwort bei einem späteren Scan nicht erneut gelesen (der Port antwortete nicht rechtzeitig, oder dort antwortet jetzt ein anderer Dienst), ist es wieder eine Port-Vermutung, bis Ollama erneut antwortet. | dokumentiert (das ist die Antwort, die die eigene Dokumentation von Ollama beschreibt); von DENIS noch nicht an echten Geräten gesehen |

Die Ports sind: 11434 (Ollama), 1234 (LM Studio), 7860 (Gradio, auch text-generation-webui und Langflow), 8188
(ComfyUI), 6333 (Qdrant), 19530 (Milvus), 5678 (n8n), 9931 (llama.cpp-Server). Abgesehen von Ollama sind diese Ports
**beste Vermutung**. Die Ports 3000, 8000, 8080 und 8888 sind keine KI-Ports (viele andere Dinge nutzen sie): Dort
entscheidet allein der Seitentitel, und nur solange die Dienstabfrage (Einstellungen, Erfassung, Zertifikate und
Webseiten) an ist: „Open WebUI“, „ComfyUI“, „vLLM“ und „Jupyter“ werden so erkannt. Ein Titel zählt, solange die
Dienstabfrage ihn höchstens 14 Tage vor dem neuesten Port-Scan des Geräts gelesen hat; ein älterer, oder einer, der
vor 4.10.1 und seitdem nicht wieder gelesen wurde, zählt nichts, bis die Abfrage ihn erneut liest. Jupyter ist ein
Notebook-Server, kein KI-Server: Er wird auf dieselbe Weise benannt, seine Rolle ist aber „Notebook-Server“, und die
Warnung sagt **Notebook-Server aus dem Internet erreichbar, Passwort: nicht feststellbar**.

Wie es funktioniert und was es nicht tut:

* Der Port-Scan prüft diese Ports wie jeden anderen Port. Er läuft nie unter `--passive-only`, nie auf Industriegeräten und
  nie auf Bereichen, die Sie ausgeschlossen haben, genau wie bisher.
* Bei Ollama stellt DENIS ein schlichtes `GET /` an Port 11434 eines Geräts, bei dem der Scan diesen Port offen gefunden hat.
  Es fragt nichts anderes: keine Modellliste, keinen Prompt.
* Ein Gerät mit einem bestätigten KI-Server trägt in den Gründen seiner Typvermutung die Rolle „KI-Server“
  („Notebook-Server“ bei Jupyter). Sein Typ wird nicht geändert. Eine Port-Vermutung allein ergibt nie eine Rolle. In den
  Details der Warnung ist `ai_server.kind` `ai` oder `notebook`.
* Die Warnung „eingehend aus dem Internet“ (eine aus dem Internet zu einem Gerät geöffnete Verbindung) nennt den Server in
  ihrem Beleg. Wo die Antwort beweist, dass kein Passwort verlangt wurde (Ollama hat keine Anmeldung und hat eine anonyme
  Anfrage beantwortet), sagt die Warnung: **KI-Server ohne Passwort, aus dem Internet erreichbar**. Wo DENIS den Server nach
  einem Seitentitel benannt hat, sagt sie „Passwort: nicht feststellbar“; bei einer Port-Vermutung sagt sie nichts über ein
  Passwort.
* Seit 4.11.0 ist ein bestätigter KI-Server auch ein stehender [Befund](detection-rules.md#ki-server-als-befunde) an
  seinem Gerät: `ai_server_present` (niedrig) und `ai_server_open` (mittel), weil seine Startseite ohne Anmeldung
  antwortet. Eine Vermutung aus dem Port oder ein Seitentitel allein ergibt keinen Befund.
* Die Abhilfe liegt bei dem, der den Server betreibt: ihn nur auf der lokalen Adresse lauschen lassen oder hinter einen Proxy
  stellen, der ein Passwort verlangt. DENIS verändert den Server nicht.

<!-- source-sha256: 266a3be233c1d6874b80b1a2c7432280fae301472d073b480e05fa8c3da86f25 -->
