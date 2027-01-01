# Bedrohungslisten

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/threat-lists.md).*

Bedrohungslisten sind Listen von Adressen, Netzen, Domainnamen und Webadressen, die Sie selbst hinzufügen, neben den Quellen
unter *Einstellungen → Daten → Quellen für Bedrohungslisten*, gelesen aus einer Datei, die Sie einfügen oder
hochladen, von einer Webadresse, von einem TAXII-2.1-Server oder aus einem MISP-Feed. DENIS liefert keine Liste mit und ruft
nichts von einer Liste ab, die Sie nicht angelegt haben. Für die Listen, die Sie hinzufügen, sind Sie verantwortlich. Diese
Seite beschreibt, was in dieser Version existiert: die Listen, ihre Grenzen und ihre Einstellungs-API, die Oberfläche, auf der
Sie sie verwalten, die Formate und die Abrufregeln, die Erkennungsregeln, die sie verwenden, das Sperren aus einer Liste
und was das kostet.

## Listen, Grenzen und die Einstellungs-API

**Eine Liste** hat einen Namen (1 bis 60 Zeichen, eindeutig ohne Beachtung der Groß-/Kleinschreibung), eine Quelle, eine
Aktion und ein paar Einstellungen.

| Einstellung | Bedeutung | Standard |
|---|---|---|
| Quelle | `paste`, `file`, `url`, `taxii` oder `misp`: woher die Einträge kommen | keiner, Sie wählen |
| Aktion | `alert`; `prepare_block` (alarmieren und eine Sperre vorbereiten, die auf Freigabe wartet); `auto_block` (automatisches Sperren, **experimentell**; seit 4.7.0 braucht die Wahl einen Administrator, der einen Namen sperren darf, und das Passwort, siehe unten) | `alert` |
| Aktualisierungsintervall | 15 Minuten bis 30 Tage, für die abgerufenen Quellen | täglich |
| Altersgrenze | Tage, nach denen ein Eintrag, der nicht erneut gesehen wird und keinen eigenen Ablauf hat, nicht mehr zählt; 0 nie | 30 |
| Eintragstypen | welche von Adresse, Domain und URL die Liste enthalten darf | alle |
| CSV-Spalte | für das Format `csv`: die Spalte mit den Einträgen, ein Kopfzeilenname oder eine Position ab 0 | die erste |
| Interne Adresse erlauben | die Adresse, von der die Liste abgerufen wird, darf in Ihrem Netzwerk liegen | aus |
| Einfaches http erlauben | die Adresse, von der die Liste abgerufen wird, darf `http` sein | aus |
| Eine HTTPS-Adresse zählt als ihr Host | siehe „Was ein Sensor sehen kann“ | aus |
| Eine bloße Domain deckt auch darunter ab | siehe „Einträge“ | aus |
| Bewertung | die Bewertung einer Warnung aus der Liste | 80 |

Seit 4.7.0 verlangt die Wahl `auto_block` das, was die automatische Wahl einer Regel von der Person verlangt: einen
Administrator, der handeln darf und die Berechtigung hat, einen Namen zu sperren, und das Passwort (`password` in der Anfrage;
ohne es `400 password_required`). Dasselbe gilt für eine Änderung einer schon selbst sperrenden Liste, die ändert, was sie
sperrt: ihre Quelle (Art, Adresse, Datei, Sammlung), wie sie gelesen wird (Format, CSV-Spalte, Eintragstypen, die Häkchen) oder
erneutes Einschalten, und für das erneute Einschalten von *Meine eigenen Listen verwenden*, solange eine solche Liste aktiviert
ist (alle Listen waren aus, also beginnt sie wieder zu sperren). Ihr Name, ihre Bewertung, ihr Intervall oder das Ausschalten
verlangen nichts weiter. In der Konsole fragt ein Schalter oder eine Änderung, die das Passwort braucht, in einem kleinen
Dialog danach. Die Einträge einer eingefügten oder aus einer Datei stammenden Liste, die selbst sperrt, sendet nur ein
Administrator, der einen Namen sperren darf. Der Audit-Eintrag `threat_list.update` hält die Aktion vorher und nachher fest.

### Die Probezeit einer Liste, die selbst sperrt

Seit 4.7.0 durchläuft eine auf `auto_block` gesetzte Liste dieselbe Probezeit wie eine Regel, die automatisch reagieren soll.
Während der Probezeit sperrt die Liste nichts selbst: Wenn die Automatik einen Namen der Liste gesperrt hätte, schreibt DENIS
auf, was es getan hätte (über welchen Connector, wie lange, oder warum es nicht gehandelt hätte), höchstens einmal je
vorbereiteter Sperre und Tag, und die vorbereitete Sperre wartet weiter auf eine Person, wie bei `prepare_block`. Die Probezeit
ist nach mindestens 7 Tagen, mindestens 3 Einträgen „hätte gesperrt“ (die Einträge eines Geräts eines Tages zählen einmal),
mindestens einem beurteilten Eintrag und mindestens 90 % richtigen unter den beurteilten bestanden, und ohne ein Urteil
„Falsches Gerät“ in den letzten 7 Tagen. Dann schaltet ein Administrator, der handeln darf und die Berechtigung zum Sperren
eines Namens hat, sie mit dem Passwort und dem getippten Satz AUTOMATIC ENFORCEMENT scharf, während die Durchsetzung, beide
Laborschalter und die Automatisierung durch Regeln an sind. Von da an sperrt die Liste selbst, hinter jeder Sicherung der
Automatik, was sie ab diesem Moment trifft; eine während der Probezeit vorbereitete Sperre wartet weiter auf eine Person, auch
wenn das Gerät die Liste nach dem Scharfschalten erneut trifft (seit 4.7.0 vergleicht DENIS den Zeitpunkt, zu dem die Sperre
vorbereitet wurde, nicht den letzten Treffer; eine in genau derselben Sekunde, in der die Liste scharf wurde, vorbereitete
Sperre wartet ebenfalls auf eine Person). Hat eine Person sie entschieden, bereitet ein neuer Treffer eine neue Sperre vor, die
die Liste selbst anwendet. Unmittelbar vor dem ersten Schreiben liest DENIS die Liste noch einmal: Eine Liste, die inzwischen
ausgeschaltet, gelöscht, auf eine andere Aktion gesetzt oder in eine neue Probezeit versetzt wurde, sendet nichts (seit 4.7.0).

* **Was eine neue Probezeit beginnt:** die Wahl von `auto_block` und eine Änderung dessen, was eine solche Liste sperrt: ihre
  Quelle (Art, Adresse, Datei, Sammlung), wie sie gelesen wird (Format, CSV-Spalte, Eintragstypen, die Häkchen), seit 4.7.0 eine
  Altersgrenze, die Einträge länger behält (erhöht oder auf nie gesetzt), und das Eingeben oder Ersetzen ihrer Zugangsdaten (ein
  anderes Konto eines Feeds kann andere Einträge sehen; DENIS kann einen erneuerten Schlüssel nicht von einem anderen Konto
  unterscheiden). Name, Bewertung, Intervall, eine niedrigere Altersgrenze, das Entfernen der Zugangsdaten sowie Aus- oder
  Wiedereinschalten behalten die Probezeit (oder den scharfen Zustand). Die Wahl einer anderen Aktion beendet sie.
* **Zurück auf eine ältere Version, während eine Liste in der Probezeit ist:** Ein älteres DENIS kennt keine Probezeit und würde
  jeden Treffer einer solchen Liste selbst sperren. Deshalb hebt seit 4.7.0 das erste Speichern, das eine Liste in eine
  Probezeit versetzt, den Kompatibilitätsboden der Datenbank auf 4.7.0 an ([Betrieb](operations.md), „Rolling back V76“): 4.6.x
  lehnt die Datenbank stattdessen ab, und der eingebaute Aktualisierer stellt beim Zurückrollen die vor der Aktualisierung
  gemachte Kopie wieder her. Eine scharf geschaltete Liste (durch eine Person oder durch die Aktualisierung) hebt ihn nicht an,
  und eine Datenbank ohne Liste in der Probezeit behält ihren Boden. Um ohne Wiederherstellung zurückzugehen, stoppen Sie DENIS
  und führen `denis secrets undo-v77` aus: Es setzt jede Liste, die selbst sperrt, auf `prepare_block` zurück (jede Sperre
  wartet auf eine Person), sofern ihre gespeicherte Probezeit nicht lesbar ist und eine scharfe Zeit nennt (eine Liste in ihrer
  Probezeit, eine ohne Probezeit-Text und eine, deren Text nicht gelesen werden kann, gehen alle zurück), und senkt den Boden in
  einer Transaktion.
* **Eine Liste ohne Probezeit** (von einer älteren Version von DENIS auf derselben Datenbank geschrieben) sperrt nicht selbst;
  ihr Speichern beginnt ihre Probezeit.
* **Listen, die vor 4.7.0 selbst gesperrt haben,** sperren von Anfang an weiter selbst, ohne Probezeit: Die Aktualisierung macht
  jede auf `auto_block` gesetzte Liste scharf, ob ein- oder ausgeschaltet, und sie handelt wie bisher bei jedem Treffer, auch
  bei einem, den sie vor der Aktualisierung gesehen hat. Die Konsole sagt „Blockiert selbst, wie schon vor DENIS 4.7.0.“ Eine
  nach der Aktualisierung auf `auto_block` gesetzte Liste oder eine Änderung dessen, was eine solche Liste sperrt, beginnt eine
  Probezeit wie oben.
* **Das Aufheben** einer von einer Liste gesetzten Sperre ist immer möglich, was auch immer aus ihrem Probezeit-Zustand wird.

In der Konsole zeigt die Liste ihren Probezeit-Zustand neben der Aktion; **Probezeit** öffnet die Einträge, wo jeder beurteilt
wird (Richtig, Hätte nicht handeln sollen, Falsches Gerät) und, sobald die Probezeit bestanden ist, das Formular, um sie scharf zu
schalten. Das Freigeben oder Ablehnen einer vorbereiteten Sperre der Liste beurteilt keinen Eintrag, anders als bei einer Regel.
Die API: `GET /api/threat-lists/{id}/trial` und `POST /api/threat-lists/{id}/trial/go-live` ([API](api.md)); ein
Eintrag wird mit `POST /api/nac/rule-trials/{id}/judge` beurteilt. Die Einträge werden 90 Tage aufbewahrt. Audit-Einträge:
`nac.list_trial.would` (jeder Eintrag), `nac.rule_trial.judged` (mit `list_id`) und `threat_list.trial.live`.

