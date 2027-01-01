# Datenverkehr

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/traffic.md).*

Die Seite **Datenverkehr** (Menügruppe *Aufzeichnungen*; Adresse `#traffic`) ist eine Liste dessen, womit die
Geräte in Ihrem Netzwerk gesprochen haben, neueste zuerst, über **alle Geräte**. Es ist dieselbe Aufzeichnung, die auch die
eigene Registerkarte *Datenverkehr* jedes Geräts zeigt, mit Filtern, damit Sie fragen können: „Welche Geräte haben mit dieser
Adresse gesprochen“, „wer hat in der letzten Stunde Port 3389 benutzt“ oder „wozu wurde ein Name aufgelöst“, ohne Geräte
einzeln zu öffnen.

![Die Seite Datenverkehr mit Demodaten: eine Zeile je Gerät, Gegenstellenadresse und Dienst, mit Protokoll, Richtung, Gegenstellen-Port, abgefragtem Namen und Notizen wie Dienstport geschätzt. Die Geräte und Adressen sind erfunden.](../../docs/img/traffic.png)

**Wer es öffnen darf.** Jede angemeldete Person, unabhängig von der Rolle. Wer auf bestimmte Standorte beschränkt ist, sieht
nur die Geräte dieser Standorte und keine Zeile oder Zahl eines anderen Standorts. Ein **API-Token kann sie nicht lesen**
(mit einem Token verlassen Datensätze das System in Massen): Die Routen antworten mit `403 token_refused`. Ein Techniker
eines Managed-Service-Providers darf jeweils einen Kunden durchsuchen; eine Suche über Kunden hinweg gibt es nicht, und ein
Techniker **darf nicht exportieren**.

**Wie sicher.** Alles auf dieser Seite ist dokumentiertes Verhalten des Codes von 4.9.0. Die Geschwindigkeit der Suche in
einer großen Datenbank wurde noch nicht an einer echten Installation gemessen: Die Budgetzahlen unten sind beste
Vermutungen.

## Was eine Zeile ist und was nicht

Die Seite zeigt drei Arten von Zeilen (das Menü **Eintrag** wählt sie aus: alle, *Verbindungen*, *Beziehungen*,
*Namensabfragen*):

