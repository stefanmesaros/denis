# Was eine Verbindung war: drei Stufen der Gewissheit

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/connection-protocols.md).*

*Hinzugefügt in 4.8.0.* Jede Liste der Verbindungen eines Geräts (der Abschnitt **Datenverkehr** im großen Gerätefenster,
**Netzwerk**, die Schnellseitenleiste, der *Netzwerkkontext* einer Warnung) sagt, was jede Verbindung war. Sie sagt es auf einer
von drei Stufen, und die Stufen werden nie vermischt. Diese Seite erklärt sie, die Gründe, die DENIS nennt, und was keine von ihnen
Ihnen sagen kann.

## Die drei Stufen

| Stufe | Was Sie sehen | Was es bedeutet |
|---|---|---|
| **Durch Inhalt bestätigt** | der Protokollname fett, mit der Plakette `✓ durch Inhalt bestätigt` | DENIS hat das Protokoll in den ersten Paketen der Verbindung erkannt, auf welchem Port auch immer sie lief. Nur das ist „das Protokoll“ in Filtern, Zählungen und Regeln. |
| **Port-Schätzung** | ein kursiver Satz in einem gestrichelten Rahmen: `≈ Port-Schätzung: meist Syslog` | DENIS hat den Inhalt nicht erkannt, aber die Portnummer gehört gewöhnlich zu einem Protokoll. Es ist ein Hinweis für Sie, kein Befund. Auf jedem Port kann alles laufen. |
| **Nicht entschieden** | `? Nicht entschieden`, mit dem Grund darunter | Keines von beidem: Der Inhalt wurde nicht erkannt, und der Port sagt nichts Übliches. Die Spalte **Port** zeigt den bloßen Port. |

Eine vor 4.8.0 (oder während die Protokollerkennung ausgeschaltet war) aufgezeichnete Zeile zeigt nichts in der Zelle Protokoll:
DENIS hat sie nicht beurteilt und rät nicht nachträglich.

Die Stufe steht immer in Worten. Die Zeichen (`✓ ≈ ? ⚠`), die Stärke des Namens und der Stil des Rahmens (durchgezogen,
gestrichelt, gepunktet) wiederholen sie; die Farbe allein trägt sie nie.

## Warum eine Verbindung nicht bestätigt wurde

Eine Port-Schätzung und eine Zeile „nicht entschieden“ sagen, warum keine Erkennung durch Inhalt vorliegt:

* **Die ersten Pakete wurden nicht gesehen.** Die Verbindung begann, bevor DENIS sie sah, es gab also keinen Anfang zu lesen.
* **Der Inhalt ist verschlüsselt** (innerhalb von TLS oder eines VPN) und zeigt kein eigenes Protokoll.
* **Die ersten Pakete passen zu keinem Protokoll in der Liste, die DENIS erkennt.**
* **Die ersten Pakete wurden gesehen und sind nicht das für den Port übliche Protokoll.** Beispiel: UDP 53, das nicht
  DNS ist. Der Inhalt hat bereits nein gesagt, DENIS bietet für diesen Port also keine Schätzung an. Es sagt das für
  die Ports der in 4.11.0 hinzugekommenen Protokolle (unten), und nur, wenn das Gelesene für die ganze Zeile gilt:
  eine Verbindung, über TCP von Anfang an, zwei Pakete mit gelesenem Inhalt, und keines davon sieht wie ein Teil oder
  eine seltene Form des portüblichen Protokolls aus (die zweite Hälfte einer Nachricht, die Antwort eines Servers,
  eine Antwort ohne ihre Frage). Lässt sich das nicht feststellen, bleibt die Zeile eine Port-Schätzung.

DENIS beurteilt jedes Fenster neu. Ein späteres Fenster, das Pakete gelesen hat und das Protokoll nicht ausschließen
kann, macht die Zeile wieder zu einer Port-Schätzung; ein Fenster, das nichts gelesen hat (die Verbindung lief einfach
weiter), ändert nichts. Ein Agent vor 4.11.0 hat nie nach den dort hinzugekommenen Protokollen gesucht, seine Zeilen
sagen also nur, dass die ersten Pakete zu nichts in der Liste passen. Aktualisieren Sie zuerst den Master, dann seine
Agenten: Ein Master, der älter ist als sein Agent, kennt diesen Grund nicht und zeigt keinen.

## Welches Fenster entscheidet

