# Konzepte

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/concepts.md).*

## Wie Geräte gefunden werden

| Verfahren | Art | Was es liefert |
|---|---|---|
| ARP (Anfragen, Antworten, Durchlauf) | passiv + aktiv | die Zuordnung MAC ↔ IP, das Rückgrat des Inventars |
| DHCP | passiv | den eigenen Hostnamen des Geräts, die Vendor Class („MSFT 5.0“, „android-dhcp“) und die Liste der Optionen, die sein DHCP-Client anfordert; sie identifiziert die Client-Software (Windows, macOS, iOS, Android, Linux), selbst wenn das Gerät eine private MAC und keinen Namen hat |
| mDNS / SSDP | passiv | Namen, Dienste (Drucker, AirPlay, Chromecast), Modellzeichenfolgen; bei eingeschaltetem IPv6 auch über IPv6 gelesen |
| DHCPv6 (nur IPv6, Opt-in) | passiv | den Namen des Geräts (Client-FQDN), die Vendor Class, die angeforderten Optionen und seine Client-Kennung; DENIS hört nur zu |
| LLDP / CDP / PROFINET DCP | passiv | Switches, Access Points und Industriegeräte, die sich selbst ankündigen |
| TCP-Handshakes, Ping-Antworten | passiv + aktiv | die Betriebssystemfamilie (TTL, Fenstergröße, Reihenfolge der Optionen) |
| Industrieprotokolle | passiv | welche Geräte PLCs/HMIs sind und wer mit wem spricht ([OT-Leitfaden](ot-guide.md)) |
| Portscan (81 gängige Ports) | aktiv | offene Dienste |

Der Hersteller stammt aus dem in das Programm eingebauten IEEE-Register (funktioniert offline). Telefone und Laptops,
die eine **private/zufällige MAC-Adresse** verwenden, haben keinen Hersteller; DENIS kennzeichnet sie mit *(private MAC)*.

Jede Vermutung zu Gerätetyp und Betriebssystem ist eine Menge gewichteter Regeln, und die Geräteseite führt die ausgelösten Regeln
unter **Warum diese Vermutung** auf. Liegt DENIS falsch, korrigieren Sie es (Gerät bearbeiten → Gerätetyp); Ihr Wert gilt überall.

## Sichtbarkeit: Was von wo aus gesehen werden kann

Ein Netzwerk-Switch sendet jeder Maschine nur den an sie adressierten Verkehr sowie Broadcasts. Daher gilt:

* **Die Erkennung** funktioniert von jeder Maschine im Netzsegment aus (Broadcast/Multicast ist für alle sichtbar).
* **Die Verkehrsanalyse** (`--flows`: wer mit dem Internet spricht, wie viel, auf welchen Ports; industrielle
  Gespräche) sieht nur Verkehr, der *die Schnittstelle kreuzt, auf der DENIS lauscht*. Um ein ganzes Netzwerk zu sehen,
  stellen Sie den Collector dorthin, wo der Verkehr ist:
  * auf den **Router/die Firewall** selbst, oder
  * an einen **Mirror-/SPAN-Port** oder Netzwerk-Tap eines Switches, oder
  * ein Collector pro Segment.