Die Aktion wird gespeichert und angezeigt. Die Erkennungsregeln erzeugen die Warnung und stellen bei `prepare_block` und
`auto_block` eine vorbereitete Sperre in die Warteschlange (siehe „Regeln“ und „Was eine Sperre aus einer Liste tut“). Der Status
der Liste zeigt, wann sie zuletzt abgerufen wurde, den letzten Fehler, wie viele Einträge jeder Art sie enthält und wie viel
Speicher der kompilierte Index belegt.

Die API gibt jeder Liste einen `state` mit `reason` und `next_actions` (4.5): `all_off` (der globale Schalter ist aus; nächste Aktion `enable_lists`), `off` (`enable`), `fetching`, `problem` (`refresh` oder `send_entries`, und `edit`), `waiting_first_fetch` (`refresh`), `no_entries` (`send_entries`), `rule_off`, `rule_unknown` (seit 4.10.1), `stale` und `working`. `rule_off` steht anstelle von `working`, wenn keine Erkennungsregel läuft, die die Eintragstypen der Liste verwendet: Grund `rule_not_switched_on` für eine in dieser Version neue Regel, die noch niemand eingeschaltet hat (bei einer Aktualisierung kommen die drei Listenregeln ausgeschaltet an), `rule_switched_off` für eine ausgeschaltete; nächste Aktion `open_rules`. Eine laufende Regel genügt (eine Liste von Namen und Adressen mit eingeschalteter Adressregel ist nicht `rule_off`). `rule_unknown` (Grund `rules_unreadable`) steht dort, wenn die Regeleinstellungen nicht gelesen werden konnten, DENIS also nicht sagen kann, ob eine Regel die Liste verwendet. `stale` steht anstelle von `working` bei einer abgerufenen Liste, deren letzter erfolgreicher Abruf älter als drei Intervalle und eine Stunde ist (Grund `no_recent_success`, nächste Aktion `refresh`); eine eingefügte oder hochgeladene Liste ist nie veraltet.

**Grenzen** (Sie können die Gesamtzahl senken, keine erhöhen): 100 Listen; 500.000 Einträge in einer Liste; 2.000.000 Einträge
über alle Listen; 64 MiB Eintragstext in einer Liste; ein Abruf lädt höchstens 32 MiB herunter. Ein Schreiben, das eine Grenze
überschreiten würde, wird ganz abgelehnt, und die alten Einträge bleiben. Zu Speicher und Geschwindigkeit siehe „Was es kostet“.

**Zugangsdaten.** Eine Liste, die welche braucht (ein Token, ein API-Schlüssel oder `user:password`), speichert nur den *Namen*
eines versiegelten Geheimnisses, `threat_list.credential.<id>`. Das Geheimnis ist wie jedes Connector-Geheimnis versiegelt,
standardmäßig nicht in einem Backup (der Wiederherstellungshinweis fragt es erneut ab), wird nie von der API zurückgegeben und
nie in eine Protokollzeile oder einen Audit-Eintrag geschrieben. Es wird von einem Administrator in der Konsole gesetzt, nicht mit
einem API-Token und nie über den MSP-Verwaltungskanal. Die Adresse, von der eine Liste abgerufen wird, wird ohne ihre
Query-Zeichenfolge gezeigt, weil dort oft ein Token steht, und darf keinen Benutzernamen oder Passwort enthalten; über den
MSP-Verwaltungskanal wird ein Pfadsegment, das wie ein Token aussieht (lang, Buchstaben mit Ziffern gemischt), ebenfalls als
`***` gezeigt. Seit 4.8.0 hält die Zeile der Liste die Adresse ohne Query und Benutzernamen; die vollständige Adresse ist wie die
Zugangsdaten versiegelt (`threat_list.url.<id>`) und nicht in einem ohne Geheimnisse gemachten Backup enthalten: Nach einer
solchen Wiederherstellung listet der Wiederherstellungshinweis sie auf, und die Liste wird nicht abgerufen und sagt „enter the
address again“, bis die Adresse erneut eingegeben ist (seit 4.9.0; 4.8.0 rief die Adresse ohne Query ab und schlug fehl). Nach dem
Zurückgehen auf 4.7.x auf derselben Datenbank ruft eine Liste, deren Adresse eine Query hatte, die Adresse ohne sie ab und schlägt
im Zustand fehl, bis die Adresse dort erneut eingegeben ist.
**Zugangsdaten werden nur über https gesendet**: Eine Liste mit einer unverschlüsselten `http`-Adresse kann keine haben (das
Anlegen mit, das Setzen oder ein Aufruf „Sammlungen laden“ mit solchen wird mit einem Satz abgelehnt, der das sagt, und eine Liste,
die noch welche aus einer früheren Version hat, wird nicht abgerufen, bis die Adresse https ist oder die Zugangsdaten entfernt
sind). Vor 4.5.0 wurden die Zugangsdaten einer mit „einfaches http erlauben“ angekreuzten Liste über unverschlüsseltes http
gesendet. Die Adresse eines TAXII-Servers oder eines MISP-Feeds (nicht eines exportierten `.json`-Ereignisses) hat keinen
Query-Teil, weil die folgenden Anfragen ohne die Query daraus gebaut werden: Setzen Sie einen Schlüssel in das
Zugangsdatenfeld.

**Einträge.** Jeder Eintrag wird in einer kanonischen Form gespeichert, sodass dasselbe auf zwei Arten geschrieben ein Eintrag ist:

* *Adresse und Netz*: `203.0.113.9`, `198.51.100.0/24`, `2001:db8::/48`. Hostbits eines Netzes werden gelöscht, `/32` und
  `/128` sind einzelne Adressen, eine IPv4-gemappte Adresse ist die IPv4-Adresse, `/0` wird abgelehnt, ein Netz, das breiter
  als ein `/8` (IPv4) oder ein `/16` (IPv6) ist, wird als „too wide“ (zu breit) abgelehnt (eine schlechte Zeile würde einen
  großen Teil des Internets abdecken), ebenso die unspezifizierten, Loopback-, Multicast- und Broadcast-Adressen.
* *Domain*: Kleinschreibung, kein abschließender Punkt, internationale Namen in Punycode (`bücher.de` ist `xn--bcher-kva.de`).
  `*.example.com` und `.example.com` bedeuten den Namen und alles darunter; ein bloßer Name bedeutet nur den Namen, sofern die
  Liste nicht „eine bloße Domain deckt auch darunter ab“ ankreuzt. Ein bloß und mit `*.` aufgeführter Name ist ein Eintrag, der
  abdeckt, was darunter liegt, egal in welcher Reihenfolge, bei einer Aktualisierung wie bei einem inkrementellen Abruf. Ein
  einzelnes Label (`com`) und ein öffentliches Suffix (`co.uk`) werden abgelehnt, damit eine schlechte Zeile nicht jeden Namen
  trifft. Die Abbildung internationaler Namen ist vereinfacht (keine vollständige UTS-46-Tabelle): Namen, die sie nicht abbildet,
  werden abgelehnt oder wie geschrieben behalten, nie als ein anderer Name abgeglichen.
* *Webadresse*: nur `http` und `https`. Host in Kleinschreibung, Standardport und Fragment entfallen, Benutzername und Passwort
  entfallen, der Pfad wird normalisiert und ein abschließender Schrägstrich entfällt. Ohne Query deckt ein Eintrag seinen Pfad
  und alles darunter ab; mit Query nur genau diese Query.

Ablehnbare Einträge werden nach Grund gezählt, nie stillschweigend verworfen.

**Was ein Sensor sehen kann.** Ein Sensor sieht den Namen in einer DNS-Antwort, den Servernamen einer TLS-Verbindung, wenn er
nicht verborgen ist, und Host und Pfad einer unverschlüsselten HTTP-Anfrage. Er kann den Pfad einer HTTPS-Anfrage nicht sehen.
Eine `https`-Webadresse trifft daher nichts, und die Liste zeigt, wie viele sie enthält. Das Ankreuzen von „eine HTTPS-Adresse
zählt als ihr Host“ macht den Host eines solchen Eintrags stattdessen zu einem exakten Namen (oder einer Adresse).

**Abgleich.** Die aktivierten Listen werden in einen nur lesbaren Index kompiliert, der beim Neuaufbau als Ganzes ausgetauscht
wird, sodass eine Abfrage nie eine halb gebaute Liste sieht. Ein Name trifft an Label-Grenzen (`notevil.com` trifft nie
`evil.com`); der spezifischste Eintrag gewinnt, und beim selben Namen die zuerst angelegte Liste.

**Einstellungs-API.** Siehe [die API-Seite](api.md): `GET/PUT /api/threat-lists` (die Schalter, die Grenzen und jede
Liste), `POST /api/threat-lists`, `GET/PUT/DELETE /api/threat-lists/{id}` und `PUT/DELETE /api/threat-lists/{id}/credential`,
`POST /api/threat-lists/{id}/test` und `.../refresh` (siehe „Aktualisieren und Altern“),
`POST /api/threat-lists/{id}/entries` (siehe „Eingefügte und hochgeladene Listen“) und
`POST /api/threat-lists/collections` (siehe „TAXII-Sammlungen auswählen“). Sie gehören dem Administrator, Lesen eingeschlossen;
ein API-Token erreicht keine davon; das Anlegen oder Ändern einer Liste und jede Zugangsdaten werden über den
MSP-Verwaltungskanal abgelehnt.

## Formate

Jedes Format wird auf dieselbe Weise gelesen: Die Liste wird gegen ihre Grenzen geprüft, jeder Eintrag wird so behalten, wie die
Liste ihn gab (getrimmt, entschärft, begrenzt), und an den Normalisierer übergeben, und was nicht verwendet werden kann, wird
**nach Grund gezählt** und nach einem Abruf gezeigt („12 Zeilen: keine Adresse, kein Netz, kein Name und keine URL“). Eine
schlechte Zeile lässt nie die Liste scheitern. Eine Liste, die als Ganzes nicht gelesen werden kann (nicht das JSON, das das
Format braucht, mittendrin abgeschnitten, zu tief verschachtelt, über der Größengrenze), scheitert, und der vorherige Stand
bleibt in Gebrauch.

Grenzen, die für jedes Format gelten (die Konsole kann sie je Liste senken, nie erhöhen):

| Grenze | Wert |
|---|---|
| Größe des Downloads oder der Datei (nach Dekompression) | 32 MiB |
| Einträge je Liste | 500.000 (weitere werden verworfen, und die Liste wird als abgeschnitten markiert) |
| Ein Wert | 4 KiB |
| Eine Textzeile | 8 KiB (längere Zeilen werden übersprungen, ohne gelesen zu werden) |
| JSON-Verschachtelung | 16 Ebenen |
| Betrachtete CSV-Spalten | 64 |
| TAXII-Seiten je Abruf | 100 |
| MISP-Ereignisse je Abruf | 1.000, jedes höchstens 5 MiB |

