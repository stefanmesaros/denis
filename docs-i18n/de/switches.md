# Switches und die physische Topologie (SNMP)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/switches.md).*

*Netzwerk* → **Karte** ist eine einzige Karte: Ihre Netzwerkgeräte (Switches, Firewalls, Router, Access Points, Controller) mit den Kabeln
dazwischen, jedes als bestätigt, beste Vermutung oder von Hand gesetzt markiert (siehe unten), und, wenn Sie danach fragen, die Geräte unter
jedem Switch-Port. Klicken Sie auf einen Switch, um seine Ports und das, was jeweils angeschlossen ist, zu sehen; **Ausstattung** zeigt dieselben Ports als Raster. Sie
brauchen Switches, die auf SNMP antworten, deshalb sagen Sie DENIS, welche es lesen soll.

![Netzwerk → Ausstattung: die Switches, die DENIS liest, und eine geöffnete UniFi-Controller-Zeile](../../docs/img/network-equipment.png)

## Was DENIS liest

Für jeden Switch, den Sie hinzufügen (*Netzwerk* → **Ausstattung** → **+ Gerät hinzufügen…**), liest DENIS alle paar Minuten, und es liest nur:

| MIB | Wofür |
|---|---|
| system (`sysDescr`, `sysName`) | Name und Beschreibung des Switches |
| IF-MIB (`ifName`, sonst `ifDescr`; `ifAlias`, `ifOperStatus`, `ifAdminStatus`, `ifType`, `ifHighSpeed`) | die Ports: Name, die von jemandem eingetippte Bezeichnung, up oder down (Link), ein- oder ausgeschaltet (administrativ), physisch oder nicht, Geschwindigkeit |
| LLDP-MIB (`lldpRemTable`, `lldpLocChassisId`) | was jeder Port am anderen Kabelende sieht: ein anderer Switch, ein Access Point, ein Telefon: so wie sich dieses Gerät selbst ankündigt |
| Q-BRIDGE-MIB (`dot1qTpFdbPort`), sonst BRIDGE-MIB (`dot1dTpFdbPort`) | die Weiterleitungstabelle: welche MAC-Adresse an welchem Port gelernt wurde |

Wo der Switch sie hat, liest eine Abfrage auch, wozu der Port dient: Link-Aggregation (IEEE8023-LAG-MIB
`dot3adAggPortAttachedAggID`, IF-MIB `ifStackStatus`) und CDP-Nachbarn (CISCO-CDP-MIB `cdpCacheTable`), und auf **Cisco
IOS** den 802.1Q-Trunk-Modus jedes Ports (CISCO-VTP-MIB `vlanTrunkPortDynamicStatus`) und die VLAN-Liste (CISCO-VTP-MIB
`vtpVlanTable`, sonst die Access-VLANs der Ports). Die Portsteuerung nutzt diese, um vor Trunks, Aggregationsmitgliedern und
Infrastruktur zu warnen (nur von Hand, mit abzuhakenden Warnungen); nichts anderes stützt sich darauf.

