# Spiegeln über VLANs und Tunnel (RSPAN, ERSPAN, VXLAN)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/tunnel-mirroring.md).*

DENIS erfährt aus den Frames, die es sieht, was in einem Netzwerk ist. Der einfachste Weg, ihm den Verkehr eines Switches zu
zeigen, ist ein lokaler Mirror-Port (SPAN), der in eine freie Netzwerkkarte gesteckt ist (`--mirror-iface` oder
Einstellungen > Erfassung > Netzwerkschnittstelle). Diese Seite behandelt die anderen Wege, auf denen ein Mirror DENIS erreicht:

| Zustellung | Was der Collector empfängt | Option von DENIS |
| --- | --- | --- |
| Lokaler SPAN-Port | die gespiegelten Frames, wie sie waren | `--mirror-iface` |
| RSPAN | die gespiegelten Frames, in einem eigenen VLAN (802.1Q-Tag) über die Switches getragen | `--mirror-iface` (sonst nichts einzuschalten) |
| ERSPAN | die gespiegelten Frames in GRE/IP, zur IP-Adresse des Collectors geroutet | `--tunnel-mirror erspan` |
| AWS VPC Traffic Mirroring, Azure vTAP, andere VXLAN-Mirrors | die gespiegelten Frames in VXLAN (UDP 4789) | `--tunnel-mirror vxlan` |

Stand dieser Funktion: neu in 4.1.0, **nur mit von Hand gebauten Frames und öffentlichen Beispielmitschnitten verifiziert, noch
nicht an echten Switches oder Cloud-Mirrors**. Siehe „Verifiziert und nicht verifiziert“ am Ende.

## RSPAN und VLAN-getaggte Frames

RSPAN (Remote SPAN) kopiert den gespiegelten Verkehr in ein besonderes VLAN, das über Trunks zu einem Switch getragen wird, der den
Collector an einem seiner Ports hat. Der Collector sieht dann gewöhnliche Ethernet-Frames, jeder mit einem 802.1Q-Tag, dessen
VLAN-ID das RSPAN-VLAN ist (manche Designs verwenden äußere 802.1ad-„QinQ“-Tags oder zwei 802.1Q-Tags). DENIS braucht dafür nichts
eingeschaltet: Der Tag wird durchgelesen.

Was DENIS mit Tags tut:

- Der Kernel-Mitschnittfilter lässt einen ARP-, IPv4-, IPv6-, DHCP-, mDNS/SSDP-, LLDP-, CDP-, PROFINET- oder GOOSE-Frame mit
  **keinem Tag, einem Tag (802.1Q oder 802.1ad) oder zwei Tags** überall dort zu, wo er den ungetaggten Frame zulässt. Ein dritter
  Tag wird nicht zugelassen und nicht dekodiert.
- Jeder Decoder (ARP, DHCP, mDNS, SSDP, TCP-Signaturen, Verbindungen, passives DNS, IPv6, LLDP/CDP, die Industrieprotokolle) liest
  denselben Frame auf dieselbe Weise, ob er 0, 1 oder 2 Tags trägt.