Text muss UTF-8 sein; eine Zeile, die es nicht ist, wird übersprungen. Ein Byte Order Mark und Windows-Zeilenenden sind in Ordnung.

### Klartext

Ein Eintrag je Zeile. Akzeptiert: eine IPv4- oder IPv6-Adresse, ein Netz in CIDR-Schreibweise (`203.0.113.0/24`), ein
DNS-Name, eine URL mit Schema (`http`, `https`) oder ohne (`bad.example/path`, gelesen als `http`), `address:port` und `name:port` (der Port
entfällt), `*.example.com` und `.example.com` (der Name und alles darunter) und Zeilen einer Hosts-Datei
(`0.0.0.0 bad.example`, jeder Name nach der Adresse wird genommen; `localhost` und dergleichen werden übersprungen). Entschärfte
Formen werden wie das Echte gelesen: `hxxp://`, `hxxps://`, `evil[.]example`, `evil(.)example`, `evil[dot]example`, `[:]`,
`[://]`.

Kommentarzeilen beginnen mit `#`, `;` oder `//`; ` # note` oder ` ; note` nach einem Eintrag wird abgeschnitten. Nur das erste
Token einer gewöhnlichen Zeile wird verwendet. Übersprungen und gezählt: zu lange oder nicht UTF-8 kodierte Zeilen, Namen aus
einem Wort (`localhost`, Hashes), ungültige Adressen (`999.1.1.1`), andere URL-Schemas (`ftp:`, `javascript:`, `file:`).

### CSV und anderer getrennter Text

Wählen Sie die Spalte mit dem Indikator nach **Kopfzeilenname** (Groß-/Kleinschreibung egal) oder nach **Position** (ab 0);
optional eine Spalte für eine Bezeichnung und eine für eine Ablaufzeit (RFC 3339 wie `2030-01-01T00:00:00Z`,
`2030-01-01 10:00:00` oder Unix-Sekunden). Das Trennzeichen (Komma, Tab, Semikolon, senkrechter Strich) wird erkannt, sofern Sie
es nicht setzen. Die Kopfzeile wird erkannt, wenn Sie nach Name wählen oder wenn die Zelle der ersten Zeile kein Indikator ist;
Sie können auch angeben, dass es eine gibt oder keine. Eine als Kommentar direkt über den Daten geschriebene Kopfzeile
(`# first_seen,dst_ip,...`, wie manche öffentlichen Feeds) wird verstanden, wenn Sie nach Name wählen. Sie können die Liste auf
eine Art beschränken (alle Werte anderer Arten werden dann übersprungen).

Felder können in Anführungszeichen stehen (`"a,b"`, `""` für ein Anführungszeichen). Ein Datensatz ist eine Zeile: Ein in
Anführungszeichen stehendes Feld, das über einen Zeilenumbruch geht, wird nicht unterstützt. Zellen sind Text und werden nie
ausgewertet: Eine Zelle, die mit `=` oder `@` beginnt, ist nur ein Wert, der kein Indikator ist, und wird übersprungen. Zeilen mit
zu wenigen Spalten werden übersprungen und gezählt.

### STIX 2.1

Ein Bundle (`{"type":"bundle","objects":[...]}`), die `objects` einer TAXII-Antwort oder ein Array von Objekten. Nur
`indicator`-Objekte werden verwendet und nur Netzwerkindikatoren. Das Muster wird von einem kleinen Leser gelesen, der kennt:

* `[ipv4-addr:value = '198.51.100.1']`, auch mit einem Netz (`'198.51.100.0/24'`) oder `ISSUBSET '...'`,
* `ipv6-addr:value`, `domain-name:value`, `url:value`,
* `IN ('a.example','b.example')`,
* `OR` zwischen Vergleichen innerhalb einer Klammer oder zwischen geklammerten Ausdrücken. Ein Zweig, der etwas anderes ist
  (ein Datei-Hash), wird gezählt, und die lesbaren Zweige werden behalten.

Muster, die der Leser nicht lesen kann, werden **übersprungen und gezählt, nie geraten**: `AND` und `FOLLOWEDBY` (eine
Kombination ist für sich kein Indikator), `NOT`, `!=`, `LIKE`, `MATCHES`, Klammern, Zeitqualifikatoren (`START ... STOP`),
Datei-Hashes, Prozesse, Registry-Schlüssel und Werte, die nicht zu ihrem Typ passen. Ebenfalls übersprungen und gezählt:
widerrufene (`revoked`) Indikatoren, veraltete (`x_mitre_deprecated`, `deprecated` true oder das Label `deprecated`), ein
`pattern_type` ungleich `stix` (Snort, YARA, ...), abgelaufene (`valid_until` in der Vergangenheit) und, wenn Sie ein Minimum
setzen, solche mit niedrigerer `confidence` (Indikatoren ohne werden behalten). `valid_from`, `valid_until`, `modified`,
`confidence`, `name` und die Objekt-ID werden mitgeführt.

### TAXII 2.1

Geben Sie die Discovery-Adresse (`https://taxii.example/taxii2/`) oder direkt den API-Root an und optional die Sammlung (ID
oder Titel; hat der Server genau eine lesbare Sammlung, wird sie verwendet). DENIS fragt mit
`Accept: application/taxii+json;version=2.1`, folgt `more` / `next` Seite für Seite und sendet nach dem ersten vollständigen
Abruf `added_after`, sodass nur neue Objekte kommen. Eine Sammlung, die größer als ein Abruf ist (100 Seiten, 32 MiB oder
120 s), wird in Teilen geladen: Was ein Abruf gelesen hat, wird gespeichert, die Antwort und das Protokoll des Auftrags sagen,
dass die Liste **nur teilweise geladen** ist, und der nächste Abruf setzt nach der letzten gelesenen Seite fort
(`added_after` dieser Seite), bis die Sammlung durchgelesen ist. Ein so abgebrochener Abruf ohne ein Datum zum Fortsetzen ändert
nichts und sagt, warum. Er hält an, sobald die Eintragsgrenze erreicht ist, statt die restlichen Seiten zu lesen. Zugangsdaten:
Basic, Bearer-Token oder ein API-Schlüssel-Header. Sie werden nur an den von Ihnen angegebenen Host gesendet; ein API-Root auf
einem anderen Host wird ohne sie abgefragt.

### MISP-Feed

Zwei Layouts. Das **Feed-Layout** ist `manifest.json` plus eine `<uuid>.json` je Ereignis (geben Sie die Adresse des Manifests
oder seines Ordners an); Ereignisse werden neueste zuerst gelesen, und ein späterer Abruf liest nur seit dem letzten geänderte
Ereignisse. Ein Abruf liest höchstens die 1.000 neuesten Ereignisse: Ein Feed, der mehr aufführt, wird mit diesen gespeichert,
die Antwort und das Protokoll des Auftrags sagen, dass er **nur teilweise geladen** ist, und die späteren Abrufe lesen die seit
dem neuesten gelesenen geänderten Ereignisse (die älteren werden nicht gelesen, wie bei der Eintragsgrenze). Ein **einzelner
Ereignis- oder Attribut-Export** wird direkt gelesen: `{"Event":{...}}`, `{"response":[{"Event":...}]}`,
`{"Attribute":[...]}`, `{"response":{"Attribute":[...]}}` oder ein schlichtes Array von Attributen. Ein einzelnes Element des
Dokuments (etwa ein Ereignis-Wrapper in einem schlichten Array) darf höchstens 200.000 verschachtelte Attribute, Objekte und
Ereignisse enthalten; ein Dokument darüber wird abgelehnt („a MISP event holds more nested elements than the limit“), und in einem
Feed zählt diese Ereignisdatei als eine, die nicht gelesen werden konnte.

Verwendete Attributtypen: `ip-src`, `ip-dst`, `domain`, `hostname`, `url` und die zusammengesetzten `ip-src|port`,
`ip-dst|port`, `hostname|port` mit ihrem ersten Teil und `domain|ip` mit beiden Teilen (Name und Adresse). Attribute innerhalb
von Ereignisobjekten sind eingeschlossen. Nur Attribute mit gesetztem `to_ids` werden verwendet, sofern Sie das für die Liste
nicht abschalten; gelöschte Attribute werden übersprungen. Andere Typen (Hashes, E-Mail, ...) werden als „attribute type not
supported“ gezählt. Der `timestamp` des Attributs wird für die Altersgrenze behalten. MISP-REST-Suche, OpenIOC, RPZ-Zonendateien,
Suricata-/Snort-Regeln und Hashes werden in dieser Version nicht gelesen.

## Eingefügte und hochgeladene Listen

Eine Liste mit der Quelle `paste` oder `file` hat keine Adresse: Ein Administrator sendet ihre Einträge, als in die Konsole
eingefügten Text oder eine auf dem Computer gewählte Datei (`POST /api/threat-lists/{id}/entries`, der Anfragekörper ist der Text
oder die Datei; der `path` einer `file`-Liste ist nur der Name, den die Konsole zeigt, DENIS liest keine Datei auf dem Rechner).
Die Einträge gehen durch den Leser des gewählten Formats (`?format=`, Standard das eigene der Liste: `auto` erkennt Klartext,
STIX oder MISP; eine CSV-Liste nutzt ihre `csv_column`), den Normalisierer, die Eintragstypen und die Altersgrenze der Liste und
dann durch dasselbe Schreiben in einer Transaktion und denselben Indextausch wie eine Aktualisierung. `?mode=replace` (der
Standard) macht den Körper zur ganzen Liste, `?mode=add` ergänzt, was die Liste hat, `?column=` nennt die CSV-Spalte nur für diesen
Aufruf, `?dry_run=true` liest und zählt und ändert nichts. Die Grenzen sind die einer abgerufenen Liste: 32 MiB je Körper
(darüber `413`), 500.000 Einträge in einer Liste, 2.000.000 über alle Listen. Ein Körper, der nicht gelesen werden kann, keinen
brauchbaren Eintrag hat oder eine Grenze überschreiten würde, ändert nichts: Die alten Einträge bleiben, die Antwort sagt, warum
(`ok: false`), und die Liste zeigt den Fehler. Höchstens zehn manuelle Aufrufe (Test, Aktualisierung, Einträge, Sammlungen) je
Minute. Der Audit-Eintrag (`threat_list.entries`) hält die Listen-ID, den Modus, die Größe, ja oder nein und die Zählungen, nie
ein Byte des Inhalts. Nur ein Körper ohne Formular wird akzeptiert (`415` bei `multipart`): Die Konsole sendet die Datei selbst.

