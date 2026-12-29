# Sicherheitswerkzeuge, die DENIS melden könnten

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/security-tools.md).*

DENIS findet Geräte durch Mithören und, sofern Sie es nicht anders sagen, durch Nachfragen. Das Nachfragen sieht für ein
Intrusion-Detection- oder -Prevention-System (IDS/IPS), ein Endpunktschutzprodukt (EDR/Antivirus mit Netzwerkmodul) oder
eine Firewall mit Bedrohungsabwehr wie der erste Schritt eines Angriffs aus: Ein Rechner spricht viele Adressen und viele
Ports an. Läuft ein solches Werkzeug auf dem DENIS-Server oder sitzt es zwischen ihm und den Geräten, kann es eine Warnung
„Port-Scan“ oder „ARP“ über DENIS auslösen. Diese Seite sagt, was die Erkennung an die Geräte Ihres Netzwerks sendet, und nennt, was DENIS sonst sendet, damit Sie die Warnung erkennen, sie
bewusst zulassen oder verringern können.

## Was DENIS sendet

Alles in der Tabelle wird nur vom DENIS-Server gesendet. Die Sweeps gehen an Hosts im **eigenen Subnetz der Hauptschnittstelle**
(Geräte, die auf einem Spiegelport oder in einem anderen überwachten Netz gesehen werden, werden nie durchlaufen). Die eine
Ausnahme ist ein einzelnes bekanntes Gerät, das auf Anforderung erneut gescannt wird (**Erneut scannen**, eine Bestätigung
der Behebung, eine erneute Risikoprüfung, die Überprüfung einer Aufgabe): Es wird, wo auch immer es ist, auf Ports gescannt
und bei ausbleibender Antwort angepingt, soweit die Schalter für Portscan und Ping seines Netzes es erlauben, und nie, wenn
es industriell ist. Mit `--passive-only` wird nichts davon gesendet, und im OT-Profil auch nicht, sofern nicht
`--active` angegeben ist.

| Was | Wann | Detail |
|---|---|---|
| ARP-Sweep | alle 300 s (`--sweep-interval`, mindestens 30 s) | ein ARP-„who-has“ für jede Adresse des Subnetzes (bis zu 1.022 Hosts, ein /22; bei einem größeren Netz nur das eigene /24 von DENIS), zwei Durchläufe, im Abstand von 2 ms (50 ms im OT-Profil) |
| Ping (ICMP-Echo) | jeder Sweep, sofern der Ping nicht ausgeschaltet ist | eine Echo-Anfrage an jeden Host, der auf den ARP-Sweep geantwortet hat, 800 ms Zeitlimit |
| TCP-Portscan | je Host höchstens einmal pro 1.800 s (`--rescan-interval`), und für jeden Host, wenn jemand **Jetzt scannen** drückt (`POST /api/scan`); nie, während der Portscan ausgeschaltet ist | ein schlichter TCP-Connect (vollständiger Handshake, kein halb offener SYN-Scan) zu jedem von 81 gängigen Ports (die Liste in `SCAN_PORTS`, `src/fingerprint.rs`), bis zu 64 Verbindungen gleichzeitig, je 800 ms Zeitlimit |
| Banner-Abrufe | nach dem Portscan, auf als offen gefundenen Ports (also nie, während der Portscan aus ist) | eine Verbindung zu jedem der als offen gefundenen Ports 21, 22, 25, 80, 8000, 8080 und 8888 (Begrüßung oder HTTP-Header lesen); die Ports 23, 445, 1433 und 3306 (Telnet, SMB, MSSQL, MySQL/MariaDB) ebenso, außer mit `--no-extended-banners`. SMB und MSSQL senden eine kurze feste Aushandlung (nichts wird authentifiziert) |
| Zertifikats- und Webseitenprobe | **standardmäßig aus**; eingeschaltet alle 24 h oder 7 Tage | TLS-Handshakes (plus zwei kurze Prüfungen, ob der Server noch alte TLS-Versionen oder schwache Chiffren akzeptiert, und eine weitere, wenn kein Zertifikat gelesen wurde) und ein `GET /` auf Ports, die der Portscan schon offen gefunden hat; höchstens 8 Geräte gleichzeitig |
| IPv6-Erkennung | nur mit `--ipv6` | eine All-Nodes-Echo-Anfrage und höchstens 1.024 getaktete Neighbor Solicitations je Sweep, nur link-lokal |