- Seit 4.1 **hält DENIS** die VLAN-ID eines gespiegelten Frames (seinen äußersten Tag oder, bei einem ERSPAN-Frame ohne eigenen Tag,
  das VLAN im ERSPAN-Header) als **Beleg** am Gerät fest („In VLAN 10, 20 über eth1 gesehen“ im Gerätepanel). Das ändert nicht, was
  ein Gerät *ist*: Ein Gerät ist weiterhin seine MAC-Adresse an einem Standort, und eine auf zwei VLANs gesehene MAC ist **ein
  Gerät**, gekennzeichnet mit „mehrere VLANs: prüfen, ob es ein einzelnes Gerät ist“ (ein Gateway, Router oder Layer-3-Switch wird
  nie gekennzeichnet: Er hat eine Schnittstelle in jedem VLAN). Von einem doppelt getaggten Frame wird nur der äußere Tag gelesen.
  Siehe [was vermerkt wird und was nicht zusammengeführt wird](#vlans-in-41-was-vermerkt-wird-und-was-nicht-zusammengeführt-wird).
  (Die SNMP-Daten des Switches geben weiterhin das VLAN jedes Geräts an, siehe *Netzwerk → Ausstattung*.)

Linux gegenüber macOS und Windows: Viele Netzwerkkarten unter Linux entfernen den äußersten 802.1Q-Tag, bevor der Frame die
Mitschnittbibliothek erreicht, sodass der Kernel-Filter einen ungetaggten Frame sieht. Unter macOS, mit Npcap unter Windows und
auf Linux-Karten ohne VLAN-Offload bleibt der Tag in den Bytes, und der äußere EtherType ist 0x8100 (oder 0x88a8). Filter und
Parser von DENIS beherrschen beides. Wollen Sie die Tags unter Linux sehen, hält `ethtool -K <iface> rxvlan off` sie im Frame. Zum
Dekodieren ist das nicht nötig, **zum Festhalten des VLANs schon**: Entfernt Ihre Netzwerkkarte den Tag, bevor die
Mitschnittbibliothek den Frame sieht, sieht DENIS kein VLAN, hält keines fest und beurteilt jeden Adressanspruch genau wie vor 4.1
(die sichere Richtung). Ob eine bestimmte Karte und libpcap-Version den Tag liefern, hängt vom Treiber ab; prüfen Sie es an Ihren
eigenen Geräten und schalten Sie das Offload auf der Mitschnittschnittstelle ab, wenn das Gerätepanel kein VLAN zeigt, obwohl der
Mirror sie trägt.

### VLANs in 4.1: was vermerkt wird und was nicht zusammengeführt wird

- **Dieselbe Adresse in zwei VLANs.** ARP überquert keine VLAN-Grenze, sodass zwei Geräte, die dieselbe Adresse aus zwei
  *verschiedenen* VLANs beanspruchen, meist zwei Netze sind, die denselben privaten Bereich verwenden, kein Poisoning. DENIS meldet
  den Konflikt trotzdem (die Vorgabe, `alert`, Schweregrad unverändert), sagt es aber in der Warnung: „seen in different VLANs
  (10 and 20); usually address reuse, not spoofing“. Der Administrator kann `quiet` wählen (Einstellung `cross_vlan_conflicts` der
  Störungseinstellungen, API `PUT /api/noise {"cross_vlan_conflicts": "quiet"}`): Ein solcher Konflikt wird dann mit dem Grund
  `other_vlan` im ruhigen Strom gespeichert. Er ist **nie** ruhig, wenn die beanspruchte Adresse die des Gateways ist oder der
  Beanspruchende drei oder mehr Adressen beansprucht, in beiden Modi. Ein Frame ohne sichtbares VLAN zählt als „dasselbe VLAN wie
  alles“, ein ungetaggter Mitschnitt verhält sich also genau wie zuvor.
- **Mirrors getrennter Netze (4.3).** Zwei Mirror-Schnittstellen eines DENIS, die zwei verschiedene Netze tragen, können beide
  VLAN 10 verwenden. Standardmäßig sind alle Schnittstellen ein Netz (ein Mirror und die Hauptschnittstelle sehen meist dasselbe),
  dieselbe Adresse in VLAN 10 auf beiden ist also wie zuvor ein schlichter Konflikt. Ordnen Sie die Schnittstellen getrennten
  Netzen zu (`PUT /api/interfaces/capture/l2-domains`, z. B. `{"networks": {"eth1": "Plant A", "eth2": "Plant B"}}`), und DENIS
  behandelt sie als zwei Netze: Die Warnung sagt „seen in two separate networks (VLAN 10 of Plant A and VLAN 10 of Plant B)“,
  dieselbe `quiet`-Wahl gilt, und innerhalb eines Netzes zählt ein ungetaggter Frame weiterhin als „dasselbe VLAN wie alles“.
- **Nicht zusammengeführt, nicht geraten.** Solange zwei VLANs eine Adresse beanspruchen, wird ein Ergebnis, das ein Gerät nur per
  Adresse nennt (ein Portscan, ein Banner, eine Dienstsonde), übersprungen und gezählt
  (`denis_identity_ambiguous_ip_skips_total`), statt einem der beiden Geräte zugeschlagen zu werden. Der Adressindex behält den
  ersten Inhaber; die Mehrdeutigkeit endet eine Stunde nach dem letzten VLAN-übergreifenden Anspruch.
- **Ein gerouteter Mitschnittpunkt.** Ein Mirror einer Verbindung von Router zu Firewall trägt die ausgehenden Pakete jedes Hosts
  mit der MAC des *Routers*. Vor 4.1 ließ das den Router jede Hostadresse „beanspruchen“ und löste `arp_conflict` mit dem Router
  aus. Die Quelladresse eines ausgehenden Pakets bindet jetzt nur eine Adresse, die niemand hat, löst nie einen Konflikt aus, und
  ein Gerät, dessen Pakete innerhalb von zehn Minuten acht oder mehr verschiedene Quelladressen tragen, gilt als Weiterleiter: An
  es wird nichts gebunden. **Grenze:** Ein Host, der Quelladressen nur in ausgehendem Verkehr fälscht, wird über diesen Weg daher
  nicht mehr gemeldet (sein eigener ARP-Anspruch schon).
- **Nicht in 4.1:** Adressräume (VRFs), eine L2-Domäne als Teil der Identität eines Geräts, das Aufteilen einer MAC in zwei Geräte,
  der innere Tag eines doppelt getaggten Frames, Quellen je Tunnelsitzung. Eine MAC-Adresse, die zwei geklonte Maschinen teilen,
  ist weiterhin ein Gerät (gekennzeichnet, nicht geteilt).

### Lassen Sie Ihre Mirrors nicht überlappen

Jede Mitschnittquelle (die Hauptschnittstelle, jedes `--mirror-iface`) zählt ihren eigenen Verkehr, und die Zählungen werden
**addiert**. Zwei Quellen, die dieselben Pakete sehen (eine Switch-Sitzung auf zwei NICs gespiegelt, ein TAP und ein SPAN
derselben Verbindung, ein auf zwei Schnittstellen zugestelltes ERSPAN), zählen daher jedes Byte zweimal. Standardmäßig
entfernt DENIS die Duplikate nicht ([Doppelte Pakete von einem Mirror](deployment.md#doppelte-pakete-von-einem-mirror)
kann es, je Schnittstelle und über Schnittstellen hinweg). Es schätzt die Überlappung: Stimmen die größten
Konversationen zweier Quellen in den Bytes (auf 10 %) in
drei Zehn-Sekunden-Fenstern in Folge überein, sagt der Zustand „Die Erfassungsquellen eth0 und eth1 scheinen denselben
Datenverkehr zu sehen; die Verkehrsmengen werden doppelt gezählt“, und `denis_capture_source_overlap_ratio{a,b}` zeigt das
Verhältnis. Ein TAP, der jede Richtung auf einer eigenen Schnittstelle liefert, löst es nicht aus (jede Richtung existiert nur auf
einer Quelle). Die beste Abhilfe liegt am Switch: Spiegeln Sie jede Verbindung einmal. Die Schätzung ist ungefähr (die
größten 2.000
Konversationen je Fenster, nicht ausgerichtete Fenster): ein Hinweis, nie eine Korrektur.

Der Filter ist dreimal derselbe Ausdruck: für einen ungetaggten Frame, dann hinter `vlan and` für einen Tag, dann hinter einem
zweiten `vlan and` für zwei Tags. Das Schlüsselwort `vlan` von libpcap verschiebt den Versatz jedes Terms dahinter, und die
Verschiebungen addieren sich, deshalb sind die getaggten Klauseln immer die letzten Terme. Bei eingeschalteter Verbindungsabrechnung
(jede Mirror-Schnittstelle) lässt der Filter außerdem einen noch getaggten Frame anhand seines inneren EtherType an festen
Versätzen zu, ohne das Schlüsselwort `vlan`, sodass ein Mitschnitt, dessen Treiber den Tag im Frame behält, nicht davon abhängt,
wie libpcap `vlan` unter Linux behandelt.

### RSPAN konfigurieren (Cisco Catalyst, IOS / IOS-XE)

Prüfen Sie gegen die Dokumentation Ihrer Firmware; die Befehle unterscheiden sich je nach Modell und Version (manche
Access-Switches brauchen einen Reflector-Port).

Definieren Sie auf jedem Switch im Weg (und auf dem Quell-Switch) das RSPAN-VLAN:

    vlan 999
     name RSPAN
     remote-span

Auf dem Quell-Switch:

    monitor session 1 source interface Gi1/0/1 both
    monitor session 1 destination remote vlan 999

Auf dem Ziel-Switch (demjenigen mit der DENIS-Netzwerkkarte an Port Gi1/0/24):

    monitor session 1 source remote vlan 999
    monitor session 1 destination interface Gi1/0/24

Verbinden Sie Gi1/0/24 mit der in `--mirror-iface` genannten Netzwerkkarte. Die Karte braucht keine IP-Adresse.

## Als IP-Pakete zugestellte Mirrors (ERSPAN, VXLAN, Geneve, GRE)

Ein Switch kann einen Port an einen Collector spiegeln, der nicht am selben Kabel hängt: ERSPAN verpackt jeden gespiegelten Frame
in ein GRE-Paket, das an die IP-Adresse des Collectors adressiert ist. Clouds tun dasselbe mit VXLAN (AWS VPC Traffic Mirroring,
Azure Virtual Network TAP). Bei DENIS kommt das als gewöhnlicher IP-Verkehr auf einer normalen Netzwerkkarte an. Ist ein Tunnel
eingeschaltet, schaut DENIS in diese Pakete hinein und analysiert den **gespiegelten** Frame genau so, als wäre er von einem
lokalen Mirror-Port gekommen.

Was das tut und was nicht:

- Das äußere Paket (vom Loopback des Switches zum Collector oder von der Netzwerkschnittstelle der Cloud zum Collector) wird der
  Analyse **nie** gezeigt. Switch und Collector werden nicht zu Geräten, und ihre Adressen erscheinen nicht in
  Verbindungsdatensätzen. Die Pakete werden nur gezählt (siehe „Zähler“).
- Nur die Frames, die Sie einschalten, werden dekodiert. Für einen Mitschnitt, der keine Tunnel verlangt, ändert sich nichts, und
  der Kernel-Mitschnittfilter wird nur für die eingeschalteten Arten erweitert.
- Nur eine Tunnelebene. Ein gespiegelter Frame, der selbst einer dieser Tunnel ist (ein in einem Mirror getragenes Overlay-Netz),
  wird verworfen und als `nested` gezählt.
- Die VLAN-ID des gespiegelten Frames (ERSPAN trägt sie in seinem Header) wird am Gerät als Beleg festgehalten, wenn der innere
  Frame keinen eigenen Tag hat (siehe oben); die ERSPAN-Sitzungs-ID ist nur eine Zählerbezeichnung.

### Einschalten

Befehlszeile, bei `run` und bei `agent`:

    denis run --iface eth0 --tunnel-mirror erspan
    denis run --iface eth0 --tunnel-mirror erspan,vxlan --flows

`--tunnel-mirror` nimmt eine durch Kommas getrennte Liste. `--erspan` ist eine versteckte Kurzform für `--tunnel-mirror erspan`;
verwenden Sie in Dokumentation und Skripten die Liste.

| Wert | Dekodiert | Hinzugefügter Kernel-Filterterm |
| --- | --- | --- |
| `erspan` | GRE-Protokoll 0x88BE (ERSPAN Type II) und 0x22EB (ERSPAN Type III) | `ip proto 47` (und `ip6 proto 47` mit `--ipv6`) |
| `gre` | GRE-Protokoll 0x6558 (transparentes Ethernet-Bridging, wie es Linux-`gretap` und Open vSwitch senden) | `ip proto 47` |
| `vxlan` | UDP-Port 4789 (RFC 7348) | `ip and udp dst port 4789` (und die `ip6`-Form) |
| `geneve` | UDP-Port 6081 (RFC 8926) | `ip and udp dst port 6081` (und die `ip6`-Form) |

Optionale Positivlisten:

- `--erspan-session <ID>` (wiederholbar, 0-1023): Nur Mirror-Sitzungen mit diesen ERSPAN-Sitzungs-IDs werden analysiert. Alles
  andere wird verworfen und als `filtered` gezählt.
- `--tunnel-vni <VNI>` (wiederholbar, 0-16777215): dasselbe für VXLAN- und Geneve-Netzwerkkennungen.
- `--tunnel-source <IP or CIDR>` (wiederholbar): Nur Tunnelpakete, deren äußere Quelladresse auf der Liste steht (die
  ERSPAN-Ursprungsadresse des Switches, die Cloud-Schnittstelle), werden ausgepackt. Ein Paket aus einer anderen
  Quelle wird als `source` gezählt und als das gewöhnliche Paket analysiert, das es ist, sodass es als Verbindung des
  Geräts erscheint, das es gesendet hat (seit 4.10.1; vorher wurde es übersprungen).
- `--tunnel-dest <IP or CIDR>` (wiederholbar, seit 4.10.1): Nur Tunnelpakete, die an eine Adresse auf der Liste
  gesendet werden, normalerweise die eigene des Collectors, werden ausgepackt; Pakete an andere Adressen sind
  gewöhnlicher Verkehr. Setzen Sie es, wenn DENIS auch die Tunnel anderer sieht, zum Beispiel an einem Mirror-Port.

**Ein Tunnel ist nicht authentifiziert.** Ohne diese Listen packt DENIS jedes GRE- oder VXLAN-Paket der
eingeschalteten Arten aus, das sein Mitschnitt sieht, an welche Adresse es auch gesendet wird, nicht nur Pakete an die
Adresse des Collectors. Wer ein solches Paket dorthin bringen kann, wo der Mitschnitt es sieht, kann Frames einschleusen, die DENIS als
gespiegelten Verkehr analysiert: ein erfundenes Gerät, eine gefälschte ARP-Antwort oder DHCP-Antwort. Zustand erinnert
Sie daran, solange ein Tunnel eingeschaltet und kein `--tunnel-source` gesetzt ist. Ein lokaler Mirror-Port hat
dasselbe Vertrauen nur für die, die sich in das überwachte Netz einstecken können. Setzen Sie `--tunnel-source` auf
die Adresse des Senders (eine Adresse kann von einem Gerät im selben Netz gefälscht werden, setzen Sie also auch
`--tunnel-dest`) und beschränken Sie zusätzlich mit einer Firewall, wer den Collector erreichen kann (und in einer
Cloud mit einer Sicherheitsgruppe oder Netzwerksicherheitsgruppe, die UDP 4789 nur von der Mirror-Quelle erlaubt).

Bei `run` schaltet **Einstellungen > Erfassung > Netzwerkschnittstelle > Erweitert > Spiegel-Tunnel** dieselben vier
Arten ein und aus. Eine gespeicherte Wahl gewinnt gegenüber der Befehlszeile (auch ein gespeichertes „keine“); sie
gilt nach einem Neustart von DENIS, wie die Schnittstellenwahl, weil der Kernel-Filter beim Öffnen des Mitschnitts
gebaut wird. Die Positivlisten für Sitzung, VNI, Quelle und Ziel gibt es nur auf der Befehlszeile.

Äußere IPv6-Pakete werden nur mit `--ipv6` betrachtet. Ein Tunnel dekodiert auf jeder Mitschnittschnittstelle (der Haupt- und
jedem `--mirror-iface`); damit der gespiegelte Verkehr als Verbindungen abgerechnet oder als Industrieprotokoll dekodiert wird,
braucht der Mitschnitt den weiten Filter wie bei jedem Mirror (`--flows`, eine Mirror-Schnittstelle oder `--profile ot`).

### Genau das wird akzeptiert

Alles andere auf diesen Protokollen wird als verworfen gezählt, nie erraten.

- **Außen**: Ethernet (bis zu zwei VLAN-Tags werden durchschaut), dann IPv4 oder mit `--ipv6` IPv6 und kein Erweiterungsheader
  außer einem Fragmentheader. Protokoll 47 (GRE) oder UDP.
- **GRE** (RFC 2784 mit den Feldern Schlüssel und Sequenz aus RFC 2890): Prüfsummen-, Schlüssel- und Sequenzfelder werden nach
  ihren Flag-Bits übersprungen, und eine vorhandene Prüfsumme wird verifiziert (eine falsche wird als `checksum` verworfen; bei
  einem durch die Snapshot-Länge gekürzten Mitschnitt lässt sie sich nicht verifizieren). Das Routing-Bit, das
  Strict-Source-Route-Bit, die Recursion-Control-Bits und eine GRE-Version ungleich null werden abgelehnt (`unsupported`).
- **ERSPAN Type II** (GRE-Protokoll 0x88BE): ein 8-Byte-Header, dessen Versionsfeld 1 sein muss (sonst `version`); die
  10-Bit-Sitzungs-ID und das Truncated-Bit werden gelesen. Der gespiegelte Ethernet-Frame folgt.
- **ERSPAN Type III** (GRE-Protokoll 0x22EB): ein 12-Byte-Header, dessen Versionsfeld 2 sein muss, der Frametyp muss 0 sein
  (Ethernet; Typ 2, ein IP-Paket ohne Ethernet-Header, ist `unsupported`), ein 8-Byte-Plattform-Subheader, wenn das O-Bit gesetzt
  ist, dann der Ethernet-Frame. Die Richtung (ein- oder ausgehend) wird gelesen, aber nicht verwendet.
- **ERSPAN „Type I“** (ein GRE-Paket mit Protokoll 0x88BE und ganz ohne ERSPAN-Header) wird **nicht** akzeptiert: Es lässt sich
  nicht von einem fehlerhaften Type-II-Header unterscheiden, und es liegt keine Spezifikation vor, um es zu prüfen.
- **Reines GRE** (`gre`, Protokoll 0x6558): Der Ethernet-Frame folgt direkt auf den GRE-Header.
- **VXLAN**: Flag-Byte 0x08 (VNI gültig) oder 0x88 (mit dem Group-Policy-Bit); reservierte Bytes werden ignoriert, wie RFC 7348 es
  verlangt; alles andere (VXLAN-GPE, reservierte Flag-Bits) ist `unsupported`. Die UDP-Prüfsumme wird nicht verifiziert
  (VXLAN-Sender senden üblicherweise 0).
- **Geneve**: Version 0, Protokolltyp 0x6558, Optionen nach ihrer Länge übersprungen; ein OAM-Frame oder einer mit dem Bit für
  kritische Optionen ist `unsupported` (ihre Bedeutung wird nicht verstanden, der Frame wird also nicht erraten).
- **ERSPAN-Marker-Pakete** (UDP 8880, erste Bytes 00 40 22 eb), die ein Cisco-Nexus-Switch neben seinen Sitzungen sendet, tragen
  einen Zeitstempel, keinen gespiegelten Frame: als `marker` gezählt. (Erkannt anhand der zwei Nexus-Mitschnitte im
  Wireshark-Wiki; der Feldaufbau ist nirgends dokumentiert, wo DENIS ihn prüfen könnte, deshalb wird nur dieses Präfix
  verglichen.)
- **Grenzen**: Der gespiegelte Frame muss mindestens 14 und höchstens 9.216 Bytes groß sein (`inner_size`); jedes
  Längenfeld wird gegen das Paket und gegen die vom Mitschnitt gemeldete Leitungslänge geprüft (eine „lügende“ Länge
  ist `malformed`); ein äußeres Paket, das ein IP-**Fragment** ist, wird nicht zusammengesetzt (`fragment`; die
  späteren Fragmente eines Datagramms sagen nicht, was sie tragen: Mit einer Quell- oder Zielliste oben wird jedes spätere GRE- oder UDP-Fragment
  von und an Adressen auf den Listen übersprungen; ohne Liste nur die eines Datagramms, dessen erstes Fragment ein
  Tunnelpaket war, und die anderen werden als gewöhnlicher Verkehr gelesen (4.10.1)); je
  Paket wird nichts alloziert.

### Zähler, Zustand und Metriken

`/metrics` (Prometheus-Format, wie die anderen `denis_`-Metriken):

| Metrik | Bedeutung |
| --- | --- |
| `denis_tunnel_frames_total{kind}` | entkapselte und analysierte gespiegelte Frames; `kind` ist `erspan2`, `erspan3`, `gre`, `vxlan`, `geneve` |
| `denis_tunnel_dropped_total{reason}` | übersprungene Tunnelpakete: `fragment`, `malformed`, `unsupported`, `version`, `checksum`, `filtered`, `inner_size`, `nested`, `marker`; und `source`, das hier gezählt, aber als gewöhnliches Paket analysiert wird |
| `denis_tunnel_session_frames{kind,session}` | Frames je ERSPAN-Sitzungs-ID oder VXLAN-/Geneve-VNI seit dem Start (höchstens 1.024 Sitzungen werden verfolgt; weitere werden nicht aufgeführt) |
| `denis_tunnel_seen_while_off_total{kind}` | ERSPAN- oder VXLAN-Pakete, die eintrafen, während dieser Decoder ausgeschaltet war |

Die Zustandsseite sagt es, wenn Tunnelverkehr den Collector erreicht, während er ausgeschaltet ist
(„GRE/ERSPAN-Verkehr erreicht diesen Collector, aber die Auswertung ist ausgeschaltet ... --tunnel-mirror erspan“),
wenn ein stetiger Anteil der Tunnelpakete fragmentiert ankommt (siehe MTU unten), und wenn Tunnel von jedem Sender
ausgepackt werden.

`denis replay capture.pcap` dekodiert jede in einer Mitschnittdatei gefundene Tunnelart und gibt eine Zeile
„mirror tunnels: N mirrored frames decoded, M tunnel packets skipped (...)“ aus. Ein am Collector mit
`tcpdump -i eth0 -w erspan.pcap 'ip proto 47 or udp port 4789'` aufgenommener Mitschnitt lässt sich als das gespiegelte Netz
abspielen.

### Welche Schnittstelle, und was der Collector braucht

- Der Tunnel ist an eine **IP-Adresse des Collectors** adressiert. Die Mirror-Quelle muss dorthin routen können. Schneiden Sie auf
  der Schnittstelle mit, die diese Adresse besitzt: normalerweise dieselbe Netzwerkkarte wie `--iface`, eine gewöhnliche
  Schnittstelle, kein Mirror-Port. Sie braucht keinen Promiscuous-Modus (die Pakete sind an sie adressiert); DENIS verlangt ihn
  trotzdem, wo der Treiber es zulässt.
- Der Kernel des Collectors lauscht nicht auf GRE oder VXLAN, deshalb beantwortet er jedes Paket mit einem ICMP „protocol/port
  unreachable“ an den Switch. Der Mitschnitt geschieht vor der Firewall, sie zu verwerfen verliert also nichts und beendet die
  Antworten:

      iptables -I INPUT -p gre -j DROP
      iptables -I INPUT -p udp --dport 4789 -j DROP

- Eine Mirror-Schnittstelle ohne IP-Adresse (`--mirror-iface`, für lokalen SPAN) kann keinen Tunnel empfangen: Verwenden Sie die
  Schnittstelle, die die Adresse hat.
- ERSPAN braucht den gespiegelten Verkehr jeder Sitzung, die der Switch sendet (mehrere Sitzungen können an einen Collector gehen,
  unterschieden durch die Sitzungs-ID und die Quelladresse).

### MTU und Fragmentierung

Der Tunnel fügt jedem gespiegelten Frame einen Header hinzu: ERSPAN Type II sind 20 (IPv4) + 8 (GRE mit Sequenznummer) + 8
(ERSPAN) = **36 Bytes** zusätzlich zum gespiegelten Ethernet-Frame, Type III 40 oder 48, VXLAN 20 + 8 + 8 = 36 (50 mit dem äußeren
Ethernet-Header, die Zahl, die Hersteller nennen). Ein gespiegelter Frame von 1.514 Bytes wird also zu einem Paket von etwa 1.550
Bytes, das nicht in einen gewöhnlichen 1.500-Byte-Pfad passt. Was dann geschieht, hängt vom Sender ab: Er fragmentiert das äußere
Paket (DENIS **setzt** Fragmente **nicht zusammen**, diese Frames gehen also verloren und werden als `fragment` gezählt), kürzt
den gespiegelten Frame (ERSPAN-`T`-Bit) oder verwirft ihn.

Beheben Sie es auf dem Weg: Heben Sie die MTU zwischen Mirror-Quelle und Collector um mindestens 60 Bytes über den größten
gespiegelten Frame an (durchgehende 9.000-Byte-Jumbo-Frames sind die saubere Antwort) oder sagen Sie dem Switch, gespiegelte
Frames zu kürzen, wo er das kann (viele ERSPAN-Quellen haben eine `mtu`- oder Kürzungseinstellung; die Header sind es, die ein
Gerät identifizieren).
Der Mitschnitt selbst behält die ersten 1.600 Bytes jedes Pakets; ein größerer gespiegelter Frame wird aus seinem ersten Teil
analysiert, und seine volle Länge wird dennoch aus den äußeren Headern gezählt.

### Durchsatz

Jedes gespiegelte Byte kommt als Tunnelbytes plus etwa 50 Bytes je Frame erneut auf einer normalen Netzwerkkarte an. Ein
10-Gbit/s-Port, der auf eine 1-Gbit/s-Karte des Collectors gespiegelt wird, verliert Pakete, und der Verlust ist am Switch still;
DENIS zeigt Kernel-Drops auf der Zustandsseite. Messen Sie mit `examples/tunnel_decap_bench.rs`
(`cargo run --release --example tunnel_decap_bench`): Einen Frame zu entkapseln kostet ein kleines Vielfaches der Kosten, einen
gewöhnlichen zu betrachten. Spiegeln Sie vorzugsweise die Ports, die Sie brauchen (Uplinks, Serverports), nicht alles, und nutzen
Sie die Sitzungs-Positivliste, wenn ein Switch mehrere Sitzungen an einen Collector sendet.

### Den Sender konfigurieren

Prüfen Sie jedes Beispiel gegen die Dokumentation Ihrer Firmware: Die Syntax unterscheidet sich je nach Version und Modell, und
diese Beispiele wurden nicht auf echter Hardware ausgeführt (siehe „Verifiziert und nicht verifiziert“). `192.0.2.10` ist der
Collector, `192.0.2.1` der Switch.

**Cisco IOS-XE (Catalyst 9000 und andere, die ERSPAN-Quellsitzungen unterstützen)**

    monitor session 1 type erspan-source
     source interface GigabitEthernet1/0/1
     destination
      erspan-id 100
      ip address 192.0.2.10
      origin ip address 192.0.2.1
     no shutdown

**Cisco NX-OS (Nexus)**

    monitor session 1 type erspan-source
      erspan-id 100
      vrf default
      destination ip 192.0.2.10
      source interface ethernet 1/1 both
      no shut

NX-OS wählt auf Versionen, die Type III unterstützen, außerdem den Headertyp je Sitzung (`header-type 2` oder `3`); beide werden
dekodiert. Ein Nexus-Switch sendet zusätzlich Marker-Pakete (siehe oben).

**Arista EOS** kann auf manchen Plattformen an ein GRE-Tunnelziel spiegeln (`monitor session ... destination tunnel mode gre
...`). Die genauen Optionen und welcher GRE-Protokolltyp gesendet wird, unterscheiden sich je nach Plattform; **prüfen Sie, ob er
ERSPAN (GRE-Protokoll 0x88BE) oder reines Ethernet-in-GRE (0x6558) sendet**, und schalten Sie entsprechend `erspan` oder `gre` ein.

**Juniper, MikroTik, Ubiquiti, FS und andere**: nicht abgedeckt. Das Streaming des Paket-Sniffers von MikroTik verwendet TZSP
(UDP 37008) und wird **nicht** unterstützt. Verwenden Sie den ERSPAN- oder Ethernet-in-GRE-Mirror eines Herstellers, falls er
einen hat, und sagen Sie in einem Fehlerbericht welchen, mit einem am Collector aufgenommenen Mitschnitt:
`tcpdump -i <iface> -w erspan.pcap -c 200 'ip proto 47 or udp port 4789'`.

**Ein Linux-Host als Sender** (nützlich für einen ersten Test ohne Switch; iproute2 und der Kernel dokumentieren diese):

    # ERSPAN Type II toward the collector, session id 100
    ip link add dev erspan1 type erspan local 192.0.2.1 remote 192.0.2.10 seq key 100 erspan_ver 1 erspan 123
    ip link set erspan1 up
    # mirror everything arriving on eth1 into it
    tc qdisc add dev eth1 ingress
    tc filter add dev eth1 parent ffff: matchall action mirred egress mirror dev erspan1

    # the same as plain Ethernet-in-GRE or VXLAN (VNI 42)
    ip link add dev gretap1 type gretap local 192.0.2.1 remote 192.0.2.10
    ip link add dev vxlan1 type vxlan id 42 dstport 4789 local 192.0.2.1 remote 192.0.2.10

### AWS VPC Traffic Mirroring

AWS kopiert den Verkehr einer Quell-Netzwerkschnittstelle als VXLAN (UDP 4789) an ein Ziel. Das Ziel kann eine
Netzwerkschnittstelle der Instanz sein, auf der DENIS läuft. Quellen und Ziele müssen unterstützte Instanztypen sein (AWS
dokumentiert welche; zum Zeitpunkt der Niederschrift Nitro-basierte Instanzen).

    aws ec2 create-traffic-mirror-target --network-interface-id eni-0target...
    aws ec2 create-traffic-mirror-filter --description "all"
    aws ec2 create-traffic-mirror-filter-rule --traffic-mirror-filter-id tmf-... \
        --traffic-direction ingress --rule-number 100 --rule-action accept \
        --source-cidr-block 0.0.0.0/0 --destination-cidr-block 0.0.0.0/0
    aws ec2 create-traffic-mirror-filter-rule --traffic-mirror-filter-id tmf-... \
        --traffic-direction egress --rule-number 100 --rule-action accept \
        --source-cidr-block 0.0.0.0/0 --destination-cidr-block 0.0.0.0/0
    aws ec2 create-traffic-mirror-session --network-interface-id eni-0source... \
        --traffic-mirror-target-id tmt-... --traffic-mirror-filter-id tmf-... \
        --session-number 1 --virtual-network-id 42

Auf der DENIS-Instanz: Erlauben Sie eingehendes UDP 4789 in ihrer Sicherheitsgruppe von der Adresse der Quelle, führen Sie
`denis run --iface <the target's interface> --tunnel-mirror vxlan --tunnel-vni 42 --tunnel-source <the source interface's private address>`
aus und verwerfen Sie die Pakete wie oben in der Host-Firewall. Was ein Cloud-Mirror zeigt, ist IP-Verkehr: **In einer VPC gibt
es keine ARP- oder DHCP-Broadcasts**, was DENIS über die gespiegelte Instanz erfährt, sind also ihre Verbindungen und Protokolle
und (aus dem inneren Frame) ihre Schnittstellenadresse, keine Nachbarschaftserkennung. AWS fügt je Paket etwa 50 Bytes hinzu;
siehe den MTU-Abschnitt (die Option `--packet-length` einer Sitzung kürzt gespiegelte Pakete).

### Azure Virtual Network TAP (vTAP)

Azures Virtual Network TAP kopiert den Verkehr einer Netzwerkschnittstelle in VXLAN gekapselt an ein Ziel (eine
Netzwerkschnittstelle oder ein Front-End eines internen Load Balancers). Microsoft dokumentiert dafür eine feste VXLAN-Kennung, und
die Verfügbarkeit der Funktion hat sich geändert (Vorschau oder allgemeine Verfügbarkeit je nach Region und Zeit): Lesen Sie die
aktuelle Dokumentation von Microsoft und führen Sie dann `denis run --iface <the destination's interface> --tunnel-mirror vxlan`
aus, wobei die Netzwerksicherheitsgruppe UDP 4789 zum Collector erlaubt. Wie bei AWS ist IP-Verkehr zu erwarten, nicht ARP oder
DHCP.

## Verifiziert und nicht verifiziert

Ehrlich, in der Reihenfolge der Sicherheit:

**Verifiziert (automatisierte Tests und was sie abdecken)**

- libpcap kompiliert jeden Filterstring, den DENIS baut, und der kompilierte Filter lässt getaggte (802.1Q, 802.1ad, doppelt) und
  ungetaggte Frames jedes Protokolls gleichermaßen und nur die äußeren Pakete jeder aktivierten Tunnelart zu. Das ist libpcap auf
  einem toten Ethernet-Handle: **Der Linux-spezifische VLAN-Offload-Pfad von libpcap wird nicht durchlaufen**.
- Jeder Protokollparser liest denselben Frame identisch mit 0, 1 oder 2 VLAN-Tags, und die VLAN-ID jedes (äußeren, inneren und des
  Headerfelds von ERSPAN II/III) wird so gelesen, wie die Unit-Tests es sagen.
- Von Hand gebautes ERSPAN II und III (mit und ohne Plattform-Subheader), GRE (jede Kombination aus Prüfsumme, Schlüssel,
  Sequenz), VXLAN, Geneve (mit Optionen), äußere IPv6-Pakete, VLAN-getaggte äußere Frames, Fragmente, lügende Längen,
  verschachtelte Tunnel, Kürzung an jedem Byte-Versatz, Tausende zufällig beschädigte Pakete und ein Fuzz-Target
  (`fuzz/fuzz_targets/tunnel.rs`).
- Zwei echte öffentliche Mitschnitte: die ERSPAN-Marker-Pakete eines Cisco Nexus im Wireshark-Wiki (der Decoder erkennt sie und
  macht keinen Verkehr daraus). **Es wurde in diesem Wiki kein öffentlicher Mitschnitt tatsächlicher ERSPAN-gekapselter Frames
  gefunden**: Die Datenpaketformate oben wurden aus der ERSPAN-Spezifikation und der Implementierung des Linux-Kernels gebaut,
  nicht gegen den Mitschnitt eines Herstellers geprüft.
- `denis replay` einer Mitschnittdatei mit jeder Tunnelart.

**Nicht verifiziert**

- Irgendein echter Switch, Router oder Cloud-Dienst als Sender: Die genauen Bytes, die Cisco, Arista, AWS und Azure senden
  (Feldwerte, Verwendung der GRE-Flags, optionale Felder, das Markerformat jenseits seiner ersten vier Bytes), sind nur gegen
  Spezifikationen und Dokumentation geprüft.
- Das Verhalten der `vlan`-Klauseln von libpcap auf einer echten Linux-Schnittstelle mit und ohne VLAN-Offload.
- Durchsatz bei Leitungsgeschwindigkeit auf echter Hardware (der Benchmark misst nur die Entkapselungskosten je Frame).
- ERSPAN-Type-III-Frametypen außer Ethernet, GRE-Routing, VXLAN-GPE, Geneve-Optionen: bewusst nicht dekodiert.
- Das Path-MTU-Verhalten jedes Senders (fragmentieren, kürzen oder verwerfen).

Tests an echter Hardware sind geplant; bis sie erfolgt sind, behandeln Sie einen Mirror eines Herstellers, den Sie nicht haben
funktionieren sehen, als nicht verifiziert, und senden Sie einen Mitschnitt (siehe oben), wenn er sich nicht dekodieren lässt.

## Details aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen abgedruckt waren. Die Konsole zeigt eine Kurzfassung hinter der kleinen Schaltfläche (i) neben der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Spiegelschnittstellen sind optional und dienen nur dem Mitschnitt: nie angesprochen, nie zur Erkennung verwendet. Verwenden Sie eine an einem Switch-Mirror- oder SPAN-Port, um Verkehr zwischen anderen Geräten zu sehen. Gespeichert mit der Schaltfläche „Speichern“ oben.

<!-- source-sha256: 077f2821d72869de1445097bc7f3f898bb98f5a20155c5c8f7205066a4302873 -->