## TAXII-Sammlungen auswählen

`POST /api/threat-lists/collections` fragt einen TAXII-2.1-Server, welche Sammlungen er hat, für die Schaltfläche „Sammlungen
laden“. Der Körper ist `{"url", "credential"?, "allow_http"?, "allow_internal"?}`; die Antwort führt `id`, `title`,
`description` und ob das Konto sie lesen kann auf. Nichts wird gespeichert (keine Liste, keine Einstellung, kein Geheimnis), die
Adresse und die Zugangsdaten stehen in keiner Antwort und keinem Audit-Eintrag, und der Aufruf nutzt denselben Abrufer und
dieselben Adressregeln wie eine Liste, mit den beiden Häkchen für diesen Aufruf. Die Konsole fügt dann jede angekreuzte Sammlung
als eigene Liste hinzu, mit den je Liste einmal versiegelten Zugangsdaten.

## Die Oberfläche verwenden

*Einstellungen → Daten → Quellen für Bedrohungslisten*, unter den eingebauten Quellen (abuse.ch, Spamhaus, Tor), die
Gruppe **Ihre eigenen Listen**. Nur für Administratoren; ein Bearbeiter oder Betrachter sieht stattdessen einen kurzen Hinweis.

**Oben.** *Meine eigenen Listen verwenden* ist der Schalter für alle Ihre Listen (aus: nichts wird abgeglichen oder abgerufen, die
Listen und ihre Einträge bleiben). Darunter sagt eine Zeile, was der Schalter kostet: den gerade genutzten Speicher aus der
Abgleichtabelle (`index.memory_bytes`) und die gemessenen Werte aus „Was es kostet“ unten. Dann *{used} von {max} Einträgen
belegt* gegen die Obergrenze, ein Balken, der Speicher für den Abgleich und wie viele der 100 Listen existieren. Ein Hinweis sagt,
dass eine Liste nur etwas tut, wenn eine Erkennungsregel sie verwendet, mit einer Schaltfläche zur Seite Regeln, wo die Regeln für
Listen ausgeschaltet warten, bis Sie sie einschalten.

**Die Tabelle.** Eine Zeile je Liste: *Name* (mit ihrer Adresse ohne die Query oder der Sammlungs-ID), *Quelle*, *Status*
(*In Ordnung*, *Aus*, *Wird gerade abgerufen*, *Wartet auf den ersten Abruf*, *Noch keine Einträge*, *Problem beim letzten Abruf*
mit dem kurzen Fehler, *Nicht verwendet: Die Erkennungsregel für diese Liste ist aus* mit einer Schaltfläche zur Seite Regeln
oder *Seit Langem kein erfolgreicher Abruf*; das Häkchen *An* daneben schaltet die Liste), *Letzter Abruf*, *Einträge* (nach Art;
`https`-Adressen werden gezählt, weil ein Sensor ihren Pfad nicht abgleichen kann), *Aktion* (*Nur alarmieren*, *Alarmieren und
eine Sperre vorbereiten*, *Automatisch sperren* mit der Kennzeichnung Experimentell), *Nächster Abruf* und *Speicher* (der Anteil
der Liste an der Tabelle, eine Schätzung). Ein schmaler Bildschirm zeigt jede Liste als Karte. Schaltflächen je Liste:

* **Test** ruft die Liste ab, liest sie und zeigt, was sie behalten und was sie überspringen würde, nach Art und Grund, mit ein
  paar Beispielen ohne Query-Teile. Er ändert nichts. Bei einer eingefügten oder hochgeladenen Liste öffnet er den
  Einträge-Dialog, dessen *Testen (nichts ändern)* dasselbe für den Text oder die Datei tut, die Sie angeben.
* **Jetzt aktualisieren** ruft sofort ab (Webadresse, TAXII, MISP). **Einträge senden** (eingefügte und hochgeladene Listen)
  ersetzt die Einträge oder ergänzt sie.
* **Bearbeiten** ändert alles außer der Art der Quelle. Adresse und Zugangsdaten sind nur schreibbar: Der Dialog zeigt die Adresse
  ohne Query und nie die Zugangsdaten; *Gespeicherte Zugangsdaten behalten* ist der Standard, *Entfernen* und *Benutzername und
  Passwort* / *Schlüssel oder Token* ändern sie. Zugangsdaten gehören zu einem Server: Wenn eine Bearbeitung die Liste auf einen
  anderen Server (anderes Schema, Host oder Port in der Adresse) oder eine andere Art von Quelle richtet, werden die
  gespeicherten Zugangsdaten entfernt und die Liste ausgeschaltet (`credential_cleared: true` in der Antwort); geben Sie die
  Zugangsdaten für den neuen Server ein und schalten Sie die Liste wieder ein. Eine Änderung der Adresse, der Art, der Sammlung,
  des Formats, der CSV-Spalte, der Eintragstypen oder der beiden Lese-Wahlen macht die Liste sofort fällig und ihren nächsten
  Abruf zu einem vollständigen, ohne Validatoren oder Cursor (`source_changed: true`); ändert sich die Quelle selbst (Adresse,
  Art oder Sammlung), werden die Einträge der alten Quelle entfernt.
* **Löschen** fragt zuerst und sagt, was verschwindet: die Liste, ihre Einträge und ihre Zugangsdaten.

**Liste hinzufügen.** Wählen Sie, woher die Einträge kommen:

* *Webadresse*: die Adresse einer Datei, optional mit Benutzername und Passwort oder einem Schlüssel; das Format (erkannt,
  Klartext, CSV mit der Spalte, STIX, MISP).
* *TAXII-2.1-Server*: die Adresse des Servers, optional die Anmeldung, dann **Sammlungen laden**. Die Sammlungen des Servers
  erscheinen mit je einem Häkchen (*Alle ankreuzen*; eine, die das Konto nicht lesen kann, ist ausgegraut); jede angekreuzte
  Sammlung wird eine eigene Liste mit dem Namen *Servername – Sammlungstitel*. Will der Server seine Sammlungen nicht auflisten,
  kann eine Sammlungs-ID eingetippt werden.
* *MISP-Feed*: die Adresse des Feeds oder eines exportierten Ereignisses, optional der Schlüssel.
* *Eingefügter Text* und *Hochgeladene Datei*: die Einträge; kann aus ihnen nichts gelesen werden, wird die Liste nicht angelegt.

Für jede Liste: der Name; welche Einträge sie enthalten darf (Adressen und Netze, Domainnamen, Webadressen); **was ein Treffer
tut** (*Nur alarmieren*, der Standard; *Alarmieren und eine Sperre vorbereiten*, die auf Freigabe wartet; *Automatisch sperren*,
experimentell, mit einer Warnung, aus, sofern nicht gewählt); wie oft abgerufen wird (15 Minuten bis 30 Tage); die Altersgrenze in
Tagen; **Eine Adresse in meinem eigenen Netzwerk erlauben** (aus, und der Dialog sagt, warum: DENIS lehnt Adressen ab, die in Ihr
eigenes Netzwerk führen, damit niemand über eine Listenadresse DENIS dazu bringen kann, Ihre anderen Geräte anzusprechen; schalten
Sie das nur für einen Server ein, den Sie darin betreiben, etwa einen MISP-Server); **Einfaches http erlauben** (aus, mit der
Warnung, dass eine unverschlüsselt abgerufene Liste unterwegs geändert werden kann). Unter *Weitere Optionen*: eine bloße Domain
deckt auch alles darunter ab, und eine https-Adresse zählt als ihr Host. Neben jedem Schalter sagt eine graue Zeile, was er
kostet; die Zahlen stammen aus „Was es kostet“ und den Live-Werten der API, keine wird von der Oberfläche geschätzt. Warnungen
kommen aus den Regeln für Listen auf der Seite Regeln; was eine vorbereitete Sperre tut, steht unter „Was eine Sperre aus einer
Liste tut“.

## Was eine Sperre aus einer Liste tut (4.5, experimentell)

Eine Liste mit der Aktion *Alarmieren und eine Sperre vorbereiten* macht aus jedem getroffenen Eintrag **eine
vorbereitete Sperre** unter *Wartet auf Ihre Freigabe* (Reagieren; höchstens 50 wartende, und seit 4.10.1 höchstens 10
für ein Gerät; nach den üblichen Tagen ohne Freigabe geschlossen). Sie führt sich nie selbst aus: Sie öffnen sie,
lesen den Plan und geben Ihr Passwort an.

* Ein gelisteter **Name**: *Domain sperren* auf der Firewall oder dem Router, der nach Namen sperren kann (FortiGate, Palo Alto,
  MikroTik; UniFi und Omada können es nicht, siehe [Durchsetzung](enforcement.md)). Es ist eine **netzwerkweite** Sperre: alle
  Geräte hinter diesem Gerät, nicht nur das Gerät, das den Namen besucht hat. Kann kein Gerät den Namen sperren, besteht die
  vorbereitete Sperre aus den **Adressen**, auf die er auflöst, als Verbindungssperre vom anfragenden Gerät, gekennzeichnet als
  **nur Adressen, können sich ändern**, mit der Angabe, wie viele andere Namen passives DNS auf denselben Adressen gesehen hat;
  der Plan trägt die Warnungen, die Sie ankreuzen.
* Eine gelistete **unverschlüsselte HTTP-Adresse**: eine Namenssperre mit Pfad, nur auf Geräten mit einem URL-Objekt (PAN-OS),
  nur für HTTP. Gibt es keines, wird nichts vorbereitet. Eine HTTPS-Adresse mit Pfad trifft nichts und sperrt nichts: Die Website
  kann über ihren Namen gesperrt werden.
* Eine gelistete **Adresse**: die bestehende Verbindungssperre vom Gerät zu ihr.
* DENIS bereitet nie eine Sperre eines Namens vor, den es schützt (seine eigenen Endpunkte, öffentliche Resolver, den Namen des
  Connectors selbst, Ihre geschützten Namen).

Eine Liste auf *Automatisch sperren* wendet eine **Namens**sperre selbst an, **experimentell und standardmäßig aus**:
nur solange die automatische Durchsetzung mit beiden Laborschaltern an ist, auf Geräten, die die Namenssperre
anbieten, für begrenzte Zeit, innerhalb der stündlichen Grenze automatischer Aktionen, höchstens einmal je Name und
Tag und nie, wenn der Plan eine Warnung oder Ablehnung hat (also nie den Adress-Rückfall). Jede wird protokolliert
(`nac.automation.lists.run`) und mit einem Rückgängig-Link angekündigt. Ein Grund, der vorübergehen kann (die Firewall
antwortet nicht, die Stundengrenze ist verbraucht), wird bis zu fünfmal erneut versucht, jedes Mal nach längerem
Warten (4.10.1). Gibt DENIS auf, schreibt es `nac.automation.lists.skipped` ins Audit-Protokoll und sendet eine
Nachricht, und die vorbereitete Sperre bleibt für eine Person. Auch eine Sperre, die DENIS gesendet hat, aber auf dem
Gerät nicht bestätigen konnte, schließt die vorbereitete Sperre nicht (4.11.0): Sie bleibt für eine Person, die
Automatik handelt nicht noch einmal dafür, und sie schließt sich, wenn die Aktion bestätigt ist.

