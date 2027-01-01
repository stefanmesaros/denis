# Sicherheit

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/security.md).*

DENIS ist Sicherheitssoftware, seine eigene Sicherheit ist also wichtig. Diese Seite sagt, was es schützt, wie, und, ebenso
wichtig, was es **nicht** tut, damit Sie es ehrlich beurteilen können.

## Bedrohungsmodell

| Gut | Bedrohung | Schutzmaßnahmen |
|---|---|---|
| Geräteregister und Warnungen | unbefugtes Lesen/Ändern | Anmeldung, Rollen, Audit-Protokoll, standardmäßig nur Loopback |
| Benutzerkonten | Passwortraten, Diebstahl der Datenbank, Anmeldefluten | Argon2id-Hashes, Sperre mit Backoff je Konto und Adresse, Grenzen je Adresse, eine Obergrenze für gleichzeitige Passwortprüfungen ([Einzelheiten](#anmeldegrenzen-und-sperren)), keine Standard-Zugangsdaten, erzwungene Änderung bei der ersten Anmeldung |
| Sitzungen | Diebstahl, Fixierung, Cross-Site Request Forgery, Cookie Tossing | zufällige 256-Bit-Token (nur ihr SHA-256 wird gespeichert), HttpOnly- und SameSite=Strict-Cookie, hinter TLS ein `__Host-`-Cookie ([Einzelheiten](#das-sitzungscookie-4100)), Ablauf bei Inaktivität und absolut, CSRF-Prüfung über eigenen Header bei Zustandsänderungen, `Host`-Prüfung gegen DNS-Rebinding, solange die Konsole auf Loopback lauscht |
| Agentenkanal | Identitätsfälschung, Einschleusung | ein an seine ID gebundenes Token je Agent, widerrufbar, gehasht gespeichert, bei Fehlschlägen gedrosselt, Größengrenzen, Eingabeprüfung, Zeit- und Anzahlgrenzen je Bericht ([Einzelheiten](#was-ein-master-von-einem-agenten-annimmt)) |
| Der Sammlerprozess | bösartige Netzwerk-Frames | jeder Parser prüft Grenzen und wird mit Fuzzing getestet (die Ziele stehen unter [Durchgeführte Prüfungen](#durchgeführte-prüfungen)), Protokoll-Decoder prüfen Signaturen, Zeichenketten aus dem Netzwerk werden bereinigt, überall Speichergrenzen; ein Absturz im Paketparser bleibt auf dieses Paket begrenzt, wird gezählt und auf der Zustandsseite gezeigt |
| Die Browser der Benutzer | gespeichertes XSS über Gerätenamen | die Oberfläche baut das DOM nur mit `textContent` (nie aus HTML-Zeichenketten), strenge Content-Security-Policy (`default-src 'self'`), HTML/CSV-Ausgabe maskiert, CSV-Formel-Einschleusung neutralisiert |
| Was ein KI-Assistent liest (MCP, Experimentell, standardmäßig aus) | ein durch versteckten Text in Gerätenamen gelenktes Modell; ein durchgesickertes Assistenten-Token; Lesen über die Standorte des Tokens hinaus | ein Token nur mit `mcp:read`, Betrachter, höchstens 90 Tage, überall sonst abgelehnt; fünfzehn nur lesende Werkzeuge über bestehende Lesezugriffe, auf Feld-Erlaubnislisten gekürzt; beobachteter Text bereinigt und verborgen, wenn er wie eine Anweisung aussieht; jeder Aufruf eine Zeile in einem verketteten (Hash-Kette) Aufrufprotokoll, bevor die Antwort gesendet wird ([Einzelheiten](#ki-assistenten-mcp-experimentell)) |
| Protokollzeilen der Geräte (der Syslog-Empfang, Experimentell, standardmäßig aus) | eine gefälschte Zeile aus einem gelisteten Netz (UDP hat keine Anmeldung); feindlicher Text in einer Zeile; eine Flut; eine Zeile, die für etwas gehalten wird, das DENIS gesehen hat | nur gelistete Absender, geprüft, bevor eine Zeile gelesen oder ein TLS-Handshake begonnen wird; TCP und TLS verfügbar, TLS mit optionalen Client-Zertifikaten; eine Zeile wird als *gemeldet* gespeichert, nie ins Geräteregister geschrieben und nie Quelle einer automatischen Aktion; Text bereinigt, geschwärzt, begrenzt und als Text dargestellt; Budgets je Absender und gesamt und eine begrenzte Warteschlange ([Einzelheiten](#der-syslog-empfang-experimentell)) |
| Der Host | Rechte | läuft ohne Privilegien nur mit `CAP_NET_RAW`/`CAP_NET_ADMIN`; führt nie etwas aus, das aus dem Netzwerk empfangen wurde |

**Von Grund auf keine Hintertüren:** Es gibt keine fest eingebauten Zugangsdaten, kein Wartungskonto und keine Telemetrie. Das erste
Administratorpasswort ist zufällig, wird einmal in eine Datei im Datenordner geschrieben, die nur das Dienstkonto lesen kann
(nie ins Protokoll), und muss bei der ersten Anmeldung geändert werden.

**Ausgehende Verbindungen.** Neben denen, die Sie selbst einrichten (Benachrichtigungskanäle, Exporte, eine Master-URL,
CMDB-/Cloud-Importe, ein KI-Anbieter), stellt eine Standardinstallation von selbst fünf Arten ausgehender Anfragen. Die ersten vier tragen nichts über Ihr Netzwerk; die
fünfte, Namensauflösungen externer Adressen, trägt die eine abgefragte Adresse. Jede kann abgeschaltet werden. DENIS hat
keine Nutzungsberichte: Keine davon sagt irgendjemandem, wie Sie es nutzen.

| Was | Wohin | Wie oft | Abschalten mit |
|---|---|---|---|
| Aktualisierungsprüfung | `api.github.com` | alle 6 Stunden (mit eingeschalteten automatischen Sicherheitsaktualisierungen auch die Versionsliste, wenn die neueste Version eine neue Nebenlinie beginnt, und das Herunterladen einer geeigneten Version) | `--no-update-check` / `DENIS_NO_UPDATE_CHECK=1` (nur die automatische Installation: *Einstellungen → System → Aktualisierungen*) |
| Aktualisierungsprüfung, Ausweichweg | `usedenis.com`, nur wenn GitHub nicht erreichbar ist; es sieht Ihre Adresse und die angefragte Version, sonst nichts | mit der Aktualisierungsprüfung, nur solange GitHub ausfällt | *Einstellungen → System → Aktualisierungen → Wenn GitHub nicht erreichbar ist, usedenis.com versuchen* (standardmäßig an), oder `--no-update-check` |
| GeoIP-Datenbank (DB-IP Lite) | `db-ip.com` | monatlich | *Einstellungen → Erfassung → Netzwerkintelligenz* (automatische Aktualisierung aus, oder Ihre eigene MMDB-Datei) |
| Support-Ende-Daten | `endoflife.date` | wöchentlich | *Einstellungen → Daten → Softwareversionen* |
| bekannte ausgenutzte Schwachstellen und die Datei aller EPSS-Bewertungen (ein eigener Schalter) | `www.cisa.gov`, `services.nvd.nist.gov`; die Datei von FIRST von `epss.empiricalsecurity.com` | täglich; wöchentlich oder monatlich, wo das so eingestellt ist (vor 4.11.0 gespeicherte Einstellungen behalten ihr Intervall) | *Einstellungen → Daten → Softwareversionen* |
| Namensauflösungen externer Adressen (Reverse-DNS) | der von Ihnen gesetzte Resolver (standardmäßig `1.1.1.1`); er erfährt die abgefragte Adresse | wenn ein Gerät mit einer noch nicht nachgeschlagenen öffentlichen Adresse spricht, und alle 5 Minuten für die meistgenutzten öffentlichen Adressen der letzten Stunde, deren zwischengespeicherte Antwort nicht mehr frisch ist (höchstens 500) | *Einstellungen → Erfassung → Netzwerkintelligenz* (aus, oder Ihr eigener Resolver) |

Die Seite Zustand fragt auch den eigenen Resolver dieses Computers nach `example.com`, höchstens alle 5 Minuten, um zu
erkennen, ob die Namensauflösung funktioniert. Mit `--passive-only` oder `--no-capture` tut sie das nicht (seit
4.10.1).

Sechs weitere sind **Opt-in**, standardmäßig aus statt wie die fünf oben an: die Sperrlisten, gegen die
`threat_list_match` kontaktierte Adressen prüft, **abuse.ch Feodo Tracker**, **ThreatFox** und **URLhaus**,
**Spamhaus DROP** und **ASN-DROP** sowie **die Liste der Tor-Exit-Knoten des Tor-Projekts**, jede unabhängig unter
*Einstellungen → Daten → Quellen für Bedrohungslisten* eingeschaltet und zeitgesteuert (täglich/wöchentlich/monatlich)
([Einzelheiten](detection-rules.md#threat_list_match-kontakt-mit-einer-bekannt-schädlichen-adresse-braucht---flows-und-eine-bedrohungsliste)).
Jeder Download ist ein einfaches GET der öffentlichen Datei des Herausgebers (ThreatFox und URLhaus sind seit 4.4 API-Aufrufe mit Ihrem kostenlosen abuse.ch-Auth-Key); nichts über Ihr Netzwerk wird gesendet (die AS-Nummern von ASN-DROP
werden offline mit der lokalen GeoIP-Datenbank zu Netzen aufgelöst). ThreatFox (seine Adressen und seine Domain-Indikatoren) und URLhaus tragen Ihren kostenlosen abuse.ch-Auth-Key, der unter *Einstellungen → Daten → Quellen für Bedrohungslisten* eingegeben und
verschlüsselt gespeichert wird, oder `DENIS_ABUSECH_AUTH_KEY` als Ausweichweg, nur per HTTPS an `threatfox-api.abuse.ch` und `urlhaus-api.abuse.ch` gesendet, nie entlang einer Weiterleitung), und die Domain-Indikatoren von ThreatFox und URLhaus werden lokal mit
den Namen verglichen, die Geräte nachschlagen (`dns_threat_domain`); kein von einem Gerät nachgeschlagener Name verlässt je Ihr Netzwerk. Seit 4.3 wird ein Treffer
allein auf der Tor-Exit-Liste durch eine eigene Richtlinienregel gemeldet, `anonymizer_contact` (mittel), nicht als
`threat_list_match`. Eine davon einzuschalten, ist die eine bewusste Ausnahme von „nichts wird geholt, was Sie nicht verlangt haben“, keine stille
Voreinstellung.

## Was DENIS nicht schützt (seien Sie sich dessen bewusst)

* **HTTPS ist standardmäßig an**, für die Konsole und den Agentenport: ein Zertifikat, das DENIS erzeugt (von seiner eigenen lokalen
  Zertifizierungsstelle; automatisch erneuert), oder Ihr eigenes, in der Konsole ohne Neustart austauschbar. Browser warnen vor dem
  erzeugten, bis der CA vertraut wird (siehe [Bereitstellung](deployment.md#die-oberfläche-sicher-erreichen-https-ist-standardmäßig-an)).
  `--no-tls` (reines HTTP) existiert für einen Reverse Proxy oder SSH-Tunnel und sollte nie zu einem Netzwerk zeigen. Der Schlüssel der erzeugten
  CA und der Serverschlüssel liegen neben der Datenbank, nur vom DENIS-Benutzer lesbar: Schützen Sie den Ordner und seine
  Backups. Agenten binden die CA des Masters mit `--master-ca` fest; es gibt keine Option, Zertifikatsprüfungen zu überspringen.
* **Post-Quanten-Schlüsselaustausch (4.11.0).** Agenten, die MSP-Verbindung und die Konsole vereinbaren ihre Schlüssel
  mit **X25519MLKEM768** (TLS 1.3): das klassische X25519 und ML-KEM-768 (FIPS 203) zusammen, sodass eine
  aufgezeichnete Verbindung verschlossen bleibt, solange nicht beide gebrochen sind. DENIS bietet das zuerst an, auch
  für seine eigenen Downloads; ein Browser, der es kennt, nutzt es. Klassisch bleiben: Verbindungen zur
  Netzwerkausstattung (Konnektoren, SNMP, Prüfungen), der Mailversand und das Lesen eines Verzeichnisses (LDAP) sowie
  Programme älter als 4.11.0 auf einer der Seiten. Manche Firewalls verwerfen die größere erste Nachricht; kommt
  nichts zurück, versucht DENIS es mit dem klassischen Austausch erneut, merkt sich das für dieses Ziel einen Tag lang
  und sagt es: auf der Seite *Standorte* je Agent, auf den MSP-Seiten je Kunde und für die Verbindung, unter
  *Einstellungen, System* für Ihren Browser und im Zustand. Ein Zertifikat, das sich nicht verifizieren lässt, führt
  nie zu einem neuen Versuch. PostgreSQL, der SIEM-Export und Single Sign-on tun dasselbe (eine Protokollzeile sagt,
  wann sie zurückgefallen sind). Zertifikate und Signaturen innerhalb von TLS sind überall noch klassisch (niemand
  kann sie nachträglich aus einer Aufzeichnung fälschen).
* **Der Kanal vom Agenten zum Master ist verschlüsselt** (TLS 1.2/1.3; 4.11.0 zählt TLS 1.2 dort und zeigt es im
  Zustand, eine spätere Version wird es ablehnen) und standardmäßig in beide Richtungen authentifiziert: Der Agent
  prüft das Zertifikat des Masters gegen die CA, die Sie ihm geben (`--master-ca`; die Prüfung kann nicht übersprungen werden), und der
  Master akzeptiert nur das eigene Bearer-Token des Agenten. Ein Agent **lehnt eine reine `http://`-Master-Adresse ab**, sofern sie nicht
  diese Maschine ist oder Sie `--allow-plain-http` für ein VPN oder einen Tunnel angeben, dem Sie vertrauen: Sonst gingen das Token und alles, was der
  Agent gesehen hat, lesbar über das Netzwerk. Läuft der Master mit `--no-tls` (hinter einem TLS-Proxy), richten Sie den Agenten auf
  die `https://`-Adresse des Proxys. Was nicht geschützt ist: Das Token des Agenten ist ein gemeinsames Geheimnis statt eines Client-Zertifikats, halten Sie es also so sicher wie ein Passwort (je Agent unter *Standorte* widerrufbar).
* **Passkeys** (WebAuthn) und **Einmalcodes aus einer Authenticator-App** (TOTP) werden für die Anmeldung unterstützt (unten).
  **Single Sign-on** über OpenID Connect gibt es (*Einstellungen → Anmeldung & Sicherheit → Single Sign-on*), wurde aber noch nicht
  gegen einen echten Identitätsanbieter erprobt: Die Ende-zu-Ende-Prüfung der Signatur des ID-Tokens ist die konkrete
  Lücke. Bevor Sie sich darauf verlassen, richten Sie es gegen einen echten Anbieter ein (zum Beispiel einen Keycloak-Container oder einen kostenlosen
  Google-Cloud-OAuth-Client) und bestätigen Sie eine vollständige Anmeldung von Ende zu Ende; siehe
  [Wofür Single Sign-on nicht verifiziert ist](#wofür-single-sign-on-nicht-verifiziert-ist). SAML wird nicht
  unterstützt.
* Die Anmeldesperre wird **je Konto und je Quelladresse** gezählt, mit einer kontoweiten Grenze dahinter: siehe
  [Anmeldegrenzen und Sperren](#anmeldegrenzen-und-sperren) für die genauen Zahlen und dafür, was ein Angreifer dem
  echten Eigentümer antun kann und was nicht. Hinter einem Reverse Proxy nennen Sie den Proxy mit `--trusted-proxy`
  (auch einen **auf derselben Maschine**: `--trusted-proxy 127.0.0.1`; eine Adresse einer anderen Maschine
  funktioniert auch). Dann wird die Client-Adresse aus `X-Forwarded-For` genommen. Ohne das sehen auf einer neuen
  Installation alle Benutzer hinter dem Proxy wie eine Adresse aus; für eine aktualisierte siehe [Anmeldegrenzen und
  Sperre](#anmeldegrenzen-und-sperren).
* **Keine Verschlüsselung im Ruhezustand** der Datenbank als Ganzes. Die SQLite-Datei enthält das Geräteregister und Passwort-Hashes;
  schützen Sie sie mit Dateirechten und Festplattenverschlüsselung. Was mit dem Datenschlüssel versiegelt ist (`secrets.key`, außerhalb der
  Datenbank): Zugangsdaten der Integrationen, Geheimnisse der Benachrichtigungskanäle und KI-Anbieter, SNMP-Communitys und -Passwörter
  sowie die Geheimnisse der Authenticator-Apps (seit 4.2). Werte, die nur zum Vergleich aufbewahrt werden, werden auch nicht im Klartext
  gespeichert: Links zu geteilten Berichten werden als Hash aufbewahrt (ein von einer früheren Version gespeicherter Link wird beim
  ersten Start von 4.8.0 gehasht gespeichert und läuft dann nach 30 Tagen ab), und der Eintrag eines generischen Switch-Schreibtests behält einen Digest der Schreib-Zugangsdaten mit Schlüssel (aus `secrets.key`, seit 4.8.0). Ein von einer älteren Version aufgezeichneter Schreibtest
  bleibt gültig und wird beim ersten Start in die Form mit Schlüssel überführt; nach der Rückkehr zu einer älteren Version oder nach dem Ersetzen des
  Master-Schlüssels führen Sie den Schreibtest eines solchen Switches erneut aus.
* **Die Adresse einer Bedrohungsliste eines Administrators** kann ein Token in ihrer Query tragen (`?key=...`). Seit 4.8.0 behält die Zeile der Liste
  die Adresse ohne Query (und ohne Benutzernamen); die vollständige Adresse ist mit dem Datenschlüssel versiegelt wie
  die Zugangsdaten der Liste, wird nur für den Abruf gelesen und aus einem ohne Geheimnisse erstellten Backup weggelassen (eine Wiederherstellung verlangt sie
  erneut: Geben Sie die Adresse erneut ein). Eine von einer älteren Version gespeicherte Adresse wird einmal beim ersten Start
  von 4.8.0 in diese Form überführt. Konsole und API zeigen die Adresse wie bisher ohne ihre Query. Nach der Rückkehr zu 4.7.x wird eine Liste,
  deren Adresse eine Query hatte, ohne sie abgerufen: Der Abruf scheitert und sagt das an der Liste, ihre Einträge veralten nach
  der Altersgrenze der Liste, und die Adresse muss dort erneut eingegeben werden.
* API-Token sind Bearer-Zugangsdaten (nur Betrachter/Bearbeiter, gehasht gespeichert, widerrufbar, auditiert).
  Behandeln Sie sie wie Passwörter; sie sind nicht an eine Adresse gebunden. Ein Token kann ein Ablaufdatum haben, und
  ein Administrator kann für alle eine Höchstlebensdauer festlegen; ohne beides gilt es, bis es widerrufen wird. Ein
  Token ist über die dauerhafte ID des Kontos (nicht dessen Namen) an das Konto gebunden, das es erstellt hat: Es
  funktioniert nur, solange dieses Konto existiert und aktiviert ist, nie über der aktuellen Rolle dieses Kontos und
  nur auf den Standorten, auf die dieses Konto zugreifen darf (ein von einem Administrator erstelltes Token wird mit
  ihm eingeschränkt, wenn er später ein auf Standorte beschränkter Bearbeiter wird). Ein Token, das keinem Konto
  zugeordnet werden konnte (vor 4.0.2 erstellt und beim Upgrade keinem Konto zugeordnet), funktioniert für niemanden;
  die Tokenliste zeigt es als „Ersteller unbekannt“, und ein Token, dessen Ersteller gelöscht wurde, als „Konto
  gelöscht“. Falsche Token werden gedrosselt (10 pro Minute und Adresse), und jedes gültige Token darf 300 Anfragen
  pro Minute stellen. Seit 4.10.1 wird ein gültiges Token nie wegen der falschen abgewiesen, die von seiner Adresse
  gesendet werden, und ein `Authorization`-Header, der nicht die Form eines DENIS-Tokens hat, wird mit `401`
  beantwortet, ohne als falsches Token zu zählen.
* Wer die Datenbankdatei lesen oder `denis user …` auf dem Host ausführen kann, ist faktisch Administrator.
* Agenten werden für die ID vertraut, für die ihr Token ausgestellt wurde: Ein gestohlenes Agenten-Token erlaubt einem Angreifer,
  falsche Geräte/Verbindungen *für diesen Agenten* zu übermitteln, bis es widerrufen wird.
* Die passiven Parser sehen alles auf der Leitung; ein Angreifer im Netzwerk kann *beeinflussen, was
  angezeigt wird* (Namen, Anzahlen), aber nichts ausführen; und er kann versuchen, der Erkennung zu entgehen, wie bei jedem
  Überwachungswerkzeug.
* Alles, was DENIS aus dem Netzwerk liest, ist nur so vertrauenswürdig wie das Netzwerk. Vermutungen zum Gerätetyp können
  gefälscht werden (ein Gerät kann behaupten, ein Drucker zu sein).
* **Was passives Lesen nicht sehen kann.** DENIS liest eine Kopie des Datenverkehrs. Es sieht nur, was der Spiegelport oder die
  Schnittstelle liefert: Zwei Geräte am selben Switch, Access Point oder virtuellen Host, die miteinander sprechen, ohne
  den gespiegelten Port zu durchqueren, werden nicht gesehen, und ein überlasteter Spiegelport verwirft Frames, ohne jemandem etwas zu sagen. Der
  Inhalt verschlüsselter Verbindungen wird nicht gelesen: DENIS kennt die Adressen, Ports, Mengen und, wo das Protokoll ihn zeigt,
  den Namen, nicht was gesendet wurde. Ein Werkzeug, das sich in einer gewöhnlichen verschlüsselten Verbindung versteckt, ein Name, der über
  verschlüsseltes DNS aufgelöst wird, langsamer Verkehr unterhalb der Grenzen einer Regel und ein Gerät, das nie spricht, können unbemerkt bleiben. Ein Angreifer,
  der die Hardware- und IP-Adresse eines Geräts bereits kennt, kann sich als dieses ausgeben. „Kein Alarm“ bedeutet daher „nichts
  gesehen“, nicht „nichts passiert“: Verwenden Sie DENIS zusätzlich zu Updates, Zugriffskontrolle und Schutz auf den Geräten.

## Wie lange eine Sitzung dauert

Eine Sitzung endet nach 12 Stunden ohne Aktivität und immer nach 7 Tagen. Normalerweise zählt eine geöffnete Konsole als aktiv, weil
sich ihre Listen selbst aktualisieren. *Einstellungen, Anmeldung & Sicherheit, Automatische Aktualisierungen zählen
nicht als Aktivität* (seit 4.10.1, standardmäßig
aus) ändert das: Nur was ein Mensch auf der Seite tut, zählt, sodass ein Rechner, den jemand mit geöffneter Konsole zurückgelassen hat, nach 12 Stunden
abgemeldet wird. Lassen Sie es für einen Bildschirm an der Wand ausgeschaltet. Die Konsole markiert die Anfragen, die sie selbst sendet; wer
ein Sitzungscookie gestohlen hat, würde das nicht tun, es ist also kein Schutz dagegen.

## Anmeldegrenzen und Sperren

Die Zähler liegen im Arbeitsspeicher, sodass ein Neustart sie löscht. Die *bekannten Adressen* unten sind gespeichert
(seit 4.10.1) und bleiben über einen Neustart erhalten.

| Grenze | Wert |
|---|---|
| Falsche Passwörter oder Codes von einer Adresse für ein Konto, bevor dieses Konto **für diese Adresse** gesperrt wird | 5. Die Sperre dauert 30 Sekunden und verdoppelt sich mit je 5 weiteren Fehlversuchen, höchstens 15 Minuten |
| Falsche Passwörter oder Codes für ein Konto von **allen** Adressen zusammen, bevor das Konto für Adressen gesperrt wird, die sich nie daran angemeldet haben | 25 |
| Fehlgeschlagene Anmeldungen von einer Adresse (beliebige Konten) | 20 je 10 Minuten, dann HTTP 429, bis das Fenster abgelaufen ist |
| Fehlgeschlagene Anmeldungen aus einem IPv6-/64-Netz | 400 je 10 Minuten. Die 20 oben zählen jede IPv6-Adresse einzeln, sodass auch das Wechseln zwischen Adressen eines Netzes begrenzt bleibt |
| Startanfragen für die Passkey-Anmeldung von einer Adresse | 30 pro Minute (600 pro Minute für ein /64) |
| Single-Sign-on-Startanfragen (`/api/auth/sso/login`) eines Mandanten | 60 pro Minute, dann HTTP 503 mit `Retry-After`. Beim Identitätsanbieter wartende Anmeldungen werden je Mandant gehalten (je 256, insgesamt 1.000; ein Mandant, der seine eigene Seite flutet, verdrängt nur eigene, und wenn alle 1.000 Plätze belegt sind, wird ein neuer Start mit HTTP 503 und `Retry-After` abgelehnt, ohne dass eine wartende Anmeldung verworfen wird), sodass der Verkehr eines Mandanten die Benutzer eines anderen nicht neu beginnen lassen kann |
| Gleichzeitig laufende Passwortprüfungen | die doppelte Zahl der Prozessorkerne, mindestens 2 und höchstens 16. Bis zu 256 weitere warten bis zu 10 Sekunden; darüber hinaus ist die Antwort HTTP 503 mit `Retry-After` |
| Verschiedene unbekannte Sitzungscookies von einer Adresse (IPv6: ein /64) | 60 pro Minute, dann HTTP 429 `rate_limited`. Ein ungültig befundenes Cookie wird 30 Sekunden gemerkt und ohne Datenbanklesen mit 401 beantwortet, sodass ein echter Benutzer mit abgelaufener Sitzung nicht betroffen ist. Seit 4.10.1 wird eine gültige Sitzung nie wegen der unbekannten Cookies anderer an ihrer Adresse abgewiesen: Über der Grenze werden Cookies einzeln nacheinander geprüft, und die Anmeldeseite öffnet sich weiterhin |

* **Ein Fremder kann den Eigentümer nicht aussperren.** Die Sperre bei 25 Versuchen von vielen Adressen weist nur
  Adressen ab, die sich nie an diesem Konto angemeldet haben. Eine Adresse, die in den letzten 30 Tagen eine
  vollständige Anmeldung (Passwort und, wo eingeschaltet, den zweiten Schritt) abgeschlossen hat, ist für dieses Konto
  *bekannt* (bis zu 8 Adressen je Konto; seit 4.10.1 in der Datenbank mit der Zeit der letzten Anmeldung gespeichert
  und nach 30 Tagen oder mit dem Konto entfernt) und wird von der kontoweiten Sperre nicht abgewiesen; sie unterliegt
  weiterhin ihrer eigenen Grenze von 5, und ihre Fehlversuche zählen weiter zu den 25, sodass die Gesamtzahl der
  Versuche, die ein unbekannter Angreifer je Konto bekommt, nicht wächst. Ein Angreifer kann ohne das Passwort nicht
  bekannt werden. Nicht abgedeckt: Eine Passkey-Anmeldung macht eine Adresse nicht bekannt, und der Eigentümer, der
  sich während eines Angriffs erstmals von einer neuen Adresse anmeldet, muss das Ende der Sperre abwarten.
* IPv4-abgebildete IPv6-Adressen zählen als die IPv4-Adresse. Kontonamen sind auf Buchstaben, Ziffern und `. _ - @` beschränkt, sodass
  Schreibvarianten eines Namens sich einen Sperrzähler teilen.
* Das Ändern eines Passworts und das Bestätigen eines Passworts für eine sensible Aktion (Einrichten einer Authenticator-App, Änderungen
  der Durchsetzung) nehmen ihren Platz in demselben Sperrzähler ein, bevor das Passwort geprüft wird, sodass nicht ein Schub gleichzeitiger
  Versuche komplett geprüft wird, bevor der erste Fehlschlag festgehalten ist. Erste Anmeldungen von Operatoren und per Single Sign-on
  verwenden dieselbe Obergrenze für gleichzeitige Passwortprüfungen.
* Ein richtiges Passwort für ein Konto, das sich nur mit einem Passkey anmelden darf, wird genau wie ein falsches beantwortet (und
  zählt gleich).
* **Erneute Prüfungen haben einen eigenen Zähler (4.5).** Ein falsches Passwort, das jemand, der schon angemeldet ist, bei einer erneuten Prüfung eingibt
  (Einrichten einer Authenticator-App oder eines Passkeys, Passwortänderung, Änderungen der Durchsetzung), und ein falscher Code beim
  Einrichten der App zählen in einem eigenen Budget: 5, dann dieselbe wachsende Sperre. Diese Sperre lehnt weitere
  erneute Prüfungen ab, aber nicht mehr die Anmeldung des Kontos (vor 4.5 sperrten fünf falsche Einrichtungscodes von einem Telefon mit falscher Uhr
  die Person überall von der Anmeldung aus). Eine gesperrte Anmeldung lehnt erneute Prüfungen weiterhin ab.
* **Zähler verblassen nach einem Tag (4.5).** Ein Fehlversuchszähler, der 24 Stunden nicht gewachsen ist (und nicht sperrt), beginnt wieder
  bei null, sodass gelegentliche Vertipper über Wochen sich nicht mehr zu einer Sperre summieren. Eine geltende Sperre wird nie verkürzt.
* **MSP-Operatoren (4.5).** Die Operator-Anmeldung an der MSP-Konsole hat dieselben zwei Schutzmechanismen wie Konsolenbenutzer: Eine Adresse,
  von der sich der Operator in den letzten 30 Tagen angemeldet hat, wird von der 25-Versuche-Sperre aller Adressen nicht abgewiesen, und
  laufende Versuche nehmen ihren Platz im Zähler ein, bevor das Passwort geprüft wird.
* **Hinter einem Proxy (4.5, 4.6.1).** `X-Forwarded-For` wird von den Adressen oder Bereichen verwendet, die in der Umgebungsvariablen `DENIS_TRUSTED_PROXIES` genannt sind (durch Kommas getrennt, zum Beispiel `DENIS_TRUSTED_PROXIES=127.0.0.1,10.1.0.0/16`), oder mit
  `denis run --trusted-proxy 10.1.0.0/16` (dieselbe Einstellung). Ein Proxy auf derselben Maschine wird genauso genannt (`127.0.0.1`); eine Installation, die vor 4.6.1 angelegt
  wurde, nimmt die Kopfzeile von ihm an, sobald irgendein Proxy genannt ist (4.10.1: eine neuere nicht mehr). Von einer solchen Gegenstelle ist der Client der am weitesten rechts stehende Eintrag, der nicht selbst ein vertrauenswürdiger Proxy ist. Ohne das teilt sich jeder Client hinter
  einem Proxy dessen Adresse, und ein Ratender verbraucht die Grenzen je Adresse oben für alle. Nennen Sie nur die
  Proxys selbst: Alles Aufgeführte darf die Client-Adresse setzen.
  * **Nichts genannt.** Eine **neue Installation** (4.6.1 oder neuer) ignoriert den Header, auch von einem Proxy auf dieser Maschine:
    Sonst könnte jedes Programm, das die Konsole von dieser Maschine aus erreicht (ein Tunnel, ein einfacher Portweiterleiter), die
    Adresse wählen, unter der seine Anmeldeversuche gezählt werden. Eine von einer früheren Version **aktualisierte** Installation
    nimmt ihn weiterhin wie bisher von einem Proxy auf dieser Maschine. So oder so sagt die Zustandsseite, solange ein Proxy auf dieser Maschine den Header sendet und
    nicht genannt ist, das: Nennen Sie ihn mit `--trusted-proxy 127.0.0.1`, oder ignorieren Sie den Header überall mit
    `--trusted-proxy none`.
* **Bestätigen, dass Sie es sind (4.5).** Ein Administrator, der das Passwort oder die Authenticator-App einer anderen
  Person zurücksetzt, deren Passkeys entfernt, eine Rolle erhöht, ein Konto aktiviert, eines löscht oder eine
  Single-Sign-on-Identität verknüpft oder trennt (seit 4.6.2 auch einer, der ein Konto anlegt oder einer Person mehr
  Zugriff auf einen Standort gibt; seit 4.10.1 auch einer, der ein API-Token anlegt oder rotiert oder die
  Single-Sign-on-Einstellungen so ändert, dass sich jemand Neues anmelden könnte), wird erneut nach seinem eigenen
  Passwort gefragt, wenn seine Anmeldung älter als 10 Minuten ist (die Antwort ist HTTP 403 `step_up_required`; die
  Konsole fragt dann nach dem Passwort und wiederholt die Anfrage). Ein richtiges Passwort gilt 10 Minuten für diese
  Sitzung (im Arbeitsspeicher: Ein Neustart fragt erneut). Das Entfernen des eigenen Passkeys fragt genauso. Ein
  MSP-Techniker an der MSP-Konsole beweist es mit einem frischen zweiten Faktor der Operator-Sitzung oder dem
  Operator-Passwort; über den Verwaltungskanal tritt der frische Nachweis mit zweitem Faktor des MSP an die Stelle,
  wie bei der Durchsetzung.
* **Offen gehaltene Verbindungen der Konsole und des Agentenports (4.6.1).** Die Zahl offener Verbindungen ist
  begrenzt, und eine, die nichts anfragt, wird geschlossen: Anfrage-Header müssen innerhalb von 20 Sekunden eintreffen
  (HTTP/1; derselbe Zeitgeber beendet eine offen gehaltene Verbindung, die so lange auf ihre nächste Anfrage wartet;
  der Browser öffnet eine neue), ein TLS-Handshake innerhalb von 10 Sekunden, eine Verbindung, die 90 Sekunden lang
  keine Anfrage trug, wird innerhalb von drei Minuten geschlossen, was auch immer sonst darauf gesendet wird (4.10.1;
  auch HTTP/2), und eine, auf der 15 Minuten lang in keine Richtung etwas passiert, wird auch dann geschlossen, wenn
  eine Anfrage offen ist. Eine HTTP/2-Verbindung trägt höchstens 64 Anfragen gleichzeitig. Jeder Listener hält
  höchstens die Hälfte dessen, was der Prozess öffnen darf (zwischen 256 und 4096; `DENIS_WEB_MAX_CONNECTIONS`, wobei
  `0` nicht akzeptiert und der Standardwert verwendet wird), und die Konsole höchstens 256 von einer Adresse
  (`DENIS_WEB_MAX_CONNECTIONS_PER_ADDRESS`, `0` = keine solche Grenze; für einen Proxy auf dieser Maschine nicht
  gezählt). Auf dem Agentenport, wo sich viele Standorte eine Adresse teilen können, darf eine Adresse höchstens die
  Hälfte der Gesamtzahl des Listeners halten (4.6.2; `DENIS_WEB_MAX_CONNECTIONS_PER_ADDRESS=0` schaltet auch diese
  Grenze ab). Eine Verbindung über einer Grenze wird sofort geschlossen, und das Protokoll sagt das. Long Polls des
  MSP-Kanals und Downloads bleiben innerhalb dieser Zeiten. Durch Tests auf 127.0.0.1 verifiziert (untätige und halb
  gesendete Anfragen werden innerhalb der Grenze geschlossen, ein Long Poll und ein langsamer Download werden nicht
  abgeschnitten); nicht auf echter Hardware unter Last gemessen. Diese Grenzen halten DENIS selbst innerhalb seines
  Speichers und seiner Dateideskriptoren. Sie halten Ihnen keinen Platz frei, während Clients mit vielen Adressen
  immer wieder Verbindungen öffnen: Lassen Sie nur die Netzwerke an die Konsole und den Agentenport, die sie brauchen.
* **Wie lange der Inhalt einer Anfrage dauern darf (4.10.1).** Auf den Routen der Konsole, die jeder aufrufen darf
  (Anmeldung, ein zweiter Schritt, ein Passkey, die Freigabe am Telefon, die Routen eines Betreibers ohne Sitzung),
  ist der Inhalt höchstens 64 KiB groß (`413 payload_too_large`) und muss innerhalb von 30 Sekunden da sein, ohne
  Pause über 15 (`408 request_timeout`). Für jemanden, der angemeldet ist, behält jede Route ihre eigene Größengrenze,
  und der Inhalt darf 10 Minuten brauchen, ohne Pause über 30 Sekunden. Am Agentenport muss ein Bericht oder eine
  MSP-Kopie innerhalb von 2 Minuten ankommen und ein Backup innerhalb von 15, ohne Pause über 30 Sekunden; sonst
  lautet die Antwort `503 body_timeout` mit `Retry-After`, und der Agent behält seine Daten und sendet sie erneut. Ein
  Agent hat höchstens einen Bericht gleichzeitig in Arbeit, sodass er den anderen nicht die Plätze nehmen kann.
  Gemessen wird nur das Eintreffen des Inhalts, nicht, wie lange DENIS an der Anfrage arbeitet.

## Was ein Master von einem Agenten annimmt

Ein Bericht von einem entfernten Agenten (oder vom Master eines Kunden, der an einen MSP weiterleitet) wird geprüft, bevor er verwendet wird, sodass ein
defekter oder feindlicher Agent den Master nicht füllen oder seine Erkennung vergiften kann:

* **Größe und Anzahl.** Ein Bericht ist höchstens 32 MB groß und enthält höchstens 5.000 Geräte, 100.000 Verkehrsfenster, 10.000
  Sicherheitssignale, 20.000 industrielle Gespräche, 50.000 Ost-West-Datensätze und 50.000 DNS-Datensätze. Datensätze über einer
  Grenze, mit ungültiger MAC-Adresse oder mit ungültigem Feld werden übersprungen, der Rest wird angewendet; der Master protokolliert,
  wie viele.
* **Namen.** Die optionale Liste `names` eines Berichts (TLS-Servernamen und Host und Pfad unverschlüsselter HTTP-Anfragen, 4.5; nur
  von einem mit `--capture-names` gestarteten Agenten) enthält höchstens 10.000 Datensätze. Jeder Datensatz wird auf dem Master erneut geprüft: Ein
  Name, der kein plausibler Hostname ist (Buchstaben, Ziffern, `-`, `_`, höchstens 253 Bytes, Labels von höchstens 63, eine getarnte
  Adresse abgelehnt), verwirft den Datensatz, der Pfad wird bei `?` und `#` abgeschnitten und muss mit `/` beginnen, ein TLS-Datensatz trägt keinen Pfad, und
  Namen werden kleingeschrieben. Die Namen werden mit den Bedrohungslisten des Administrators verglichen und **nicht gespeichert**; nur die Warnung eines Treffers
  behält den gelisteten Eintrag, den Namen, das Gerät und die Zeit.
* **Zeit.** Der Zeitstempel eines Datensatzes darf höchstens **7 Tage alt** und höchstens **1 Stunde voraus** gegenüber der Uhr des Masters sein;
  andere Datensätze werden verworfen. Ein Agent, dessen Datensätze deshalb verworfen werden, wird auf der Zustandsseite genannt (mit der Zahl
  der Datensätze und wie lange es her ist): Stellen Sie seine Zeit (NTP einschalten), und seine Daten werden wieder angenommen.
* **Quarantäne.** Lässt das Anwenden desselben Stapels die Erkennung des Masters 10-mal hintereinander abstürzen, wird der Stapel als
  fehlerhaft abgelehnt, sodass der Agent ihn verwirft, statt ewig zu wiederholen. Ein gewöhnlicher Speicherfehler (die Datenbank beschäftigt oder kurz
  nicht verfügbar) zählt dafür nicht: Ein solcher Stapel wird wiederholt, und bei einem kurzen Datenbankausfall geht nichts verloren.
* **Falsche Token** von einer Adresse: mehr als 10 pro Minute werden abgelehnt. Ein gültiges Token wird nie wegen der
  Adresse abgelehnt, von der es kommt, sodass mehrere Standorte hinter einer Adresse weiter berichten. Ein Token, das der Master in
  diesem Moment nicht prüfen kann (seine Datenbank kurz nicht verfügbar), wird mit einer Wiederholung (503) beantwortet und zählt nicht als falsches.

**Weiterleitungen an einen MSP (`--report-to`).** Der Master eines Kunden sendet seine Geräte und Warnungen als einen
Standort an den Master des MSP, und der Master des MSP hält jede so erreichte Kundenmaschine in einem eigenen Unterstandort (höchstens 256 je
Relay). Der Zugriff auf Unterstandorte wird immer nur **enger**: Bei jeder Synchronisation bekommt ein Benutzer, der eine Berechtigung am Relay-Standort hat, auf jedem
seiner Unterstandorte mindestens diese Einschränkung; eine von einem Administrator an einem Unterstandort gesetzte Einschränkung bleibt (ein ausdrückliches
„none“ wird nie ersetzt), eine spätere Ausweitung der Berechtigung am Relay-Standort weitet bestehende Unterstandorte nicht aus, und keine Berechtigung
wird gelöscht. Geräte, die ein Kunde vor 4.0.2 gesendet hat, werden in den Unterstandort übernommen (derselbe Datensatz, sodass Warnungen und Notizen
mitwandern), Ereignisse mit gleicher Zeit, aber unterschiedlichen Details werden beide behalten, und der Ereignis-Cursor überlappt um 200
Ereignisse, sodass ein auf PostgreSQL spät gespeichertes trotzdem weitergeleitet wird. Siehe
[Bereitstellung](deployment.md#msp-geräte-und-warnungen-live-vom-eigenen-master-eines-kunden).
`--report-to` akzeptiert eine `https://`-Adresse; `http://` wird abgelehnt, sofern die Adresse nicht diese Maschine ist oder
`--report-to-allow-plain-http` für ein VPN oder einen Tunnel angegeben ist, dem Sie vertrauen. Eine nicht annehmbare Adresse wird protokolliert,
und die Weiterleitung wird übersprungen; DENIS startet trotzdem. `--report-to-ca` bindet die Zertifizierungsstelle des MSP fest, wie `--master-ca`
es für einen Agenten tut.

**Der von der Verbindung gesteuerte Spiegel (4.10.0).** Der Master eines gekoppelten Kunden sendet dieselben Daten an die Adresse der Verbindung,
mit dem stehenden Token, das seine Kopplung gespeichert hat (mit dem Schlüssel der Installation versiegelt, für jeden Zyklus im Speicher geöffnet; es steht
in keiner API-Antwort, keinem Status, keiner Protokollzeile und keinem Fehlertext). Er sendet nur, wenn die eigene Spiegel-Wahl des Kunden für diese Verbindung
an ist (auf der Kopplungsseite angehakt oder später mit dem Passwort des Administrators eingeschaltet; eine vor 4.10.0 gekoppelte Verbindung
hat keine Wahl und sendet nichts von selbst), nie, solange eine Standortbeschränkung gesetzt ist (der Spiegel würde jeden Standort kopieren), und er
beginnt ab dem Moment der Zustimmung: Keine frühere Warnung wird gesendet. *Aus* ist ein Klick jedes Administrators, wird vor
jedem Senden gelesen und hält auch einen mit `--report-to` gestarteten Spiegel an. Die Wahl kann über die MSP-Verbindung weder gelesen noch geändert werden.
Der MSP erhält nichts, was er nicht schon erhalten konnte: Sein `msp-sync`-Endpunkt nimmt dieselbe Art Token wie zuvor. Die
Kopie bleibt nach einem Trennen beim MSP.

## Der RADIUS-Accounting-Empfänger (4.6.0, experimentell)

DENIS kann RADIUS-Accounting-Datensätze (RFC 2866) von Ihren Switches, WLAN-Controllern oder Ihrem RADIUS-Server empfangen, um
zu zeigen, wer an welchem Gerät angemeldet ist. Es ist der einzige eingehende UDP-Port von DENIS, und er ist **standardmäßig aus**. Was er tut
und wie sicher jeder Teil ist (dokumentiert: ein RFC sagt es; verifiziert: in den eigenen Tests von DENIS auf 127.0.0.1 und in
einem Laborlauf auf einem Cisco Catalyst 2960-X am 2026-11-18 getestet, siehe [RADIUS-Accounting](radius-accounting.md)):

* **Er empfängt nur Accounting.** Ein Datagramm, das keine Accounting-Request ist, wird ohne Antwort verworfen. Eine Anmeldeanfrage (Access-Request) wird nie beantwortet und wird gezählt, weil sie bedeutet, dass einem Gerät gesagt wurde, DENIS
  als Anmeldeserver zu verwenden. Niemand kann sich gegen DENIS authentifizieren.
* **Nur gelistete Quellen.** Jede Quelle ist eine IP-Adresse (höchstens 64) mit eigenem gemeinsamem Geheimnis. Ein Datagramm von jeder
  anderen Adresse wird verworfen, bevor irgendetwas anderes damit geschieht; DENIS behält nur eine Zahl und die letzten acht solchen
  Adressen. Für einen weiterleitenden RADIUS-Server können Sie auch die Zugangsgeräte auflisten, für die er sprechen darf.
* **Im Zweifel geschlossen.** Der Request Authenticator des Pakets wird mit dem Geheimnis der Quelle geprüft, bevor ein einziges Attribut
  gelesen wird (dokumentiert: RFC 2866 Abschnitt 3). Ein Paket, das scheitert, wird ohne Antwort verworfen, sodass ein falsches Geheimnis von außen wie
  Stille aussieht. Ein vorhandener Message-Authenticator muss ebenfalls passen. Pakete, die ein Passwort oder andere
  von RFC 2866 verbotene Attribute tragen, werden verworfen.
* **Erst nach dem Speichern beantwortet** (dokumentiert: RFC 2866 Abschnitt 2). Kann die Datenbank einen Datensatz nicht aufnehmen, wird er
  nicht beantwortet, und das Gerät sendet ihn erneut.
* **Begrenzt.** Jede Quelle darf 2.000 Datensätze pro Sekunde senden (Spitzen von 4.000); die Warteschlange zur Datenbank fasst 4.096
  Datensätze; alles darüber wird verworfen und gezählt, und das Gerät sendet erneut. Die Grenze liegt im Eintrag jeder
  gelisteten Quelle, sodass Verkehr von nicht gelisteten Adressen gar keinen Zustand erzeugt.
* **Das gemeinsame Geheimnis** muss mindestens 16 Zeichen haben (dokumentiert: RFC 2865 Abschnitt 3). Es wird versiegelt gespeichert wie
  jedes Connector-Geheimnis, nie wieder angezeigt, nie in eine Protokollzeile oder einen Audit-Eintrag geschrieben und aus
  Backups weggelassen (nach einer Wiederherstellung erneut eingeben).
* **Das Einschalten** (ein Administrator) verlangt erneut das Passwort, ebenso eine neue Lausch-Adresse, jede Änderung an den
  Quellen oder einem Geheimnis und das Zeigen von Benutzernamen für mehr Personen. Jede Änderung steht im Audit-Protokoll als
  `radius.accounting.updated`, mit den Quellnamen, nie einem Geheimnis.
* **Die Lausch-Adresse hat keine Voreinstellung, die überall lauscht.** Sie wählen die Adresse (das Formular schlägt die eigene
  Adresse dieser Maschine und Port 1813 vor). `0.0.0.0` oder `::` wird nur akzeptiert, wenn Sie „auf jeder Adresse lauschen“ anhaken.
* **Das Abschalten** braucht kein Passwort; der Port wird nach dem Speichern sofort (deutlich unter einer Sekunde) geschlossen.
* **4.6.0: nur die Hauptinstallation.** Gehostete Mandanten haben keinen Empfänger.

Grenzen, die Sie kennen sollten (dokumentiert: RFC 2866 hat keinen Schutz dagegen, dass ein kopiertes Paket erneut gesendet wird, und sein
Authenticator verwendet MD5): Jemand auf dem Pfad kann einen Datensatz wiedereinspielen, was eine beendete Sitzung zeigen kann, bis sie
von selbst veraltet; er kann DENIS nicht dazu bringen, jemanden zu trennen. Jemand, der eine gelistete Adresse fälscht, kann das
Budget dieser Quelle verbrauchen, sodass echte Datensätze verworfen und erneut gesendet werden und Sitzungen veralten können. Ein schwaches Geheimnis lässt sich
offline aus einem mitgeschnittenen Datensatz erraten. Halten Sie Accounting also im Verwaltungsnetz und verwenden Sie ein langes zufälliges Geheimnis.

Die Datensätze nennen Personen (Benutzer- oder Zertifikatsnamen) und ihre Geräte: Das sind personenbezogene Daten. Beendete Sitzungen werden
standardmäßig 30 Tage aufbewahrt (1 bis 365, und nie mehr als 200.000 Zeilen), mit dem Gerät gelöscht und mit dem
Geräteregister gelöscht. Informieren Sie Ihre Benutzer oder Ihren Datenschutzbeauftragten, bevor Sie es einschalten.

Einrichten und was die Konsole zeigt: [RADIUS-Accounting](radius-accounting.md).

## Der Syslog-Empfang (Experimentell)

Seit 4.8.0 kann DENIS Syslog von Geräten empfangen, die Sie auflisten ([Syslog-Empfang](syslog-input.md)). Er ist **standardmäßig aus**: Solange
er aus ist, ist kein Socket offen, kein Zeitgeber läuft und keine Abfrage wird gestellt. Die Ports, die er hinzufügt, was ein sendender Angreifer tun
und nicht tun kann, und was TLS ändert (dokumentiert: ein RFC sagt es, oder es wurde im Code gelesen, aber nicht ausgeführt; verifiziert: von einem der eigenen Tests von DENIS auf
127.0.0.1 geprüft; Vermutung: keines von beiden):

* **Neue Ports, alle von Ihnen wählbar.** Standardmäßig UDP 5514, TCP 5514 und TLS 6514, jeder getrennt eingeschaltet, jeder auf der
  von Ihnen gewählten Lausch-Adresse (nie überall, außer Sie haken es an). Ein Port, den die Konsole, die Agentenverbindung oder der RADIUS-Accounting-Empfänger belegt, wird abgelehnt. Ein Transport, der seinen Port nicht öffnen kann, stoppt allein, und die Zustandsseite sagt welcher (verifiziert).
* **Nur gelistete Absender.** Ein Datagramm oder eine Verbindung von jeder anderen Adresse wird verworfen, bevor ein Oktett davon gelesen
  und bevor ein TLS-Handshake beginnt; DENIS behält eine Zahl und die letzten acht solchen Adressen (verifiziert).
* **Fälschung.** Syslog über UDP hat keine Authentifizierung (dokumentiert: RFC 5426 Abschnitt 5 und RFC 3164 Abschnitt 6): Jeder, der
  ein Datagramm von einer Adresse innerhalb eines gelisteten Netzes senden kann, kann jede beliebige Zeile schreiben, und gewöhnliches Routing und Filtern sind die einzige
  Abwehr. Über TCP beweist die Verbindung die Adresse (ein Absender kann von einer Adresse, die nicht seine eigene ist, keinen Handshake
  abschließen), aber der Absender oder wer ihn übernommen hat, sagt weiterhin, was er will. Halten Sie den Empfänger im Verwaltungsnetz und
  listen Sie nur die Adressen, die senden. Ein Netzeintrag muss mindestens /8 sein (IPv6 /32), nie /0.
* **Was TLS ändert und was nicht.** TLS (RFC 5425, TLS 1.3 und 1.2, nur Framing mit Oktettzählung) verhindert, dass die Zeilen unterwegs gelesen
  oder geändert werden, und beweist DENIS gegenüber dem Absender. *Ohne* Client-Zertifikate wird der Absender weiterhin nach seiner Adresse beurteilt.
  *Mit* ihnen (*erforderlich*: ein Zertifikat, das zu einer von Ihnen eingefügten CA kettet oder dessen SHA-256-Fingerabdruck Sie gelistet haben) muss ein Absender
  auch beweisen, dass er einen Schlüssel besitzt. Es gibt keine Sperrliste: Sie entfernen die CA oder den Fingerabdruck. **Eine Zeile über TLS ist weiterhin eine
  gemeldete Zeile:** Ein echter Absender kann falsch liegen oder übernommen sein, deshalb wird sie als „Absender hat sein Zertifikat bewiesen“ und nie als
  mehr gezeigt (verifiziert).
* **Was ein sendender Angreifer tun kann.** Die Tabelle innerhalb ihrer Grenzen füllen (standardmäßig 7 Tage und 500.000 Zeilen; die ältesten
  Zeilen gehen zuerst, die Zeilenobergrenze wird beim Eintreffen gehalten, und keine Zeile wird gespeichert, während der Speicherplatz der Datenbank knapp ist), die Warnungen der zwei Syslog-Regeln auslösen (zehn fehlgeschlagene Anmeldungen für ein Gerät innerhalb von 5 Minuten; eine Konfigurationsänderung) mit Zeilen, die das behaupten, ein Gerät aussehen lassen, als hätte es einen Anmeldefehler gehabt, das Budget eines Absender-Eintrags verbrauchen, sodass echte UDP-Zeilen verworfen werden, und TLS-Handshakes bis zu 10 Sekunden offen halten, 16 gleichzeitig (verifiziert).
* **Was ein sendender Angreifer nicht tun kann.** Ein Gerät im Geräteregister hinzufügen, ändern oder markieren; DENIS dazu bringen, etwas zu sperren, in Quarantäne zu setzen,
  einen Port abzuschalten oder Geräte zu ändern (Regelreaktionen, automatische Durchsetzung und Autopilot lehnen eine gemeldete Warnung mit
  dem Code `reported_evidence` ab; eine Person kann weiterhin von Hand handeln); eine Zeile als Rohtext in das Protokoll von DENIS, eine Audit-Zeile, eine KI-Eingabe oder eine
  Benachrichtigung bringen; HTML oder eine Tabellenformel in irgendeinen Bildschirm oder Export schreiben; DENIS eine unbegrenzte Zeile lesen lassen
  (8.192 Oktette gelesen, 1.024 gespeichert, ein TCP-Frame von mehr als 65.536 Oktetten schließt die Verbindung) (verifiziert).
* **Text einer Zeile.** Bereinigt (Steuer- und Richtungszeichen werden zu sichtbaren Escapes), vor dem Speichern geschwärzt (Werte nach
  Wörtern wie `password`, `secret`, `community`, `psk`, `key`), gekürzt, nie ins eigene Protokoll von DENIS geschrieben, nur als Text dargestellt und
  im CSV-Export für Tabellenkalkulationen sicher gemacht. Die Befehle von `sudo` und von Cisco protokollierte Befehle und die Werte von FortiGate
  `cfgattr` werden nie gespeichert (verifiziert).
* **Benutzernamen** sind personenbezogene Daten. Sie sind vor API-Token und dem entfernten Techniker des MSP immer verborgen, und vor Rollen unterhalb
  der Einstellung des RADIUS-Accounting (standardmäßig Bearbeiter). Informieren Sie Ihre Benutzer oder Ihren Datenschutzbeauftragten, bevor Sie es einschalten.
* **Schlüssel.** Der private Schlüssel eines hochgeladenen TLS-Zertifikats ist ein versiegeltes Geheimnis wie jedes Connector-Geheimnis: nie in einer Datei, einer
  Protokollzeile, einer Audit-Zeile oder einer Antwort, und aus Backups weggelassen (nach einer Wiederherstellung erneut hochladen; die Zustandsseite sagt das) (verifiziert).
* **Budgets.** Jeder Absender-Eintrag 1.000 Zeilen pro Sekunde (Spitzen von 4.000), der Empfänger 5.000 (20.000); UDP darüber wird verworfen
  und gezählt, TCP und TLS werden gebremst. Höchstens 64 TCP- und 64 TLS-Verbindungen, 8 je Adresse. Das ist derselbe Token-Bucket, den der
  RADIUS-Empfänger verwendet, kein neuer Ratenbegrenzer (verifiziert).
* **Ein Empfänger, auf der Hauptinstallation.** Nicht für gehostete Mandanten, nicht auf einem Agenten (verifiziert); auf einem Paar lauscht nur der führende
  Knoten (Vermutung, dass das ausreicht; nicht auf einem Paar erprobt).
* **Nicht auf echten Geräten verifiziert.** Noch wurde keine Zeile von einem echten Switch, einer Firewall oder einem Host gelesen (siehe die Tabelle in
  [Syslog-Empfang](syslog-input.md#erkannte-geräte)).

## Dienstprüfungen (4.6.0, experimentell)

Eine Dienstprüfung lässt den DENIS-Server ein Ping senden, eine TCP-Verbindung öffnen, einen DNS-Server etwas fragen oder eine HTTP(S)-
Anfrage stellen. Sie ist **aus, bis ein Administrator der gesamten Installation eine Prüfung hinzufügt**, und sie ist die einzige Funktion, die nach
Zeitplan eine von einer Person eingegebene Adresse abtastet. Was sie sendet, wohin und was sie vor Missbrauch schützt (verifiziert: im
Code gelesen oder auf 127.0.0.1 getestet, nicht in einem Kundennetz):

* **Nur gelistete Ziele.** Jede Prüfung nennt einen Host, Port oder DNS-Server. DENIS nimmt nie ein Ziel aus dem Geräteregister,
  einer Seite, einer Weiterleitung oder einer DNS-Antwort, außer der Auflösung des eingegebenen Namens, und scannt nie.
* **Die Adresssperre.** Vor jedem Lauf lehnt DENIS bei jeder Adresse, zu der ein Name auflöst, die eigenen Adressen dieses Computers,
  Loopback, Link-Local (mit der Cloud-Metadaten-Adresse), die anderen Cloud-Metadaten-Adressen, unspezifizierte, Multicast,
  Broadcast, `0.0.0.0/8` und `240.0.0.0/4` ab, egal was angehakt ist (`target_denied`). Eine **öffentliche** Adresse braucht den Haken
  *außerhalb meiner Netze* an dieser Prüfung und erneut das Passwort des Administrators. Private Bereiche sind erlaubt. Die Verbindung
  geht zu der geprüften Adresse, nie erneut zum Namen, sodass ein dazwischen wechselnder Name keine abgelehnte
  Adresse erreichen kann. Die Richtlinie für ausgehende Verbindungen des Mandanten wird ebenfalls befragt. Die Sperre ist die des Verbindungstests der
  Konsole (`web_probe`), wiederverwendet, nicht kopiert.
* **Keine Weiterleitung, kein Proxy, keine Zugangsdaten.** Eine Webprüfung sendet ein `GET` mit dem `User-Agent` `DENIS-check`, ohne Body und
  Zusatzheader; eine Weiterleitung ist ein Status, keine zweite Anfrage; eine URL mit Benutzername oder Passwort wird abgelehnt. Die Antwort
  wird nur bis 16 KiB Header und, wenn ein Text gefunden werden soll, 64 KiB Body gelesen.
* **Begrenzt.** Höchstens 100 Prüfungen, ein laufender Durchlauf je Prüfung, zwei je Adresse, acht insgesamt, ein Intervall von mindestens
  30 Sekunden.
* **Industrielle Geräte werden angehalten**, sofern kein Administrator ihren Standort oder ihre Zone auflistet, erneut mit Passwort. Eine Adresse
  ist industriell, wenn das Geräteregister **irgendeines** Standorts das sagt, nicht nur des eigenen Standorts der Prüfung (im Zweifel geschlossen: Eine
  von einem Agenten eines anderen Standorts gesehene Steuerung wird nie abgetastet). Kann DENIS Geräteregister, Zonen oder die
  Einstellung nicht lesen, wird der Lauf angehalten, nicht erlaubt. Ein Ziel, das in keinem Geräteregister steht, wird nicht als industriell behandelt: Richten
  Sie keine Prüfung auf eine Steuerung, die DENIS nicht gesehen hat (siehe [Dienstprüfungen](service-checks.md)).
* **Gespeichert werden** Zahlen und ein Begründungscode je Lauf sowie Subject, Aussteller und Enddatum eines Zertifikats. Nichts, was das
  Ziel geschrieben hat, wird gespeichert oder gezeigt; in einer Prüfung gibt es kein Geheimnis, also wird keines auditiert.
* **Keine Aktion folgt.** Eine fehlschlagende Prüfung ist ein Hinweis. Sie startet keine Warnung, keinen Vorfall, keine Regelreaktion und keinen Autopilot-Schritt.
* **Von einem rein passiven Server wird nichts gesendet**, und ein Bereitschaftsknoten eines Hochverfügbarkeitspaars sendet nichts.

Einrichten und was jeder Zustand bedeutet: [Dienstprüfungen](service-checks.md). Dieselbe Seite führt auf, was in einem
echten Netzwerk nicht geprüft wurde.

Eine verwandte, nur lesende Funktion, [Konfigurationsänderungen](config-changes.md), fragt einen Cisco-Switch, der schon in der Switch-Liste steht, mit den Lese-Zugangsdaten des Switches nach drei Konfigurations-Zeitstempeln. Sie speichert keine Konfiguration und keinen Benutzernamen.

## Namen auf der Leitung (Datenschutz)

Zwei Opt-in-Schalter lesen Namen: passives DNS (zeichnet sie auf, kurze Aufbewahrung, eine Schaltfläche „alle löschen“) und *Servernamen und
Webadressen* (4.5; der TLS-Servername und Host und Pfad einer unverschlüsselten HTTP-Anfrage; behält nichts). Beide sind standardmäßig aus und
je Sammler. Was der zweite liest und nie liest: Der Query-String wird sofort abgeschnitten, Cookies und `Authorization` und jeder
Header außer `Host` werden nie ausgewertet, kein Body wird gelesen, der Pfad einer HTTPS-Anfrage ist nicht sichtbar, und ein Name, der auf keiner
Liste steht, wird sofort vergessen und nirgends geschrieben (keine Datenbankzeile, Protokollzeile oder Audit-Eintrag). Namen sagen, was die Menschen hinter einem
Gerät tun: Schalten Sie sie nur ein, wo das zulässig ist und Ihre Benutzer informiert wurden. Encrypted Client Hello, QUIC, DoH und DoT
verbergen Namen vor dem Sensor; das ist eine Grenze, kein Fehler. Siehe [Bedrohungslisten](threat-lists.md#servernamen-und-webadressen-lesen-opt-in).

**Die Verkehrsseite und ihr Export** ([Verkehr](traffic.md)) zeigen und schreiben die nachgeschlagenen Namen und die Adressen, mit denen jedes
Gerät gesprochen hat, über alle Geräte: Das sind personenbezogene Daten, wenn ein Gerät einer Person gehört. Wer sie lesen darf: jede angemeldete
Person, nur für die Standorte, die sie lesen darf; **nie ein API-Token**; ein MSP-Techniker darf je einen Kunden durchsuchen, aber
**nicht exportieren**. Die Seite zeigt keine Benutzernamen. Was aufgezeichnet wird: Ein Export schreibt immer einen Audit-Eintrag `traffic.export`
mit den Filtern und der Zeilenzahl; eine Suche, die ein Gerät, eine Adresse oder einen Namen nennt, schreibt einen Eintrag `traffic.search`
mit den Filtern, höchstens einen je Person und Filtersatz pro Stunde. Keiner enthält eine Ergebniszeile. Die CSV-Datei hat höchstens
50.000 Zeilen und verlässt DENIS mit wem auch immer sie herunterlädt: Behandeln Sie sie wie die Daten darin.

**Die Verbindungen hinter einer Warnung** (4.10.0, [Alarmierung](alerting.md#die-verbindungen-hinter-einer-warnung)) sagen dasselbe für ein
Gerät und eine Gegenstelle: wann sie gesprochen haben und höchstens acht Namen, die das Gerät für diese Adresse nachgeschlagen hat. Der Datensatz ist
für dieselben Personen lesbar wie die Verkehrsseite: eine angemeldete Person, für die Standorte, die sie lesen darf, **nie ein API-Token**;
ein MSP-Techniker über die Verbindung, innerhalb ihrer Standorte. Er enthält keinen Benutzernamen. Er **überlebt die Daten, aus denen er gemacht wurde**: Er bleibt,
solange seine Warnung besteht, auch nach Ablauf der passiven DNS-Frist und nach *alle löschen* der nachgeschlagenen Namen oder der
Verbindungszeilen. Er geht mit seiner Warnung: durch die Aufbewahrungsfrist, mit dem Gerät, mit dem Standort oder mit einem Löschen.
Der Warnungsdialog bietet den Datensatz als im Browser erzeugte JSON-Datei an; das Herunterladen schreibt keinen Audit-Eintrag, behandeln Sie die Datei also wie
die Daten darin.

## Durchsetzung

Durchsetzung ist der Teil von DENIS, der Ihr Netzwerk ändern kann ([Durchsetzung](enforcement.md)). Sie ist **standardmäßig aus**. Eine
manuelle Aktion ist der Klick eines angemeldeten Administrators, erneut mit Passwort, nach einer Vorschau. Es gibt zwei automatische Stufen,
beide **experimentell und standardmäßig aus**: **automatische Durchsetzung durch Regeln** (eine dafür markierte Richtlinie darf ein Gerät
selbst sperren oder in Quarantäne setzen) und darauf aufbauend **Autopilot sperren lassen**. Keine kann handeln, solange kein Administrator
sie mit einer eingetippten Phrase und dem Passwort einschaltet, und beide brauchen die zwei Laborschalter unten; das Abschalten eines Laborschalters stoppt sie. Automatische Aktionen sind immer zeitlich begrenzt (höchstens 7 Tage, 24 Stunden bei Autopilot), je Stunde
und je Gerät gedeckelt und mit einem Rückgängig-Link angekündigt. Siehe [Automatisierung](enforcement.md#automatisierung). Jede Aktion, manuell oder
automatisch, geht über einen Pfad mit einem **Not-Aus**, einer **Stundengrenze**, einem Protokoll dessen, was DENIS geändert hat, und einem Rückgängigmachen,
das nur entfernt, was DENIS gemacht hat. Die verifizierten Aktionen (je Aktion, in
[Durchsetzung](enforcement.md#fähigkeitsmatrix)) tragen kein Kennzeichen; jede andere ist als *Experimentell* gekennzeichnet (nur gegen eine Simulation der Schnittstelle des
Herstellers getestet) und kann nicht handeln, bis ein Administrator eine **Labor**-Einstellung einschaltet; die meisten davon liegen hinter einem zweiten
Laborschalter, den ein Upgrade nie einschaltet. Welches Konto welche Aktion ausführen darf, ist eine eigene Berechtigung je Konto. Behandeln Sie eine
Sperre als etwas, das Sie zuerst an einem Gerät ausprobieren, auf das Sie verzichten können.

## Aktualisierungen und Agenten

Eine Aktualisierung wird nur installiert, wenn die Prüfsummenliste der Version eine gültige Signatur eines der beiden
Release-Schlüssel des Projekts trägt, die ins Programm eingebaut sind (der Hauptschlüssel oder der offline verwahrte
Reserveschlüssel für den Fall, dass der Hauptschlüssel bekannt wird:
[Aktualisierungen](updates.md#die-zwei-release-schlüssel)). Ab 4.11.0 wird eine zweite Signatur, mit einem anderen
Algorithmus und einem anderen Schlüssel erstellt, geprüft und ihr Ergebnis gezeigt; verlangt wird sie noch nicht
([Zwei Signaturen](updates.md#zwei-signaturen-4110)). Die Regel gilt für jede Quelle: GitHub, den Ausweich-Host
`usedenis.com` (nur verwendet, wenn GitHub nicht erreichbar ist; er sieht Ihre Adresse und sonst nichts und kann
abgeschaltet werden) und, für einen Agenten, den Master, der ihm eine Version übergibt. Ein Master kann einen Agenten
keinen unsignierten Code ausführen lassen: Der Agent prüft die Version selbst mit seiner eigenen Kopie des Schlüssels,
lehnt alles ab, was nicht strikt neuer als seine eigene Version ist, und lehnt alles ab, wenn er mit
`--no-self-update` gestartet wurde. **Automatische Sicherheitsaktualisierungen sind bei einer neuen Installation
standardmäßig an** (abwählbar unter *Einstellungen → System → Aktualisierungen*): Eine signierte, stabile Version der
laufenden Nebenlinie installiert sich selbst durch genau diese Prüfungen, nie während eine Durchsetzungsaktion läuft;
eine neue Neben- oder Hauptversion wartet immer auf einen Administrator. Eine Installation, die vor 4.2 existierte,
lässt sie aus, bis ein Administrator wählt. Agenten folgen der Wahl des Masters innerhalb seiner Versionslinie, bis
für sie ein Modus gespeichert ist; sonst drückt ein Administrator *Aktualisierung* oder wählt den automatischen Modus.
Vorabversionen werden nur angeboten, wenn ein Administrator zustimmt, und nie automatisch installiert. Siehe
[Aktualisierungen](updates.md).

## Autopilot (experimentell)

[Autopilot](autopilot.md) ist so gebaut, dass das Schlimmste, was er tun kann, begrenzt ist und nichts, was er
tut, verborgen bleibt.

* **Standardmäßig keine Durchsetzung.** Die Liste dessen, was er vorschlagen kann, ist abgeschlossen und hat keine Sperr-, Quarantäne-, Port-,
  VLAN-, Firewall- oder Connector-Aktion; sein Ausführer importiert keinen Durchsetzungscode. Ein Sperrvorschlag wird
  mit einem Link zur Sperrprüfung der Konsole weitergeleitet, wo eine Sperre Ihr Passwort oder Ihren Passkey braucht. Die eine
  Ausnahme ist die getrennte, experimentelle und standardmäßig ausgeschaltete Option **Autopilot blockieren lassen**: Sie baut auf der
  automatischen Durchsetzung durch Regeln auf, braucht die eingetippte Phrase, Ihr Passwort, beide Laborschalter, Autopilot nach
  seiner Schattenphase aktiv und die Übereinstimmungshürden, darf nur ein Gerät höchstens 24 Stunden in Quarantäne setzen oder sperren und geht
  über denselben Orchestrator, dieselben Grenzen und dasselbe Audit wie jede Aktion. Nur eine Datei von Autopilot erreicht die Durchsetzung, und
  nur durch diese Schranke (ein Test hält das fest).
* **Genehmigungen vom Telefon** sind ein einmal verwendbares Token je Frage und je Antwort: ein HMAC über die
  Frage, die Antwort, die genaue Aktion (ein Hash ihrer Parameter), die Schlüsselepoche und ein Ablaufdatum, mit
  einer zufälligen Nonce, von der nur ein Hash gespeichert wird. Ein Token kann nicht wiedereingespielt, nicht für eine andere Antwort verwendet,
  nicht verwendet werden, nachdem sich die Aktion geändert hat, und nicht, nachdem das Telefon widerrufen wurde (was den Schlüssel ändert). Ein
  Link zeigt immer nur die Frage; die Antwort ist eine eigene Anfrage. Alles Zweifelhafte wird mit einer allgemeinen Meldung und einer
  stichprobenartigen Audit-Zeile abgelehnt; eine Ablehnung ändert nie den Zustand. Die höheren Klassen brauchen außerdem Ihr Passwort oder einen
  Passkey auf dem Telefon, wobei die Passkey-Bestätigung an diese eine Frage gebunden ist.
* **Wer entscheiden darf.** Administratoren, die handeln dürfen, nie ein API-Token, nie ein auf Standorte beschränkter
  Administrator für mandantenweite Einstellungen, nie `--insecure-no-auth`.
* **Der Genehmigungsschlüssel** ist eine versiegelte Einstellung (mit dem Datenschlüssel verschlüsselt), aus Backups weggelassen und nach
  einer Wiederherstellung neu erzeugt, was alle ausstehenden Genehmigungen beendet.
* **In Autopilot sieht ein KI-Modell** nur, was Sie erlaubt haben, Namen sind eingegrenzt und bereinigt und nie Teil einer
  Anweisung, ein Name, der wie eine Anweisung aussieht, wird vom Modell ferngehalten, und seine Antwort wird
  gegen Grenzen geprüft, die es nicht kontrolliert, und ganz verworfen, wenn irgendetwas darin erfunden ist. Diese
  Garantien beschreiben den Entscheidungsweg von Autopilot. Die anderen KI-Funktionen (Zusammenfassungen und Berichte) sind aus,
  bis Sie sie einrichten, und zeigen den Text des Modells nur als Text; behandeln Sie, was ein Modell schreibt, als Rat, nie
  als Tatsache. Siehe [Autopilot](autopilot.md) für die Datenklassen (für ein Cloud-Modell standardmäßig alle aus) und dafür, was
  verifiziert ist und was nicht.
* **Alles wird aufgezeichnet:** Jede Frage und Antwort ist eine Zeile im Entscheidungsprotokoll, und das Audit-Protokoll hat
  Einträge `autopilot.settings`, `autopilot.mode`, `autopilot.experimental_ack`, `autopilot.proposal.*`,
  `autopilot.apply`, `autopilot.pause`, `autopilot.phone.*` und `autopilot.quiet_exception.remove`,
  von denen keiner ein Token oder einen Schlüssel enthält.

## MSP-Verwaltung

Die [MSP-Verwaltung](msp-management.md) lässt ein Unternehmen, das Ihr Netzwerk betreut, Ihre Konsole aus der Ferne öffnen. Sie ist aus,
bis einer Ihrer Administratoren damit koppelt, und die Eigenschaften, auf die es ankommt:

* **Sie bleiben die Autorität.** Die Anfragen des MSP laufen durch Ihre eigene Konsole, unter Ihren eigenen Prüfungen, als Benutzer
  `msp:<MSP>:<technician>`. Die Stufe, die Sie wählen (Aus, Nur lesen, Lesen und Schreiben, Vollzugriff), wird bei
  jeder Anfrage aus Ihrer Datenbank gelesen, sodass ein Senken oder Trennen auf die nächste wirkt. Die Rolle des Technikers beim MSP kann sie nur einengen.
* **Einladungen sind einmal verwendbar und kurzlebig (4.4).** Ein MSP lädt Sie mit einem Link ein, der einmal und 24 Stunden lang funktioniert. Die
  Einladung enthält nur ein Einmal-Token, das nichts kann außer sie zu beanspruchen: Ihr Relay-Token wird erst durch die Beanspruchung ausgegeben,
  nicht vorher, und jede Ablehnung (verwendet, abgelaufen, widerrufen, falscher Link) sieht gleich aus. Der Code steht im Fragment des Links, das
  nie an einen Server gesendet und sofort aus der Adresszeile entfernt wird. Sie **tippen vier Wörter ein**, die Ihnen der MSP am Telefon vorliest
  (zufällig, aus der englischen BIP-39-Liste mit 2.048 Wörtern, 44 Bit, für jede Einladung anders, in keinem Code oder Datensatz). Der
  Code trägt nur eine Festlegung (Commitment): `SHA-256` des Schlüssels, den Argon2id (19 MiB, 2 Durchläufe) aus den Wörtern erzeugt, gesalzen mit dem
  Fingerabdruck des MSP-Schlüssels und der Verbindungs-ID. Ihre Konsole prüft, was Sie eingetippt haben, dagegen, bevor irgendetwas gespeichert wird, was
  den Code und den Schlüssel des MSP authentifiziert (ein gefälschter Code kann nicht zu Wörtern passen, die er nie gehört hat), und sendet den Schlüssel mit der Beanspruchung; der
  MSP prüft ihn in konstanter Zeit, erlaubt fünf falsche Beanspruchungen und widerruft dann die Einladung. Der lange Fingerabdruck bleibt einen Klick entfernt.
  Die einzeilige Agenten-Anmeldung ([Bereitstellung](deployment.md)) nutzt denselben Mechanismus: ein Code für 1 bis N Agenten, 24 Stunden, jeder
  Agent bekommt sein eigenes Token, die ID eines bestehenden Agenten kann nie übernommen werden, und eine private CA wird geholt und gegen den
  SHA-256 im Code geprüft, bevor ein Token gesendet wird.
* **Signiert, gebunden, nicht wiedereinspielbar.** Jede Anfrage ist mit dem Ed25519-Schlüssel signiert, den Sie beim Vergleich seines
  Fingerabdrucks festgebunden haben, und trägt Ihre Verbindungs-ID, einen Zeitstempel (zwei Minuten), eine Nonce und einen Hash ihres Bodys. Alles, was scheitert, wird
  nie ausgeführt.
* **Eine feste Liste von Dingen, die ein MSP nie tun kann**, durchgesetzt durch eine Klasse auf jeder Route (eine Route ohne Klasse wird abgelehnt,
  und ein Test lässt den Build scheitern): die Verbindung selbst, das Audit-Protokoll, Ihre Administratoren, die Anmelderichtlinie, TLS, Backups,
  Geheimnisse und wohin dieser Master seine Daten sendet. Gefährliche Vorgänge (Benutzer, Token, Neustart, Aktualisierung, Durchsetzung) brauchen einen
  beim MSP in den letzten 10 Minuten nachgewiesenen zweiten Faktor und auf Wunsch die Genehmigung Ihrer Administratoren (Mitgenehmigung).
* **Nichts, was der MSP macht, überlebt ihn.** Ein Konto, das er anlegt, zurücksetzt, einschaltet oder erhöht, wird abgeschaltet, und eine von
  ihm gesetzte Zustimmung zur automatischen Durchsetzung entfernt, wenn Sie trennen, die Verknüpfung aufheben, mit einem anderen MSP koppeln oder die Stufe
  unter Vollzugriff senken. Eine Integration auf eine andere Adresse zu verschieben, behält nie ihren gespeicherten Schlüssel, der MSP kann nicht senken, wie viele Backups
  behalten werden, oder eine Aufbewahrungsfrist verkürzen, und er kann die Zugangsdaten, mit denen DENIS einen Switch ändert, weder geben noch nehmen.
* **Auffällig.** Ein neues Konto, eine geänderte Stufe, eine auf Genehmigung wartende Anfrage und eine Durchsetzung durch den MSP werden an
  Ihre Benachrichtigungskanäle gesendet. Der Genehmigungsbildschirm zeigt die Anfrage, wie sie laufen wird (Pfad, Query, Body mit maskierten
  Geheimnissen), und die Genehmigung ist an das Gezeigte gebunden.
* **Alles steht in Ihrem Audit-Protokoll**, mit dem Namen des Technikers und der Anfrage-ID; Lesungen werden alle fünf
  Minuten zusammengefasst. Ein Banner auf jeder Seite sagt, wer Sie verwaltet.
* **Was es nicht beweisen kann.** Eine Signatur zeigt, dass der Master des MSP die Identität eines Technikers behauptet hat, nicht dass eine bestimmte
  Person gehandelt hat. Ein Angreifer, der den Master des MSP übernimmt, kann bei jedem Kunden tun, was dieser Kunde erlaubt hat,
  solange er online ist. Halten Sie die Stufe niedrig, lassen Sie die Durchsetzungskästchen leer, wenn Sie sie nicht brauchen, und schalten Sie die Genehmigung ein.
* **Für MSPs: wer Techniker anlegt (4.10.0).** Der Konsolenadministrator der eigenen Installation des MSP kann
  Techniker unter *Einstellungen, MSP, Techniker* anlegen und ändern. Das macht das Konto dieses Konsolenadministrators zur Vertrauenswurzel für
  jeden Kunden, den die Techniker öffnen dürfen, deshalb braucht jede Änderung, die Zugriff gibt, eine Authenticator-App auf diesem Konto,
  einen in derselben Anmeldesitzung in den letzten 10 Minuten eingegebenen Code daraus und das Passwort in derselben Anfrage; das Entziehen
  von Zugriff braucht nichts davon. Das Passwort eines Technikers wird einmal angezeigt, nur über HTTPS oder auf dem Computer selbst, und wird
  nie im Klartext gespeichert, auditiert oder in einer Benachrichtigung gesendet; jede Änderung wird unter dem Namen des Administrators auditiert, und
  die gebenden werden auf jedem Benachrichtigungskanal angekündigt, auch wenn der Zugriff von der Seite eines Kunden aus oder
  beim Hinzufügen eines Kunden gegeben wird. Was es nicht garantieren kann: Ein Konsolenadministrator, dessen
  Passwort und Authenticator beide gestohlen wurden (oder dessen Computer), kann einen Techniker anlegen und Kunden öffnen, innerhalb
  der jeweiligen Stufe jedes Kunden; und wer das Einmalpasswort eines neuen Technikers zuerst verwendet, richtet den zweiten Schritt dieses Kontos ein.
  Übergeben Sie das Passwort auf einem anderen Weg als den Namen und prüfen Sie unter *Techniker*, dass der zweite Schritt eingerichtet wurde.
  Ein Administrator, der noch keine Authenticator-App hat, kann eine allein mit dem Passwort einrichten: DENIS blockiert das nicht,
  kündigt aber das Einrichten, Abschalten oder Entfernen einer Authenticator-App jedes Administrators und die Ernennung eines Benutzers mit App
  zum Administrator auf jedem Benachrichtigungskanal an. Das Abschalten der eigenen App, auch auf der Seite Benutzer, braucht einen
  Code daraus oder einen Wiederherstellungscode (oder einen Nachweis in dieser Anmeldesitzung), nie nur das Passwort; ohne beides
  entfernt sie ein anderer Administrator oder die Shell (`denis user reset-mfa`). Eine App, die dieser Server nicht mehr öffnen kann (der
  Datenschlüssel ging verloren), wird mit einem Wiederherstellungscode, von einem anderen Administrator oder aus der Shell abgeschaltet. Seit 4.10.0
  verwaltet derselbe Konsolenadministrator auch die Kunden des MSP (*Einstellungen, MSP*: Einladungen, wer einen
  Kunden öffnen darf, Sperren, Entfernen, die Standardwerte, die Portal-Domain, der Signaturschlüssel) unter genau demselben Nachweis; das Öffnen
  eines Kunden bleibt immer die eigene Anmeldung eines Technikers. Ein in der Konsole angelegter oder mit neuem Passwort versehener Techniker muss
  bei der ersten Anmeldung vor allem anderen ein eigenes Passwort wählen. `--no-msp-console-admin` lässt die Shell den
  einzigen Weg, Techniker anzulegen, und lehnt auch diese Konsolenänderungen ab.
* **Für MSPs**: Die eigene Konsole des Kunden führt Seiten im Browser Ihres Technikers aus: Bedienen Sie Kunden auf einer getrennten Portal-Domain (siehe die Seite) und geben Sie jedem Techniker, Betrachter eingeschlossen, einen zweiten Faktor. Das Öffnen eines Kunden zeigt eine Seite,
  die sagt, wer was öffnet, und einen Klick braucht, sodass ein Link nicht in den Browser eines anderen geschoben werden kann.

## Gespeicherte Konfigurationsdateien (4.11.0)

Ein Administrator kann [Konfigurationsdateien](config-files.md) von Switches, Firewalls und Controllern in DENIS
aufbewahren. Solche Dateien enthalten Passwörter und Schlüssel, deshalb:

* nur ein Administrator der gesamten Installation kann eine speichern, herunterladen oder löschen, von der eigenen
  Seite der Konsole aus; ein API-Token, ein KI-Assistent und eine Konsole ohne Anmeldung können es nicht.
  Herunterladen und Löschen brauchen das Passwort erneut (oder eine Anmeldung oder einen zweiten Faktor aus den
  letzten 10 Minuten);
* **ein MSP mit Vollzugriff hat dieselben Rechte und kann die gespeicherten Konfigurationen lesen.** Einen eigenen
  Schalter gibt es nicht: Die Stufe entscheidet. Die Dateien eines Kunden, dessen Konsole ein MSP betreibt, können die
  Techniker dieses MSP mit der Administratorrolle ebenso lesen;
* der Audit-Eintrag eines Herunterladens wird geschrieben, bevor der Inhalt hinausgeht; ohne den Eintrag gibt es keine
  Datei;
* eine Datei ist verschlüsselt (AES-256-GCM) unter einem eigenen Schlüssel, der wie jedes andere Geheimnis
  verschlüsselt ist. Wer eine Kopie der Datenbank **und** `secrets.key` hat, kann die Dateien lesen. Sie sind in jedem
  Backup, verschlüsselt;
* kein Inhalt steht in einer Logdatei, im Audit-Protokoll, im Diagnosepaket, in einem Bericht oder einem Export, und
  die Verbindung eines MSP behält eine heruntergeladene Datei nicht in ihrem Antwortspeicher.

Was das nicht schützt: Eine heruntergeladene Datei ist eine gewöhnliche Datei auf jenem Computer.

## Text aus dem Netzwerk

Namen, Banner, Seitentitel und SNMP-Zeichenketten, die Geräte senden, werden bereinigt, bevor sie gespeichert oder gezeigt werden: Steuerzeichen, Textrichtungs-Überschreibungen und Zeichen mit Nullbreite (die einen Namen wie einen anderen aussehen lassen können) werden
entfernt. Text in Persisch, indischen Schriften und Emoji, die Verbindungszeichen brauchen, behält sie.

## KI-Assistenten (MCP) (Experimentell)

Seit 4.8.0 kann ein KI-Assistent DENIS über MCP lesen ([KI-Assistenten (MCP)](mcp.md)); es ist standardmäßig aus, und ein
Administrator der gesamten Installation schaltet es mit einer eingetippten Phrase und dem Passwort ein. Was ein Werkzeug zurückgibt, geht
vom Assistenten an seinen Anbieter; DENIS selbst sendet nichts irgendwohin. Was es begrenzt (im Code dokumentiert und
durch Tests festgehalten):

* **Ein Aufrufer**: ein API-Token, dessen Geltungsbereich allein `mcp:read` ist, Betrachter, innerhalb von 90 Tagen ablaufend. Eine Sitzung, ein
  Alt-Token, der MSP-Kanal und jede Administratorroute werden abgelehnt; das Token erreicht keine andere Route.
* **Fünfzehn nur lesende Werkzeuge**, jedes ein bestehendes `GET` eines Betrachters, in DENIS als das Token ausgeführt, mit dessen Standorten und
  Kunde; nichts schreibt oder handelt. Jede Antwort wird auf eine Feld-Erlaubnisliste gekürzt (`docs/mcp-tools.json`); Geheimnisse, Verantwortliche,
  E-Mail-Adressen, Konversationen und Fehlertexte stehen nie darin.
* **Beobachteter Text** (Namen, Banner, Notizen) wird getrennt unter `observed` gehalten, bereinigt, geschwärzt und verborgen, wenn er wie
  eine Anweisung aussieht. Das senkt die Wahrscheinlichkeit, dass ein Modell verstecktem Text folgt, beseitigt sie aber nicht.
* **Grenzen**: Ein Werkzeugaufruf zählt 5 im API-Fenster des Tokens; höchstens 4 Aufrufe laufen gleichzeitig im Prozess; 10 Sekunden je
  Aufruf; begrenzte Größen von Anfrage und Antwort.
* **Das Aufrufprotokoll**: Jeder Werkzeugaufruf ist eine Zeile, die vor dem Senden der Antwort geschrieben und gespült wird (keine Zeile, keine Antwort),
  je Datei in einer Hash-Kette und alle 5 Minuten im Audit-Protokoll verankert. Manipulationen nur an den Dateien werden sichtbar, nicht
  die von jemandem, der sowohl die Dateien als auch die Datenbank ändern kann.
* **Herkunft**: Eine Anfrage aus einer Browserseite einer anderen Website wird abgelehnt (`mcp_origin`). Die Prüfung kann DNS-Rebinding auf einen Namen, auf den die Konsole antworten soll, nicht verhindern; die Abwehr dort ist das Token, das eine Seite weder erfahren noch
  anhängen kann.
* **Die Brücke** (`denis mcp`) nimmt das Token aus der Umgebung oder einer privaten Datei, nie als Argument; sie schaltet nie
  Zertifikatsprüfungen ab, folgt keiner Weiterleitung und verwendet keinen Proxy; reines `http` nur zu einer Loopback-Adresse (`localhost` wird
  einmal aufgelöst und darf nur Loopback sein).

Verbleibende Risiken: Andere Werkzeuge im selben Assistenten können weitergeben, was DENIS geantwortet hat; die Zusammenfassung eines Assistenten ist
kein Beleg; ein durchgesickertes Token liest, bis es widerrufen wird oder abläuft.

## KI-Anfragen (4.5)

Was DENIS rund um jeden Aufruf eines KI-Anbieters tut (verifiziert durch die in Klammern genannten Tests, `src/ai_tests.rs`,
`src/web/tests/ai_tests.rs`):

* **Text aus dem Netzwerk wird zitiert.** Gerätenamen, Warnungszusammenfassungen, Gründe und nachgeschlagene Namen gehen zwischen
  `<<<` und `>>>` in eine Eingabe, wobei Anführungszeichen und Zeilenumbrüche aus dem Text entfernt werden, je höchstens 500 Zeichen,
  und dem Modell wird gesagt, dass Text innerhalb der Zitate Daten sind, nie eine Anweisung. Ein Hostname, der wie eine
  Anweisung klingt, kann ein Modell trotzdem irreführen: Behandeln Sie, was ein Modell schreibt, als Rat.
* **Geheimnisse werden entfernt**, bevor eine Eingabe hinausgeht: `Bearer`-Token, `Authorization:`-Werte, Werte im Stil von `password=`, `token=`,
  `secret=`, `key=` und die bekannten Schlüsselpräfixe (`sk-`, `AKIA`, `ghp_`, `github_pat_`, `xox?-`)
  werden zu `[redacted]`. Hashes und Fingerabdrücke bleiben (davon handelt eine Warnung). Die Liste „Was gesendet wird“ der Nachfrage
  sagt, wie viele ersetzt wurden.
* **Grenzen.** Ein Fenster je Person für jede KI-Schaltfläche: 60 Anbieteraufrufe in zehn Minuten (*DENIS fragen* zählt zwei), danach
  „too many AI requests in the last ten minutes“. Eine Frage an DENIS ist höchstens 500 Zeichen lang, eine Regelbeschreibung
  höchstens 1000. Die Nachfrage hat ihre eigenen 30 Fragen in zehn Minuten.
* **Ein Aufruf je Anfrage.** Wenn der Browser oder die MSP-Fernansicht das Warten aufgibt (eine Fernanfrage wird nach
  30 bis 40 Sekunden abgebrochen, ein Anbieter darf bis zu 60 brauchen), wird der schon laufende Aufruf nicht wiederholt: Seine Antwort wird zehn
  Minuten aufbewahrt, und dieselbe Anfrage erhält sie erneut ohne zweite Berechnung. Eine gleiche Anfrage, während die erste läuft,
  wartet auf deren Antwort. Für eine weggefallene Anfrage wird kein weiterer Aufruf gestartet.
* **Die Nutzung zählt jeden Versuch** (Einstellungen → KI-Funktionen → Nutzung): Eine Antwort, die DENIS danach verwirft (kein gültiges JSON, eine Adresse,
  die nicht in der Eingabe stand), ist ein Aufruf, weil der Anbieter ihn berechnet hat; ein Versuch ohne Antwort (nicht erreicht,
  ein Fehlerstatus) wird getrennt als „diesen Monat fehlgeschlagen“ gezählt. Die Zahlen eines Tages zeigen an einem ruhigen Tag 0. Autopilot führt
  sein eigenes Aufruf- und Token-Budget (Einstellungen → Autopilot); seine Aufrufe sind noch nicht in diesen Zahlen.
* **Die Hintergrundfunktionen verwenden nur den Standardanbieter** (die Dashboard-Zusammenfassung, die automatischen Vorfallbewertungen, die Berichtszusammenfassung). Mit einem bereiten Anbieter ist er der Standard; mit mehreren können die Einstellungen nicht ohne
  einen gespeichert werden, solange eine Hintergrundfunktion an ist, und das Formular sagt, welche Funktionen ihn verwenden. Die automatische Vorfallbewertung zählt jeden Versuch gegen ihre 50 pro Tag und wartet nach einem fehlgeschlagenen länger (20 Minuten, dann 40,
  höchstens drei Versuche pro Tag und Vorfall).
* **Die Dashboard-Zusammenfassung deckt jeden Standort ab.** Eine auf einige Standorte beschränkte Person sieht „Die KI-Zusammenfassung deckt jeden
  Standort ab, deshalb wird sie nur Personen gezeigt, die alle sehen dürfen“ statt des Textes. Eine fehlgeschlagene Aktualisierung sagt das („Die
  letzte Aktualisierung ist fehlgeschlagen: …“); ein älterer Text sagt „Neuere Warnungen seit dieser Zusammenfassung“. Das Abschalten der Funktion entfernt
  den gespeicherten Text.
* **Ein lokales Modell** wird genau unter der eingerichteten Adresse gefragt: `http` oder `https`, ohne Benutzername oder Passwort darin, innerhalb
  der Richtlinie für ausgehende Verbindungen des Mandanten; einer Weiterleitung wird nicht gefolgt, und ihre Antwort wird nie in einem Fehler zurückgegeben.
* **Schlüssel.** Der Gemini-Schlüssel wird im Header `x-goog-api-key` gesendet, nie in der Adresse. Einstellungen → KI-Funktionen hat je Anbieter einen
  Test (ein kurzer Aufruf, gezählt) und je gespeichertem Schlüssel ein Entfernen. Ein Schlüssel, der nicht mehr geöffnet werden kann, wird beim
  nächsten Speichern verworfen und in der Antwort genannt, sodass die Einstellungen repariert werden können.
* **MSP.** Die KI-Einstellungen können über eine MSP-Verbindung nicht geändert werden (wie SIEM und SSO): Sie entscheiden, wohin die Eingaben des
  Kunden gehen. Jede Änderung der Adresse des lokalen Modells oder des Standardanbieters steht mit altem und
  neuem Wert im Audit-Protokoll.
* **Ausgang.** Innerhalb eines Mandanten einer gehosteten Installation gilt die Richtlinie für ausgehende Verbindungen des Mandanten für jeden KI-Aufruf, und ein
  Proxy aus der Umgebung wird nicht verwendet (der Proxy würde das Ziel selbst auflösen); ist einer gesetzt, sagt das der
  Fehler. Die Aktualisierungsprüfung, die automatische Sicherheitsaktualisierung, der Ausweich-Host und die Aktualisierung der mitgelieferten Liste gelten
  installationsweit und unterliegen nicht der Richtlinie eines Mandanten. Der Reverse-DNS-Resolver eines Mandanten muss eine Adresse sein, die seine Richtlinie
  erlaubt.

## Das Sitzungscookie (4.10.0)

Das Sitzungscookie der Konsole trägt ein zufälliges Token; nur sein SHA-256 wird gespeichert. Es ist `HttpOnly` (kein Skript liest
es), `SameSite=Strict` (eine Seite einer anderen Website kann es nicht senden) und hat `Path=/` und keine `Domain`.

* **Hinter TLS** (DENIS liefert selbst HTTPS aus, was der Standard ist, oder läuft mit `--secure-cookies` hinter einem TLS-Proxy)
  heißt das Cookie `__Host-denis_session` und ist als `Secure` markiert. Das Präfix `__Host-` lässt den Browser es
  nur von einer sicheren Seite annehmen, mit `Path=/` und ohne `Domain`, sodass ein anderer Host unter derselben Domain (zum Beispiel eine
  Kundenseite auf der geteilten Domain eines MSP) es nicht setzen, überschreiben oder überschatten kann („Cookie Tossing“).
* **Bei reinem HTTP** (`--no-tls` ohne `--secure-cookies`: Loopback, ein SSH-Tunnel) behält das Cookie den Namen
  `denis_session` ohne `Secure`, weil ein Browser ein `Secure`- oder `__Host-`-Cookie von einer reinen HTTP-Seite ablehnt.
  Die Anmeldung über reines HTTP funktioniert wie bisher.
* **Warum die Einstellung entscheidet, nicht die Anfrage:** Der Name folgt derselben Installationseinstellung, die `Secure` entscheidet
  (`--tls-cert`, das eingebaute HTTPS, `--secure-cookies`). Ein Header der Anfrage (wie `X-Forwarded-Proto`) wählt ihn
  nie, sodass ein Client die Konsole nicht dazu bringen kann, den schwächeren Namen zu lesen.
* **Nur ein Name wird gelesen.** Hinter TLS ist ein `denis_session`-Cookie keine Sitzung (jede Konsolensitzung endet einmal beim
  Upgrade auf 4.10.0: melden Sie sich erneut an); jede Antwort auf eine Anfrage, die es noch trägt, entfernt es aus dem Browser.
  Bei reinem HTTP wird ein `__Host-denis_session`-Cookie nicht gelesen. Das Umschalten einer Installation zwischen TLS und reinem HTTP
  beendet ebenfalls einmal die Sitzungen.
* **Das Cookie des MSP-Operators folgt denselben Regeln (4.10.0).** Hinter TLS setzt die eigene Anmeldung eines Technikers an der Konsole des
  MSP (`POST /api/operator/login`) `__Host-denis_operator` (`Secure`, `Path=/`, keine `Domain`, HttpOnly,
  SameSite=Strict); bei reinem HTTP bleibt es `denis_operator`. Nur der eine Name der Installation wird gelesen, von der Operator-Seite, bei der Arbeit in einem ausgewählten Kunden und bei beiden Wegen der Abmeldung. Hinter TLS ist ein altes `denis_operator`-Cookie keine
  Sitzung (jede Operator-Sitzung endet einmal beim Upgrade: Der Techniker meldet sich erneut an), und jede Antwort auf eine
  Anfrage, die es noch trägt, entfernt es. Eine Seite eines Kunden auf einer geteilten Domain kann die Anmeldung des Technikers daher nicht mehr setzen oder
  überschreiben.
* Das Single-Sign-on-Cookie (`denis_sso`) behält sein `Path=/api/auth/sso`: Es ist keine Sitzung, sondern eine
  zehnminütige Bindung eines Anmeldeversuchs an den Browser, der ihn gestartet hat, und das Präfix `__Host-` würde
  `Path=/` verlangen, wodurch es mit jeder Anfrage der Konsole gesendet würde. Hinter TLS heißt es seit 4.10.1
  `__Secure-denis_sso`, sodass eine Seite unter einer unverschlüsselten Adresse es nicht setzen kann; eine Anmeldung,
  die während der Aktualisierung läuft, beginnt von vorn. Das MSP-Portal-Cookie hieß schon `__Host-denis_msp`.
  API-Token sind keine Cookies und nicht betroffen.

## Die Konsole im Browser (4.5)

Was die Konsolenseite selbst tut, damit die Sitzung einer Person nicht die nächste am selben Browser erreicht
(durch die eigenen automatisierten Prüfungen der Konsole verifiziert):

* **Abmelden** lädt eine frische Seite. Wenn eine Sitzung endet (Ablauf, Zurücksetzen), schließt jedes offene Fenster der Konsole,
  bevor die Anmeldekarte erscheint, die Zeitgeber stoppen, das Gespräch *DENIS fragen* und die Benachrichtigungsliste werden geleert, und
  die Seite vergisst, was sie geladen hatte. Meldet sich im selben Tab jemand anderes an, wird die Seite neu geladen. Die
  erzwungene Passwortänderung bei der ersten Anmeldung hat eine Schaltfläche **Abmelden**.
* **Geheimnisse verlassen die Seite mit ihrem Fenster:** in ein Formular getippte Passwörter, ein einmal gezeigtes Passwort oder Agenten-Token, ein
  Anmeldecode und ein eingefügter MSP-Kopplungscode werden entfernt, wenn das Fenster schließt oder die Sitzung endet.
* **Ein Fenster kann nicht mit Esc geschlossen werden, solange seine Anfrage läuft**, und die Antwort einer Anfrage schließt nur das Fenster,
  das sie gesendet hat, nie ein seither geöffnetes.
* **Ein hinter einer offenen Seite aktualisiertes Programm** (eine geplante Installation, eine automatische Sicherheitsaktualisierung, ein anderer Tab) zeigt
  „DENIS wurde auf … aktualisiert. Laden Sie die Seite neu, um die neue Version zu verwenden.“ Eine von einem Administrator geänderte Rolle, Durchsetzungsberechtigung oder Standortzugriff zeigt innerhalb einer Minute „Ihre Berechtigungen haben sich geändert. Laden Sie neu, um zu sehen, was Sie tun dürfen.“
* **Ein MSP-Techniker, dessen Sitzung in der Konsole eines Kunden endet**, sieht „Ihre MSP-Sitzung ist beendet. Öffnen Sie diesen Kunden
  erneut aus Ihrer MSP-Konsole.“ statt der eigenen Anmeldung des Kunden.
* **Ihre eigenen IT- und OT-Regeln** werden auf der in diesem Moment gespeicherten Liste gespeichert, ein Speichern nach dem anderen: Zwei schnelle
  Speichervorgänge behalten beide Änderungen, und eine Änderung, die ein anderer Administrator seit dem Laden der Seite gemacht hat, bleibt. (Der Server hat
  noch keine Revision für diese Listen; zwei Speichervorgänge genau im selben Moment können sich weiterhin überschreiben.)

## Single-Sign-on-Verknüpfungen (4.5)

Ein Single Sign-on wird einem Konto über den Issuer des Identitätsanbieters und das `sub` der Person zugeordnet, nie über die E-Mail.

* **Keine Zugangsdaten in einer Adresse (4.10.0).** Die Adresse einer Integration (Schwachstellenscanner, Jamf, Microsoft
  Defender, Active Directory, SIEM-/Protokollexport, Single Sign-on, das lokale KI-Modell, der Server eines Mail-Kanals) wird abgelehnt,
  wenn sie einen Benutzernamen oder ein Passwort enthält, auch wenn die Integration abgeschaltet gespeichert wird: Zugangsdaten haben ihr eigenes
  Feld, das verschlüsselt gespeichert und nie angezeigt wird. Eine früher so gespeicherte Adresse wird nicht geändert: Die Integration
  funktioniert weiter, die Zustandsseite nennt sie, bis Sie sie erneut speichern, Konsole und API zeigen die Adresse ohne diesen Teil,
  und ein Backup ohne Geheimnisse enthält ihn nicht. Ein früheres Backup oder eine Kopie kann ihn enthalten, ändern Sie also das
  Passwort. Im Audit-Protokoll nennen Zeilen der Single-Sign-on- und KI-Einstellungen von vor 4.10.0 die Adresse; beim
  ersten Start entfernt DENIS Benutzername und Passwort daraus, lässt den Rest der Zeile, wie er war, und hält fest, wie
  viele Zeilen es geändert hat (`audit.addresses_cleaned`).
* **Das Ändern der Einstellungen fragt, wer Sie sind (4.10.1).** Das Einschalten von Single Sign-on, ein anderer
  Issuer, eine andere Client-ID oder ein anderes Client-Secret, eine weitere E-Mail-Domain oder das Verschieben der
  Verknüpfungen (`move_links`) lässt jemanden sich anmelden, der es vorher nicht konnte. Ein Administrator, dessen
  Anmeldung älter als 10 Minuten ist, gibt dafür sein Passwort an (HTTP 403 `step_up_required`; die Konsole fragt).
  Das Ausschalten, das Entfernen einer Domain und das Ändern der Schaltflächenbeschriftung verlangen nichts. Ein
  Administrator, der sich nur per Single Sign-on anmeldet, hat kein Passwort anzugeben: Melden Sie sich zuerst erneut
  an ([wie](#bestätigen-mit-single-sign-on-4101)), oder verwenden Sie, wenn der Identitätsanbieter nicht erreichbar
  ist, einen lokalen Administrator mit Passwort, oder geben Sie einem auf dem Server mit `denis user reset <name>` ein
  Passwort.
* Seit 4.6.2 lässt ein ohne Geheimnisse (Standard) erstelltes Backup das Client-Secret der Single-Sign-on-Einstellungen weg,
  wie alle Zugangsdaten von Integrationen: Nach einer Wiederherstellung fragt der Hinweis oben in den Einstellungen erneut danach
  (*Single Sign-on*), und Single Sign-on funktioniert wieder, sobald es eingegeben ist.
  (Im Code verifiziert, nicht auf einem laufenden System: Eine solche Kopie trägt weiterhin die Kompatibilitätsuntergrenze 77 der Datenbank, aus der sie
  erstellt wurde, sodass DENIS 4.6.x sie ablehnt, obwohl sie keinen versiegelten Wert enthält; ein Backup einer Datenbank mit Untergrenze 77 braucht
  DENIS 4.7.0 oder neuer zum Wiederherstellen, mit oder ohne Geheimnisse.)
* Seit 4.6.2 muss die Issuer-URL eine `https://`-Adresse sein. `http://` wird nur für einen Anbieter auf der DENIS-Maschine selbst akzeptiert (`127.0.0.1`, `[::1]`, `localhost`); eine gespeicherte `http://`-Adresse eines anderen Hosts wird bei
  der Anmeldung abgelehnt, bis sie auf `https://` geändert wird.

* Die erste Anmeldung einer neuen Identität legt ein nach der E-Mail benanntes Betrachterkonto an und verknüpft es, in einem Datenbankschritt: Ein Fehler kann nicht mehr ein Konto ohne seine Verknüpfung hinterlassen.
* Eine Issuer-URL mit oder ohne abschließenden Schrägstrich ist ein Issuer (von einer älteren Version mit Schrägstrich gespeicherte Verknüpfungen
  zählen weiterhin). Seit 4.5.2 gilt das auch beim Verknüpfen: Eine Identität, die unter einer Schreibweise einen Eigentümer hat, kann nicht
  unter der anderen mit einem zweiten Konto verknüpft werden (die Verknüpfung ist eine Datenbankanweisung, die nur für den
  echten Eigentümer eine Zeile ändert; `400` für die Identität eines anderen Kontos).
* Existiert schon ein lokales Konto mit derselben E-Mail, wird die Anmeldung abgelehnt und sagt das; ein Administrator verknüpft
  die Identität unter *Benutzer* (oder `PATCH /api/users/{id}` mit `sso_link: {issuer, sub}`, wobei nach dem Passwort des
  Administrators gefragt wird, wenn seine Anmeldung älter als 10 Minuten ist). Das `sub` steht in den Benutzerdetails des Identitätsanbieters. Eine Verknüpfung
  wird genauso entfernt (`sso_unlink`).
* Wird die Issuer-URL unter *Einstellungen → Anmeldung & Sicherheit* geändert (ein anderer Mandantenpfad, `http` zu `https`), behalten bestehende
  Verknüpfungen den alten Issuer, und diese Personen würden abgelehnt. Speichern Sie mit `move_links: true`, um sie zum neuen
  Issuer zu verschieben, aber nur, wenn es derselbe Identitätsanbieter ist: Die `sub`-Werte eines anderen Anbieters sind nicht dieselben
  Personen. Seit 4.5.2 sind das Verschieben und die neue Konfiguration eine Transaktion: Ein Fehler lässt beides wie zuvor, und
  wenn eine Identität nach der Vereinheitlichung der zwei Schreibweisen zu zwei verschiedenen Konten gehören würde (eine alte Verknüpfung mit Schrägstrich
  für ein Konto, die neue Adresse für ein anderes), wird nichts geändert, die Antwort ist `409` mit der Anzahl, und der
  Versuch wird als `sso.update_refused` auditiert. Trennen oder verknüpfen Sie diese zuerst neu. Das Verschieben wird aus der gespeicherten
  Einstellung geplant, die die Anfrage gelesen hat; die Transaktion vergleicht diesen Wert erneut, sobald sie die Sperre der Einstellung hält, und hat
  ihn inzwischen jemand anderes geändert, ist die Antwort `409`, und nichts wird geschrieben (zwei Verschiebungen, die beide denselben alten
  Issuer lasen, können nicht beide angewendet werden, sodass keine Verknüpfung unter einem Issuer bleibt, den keine Konfiguration nennt). Auf PostgreSQL nehmen die
  erste Anmeldung einer Identität (Konto und Verknüpfung), eine Verknüpfung und eine Verschiebung dieselbe Transaktionssperre für die
  Identität (beide Issuer-Schreibweisen teilen sich ihren Namen) und die Tabellensperre, die eine Verschiebung hält, sodass keine davon auf einem
  Zustand entscheidet, den eine andere noch nicht fertig geschrieben hat. Ein Trennen ist eine Anweisung mit Schlüssel und wartet auf eine laufende Verschiebung.
* Die öffentliche Anmeldung (`/api/auth/sso/login` und `/callback`) spricht mit dem Identitätsanbieter mit 5 s Verbindungs-, 10 s
  Lese- und 15 s Gesamtgrenze, und **eine Frist von 15 s je Aufruf** deckt jeden Schritt ab: Die Richtlinienprüfung des
  Issuer-Namens, die Discovery, die Auflösung des Token-Endpunkts und die Token-Anfrage bekommen jeweils, was die früheren Schritte
  übrig ließen. Höchstens 16 solche Aufrufe laufen gleichzeitig im Prozess und 4 je Mandant; ein neuer Start lässt 4 der 16 (und einen
  der 4 eines Mandanten) für Callbacks frei, sodass eine Flut von Starts diejenigen, die schon beim Identitätsanbieter sind, nicht am Zurückkommen hindern kann. Jenseits des Budgets ist die Antwort sofort `503` mit `Retry-After`, und ein abgelehnter Start
  verbraucht keinen der 60 Starts pro Minute des Mandanten. Das Discovery-Dokument des Anbieters wird je Mandant und Issuer zwischengespeichert (höchstens
  64 Einträge), und Aufrufer, die während des Abrufs eintreffen, teilen sich diesen einen Abruf. Der Zwischenspeicher und der laufende Abruf
  werden gemeinsam unter einer Sperre betrachtet, sodass ein Aufrufer, der den Zwischenspeicher kurz vor dem Ende eines fremden Abrufs verpasst hat,
  dessen Ergebnis findet, statt erneut abzurufen.
  **Namensabfragen** laufen auf einem endlichen Pool von 4 Resolver-Threads für den ganzen Prozess, geteilt von der Richtlinienprüfung und
  dem Verbindungsaufbau jedes Aufrufs; Aufrufe, die denselben Namen erfragen, teilen sich eine Auflösung. Die Adressen, die die Richtlinie
  für ausgehende Verbindungen des Mandanten bestanden haben, werden für den Aufruf behalten und beim Verbinden verwendet, sodass der Name nicht ein zweites Mal aufgelöst wird (das
  schließt auch die Lücke zwischen Prüfung und Verbindung). Ein Aufrufer geht bei seiner Frist; eine Auflösung, die das Betriebssystem nie beendet, behält einen Pool-Thread bis zum eigenen Timeout des Systems, belegt aber weder eine laufende Abfrage noch einen Anmeldeplatz.
  Sind alle 4 Threads von solchen Auflösungen belegt, wird ein Aufruf, der eine neue braucht, sofort mit `503` abgelehnt (und nicht
  als Ausfall des Anbieters gemerkt). Grenze: Die Namensauflösung des Betriebssystems lässt sich nicht unterbrechen, sodass diese höchstens
  4 Threads und die Anmeldungen, die inzwischen einen neuen Namen brauchen, der Preis eines defekten Resolvers sind.
  Ein Callback wird zuerst gegen Cookie und State geprüft, dann werden die Metadaten des Anbieters und die Adresse des Token-Endpunkts
  abgerufen, und erst dann wird die wartende Anmeldung verbraucht: Ein `503` mangels Platz lässt sie warten, und derselbe
  Link kann erneut geöffnet werden. Hat der letzte Schritt, die lokale Anmeldung (bei einer ersten Anmeldung hasht sie ein Passwort),
  keinen Platz (`503`), ist der Code des Anbieters schon verbraucht: DENIS behält die geprüfte Identität 60 Sekunden für diesen
  Browser (Cookie und Mandant müssen passen, und die Single-Sign-on-Einstellungen müssen sie noch erlauben), und das Neuladen der Seite
  vollendet die Anmeldung, ohne den Anbieter erneut zu fragen; nach einer Minute beginnt die Person von vorn.
* Ein Konto, das sich per Single Sign-on anmeldet, hat kein eigenes Passwort. Um eine Authenticator-App oder einen
  Passkey einzurichten (zum Beispiel wenn eine Richtlinie einen verlangt), weist es sich statt mit einem Passwort mit
  einem Single Sign-on der letzten 10 Minuten aus; das Passwortfeld kann leer bleiben. Seit 4.10.1 zählt nur eine neue
  Anmeldung beim Anbieter (nächster Abschnitt).
* **Eine Person beim Identitätsanbieter zu entfernen beendet ihren Zugang zu DENIS nicht.** Der Anbieter wird nur bei
  der Anmeldung gefragt. Deaktivieren Sie das Konto auch in DENIS: Das beendet seine Sitzungen, seine Passkeys und
  sein Passwort, und die API-Token, die die Person angelegt hat, funktionieren nicht mehr. Seit 4.10.1 lehnt *Mit dem
  Anbieter verknüpfte Konten melden sich nur mit Single Sign-on an* (Einstellungen, Anmeldung & Sicherheit, Single
  Sign-on; standardmäßig aus) Passkeys und Passwörter verknüpfter Konten ab. Es braucht einen nicht verknüpften
  Administrator für den Tag, an dem der Anbieter nicht da ist, und gilt auch, solange Single Sign-on ausgeschaltet
  ist. Solange es an ist, kann der letzte solche Administrator nicht verknüpft, deaktiviert, herabgestuft oder auf
  einige Standorte beschränkt werden (`sso_only_needs_local_admin`). Das Ende einer MSP-Verknüpfung deaktiviert
  weiterhin ein Konto, das der MSP angelegt hat, auch wenn es dieses letzte ist. Beschädigte Einstellungen (eine
  Handbearbeitung, eine teilweise geschriebene Kopie) gelten als eingeschaltete Option, wenn DENIS sie darin nicht
  lesen kann. Kann sich niemand anmelden, legt `denis user add NAME --role admin` auf dem Server einen neuen
  Administrator an, der die Einstellungen wieder speichern kann. Ohne die Option nennt Zustand verknüpfte Konten, die
  auch einen Passkey haben.
* **Grenzen der Anmeldung (4.10.1).** Ein Konto hat höchstens drei Anmeldungen, die auf einen Code warten, und
  höchstens 50 Sitzungen; eine neue ersetzt die älteste desselben Kontos, nie die einer anderen Person. Eine Adresse
  kann 20 und ein IPv6-Netzwerk 40 Single Sign-ons pro Minute beginnen.
* Ein von einem Administrator gesetztes temporäres Passwort steht einem Single Sign-on nicht im Weg (es muss weiterhin geändert werden,
  bevor man sich damit anmeldet).
* Eine Anmeldung über den Identitätsanbieter verlangt keinen Authenticator-Code (der Anbieter ist der Nachweis). Die Richtlinie
  „einen zweiten Schritt verlangen“ gilt für ein solches Konto trotzdem: Bis es eine Authenticator-App oder einen Passkey hat, wird jede Anfrage
  außerhalb der Anmeldeseiten mit „richten Sie zuerst einen zweiten Anmeldeschritt ein“ beantwortet, und das Einrichten wird mit einem
  Single Sign-on der letzten 10 Minuten belegt (oben).
* Die Adresse, an die der Identitätsanbieter den Browser zurückschickt, baut DENIS aus der Anfrage: `https://`, wenn
  DENIS selbst TLS ausliefert oder mit `--secure-cookies` läuft (hinter einem TLS-Proxy), sonst `http://`, dann der
  Hostname, den der Browser verwendet hat, dann `/api/auth/sso/callback`. Die Einstellungsseite zeigt die Adresse,
  damit Sie sie dem Identitätsanbieter geben.
* **Eine feste Rücksprungadresse (4.10.1, optional).** *Feste Rücksprungadresse* (Einstellungen, Anmeldung &
  Sicherheit, Single Sign-on;
  `return_address`) ist die Adresse dieser Konsole, zum Beispiel `https://denis.example.com`. Damit bekommt der
  Anbieter immer diese Adresse, unter welchem Namen die Anfrage auch kam, und ein Browser, der die Konsole unter einem
  anderen Namen geöffnet hat, beginnt die Anmeldung an der festen. Hinterlegen Sie sie, wenn der Anbieter
  Rücksprungadressen großzügig akzeptiert (ein Platzhalter oder ein Präfix). Ohne sie ändert sich nichts. Sie muss
  `https://` sein (einfaches `http://` nur für diesen Computer), ohne Pfad; alles andere wird abgelehnt
  (`sso_return_address`). Sie zu ändern verlangt Ihr Passwort wie ein anderer Issuer.
* **Verlangte Claims (4.10.1, optional, standardmäßig aus).** DENIS kann auch eine Anmeldung ablehnen, deren ID-Token
  nicht sagt, dass die E-Mail-Adresse bestätigt ist (`require_email_verified`; Code `sso_email_not_verified`), Ihren
  Tenant nicht nennt (`required_tenant`, der Claim `tid` von Microsoft Entra ID; `sso_wrong_tenant`) oder Ihre
  Google-Workspace-Domain nicht nennt (`required_hosted_domain`, der Claim `hd`; `sso_wrong_hosted_domain`). Sie
  gelten auch für schon vorhandene Konten, probieren Sie sie also mit einem zweiten Browser aus, während Sie noch
  angemeldet sind. Eine Ablehnung wird als `sso.refused` auditiert. Ohne sie wird `email_verified: false` abgelehnt
  und ein Token ohne den Claim akzeptiert, wie zuvor: Entra ID sendet ihn nicht (von Microsoft als optionaler Claim
  dokumentiert), verlangen Sie ihn dort also nicht. Ein Gast Ihres Entra-Tenants trägt die `tid` Ihres Tenants: Der
  Tenant-Claim hält Gäste nicht fern.

### Bestätigen mit Single Sign-on (4.10.1)

Ein Identitätsanbieter hält gewöhnlich eine eigene Sitzung und lässt den Browser ohne Frage wieder herein. Bis 4.10.0
bestätigte eine solche Anmeldung eine sensible Änderung wie jede andere. Jetzt bestätigt ein Konto mit einer
Single-Sign-on-Verknüpfung nur mit einer **neuen** Anmeldung beim Anbieter:

* Die Konsole zeigt *Erneut anmelden*. DENIS schickt den Browser mit `prompt=login` und `max_age=0` zum Anbieter (`GET
  /api/auth/sso/login?fresh=1`) und prüft die Zeit der Anmeldung im signierten ID-Token (`auth_time`): Sie darf nicht
  vor dieser Anfrage liegen, wobei 60 Sekunden für abweichende Uhren erlaubt sind. Die Anfrage läuft über den Browser,
  was sie verlangt hat, beweist also nichts; das tut nur das Token.
* Sie zählt dann 10 Minuten lang in der neuen Konsolensitzung. Das wird im Arbeitsspeicher gehalten: Nach einem
  Neustart fragt DENIS erneut.
* Ein gewöhnliches Single Sign-on öffnet die Konsole weiterhin. Es bestätigt eine Änderung nur, wenn sein Token zeigt,
  dass sich die Person genau dann beim Anbieter angemeldet hat.
* Hat das Token kein `auth_time` (Code `sso_auth_time_missing`) oder ein altes (`sso_not_fresh`), sagt die Seite das,
  niemand wird dadurch angemeldet, Ihre bestehende Sitzung bleibt, und das Audit-Protokoll erhält
  `sso.confirm_refused`.
* Ein Passwort oder ein Passkey, den dasselbe Konto auch hat, bestätigt weiterhin wie zuvor, außer *Mit dem Anbieter
  verknüpfte Konten melden sich nur mit Single Sign-on an* ist eingeschaltet: Dann bestätigt nur die neue Anmeldung
  beim Anbieter (auch für Autopilot), und auch dort, wo die Konsole sonst nach dem Passwort fragt (ihr Feld sagt dann
  *Single Sign-on, kein Passwort*).
* Ein durch sein erstes Single Sign-on angelegtes Konto hat ein Passwort, das niemand kennt. Um einen zweiten Schritt
  einzurichten, den eine Richtlinie verlangt, lassen Sie das Passwort leer: Stattdessen zählt die neue Anmeldung beim
  Anbieter.

**Prüfen Sie Ihren Anbieter vor der Aktualisierung.** OpenID Connect verlangt `auth_time` im Token, wenn `max_age`
angefragt wird. Bei manchen Anbietern muss es eventuell für den Client eingeschaltet werden (in Microsoft Entra ID ist
es ein optionaler Claim der App-Registrierung: beste Vermutung, nicht ausprobiert). Bei einem Anbieter, der es nie
sendet, kann eine Person, die nur Single Sign-on hat, keine sensible Änderung bestätigen und keinen zweiten
Anmeldeschritt einrichten, den eine Richtlinie verlangt. Behalten Sie einen lokalen Administrator mit Passwort, oder
geben Sie einem auf dem Server mit `denis user reset <name>` eines. Dies wurde nur mit dem Ersatzanbieter getestet,
nicht mit einem echten. SAML ist nicht gebaut, daher ist sein `ForceAuthn` nicht relevant.

### Das Client-Secret des Single Sign-on im Ruhezustand (4.7.0)

Bis 4.6.x war das Client-Secret der Single-Sign-on-Einstellungen die eine Zugangsangabe, die DENIS im Klartext in seiner
Datenbank hielt. Seit 4.7.0 ist es versiegelt wie alle anderen Zugangsdaten (im Format von [Das Format der Geheimnisse aktualisieren](#das-format-der-geheimnisse-aktualisieren-44):
unter dem Datenschlüssel des Mandanten, den `secrets.key` schützt), beim ersten Start nach dem Upgrade, in einer Transaktion.
Die Einstellungsseite und ihre API senden das Secret nie zurück, versiegelt oder nicht; sie sagen nur, ob eines gesetzt ist. Der
Identitätsanbieter bekommt es nur in der Token-Anfrage einer Anmeldung. Ein Backup ohne Geheimnisse lässt es wie bisher weg.

**Mit Single Sign-on ist dies für ältere Versionen ein Upgrade ohne Rückweg.** Die Transaktion, die das Secret versiegelt, hebt auch
die Kompatibilitätsuntergrenze der Datenbank an (auf Schema V77, 4.7.0): 4.6.x verweigert dann den Start auf der Datenbank, weil
es den versiegelten Text als Secret an den Identitätsanbieter senden würde. Ohne ein Client-Secret für Single Sign-on ändert sich
nichts: Die Untergrenze bleibt, wo sie war, und 4.6.x öffnet die Datenbank weiterhin (Agenten und Mandanten eingeschlossen). Bevor Sie
aktualisieren: Erstellen Sie ein Backup zusammen mit `secrets.key` (ohne den Schlüssel kann das Secret nicht geöffnet werden und
muss unter *Einstellungen → Anmeldung & Sicherheit* erneut eingegeben werden). Um zu 4.6.x zurückzukehren: Stellen Sie die vor der
Aktualisierung erstellte Kopie wieder her, oder stoppen Sie DENIS und führen Sie `denis secrets undo-v77` aus, was das Secret im Klartext zurückschreibt und die Untergrenze
in einer Transaktion senkt ([Betrieb](operations.md#v77-zurückrollen)); auf PostgreSQL erreicht das allein keine Version, die startet (4.6.x akzeptiert höchstens Schema 72): Stellen Sie das vor der Aktualisierung erstellte `pg_dump` wieder her, oder machen Sie von Hand mit den Schritten dieses Abschnitts weiter. Auf einem PostgreSQL-Paar versiegelt nur der Leader; der
Bereitschaftsknoten liest das Secret nie, bevor er führt.

Vor der Aktualisierung erstellte Kopien enthalten das Client-Secret weiterhin im Klartext: die vor der Migration erstellte Kopie
(`backups/denis-before-<version>-<time>.db`), jedes ältere vollständige Backup und jedes vor 4.7.0 erstellte `pg_dump`, so lange
sie aufbewahrt werden. Verwahren Sie sie so sorgfältig wie `secrets.key`, und sobald Sie den Rückweg nicht mehr brauchen, erneuern Sie das Client-Secret beim Identitätsanbieter und geben Sie das neue unter *Einstellungen → Anmeldung & Sicherheit* ein.

### Wofür Single Sign-on nicht verifiziert ist

DENIS meldet über OpenID Connect mit dem Authorization-Code-Flow und PKCE an. Seit 4.9.0 ist der Client DENIS' eigener
(bis 4.8.x war es die Bibliothek `openidconnect`, die das nicht mehr gepflegte Crate `chrono` benötigt). Dass er die
Regeln anwendet, die die Bibliothek anwandte, ist eine Vermutung: Beide wurden durch Lesen des Quellcodes der Bibliothek verglichen, und die unten genannten Tests mit einem
Ersatzanbieter wurden für beide geschrieben und, nach Angabe des Autors, mit der Bibliothek ausgeführt, bevor sie entfernt wurde (kein
Commit zeigt sie mit der Bibliothek grün). Wo 4.9.0 von der Bibliothek abweicht, steht das unten. Die Regeln:

* Das Discovery-Dokument muss genau den eingerichteten Issuer nennen (denselben Text, abschließender Schrägstrich eingeschlossen). Die
  Adressen, die es für den Browser, die Token-Anfrage und die Schlüsselmenge nennt, müssen `https://` sein; reines `http://` wird nur
  für einen Anbieter auf dieser Maschine genommen, dessen Issuer selbst eine reine `http://`-Adresse auf dieser Maschine ist (seit 4.9.0; die
  Bibliothek prüfte das nicht). Die Schlüsselmenge wird von seiner `jwks_uri` gelesen; ein Schlüssel, den DENIS nicht lesen kann, wird übersprungen, und eine Menge
  mit mehr als 64 Schlüsseln wird abgelehnt (seit 4.9.0). Nennt ein Token eine `kid`, die die zwischengespeicherte Schlüsselmenge nicht hat, wird die Schlüsselmenge
  sofort erneut abgerufen, höchstens einmal pro Minute (seit 4.9.0; vorher wurde ein gerade vom Anbieter eingewechselter Schlüssel
  bis zu zehn Minuten abgelehnt).
* Das ID-Token muss mit einem Algorithmus signiert sein, den das Discovery-Dokument des Anbieters aufführt. `none` und verschlüsselte Token werden
  abgelehnt, ebenso ein Header mit `cty` oder `crit` oder einem anderen `typ` als JWT oder JOSE. HS256, HS384 und HS512 werden
  nur mit dem Client-Secret geprüft (die OpenID-Connect-Regel für einen Client mit Secret), nie mit einem veröffentlichten Schlüssel, und nur,
  wenn das Client-Secret mindestens so lang ist wie der Hash: 32, 48 oder 64 Bytes (RFC 7518 Abschnitt 3.2; seit 4.9.0 lässt ein
  kürzeres Secret ein solches Token scheitern). Bei RS256, RS384, RS512, PS256, PS384, PS512, ES256, ES384 und EdDSA mit
  Ed25519 ist der Schlüssel der mit der `kid` des Tokens, für Signaturen gedacht, vom Typ des Algorithmus; genau ein Schlüssel muss
  passen. RSA-Schlüssel von etwa 2048 Bit (die Untergrenze zählt ganze Bytes, sodass auch einige Bit weniger bestehen) bis 4096 Bit werden
  akzeptiert (bis 4.8.x wurde ein kürzerer Schlüssel nicht abgelehnt).
* Der Issuer muss der eingerichtete sein, die Audience muss die Client-ID und nichts anderes enthalten, die Nonce muss die
  dieser Anmeldung sein, und `exp` muss später als jetzt sein, ohne Toleranz für Uhrabweichung. `iat` muss eine Zahl sein, wird aber
  nicht mit der Uhr verglichen, und `nbf` wird nicht gelesen (wie zuvor). `sub` muss vorhanden, nicht leer und höchstens 255 Bytes lang sein
  (OpenID Connect Core Abschnitt 2; seit 4.9.0).

Seine Tests decken ab, was keinen echten Anbieter braucht: die Einstellungen und ihre Prüfungen, die wartenden Anmeldungen (einmalige Verwendung,
Ablauf, das Browser-Cookie, die Grenzen oben), Anlegen und Verknüpfen von Konten, die Grenzen und Timeouts und die ganze
Anmeldung gegen einen Ersatzanbieter auf dieser Maschine, der ID-Token mit vom Test erzeugten Schlüsseln signiert (ES256, ES384, EdDSA
und HS256: abgelaufen, falsche Audience, falscher Issuer oder Nonce, `none`, ein Schlüssel nicht in der Menge, ein nicht gelisteter Algorithmus werden abgelehnt).
Die RSA-Algorithmen werden vom JSON einer Schlüsselmenge über die Wahl des Schlüssels bis zur Signatur gegen
anderswo veröffentlichte Signaturen geprüft: RFC 7520 (RS256 und PS384) und, für RS384, RS512, PS256 und PS512, die Signaturen
über denselben Text mit demselben Schlüssel in den eigenen Tests der Bibliothek. Kein RSA-Token wurde in einem Test signiert, sodass kein RSA-Token
die ganze Ersatz-Anmeldung durchlief. Also:

* **Der Austausch mit einem echten Identitätsanbieter wurde hier nicht ausgeführt**: Discovery, die Weiterleitung, die Token-Anfrage und
  die Prüfung eines echten signierten ID-Tokens, einschließlich dessen, dass ein falsches oder abgelaufenes ID-Token abgelehnt wird. Führen Sie eine vollständige Anmeldung
  gegen Ihren Anbieter durch (ein Keycloak-Container oder ein kostenloser Google-Cloud-OAuth-Client kosten nichts), bevor Sie sich darauf verlassen.
* **Die Rückkehradresse durch einen Reverse Proxy wurde nicht getestet.** Sie wird wie oben beschrieben aus dem Hostnamen der Anfrage
  gebaut; prüfen Sie hinter einem Proxy, dass DENIS den Hostnamen des Browsers erhält und `--secure-cookies` gesetzt ist,
  wenn der Proxy `https://` spricht, sonst weicht die an den Anbieter gesendete Adresse von der auf der Einstellungsseite ab.

## Passkeys

Jeder kann Passkeys zu seinem eigenen Konto hinzufügen (auf Ihren Namen in der Kopfzeile klicken → **Mein Konto**) und sich dann mit Fingerabdruck,
Gesicht, Geräte-PIN oder Sicherheitsschlüssel anmelden, ohne ein Passwort zu tippen oder abphishen zu lassen.

* **Verifiziert, nicht nur anwesend.** Ein Passkey wird nur akzeptiert, wenn der Authenticator die Person geprüft hat (Biometrie oder
  PIN), sodass eine Passkey-Anmeldung faktisch zwei Faktoren in einem sind.
* **An Ihre Adresse gebunden.** Ein Passkey funktioniert nur auf der mit `--public-url https://denis.example.com` angegebenen Adresse
  (der Browser verweigert ihn überall sonst, und DENIS prüft auch die Herkunft). Ohne `--public-url` funktionieren Passkeys nur,
  wenn Sie `http://localhost` aufrufen. Die Adresse wird eingerichtet, nie aus Anfrage-Headern genommen.
* **Was gespeichert wird:** die Credential-ID und der *öffentliche* Schlüssel. Ein Datenbankleck verrät nichts, womit man sich anmelden kann.
* Akzeptiert: ES256 (ECDSA P-256), das jeder Plattform-Authenticator und Sicherheitsschlüssel unterstützt; Attestation wird nicht
  angefordert und nicht akzeptiert, sodass es kein Gerätezertifikat zu vertrauen gibt. Ein rückwärts laufender Zähler (geklonter Schlüssel)
  wird abgelehnt; Authenticatoren, die nicht zählen (synchronisierte Passkeys), sind in Ordnung.
* **Das Hinzufügen eines Passkeys** verlangt das Passwort und seit 4.10.1 auch einen aktuellen Code der
  Authenticator-App (oder einen Wiederherstellungscode, der dann verbraucht ist), wenn das Konto die App hat: Ein
  Passkey meldet ohne die App an, daher fügt das Passwort allein keinen hinzu. Ein in dieser Sitzung in den letzten 10
  Minuten bestätigter Code zählt. Dasselbe gilt, wenn eine Richtlinie einen Passkey verlangt und die Person den ersten
  hinzufügt.
* Ein Passkey kann eine ausstehende Passwortänderung nicht überspringen, kein deaktiviertes Konto anmelden, ist wie Passwörter ratenbegrenzt,
  und jede Registrierung, Entfernung und Anmeldung steht im Audit-Protokoll.
* **Verlorenes Gerät:** Die Person entfernt ihn unter *Passkeys*; ein Administrator kann *alle* Passkeys eines Benutzers entfernen
  (`DELETE /api/users/{id}/passkeys`), oder auf dem Server `denis user reset-passkeys <name>` (4.5: entfernt jeden Passkey
  und meldet das Konto ab; der Rückweg, wenn sich der Name der Konsole geändert hat und niemand einen Passkey verwenden kann). Seit 4.5 beendet das Entfernen von Passkeys auch Sitzungen: Das Entfernen durch den Administrator meldet
  die Person überall ab, und das Entfernen des eigenen Passkeys beendet jede andere Sitzung des Kontos (diese bleibt).
  Das Entfernen des letzten zweiten Schritts, während die Authenticator-App-Richtlinie einen verlangt, wird abgelehnt (`409`), auch wenn gleichzeitig in einem anderen Tab eine
  Authenticator-App abgeschaltet wird. Passwörter funktionieren weiter, sofern ein Administrator nicht die **Anmeldung nur mit Passkey**
  einschaltet (*Einstellungen → Anmeldung & Sicherheit*, für Administratoren oder alle). Das setzt die Konsole durch, nicht nur die
  Anmeldeseite: Sobald ein erfasstes Konto einen Passkey hinzugefügt hat, öffnet sein Passwort keine Sitzung mehr; bis dahin
  meldet das Passwort noch an, aber jede andere Anfrage wird mit `passkey_required` (HTTP 403) abgelehnt, und die
  Konsole bittet die Person, zuerst einen Passkey hinzuzufügen (API-Token sind nicht betroffen). Die Anforderung gilt nur, wo
  Passkeys eingeschaltet sind (`--public-url`, oder die Konsole als `http://localhost` geöffnet), weil sie sonst nicht erfüllbar
  wäre. Hat ein Administrator das Passwort des Kontos zurückgesetzt, kann sich die Person weiterhin mit dem Passkey anmelden, und das
  zurückgesetzte Passwort wird durch ein zufälliges ersetzt, das niemand kennt. Seit 4.5 lässt sich die Anforderung nur einschalten, wo
  Passkeys verfügbar sind (sonst `400`).
* **Wenn Passkeys nicht mehr funktionieren können (4.5).** Wird DENIS ohne `--public-url` (und nicht auf Loopback) gestartet, oder ändert sich der
  öffentliche Hostname, können die gespeicherten Passkeys nicht anmelden (ein Passkey ist an den Host gebunden, für den er erstellt wurde). Ein
  auf Passkeys beschränktes Konto meldet sich dann wieder mit seinem Passwort an (mit dem Authenticator-App-Schritt, den die Richtlinie
  verlangt), statt ausgesperrt zu sein; das Protokoll sagt einmal warum. DENIS merkt sich den Host, für den die Passkeys erstellt wurden
  (Einstellung `passkey.rp_id`, geschrieben bei der ersten Prüfung, bei jeder Registrierung und bei jeder Passkey-Anmeldung). Das Hinzufügen eines
  Passkeys auf der neuen Adresse macht das Konto wieder nur-Passkey.
* Der Signaturzähler eines Passkeys rückt nur von dem Wert weiter, gegen den er geprüft wurde, in einem Datenbankschritt: Von zwei
  Anmeldungen mit demselben Zähler (ein kopierter Authenticator) wird eine abgelehnt.
* Mit einem Software-Authenticator gegen das vollständige Protokoll verifiziert (gefälschte, wiedereingespielte, ungeprüfte, geklonte und
  Antworten von falscher Herkunft werden alle abgelehnt) und in einem Browser mit simuliertem Authenticator. Noch nicht mit einem
  physischen Sicherheitsschlüssel oder Telefon verifiziert.

## Authenticator-App (TOTP)

Jeder kann seinem Konto einen zweiten Schritt hinzufügen: *Mein Konto* → **Authenticator-App** → *Einrichten*. DENIS fragt erneut nach dem
Passwort, zeigt einen QR-Code (und den Schlüssel zum Abtippen) für eine beliebige Authenticator-App (Google Authenticator, Microsoft
Authenticator, Authy, 1Password, Aegis…: Standard RFC 6238, 6 Ziffern, 30 Sekunden) und schaltet sie erst ein, nachdem die Person
einen richtigen ersten Code eingetippt hat. Zehn **Wiederherstellungscodes** werden einmal angezeigt.

* **Bei der Anmeldung** verschafft ein richtiges Passwort nur ein kurzlebiges (5 Minuten), einmal verwendbares *Ticket*; die Sitzung kommt, wenn der
  Code stimmt. Jeder Code funktioniert **einmal** (ein über die Schulter gesehener Code kann nicht wiederverwendet werden), eine etwas zu schnelle oder
  zu langsame Uhr wird toleriert (ein 30-Sekunden-Schritt in jede Richtung), und ein Wiederherstellungscode funktioniert einmal.
* **Das Raten wird gedrosselt.** Falsche Codes zählen gegen das Konto mit derselben wachsenden Sperre wie falsche Passwörter, fünf
  falsche Codes machen das Ticket ungültig, und ein richtiges Passwort setzt diesen Zähler **nicht** zurück, sodass erneutes Eingeben des Passworts das
  Raten nicht neu starten kann. Fehlversuche werden auch je Client-Adresse gezählt. Sie erscheinen im Audit-Protokoll (`auth.mfa_failed`),
  ebenso das Ein- oder Ausschalten, neue Wiederherstellungscodes und die Verwendung eines Wiederherstellungscodes.
* **Passkeys** sind schon zwei Faktoren (das Gerät plus Fingerabdruck oder PIN), deshalb fragt eine Passkey-Anmeldung nach keinem Code.
* **Sensible Aktionen fragen erneut nach dem Passwort**: Einrichten, Abschalten und neue Wiederherstellungscodes (letzteres braucht auch
  einen aktuellen Code).
* **Verlangen.** *Einstellungen* → **Anmeldung & Sicherheit**: einen zweiten Schritt (eine Authenticator-App *oder* einen Passkey) für
  niemanden, Administratoren oder alle verlangen. Wer ihn braucht und keinen hat, wird bei der nächsten Anfrage gebeten, einen einzurichten,
  und nichts anderes funktioniert, bis er das getan hat (API-Token sind nicht betroffen). Solange er verlangt wird, kann eine Person ihren
  einzigen zweiten Schritt nicht abschalten. Seit 4.6.2 meldet sich eine Person, die von der Anforderung erfasst ist und deren einziger zweiter Schritt ein Passkey ist (keine
  Authenticator-App eingeschaltet), mit dem Passkey an: Das Passwort allein wird wie ein falsches beantwortet, wie bei einem auf
  Passkeys beschränkten Konto. Wo Passkeys bei diesem Start nicht funktionieren können (keine öffentliche Adresse, oder eine neue, für die die Passkeys
  nicht erstellt wurden), ist das Passwort mit dem von der Anforderung verlangten Code wieder der Weg hinein.
* **Verlorenes Telefon:** Ein Administrator setzt die Authenticator-App der Person zurück (*Benutzer* → *Zurücksetzen*, oder
  `DELETE /api/users/{id}/totp`); die Person wird abgemeldet, meldet sich mit dem Passwort (oder einem Passkey) an und richtet sie erneut ein.
  Kann sich niemand mehr anmelden, der das tun könnte, gibt es dasselbe Zurücksetzen auf der Kommandozeile des Hosts:
  `denis user reset-mfa <name>` (SQLite mit `--db`, PostgreSQL mit derselben `--database-url` wie `denis run` und dem
  Passwort in `DENIS_DATABASE_PASSWORD`). Es wird auditiert wie das Zurücksetzen der Konsole.
* **Was gespeichert wird.** Ein Code lässt sich nicht gegen einen Hash prüfen, deshalb muss das Geheimnis selbst aufbewahrt werden. Seit 4.2 wird es
  **versiegelt** gespeichert: verschlüsselt (AES-256-GCM) mit demselben Datenschlüssel wie die Zugangsdaten der Integrationen, der in
  `secrets.key` im Datenverzeichnis und nie in der Datenbank liegt, und an sein eigenes Konto gebunden (ein auf ein anderes Konto kopiertes versiegeltes Geheimnis
  funktioniert nicht). Eine Kopie oder ein Backup der Datenbank allein erzeugt daher keine Codes. Verwahren Sie eine Kopie
  von `secrets.key` sicher und **getrennt** von den Datenbank-Backups (nicht am selben Ort und nicht im selben Archiv):
  Eine Wiederherstellung braucht sie, weil eine ohne den passenden Schlüssel wiederhergestellte Datenbank die Authenticator-Geheimnisse
  (und die Zugangsdaten der Integrationen) nicht öffnen kann. Das Geheimnis wird einmal beim Einrichten angezeigt und nie wieder zurückgegeben. Wiederherstellungscodes werden
  nur als gesalzene Argon2id-Hashes gespeichert (seit 4.10.0; nächster Punkt), ohne `secrets.key`, sodass sie auch funktionieren, wenn diese Datei
  verloren ist.
* **Wiederherstellungscodes seit 4.10.0.** Vor 4.10.0 erzeugte Codes funktionieren weiter. DENIS wandelt sie von selbst in die aktuelle Speicherform um,
  etwa eine Minute nach dem Start (nach einer Aktualisierung: sobald die neue Version bestätigt ist), eine Person nach der anderen; verwendete
  Codes bleiben verwendet, und niemand muss etwas tun. Eine unterbrochene Umwandlung wird beim nächsten Start oder innerhalb einer Stunde fortgesetzt.
  Ein Backup von vor 4.10.0 enthält die frühere Form; es kann wie bisher wiederhergestellt werden und wird genauso umgewandelt. Nach der
  **Rückkehr zu einer älteren Version** lehnt diese Version die umgewandelten und die mit 4.10.0 erzeugten Wiederherstellungscodes ab:
  siehe [Wiederherstellungscodes nach der Rückkehr](operations.md#wiederherstellungscodes-nach-dem-zurückgehen-4100).
* **Upgrade von einer früheren Version.** Vor 4.2 gespeicherte Geheimnisse werden beim ersten Start von 4.2 einmal versiegelt (in einer
  Transaktion; auf einem PostgreSQL-Paar ist egal, welcher Knoten zuerst startet). Bis dahin, und wenn das Versiegeln fehlschlägt
  (es wird protokolliert und beim nächsten Start erneut versucht), funktionieren sie unverändert, sodass niemand ausgesperrt wird.
  `denis serve` und `denis demo` versiegeln sie nie: Sie öffnen oft eine Kopie oder die Datenbank einer anderen Installation mit einem
  eigenen Datenverzeichnis.
* **Vor dem Upgrade erstellte Kopien.** Sobald die laufende Datenbank kein Klartextgeheimnis mehr enthält, geht DENIS
  einmal durch seinen eigenen Ordner `backups`: Geplante und manuelle Backups erhalten an Ort und Stelle dieselbe
  Versiegelung (ihr Datum bleibt), sodass sie die Geheimnisse nicht mehr lesbar enthalten. Die Kopien, die der Updater
  vor der Aktualisierung gemacht hat (`denis-before-…`, auch die jedes Mandanten unter `backups/tenants/`), bleiben
  genau, wie sie sind, weil sie diese Aktualisierung rückgängig machen sollen und die frühere Version keine
  versiegelten Geheimnisse lesen kann; die Zustandsseite nennt sie, bis das Aufräumen des Updaters (oder Sie) sie
  entfernt. Löschen Sie sie, sobald Sie nicht mehr zurückmüssen. Um die Geheimnisse in den geplanten und manuellen
  Backups selbst jederzeit zu versiegeln, führen Sie `denis user scrub-backups` aus (mit dem `--data-dir` der
  Installation); es gibt aus, was es geändert hat, und kann erneut ausgeführt werden. `denis user scrub-backups
  --include-update-copies` versiegelt auch die Kopien von vor der Aktualisierung: Tun Sie das erst, wenn Sie nicht
  mehr zu einer älteren Version zurückmüssen, denn danach kann ein Rollback auf eine solche Kopie die
  Authenticator-Apps nicht lesen, und jede Person richtet ihre neu ein. Seit 4.10.1 erhalten die Backups, die ein
  Mandant selbst gemacht hat, dieselbe Versiegelung, einmal beim Start des Mandanten und mit dem Befehl. Nicht
  erfasst: Kopien, die Sie selbst anderswo gemacht haben, die Backups der Kunden, die zu einem MSP hochgeladen wurden
  (`backups/from-agents/`, nie geöffnet), und auf PostgreSQL das Write-Ahead-Log, sein WAL-Archiv, frühere
  Basis-Backups und Streaming-Replikate, die die alten Werte nach `VACUUM (FULL)` behalten können: Rotieren Sie diese
  (oder schützen Sie sie wie die Datenbank) nach dem Upgrade.
* **Wenn `secrets.key` verloren geht oder ersetzt wird.** Wie bei Zugangsdaten der Integrationen kann ein versiegeltes Geheimnis dann nicht gelesen werden. Eine
  einzelne Installation startet trotzdem (wegen eines Authenticator-Geheimnisses wird der Start nie angehalten, und das Geheimnis wird nie
  entfernt), und das Protokoll und die Zustandsseite nennen die betroffenen Konten; ihre Authenticator-Codes werden abgelehnt: Diese
  Personen melden sich mit einem Wiederherstellungscode oder Passkey an, oder ein Administrator setzt ihre Authenticator-App zurück und sie richten sie
  erneut ein. `denis user reset-mfa --unreadable` setzt jedes solche Konto auf einmal vom Host aus zurück. Dasselbe geschieht für
  ein Konto in einer Datenbank oder einem Mandanten, die aus einer anderen Installation importiert wurden; ein Mandantenimport nennt diese Konten in seinem
  auditierten Hinweis „erneut eingeben“.
* **PostgreSQL-Paar.** Beide Knoten müssen **denselben** `secrets.key` verwenden, immer. Der erste startende Knoten legt einen
  Prüfwert seines Schlüssels in der gemeinsamen Datenbank ab (ein HMAC eines festen Textes unter dem Schlüssel, der nichts darüber
  verrät); ein Knoten mit abweichendem Schlüssel verweigert den Start, bevor er irgendetwas versiegelt oder öffnet, und die Zustandsseite
  des laufenden Knotens nennt ihn. Siehe [Hochverfügbarkeit](high-availability.md#was-beide-knoten-teilen-müssen).
* **Datenschlüssel der Mandanten (4.4, Grundlage).** Die Schlüsselhierarchie hat zwei Ebenen. Der Master-Schlüssel ist `secrets.key`, eine Datei
  außerhalb jeder Datenbank. Jeder Mandant erhält einen eigenen zufälligen Datenschlüssel, in der eigenen Datenbank dieses Mandanten als
  Einstellung `secrets.dek` gespeichert, **mit dem Master-Schlüssel verschlüsselt**; ohne `secrets.key` kann er nicht gelesen werden. Geheimnisse werden dann
  als `enc2:`-Werte gespeichert, mit dem Datenschlüssel des Mandanten verschlüsselt, wobei Mandant und Name der Einstellung in die
  Verschlüsselung eingebunden sind: Ein in einen anderen Mandanten oder eine andere Einstellung kopierter Wert lässt sich nicht öffnen. Bestehende `enc1:`-Werte öffnen
  weiterhin. DENIS überführt eine bestehende Installation beim ersten Start dieser Version selbst in dieses Format, in einem
  Schritt, alle Werte oder keine (siehe [Das Format der Geheimnisse aktualisieren](#das-format-der-geheimnisse-aktualisieren-44)). Beide Schlüssel können auf
  Anforderung geändert werden, ohne ein Geheimnis zu verlieren, und eine Kopie des Master-Schlüssels kann unter einer von Ihnen eingegebenen Passphrase
  aufbewahrt werden (siehe [Schlüsselverwaltung](key-management.md)). Wovor das
  schützt: dass ein Mandanten-Export oder -Backup die Geheimnisse eines anderen Mandanten öffnet und dass ein Wert innerhalb einer Datenbank zwischen Mandanten
  kopiert wird. Wovor es nicht schützt: jemanden mit Root auf dem DENIS-Host, ein Speicherabbild des laufenden
  Prozesses oder jemanden, der sowohl die Datenbank als auch `secrets.key` besitzt. **Was zu sichern ist:** `secrets.key` (getrennt von
  Datenbank-Backups) und die Datenbank, die die verschlüsselte Datenschlüssel-Zeile enthält. Ein Backup, das die Geheimnisse weglässt,
  enthält die verschlüsselte Datenschlüssel-Zeile trotzdem. **Geht `secrets.key` verloren**, lassen sich die Datenschlüssel nicht öffnen, sodass alle
  Zugangsdaten der Integrationen und Authenticator-Apps jedes Mandanten neu eingegeben werden müssen; Geräteregister und Verlauf sind
  nicht betroffen. `secrets.key` ist die eine Datei, die Sie nie verlieren dürfen.
* **MSP-Operatoren.** Die Authenticator-Geheimnisse der Operatoren der MSP-Konsole wurden schon auf dieselbe Weise versiegelt gespeichert. Seit
  4.2 wird der zuletzt akzeptierte Codeschritt jedes Operator-Authenticators im Control Store gehalten, sodass der Code eines Operators
  auch über einen Neustart hinweg und bei zwei gleichzeitigen Anfragen mit ihm nur einmal funktioniert.

## Das Format der Geheimnisse aktualisieren (4.4)

Jedes Geheimnis, das DENIS speichert (Zugangsdaten der Integrationen, Passwörter der Benachrichtigungskanäle, KI-Schlüssel, SNMP-Communitys, die
Authenticator-Apps Ihrer Benutzer, die Autopilot-Schlüssel und die Push-Abonnements), ist verschlüsselt. Bis 4.3 waren alle
direkt mit der Schlüsseldatei `secrets.key` verschlüsselt (Format `enc1:`). Ab 4.4 hat jeder Mandant einen eigenen
Datenschlüssel, in der Datenbank dieses Mandanten gespeichert und selbst mit `secrets.key` verschlüsselt; die Geheimnisse sind mit dem Datenschlüssel verschlüsselt (Format `enc2:`). `secrets.key` bleibt die eine Datei, die Sie nie verlieren dürfen.

**Was beim ersten Start von 4.4 geschieht.** DENIS erzeugt den Datenschlüssel des Mandanten und verschlüsselt jedes Geheimnis dieser
Datenbank in **einer Transaktion** neu: alle oder keines. Sie müssen nichts tun, und nichts wird gefragt. Der Start wird nicht
spürbar langsamer: Er liest jedes Geheimnis einmal, verschlüsselt es neu und schreibt alle in einem Zug (Vermutung: deutlich unter einer
Sekunde bei einer normalen Installation, einige Sekunden bei Tausenden Authenticator-Apps; nicht an großen gemessen). Ein zweiter Start findet
nichts mehr zu tun. Auf einem PostgreSQL-Paar macht es nur der führende Knoten, nie der wartende; ein
Agent migriert seine eigene Datenbank und ein Mandant seine eigene. Das Protokoll sagt, was verschoben wurde („sealed values moved to per-tenant
data keys: ...“, nur Zahlen), und das Audit-Protokoll hat einen Eintrag `secrets.migrate`.

**Erstellen Sie zuerst ein Backup.** Führen Sie vor der Aktualisierung `denis backup` aus (oder kopieren Sie die Datenbankdatei zusammen mit `secrets.key`
an einen Ort, der nicht dasselbe Archiv ist). Die Aktualisierung selbst bewahrt auch eine Kopie der Datenbank von vorher auf.
Diese Kopie stellen Sie wieder her, um zu einer älteren Version zurückzukehren; sie wurde vor dem Verschieben erstellt, ist also im alten Format.

**Vorher ansehen.** `denis secrets migrate --dry-run` (mit denselben `--db`, `--data-dir` und, auf PostgreSQL,
`--database-url` wie `denis run`) zählt je Art, was sich ändern würde, und schreibt nichts, nicht einmal den Datenschlüssel.
`denis secrets migrate` führt das Verschieben von Hand aus (DENIS zuerst stoppen); zweimal ausgeführt ist es harmlos.

**Wenn es nicht verschieben kann.** Ein Geheimnis, das sich nicht öffnet (zum Beispiel die Authenticator-App eines Kontos, deren Geheimnis
mit dem `secrets.key` einer anderen Installation versiegelt wurde, oder ein von einem importierten Mandanten zurückgelassenes Connector-Geheimnis), stoppt die ganze
Umstellung: Nichts wird geändert, nicht einmal der Datenschlüssel. DENIS **startet dann trotzdem, im alten Format**, das jede frühere
Version liest, schreibt den Grund ins Protokoll und Audit-Protokoll und zeigt eine Warnung auf der Zustandsseite, bis ein Start
gelingt. Das ist Absicht. Der Speicher ist dann vollständig im alten Format, ein vollständiger und unterstützter Zustand, und die
Gründe, die die Umstellung stoppen können, sind Dinge, vor denen frühere Versionen nur warnten; deshalb den Start zu verweigern, würde aus einer
Warnung einen Ausfall machen. Was das Lesen unsicher machen würde, verweigert den Start weiterhin wie bisher (ein Datenschlüssel, den
`secrets.key` nicht öffnen kann, ein Connector-Geheimnis oder Feld, das sich nicht öffnet, ein Geheimnis in einem Format, das diese Version
nicht kennt). Beheben Sie die Ursache (die Authenticator-App dieses Kontos zurücksetzen oder die Zugangsdaten erneut eingeben) und starten Sie neu.

**Zurück zu einer älteren Version.** Eine ältere Version kann `enc2:` nicht lesen. Beleg: im Quellcode von 4.3.0 verifiziert,
das einen Wert, der nicht mit `enc1:` beginnt, als Klartext behandelt und ihn erneut verschlüsselt, sodass aus dem gespeicherten Geheimnis
der Text des neuen Formats würde und jede Integration, die es nutzt, scheitern würde. Zwei Wege zurück sind sicher:

1. **Die Kopie wiederherstellen**, die DENIS vor der Aktualisierung gemacht hat (oder Ihr eigenes Backup von vorher), zusammen mit dem zugehörigen
   `secrets.key`, und die ältere Version darauf starten. Mehr ist nicht nötig.
2. **An Ort und Stelle umwandeln.** DENIS stoppen, ein Backup erstellen, dann `denis secrets downgrade-envelope` ausführen (dieselben Optionen wie oben;
   `--dry-run` zeigt die Zahlen). In einer Transaktion verschlüsselt es jeden `enc2:`-Wert wieder als `enc1:`, löscht den Datenschlüssel und sagt das auf
   dem Bildschirm. Starten Sie danach die ältere Version. Starten Sie 4.4 **nicht** erneut darauf, außer Sie wollen die Umstellung erneut.

**Backups und Mandantenimport.** Ein Backup ohne Geheimnisse (Standard) wird innerhalb der Kopie in das alte Format
zurückversetzt, sodass es wie bisher auf jeder Installation wiederhergestellt werden kann; die Authenticator-Apps darin öffnen nur mit dem
`secrets.key`, mit dem sie versiegelt wurden. Eine mit `pg_dump` erstellte Kopie einer PostgreSQL-Datenbank wird nicht umgewandelt: Sie enthält
den Datenschlüssel und öffnet nur mit dem `secrets.key` ihrer Installation, und ein Start mit einem anderen verweigert mit einer
Meldung, die die Datei nennt. Ein Mandantenimport versetzt zuerst die Kopie ins alte Format, solange sie noch den alten
Mandantennamen trägt, und gibt ihr dann den neuen; ihre Geheimnisse werden beim nächsten Start wieder unter dem Datenschlüssel des neuen
Mandanten verschlüsselt. Für eine Kopie aus einer anderen Installation (anderer `secrets.key`) gilt die bisherige Regel: Was sich nicht öffnen lässt, wird
entfernt und unter „erneut eingeben“ aufgeführt.

**Nicht auf den Datenschlüssel umgestellt.** Das Relay-Token der MSP-Verbindung sowie die Authenticator-Geheimnisse und Verbindungsschlüssel der
Operatoren der MSP-Konsole (der Control Store) bleiben im alten Format, direkt mit dem Master-Schlüssel versiegelt, und funktionieren weiter.
Das Ändern des Datenschlüssels eines Mandanten, das Ändern von `secrets.key`, eine passphrasengeschützte Kopie des Master-Schlüssels und das Verschieben eines
Mandanten mit seinen Geheimnissen sind unter [Schlüsselverwaltung](key-management.md) beschrieben. Die Änderung des Master-Schlüssels umfasst auch diese
Werte.

## Checkliste zum Härten

- [ ] HTTPS an (Standard), mit vertrauter CA oder installiertem eigenem Zertifikat; in einem Netzwerk nie `--no-tls`.
- [ ] Ingest-Port per Firewall auf die Adressen der Agenten beschränkt, und TLS/VPN davor, wenn er nicht vertrauenswürdige Netze quert.
- [ ] Als unprivilegierter Benutzer mit Capabilities ausführen (die systemd-Unit tut das); Datenbankverzeichnis `0700`.
- [ ] `--public-url` setzen und die Personen einen Passkey oder eine Authenticator-App hinzufügen lassen; einen zweiten Schritt verlangen (*Einstellungen* → *Anmeldung & Sicherheit*) oder für Administratoren die Anmeldung nur mit Passkey.
- [ ] Entscheiden, welche der oben genannten ausgehenden Standardverbindungen Sie wollen, und den Rest abschalten.
- [ ] Einzelne benannte Konten; standardmäßig *Betrachter*; nur wenige Administratoren; das Audit-Protokoll prüfen.
- [ ] Agenten-Token rotieren, wenn sich Personal oder Hardware ändern; Token außer Betrieb genommener Agenten widerrufen.
- [ ] Wenn Sie den Syslog-Empfang einschalten: nur die sendenden Adressen listen, TCP oder TLS statt UDP bevorzugen, ihn im Verwaltungsnetz halten und Aufbewahrung und Zeilenobergrenze prüfen.
- [ ] Die Datenbank sichern; eine Wiederherstellung testen.
- [ ] Das Programm aktuell halten; `cargo audit` in Ihrer Build-Pipeline ausführen.
- [ ] In OT-Netzen: nur Spiegelport, `--profile ot`, Ausschlüsse für alles Empfindliche.

## Durchgeführte Prüfungen

* Unit- und Integrationstests (etwa 12.700) einschließlich Negativtests: unauthentifizierter Zugriff auf jede
  Route, jede Rolle auf jeder Art von Route, Sitzungs-/Cookie-Flags, Sperre, CSRF-Header, Rebinding, Token-Bindung
  und -Widerruf, Ratenbegrenzungen für API-Token, feindliches CSV/HTML, kein Einstellungsendpunkt gibt je Geheimnisse zurück.
* Abdeckungsgesteuertes Fuzzing (libFuzzer) mit 43 Zielen über die Parser für nicht vertrauenswürdige Eingaben:
  erfasste Frames und der
  ganze Weg des Erfassungs-Threads je Frame, Antworten der Passkey-Anmeldung, der Lebenszyklus-Feed der Hersteller, Spiegel-Tunnel
  (ERSPAN, GRE, VXLAN, Geneve), DNS-Antworten, der Agentenbericht, der rohe SNMP-Dump, die Decoder der Industrieprotokolle
  (einschließlich der Layer-2- und BER-Leser und der Reassemblierung von IP-Fragmenten), hochgeladene SCL-Dateien, IPv6-Erweiterungsheader und
  Identitätsnachrichten, SNMP- und SNMPv3-Antworten, Geräte-Banner, die Antwort-Parser der Durchsetzungs-Connectoren, der MSP-Verwaltungskanal, die Bedrohungslisten, die RADIUS-Abrechnung, Syslog und der CSV-Geräteimport. Vierzehn der ersten 23 liefen 2026 jeweils etwa fünf
  Minuten (für die anderen, etwa Spiegel-Tunnel, IP-Fragment-Reassemblierung und
  den MSP-Kanal, ist kein solcher Lauf festgehalten) und fanden in den ersten acht Zielen zwei echte Abstürze (ein Banner und
  eine SNMP-Hex-Zeichenkette, innerhalb eines Mehrbyte-Zeichens abgeschnitten), beide behoben; für die übrigen ist kein Absturz festgehalten.
  Fünf Minuten sind ein Rauchtest, keine Zusicherung: Längere Läufe wurden nicht gemacht. Tests mit feindlichen Frames und zur Wiederherstellung
  (etwa 150 fehlerhafte Frames, 150.000 Mutationen, beschädigte oder übergroße Erfassungs- und Datenbankdateien) laufen mit den
  gewöhnlichen Tests.
* `cargo audit` gegen die RustSec-Advisory-Datenbank, bei jedem CI-Lauf, gegen die etwa 410 Crates in `Cargo.lock`.
* Es gibt eine Richtlinie zur koordinierten Offenlegung (`SECURITY.md` im Repository: private Meldung von Schwachstellen auf GitHub).
* Noch nicht getan (vor dem Verkauf erledigen): ein unabhängiger Penetrationstest und eine Prüfung der TLS-Proxy-Bereitstellung,
  die Sie ausliefern wollen.

## Hinweise für Penetrationstester

* Umfang: die Oberfläche/API auf Port 8080, der Agenten-Ingest auf 8081 (falls aktiviert), die Kommandozeile und die Datenbankdatei auf dem
  Host und die Paketparser (gezielt gebaute Frames an die Erfassungsschnittstelle senden).
* Empfohlene Konten: eines je Rolle (`denis user add …`). `--insecure-no-auth` muss *fehlen*; es wird auf
  Nicht-Loopback-Adressen abgelehnt.
* Zu erproben: Umgehung der Autorisierung durch Methode/Pfad/Groß- und Kleinschreibung, Sitzungsfixierung und Wiederverwendung nach Abmeldung/Passwortänderung, CSRF ohne den Header `X-Denis`, `Host`-Header-Tricks, übergroßes/tief verschachteltes JSON, Nutzlasten im CSV-Import,
  gespeichertes XSS über Hostnamen/mDNS/SSDP/LLDP-Zeichenketten, Token-Raten am Ingest, fehlerhafte ARP/DHCP/mDNS-Frames, Schleifen der DNS-Namenskompression, Ressourcenerschöpfung (viele Hosts/Verbindungen/Gespräche).
  Erwartet wird eine saubere Ablehnung ohne Absturz; für Hosts, Verbindungen, Gespräche, Anfragegröße,
  CSV-Zeilen und gespeicherten Verlauf gibt es Grenzen.

## Einzelheiten aus der Konsole

Erklärungen, die früher auf den Bildschirmen der Konsole standen. Die Konsole zeigt eine kurze Fassung hinter der kleinen (i)-Schaltfläche nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Personen können sich statt mit einem lokalen Passwort über einen Identitätsanbieter anmelden (Entra ID, Okta, Google Workspace, Keycloak, alles, was OpenID Connect spricht). Die erste Anmeldung einer Identität legt dafür automatisch ein Betrachterkonto an, nach ihrer E-Mail benannt; erhöhen Sie die Rolle danach wie bei jedem anderen Konto. Gehört eine E-Mail schon zu einem anderen lokalen Konto, wird die Anmeldung abgelehnt, bis ein Administrator die beiden ausdrücklich verknüpft. Lokale Konten, das erste Administratorpasswort eingeschlossen, funktionieren daneben weiter.
* Optional, mit eigenem Schlüssel: DENIS kann für eine wachsende Zahl einzeln schaltbarer Funktionen unten einen von Ihnen eingerichteten KI-Anbieter verwenden. Jeder Aufruf wird Ihrem eigenen Konto beim gewählten Anbieter berechnet: DENIS betreibt und hostet davon selbst nichts. Gesendet wird nur knapper, bereits verarbeiteter Kontext (die eigene Zusammenfassung und die Gründe einer Warnung, die Bezeichnung eines Geräts), nie roher Verkehr, nie mehr, als die aktivierte Funktion wirklich braucht.
* Das Entscheidungsprotokoll hält fest, wer welche Warnung oder welchen Vorfall wann und warum bestätigt, gelöst oder wieder geöffnet hat. Es hat eine eigene Frist, unabhängig von der Einstellung oben: Es bleibt, auch nachdem die Warnungen und Vorfälle selbst gelöscht wurden. 90 bis 3650 Tage; Standard ist 1095 (3 Jahre). Geben Sie 0 ein, um es für immer zu behalten. Es enthält Benutzernamen und die von Personen getippten Notizen, sonst keine personenbezogenen Daten.
* Ein grober Eindruck davon, wie viel diese Funktionen tatsächlich genutzt wurden: eine Zahl der Aufrufe und, wenn die Antwort des Anbieters eine nannte, ihre Token-Zahl. Keine genaue Abrechnung; prüfen Sie dafür das Dashboard Ihres Anbieters.
* Fügt Warnungen und Befunden eine Schaltfläche „Mit KI erklären“ hinzu: eine Zusammenfassung in klarer Sprache je Klick. Nie automatisch, nur beim Klick aufgerufen, und sendet nur die eigene Zusammenfassung, die Gründe und die Gerätebezeichnung dieser einen Warnung oder dieses Befunds. Seit 4.6.0 trägt die Eingabe zu einer Warnung auch die eigene Beschreibung von DENIS zu jeder Adresse, die die Warnung nennt (höchstens 12): die eigene Adresse dieses Geräts, privat (und ob sie in einem von DENIS überwachten Netz liegt), gemeinsamer Adressraum (Carrier-Grade-NAT oder ein VPN), Link-Local, Loopback, Multicast, reserviert oder öffentlich, den Namen eines Geräts desselben Standorts, das das Geräteregister dafür führt, und wer die Verbindungen geöffnet hat, wenn die Regel das aufzeichnet. Dem Modell wird gesagt, diese Beschreibungen zu verwenden und eine Adresse nie extern oder öffentlich zu nennen, außer DENIS sagt, dass sie öffentlich ist. Dieselben Zeilen gehören zu dem, was die Nachfrage sendet, und zu ihrer Liste „Was gesendet wird“.
* Fügt Warnungen eine Schaltfläche „KI um eine Einschätzung bitten“ hinzu (vor 4.6.0 „Mit KI bewerten & erklären“; mit der Verhaltensanalyse des Geräts unten geteilt) und liefert den Bewertungsabschnitt: was es bedeutet, eine Einordnung (wahrscheinlich harmlos / verdächtig / Untersuchung nötig), was bei Ignorieren passieren könnte und konkrete nächste Schritte, plus die eigene Risikoschätzung der KI in klarer Sprache, neben (nie anstelle) der Schweregradstufe von DENIS. Seit 4.6.0 zeigt der Warnungsdialog Risiko, Einordnung, Begründung und die vorgeschlagenen Prüfungen, nicht das „was es bedeutet“ und „bei Ignorieren“ der KI (die eigene Anleitung von DENIS sagt beides); die Antwort enthält sie weiterhin. Nur beratend; DENIS handelt selbst nie danach. Nur beim Klick aufgerufen, sendet dieselben Warnungsdaten wie die Erklärfunktion oben. Unter der Antwort können Bearbeiter bis zu sechs Nachfragen zur selben Warnung stellen (je ein Anbieteraufruf, Antworten von höchstens 350 Token). Jede trägt dieselben Fakten wie die Bewertung plus eine gekürzte Kopie davon, die letzten Fragen und Antworten des Verlaufs und, falls die Person eine getippt hat, eine Notiz von höchstens 1000 Zeichen unter „Was ich weiß“, als ungeprüfte Behauptung gesendet, die nie den Schweregrad oder die Bewertung von DENIS ändert. Eine Liste „Was gesendet wird“ zeigt das vor jeder Frage. Das Gespräch wird nicht gespeichert; nur eine Notiz, bei der die Person „Dies auch als Notiz zur Warnung behalten“ anhakt (oder die sie mit „Nur Notiz speichern“ speichert), wird behalten, im Entscheidungsprotokoll der Warnung, für alle sichtbar, die die Warnung sehen können, und im Audit-Protokoll nach Länge, nie nach Wortlaut, festgehalten. Die Antworten der KI werden nie gespeichert. In den Nutzungszahlen unten gezählt; kein eigener Schalter.
* Fügt der Zusammenfassung im Dashboard die KI-Ansicht hinzu (ein Schalter **KI | Fakten**, KI zuerst gewählt): ein kurzer Überblick über die Warnungsaktivität des letzten Tages. Nie durch Öffnen oder Aktualisieren des Dashboards erzeugt: Ein Hintergrundauftrag erneuert ihn selbst, nur wenn seit dem letzten nennenswerte neue Warnungsaktivität war, höchstens alle paar Minuten.
* Fügt neben „Jetzt scannen“ eine Schaltfläche „DENIS fragen“ hinzu: ein Panel, das beim Wechseln der Bildschirme offen bleibt, für fünf Arten von Anfragen: nach jüngster Warnungsaktivität fragen („Was hat sich in den letzten 24 Stunden geändert?“), ein Ziel im Verkehrsverlauf jedes Geräts suchen („Hat irgendetwas mit 1.2.3.4 gesprochen?“), direkt zu einem Bildschirm oder einer Einstellungsseite springen („Bring mich zur Topologie“, „Öffne die SSO-Einstellungen“), eine Anleitungsfrage aus der echten Dokumentation beantworten lassen („Wie füge ich einen Switch hinzu?“) oder fragen, was es kann. Die KI antwortet nie aus erfundenen Fakten, ändert keine Einstellung und führt selbst keine Aktion aus: Bei einer Suche wählt sie nur, wie gesucht wird, und DENIS führt die Suche selbst aus; bei einer Anleitungsfrage beschreibt sie immer nur eine echte Dokumentationsseite. Nur aufgerufen, wenn Sie eine Frage stellen.
* Fügt Ihren regelmäßigen Berichten einen Abschnitt „KI-Sicherheitszusammenfassung“ hinzu (Einstellungen → KI-Funktionen → Sicherheitsberichte): Geräte, neue Geräte, Warnungsaktivität, offene Befunde und akzeptierte Risiken im Berichtszeitraum, in klarer Sprache. Einmal geschrieben, wenn ein Bericht erzeugt und gespeichert wird, nach seinem Zeitplan oder mit „Jetzt erzeugen“, nie nach eigenem Zeitgeber und nie bei „Einen Live-Bericht öffnen, ohne ihn zu speichern“ (dieser Link bleibt sofort und kostenlos). Scheitert der KI-Aufruf, wird der Bericht trotzdem ohne Zusammenfassung erzeugt.
* Liefert derselben Schaltfläche „Mit KI bewerten & erklären“ einen Abschnitt „Verhaltensänderung“ für Warnungen, die eine Änderung gegenüber dem eigenen etablierten Muster eines Geräts beschreiben (neues Ziel, neuer Port, ungewöhnliche Zeiten, ungewöhnliches Verkehrsvolumen): was das Gerät normalerweise tut, verglichen mit dem, was sich gerade geändert hat. Nur bei diesen Warnungsarten angeboten: DENIS hat schon entschieden, dass die Änderung bedeutsam war, bevor diese Schaltfläche erscheint. Nur beim Klick aufgerufen.
* Fügt dem Vorfalldetail-Dialog (Seite Vorfälle) eine Schaltfläche „Folgen mit KI bewerten“ hinzu: was realistisch passieren könnte, wenn dieser Vorfall ignoriert wird, plus harmlose Erklärungen und die eine Tatsache, die es klären würde. Beim Klick, je Vorfall. Die regelbasierte Priorität und der Folgentext von DENIS bleiben in jedem Fall, wie sie sind: Dies ist eine zusätzliche Meinung daneben, nie ein Ersatz. Kann API-Guthaben verbrauchen.
* Nur sinnvoll, wenn auch „Folgen von Vorfällen“ oben an ist. Schreibt dieselbe Bewertung im Hintergrund, ohne dass jemand klickt, für offene Vorfälle, die schon die Priorität „Jetzt handeln“ oder „Heute untersuchen“ haben. Höchstens einmal je Vorfall und Änderung und erst, nachdem er 5 Minuten lang keine neuen Warnungen mehr aufgenommen hat; höchstens 50 Aufrufe pro Tag über alle Vorfälle. Kann API-Guthaben verbrauchen.
* Der Hauptschalter: Solange er aus ist, ruft DENIS für keine Funktion unten je einen KI-Anbieter auf, egal was darunter eingerichtet oder aktiviert ist.
* Jede ist standardmäßig aus und ruft den obigen Anbieter nur für das auf, was darunter steht: Nichts läuft im Hintergrund, sofern die eigene Beschreibung das nicht sagt.

<!-- source-sha256: 3c7ccb0de496fe90adb5a25fcccde70c59155c988c8ef8ff8cbd605e704599a3 -->