DENIS liest eine Verbindung in **10-Sekunden-Fenstern**, und jedes Fenster wird für sich beurteilt. Das für eine Verbindung
angezeigte Protokoll ist daher das spezifischste, das **irgendein Fenster der Verbindung genannt hat**, nicht nur das des letzten
Fensters: Eine Sitzung, die als SMTP beginnt und zu TLS aufgewertet wird, wird als SMTP angezeigt; ein in einem Fenster gesehenes
und im nächsten nicht erkanntes Protokoll bleibt erkannt. Dasselbe gilt für eine Warnung: „durch Inhalt erkannt“ bedeutet, dass
mindestens ein Fenster das gesagt hat. Ein Fenster genügt, weil ein Tunnel nur in seinen ersten Paketen zeigt, was er
ist; die späteren sind verschlüsselt. Deshalb sind die Prüfungen streng, und seit 4.11.0 wird eine wohlgeformte
DNS-Nachricht nie für ein anderes Protokoll gehalten und ein QUIC-Paket nie für FINS. Der erste Start von 4.11.0
entfernt einmalig das Protokoll, das frühere Versionen für Verbindungen auf den DNS-Ports (53, 5353) und FINS auf
anderen Ports als 9600 gespeichert hatten.

**Welche Pakete gelesen werden.** In jedem Fenster liest DENIS höchstens die **ersten zwei Pakete mit Inhalt** einer
Verbindungszeile (dasselbe Gerät, dieselbe Gegenstellenadresse, derselbe Transport und Port), höchstens 64 Bytes von jedem, und
entscheidet danach. Ein Protokoll, das sich erst ab dem dritten Paket zeigt, wird in diesem Fenster nicht erkannt. Wird eine
Schnittstelle von mehreren Mitschnitt-Workern gelesen (`--capture-workers`), sind die zwei Pakete die ersten zwei der Zeile **nach
Mitschnittzeit über alle Worker**, die Antwort ist also dieselbe wie mit einem Worker, wie auch immer die Pakete der Zeile verteilt
waren (durch einen Test über zufällige Verteilungen derselben Pakete auf 1, 2 und 4 Worker verifiziert). Das gilt, solange die
Zeitstempel der Worker vergleichbar sind: Die Uhr eines Workers geht nie zurück, und ein Frame, der einen Worker nach einer
Leerlaufphase mehr als eine Sekunde verspätet erreicht, kann später gestempelt werden, als er mitgeschnitten wurde, sodass in diesem
seltenen Fall die Reihenfolge über die Worker hinweg von der auf der Leitung abweichen kann (beste Vermutung: Dafür braucht es einen
Rückstau von mehr als einer Sekunde direkt nach einer untätigen Leitung). Eine Ausnahme: Zwei Pakete der Zeile, die auf
verschiedenen Workern mit derselben Mikrosekunde gestempelt sind, werden in fester Reihenfolge genommen (ein erkanntes Protokoll
zuerst), was von der Reihenfolge abweichen kann, in der ein Worker sie gelesen hätte.

## Der Servername, eingepackte Ports und Widersprüche

* Bei TLS und QUIC wird der **Servername** (SNI) in einer zweiten Zeile angezeigt, wenn das Hello einen trug: `Servername:
  mail.example.com`. Eine TLS-Zeile ohne ihn zeigt „Servername nicht erfasst.“
* Auf einem Port, der gewöhnlich ein Protokoll **innerhalb von TLS** trägt (993 IMAP, 995 POP3, 465 SMTP, 636 LDAP, 853 DNS, 8883
  MQTT, 990 FTP), fügt eine bestätigte TLS-Zeile hinzu: *Port 993 trägt meist IMAP innerhalb von TLS; DENIS sieht nur das TLS.*