## Sicher abrufen

Jede über das Netzwerk abgerufene Liste geht durch einen Abrufer mit festen Regeln:

* **https**, sofern Sie für diese Liste nicht einfaches http ankreuzen (die Konsole warnt: Ein unauthentifizierter Klartext-Feed
  kann unterwegs verändert werden). Kein anderes Schema; keine Zugangsdaten in der Adresse.
* Der Name wird einmal aufgelöst, und DENIS verbindet sich mit der geprüften Adresse, sodass ein Name zwischen Prüfung und
  Verbindung nicht auf eine interne Adresse zeigen kann. Loopback-, Link-Local- (auch die Cloud-Metadatenadresse), private,
  Multicast-, unspezifizierte, reservierte, gemeinsam genutzte (Carrier-Grade-NAT) und Unique-Local-Adressen werden abgelehnt,
  auch wenn sie als IPv4-gemapptes IPv6 oder NAT64 / 6to4 geschrieben sind, **sofern Sie für diese Liste nicht „interne Adresse“
  ankreuzen** (ein MISP-Server in Ihrem Netzwerk ist ein echter Fall). Hat ein Name mehrere Adressen und eine wird abgelehnt,
  wird der Name abgelehnt.
* Höchstens 3 Weiterleitungen, jedes Ziel wird erneut geprüft, nie von https zu http. Zugangsdaten werden nur an den Host
  gesendet, mit dem die Liste eingerichtet wurde, nicht an ein Weiterleitungsziel, und nur über https.
* Eine Namensauflösung dauert höchstens das Verbindungszeitlimit und läuft nie über das gesamte Zeitlimit des Abrufs hinaus.
* Ein gesamtes Zeitlimit (120 s) und eine Größengrenze, die angewendet wird, während die Antwort einströmt; eine komprimierte
  Antwort (gzip) wird nach der Dekompression begrenzt, sodass eine „Zip-Bombe“ an der Grenze gestoppt wird.
* Der nächste Abruf fragt „hat es sich geändert?“ (`ETag`, `Last-Modified`), und eine 304-Antwort lässt die Liste, wie sie ist.
* Zugangsdaten werden nie ausgegeben, protokolliert, in eine Fehlermeldung oder einen Audit-Eintrag geschrieben; Fehlermeldungen
  tragen eine Klasse (`refused`, `timed out`, `server answered HTTP 503`) und nie die Adresse oder ihre Query-Zeichenfolge.
* Für Listenabrufe wird kein Proxy aus der Umgebung verwendet, weil er die Verbindung von der geprüften Adresse wegbewegen würde.

## Aktualisieren und Altern

**Der Zeitplan.** DENIS schaut einmal pro Minute auf die Listen (ein lokaler Blick; das Netzwerk wird nur für eine fällige Liste
berührt). Eine aus dem Netzwerk abgerufene Liste ist fällig, wenn ihr Aktualisierungsintervall seit dem letzten Versuch
abgelaufen ist; jede Liste ist um einen festen Versatz von bis zu 5 Prozent ihres Intervalls verteilt, sodass Listen mit gleichem
Intervall nicht alle in derselben Minute abrufen. Nach einem fehlgeschlagenen Abruf beträgt die Wartezeit 15 Minuten, verdoppelt
sich mit jedem weiteren Fehlschlag und übersteigt nie das Intervall. Je Liste läuft immer nur ein Abruf. Auf einem
Hochverfügbarkeitspaar ruft nur der Leader ab; der andere Knoten führt nichts aus, und ein übernehmender Knoten baut zuerst den
Abgleichindex aus den gespeicherten Einträgen und macht dann weiter. Eine ausgeschaltete Liste oder alle ausgeschalteten Listen
werden nicht abgerufen. Adresse, Zugangsdaten und die erlaubte interne Adresse oder einfaches http kommen ausschließlich aus den
eigenen Einstellungen der Liste.

**Eine Aktualisierung.** DENIS ruft die Liste ab, liest sie nach ihrem Format (`auto` schaut auf die ersten Bytes: STIX, MISP
oder Klartext; eine TAXII-Liste wird mit dem TAXII-Client gelesen und eine MISP-Liste mit dem MISP-Feed-Leser oder als ein Export,
wenn die Adresse auf eine `.json`-Datei außer `manifest.json` endet), normalisiert jeden Eintrag, behält die Eintragstypen, die
die Liste erlaubt, verwirft das Ausgealterte, schneidet die Liste bei 500.000 Einträgen ab und schreibt den ganzen Satz in **einer
Transaktion**. Der Abgleichindex wird abseits des heißen Pfads neu gebaut und als Ganzes ausgetauscht. Er hält Zeit, Größe und
Validatoren (`ETag`, `Last-Modified`) fest. Eine CSV-Liste wird aus ihrer `csv_column` gelesen (ein Kopfzeilenname oder eine
Position ab 0; leer: die erste Spalte). Zugangsdaten `user:password` werden als Basic-Authentifizierung gesendet, alle anderen als
Bearer-Token; bei einer MISP-Liste wird der Schlüssel als MISPs `Authorization`-Header gesendet. Eine Liste mit der Quelle
`paste` oder `file` wird nicht abgerufen: Ihre Einträge werden gesendet (nächster Abschnitt).

**Wenn etwas schiefgeht, bleibt der alte Satz.** Ein fehlgeschlagener Abruf, eine nicht lesbare Antwort, eine Quelle, die keinen
gültigen Eintrag liefert, ein Abruf, der an einer Seiten-, Zeit- oder Größengrenze ohne etwas zum Fortsetzen anhält (ein
TAXII-Server, der kein Datum gibt; zu dem, der eines gibt, siehe „TAXII 2.1“), ein Satz, der eine Grenze überschreiten würde (100
Listen, 500.000 in einer Liste, die Obergrenze über alle Listen, 64 MiB Eintragstext): Nichts wird geändert, die Liste wird
weiter verwendet, und die Liste hält einen kurzen Fehler fest, zum Beispiel `fetch: server answered HTTP 503`, `fetch: timed out`,
`parse: no valid entries` oder `limit: ...`. Der Fehler enthält nie die Adresse, eine Query-Zeichenfolge oder die Zugangsdaten.
Die Liste zeigt, wann sie zuletzt funktioniert hat (`last_ok_at`), den letzten Fehler und wann sie als Nächstes fällig ist
(`next_fetch_at`).

**Unveränderte Quellen.** Der nächste Abruf einer einzelnen Datei fragt „hat sie sich seit diesem `ETag` /
`Last-Modified` geändert?“. Bei „nein“ bleiben die Einträge, und weil sie noch aufgeführt sind, zählen sie als erneut
gesehen, sodass ein unveränderter Feed nie ausaltert. Eine TAXII-Liste fragt nur nach dem, was nach dem Cursor ihres
letzten vollständigen Abrufs hinzugefügt wurde; ein MISP-Feed liest nur seit seinem letzten vollständigen Abruf
geänderte Ereignisse. Diese inkrementellen Abrufe **ergänzen**: Ein Eintrag, den die Quelle als zurückgezogen
kennzeichnet (STIX `revoked`, MISP `deleted`), verlässt die Liste mit dem nächsten Abruf (seit 4.10.1); einer, den die
Quelle wortlos entfernt hat, geht durch sein eigenes `valid_until` oder, wenn er keines hat, durch die Altersgrenze.
(Setzen Sie bei solchen Listen eine Altersgrenze.) Seit 4.10.1 liest DENIS eine solche Quelle innerhalb der
Altersgrenze dreimal von vorn, sodass ein Eintrag, den die Quelle noch führt, nicht altert; bei einem MISP-Feed sind
das die 1.000 neuesten Ereignisse.

**Der Punkt zum Fortsetzen.** Der Cursor, den eine Quelle sendet (das TAXII-Datum `X-TAXII-Date-Added-Last`, die Zeit des
neuesten MISP-Ereignisses), wird vor dem Behalten geprüft: Er muss eine gültige Zeit sein (für TAXII
`YYYY-MM-DDTHH:MM:SS[.fraction]Z`), höchstens einen Tag vor der Uhr des Servers liegen und nicht älter als der schon behaltene
sein. Sonst bleibt der bisherige Cursor, das Gelesene wird wie üblich gespeichert, und der Status der Liste sagt „the source sent
a point to continue from that is not usable ... the previous point was kept“: Der nächste Abruf liest dann wieder ab dem alten
Punkt, sodass eine kaputte oder falsche Quelle spätere Abrufe nicht in die Zukunft schieben kann.

**Altern.** Ein Eintrag hat einen Ablauf aus der Quelle (STIX `valid_until`) oder zählt, bis seine Altersgrenze seit dem letzten
Sehen verstrichen ist. „Zuletzt gesehen“ ist der letzte Abruf, der ihn aufgeführt hat (eine 200-Antwort und eine „nicht
geändert“ gleichermaßen); die eigene Zeit der Quelle (ein STIX `modified`, der `timestamp` eines MISP-Attributs) wird als der
Zeitpunkt behalten, zu dem der Eintrag erstmals gesehen wurde, sodass ein alter Indikator, den ein Feed noch aufführt, nicht
ausaltert, solange er aufgeführt ist. Die Standard-Altersgrenze ist 30 Tage, 0 nie. Die Altersgrenze ist für abgerufene Listen;
die Einträge einer `paste`- oder `file`-Liste, die kein Abruf erneut sieht, verlassen sie nur durch ihren eigenen Ablauf oder wenn
die Liste ersetzt oder geleert wird. Ausgealterte Einträge werden von einer Aktualisierung nicht gespeichert, sind nicht im
Abgleichindex und werden von derselben Aufgabe einmal pro Stunde gelöscht.