Ist der Port-Zustand für einen Switch eingeschaltet (experimentell, 4.6.0), nimmt dieselbe Lesung auch die Verkehrs- und Fehlerzähler
seiner Ports und die Laufzeit des Switches mit, nur lesend: siehe [Port-Zustand](#portzustand-datenverkehr-fehler-und-neustarts-experimentell-460).

Eine Abfrage liest immer nur, stets mit der Lese-Community (SNMPv2c) oder dem Lesebenutzer (SNMPv3). DENIS schreibt
**drei Objekte** und sonst nichts: `ifAdminStatus` **eines Ports** (ihn aus- und einschalten) und für das Quarantäne-VLAN `vmVlan` (Cisco IOS)
oder `dot1qPvid` (andere Switches, experimentell) **eines Ports**. Nur für einen Switch, dem Sie eine eigene **Schreib-Community** oder einen
**Schreibbenutzer** gegeben haben, und nur wenn ein **Administrator es verlangt und bestätigt**, mit seinem Passwort (siehe
[Einen Port deaktivieren](#einen-port-deaktivieren)), wenn eine von Ihnen gesetzte Zeit endet oder wenn Sie es der
[Automatisierung](enforcement.md#automatisierung) erlauben. Ein Switch ohne
Schreib-Community wird nie beschrieben. SNMPv2c verschlüsselt und signiert seine Antworten nicht (dokumentiert, RFC
3584 und RFC 3414): Wer auf dem Weg zwischen DENIS und dem Switch sitzt, kann sie lesen und ändern, die Tabellen, wer
wo eingesteckt ist, eingeschlossen. Verwenden Sie bei einem Switch, dessen Ports DENIS abschalten darf, SNMPv3 mit
Authentifizierung und Verschlüsselung, oder halten Sie seine Verwaltung in einem eigenen Netzwerk. Der Plan einer
Port-Aktion an einem über SNMPv2c gelesenen Switch sagt das auch (4.10.1). Eine Tabelle, die ein Switch nicht
implementiert, wird einfach weggelassen; nur ein Switch, der gar nicht antwortet, ist ein Fehler, angezeigt in der
Zeile des Switches mit dem Grund.

## Jeder verwaltete Switch mit Standard-SNMP (Experimentell, 4.3)

Ein Switch, der kein Cisco IOS ist, braucht keine besondere Unterstützung, um **gelesen** zu werden. DENIS liest die oben aufgeführten Standardtabellen bei
jedem Fabrikat, nennt das Fabrikat und sagt in den Details des Switches (*Netzwerk* → *Ausstattung*, die Zeile des Switches öffnen), was es
gefunden hat und was es mit diesem Switch nicht tun kann. Nichts an diesem Schritt schreibt auf einen Switch.

**Das Fabrikat** kommt aus `sysObjectID` (die Zahl nach `1.3.6.1.4.1.` ist die SNMP-Enterprise-Nummer des Herstellers) und
`sysDescr`, über eine Tabelle von etwa 80 Zeilen im Programm (`src/snmp_profile/vendors.tsv`): Cisco, HPE und Aruba
(ArubaOS-Switch, ArubaOS-CX), Juniper, MikroTik, Ubiquiti, Netgear, TP-Link, D-Link, Zyxel, Dell, Extreme, Huawei, Fortinet
(FortiSwitch) und einige mehr. Das Modell ist eine beste Vermutung aus der Beschreibung (oder ENTITY-MIB `entPhysicalModelName`) und kann
leer sein. Ein Switch, den niemand aufgeführt hat, wird trotzdem gelesen: Die Details sagen „Hersteller nicht erkannt“ und machen mit den Standardtabellen weiter.
Das Fabrikat ändert kein Verhalten; es wird nur angezeigt.

**Was gelesen wird und was jede Tabelle liefert:**

| Tabelle | Was DENIS daraus gewinnt |
|---|---|
| IF-MIB `ifTable` / `ifXTable` | Ports: Name, Link, Geschwindigkeit, ein- oder ausgeschaltet |
| BRIDGE-MIB `dot1dBasePortIfIndex`, `dot1dTpFdbPort` | welche Schnittstelle jeder Bridge-Port ist; die ältere Weiterleitungstabelle |
| Q-BRIDGE-MIB `dot1qTpFdbPort`, `dot1qVlanFdbId`, `dot1qPvid`, `dot1qVlanStaticName` | wer an welchem Port in welchem VLAN angeschlossen ist; das Access-VLAN jedes Ports |
| Q-BRIDGE-MIB `dot1qVlanStaticEgressPorts`, `dot1qVlanStaticUntaggedPorts` (sonst `dot1qVlanCurrentEgressPorts` und `dot1qVlanCurrentUntaggedPorts`) | in welchen VLANs jeder Port **tagged** und **untagged** Mitglied ist |
| LLDP-MIB | die Nachbarn, die jeder Port sieht |
| ENTITY-MIB `entPhysicalModelName`, POWER-ETHERNET-MIB | jeweils einmal abgefragt, nur um festzuhalten, ob der Switch sie hat (und einen Modellnamen) |

**Access- und Trunk-Ports.** Ein Port, der in **zwei oder mehr** VLANs tagged ist, wird als Trunk behandelt (eine Warnung bei Port-Aktionen,
kein VLAN-Wechsel). Ein Port, der nur untagged Mitglied ist, wird nur dann als kein Trunk festgehalten, wenn beide Port-Listen bis zum Ende gelesen wurden und jeder Bridge-Port auf eine Schnittstelle abgebildet werden konnte. Ein einzelnes getaggtes VLAN reicht nicht, um von einem Trunk zu sprechen, weil ein
Telefon-Port genauso aussieht. Alles andere bleibt wie zuvor unbekannt.

**Grenzen.** Jede Anfrage ist wie der Rest der Abfrage begrenzt (Zeilen, Zeit und Bytes je Tabelle; die VLAN-Port-Listen werden bei je 1.024 Byte abgeschnitten, 2.000 Ports und 4.094 VLANs). Eine Tabelle, die der Switch nicht anbietet, wird weggelassen und in den
Details des Switches genannt, nie als Fehler; eine an einer Grenze abgeschnittene Tabelle wird als unvollständig angezeigt, und eine Tabelle, die nur teilweise da ist (zum Beispiel Port-Listen, die sich nicht Schnittstellen zuordnen lassen, weil der Switch keine Bridge-Port-Abbildung liefert), zählt als teilweise: DENIS sagt das dann und
handelt nicht an diesen Ports. Einfache „Smart“-Switches (die D-Link-DGS-1100-Familie ist das Beispiel) implementieren oft nur einen Teil der
Q-BRIDGE-MIB oder über die Schnittstellentabelle hinaus gar nichts davon.

**Port-Steuerung auf diesen Switches.** Das Ausschalten eines Ports nutzt bei jedem Fabrikat den Standard-Schreibvorgang auf `ifAdminStatus` (validiert
auf einem D-Link DGS-1100-08V2). Das Verschieben eines Ports in das Quarantäne-VLAN auf einem Switch, der kein Cisco IOS ist, läuft nur über die
**experimentelle generische SNMP-Steuerung** (4.3): standardmäßig aus und je Switch von einem Administrator eingeschaltet, nur nach einem
bestandenen Schreibtest an einem freien Port, nur an Access-Ports, die diese Lesung beweist (vollständige VLAN-Port-Listen, ein untagged VLAN,
das der `dot1qPvid` des Ports ist, kein getaggtes, der Ort des Geräts vom Switch gelesen), wobei die Port-Listen nach
dem Schreiben zurückgelesen werden. Siehe [Port-Steuerung: SNMP-Switches](nac/snmp.md#experimentell-generische-snmp-steuerung-jeder-switch-der-nicht-cisco-ios-ist)
für die Schritte, den Schreibtest und wie Sie melden, was Ihr Switch getan hat.

**So prüfen Sie, was Ihr Switch antwortet**, von jedem Rechner aus, der ihn abfragen darf (Community und Adresse ersetzen; für SNMPv3 `-v3`-
Optionen ergänzen). Gibt eine Zeile nichts aus, bekommt DENIS diese Tabelle auch nicht:

```
snmpget  -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.1.2.0                  # sysObjectID: the make
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.31.1.1.1.1             # ifName: the ports
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.1.4.1.2             # dot1dBasePortIfIndex: bridge port -> interface
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.2.2.1.2         # dot1qTpFdbPort: who is plugged in where, with the VLAN
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.4.3.1.2             # dot1dTpFdbPort: the older table
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.4.5.1.1         # dot1qPvid
snmpwalk -v2c -c COMMUNITY SWITCH 1.3.6.1.2.1.17.7.1.4.3.1           # dot1qVlanStatic: names, egress and untagged port lists
snmpwalk -v2c -c COMMUNITY SWITCH 1.0.8802.1.1.2.1.4.1.1.9           # lldpRemSysName: LLDP neighbours
```

Dieselben Antworten lassen sich als Rohabzug für einen Fehlerbericht speichern (*Jetzt lesen* eines Administrators mit `?raw=1`, siehe die API-Seite);
er enthält nie eine Community.

### Was DENIS von einem Switch lesen kann

Nach jeder Lesung führen die Details des Switches (*Netzwerk* → *Ausstattung*, die Zeile öffnen) in klaren Worten auf, was dieser Switch beantwortet hat
und was nicht, für jedes Fabrikat, ob aufgeführt oder nicht. Ein Fabrikat, das niemand aufgeführt hat, wird auf dieselbe Weise über die Standardtabellen gelesen, ist
mit **SNMP-Port-Auslesen: Experimentell** markiert und erhält keine Port-Steuerung. Die Markierung wird nicht an einem Router oder einer Firewall angezeigt, die DENIS nicht als Switch nutzt, nicht an
Geräten mit eigenem Konnektor und nicht am D-Link DGS-1100, dessen Port aus und ein verifiziert ist. Eine Zeile wird nur für das angezeigt, was der Switch wirklich beantwortet hat:

* **Ports** (IF-MIB): Name, Link, Geschwindigkeit, ein- oder ausgeschaltet.
* **Wer an welchem Port angeschlossen ist** (BRIDGE-MIB `dot1dTpFdbPort`, Q-BRIDGE-MIB `dot1qTpFdbPort`; auf Cisco IOS eine Tabelle je VLAN, gelesen mit `community@vlan` oder dem SNMPv3-Kontext `vlan-<id>`), und **das VLAN jedes Geräts**.
* **VLANs**: die Liste und die Namen (`dot1qVlanStaticName`) und zu welchen VLANs jeder Port gehört, tagged oder untagged (`dot1qVlanStaticEgressPorts` / `dot1qVlanStaticUntaggedPorts`, `dot1qPvid`).
* **Nachbarn**: LLDP (LLDP-MIB `lldpRemTable`) und auf Cisco CDP.
* **Power over Ethernet** (POWER-ETHERNET-MIB): ob der Switch darauf antwortet. Nur lesend.

Fehlt eine Tabelle, wird stattdessen ein kurzer Grund angezeigt (zum Beispiel *keine Weiterleitungstabelle über SNMP*, *LLDP ist aus oder wird nicht
angeboten*, *die VLAN-Tabelle wurde nur zum Teil beantwortet*). Belege: **dokumentiert** (die Tabellennamen und OIDs sind die Standard-MIBs, RFC 4188,
RFC 4363, RFC 3621, IEEE 802.1AB); **verifiziert** (2026-10: Cisco Catalyst 2960-X und D-Link DGS-1100-08V2, siehe unten); jedes andere Fabrikat
**beste Vermutung**, bis ein echter Switch dieses Fabrikats geantwortet hat.

### Port-Verknüpfung: der Port eines Access Points oder Switches, den ein Controller nicht genannt hat

Ein Controller (FortiGate, Meraki, Omada, UniFi, Catalyst 9800) sagt oft, an welchem Switch ein Access Point hängt, aber nicht, an welchem
Port. Wenn dieser Switch einer ist, den DENIS über SNMP liest, ergänzt DENIS den Port aus dem, was der Switch selbst zeigt. Es nutzt, was
schon gelesen ist (keine zusätzliche Abfrage), und nur, wenn die Antwort sicher ist:

* **Zuerst über LLDP:** Der Switch führt den Access Point an einem Port als Nachbarn auf (seine Chassis-ID ist die MAC-Adresse des Geräts oder
  sein Systemname ist der Name des Geräts). **Sonst über die MAC-Tabelle:** Die MAC-Adresse des Geräts wird an genau einem Port gelernt,
  der ein einfacher Access-Port ist.
* **Nie geraten:** Der Port bleibt leer, wenn die MAC-Adresse an zwei Ports, nur an Uplinks oder Trunks oder gar nicht gesehen wird; wenn
  der Controller bereits einen Port geliefert hat; wenn die Verbindung ein WLAN-Mesh ist; oder wenn das übergeordnete Gerät kein von DENIS gelesener Switch ist (ein Port eines anderen
  Switches wäre der falsche Kasten).
* **Auf der Karte:** Die Verbindung zeigt den Port, und die Zeile sagt *port learned from <switch> by LLDP* (oder *by the MAC table*) statt
  *vom Controller gemeldet*. Es ist nur eine Anzeige; deswegen wird nichts gesperrt oder geändert, und sie verschwindet, wenn der
  Switch das Gerät nicht mehr zeigt. `GET /api/topology/controller-clients` trägt sie als `infra[].uplink.port`, mit
  `uplink.via` auf `learned from <switch> by lldp` oder `learned from <switch> by mac table` gesetzt.
* **Grenzen:** **beste Vermutung**: Die MAC-Adresse, die der Controller für einen Access Point angibt, ist die, die sein Switch lernt. Manche Access
  Points nutzen an ihrem Ethernet-Port eine andere Basis-MAC-Adresse; dann wird nichts gefunden und der Port bleibt leer. **verifiziert**: noch nicht
  auf echten Geräten (nur mit aufgezeichneten Testdaten getestet).

### Verifiziert mit

**Nicht auf echten Geräten verifiziert.** Das generische Lesen eines Switches ist nur mit einem simulierten Switch und mit aufgezeichneten Antworten
getestet: simulierte HPE-ProCurve-, Juniper-EX-, MikroTik-CRS- und D-Link-DGS-1100-artige Switches (darunter einer, der nur
einen Teil der Q-BRIDGE-MIB implementiert), eine von Hand erstellte Kopie der Antworten des D-Link DGS-1100-08V2 und feindliche Antworten (Müll, übergroße Listen,
falsche Typen). Die Zeile des Switches trägt deshalb für jedes Fabrikat, das kein Cisco IOS ist, die Markierung **SNMP-Port-Auslesen: Experimentell** (außer beim D-Link DGS-1100, dessen Lesen der Ports verifiziert ist, sowie bei Routern und Firewalls, die DENIS nicht als Switches nutzt). Die echten Lesungen am Cisco
Catalyst 2960-X und am D-Link DGS-1100-08V2, die unter [Was verifiziert ist und was nicht](#was-verifiziert-ist-und-was-nicht) beschrieben sind,
sind älter und betreffen das Cisco-spezifische Lesen und die Ports dieses D-Link; die VLAN-Port-Listen, die Fabrikatstabelle und die
Trunk-Regel oben wurden noch an keinem echten Switch gesehen. Der experimentelle generische VLAN-Wechsel und sein Schreibtest sind nur
auf dieselbe Weise getestet (ein D-Link-DGS-1100-artiger Switch, dessen Port-Listen einem `dot1qPvid`-Schreibvorgang folgen, einer, dessen Listen das nicht tun, einer mit
einem Teil der Q-BRIDGE-MIB, die aufgezeichneten Antworten des DGS-1100-08V2, verlorene und abgelehnte Schreibvorgänge, schreibgeschützte und falsche Communities); kein Modell
ist validiert. Bitte melden Sie, was Ihr Switch zeigt.

### TP-Link ohne Controller (4.4)

Die kleinen Geräte von TP-Link (Omada-EAP-Access-Points im Standalone-Modus, Easy-Smart- und JetStream-Switches, Archer-Router) haben keine
REST-Schnittstelle, die DENIS kennt, und **DENIS erfindet keine**. Was es mit ihnen tut, ist das, was es mit jedem Gerät tut:
Standard-SNMP, wo das Gerät es anbietet, LLDP und was es auf der Leitung sieht. Jede Behauptung auf dieser Seite ist als
**dokumentiert** (auf einer von TP-Link veröffentlichten Seite, gelesen am 2. November 2026), **beste Vermutung** (Gedächtnis, Feldberichte, Produktnamen: nicht
geprüft) oder **verifiziert** (auf echten Geräten, mit Datum) gekennzeichnet. **Nichts hier ist verifiziert: Kein TP-Link-Switch oder Access Point wurde
von DENIS abgefragt.**

| Was | Kennzeichnung | Quelle und Einzelheiten |
|---|---|---|
| Die SNMP-Enterprise-Nummer von TP-Link ist 11863. | dokumentiert | TP-Link FAQ 1330 (CPU- und Speicherobjekte der T1600-/T2600-Switches, `1.3.6.1.4.1.11863.6.4...`). DENIS benennt ein Gerät nach `sysObjectID` unter `1.3.6.1.4.1.11863` als `TP-Link` (`src/snmp_profile/vendors.tsv`). |
| JetStream-Switches bieten SNMP v1/v2c (Maintenance, SNMP), mit Read-only- oder Read-write-Communities. | dokumentiert | TP-Link FAQ 3282 (VLANs über SNMP auf einem JetStream-Switch). SNMP v3 wird dort nur mit einem Verweis auf die Anleitung erwähnt. |
| Dieselbe FAQ liest die VLANs eines JetStream-Switches mit TP-Links eigenen MIB-Dateien, je Modell heruntergeladen. | dokumentiert | DENIS liest stattdessen die Standard-Q-BRIDGE-MIB; ob ein JetStream-Modell sie füllt, ist **beste Vermutung**. |
| Ein Standalone-EAP hat unter seinen Verwaltungsfunktionen eine SNMP-Seite (genannt werden EAP225 3.0 und EAP245 3.0). | dokumentiert | TP-Links Schnellstartanleitung für Standalone-EAPs. Welche MIBs er beantwortet, ist in dem, was DENIS prüfen konnte, **nicht dokumentiert**. |
| JetStream-Modelle beantworten die Standard-IF-MIB, die Weiterleitungstabellen BRIDGE-MIB/Q-BRIDGE-MIB und LLDP-MIB. | beste Vermutung | Die Testdaten in den Tests von DENIS sind aus TP-Link-Produktnamen gebaut, nicht mitgeschnitten. DENIS liest jede Tabelle, die antwortet, und sagt in den Details des Switches, welche das taten. |
| Easy-Smart-Switches (`TL-SG105E`, `TL-SG108E`, `TL-SG1016DE`, ...) beantworten über SNMP wenig oder nichts. | beste Vermutung | Händlerangaben und ein Nutzerbericht widersprechen sich. DENIS liest, was antwortet; ein Switch, der nur `ifTable` beantwortet, wird als „nur Ports“ gelesen, ohne Zuordnung. |
| Ein Standalone-EAP ist kein SNMP-Switch; DENIS sieht ihn durch passive Erfassung, DHCP und LLDP. | beste Vermutung | Siehe unten. |
| Das Schreiben von `ifAdminStatus` (Port aus) funktioniert bei jedem TP-Link-Modell. | **nicht dokumentiert** | Keine von DENIS gefundene TP-Link-Seite sagt das. Die Port-Steuerung über den generischen Weg bleibt für jedes TP-Link-Modell **experimentell**. |

**Wie ein TP-Link-Gerät erkannt wird.** Drei unabhängige Hinweise, jeder eine Stimme, keiner ein Befehl: das **Fabrikat** aus `sysObjectID` und
`sysDescr` (die Zeilen für die Enterprise-Nummer 11863: `t1600`, `t2600` und `t3700` JetStream, `sg3` JetStream managed, `sg2` JetStream smart,
`sg10` Easy Smart, `eap` Standalone-Access-Point, `archer` Router: die Wörter sind **beste Vermutung** aus Produktnamen); die **Hardwareadresse** (der OUI-Hersteller, „TP-LINK TECHNOLOGIES“ ist ein schwacher Hinweis auf „Netzwerkgerät“, „TP-Link Systems“ ist das Kasa/Tapo-Smart-Home-Geschäft und wird als IoT gelesen); und der **Hostname**, den das Gerät ankündigt, wenn es eine Adresse bezieht (`EAP245`, `TL-SG3428`,
`Archer_C7`: ein Modell gefolgt von einer Zahl, **beste Vermutung**). Ein bloßes `eap` oder `tl-` in einem Namen reicht nicht.

**Ein EAP im Standalone-Modus.** Ohne Omada hat DENIS dafür keine Client-Liste: Ein Standalone-EAP listet seine Clients nur auf seiner eigenen
Webseite (**beste Vermutung**; TP-Link dokumentiert, dass die Standalone-Webseite den Access Point selbst verwaltet und nicht erreichbar ist, solange ein Controller ihn verwaltet). DENIS sieht den Access Point als
Gerät (seine Adresse aus DHCP oder Erfassung, sein Modell aus seinem Namen), sieht die Clients, wie sie auf der Leitung erscheinen, und sieht seine
Position, wenn der Access Point oder der Switch, an dem er hängt, LLDP ankündigt. Es kann die WLAN-Clients dieses Access Points nicht auflisten,
nicht sagen, welche SSID ein Client nutzt, und keinen Client darüber sperren oder trennen. Dafür nehmen Sie den Access Point in einen
Omada-Controller auf und nutzen den [Omada-Konnektor](nac/omada.md). Antwortet der Access Point auf SNMP, werden die angebotenen Standardtabellen
wie bei jedem Switch gelesen; ob er das tut, ist **beste Vermutung**.

**TP-Link-Modelle, die bekanntermaßen antworten / nicht ausprobiert.** *Bekannt:* keine. Kein TP-Link-Gerät wurde abgefragt; die Tests nutzen gebaute
Testdaten. *Laut Dokumentation mit SNMP:* JetStream-Switches (FAQ 3282: für die CPU- und Speicherobjekte in FAQ 1330 werden T1600/T2600 genannt) und Standalone-EAPs (EAP225 3.0, EAP245 3.0 in der Schnellstartanleitung genannt). *Gar nicht ausprobiert:* jedes Modell, insbesondere die
JetStream-Familien SG2/SG3/T3700, Easy Smart (TL-SG105E, TL-SG108E, TL-SG1016DE und dergleichen), Standalone-EAPs jeder
Generation und Archer-Router. Ein Bericht, was `snmpwalk` an einem davon zeigt (die Befehle oben), ist der schnellste Weg,
ein Modell aus diesem Absatz herauszuholen.

## Einrichtung

Für die beiden auf echten Geräten getesteten Switches gibt es eine Schritt-für-Schritt-Schnelleinrichtung mit den Switch-Befehlen, den DENIS-Feldern, einem ersten Test und den häufigen Problemen: [Cisco Catalyst 2960-X](nac/snmp.md#schnelleinrichtung-cisco-catalyst-2960-x) und [D-Link DGS-1100](nac/snmp.md#schnelleinrichtung-d-link-dgs-1100). Die allgemeinen Schritte folgen.

1. Legen Sie auf dem Switch einen **schreibgeschützten SNMPv3-Benutzer** (empfohlen, siehe [SNMPv3](#snmpv3)) oder eine **schreibgeschützte SNMP-v2c-Community** an und erlauben Sie **nur der Adresse des DENIS-Servers**, sie zu nutzen (eine Zugriffsliste auf dem Switch). In v2c reist die
   Community unverschlüsselt, geben Sie ihr also einen langen zufälligen Namen und behandeln Sie sie wie ein Passwort, das jeder, der
   diese Leitung mithören kann, erfahren könnte.
2. *Netzwerk* → *Ausstattung* → **+ Gerät hinzufügen…**, *Switch hinzufügen*: ein Name, die Adresse des Switches (`192.168.1.2` oder
   `192.168.1.2:1161` für einen anderen Port), die **SNMP-Version** (ein neuer Switch beginnt mit SNMPv3, 4.10.1) und
   die Community oder bei SNMPv3 der Benutzer und seine Passwörter. Community und Passwörter werden verschlüsselt
   gespeichert, nie wieder angezeigt (lassen Sie sie beim Bearbeiten leer, um sie zu behalten) und erscheinen nie im
   Audit-Protokoll.
3. Drücken Sie **Jetzt lesen**. Es sagt, wie viele Ports, Nachbarn und MAC-Adressen gelesen wurden oder warum nicht („no answer from the
   device“: prüfen Sie, dass SNMP eingeschaltet ist, die Community und dass UDP 161 vom DENIS-Server aus erreichbar ist).
4. Öffnen Sie **Netzwerk** → *Karte*, um die Switches und Kabel zu sehen, und **Netzwerk** → *Ausstattung* (die Zeile des Switches öffnen), was gelesen wurde. Das eigene Panel eines Geräts hat den Block **Ort und Reaktion**, der sagt, an welchem Port es angeschlossen ist. *Netzwerk* → *Einrichtung* führt durch diese Schritte für mehrere Switches und eine Firewall.

![Gerät hinzufügen: das Produkt wählen, und DENIS fragt nur nach dem, was es braucht](../../docs/img/network-add-equipment.png)

Die Abfrage läuft vom DENIS-Collector aus (nicht in einem `denis serve`-Betrachter). Das Intervall ist standardmäßig 5 Minuten (60 bis 3600 Sekunden).

## Einen Port deaktivieren

Dies ist eine der Aktionen, die auf der Seite [Durchsetzung](enforcement.md) beschrieben sind, die auch Laufzeiten, Berechtigungen
und die anderen Konnektoren behandelt.

**Standardmäßig sperrt DENIS nie etwas von selbst** (die automatische Durchsetzung ist ein eigener, experimenteller, standardmäßig ausgeschalteter
Schalter, siehe [Durchsetzung](enforcement.md)). Eine Person mit der Administratorrolle verlangt jede Sperre, jeweils für einen Port.
Sie sieht vor dem Bestätigen genau, was abgeschnitten wird. Sie bestätigt mit ihrem Passwort. Jede Sperre wird
protokolliert, auf jedem Benachrichtigungskanal gemeldet und aufgeführt, bis jemand sie rückgängig macht.

### Einschalten (zweimal)

1. *Einstellungen* → **Reaktionsrichtlinie**: *Administratoren erlauben, Geräte aus DENIS zu blockieren* (standardmäßig aus; dieser eine Schalter gilt auch für
   die Firewall- und Cloud-Konnektoren, siehe [Zonen und Richtlinien](segmentation.md#durchsetzungs-konnektoren)) und die höchste Zahl an Sperren
   pro Stunde über alle Administratoren (standardmäßig 10). Ausschalten stoppt neue Sperren sofort; es aktiviert keine
   bereits ausgeschalteten Ports, und das Aktivieren aus DENIS funktioniert weiter.
2. Je Switch: *Netzwerk* → *Ausstattung* → der Switch → *Bearbeiten* → **DENIS erlauben, Ports auf diesem Switch zu deaktivieren**, und geben Sie eine
   **Schreib-Community** ein. Die Zeile jedes Switches sagt dann *Port-Steuerung* (oder *Port control (off)*, solange Schritt 1 aus ist)
   statt *Nur lesen*. Wie die Lese-Community wird sie nie wieder angezeigt, nie protokolliert oder auditiert (das Audit-Protokoll
   sagt nur `port_control: true`); lassen Sie das Feld leer, um sie zu behalten, oder haken Sie *Write-Community entfernen* an, um sie zu löschen. Sie
   darf dieselbe wie die Lese-Community sein (manche günstigen Switches haben nur eine), aber dann sendet jede reguläre Abfrage eine
   schreibfähige Community, und das Formular sagt das.

Auf dem Switch empfohlen, **noch nicht je Hersteller verifiziert**:

* eine **eigene Schreib-Community**, per Zugriffsliste auf die Adresse des DENIS-Servers beschränkt;
* wo der Switch SNMP-Views unterstützt, eine View, die **nur `ifAdminStatus`** (`1.3.6.1.2.1.2.2.1.7`) zu schreiben erlaubt;
* idealerweise SNMP in einem Management-VLAN.

SNMP v2c sendet die Schreib-Community bei jedem Deaktivieren oder Aktivieren eines Ports **unverschlüsselt**: derselbe Vorbehalt wie beim
Lesen, aber für ein Zugangsdatum, das Ports abschalten kann. SNMPv3 (unten) hat dieses Problem nicht.

### Wer darf, und wie

Nur ein angemeldeter **Administrator** mit der Berechtigung, Ports zu deaktivieren: nie ein Betrachter oder Bearbeiter, nie ein API-Token,
nie unter `--insecure-no-auth`. Ein Port wird aus dem Menü **Reagieren** ausgeschaltet (Panel eines Geräts oder ein Port in der
Port-Tabelle eines Switches), über den Reaktionsdialog und die Aktions-API (`POST /api/nac/actions/plan`, dann
`/api/nac/actions/apply`). Die Wege vor 4.2 (`POST /api/nac/plan` und `/api/nac/apply`) sind ausgemustert: Sie antworten
mit HTTP 410 und verweisen auf die Aktions-API (ein Häkchen bestätigte dort jede Warnung, und das Anwenden beurteilte den Port nicht
erneut). Ein vor 4.2 von DENIS deaktivierter Port wird weiterhin aus *Aktive Reaktionen* wieder eingeschaltet und geprüft.

DENIS **liest den Switch zuerst erneut, jetzt sofort**, und zeigt einen aus dieser Lesung gebauten Plan: Switch und Port, jedes
Gerät, das es hinter dem Port benennen kann, wie viele MAC-Adressen es nicht benennen kann, und jede Warnung und Ablehnung. Der Plan ist
**zwei Minuten** gültig und kann einmal bestätigt werden, nur von der Person, die ihn verlangt hat. Das Bestätigen braucht eine **Begründung** (3 bis 200 Zeichen) und Ihr **Passwort** (falsche
Eingaben zählen gegen die Kontosperre, wie beim Neustart von DENIS). Unmittelbar vor dem Handeln liest DENIS den Port noch einmal
und lehnt ab, wenn dieser Index nun den Namen eines anderen Ports trägt (manche Switches nummerieren Ports nach einem Neustart oder Modulwechsel um). Dann sendet es das SET und **liest den Port zurück**:

* **deaktiviert**: Der Switch liest ihn als ausgeschaltet;
* **nicht bestätigt**: Das SET oder das Zurücklesen bekam keine klare Antwort; der Port kann aus sein oder nicht. Prüfen Sie den Switch oder
  nutzen Sie **Jetzt prüfen**;
* **abgelehnt**: Der Switch antwortete mit einem Fehler (zum Beispiel „this community cannot write“); nichts hat sich geändert.

### Was DENIS ablehnt, egal was Sie bestätigen

* sich selbst abschneiden (die Selbstaussperrung): den Port, hinter dem **DENIS selbst** liegt (seine eigene Verbindung und damit der Weg, auf dem es
  den Switch erreicht), den Port, hinter dem das **Gateway** liegt, den Port, hinter dem der **zu ändernde Switch** selbst
  erreicht wird (seine eigene Verwaltungsadresse wird dort gelernt), den **Verwaltungsport** des Switches (`Fa0`/`FastEthernet0`,
  `Gi0/0`, `mgmt0`) nach Name und einen als **Spiegel-Ziel (SPAN)** markierten Port: Ihn auszuschalten macht DENIS blind, es
  sähe nichts mehr vom Netzwerk, nicht einmal, was die Aktion selbst bewirkt;
* einen Port, der **zu einem anderen von DENIS gelesenen Switch führt** (ein LLDP-Nachbar, oder die Chassis- oder Verwaltungsadresse dieses
  Switches wird dahinter gelernt) oder der Port **in Richtung der Spanning-Tree-Wurzel** ist, es sei denn, DENIS kann zeigen, dass sein eigener Weg zum Switch
  über einen anderen Port führt: Seine eigene Hardwareadresse wird an einem anderen Port dieses Switches gelernt, oder, wenn DENIS in
  einem anderen Netzwerk ist und der Switch sie gar nicht lernt, die des Gateways (und nicht an diesem Port). Code `denis_path`
  (4.2). DENIS liest nicht die ARP-Tabelle des Switches, deshalb steht das DENIS bekannte Gateway für die Adresse, über die der Switch
  den Datenverkehr von DENIS routet; ist DENIS im Register als es selbst und wird an einem anderen Port gelernt, bleibt ein Uplink
  von Hand mit seinen Warnungen möglich (der D-Link hinter dem Catalyst, wenn DENIS am Catalyst hängt);
* den Port des **Geräts, das Sie selbst** für genau diese Anfrage benutzen (die Adresse Ihrer Sitzung gehört zu einem Gerät hinter dem
  Port: `own_session`);
* eine **nur teilweise gelesene Weiterleitungstabelle** (`snapshot_truncated`): ein Q-BRIDGE- oder BRIDGE-Walk, der an
  einer Grenze stoppte, oder die abgeschnittenen Tabellen je VLAN eines Cisco-Switches (Zeilenlimit, VLAN-Kontexte
  ohne Antwort oder ein nicht erreichtes VLAN, das noch keine Abfrage gelesen hat). Auch eine Tabelle, die der Switch
  ungeordnet liefert, bei der er aufhört zu antworten oder nicht antwortet, obwohl er es bei einer früheren Abfrage
  tat, zählt als teilweise gelesen; eine Q-BRIDGE-Tabelle, die nicht antwortet, wird nie durch die kürzere der
  BRIDGE-MIB ersetzt. Aus der Abfrage, die sie zuletzt gelesen hat, übernommene nicht erreichte VLANs sind
  vollständig. Die Lesung unmittelbar vor einer Port-Aktion blättert die VLANs eines Cisco-Switches wie die reguläre
  Abfrage (ihre eigenen *Pro Abfrage gelesene VLANs*, fortgesetzt dort, wo die letzte Abfrage aufgehört hat);
* eine Liste, die DENIS nicht lesen kann (das Register, die Adresskonflikt-Warnungen, die aktiven Aktionen, die bestätigten Gateways, die
  Port-Markierungen und die Schnittstellen eines Geräts: `unreadable`): Sie wird nie als leer gelesen. Die Adresskonflikt-Warnungen werden
  nur zu den Geräten hinter dem Port abgefragt (seine Weiterleitungstabelle, seine LLDP-Nachbarn, ein von Hand platziertes Gerät):
  Eine Warnung, die DENIS nicht lesen kann, oder mehr Warnungen über ein Gerät, als eine Antwort fasst, ohne dass eine es benennt,
  lehnt den Port dieses Geräts ab, nicht den Rest des Switches. Kann das Menü Reagieren einen Port nicht beurteilen, sagt es das
  (`unreadable`), statt ihn ohne Ablehnungen anzuzeigen;
* ein Gerät, dessen Identität zweifelhaft ist: eine offene Warnung **Adresskonflikt** oder seine MAC, die gerade an **mehr als einem Access-Port** gelernt ist (MAC-Klonen, ein Mann in der Mitte: Der Port kann der des Opfers sein). Finden Sie den richtigen Port von Hand;
* ein Gerät oder eine Adresse auf der **Hands-off**-Liste oder ein geschütztes Gerät hinter dem Port;
* alles außer einem **physischen Ethernet-Port** (`ifType` 6): keine VLAN-Schnittstellen, Port-Channels (`ifType` 161), Loopbacks oder
  die CPU;
* ein Gerät, das **sich zwischen Vorschau und Bestätigung geändert hat**: Unmittelbar vor dem SET liest DENIS die
  Weiterleitungstabelle des Switches noch einmal und stoppt, ohne etwas zu ändern oder zu schreiben, wenn ein geplantes Gerät nicht mehr am
  Port ist (ausgesteckt, ersetzt), anderswo gelernt ist oder wenn ein anderes Gerät am Port ist;
* einen Switch, der **keine Weiterleitungstabelle** lieferte oder Weiterleitungseinträge ohne Bridge-Port-Abbildung: DENIS kann nicht sagen,
  was am Port ist, und rät nicht. **Viele günstige „Smart“-Switches sind so** (der D-Link DGS-1100-08V2
  ist einer): DENIS liest ihre Ports, kann aber keinen davon deaktivieren;
* ein Gerät, das DENIS gerade an keinem Access-Port **sehen kann**;
* einen Port, der am Switch **bereits ausgeschaltet** ist (damit das Rückgängigmachen einer Sperre nie einen Port einschalten kann, den jemand
  absichtlich abgeschaltet hat), oder dessen Zustand der Switch nicht meldet;
* mehr als das Stundenlimit, eine andere laufende Aktion auf demselben Switch, einen Switch ohne Schreib-Community oder einen,
  der nicht regelmäßig gelesen wird (DENIS könnte das Zurückkommen des Ports nicht bemerken).

Erlaubt, aber erst nach dem Abhaken, dass Sie verstehen, was sonst noch getrennt wird (zum Beispiel, dass alles hinter diesem Port getrennt wird): **mehrere MACs** hinter dem
Port (ein Tischtelefon mit PC dahinter, ein kleiner Switch unter dem Tisch), ein **LLDP-Nachbar, der kein Switch ist** (ein
Access Point: jeder WLAN-Client dahinter), oder **gerade nichts gesehen** am Port.

### Ports, die keine einfachen Access-Ports sind: nur von Hand, mit abzuhakenden Warnungen

Bis 4.2 wurden diese abgelehnt. Jetzt entscheidet ein Administrator, und DENIS warnt deutlich (Entscheidung des Inhabers vom 19. Oktober
2026). Jede ist eine **eigene Warnung, die im Plan und erneut beim Anwenden abgehakt werden muss**, neben der
Pflichtbegründung, Ihrem Passwort und dem zur Bestätigung eingetippten Portnamen. Jede Warnung nennt den Port, sagt, wie viele MAC-Adressen daran gelernt sind und welche Switches, Access Points oder anderen Geräte dahinter liegen und was das Ausschalten
abschneidet:

| Warnung (Code) | Wann |
| --- | --- |
| `uplink` | ein LLDP-Nachbar am Port ist ein anderer von DENIS gelesener Switch (nur wenn gezeigt ist, dass DENIS den Switch über einen anderen Port erreicht; sonst lehnt `denis_path` ab) |
| `switch_behind` | die Chassis-MAC oder die Verwaltungsadresse eines anderen von DENIS gelesenen Switches ist am Port gelernt (dieselbe Bedingung) |
| `trunk` | mehr MACs hinter dem Port, als ein Access-Port hat (standardmäßig 24; ein Administrator kann mit `trunk_mac_threshold` senken, 1 bis 24, nie erhöhen) |
| `trunk_port` | der Switch sagt, der Port sei ein **802.1Q-Trunk** (Cisco IOS), auch mit nur einer MAC dahinter |
| `lag_member` | der Port ist Mitglied eines **EtherChannel/LAG** (auf jedem Switch, der das meldet) |
| `cdp_neighbour` | ein Cisco-Gerät kündigt sich am Port über **CDP** an (ein Switch, ein Access Point, ein Router, ein Cisco-IP-Telefon) |
| `class_unknown` | ein Cisco-IOS-Port, dessen Trunk-Modus der Switch nicht gemeldet hat, sofern nicht genau ein Gerät und kein Nachbar dahinter ist; oder jeder Port, solange der Switch nur einen Teil einer Tabelle geliefert hat, die Nachbarn, Trunks oder Link-Aggregation nennt (kann DENIS nicht zeigen, dass sein eigener Weg zum Switch über einen anderen Port führt, lehnt eine teilweise gelesene Nachbartabelle mit `denis_path` ab) |
| `behind_port` | jeder Port, den die eine Port-Regel keinen einfachen Access-Port nennt (ein Uplink, ein Trunk, dort gelernte Netzwerkgeräte, Spanning Tree, ein als unverwaltetes Gerät markierter Port), mit Anzahl und Namen dessen, was dahinter liegt |

Diese Ports werden von DENIS **nie vorgeschlagen** (der Dialog Reagieren führt sie unter *Nur von Hand* mit der Warnung auf, nie als
empfohlene Wahl) und **nie von Automatisierung oder Autopilot bearbeitet**: Diese akzeptieren nie einen Plan mit Warnung.
Unmittelbar vor dem Schreiben liest DENIS den Port noch einmal; findet es dann eine Art Port, vor der der bestätigte Plan nicht gewarnt
hat, ändert es nichts und bittet Sie, neu zu planen. Der VLAN-Wechsel bleibt bei einem Trunk und bei einem Aggregationsmitglied abgelehnt
(sie haben kein einzelnes Access-VLAN, das man ändern könnte) und bei jedem Port mit mehr als einem Gerät dahinter.

Die LAG-Mitgliedschaft wird aus `dot3adAggPortAttachedAggID` und `ifStackStatus` gelesen, wenn der Switch sie hat; ein Switch, der
keines von beiden hat, kann nicht zeigen, dass ein Port ein Aggregationsmitglied ist.

### Cisco IOS: eine Weiterleitungstabelle je VLAN

Cisco IOS liefert die BRIDGE-MIB je VLAN: Die Community `public@20` zeigt die Tabelle von VLAN 20, ein einfaches `public` nur
die von VLAN 1 (und IOS liefert die Q-BRIDGE-Tabellen nicht). Sagt ein Switch, er sei Cisco IOS (`sysObjectID` unter
1.3.6.1.4.1.9 und `sysDescr` nennt IOS, nicht NX-OS oder eine ASA), listet DENIS die VLANs auf (CISCO-VTP-MIB, sonst die Access-VLANs der Ports) und liest die Bridge-Port-Abbildung und die Weiterleitungstabelle einmal für jedes, mit `<community>@<vlan>`.
Es liest höchstens 64 VLANs pro Abfrage (je Switch unter *Pro Abfrage gelesene VLANs* einstellbar, 2 bis 512) und höchstens 30 Sekunden lang,
hört nach zwei VLANs in Folge ohne Antwort auf (das Gerät indiziert nicht nach Community) und hält in den Details des Switches (Netzwerk → Ausstattung)
als unvollständige Lesung fest, was es ausgelassen hat; die einfache Tabelle bleibt in Gebrauch, wenn die Lesung je VLAN nichts liefert.
**Ein Switch mit mehr VLANs wird über mehrere Abfragen gelesen:** VLAN 1 wird jedes Mal gelesen (zuletzt, nach den anderen: seine einfache Tabelle
wird ohnehin gelesen, sodass es nie die Zeit einer Abfrage vor ihnen verbraucht), die anderen reihum, jede Abfrage macht dort weiter, wo die
letzte aufgehört hat (das Limit oder die 30 Sekunden), sodass jedes VLAN innerhalb weniger Abfragen gelesen wird. Die VLANs, die eine Abfrage nicht
erreicht, behalten die Einträge der Abfrage, die sie zuletzt gelesen hat, außer für ein Gerät, das diese Abfrage anderswo gesehen hat (es wird nur
dort gezeigt, wo es jetzt ist), und die Details des Switches sagen, welche VLANs das sind. Sobald jedes VLAN von irgendeiner Abfrage gelesen wurde, zählt die Tabelle
eines solchen Switches als vollständig (ein Hinweis in den Details des Switches, keine unvollständige Lesung): Port-Aktionen und eine VLAN-Quarantäne werden
deswegen nicht abgelehnt. Bis dahin (die ersten Abfragen nach dem Hinzufügen des Switches oder dem Upgrade) ist es eine unvollständige Lesung. Die
Einstellung je Switch im Switch-Formular (`cisco_per_vlan`):
*automatisch* (Standard), *immer* oder *nie*. Andere Switches werden nie so gelesen. Getestet auf einem
Catalyst WS-C2960X-48TS-L (IOS 15.2(7)E4) mit SNMPv2c und SNMPv3.

### Cisco IOS: was der Switch für Port-Aktionen braucht

* **SNMPv3:** ein Schreibbenutzer in einer Gruppe, deren Schreib-View **sowohl** `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) als auch
  `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`) enthält, siehe [die SNMPv3-Schritte](#snmpv3-auf-einem-cisco-ios-switch-einrichten-catalyst-2960-x).
  Mit nur `ifAdminStatus` in der View funktioniert *Port deaktivieren*, und *Port in das Quarantäne-VLAN verschieben* schlägt am Switch fehl.
* **SNMPv2c:** die **SNMP-Write-Community** im Switch-Formular (*DENIS erlauben, Ports auf diesem Switch zu deaktivieren*), mit einer
  Schreib-View, die dieselben zwei Objekte enthält. **Ohne die Schreib-Community bietet der Switch gar keine Port-Aktionen:**
  *Port deaktivieren* und *Port in das Quarantäne-VLAN verschieben* fehlen einfach im Dialog Reagieren, ohne Fehlermeldung.
  Fehlen die Aktionen, prüfen Sie zuerst die Schreib-Community.
* Für das Quarantäne-VLAN auch das VLAN selbst und das Häkchen *Ich habe dieses VLAN getestet* (siehe
  [den Reaktionsdialog](#der-reaktionsdialog-und-quarantäne-per-vlan-41)).

### Cisco IOS: VLANs, die stumm bleiben

Manche VLANs liefern keine Weiterleitungstabelle, obwohl sonst alles funktioniert. Die üblichen Gründe:

* **Das VLAN hat keinen aktiven Port.** IOS führt eine Weiterleitungstabelle (und eine Spanning-Tree-Instanz) nur für ein VLAN, das
  mindestens einen Port im Zustand up hat. Ein VLAN ohne angeschlossenes Gerät oder eines, das nur auf Trunks existiert, antwortet nichts.
  `show spanning-tree vlan 20` sagt dann, dass die Instanz nicht existiert. Das ist normal, und es gibt nichts zu reparieren.
* **Das VLAN hat keinen SNMP-Kontext für den Benutzer von DENIS.** Bei SNMPv3 ist jedes VLAN ein Kontext `vlan-<n>`, und die Lesegruppe
  braucht die Zeile `snmp-server group <RO group> v3 priv context vlan- match prefix read <read view>`. Ohne sie ist jedes VLAN
  außer VLAN 1 stumm. Bei SNMPv2c muss der Switch `<community>@<vlan>` annehmen.

  Die Zeile, die DENIS auf der Karte des Switches mit einer Kopierschaltfläche zeigt, ist dieselbe:

  ```
  snmp-server group <group> v3 priv context vlan- match prefix read <view>
  ```

  **Verifiziert** auf einem Catalyst 2960-X, IOS 15.2(7)E4, SNMPv3, am 3. November 2026: Die Gruppen `DENIS-RO` und `DENIS-RW` hatten keinen
  `vlan-`-Kontext. Nachdem die Zeile ergänzt war, funktionierten die Lesungen je VLAN: Die Lesung stieg von 20 auf 29 MAC-Adressen,
  und das VLAN jedes Geräts wurde verfügbar. Für SNMPv2c ist die Entsprechung, dass die Community mit
  `<community>@<vlan>` angenommen wird (dokumentiert, nicht verifiziert).

Was DENIS dann tut: Es liest den Rest. Die VLANs, die geantwortet haben, werden wie üblich genutzt, und die Details des Switches nennen die VLANs,
die nicht geantwortet haben. In 4.2.4 wird eine Port-Aktion nur an einem Port abgelehnt, der ein VLAN trägt, das DENIS nicht lesen konnte (DENIS
kann nicht sagen, was dort dahinter ist); jeder andere Port des Switches kann wie üblich ausgeschaltet oder verschoben werden.

### Fehlerbehebung bei einem Cisco-Switch

Führen Sie die Switch-Befehle im privilegierten Modus des Switches aus. In den Beispielen steht VLAN 20 für das fragliche VLAN und
`192.0.2.2` für den Switch.

| Text in den Details des Switches (Netzwerk → Ausstattung) | Ursache | Prüfen | Abhilfe |
|---|---|---|---|
| „VLANs 20, 30 did not answer their per-VLAN read; the others were read.“ | Die VLANs haben keinen Port im Zustand up, oder der Lesebenutzer hat keinen Kontext dafür | `show vlan brief` (ist das VLAN da, welche Ports), `show interfaces status` (ist einer dieser Ports *connected*), `show spanning-tree vlan 20` (existiert die Instanz) | Kein Port up: nichts zu reparieren, das VLAN wird gelesen, sobald ein Gerät darin ist. Ports up: die Zeile `context vlan- match prefix` in die Lesegruppe aufnehmen (SNMPv3) |
| „The switch did not answer the per-VLAN reads (VLANs ...)“ | Kein VLAN-Kontext funktioniert für diesen Benutzer oder diese Community | `show snmp group` (die Lesegruppe braucht eine zweite Zeile mit `context vlan-`), `show snmp user` (der Benutzer ist in dieser Gruppe) | `snmp-server group <RO group> v3 priv context vlan- match prefix read <read view>` ergänzen; bei SNMPv2c prüfen, dass die Community mit `@<vlan>` angenommen wird (Test unten) |
| Port deaktivieren und Port in das Quarantäne-VLAN verschieben fehlen im Dialog Reagieren | Kein Schreibbenutzer (SNMPv3) oder keine Schreib-Community (SNMPv2c) im Switch-Formular | Das Switch-Formular, *DENIS erlauben, Ports auf diesem Switch zu deaktivieren* | Den Schreibbenutzer oder die Schreib-Community eingeben |
| Die Verschiebung in die Quarantäne schlägt fehl, Port deaktivieren funktioniert | Die Schreib-View enthält `vmVlan` nicht | `show snmp view \| include DENIS` (sowohl `1.3.6.1.2.1.2.2.1.7` als auch `1.3.6.1.4.1.9.9.68.1.2.2.1.2` müssen für die Schreib-View aufgeführt sein), `show snmp group` (welche View die Schreibgruppe nutzt) | `snmp-server view <write view> 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included` ergänzen |
| „The switch rejected the authentication ...“ | Protokoll oder Passwort unterscheiden sich zwischen Switch und DENIS | `show snmp user` (Authentifizierungs- und Datenschutzprotokoll des Benutzers) | IOS 15.2: in DENIS SHA-1 und AES-128; die Passwörter erneut eingeben |
| „No answer from the device“ | UDP 161 blockiert, Zugriffsliste, falscher Benutzer oder Community, falsches Datenschutzpasswort | `show snmp user`, `show snmp group`, die darin genannte Zugriffsliste | Die Adresse des DENIS-Servers in der Zugriffsliste erlauben; Benutzer und Passwörter prüfen |
| *Engine-ID geändert* | Der Switch wurde ersetzt oder seine SNMP-Konfiguration zurückgesetzt | `show snmp engineID` | Die neue Engine-ID auf *Netzwerk → Ausstattung* bestätigen (legen Sie die Benutzer neu an, falls die Engine-ID absichtlich geändert wurde) |

**Ein Test von einem anderen Rechner.** Die Zugriffsliste erlaubt nur den DENIS-Server, führen Sie den Test also dort aus oder ergänzen Sie für den Test
die Adresse des Testrechners in der Zugriffsliste und entfernen Sie sie danach. Der Walk liest die Weiterleitungstabelle von VLAN
20 (`dot1dTpFdbPort`); ein paar Zeilen Ausgabe bedeuten, das VLAN ist lesbar, keine Ausgabe, dass es stumm ist:

```
# SNMPv2c: the read community with @ and the VLAN number
snmpwalk -v2c -c '<read community>@20' 192.0.2.2 1.3.6.1.2.1.17.4.3.1.2
# SNMPv3: the same user, the context vlan-20
snmpwalk -v3 -l authPriv -u denis-ro -a SHA -A '<auth password>' -x AES -X '<privacy password>' -n vlan-20 192.0.2.2 1.3.6.1.2.1.17.4.3.1.2
```

Lassen Sie die Passwörter nicht im Shell-Verlauf: Tippen Sie sie an einer Eingabeaufforderung ein oder löschen Sie den Verlauf danach.

**Verifiziert mit:** Cisco Catalyst 2960-X, IOS 15.2, mit SNMPv3 `authPriv` (SHA-1 und AES-128) und mit SNMPv2c und einer
Schreib-Community. Das Ausschalten eines Ports und das Verschieben eines Ports in das Quarantäne-VLAN wurden im Labor des Inhabers verifiziert.
Dieselben zwei Aktionen, der Schreibtest und das Lesen der Port-, MAC- und VLAN-Tabellen wurden außerdem am 29. Oktober 2026 in der Cisco-DevNet-Sandbox verifiziert, auf einem Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) und auf einem Catalyst C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3). Neuere IOS-XE-Images können die ältere SNMPv2c-Konfiguration ablehnen: Nutzen Sie dort SNMPv3 (es funktioniert über ein Management-VRF). Virtuelle Labor-Switches, die über SNMP keine Weiterleitungstabelle liefern (Cisco IOL), werden nur auf Ports gelesen; DENIS verschiebt oder schaltet ihre Ports nicht.

### Rückgängig, Drift und was gemeldet wird

* **Aktivieren** (*Netzwerk* → *Reaktion* → *Derzeit von DENIS blockiert* oder die Karte des Ports in *Ausstattung*) braucht eine gewöhnliche Bestätigung ohne Passwort und
  funktioniert auch bei ausgeschalteter Port-Steuerung. DENIS aktiviert nur Ports, die **es selbst** deaktiviert hat (sein eigenes Journal), nachdem es geprüft hat, dass der
  Index noch denselben Portnamen trägt.
* Das Entfernen eines Switches oder seiner Schreib-Community, solange von DENIS deaktivierte Ports noch aus sind, verlangt zuerst eine Bestätigung:
  DENIS kann sie danach nicht mehr aktivieren; es müsste am Switch geschehen.
* **Drift**: Jede reguläre Abfrage liest `ifAdminStatus`. Ein von DENIS deaktivierter Port, der wieder eingeschaltet ist (`no shutdown` am
  Switch oder der Switch wurde neu gestartet), wird als *switched on outside DENIS* festgehalten, von `system` protokolliert und gemeldet.
  DENIS deaktiviert ihn nie wieder von selbst.
* **Neustarts**: Auf vielen Switches ist ein über SNMP deaktivierter Port nur in der laufenden Konfiguration aus und kommt beim Neustart des Switches
  wieder an, sofern niemand die Konfiguration speichert. **Es ist nicht garantiert, dass eine Sperre von DENIS einen Neustart des Switches
  übersteht.** Umgekehrt gilt: Speichert jemand die Konfiguration des Switches, während DENIS einen Port ausgeschaltet (oder im
  Quarantäne-VLAN) hält, steht auch das in der gespeicherten Konfiguration. DENIS stellt nur die laufende Konfiguration
  wieder her, nach einem späteren Neustart kann der Port also wieder aus (oder im Quarantäne-VLAN) sein. Speichern Sie die
  Konfiguration erneut, sobald DENIS die Maßnahme aufgehoben hat. (Beste Vermutung: aus der Art, wie Switches ihre Konfiguration halten, nicht an einem ausprobiert.)
* Jede Sperre, Aktivierung, jedes Ergebnis *nicht bestätigt* und jede Drift geht an **jeden aktivierten Benachrichtigungskanal**, unabhängig von dessen
  Mindestpunktzahl und vom Wartungsmodus. Solange eine Aktion von DENIS in Kraft ist, zeigt **Zustand** eine Warnung, die sie zählt. Ports, die die erste Portsteuerung (4.0 und 4.1, vor 4.2) ausgeschaltet hat, haben kein eigenes Ende: **Zustand** nennt sie in einer zweiten Notiz, „actions made by DENIS through a route it no longer uses have no end time“, mit der Zahl der Switch-Ports (und der über die eigene Block-Anfrage eines Konnektors gemachten Sperren, der anderen solchen Art), und `GET /api/nac` trägt die Zahlen als `without_end`, über die Standorte, die der Leser sehen darf (die Notiz zählt jeden Standort). Jeder, der
  *Netzwerk* sehen kann, sieht die Liste der von DENIS ausgeschalteten Ports (wer, wann); nur Administratoren sehen den Grund und können aktivieren.
* Das Audit-Protokoll hält `nac.plan.refused`, `nac.disable`, `nac.disable.denied` (falsches Passwort, abgelaufener Plan, umbenannter
  Port), `nac.restore`, `nac.check`, `nac.drift` und `nac.settings` fest. Keine der Communities erscheint darin je.

### Der Reaktionsdialog und Quarantäne per VLAN (4.1)

Jeder Switch wird auch im Reaktionsdialog (Schaltfläche Reagieren) mit zwei Aktionen angeboten. Die Schaltflächen oben funktionieren
wie zuvor weiter.

* **Port deaktivieren** mit einer **Laufzeit** (Standard ist eine Stunde; dauerhaft braucht ein zusätzliches Häkchen). Ist die Zeit um,
  aktiviert DENIS den Port wieder, und eine Aufhebung tut dasselbe. Es ist eine Aktion je physischem Port, Sie tippen zur Bestätigung den
  Namen des Ports ein, der Port wird unmittelbar vor der Änderung erneut gelesen, und ein Port, den jemand inzwischen aktiviert hat, wird als
  *removed elsewhere* festgehalten und nicht erneut deaktiviert.
* **Port in das Quarantäne-VLAN verschieben**. Tragen Sie im Switch-Formular unter *Quarantäne per VLAN* das VLAN ein,
  das Sie für die Quarantäne gebaut haben (2 bis 4094, nicht 1002 bis 1005), und haken Sie *Ich habe dieses VLAN getestet* an. Ohne das Häkchen bietet der Switch
  keine Quarantäne an. DENIS verschiebt **einen Access-Port** hinein und zurück (Cisco IOS: `vmVlan`; andere Switches:
  `dot1qPvid`, das ist experimentell); es legt nie das VLAN, sein DHCP, sein Gateway oder irgendeine Regel an. Ein Gerät mit statischer Adresse und jedes
  OT-Gerät ist einfach abgeschnitten, bis der Port wiederhergestellt ist. Abgelehnt, egal was Sie bestätigen: ein Trunk oder ein EtherChannel-Mitglied (kein einzelnes Access-VLAN zu ändern: schalten Sie ihn stattdessen von Hand aus), der Verwaltungsport, ein Spiegelport, der Port
  des Gateways oder von DENIS selbst, ein Port mit mehr als einem Gerät oder einem Nachbarn (ein Telefon, ein Access Point; das deckt
  einen Uplink ab), ein Voice-VLAN, 802.1X- oder MAC-Authentifizierung, ein VLAN, das auf dem Switch nicht existiert, und ein Port, der
  bereits darin ist. Der optionale *Bounce* schaltet den Port einmal aus und ein, damit das Gerät
  erneut nach einer Adresse fragt; er ist standardmäßig aus. Die Einzelheiten, die OIDs und was nicht verifiziert wurde, stehen in
  [SNMP-Portsteuerung](nac/snmp.md#der-reaktionsdialog-41-einen-port-deaktivieren-oder-in-das-quarantäne-vlan-verschieben).

## Switches an mehreren Standorten

Hat der Mandant zwei oder mehr Standorte (die lokale Erfassung und einen oder mehrere Agenten), bietet das Switch-Formular
**Standort**. Ein an einen Standort gebundener Switch ordnet nur die Geräte dieses Standorts zu: Dieselbe MAC-Adresse an zwei
Standorten sind zwei Geräte, jedes am Switch seines eigenen Standorts, und eine Topologieänderung (ein verschobenes Gerät, eine VLAN-Änderung, ein neues Gerät an einem überwachten Port) wird am Gerät des eigenen Standorts des Switches gemeldet. Ein neues Gerät,
das an einem überwachten Port gefunden wird, wird am Standort des Switches angelegt.

Ein **nicht gebundener** Switch funktioniert wie bisher (er gilt mandantenweit), kann aber nicht sagen, zu welchem Gerät welches Standorts
eine MAC gehört, wenn Geräte zweier Standorte sie teilen: Statt zu raten wird nichts an eine solche MAC gehängt (gezählt in
`denis_topology_ambiguous_mac_total`). Sobald ein Switch gebunden ist, fragt die Port-Steuerung (NAC)
nur die an den eigenen Standort des Geräts gebundenen Switches, wo es ist, und handelt nie an einem Gerät eines Standorts
über einen Switch eines anderen. Sieht nur ein Switch, der an keinen Standort gebunden ist, das Gerät, sagt der Reaktionsdialog das („Nur ein Switch, der nicht an den Standort dieses Geräts gebunden ist, sieht es“), während die Karte das Gerät trotzdem
an diesem Switch zeichnet (4.5). Beim Speichern der Liste behält die
Konsole die Bindung jedes Switches (das Formular sendet sie zurück): Ein API-Client, der die Liste speichert, muss auch
`site` senden, sonst hebt er die Bindung der Switches auf.

**Zwei Personen speichern die Liste (4.5).** `GET /api/switches` antwortet mit einer `revision`; ein `PUT`, das sie zitiert, wird mit
409 abgelehnt (`code: stale`, die aktuelle `revision`), wenn sich die Liste inzwischen geändert hat, und die Konsole liest die Liste erneut,
sodass ein früher geöffneter Editor nie einen Switch entfernt, den jemand anderes hinzugefügt hat. Ein `PUT` ohne `revision` wird nicht geprüft (ein älterer
API-Client). Der Audit-Eintrag nennt die Switch-IDs, die das Speichern hinzugefügt, entfernt und geändert hat. Eine gespeicherte Liste, die nicht gelesen werden kann,
ist ein Fehler, nie eine leere Liste: Nichts wird vergessen, und die Abfrageschleife wartet, bis sie wieder gelesen werden kann.

## Wie ein Gerät zugeordnet wird

* Ein Gerät wird an dem Port gezeichnet, an dem seine **MAC-Adresse gelernt** wurde. Wird sie an mehreren Stellen gelernt, gewinnt der Port mit den
  **wenigsten** anderen MACs dahinter: Ein Access-Port schlägt einen Uplink.
* Ein Port, der zu **einem anderen von Ihnen abgefragten Switch** führt (LLDP sagt das) oder **mehr als 24 MACs** hinter sich hat, ist ein
  Trunk: Was er lernt, ist nur „irgendwo weiter unten“, deshalb wird kein Gerät als dort angeschlossen behauptet. Das Gerät erscheint
  an seinem echten Port, sobald der Switch, an dem es hängt, ebenfalls hinzugefügt ist.
* Ein Nachbar, der **sich per LLDP selbst ankündigt** (ein Access Point, ein Telefon), wird mit dem gezeichnet, was er sagt, und über seine Chassis-MAC
  dem Register zugeordnet.
* MACs an Access-Ports, die **nicht im Register** sind, werden nur gezählt (die Karte sagt wie viele).
* **Eine halb gelesene Tabelle (4.5).** Hört ein Switch mitten in einer Tabelle auf zu antworten (beschäftigt, Paketverlust nach den
  Wiederholungen), wird die Tabelle als nur teilweise gelesen markiert (der Chip *Unvollständige Daten*), jede Port-Aktion an diesem Switch wird
  dafür abgelehnt, und ein daraus zugeordnetes Gerät ist nicht sicher. Eine halb fehlgeschlagene Q-BRIDGE-Weiterleitungstabelle wird nicht
  durch BRIDGE-MIB ersetzt (die viele solcher Switches nur für ein VLAN füllen). Die Abfrage wird trotzdem gespeichert.
* **Ein eine Weile nicht gelesener Switch (4.5).** Sieht ein kürzlich von DENIS gelesener Switch ein Gerät, zählt ein Switch, der zuletzt vor mehr als zwei
  Lesungen gelesen wurde (pausiert oder ohne Antwort), für den Reaktionsdialog nicht; allein gibt seine alte Lesung den Grund „zuletzt
  vor ... Minuten zugeordnet“. Die Karte zeichnet weiter, was die alte Lesung sagte.
* **Port nur über die Nummer gefunden (4.5).** Wenn eine LLDP-Ankündigung keinen Port nennt, den DENIS über den Namen zuordnen kann, und der Port
  nur über die lokale Portnummer von LLDP gefunden wird (nur bei manchen Switches der ifIndex), wird das Gerät dort gezeigt, aber nie als Zuordnung,
  bei der DENIS sicher ist (`via: lldp_number`, Grund `location_by_number`).
* **An einem Port gelernt, den der Switch nicht benannt hat (4.10.1).** Hat ein zweiter, kürzlich gelesener Switch das
  Gerät allein an einem Port, den er keiner Schnittstelle zugeordnet hat, kann das Gerät dort eingesteckt sein: Die
  Platzierung am ersten Switch wird gezeigt, aber DENIS ist sich ihrer nicht sicher (Grund `no_ifindex`). Ein
  unbenannter Port, an dem auch andere Geräte sind, führt anderswohin und zählt nicht.
* **Übernommene Cisco-VLANs (4.5).** Die Einträge eines VLANs, das eine Abfrage nicht erreicht hat, werden nur dann aus der vorherigen Abfrage übernommen,
  wenn diese Abfrage dasselbe Gerät gelesen hat (Chassis-ID, Name, sysObjectID) und höchstens drei Stunden alt ist. Sonst zählt das VLAN
  als nicht gelesen, und Port-Aktionen an seinen Ports werden abgelehnt.
* **Ein stilles Gerät, das der Switch vergessen hat (4.6.0).** Ein Switch verwirft eine MAC-Adresse, die während seiner Alterungszeit nichts sendet (oft
  fünf Minuten), sodass ein eingeschalteter, aber stiller Fernseher oder Receiver seinen Port auf der Karte verlieren und unter dem
  Gateway als „unplaced“ gezeichnet würde. Die Karte zeichnet es dann an dem Port, an dem es zuletzt wirklich gesehen wurde, markiert als *zuletzt an diesem Port gesehen*
  (`via: "remembered"` in `GET /api/topology`), wenn all dies gilt:
  * DENIS selbst hat das Gerät in den letzten 15 Minuten im Netzwerk gesehen (Erfassung, ARP, DHCP oder ein Agent). Die Erinnerung macht
    ein Gerät nie anwesend; ein Gerät, das DENIS in den letzten 15 Minuten nicht gesehen hat, wird dort nicht gezeichnet.
  * Nichts in der aktuellen Lesung ordnet es zu: Kein Switch lernt es an einem Port, der Geräte zuordnet, und es kündigt sich nicht
    selbst an. Der Switch, auf dem es zuletzt gesehen wurde, listet es jetzt an keinem Port. Die aktuelle Lesung gewinnt immer.
  * Die letzte Sichtung ist höchstens 30 Minuten alt, sie ist die neueste gespeicherte für diese MAC, sie war an einem Access-Port, der über
    seine Nummer (ifIndex) bekannt ist, und dieser Port ist noch up, sein Link hat sich seither nicht geändert, und er ist jetzt ein Access-Port.
  * Der Port ist kein Uplink. Ein Port, der je die eigene Adresse eines anderen Switches oder Routers gelernt hat (eine LLDP-Verbindung zu einem
    von DENIS gelesenen Switch, der Spanning-Tree-Root-Port oder ein blockierter Port, ein CDP- oder LLDP-Nachbar, der ein Netzwerkgerät ist,
    oder die Adresse eines Netzwerkgeräts in seiner Weiterleitungstabelle oder im gespeicherten Verlauf dieses Ports), bleibt
    sieben Tage lang ein Uplink, auch über eine fehlgeschlagene Lesung. Diese Erinnerung wird im Programm gehalten (höchstens 4.096 Ports) und beginnt nach
    einem Neustart aus dem gespeicherten Verlauf neu. Sichtungen an solchen Ports werden nie verwendet.

  Eine WLAN-Beobachtung eines Controllers gewinnt gegen einen erinnerten Port. Der erinnerte Ort ist nur für die Karte und das Panel des
  Geräts: Der Reaktionsdialog, Port-Aktionen, das Änderungsprotokoll und jede Regel nutzen allein die aktuelle Lesung. Gegen Testdaten
  getestet, noch nicht auf echten Geräten.
* **Eine Abfrage eines Switches zur selben Zeit (4.5).** Die Abfrageschleife, *Jetzt lesen* und das Lesen vor einer Port-Aktion wechseln sich ab, und eine
  Lesung ersetzt nie eine neuere.

### Die Schreib-Zugangsdaten testen

Eine falsche Schreib-Community oder ein falscher Schreibbenutzer fällt sonst mitten in einem Vorfall auf. `POST /api/switches/{id}/test-write` (Administratoren, die handeln dürfen, und nur bei eingeschalteter Durchsetzung) testet das, ohne etwas zu ändern: DENIS wählt einen physischen Port, der ausgeschaltet ist oder keinen Link hat, ohne gelerntes Gerät, ohne Nachbarn und ohne Verbindung zu einem anderen von ihm gelesenen Switch, und der nach denselben Regeln wie bei einer echten Aktion ein einfacher Access-Port ist. Es liest den Port erneut, setzt `ifAdminStatus` auf **den Wert, den der Port bereits hat**, und liest ihn zurück. Hat der Switch keinen solchen Port, sagt DENIS das und schreibt nichts; stecken Sie einen unbenutzten Port aus oder schalten Sie ihn aus, lesen Sie den Switch erneut und testen Sie noch einmal. Der Test wird protokolliert (`nac.write_test`), nimmt die Sperre des Switches für jeweils eine Aktion und folgt bei SNMPv3 derselben Laborschalter-Regel wie eine echte Aktion.

### Port-Rollen

Jeder Port in `GET /api/topology` (`switches[].ports[]`) trägt `role` und `role_reason`: `uplink` (führt zu einem anderen von DENIS gelesenen Switch), `lag`, `trunk`, `management`, `infrastructure` (CDP oder LLDP sagen, dass dort ein Netzwerkgerät ist), `unknown` (ein Cisco-Port, dessen Trunk-Modus DENIS nicht feststellen kann) oder `access`. Die Wörter stammen aus einer Funktion (`topology::port_role`), die dieselben Fakten liest, auf deren Grundlage die Port-Steuerung ablehnt, sodass ein Port nie auf der Karte ein Wort und in einer Ablehnung ein anderes hat. Dieselbe Antwort trägt `gateway` (`{asset_id, ip, mac, switch, port, confidence: "likely", evidence[]}` oder `null`): das Gerät, das DENIS heute als Gateway behandelt (aus seiner eigenen Route), und wo laut einem Switch angeschlossen.

### Das Gateway und wie sicher DENIS ist

DENIS sucht anhand mehrerer Zeugen nach dem Gerät, das Ihr Netzwerk mit dem Internet verbindet, und sagt, wie sicher es ist. Es vertraut
nicht mehr nur der Adresse, über die sein eigener Host routet (falsch auf einem Management-VLAN, hinter einem zweiten Router oder auf einem Collector, der nicht in
Ihrem Netzwerk ist).

* **Was den Clients gesagt wird.** Der Router, den DHCP-Server den Geräten geben (Option 3), über die Zeit gezählt. Drei Sichtungen und ein Gerät,
  das diese Adresse hat, machen das Gateway **sicher**.
* **Wer den Internetverkehr trägt.** Das Gerät am anderen Ende der Frames zu und von öffentlichen Adressen.
* **Die eigene Route von DENIS.** Das 4.1-Signal, als **wahrscheinlich** behalten.
* **Ein Switch, der routet.** Ein von DENIS gelesener Switch, der sagt, dass er routet (`ipForwarding`, `sysServices`), und die Gateway-Adresse hat, wird
  als das Gateway selbst und als Kern gezeigt.
* **Eine virtuelle Adresse.** Eine VRRP-, HSRP- oder GLBP-Adresse ist ein Gateway, gleichgültig wie viele Router dahinter stehen.
* **Sieht so aus.** Ein Gerät, das der Fingerabdruck Router nennt, wenn sonst nichts bekannt ist, ist **möglich**.

Zeigen die Route und das, was den Clients gesagt wird, auf verschiedene Geräte (ein Collector auf einem Management-VLAN, der Kasten eines Providers vor Ihrer
eigenen Firewall), wird das sichere zuerst gezeigt und das andere als **nicht sicher** markiert, mit dem Grund in Worten. Zwei Gateways, die jeweils
eigene Netzwerke bedienen, werden beide gezeigt. Jede Karte hat **Warum DENIS das denkt**.

Ein Administrator kann das Gateway **bestätigen** (*Gateway bestätigen*), es **Ändern …**, **Es gibt mehr als eines …** sagen oder **Neu erkennen** (das von Hand Bestätigte
vergessen). Was eine Person bestätigt hat, steht über jeder Schlussfolgerung, wird protokolliert und macht das Gerät hands-off wie das Gateway, das die
Route nennt; es fügt immer nur eine Ablehnung hinzu. Der Kern-Switch (der Switch, an dem das Gateway hängt, oder selbst ein Layer-3-Switch) ist der
oberste Punkt der Karte; ein Administrator kann einen anderen nennen. Über LLDP gesehene Switches, die DENIS nicht liest, werden als graue Kästen mit
**Hinzufügen…** (das Formular öffnet sich mit ihrer Verwaltungsadresse) und **Als nicht verwaltet markieren** (ein Hub, ein dummer Switch) gezeigt.

Was DENIS nicht tut: Es lernt nicht die Maske oder das VLAN jedes DHCP-Leases (Netzwerke werden als /24-Gruppen gezeigt), es sondiert nicht
die Zahl der Hops, sodass sich ein zweiter Router vor Ihrem nur als Widerspruch zwischen der Route und dem, was den Clients gesagt wird, zeigt, und
es liest nicht die Default-Route eines Layer-3-Switches.

Spanning Tree hilft bei Uplinks: Der Port zur Root-Bridge und die blockierten Ports werden als Uplinks behandelt, sodass sie
nie ausgeschaltet oder verschoben werden. Die Verwaltungsadresse eines Nachbarn (LLDP) wird für den Schritt „hinzufügen“ behalten.

### Die Verkabelung zwischen Ihren Geräten (4.2, die Karte seit 4.3)

*Netzwerk* → *Karte* zeichnet Ihre Switches, Firewalls, Router und Access Points mit den Kabeln dazwischen, die
Internetseite oben (das Gateway, dann, was dahinter liegt). Hier prüfen Sie die Verkabelung: DENIS zeigt zuerst seine beste Vermutung, Sie
korrigieren sie einmal bei der Einrichtung, und danach zeigt sie nur noch. Jedes Kabel sagt, woher DENIS es weiß, in Worten und durch das Linienmuster (nie
allein durch Farbe):

* **bestätigt** (durchgezogen): Das Gerät kündigt es selbst an, über LLDP oder CDP, an einem Port mit einem Nachbarn, und DENIS kann
  sagen, welches Gerät es ist: über eine Adresse seines Chassis, die DENIS für dieses Gerät kennt, oder bei einem von DENIS gelesenen Switch,
  weil dieser Switch diesen wiederum ankündigt. Seit 4.6.2 ist ein Nachbar, der nur über den gesendeten Namen oder die Verwaltungsadresse zugeordnet wird, eine **beste Vermutung** (mittel: Ein einzelner Frame kann jeden Namen oder jede Adresse tragen), markiert den Port nicht als
  Verbindung zwischen Switches und hindert die Weiterleitungstabellen nicht daran, dieses Gerät zuzuordnen. Namen und Adressen werden
  nur am eigenen Standort des ankündigenden Switches abgeglichen, ein Name, den zwei Switches eines Standorts teilen, passt zu keinem, und jeder
  Standort hat eigene Netzwerkkästen in der Layer-3-Ansicht (zwei Filialen, die beide 192.168.1.0/24 nutzen, sind zwei Netzwerke).
* **beste Vermutung** (gestrichelt, mit Grad der Sicherheit: hoch, mittel, niedrig): aus den Weiterleitungstabellen. Ein Port, der nur die eigenen Adressen eines
  Geräts trägt, ist das Kabel dieses Geräts (hoch). Ein von DENIS gelesener Switch, dessen eigene Adresse an einem gemeinsam genutzten Port gelernt wird, wird als dahinter vermutet
  (mittel); dort nur gesehene andere Geräte werden hinter diesem Switch vermutet, Port unbekannt (niedrig). Ein Switch, der selbst keine Weiterleitungstabelle
  liest (der D-Link DGS-1100), wird aus der Sicht der anderen Switches zugeordnet. Zwei oder mehr Nachbarn, die an einem Port ankündigen, werden
  von Geräten dazwischen weitergereicht, deshalb werden sie dort nicht als verkabelt bezeichnet.
* **von Hand gesetzt** (gepunktet): ein Kabel, das ein Administrator gezeichnet hat, oder ein Port, der als zu unverwalteten Geräten führend markiert ist. Die Markierung
  hält, auch wenn sie den Port anders schreibt als der Switch (`Gi1/0/5` für `GigabitEthernet1/0/5`): Was am Port
  gelernt wird, wird hinter dem Kasten der Markierung gezeichnet (seit 4.6.2; vorher ging es von der Karte verloren).

Eine Firewall, die DENIS auch als Switch liest oder deren Schnittstellen im Register ein Gerät sind, ist ein Kasten. Wo DENIS nicht sicher ist,
sagt es das unter **Wo DENIS nicht sicher ist** und bietet die Möglichkeiten an (*Ja, das stimmt*, *Das Kabel selbst wählen…*, *Ein Switch oder
Access Point, den DENIS nicht liest*, *Ein geteilter Tisch-Switch oder Hub*); es stellt eine Vermutung nie als Tatsache dar.

**Ein Kabel korrigieren** (Administratoren): Drücken Sie auf der Karte **Kabel hinzufügen …** (oder ziehen Sie vom Punkt unter einem Kasten), klicken Sie auf das erste Gerät, dann
auf das zweite; ein Dialog in der Mitte der Karte, *Welche Ports sind verbunden?*, fragt nach den zwei Ports (aus der Liste des Switches) und einer
Notiz, und Sie drücken *Kabel bestätigen* (Esc oder *Abbrechen* entfernt das Kabel wieder). Einrichtungsschritt 5, *Kabel, bei denen DENIS unsicher ist*, schickt Sie auf die Karte
und zurück. Ein von Hand gezeichnetes Kabel gewinnt immer gegen jede Vermutung zwischen denselben Geräten oder am selben Port, wird für jeden
Administrator gespeichert, übersteht einen Neustart, wird mit altem und neuem Wert ins Audit-Protokoll geschrieben und mit **Kabel entfernen**
im Panel des Kabels rückgängig gemacht. Wenn das Gerät selbst
etwas anderes ankündigt, wird Ihr gezeichnetes Kabel verwendet, und die Karte zeigt den Widerspruch. Ein Switch-Port mit einem von Hand gezeichneten Kabel wird für
Port-Aktionen nie als einfacher Access-Port behandelt (mehr Warnungen, nie weniger). Seit 4.5 behält ein Kabel auch den ifIndex des Ports: Wird der
Port später umbenannt (ein Stack-Mitglied umnummeriert), ist der nun an diesem Index liegende Port auch kein Access-Port.

Seit 4.5 ist jede Änderung der Kabel, der Port-Markierungen (unverwaltet, Spiegel), der bestätigten Gateways, des Kern-Switches und der
Ebenen ein Schritt aus Lesen, Ändern und Schreiben: Ändern zwei Administratoren verschiedene Einträge, bleiben beide Änderungen erhalten, und eine gespeicherte
Liste, die nicht gelesen werden kann, lehnt die Änderung ab (500), statt eine leere Liste über alles zu speichern.

Die Einrichtung (Netzwerk → Netzwerkeinrichtung, Schritt 5, *Kabel, bei denen DENIS unsicher ist*) stellt ihre Fragen daraus und führt *Netze und Firewalls* auf (welche Firewall welches
Netzwerk routet und ob DENIS sie auch als Gateway dieses Netzwerks sieht). Die API ist `GET /api/topology/relations`, `POST /api/topology/links`
und `DELETE /api/topology/links/{id}` (siehe die API-Referenz).

### Manuelle Port-Zuordnung (experimentell)

Manche Switches können nicht sagen, welche MAC-Adresse an welchem Port ist. Der **D-Link DGS-1100-08V2** (Firmware 1.00.015) ist einer: Über SNMP zeigt er nur die System-Gruppe und `ifTable`/`ifXTable`. Er beantwortet weder BRIDGE-MIB, Q-BRIDGE-MIB (keine Weiterleitungstabelle, keine VLAN-Objekte) noch LLDP, obwohl das Schreiben von `ifAdminStatus` funktioniert. Das ist eine Grenze des Modells, nicht von DENIS. DENIS lehnt dann jede Port-Aktion daran ab („keine Weiterleitungstabelle“), was richtig ist und den Administrator früher festsitzen ließ.

Stattdessen kann ein Administrator sagen „dieses Gerät ist an Port N“:

* **Wo.** Im Panel des Geräts, unter *Ort und Reaktion*, **Manuell zuordnen …** (ein Switch, ein Port aus der Liste der einfachen Access-Ports mit Link, mit ihrer Rolle angezeigt, und eine Notiz). Das Panel zeigt dann **von Hand zugeordnet** mit der Person und dem Ende sowie **Ändern**, **Erneut bestätigen** und **Löschen**. *Netzwerk → Ausstattung* zeigt **Von Hand zugeordnet …** (im Menü **⋯** der Zeile und in ihren Details) bei einem Switch ohne Weiterleitungstabelle, mit der Liste seiner Zuordnungen (erneut bestätigen, löschen). Die API ist `GET/PUT /api/switches/{id}/manual-ports` und `DELETE …/{entry}`; das Setzen braucht einen Administrator, der handeln darf, und jede Änderung wird protokolliert (`nac.manual_port.set`, `nac.manual_port.clear`).
* **Nur wo DENIS nichts Besseres weiß.** Eine Zuordnung wird abgelehnt, wenn der Switch eine Weiterleitungstabelle meldet (sie wird nie überschrieben; erscheint später eine, wird die Zuordnung ignoriert), wenn der Switch nicht kürzlich gelesen wurde, wenn der Port kein einfacher Access-Port mit Link ohne selbstankündigende Geräte ist (kein Uplink, Trunk, keine Link-Aggregation, kein Verwaltungsport und kein Port mit LLDP- oder CDP-Nachbarn), wenn das Gerät DENIS selbst, das Gateway, ein DNS- oder Verzeichnisserver (nach dem Typ, den Sie ihm gegeben haben) oder hands-off ist oder wenn ein besser informierter Switch sagt, das Gerät sei anderswo. Zwei Geräte an einem Port erfordern, dass der Administrator bestätigt, dass das Teilen beabsichtigt ist.
* **Was sie erlaubt.** Nur das **Ausschalten** des Ports. Ein VLAN-Wechsel wird für einen solchen Port abgelehnt (er braucht, was der Switch über das VLAN des Ports sagt). Im Plan wird die Ablehnung „keine Weiterleitungstabelle“ zu **einer Warnung, die abgehakt werden muss** („{who} placed a device on this port by hand on {date}. DENIS cannot verify what is on this port.“), der eingetippte Portname bleibt, und das zugeordnete Gerät zählt in „was das abschneidet“, sodass DENIS selbst, das Gateway und Hands-off-Geräte wie bei jedem Port abgelehnt werden.
* **Wie lange sie gilt.** 30 Tage (das Ende wird angezeigt; ein Klick bestätigt sie erneut), und nicht über eine Änderung des Links des Ports hinaus: DENIS liest `ifLastChange` und lehnt eine Zuordnung ab, die vor der letzten Link-Änderung gemacht wurde oder wenn der Switch es nicht sagt. Sie wird abgelehnt, wenn der Port keinen Link hat und wenn DENIS selbst hinter dem Switch ist (ein anderer Switch lernt DENIS an einem Port, der zu ihm führt), weil dann jeder Port der Weg zu DENIS sein könnte. Sie ist **experimentell**: Sie braucht wie jede neue Aktion den zweiten Laborschalter sowie wie immer den Notschalter, das Stundenlimit und das Passwort.
* **Unmittelbar vor dem Schreiben.** Der Switch wird erneut gelesen; Link, Nachbarn, Alter und Link-Änderung werden erneut beurteilt, und `ifAdminStatus` wird gelesen und zurückgelesen wie bei jeder Port-Aktion. Es gibt keine Weiterleitungstabelle zum Vergleich, deshalb wird der übliche Vergleich „dieselben Geräte sind noch hinter dem Port“ durch diese Prüfungen ersetzt.

Was DENIS hier nicht wissen kann: ob das Gerät wirklich an diesem Port ist. Die Warnung sagt das, und so auch die Audit-Zeile. „Der einzige bekannte Weg zu DENIS“ wird nur aus dem beurteilt, was andere Switches melden.

## Ports und VLANs überwachen und was DENIS bemerkt

DENIS führt einen begrenzten Verlauf, wo jede MAC gesehen wurde (je Switch, Port und VLAN), und ein Änderungsprotokoll, und eine
Änderung wird nur geglaubt, wenn **zwei aufeinanderfolgende Abfragen übereinstimmen**, sodass eine wackelige Lesung nie etwas auslöst. Ein Port oder VLAN kann
**überwacht** werden (*Überwachen* auf der Karte des Ports in *Netzwerk* → *Ausstattung*; nur Administratoren, höchstens je 64, Ports nach ifIndex, deshalb wird es
nur für Switches angeboten, die eine Bridge-Port-Abbildung geantwortet haben). Vier Erkennungsregeln lesen das, siehe
[Erkennungsregeln](detection-rules.md): `port_move`, `new_on_port` (nur überwachte Ports und VLANs), `vlan_change` und
`fingerprint_changed` (das gar keinen Switch braucht). Änderungen der Port-Konfiguration (PVID, Admin-Zustand von
jemand anderem geändert, Nachbarn kommen und gehen) werden protokolliert und in der Schublade angezeigt, warnen aber nicht.
Der Verlauf ist durchsuchbar: `GET /api/topology/changes` und `GET /api/assets/{id}/locations` ([API](api.md)).

## Portzustand: Datenverkehr, Fehler und Neustarts (Experimentell, 4.6.0)

Ist der Port-Zustand für einen Switch eingeschaltet, liest DENIS auch, wie ausgelastet jeder Port ist, ob er Fehler zählt und ob der
Switch neu gestartet wurde; es führt einen kurzen Verlauf je Port und sagt Ihnen, wenn ein von Ihnen gewählter Link unterbrochen wird oder wenn es den
Switch nicht mehr lesen kann. Er ist **experimentell**: Er wurde nur gegen einen Ersatz-Switch getestet, noch nicht gegen einen
echten (siehe [Was verifiziert ist und was nicht](#was-verifiziert-ist-und-was-nicht)). In dieser Version heißt das:

* **Aus für einen Switch, der schon vor dem Update da war**, bis ein Administrator ihn einschaltet. Seine Zeile in *Netzwerk* →
  *Ausstattung* sagt „Aus. DENIS liest die Ports dieses Switches, aber nicht, wie ausgelastet sie sind.“ mit **Einschalten**. Eine Karte über
  der Tabelle (*Verkehr und Fehler*, nur Administratoren der ganzen Installation) bietet **Für alle N einschalten**, **Auswählen…**
  und **Ausgeschaltet lassen** für jeden noch unentschiedenen Switch an, und der [Einrichtungsassistent](quickstart.md#2a-der-einrichtungsassistent-ihr-erster-blick-auf-das-netzwerk)
  zeigt den Schritt *Verkehrs- und Fehlerzähler einschalten*, solange es einen gibt. *Ausgeschaltet lassen* ist auch eine Entscheidung: Diese
  Switches verlassen die Karte, und jeder kann später in seiner Zeile eingeschaltet werden.
* **An für einen später hinzugefügten Switch**: Das Häkchen *Verkehrs- und Fehlerzähler lesen (nur lesend)* ist im Hinzufügen-Formular bereits
  gesetzt. Entfernen Sie es, um die Zähler für diesen Switch ausgeschaltet zu lassen.
* **Nur lesen.** DENIS sendet nur Leseanfragen (`GET`, `GETNEXT`, `GETBULK`) mit der Lese-Community oder dem Lesebenutzer;
  dafür wird nichts auf den Switch geschrieben, und die Schreib-Zugangsdaten werden nie verwendet.
* **Etwa 30 Leseanfragen mehr je Lesung** (beste Vermutung: Es hängt von der Zahl der Ports ab und davon, wie viele Zeilen der
  Switch in eine Antwort packt), nur an die Verwaltungsadresse des Switches, innerhalb der normalen Lesung und mit eigenem Zeitlimit von 5 Sekunden.
* **Gelesen von diesem DENIS-Server**, aus dem Management-Netzwerk, nie vom Agenten eines entfernten Standorts. Ein Switch an einem entfernten
  Standort wird nur gelesen, wenn dieser Server eine Route oder ein VPN zu seiner Verwaltungsadresse hat (und eine Firewall dazwischen UDP-Port 161 von diesem Server durchlässt). Die Konsole sagt bei jedem Switch, dass er von diesem DENIS-Server gelesen wird, und bei einem an einen
  entfernten Standort gebundenen Switch „Dieser Server braucht eine Route oder ein VPN zur Management-Adresse des Switches.“
* **Verlauf von 8 Tagen** Stichproben standardmäßig (1 bis 30) und seit 4.6.0 Stundenwerte für bis zu ein Jahr, siehe
  [Verlauf und seine Größe](#verlauf-und-seine-größe).
* **Die Schwellen sind in dieser Version fest** und keine Einstellungen: Fehler in 3 der letzten 4 guten Lesungen, Auslastung ab
  90 % der Link-Geschwindigkeit in 3 von 4 (die Markierung endet, wenn alle 4 unter 80 % liegen), ein überwachter Link down bei 2 Lesungen in
  Folge, ein Switch, der nach 3 geplanten fehlgeschlagenen Lesungen in Folge nicht gelesen werden kann; siehe auch die Zeilen zu Prozessor, Speicher, PoE und
  Link-Änderungen unten.

### Was gelesen wird

Standard-IF-MIB über SNMP v2c und v3 (RFC 2863), mit der Laufzeit des Switches (RFC 3418 und RFC 2790, wo der Switch sie
hat). Die Kennungen sind die der MIB-Texte (dokumentiert); welche ein bestimmtes Modell wirklich anbietet, ist erst bekannt, wenn
ein echter Switch gelesen wurde.

| Objekt | Wofür |
|---|---|
| `ifHCInOctets`, `ifHCOutOctets` (64 Bit) | Bytes je Port ein und aus: der Verkehr. Genutzt, wann immer der Switch sie hat |
| `ifInOctets`, `ifOutOctets` (32 Bit) | dasselbe, nur wenn der Switch gar keinen 64-Bit-Zähler liefert |
| `ifInErrors`, `ifOutErrors`, `ifInDiscards`, `ifOutDiscards` | Fehler und Verwerfungen ein und aus |
| `ifCounterDiscontinuityTime` | das eigene Kennzeichen des Switches, dass die Zähler eines Ports neu begonnen haben |
| `sysUpTime`, `hrSystemUptime` | die Zeit der Lesung nach der Uhr des Switches und ob der Switch neu gestartet wurde |

Seit 4.6.0 fragt eine Lesung auch die Prozessor-, Speicher- und Power-over-Ethernet-Werte des Switches ab und die Belege für Link-Änderungen jedes Ports ([Gerätewerte](#gerätewerte-prozessor-speicher-laufzeit-460), [Power over
Ethernet](#power-over-ethernet-460), [Ein Link, der sich ständig ändert](#ein-link-der-sich-ständig-ändert-460)) und bei einem Cisco-Switch mit eingeschalteter Überwachung drei Zeitstempel der Konfiguration ([Konfigurationsänderungen](config-changes.md)).

Die Port-Liste selbst (Name, Bezeichnung, Link, ein- oder ausgeschaltet, Typ, Geschwindigkeit) ist die, die jede Lesung ohnehin nimmt
([Was DENIS liest](#was-denis-liest)); nichts wird zweimal gelesen. Die Zähler werden nur gelesen, wenn die letzte Messung eines Ports
etwa 4 Minuten alt ist (siehe *Ein Weg für jede Lesung*), sodass ein **Jetzt lesen** unmittelbar nach einer geplanten Lesung keine Zähleranfrage sendet.

**32-Bit-Zähler.** Ein 32-Bit-Byte-Zähler beginnt nach 4 GiB wieder bei null, und DENIS kann nicht sehen, wie oft das
zwischen zwei Lesungen geschah. Es vertraut einem solchen Zähler nur, solange die Zeit zwischen zwei Lesungen unter der Hälfte dessen liegt,
was der Port bei voller Geschwindigkeit braucht, um bis oben zu zählen. Beim Standardintervall von 5 Minuten gilt das nur für einen
10-Mbit/s-Port; ein schnellerer Port mit nur 32-Bit-Zählern wird als „von diesem Switch nicht angeboten“ gelesen (aus der Regel im
Code hergeleitet, dokumentiert). Die meisten verwalteten Switches haben die 64-Bit-Zähler (beste Vermutung).

### Was ein Port zeigt

Die geöffnete Zeile eines Switches führt seine Schnittstellen in vier Gruppen auf: **Ports** (die physischen), **Link-Aggregationen**,
**VLAN-Schnittstellen** und **Andere Schnittstellen** (Bridge, Tunnel, Loopback und jeder Typ, den DENIS nicht kennt). Ports und Link-Aggregationen führen einen Verlauf; VLAN- und andere Schnittstellen zeigen nur ihre aktuelle Lesung. Ein Port ohne Bezeichnung auf dem
Switch zeigt nur seinen Namen (keine leeren Klammern). *Als Tabelle zeigen* bietet dasselbe als Tabelle mit sortierbaren Spalten.

**Link-Geschwindigkeit und gemessener Verkehr sind zwei verschiedene Dinge**, und die Konsole setzt sie nie ohne Beschriftung in eine Spalte:
Die **Link-Geschwindigkeit** ist, was der Port tragen kann (2,5 Gbit/s liest sich „2,5 Gbit/s“; „unbekannt“, wenn der Switch es nicht
sagt oder nur das 32-Bit-Maximum liefert, was nach RFC 2863 „schneller als dies“ bedeutet); **Verkehr ein** und **Verkehr aus**
sind der zwischen zwei Lesungen gemessene Durchschnitt, und **Auslastung** ist der höhere der beiden als Anteil der Link-Geschwindigkeit (nicht
bekannt, wenn die Geschwindigkeit nicht bekannt ist). Fehler und Verwerfungen sind die Anzahlen zwischen den zwei Lesungen.

Ein Klick auf einen Port öffnet seine Karte: die aktuellen Werte (unter „jetzt“ oder „Zuletzt bekannte Werte (nicht aktuell)“), die Diagramme
**Letzte 24 Stunden** und **Letzte 7 Tage**, die Änderungen, die DENIS am Port gesehen hat (Link auf und ab, ein- und ausgeschaltet, Geschwindigkeit),
die angeschlossenen Geräte (ein stilles Gerät, das die Karte nur an diesem Port erinnert, ist separat aufgeführt, unter **Zuletzt hier gesehen**:
Der Switch listet es jetzt nicht, und die Port-aus-Bedienung darüber wirkt auf das, was jetzt angeschlossen ist) und **Melden, wenn dieser Link unterbrochen wird**.

### Wenn ein Wert nicht bekannt ist

DENIS zeigt nie eine Null, die es nicht gemessen hat. Die Lesung jedes Ports ist in einem dieser Zustände, in Worten, nie allein durch
Farbe (der `state` der API in Klammern):

| Die Konsole sagt | Es bedeutet |
|---|---|
| eine Zahl (`current`) | die neuesten zwei Lesungen ergaben eine gute Messung |
| Wird gemessen: braucht zwei Lesungen (`measuring`) | die erste Lesung nach dem Einschalten, nach einer Unterbrechung oder eines neuen Ports: Eine Rate braucht zwei |
| Nicht bekannt: Der Switch wurde neu gestartet oder seine Zähler haben neu begonnen (`unknown`, `reset`) | die Laufzeit ging zurück, oder das eigene Diskontinuitätszeichen des Ports hat sich bewegt; die nächste Lesung ist wieder gut. Eine Fehler- oder Verwerfungsanzahl, die der Neustart-Lesung fehlte, wird aus den nächsten zwei Lesungen gezählt, die sie beide haben |
| Nicht bekannt: Die Port-Liste des Switches hat sich geändert (`unknown`, `renumbered`) | der Switch hat diese Portnummer einem anderen Port gegeben (anderer Name oder Typ) |
| Nicht bekannt: Die Lesung war nicht plausibel (`unknown`, `implausible`) | mehr Verkehr, als der Port tragen kann, die beiden Uhren widersprechen sich, oder keine Zeit ist vergangen: DENIS zeigt es nicht |
| Nicht bekannt: Die vorherige Lesung liegt zu lange zurück (`unknown`, `gap`) | mehr als drei Intervalle (mindestens eine Stunde) zwischen den zwei Lesungen, ein Durchschnitt würde also zu viel verbergen |
| teilweise gelesen (`partial`) | der Switch hat nur einen Teil der Byte-Zähler beantwortet |
| von diesem Switch nicht angeboten (`unsupported`) | keine Byte-Zähler oder nur 32-Bit-Zähler, die für diesen Port zu klein sind |
| übersprungen (`skipped`) | DENIS hat die Zähler aus dieser Lesung weggelassen (sie dauerten länger als 5 Sekunden), oder die Lesung war nicht erlaubt |
| Zuletzt bekannt *Zeit* (`stale`) | seit mehr als zwei Stichprobenabständen und einer Minute keine neuere Messung (ein Stichprobenabstand ist das Intervall oder das Intervall plus 4 Minuten, wenn das Intervall kürzer als 4 Minuten ist: Zähler werden höchstens alle 4 Minuten gemessen); die gezeigte Zahl ist alt und so beschriftet. Ein Port ohne Link, dessen Zähler sich nicht bewegt haben, zählt bei jeder Lesung als gemessen. Eine Messung, die mehr als zwei Intervalle (mindestens 10 Minuten) vor der Uhr des Servers datiert, ist ebenfalls veraltet (siehe *Wenn die Uhr des Servers zurückgestellt wird*) |
| Konnte von diesem Server aus nicht gelesen werden (`failed`) | der letzte Versuch, den Switch zu lesen, schlug fehl; die zuletzt bekannten Zahlen werden separat mit ihrer Zeit gezeigt |
| Die Zähler sind für diesen Switch ausgeschaltet (`off`) | der Port-Zustand ist für diesen Switch aus |

Eine fehlgeschlagene Lesung sagt „DENIS could not read switch … from this server“. Sie sagt nie, dass der Switch oder die Geräte
dahinter down sind: Dieser Server hat keine Antwort bekommen, und das ist alles, was er weiß.

**Lücken in einem Diagramm.** Ein Abschnitt eines Diagramms ohne gute Messung wird schraffiert als Lücke gezeichnet, nie als null, und die
Liste *Lücken in diesem Diagramm* unter dem Diagramm (und der Tooltip) nennt den Grund in Worten (der Switch wurde neu gestartet oder seine
Zähler haben neu begonnen, die Port-Liste hat sich geändert, nicht plausibel, zu lange seit der vorherigen Lesung, teilweise gelesen, übersprungen,
nicht angeboten, wird gemessen) und die Zeit der letzten gültigen Messung davor. Ein Port ohne Link ist eine gemessene
Null, keine Lücke („keine Verbindung“). Ein Abschnitt von mehr als drei Diagrammschritten, in dem der Switch gar nicht gelesen wurde, ist
„Überwachung ausgefallen: Der Switch wurde von diesem Server aus nicht gelesen“. Das 24-Stunden-Diagramm hat Schritte von 5 Minuten, das 7-Tage-Diagramm
von 35 Minuten.

### Einen Link überwachen

Auf der Karte eines Ports hakt ein Administrator der ganzen Installation **Melden, wenn dieser Link unterbrochen wird** an (höchstens 64 Links
je Switch; physische Ports und Link-Aggregationen, Uplinks eingeschlossen). DENIS sagt dann, wenn der Link bei zwei
Lesungen in Folge down ist, und wieder, wenn er bei zwei Lesungen in Folge up ist („Wiederhergestellt nach …“). Ein von jemandem ausgeschalteter Port
ist kein Fehler: Eine offene Meldung dafür wird ohne „wiederhergestellt“ zurückgezogen. Die Überwachung wird über die Nummer und den
Namen des Ports geführt: Gibt der Switch dem Port eine andere Nummer (nach einem Neustart oder Modulwechsel) und hat genau ein Port den
alten Namen, zieht die Überwachung dorthin; hat keiner oder mehrere ihn, wird der Link nicht beurteilt, bis er erneut angehakt wird. Solange
der Switch nicht gelesen werden kann, sind seine überwachten Links „nicht bekannt“, nicht down. Die auf *Verschiebungen* überwachten Ports und VLANs (oben)
sind eine eigene Liste.

### Die Ereignisse und was sie nicht sind

Drei Ereignisse gehen über die Glocke und Ihre Kanäle, wie eine ausgefallene Erfassungsschnittstelle: **Ein überwachter
Link ist unterbrochen**, **ein Switch wurde neu gestartet** (einmal je Neustart, nur wenn die Laufzeit zurückging und die Belege stark sind, siehe
unten) und **ein Switch kann von diesem Server aus nicht gelesen werden** (nach drei geplanten fehlgeschlagenen Lesungen in Folge; es schließt mit
der ersten guten Lesung). Die zwei Markierungen, **Fehler** und **stark ausgelastet**, werden in Ausstattung und auf der Übersicht angezeigt und gehen
nur an die Glocke, für Bearbeiter und Administratoren. Die Zahlen und die vollständige Tabelle stehen unter [Port-Zustandsbedingungen](#port-zustandsbedingungen-460).

Es sind **Meldungen**, Kategorie *Infrastruktur*: nie eine Warnung, nie ein Vorfall, nie der Start einer Erkennungsregel,
einer Regelreaktion, eines Sperrvorschlags oder eines Autopilot-Vorschlags und nie ein Grund, etwas auf einem Switch zu ändern. Wer
welche Meldung sieht und was an die Kanäle geht (das Minimum jedes Kanals, Wartungsmodus, PagerDuty-Auflösung), steht unter
[wie ein Switch gelesen wird und was gemeldet wird](#portzustand-wie-ein-switch-gelesen-wird-und-was-gemeldet-wird-460).

### Auf der Übersicht und der Seite Zustand

Die Liste **Braucht Aufmerksamkeit** der Übersicht zeigt, was eine Person braucht: offene Sicherheitsvorfälle, einen überwachten Link, der
unterbrochen ist, einen Switch oder Standort, der nicht gelesen werden kann, eine ausgefallene Erfassungsschnittstelle, unvollständige Berichte eines Standorts
und die Port-Markierungen. Die Einträge sind in Gruppen, immer in dieser Reihenfolge: Sicherheitsvorfälle, Fehler, Überwachung, Datenlücken
und Hinweise (unvollständige Berichte eines Standorts sind eine Datenlücke, ein Switch, den dieser Server nicht lesen kann, ist Überwachung). Höchstens drei
Zeilen je Gruppe und insgesamt sieben werden angezeigt; **Alle anzeigen** unter einer Gruppe öffnet den Rest. Jede Zeile nennt den
Schweregrad, was geschah, ihren Zustand, seit wann und **Öffnen**; ein Klick auf die Zeile zeigt ihre Details: wo, seit wann,
woher DENIS es weiß („Über SNMP von diesem DENIS-Server gelesen“, der letzte Versuch und die letzte gültige Lesung) und den nächsten
Schritt. Ein Switch, den dieser Server nicht lesen kann, ist **Überwachung ausgefallen**: Der Zustand des Switches selbst ist nicht bekannt, und die Port-Bedingungen dieses
Switches sind in diese eine Zeile eingeklappt. Eine leere Liste sagt, was überwacht wird und was nicht (gelesene Switches, wie
viele mit Zählern, überwachte Links, meldende Standorte), nicht „alles gut“. Jede Person sieht nur die Standorte, die sie lesen darf. Die
Antwort dahinter ist [`GET /api/attention`](api.md#braucht-aufmerksamkeit).

Ein offener Sicherheitsvorfall kommt immer zuerst, gleich welcher Priorität, und innerhalb jeder Gruppe ordnen sich die Einträge nach Schweregrad:
Eine Flut betrieblicher Einträge (fünfzig unterbrochene Links, sechzig fehlschlagende Prüfungen) schiebt nie einen Vorfall aus der Liste. Warum: Ein
Vorfall ist eine Person oder ein Programm, das in Ihrem Netzwerk handelt, und die betrieblichen Einträge darum herum sind oft seine
Folge oder sein Rauschen; ein als „review“ markierter Vorfall ist trotzdem einer, den eine Person ansehen muss. Die Bedingungen eines Switches,
der pausiert ist oder dessen Port-Zustand aus ist, werden nicht aufgeführt: Ein solcher Switch ist „Nicht überwacht“. Kann die Liste der Dienstprüfungen nicht gelesen werden, sagt eine Zeile das, statt gar keine Prüfung zu zeigen.

Die Seite **Zustand** hat eine Tabelle **Lesungen der Switches**: je Switch die letzte Lesung, die letzte gute, wie verspätet die Lesungen
sind, Fehlschläge in Folge, was mit den Zählern geschah, und die letzten 24 Stunden in Zahlen, mit Warnungen, wenn ein Switch nicht
gelesen werden kann, wenn Lesungen verspätet sind, wenn Zähler übersprungen oder nicht angeboten werden und wenn eine Richtlinie eine Lesung nicht erlaubt
([Betrieb](operations.md#warnungen-der-zustandsseite-die-auf-daten-zeigen-die-sie-nicht-sehen-können)).

### Gerätewerte: Prozessor, Speicher, Laufzeit (4.6.0)

Ist der Port-Zustand eingeschaltet, fragt eine Lesung auch die eigenen Werte des Switches ab (nur lesend, in derselben Lesung, in einer eigenen
Phase mit 3-Sekunden-Limit, die innerhalb der Zeit liegt, die die Zähler schon hatten, ein Wiederholungsversuch je Anfrage und höchstens 256 Zeilen
einer Tabelle). Welche davon ein bestimmter Switch anbietet, ist **beste Vermutung**: Die Kennungen sind die der MIB-Texte
(dokumentiert), und nichts wurde von einem echten Switch gelesen.

| Wert | In dieser Reihenfolge abgefragt | Objekt |
|---|---|---|
| Prozessorlast | nur bei einem Switch, den DENIS als Cisco erkennt: `cpmCPUTotal5minRev` (CISCO-PROCESS-MIB, `1.3.6.1.4.1.9.9.109.1.1.1.1.8`); dann `hrProcessorLoad` (HOST-RESOURCES-MIB, Mittel über die Prozessoren); dann `100 - ssCpuIdle` (UCD-SNMP-MIB) | Prozent |
| Speichernutzung | nur bei einem Cisco-Switch: Pool 1, „Prozessor“, der CISCO-MEMORY-POOL-MIB (`ciscoMemoryPoolUsed` und `Free`; auf IOS XE beschreibt er vielleicht nur den Pool eines Prozesses, beste Vermutung); dann die `hrStorageRam`-Zeilen der `hrStorageTable`; dann `memTotalReal` und `memAvailReal` (UCD-SNMP-MIB). Ein Switch, auf dem Linux mit net-snmp läuft, zählt Puffer und Cache als belegt; DENIS zieht sie ab, wo der Switch sie aufführt (`Memory buffers`, `Cached memory`, `memBuffer`, `memCached`; seit 4.10.1, beste Vermutung) | Prozent des Gesamten |
| Laufzeit | `sysUpTime` und `hrSystemUptime`, die jede Lesung schon nahm | seit 4.6.0 als Wert angezeigt |

Die Konsole zeigt den Wert mit der Quelle, die geantwortet hat (`GET /api/switches/{id}/device-health` nennt sie unter
`sources`). Ein Wert, den der Switch nicht anbietet, ist „von diesem Switch nicht angeboten“, und nichts wird beurteilt. Ein Wert, der
diesmal nicht gelesen werden konnte (die Zeit lief ab, der Switch verstummte), ist „nicht bekannt“: Eine offene Markierung wird grau, und eine saubere
bleibt sauber. Keiner wird je als 0 % gezeigt, und keiner sagt, der Switch sei down. Seit 4.11.0 ist auch eine
Prozessortabelle, die länger ist als die 256 Zeilen, die DENIS liest, „nicht bekannt“: Ein Wert über einen Teil der Prozessoren wäre nicht der des Switches.

**Das Lesen einer Tabelle erhöht die Prozessorlast des Switches** (von Cisco für große SNMP-Tabellen dokumentiert; beste Vermutung für andere
Fabrikate), sodass ein während einer Lesung genommener Wert das eigene Lesen von DENIS enthält. Deshalb wird der 5-Minuten-Wert bevorzugt und
deshalb ist `cpu_high` eine **Markierung** (nur Glocke, nie eine Nachricht an einen Kanal): der Prozessor bei oder über 90 % in 3 der letzten 4
Lesungen, die ihn kannten, endet, wenn alle 4 unter 80 % liegen. `mem_high` ist dasselbe mit 90 % und 85 %. Die Schwellen sind in
4.6.0 fest.

### Power over Ethernet (4.6.0)

Bietet der Switch POWER-ETHERNET-MIB (RFC 3621, dokumentiert; welche Modelle sie implementieren, ist beste Vermutung), fragt eine Lesung auch
Leistung, Status, Verbrauch und Nutzungsschwelle jeder PoE-Gruppe ab und, nur wenn es eine Gruppe gibt, den Erkennungsstatus und die Klasse jedes PoE-Ports.

* **Zustand und Klasse, keine Watt.** Die Standard-MIB hat keinen Wert für die Leistung eines einzelnen Ports, deshalb zeigt DENIS den
  Zustand eines PoE-Ports (deaktiviert, sucht, liefert Strom, Fehler, Test, anderer Fehler) und die Klasse und sagt das (dokumentiert).
* **`poe_fault`** (eine Markierung, nur Glocke): Ein Port meldet bei eingeschalteter Speisung einen Fehler, in 2
  Lesungen in Folge. **`poe_budget`** (eine Markierung, nur Glocke): Die Versorgung meldet einen Fehler, oder die
  Auslastung einer PoE-Gruppe (oft ein Mitglied eines Stacks) liegt bei oder über der eigenen Schwelle dieser Gruppe
  (90 % ihrer Leistung, wenn sie keine angibt) in 3 der letzten 4 Lesungen. Die gezeigten Watt sind die Summe der
  Gruppen; die Markierung wird je Gruppe beurteilt, sodass ein volles Mitglied nicht von den anderen verdeckt wird.
  Auch Gruppen, die sich ihre Leistung teilen, werden einzeln beurteilt (beste Vermutung).
* **Welcher Port ist es?** RFC 3621 sagt nicht, wie ein PoE-Port (Gruppe und Nummer) zu einer Schnittstelle gehört.
  DENIS ordnet einen nur zu, wenn genau der Name einer physischen Schnittstelle innerhalb dieses Moduls auf `/<port>`
  endet (von mehreren der der eingebauten Ports, `1/0/5` und nicht `1/1/5`) oder wenn der Switch eine Gruppe und so
  viele PoE-Ports wie physische Ports hat; sonst wird der PoE-Port unter seiner eigenen Nummer aufgeführt und nicht
  zugeordnet. Jede Antwort sagt, wie zugeordnet wurde (`name` oder `position`), und es ist **beste Vermutung** (nur
  gegen einen Ersatz verifiziert).
* Ein Switch ohne PoE antwortet „nicht angeboten“, keinen Fehler. `GET /api/switches/{id}/poe` antwortet `200` mit
  `"offered": false`.

### Ein Link, der sich ständig ändert (4.6.0)

Eine Lesung hält für einen Port eine **Link-Änderung** fest, wenn sein Link-Zustand von der Lesung davor abweicht oder wenn sich seine eigene
„last change“-Zeit bewegt hat, während der Switch nicht neu gestartet ist (beide Spalten sind IF-MIB, RFC 2863, dokumentiert). Verglichen werden die Rohzahlen
der Uhr des Switches, sodass ein Neustart oder ein übergelaufener Laufzeitzähler „kein Beleg“ ist, nie eine Änderung (verifiziert).
Ein Link, der zwischen zwei Lesungen dreimal gesprungen ist, ist **eine** festgehaltene Änderung, mehr kann eine Lesung nicht sehen.

* Die Karte des Ports zeigt die **Zahl der Link-Änderungen in den letzten 24 Stunden**.
* Bei einem von Ihnen überwachten Link öffnet die Bedingung **`flapping`** bei 3 festgehaltenen Änderungen in 60
  Minuten und schließt, wenn 60 Minuten ohne eine vergehen (Glocke und Kanäle). Ein Switch, der seltener als alle 10
  Minuten gelesen wird, wird stattdessen über seine letzten 6 Lesungen beurteilt, weil eine Lesung eine Änderung
  festhält. Vor 4.6.0 öffnete ein zwischen Lesungen springender Link nichts; ob die Zahl dem entspricht, was eine
  Person auf einem echten Switch Flattern nennen würde, ist beste Vermutung.

### Verlauf und seine Größe

Zwei Arten von Verlauf werden geführt.

* **Stichproben**, die Verkehrs- und Fehlerzahlen jeder Lesung und der Datensatz jeder Lesung: standardmäßig **8 Tage**, 1 bis
  30, stündlich nach ihrer eigenen Frist bereinigt (unabhängig von der Frist für Ereignisse und Warnungen). Die Frist ist
  `port_history_days`, unter *Datenaufbewahrung* in der Konsole oder über `PUT /api/retention` gesetzt.
* **Stundenwerte** (4.6.0), für einen langen Verlauf, der nicht eine Zeile je Port und Lesung kostet: `port_hourly` und
  `switch_hourly` halten eine Zeile je Port und Stunde (Verkehr, Fehler, wie viele Sekunden gut oder nicht bekannt waren, Link-Änderungen
  und die höchste Auslastung) und eine je Switch und Stunde (Prozessor, Speicher, PoE). Sie werden `port_rollup_days` Tage behalten (30 bis 400,
  standardmäßig 90; auf dieselbe Weise gesetzt, siehe [Betrieb](operations.md#aufbewahrung)) und höchstens 5.000.000
  Zeilen, die älteste Stunde zuerst.

Eine Stunde wird aufgerollt, sobald sie mindestens zwei Stunden alt ist (bei langem Leseintervall mehr), höchstens 48 Stunden je Switch
und Durchlauf, sodass ein langer Stillstand über mehrere Durchläufe aufholt. Eine Stunde, in der ein Port keine Lesung hat, schreibt für diesen
Port keine Zeile: Ein Diagramm zeigt dort ein Loch, nie ein geratenes „down“. **Rohe Stichproben werden nur für bereits aufgerollte Stunden entfernt**, sodass
ein fehlschlagendes oder zurückliegendes Aufrollen nichts verliert, was die Einstellungen behalten (verifiziert). Das Aufrollen verteilt eine Lesung, die
eine Stundengrenze überspannt, genau wie ein Diagramm, sodass ein Diagramm aus Stunden bis auf Rundung einem Diagramm aus Stichproben über denselben Bereich
gleicht (verifiziert).

Das Diagramm eines Ports und das Diagramm der Werte eines Switches bieten **24 Stunden, 7 Tage, 30 Tage, 90 Tage und ein Jahr**
(`?range=24h|7d|30d|90d|1y`), höchstens 300 Abschnitte. Die Antwort sagt, woher die Daten kamen (`source`: `samples`,
`hourly` oder `mixed`) und ab wann Daten existieren (`kept_from`); ein längerer Bereich als der behaltene wird ab `kept_from`
gezeichnet, nicht aufgefüllt.

**Größe** (beste Vermutung, nicht gemessen): Bei 50 Switches mit 48 Ports, alle 5 Minuten gelesen, sind 8 Tage Stichproben etwa 200 bis
400 MB mehr in der Datenbank. Die Stundenwerte eines 48-Port-Switches mit allen Ports aktiv sind 48 x 24 = 1.152 Zeilen je
Tag, etwa 104.000 in 90 Tagen (Rechnung). Ein aus der Liste entfernter Switch nimmt seine Zeilen mit; die Zeilen eines Ports, den der
Switch nicht mehr listet, gehen, wenn sein Verlauf abgelaufen ist. *Alle Daten löschen* löscht sie ebenfalls.

### Port-Zustandsbedingungen (4.6.0)

Ist der Zustand für einen Switch eingeschaltet, führt DENIS diese Arten von Bedingungen dafür. Jede Lesung des Switches wird als schlecht,
gut, keines von beiden, nicht bekannt oder nichts zu beurteilen beurteilt, und die Bedingung bewegt sich nach der Tabelle unten (sie ist aus dem
Code erzeugt). Eine fehlgeschlagene Lesung ist für jeden Port „nicht bekannt“: Ein offener Fehler bleibt und wird grau, ein sauberer Port öffnet nichts,
und der Switch selbst ist erst nach drei geplanten Fehlschlägen in Folge „von diesem Server aus nicht lesbar“. DENIS sagt nie,
dass ein Switch oder ein Gerät dahinter down ist, weil eine Lesung fehlschlug. Ein von jemandem ausgeschalteter Port ist
„nichts zu beurteilen“: Ein offener Fehler darauf wird ohne „wiederhergestellt“-Meldung zurückgezogen. Ebenso eine Markierung `errors` oder `busy` an
einem Port, dessen Link nicht mehr up ist (ein ausgestecktes Kabel): Ein Port ohne Link hat keinen Verkehr zu beurteilen, und die
Markierung „nicht bekannt“ zu lassen würde ihn und den ganzen Switch grau machen, solange der Port ausgesteckt bleibt. Nur gegen einen Ersatz-Switch
getestet.

<!-- port-conditions:begin -->

| Bedingung | Betrifft | Schlecht, wenn | Gut, wenn | Schlechte Lesungen in Folge zum Öffnen (B) | Gute Lesungen in Folge zum Schließen (G) | Kanäle |
|---|---|---|---|---|---|---|
| `unreadable` | einen Switch | eine geplante Lesung fehlschlug | eine Lesung gelang | 3 | 1 | Glocke und Kanäle |
| `link_down` | einen überwachten Link | der Link down, nicht vorhanden oder die untere Schicht down ist, während der Port eingeschaltet ist | der Link up ist | 2 | 2 | Glocke und Kanäle |
| `errors` | einen Port mit Verlauf | Fehler ein oder aus in mindestens 3 der letzten 4 guten Stichproben | kein Fehler in den letzten 4 guten Stichproben | 1 | 1 | nur Glocke |
| `busy` | einen Port mit Verlauf und bekannter Geschwindigkeit | Auslastung bei oder über 90 % in mindestens 3 der letzten 4 guten Stichproben | Auslastung unter 80 % in den letzten 4 guten Stichproben | 1 | 1 | nur Glocke |
| `flapping` | einen überwachten Link | 3 oder mehr festgehaltene Link-Änderungen in den letzten 60 Minuten (6 Lesungen, wenn sie länger dauern) | keine Link-Änderung in dieser Zeit | 1 | 1 | Glocke und Kanäle |
| `cpu_high` | einen Switch, der seine Prozessorlast anbietet | Prozessor bei oder über 90 % in mindestens 3 der letzten 4 Lesungen, die ihn kannten | unter 80 % in den letzten 4 Lesungen, die ihn kannten | 1 | 1 | nur Glocke |
| `mem_high` | einen Switch, der seine Speichernutzung anbietet | Speichernutzung bei oder über 90 % in mindestens 3 der letzten 4 Lesungen, die ihn kannten | unter 85 % in den letzten 4 Lesungen, die ihn kannten | 1 | 1 | nur Glocke |
| `poe_fault` | einen PoE-Port | der Port bei eingeschalteter Speisung einen Fehler meldet | der Port Strom liefert, sucht oder deaktiviert ist | 2 | 2 | nur Glocke |
| `poe_budget` | einen Switch, der seine PoE-Versorgung anbietet | die Versorgung fehlerhaft ist oder die Auslastung einer PoE-Gruppe bei oder über deren eigener Schwelle (sonst 90 % ihrer Leistung) in mindestens 3 der letzten 4 Lesungen liegt | darunter in den letzten 4 Lesungen | 1 | 1 | nur Glocke |

| Von | Schlecht | Gut | Keines | Nicht bekannt | Nichts zu beurteilen |
|---|---|---|---|---|---|
| sauber | `pending` n=1; bei n = B: `open`, **geöffnet** | sauber | sauber | sauber | sauber |
| `pending` | `pending` n+1; bei n = B: `open`, **geöffnet** | sauber | `pending` | sauber | sauber |
| `open` | `open` | `recovering` n=1; bei n = G: sauber, **wiederhergestellt** | `open` | `unknown` | sauber, **zurückgezogen** |
| `recovering` | `open` (kein neues Ereignis) | `recovering` n+1; bei n = G: sauber, **wiederhergestellt** | `recovering` | `unknown` | sauber, **zurückgezogen** |
| `unknown` | `open` (kein neues Ereignis) | `recovering` n=1; bei n = G: sauber, **wiederhergestellt** | `unknown` | `unknown` | sauber, **zurückgezogen** |

<!-- port-conditions:end -->

### Portzustand: wie ein Switch gelesen wird und was gemeldet wird (4.6.0)

Nur gegen einen Ersatz-Switch getestet; noch kein echter Switch wurde damit gelesen.

**Ein Weg für jede Lesung.** Der Zeitplan und **Jetzt lesen** lesen einen Switch auf dieselbe Weise, nacheinander (eine
Sperre je Switch, auf die auch das erneute Lesen vor einer Port-Aktion wartet). Bei eingeschaltetem Zustand werden die Verkehrs- und Fehlerzähler
innerhalb derselben Lesung gelesen, direkt nach der Port-Liste, mit eigenem Zeitlimit von 5 Sekunden; läuft das
ab, sind die Zähler für diese Lesung „übersprungen“, und der Rest des Switches wird wie immer gelesen. Zähler werden nur gelesen,
wenn die letzte Messung eines Ports etwa 4 Minuten alt ist (3 Minuten 30 Sekunden: ein Takt der Schleife als Spielraum, weil die
Messung kurz nach Beginn der Lesung erfolgt), sodass ein **Jetzt lesen** unmittelbar nach einer geplanten Lesung (oder ein Abfrageintervall von 60 Sekunden) keine zweite Messung hinzufügt: Die nächste Lesung misst die ganze Spanne. Eine ganze Lesung darf höchstens
das Intervall und nie mehr als 2 Minuten dauern; ein Switch, der mittendrin aufhört zu antworten, wird dort abgeschnitten, die nicht erreichten
Tabellen werden als unvollständig markiert (die Lesung ist „gelesen mit abgeschnittener Tabelle“), und der nächste Switch wird
pünktlich gelesen. Nur ein Abschneiden der Portnamen selbst lässt einen überwachten Link „nicht bekannt“; eine abgeschnittene Alias-, Geschwindigkeits- oder Statustabelle
nicht. DENIS liest nur
(`GET`, `GETNEXT`, `GETBULK`) mit der Lese-Community oder dem Lesebenutzer; die Schreib-Zugangsdaten werden dafür nie verwendet.

**Jeder Versuch wird festgehalten.** Jede Lesung schreibt eine Zeile mit ihrem Ergebnis: gelesen, keine Antwort von diesem Server, abgelehnt
oder ein anderer Fehler, nicht erlaubt durch die Ausgangsrichtlinie des Mandanten (höchstens eine solche Zeile je Intervall) oder gelesen mit
abgeschnittener Tabelle; und was mit den Zählern geschah (gelesen, teilweise, übersprungen, vom Switch nicht angeboten, noch nicht fällig, aus).
Zustand und die Port-Karte des Switches lesen diese Zeilen. Sie werden für jeden Switch geschrieben, ob der Zustand ein oder aus ist.

**Wenn Lesungen fehlschlagen.** Ein Switch, bei dem drei Lesungen in Folge fehlschlugen, wird jedes zweite Intervall gelesen, bis eine Lesung
gelingt (ein erfolgreiches **Jetzt lesen** setzt ihn sofort auf den normalen Zeitplan zurück). „Kann nicht gelesen werden“ öffnet nach drei
**geplanten** Fehlschlägen in Folge; ein fehlgeschlagenes **Jetzt lesen** öffnet es nie (jemand probiert von Hand ein falsches Passwort), ein
erfolgreiches schließt es. Die Meldung sagt, was dieser Server gesehen hat: „DENIS could not read switch … from this server“. Sie
sagt nie, dass der Switch oder ein Gerät dahinter down oder offline ist.

**Der Zustand eines Switches** (Zustand, Netzwerk -> Ausstattung, die Karte, die Seite eines Geräts) wird aus seinem
neuesten Versuch beurteilt. Ein Switch, dessen neuester Versuch durch die Ausgangsrichtlinie des Mandanten nicht
erlaubt war, ist *Nicht bekannt* (Grund `not_allowed`: Nichts wurde gefragt), nie *In Ordnung*; seine offenen Zustände
(ein Link, der ausgefallen war) sind *nicht bekannt*, bis er wieder gelesen wird, und kein Hinweis sagt, dass sie
beendet sind. Nach einem fehlgeschlagenen Versuch, der ihn noch nicht „nicht lesbar“ gemacht hat (weniger als drei in
Folge), behält der Switch seinen letzten Zustand von der letzten Lesung, die ihn las, und dieser Zustand wird von
selbst veraltet, wenn drei Intervalle und zwei Minuten lang keine Lesung gelingt. Eine Bedingungsart, die diese
Version nicht kennt (von einer neueren Version geschrieben), ist *Nicht bekannt*, nie weggelassen. Die Warnung „nicht
erlaubt“ von Zustand bleibt, solange die abgelehnten Zeilen kommen (auch wenn der Switch nach Fehlschlägen jedes
zweite Intervall versucht wird), und ein nicht erlaubter Switch wird nicht als „N Mal nicht lesbar“ aufgeführt.

**Wenn die Uhr des Servers zurückgestellt wird.** DENIS stempelt jede Lesung mit der Uhr dieses Servers. Lief diese
vor und wird dann korrigiert (NTP repariert eine falsche Hardware-Uhr, eine aus einem Snapshot wiederhergestellte virtuelle Maschine), liegen die gespeicherten
Stempel in der Zukunft. Ein Stempel mehr als zwei Intervalle und mindestens 10 Minuten vor der Uhr gilt als solcher
Schritt: Geplante Lesungen und **Jetzt lesen** laufen weiter, als gäbe es die letzte Lesung nicht, der Snapshot des Switches wird
neu gespeichert, die Zähler sind fällig, neue Zeilen werden mit der korrigierten Zeit gestempelt, und ein aus einem solchen Stempel beurteilter Zustand
liest sich *Nicht bekannt* (veraltet), bis eine neue Lesung eintrifft. Warum: Sonst würde nichts gelesen, und ein gestoppter Job würde
trotzdem *In Ordnung* zeigen, so lange die Uhr vorgegangen war. Eine kleine Korrektur (ein paar Sekunden) ist kein Schritt. Die
zukünftigen Zeilen bleiben im Verlauf, bis die echte Zeit sie überholt, sodass ein Diagramm dort in einer kurzen Lücke enden kann.

**`--passive-only` und das OT-Profil.** Ein von Ihnen hinzugefügter Switch wird gelesen, gleich was diese sagen, Zähler eingeschlossen: Es ist eine
von Ihnen eingegebene Adresse, nur mit den Lese-Zugangsdaten gelesen, keine Sondierung des Netzwerks. Muss eine Installation
gar nichts senden, fügen Sie ihr keine Switches hinzu. Die Sondierungs-Ausnahmen je Netzwerk (kein Portscan, kein Ping) gelten auch nicht für
SNMP zu einem konfigurierten Switch. Die Ausgangsrichtlinie eines Mandanten schon: Eine Adresse außerhalb davon wird nicht gelesen.

**Hochverfügbarkeit.** Nur der aktive Knoten liest Switches; ein Knoten, der seine Lease verliert, während ein Switch antwortet, schreibt
nichts aus dieser Lesung.

**Was gemeldet wird.** Die Bedingungen oben werden zu Meldungen in der Glocke, Kategorie **Infrastruktur**, und gehen über den
üblichen Weg an die Kanäle (das Minimum jedes Kanals, Wartungsmodus, die Obergrenze; ein PagerDuty-Vorfall wird gelöst,
wenn die Bedingung endet):

| Meldung | Wer sie sieht | Kanäle |
|---|---|---|
| Switch {switch} cannot be read from this server, und „can be read again“ | jeder, der den Standort des Switches lesen darf | ja (`warn`) |
| Link {port} of {switch} is down, und „is up again“ | jeder, der den Standort des Switches lesen darf | ja (`high`) |
| Switch {switch} restarted (die Laufzeit ging zurück und die meisten Zähler begannen neu) | jeder, der den Standort des Switches lesen darf | ja (`warn`) |
| Port {port} of {switch} has errors / is busy, und ihr Ende | Bearbeiter und Administratoren | nur Glocke |

Eine Bedingung, bei der nichts mehr zu beurteilen ist (Zustand ausgeschaltet, der Switch pausiert oder entfernt, der Link nicht mehr
überwacht, der Port ausgeschaltet), schließt ihre Meldung ohne eigene Nachricht. Jede Bedingung behält eine Meldung, solange
sie dauert, wie auch immer der Port umbenannt wird (der Schlüssel ist die Switch-ID und die Portnummer). Stoppt DENIS zwischen
dem Festhalten einer Änderung und dem Auslösen ihrer Meldung, wird die Meldung beim nächsten Durchlauf der Switch-Schleife ausgelöst (innerhalb von 30
Sekunden); eine zweimal ausgelöste Meldung ist eine Zeile in der Glocke.

**Nie eine Aktion.** Dies sind Meldungen, keine Warnungen und keine Vorfälle: Keine Erkennungsregel, keine Regelreaktion, kein Sperrvorschlag und kein Autopilot-Vorschlag startet aus ihnen, und nie wird ihretwegen etwas auf einem Switch geändert.

**Das Änderungsprotokoll** (*Änderungen* am Switch, `GET /api/topology/changes`) hält auch fest, wenn der Link eines Ports zwischen zwei geplanten Lesungen
auf- oder abgeht (`port_link`), einen Neustart des Switches (`switch_restart`), einen Neustart nur seines SNMP-Agenten
(`snmp_restart`, ohne Meldung) und den 497-Tage-Überlauf seiner Laufzeit (`uptime_wrap`).

**Verlauf.** Stichproben und Lese-Zeilen werden standardmäßig 8 Tage behalten (1 bis 30 Tage, `port_history_days` von
`PUT /api/retention` oder auf der Seite *Datenaufbewahrung* der Konsole) und stündlich bereinigt; die Zeilen eines
Ports, den der Switch nicht mehr listet, gehen, wenn sein Verlauf weg ist ([Verlauf und seine Größe](#verlauf-und-seine-größe)).

## Was verifiziert ist und was nicht

Der SNMP-Client (BER-Kodierung und -Dekodierung, GET-, GETBULK- und GETNEXT-Walks) wird gegen Bytefolgen getestet, die aus den
Spezifikationen hergeleitet sind, gegen feindliche und beschädigte Antworten (er gerät nie in Panik; jede Länge ist begrenzt) und gegen
zwei unabhängige Ersatz-Switches (einer in Rust für die Tests geschrieben, einer in JavaScript für den Browsertest).
Er wurde gegen **zwei echte Switches ausprobiert: einen Cisco Catalyst WS-C2960X-48TS-L** (IOS 15.2(7)E4, SNMPv2c und SNMPv3 mit SHA-1 und AES-128; Lesen, Port-Steuerung, Verschiebung in das Quarantäne-VLAN, LLDP-Zuordnung; siehe [SNMP-Portsteuerung](nac/snmp.md#schnelleinrichtung-cisco-catalyst-2960-x)) **und einen D-Link DGS-1100-08V2** (2026-10-01). Der D-Link beantwortet IF-MIB (Namen nur
in `ifDescr`, „port1“ bis „port8“; `ifType`, `ifAdminStatus`, `ifOperStatus`), aber **keine Weiterleitungstabelle, keine Bridge-Port-Abbildung und kein LLDP**, sodass DENIS seine Ports auflistet und kein Gerät darauf zuordnen kann. Er beantwortet größere GETBULK-Anfragen mit
`tooBig` (DENIS fragt nun je Antwort weniger Zeilen an) und ein GET für mehrere Variablen, von denen ihm eine fehlt, nur mit dieser
einen (DENIS ordnet Antworten nun nach OID zu und fragt den Rest erneut). Hersteller unterscheiden sich (VLAN-spezifische Communities bei
manchen Cisco-Modellen, lokale Portnummerierung von LLDP, Abbildungen von Bridge-Ports auf Schnittstellen), lesen Sie die Karte also anfangs kritisch und
melden Sie bitte einen Switch, der etwas Falsches zeigt.

Port-Steuerung am D-Link (ein leerer Port, von Hand, mit dem eigenen Konnektor-Code von DENIS): Ein SET von `ifAdminStatus` mit
der Schreib-Community wurde angenommen und als aus zurückgelesen; der Port kam mit einem SET zurück auf ein wieder an; ein SET mit der
**Lese**-Community bekam **keine Antwort** (Stille, kein Fehlerstatus) und änderte nichts; ein von außerhalb von
DENIS eingeschalteter Port (`snmpset`) wurde von der nächsten Abfrage als Drift bemerkt. Ein Plan über die Konsole wird an jedem Port dieses
Switches abgelehnt („keine Weiterleitungstabelle“), wie es sein soll. Die Ablehnung des Uplinks wurde am Catalyst 2960-X gesehen, der eine Weiterleitungstabelle hat (seit 4.2 ist ein Uplink stattdessen eine von Hand abzuhakende Warnung; das wurde noch nicht auf dem Switch ausprobiert). **Noch nicht verifiziert:** ob eine Sperre
einen Neustart des Switches übersteht (mit und ohne gespeicherte Konfiguration) und die Ablehnung der Selbstaussperrung auf echter Hardware;
diese sind nur gegen die Ersatz-Switches getestet.

Der 4.1-Reaktionsdialog für Switches (Ablauf, eine Aktion je Port, durch den Abgleichjob zurückgelesene Drift) und die **Quarantäne
per VLAN** wurden auf dem **Catalyst 2960-X** (`vmVlan`, die VLAN-Prüfungen, Verlängern, Aufheben, die Ablehnung des Uplinks) mit SNMPv2c
und SNMPv3 getestet und sonst gegen den Ersatz-Switch. An keinem echten Switch ausprobiert: ein Q-BRIDGE-Schreibvorgang `dot1qPvid` allein, der
einen Port auf einem Switch, der kein Cisco ist, verschiebt, und was der Bounce bei einem echten Gerät bewirkt. Deshalb ist die Quarantäne per VLAN auf
einem Switch, der kein Cisco ist, als experimentell gekennzeichnet.

**Port-Zustand (4.6.0)** wurde nur gegen den Ersatz-Switch getestet: die Zähler, die Stichproben, die Regel „noch nicht fällig“,
ein überwachter Link, der ausfällt und zurückkommt, ein Switch, der aufhört zu antworten, ein Neustart und die Prüfungen zur Hochverfügbarkeit. Noch
kein echter Switch wurde damit gelesen, sodass nicht bekannt ist, welche Zähler ein bestimmtes Modell anbietet, wie oft es sie aktualisiert und wie es
einen Neustart meldet.

Die Ergänzungen von 4.6.0 (Prozessor, Speicher, PoE, Link-Änderungen und das stündliche Aufrollen) wurden auf dieselbe Weise getestet, nur gegen den
Ersatz-Switch: ein Switch, der nichts davon anbietet (alle „nicht angeboten“, die Lesung gelingt trotzdem), ein Switch, der in der zusätzlichen Phase aufhört
zu antworten (die Lesung und ihre Stichproben werden trotzdem geschrieben), drei Link-Sprünge zwischen Lesungen,
die ein `flapping` öffnen, ein 64-GiB-Speicherwert ohne Überlauf, das Aufrollen gleich den Stichproben, und ein fehlschlagendes Aufrollen,
das nichts verliert. **Nicht verifiziert:** welches echte Modell welches Prozessor-, Speicher- oder PoE-Objekt mit welchen Zahlen anbietet
(Cisco, Hewlett Packard Enterprise, D-Link, TP-Link und andere unterscheiden sich); ob `cpmCPUTotal5minRev` und der Speicherpool
den ganzen Switch auf IOS XE und in einem Stack beschreiben; die Zuordnung von PoE-Port zu Schnittstelle auf irgendeinem echten Switch; und wie viel
zusätzliche Last die zusätzlichen Lesungen auf einen kleinen Switch legen.

Was die vier Zustände eines überwachten Switches, einer Prüfung oder Konfiguration bedeuten, steht unter [Betrieb](operations.md#was-die-vier-zustände-bedeuten).

## SNMPv3

Ein Switch kann mit **SNMPv3** statt SNMPv2c gelesen und seine Ports gesteuert werden. Wählen Sie die **SNMP-Version** im
Switch-Formular. Ein auf SNMPv3 gesetzter Switch wird **nie** mit SNMPv2c abgefragt: Es gibt keinen Rückfall, und eine Antwort mit schwächerer
Sicherheitsstufe als die Anfrage wird verworfen.

**Was unterstützt wird** (das User-based Security Model, RFC 3414):

| | Unterstützt |
|---|---|
| Sicherheitsstufen | `authPriv` (signiert und verschlüsselt, **empfohlen**), `authNoPriv` (nur signiert), `noAuthNoPriv` (nichts, nur für ein isoliertes Labor) |
| Authentifizierung | HMAC-SHA-1 (RFC 3414) und HMAC-SHA-2: SHA-224, **SHA-256**, SHA-384, **SHA-512** (RFC 7860) |
| Datenschutz | **AES-128** (RFC 3826); AES-192 und AES-256 werden angeboten, sind aber **experimentell** (Hersteller leiten diese Schlüssel unterschiedlich ab, DENIS nutzt die Methode von net-snmp) |
| Nicht unterstützt | **DES**-Verschlüsselung und **MD5**-Authentifizierung (beide ausgemustert), Traps und Informs (DENIS fragt nur ab) |
| Anfragen | GET, GETNEXT, GETBULK und das eine SET der Port-Steuerung, mit begrenzten Wiederholungen, Timeouts und Nachrichtengrößen |

**Empfohlen:** `authPriv`, SHA-256 oder SHA-512, AES-128, Passwörter von 8 bis 128 Zeichen (nehmen Sie lange). Nutzen Sie die
stärksten Protokolle, die der Switch bietet: Der **Catalyst 2960-X mit IOS 15.2 bietet nur SHA-1 und AES-128**, wählen Sie dafür
also SHA-1 und AES-128; das ist immer noch weit besser als SNMPv2c.

**Zwei Benutzer, wie bei den zwei Communities.** Der **Lesebenutzer** wird für jede Abfrage verwendet und braucht nur Lesezugriff. Der
**Schreibbenutzer** wird nur verwendet, um einen Port aus- und einzuschalten und um ihn in das Quarantäne-VLAN und zurück zu verschieben (siehe [Einen Port deaktivieren](#einen-port-deaktivieren));
geben Sie ihm Schreibzugriff nur auf `ifAdminStatus` (auf einem Cisco-Switch für das Quarantäne-VLAN auch `vmVlan`, siehe unten), und
halten Sie ihn als eigenen Benutzer, sodass das Abfragen nie Schreibrechte trägt.
Lassen Sie den Namen des Schreibbenutzers leer, bleibt DENIS auf diesem Switch schreibgeschützt. Die Port-Steuerung über SNMPv3 ist auf dem
Catalyst 2960-X (SHA-1, AES-128) validiert und braucht seit 4.2 wie SNMPv2c kein *Experimentelle Aktionen erlauben (Laborbetrieb)*; andere
Switch-Modelle bleiben ungetestet. Für die Passwörter gelten dieselben Regeln wie für die
Communities: Sie werden mit dem geheimen Schlüssel der Installation verschlüsselt gespeichert, nie von der API zurückgegeben oder wieder
angezeigt, nie protokolliert oder auditiert, aus Backups ausgelassen (die Wiederherstellung fragt erneut nach ihnen), und ein leeres Passwort beim Speichern
behält das gespeicherte **nur, solange die Adresse des Switches und der Benutzername gleich bleiben**. Nach einem Wechsel von Adresse oder
Benutzer geben Sie die Passwörter erneut ein.

**So funktioniert es.** DENIS fragt den Switch zuerst nach seiner **Engine-ID** (eine nicht authentifizierte Anfrage, die jeder SNMPv3-Agent
beantwortet), macht aus jedem Passwort einen Schlüssel für diese Engine (RFC 3414 Anhang A.2: Das Passwort wird über 1 MiB gehasht, das
Ergebnis im Speicher behalten, damit eine Abfrage es nicht wiederholt), und signiert und verschlüsselt dann jede Anfrage. Der Switch prüft
die Nachricht gegen seine eigene Uhr: Eine Nachricht mit mehr als 150 Sekunden Abweichung oder von vor einem Neustart wird mit einem
`notInTimeWindows`-Bericht abgelehnt, der signiert ist, sodass DENIS daraus die Boot-Anzahl und Zeit des Switches übernimmt und erneut fragt
(höchstens zweimal). Ein falsches Passwort, ein unbekannter Benutzer oder eine dem Benutzer nicht erlaubte Stufe erscheint als klarer Satz in der
Zeile des Switches („The switch rejected the authentication. The authentication protocol is the most likely cause ...“; ein einfaches
„SHA“ auf einem Switch bedeutet SHA-1, nicht SHA-256, prüfen Sie also zuerst das Protokoll und dann das Passwort). Ein Switch,
der gar nicht antwortet, sagt „no answer from the device“. Ein falsches **Datenschutz**-Passwort ist oft Stille, weil
viele Agenten einfach verwerfen, was sie nicht entschlüsseln können.

**Die Engine-ID ist fest verankert (4.1.2).** Da die erste Anfrage nicht authentifiziert ist, könnte jemand auf dem Weg sie für
einen anderen Switch beantworten. Deshalb verankert die erste Abfrage mit authentifizierter Antwort die Engine-ID des Switches, und die Port-Steuerung wird
nur an diese Engine gesendet (ein vor 4.1.2 hinzugefügter Switch wird bei seiner nächsten Abfrage verankert). Antwortet der Switch später mit
einer anderen Engine-ID (er wurde ersetzt oder seine SNMP-Konfiguration zurückgesetzt, oder jemand antwortet an seiner Stelle), gehen die Abfragen weiter, die
Zeile des Switches auf *Netzwerk → Ausstattung* wird als *Engine-ID geändert* markiert und seine Details zeigen beide IDs, und das Deaktivieren oder Aktivieren eines Ports wird abgelehnt, bis ein
Administrator **Neue Engine-ID bestätigen** drückt. Das Ändern der Adresse des Switches löst die Verankerung. Geben Sie jedem Switch ein
eigenes Passwort für den Schreibbenutzer: Ein für einen Switch lokalisierter Schlüssel funktioniert dann nie auf einem anderen.

**Cisco-Lesung je VLAN.** Mit SNMPv2c liefert ein Cisco-IOS-Switch die Weiterleitungstabelle jedes VLANs über
`community@vlan`. Mit SNMPv3 liest DENIS stattdessen den SNMP-**Kontext** `vlan-<n>` mit demselben Benutzer und denselben Schlüsseln. Die
Gruppe auf dem Switch muss diese Kontexte verwenden dürfen (siehe die Cisco-Schritte unten).

### SNMPv3 auf einem Cisco-IOS-Switch einrichten (Catalyst 2960-X)

Beispiel für einen DENIS-Server unter `192.0.2.10`. Ersetzen Sie die Gruppen-, Benutzer- und Passwortnamen. Richten Sie zuerst den Lesebenutzer ein und
drücken Sie **Jetzt lesen**, bevor Sie den Schreibbenutzer hinzufügen.

```
ip access-list standard DENIS-SNMP
 permit 192.0.2.10
!
snmp-server view DENIS-READ iso included
! write view: ifAdminStatus (switch a port off and on) and vmVlan (move a port to the quarantine VLAN)
snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
!
! read group: read-only, authentication and encryption required, also for the per-VLAN contexts
snmp-server group DENIS-RO v3 priv read DENIS-READ access DENIS-SNMP
snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ access DENIS-SNMP
! write group: may write only what the write view contains
snmp-server group DENIS-RW v3 priv read DENIS-READ write DENIS-WRITE access DENIS-SNMP
!
snmp-server user denis-ro DENIS-RO v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
snmp-server user denis-rw DENIS-RW v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
```

Dann in DENIS: *Netzwerk* → *Ausstattung* → den Switch hinzufügen oder bearbeiten → **SNMP-Version: SNMPv3** → Benutzer `denis-ro`,
Stufe `authPriv`, Authentifizierung **SHA-1**, Datenschutz **AES-128** und die zwei Passwörter. Für die Port-Steuerung öffnen Sie *DENIS
erlauben, Ports auf diesem Switch zu deaktivieren* und geben `denis-rw` und seine Passwörter ein.

**Die Schreib-View braucht beide Zeilen.** `1.3.6.1.2.1.2.2.1.7` (`ifAdminStatus`) ist, was *Port deaktivieren* schreibt;
`1.3.6.1.4.1.9.9.68.1.2.2.1.2` (`vmVlan`, CISCO-VLAN-MEMBERSHIP-MIB `vmMembershipEntry.2`) ist, was *Port in das
Quarantäne-VLAN verschieben* schreibt. Mit einer Schreib-View, die nur `ifAdminStatus` enthält, kann DENIS Ports ausschalten, und jede Quarantäne-Verschiebung
schlägt am Switch fehl. Lassen Sie die zweite Zeile nur weg, wenn Sie das Quarantäne-VLAN nie nutzen. `show snmp view | include
DENIS` zeigt, was jede View enthält. Die zweite Kontextzeile der Lesegruppe (`context vlan- match prefix`) ist es, die
den Lesebenutzer die Weiterleitungstabelle jedes VLANs lesen lässt; ohne sie wird nur VLAN 1 gelesen.

Hinweise: Die Benutzerzeilen erscheinen nicht in `show running-config` (die Schlüssel werden an die SNMP-Engine-ID des Switches gebunden
gespeichert, sodass das Ändern von `snmp-server engineID` sie ungültig macht: Legen Sie die Benutzer neu an). `show snmp user` listet sie auf.
Die Kontextzeilen je VLAN sind der Teil, den Sie auf Ihrer IOS-Version prüfen sollten; bleibt die Weiterleitungstabelle anderer VLANs als 1
leer, sehen Sie das zuerst an. DENIS speichert nie die Konfiguration des Switches. Dies wurde auf einem
Catalyst WS-C2960X-48TS-L mit IOS 15.2(7)E4 eingerichtet und gelesen; die vollständige Schnelleinrichtung mit der Schreib-View für das Quarantäne-VLAN steht in
[SNMP-Portsteuerung](nac/snmp.md#schnelleinrichtung-cisco-catalyst-2960-x).

### SNMPv3 auf einem anderen Switch einrichten

Die Namen unterscheiden sich, die Teile sind dieselben:

1. Legen Sie einen **schreibgeschützten SNMPv3-Benutzer** mit Sicherheitsstufe **authPriv**, Authentifizierung SHA-256 oder SHA-512 (SHA-1,
   wenn es nichts anderes gibt), Datenschutz AES-128 und Passwörtern von mindestens 8 Zeichen an.
2. Geben Sie ihm eine Lese-View mit mindestens den Bäumen System, Schnittstellen (IF-MIB), LLDP, BRIDGE-MIB und Q-BRIDGE-MIB (oder dem ganzen
   `iso`-Baum).
3. Erlauben Sie nur der Adresse des DENIS-Servers, ihn zu nutzen (eine Zugriffsliste oder Management-ACL, wo der Switch eine hat).
4. Für die Port-Steuerung legen Sie einen **zweiten Benutzer** an, einer Gruppe mit **Schreib**-Zugriff nur auf `ifAdminStatus`
   (`1.3.6.1.2.1.2.2.1.7`) zugeordnet. Die Verschiebung in das Quarantäne-VLAN auf einem Switch, der kein Cisco ist, schreibt `dot1qPvid`
   (`1.3.6.1.2.1.17.7.1.4.5.1.1`), das dann ebenfalls in die Schreib-View gehört.
5. Tragen Sie beide wie oben in DENIS ein, drücken Sie **Jetzt lesen** und prüfen Sie, dass Ports und MAC-Adressen erscheinen.

Bietet der Switch nur DES oder MD5, kann DENIS mit ihm kein SNMPv3 nutzen: Verwenden Sie SNMPv2c in einem Management-Netzwerk.

**Verifikation.** SNMPv3 wurde gegen RFC-Testvektoren, gegen eine zweite, unabhängige SNMP-Implementierung
(net-snmp, mit SHA-1 und AES-128) und gegen Ersatz-Switches geprüft (jede Stufe und jedes Protokoll, falsche Passwörter, eine verstellte
Uhr, eine wiederholte Nachricht, ein Herabstufungsversuch) und dann auf einem echten **Catalyst 2960-X** (IOS 15.2(7)E4, SHA-1 und
AES-128, `authPriv`). Es wurde an keinem anderen Fabrikat ausprobiert, behandeln Sie also die ersten Lesungen eines anderen Switches als Test.

**Noch nicht unterstützt (nur SNMPv2c):** Für SNMPv2c-Switches ändert sich nichts davon; sie funktionieren genau wie zuvor.

## Einzelheiten aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen standen. Die Konsole zeigt eine kurze Fassung hinter der kleinen Schaltfläche (i) nach der erklärten Beschriftung; „Mehr in der Dokumentation“ darin führt hierher.

* Gebogene Linien zeigen, hinter welchem Gateway ein Gerät sitzt, nicht wer mit wem spricht: Ein einzelner Collector kann gewöhnlichen Geräte-zu-Geräte-Verkehr nicht sehen. Gestrichelte Pfeile sind echte Gespräche, die DENIS für industrielle (OT-)Protokolle dekodiert hat, auf Standorten mit bis zu 60 Geräten gezeigt. Gepunktete Bögen gruppieren Geräte eines Typs. Die Farbe ist das Risikoniveau; verblasste Knoten wurden kürzlich nicht gesehen; ein roter Punkt markiert unbestätigte Warnungen. Zum Verschieben ziehen; Strg oder ⌘ + Scrollen (oder Zwei-Finger-Geste) zum Zoomen.

<!-- source-sha256: 8c006c7d64aa7aba823d8c7aa94312b2b7b938ed9bcf0789c9094b3836f5e328 -->