* Liegt ein bestätigtes Protokoll auf einem dafür unüblichen Port, sagt eine Zeile das in einfachen Worten: *SSH auf Port 2222.
  SSH läuft meist auf Port 22.* oder, wenn der Port gewöhnlich ein anderes Protokoll trägt, *OpenVPN auf Port 443. Port 443 trägt
  meist HTTPS; der Inhalt war OpenVPN.* Diese Zeile ist keine Warnung; die Regel
  [`protocol_on_unusual_port`](detection-rules.md#protocol_on_unusual_port-ein-bekannter-dienst-auf-einem-ungewöhnlichen-port-braucht---flows)
  löst eine aus.

## Das Tag „(Port-Schätzung)“ in Warnungen und Benachrichtigungen

Ein Titel, Satz oder eine Benachrichtigung einer Warnung, die ein **allein vom Port** bekanntes Protokoll nennt, trägt direkt
hinter dem Namen das kurze Tag **(Port-Schätzung)**, zum Beispiel *on tcp/3389, rdp (Port-Schätzung)*. Ein durch Inhalt erkanntes
Protokoll hat kein Tag. Das Tag wird in der Sprache der Konsole angezeigt.

Welche Regeln ein Protokoll überhaupt nach Port benennen dürfen:

* Die Regeln, bei denen der **Port selbst das Risiko** ist, tun es, und immer mit dem Tag: `inbound_from_public`,
  `inbound_bruteforce` und `inbound_new_country` nennen den Dienst des Ports, den eine Verbindung erreicht hat.
* Die Regeln, die den **Inhalt** brauchen, tun es nie: `protocol_on_unusual_port`, `cleartext_protocol_in_use` und
  `risky_protocol_to_internet` lösen nur bei einem durch Inhalt erkannten Protokoll aus, und eine Verbindung ohne Entscheidung
  wird von ihnen nie beurteilt.
* `vpn_tunnel_start`, `remote_access_tool` und `ot_remote_access_path` (4.10.0) lesen beides: Ein durch Inhalt erkannter Tunnel
  oder ein solches Werkzeug zählt auf jedem Port und sagt „nach Inhalt“; ein Treffer allein nach Port ist eine Port-Schätzung, die
  „Port-Schätzung, Inhalt nicht gesehen“ sagt (oder „(Port-Schätzung)“ oder dass der Inhalt gelesen wurde und zu nichts passt) und
  niedriger bewertet wird, wo die Regel das sagt; und ein Porttreffer, dessen erste Pakete gelesen wurden und ein anderes Protokoll
  sind, löst keine Warnung aus, ebenso wenig der Port eines Werkzeugs mit Signatur nach bester Vermutung, dessen erste Pakete
  gelesen wurden und nicht das Werkzeug sind. „Keine Zuordnung“ zählt nur von einem Programm, das die Signatur trägt:
  Aktualisieren Sie die Agenten für die Inhaltsprüfungen der neuen Protokolle. Siehe
  [Erkennungsregeln](detection-rules.md).

### Die Tags, die sagen, worauf eine Warnung beruht (4.10.0)

Die Warnungen von `vpn_tunnel_start`, `remote_access_tool` und `ot_remote_access_path` beenden ihren Satz mit einem Tag, das sagt,
woher DENIS es weiß. Die Konsole zeigt jedes Tag in ihrer eigenen Sprache, auch in Listen, Benachrichtigungen und der
Vorfallansicht:

| Tag | Bedeutung |
|---|---|
| (erkannt am Namen) | das Gerät hat einen Namen des Werkzeugs nachgeschlagen, oder der Servername des Werkzeugs wurde in der Verbindung gelesen |
| (erkannt am Inhalt), (nach Inhalt) | die ersten Pakete der Verbindung sind das Protokoll des Werkzeugs oder des Tunnels |
| (am Inhalt erkannt, beste Vermutung), (nach Inhalt, beste Vermutung) | die ersten Pakete passen zu einer Signatur, die eine beste Vermutung ist |
| (nach IP-Protokollnummer) | GRE oder ESP: Die Protokollnummer legt die Art fest |
| (Port-Schätzung, Inhalt nicht gesehen), (nach Port, Inhalt nicht gesehen) | nur die Portnummer; der Inhalt wurde nicht gelesen |
| (Port-Schätzung: der Inhalt ist TLS), (Port-Schätzung: der Inhalt ist HTTP) | der Inhalt wurde gelesen und ist TLS oder HTTP, wie das Werkzeug es auf seinem Port verwendet; er nennt das Werkzeug nicht |
| (Port-Schätzung: vielleicht wurde nicht jede Verbindung gelesen), (by port, perhaps not every connection was read) | der gelesene Inhalt ist nicht das Werkzeug, aber das Gerät hatte zu der Zeit mehr als eine Verbindung zu dieser Adresse und diesem Port (oder der Agent, älter als 4.10.0, sagt es nicht), eine andere könnte also das Werkzeug sein |
| (Port-Schätzung: der Inhalt passt zu keinem Protokoll, das DENIS kennt), (by port, the content matches no protocol DENIS knows) | die ersten Pakete wurden gelesen und passen zu nichts; allein der Port nennt das Werkzeug (ein Werkzeug ohne Signatur, ein UDP-Strom, dessen Anfang verpasst worden sein kann, oder ein Agent älter als 4.10.0, der die Signatur nicht trägt) |

Im Warnungsdialog gibt die Zeile **Erkannt durch** den Satz hinter dem Tag: den nachgeschlagenen Namen oder den vorgelegten
Servernamen; den Inhalt des Verkehrs (die ersten Pakete sind *X*); die IP-Protokollnummer; oder „Nur die Portnummer“ mit dem Grund,
warum der Inhalt nicht gesehen wurde. Eine Aussage nach Name, Inhalt oder Protokollnummer wird mit durchgezogenem Rahmen und einem
Häkchen gezeichnet. Eine Port-Schätzung und eine Übereinstimmung mit einer Signatur nach bester Vermutung werden mit gestricheltem
Rahmen und dem Zeichen ≈ kursiv gezeichnet, und die Zeile fügt hinzu, was sie bestätigen würde (eine Abfrage des Werkzeugnamens
durch das Gerät oder die ersten Pakete einer neuen Verbindung). Die Worte sagen es auch, es hängt also nicht von der Farbe ab. Eine
vor 4.10.0 geschriebene Warnung hat keine Zeile, außer einer Warnung von `remote_access_tool`, die aus dem Feld, das sie immer
hatte, „ein vom Gerät nachgeschlagener Name“ oder „nur die Portnummer“ sagt.

## Fernzugriff, Tunnel und Peer-to-Peer-Medien (4.10.0)

DENIS 4.10.0 erkennt diese auch am Inhalt der ersten Pakete. Sie werden nur geprüft, wenn keines der obigen Protokolle auf das
Paket passte, eine zuvor erkannte Verbindung behält also ihre Antwort. *Beleg:* **dokumentiert** = der Aufbau ist durch die
Spezifikation des Protokolls oder den eigenen Quellcode des Programms festgelegt; **beste Vermutung** = aus öffentlichen
Beschreibungen (Regeln der Angriffserkennung, Open-Source-Klassifizierer für Verkehr) gebaut und noch nicht an echtem Verkehr
geprüft. Eine beste Vermutung hat kein Etikett und ist nicht ausgeschaltet, aber `remote_access_tool` bewertet ein dadurch
erkanntes Werkzeug als Schätzung („am Inhalt erkannt, beste Vermutung“). Eine Übereinstimmung nach bester Vermutung lässt DENIS
nie die Warnung eines **anderen** Werkzeugs fallen, aber der Port eines Werkzeugs, dessen eigene Signatur eine beste Vermutung ist
(TeamViewer, RustDesk, NetSupport), löst keine Warnung aus, wenn seine ersten Pakete gelesen wurden und nicht das Werkzeug sind:
Ein echter TeamViewer, dessen erste Pakete von der Signatur abweichen, wird dann übersehen, bis ein Labormitschnitt ihn bestätigt
oder korrigiert. Die ersten Pakete von 39 öffentlichen Mitschnitten (dem Testkorpus des Projekts) wurden gegen diese Signaturen
geprüft: Die dokumentierten passten, wo erwartet. Ein Labormitschnitt von TeamViewer 15.85.3 zeigte einen Header, den keine
öffentliche Beschreibung aufführt (`11 30 ...`); die Signatur liest ihn nun, und die öffentliche Form `17 24` bleibt für ältere
Versionen. Nur dieser Header über TCP ist verifiziert; andere Versionen und UDP nicht. Von RustDesk oder NetSupport gab es keinen
öffentlichen Mitschnitt.

| Protokoll (`protocol`-ID) | Was geprüft wird | Wo | Beleg |
|---|---|---|---|
| VNC (`vnc`) | das 12-Byte-Versionsbanner `RFB xxx.yyy`, das der Server zuerst sendet und der Client wiederholt | TCP, jeder Port | dokumentiert (RFC 6143) |
| RDP über UDP (`rdp`, dieselbe ID wie RDP über TCP) | das SYN-Datagramm des Clients: vier `FF`-Bytes, das SYN-Flag ohne ACK, zwei MTU-Werte von 1132 bis 1232 und das Datagramm auf den kleineren aufgefüllt | UDP, jeder Port | dokumentiert (Microsoft MS-RDPEUDP) |
| L2TP (`l2tp`) | die Anfrage der Steuerverbindung: Version 2, Tunnel und Sitzung 0, der Nachrichtentyp zuerst; auf UDP 1701 jede Nachricht (4.10.1), Steuerung und Daten, von Version 2 und von Version 3 | UDP, jeder Port | dokumentiert (RFC 2661, RFC 3931) |
| PPTP (`pptp`) | Anfrage oder Antwort der Steuerverbindung: 156 Bytes, das Magic Cookie, Version 1.0 | TCP, jeder Port | dokumentiert (RFC 2637) |
| STUN (`stun`) | das Magic Cookie und eine zum Paket passende Länge; über TCP auch hinter der Zwei-Byte-Länge, die Peer-to-Peer-Verbindungen (ICE) voranstellen, die zur Nachricht passen muss | UDP und TCP, jeder Port | dokumentiert (RFC 8489; RFC 4571 und RFC 6544 für die vorangestellte Länge) |
| DTLS (`dtls`) | ein ClientHello-Record von DTLS 1.0, 1.2 oder 1.3 in Epoche 0; auch der Version `01 00` von vor dem Standard (OpenSSL 0.9.8, Cisco AnyConnect), in einem Stück, das seinen Record füllt | UDP, jeder Port | dokumentiert (RFC 6347, RFC 9147; `01 00`: der Quellcode von OpenSSL und openconnect) |
| OpenVPN mit tls-crypt-v2 (`openvpn`, dieselbe ID wie vor 4.10.0) | die erste Nachricht des Clients, wenn er frühe Aushandlung ankündigt: Nachrichtentyp 10, Schlüssel 0 und die Paketnummer `0F 00 00 01` (OpenVPN 2.6 und neuer, OpenVPN 3) oder `0A 01 00 01` (Entwicklungsversionen vor 2.6) mit einer Zeit nach der Sitzungs-ID. Die erste Nachricht des Clients mit tls-crypt und mit tls-crypt-v2 vor 2.6 trägt die Nummer 1 und wurde zuvor erkannt | UDP und TCP, jeder Port | dokumentiert (Quellcode von OpenVPN). Der öffentliche Mitschnitt zeigt nur die Entwicklungsform; eine Version 2.6 oder neuer ist noch nicht an einem Mitschnitt geprüft |
| RustDesk (`rustdesk`) | ein Client, der sich bei seinem Rendezvous-Server registriert (UDP), oder der Schlüsselaustausch des Rendezvous-Servers und der NAT-Test (TCP) | UDP und TCP, jeder Port | im Quellcode des Programms dokumentiert, noch nicht an einem Mitschnitt geprüft: als beste Vermutung behandelt |
| TeamViewer (`teamviewer`) | über TCP: der in den eigenen Labormitschnitten des Projekts gesehene 24-Byte-Header (`11 30`, ein Null-Byte und die Headerlänge `18 00 00 00` bei Versatz 20) oder die zwei Bytes `17 24` öffentlicher Beschreibungen; über UDP: zwei feste Bytes bei Versatz 11 | TCP und UDP **nur 5938** (Zufallsdaten dort passen etwa 1 zu 2^56 zum Header, zu den alten zwei Bytes etwa 1 zu 65.000) | **TCP-Header: verifiziert** auf TeamViewer 15.85.3 (zwei Mitschnitte vom 2026-12-22, ein Mac und ein Telefon; nur diese Version); `17 24` und UDP: beste Vermutung |
| NetSupport Manager (`netsupport`) | eine HTTP-POST-Anfrage, deren zweite Zeile der Header `User-Agent: NetSupport Manager/` ist, oder eine Gateway-Antwort, deren zweite Zeile `Server: NetSupport Gateway/` ist | TCP, jeder Port; sonst ist die Verbindung HTTP | beste Vermutung |

STUN und DTLS sind keine Werkzeuge oder Tunnel: Sie nennen auf der Seite Datenverkehr Peer-to-Peer-Medien (Kameras, Anrufe,
WebRTC) und die UDP-Form mancher VPNs, und keine Regel löst für sie eine Warnung aus. Auf dem Port eines Werkzeugs oder Tunnels
zählen sie als „anderes Protokoll“: UDP 5938, das sich als STUN erweist, ist nicht TeamViewer.

**Was nicht erkannt wird, klar gesagt:**

* **AnyDesk**: läuft über TLS. Der Name des Werkzeugs steht in seinem TLS-Hello (der ALPN-Wert), aber jenseits der 64 Bytes, die
  DENIS liest (bei Byte 270 im öffentlichen Mitschnitt und nur in einer seiner vier Verbindungen). Das Zertifikat des Clients trägt
  den Namen ebenfalls, aber in einem späteren Paket, wenn die Verbindung bereits als TLS erkannt ist und nicht mehr gelesen wird;
  TLS 1.3 verschlüsselt es. AnyDesk ist hier also TLS und wird an dem Namen erkannt, den das Gerät nachgeschlagen hat, oder als
  Schätzung an seinem Port.
* **Splashtop und ScreenConnect**: TLS oder ihr eigenes verschlüsseltes Protokoll ohne öffentliche Beschreibung. Nur nach Name und
  Port.
* **TeamViewer außerhalb von Port 5938** (auf 443 ist es TLS, sein HTTP-Ausweichweg hat keine öffentliche Beschreibung) und der
  **eigene Transport von NetSupport** auf Port 5405: nur nach Name und Port.
* **SSH-Tunnel** (`-R`, `-L`, `-D`): Die Anfrage steckt in der Verschlüsselung; die Verbindung ist SSH.
* **Alles innerhalb von TLS**: SSL-VPNs (SSTP, AnyConnect, FortiClient SSL) und jedes Werkzeug, das über Port 443 erreicht wird,
  wenn sein eigener Port gesperrt ist. Klassisches STUN ohne das Magic Cookie (RFC 3489) und L2TP Version 3 auf einem anderen Port als 1701 werden ebenfalls nicht
  erkannt; L2TP wird fast immer innerhalb von IPsec getragen, wo nur IKE und ESP gesehen werden.
* **Eine über zwei Pakete verteilte Nachricht**: Jedes Paket wird für sich gelesen, sodass eine erste Nachricht, die in zwei
  TCP-Segmenten ankommt, nicht entschieden bleibt (ab 4.11.0 werden MySQL und PostgreSQL erkannt, wenn das erste
  Segment genug davon enthält).
* **NetSupport hinter einer langen Anfragezeile**: Nennt die Anfrage eine vollständige Adresse (`POST http://.../`), liegt der
  Header User-Agent jenseits der gelesenen 64 Bytes, und die Verbindung bleibt HTTP; auf NetSupports Port 5405 ist das eine
  Port-Schätzung, die sagt, dass der Inhalt HTTP ist.
* **Varianten der dokumentierten Formen** (in 4.10.0 nur die Dokumentation): WireGuard-Varianten, die die reservierten Bytes
  verwenden (beste Vermutung: Cloudflare WARP), werden nicht erkannt.

## Namen, Datenbanken, SOCKS und RADIUS (4.11.0)

Bis 4.11.0 waren das Port-Schätzungen. DENIS erkennt sie jetzt am Inhalt der ersten Pakete, auch zwischen zweien Ihrer
eigenen Geräte, wenn die Ost-West-Erfassung an ist (ab 4.11.0 wird der Verkehr zwischen Ihren Geräten auf jedes
Protokoll gelesen, das DENIS erkennt, nicht nur auf diese). Alles davon ist **dokumentiert** (der Aufbau ist durch die
genannten Spezifikationen festgelegt) und mit danach gebauten Paketen getestet, noch nicht mit Mitschnitten echten
Verkehrs.

| Protokoll (`protocol`-ID) | Was geprüft wird | Wo |
|---|---|---|
| DNS (`dns`) | der ganze Kopf (Operation, reserviertes Bit, was eine Anfrage auf null lassen muss, Anzahlen, die zur Länge passen), eine Frage, deren Name eine Kette von Labels ist, ein zugewiesener Typ und eine zugewiesene Klasse; über TCP hinter der Länge aus zwei Byte | UDP und TCP, jeder Port (RFC 1035) |
| mDNS (`mdns`) | derselbe Kopf, wie Multicast-DNS ihn füllt | nur UDP 5353; dieselbe Nachricht anderswo ist DNS (RFC 6762) |
| LLMNR (`llmnr`) | dasselbe, mit den eigenen Flags von LLMNR | nur Port 5355; anderswo ist es DNS (RFC 4795) |
| NetBIOS-Namen (`netbios-ns`) | ein Name aus 32 Buchstaben von A bis P, mit Typ und Klasse des Namensdienstes | UDP, jeder Port (RFC 1002) |
| MySQL und MariaDB (`mysql`) | die Begrüßung oder Ablehnung des Servers oder die Antwort des Clients darauf, mit einer passenden Länge; eine Nachricht, die im nächsten Segment weitergeht, zählt, wenn das erste sie erkennen lässt (die Version und die festen Bytes) | TCP, jeder Port |
| PostgreSQL (`postgresql`) | die erste Nachricht des Clients: Start (eine Liste von Namen und Werten; ihr erster Name genügt, wenn die Nachricht im nächsten Segment weitergeht), Anfrage nach TLS oder GSSAPI, Abbruch. Andere Datenbanken, die das Protokoll von PostgreSQL sprechen, heißen ebenfalls PostgreSQL | TCP, jeder Port |
| SOCKS (`socks`) | eine Anfrage, die einen Host benennt (Versionen 4a und 5), mit genauer Länge | TCP, jeder Port (RFC 1928) |
| SOCKS, seine kurzen Nachrichten | die Begrüßung, die Auswahl des Servers, eine Anfrage nach einer Adresse | nur TCP **1080** |
| RADIUS (`radius`) | der Code, eine Länge gleich dem Paket (auf den eigenen Ports darf Füllung folgen) und Attribute, die bis zu dessen Ende führen; außerhalb seiner Ports mindestens zwei bekannte Attribute der richtigen Größe | UDP, jeder Port (RFC 2865, 2866, 5176) |

**Was sich nicht feststellen lässt:**

* **Verschlüsseltes DNS.** DNS über TLS ist TLS; auf Port 853 ergänzt DENIS, dass der Port üblicherweise DNS innerhalb
  von TLS ist. DNS über HTTPS lässt sich von anderem Webverkehr nicht unterscheiden, und DNS über QUIC ist QUIC.
* **SOCKS auf einem anderen Port als 1080, wenn die Anfrage eine Adresse nennt.** Die ersten drei Bytes fast jeder
  SOCKS-5-Verbindung (`05 01 00`) sind zu wenig, um sie von anderem Verkehr zu unterscheiden. Ein Proxy auf einem
  anderen Port wird daher nur erkannt, wenn eines der ersten zwei gelesenen Pakete nach einem Hostnamen fragt; meist
  sind die Begrüßung und die Auswahl die ersten zwei, ein solcher Proxy bleibt also meist nicht entschieden.
* **Multicast und Broadcast.** Die Seite Datenverkehr listet Verbindungen zwischen zwei Enden. Eine mDNS- oder
  LLMNR-Frage an ihre Multicast-Adresse oder eine NetBIOS-Frage an alle hat kein anderes Ende und ergibt keine Zeile;
  die Namen in solchen Paketen werden weiterhin genutzt, um [das Gerät zu identifizieren](concepts.md). mDNS, LLMNR
  und NetBIOS-Namen erscheinen auf der Seite Datenverkehr nur, wenn sie an eine einzelne Adresse gesendet werden,
  meistens als Antwort.
* **Eine Datenbankverbindung, die begann, bevor DENIS sie sah**, und MySQL oder PostgreSQL innerhalb von TLS ab dem
  ersten Byte.

**Was sich nicht geändert hat.** Für diese Protokolle kam keine Warnregel hinzu, und keine liest sie (BitTorrent,
unten, hat eine). Die Namen in [Passive DNS](passive-dns.md) werden weiterhin nur von UDP-Port 53 gelesen: DNS auf
einem anderen Port erscheint auf der Seite Datenverkehr als DNS, aber seine Namen werden nicht gespeichert, und die
Regeln zu Namen sehen sie nicht. Wie bei jedem anderen Protokoll, das an einer dokumentierten Signatur erkannt wird,
löst der Port eines Werkzeugs oder Tunnels, dessen Inhalt eines von diesen ist, keine Warnung für das Werkzeug aus,
und ein aus dem Internet erreichter Industrieport, dessen Inhalt eines von diesen ist, wird niedrig bewertet (35) und
sagt, was der Inhalt ist. Aktualisieren Sie auch die Agenten: Ein älterer Agent erkennt diese Protokolle nicht, und
seine Zeilen bleiben Port-Schätzungen.

## BitTorrent (4.11.0)

| Was erkannt wird (`protocol`-ID `bittorrent`) | Was geprüft wird | Wo | Beleg |
|---|---|---|---|
| der Beginn einer Verbindung zwischen zwei Peers | die Länge 19 und die Worte `BitTorrent protocol` | TCP, jeder Port; UDP, wenn das erste uTP-Datenpaket sie trägt, auch hinter den Erweiterungen von uTP | dokumentiert (BEP 3, BEP 29) |
| eine Nachricht der DHT | ein bencodiertes Wörterbuch, das mit der 20 Byte langen ID des Knotens beginnt, mit Platz für die Felder, die jede Nachricht hat und die da sein müssen, wenn das ganze Paket gelesen wurde | UDP, jeder Port | dokumentiert (BEP 5) |
| die erste Anfrage an einen UDP-Tracker | die feste Verbindungsnummer und die Aktion 0 | UDP, jeder Port | dokumentiert (BEP 15) |

* **Verschlüsseltes BitTorrent lässt sich nicht erkennen.** Mit Protokollverschlüsselung sieht jedes Byte vom ersten
  an zufällig aus. DENIS lässt eine solche Verbindung nicht entschieden und rät nie. Die meisten Programme
  verschlüsseln, wenn die Gegenseite es kann.
* **Die übrigen uTP-Pakete** (die Eröffnung, Bestätigungen) enthalten eine Version, einen Typ und Zähler, zu wenig, um
  sie von anderem Verkehr zu unterscheiden. Sie bleiben nicht entschieden.
* **HTTP-Tracker** sind HTTP oder TLS.

Die Regel [`bittorrent_use`](detection-rules.md#bittorrent_use-bittorrent-wird-im-netzwerk-verwendet-braucht---flows)
kann Ihnen sagen, welche Geräte es verwenden. Sie ist aus, bis Sie sie einschalten. Die Bezeichnung auf der Seite
Datenverkehr sagt, was die Verbindung trug, wer auch immer es gesendet hat; die Regel zählt nur, was das Gerät selbst
gesendet hat.

## Die Tabelle Datenverkehr

**Letzte Verbindungen** (die Liste, die *Letzte Ziele* hieß) hat je Gegenseite, Transport und Dienstport eine Zeile, die neueste
zuerst. Darüber liegen Filter-Chips: **Alle**, je ein Chip für jedes durch Inhalt bestätigte Protokoll (mit seiner Anzahl) und
zwei gestrichelte Chips, **≈ Port-Schätzung** und **? Nicht entschieden**. Eine Port-Schätzung erzeugt nie einen Protokoll-Chip,
außer Sie haken *Protokoll-Filter schließen Port-Schätzungen ein* an, und selbst dann behält die Zeile ihre Schätzungsform.
*Protokoll und Port passen nicht zusammen* behält die Zeilen mit der oben beschriebenen Zeile. Die Spalten lassen sich sortieren.
**Was bedeuten die Bezeichnungen?** öffnet die drei Formen mit je einem Satz. Die Zeile unter der Tabelle zählt, was angezeigt
wird: *8 von 8 Verbindungen angezeigt: 5 durch Inhalt bestätigt, 3 Port-Schätzungen, 0 nicht entschieden.* Auf einem Telefon ist
jede Zeile ein Block, mit einer geschriebenen Beschriftung je Zahl.

## Was nichts davon Ihnen sagen kann

* Was **innerhalb** von TLS, SSH oder einem VPN ist. SFTP wird als SSH angezeigt; FTPS, IMAPS und dergleichen als TLS.
* Ein Tunnel innerhalb von TLS auf Port 443 sieht wie HTTPS aus.
* Eine **Port-Schätzung ist eine Schätzung**. DENIS zählt sie nie als Protokoll, und keine Regel, die den Inhalt braucht, liest
  sie.
* **Wer die Verbindung geöffnet hat**, ist eine eigene Beschriftung (*Von diesem Gerät geöffnet / Von der Gegenstelle geöffnet*)
  mit eigener Grundlage.
* Ein Protokoll, für das DENIS keine Erkennung hat (zum Beispiel Syslog, SSDP), kann immer nur eine Port-Schätzung sein. Die
  Fernzugriffswerkzeuge und Tunnel, die DENIS nicht am Inhalt sehen kann, stehen im Abschnitt oben.

Die Ports einer Schätzung stammen aus einer mit DENIS ausgelieferten Tabelle (`src/port_table/ports.tsv`, erzeugt aus der
IANA-Registry für Dienstnamen und den eigenen Dokumenten der Industrieprotokolle); DENIS lädt sie nie herunter, und jede Zeile
sagt, ob sie gegen die Registry geprüft wurde (*dokumentiert*) oder nicht (*beste Vermutung*).

## In der API

Alle Felder sind optional und fehlen in einer Antwort von vor 4.8.0:

| Feld | Bedeutung |
|---|---|
| `protocol` | die Katalog-ID (`ssh`, `tls`, `modbus` …), **nur** wenn durch Inhalt erkannt |
| `protocol_basis` | `content`, genau dann, wenn `protocol` vorhanden ist |
| `port_guess` | der Dienst, den der Port gewöhnlich trägt, nur wenn kein Protokoll erkannt wurde; nie in `protocol` kopiert |
| `transport`, `port` | der Dienstport der Zeile |
| `protocol_why` | warum es kein Protokoll gibt, nur bei einer Zeile ohne eines: `started` (die Verbindung begann, bevor DENIS sie sah: TCP-Segmente der Zeile liefen im Fenster durch und keines davon war ein SYN, es wurde also keine Verbindung der Zeile beim Öffnen gesehen), `notlisted` (die ersten Pakete wurden gelesen und passen zu keinem Protokoll der Liste), `notusual` (4.11.0: dasselbe, und sie sind auch nicht das für den Port übliche Protokoll; `port_guess` fehlt dann), `off` (die Erkennung war ausgeschaltet oder pausiert, während der Verkehr lief), `encrypted` (der Inhalt ist verschlüsselt und zeigt kein eigenes Protokoll; die Konsole kennt es, DENIS schreibt es noch nicht). Ein Leser ignoriert einen Code, den er nicht kennt. Fehlt, wenn nichts es erklärt (eine Verbindung nur aus Bestätigungen) |
| `services` | bei einem Baseline-Ziel: bis zu 4 Dienste dieser Adresse, der neueste zuerst, jeder mit den Feldern oben, `last_seen` und `bytes` |

**Servername (`sni`).** Die Konsole zeigt den TLS-Servernamen, wenn eine Zeile einen trägt, aber DENIS schreibt ihn nicht. Der
Name liegt jenseits der ersten 64 Bytes eines Pakets, die die Erkennung liest (die einzige je Verbindung behaltene Nutzlast), und
die Namenserfassung der Bedrohungslisten liest ihn nur für einen Treffer und speichert bewusst nichts. Eine TLS-Zeile sagt daher
vorerst „Servername nicht erfasst“.

Eine Zielzeile von `GET /api/assets/{id}/baseline`, eine Beziehungszeile einer Investigate-Antwort und eine industrielle
Konversation tragen sie. Eine von den drei Protokollregeln geschriebene Warnung hat `basis`, `protocol`, `port` und `transport` in
ihren `raw_details`; eine Warnung der Regeln für eingehende Verbindungen hat `service` und `service_basis: "port"`. Nutzlastbytes
erscheinen nie in der API oder den Protokollen.

**Größe einer Baseline-Zeile (gemessen).** Die Dienste machen die Baseline-Zeile eines Geräts größer. Die schlimmste Zeile, die die
Grenzen erlauben (2.000 Ziele je Adressfamilie, das Standard-`max_destinations`, jedes mit 4 Diensten, die alle ein Protokoll
tragen), ist etwa 2,3 MB JSON groß (mit 8 Diensten waren es 3,8 MB), gegenüber etwa 0,74 MB ohne Dienste; ein Test hält sie unter
2,4 MB fest (`model::tests::the_worst_baseline_row_with_services_is_bounded`). Die Zeile wird jedes Mal neu geschrieben, wenn sich
die Baseline geändert hat, sodass ein ausgelasteter Server, der diese Grenzen wirklich erreicht, je Flush ein paar MB schreibt.
Typische Geräte haben weit weniger Ziele und Dienste.

<!-- source-sha256: 3667438f39f54c2d96ce4d89417625d00b98cdae806b020c5414338ec1c45268 -->