**Testen, nichts ändern.** `POST /api/threat-lists/{id}/test` ruft die Liste ab und liest sie genau wie eine Aktualisierung, mit
einem begrenzten Abruf (höchstens 10 TAXII-Seiten oder die 50 neuesten MISP-Ereignisse) und zeigt, wie viele Einträge jeder Art er
behalten würde, wie viele er übersprungen hat und warum, und ein paar Beispieleinträge (eine Webadresse ohne Query und
Benutzernamen). Er schreibt nichts: keinen Eintrag, keinen Status, keinen Validator, keinen Cursor.
`POST /api/threat-lists/{id}/refresh` führt sofort eine Aktualisierung aus. Beide gehören dem Administrator, zusammen höchstens
zehn manuelle Abrufe je Minute, ein Abruf je Liste gleichzeitig und durch die Grenzen des Abrufers beschränkt (120 s, 32 MiB). Jeder
wird ins Audit-Protokoll geschrieben (`threat_list.test`, `threat_list.refresh`) mit der Listen-ID, ja oder nein und den
Zählungen, nie einer Adresse, einem Eintrag oder Zugangsdaten; gibt die Antwort nach 180 s das Warten auf (`424`), sagt der Eintrag
`timed_out: true` (der Abruf kann im Hintergrund noch fertig werden und die Liste ändern). Auf einem Hochverfügbarkeitspaar werden
eine Aktualisierung und gespeicherte Einträge auf dem nicht aktiven Knoten mit `409` abgelehnt; ein Test läuft auf beiden. Eine
Aktualisierung einer ausgeschalteten Liste (oder aller Listen) ruft nichts ab und sagt das. Bei einem TAXII-Server wird die Adresse
zuerst als Discovery-Dokument gelesen und als API-Root nur, wenn dieser Schritt sagt, sie sei kein Discovery-Dokument; ein Fehler
nach diesem Schritt wird unverändert gezeigt.

## Regeln

Drei Erkennungsregeln bewerten Ihre Listen. Sie sind neu in 4.5, sodass sie in einer schon vorher bestehenden Installation
**ausgeschaltet** ankommen und die Kennzeichnung *Neu in 4.5.0* tragen (keine wird empfohlen); sie sind nie still und nie
pausiert, und sie haben nichts zu tun, bis eine Liste existiert. Sie sind getrennt von `threat_list_match` und
`dns_threat_domain`, die weiterhin die Listen, die mit dem Produkt kommen, und die Datei `--threat-list` unverändert bewerten.
Jede Warnung nennt die Liste, den getroffenen Eintrag, das Gerät und den Beleg. Einzelheiten, Bewertungen und Fehlalarme stehen
in den [Erkennungsregeln](detection-rules.md).

| Regel | Bewertet | Beleg, den eine Warnung trägt |
|---|---|---|
| `threat_list_domain` | den Namen einer DNS-Abfrage und ihr letztes CNAME-Ziel; später auch einen TLS-Servernamen und den Host einer unverschlüsselten HTTP-Anfrage | die Liste, der Eintrag und ob er „und darunter“ getroffen hat, der gefragte Name, ob er durch einen CNAME kam, was geantwortet hat, der Resolver, die Zeit |
| `threat_list_url` | eine unverschlüsselte HTTP-Adresse: Host- und Pfadpräfix oder ein Pfad mit seiner exakten Query | die Liste, die gelistete Adresse (nie die besuchte), der Server |
| `threat_list_address` | die externe Adresse jedes Flussfensters | die Liste, der gelistete Bereich und ob es eine einzelne Adresse ist (`match_kind` `exact` oder `range`), der Verbindungsschnappschuss (unten), die Bytes; der Hinweis, wenn es einen gibt |

* **Ein Name trifft an Label-Grenzen**, der spezifischste Eintrag zuerst und beim selben Namen die zuerst angelegte Liste. Ein
  CNAME, der zu einem gelisteten Namen führt, zählt, und die Warnung sagt das. Ein Name, der nur ein längeres Wort ist
  (`notevil.com`), trifft nie.
* **Was nicht gesehen werden kann.** Nur einfaches DNS: DNS über HTTPS oder TLS und ein Resolver auf einer Strecke, die DENIS nicht
  mitschneidet, verbergen den Namen. Eine `https`-Webadresse trifft nichts, weil der Pfad einer HTTPS-Anfrage unsichtbar ist; ihr
  Host kann als Name abgeglichen werden.
* **Eine Warnung je Gerät und Eintrag alle sechs Stunden.** Nichts wird gelernt: Die Regeln urteilen ab der ersten Sichtung, auch
  während der Lernphase. Die sechs Stunden beginnen erst, wenn die Warnung gebaut wurde: Ein Gerät, das einen Moment lang nicht
  gelesen werden kann, wird bei seiner nächsten Sichtung erneut bewertet.
* **Die Aktion der Liste** entscheidet, was sonst geschieht. `alert`: nichts. `prepare_block` und `auto_block` (experimentell,
  standardmäßig aus): Die Regel stellt zusätzlich eine vorbereitete Sperre in die Warteschlange, eine je Liste und Eintrag und
  höchstens 50 wartende, damit eine vergiftete Liste die Warteschlange nicht fluten kann. Die Warteschlange liest der
  Sperrschritt (unten), der einen Vorschlag erst dann in eine vorbereitete Sperre verwandelt, wenn seine Warnung als ausgelöst
  gespeichert ist: Ein Treffer, dessen Warnung eine Ausnahme fallen ließ, der als Probetreffer oder unter der eigenen
  Mindestbewertung der Regel behalten wurde oder dessen Einfügen fehlschlug, bereitet nichts vor. Ein Vorschlag wartet höchstens
  zwei Minuten auf seine Warnung. Eine nach der Warnung hinzugefügte Ausnahme verhindert ebenfalls, dass die Sperre vorbereitet
  wird. Die Warnung sagt in `response`, ob ein Weg existiert (`offered`, und `path`: `name` oder `addresses`). Das automatische
  Sperren (nur für eine Liste, deren Probezeit bestanden ist oder die schon vor der Aktualisierung auf 4.7.0 selbst gesperrt hat,
  siehe „Die Probezeit einer Liste, die selbst sperrt“; eine Liste in ihrer Probezeit schreibt nur auf, was sie gesperrt hätte)
  versucht höchstens drei vorbereitete Sperren je Durchlauf; ein Name, den die Automatik schon innerhalb eines Tages gesperrt hat,
  und die vorbereiteten Sperren eines Durchlaufs, der die stündliche Grenze erreicht hat, verbrauchen diese Versuche nicht.
* **Je Kunde.** Die Regeln lesen die Listen ihrer eigenen Installation (auf einem Server mit Mandanten die ihres eigenen
  Mandanten) und keine anderen.