* Auf einem gewöhnlichen Server an einem gewöhnlichen Port sieht `--flows` nur den eigenen Verkehr dieses Servers.
* Mit **`--mirror-iface`** (wiederholbar) kann eine Instanz beides gleichzeitig: `--iface` erledigt weiter die
  Erkennung genau wie oben, und beliebig viele zusätzliche, nur mitschneidende Schnittstellen (jede an einen
  Mirror-/SPAN-Port angeschlossen, etwa einer pro VLAN) werden in dieselbe Verkehrserfassung dekodiert; es braucht keinen
  eigenen `denis`-Prozess pro VLAN. Ein Mirror auf einem *anderen* Subnetz/VLAN als `--iface` braucht außerdem
  **`--mirror-subnet`**, um diesen Bereich zu benennen (ein SPAN-Port hat meist keine eigene Adresse, aus der man ihn
  erkennen könnte) — ohne das ist der Verkehr dieses VLANs unsichtbar: nicht als lokal erkannt, also wird nichts
  dafür dekodiert, ohne Fehlermeldung. Siehe
  [Bereitstellung](deployment.md#eine-oder-mehrere-mirror-port-schnittstellen-für-netzwerkweite-verkehrssicht).
* **Ost-West-Verkehr** (Verkehr zwischen zweien Ihrer eigenen Geräte: ein Laptop und der Dateiserver, ein HMI und eine
  PLC) wird **standardmäßig nicht aufgezeichnet**, auch nicht mit `--flows`: Er zeigt internes Verhalten, das DENIS
  sonst nie sieht. Schalten Sie ihn pro Collector unter Einstellungen → Erfassung → Netzwerkschnittstelle ein (wirkt
  sofort) oder mit `--east-west` auf einem entfernten Agenten. Er wird dann als *Beziehungskanten* gespeichert: wer
  mit wem gesprochen hat, über welches Protokoll und welchen Port, erstmals und zuletzt gesehen und ob gesehen wurde,
  dass der Client die TCP-Verbindung öffnete (`initiator: syn`), oder ob es nur aus den Portnummern vermutet wird
  (`ports`). Bei jedem Schritt begrenzt (20.000 Gerätepaare pro 10-Sekunden-Erfassungsfenster, 256 Kanten pro Gerät
  für Geräte-Gegenstellen und 256 für externe Adressen, die allgemeine Aufbewahrungsfrist); was jede Grenze
  abgeschnitten hat, steht auf der Seite Zustand. Ist die Grenze eines Fensters erreicht, hat jedes andere Gerät noch
  etwas Platz (etwa 60 Paare), sodass ein Gerät, das es füllt, die anderen nicht verdeckt (4.10.1; ebenso für
  Verbindungen ins Internet, Namensabfragen und Verbindungen aus dem Internet). Regeln, die ihn nutzen: `lan_scan`, `admin_into_critical` und `segmentation_violation`
  ([Erkennungsregeln](detection-rules.md)). Ist er aus, wird zwischen zweien Ihrer eigenen Geräte nichts aufgezeichnet außer den industriellen
  Gesprächen, die DENIS bereits dekodiert; siehe unten [Beziehungen](#beziehungen-und-der-abschnitt-untersuchen).
* **Passives DNS** (ebenfalls Opt-in, standardmäßig aus) liest die DNS-Antworten, die dieselbe Schnittstelle kreuzen, und
  merkt sich, welchen Namen jedes Gerät nachgeschlagen hat — aber nur die Abfragen, die sie tatsächlich kreuzen: Ein Mirror der
  LAN-Seite (oder DENIS, das auf dem Resolver selbst läuft) sieht die eigenen Abfragen jedes Geräts, ein Mirror des WAN-Uplinks
  ordnet jeden Namen nur dem Router zu, ein gewöhnlicher Switch-Port sieht nichts, und verschlüsseltes DNS
  (DoH, DoT) wird überhaupt nie gesehen. Siehe [Passive DNS](passive-dns.md).

Setzen Sie **einen Collector pro Netzsegment** ein. Zwei Collectoren im selben Segment (zum Beispiel die eigene Erfassung
des Masters plus ein Agent im selben LAN) melden jedes Gerät zweimal, einmal pro Standort: Die Identität eines Geräts ist
absichtlich `(site, MAC)`. Passiert das, kann ein Administrator angeben, dass ein Agent dasselbe Netzwerk beobachtet wie die
lokale Erfassung (*Standorte* → *Gleiches Netzwerk wie…*), und dann die bereits gemeldeten Kopien mit den lokalen Geräten
zusammenführen; siehe [Fehlerbehebung](troubleshooting.md).

## IPv6 (optional)

IPv6 ist **standardmäßig aus**; eine reine IPv4-Installation wird dadurch nicht verändert. Schalten Sie es mit `--ipv6` bei `denis run` oder
`denis agent` ein (nur ein Kommandozeilenschalter: Es gibt keinen Schalter in der Konsole), und fügen Sie `--ipv6-subnet <prefix>`
(wiederholbar) hinzu, um zu sagen, welche IPv6-Präfixe Ihre sind. Anders als bei IPv4 kann eine Schnittstelle gleichzeitig mehrere globale
Präfixe und eine Link-Local-Adresse tragen, deshalb rät DENIS nicht „das Subnetz“. Siehe [Bereitstellung](deployment.md#schalter-von-denis-run-und-denis-agent).

| Sie geben an | DENIS tut |
|---|---|
| nur `--ipv6` | liest IPv6 Neighbor Discovery und Router Advertisements (die IPv6-Adressen eines Geräts erscheinen in seinem Panel, schreibgeschützt, und in der Spalte `ipv6` der Devices CSV), liest mDNS-, SSDP- und DHCPv6-Ankündigungen für Namen und Identität und erkennt Adresskonflikte, einen gefälschten Nachbarn und einen neuen IPv6-Router. Sofern nicht `--passive-only`, sucht es außerdem nach IPv6-Geräten auf seinem eigenen Link (unten) |
| zusätzlich `--ipv6-subnet` | erfasst auch IPv6-Verkehr (benötigt `--flows` oder eine Mirror-Schnittstelle): Verkehr, der das Netzwerk verlässt, Verkehr zwischen Ihren eigenen Geräten (mit `--east-west`), Passive DNS und dekodierte Industrieprotokolle über IPv6 |

Was abgedeckt ist:

* **Erkennung.** IPv6-Verkehr wird nach denselben Regeln beurteilt wie IPv4: [`new_destination_v6`](detection-rules.md#new_destination_v6--ndp_mismatch-die-ipv6-gegenstücke)
  (die IPv6-Form von `new_destination`), `new_port`, `lan_scan`, `outbound_fanout`, `threat_list_match`,
  `segmentation_violation`, `dns_resolver_changed`, IT-Regeln und die Industrieregeln. IPv6 bekommt eine eigene
  Lernphase: Bei neu eingeschalteten IPv6-Flows wird in der ersten Lernphase nichts gemeldet, und eine Installation,
  die schon IPv6-Flows aus 4.0.2 hatte, lernt sie nach der Aktualisierung noch einmal.
* **Adresskonflikte.** Zwei Geräte, die eine IPv6-Adresse beanspruchen, lösen `arp_conflict` aus (die Warnung sagt `family: ipv6`).
  Es ist bewusst zurückhaltend: Nur ein eindeutiger Streit zählt (ein Herausforderer der Adresse des IPv6-Routers sofort; jede andere
  Adresse nur, wenn zwei Geräte sie innerhalb von fünf Minuten hin und her tauschen). Anycast- und Proxy-Ankündigungen,
  eine Übergabe nach Stille und eine Adresse, die einmal den Besitzer wechselt, sind keine Konflikte, weil IPv6-Privacy-Adressen
  ständig wechseln.
* **Geräte finden.** Die passive Erkennung lernt eine Adresse nur aus Neighbor Discovery, niemals aus Nutzdaten.
  Zusätzlich sendet DENIS einmal pro Durchlauf (nicht mit `--passive-only` und nicht im OT-Profil ohne `--active`) eine
  Echo-Anfrage an alle Knoten (ausgelassen, solange ein Industriegerät bekannt ist: Diese werden nie angepingt) und höchstens 1.024
  getaktete Neighbor Solicitations an die Adressen, die ein *bekanntes* Gerät hätte, wenn es seine Hardwareadresse verwendete
  (Link-Local und jedes /64, das das Netzwerk bekanntermaßen verwendet, höchstens vier). Es scannt nie einen Adressbereich, und Geräte mit
  zufälligen Hardwareadressen werden nicht angefragt. Geräte, die nur Privacy-Adressen verwenden, antworten mit ihrer Link-Local-Adresse (so werden
  sie gefunden); ihre globalen Adressen werden gelernt, wenn sie sprechen.
* **Identität.** IPv6-mDNS-, SSDP- und DHCPv6-*Client*-Nachrichten speisen dieselben Felder für Hostname, Modell und Hersteller wie ihre
  IPv4-Varianten. DHCPv6 liefert den Namen des Clients (FQDN), seine Vendor Class und die angeforderten Optionen; weitergeleitete Nachrichten werden
  nur gelesen, wenn das Relay die Hardwareadresse des Clients nennt, und (seit 4.6.2) fügen sie nur einen Namen zu einem Gerät hinzu, das DENIS bereits
  unter einem Namen kennt: Eine weitergeleitete Nachricht fügt nie ein Gerät hinzu, gibt nie einem den ersten Namen und setzt keine Vendor Class, da
  die darin stehende Hardwareadresse nur die Angabe des Relays ist. Server-Antworten werden nie gelesen.
  Die IPv6-Adresse des Absenders wird aus diesen Nachrichten nicht aufgezeichnet.
* **NAT64.** Ein Gerät in einem reinen IPv6-Netz, das eine gelistete IPv4-Adresse über ein NAT64-Gateway
  (`64:ff9b::/96` oder `64:ff9b:1::/48`) kontaktiert, löst `threat_list_match` aus. Ein standortspezifisches NAT64-Präfix wird nicht erkannt.
* **Entfernte Agenten** melden ihre IPv6-Daten wie IPv4-Daten an den Master; ein älterer Master ignoriert IPv6-Datensätze, die er
  nicht lesen kann, statt den ganzen Bericht abzulehnen.

Was weiterhin nur IPv4 ist: der ARP-Durchlauf, Portscans und Banner-Lesen (Dienste und Softwareversionen werden also nur
auf IPv4-Adressen gefunden). LLMNR über IPv6 und der Verkehr der Duplicate Address Detection werden nicht gelesen.

**Verifiziert und nicht verifiziert.** All dies ist mit von Hand gebauten Frames und Integrationstests getestet. Es wurde nicht
in einem echten Dual-Stack-Netz ausgeführt, und das Senden über Raw Socket der aktiven Erkennung wurde nur auf seinen Nachrichtenaufbau und
seine Fehlerbehandlung geprüft, nicht auf Hardware. Die Warnungsbewertungen für IPv6 übernehmen die von IPv4 und müssen womöglich an echtem IPv6-Verkehr nachjustiert werden.

Ein Mirror kann DENIS auch in einem VLAN (RSPAN) oder als ERSPAN-, VXLAN- oder Geneve-Pakete erreichen: siehe [Tunnel-Mirroring](tunnel-mirroring.md).

## Lernphase

Eine ganz neue Installation weiß nichts, also sähe alles „neu“ aus. In den ersten **24 Stunden** (einstellbar
mit `--learning-minutes`) lernt DENIS nur. Jeder entfernte Standort hat seine eigene Lernphase, ebenso die
Verkehrs-Baseline jedes Geräts. Ausnahmen: ARP-Konflikte, industrielle Steuerbefehle und Industrieprotokolle,
die die Netzwerkgrenze überschreiten, melden sofort. Eine Uhr, die während der Phase richtiggestellt wird (eine Box, die mit
veralteter Uhr startete), verkürzt sie nicht: DENIS bemerkt den Sprung und behält die verbleibende Zeit.

## Baselines

Für jedes Gerät mit Verkehr lernt DENIS: die Adressen, mit denen es spricht, die Ports, die es verwendet, wie viel es in einem
5-Minuten-Fenster sendet (Mittelwert und Streuung) und zu welchen Tageszeiten es aktiv ist. Warnungen sind Abweichungen vom
*eigenen* Normal dieses Geräts, nicht von einem globalen Schwellenwert.

## Bewertungen, Schweregrad und Einstellung

Jede Warnung hat eine **Bewertung von 0 bis 100** und eine Liste der Faktoren dahinter (sichtbar in der Oberfläche und in
Benachrichtigungen). Der Schweregrad folgt der Bewertung: unter `--min-score` (30) wird nur protokolliert (*Info*), 30–49 *niedrig*,
50–69 *mittel*, 70+ *HOCH*.

Zu viel Rauschen? **Regeln Sie eine Regel herunter, statt sie abzuschalten:** `--rule-weight new_destination=0.5` halbiert ihre Bewertungen; ein Gewicht von
`0` deaktiviert sie. Erhöhen Sie `--min-score`, um weniger, aber wichtigere Warnungen zu sehen. Siehe [Erkennungsregeln](detection-rules.md).

Zusammengehörige Warnungen zum selben Gerät (oder zum selben erkennbaren Angriffsmuster) werden außerdem zu einem
**[Vorfall](incidents.md)** mit eigener Priorität zusammengefasst, sodass ein mehrstufiges Ereignis eine Sache ist, die man bearbeitet, statt mehrerer
einzelner Zeilen.

## Risikobewertung

Jedes Gerät hat außerdem eine **Risikobewertung** (0–100), gebildet aus dem, was es preisgibt und was es getan hat:
offenes Telnet/RDP/ FTP …, ein nicht erkannter Typ, Kategorien, die „von Natur aus ungepatcht“ sind (IoT, Kameras),
und seine *unbestätigten* Warnungen (neue und schwere zählen mehr). Die Faktoren sind auf der Geräteseite aufgeführt.
Das **Bestätigen** einer Warnung entfernt ihren Beitrag: Der Ablauf ist *untersuchen → bestätigen → Risiko sinkt*.
Seit 4.10.1 sagt jede Regel, wie schwer ihre Warnungen wiegen: Anzeichen eines Angriffs (ein Scan, ein geändertes
Standard-Gateway, Mining, ein fremder DHCP-Server) und Dinge, die für ein gut geführtes Netzwerk ungewöhnlich sind,
können ein Gerät zu einem hohen Risiko machen; neue Ziele, Klartextprotokolle und ähnlich Alltägliches sowie das, was
ein Syslog-Absender nur meldet, bringen zusammen höchstens 30 Punkte. Die Kritikalität (Gerät bearbeiten) lässt
Warnungen zu einem wichtigen Gerät schwerer wiegen. Sie liest nicht die eigenen
[Befunde](detection-rules.md#befunde-bestehende-probleme-mit-behebung) oder Scannerergebnisse dieses Geräts — ein
Treffer für eine bekanntermaßen ausgenutzte Schwachstelle oder ein Lebensende erhöht diese Bewertung nicht von allein.
Solche stehenden Tatsachen ordnet [Größte Gefährdungen heute](#größte-gefährdungen-heute).

## Größte Gefährdungen heute

Eine kurze Antwort auf „Welche Geräte sollte ich zuerst ansehen?“. Ein Gerät steht nur dann auf der Liste, wenn es mindestens einen
**Anker** hat, eine für sich genommen ausreichend ernste stehende Tatsache; jede Tatsache hinter seinem Platz wird als eigene
Zeile `+N Grund` aufgeführt, mit ihrer Herkunft (ein Banner, ein Scanner-Import, ein Befund, ein Vorfall, das Geräteregister). Die Punkte sind fest:

| Anker (jeder einzelne setzt ein Gerät auf die Liste) | Punkte |
|---|---|
| Bekanntermaßen ausgenutzte Schwachstelle (CISA KEV oder Ihre eigene CVE-Liste; die Zeile sagt, welche), aus einem Software-Banner oder einer passenden Scanner-CVE | 40 |
| Offener Vorfall auf *Jetzt handeln* oder *Heute untersuchen* | 35 |
| Kritisches Scannerergebnis (nicht schon als bekanntermaßen ausgenutzt gezählt) | 30 |
| Offener Vorfall auf *Prüfen* oder *Kann warten* | 20 |
| Hohes Scannerergebnis (nur wenn es kein kritisches gibt) | 20 |
| Nicht unterstützte Software (Ende des Supports) | 20 |
| Jeder andere Befund hoher Schwere (Telnet offen, ein als verloren markiertes Gerät online gesehen …) | 20 |

| Kontext (wird nur zu einem Gerät addiert, das schon einen Anker hat) | Punkte |
|---|---|
| Ein Industriegerät auf Purdue-Ebene 0–2 | +25 |
| Als *kritisch* eingestuft | +20 |
| Als *HOCH* eingestuft, oder ein serverartiges Gerät / Purdue-Ebene 3 | +10 |
| Als *niedrig* eingestuft | −10 |
| Kein Besitzer erfasst, bei einem über normal eingestuften Gerät | +5 |

Der Kontext ist dieselbe Einschätzung, „was auf dem Spiel steht“, mit der [Vorfälle](incidents.md) priorisiert werden, sodass beide
nie uneinig darüber sind, wie viel ein Gerät bedeutet. Jede Art von Tatsache zählt einmal pro Gerät: Zwölf hohe Scannerzeilen
sind eine Zeile mit „+11 weitere“, nicht zwölf. Ein Befund, dessen Risiko akzeptiert wurde, ist kein Anker, und ein
bestätigter Vorfall ist nicht offen. Die Summe ist nur ein Ordnungsschlüssel, keine Bewertung von 0–100. Nichts über die
Erreichbarkeit („kommt ein Angreifer daran?“) wird bisher berücksichtigt.

Es erscheint in der Übersicht als **Größte Gefährdungen heute** (bis zu fünf Geräte, je eine Zeile mit ihrem stärksten Grund und
„+N weitere“; **Gefährdete Geräte öffnen** unter der Liste) und, bei einem Gerät mit Anker, als **Warum dies eine der größten
Gefährdungen ist** im Abschnitt Übersicht des Gerätefensters, mit allen Gründen. Sie sehen immer nur Geräte an Standorten, die Sie lesen dürfen. API:
`GET /api/exposures` ([API](api.md)).

## Reihenfolge der Arbeit

*Befunde → Reihenfolge der Arbeit* ordnet dieselben Fakten danach, was mit ihnen zu tun ist, eine Zeile für jede
Sache, die zu beheben ist, mit den Geräten, die es brauchen. Ein Befund steht in der ersten Spur, die passt:

| Spur | Was darin steht |
|---|---|
| **Behebung bestätigen** | Jemand hat die Arbeitsaufgabe als behoben markiert, oder DENIS hat die Behebung vor weniger als 30 Tagen bestätigt und beobachtet sie noch |
| **Zuerst beheben** | Eine CVE davon steht auf einer Liste ausgenutzter Schwachstellen (die Zeile sagt, auf wessen Liste), **und** mindestens eines davon gilt: Eine Verbindung aus dem Internet zum Gerät kam in den letzten 30 Tagen zustande; das Gerät ist der Akteur eines offenen Vorfalls; ein Industriegerät auf Purdue-Ebene 0-2, ein als *kritisch* oder *hoch* eingestuftes Gerät, ein Gerät der Serverklasse oder Purdue-Ebene 3; CISA sagt, dass sie in Ransomware-Kampagnen genutzt wird |
| **Prüfen** | Es ist nicht sicher, dass das Gerät betroffen ist: eine ICS-CERT-Meldung, die über den Namen des Herstellers zugeordnet wurde. Eine Zeile für jede Meldung |
| **Planen** | Alles andere, was ein Gerät unter *Größte Gefährdungen* bringen würde |

Bei Software, die aus einem Banner gelesen wurde, zählt nur eine Verbindung zum Port dieses Dienstes. Ein
Scannerergebnis sagt nicht, um welchen Dienst es geht; dort zählt jeder Port, und die Zeile sagt das. Wenn eine
gespeicherte Liste ausgenutzter Schwachstellen nicht gelesen werden kann, sagt DENIS „nicht feststellbar“ und setzt
die Zeile nie unter *Zuerst beheben*. Ein Risiko, das Sie akzeptiert haben, steht in keiner Spur. Zeilen werden
zusammengefasst, wenn eine Änderung sie behebt: dieselbe Scannerprüfung oder dieselbe CVE im selben Produkt.

DENIS hat kein Modell davon, was von wo aus erreichbar ist. Eine zustande gekommene Verbindung aus dem Internet ist
eine Tatsache, die es gesehen hat; sie ist kein Beweis, dass der Dienst ausgenutzt werden kann.

## Beziehungen und der Abschnitt Untersuchen

DENIS speichert eine **Beziehung** je Gerät, Gegenstelle (ein anderes Gerät oder eine externe Adresse), Protokoll und Port, mit
erstmals und zuletzt gesehen, wie viel Verkehr und wie vielen Erfassungsfenstern. Beziehungen stammen aus Verkehr zu externen
Adressen (`--flows`), aus den industriellen Gesprächen, die DENIS dekodiert, aus Ost-West-Verkehr, wenn er eingeschaltet
ist (oben), und, einmalig beim Upgrade auf 3.2.0, aus den gelernten Baseline-Zielen jedes Geräts (diese haben keinen Port).
Jede sagt, woher DENIS sie kennt: **Beobachtet** (DENIS hat den Verkehr gesehen) oder **abgeleitet** (nur aus einer Baseline) und
ob die Client-Seite **bestätigt** ist (ein TCP-Handshake wurde gesehen, oder das Protokoll sagt es), **vermutet** (aus den
Portnummern) oder **Unbekannt** (ein Gerät und eine externe Adresse).

Der Dialog einer Warnung hat einen einklappbaren Abschnitt **Untersuchen**, der beim ersten Öffnen geladen wird: die anderen
Ereignisse des Geräts in der Stunde vor und nach der Warnung, was DENIS zwischen dem Gerät und der anderen Partei der Warnung
aufgezeichnet hat (mit dem Netzwerkkontext dieser Adresse), welche anderen Geräte dieselbe Partei kontaktiert haben und der Vorfall, zu dem die Warnung
gehört. Er liest nur; er ändert nichts. Ist Ost-West-Verkehr ausgeschaltet, ist ein Kontakt zwischen zweien Ihrer eigenen
Geräte dort nicht zu finden, und der Abschnitt sagt das.

Die Frage „Hat je etwas mit … gesprochen?“ von DENIS fragen durchsucht auch Beziehungen und findet so lokale Ziele, die eine Baseline
nie auflistet. Sie nimmt eine IP-Adresse, einen CIDR-Bereich oder, wo passives DNS eingeschaltet ist, einen
Domainnamen ([die Domainsuche](passive-dns.md#die-domainsuche)).

## Standorte, Agenten und der Master

Ein kleines Netzwerk braucht einen Prozess: `denis run`. Für mehrere Standorte führen Sie an jedem entfernten Standort `denis agent` aus; er
sammelt lokal und überträgt Zusammenfassungen an den Master (nur ausgehende Verbindung, funktioniert also hinter NAT).
Siehe [Bereitstellung](deployment.md#mehrere-standorte-agenten).

### Was ein Gerät ist: Standort, VLAN, MAC

Ein Gerät ist seine **MAC-Adresse an einem Standort** (der lokale Collector oder der Agent, der es meldet). Dieser Schlüssel
hat sich in 4.1 nicht geändert, und nichts über ein VLAN ist Teil davon:

- **Standort.** Zwei Standorte dürfen denselben privaten Bereich verwenden (beide 10.0.0.0/24). Ihre Geräte sind getrennte
  Geräte, selbst bei derselben Adresse oder derselben MAC. Ein Switch oder ein Durchsetzungs-Connector kann **an einen Standort gebunden**
  werden (Netzwerk → Ausstattung, Einstellungen → Reaktionsrichtlinie; die Auswahl erscheint, sobald der Mandant
  zwei oder mehr Standorte hat): DENIS sucht ein Gerät dann nur auf den Switches seines eigenen Standorts und handelt nie
  an einem Gerät eines Standorts über die Firewall eines anderen ([Switches](switches.md), [Durchsetzung](enforcement.md)).
  Ein Switch oder Connector, der **nicht gebunden** ist, arbeitet wie bisher und ist als „Keinem Standort zugeordnet“ markiert,
  solange der Mandant mehrere Standorte hat.
- **VLAN.** Das VLAN, über das ein Frame lief, wird als Beleg am Gerät festgehalten („Gesehen in“ im Gerätepanel), wenn die
  Erfassung das Tag sehen kann. Dieselbe MAC in zwei VLANs ist **ein Gerät**, markiert (nicht zusammengeführt,
  nicht getrennt): Ein Router oder Layer-3-Switch ist legitimerweise in vielen VLANs, und ein Host, der das VLAN wechselt (802.1X, ein
  Quarantäne-VLAN), muss seine Baseline behalten. Dieselbe Adresse, aus zwei VLANs beansprucht, wird in der
  Konfliktwarnung vermerkt („in verschiedenen VLANs gesehen … meist Wiederverwendung von Adressen, kein Spoofing“), siehe
  [VLANs in 4.1](tunnel-mirroring.md#vlans-in-41-was-vermerkt-wird-und-was-nicht-zusammengeführt-wird).
- **Virtuelle Router-Adressen** (VRRP, HSRP, GLBP) werden an ihren reservierten Adressbereichen erkannt: Sie werden
  nie als „mehrere VLANs“ markiert, zählen als Weiterleiter, ein Portwechsel wird als wahrscheinlicher Failover vermerkt,
  und DENIS blockiert nie eine.
- **Erfassungsquelle.** Die Hauptschnittstelle und jede Mirror-Schnittstelle sind nummerierte Erfassungsquellen. Zwei Quellen,
  die denselben Verkehr sehen, zählen ihn doppelt; die Seite Zustand sagt es
  ([Do not overlap your mirrors](tunnel-mirroring.md#lassen-sie-ihre-mirrors-nicht-überlappen)).
- **Layer-2-Netz (4.3).** Eine VLAN-Nummer bedeutet nur innerhalb eines Layer-2-Netzes etwas. Standardmäßig sieht jede
  Erfassungsschnittstelle eines Standorts **ein** Netz, sodass sich ein Mirror und die Hauptschnittstelle, die dasselbe
  Netz sehen, genau wie bisher verhalten. Hat ein DENIS Mirrors zweier getrennter Netze (Werk A und Werk B,
  beide mit VLAN 10 und 10.0.0.0/24), ordnet ein Administrator die Schnittstellen getrennten Netzen zu
  (`PUT /api/interfaces/capture/l2-domains`, siehe [API](api.md)). DENIS beurteilt dann einen Adressanspruch nach Netz
  und VLAN gemeinsam: Dieselbe Adresse in zwei Netzen wird als Wiederverwendung von Adressen gemeldet (die Warnung nennt beide
  Netze), nie als ein Gerät, das die Adresse eines anderen übernimmt, und ein Ergebnis, das ein Gerät nur über die
  Adresse benennt, wird nicht geraten. Getrennte Netze lockern nie einen Durchsetzungsschutz: Beim Blockieren wird weiterhin jedes
  Gerät am Standort geprüft, das die Adresse hat. Eine nicht aufgeführte Schnittstelle bleibt im Standardnetz.
  Einstellungen → Erfassung → *Getrennte Netze* listet jede Erfassungsschnittstelle je Standort auf (die eigene dieser Installation und
  die jedes Agenten) und legt das Netz jeder fest; ein Agent erhält seine eigene Einstellung mit der Antwort auf seine nächste
  Meldung.

  ![Einstellungen → Erfassung → Getrennte Netze: die Schnittstelle eth2 sieht ein anderes Werk](../../docs/img/settings-capture-networks.png)

  Verwenden zwei getrennte Netze dieselbe **Gateway-Adresse** (jedes Netz hat sein eigenes Gateway), meldet DENIS
  dies weiterhin, einmal pro Sperrzeit wie jeden Adresskonflikt, aber mit niedrigerer Bewertung: Das zusätzliche Gewicht eines
  Gateway-Anspruchs (die Man-in-the-Middle-Position) wird nicht addiert, und die Warnung nennt beide Netze. Ein
  Administrator kann diese mit der Einstellung beruhigen, die Konflikte über VLANs und Netze hinweg beruhigt
  (`cross_vlan_conflicts: quiet`); sie gehen dann in den leisen Strom mit dem Grund `gateway_other_network`
  („Die Gateway-Adresse wird in zwei getrennten Netzen verwendet, jedes mit eigenem Gateway.“). Ein Gerät, das drei oder mehr Adressen beansprucht, wird nie beruhigt. Innerhalb eines Netzes und
  beim Standard von einem Netz je Standort wird ein Gateway-Anspruch wie bisher gewichtet und nie leise. Nichts davon
  überträgt die Gateway-Adresse an das andere Gerät oder verringert ihren Schutz: Die Durchsetzung weigert sich weiterhin,
  am Gateway zu handeln, und prüft jedes Gerät am Standort, das die Adresse hat.
- **Adressraum (4.4).** Ein Administrator kann erklären, dass einige VLANs (eines oder mehrerer Netze) **eine Routing-Tabelle**
  teilen, ein VRF: Einstellungen → Erfassung → *Adressräume*, je Standort (`GET` und `PUT
  /api/network/address-spaces`, siehe [API](api.md)). Standardmäßig ist nichts erklärt, und DENIS beurteilt jedes VLAN
  als eigenes Netz, genau wie in 4.3: Dieselbe in zwei VLANs beanspruchte Adresse wird als zwei Netze vermerkt, die
  einen Bereich verwenden. Sind VLANs als ein Raum erklärt, ist dieselbe in zweien davon beanspruchte Adresse ein gewöhnlicher
  Adresskonflikt (ein Netz), wie innerhalb eines VLANs. Über zwei Räume hinweg wird nichts verworfen: Der Anspruch bleibt vermerkt, die
  zwei Geräte bleiben zwei Geräte (ein Gerät wird durch einen Raum nie zusammengeführt oder getrennt), und DENIS merkt sich, wer die
  Adresse in jedem Raum hat, sodass eine Suche, die angibt, aus welchem VLAN sie kommt, das richtige Gerät findet, während eine Suche,
  die es nicht angeben kann, sich weiterhin weigert zu raten. Ein VLAN, das in keinem Raum ist, bleibt sein eigenes Netz. Die Räume eines Geräts werden
  bei der Anzeige aus den VLANs und Schnittstellen ermittelt, über die es gesehen wurde (`spaces` in der Geräteliste, `spaces` und
  `space` in `GET /api/assets/{id}/l2`). Adressräume lockern nie einen Durchsetzungsschutz; sie fügen einen hinzu: Eine
  Aktion, die eine **Adresse** benennt, die von Geräten zweier verschiedener Räume eines Standorts gehalten wird, wird abgelehnt, und der Satz
  sagt, welche Räume. Benennen Sie das Gerät mit seiner Hardwareadresse oder handeln Sie an einem Switch-Port. Ein Standort, der keinen
  Raum erklärt hat, wird genau wie bisher beurteilt. Ein Agent erhält die Räume seines Standorts mit der Antwort auf seine nächste Meldung.
  Die Erklärung wird geprüft (ein VLAN gehört zu einem Raum, höchstens 32 Räume und 4.096 VLANs je Standort), mit
  der gelesenen Version geändert (die Änderung eines anderen ist ein Konflikt, kein Überschreiben) und in das Audit-Protokoll geschrieben.
- **Gemeinsame Hardwareadresse (4.3).** Eine Hardwareadresse, die zur selben Zeit (innerhalb von 24 Stunden) in zwei
  getrennten Netzen eines Standorts oder an zwei Standorten gesehen wird, wird in der Geräteliste und im
  Gerätefenster mit „Gemeinsame Hardwareadresse“ markiert, mit dem Grund. Es ist ein Zeichen zum Prüfen (eine kopierte virtuelle Maschine, eine Werksadresse):
  DENIS trennt das Gerät nicht, führt keine Geräte verschiedener Standorte oder Netze zusammen und ändert deswegen
  keine Durchsetzungsentscheidung. Ein Gateway, Router oder anderer Weiterleiter wird in mehreren Netzen erwartet
  und dafür nicht markiert; eine virtuelle Router-Adresse (VRRP, HSRP, GLBP) wird nie markiert. Ein anderer Standort wird nur
  jemandem genannt, der ihn sehen darf.
- **Von mehreren Geräten verwendet (4.3, bestätigt).** Ein Administrator des Standorts des Geräts kann mit einer
  Begründung bestätigen, dass eine Hardwareadresse wirklich von mehr als einem Gerät verwendet wird (Gerätefenster, **Mehr**, „Von mehreren Geräten
  verwendet“). Von da an schlägt DENIS dafür sicher fehl (fail closed): Jede Aktion, die das Gerät über diese Hardwareadresse benennt, wird
  abgelehnt, beim Plan und erneut beim Anwenden (handeln Sie stattdessen an einem Switch-Port oder einer Adresse); eine Port-Aktion für das
  Gerät vertraut dem Port, an dem die Adresse gesehen wurde, nicht mehr; der Identitätsauftrag verknüpft die Zeile nie und schlägt sie nie vor. Die
  Geräte bleiben eine Zeile (samt ihren Warnungen und ihrem Verlauf), bis es eine echte Trennung gibt; das Entfernen der Markierung wird im Audit
  erfasst wie das Setzen. Eine Markierung an einem beliebigen Standort zählt für die Ausrüstung jedes Standorts (strenger, nie lockerer), daher kann ein auf
  einige Standorte beschränkter Administrator sie nur setzen, wenn kein Gerät an einem Standort, den er nicht ändern darf, dieselbe Hardwareadresse hat. Höchstens 1000
  Markierungen je Standort.
  ![Einstellungen, Erfassung, Adressräume: zwei Adressräume, Production mit VLANs 10 bis 20 in zwei Netzen und Guest mit VLAN 30](../../docs/img/settings-address-spaces.png)

- **In getrennte Geräte aufteilen (4.4, bestätigt).** Die Markierung oben lässt die Geräte in einer Zeile. Weiß ein
  Administrator, dass ein zweites Gerät wirklich in einem der **getrennten Netze** des Standorts lebt (Einstellungen →
  Erfassung → *Getrennte Netze*), bietet das Gerätefenster *In getrennte Geräte aufteilen …* (unter **Mehr** in der Aktionsleiste): Die Netze, in denen das zweite
  Gerät ist, werden aus der eigenen Liste des Standorts gewählt (mit dem, was diese Zeile in jedem gesehen hat), eine Begründung ist erforderlich, und ein
  Fingerabdruck dessen, was angezeigt wurde, muss zurückkommen, sodass eine zwischenzeitliche Änderung ein Konflikt ist, kein Überschreiben. DENIS führt dann
  **eine Zeile je aufgeführtem Netz** neben der ursprünglichen Zeile. Nur eine vom Administrator bestätigte Adresse bekommt je eine
  zweite Zeile, nie automatisch: Jede andere Hardwareadresse bleibt ein Gerät, in wie vielen VLANs sie auch
  gesehen wird. Was in einem aufgeführten Netz gehört wird, geht in die Zeile dieses Netzes: Ein Adressanspruch (ARP, DHCP, die Quelladresse
  eines Flows) trägt sein Netz, und ein Name, ein Dienst oder ein Fingerabdruck, der kein Netz trägt, folgt dem
  Netz des jüngsten Anspruchs der Adresse (innerhalb von 15 Minuten), sonst geht er in die ursprüngliche Zeile, die auch
  alles behält, was vor der Trennung gesehen wurde (Ereignisse, Verlauf, Baseline), und jedes nicht aufgeführte Netz. Das ist eine beste
  Vermutung für Namen und Fingerabdrücke, und das Fenster sagt es. Die zwei Geräte können in ihren zwei Netzen dieselbe IP-Adresse halten,
  ohne Konflikt zwischen ihnen.
  Was streng bleibt: Die Adresse ist außerdem als von mehr als einem Gerät verwendet markiert, und die Markierung bleibt, wenn die Trennung
  rückgängig gemacht wird. Jede Aktion, die ein Gerät über diese Hardwareadresse benennt, wird abgelehnt, und eine Switch-Tabelle hat kein
  Netz, sodass eine an einem Port gesehene Hardwareadresse keiner Zeile zugeordnet wird (die Port-Fakten einer getrennten Adresse sind
  mehrdeutig, und eine Port-Aktion dafür wird abgelehnt). Die Erkennung bleibt weiterhin je Hardwareadresse: Die Warnungen
  (auch die aus einem Adressanspruch ausgelösten, etwa ein Adresskonflikt), das gelernte Normalverhalten (mit wem das
  Gerät spricht), die Flows und die industriellen Gespräche bleiben in der ursprünglichen Zeile. Was das zweite Gerät bekommt,
  ist seine eigene Zeile mit seinen eigenen Adressen, Namen, Diensten, offenen Ports, Fingerabdruck und Layer-2-Belegen. *Trennung rückgängig machen* (oder *Dieses Gerät wieder zusammenführen* in
  einer Zusatzzeile) faltet die Zusatzzeilen in die ursprüngliche: Verlauf, Namen, Adressen und Warnungen der Zusatzzeile
  bleiben in ihr erhalten; der Eintrag verschwindet, die Markierung bleibt. Ein Rückgängigmachen, das auf halbem Weg abbricht, sagt, wie viele Zeilen noch getrennt sind, öffnet
das ursprüngliche Gerät und hält das Formular offen, um erneut rückgängig zu machen. Der Collector eines entfernten Standorts erhält die Trennung mit der Antwort auf seine
  nächste Meldung; die Zusatzzeilen eines angeschlossenen Collectors ziehen mit dem Gerät in den lokalen Standort um und bringen die Trennung und die
  Markierung mit. Höchstens 200 getrennte Adressen je Standort und 8 zusätzliche Netze je Adresse; jede Änderung wird im Audit erfasst
  (`identity.mac_split`, `identity.mac_unsplit`).

  ![Das Gerätepanel eines Administrators, mit dem Knopf In getrennte Geräte aufteilen](../../docs/img/device-split.png)

  (Dieses Bild stammt von vor 4.8.0: Der Knopf ist jetzt unter **Mehr** in der Aktionsleiste des Gerätefensters.)

  ![Der Dialog In getrennte Geräte aufteilen: die Netze, in denen das zweite Gerät ist, und eine Begründung](../../docs/img/device-split-dialog.png)

## Zeitzonen

Regeln nach Tageszeit verwenden die *lokale Zeitzone des Servers* oder, für die Geräte eines entfernten Standorts, dessen eigene
Zeitzone, wenn ein Administrator eine gesetzt hat (Seite Standorte, „Zeitzone“; ein IANA-Name wie Europe/Bratislava,
Sommerzeit eingeschlossen: eine Zeitumstellung wird innerhalb einer Minute übernommen; ein fester Versatz wie UTC-05:00 wird
weiterhin akzeptiert, folgt aber nicht der Sommerzeit; die eigene Zone des Servers ist der Standard; die Zonendatenbank
kommt vom Betriebssystem, wenn es eine hat, sonst aus einer Kopie in DENIS). Zeitstempel in der Oberfläche verwenden die des Browsers; Exporte und der
Bericht verwenden UTC und sagen es.

## Details aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen standen. Die Konsole zeigt eine kurze Fassung hinter dem kleinen (i)-Knopf nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Geräte mit mindestens einer ernsten stehenden Tatsache (eine bekanntermaßen ausgenutzte oder kritische Schwachstelle, nicht unterstützte Software, ein offener Vorfall, ein Befund hoher Schwere), geordnet nach diesen Tatsachen und nach dem, was auf dem Gerät auf dem Spiel steht. Jeder Punkt wird mit seiner Herkunft aufgeführt.
* Jedes Produkt und jede Version, die DENIS aus dem Dienst-Banner eines Geräts gelesen hat (SSH, HTTP, FTP, SMTP, MySQL/MariaDB), nach Software statt nach Gerät gruppiert — dieselben Daten, die die Seite Befunde bereits gegen bekanntermaßen ausgenutzte Schwachstellen und Support-Ende-Daten prüft, über die ganze Flotte gesehen.
* Stehende Schwächen und Ordnungsprobleme in Ihrem Inventar: Anders als Warnungen bleiben sie, bis Sie die Ursache beheben, und verschwinden dann von selbst.
* Befunde, mit denen jemand zu leben beschlossen hat, und warum. Sie zählen wieder, wenn die Zeit abgelaufen ist oder wenn ein Administrator die Entscheidung zurückzieht.
* DENIS beobachtet sie weiter: Es warnt 14 Tage und 3 Tage, bevor eine Entscheidung endet, scannt die mit offenen Ports einmal täglich erneut und vermerkt im Ereignisprotokoll, wenn ein Problem verschwunden ist.

<!-- source-sha256: d6566e4ce0dbdefc86d886c22db19d163740b84a33b476ae07950cca1403b896 -->