**Nur was Sie selbst einrichten, sendet mehr**, auch mit `--passive-only`: das Auslesen der von Ihnen hinzugefügten Switches (SNMP, UDP 161),
die [Dienstprüfungen](service-checks.md) und der Verbindungsstabilitätstest sowie die Anfragen an die Firewalls, Controller und Cloud-Dienste,
die Sie verbunden haben. Jede geht nur an die Adresse, die Sie eingegeben haben.

Es gibt keinen Exploit, kein Passwortraten und kein Prüfen auf Schwachstellen. „Schwachstellen“ in DENIS ergeben sich aus dem
Vergleich von Bannern und Ports, die es schon gelesen hat, mit eigenen Daten oder aus dem Import der Ergebnisse eines
Scanners; beides sendet nichts Zusätzliches an die Geräte.

Industriegeräte (OT) werden nie angepingt, auf Ports gescannt oder auf Banner gelesen, in keinem Profil. Ein Gerät gilt als
industriell, wenn DENIS es so erkannt hat oder wenn ein Administrator in seinem Registereintrag einen Industrietyp gesetzt
hat (ab 4.6.2; ein nur von einem entfernten Agenten gesehenes Gerät ist durch das geschützt, was der Agent erkennt).

## Warum ein Sicherheitswerkzeug reagieren kann

* **Portscan.** Eine Scan-Erkennung zählt, wie viele verschiedene Ports (oder Hosts) eine Quelle in kurzer Zeit berührt.
  Dass der DENIS-Server in einem Sweep zu 81 Ports auf jedem von vielen Hosts Verbindungen aufbaut, überschreitet diese
  Schwellen zwangsläufig. Weil DENIS den Handshake vollendet und dann liest oder die Verbindung schließt, sieht es wie ein
  Connect-Scan aus.
* **ARP.** Eine ARP-Anfrage für jede Adresse des Subnetzes von einem Host sieht für Werkzeuge, die darauf achten, wie
  ARP-Aufklärung aus.
* **Ping-Sweep.** Echo-Anfragen an viele Hosts nacheinander sind das klassische Sweep-Muster.
* **Banner- und TLS-Proben.** Eine kurze Verbindung, die eine feste Nachricht sendet und schließt, kann Scanner-Signaturen für
  SMB, MSSQL oder TLS-Versionsprüfungen treffen.

Typische Beispiele sind Endpunktprodukte auf dem DENIS-Server selbst (eine Meldung wie „Netzwerkbedrohung blockiert:
Portscan-Angriff“), IPS auf einer Firewall zwischen DENIS-Server und einem VLAN, Netzwerkerkennungssysteme, die einen
Spiegelport beobachten, und cloudverwaltete Endpunkterkennung. Die Produktnamen unterscheiden sich; die Ursache ist dieselbe.

## Was zu tun ist

1. **Bestätigen Sie die Quelle.** Die Warnung nennt die Adresse des DENIS-Servers als Angreifer. Tut sie das, handelt es sich
   um DENIS, das tut, wofür es konfiguriert ist. Ist die Quelle irgendeine andere Adresse, behandeln Sie das als echten Befund
   und tun Sie ihn nicht anhand dieser Seite ab.
2. **Erlauben Sie den DENIS-Server nur für diese Erkennung.** Fügen Sie im Sicherheitswerkzeug die Adresse des DENIS-Servers
   zur Ausnahme- oder Zulassungsliste der Erkennungen für Portscan, ARP-Sweep und Ping-Sweep hinzu (die Namen unterscheiden
   sich je Produkt: vertrauenswürdige Adressen, IDS-Ausnahmen, Ausschlüsse der Scan-Erkennung). Bevorzugen Sie eine Regel, die
   die eine Adresse und die eine Erkennung nennt. Schalten Sie das Sicherheitswerkzeug **nicht** ab und schließen Sie nicht
   das ganze Subnetz aus.
3. **Sagen Sie dem Sicherheitsteam**, dass der DENIS-Server ein autorisierter Scanner ist, damit eine spätere Warnung aus einer
   anderen Quelle nicht mit ihm durchgewinkt wird.
4. **Verringern Sie, was gesendet wird**, falls ein Zulassen nicht möglich ist, siehe unten.

## Wie Sie die Abfragen verringern