* **Servernamen und unverschlüsselte HTTP-Anfragen** werden ebenfalls bewertet, wo ihre Erfassung eingeschaltet ist: siehe
  [Servernamen und Webadressen lesen](#servernamen-und-webadressen-lesen-opt-in).

### Eine Liste in eigenen Regeln verwenden

Neben den drei Regeln oben kann eine Liste in einer selbst geschriebenen Regel verwendet werden (Regeln, **+ Neue Regel**,
**Regel mit mehreren Bedingungen**): die Bedingung **Die Adresse, mit der gesprochen wird, steht auf einer Liste** (für Regeln
über Verkehr ins Internet) oder **Der abgefragte Name steht auf einer Liste** (für Regeln über Abfragen). Sie wählen die Listen
nach Namen aus den von Ihnen hinzugefügten; die Regel behält ihre IDs. Sie lässt sich mit den anderen Bedingungen kombinieren
(eine Gerätegruppe, eine Tageszeit, ein Port), sodass *Kameras dürfen außerhalb der Bürozeiten nicht mit einer Adresse auf
„Acme ISAC“ sprechen* eine Regel ist. Die Abfrage ist dieselbe, die die Regeln oben verwenden, und kostet dasselbe: keine
Allokation je Datensatz. Eine Liste, die Sie löschen oder ausschalten, kann nicht mehr treffen, und die Regel sagt das im Editor
und auf der Seite Regeln (siehe
[Erkennungsregeln](detection-rules.md#custom_rule-ihre-regeln-mit-mehreren-bedingungen)). Eine selbst geschriebene Regel
bereitet keine Sperre vor; das tut nur die Aktion der Liste, über die Regeln oben.

### Listen von Ihrem MSP

Ein MSP kann Ihnen die **Definition** einer Liste senden (woher sie abgerufen wird, wie sie gelesen wird, was ein Treffer tut, wie
oft), nie Einträge und nie Zugangsdaten. Sie kommt als verwaltete Liste, markiert mit *Gesendet von <MSP>*, **ausgeschaltet** an,
nur wenn Sie Ihrem MSP das Senden erlaubt haben (die Einstellung für Regeln, standardmäßig aus; mit *Fragen* wartet die Liste als
Angebot oben auf dieser Seite). Sie können sie ein- und ausschalten, die nötigen Zugangsdaten setzen (von Hand, nur auf dieser
Installation), sie aktualisieren und löschen, aber ihre Quelle nicht ändern. Der MSP kann sie zurücknehmen. Einzelheiten:
[MSP-Verwaltung](msp-management.md#bedrohungslisten-an-kunden-senden).

### Der Hinweis von Fluss zu Name

Ein Fluss trägt nur Adressen, sodass ein Fluss nie einen Namen treffen kann. Um beim Lesen einer Warnung zu helfen, hält DENIS im
Speicher je Gerät zehn Minuten lang die Adressen, mit denen ihm per DNS geantwortet wurde, und für welche Namen (fünf Minuten plus fünf Minuten Karenz; die eigene Time-to-live der
Antwort wird hier nicht verwendet). Er ist begrenzt: höchstens 128 Adressen je Gerät und 50.000 insgesamt (eine volle Tabelle lehnt neue Einträge ab und
zählt sie), nichts wird in die Datenbank geschrieben, und ein Neustart leert sie.

* Er **ergänzt nur Wörter in einer Warnung**, die ein Namenstreffer oder eine gelistete Adresse ausgelöst hat, und sagt, dass es
  eine **Schätzung** ist. Er löst nie selbst eine Warnung aus und bereitet nie selbst eine Sperre vor.
* Er zählt die **anderen Namen**, für die dasselbe Gerät diese Adresse bekommen hat. Eine von vielen Namen geteilte Adresse eines
  Content-Netzes ist ein schwaches Zeichen: Die Warnung zeigt die Zahl, damit Sie keine Adresse sperren, die andere Namen nutzen.
* Verbindet sich das Gerät dann mit einer beantworteten Adresse eines gelisteten Namens, wird das vermerkt; die Warnung von
  `threat_list_address` zu dieser Adresse sagt „this device asked for *name* (list *L*) and then connected to *address*“. Eine
  gespeicherte Warnung wird später nicht geändert, und die Namenswarnung wird ausgelöst, wenn die Abfrage bewertet wird, vor ihren
  Flüssen; bei einer Namenswarnung erscheint die Verbindung daher nur, wenn ein früheres Fenster sie schon gezeigt hat.
* Ist passives DNS aus, gibt es keinen Hinweis; die Warnung nennt keinen Namen.

## Was ein Sensor sehen kann und was nicht

Eine Liste kann Adressen, Netze, Namen und URLs enthalten, aber ein Sensor sieht nur, was die Schnittstelle überquert, auf der er
mitschneidet. Adressen und Netze werden gegen Flüsse abgeglichen. Namen werden dort abgeglichen, wo DENIS sie liest, auf drei
Weisen:

| Wie der Sensor einen Namen sieht | Was er liest | Was er nicht sieht |
|---|---|---|
| Eine DNS-Abfrage (passives DNS, [eigener Schalter](passive-dns.md)) | den gefragten Namen, den letzten CNAME, die Antworten, das Gerät und den Resolver | DNS über HTTPS und über TLS, Antworten, die ein Gerät zwischengespeichert hatte, Abfragen, die den Sensor nie überqueren |
| Der TLS-Servername (SNI), Schalter *Servernamen und Webadressen* | den Namen, den ein Gerät im ersten Paket einer verschlüsselten Verbindung im Klartext nennt | den Namen unter Encrypted Client Hello (nur der äußere Name des Anbieters ist im Klartext), QUIC und HTTP/3, ein Hello, dessen Servername hinter dem ersten TCP-Segment liegt (es wird nicht zusammengesetzt), Verbindungen zu einer Adresse ohne Namen, alles innerhalb der Verbindung |
| Eine unverschlüsselte HTTP-Anfrage, derselbe Schalter | Host und Pfad der **ersten** Anfrage einer Verbindung, auf den Ports 80, 8000, 8008, 8080, 8081 und 8888 | die Query-Zeichenfolge (beim Lesen abgeschnitten), Cookies, `Authorization` und jeden anderen Header (nie gelesen), den Körper, spätere Anfragen einer offen gehaltenen Verbindung, HTTP auf anderen Ports |

**Ein Sensor kann den Pfad einer HTTPS-Anfrage nicht sehen.** Ein URL-Eintrag mit Pfad trifft daher nur unverschlüsseltes HTTP;
bei HTTPS werden nur die Adresse und der Name (die SNI und der Name einer DNS-Abfrage) verglichen. Eine `https`-Webadresse trifft
nichts; eine Liste kann „eine HTTPS-Adresse zählt als ihr Host“ ankreuzen, um ihren Host zu vergleichen. IPv6-Verbindungen werden
noch nicht auf Servernamen gelesen (passives DNS schon). Ein Namenstreffer sagt, dass ein Gerät ihn nachgeschlagen oder
kontaktiert hat, nicht, dass der Inhalt schädlich war.

### Servernamen und Webadressen lesen (Opt-in)

Standardmäßig aus, von einem Administrator **je Collector** eingeschaltet wie passives DNS: *Einstellungen -> Erfassung ->
Netzwerkschnittstelle -> Erweitert -> Servernamen und Webadressen* für den eigenen Mitschnitt dieser Konsole (wirkt sofort, wird
gespeichert), `--capture-names` für einen entfernten Agenten (die Einstellung der Konsole wird nicht an einen Agenten übertragen;
der Agent entscheidet selbst). Es tut nur mit der breiten Flusserfassung (`--flows`, eine Mirror-Schnittstelle) etwas und nur,
solange mindestens eine Liste Namen enthält (sonst wird ein Name mit nichts verglichen und verworfen).

**Was behalten wird: nichts.** Der Sensor liest einen Namen, vergleicht ihn mit Ihren Listen und vergisst ihn. Es gibt keine
Namenstabelle, keine Aufbewahrung zum Einstellen und keine Schaltfläche „Alle löschen“, weil es nichts zu löschen gibt (seit
4.5.0 mit einer begrenzten Ausnahme, nur im Speicher: siehe [Verbindungsnachweise](#verbindungsnachweise-450)); das ist eine
Entscheidung, keine Auslassung: Namen sagen, was die Menschen hinter einem Gerät tun (siehe den Hinweis zu personenbezogenen Daten
in [Passives DNS](passive-dns.md)), und die Listen müssen nur wissen, ob ein Name darauf steht. Was von einem **Treffer** bleibt,
ist die Warnung: der gelistete Eintrag, die Liste, der Name (oder, bei einem unverschlüsselten HTTP-Treffer, die *gelistete*
Adresse und der Host, nie der besuchte Pfad und nie eine Query), das Gerät, die Serveradresse und die Zeit. Sie lebt so lange wie
Warnungen (die allgemeine Aufbewahrung) und wird mit ihnen gelöscht. Ein Name, der auf keiner Liste steht, wird nirgends
geschrieben: nicht in die Datenbank, nicht in eine Protokollzeile, nicht in den Prüfpfad. Während er unterwegs ist, wird er nur im
Speicher gehalten: auf einem Collector für die Länge eines Mitschnittfensters (10 Sekunden), auf einem entfernten Agenten auch,
solange der Master nicht erreichbar ist (höchstens 20.000 Datensätze, die ältesten werden verworfen und gezählt), und auf dem
Master für die Zeit, die das Bewerten des Berichts braucht.

**Was genau gelesen wird.**

* *TLS:* die Erweiterung `server_name` eines ClientHello, der vollständig im ersten Segment des Hello liegt; nur Hostnamen
  (andere Namenstypen werden übersprungen), nur Buchstaben, Ziffern, `-`, `_` und Punkte, höchstens 253 Bytes, mindestens zwei
  Labels und nie eine verkleidete Adresse. Groß-/Kleinschreibung, ein abschließender Punkt und internationale Namen (Punycode, wie
  sie auf der Leitung sind) werden beim Abgleich genau wie Listeneinträge normalisiert.
* *Unverschlüsseltes HTTP:* die Anfragezeile (`GET`, `HEAD`, `POST`, `PUT`, `DELETE`, `OPTIONS`, `PATCH`; HTTP/1.0 oder 1.1)
  und der `Host`-Header innerhalb der ersten 2.048 Bytes der ersten Nutzlast; ein absolutes Ziel (ein Client, der mit einem Proxy
  spricht) nennt seinen eigenen Host. **Die Query-Zeichenfolge und das Fragment werden sofort abgeschnitten**, sodass ein Token in
  einer URL nie behalten wird; ein Konsolenadministrator kann für Listeneinträge, die eine exakte Query nennen, *Auch die
  Query-Zeichenfolge einer unverschlüsselten HTTP-Anfrage für den Abgleich im Speicher behalten* ankreuzen, dann wird sie nur im
  Speicher, für den Abgleich, gehalten und steht nicht in der Warnung. Ein Agent sendet nie eine Query, und ein Master schneidet
  jede ab, die er empfängt. Ein Pfad über 512 Bytes wird nicht gelesen. **`Authorization`, `Cookie`, `Set-Cookie` und jeder
  andere Header werden nie interpretiert**: Der Parser sucht nur das Ende jeder Zeile und `Host`.
* Ein für dasselbe Gerät innerhalb von 30 Sekunden erneut gesehener Name wird nicht erneut gemeldet; ein Fenster hält höchstens
  4.096 verschiedene Namen (weitere werden gezählt, nicht behalten); ein Bericht hält höchstens 10.000.

**Auf der Leitung.** Eine neue optionale Liste `names` des Agentenberichts (`kind` `tls_name` oder `http`, Name, Pfad bei `http`,
Client, Serveradresse und -port, Anzahl, Fenster): in Berichten von Agenten, die vor 4.5 gebaut wurden, nicht vorhanden und bei
Leerstand nicht gesendet, und ein vor 4.5 gebauter Master ignoriert das Feld. Der Master prüft jeden Datensatz (ein Name, der kein
plausibler Host ist, wird verworfen, der Pfad wird bei `?` und `#` abgeschnitten, ein TLS-Datensatz hat keinen Pfad, Namen werden
kleingeschrieben) und reicht ihn an denselben Abgleicher wie eine Abfrage.

**Was es kostet** steht im nächsten Abschnitt („Namenserfassung“), gemessen und neben dem Schalter gezeigt.

## Verbindungsnachweise (4.5.0)

Die Adresswarnungen der Listen (`threat_list_match` für die mitgelieferten Listen und die Datei `--threat-list`,
`threat_list_address` für Ihre eigenen Listen) tragen im Warnungsdialog einen Abschnitt **Verbindungsnachweise**, der nur aus dem
gebaut ist, was die Warnung gespeichert hat (`raw_details.connection`, siehe [API](api.md#änderungen-seit-40)), sodass
eine alte Warnung sich später gleich liest:

* **Verbindung**: das Gerät und seine Adresse, die Gegenstellenadresse, der Dienstport und das Protokoll, gesendete und
  empfangene Bytes in diesem 10-Sekunden-Fenster (wie das Gerät sie sieht), die Paketsumme (beide Richtungen zusammen), das
  Fenster und der Agent (oder der eigene Mitschnitt dieses Servers), der es gesehen hat. In dieser Version nicht aufgezeichnet,
  und so gesagt: der Quellport, Pakete je Richtung, erstes und letztes Paket innerhalb des Fensters, ob ein TCP-Handshake
  abgeschlossen wurde, und die Mitschnittschnittstelle. (Die DNS-Time-to-live und die CNAME-Kette werden seit 4.10.0 beim Namen selbst
  aufgezeichnet, siehe [Passives DNS](passive-dns.md#time-to-live-und-cname-kette).)
* **Domain oder Dienst**: jeder Name mit seiner Quelle. *Beobachtete TLS-SNI* und *Beobachteter HTTP-Host* sind Namen, die die
  Namenserfassung in einer Verbindung von diesem Gerät zu dieser Adresse gelesen hat. *Über DNS zugeordnet (abgeleitet)* ist ein
  Name, für den diesem Gerät die Adresse durch passives DNS gegeben wurde: ein Schluss, nie „das Gerät hat diese Website
  besucht“; zeigen mehrere Namen auf die Adresse (bei Content-Netzen üblich), werden alle behalten, und der Abschnitt sagt, dass
  es mehrdeutig ist. *Unbekannt*, wenn nichts gesehen wurde, mit Gründen dafür (die Namenserfassung oder passives DNS ist aus,
  Encrypted Client Hello, DNS über HTTPS oder TLS). Der Eigentümer einer Adresse ist ihr Hosting-Netz, nicht notwendig die Website.
* **Bedrohungsliste**: die Liste, die Trefferart (exakte Adresse, ein als Ganzes gelistetes Netz oder ein als Ganzes gelistetes
  autonomes System mit seiner AS-Nummer) und der Eintrag.
* **Zugehörige Aktivität**: was DENIS zwischen dem Gerät und der Adresse aufgezeichnet hat und welche anderen Geräte sie
  kontaktiert haben (dieselben Daten wie *Untersuchen*). Ein nur in einem Fenster gesehener Kontakt wird dort vielleicht nicht
  behalten; der Schnappschuss schon.
* **Aus dem Netz allein nicht bekannt**: welches Programm die Verbindung aufgebaut hat (das braucht Software auf dem Gerät) und
  welche Website offen war (eine Adresse bedient viele Websites; verschlüsselte Namen sind unsichtbar).

**Was dafür gehalten wird und wann.** Solange eine mitgelieferte Bedrohungsliste oder eine Ihrer Listen mit Adressen geladen ist,
hält der Master die aus der Namenserfassung eintreffenden Servernamen 15 Minuten lang je Gerät und Adresse im Speicher (höchstens
3 je Paar und 8.192 Paare, etwa 2 MB; eine volle Tabelle lehnt neue Paare ab und zählt sie). Nichts davon wird für sich
gespeichert, protokolliert oder gezeigt: Ein Name wird nur in eine Warnung kopiert, wenn eine dieser beiden Regeln für genau diese
Adresse eine auslöst, und lebt dann so lange wie die Warnung. Ist keine solche Liste geladen, wird nichts gehalten, und bei
ausgeschalteter Namenserfassung kommt nichts an. Die DNS-Namen stammen wie bisher `names` aus der eigenen Bezeichnung von passivem
DNS im Speicher (die letzten drei Namen je Gerät und Adresse).

## Was es kostet

Gemessen mit dem Benchmark in `src/threat_lists/bench.rs` (`cargo test --release --lib -- --ignored --nocapture
threat_lists::bench`), auf einem Rechner und mit synthetischen Namen; Ihre Zahlen werden abweichen.

Release-Build, Apple M1 Pro, ein Thread, synthetische Namen aus drei Labels, die Hälfte davon „und darunter“-Einträge; bei jeder
Abfrage wurde geprüft, dass sie wie gebaut antwortet.

| | 500.000 Namen | 2.000.000 Namen |
|---|---|---|
| Hinzufügen der Einträge zum Builder | 162 ms | 564 ms |
| Kompilieren der Tabelle | 17 ms | 79 ms |
| Verbleibender Speicher (Tabellen) | 12 MiB (25,2 Bytes je Eintrag) | 48 MiB (25,2 Bytes je Eintrag) |
| Wachstum des Prozesses beim Bauen | 46 MiB | 216 MiB |
| Abfrage eines gelisteten Namens | 103 ns | 140 ns |
| Abfrage eines Namens unter einem gelisteten | 130 ns | 219 ns |
| Abfrage eines nicht gelisteten Namens | 143 ns | 172 ns |

500.000 Netze: in 125 ms gebaut, eine Abfrage dauert etwa 3 ns bei zufälligen Adressen (3 Prozent davon gelistet). 200.000
unverschlüsselte HTTP-Adressen: in 174 ms gebaut, eine Abfrage einschließlich der Normalisierung der Anfrage dauert etwa 1,2
Mikrosekunden. Das Bauen geschieht abseits des heißen Pfads, und der neue Index wird als Ganzes ausgetauscht. Die Kosten für das
Lesen der Einträge aus der Datenbank und das Parsen der Feeds sind in diesen Zahlen nicht enthalten; was die Namenserfassung einen
Sensor kostet, steht unter „Namenserfassung“ unten.

### Namenserfassung (TLS-Servernamen und unverschlüsselte HTTP-Anfragen)

Gemessen mit `cargo test --release --test names_seen_hot_path -- --ignored --nocapture` (`tests/names_seen_hot_path.rs`) auf
demselben Apple M1 Pro, durch den echten Parse-Pfad (`parse_frame_into`) mit ausgeschalteter und eingeschalteter Erfassung,
400.000 Frames jeder Art; synthetische Frames, Ihre Zahlen werden also abweichen. Die Tabelle wird aus den Konstanten erzeugt,
die die Konsole neben dem Schalter zeigt (ein Test schlägt fehl, wenn sie abweicht).

<!-- names-cost:begin -->
| Was | Kosten (Apple M1 Pro, ein Thread, Release-Build) |
|---|---|
| Ein Paket ohne Namen (das Parsen eines Frames dauert etwa 50 ns) | etwa 5 ns mehr |
| Lesen des Servernamens eines TLS-Hello, Name in den letzten 30 s schon gesehen | etwa 55 ns mehr (der schon genommene JA3-Fingerprint kostet etwa 1,7 Mikrosekunden) |
| Lesen von Host und Pfad einer unverschlüsselten HTTP-Anfrage, Name in den letzten 30 s schon gesehen | etwa 190 ns mehr |
| Speicher, solange ein Fenster offen ist | höchstens 4 MB je Collector (4.096 Datensätze von höchstens 900 Bytes), 16 KB für den Filter der jüngsten Namen |
| Festplatte | nichts |
<!-- names-cost:end -->

Die Rohmessungen in Nanosekunden je Paket bei ausgeschalteter und eingeschalteter Erfassung: ein Paket ohne Namen
(TLS-Anwendungsdaten, eine HTTP-Antwort, Binärdaten auf Port 80, Großbuchstaben auf Port 8080) 49,7 und 54,2; eine HTTP-Anfrage,
deren Name in den letzten 30 s gesehen wurde, 48,5 und 239,1; ein TLS-ClientHello, dessen Name in den letzten 30 s gesehen wurde,
1.717 und 1.773 (der JA3-Fingerprint ist der größere Teil und wurde schon vorher genommen). Die Parser allein: der Servername eines
Hello von 0,7 KB und von 1,3 KB 32 ns; eine HTTP-Anfrage 95 ns, auch mit 80 Füll-Headern (die Header-Schleife ist auf 24 Zeilen
und die ersten 2.048 Bytes begrenzt); 1,4 KB zufällige Bytes 1,6 ns (TLS) und 3,8 ns (HTTP), weil das erste Byte entscheidet. Ein
neuer Name alloziert einmal (der eigene Name und bei HTTP der Pfad) und nimmt die Sperre des Filters der jüngsten Namen; das
geschieht einmal je Gerät, Name und 30 Sekunden, nicht je Paket.

* **Keine Allokation je Paket.** `tests/names_seen_hot_path.rs` zählt Allokationen mit einem zählenden Allokator: 120.000 Frames
  ohne Namen (mit ausgeschalteter und eingeschalteter Erfassung, die Query-Option eingeschlossen), 50.000 Wiederholungen einer
  Anfrage und 600 feindliche und typische Eingaben (jedes Präfix und jede Mutation eines Hello und einer Anfrage) durch beide
  Parser allozieren nichts. `fuzz/` hat die Ziele `tls_client_hello_sni` und `http_request_line` (kein Panic, ein plausibler Name
  innerhalb der Eingabe, kein `#`, keine Query, sofern nicht verlangt, und das zurück in eine frische Anfrage oder ein Hello
  geschriebene Ergebnis liest sich als es selbst).
* **Begrenzter Speicher.** Ein Fenster hält höchstens 4.096 verschiedene Schlüssel (Gerät, Art, Name, Pfad); weitere werden gezählt
  (`dropped` in `GET /api/interfaces/capture-names`), nie in eine Warteschlange gestellt. Ein entfernter Agent puffert höchstens
  20.000 Datensätze, während der Master weg ist (die ältesten werden verworfen und gezählt), und sendet höchstens 5.000 je
  Bericht; der Master akzeptiert höchstens 10.000 je Bericht. Der Filter der jüngsten Namen hat 1.024 Plätze zu 16 Bytes.
* **Mitschnittverluste.** In der Build-Umgebung gibt es keinen Live-Mitschnitt, der Effekt auf die Verlustzähler einer ausgelasteten
  Schnittstelle wurde also nicht gemessen; gemessen ist die zusätzliche Zeit je Paket oben (etwa 5 ns, wo das Parsen etwa 50 ns
  dauert, nichts am Kernel oder am Lesen des Mitschnittthreads) und die Flutungstests aus `tests/flood_resilience.rs`, die den
  ganzen Frame-Pfad mit eingeschalteter Erfassung (alle Bits) laufen lassen. Beobachten Sie `capture_dropped` auf der
  Zustandsseite, nachdem Sie sie auf einer ausgelasteten Strecke eingeschaltet haben, und schalten Sie sie aus, wenn sich der Wert
  bewegt.

### Was die Regeln kosten

Gemessen mit `cargo test --release --lib list_rules_cost -- --ignored --nocapture` (`src/detect/tests/list_rules.rs`) auf demselben
Apple M1 Pro, am Referenzstandort mit 1.000 Geräten, mit einer Liste von 50.000 Namen und 50.000 Netzen, schlechtestes von 20
Fenstern:

| Regel | Fenster | Zeit je Fenster |
|---|---|---|
| `threat_list_domain`, Hinweis an | 5.000 DNS-Datensätze mit je zwei Antworten | 1,4 ms |
| `threat_list_address` | 20.000 Flüsse | 0,7 ms |

* **Nichts alloziert je Datensatz.** `tests/threat_list_hot_path.rs` zählt Allokationen mit einem zählenden Allokator: 800.000
  Abfragen (gelistet, unter einem gelisteten Namen, nicht gelistet, IPv4, IPv6, Webadresse) allozieren nichts, die Allokationen
  eines Fensters hängen nicht von der Zahl seiner Datensätze ab, und 10.000 verschiedene nicht gelistete Namen kosten ein paar
  Dutzend (das Wachstum des Memos je Fenster). Ein Fenster ohne Liste mit Namen oder bei ausgeschalteter Regel kostet ein
  Lesen eines Referenzzählers.
* **Die Hinweistabelle** ist der einzige Speicher, den die Regeln hinzufügen: höchstens 50.000 beantwortete Adressen (128 je
  Gerät), mit je 160 Bytes veranschlagt, also höchstens etwa 8 MB, nichts auf der Platte. Sie wird nur gefüllt, solange eine Liste
  Namen enthält und passives DNS an ist; sie ist der Kostenpunkt neben dem Schalter für passives DNS.
* Die Regeln sind billig (Budget 1 ms je Fenster) und werden nie pausiert; ein Fenster, das in drei von sechs Fenstern das
  Vierfache seines Budgets überschreitet, meldet der Zustand wie bei jeder Regel. Das Kontingent der Hinweistabelle wird zur
  Obergrenze für den Zustand der neuen Regeln addiert (`list_rules::STATE_ALLOWANCE_BYTES`).

<!-- source-sha256: 015fbfb6ffd712609183c3cb5dc32b77c9a3d740cc1cba13a4d91099f06da3f7 -->