* Eine **Verbindung** (ab 4.9.0 eine [Verbindungszeile](operations.md#verbindungszeilen)): eine Verbindung oder ein
  zusammenhängender Aktivitätsabschnitt eines Geräts mit einem Dienst, eingeordnet nach seinem **Beginn**, mit Dauer und Art
  des Endes. Wo Zeilen nicht geschrieben wurden, sagt die Seite es ([Verlorene Datensätze](#verlorene-datensätze)).
  Verbindungszeilen gehören nicht zu Sicherungen: Nach einer Wiederherstellung beginnen sie leer.
* Eine **Beziehung**: ein Gerät, die Gegenseite, ein Transport und der Dienstport, mit dem ersten und letzten Zeitpunkt, zu
  dem sie gesehen wurde. Fünfzig Verbindungen zum selben Dienst sind eine Beziehung, deren Zeit weiterrückt. Beziehungen
  werden länger behalten als Zeilen, wenn der Platz für Datensätze voll ist, sodass „dieses Gerät hat mit jener Adresse
  gesprochen“ beantwortbar bleibt.
* Ein **abgefragter Name**: wonach ein Gerät das DNS gefragt hat und die Adresse, die geantwortet hat (nur wenn
  [passives DNS](passive-dns.md) an ist).

Was eine Verbindungszeile in 4.9.0 ist (dokumentiert): Die Zeilen werden aus den Zehn-Sekunden-Fenstern der Flüsse gebildet,
eine je Aktivitätsabschnitt (er endet nach 60 Sekunden Stille und wird nach einer Stunde geteilt, die nächste Zeile sagt
*fortgesetzt*). Der **Quellport** einer Zeile ist der Port des Clients in ihrem ersten Paket (der eigene Port des Geräts, wenn
es die Verbindung geöffnet hat, der der Gegenseite, wenn die Gegenseite es tat), mit dem Vermerk *weitere Quellports
möglich*: Ein Aktivitätsabschnitt kann viele Verbindungen enthalten, und nur der Port des ersten Pakets wird aufgezeichnet. Der
Mitschnitt liest den Schalter einmal je Zehn-Sekunden-Fenster, sodass das erste Fenster nach dem Einschalten der Aufzeichnung
(oder nach dem Start von DENIS) keine Quellports trägt: Eine Zeile, die darin beginnt, übernimmt den Port ihres nächsten
Fensters, wenn dieses kommt, bevor die Zeile geschrieben wird (30 Sekunden nach ihrem Beginn); eine Zeile, die in diesem ersten
Fenster endet oder zuvor geschrieben wird, hat keinen. Zeilen, die aufgezeichnet wurden, bevor DENIS Quellports vermerkte,
Zeilen zwischen zwei Geräten und Zeilen von Agenten haben keinen. Ihre Richtung ist nur für Verkehr zwischen zwei Geräten
bekannt. Die Felder für eine offen gesehene Verbindung (wer sie geschlossen hat, ein Reset, „von außen geöffnet“) sind in der
Antwort und auf der Seite vorhanden und bleiben leer, bis DENIS einzelne Verbindungen aus dem Mitschnitt aufzeichnet; die Seite
zeigt dafür inzwischen `–`.

* **Bytes** zählen jedes Paket mit seiner Länge im Netzwerk. Ein in IP-Fragmente geteiltes Paket zählt ganz (seit
  4.10.1, vorher nur sein erstes Fragment): Die anderen Fragmente werden der Verbindung des ersten zugerechnet. Hat
  DENIS das erste Fragment nicht oder zuletzt gesehen, stehen die Bytes einer Internetverbindung in einer eigenen
  Zeile mit Port 0, und zwischen zwei Ihrer Geräte werden sie nicht gezählt. Ein Mirror, der jedes Paket zweimal
  liefert, zählt Fragmente zweimal (siehe [Duplikate](deployment.md)).
* **Zuletzt gesehen** ist bei einer Beziehung der Beginn des letzten Zehn-Sekunden-Mitschnittfensters, in dem sie gesehen
  wurde, nicht der Zeitpunkt jeder Verbindung; bei einer Verbindungszeile der **Beginn** der Zeile (eine Zeile wandert nicht,
  wenn sie weitergeht).
* **IP des Geräts** ist die Adresse, die das Gerät *jetzt* hat, nicht die, die es zum Zeitpunkt des Datensatzes hatte.
* **Gegenstellen-Port** ist der *Dienst*-Port. Bei einer Namensabfrage wird kein Port aufgezeichnet. Die Spalte
  **Quellport** (der Port auf der Seite, die eine Verbindung geöffnet hat; im Menü Spalten, standardmäßig aus) zeigt den Port
  einer Verbindungszeile, die einen hat, mit einem Filter und *Nur dies* / *Nicht dies*. Eine Beziehung umfasst viele
  Verbindungen, hat also keinen: Sie zeigt `–` und sagt es beim Zeigen darauf; eine Zeile ohne einen zeigt `–` mit *nicht
  aufgezeichnet* (eine ältere Zeile, eine Zeile zwischen zwei Geräten oder von einem Agenten, siehe oben).
* **Richtung.** Bei einer Verbindung innerhalb des Netzes weiß DENIS oft, wer sie geöffnet hat: `→ aus · bestätigt` (ein
  Handshake wurde gesehen) oder `→ aus · vermutet` (die Port-Regel). Beim Verkehr ins Internet sagt es die Beziehung selbst
  nicht: `↔ nicht bekannt`. Ab 4.9.0 antwortet der Server für eine solche TCP-Beziehung `eingehend · vermutet`, wenn die
  gelernte Baseline des Geräts einen vollständigen Handshake enthält, den diese externe Adresse zu diesem Port geöffnet hat
  (der Beleg hinter der Regel
  [`inbound_from_public`](detection-rules.md#inbound_from_public-eine-öffentliche-adresse-hat-sich-nach-innen-verbunden-braucht---flows)). Es
  ist eine Vermutung, nie „bestätigt“: Der Handshake beweist eine Verbindung, die Zeile steht für viele. Die Baselines von
  höchstens 32 Geräten werden je Seite gelesen (beste Vermutung, noch zu messen); Zeilen weiterer Geräte bleiben „nicht
  bekannt“. Der Richtungsfilter wirkt auf das, was die Zeilen speichern: Sein **eingehend** findet nur Verbindungszeilen (eine
  Zeile speichert, wer sie geöffnet hat; das `in` einer Beziehung ist die Vermutung oben, nach dem Lesen getroffen). Die
  Richtung einer Zeile ist *bestätigt* bei einer offen gesehenen Verbindung oder einem durch einen Handshake bekannten
  Dienstport, sonst *vermutet*.
* **Höchstens 512 Beziehungen je Gerät** (256 mit anderen Geräten, 256 mit externen Adressen; die jüngsten und
  wiederkehrenden) und **1.024 abgefragte Namen je Gerät** werden behalten. Ältere Ziele eines Geräts bleiben in seinem eigenen
  Fenster. Neben der Aufbewahrungszeit der Daten begrenzt der
  [Platz für Verbindungsdatensätze](operations.md#platz-für-verbindungsdatensätze), wie viel Platte diese Zeilen belegen
  dürfen; ist er voll, gehen die ältesten zuerst.
* **Protokoll** ist das Protokoll, das DENIS aus dem Inhalt gelesen hat, wenn es das tat (ab 4.9.0 mit der Beziehung
  gespeichert; bei einem Industrieprotokoll der Name, den sein Decoder gab), sonst ein allein aus dem Port genommener Name,
  markiert `≈ Portvermutung`, sonst der Transport. Eine Beziehung behält ein aus dem Inhalt gelesenes Protokoll: Ein späteres
  Fenster, das keines las (nur eine Portvermutung), löscht es nicht, und TLS nach einem Protokoll, das darauf umgestiegen ist
  (STARTTLS), ersetzt es nicht. Vor 4.9.0 geschriebene Beziehungen haben keines, bis sie erneut gesehen werden (kein
  Nachfüllen). Die Antwort sagt auch, warum kein Protokoll gelesen wurde (`protocol_why`: der Beginn der Verbindung wurde
  verpasst, der Inhalt passte zu nichts in der Liste, die Erkennung war aus) und woher der Dienstport bekannt ist
  (`port_basis`: `handshake` bestätigt, `first_packet` oder `ports` vermutet; das Stärkste, das ein Fenster ergab, wird
  behalten). Zeigen Sie auf `≈ Portvermutung` (oder öffnen Sie den Datensatz), um den Grund in Worten zu sehen:
  *der Beginn der Verbindung wurde nicht gesehen*, *der Inhalt passte zu keinem Protokoll der Liste*, *die
  Protokollerkennung ist aus* oder *der Inhalt ist verschlüsselt*, und wie sicher der Dienstport ist: *durch einen Handshake
  bestätigt* oder *aus dem ersten Paket, das DENIS sah, vermutet* oder *aus den Portnummern*. Ein vermuteter Dienstport
  erhält zusätzlich den Vermerk *Dienstport geschätzt*, weil ein aus einem Port genommener Name schwächer ist, wenn der Port
  selbst eine Vermutung ist.

## Breite Tabellen, Spaltenbreiten

Die Tabelle darf breiter sein als ihr Rahmen: Dann **scrollt sie seitlich** (die Seite Datenverkehr ist die eine Liste der
Konsole, die das tut; jede andere passt in ihren Rahmen). Nichts wird deshalb verborgen oder umbrochen, und die Kopfzeile und
die Filterzeile bleiben beim Herunterscrollen der Zeilen sichtbar. Um die Breite einer Spalte zu ändern, ziehen Sie die
**rechte Kante ihrer Überschrift**: Dort erscheint eine dünne Linie, solange der Zeiger über der Überschrift ist, und deutlich
auf der Kante selbst oder wenn sie den Tastaturfokus hat (Tab erreicht sie; die linke und rechte Pfeiltaste verschieben sie um
10 Pixel, mit Umschalt um 40). **Doppelklicken** Sie die Kante (oder drücken Sie darauf die Eingabetaste), um die Spalte an
ihren Inhalt anzupassen. Eine von Ihnen gesetzte Breite wird von der Seite nie überschrieben. Die Breiten werden **für Sie in
diesem Browser** gehalten (nicht auf dem Server, nicht in der Adresse). **Reihenfolge, Spalten und Breiten zurücksetzen** im
Menü Spalten löscht sie.

## Einen Datensatz öffnen

Ein Klick **irgendwo auf eine Zeile** oder Eingabe oder Leertaste auf einer Zeile mit Tastaturfokus (Tab erreicht jede Zeile)
öffnet den Datensatz in einem Dialog. Ein Link oder eine Schaltfläche in der Zeile behält seine eigene Bedeutung (ein
Gerätelink öffnet das Gerät, ein Wert öffnet das Menü **Nur dies**) und öffnet den Dialog nicht; ebenso wenig ein Klick,
während Sie Text markieren. Der Dialog zeigt **jedes Feld der Zeile, auch die ausgeblendeter Spalten**: das Gerät (Name,
Hostname, IP, MAC); IP, Port, Name, Land, ASN und Organisation der Gegenstelle; den abgefragten Namen; die Richtung; das
Protokoll mit seiner Grundlage (*durch Inhalt bestätigt* oder *Portvermutung*); Notizen; die Art des Datensatzes; zuerst und
zuletzt gesehen und wie oft gesehen; Beginn; Ende mit dem Grund in Worten; Bytes; Pakete und seit 4.10.0 die gesendeten und
empfangenen Pakete und wie weit der TCP-Handshake gesehen wurde; Quellport; und wie er gesehen wurde. Jeder Wert hat eine
Schaltfläche **Kopieren** (es wird nichts irgendwohin gesendet). Escape oder **Schließen** schließt den Dialog, und der Fokus
kehrt zur Zeile zurück. Der Dialog ist ein Stand der Zeile im Moment des Öffnens: Eine Aktualisierung darunter ändert ihn
nicht.

### Pakete in jede Richtung und der TCP-Handshake

Seit 4.10.0 sagt eine Verbindungszeile, die der eigene Mitschnitt von DENIS oder ein Agent ab 4.10.0 aufgezeichnet hat, wie
viele Pakete das Gerät **gesendet** und **empfangen** hat und bei TCP, wie weit die Verbindung kam:

| Was der Datensatz sagt | Was DENIS sah |
|---|---|
| Daten in beide Richtungen | Segmente mit Inhalt von beiden Seiten |
| beantwortet, keine Daten in beide Richtungen | die Antwort auf einen Verbindungsversuch (SYN+ACK), aber von einer der Seiten keinen Inhalt |
| mit Reset abgelehnt | ein Verbindungsversuch (SYN) und ein Reset von der Seite, an die er ging |
| keine Antwort | ein Verbindungsversuch und gar kein Paket von der Seite, an die er ging |
| weder Beginn noch Daten in beide Richtungen | der Datensatz begann mitten in einer Verbindung, oder nur eine Seite wurde gesehen |
| nicht feststellbar | ein Verbindungsversuch und Pakete der anderen Seite, die nicht sagen, was daraus wurde |

Ein Reset durch eine der Seiten wird ebenfalls benannt. Der Datensatz handelt von einem **Aktivitätsabschnitt**, nicht von
einer TCP-Verbindung: Bei mehreren gleichzeitigen Verbindungen zum selben Dienst bedeutet „beantwortet“, dass mindestens eine
es war. „Keine Antwort“ bedeutet, dass DENIS keine *sah*: Ein Spiegelport, der nur eine Richtung trägt, sieht genauso aus.
**Nicht erfasst** (nie 0) steht bei Zeilen zwischen zweien Ihrer Geräte, bei Zeilen eines älteren Agenten und bei
Zeilen, die vor 4.10.0 gespeichert wurden.

## Spalten

Standardmäßig: Zuletzt gesehen, Hostname des Geräts, Gerätename, IP des Geräts, MAC des Geräts, Richtung, Protokoll,
Gegenstellen-Port, IP der Gegenstelle, Land der Gegenstelle, ASN der Gegenstelle, Abgefragter Name, Name der Gegenstelle,
Notizen. Im Menü **Spalten** können Sie eine Spalte ausblenden, nach oben oder unten verschieben (auch mit der Tastatur: Das
Menü ist eine Liste von Bedienelementen, Escape schließt es) und auf die Standardreihenfolge zurücksetzen. Standardmäßig aus:
Quellport, Eintrag (Verbindung, Beziehung oder Namensabfrage), Zuerst gesehen, Wie oft gesehen, Bytes, Pakete, Wie gesehen.
Öffnen Sie einen Datensatz (siehe [Einen Datensatz öffnen](#einen-datensatz-öffnen)), um den Beginn einer Zeile, ihr Ende mit
dem Grund in Worten (*vom Gerät geschlossen*, *von der Gegenseite geschlossen*, *reset by ...*, *nach einer Pause beendet*,
*nach einer Stunde geteilt, in der nächsten Aufzeichnung fortgesetzt*, *nicht bis zum Ende verfolgt*, *offen, oder ihr Ende
wurde nicht gesehen*) und ihre Bytes zu sehen. Eine Zeile, deren Bytes mit anderen Verbindungen desselben Dienstes geteilt
wurden, zeigt unter Bytes und Pakete `–` (zeigen Sie darauf: *siehe die Beziehung*), nie 0. Die Wahl wird **für Sie auf diesem
DENIS** gehalten (eine kleine Einstellung je Person, sodass sie Ihnen in einen anderen Browser folgt) und auch in diesem
Browser, was die Seite verwendet, wenn der Server nicht gefragt werden kann. Sie steht nicht in der Adresse. Ein Techniker
eines Managed-Service-Providers behält die Wahl nur im Browser.

*Abgefragter Name* ist, wonach das Gerät das DNS gefragt hat, als es die Verbindung öffnete (passives DNS), was meist mehr
sagt als der *Name der Gegenstelle* (der Reverse-DNS-Name der Adresse, gefüllt, wenn Reverse-DNS in den Einstellungen
eingeschaltet ist).

**Notizen** sind kleine Marken mit Wörtern: *Protokoll aus dem Port abgeleitet* (der Server sendet es ab 4.9.0 als
`port_guess`), *Dienstport geschätzt* (`port_basis` ist `first_packet` oder `ports`), *Richtung vermutet*, *zwischen zwei
Geräten*, *industriell*, *aus der gelernten Baseline*, *einmal gesehen*, *answered by <resolver>*, *CNAME <target>*; für eine
Verbindungszeile außerdem *Bytes geteilt*, *fortgesetzt*, *weitere Quellports möglich*, *keine Antwort gesehen*, *SYN
wiederholt*, *von einem Agenten*, *begann, bevor sie gesehen wurde*.

## Filter

Jede Spalte mit einem Filter hat ein Feld unter ihrer Überschrift. Drücken Sie die Eingabetaste oder verlassen Sie das Feld,
um zu suchen. **Nur dies** und **Nicht dies** (Klick auf einen Wert in einer Zelle) füllen das Feld aus der Zelle. Die Seite
hält die Suche in ihrer Adresse (`#traffic?t=24h&ip=203.0.113.0%2F24&port=443`), sodass Sie sie als Lesezeichen speichern oder
einfügen können; die Spalten stehen nicht darin. Die Adresse bleibt im Verlauf Ihres Browsers; sie wird nicht als
Seitenadresse an den Server gesendet und nicht in sein Protokoll geschrieben.

Filter, die der **Server** bedient (sie durchsuchen also alles im Zeitraum):

| Feld | Formen |
|---|---|
| Zeitraum | 15 Minuten, 1 Stunde, 24 Stunden (Standard), 7 Tage, alles Gespeicherte |
| Eintrag | alle, Verbindungen (Zeilen), Beziehungen, Namensabfragen; die API nimmt eine Liste (`kind=line,lookup`) |
| Gerät | Text in einer der vier Gerätespalten, abgeglichen mit der Geräteliste der Konsole; bis zu 500 Geräte. Geräte-IDs (`dev=3,42`, aus einem Link) werden unverändert gesendet, jede gültige ID einmal, was auch immer die Liste der Konsole enthält; bei mehr als 500 IDs werden Sie gebeten, den Filter einzuengen. IDs zusammen mit einem Namen, einer Adresse oder einem Hardwaretext werden anhand der Liste der Konsole bewertet: Solange die Liste noch lädt oder eine der IDs nicht enthält, sagt die Seite das und sendet nichts (sie lässt nie still eine ID aus) |
| IP der Gegenstelle | eine Adresse (`203.0.113.7`, auch IPv6), ein Präfix (`203.0.113.`), ein Bereich (`203.0.113.0/24`, jede Maske; `2001:db8::/32`) |
| Gegenstellen-Port | `443`, eine Liste `80,443`, ein Bereich `8000-8100`, `!53` (nicht); Beziehungen und Zeilen |
| Quellport (`sport`) | dieselben Formen; nur Verbindungszeilen (eine Zeile ohne Quellport wird von `!` behalten) |
| Wie eine Zeile endete (`end`, nur API) | eine Liste aus `open`, `closed`, `reset`, `idle`, `cut`, `not_followed`; nur Verbindungszeilen |
| Protokoll | der Transport: TCP, UDP, ICMP, sonstige |
| Protokoll nach Inhalt (`proto_name`, 4.9.0) | ein Protokollname des Katalogs (`tls`, `ssh`, `modbus`, ...: aus dem Inhalt gelesen oder von einem Industrie-Decoder benannt), `port_guess` (kein Protokoll gelesen, die Porttabelle nennt eines: die Zeilen mit `≈ Portvermutung`), `none` (keines von beidem); Beziehungen und Zeilen; nur API, bis die Seite ein Feld dafür hat |
| Richtung | aus (das Gerät hat sie geöffnet), eingehend (die Gegenseite hat sie geöffnet: nur Verbindungszeilen), nicht bekannt |
| Abgefragter Name | `.example.org` (der Name und alles darunter), `=example.org` (genau), alles andere (enthält, Groß-/Kleinschreibung egal) |
| Land der Gegenstelle | ein Teil des Ländercodes (oder des Ländernamens, wenn kein Code bekannt ist), Groß-/Kleinschreibung egal; `!DE` (nicht) |
| ASN der Gegenstelle | ein Teil von `AS15169 Google LLC`: die Nummer (`15169`, `as15169`) oder die Organisation; `!text` (nicht) |
| Name der Gegenstelle | ein Teil des Reverse-DNS-Namens, Groß-/Kleinschreibung egal; `!text` (nicht) |

Ein **Namensfilter zeigt nur Namensabfragen**: Eine Verbindungszeile trägt in der Datenbank keinen abgefragten Namen, nur den
zur Anzeige zugeordneten.

**Land, ASN und Name der Gegenstelle** kommen aus dem Cache der Adressauflösungen, nicht aus einer Tabelle. Der Server prüft
sie an den Zeilen jeder Scheibe anhand dessen, was der Cache schon enthält: Er wartet nie auf eine Auflösung und fragt nie
einen Anbieter, und er bleibt im selben Budget wie jeder andere Filter. Also:

* Eine Adresse, die **noch nicht nachgeschlagen** ist, passt zu keinem „enthält“-Filter (und zu jedem „nicht“-Filter). Die
  Statuszeile sagt, wie viele Datensätze aus diesem Grund weggelassen wurden („3 Datensätze wurden weggelassen: ihre Adressen
  sind noch nicht nachgeschlagen“); sie können passen, sobald die Adresse nachgeschlagen ist. Eine lokale Adresse wird nie
  nachgeschlagen und wird nicht gezählt.
* Das Anzeigen der Seite verlangt wie bisher, dass die Adressen der gezeigten Zeilen im Hintergrund nachgeschlagen werden;
  der Filter selbst tut das nicht.
* Seit 4.9.0 fragt außerdem eine Hintergrundaufgabe alle 5 Minuten die in der letzten Stunde meistgenutzten externen
  Adressen ab (höchstens 500, nur öffentliche, solche, die im Cache nicht frisch sind), sodass die meisten Zeilen Land, ASN
  und Name schon haben, wenn die Seite geöffnet wird. Sie nutzt dieselbe Auflösungswarteschlange und dieselben Einstellungen
  wie alles andere (*Einstellungen → Erfassung → Netzwerkintelligenz*; bei ausgeschaltetem Reverse-DNS und ohne
  GeoIP-Datenbank tut sie nichts) und läuft nie auf dem Mitschnittpfad.

**Wird geladen …** (4.9.0). Eine Zelle von Land, ASN oder Name der Gegenstelle, deren Adresse noch keine Antwort im Cache
hat, liest sich *Wird geladen …*, nicht als leere Zelle: Die Adresse wurde beim Lesen der Seite an die Hintergrundauflösung
übergeben, und die Antwort erscheint beim nächsten Lesen (**Aktualisieren**; **Automatisch aktualisieren** liest die Zeilen
erneut, ohne seine billige Frage „gibt es Neueres?“, solange eine Zelle lädt). Eine Adresse, die nachgeschlagen wurde und keine
Antwort hat (kein Datenbankeintrag, kein Reverse-Name), zeigt `–` und beim Zeigen den Vermerk *Nachgeschlagen: keine
Antwort.*; sie bleibt nie auf „Wird geladen …“. Eine lokale Adresse zeigt *lokale Adresse*. Die Antwort trägt bei einer Zeile
mit öffentlicher Gegenstellenadresse `ip_lookup: {geo, dns}` (`false`: noch keine Antwort; `true`: nachgeschlagen, auch wenn
nichts gefunden wurde); eine Zeile ohne das Feld (ein Cache-Eintrag, der nicht gelesen werden konnte) zeigt `–`, nie „Wird
geladen …“. Die Zahl in der Statuszeile („Datensätze weggelassen“) ist etwas anderes: Sie zählt Zeilen, die ein Filter auf
Land, ASN oder Name weggelassen hat, weil der Cache für die Adresse *keinen Wert* hält, was auch eine nachgeschlagene Adresse
ohne Wert einschließt.

Ein Gerätefilter (Hostname, Gerätename, Adresse, Hardwareadresse) ist ein Teil des Textes, Groß- und Kleinschreibung
egal; `=text` ist genau dieser Text. Ein Gerätefilter, geschrieben `!text` oder `!=text` („nicht dieses Gerät“), ist
der einzige Filter, der im Browser auf die gelesenen Zeilen angewendet wird. **Nur dies** und **Nicht dies** einer
Gerätezelle verwenden die genauen Formen (4.10.1).

Ein falscher Wert (zum Beispiel `203.0.113.0/33`) wird unter dem Feld gemeldet, und nichts wird gesendet.

## Verlorene Datensätze

Wenn Verbindungsdatensätze nicht geschrieben wurden (die Warteschlange war voll, die Grenze neuer Datensätze je Sekunde wurde
erreicht, ein Schreibvorgang schlug fehl; siehe [Verbindungszeilen](operations.md#verbindungszeilen)), sagt eine Zeile unter der
Statuszeile das für den Zeitraum der Seite, zum Beispiel *12.400 Verbindungsdatensätze wurden in diesem Zeitraum nicht
geschrieben, für alle Geräte (Warteschlange voll, Ratengrenze). Die neueste Lücke endete am 12. Dez 22:11.* Die Zahlen gelten
für die ganze Installation, nicht für ein Gerät, und ein Filter blendet sie nicht aus (ein verlorener Datensatz hätte ihm
entsprechen können). Wurde nichts verloren, gibt es die Zeile nicht. Die Antwort listet höchstens 200 Lücken auf; wurde diese
Zahl erreicht, sagt die Zeile, dass die Anzahl eine Untergrenze ist. Die Lücken werden in Stapeln von 1.000 Zeilen mit einem
Zeitlimit von einer halben Sekunde gelesen; wird das Limit erreicht, sagt die Antwort es (`lost_complete: false`, und die Lücke,
die gerade summiert wurde, ist als `incomplete` markiert): Ihre Zählung und die Zahl der Lücken sind dann eine Untergrenze. Die
Zeile kommt mit dem vollständigen Lesen der Zeilen; ein neu gezählter verlorener Datensatz macht aus der nächsten
automatischen Aktualisierung ein vollständiges Lesen. Mitschnitt und Warnungen sind von einem verlorenen Datensatz nicht
betroffen.

## Schnell und sicher lesen

Die Seite **liest** nur drei nach Zeit indizierte Tabellen (Beziehungen und Namen nach dem letzten Sehen, Verbindungszeilen
nach ihrem Beginn). Sie bremst den Mitschnitt nie: Nichts läuft auf einem Mitschnitt-Worker, auf der Flussbahn oder im
30-Sekunden-Schreiblauf.

* Eine Suche geht die neuesten Zeilen in **Scheiben von 5.000 Zeilen** einer Tabelle durch und gibt zwischen den
  Scheiben die Datenbankverbindung zurück. Ein Filter auf genau ein Gerät liest die Zeilen dieses Geräts über ihren
  eigenen Index; die anderen Filter einer Zeile (Ports, Transport, Richtung, Protokoll, Ende, eine Adresse) werden
  innerhalb der Scheibe geprüft, sodass auf einer großen Tabelle ein Filter, auf den wenig passt, früher in der Zeit
  „Zurück durchsucht bis“ sagt als einer, auf den viel passt. Wo die Datenbank eine zweite Leseverbindung hat (seit
  4.10.1 der Standard), nutzen die Scheiben sie.
* Eine Suche hat ein **Budget** (40 Scheiben, 200.000 Zeilen oder 1,5 Sekunden; beste Vermutung, noch zu messen; die Filter auf
  Land, ASN und Reverse-Name zählen gegen dasselbe Budget). Ist das Budget aufgebraucht, sagt die Seite **„Zurück durchsucht
  bis 12. Dez 09:14“** mit **Weiter zurück suchen** und nie „nichts gefunden“: Ältere Zeilen wurden noch nicht durchsucht. Eine
  Suche, die die älteste behaltene Zeile erreicht, sagt **„Das ist alles Gespeicherte“**.
* **Aktualisieren** liest erneut. **Automatisch aktualisieren** (aus, 5 s, 10 s, 30 s, 1 min, 5 min) fragt zuerst, ob sich
  etwas geändert hat, was ein paar Indexzugriffe kostet, und liest nur, wenn das der Fall ist: ein neuerer Datensatz, ein
  gelöschter Datensatz (Aufbewahrung, ein gelöschtes Gerät, Löschen des Verbindungsverlaufs), ein gezählter verlorener
  Datensatz, andere Filter oder ein Zeitraum, dessen mitwandernder Beginn (oder Ende) an einem Datensatz vorbeigezogen ist,
  sodass eine Zeile, die den Zeitraum verlassen hat, nie auf der Seite bleibt. Eine Verbindungszeile, die offen geschrieben
  wurde und später ihr Ende bekommt, zählt nicht als Änderung: Ihre Dauer erscheint mit dem nächsten neuen Datensatz; ebenso
  wenig eine Beziehung oder ein Name, der erneut mit einer älteren Zeit als der neuesten gesehen wird (eine verspätete
  Übertragung eines Agenten). Es pausiert, während der Browser-Tab verborgen ist, während Sie in einem Filter tippen, während
  ein Menü offen ist und während ältere Datensätze gezeigt werden. Ein fehlgeschlagenes Lesen lässt die letzten Zeilen
  ausgegraut auf der Seite, unter einer Meldung mit ihrer Zeit; es wird nie als leere Liste gezeigt. Ein Lesen ohne Antwort
  nach 45 Sekunden (ein schlafender Laptop, ein abgebrochenes VPN) wird genauso aufgegeben (*Server nicht erreichbar*), sodass
  der nächste Takt erneut liest. Die Marke benennt auch, wer fragt (Konto, Rolle und Standortzugriff), sodass eine Änderung
  Ihres Zugriffs immer ein vollständiges Lesen ergibt.
* Zeilen wandern: Eine erneut gesehene Beziehung rückt nach oben (eine Verbindungszeile nicht: Sie bleibt an ihrem Beginn).
  **Weiter zurück suchen** kann daher eine Zeile verpassen, die nach dem ersten Lesen nach oben gerückt ist; die nächste
  Aktualisierung zeigt sie oben. Für Sie wird kein Stand festgehalten.

## Export nach CSV

**CSV exportieren** in der Werkzeugleiste lädt die Zeilen der Filter auf der Seite (derselbe Zeitraum und dieselben
Filter wie die Suche, neueste zuerst) als CSV-Datei `denis-traffic.csv` herunter. Er wird jeder angemeldeten Person
angeboten, nie einem API-Token und nie über den MSP-Kanal. Zeilen von Standorten, die Sie nicht lesen dürfen, werden
weder geschrieben noch gezählt. Solange ein Gerätefilter mit `!` gesetzt ist, ist die Schaltfläche aus (4.10.1):
Dieser Filter wirkt nur auf der Seite, die Datei würde also die Geräte enthalten, die er auslässt.

* **Höchstens 50.000 Zeilen.** Der Export geht dieselben Scheiben wie die Suche durch, mit einem größeren Budget (400
  Scheiben, 2 Millionen Zeilen oder 30 Sekunden; beste Vermutung, noch zu messen) und einer längeren Pause zwischen
  den Scheiben, sodass er die Datenbank nie lange hält. Eine Datei, die nicht alles Passende enthält, endet mit einer
  Kommentarzeile, die sagt, warum: `# Incomplete: stopped at 50000 lines ...` oder `# Incomplete: the search budget
  was spent; relations and names last seen before 2026-12-12T09:14:00Z, and connection lines started before it, were
  not searched ...` (eine Verbindungszeile wird nach ihrem Beginn eingeordnet). Verengen Sie die Filter oder den
  Zeitraum und exportieren Sie erneut. Die 30 Sekunden zählen nur das Lesen der Datenbank, nicht die Zeit, die Ihr
  Browser zum Empfangen der Datei braucht (4.10.1); eine Übertragung von mehr als einer halben Stunde endet mit `#
  Incomplete: the transfer took too long ...`.
* Eine Beziehung oder ein Name wird danach eingeordnet, wann sie **zuletzt gesehen** wurden. Was während des
  Schreibens der Datei erneut gesehen wird, bevor es an der Reihe war, rückt in eine Zeit, die der Export schon hinter
  sich hat, und ist nicht in der Datei; dasselbe gilt für die älteren Seiten einer Suche. Eine neue Suche oder ein
  neuer Export zeigt es. Verbindungszeilen behalten ihren Platz, weil sich ein Beginn nicht ändert.
* Kann die Datenbank mittendrin nicht gelesen werden, **schlägt** der Download **fehl** (der Browser zeigt einen Fehler); er
  endet nie als kürzere Datei, die vollständig aussieht. Ein Fehler vor der ersten Zeile ist eine Fehlerantwort
  (`traffic_unavailable`).
* Die Spalten sind fest und für Skripte auf Englisch benannt (nicht Ihre Spaltenwahl): `last_seen`, `record`, `device_id`,
  `device_hostname`, `device_name`, `device_ip`, `device_mac`, `direction`, `direction_basis`, `transport`, `protocol`,
  `port_guess`, `remote_port`, `remote_ip`, `remote_device_id`, `remote_country`, `remote_country_name`, `remote_asn`,
  `remote_as_org`, `looked_up_names`, `remote_name`, `resolver`, `first_seen`, `times_seen`, `bytes`, `packets`, `notes` und
  (4.9.0, für eine Verbindungszeile; bei den anderen Zeilen leer) `client_port`, `started_at`, `ended_at`, `end`. Bei einer
  Zeile enthalten `last_seen` und `first_seen` ihren Beginn, und `record` ist `line` (`conn` ist eine Beziehung). Zeiten sind
  UTC (`2026-12-14T09:14:00Z`); Listen sind durch `;` getrennt. Eine Zelle, die eine Tabellenkalkulation als Formel lesen
  würde, beginnt mit `'`.
* Jeder Export wird zweimal ins Audit-Protokoll geschrieben: `traffic.export.started` mit den Filtern, bevor die erste Zeile
  hinausgeht (kann dieser Eintrag nicht geschrieben werden, gibt es keinen Export), und `traffic.export` mit den Filtern, der
  Zeilenzahl und ob er vollständig war, wenn er endet. Ein Export, den der Browser abbricht oder ein Stopp von DENIS kappt, hat
  nur den ersten Eintrag. Die Zeilen stehen nie im Protokoll.

## Mit einer Warnung gespeicherte Datensätze

Seit 4.10.0 behält eine Warnung, die eine Gegenseite nennt, ihre eigene Kopie der Verbindungszeilen und abgefragten Namen um
ihren Zeitpunkt herum, so lange die Warnung besteht, was immer hier gelöscht wird:
[Die Verbindungen hinter einer Warnung](alerting.md#die-verbindungen-hinter-einer-warnung). Der Warnungsdialog zeigt diese
Kopie, und sein **Unter Datenverkehr öffnen** öffnet diese Seite mit ausgefülltem Gerät und Adresse und dem Zeitraum **Alles
Gespeicherte**.

## Datenschutz

Abgefragte Namen und Adressen zeigen, was eine Person tut. Die Seite zeigt keine Benutzernamen. Lesen Sie
[Passives DNS](passive-dns.md), bevor Sie es einschalten, und [Sicherheit](security.md), wer was lesen darf.

Was das Audit-Protokoll festhält (es wird ewig aufbewahrt, hält also wenig fest):

* Eine Suche, die **ein Gerät, eine Adresse oder einen Namen nennt** (ein Gerätefilter, IP der Gegenstelle, Abgefragter Name
  oder Name der Gegenstelle), schreibt einen Eintrag `traffic.search` mit den Filtern, **höchstens einmal je Person und
  Filtersatz je Stunde**: Die automatische Aktualisierung, ein späterer Zeitraum, **Weiter zurück suchen** und dieselbe Suche
  eine Minute später schreiben ihn nicht erneut. Eine Suche ohne einen solchen Filter (nur Zeit, Art des Datensatzes, ein Port
  oder Quellport, Transport, Richtung, wie eine Zeile endete, Land oder ASN) wird nicht protokolliert.
* Jeder Export schreibt einen Eintrag `traffic.export` (oben).
* Keiner der Einträge enthält eine Zeile des Ergebnisses.

## Der Abschnitt Datenverkehr eines Geräts

Das große Gerätefenster hat einen eigenen Abschnitt **Datenverkehr** für ein Gerät (siehe
[Ein Gerät öffnen](asset-management.md#ein-gerät-öffnen)). Es zeigt **Letzte Verbindungen**, die **Nachgeschlagenen Namen**,
die KI-Dienste, die Baseline und ihre aktiven Stunden, untereinander in voller Fensterbreite. Anders als diese Seite wird er
beim Öffnen und beim Drücken von **Aktualisieren** gelesen; **Automatisch aktualisieren** ist aus, bis Sie es drücken (dann
liest es alle 10 Sekunden), und ist bei jedem Gerät wieder aus. Diese Seite ist davon nicht betroffen: Ihr Menü für die
automatische Aktualisierung funktioniert wie oben beschrieben.

In **Letzte Verbindungen** ist die Spalte *Gegenstelle* drei Zeilen: Die erste enthält den Richtungspfeil, die Adresse, die
Länderflagge, die Organisation (zum Beispiel *Cloudflare, Inc.*) und die AS-Nummer; darunter die Namen der Adresse, jeder
**einmal**, mit einer kleinen Beschriftung: *rDNS* (der Name, den ihr Eigentümer für die Adresse veröffentlicht) oder
*nachgefragt* (ein Name, nach dem dieses Gerät das DNS gefragt und in der Antwort diese Adresse bekommen hat); ein Name, der
beides ist, wird einmal mit beiden Beschriftungen gezeigt. Die dritte Zeile enthält **Diese Verbindung sperren …** und
*Geöffnet von*. **Diese Verbindung sperren …** öffnet den Plan mit Protokoll und Port der Zeile (4.11.0). Kennt DENIS einen Port, aber
nicht, ob er TCP oder UDP ist, sagt der Plan, dass der Port weggelassen wird und jeder Port abgedeckt ist, bis Sie eines von beiden
wählen. Die Spalten dieser Tabelle haben einstellbare Breiten, dieselbe Bedienung wie auf dieser Seite (die rechte
Kante einer Überschrift ziehen, Doppelklick zum Anpassen; für Sie in diesem Browser gehalten).

## Demodaten

**Demodaten laden** (Einstellungen → Daten) füllt diese Seite **nur auf einer Installation ohne echte Geräte** (Ihr eigener
DENIS-Host zählt nicht als eines). Sobald ein echtes Gerät existiert, was der Normalzustand einer mitschneidenden
Installation ist, lassen die Suche und der CSV-Export die Zeilen, Beziehungen und Namen der Demogeräte weg, wie es die
Berichte, die Compliance-Übersicht und die tägliche Zusammenfassung tun; die Geräte und Warnungen der Demo bleiben auf ihren
eigenen Seiten sichtbar. Auf einer Installation mit nur der Demo zeigt die Seite Verbindungszeilen, Beziehungen und
abgefragte Namen für einige Demogeräte (Laptops, die Datei- und ERP-Server, eine Kamera, den Drucker, die Firewall), über fünf
Tage verteilt, mit einem Tunnel nach Port (WireGuard auf 51820, Inhalt nicht gesehen) und nach IP-Protokollnummer (ESP und
GRE). Die Zeilen sehen so aus, wie 4.9.0 sie schreibt (kein Quellport, eine Richtung nur zwischen zwei Geräten). Die
öffentlichen Adressen sind Dokumentationsbereiche, und die Namen enden auf `.example`: Sie werden nie nachgeschlagen; die
privaten Adressen sind die erfundenen Netze der Demo (10.20.x.x und 10.30.x.x). Aus diesen Zeilen wird keine Warnung ausgelöst
(die eigenen Warnungen der Demo sind fertig geschrieben, darunter ein Tunnel nach Port und einer nach IP-Protokollnummer sowie
eine von außen geöffnete Verbindung, und sie werden nie an einen Kanal, ein SIEM, Syslog oder einen MSP gesendet).
**Demodaten entfernen** löscht sie.

## Nicht in dieser Version

Zeilen einzelner offen gesehener Verbindungen (eine Zeile je TCP-Verbindung mit ihrem genauen Quellport, wer sie geschlossen
hat und „von außen geöffnet“ bestätigt): Die Seite und die Antwort haben die Felder, und sie bleiben leer, bis der Mitschnitt
sie aufzeichnet. Eine Zeile eines Aktivitätsabschnitts hat nur den Quellport ihres ersten Pakets (siehe oben). Eine Spalte
Dauer und eine Spalte Beendet (das Detail des Datensatzes zeigt beides), ein Seitenfeld dafür, wie eine Zeile endete (die API
hat `end`), und für das Protokoll nach Inhalt (die API hat `proto_name`), sowie die Verbindungszeilen im eigenen Abschnitt
Datenverkehr eines Geräts.

<!-- source-sha256: 40e3a2d1a11e5378259ba9c508b868f02e36bdcdbd9ad6390a6583925789c874 -->