Die Flags sind Optionen von `denis run` und `denis agent`
([Bereitstellung](deployment.md#schalter-von-denis-run-und-denis-agent)); die ersten beiden sind die einzigen, die den Verkehr
ganz stoppen. Portscan und Ping lassen sich auch in der Konsole ausschalten, für jedes Netz oder für eines (siehe
[Schalter für Portscan und Ping](#schalter-für-portscan-und-ping) unten).

| Ziel | Wie |
|---|---|
| Gar nichts senden | `--passive-only`. DENIS hört dann nur mit: ARP, DHCP, mDNS, SSDP, LLDP/CDP und dergleichen. Geräte, die sich nie ankündigen, Portlisten, Banner und die Zertifikatsprobe fehlen dann im Inventar |
| In einem Industrie- oder sensiblen Netz nur mithören | `--profile ot` (kein Sweep, kein Ping, kein Portscan, keine Banner-Abrufe). `--active` fügt wieder einen langsamen, getakteten ARP-Sweep hinzu |
| Nichts senden, aus der Konsole | Einstellungen → Erfassung → Aktive Abfragen, **ARP-Sweep** aus (4.4; das *Nein, nur mithören* des Schnellstarts tut dasselbe). Ping, Portscan und die Zertifikats- und Webseitenprobe folgen dem Sweep und stoppen also auch. Geräte erscheinen dann, wenn sie sprechen. Wirkt beim nächsten Sweep, ohne Neustart |
| Den Portscan stoppen, ARP-Sweep und Ping behalten | Einstellungen → Erfassung → Aktive Abfragen, **Portscan** aus, oder `--no-port-scan`. Die Banner-Abrufe stoppen damit. Portlisten und Banner werden dann nicht mehr aufgefrischt |
| Den Ping stoppen, den ARP-Sweep behalten | **Ping** an derselben Stelle aus, oder `--no-ping` |
| Eines davon nur für ein Netz stoppen | Einstellungen → Erfassung → Überwachte Netze, **Abfragen…** bei diesem Netz: Portscan und Ping jeweils *wie die globale Einstellung*, *an* oder *aus* |
| Manche Bereiche nie abfragen | `--exclude 10.20.0.0/24` (wiederholbar). Hosts dort werden weiterhin passiv beobachtet |
| Seltener abfragen | `--sweep-interval` (Sekunden zwischen Sweeps, mindestens 30) und `--rescan-interval` (Mindestsekunden zwischen Portscans eines Hosts). Sie etwa auf 3600 und 86400 anzuheben, senkt die Zahl der Warnungen, nicht ihre Art |
| Banner-Abrufe für Telnet, MySQL/MariaDB, SMB und MSSQL auslassen | `--no-extended-banners` |
| Die Zertifikats- und Webseitenprobe ausgeschaltet lassen | Sie ist aus, sofern ein Administrator sie nicht einschaltet (Einstellungen → Erfassung → Zertifikate und Webseiten) |
| IPv6-Erkennungsverkehr vermeiden | `--ipv6` aus lassen (der Standard) |
| Manuelle Vollscans vermeiden | **Jetzt scannen** nicht drücken; es erzwingt unabhängig vom Rescan-Intervall einen Portscan jedes Hosts |

Beim systemd-Dienst gehören die Flags in die Argumente des Dienstes oder in `/etc/denis/env`, wie in
[Bereitstellung](deployment.md) beschrieben. Die Flags setzen die Startwerte; sie werden beim Start von DENIS angewendet.

### Schalter für Portscan und Ping

Eine ganz neue Installation ab 4.4 startet mit ausgeschaltetem **Portscan**: Der Schnellstart fragt zuerst, und die
Portprüfung ist nur an, wenn der Administrator sie ankreuzt. ARP und Ping sind von Anfang an an. Eine Installation, die es
schon gab, wird nicht geändert.

Zwei Schalter, jeweils standardmäßig an (eine Installation, die sie nie ändert, sendet genau das, was sie vor 4.2 gesendet hat):

* **Portscan**: der TCP-Connect-Scan der 81 Ports, nach Zeitplan, bei **Jetzt scannen** und wenn ein einzelnes Gerät erneut
  gescannt wird (**Erneut scannen**, eine Bestätigung der Behebung, eine erneute Risikoprüfung, die Überprüfung einer
  Aufgabe; ein Gerät, dessen Portscan aus ist, wird stattdessen als von den Abfragen ausgenommen gemeldet). Die
  Banner-Abrufe gehören dazu: Sie verbinden sich nur zu Ports, die der Scan gerade offen gefunden hat.
* **Ping**: die ICMP-Echo-Anfrage an jeden Host, der auf den ARP-Sweep geantwortet hat, und der Ping, den ein einzelnes Gerät
  bekommt, wenn es seinem Scan erneut nicht antwortet. Mit `--ipv6` folgen auch die IPv6-Echo-Anfragen dem Schalter: Sie
  gehen nur hinaus, solange der globale Ping-Schalter an ist, nie an ein Gerät, dessen IPv4-Adresse für sein Netz Ping aus
  hat, und das IPv6-All-Nodes-Echo wird nicht gesendet, solange bei irgendeinem überwachten Netz Ping aus ist.

Ein einzelnes Gerät wird nie erneut gescannt, solange das Live-Inventar ein Industriegerät an seiner Adresse hält oder zwei
VLANs diese Adresse beanspruchen, was die Anfrage auch sagt (dieselbe Regel wie beim Sweep).

Woher der Wert für einen Host kommt, je Schalter:

1. **Die eigene Einstellung des Netzes.** Unter Einstellungen → Erfassung → Überwachte Netze hat jedes IPv4-Netz
   **Abfragen…**: Portscan und Ping jeweils *wie die globale Einstellung* (Standard), *an* oder *aus*. Überlappen sich Netze,
   entscheidet das spezifischste, das einen eigenen Wert hat. Die Sweeps decken nur das eigene Subnetz der Hauptschnittstelle
   ab (bei mehr als 1022 Adressen nur sein eigenes /24); die Tabelle sagt für den Rest „nicht durchlaufen“ oder „teilweise
   durchlaufen“. Die Einstellung eines Netzes gilt dort trotzdem für ein einzelnes Gerät, das erneut gescannt wird. Die
   Einstellung eines Netzes verschwindet, wenn das Netz nicht mehr überwacht wird (in den Einstellungen entfernt oder aus
   Schnittstellen und Befehlszeile verschwunden), sodass sie nie von selbst zurückkommt, wenn das Netz später wieder
   überwacht wird.
2. **Die Konsoleneinstellung** (Einstellungen → Erfassung → Aktive Abfragen), sobald ein Administrator eine gespeichert hat.
3. **Das Startflag**, `--no-port-scan` oder `--no-ping`, sonst an.

Bei `denis run` ist das Flag nur der Startwert: Sobald die Konsole eine Wahl speichert, gewinnt die Konsole (ein späterer
Neustart mit anderem Flag ändert sie nicht). **Werte des Startbefehls verwenden** unter Aktive Abfragen löscht die
gespeicherte Wahl, sodass das Flag wieder gilt (`PUT /api/interfaces/probing` mit `"default"`). Bei `denis agent`, der keine
eigene Konsole hat, ist das Flag der einzige Schalter: Eine Wahl oder Netzeinstellung, die ein früheres `denis run` im selben
Datenverzeichnis gespeichert hat, wird ignoriert. `--passive-only` (und das OT-Profil ohne `--active`) stoppt alles, was die
Schalter auch sagen. Änderungen gelten ab dem nächsten Sweep (ein schon laufender Sweep endet, wie er begonnen hat), ohne
Neustart, und werden mit altem und neuem Wert im Audit-Protokoll festgehalten. Nur Administratoren können sie ändern; wie der
Ost-West-Schalter verlangen sie kein Passwort (das Hinzufügen oder Entfernen eines überwachten Netzes tut es).

Eine gespeicherte Einstellung, die nicht gelesen werden kann (ein beschädigter Wert, ein Datenbankfehler), schaltet die
Abfragen nie wieder ein: Portscan und Ping sind dann aus, wo diese Einstellung entscheiden würde (eine Netzeinstellung, deren
Netz noch bekannt ist, zählt als aus für dieses Netz; eine globale Wahl oder eine Liste, die gar nicht gelesen werden kann,
schaltet beides überall aus oder behält, während DENIS läuft, die bereits wirksamen Werte). Das Protokoll und die
Zustandsseite sagen das, bis die Einstellung erneut gespeichert ist.

### Andere Abfragen, die den Schaltern folgen

Die **Zertifikats- und Webseitenprobe** (eigener Opt-in-Schalter, Einstellungen → Erfassung → Zertifikate und Webseiten)
gehorcht dem Portscan-Schalter: Sie verbindet sich nicht zu einem Host in einem Netz, dessen Portscan aus ist. Ist der ARP-Sweep aus,
verbindet sie sich mit gar nichts (4.10.1). Der
**Verbindungsstabilitätstest** sendet keine Pings, wenn Ping für das Netz seines Ziels (das Gateway oder den öffentlichen
Resolver) aus ist, mit `--passive-only` oder auf einer Konsole, die selbst nicht mitschneidet (ein Betrachter oder die Konsole
eines Mandanten, die von Agenten gespeist wird); der Test meldet dann einen leeren WAN-Abschnitt und bewertet nur den
Browser-Abschnitt.

### Was die Schalter nicht abdecken

* Die **IPv6 Neighbor Solicitations** der IPv6-Erkennung (`--ipv6`) gehören wie der ARP-Sweep zum Sweep und werden weiter
  gesendet, während Ping aus ist; nur das IPv6-All-Nodes-Echo stoppt. Siehe IPv6-Erkennung.

### Was sich nicht getrennt ausschalten lässt

* Der ARP-Sweep wird als Ganzes ausgeschaltet (**ARP-Sweep** unter Einstellungen → Erfassung, oder `--passive-only`, oder das
  OT-Profil): Es gibt keine Einstellung, die Ping und Portscan behält, aber den Sweep fallen lässt, weil sie auf den Hosts
  arbeiten, die der Sweep gefunden hat. Ein von Ihnen verlangter Rescan (**Erneut scannen**, eine Bestätigung der Behebung)
  wird trotzdem gesendet.
* Die Liste der gescannten Ports, die Verbindungsgrenze (64 gleichzeitig) und das Zeitlimit (800 ms) sind im Programm fest.
* Die Taktung des ARP-Sweeps ist fest (2 ms, oder 50 ms im OT-Profil) und lässt sich nicht ändern.
* Banner-Abrufe der immer aktiven Arten (SSH, FTP, SMTP und HTTP) lassen sich nicht einzeln abschalten, solange der Portscan
  an ist; nur die vier erweiterten. Den Portscan auszuschalten, stoppt alle.
* `--passive-only`, `--exclude`, die Intervalle und `--no-extended-banners` sind Startoptionen, keine Konsoleneinstellungen.

## Geräte mit mehreren MAC-Adressen

Eine zweite Art von Warnung hat nichts mit dem eigenen Verkehr von DENIS zu tun. Ein Access Point, Mesh-Knoten, Router oder
Switch hat oft mehrere Hardwareadressen: eine für den kabelgebundenen Port und eine je Funkmodul, die sich in der letzten
Stelle oder den letzten zwei unterscheiden. Wenn das Gerät für dieselbe IP-Adresse erst von einer und dann von einer anderen
antwortet, sieht ein Werkzeug, das ARP beobachtet, dass eine IP-Adresse den Besitzer wechselt, und so sehen auch ARP-Cache-Poisoning oder MAC-Spoofing aus. Eine solche Warnung über einen Access Point ist meist ein vom Access Point verursachter
Fehlalarm, nicht von DENIS oder irgendetwas im Netzwerk.

DENIS achtet auf dasselbe (die Regel `arp_conflict`) und kann ein solches Gerät als **ein Gerät** mit mehreren Schnittstellen
zeigen: wenn das Gerät seine eigenen Adressen meldet (zum Beispiel über SNMP oder einen Connector) oder wenn ein
Administrator die Zeilen von Hand verknüpft. Siehe „one device per physical box“ (ein Gerät je physischem Kasten) in der
[API](api.md) und in den [Konzepten](concepts.md). Ein offener ARP-Konflikt pausiert das automatische Verknüpfen,
bis er gelöst ist. Um ein anderes Werkzeug ruhig zu stellen, nutzen Sie dessen eigene Ausnahme für die Adressen dieses Access
Points; prüfen Sie zuerst, ob beide Hardwareadressen wirklich zum selben Access Point gehören, zum Beispiel an seinem
Etikett oder auf seiner Verwaltungsseite.

## Siehe auch

[Schnellstart](quickstart.md) · [Bereitstellung](deployment.md) · [OT-Leitfaden](ot-guide.md) · [Konzepte](concepts.md) ·
[Fehlerbehebung](troubleshooting.md)

<!-- source-sha256: 13b7ba15997408e650df7d8d152b27158b23cb850e5c9f9e8f89959d206d5ff9 -->
