# Durchsetzung

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/enforcement.md).*

<!-- enforcement-experimental -->
**Der größte Teil der Durchsetzung ist experimentell.** Die Port-Steuerung auf einem Cisco Catalyst 2960-X (einen Port deaktivieren, ihn in ein
Quarantäne-VLAN verschieben; dieselben zwei Aktionen wurden auch auf einem Catalyst C9300 und einem C9200CX in der Cisco-DevNet-Sandbox verifiziert) und einige Aktionen von vier Konnektoren sind auf echten Geräten validiert: UniFi auf einem Cloud Gateway Ultra
(Gerät über eine Firewall-Richtlinie blockieren, einen Datenfluss sperren), FortiGate auf einem 40F (Gerät blockieren, Datenfluss sperren, Quarantäne, Sitzungen beenden), Palo Alto auf einem
PA-220 (Gerät blockieren und Quarantäne über die dynamische Adressgruppe, Datenfluss sperren, Sitzungen beenden) und MikroTik auf einem E50UG (Datenfluss sperren, Quarantäne
nach Adresse), jeweils mit ihrer Aufhebung (siehe die Tabelle unten). Jede andere Aktion wurde nur gegen eine lokale
Simulation der dokumentierten Schnittstelle des Herstellers getestet. Eine Aktion kann ein Gerät von Ihrem Netzwerk trennen, und ein Fehler in Ihrer eigenen Quarantäne-Einrichtung kann
mehr abschneiden, als Sie wollten. Probieren Sie jeden Konnektor zuerst an einem Gerät aus, dessen Verlust Sie verschmerzen können, und heben Sie die Aktion auf, um den Rückweg zu prüfen.
<!-- /enforcement-experimental -->

Die Durchsetzung ist der Teil von DENIS, der an Ihrem Netzwerk etwas ändert: Sie blockiert ein Gerät, setzt es in Quarantäne, schaltet einen
Switch-Port aus oder beendet seine Sitzungen. Alles andere in DENIS schaut nur zu. Die Durchsetzung ist **standardmäßig ausgeschaltet**, sie arbeitet nur
über Netzwerkgeräte, die Sie bewusst angebunden haben, und jede Aktion ist die Entscheidung eines angemeldeten Administrators, die ihm
vorher vollständig angezeigt und hinterher protokolliert wird.

Diese Seite erklärt, wie die Durchsetzung funktioniert, was jede Aktion tut und was nicht, was Sie auf Ihrer Seite vorbereiten müssen und
was heute verfügbar ist. Die Einrichtung jedes Gerätetyps steht auf einer eigenen Seite, am Ende aufgeführt.

*Gegen den Code geprüft am 2026-10-13, nachdem das letzte Herstellerpaket zusammengeführt wurde.*

## Was heute verfügbar ist

* **Switch-Ports über SNMP.** Das Deaktivieren eines Ports und das Verschieben eines Ports in ein Quarantäne-VLAN sind auf einem Cisco Catalyst
  2960-X (IOS 15.2(7)E4, SNMPv2c und SNMPv3) validiert. Auf einem D-Link DGS-1100 funktioniert nur das Aus- und Einschalten eines Ports; dieses Modell kann nicht
  sagen, welches Gerät an welchem Port hängt. Siehe [SNMP-Portsteuerung](nac/snmp.md) und [Switches](switches.md#einen-port-deaktivieren).
  Seit 4.3 lässt sich jeder andere verwaltete Switch mit Standard-SNMP lesen, und seine Aktionen Port ausschalten und Quarantäne-VLAN
  gibt es als **experimentell**: standardmäßig ausgeschaltet, sie brauchen zuerst einen Schreibtest und wurden nur gegen simulierte Switches getestet
  ([Einzelheiten](switches.md#jeder-verwaltete-switch-mit-standard-snmp-experimentell-43)).
* **Blockieren, Quarantäne und Beenden von Sitzungen über die Konnektoren** (Firewalls, UniFi, Meraki, AWS, Azure, NSX-T,
  Hyper-V, Proxmox, RADIUS Disconnect), über den allgemeinen Weg unten.
  Einige Aktionen von UniFi, FortiGate, Palo Alto und MikroTik sind auf echten Geräten validiert (die Tabelle unten sagt welche);
  die anderen Konnektoren sind experimentell.
* **Der allgemeine Weg** mit Plänen, Laufzeiten, Ablauf, Berechtigungen je Aktion, einem Journal und einer API
  (`/api/nac/actions/...`) ist auf dem Server gebaut, und **alle 22 Konnektorarten liegen jetzt darauf** (Datenflusssperren, Quarantäne,
  Sitzungen beenden und, wo das Gerät sie hat, Port-Aktionen; auf dem Cisco-Switch für SNMP validiert, je Aktion validiert auf einem UniFi,
  einem FortiGate, einem Palo Alto und einem MikroTik, für den Rest experimentell). In der
  Konsole erreichen Sie ihn über die Schaltfläche **Reagieren …** eines Geräts, eines Vorfalls, eines Switch-Ports oder einer Verbindung, die den Dialog Reagieren öffnet
  (siehe [Reagieren](#reagieren) und [Der Plandialog](#der-plandialog)), und über die API.

## Auf echten Geräten getestet

| Gerät | Getestet | Status |
|---|---|---|
| Cisco Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c und SNMPv3 | Lesen, Port deaktivieren, Quarantäne-VLAN, Aufheben, Verlängern, Ablehnung von Uplinks (seit 4.2 eine von Hand abzuhakende Warnung, noch nicht auf dem Switch ausprobiert), LLDP-Zuordnung | **Validiert** ([Einrichtung](nac/snmp.md#schnelleinrichtung-cisco-catalyst-2960-x)) |
| D-Link DGS-1100-08V2 (Firmware 1.00.015), SNMPv2c | Lesen, Port aus und ein; keine Weiterleitungstabelle, kein LLDP, kein VLAN über SNMP (eine Grenze des Modells, Geräte werden von Hand zugeordnet) | **Teilweise getestet**: Port aus und ein funktioniert; die Zuordnung von Hand ist experimentell ([Einrichtung](nac/snmp.md#schnelleinrichtung-d-link-dgs-1100)) |
| Fortinet FortiGate 40F (FortiOS 7.2.3) | Gerät blockieren (Adressgruppe, in 3 s von Hand aufgehoben), Datenflusssperre (Wirkung und Aufhebung sofort), Ablauf, Verlängern, Sitzungen beenden (eine offene SSH-Sitzung in 1-2 s getrennt), Quarantäne über die Adressgruppe (sofort drin, Webzugriff blockiert, nach 5 Minuten aufgehoben, Datenverkehr innerhalb 1 s zurück), Aufräumen | **Validiert** für diese Aktionen; nicht getestet: IPv6, HA, VDOM-Modus ([Einrichtung](nac/fortigate.md#schnelleinrichtung-etwa-10-minuten)) |
| MikroTik E50UG (RouterOS 7.21.4) | Gerät blockieren, Datenfluss sperren, Quarantäne nach Adresse, Verbindungen entfernen (mit den Voraussetzungen), Aufheben, Ablauf, Verlängern; mit einem hAP ax lite dahinter: Sperren und Trennen eines WLAN-Clients über CAPsMAN | **Validiert** für diese Aktionen; nicht getestet: Port deaktivieren, IPv6 ([Einrichtung](nac/mikrotik.md#schnelleinrichtung-etwa-10-minuten)) |
| Palo Alto PA-220 (PAN-OS 10.1.14-h9) | Verbindung testen, Gerät über die dynamische Adressgruppe blockieren (kein Commit, innerhalb 10 s wirksam, in 8 s aufgehoben), Datenfluss mit der statischen Sperrregel und einem Commit sperren (vorzeitige Aufhebung etwa 2,5 Minuten), automatischer Ablauf, Verlängern, Sitzungen beenden (eine offene SSH-Sitzung getrennt, Fertig in 3 s), Quarantäne über die dynamische Gruppe (rein und raus in etwa 10 s), der Tag übersteht einen Neustart der Firewall bei aktiver Sperre | **Validiert** für diese Aktionen; nicht getestet: Sperre über die statische Adressgruppe, Quarantäne über die statische Gruppe, erneutes Registrieren eines verlorenen Tags, HA, IPv6 ([Einrichtung](nac/paloalto.md)) |
| Ubiquiti UniFi Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106), API-Schlüssel | Gerät blockieren (Firewall-Richtlinie), Datenfluss sperren, Aufheben von Hand, vorzeitig und beim Ablauf; mit einem nanoHD-Access-Point im Labor des Inhabers am 29. Oktober 2026, **nur für drahtlose Clients**: Sperre nach Client-MAC (das Telefon konnte sich nicht neu verbinden; von Hand aufgehoben; automatischer Ablauf nach 5 Minuten) und Trennen des drahtlosen Clients | **Validiert** für diese Aktionen; nicht validiert: die Sperre nach MAC eines kabelgebundenen Clients, Port-Aktionen ([Einrichtung](nac/unifi.md)) |
| Cisco Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) und C9200CX-12P-2X2G (IOS XE 26.02.1, SNMPv3), Cisco-DevNet-Sandbox, 29. Oktober 2026 | Lesen, Schreibtest, Port deaktivieren und Aufheben, Quarantäne-VLAN und Aufheben, jeweils durch Zurücklesen des Switches bestätigt; an den Testport war kein Client angeschlossen | **In der Sandbox verifiziert** (dieselben Methoden sind auf dem 2960-X validiert); nicht getestet: Client-Datenverkehr, Stacks, Ablehnungen für LAG und Trunk, LLDP |
| Cisco FTD 7.0.1-84 über FDM, Cisco-DevNet-Sandbox, 29. Oktober 2026 (virtuell) | Verbindung testen, Gerät über die Netzwerkgruppe mit ihrem Deployment blockieren, Aufheben, Aufräumen | **In der Sandbox verifiziert**, virtuelles Gerät, keine echte Hardware; jede andere FDM-Aktion ist experimentell ([Einrichtung](nac/ftd_fdm.md)) |
| Cisco Secure Firewall Management Center 7.7.12 über FMC, Cisco-DevNet-Sandbox, 29. Oktober 2026 (virtuell) | Anmeldung, Listen, dynamische Objekte, Gerät über das dynamische Objekt blockieren und Aufheben (siehe die Konnektorseite) | **In der Sandbox verifiziert**, virtuelles Gerät, keine echte Hardware; jede andere FMC-Aktion ist experimentell ([Einrichtung](nac/ftd_fmc.md)) |
| Amazon Web Services, Laborkonto (eu-central-1), 3. November 2026 | einen Server über die Isolationsgruppe blockieren, Quarantäne durch Tausch seiner Sicherheitsgruppen, Aufheben beim Ablauf, Ablehnung einer Adresse ohne Server sowie geschützter Server und Netze | **Validiert** für diese Aktionen, in einem Cloud-Labor ([Einrichtung](nac/aws.md)) |
| TP-Link Omada Controller 5.15.24.19 mit einem ER605 und einem EAP110 | Lesen und die eigene Client-Sperre des Controllers; **das Sperren und Aufheben über DENIS wurde noch nicht ausprobiert** | Die Client-Sperre braucht keine Laboreinstellung; was ausprobiert wurde, steht auf [ihrer Seite](nac/omada.md) |

Die Matrix unten sagt je Aktion, was *Gebaut* und was *Experimentell* ist.

**Validiert wird je Aktion** (4.2). Eine auf echten Geräten validierte Aktion zeigt keine Markierung *Experimentell* und braucht weder
*Experimentelle Konnektoren erlauben (Laborbetrieb)* noch *Experimentelle Aktionen erlauben (Laborbetrieb)*, nach
Entscheidung des Inhabers. Die anderen Aktionen desselben Konnektors behalten die Markierung und die Labor-Einstellungen: bei UniFi die Sperre nach MAC eines Clients, der kein WLAN-Client ist, und die Port-Aktionen; bei FortiGate ist keine übrig; bei Palo Alto die
Sperre über die statische Adressgruppe, die statische Quarantänegruppe und die Domainsperre; bei MikroTik das Deaktivieren eines
Ports und die Domainsperre. Die Markierung *Experimentell* erscheint im Dialog Reagieren als Kennzeichen im Titel, im Wert *Über* und an der Methode, die in
der Liste *Über* experimentell ist, und nur dort, wo sie zutrifft.

## Fähigkeitsmatrix

*Aus den Fähigkeitstabellen im Code (`CAPS` in jeder `src/nac_*.rs`) von `tools/gen-enforcement-matrix.py` erzeugt; ein Test schlägt fehl, wenn die Tabelle unten von der Ausgabe des Generators abweicht.* Die Zustände:

* **Gebaut**: Der Code existiert und wurde auf echten Geräten validiert. Eine Methode mit dem Vermerk *(sandbox only)* wurde in der Sandbox des Herstellers auf einem virtuellen Gerät verifiziert, nicht auf einem physischen: Sie ist nicht mehr experimentell und braucht keinen Laborschalter, wird aber nicht für Hardware behauptet.
* **Experimentell**: Der Code existiert und wurde nicht auf echten Geräten validiert. Er braucht die Laborschalter.
* **Nicht gebaut**: Der Konnektor tut das in dieser Version noch nicht.
* **Nicht unterstützt**: Das Gerät oder seine Schnittstelle kann das nicht ehrlich leisten, deshalb bietet DENIS es nicht an. Es wird als
  nicht verfügbar angezeigt und nie vorgetäuscht.

Jede Zelle nennt auch die Methode, den DENIS-Namen dafür, wie die Aktion ausgeführt wird. Wo ein Konnektor zwei Methoden für eine Aktion hat
(zum Beispiel Quarantäne bei MikroTik, Meraki und Palo Alto), sind beide mit eigenem Zustand aufgeführt. „Gebaut“ und „Experimentell“ bedeuten, dass der Code existiert; jeder
Konnektor bietet seine Aktionen über den Weg aus Plan und Anwenden an (siehe *Was heute verfügbar ist*).

<!-- matrix:begin -->

| Konnektor | Gerät blockieren | Datenfluss sperren | Domain sperren | Quarantäne | Port deaktivieren | Sitzungen beenden |
|---|---|---|---|---|---|---|
| [SNMP v2c & v3 (Port-Abschaltung & Quarantäne-VLAN)](nac/snmp.md) | Nicht unterstützt | Nicht unterstützt | Nicht unterstützt | Gebaut: `access_vlan` | Gebaut: `if_admin_status` | Nicht unterstützt |
| [Fortinet FortiGate](nac/fortigate.md) | Gebaut: `address_group` | Gebaut: `deny_rule` | Experimentell: `fqdn_group` | Gebaut: `quarantine_group` | Nicht unterstützt | Gebaut: `session_clear` |
| [Palo Alto PAN-OS](nac/paloalto.md) | Gebaut: `dynamic_group`; Experimentell: `address_group` | Gebaut: `deny_rule` | Experimentell: `url_category` | Gebaut: `quarantine_dynamic_group`; Experimentell: `quarantine_group` | Nicht unterstützt | Gebaut: `session_clear` |
| [OPNsense](nac/opnsense.md) | Experimentell: `alias` | Experimentell: `deny_rule` | Nicht gebaut: `name_block` | Experimentell: `quarantine_alias` | Nicht unterstützt | Experimentell: `state_kill` |
| [SonicWall](nac/sonicwall.md) | Experimentell: `address_group` | Nicht unterstützt | Nicht gebaut: `name_block` | Experimentell: `quarantine_group` | Nicht unterstützt | Nicht unterstützt |
| [Check Point](nac/checkpoint.md) | Experimentell: `group` | Experimentell: `deny_rule` | Nicht gebaut: `name_block` | Experimentell: `quarantine_group` | Nicht unterstützt | Nicht unterstützt |
| [Juniper SRX](nac/juniper.md) | Experimentell: `address_set` | Experimentell: `deny_rule` | Nicht gebaut: `name_block` | Experimentell: `quarantine_set` | Nicht unterstützt | Experimentell: `session_clear` |
| [WatchGuard Firebox](nac/watchguard.md) | Experimentell: `blocked_sites` | Nicht unterstützt | Nicht gebaut: `name_block` | Nicht unterstützt | Nicht unterstützt | Nicht unterstützt |
| [MikroTik RouterOS](nac/mikrotik.md) | Gebaut: `address_list`, `block_client_mac` | Gebaut: `deny_rule` | Experimentell: `dns_static` | Gebaut: `quarantine_list`; Nicht gebaut: `access_vlan` | Experimentell: `ethernet_disable` | Gebaut: `disconnect_client`, `conntrack_remove` |
| [Ubiquiti UniFi](nac/unifi.md) | Gebaut: `fw_policy`, `block_sta` | Gebaut: `fw_flow` | Nicht unterstützt | Experimentell: `port_profile` | Experimentell: `port_disable` | Gebaut: `kick_sta` |
| [Cisco Meraki](nac/meraki.md) | Experimentell: `client_policy_blocked` | Nicht unterstützt | Nicht unterstützt | Experimentell: `group_policy`; Nicht gebaut: `access_vlan` | Experimentell: `port_disable` | Nicht unterstützt |
| [TP-Link Omada](nac/omada.md) | Gebaut: `client_block` | Nicht unterstützt | Nicht unterstützt | Nicht gebaut: `client_vlan` | Nicht gebaut: `port_disable` | Nicht unterstützt |
| [Cisco Catalyst 9800 Wireless-Controller (WLC)](nac/ciscowlc.md) | Nicht unterstützt | Nicht unterstützt | Nicht unterstützt | Nicht unterstützt | Nicht unterstützt | Experimentell: `client_delete` |
| [Cisco Adaptive Security Appliance (ASA)](nac/asa.md) | Experimentell: `object_group` | Experimentell: `deny_rule` | Nicht gebaut: `name_block` | Experimentell: `quarantine_group` | Nicht unterstützt | Experimentell: `clear_conn` |
| [Cisco Secure Firewall Device Manager (FDM)](nac/ftd_fdm.md) | Gebaut: `network_group (sandbox only)` | Experimentell: `deny_rule` | Nicht gebaut: `name_block` | Experimentell: `quarantine_group` | Nicht unterstützt | Nicht unterstützt |
| [Cisco Secure Firewall Management Center (FMC)](nac/ftd_fmc.md) | Gebaut: `dynamic_object (sandbox only)`; Experimentell: `network_group` | Experimentell: `deny_rule` | Nicht gebaut: `name_block` | Experimentell: `quarantine_dynamic_object`, `quarantine_network_group` | Nicht unterstützt | Nicht unterstützt |
| [VMware NSX-T Data Center (NSX-T)](nac/nsx.md) | Experimentell: `dfw_group` | Experimentell: `deny_rule` | Nicht unterstützt | Experimentell: `quarantine_group` | Nicht unterstützt | Nicht unterstützt |
| [Amazon Web Services Sicherheitsgruppen (AWS)](nac/aws.md) | Gebaut: `isolation_sg` | Nicht unterstützt | Nicht unterstützt | Gebaut: `security_group_swap` | Nicht unterstützt | Nicht unterstützt |
| [Microsoft Azure Netzwerksicherheitsgruppen (NSG)](nac/azure.md) | Experimentell: `isolation_nsg` | Experimentell: `deny_rule` | Nicht unterstützt | Experimentell: `nsg_swap` | Nicht unterstützt | Nicht unterstützt |
| [Microsoft Hyper-V](nac/hyperv.md) | Experimentell: `port_acl_deny_all` | Experimentell: `deny_rule` | Nicht unterstützt | Experimentell: `access_vlan` | Experimentell: `vnic_disconnect` | Nicht unterstützt |
| [Proxmox Virtual Environment (VE)](nac/proxmox.md) | Experimentell: `vm_firewall_drop` | Experimentell: `deny_rule` | Nicht unterstützt | Experimentell: `quarantine_ipset` | Experimentell: `link_down` | Nicht unterstützt |
| [RADIUS Change of Authorization (CoA)](nac/radius_coa.md) | Nicht unterstützt | Nicht unterstützt | Nicht unterstützt | Nicht unterstützt | Nicht unterstützt | Experimentell: `radius_disconnect`, `radius_disconnect_session` |

Von den 132 Zellen (22 Konnektoren, 6 Aktionen; eine Zelle mit zwei Methoden zählt nach der besten) sind 22 Gebaut, 47 Experimentell, 10 Nicht gebaut und 53 Nicht unterstützt.
22 der 22 Konnektoren haben Code für mindestens eine Aktion.

<!-- matrix:end -->

MikroTik `block_client_mac` und `disconnect_client` sind auf dem neuen `wifi`-Stack verifiziert (ein Access Point unter einem
CAPsMAN-Manager, 4.5). Ein Client auf dem alten Paket `wireless` oder dem alten CAPsMAN wird nicht unterstützt und abgelehnt,
sofern nicht beide Laborschalter eingeschaltet sind ([MikroTik](nac/mikrotik.md)).

Warum in einer Zelle Nicht unterstützt steht, kurz:

* **Eine Firewall, SRX, NSX-T oder ein Cloud-Dienst hat keinen Access-Port**, deshalb wird *Port deaktivieren* nicht angeboten. Eine Cloud-Instanz hat auch keinen
  Switch-Port.
* **Ein Switch** kann nicht ein einzelnes Gerät an einem Port blockieren und bietet keine Datenverkehrsfilterung über die Standardtabellen, die DENIS nutzt;
  einen Port aus- und einzuschalten beendet nicht die Sitzungen eines einzelnen Geräts.
* **AWS**-Sicherheitsgruppen erlauben nur Datenverkehr und können daher keine Sperrregel enthalten.
* **Meraki** ersetzt die gesamte Regelliste der MX-Firewall in einem Aufruf, und DENIS schreibt keine Regeln um, die ihm nicht gehören. Meraki
  dokumentiert keinen Weg, eine Sitzung zu beenden.
* **Domain sperren**: Ein Switch, eine Cloud-Sicherheitsgruppe, ein Hypervisor und RADIUS kennen keine Hostnamen; UniFi und Omada werden nicht angeboten, weil DENIS keine dokumentierte Schnittstelle zum Anlegen einer Namensregel gefunden hat (siehe *Sperren nach Domainnamen*); die anderen Firewalls sind noch nicht gebaut.
* **WatchGuard** Blocked Sites arbeitet nur je Adresse und bietet keine Gruppe, die ein Administrator über die von DENIS genutzte
  Schnittstelle referenzieren kann.
* **RADIUS** Disconnect beendet eine Sitzung und ist keine Sperre, RADIUS kann keinen Datenverkehr filtern, und eine CoA-Quarantäne wird bei der nächsten
  Anmeldung vom RADIUS-Server erneut angewendet; eine echte Quarantäne gehört also in Ihren Richtlinienserver.
* Wo die Schnittstelle kein Beenden von Sitzungen bietet (SonicWall, Check Point, FDM, FMC, NSX-T, Hyper-V, Proxmox, AWS, Azure), wird *Sitzungen
  beenden* nicht angeboten.

## Sperren nach Domainnamen (4.5, experimentell)

*Domain sperren* (`block_domain`) hindert jedes Gerät hinter einer Firewall oder einem Router daran, einen **Namen** zu erreichen (`example.com`, optional „und
darunter“: `www.example.com`, `cdn.example.com` ...). Es ist für Namen auf einer Ihrer eigenen Bedrohungslisten (*Alarmieren und eine Sperre vorbereiten*, siehe
[Bedrohungslisten](threat-lists.md)) und für einen Namen, den Sie im Dialog Reagieren eintippen oder auswählen. **Alles hier ist experimentell: Die Namenssperre
keines Konnektors wurde auf echten Geräten ausprobiert** (nur auf den simulierten Geräten von DENIS), deshalb braucht jede beide Laborschalter, und keine Zeile der
Tabelle der validierten Aktionen nennt sie.

**Es ist eine netzweite Richtlinie, keine Sperre eines einzelnen Geräts.** Der Plan sagt das in klaren Worten („All devices behind this firewall“):
Die Sperre hängt nicht davon ab, welches Gerät den Namen aufgerufen hat. Zum Anwenden braucht es die Berechtigung, **Verbindungen zu blockieren** (eine Namenssperre ist eine
Regel derselben Art wie eine Verbindungssperre; eine gesonderte Berechtigung gibt es nicht), erneut das Passwort, die Begründung, die Zeitbegrenzung, den
Notschalter, das Stundenlimit und die Laborschalter, genau wie bei jeder anderen Aktion. Aufheben, Ablauf und Aufräumen von Überbleibseln funktionieren wie
bei den anderen: Die Objekte tragen den Namen `denis-<tag>-<id>` und eine Markierung in Kommentar oder Beschreibung und werden als
Waisen wiedergefunden.

| Konnektor | Wie (Methode) | Belege |
|---|---|---|
| FortiGate | `fqdn_group`: ein Adressobjekt vom Typ `fqdn` (und bei „und darunter“ ein `wildcard-fqdn`-Objekt `*.name`) in einer Adressgruppe, die **Sie** angelegt haben und als Ziel Ihrer eigenen Sperrrichtlinie verwenden. Braucht die Einstellung *Adressgruppe für Domain-Sperren*. | dokumentiert (FortiOS-Adresstypen); nicht verifiziert |
| Palo Alto PAN-OS | `url_category`: eine eigene URL-Kategorie `denis-<tag>-<id>` und eine Sperr-Sicherheitsregel ganz oben, die sie verwendet, dann ein Commit (dieselben Regeln zum Commit mit Geltungsbereich wie bei der Datenflusssperre; braucht *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*). | beste Vermutung (Einträge eigener URL-Kategorien und `*.` für Subdomains); nicht verifiziert |
| MikroTik RouterOS | `dns_static`: ein statischer DNS-Eintrag (`type=FWD`, `match-subdomain`, `address-list` = die eigene Namensliste von DENIS `<block list>-names`), sodass die Adressen, die der Router für den Namen lernt, in diese Liste gelangen; die gleichnamige Kette von DENIS verwirft Datenverkehr **zu** ihnen, außer zu privaten, internen und geschützten Adressen und DNS-Resolvern. Braucht *DENIS erlauben, Sperrregeln zu erstellen*. | beste Vermutung (`address-list` an einem statischen DNS-Eintrag); nicht verifiziert |
| UniFi | **Nicht angeboten.** Die Konsole hat in Firewall-Richtlinien einen Domain-Abgleich, aber DENIS hat keine Dokumentation dieses Feldes in der verwendeten Schnittstelle gefunden; die Feldnamen wären eine beste Vermutung. | dokumentiert, dass die Konsole es kann; die Schnittstelle ist nicht dokumentiert |
| TP-Link Omada | **Nicht angeboten.** URL-Filterung ist eine Controller-Einstellung; DENIS hat keinen dokumentierten Schnittstellenaufruf gefunden, der eine solche Regel anlegt. | beste Vermutung, dass keiner dokumentiert ist |
| Jeder andere Konnektor | Nicht angeboten (OPNsense, Check Point, Juniper, SonicWall, WatchGuard, ASA, FTD: *nicht gebaut*; Switches, Clouds, Hypervisoren, RADIUS: kein Begriff eines Namens auf dieser Ebene). | |

**FortiGate und MikroTik sperren einen Namen anhand seiner Adressen.** Beide wandeln den Namen in die Adressen um, auf die er auflöst, deshalb löst der Plan
den Namen jetzt auf und lehnt die Sperre ab, wenn irgendeine Antwort eine Adresse ist, die DENIS nie sperrt (private, interne oder besondere, eine geschützte
Adresse, die von DENIS, dem Administrator oder dem Gerät selbst, ein DNS-Resolver), und nennt die Adressen. Der Plan sagt, dass sich die Adressen
nach dem Anwenden der Sperre ändern können. Auf MikroTik verwirft die Kette von DENIS diese Adressen auch später nie; auf FortiGate ist eine spätere Antwort
Sache von FortiOS selbst (siehe [FortiGate](nac/fortigate.md)). PAN-OS prüft den Namen in einer URL-Kategorie und ist nicht betroffen.
Solange eine solche Sperre in Kraft ist, löst die stündliche Prüfung der Aktionen den Namen erneut auf (ein Resolver, der nicht innerhalb
weniger Sekunden antwortet, gilt für diese Stunde als „nicht feststellbar“; eine Prüfung, die lange läuft, fährt in der nächsten Stunde mit den nächsten Namen fort). Wenn der
Name nun auf eine Adresse auflöst, die DENIS nie sperrt, sagt DENIS das in einer Meldung, einmal für jede Menge von Adressen. Die Sperre bleibt
in Kraft, bis eine Person sie aufhebt (die Meldung sagt das), wer auch immer sie gemacht hat: eine Person, eine Regel oder der Autopilot. DENIS hebt sie dafür nie
von sich aus auf; ein Aufheben von Hand ist immer möglich, und eine befristete Sperre endet weiterhin, wenn ihre Zeit um ist.

Was eine Namenssperre **nicht** tut: Sie wirkt auf den Namen, den das Gerät anfragt. Ein Gerät, das Namen anderswo auflöst (DoH, DoT), eine
zwischengespeicherte Antwort nutzt, per Adresse verbindet oder den Servernamen verbirgt (ECH), kann trotzdem durchkommen. Sie sperrt die **Website, nie einen Pfad**: Eine Web-Adresse mit Pfad über **HTTPS** kann nicht gesperrt werden (DENIS und die Firewall sehen nur den Namen), daher wird sie mit diesem Satz abgelehnt; eine
Webadresse mit Pfad über einfaches **HTTP** kann nur auf einem Konnektor mit URL-Objekt zur Sperre werden (PAN-OS oben).

**Namen, die DENIS nie sperrt** (jede Ablehnung sagt, welche): die eigenen Update-, Lizenz- und KI-Endpunkte von DENIS, die Namen bekannter öffentlicher DNS-Resolver, der Verwaltungsname des Konnektors selbst, lokale Namensgebung (`localhost`, `home.arpa` ...) und Ihre **geschützten Namen**
(`protected_names` in `GET /api/nac` und `PUT /api/nac/settings`). Eine Sperre von „example.com und darunter“ wird auch abgelehnt, wenn sie einen geschützten Namen erfassen würde. Ein öffentliches
Suffix (`com`, `co.uk`) oder ein einzelnes Label wird abgelehnt.

**Der Rückfallweg, den es immer gibt: die Adressen sperren.** DENIS löst den Namen jetzt auf und bietet die vorhandene Sperre auf Adressebene für
die erhaltenen Adressen an. Sie ist mit **nur Adressen, können sich ändern** beschriftet und gibt an, wie viele andere Namen das passive DNS auf denselben
Adressen gesehen hat (ein Content-Netzwerk teilt eine Adresse auf viele Websites). Der Plan trägt zwei Warnungen, die Sie abhaken: dass sich die Adressen
ändern können und (falls es andere Namen gibt) dass auch diese Websites gesperrt sein können. Aus einer Liste heraus ist, wenn kein Konnektor den Namen sperren kann, die
vorbereitete Sperre eine Verbindungssperre vom anfragenden Gerät zur ersten aufgelösten Adresse.

**Aus einer Liste.** Eine Liste, die auf *Alarmieren und eine Sperre vorbereiten* steht, legt je (Liste, Eintrag) eine vorbereitete Sperre in *Wartet auf Ihre Freigabe* an, höchstens 50 auf einmal (eine vergiftete Liste kann die Warteschlange nicht überfluten). Sie führt nie etwas aus: Sie öffnen sie im Dialog Reagieren, lesen den Plan und geben Ihr Passwort ein. Eine Liste, die auf *Automatisch sperren* steht (**experimentell, standardmäßig aus**), wendet eine Namenssperre nur dann selbst an, wenn die *automatische Durchsetzung* mit beiden Laborschaltern eingeschaltet ist, nur auf einem Konnektor, der die Namenssperre anbietet, höchstens für die automatische Laufzeit, innerhalb des Stundenlimits automatischer Aktionen, einmal je Name und Tag, und nie, wenn der Plan eine Warnung oder Ablehnung hat (also nie der Rückfallweg über Adressen). Seit 4.10.1 warnt ein Plan, wenn **5 oder mehr Geräte den Namen in den letzten 7 Tagen verwendet haben**, sodass die Automatisierung einen solchen Namen einem Menschen überlässt: Es kann einer sein, mit dem Ihr Netzwerk arbeitet, oder die Liste kann manipuliert worden sein. DENIS zählt die Geräte aus [passivem DNS](passive-dns.md); solange das ausgeschaltet ist oder noch nichts gesammelt hat, kann DENIS es nicht sagen, und die Automatisierung überlässt jeden Namen einem Menschen (ein Mensch liest es als Hinweis im Plan). Jede automatische Sperre wird protokolliert (`nac.automation.lists.run`) und mit einem Rückgängig-Link gemeldet.

## Einstellungen für Datenflusssperren auf einem Konnektor

Ein Konnektor, der einen einzelnen Datenfluss mit einer Sperrregel sperren kann, hat in seinem Formular zwei weitere Einstellungen (unter Sicherheit):

* **Höchstens so viele Sperrregeln von DENIS** (`max_managed_rules`, Standard 50, von 1 bis 1000). DENIS lehnt eine neue Datenflusssperre ab (Code `max_rules`), wenn es auf diesem Konnektor bereits so viele Regeln verwaltet. Das Aufheben einer Sperre gibt einen Platz frei.
* **Netzwerke, zwischen denen diese Firewall routet** (`routed_networks`, eine Liste von Netzwerken wie `10.0.0.0/24`; nur auf Firewalls, die im Weg des Datenverkehrs liegen: MikroTik, FortiGate, PAN-OS, OPNsense, Check Point, Juniper SRX, ASA, FDM und FMC, und seit 4.2 UniFi, SonicWall und WatchGuard). Ist sie gesetzt und liegt ein Gerät des Datenflusses in keinem der genannten Netzwerke, zeigt der Plan eine Warnung, dass die Regel diesen Datenverkehr möglicherweise nie sieht. Leer bedeutet, dass DENIS nicht feststellen kann, ob die Firewall im Weg liegt: Ihre Aktionen werden im Dialog Reagieren unter *Weitere Geräte* aufgeführt, nie empfohlen und nie von der Automatisierung verwendet. Hyper-V, Proxmox, Azure, AWS, NSX-T, Meraki, TP-Link Omada, der Cisco Catalyst 9800 und RADIUS haben sie nicht: Sie wirken auf das Gerät oder die Gruppe selbst und nur auf ihre eigenen Gäste oder Clients, die DENIS in 4.2 nicht kennt; deshalb werden auch sie unter *Weitere Geräte* aufgeführt („kennt dieses Gerät nicht“).

Wohin die Regel kommt, ist keine Einstellung: Jeder Konnektor setzt seine Regel an die erste Stelle (ganz oben in die Richtlinie, die Ebene oder die Zugriffsliste, die Sie in seinem Formular nennen, oder mit der höchsten Priorität, die das Gerät erlaubt), denn eine Sperrregel unterhalb einer Erlaubnisregel bewirkt nichts.

## Fehlerbehebung

Wenn DENIS ablehnt, führt der Plan jede Ablehnung mit einem Code auf, und der Dialog zeigt nur die Ablehnung: Solange sie besteht, kann nichts angewendet werden.

![Der Dialog Reagieren, wenn DENIS ablehnt: die Adresse ist das Gateway des Netzwerks, und eine Ablehnung kann nicht übergangen werden](../../docs/img/respond-refused.png)

Die häufigen:

| Code | Was er bedeutet und was zu tun ist |
|---|---|
| `enforcement_unreadable` | DENIS konnte nicht lesen, ob die Durchsetzung eingeschaltet ist, und sperrt deshalb nichts. Versuchen Sie es erneut; wiederholt es sich, prüfen Sie die Datenbank. |
| `connectors_unreadable` | DENIS konnte seine Konnektoreinstellungen nicht lesen und hat deshalb nichts geändert. Versuchen Sie es erneut; wiederholt es sich, prüfen Sie die Datenbank. |
| `enforcement_off` | Der Notschalter ist aus. Ein Administrator schaltet ihn unter *Einstellungen → Reaktionsrichtlinie* ein. |
| `needs_lab` | Ein Laborschalter fehlt. Der Text nennt welcher. |
| `needs_config` | Der Konnektor braucht zuerst eine Einstellung, zum Beispiel die Quarantänegruppe oder das VLAN. Setzen Sie sie in den Einstellungen des Konnektors. |
| `needs_rule_opt_in` | Datenflusssperren brauchen *DENIS erlauben, Sperrregeln zu erstellen* auf diesem Konnektor. |
| `paused`, `not_wired` | Der Konnektor ist pausiert (setzen Sie ihn unter *Einstellungen → Reaktionsrichtlinie* fort) oder kann in dieser Version noch nicht handeln. Ein pausierter Konnektor nimmt keine neue Änderung vor, aber eine Aufhebung und ein Ablauf laufen weiterhin über ihn (4.5). |
| `not_built`, `unsupported` | Siehe die Matrix. Der Text von `unsupported` sagt, warum. |
| `not_orchestrated` | Der Konnektor liegt nicht auf dem Weg aus Plan und Anwenden. In dieser Version antwortet kein Konnektor mehr damit; er bleibt für einen später hinzugefügten Konnektor. |
| `nac_permission` (HTTP 403) | Ihrem Konto fehlt die Berechtigung für diese Aktion. Ein Administrator erteilt sie unter *Benutzer*. |
| `unknown_capability` | Der Konnektor hat keine solche Methode für diese Aktion. |
| `reason`, `duration` | Die Begründung muss 3 bis 200 Zeichen lang sein. Die Laufzeit muss 5 Minuten bis 365 Tage betragen, in ganzen Minuten, oder dauerhaft sein. |
| `target_kind`, `target` | Die Aktion passt nicht zum Ziel (ein Gerät, ein Datenfluss oder ein Port), oder die Anfrage nennt keine brauchbare Adresse. |
| `target_pair` | Adresse und Hardwareadresse des Ziels gehören nicht zusammen. Seit 4.2.1 sagt der Text, welcher Fall vorliegt: Die Adresse ist keine, die das Gerät jetzt hat (der Text nennt seine aktuelle Adresse; wählen Sie das Gerät aus dem Inventar), mit der Adresse wurde nach dieser eine andere Hardwareadresse gesehen (der Text nennt sie), DENIS kann nicht sagen, welche Adresse das Gerät jetzt hat, weil die, mit der es zuletzt gesehen wurde, auch einem anderen Gerät gehört (4.11.0), das gewählte Gerät hat diese Hardwareadresse nicht mehr, oder DENIS konnte das Inventar nicht lesen. Eine alte Zeile eines anderen Geräts oder eine Adresse, die das Gerät hatte, bevor es umzog, führt nicht mehr zur Ablehnung. |
| `own_session`, `protected_self`, `protected_gateway`, `protected_infra` | Das Ziel ist Ihre eigene Adresse (bei einem Switch-Port: das Gerät, das Sie benutzen, hängt dahinter), oder DENIS selbst, das Gateway (auch eines, das eine Person bestätigt hat) oder ein DNS- oder Verzeichnisserver: ein Gerät, dessen Typ eine Person so gesetzt hat. Das ändert sich nie. Bei AWS und Azure lehnt `protected_infra` auch einen Server ab, der nur so aussieht (siehe `protected_infra_unconfirmed`), weil diese Aktionen keine solche Frage stellen. |
| `protected_infra_unconfirmed` (eine anzukreuzende Warnung) | Das Gerät sieht nur wegen eines offenen Ports (53, 88 mit 389, 636, 3268, 3269) oder wegen des von DENIS geratenen Typs wie ein DNS- oder Verzeichnisserver aus (4.10.1; vorher wurde es abgelehnt). Jedes Gerät kann einen solchen Port öffnen, daher kann ein Administrator fortfahren, nachdem er geprüft hat, dass das Netzwerk nicht davon abhängt: Das Sperren eines echten legt die Namensauflösung oder die Anmeldung lahm. Die Automatisierung handelt dabei nie. Setzen Sie bei Ihren echten Servern den Typ *DNS server* oder *Domain controller*, und DENIS lehnt sie immer ab. |
| `server_behind_port` (eine anzukreuzende Warnung) | Hinter dem Switch-Port, den Sie mit SNMP abschalten oder verschieben wollen, ist ein DNS- oder Verzeichnisserver: einer, dessen Typ eine Person gesetzt hat, oder einer, der wegen eines offenen Ports oder eines geratenen Typs so aussieht (4.10.1; vorher erwähnte der Plan das nicht). Jeder Datensatz des Geräts zählt. Die Automatisierung handelt dabei nie. Wurde der Server erst nach dem Plan bekannt, wird das Anwenden abgelehnt, und ein neuer Plan zeigt die Warnung. Die Port-Aktionen eines Controllers behalten ihre eigene Antwort für einen Server, dessen Typ eine Person gesetzt hat: Sie lehnen ihn ab (`protected_infra`). |
| `protected_net` | Die Adresse liegt in einem Netzwerk, das dieser Konnektor nie sperren soll (seine Einstellung *geschützte Netzwerke*). Sie können diese Einstellung ändern. Wird das Gerät über seine Hardwareadresse benannt (eine Quarantäne von der Seite des Geräts), nennt der Text die passende Adresse und wann sie zuletzt gesehen wurde: seine neueste Adresse oder eine, die innerhalb eines Tages vor der neuesten Sichtung gesehen wurde (sieben Tage bei IPv6). |
| `protected_net_earlier` (eine abzuhakende Warnung) | Das über seine Hardwareadresse benannte Gerät war früher in einem geschützten Netzwerk und wurde seither, heute, mit einer anderen Adresse in einem Netzwerk gesehen, das der Konnektor routet (wenn seine *gerouteten Netze* gesetzt sind). Die Warnung nennt beide Adressen und ihre Zeiten; haken Sie sie nur ab, wenn das Gerät die alte nicht mehr verwendet. Ohne diese frische Sichtung wird die Aktion stattdessen abgelehnt. |
| `protected_earlier` (eine abzuhakende Warnung) | DENIS selbst, ein Gateway oder ein DNS- oder Verzeichnisserver wurde mit der Adresse nur mehr als einen Tag vor der eigenen neuesten Sichtung gesehen, und seither wurde ein anderes Gerät desselben Standorts mit ihr gesehen (4.2.1). Haken Sie sie ab, nachdem Sie geprüft haben, dass das geschützte Gerät die Adresse nicht mehr verwendet. Die Automatisierung handelt darauf nie. |
| `address_in_two_spaces` | Die Adresse wird von Geräten in zwei verschiedenen Adressräumen des Standorts verwendet (Einstellungen → Erfassung → *Adressräume*, 4.4), eine Sperre könnte also das falsche treffen. Benennen Sie das Gerät über seine Hardwareadresse oder handeln Sie an einem Switch-Port. Beurteilt wird nur ein Standort, der Adressräume deklariert hat. |
| `protected_connector` | Das Ziel steht auf der eigenen Nie-sperren-Liste dieses Konnektors oder ist eine virtuelle Router-Adresse. |
| `protected_list` | Das Ziel steht auf Ihrer Hands-off-Liste (*Netzwerk → Bereitschaft → Hands-off-Geräte*). Entfernen Sie es dort mit Ihrem Passwort aus der Liste, falls die Aktion gewollt ist. |
| `site`, `egress` | Das Ziel gehört zu einem anderen Standort als der Konnektor, oder der Mandant darf diese Adresse nicht erreichen. |
| `port_class` | Ein Konnektor, der seine eigenen Port-Arten meldet (Meraki, UniFi, MikroTik, Proxmox, Hyper-V), handelt nur an einem Access-Port. Er lehnt einen Trunk, einen Uplink, ein Mitglied eines Port-Channels, einen Verwaltungsport oder einen Port ab, dessen Art er nicht feststellen kann. |
| `port_list_missing` | Der UniFi-Controller hat die Liste der Einstellungen einzelner Ports nicht geliefert (4.11.0; vorher eine anzukreuzende Warnung). DENIS schreibt diese Liste als Ganzes zurück, die Einstellungen der anderen Ports könnten also verloren gehen. Versuchen Sie es erneut, oder ändern Sie den Port im Controller. Siehe [UniFi](nac/unifi.md). |
| `self`, `gateway`, `own_switch`, `management_port`, `mirror_port` | Eine Switch-Port-Aktion, die DENIS abschneiden würde: der Port, hinter dem DENIS selbst, das Gateway oder der Weg zum Switch liegt, der Verwaltungsport des Switches oder ein Spiegelport (SPAN), der die Kopie des Datenverkehrs trägt, die DENIS liest (ihn auszuschalten würde DENIS blind machen). Das ändert sich nie. |
| `denis_path` | Ein Switch-Port zu einem anderen Switch, den DENIS liest, oder in Richtung der Spanning-Tree-Wurzel, bei dem DENIS nicht zeigen kann, dass sein eigener Weg zum Switch über einen anderen Port führt (seine eigene Hardwareadresse oder, wenn DENIS in einem anderen Netzwerk ist, die des Gateways, gelernt an einem anderen Port dieses Switches). Abgelehnt, keine Warnung (4.2). Siehe [Switches](switches.md#was-denis-ablehnt-egal-was-sie-bestätigen). |
| `snapshot_truncated`, `unreadable` | Die Weiterleitungstabelle des Switches wurde nur teilweise gelesen, oder eine Liste, anhand derer DENIS den Port beurteilt, konnte nicht gelesen werden. Lesen Sie den Switch erneut; siehe *Zustand*, falls es bleibt. |
| `multiple_ports`, `arp_conflict`, `already_down`, `already_disabled`, `no_fdb`, `fdb_unmapped` und die anderen Switch-Codes | Seit 4.2 hat jede Ablehnung eines Switches ihren eigenen Code (vorher kamen sie als ein `observe`). Der Text sagt, was zu tun ist. |
| `uplink`, `switch_behind`, `trunk`, `trunk_port`, `lag_member`, `cdp_neighbour`, `class_unknown`, `behind_port` (abzuhakende Warnungen) | Ein Switch-Port, der kein einfacher Access-Port ist: ein Uplink zu einem anderen Switch, den DENIS liest, ein Trunk, ein Aggregationsmitglied, ein CDP-Nachbar, ein Cisco-Port unbekannter Art oder dahinter gelernte Geräte. Seit 4.2 werden diese nicht mehr abgelehnt: Ein Administrator kann einen solchen Port **nur von Hand** ausschalten, nachdem er jede Warnung im Plan und erneut beim Anwenden abgehakt hat, mit der Begründung, dem Passwort und dem eingetippten Portnamen. Jede Warnung sagt, was hinter dem Port liegt und was er abschneidet. DENIS schlägt einen solchen Port nie vor, und Automatisierung und Autopilot handeln nie an ihm. Siehe [Switches](switches.md#ports-die-keine-einfachen-access-ports-sind-nur-von-hand-mit-abzuhakenden-warnungen). |
| `conflict` | Auf diesem Ziel ist bereits eine andere DENIS-Aktion aktiv. Heben Sie sie auf oder verlängern Sie sie. Seit 4.5 ist ein über seine Hardwareadresse benannter Switch ein einziges Ziel, egal wie die Adresse geschrieben ist, und ein über seine Hardwareadresse blockierter Client (UniFi, Meraki, Omada, MikroTik WLAN) ist ein einziges Ziel, egal ob die Aktion von seiner Adresse oder seiner Hardwareadresse aus geplant wurde. |
| `max_rules` | Der Konnektor hält bereits die höchstens erlaubte Zahl an DENIS-Regeln (standardmäßig 50). |
| `cap_reached` | Das Stundenlimit ist aufgebraucht. Warten Sie, oder erhöhen Sie es unter *Einstellungen → Reaktionsrichtlinie*. |
| `same_subnet`, `no_endpoint_here` | Ablehnungen für Datenflüsse, erklärt unter *Verbindung sperren*. |
| `no_effect`, `effect`, `observe` | Der Konnektor konnte nicht sagen, was er ändern oder womit er es rückgängig machen würde, deshalb handelt DENIS nicht. |

Jede Stelle, die fragt „ist das ein geschütztes Gerät“, fragt das für das ganze Gerät (4.10.1): für alle Zeilen, die
DENIS zu seiner Hardwareadresse hat, an jedem Standort, und für die anderen damit verknüpften Schnittstellen. Eine
Zeile, die Gateway, DENIS selbst, Hands off oder industriell sagt, schützt sie alle, für ein Gerät, für den Port, an
dem es hängt, und für jeden Konnektor.

Weitere Situationen:

* **`unconfirmed`.** DENIS hat keine klare Antwort erhalten. Nutzen Sie *Prüfen* der Aktion (oder *Jetzt prüfen* an einem Switch-Port), um das
  Gerät zurückzulesen. Eine bestätigte Änderung bleibt aktiv; eine, die verschwunden ist, wird `restored_elsewhere` (seit 4.6.1 erst nach einem zweiten
  Lesen, das übereinstimmt, siehe *Drift*).
* **Das Gerät konnte es nicht sagen (4.6.1).** Eine Antwort, die DENIS nicht lesen kann (eine leere oder nicht parsbare Antwort auf ein Lesen), oder eine Gruppe, die
  unter dem von der Aktion festgehaltenen Namen nicht mehr gefunden wird (auf PAN-OS oder FortiGate umbenannt oder gelöscht, oder eine NSX-Gruppe außerhalb
  der Domain, in der die Aktion gemacht wurde), ist „nicht feststellbar“, nie „aufgehoben“: Die Aufhebung entfernt nichts, und die Aktion bleibt
  offen (*The firewall has no group … any more*). Prüfen Sie das Gerät; ist die Adresse nicht mehr blockiert, markieren Sie die Aktion
  als von Hand gelöst. DENIS schreibt aus einer solchen Antwort auch nie eine Gruppe.
* **Weitere Arten, die „nicht feststellbar“ von „aufgehoben“ unterscheiden (4.6.2).** Dieselbe Regel gilt nun für Cisco ASA (eine Sperrgruppe oder
  eine Zugriffsliste, die unter ihrem Namen nicht gefunden wird oder leer gelesen wird, während die Objekte von DENIS noch da sind), FDM, Check Point,
  Juniper SRX und SonicWall (eine Gruppe oder ein Adress-Set, das unter seinem Namen nicht gefunden wird, während das Objekt von DENIS da ist), FMC (eine Gruppe oder
  ein dynamisches Objekt wird nach Namen und dann nach der von der Aktion festgehaltenen ID gesucht, sodass eine Umbenennung in FMC verfolgt wird; eines, das unter keinem
  gefunden wird, ist „nicht feststellbar“) und MikroTik (eine Tabellenlesung, die mit etwas beantwortet wird, das keine Liste ist). Eine Antwort von FMC,
  die nicht gelesen werden kann, oder eine Zuordnung, deren Adresse DENIS nicht lesen kann, ist nie „keine Zuordnung“ (aus dem Code dokumentiert).
* **Vorhanden, aber geändert, ist eine Abweichung (4.6.2).** Ein Objekt, das noch in Kraft ist, aber auf dem Gerät bearbeitet wurde, hält die
  Aktion als Abweichung offen; es wird nie als verschwunden gelesen, und das zweite Lesen schließt sie nicht: das Objekt von DENIS noch in der
  Sperrgruppe mit einer anderen Adresse oder einer bearbeiteten Beschreibung oder einem bearbeiteten Kommentar (Check Point, Juniper SRX, SonicWall, FDM, FMC), ein
  Eintrag einer MikroTik-Liste oder eine Datenflussregel, deren Kommentar die Markierung von DENIS nicht mehr trägt, ein deaktivierter Eintrag einer MikroTik-Liste und eine
  MikroTik-Drop-Regel, die durch ein weiteres Kriterium (eine Schnittstelle, ein Port) eingeengt wurde. Ein MikroTik-Eintrag oder eine Regel, die die Markierung verloren hat, wird von der
  Aufhebung nicht entfernt; diese sagt das und bleibt offen: Prüfen Sie es am Router. Auf dem Juniper SRX nimmt die Aufhebung ein Objekt,
  dessen Beschreibung bearbeitet wurde, aus dem Adress-Set und lässt das Objekt stehen (als zurückgelassen aufgeführt); vor 4.6.2 wurde diese Aufhebung
  dauerhaft abgelehnt.
* **Eine verengte Regel ist eine Abweichung (4.10.1).** Eine Regel von DENIS, die jemand umgedreht, mit einem Zeitplan
  versehen oder auf Benutzer, Dienste oder Orte beschränkt hat, sperrt nicht mehr, was die Aktion sagt, und wird
  deshalb als Abweichung gezeigt (OPNsense, FortiGate, Palo Alto, Check Point, FDM; FMC, UniFi und WatchGuard taten
  das schon vorher). Nicht verglichen: der Inhalt der Adressobjekte in einer Gruppe von Ihnen. Gegen simulierte
  Antworten getestet, nicht auf den Geräten.
* **Die Controller und Clouds lesen auf dieselbe Weise (4.6.2).** Eine Aufhebung, die nicht findet, was sie rückgängig machen soll, ist auch bei diesen Arten „nicht
  feststellbar“: ein TP-Link-Omada-Controller oder das Meraki Dashboard, die den Client nicht mehr kennen (Meraki wird auch in dem
  Netzwerk gefragt, in dem die Sperre gemacht wurde, nicht in der heutigen Einstellung), eine AWS-Antwort, die eine festgehaltene Schnittstelle nicht aufführt (nur
  das eigene „not found“ von EC2 beweist, dass sie weg ist), eine Azure-Schnittstelle oder NSG, die nicht gefunden wird, während der Konnektor nun eine andere Resource-Manager-Adresse oder ein anderes Verzeichnis nutzt als bei der Aktion, und ein Proxmox-Quarantäne-IP-Set, das unter seinem
  Namen nicht aufgeführt ist. Die Aktion bleibt offen; prüfen Sie das Gerät und markieren Sie sie als von Hand gelöst. Eine Antwort, die DENIS nicht lesen kann, ist nie eine leere
  Liste: die Hyper-V-Port-ACL-Liste (mit ihren zwei Feldern als Text gelesen), die Proxmox-IP-Sets, die Listen des Cisco-9800-Controllers
  und die Link-Aggregationen von Meraki (der Port wird dann abgelehnt). Eine Meraki-Sperre eines Clients, dessen Richtlinie DENIS nicht so
  zurückschreiben kann, wie sie ist (eine Richtlinie je SSID), wird schon beim Plan abgelehnt. Eine Proxmox-Gastoption, die vor der Isolierung nicht gesetzt war, wird
  als nicht gesetzt zurückgesetzt, nie als ACCEPT. Aus dem Code dokumentiert; die Punkte zu Hyper-V und Proxmox warten auf einen Laborlauf.
* **WatchGuard liest seine ganze Liste (4.7.0, experimentell).** Der WatchGuard-Konnektor liest die Liste Blocked Sites Seite für
  Seite bis zum Ende und sagt, eine Adresse stehe nicht darauf, nur wenn jede Seite gelesen wurde und jeder andere Eintrag eindeutig etwas
  anderes betrifft; ein fehlendes oder falsches Paging-Kennzeichen, ein Eintrag ohne ID, Gerät, Adresse oder Beschreibung oder mehr Seiten, als
  DENIS liest, ist „nicht feststellbar“. Eine Aufhebung entfernt den Eintrag von DENIS erst, nachdem gelesen wurde, dass er noch da ist und noch
  die Markierung der Aktion trägt, wo immer er in der Liste steht (über die Liste oder den über seine festgehaltene ID gelesenen Eintrag); kann sie es nicht
  feststellen, entfernt sie nichts, die Aktion bleibt offen, und die Aufhebung sagt, was zu tun ist. Eine Aufhebung wird durch ein abgeschlossenes
  Deployment bestätigt, das nach der eigenen Zeit der WatchGuard Cloud ihrer Antwort auf die Entfernung begann, sofern sie eine angab, und sagt, ab
  wann ein Deployment zählt. Siehe [WatchGuard Firebox](nac/watchguard.md). Aus dem Code und der Herstellerdokumentation
  dokumentiert; nicht gegen ein echtes Konto ausgeführt.
* **Nur eine Änderung, die wirklich weg ist, schließt eine Aktion (4.10.1).** Jede Fähigkeit sagt genau, was auf dem
  Gerät ist: in Kraft, dort geändert, eingerichtet, aber nicht deployt, oder verschwunden. Eine Antwort, die nur
  „nicht so, wie DENIS es gesetzt hat“ sagt, ist „nicht feststellbar“ und hält die Aktion offen. „Nicht da“ allein
  bedeutet „verschwunden“ nur dort, wo die Änderung ein einziger Wert auf dem Gerät ist (ein Client ist gesperrt oder
  nicht, ein Port ist an oder aus).
* **Eine halbe Sperre ist eine Abweichung (4.6.2).** Eine Sperre aus mehreren Teilen, von denen einige noch da sind, ist eine Abweichung,
  nie „verschwunden“: eine Azure-Datenflusssperre mit einer fehlenden, bearbeiteten oder von einer Erlaubnisregel überholten Regel, die Hälfte einer Hyper-V-Isolierung
  oder -Datenflusssperre, eine Proxmox-Datenflusssperre mit einer fehlenden oder nach unten geschobenen Regel und eine Proxmox-Isolierung, bei der noch eine DROP-Richtlinie übrig ist,
  während die Firewall eingeschaltet ist. Ein MikroTik-WLAN-Access-List-Eintrag oder ein statischer DNS-Eintrag, dessen Kommentar die Markierung von DENIS verloren hat, und eine
  FDM- oder FMC-Sperrregel, die auf dem Gerät umbenannt wurde (und weiter die eigenen Objekte der Aktion nennt), werden ebenso gelesen; die umbenannte Regel wird
  von der Aufhebung entfernt, die MikroTik-Einträge bleiben für eine Person zum Prüfen.
* **FDM- und FMC-Deployments (4.6.2).** Die Aufhebung einer FDM-Sperre wird durch das eigene Deployment der Aufhebung bestätigt oder durch eine
  Liste ausstehender Änderungen, die nichts von DENIS enthält; das Deployment der Sperre selbst zählt nicht mehr als Beweis. Wenn die eigenen
  Schritte von DENIS kein Deployment verzeichnen, aber das Deployment einer anderen Person die Sperre veröffentlicht hat (auf FDM enthält die Liste der ausstehenden Änderungen dann die Entfernung
  des Objekts von DENIS), deployt die Aufhebung oder das Rückgängigmachen einer fehlgeschlagenen Sperre die Entfernung, nach der üblichen Prüfung auf fremde
  Änderungen, und die Aufhebung wird erst bestätigt, wenn nichts von der Aktion mehr aussteht.
* **Ein Switch, der beschäftigt bleibt (4.6.1).** DENIS nimmt auf jedem Switch nur eine Änderung zur selben Zeit vor. Eine Sperre oder Aufhebung, die nach 30 Sekunden
  Warten dort noch eine andere DENIS-Änderung laufen sieht, wird abgelehnt, bevor etwas gesendet wird (*Another DENIS change is still
  running on this switch*); versuchen Sie es erneut. Vor 4.6.1 ging es nach dem Warten weiter.
* **Der Datensatz konnte nicht geschrieben werden (4.6.1).** Eine Änderung, die an das Gerät ging, deren Ergebnis die Datenbank aber nicht angenommen hat, wird
  als *nicht bestätigt* beantwortet, nie als erledigt. Eine automatische Aktion (eine Regel, Autopilot, eine Liste) fragt unmittelbar vor dem Schreiben erneut, ob ihre Quelle
  noch handeln darf (Automatisierung an, die Regel unverändert und noch automatisch, ihr Administrator oder MSP-Link noch erlaubt), und sendet
  andernfalls nichts. Kann der Tag, der die Objekte von DENIS auf Geräten markiert, nicht gelesen werden, wird die Aktion abgelehnt (`owner_tag`); ein neuer
  Tag wird nie an seiner Stelle erzeugt.
* **Ein von der ersten Portsteuerung ausgeschalteter Switch-Port (vor 4.2).** Ein solcher Datensatz hat keine Endzeit: Ablauf- und
  Abgleichjob lassen ihn stehen, und *Zustand* zählt ihn in der Notiz der Aktionen ohne Ende (siehe *Aktionen ohne Endzeit*). *Aktivieren* (oder *Aufheben …*) schaltet den Port wieder ein
  und liest ihn zurück. DENIS lehnt das ab, wenn der Switch entfernt wurde, keine Schreib-Zugangsdaten oder eine andere Adresse hat oder der Port
  an diesem Index nun einen anderen Namen hat; der Datensatz bleibt dann. Schalten Sie den Port selbst am Switch ein und schließen Sie den Datensatz
  mit *Von Hand gelöst* (das Passwort ist nötig; 4.7.0). DENIS liest zuerst den Port: noch aus, wird nichts geschlossen
  (`still_present`); an, wird der Datensatz als geprüft geschlossen; kann DENIS ihn nicht lesen, schließt nur Ihr Häkchen ihn, „auf Ihr Wort“. Es
  schreibt nichts auf den Switch. Das Zustandsprotokoll gibt als Grund `resolved_by_hand` an; eine Aufhebung durch DENIS selbst ist
  `legacy_port_release` (vor 4.7.0 stand dort ebenfalls `resolved_by_hand`).
* **`rollback_failed`.** DENIS konnte es nicht rückgängig machen, und es ist noch in Kraft. DENIS versucht es selbst
  erneut; Sie können jetzt erneut versuchen oder, falls Sie es selbst am Gerät entfernt haben, es als von Hand gelöst
  markieren (das Passwort ist nötig). Sehen Sie sich vorher das Gerät und die Schritte der Aktion an. *Von Hand
  gelöst* liest zuerst das Gerät und wird abgelehnt (`still_present`), solange noch etwas von der Änderung von DENIS
  da ist: in Kraft, von jemandem geändert (eine Abweichung), eingerichtet und noch nicht deployt, oder ein PAN-OS-Tag
  noch registriert, während die Gruppe die Adresse nicht aufführt (4.7.0; vorher wurde eine geänderte oder nicht
  deployte Änderung als *nicht feststellbar* beantwortet, und das Häkchen schloss den Datensatz). Heben Sie sie
  stattdessen auf: Die Aufhebung entfernt sie und liest sie zurück. Seit 4.10.1 hat ein Fall einen Ausweg: Hat jemand
  bearbeitet, was DENIS gemacht hat, und lässt die Aufhebung es deshalb stehen (eine Check-Point-Regel, einige der
  Firewall-Optionen eines Proxmox-Gastes), antwortet die Anfrage `edited_on_device`, und Sie können bestätigen, dass
  Sie es übernehmen. Der Datensatz schließt dann als *Außerhalb von DENIS geändert* (Grund im Statusprotokoll
  `taken_over`, ein eigener Audit-Eintrag); an das Gerät wird nichts gesendet, und DENIS überwacht und beendet nicht
  mehr, was dort übrig ist. Eine Entfernung, die wartet, weil jemand anderes ausstehende Änderungen auf dem Gerät hat
  (PAN-OS ohne Commits mit Geltungsbereich, Check Point, FDM, FMC-Netzwerkgruppen, Juniper, SonicWall: Der Commit oder
  das Deployment, das DENIS braucht, würde deren Arbeit veröffentlichen), sagt das (*The removal waits: …*, Code
  `held_by_pending` in der Verifikation der Zeile) und wird alle 5 Minuten erneut versucht statt mit wachsendem
  Abstand; der Plan einer solchen Aktion sagt das im Voraus.
* **`restored_elsewhere` nach einem Neustart.** Ein Switch, der seit der Aktion neu gestartet ist, hat die Änderung von DENIS verloren (sie steht nur in der
  laufenden Konfiguration). Ist die Laufzeit des Switches kleiner als beim Anwenden, sagt die Zeile das, und das Zustandsprotokoll
  trägt den Grund `device_restarted` statt `drift`.
* **Eine Waise wird aufgeführt.** Ein Objekt namens `denis-...` auf einem Gerät ist nicht zugeordnet. Prüfen Sie, ob es wirklich von DENIS stammt,
  und entfernen Sie es dann über die API.
* **Drift (`restored_elsewhere`).** Jemand hat das Gerät von Hand geändert, oder es wurde neu gestartet. DENIS wendet nicht erneut an. Starten Sie eine neue
  Aktion, wenn Sie sie noch wollen. Seit 4.6.1 schließt ein einzelnes Lesen ohne die Änderung die Aktion nicht: Die Zeile bleibt, wie sie ist,
  und sagt das (*The device did not show DENIS's change this time*, `absent_once` in ihrer Verifikation), und die nächste Prüfung (mindestens
  eine Minute später, meist der nächste stündliche Durchlauf) schließt sie nur, wenn die Änderung immer noch nicht da ist. Ein Lesen dazwischen, das die
  Änderung zeigt, fängt von vorn an. Die Aufhebung bleibt die ganze Zeit möglich.
* **Eine wiederholte Anfrage.** Eine zweimal gesendete Anfrage gibt die erste Antwort mit `"replayed": true` zurück und berührt das Gerät nicht
  ein zweites Mal. Ein Anwenden, das abgelehnt wurde, bevor etwas geschrieben wurde (ein fehlendes Häkchen, eine zu kurze Begründung, das Stundenlimit), verbraucht seinen Plan nicht: Erneutes Senden antwortet mit derselben Ablehnung oder geht durch, sobald die Ursache weg ist (4.5).
* **DENIS wurde mittendrin angehalten (ein Update, ein Neustart, eine verlorene HA-Lease)** (4.5). Eine Aktion behält das vorgesehene Ende vom Moment ihres Schreibens an, sodass eine abgebrochene trotzdem rechtzeitig endet (schlimmstenfalls spät, und dies wird gesagt). Eine Aktion *Startet* oder *Wird entfernt*, die sich zwei Minuten nicht bewegt, sagt, dass sie länger dauert als üblich und wann DENIS sie wieder ansieht (`stalled_until` in der API): zehn Minuten nach dem Stillstand, wenn ein anderer DENIS-Start sie zurückgelassen hat, 45 Minuten, wenn dieser vielleicht noch daran arbeitet (ein Firewall-Commit oder ein Deploy kann so lange dauern). Liegt die auf der Aktion vermerkte Zeit in der Zukunft (eine Uhr, die vorging), zählen die zehn Minuten ab dem Moment, in dem dieser DENIS eine solche Aktion erstmals angesehen hat, und bei einem HA-Paar nicht vor dem Zeitpunkt, an dem dieser Knoten zum Leader wurde (seit 4.10.1). Ein abgebrochenes Anwenden, das einige seiner Schritte ausgeführt hatte, wird *Teilweise erledigt*, wird an seinem Ende aufgehoben und kann jetzt aufgehoben werden; eines ohne festgehaltenen Schritt wird *Nicht bestätigt*, behält sein Ende und wird erst dann *Fehlgeschlagen*, wenn auch ein zweites Lesen bei einer späteren Prüfung die Änderung nicht findet (4.10.1: Ein langsames Gerät kann sie noch gemacht haben; ein Palo-Alto-Tag wird schon beim ersten geschlossen). *Von Hand gelöst* wird bei einer *Teilweise erledigt*-Aktion nur auf Ihr Wort (das Häkchen) akzeptiert, weil das Lesen des Geräts den ausgeführten Teil nicht zeigen kann. Ein abgebrochenes oder nicht bestätigtes *Sitzungen beenden* verlässt die aktive Liste von selbst (es hat nichts rückgängig zu machen).
* **Während eines Updates** (4.6.0). Jede Änderung, die DENIS an einem Gerät vornimmt, läuft durch ein Tor. Während DENIS sein
  Programm ersetzt (Sekunden), wird jedes Anwenden, Aufheben, Verlängern, Entfernen eines übriggebliebenen Objekts, jeder Schreibtest und jedes Wiedereinschalten eines Ports
  mit `updating` abgelehnt, und nichts wird gesendet: Versuchen Sie es eine Minute später erneut; der Ablaufjob und die stündlichen Prüfungen versuchen es von
  selbst wieder. Solange eine frisch installierte Version noch nicht bestätigt ist (einige Minuten), wartet nur, was DENIS selbst
  beginnen würde: Eine automatische Sperre durch eine Regel, eine Liste oder Autopilot wird nicht ausgeführt (`update_unconfirmed`, der Vorschlag bleibt
  für eine Person, nichts wird in die Warteschlange gestellt), und die erneute Registrierung eines verlorenen Palo-Alto-Tags und die Reparatur einer MikroTik-Namenskette warten auf die nächste Prüfung nach der Bestätigung. Aufhebungen, Abläufe und das, was eine Person verlangt, laufen, mit einer
  Ausnahme seit 4.6.1: Solange ein Zurückgehen von diesem Update die Datenbank aus ihrer Kopie zurücksetzen würde, wird auch die neue
  Sperre, Quarantäne oder Portabschaltung einer Person abgelehnt (`update_unconfirmed_restore`, nichts wird gesendet oder festgehalten; die
  wiederhergestellte Kopie würde sie nicht kennen, während das Gerät sie behält; siehe [Updates](updates.md)). Ein Schreibtest
  eines Switches und das Entfernen eines übriggebliebenen Objekts werden auf einem Clusterknoten abgelehnt, der nicht der Leader ist (`not_leader`),
  und eine Verlängerung wird abgelehnt, wenn die Durchsetzung nach dem Öffnen des Dialogs ausgeschaltet wurde.
* **Eine Entfernung, die mit einem Fehler antwortet.** Bevor eine Entfernung als fehlgeschlagen gilt, liest DENIS das Gerät zurück: Ist die Änderung
  weg (sie war bereits entfernt, oder das Gerät antwortete „not found“), ist die Aktion *Aufgehoben* und die Antwort des Geräts
  wird zitiert (4.5).
* **Ändern des Objekts, in das ein Konnektor schreibt, während er aktive Aktionen hat** (4.6.2). Eine Änderung einer Objekteinstellung (der
  Alias, die Adressgruppe, Adressliste, der Tag oder die Sicherheitsgruppe, in die der Konnektor Sperren legt) wird auf dieselbe Weise abgelehnt
  (`409 live_actions`, die geänderten Schlüssel in `settings`), solange der Konnektor aktive Aktionen hat. Solange Sperren des älteren
  Wegs *Blockieren…* in Kraft sind, wird sie mit `409 legacy_object_in_use` abgelehnt, was sich nicht wegbestätigen lässt: Diese Datensätze nennen
  ihr Objekt nicht, ihre Aufhebung würde also im neuen suchen. Heben Sie sie zuerst auf und ändern Sie dann die Einstellung.
* **Einen Konnektor entfernen oder seine Adresse ändern, während er aktive Aktionen hat** (4.5). Abgelehnt mit `409`
  (`code: live_actions`, die Aktions-IDs in `actions`): Heben Sie sie zuerst auf, damit DENIS entfernt, was es auf das Gerät gebracht hat.
  Um trotzdem fortzufahren und diese Änderungen auf dem Gerät zu lassen, bestätigen Sie es: `DELETE /api/nac/connectors/{id}?acknowledge=live_actions`,
  oder `"acknowledged": ["live_actions_elsewhere"]` in der Aktualisierung. Senden Sie die Aktions-IDs mit, die Ihnen
  dabei gezeigt wurden (`&actions=4,5`, oder `"acknowledged_actions": [4, 5]`): Hat inzwischen eine weitere Aktion
  begonnen, lehnt DENIS erneut ab und nennt alle (4.11.0). Eine über einen Konnektor gemachte Aktion, der nun auf ein
  anderes
  Gerät zeigt, wird dort nie aufgehoben, zurückgelesen oder verlängert: Ihre Aufhebung endet mit *Entfernen fehlgeschlagen* und dem Grund, und Sie entfernen die
  Änderung am alten Gerät und markieren sie als von Hand gelöst. Der Ort, an dem ein Konnektor handelt, zählt ebenso wie seine Adresse: Ein Wechsel
  von Mandant, Abonnement oder Ressourcengruppe (Azure) ist auch „ein anderes Gerät“, ebenso ein Wechsel des Standorts eines UniFi-Controllers (4.9.0; eine vorher festgehaltene Aktion wird nach dem Standort beurteilt, den ihr Datensatz nennt; Omada hält den Standort der
  Sperre fest und hebt dort auf). Ein Konnektor, der seinen eigenen Ort mit
  der Aktion festhält (eine AWS-Region, ein FortiGate-VDOM, ein virtuelles PAN-OS-System), hebt dort auf, auch wenn sich die Einstellung geändert hat. Eine
  Aktion, die festgehalten wurde, bevor diese gespeichert wurden, wird allein nach der Adresse beurteilt.
* **Überreste nach einer Änderung der Einstellungen** (4.10.1): Bei FortiGate, Palo Alto, Check Point, NSX, Proxmox,
  UniFi (Firewall-Richtlinien) und WatchGuard Cloud sucht die Suche nach übrig gebliebenen Objekten auch an den Orten
  (VDOM, vsys, Layer, Richtlinie, IP-Set, Standort, Firebox), die frühere Aktionen des Konnektors festgehalten haben,
  nicht nur an denen, die seine Einstellungen jetzt nennen.
* **Eine Waise entfernen** (ein Objekt mit der Markierung von DENIS und einer Aktions-ID) wird abgelehnt, wenn die Journalzeile dieser Aktion
  nicht gelesen werden kann: DENIS kann dann nicht feststellen, dass das Objekt zu keiner laufenden Aktion gehört.
* **Ein inzwischen geschlossener Vorschlag.** Ein Sperrvorschlag, den jemand freigegeben oder verworfen hat oder der abgelaufen ist, kann nicht mehr
  geplant oder angewendet werden (`prompt_closed`, `409`). Planen Sie die Aktion stattdessen vom Gerät aus (4.5).
* **Eine Änderung, die eingerichtet, aber nicht deployt ist** (4.5). Ein Konnektor, der es feststellen kann (noch keiner; die Herstellerpakete ergänzen das), sagt, wenn
  die Änderung von DENIS auf dem Gerät konfiguriert, aber noch nicht in Kraft ist, oder noch da, aber abgeschwächt (nicht mehr an erster Stelle, deaktiviert,
  geändert). Die Aktion bleibt dann aktiv (*Nicht bestätigt* oder in Kraft mit genanntem Unterschied) und wird nie als
  *Außerhalb von DENIS geändert* geschlossen.
* **Ein Weg in ein Konto, das mehr darf** (4.10.1). Niemand vergibt Berechtigungen, die er nicht hat, und niemand
  übernimmt ein Konto, das sie hat: Es wieder zu einem aktivierten Administrator zu machen, sein Passwort
  zurückzusetzen oder eine Single-Sign-on-Identität damit zu verknüpfen braucht einen Aufrufer, der jede dafür
  gespeicherte Berechtigung hat (`nac_holder_protected`, `403`). Entziehen Sie sonst zuerst die Berechtigungen (wird
  auditiert), oder verwenden Sie `denis user reset` und `denis user enable` auf dem Server.
* **Die letzte Person, die aufheben darf.** Das Deaktivieren, Herabstufen oder Löschen des letzten Administrators, der
  Aktionen eines noch aktiven Typs aufheben darf, wird abgelehnt, wie das Entziehen der Berechtigung
  (`nac_last_holder`, `409`) (4.5). Ein auf einige Standorte beschränkter Administrator zählt nur für die Aktionen,
  die er aufheben darf (Geräte, die an einen Standort gebunden sind, den er ändern darf), und das Beschränken eines
  Kontos auf einige Standorte wird ebenso abgelehnt (4.10.1). Eine solche Beschränkung aufzuheben ist immer möglich.

Allgemeinere Hilfe steht auf der Seite [Fehlerbehebung](troubleshooting.md).

## Automatisierung

**Hochgradig experimentell. Standardmäßig aus.** Automatisierung bedeutet, dass DENIS ein Gerät blockiert oder in Quarantäne setzt, ohne jemanden zu fragen.
Es gibt drei Stufen:

* **Stufe (a), nichts.** So arbeitet DENIS, bis Sie es ändern. Eine Person plant, bestätigt und wendet jede Aktion an.
* **Stufe (b), automatische Durchsetzung durch Regeln.** Eine Richtlinie, die Sie dafür markieren, kann ein Gerät selbst blockieren oder in Quarantäne setzen,
  wenn das Gerät diese Richtlinie wiederholt verletzt. Keine KI ist beteiligt: Die Regel ist die, die Sie geschrieben haben.
* **Stufe (c), Autopilot darf sperren.** Noch experimenteller und ein eigener Schalter unter Stufe (b): Sie braucht Stufe (b) eingeschaltet,
  ihre eigene Warnung, die eingetippte Phrase **LET AUTOPILOT BLOCK**, Ihr Passwort, Autopilot aktiv nach seiner Schattenzeit, mindestens
  7 Tage Aufzeichnungen „hätte blockiert“, von denen mindestens 10 von einer Person beurteilt wurden und 95 % übereinstimmen. Autopilot darf dann
  ein gewöhnliches Gerät für höchstens 24 Stunden in Quarantäne setzen (oder blockieren), wenn eine Regel oder ein Detektor einen Befund hohen Schweregrads
  meldet. Er handelt nie allein nach der Meinung des Modells, nie an OT- oder Infrastrukturgeräten, und alles läuft über
  denselben Weg, dieselben Limits, denselben Notschalter und dasselbe Audit wie jede Aktion. Siehe [Autopilot darf sperren](autopilot.md#autopilot-darf-sperren-experimentell).

### Stufe (b) einschalten

*Einstellungen → Reaktionsrichtlinie → Automatisierung (experimentell)* hat einen Schalter. Zum Einschalten braucht es alles zusammen:

* einen angemeldeten Administrator, der am Netzwerk handeln darf (kein API-Token, kein `--insecure-no-auth`, kein auf
  einige Standorte begrenztes Konto) und die Berechtigungen hat, ein Gerät zu blockieren **und** in Quarantäne zu setzen;
* erneut das Passwort des Administrators;
* die eingetippte Phrase **AUTOMATIC ENFORCEMENT** (Großschreibung egal, Leerzeichen darum egal, alles andere wird abgelehnt);
* beide Laborschalter (experimentelle Konnektoren und experimentelle Aktionen) und den Durchsetzungsschalter eingeschaltet.

**Ausschalten** ist ein Klick für jeden Administrator, ohne Passwort. Es schaltet auch Stufe (c) aus. Bereits laufende Aktionen behalten ihre Endzeit
und können jederzeit aufgehoben werden.

### Welche Regeln teilnehmen

Das Einschalten der Automatisierung allein bewirkt nichts. Eine Regel nimmt nur teil, wenn Sie unter der Regel
**Automatisch reagieren** wählen („Wenn diese Regel zutrifft“, siehe [Automatisch reagieren](#automatisch-reagieren)): die Aktion, den
Konnektor und seine Methode, wie lange, und eine Probezeit von mindestens 7 Tagen, bevor sie handelt. Die 4.1-Schaltfläche *Mark a policy...* ist in 4.2
weg, und die Richtlinien-API setzt keine Markierung mehr (sie ließ eine Richtlinie sofort handeln, ohne Probezeit).
**Jede Bearbeitung der Richtlinie löscht die Markierung**, und die Regel kehrt zu „vorbereiten“ zurück, weil Sie die Richtlinie
freigegeben haben, wie sie war. Eine Markierung wirkt nur neben der eigenen automatischen Einstellung der Regel, wirklich eingeschaltet, die
dieselbe Aktion, denselben Konnektor und dieselbe Methode nennt.

### Was DENIS selbst tut und was nie

Wenn eine markierte Richtlinie einen Sperrvorschlag erzeugt, erstellt DENIS denselben Plan, den eine Person sähe, und wendet ihn über denselben
Weg an, mit der Regel als Akteur:

* **Immer zeitlich begrenzt.** Die Aktion dauert die kürzeste der Richtlinienzeit, der längsten von Ihnen gesetzten automatischen Zeit und
  7 Tage. Der Standard ist 1 Stunde. Eine automatische Aktion ist nie dauerhaft.
* **Keine Warnungen.** Hat der Plan eine Ablehnung oder eine Warnung, geschieht nichts, und der Vorschlag bleibt für eine Person offen.
  DENIS meldet Ihnen „Automatic enforcement skipped“ und den Grund.
* **Limits.** Automatische Aktionen zählen gegen das Stundenlimit aller Durchsetzung und gegen ihr eigenes Limit (1 bis 10 pro
  Stunde, Standard 3). Eine Richtlinie kann höchstens 2 pro Stunde auslösen. Ein Gerät erhält höchstens eine automatische Aktion in 24 Stunden, auch wenn
  Sie die erste rückgängig gemacht haben. Eine Flut von Warnungen kann diese Limits nicht überschreiten.
* **Frisch und nach der Markierung.** Nur eine Verletzung aus den letzten 15 Minuten, und nach der Markierung der Richtlinie, kann sie auslösen.
* **Nur auf Belege, die DENIS vollständig gesehen hat** (4.8.0). Die Automatisierung wartet und überlässt den Vorschlag einer Person,
  solange die Analyse der eigenen Erfassung dieser Installation mehr als 60 Sekunden hinter dem Netzwerk zurückliegt (Code
  `analysis_behind`; sie handelt, sobald die Analyse aufgeholt hat); wenn eine Lücke in der Abdeckung der Hauptschnittstelle (verlorene Frames,
  die Erfassung stand oder lief nicht) oder ein nicht beurteiltes Datenverkehrsfenster das Zehn-Sekunden-Fenster der
  letzten Verletzung überschneidet (bei einer IT- oder OT-Überwachungsregel vom früheren ihrer zwei Treffer an) oder eine solche Lücke jetzt offen ist (Code
  `analysis_behind`; jeder verlorene Frame dort zählt, weil er derjenige sein könnte, der es anders gezeigt hätte; siehe
  [Sichtbarkeit](visibility.md)); und wenn die jetzige Adresse des Geräts erst nach der Verletzung zum ersten Mal gesehen wurde (IPv4; bei einem
  Gerät mit nur IPv6-Adressen, wenn alle neuer als die Verletzung sind; gelesen aus dem gespeicherten Gerät, das
  dem Live-Inventar innerhalb etwa zwei Sekunden folgt; Code `target_changed_since_evidence`). Eine Verletzung, die älter als
  15 Minuten ist, trägt den Code `evidence_stale`. Der Code steht im Audit-Eintrag `nac.automation.rules.skipped` und,
  neben dem Satz, in der wartenden Reaktion (`auto_skipped_code`). Die eigene Aktion einer Person wird von diesen
  Prüfungen nicht zurückgehalten. Ein Spiegel, der ausgesteckt, entfernt oder ausgeschaltet ist, stoppt die Automatisierung nicht. Das Blockieren durch Autopilot (Stufe (c),
  experimentell) besteht dieselben Prüfungen, über das Fenster des Befunds, auf den er handelt. Die 60-Sekunden-Prüfung misst die Verzögerung des Collectors, nicht eine zurückliegende
  Erkennungsspur: Eine Verletzung in einem spät beurteilten Fenster wird nur von der 15-Minuten-Frischeregel zurückgehalten.
* **Nicht während eines Updates.** Während DENIS ein Update installiert und bis die neue Version bestätigt ist (einige Minuten), beginnt es
  keine automatische Aktion; der Vorschlag bleibt für eine Person offen, und nichts wird in die Warteschlange gestellt (4.6.0).
* **Nie an** DENIS selbst, dem Gateway, Industriegeräten (OT) oder Netzwerk- und Server-Infrastruktur (Router, Switches,
  Firewalls, Access Points, Server). Die Schutzregeln, die für alle gelten, gelten auch hier: Verwaltungsports, der Port, hinter dem DENIS oder
  das Gateway liegt, und die Adressen auf Ihren „nie sperren“-Listen. Ein Uplink, ein Trunk oder ein anderer Port, der kein
  einfacher Access-Port ist, trägt immer eine Warnung, deshalb handelt die Automatisierung nie an ihm (eine Person kann es, von Hand).
* **Nicht an einem Gerät, das jemand anderes gerade unter die Regel verschoben hat** (4.10.1). Tags, Typ, Zone,
  Purdue-Ebene und Ruheprofil eines Geräts entscheiden, welche Regeln dafür gelten, und ein Editor oder ein
  API-Token darf sie ändern. DENIS hält fest, wer eines dieser Felder zuletzt geändert hat. War es jemand anderes als
  ein voller Administrator (ein Editor, ein auf einige Standorte beschränkter Administrator, ein API-Token, ein Link
  für ein geplantes Gerät, eine Freigabe per Telefon, ein weitergeleiteter Kunde), überlässt die Automatisierung das
  Gerät 24 Stunden lang und bis die Regel nach der Änderung erneut markiert wird einer Person (Code
  `placement_changed`, an denselben Stellen wie die Codes oben). Um eine Regel erneut zu markieren, öffnen Sie sie,
  geben Sie unter *Automatisch reagieren* Ihr Passwort ein und speichern Sie ohne Änderung: Probezeit und scharfer
  Zustand bleiben. Für das Sperren durch Autopilot schalten Sie es aus und wieder ein. Das Markieren bestätigt jedes
  bis dahin geänderte Gerät, sehen Sie sich diese also zuerst an (der Verlauf eines Geräts sagt, wer was geändert
  hat). Die eigene Aktion einer Person wird nicht aufgehalten, und ein zuletzt vor 4.10.1 geändertes Gerät auch nicht.
* **Jedes Mal erneut geprüft.** Der Administrator, der die Automatisierung eingeschaltet hat, muss noch existieren, noch ein aktiver
  Administrator ohne Standortbegrenzung sein und die Berechtigung noch haben. Andernfalls stoppt sich die Automatisierung selbst, sagt das auf jedem
  Benachrichtigungskanal und schreibt `nac.automation.suspended` ins Audit-Protokoll. Ein während dieser
  Prüfung fehlschlagendes Lesen der Datenbank stoppt nichts: Dieser Durchlauf tut nichts, und der nächste prüft erneut. Ein ausgeschalteter Laborschalter bewirkt dasselbe. Der
  ausgeschaltete Durchsetzungsschalter stoppt sie, ohne sie auszusetzen. Auch der Administrator, der die automatische Reaktion einer Regel
  wirklich eingeschaltet hat, wird geprüft: Hat er die Berechtigung verloren oder wurde abgeschaltet, geht diese Regel mit einer
  Meldung zurück zu „vorbereiten“. Eine Regel, die noch in ihrer Probezeit ist, schreibt nur auf, was sie getan hätte, und setzt die Automatisierung daher nie aus.
* **Nur der Leader.** In einem Cluster handelt nur der Leader. Die Datenbank lehnt die Schreibvorgänge eines Leaders ab, der seine Lease verloren hat
  (der Schreibzaun, wie das ganze Paar experimentell), aber eine bereits zu einem Gerät unterwegs befindliche Änderung kann nicht zurückgerufen werden.
  Seit 4.6.2 fragt jede Anfrage der automatischen Durchsetzung, die etwas ändert, unmittelbar vor dem Abgang erneut nach der Lease
  (siehe [Aktive Reaktionen](#aktive-reaktionen)). Behandeln Sie Automatisierung in einem Cluster mit besonderer Vorsicht.

### Rückgängig

Jede automatische Aktion wird auf jedem Benachrichtigungskanal gemeldet (hoher Schweregrad, nie gefiltert) mit dem Gerät, der
Richtlinie, der Endzeit und einem Link **Rückgängig**: `<public address>/#/enforcement/action/<id>?undo=1`. Der Link öffnet nur die
Konsole. Nichts ändert sich, bis Sie dort, angemeldet, auf **Rückgängig** drücken, sodass eine Link-Vorschau in Mail oder Chat nichts rückgängig machen kann. Rückgängig
ist eine gewöhnliche Aufhebung über denselben Weg (es funktioniert auch bei ausgeschalteter Durchsetzung und braucht die Berechtigung der Aktion).
Ein Link nennt eine Aktion und funktioniert einmal.

### Stufe (c): Autopilot blockieren lassen

Unter „Autopilot blockieren lassen“ im selben Kästchen. Der Schalter ist ausgegraut, bis jede Zeile darüber *Ja* sagt. Protokolliert wird er als
`nac.automation.autopilot` (an, aus, wer, die eingetippte Phrase, die Übereinstimmungszahlen), `nac.automation.autopilot.run` für jede
Sperre, `nac.automation.autopilot.refused` für jede Ablehnung (einschließlich eines abgelehnten Vorschlags des Modells) und
`nac.automation.suspended`, wenn er sich selbst stoppt. Autopilot-Sperren stehen im Journal mit dem Akteur `autopilot` und der Entscheidung als
Ursprung. Sie zählen gegen das Stundenlimit aller Durchsetzung und gegen das automatische Limit der Stufe (b); obendrein darf
Autopilot 2 pro Stunde, 6 pro Tag und eine je Gerät in 3 Tagen ausführen, und nie länger als 24 Stunden. Das Ausschalten der Stufe (b)
schaltet im selben Schreibvorgang Stufe (c) aus. Stufe (c) handelt nur auf einen in den letzten 15 Minuten gesehenen Befund, und nachdem Autopilot
ausgeschaltet oder in den Schattenmodus und zurück gesetzt wurde, wartet sie, bis Stufe (c) wieder eingeschaltet wird; das Kästchen zeigt „Ein, sperrt aber gerade
nicht“ mit dem Grund. Jede Schalter- und Limitänderung wird als ein Schritt auf die gespeicherte Einstellung geschrieben, sodass ein
„Jetzt ausschalten“ nie durch eine Änderung zunichtegemacht wird, die jemand anderes im selben Moment gespeichert hat. Ein erreichtes Limit wird
einmal je wartender Reaktion und Stunde ins Audit-Protokoll geschrieben.

### Audit

Ein- und Ausschalten, jede Limitänderung, jeder übersprungene Vorschlag und jede automatische Aktion stehen im Audit-Protokoll:
`nac.automation.rules`, `nac.automation.rules.run` (mit der Richtlinien-ID und Revision), `nac.automation.rules.skipped`,
`nac.automation.suspended`, `policies.auto_enforce` und die Aktion selbst als `nac.<connector>.<action>` durch `rule:<policy id>`.

Jede Änderung der Sicherheitsoptionen eines Konnektors steht ebenfalls im Audit-Protokoll als `nac.connector.safety_options`, mit der Person,
die sie vorgenommen hat, und für jede Option dem alten und neuen Wert: *DENIS erlauben, Sperrregeln zu erstellen*, die geschützten Adressen und
Netzwerke, die gerouteten Netze, die höchstmögliche Regelzahl von DENIS, die Listen, Gruppen und VLANs, in denen es arbeitet, die TLS- und Host-Key-Prüfung, ein fest verankertes Zertifikat (mit kurzem Fingerabdruck benannt) und ob der Konnektor in Benutzung ist. Passwörter und
Tokens werden dort nie geschrieben. Der Notschalter und das Stundenlimit (`nac.settings`) und die Laborschalter (`nac.lab`)
werden ebenfalls mit ihrem vorherigen Wert festgehalten. Mit ausgeschalteter Sperrregel-Option, oder wenn sie als etwas anderes als ein echtes
„an“ gespeichert ist, lehnt DENIS eine Datenflusssperre beim Plan und erneut beim Anwenden ab.

## Hands-off-Geräte

An einigen Geräten handelt DENIS nie, was auch immer Sie verlangen: seine eigene Adresse, das Gateway, ein DNS- oder Verzeichnisserver (nach dem Typ, den Sie ihm gegeben haben) und die Switches, die es liest. Jeder Konnektor hat außerdem eigene Nie-sperren-Listen (Adressen, Netzwerke, Hardwareadressen, VM-Namen). Diese bleiben genau wie sie sind.

Darüber hinaus gibt es eine Liste für die ganze Installation, die **Hands-off-Liste**, im Abschnitt *Hands-off-Geräte* von **Netzwerk → Bereitschaft**: Geräte, an denen DENIS nie handelt. Ein Gerät darauf wird von jedem Konnektor und von jeder Switch-Port-Aktion abgelehnt („rühre nie meine Sicherheits-SPS an“, einmal gesagt). Ein Eintrag ist ein Gerät des Registers, eine IP-Adresse, eine MAC-Adresse oder ein Netzwerk. Derselbe Bildschirm zeigt auch, nur lesend, die eingebauten Regeln von DENIS und die Listen der Konnektoren, sodass die Antwort auf „Ist dieses Gerät geschützt, und warum?“ an einer Stelle steht.

Eine Aktion an einem Switch-Port fragt auch nach den Geräten **hinter dem Port**. Wo die Ausrüstung sie nennt (Ports von UniFi, Meraki und MikroTik, der Netzwerkadapter eines Proxmox-Gastes oder einer Hyper-V-Maschine), lehnt DENIS den Port ab, wenn eines davon auf der Hands-off-Liste steht, DENIS, das Gateway oder Infrastruktur ist, auf der eigenen Nie-sperren-Liste des Konnektors steht oder das Gerät ist, von dem aus Sie angemeldet sind. Der Plan nennt die Geräte, die abgeschnitten werden. Sie werden unmittelbar vor dem Schreiben erneut gelesen, sodass auch ein Gerät gesehen wird, das nach dem Plan auf die Liste gesetzt oder eingesteckt wurde; eine nicht lesbare Liste lehnt den Port ab. Nennt die Ausrüstung kein Gerät oder mehr als 100, hat der Plan eine Warnung, die Sie ankreuzen, und die Automatisierung überlässt den Port einer Person. Eine Aufhebung wird dadurch nie aufgehalten.

Ein Geräte-Eintrag folgt dem Gerät: Werden zwei Kopien eines Geräts zusammengeführt (die Kopie eines angeschlossenen Standorts in die lokale) oder eine gespaltene Hardwareadresse zurückgefaltet, nennt der Eintrag dann das verbleibende Gerät, wie es die Regelausnahmen und Überwachungen tun. Seit 4.6.2 gilt dasselbe für ein Zonenmitglied und für die Subjekte, ausgenommenen Subjekte und Gegenstellen einer Positivliste, die das Gerät auswählen (jede Änderung mit eigener Verlaufszeile), sowie für die Probeaufzeichnungen einer Regel und einen vorbereiteten Plan. Das geschieht anhand des Zusammenführungsdatensatzes, also auch nach einem dazwischenliegenden Neustart.

Die Liste kann nur Ablehnungen hinzufügen. Das Hinzufügen eines Eintrags braucht kein Passwort, weil es DENIS vorsichtiger macht. Das Entfernen braucht Ihr Passwort, weil es das Sperren wieder möglich macht; wer einen Eintrag hinzugefügt hat, darf ihn in den ersten zehn Minuten ohne Passwort zurücknehmen. Beides wird protokolliert (`nac.hands_off.add`, `nac.hands_off.remove`). Die API liegt unter `/api/network/hands-off` (siehe die API-Referenz).

## Reagieren

Im Panel eines Geräts, in einem Vorfall, auf der Karte und an einem Switch-Port öffnet **Reagieren …** einen Dialog. Er lässt Sie nicht
aus einer Liste wählen: Er öffnet mit der Antwort bereits darin, gezeichnet als drei beschriftete Zeilen, die wie Auswahlfelder aussehen.
Unter dem Titel sagt eine schreibgeschützte Zeile, um welches Gerät es geht, seine Adresse und wo es ist.

* **Was DENIS tut**: die Reaktion, zum Beispiel *Gerät sperren*. Der Hinweis darunter sagt *Empfohlen.* oder *Von Ihnen gewählt.*
* **Über**: das Netzwerkgerät und wie es das tut, zum Beispiel *UniFi Gateway · blocks the Wi-Fi client by its MAC address*. Die
  Methode wird immer angezeigt, auch wenn das Gerät nur eine hat. Der Hinweis darunter sagt, warum: *Recommended: the controller
  shows it connected on Wi-Fi at Office AP, and UniFi Gateway routes its network (checked).* Experimentelle Methoden tragen die
  Markierung *Experimentell* im Wert und im Titel.
* **Wie lange**: fünf Voreinstellungen und **mehr** (Eigene …, dauerhaft), mit der Uhrzeit des Endes. Bei *Seine Sitzungen beenden* sagt die Zeile,
  dass keine Laufzeit nötig ist.

Unter den Zeilen sagt **Was sich ändert** in einem kurzen Block, was der Plan ändert, was er abdeckt und seine erste Grenze; die
Zeile **Details** öffnet alles (die genauen Zeilen, was er abschneidet, Grenzen, Nebenwirkungen). Warnungen, die ein Häkchen brauchen, stehen
direkt darunter, vor der Begründung. Der Normalfall braucht vier Handgriffe: die Zeilen lesen, wenn Sie wollen die Laufzeit ändern,
Ihre Begründung schreiben, Ihr Passwort eingeben und **Anwenden** drücken. Bis dahin ändert sich nichts.

![Der Dialog Reagieren für einen Laptop im WLAN: die drei Zeilen, was sich ändert, die Begründung und das Passwort](../../docs/img/respond-plan.png)

Das Ändern einer Zeile leitet neu ab, was davon abhängt, und sagt das. Ändern Sie die Reaktion, bleibt das Gerät, wenn es die
neue Reaktion ausführen kann (mit seiner bevorzugten Methode), sonst wird die Empfehlung für die neue Reaktion genommen, und der Hinweis
unter *Über* beginnt mit *An diese Reaktion angepasst.* Kann nichts sie ausführen und wird nichts empfohlen, wird *Über*
zu **Netzwerkgerät auswählen**, und seine Liste öffnet sich.

**Was DENIS empfiehlt und was es nie für Sie tut.** Das empfohlene Netzwerkgerät wird nur aus Geräten gewählt, von denen bekannt ist,
dass sie im Weg des Geräts liegen: eine Firewall oder ein Gateway, dessen *geroutete Netze* die Adresse des Geräts enthalten (geprüft oder aus Ihren
Einstellungen), oder der Switch-Port, den DENIS sicher kennt. Ein Controller, der das Gerät als online anzeigt, ist kein Beweis für einen Weg.
Für ein Gerät, das der Controller als im WLAN verbunden zeigt, wird die Client-Sperre dieses Controllers gewählt, wenn ihre Methode
validiert ist (UniFi: auf einem nanoHD hinter einem Cloud Gateway Ultra validiert); für einen kabelgebundenen oder unbekannten Client wird die eigene Richtlinie
des Gateways gewählt, und die Client-Sperre braucht wie zuvor den Laborschalter. Wenn zwei Netzwerkgeräte denselben Beleg haben
(„Two gateways can stop this device“), wenn nichts bekanntermaßen im Weg liegt oder wenn das Gerät nur hinter einem
gemeinsam genutzten Port gesehen wird, wird **nichts gewählt**: Die Zeile *Über* sagt **Netzwerkgerät auswählen**, und ihre Liste öffnet sich sofort. Eine Firewall, von der nicht
bekannt ist, dass sie im Weg liegt, ein gemeinsam genutzter oder Nicht-Access-Port, eine dauerhafte Laufzeit und eine experimentelle Methode können immer
von Hand gewählt werden, nie für Sie: Jede verlangt ihr eigenes Häkchen, in den Worten, die sie immer hatte. Die Automatisierung handelt nie auf einen Plan mit
Warnung.

**Die Listen.** Ein Klick auf den Wert einer Zeile öffnet direkt darunter eine Liste; es ist immer nur eine Liste offen, und der Rest
des Dialogs bleibt an seinem Platz. Die Kopfzeile der Liste ist kurz (*Pfeile bewegen, Enter wählt*), damit die Schaltfläche zum Schließen auf ihrer Zeile bleibt.

* *Was DENIS tut*: die Reaktionen, die der Server für dieses Ziel anbietet (Gerät sperren, seinen Port ausschalten, seine
  Sitzungen beenden, das Gerät in Quarantäne setzen, **Eine Verbindung blockieren…**), jeweils mit dem Netzwerkgerät, über das sie läuft, und der Markierung *Empfohlen*,
  wo sie zutrifft.
* *Über*: ein Eintrag je Netzwerkgerät. Ein Gerät mit einer Methode ist eine Auswahl mit der Methode unter seinem Namen;
  ein Gerät mit zwei oder mehr Methoden ist eine Überschrift mit einer Auswahl je Methode, sodass die Wahl einer Methode das Gerät
  mit wählt. Jeder Eintrag sagt, woher DENIS weiß, dass er im Weg des Geräts liegt (oder warum nicht). *Auf dem Weg dieses Geräts* ist offen;
  **Weitere Geräte (n)** (die Namen erscheinen beim Öffnen), **Nur von Hand (n)** (der gemeinsam genutzte oder Nicht-Access-Port, hinter dem das Gerät
  gesehen wird, mit der Anzahl) und **Hier nicht verfügbar (n)** sind geschlossene Zeilen mit Anzahl. Bei mehr als zehn
  Netzwerkgeräten erscheint ein Filterfeld.

Die Pfeiltasten bewegen durch die Auswahl der offenen Liste (auch innerhalb einer Gruppe), Enter wählt, Esc schließt zuerst die Liste
und dann den Dialog. Auf schmalem Bildschirm stehen die Beschriftungen über ihren Werten, die Liste nimmt die volle Breite ein, und die Fußzeile ist
in der Reihenfolge Passwort, Anwenden, Abbrechen gestapelt.

Lehnt DENIS ab, sitzt die Ablehnung mit ihrem Grund in **Was sich ändert**, und die Felder **Begründung** und **Passwort**
sind abgeschaltet: Eine Ablehnung kann nicht übergangen werden, der Ausweg liegt also oben in den Zeilen (ändern, was DENIS tut, oder das
Netzwerkgerät) oder darin, den Dialog zu schließen.

![Der Dialog Reagieren, wenn DENIS nicht weiß, welches Netzwerkgerät den Datenverkehr trägt](../../docs/img/enforcement-respond-hand.png)

Ist nichts möglich, zeigt der Dialog keine Zeilen, nur den ersten Schritt, der das ändern würde („Durchsetzung einschalten“,
„Firewall-Konnektor hinzufügen“, „Tell DENIS which networks … routes“, „Schreib-Zugangsdaten öffnen“, „Von Hand auf einem Switch-Port
platzieren …“) und jede Ursache unter **Hier nicht verfügbar**. Ein Gerät, das **hands-off** ist, sagt das, mit dem Weg, es
aus der Liste zu entfernen.

Was nicht verfügbar ist, ist unter **Hier nicht verfügbar (n)** eingeklappt, mit **einer Zeile je Ursache**, nicht je Reaktion: ein Chip, der in Worten sagt, welche Art von Ursache es ist, ein einfacher Satz und ein Link **Lösung:** zu genau dem Bedienelement, das sie ändert. Die Chips:

| Chip | Bedeutung |
|---|---|
| Hardware | Das Gerät kann es nicht (ein Switch kann nicht ein einzelnes Gerät blockieren). Ändert sich nie. |
| Version | In dieser Version von DENIS nicht gebaut. |
| Einrichtung | Sie können es ändern: ein pausierter Konnektor, eine fehlende Einstellung, ein Switch ohne Schreib-Zugangsdaten, ausgeschaltete Durchsetzung. |
| Nur Labor | Ein Laborschalter unter *Einstellungen → Reaktionsrichtlinie* ist aus. |
| Berechtigung | Ihrem Konto fehlt die Berechtigung; ein anderer Administrator erteilt sie unter *Benutzer*. |
| Sicherheit | DENIS lehnt absichtlich ab, zum Beispiel weil das Gerät hands-off ist. |
| Daten | DENIS fehlen Informationen, zum Beispiel hat es das Gerät an keinem Switch-Port gesehen. |

**Die Adressen, die ein Gerät jetzt hat (4.2.1).** Überall, wo DENIS fragt, wo ein Gerät jetzt ist, gilt eine Regel:
welche Firewall in seinem Weg liegt, an welcher Adresse der Dialog Reagieren und die Automatisierung handeln und die
Prüfung, dass Adresse und Hardwareadresse eines Ziels zusammengehören. Die neueste Sichtung entscheidet. Die aktuelle
IPv4-Adresse eines Geräts ist seine neueste; eine andere IPv4-Adresse gilt nur dann als aktuell, wenn sie innerhalb
von zwei Minuten davon gesehen wurde (eine Schnittstelle, die wirklich zwei Adressen hat, wird die ganze Zeit mit
beiden gesehen). Jede ältere Adresse ist Geschichte: Ein Laptop, der von Port zu Port oder von Netzwerk zu Netzwerk
umzieht, wird danach beurteilt, wo er jetzt ist. Bei IPv6 zählt seine neueste Adresse, wenn sie innerhalb eines Tages
vor der neuesten Sichtung des Geräts gesehen wurde, und jede andere, die innerhalb von 15 Minuten vor der neuesten
Sichtung gesehen wurde. Netzwerkgeräte (Gateway, Router, Firewall, Switch, Access Point oder Controller) behalten jede
Adresse des letzten Tages, weil ihre Schnittstellenadressen selten und zu unterschiedlichen Zeiten gesehen werden.
Kennt DENIS das Gerät über mehrere Sensoren eines Standorts, zählen alle ihre Sichtungen als ein Gerät; ein Sensor
eines anderen Standorts fügt nie eine Adresse hinzu (zwei Standorte können dieselben privaten Adressen verwenden).
Eine mit zwei Hardwareadressen gesehene Adresse gehört der, die zuletzt mit ihr gesehen wurde; zwei Geräte, die
gleichzeitig mit ihr gesehen wurden, sind ein Widerspruch, und der Plan lehnt ab. Der Schutz gegen Adresskonflikte
(4.7.0: zwei Geräte, die jetzt laut Inventar allein die Zieladresse haben) nutzt dieselbe Regel: Eine Zeile, die mit
der Adresse gesehen wurde, bevor ein anderes Gerät sie übernahm, ist Geschichte und nie ein zweiter Inhaber; zwei
Geräte sind jetzt nur dann Inhaber, wenn beide bei IPv4 innerhalb von zwei Minuten voneinander, bei IPv6 innerhalb von
fünfzehn Minuten mit der Adresse gesehen wurden. Eine offene Warnung über einen Adresskonflikt lehnt eine Sperre der
Adresse ab, um die es in ihr geht, und eine Sperre nach Hardwareadresse eines Geräts, das sie nennt; eine über eine
andere Adresse des Geräts tut das nicht, ebenso wenig ein Konflikt, der nur aufgezeichnet wurde (4.11.0). Ein Gerät
mit kabelgebundener und WLAN-Schnittstelle hat zwei Hardwareadressen, also zwei aktuelle Adressen: Der Plan führt die
andere Schnittstelle unter dem auf, was die Aktion nicht abdeckt. Wenn Sie auf ein Gerät reagieren, nimmt die Aktion
seine neueste aktuelle Adresse in einem Netzwerk, das die Firewall routet, sonst seine neueste aktuelle IPv4-Adresse;
der Plan zeigt die Adresse, an der er handelt. Wurde ein anderes Gerät bis zu 15 Minuten vor diesem oder seither mit
der neuesten Adresse gesehen, kann DENIS nicht sagen, ob dieses Gerät zu ihr gewechselt ist oder nur einmal mit ihr
geantwortet hat: Es hat dann keine IPv4-Adresse für das Gerät und nimmt weder diese Adresse noch eine ältere (4.11.0).
Versuchen Sie es erneut, wenn das Gerät an einer eigenen Adresse gesehen wurde. Eine Adresse, die sich zwei verknüpfte
Schnittstellen eines Geräts teilen, ist die eigene des Geräts und kein Konflikt zwischen zwei Geräten, und die Aktion
betrifft die Schnittstelle, die zuletzt mit ihr gesehen wurde; eine Methode, die an der Hardwareadresse handelt, deckt
nur diese Schnittstelle ab. Können die Verknüpfungen zwischen Schnittstellen nicht gelesen werden, lehnt der Plan ab
oder fragt nach wie bei zwei Geräten. Der Plan beurteilt den Weg anhand jeder aktuellen Adresse des Geräts, nicht nur
dieser: Eine Firewall, die nur eine ältere routet, liegt nicht im Weg, und der Plan verlangt, ihre Warnung abzuhaken.
Verwendet ein Gerät zwei IPv4-Adressen gleichzeitig (innerhalb von zwei Minuten voneinander gesehen), trägt jede
Firewall, die nur eine davon routet, diese Warnung, egal welche Adresse zuletzt gesehen wurde (seit 4.10.1), sodass
die Automatisierung dann nicht handelt. Kann die Geräteliste nicht gelesen werden, fällt DENIS nicht auf eine Zeile
zurück: Der Weg ist nicht bekannt.

Die Ablehnungen für DENIS selbst, das Gateway und DNS- oder Verzeichnisserver (seit 4.10.1 eine Warnung, wenn nur ein
offener Port oder ein geratener Typ das sagt) betrachten weiterhin jede Adresse, die ein solches Gerät je hatte. Eine
Adresse, mit der es nur mehr als einen Tag vor seiner eigenen neuesten Sichtung gesehen wurde und mit der seither ein
anderes Gerät desselben Standorts gesehen wurde, führt nicht mehr zur Ablehnung: Stattdessen trägt der Plan die
Warnung `protected_earlier`, die eine Person abhakt, nachdem sie geprüft hat, dass das geschützte Gerät sie nicht mehr
verwendet; die Automatisierung handelt darauf nie. Eine link-lokale IPv6-Adresse (`fe80::`) verliert ihren Schutz nie
auf diese Weise. Eine Gateway-Adresse, die DENIS gefunden hat (manuell, zuversichtlich oder wahrscheinlich), lehnt
immer ab, wer auch immer zuletzt mit ihr gesehen wurde, wenn etwas anderes als DHCP-Antworten sie zeigt (eine Person
hat sie bestätigt, der erfassende Host routet darüber, sie trägt Internetverkehr, oder ein abgefragter Switch routet
dorthin). Eine Adresse, die nur DHCP-Antworten als Router nennen (in den letzten zwei Wochen), trägt stattdessen die
Warnung `protected_dhcp_router`: Eine Person hakt sie ab, nachdem sie geprüft hat, dass es nicht das Gateway ist; die
Automatisierung handelt nie darauf. Können die Gateway-Daten nicht gelesen werden, wird die Aktion abgelehnt (4.2.2).

**Das eigene Gerät des Konnektors (4.2.1).** Ein Konnektor handelt nie an dem Gerät, das er verwaltet: an der Adresse, die er zum
Erreichen eingerichtet hat, an jeder Adresse, die sein Gerät selbst über eine authentifizierte Verbindung auflistet, an jeder Hardwareadresse des Geräts
und an jeder Adresse, die irgendeine Zeile einer dieser Hardwareadressen (je Sensor) innerhalb eines Tages vor der neuesten Sichtung dieser Zeile
hatte, link-lokale eingeschlossen. Eine solche Adresse hört erst dann auf, dem Gerät selbst zu gehören, wenn ein anderes Gerät des
Standorts des Konnektors sie jetzt hat und mehr als eine Stunde (die größte Uhrzeitabweichung, die DENIS zwischen Sensoren
akzeptiert) nach dem Gerät des Konnektors mit ihr gesehen wurde; alles Geringere lehnt ab. Eine Adresse, die das Gerät nur kurz vor
langer Zeit hatte, ist nicht seine eigene.

**Welcher Konnektor im Weg des Geräts liegt (4.2).** Die Hauptgruppen enthalten nur, was DENIS als auf das Gerät wirkend kennt: eine
Firewall, deren *geroutete Netze* eine der aktuellen Adressen des Geräts enthalten, und den Switch-Port, den DENIS sicher
kennt. Entscheidend ist, wo das Gerät **jetzt** ist: Zieht ein
Gerät aus dem Netzwerk einer Firewall in das einer anderen, wird die Firewall, die nur seine ältere Adresse routet, unter
*Weitere Geräte* aufgeführt (eine Adresse der anderen Familie verliert nur, wenn sie zuletzt eine Stunde oder mehr zuvor gesehen wurde). Prüfungen, die
keine Adresse verpassen dürfen, die das Gerät kürzlich hatte (ein offener ARP-Konflikt, ein geschütztes Netzwerk, in dem das Gerät früher war),
behalten ihren längeren Rückblick. Alles andere wird weiterhin aufgeführt, nie verborgen, jedes auf eigener Zeile mit seinem Grund, und
nie empfohlen oder von der Automatisierung verwendet; der Plan verlangt, seine Warnung abzuhaken:

* **Ein anderes Gateway routet das Gerät** („192.168.12.10 is routed by Palo Alto PA-220, not by FortiGate 40F“).
* **Listet das Netzwerk dieses Geräts nicht / hat kein Netzwerk gesetzt**: DENIS kann es nicht sagen, weil die Firewall keine gerouteten
  Netzwerke hat, die die Adresse enthalten, oder gar keine.
* **Kennt dieses Gerät nicht**: Der Konnektor wirkt am Gerät selbst (ein Hypervisor, eine Cloud-Gruppe, NSX, Meraki,
  RADIUS), und DENIS hat nichts, was sagt, dass das Gerät eines seiner eigenen ist.

Jedes ist ein Eintrag unter **Weitere Geräte**, mit diesem Grund; eines zu wählen ist eine Wahl von Hand.

UniFi (die zonenbasierte Firewall-Richtlinie des Gateways und die Client-Sperre), SonicWall und WatchGuard zählen als Firewalls
im Weg, mit eigenen gerouteten Netzen, wie FortiGate oder Palo Alto: Setzen Sie sie am Konnektor, sonst bleiben sie
unter *Weitere Geräte*. **Port ausschalten** und **Port in das Quarantäne-VLAN verschieben** für ein Gerät laufen nur
über den Switch, an dem das Gerät laut DENIS angeschlossen ist: Die eigene Port-Aktion eines Routers, Controllers oder Hypervisors
handelt nie an einem Switch eines anderen Herstellers, und die Fähigkeitenliste markiert sie als *not the switch of this device*.

**Ort.** Der Dialog sagt, wo das Gerät angeschlossen ist (in der Zeile unter dem Titel und in der Liste der Netzwerkgeräte), woher DENIS es weiß (*vom Gerät selbst gemeldet*
über LLDP oder *aus der Weiterleitungstabelle des Switches gelernt*) und wie alt die Lesung ist („switch read 3 minutes ago“). Eine
LLDP-Ankündigung an einem Port, an dem die Weiterleitungstabelle desselben Switches das Gerät nicht mehr lernt, während sie es an einem
anderen Port lernt, ist, wo das Gerät war, nicht wo es ist: Die Weiterleitungstabelle gewinnt. Eine Zuordnung an einen anderen Port in den
letzten zwei Lesungen macht den Ort unsicher, bis die Lesungen übereinstimmen, deshalb wird inzwischen keine Port-Aktion vorgeschlagen. Seit 4.6.2 braucht eine Port-Aktion
außerdem, dass das Gerät das einzige ist, das der Switch in den letzten 7
Tagen an diesem Port zugeordnet hat (sein Zuordnungsverlauf): Ein stiller Access Point oder ein kleiner unverwalteter Switch zeigt nachts
ein paar Lesungen lang nur einen sprechenden Client, und den Port abzuschalten würde auch alles dahinter abschalten. Ein solcher Port ist *gemeinsam genutzt*, mit dem
Satz „The switch also placed n other devices on … in the last 7 days“, und keine Port-Aktion wird vorgeschlagen; ein Telefon,
das sich selbst am Port ankündigt, zählt nicht, und ein Gerät, das der Switch *hinter* dem Port zugeordnet hat (an dem Tag, an dem der
Port wie ein Schreibtisch-Switch oder ein belebter Port aussah), zählt. Der eigene Verlauf des Geräts an diesem Port muss 7 Tage zurückreichen: Bei einem
kürzlich hinzugefügten Switch oder einem erstmals gelesenen Port ist der Portverlauf kürzer als 7 Tage, der Dialog sagt das, und
es wird keine Port-Aktion vorgeschlagen, bis er es nicht mehr ist. Kann der Verlauf nicht gelesen werden, wird ebenfalls keine Port-Aktion vorgeschlagen.
Gegen die Ersatz-Switch-Daten der Tests getestet; nicht auf echten Geräten geprüft.

**Langsame Methoden.** Eine Methode, die einen Commit auf der Firewall braucht (PAN-OS: die Sperrregel von *Verbindung sperren*, die statischen Sperr-
und Quarantänegruppen), sagt das in ihrer Zeile und im Plandialog: Der Commit dauert auf einem PA-220 Minuten. Für schnelle
Eindämmung nutzen Sie *Gerät blockieren* mit der dynamischen Adressgruppe, die keinen Commit braucht und in Sekunden
wirkt. Sind für eine solche Methode weniger als 10 Minuten gewählt, sagt der Plan, dass die Zeit knapp ist (4.11.0):
Ein Commit kann 3 Minuten dauern, und das Aufheben noch einmal so lange.

Ein Gerät, das **hands-off** ist, bekommt nichts als diese Aussage. Jede Ablehnung und Warnung, die der Plan zeigt, trägt denselben Chip und Link **Lösung:** wie die Zeilen unter *Hier nicht verfügbar*.

## Switches, die nicht sagen können, wo ein Gerät ist

Ein Switch, der keine Weiterleitungstabelle liefert (der D-Link DGS-1100-08V2 ist einer), kann DENIS nicht sagen, an welchem Port ein Gerät hängt, deshalb werden Port-Aktionen daran abgelehnt. Ein Administrator kann ein Gerät von Hand auf einem Port platzieren (**experimentell**, siehe die [Schnelleinrichtung für D-Link](nac/snmp.md#schnelleinrichtung-d-link-dgs-1100) und den Switch-Leitfaden): Die Ablehnung wird dann zu einer abzuhakenden Warnung, nur das Ausschalten des Ports ist möglich, und die Zuordnung endet nach 30 Tagen oder wenn sich der Link des Ports ändert.

## Der Plandialog

Jede Aktion beginnt als Plan. Der Dialog zeigt in drei Zeilen, was DENIS tun würde, lässt Sie Konnektor und
Laufzeit wählen, führt auf, was er abschneiden würde, zeigt jede Ablehnung und Warnung und fragt nach Ihrer Begründung und Ihrem Passwort.
Auf einem Gerät ändert sich nichts, bis Sie auf Anwenden drücken.

**Was das umfasst.** Der Plan sagt genau, was die Aktion erreicht. Eine Aktion an einer Adresse (ein Gerät auf einer
Firewall blockieren, eine Quarantäne-Adressliste, Sitzungen nach Adresse beenden) deckt **diese eine Adresse** ab, IPv4 oder IPv6 wie genannt:
Die anderen Adressen des Geräts (eine zweite Schnittstelle, seine IPv6-Adresse neben der IPv4-Adresse, eine Adresse in einem anderen
Netzwerk) werden nicht abgedeckt, und der Plan führt die von DENIS in den letzten sieben Tagen gesehenen mit ihrem Alter auf, damit Sie
separat an ihnen handeln können; eine Adresse, die jetzt ein anderes Gerät, DENIS selbst oder das Gateway hat, wird weggelassen. Bei einem Gerät mit
mehreren Schnittstellen (4.11.0) handelt eine Aktion, die das Gerät nennt, an der Schnittstelle, die aktiv ist: Wurde seine eigene Zeile zuletzt
mehr als 15 Minuten vor einer anderen Schnittstelle des Geräts gesehen, nennt der Plan Hardwareadresse, Adresse und Switch-Port dieser
Schnittstelle. Eine automatische Aktion wechselt nicht: Sie wartet auf eine Person. Ein Konnektor, der an der Hardwareadresse handelt, sagt, dass er das Gerät über diese Adresse abdeckt.
Eine Datenflusssperre nennt ihr Protokoll und ihren Port oder sagt, dass sie jedes Protokoll und jeden Port abdeckt, wenn der Datenfluss keinen nennt,
und ob die Gegenrichtung abgedeckt ist. Dieselben Sätze werden mit der Aktion (*Aktive Reaktionen* und den
Details der Aktion), im Audit-Protokoll und in der Benachrichtigung aufbewahrt.

Im Dialog ist der Plan ein kurzer Block, **Was sich ändert** (was er tut, was er abdeckt, seine erste Grenze), mit **Details** darunter: die genauen Zeilen, was er abdeckt und nicht abdeckt, was er abschneidet, jede Grenze, ob er einen Neustart übersteht, wie er zurückgenommen wird, Hinweise und ob die Methode auf echten Geräten oder in der Sandbox des Herstellers getestet wurde. Warnungen folgen nur, wenn es welche gibt, mit den Kästchen, die nur eine Person zuerst abhaken darf. Bei **einer** Warnung ist ihr Häkchen die Bestätigung; bei zwei oder mehr folgt eine weitere Zeile, *I have read these n warnings*. Die **Begründung** ist Pflicht (5 bis 200 Zeichen, in Ihren eigenen Worten, weil sie ins Audit-Protokoll geht; sie wächst auf vier Zeilen und wird nie abgeschnitten) und beginnt leer. Die Fußzeile ist eine Zeile: *Nichts ändert sich, bis Sie anwenden*, wie viel vom Stundenlimit verbraucht ist, *Erneut prüfen*, Ihr Passwort, **Abbrechen** und **Anwenden** (auf einem Telefon stapelt sich die Fußzeile mit **Anwenden** zuerst). **Eine Verbindung sperren …** behält seine Felder (die aufgezeichnete Verbindung, Protokoll, Port, beide Richtungen) in einer kompakten Zeile, jedes mit einem Chip, der sagt, woher der Wert kam.

## Aktive Reaktionen

*Netzwerk → Reaktion* führt auf, was in Kraft ist, eine fehlgeschlagene Entfernung zuerst. Jede Zeile hat **Aufheben** (ohne Passwort), **Verlängern**
(Passwort; nicht bei *Sitzungen beenden*, das nichts Bleibendes hinterlässt, und nicht bei einem Datensatz von vor 4.1) und, wenn DENIS
eine Änderung nicht bestätigen konnte, **Jetzt prüfen**. Das Fenster eines Geräts zeigt dasselbe für dieses Gerät
(seit 4.11.0 auch eine gesperrte Verbindung des Geräts), und *Auf der Seite Reaktion zeigen* führt zur Zeile hier.
Seit 4.11.0 kennzeichnet die Geräteliste jedes solche Gerät mit *Aktive Reaktion*, für alle, die die Aktionen sehen
dürfen; auch die Kennzeichnung führt hierher. Ein *Sitzungen
beenden*, das DENIS nicht bestätigen konnte, bleibt zehn Minuten in der Liste, ohne Endzeit und ohne Aufheben: Es geschieht einmal und
lässt nichts in Kraft.

Die Zeitbegrenzung einer Aktion zählt ab dem Moment, in dem die Änderung in Kraft ist, nicht ab dem Klick: Solange eine Aktion startet
(ein Commit oder ein Deployment kann Minuten dauern), zeigt die Liste keinen Countdown. Hört DENIS auf zu warten, bevor das Gerät
geantwortet hat, ist die Aktion *nicht bestätigt*, und ihre Zeit zählt ab dann.

**Verlängern** bietet zwei Wege und zeigt das neue Ende als Uhrzeit, bevor Sie Ihr Passwort eingeben:

* **Zur verbleibenden Zeit hinzufügen** (der Standard): Bei 4 verbleibenden Minuten endet sie nach Hinzufügen von 15 Minuten in 19 Minuten.
* **So lange ab jetzt enden lassen**: Die Aktion endet 15 Minuten ab jetzt. Das kann sie nie früher enden lassen als geplant;
  DENIS sagt das und lehnt ab.

Wählen Sie *Dauerhaft*, um sie zu behalten, bis jemand sie aufhebt (haken Sie das Kästchen an). Das Audit-Protokoll hält fest, welcher Weg genutzt wurde, und die
alte und neue Endzeit. Die verbleibende Zeit wird in ganzen Minuten (aufgerundet) gehalten, sodass eine auf dem Gerät verlorene Aktion damit
wiederhergestellt werden kann, und wenn zwei Personen dieselbe Aktion im selben Moment verlängern, wird nur die erste geschrieben: Der zweiten
wird gesagt, dass sich die Aktion weiterbewegt hat, und sie kann es am neuen Ende erneut versuchen.

**Jetzt prüfen liest nur** (4.6.0). Eine Prüfung einer Aktion, das Zurücklesen der stündlichen Prüfung und der Plan ändern das Gerät nie.
Wo DENIS einen fehlenden Teil seiner eigenen Änderung selbst zurücksetzt (die MikroTik-Namenskette, ein verlorener Palo-Alto-Tag), ist das
ein eigener Schritt der stündlichen Prüfung, mit der Aktion festgehalten und protokolliert, und er wartet darauf, dass die Durchsetzung eingeschaltet und
ein Update bestätigt ist. Er ist ein neues Schreiben der Aktion und folgt daher auch dem, was eine neue Sperre befolgt (4.6.2): Solange der
Konnektor pausiert ist oder die von der Aktion benötigten Laborschalter aus sind, wird nichts zurückgesetzt; die Aktion hält fest, warum
(`repair_held` in ihrer Verifikation), und die Drift-Meldung sagt, dass DENIS es nicht geändert hat. Eine Aufhebung funktioniert weiterhin.

**Verlängern fragt die Schutzprüfungen erneut (4.10.1).** Ein Verlängern wird abgelehnt (`409 not_extendable`),
solange der Konnektor pausiert ist, und wenn das Gerät inzwischen eines geworden ist, das DENIS nie sperrt (Hands off,
das Gateway, DENIS selbst). Eine Aufhebung funktioniert weiterhin.

**Verlängern liest zuerst das Gerät.** Bevor das Ende verschoben wird, liest DENIS die Sperre vom Gerät zurück (außer wo der
Konnektor das Ende auf dem Gerät selbst erneuert, wie Palo Alto bei einem befristeten Tag). In Kraft oder geändert, aber noch da: Die
Verlängerung läuft. Nicht mehr auf dem Gerät (etwa von Hand entfernt), oder eingerichtet, aber noch nicht in Kraft: Die Verlängerung wird abgelehnt, das
Ende bleibt, und die Antwort sagt das (`409`, Code `block_not_on_device` für eine verschwundene Sperre, mit Ziel, Aktion und
Netzwerkgerät unter `respond`). Keine Antwort vom Gerät: als nicht bestätigt abgelehnt (`extend_unconfirmed`), das Ende bleibt.

**Eine Verlängerung wird zuerst aufgeschrieben (4.5.2).** Bevor das Gerät gefragt wird, hält DENIS die Absicht (das neue Ende, wer gefragt hat, welcher
Prozess) als offenen Schritt `extend_intent` der Aktion fest, in derselben Transaktion, die Zustand und Ende der Aktion prüft; nur eine Verlängerung einer
Aktion kann offen sein, sodass sich Geräteschreibvorgänge für eine Aktion nie verschränken (`409 extend_in_progress`). Ist die Geräteseite fertig, schließt eine Transaktion die
Absicht und verschiebt das Ende, nur wenn die Absicht noch offen ist und die Aktion noch das Ende hat, aus dem die Anfrage berechnet wurde. Das Ende im Journal
überschreitet daher nie das des Geräts: Hat das Gerät das neue Ende angenommen, aber das Journal konnte nicht geschrieben werden, oder stoppte der Prozess dazwischen, ist die Antwort
„unsicher“, das Ende bleibt, und die Absicht wird geschlossen, ohne die Verlängerung erneut zu senden. Seit 4.6.2 schließt eine Verlängerung, deren Aufruf an das Gerät
zurückgekehrt ist, ihre Absicht immer, bevor sie antwortet: durch Lesen des Geräts geklärt oder, wenn das Gerät nicht antwortet oder das Ende nicht
gespeichert werden kann, unter Beibehaltung des früheren Endes geschlossen. So wird eine Aufhebung oder das Ende der Sperre nie durch eine abgeschlossene Verlängerung zurückgehalten. Nur eine Absicht,
die ein gestoppter Prozess (oder ein Geräteaufruf, der nie zurückkehrt) hinterlassen hat, bleibt offen und wird durch *Lesen* des Geräts geschlossen (die nächste Verlängerung nach einer Wartezeit
oder der Abgleichjob). Eine Firewall, die keine Restzeit zeigt, kann nur gefragt werden, ob die Sperre da ist; DENIS behält das frühere Ende und
hebt dann auf.

**Eine Verlängerung und eine Aufhebung schreiben nie beide (4.5.2, dritte Durchsicht).** Der Anspruch der Aufhebung auf die Aktion ist ein Compare-and-Set in der Datenbank, das
abgelehnt wird, solange eine Verlängerung der Aktion offen ist (`extend_open`: „Another extend of this action is still running ...“), sodass eine Aufhebung nicht
zwischen dem Festhalten einer Verlängerung und ihrem Abschluss beginnen kann. Die letzte Prüfung der Verlängerung vor der Anfrage (Zustand und Ende der Aktion und dass ihr eigener Eintrag
noch offen ist) erfolgt unmittelbar vor der Anfrage an das Gerät; eine zuerst begonnene Aufhebung oder ein Eintrag, den ein Abschluss geschlossen hat, weil sein Prozess als
beendet galt, stoppt die Verlängerung, bevor etwas gesendet wird. Ein offener Eintrag, dessen Prozess verschwunden ist, wird durch Lesen des Geräts geschlossen (Sperre verschwunden oder noch
da; das frühere Ende bleibt), und die Aufhebung läuft weiter. Das Ergebnis einer Aufhebung wird nur von dem Anspruch festgehalten, der sie gesendet hat (der Anspruch trägt eine
Generation in der Verifikation der Aktion): Eine Übernahme, die den Anspruch ersetzt hat, während das Gerät gefragt wurde, wird nicht überschrieben. Was die Datenbank
nicht entscheiden kann, ist die Zeit zwischen der letzten Prüfung und der eigenen Anfrage des Konnektors und eine Wirkung einer bereits gesendeten Anfrage, die ein Gerät
spät anwendet: Dafür behält das Journal das frühere Ende und sagt das („DENIS keeps the earlier end“), ohne je ein späteres zu behaupten, das es nicht bestätigt hat.

**Die native Verlängerung fragt nach jedem Warten erneut ihre eigene Operation (4.5.3, vierte Durchsicht).** Die Erlaubnis für eine Verlängerung, die das Ende auf dem
Gerät selbst erneuert (Palo Altos befristete Registrierung), trägt den Journaleintrag der Verlängerung und die Anspruchsgeneration der Aktion, wie sie bei der
Datenbankprüfung waren. Nach der Prozesssperre und dem Lesen der registrierten Tags (beides kann so lange dauern, wie die Firewall braucht) und unmittelbar
vor der einen Anfrage fragt der Konnektor die Datenbank erneut: Der Eintrag muss noch die offene Verlängerung der Aktion und die Anspruchsgeneration
dieselbe sein. Ein abgeschlossener oder ersetzter Eintrag oder eine Aufhebung, die die Aktion beansprucht hat, sendet nichts. Eine bereits abgegangene Anfrage kann nicht zurückgezogen werden:
Das Ergebnis sagt dann, dass die Firewall das neue Timeout angenommen hat, während die Aktion weiterging, das Journal behält das frühere Ende, und DENIS hebt die
Adresse dann auf (die Firewall hält sie bis dahin eventuell länger).

**„Nichts wurde gesendet“ ist bewiesen, nicht angenommen (4.5.3, vierte Durchsicht).** Der Transport eines Konnektors, der die Lease im letzten Moment fragt
(ASA, FMC, FDM, Check Point, UniFi, FortiGate, seit 4.5.3 Palo Alto und seit 4.6.0 MikroTik und RADIUS CoA), unterscheidet: Das Tor lehnte vor der ersten
Anfrage des Schreibwegs ab (typisiertes `NotSent`: „DENIS sent nothing to the device, so nothing was changed“), eine Anfrage, die das Gerät mit einer
Ablehnung beantwortete (nichts geändert, also ist eine bei der Wiederholung verlorene Lease weiterhin „nicht gesendet“), eine Verbindung, die vor der Übertragung der Anfrage fehlschlug (DNS,
Verbindungsaufbau, TLS-Handshake oder Richtlinie: ebenfalls „nicht gesendet“, gesehen durch eine Sonde um den Transport des HTTP-Agenten, `nac_kit::wire`), und alles andere, was
„unbekannt“ bleibt und zurückgelesen wird (eine Anfrage, deren erstes Byte abging, eine frühere Anfrage, die vielleicht angekommen ist, ein Transport ohne Sonde). Die
frühere mögliche Wirkung ist ein eigenes Kennzeichen, sodass eine abgelehnte Wiederholung nie eine frühere Anfrage verbirgt, die angewendet worden sein kann. Eine Speicherung, die die ASA nicht angenommen hat
(`write memory`), lässt die Änderung in der laufenden Konfiguration; das Ergebnis sagt das nun in Worten, nicht nur als übersprungenen Schritt.

**Das Tor zwischen den Schritten einer Änderung (4.6.2).** Seit 4.6.2 nimmt jeder Konnektor je Anfrage ein Ticket (die neun oben seit 4.6.0, die
anderen dreizehn in 4.6.2). Das Ticket einer Anfrage, die anwendet oder verlängert, fragt unmittelbar vor dem Abgang der Anfrage drei Dinge: die Lease,
den Notschalter und die Update-Sperre. So stoppt ein ausgeschalteter Notschalter, ein Update, das beginnt, Änderungen zurückzuhalten, oder eine mitten
in einer Änderung mit mehreren Schritten verlorene Lease sie vor ihrem nächsten Schritt. Nichts weiter wird gesendet; was die früheren Schritte getan haben, bleibt auf dem Gerät,
DENIS liest das Gerät zurück, und die Aktion ist „nicht bestätigt“ (oder „teilweise“, wenn ein Schritt, der hätte rückgängig gemacht werden sollen, noch in Kraft ist),
nie „in Kraft“ und nie „aufgehoben“, auch wenn das Gerät die ganze Änderung zurückliest (ein ausgelassener Schritt, der nur nach bestem Bemühen war,
etwa das Beenden offener Verbindungen, eingeschlossen). Die Antwort sagt, warum („Enforcement was switched off while this action was under way, so DENIS
stopped before the next step“). Eine Aufhebung, ein Ablauf, das Entfernen einer Waise und das Rückgängigmachen eines fehlgeschlagenen Schritts werden nie durch den
Notschalter, das Stundenlimit oder die Laborschalter gestoppt (eine Aufhebung ist immer möglich); sie stoppen nur, wenn die Lease verloren ist, weil ein Knoten,
der nicht der Leader ist, nicht schreiben darf. An einem SNMP-Switch fragt der Bounce einer Quarantäne (der Port aus- und wieder eingeschaltet) für sein
„Aus“ wie ein Anwenden und für sein „Ein“ wie eine Aufhebung: Ein dazwischen gesetzter Notschalter lässt den Port nie aus. Dokumentiert und
durch Tests gegen simulierte Geräte geprüft (Szenario 4 der Durchsetzungs-Testumgebung und das Ersatzgerät jedes Konnektors); noch nicht auf
echten Geräten ausgeführt.

Was jeder Konnektor als eine Anfrage zählt, je Konnektor (aus dem Code dokumentiert, 4.6.2):

| Konnektor | Eine Anfrage, die ein Ticket nimmt | Was passiert, wenn das Tor sie zwischen Schritten stoppt |
|---|---|---|
| ASA, Check Point, FMC, FDM, FortiGate, MikroTik, Palo Alto, RADIUS CoA, UniFi | jede Anfrage, die etwas ändert, und jede Wiederholung | zurückgelesen; nicht bestätigt |
| SNMP-Switches | jedes SET (der Port, das VLAN, beide Hälften eines Bounce) | das „Ein“ eines Bounce wird nie vom Notschalter gestoppt |
| OPNsense, NSX-T | jede Anfrage, die etwas ändert, und jede Wiederholung nach einer Ratenbegrenzung | zurückgelesen; nicht bestätigt |
| Cisco Catalyst 9800 (WLC), Meraki, TP-Link Omada, WatchGuard | der eine Schreibvorgang einer Aktion und jede Wiederholung (eine Ratenbegrenzung, eine neue Anmeldung) | nichts wurde gesendet |
| SonicWall | das Adressobjekt, die Gruppe, der Commit | die noch nicht committeten Bearbeitungen werden verworfen (das Verwerfen wird nie vom Notschalter gestoppt) |
| AWS | jeder Aufruf, der kein Lesen und kein Probelauf ist (der Gruppentausch, die Markierungen) | zurückgelesen; eine ohne ihre Markierungen getauschte Schnittstelle wird trotzdem aus dem Datensatz aufgehoben |
| Azure, Proxmox | jedes `PUT`, `POST` und `DELETE` | zurückgelesen; nicht bestätigt |
| Hyper-V | der Start jedes Skripts, das etwas ändert | zurückgelesen; nicht bestätigt |
| Juniper SRX | die Bearbeitung, der Commit, der bestätigende Commit, jedes Löschen von Sitzungen | vor dem Commit: die Bearbeitung wird verworfen; vor der Bestätigung: der SRX nimmt die Änderung selbst zurück, wenn seine Bestätigungszeit abläuft, und sie wird nie als in Kraft gezählt |

Die Gerätesperre von SonicWall, OPNsense und NSX-T fragt die Lease und, bei einem Anwenden, den Notschalter erneut, sobald sie das Gerät hält.

**Die alten SNMP-Wege nehmen auch je SET ein Ticket (4.7.0).** Das erneute Einschalten eines Ports aus einer vor 4.2 geschriebenen Zeile (die Port-Wiederherstellung), der
Switch-Schreibtest, „Schreibtest Quarantäne-VLAN“ und der experimentelle generische Schreibtest fragten das Tor einmal zu Beginn. Seit 4.7.0
nimmt jedes ihrer SETs unmittelbar vor seinem Abgang ein eigenes Ticket, wie die SETs des Switch-Konnektors. Das Ticket eines Schreibtests fragt die
Lease, den Notschalter und die Update-Sperre: Der gesetzte Notschalter, ein Update, das beginnt, Änderungen zurückzuhalten, oder eine nach Testbeginn
verlorene Lease stoppt ihn vor seinem nächsten SET, nichts weiter wird geschrieben, und die Antwort sagt das (der VLAN-Schreibvorgang von „Schreibtest Quarantäne-VLAN“ ist dann
„skipped“; der generische Schreibtest sagt „skipped“ für den nicht geschriebenen Schritt und schließt den Datensatz dieses Schritts). Das SET, das zurücksetzt,
was ein Schreibtest kurz zuvor geändert hat (das „Ein“ des Bounce im generischen Test, das zurückgesetzte VLAN), und die Port-Wiederherstellung fragen nur die Lease:
Der Notschalter stoppt sie nie (eine Aufhebung ist immer möglich). Ein Knoten, der die Lease verloren hat, sendet nichts und lässt den Datensatz, wie
er war. Dokumentiert und durch Tests gegen einen simulierten Switch auf Loopback geprüft; noch nicht auf echten Geräten ausgeführt.

Seit 4.6.0 können die neun Konnektoren, die die Lease im letzten Moment fragen, eine Änderung auf keinem anderen Weg senden (seit 4.6.2 jeder Konnektor): Eine Anfrage, die etwas ändert, braucht ein Ticket, das nur die
Erlaubnis des Tors für diese Aktion ausgibt, und eine Anfrage ohne Ticket wird abgelehnt, bevor etwas gesendet wird (dokumentiert; geprüft durch
Quellcode-Scans und Tests gegen simulierte Geräte, nicht auf echten Geräten). Zwei Schreibvorgänge wurden so gefunden und laufen nun durch das Tor:
Die stündliche Palo-Alto-Prüfung beendete die offenen Sitzungen einer nicht bestätigten Tag-Sperre, ohne die Update-Sperren, die Lease oder den Notschalter
zu fragen (nun fragt sie alle drei; solange eines ablehnt, werden die Sitzungen nicht beendet, und die Zeile wird wie vor 4.6.0 bestätigt, weil die
Firewall die Sperre durchsetzt), und MikroTik fragt nun die Lease vor jeder Anfrage statt nur zwischen den Schritten.

**Wann eine Aktion endet (4.7.0).** Eine Aktion ist 30 Sekunden nach dem angezeigten Ende fällig (spät, nie früh: Der Puffer
deckt einen Failover auf einen Knoten ab, dessen Uhr vorgeht). Der Ablaufjob sieht nicht mehr alle 10 Sekunden nach. Er liest die
früheste Fälligkeit aus der Datenbank, wenn DENIS startet, nach jedem seiner Durchläufe und immer wenn dieses DENIS eine
Aktion schreibt, die ein Ende, ein früheres Ende, einen neuen Zustand oder eine neue Wiederholungszeit bekommt; dann schläft er bis zu diesem Moment, aber ein Durchlauf beginnt nie
früher als 10 Sekunden nach dem vorherigen (20 Sekunden nach einem Start), sodass eine Aktion innerhalb von 10 Sekunden nach Fälligkeit endet,
höchstens 30. Als Rückversicherung
führt er mindestens alle 30 Sekunden einen vollen Durchlauf aus, sodass auch ein von einem anderen Knoten geschriebenes Ende oder ein verlorener Weckruf höchstens
30 Sekunden nach Fälligkeit behandelt wird. Eine fehlgeschlagene oder abgelehnte Entfernung wird nach eigenem Zeitplan erneut versucht (eine
Minute, fünf Minuten, eine Viertelstunde, dann stündlich); eine Aktion, die ein Durchlauf nicht nehmen konnte (eine noch offene Verlängerung),
wird 10 Sekunden später erneut angeboten. Der erste Durchlauf nach einem Start wartet wie zuvor 20 Sekunden. Dokumentiert und durch
Tests mit Testuhr geprüft (`nac_jobs_tests`); nicht auf echten Geräten gemessen.

**Ein langsames Gerät hält die anderen nicht auf (4.10.1).** Der Ablauf-Job hebt auf bis zu vier Geräten gleichzeitig
auf; die Aufhebungen auf einem Gerät folgen weiterhin aufeinander. Während er auf ein langsames Gerät wartet (ein
Deployment auf einer Cisco-Firewall dauert Minuten), liest er das Journal alle 10 Sekunden erneut und hebt auf, was
auf den anderen Geräten fällig geworden ist. Die stündliche Prüfung lässt ein Gerät, das eine Minute lang nichts
gesagt hat, bis zu ihrem nächsten Durchgang liegen und macht mit den anderen weiter. Nach dem Neustart einer
Palo-Alto-Firewall, die ihre Tags verloren hat, markiert DENIS zuerst jede betroffene Sperre als nicht bestätigt und
registriert dann die Tags erneut, höchstens zwei Minuten je Durchgang; der nächste Durchgang macht weiter. Grenzen:
Mehr als vier Geräte, die gleichzeitig nicht antworten, lassen die anderen weiterhin warten, und mehrere Aufhebungen
auf einer Cisco FTD werden nacheinander deployt.

**Die Jobs laufen die ganze Menge über mehrere Takte ab (4.5.3, vierte Durchsicht).** Ein Durchlauf des Ablaufjobs liest höchstens 40 Seiten zu 50 Zeilen. Ein dort
endender Durchlauf merkt sich seine Stelle (`nac.expiry_cursor`, eine Speichereinstellung, die Neustart und Failover übersteht); der nächste Durchlauf macht dahinter weiter, und wenn er
das Ende der Menge erreicht, läuft er vom Anfang bis zu der Stelle, an der er begann, und löscht die Stelle. Zeilen, die nach ihrem Versuch fällig bleiben (eine offene
Verlängerung, ein Datensatz, den diese Version nicht versteht), können daher die Zeilen dahinter nicht davon abhalten, je angeboten zu werden: Jede fällige Zeile wird
innerhalb von (Zeilen / 2 000) + 1 Durchläufen angeboten. `more` in der Zusammenfassung des Durchlaufs bedeutet genau „die ganze Menge wurde nicht abgedeckt“. Das Nachtragen fehlender Enden
(`nac.backfill_cursor`), das Abschließen offener Verlängerungen (`nac.settle_cursor`) und der Startdurchlauf des Abgleichjobs (`nac.sweep_cursor`, unter der
Start-ID des Prozesses) merken sich ihre Stelle auf dieselbe Weise. Ob eine zurückrollende Aktion fällig ist, hängt davon ab, wer sie beansprucht hat; das wird aus dem JSON der Zeile
durch die eine Funktion gelesen, die jeder andere Teil von DENIS verwendet (eine oberste Zeichenkette `claimed_by`), in Rust, nach einem begrenzten SQL-Vorfilter, sodass SQLite und
PostgreSQL bei einer alten Schreibweise nicht abweichen können, und die Uhrschwellen werden in Rust berechnet (eine extreme Uhr läuft nicht mehr über das `bigint`
von PostgreSQL). Der stündliche Gang des Abgleichjobs stützt sich für seinen Fortschritt weiterhin auf das eigene `last_checked_at` jeder Zeile (eine Zeile, deren Prüfung nicht gespeichert werden kann,
kommt beim nächsten stündlichen Gang wieder an den Anfang) und liest höchstens 100 000 Zeilen je Durchlauf.

**Einzelheiten zur Wiederherstellung (4.5.2).** Ein Ergebnis, das die Datenbank ablehnt, wird nie als der Erfolg gemeldet, den es nicht bestätigt hat: Ein Anwenden antwortet `unconfirmed`
(Code `not_recorded`), und die Zeile bleibt mit ihrem Ende `pending`, bis der Abgleichjob das Gerät liest; eine Entfernung antwortet `rollback_failed` (Code
`not_recorded`) und bleibt `rolling_back` bis zum nächsten Versuch. Eine befristete Aktion, die eine ältere Version aktiv mit Laufzeit, aber ohne Ende hinterlassen hat, bekommt
das vorgesehene Ende (Wirkzeitpunkt plus Laufzeit; liegt das längst zurück, eine Stunde ab jetzt, damit sie noch verlängert werden kann), einmalig, protokolliert
`nac.end_backfilled`. Die Abfrage des Ablaufjobs wendet vor ihrem Limit dieselbe Wartezeit wie seine Übernahmeregel an (10 Minuten für ein Zurückrollen, das ein anderer Prozessstart hinterlassen hat, 45 für
diesen), sodass nicht fällige Zurückrollvorgänge keine fälligen verbergen können. Der Abgleichjob liest höchstens 200 Geräte je Durchlauf, Zeilen im
Zweifel zuerst, dann die am längsten nicht gelesenen; der erste Durchlauf nach einem Start läuft über die nächsten Fünf-Minuten-Takte weiter, bis er jede Zeile gelesen hat. Ist die
Sperre verschwunden, fragt die Konsole *Erneut sperren…*: Bei Ja öffnet sich der normale Dialog **Reagieren** für dasselbe Ziel, dieselbe Aktion und
dasselbe Netzwerkgerät mit der von Ihnen für die Verlängerung gewählten Laufzeit (sonst der ursprünglichen), sodass Plan, Warnungen, Bestätigungen, Passwort,
Notschalter, Limits und Laborschalter wie bei jeder neuen Sperre gelten; bei *Abbrechen* ändert sich nichts. DENIS macht die neue Sperre nie von
selbst. Die alte Aktion bleibt, wie sie ist, bis das nächste Zurücklesen sie als außerhalb von DENIS geändert schließt oder Sie sie aufheben.

Läuft ein Plan im Dialog ab und wird neu erstellt, bleibt eine abgehakte Warnung nur dann abgehakt, wenn sie wieder dieselben Worte
sagt; *I have read the warnings* wird immer neu gefragt, wenn sich die Warnungen geändert haben.

![Die Liste der aktiven Reaktionen](../../docs/img/enforcement-active.png)

### Aktionen ohne Endzeit (4.7.0)

Zwei Arten von Aktionen entstanden über einen Weg, den DENIS nicht mehr nutzt, und beide haben keine Endzeit, und eine hat auch keinen Aktionstyp (eine Port-Zeile der ersten Portsteuerung mit Aktionstyp, aber ohne Zielschlüssel, wird genauso geschlossen): Sie bleiben
in Kraft, bis eine Person sie aufhebt, und DENIS hebt nie selbst eine auf (eine Wartezeit gilt für sie nicht). Zustand
zeigt **eine** Notiz für beide (Code `nac_no_end`), „N actions made by DENIS through a route it no longer uses have no end time“,
mit der Gesamtzahl und der Anzahl je Art von Konnektor; `GET /api/nac` trägt die Zahlen als `without_end`, über die Standorte, die der Leser sehen darf (die Notiz zählt jeden Standort)
(`snmp_port`, `old_block`). Die Notiz verschwindet, wenn die letzte solche Aktion aufgehoben oder geschlossen ist. Port-Aktionen werden aus der
Liste unter *Netzwerk, Reaktion, Derzeit von DENIS blockiert* aufgehoben; Sperren der alten Block-Anfrage werden von Hand auf dem Gerät aufgehoben
(seit 4.9.0, siehe unten). Beide können mit *Von Hand gelöst …* geschlossen werden, wenn DENIS sie nicht aufheben kann (das Passwort, eine Begründung und das Häkchen, wo DENIS das Gerät nicht lesen kann; dieselbe Anfrage,
`POST /api/nac/actions/{id}/resolved-by-hand`).

**Sperren der alten Block-Anfrage beim Update auf 4.9.0.** Bei jedem Start sucht DENIS 4.9.0 in jeder Datenbank (SQLite und
PostgreSQL, jeder Mandant) nach Sperren der eigenen Block-Anfrage eines Konnektors (bis 4.6), die noch in Kraft sind. Es
berührt dafür nie ein Gerät, schließt nie einen Datensatz und löscht nie einen:

* **UniFi-Client-Sperren** werden zu gewöhnlichen Aktionen des Menüs Reagieren (*Gerät blockieren*, Methode `block_sta`, ohne
  Endzeit), wenn der Datensatz den Controller und den Standort nennt, auf den der Konnektor jetzt zeigt. Ihr *Aufheben* läuft dann über
  denselben Weg wie jede andere Aktion: dasselbe `unblock-sta` am Controller wie zuvor, und der Controller wird zurückgelesen,
  bevor der Datensatz *restored* sagt. Der Datensatz behält seine Nummer und alten Details und gewinnt Controller und Standort
  (wie jede neue Aktion sie festhält), sodass eine Aufhebung, nachdem der Konnektor auf einen anderen Controller oder Standort gezeigt wurde,
  abgelehnt wird (*Entfernen fehlgeschlagen*) und nie dorthin gesendet wird; das Audit-Protokoll hat je Datensatz einen Eintrag `nac.unifi.legacy_converted`. Ein
  Datensatz, der einen anderen Controller oder Standort nennt oder nicht sagt, welchen, wird nicht zu einer Aktion gemacht: Er wird als *braucht
  Aufmerksamkeit* markiert (`nac_old_row_other_destination`, unten). Ein Datensatz, den ein 4.9.0-Build vor dieser Prüfung zu einer Aktion gemacht hat,
  bekommt den Controller und Standort, die seine eigenen Details nennen (`nac.unifi.legacy_destination` im Audit-Protokoll).
* **Jeder andere Datensatz** wird als *braucht Aufmerksamkeit* markiert, und Zustand nennt jeden mit der Datensatznummer, was er sperrt, dem
  Konnektor und dem manuellen Schritt: Heben Sie die Sperre selbst am Gerät auf (Name oder Kommentar des Eintrags beginnt mit `DENIS`;
  siehe die Seite des Konnektors) und schließen Sie den Datensatz dann mit *Von Hand gelöst*. Der Code sagt, warum: `nac_old_row_manual_release`
  für einen Datensatz jeder anderen Art (FortiGate, PAN-OS, SonicWall, OPNsense, Check Point, Juniper, NSX, MikroTik, WatchGuard,
  Meraki, AWS, Azure, Hyper-V, Proxmox, RADIUS CoA) und für einen UniFi-Datensatz, dessen Client bereits eine andere Aktion in Kraft
  hält oder dessen Adresse keine Hardwareadresse ist; `nac_old_row_other_destination` für einen UniFi-Datensatz, der einen anderen
  Controller oder Standort nennt, als der Konnektor jetzt hat, oder nicht sagt, welchen (entfernen Sie die Sperre auf dem Controller und Standort, wo
  sie gemacht wurde); `nac_old_row_connector_gone`, wenn sein Konnektor entfernt wurde oder einer Art ist, die diese Version nicht kennt;
  `nac_old_row_no_target`, wenn der Datensatz nicht sagt, was gesperrt wurde. Seit 4.9.0
  hebt DENIS eine solche Sperre nicht mehr selbst auf: Die Aufhebung der alten Block-Anfrage wurde entfernt (Entscheidung vom 2026-12-15,
  ADR 0023), weil keine Installation eine offen hatte und der Aktionsweg mehrere Arten falsch aufheben würde.

Hat eine Datenbank keinen solchen Datensatz mehr, hält DENIS das einmal fest (Einstellungsschlüssel `nac.legacy_rows.none_left`). Nach dem Update auf
4.8 zurückzugehen ist sicher: 4.8 liest einen umgewandelten UniFi-Datensatz als Aktion und hebt ihn mit demselben Controller-Aufruf auf (im Code gelesen, nicht an einem Controller ausprobiert).

**Port-Aktionen von vor 4.2.** Die erste Portsteuerung (4.0 und 4.1) schaltete Switch-Ports aus. *Aktivieren* (oder *Aufheben …*)
schaltet den Port wieder ein und liest ihn zurück. Wo DENIS das nicht kann (siehe oben *Ein von der ersten Portsteuerung
ausgeschalteter Switch-Port*), liest *Von Hand gelöst* zuerst den Port: noch aus, wird nichts geschlossen (`still_present`); an, wird der
Datensatz als geprüft geschlossen; nicht lesbar, schließt ihn nur Ihr Häkchen. Auf den Switch wird nichts geschrieben. Solange eine andere Aktion
den Switch hält (zum Beispiel läuft *Aktivieren* desselben Datensatzes), wird nichts geschlossen, ob abgehakt oder nicht: Die Antwort ist `switch_busy`;
versuchen Sie es gleich noch einmal. Der Datensatz des Schließens (sein Eintrag im Zustandsprotokoll und der Audit-Eintrag) sagt, ob DENIS den
Port gelesen hat (`device_checked: true`) oder auf Ihr Wort geschlossen wurde (`device_checked: false`).

*Bekannte Grenze (beste Vermutung aus dem Code, nicht an einem Switch ausprobiert).* Ein von 4.0.x geschriebener Datensatz enthält keine Adresse des Switches, nur
seine ID, deshalb kann DENIS nicht feststellen, dass die ID nun ein anderes Gerät bezeichnet. Hat ein Switch-Eintrag seine ID behalten, aber ein anderes
Gerät bekommen und ist dort ein Port mit demselben Namen am selben Index eingeschaltet, schließt *Von Hand gelöst* den alten Datensatz als
geprüft (`device_checked: true`), und *Aktivieren* würde diesen Port einschalten. Datensätze ab 4.1.0 enthalten die Adresse und werden
in diesem Fall abgelehnt (`switch_changed`, `cannot_tell`). Der 4.0.x-Code ist eingefroren und unverändert; haben Sie einen Switch unter
derselben ID ersetzt, sehen Sie sich Switch und Port des Datensatzes an, bevor Sie ihn schließen.

**Über die alte Block-Anfrage gemachte Sperren.** Bis 4.6 konnte eine Sperre auch über die eigene Anfrage *Blockieren…* des
Konnektors gemacht werden (in 4.7.0 ausgemustert). Die Liste markiert jede davon als „Alte Block-Anfrage“ (`legacy: true` in
`GET /api/nac/connectors/blocked` und in `GET /api/nac/actions`). Seit 4.9.0 hebt DENIS sie nicht auf (UniFi-Client-Sperren ausgenommen, die die Startprüfung in gewöhnliche Aktionen umwandelt): *Aufheben* an einem solchen Datensatz antwortet `409` mit
`code: legacy_row` und dem Satz, dass der Datensatz eine manuelle Aufhebung braucht, und an kein Gerät wird etwas gesendet.
`POST /api/nac/connectors/{id}/plan` und `/apply` mit `action: unblock` antworten `410` mit `code: retired`, wie eine Sperre seit
4.7.0. Heben Sie die Sperre selbst am Gerät auf und schließen Sie den Datensatz dann mit *Von Hand gelöst …*: eine Begründung, Ihr Passwort und
das Häkchen, das sagt, dass Sie sie entfernt haben. DENIS sendet nichts und prüft nichts; es schließt den Datensatz als *Außerhalb von DENIS geändert*, nicht
als aufgehoben, und protokolliert es (`nac.<kind>.closed_by_hand`).

### Die Zustände einer Aktion

Jede Aktion hat einen Zustand. Skripte lesen ihn als `state` in `GET /api/nac/actions` (die Wörter unten stehen daneben in
`state_info`). `disabled` ist der historische Name für „in Kraft und bestätigt“. *Aktive* Zustände können noch auf einem
Gerät wirken, und ein Ziel hat nur eine aktive Aktion zur selben Zeit; die anderen sind Verlauf. Die Spalte *Darf* ist das, was die
Schaltflächen und die API in diesem Zustand annehmen, und *Geht zu* ist jeder Wechsel, den der Code von dort macht. Die Tabelle ist aus
dem Code (`src/nac_state.rs`) geschrieben, und ein Test schlägt fehl, wenn sie abweicht. Seit 4.6.0 prüft DENIS jeden Zustandswechsel
gegen diese Tabelle: Ein nicht aufgeführter Wechsel wird in dieser Version noch festgehalten und in der
Zustandsgeschichte der Aktion (`unlisted_move`, Grund `unlisted`) und im Log markiert, damit er auffindbar ist; Zustand zählt die der letzten
30 Tage; die eigenen Tests von DENIS schlagen daran fehl.

<!-- states:begin -->

| Zustand (`state`) | Wörter | Aktiv | Farbe | Ergebniswort | Darf | Geht zu |
|---|---|---|---|---|---|---|
| `pending` | Startet | ja | warn | `pending` | nichts | `disabled`, `unconfirmed`, `partial`, `failed`, `completed` |
| `disabled` | In Kraft | ja | neutral | `enforced` | `check`, `release`, `extend`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `unconfirmed` | Nicht bestätigt | ja | warn | `unconfirmed` | `check`, `release`, `extend`, `resolve_by_hand` | `disabled`, `partial`, `rolling_back`, `restored`, `restored_elsewhere`, `failed`, `completed` |
| `partial` | Teilweise erledigt | ja | warn | `partial` | `check`, `release`, `resolve_by_hand` | `unconfirmed`, `rolling_back`, `restored`, `restored_elsewhere` |
| `rolling_back` | Wird entfernt | ja | warn | `rolling_back` | nichts | `disabled`, `unconfirmed`, `partial`, `rolling_back`, `rollback_failed`, `restored`, `completed` |
| `rollback_failed` | Entfernen fehlgeschlagen | ja | bad | `rollback_failed` | `release`, `retry`, `resolve_by_hand` | `rolling_back`, `restored`, `restored_elsewhere` |
| `restored` | Aufgehoben | nein (Verlauf) | ok | `restored` | nichts | nichts |
| `restored_elsewhere` | Außerhalb von DENIS geändert | nein (Verlauf) | neutral | `restored` | nichts | nichts |
| `failed` | Fehlgeschlagen | nein (Verlauf) | bad | `failed` | nichts | `unconfirmed` |
| `completed` | Erledigt | nein (Verlauf) | ok | `completed` | nichts | nichts |

<!-- states:end -->

Das Detailfenster der Aktion liest sich in klaren Worten: Die Zeitleiste sagt „Startet → In Kraft“, und jeder Schritt auf dem Gerät sagt
*Erledigt*, *Vom Gerät abgelehnt*, *Nicht nötig* oder *Keine klare Antwort*. Fahren Sie über ein Wort, um den Rohwert zu sehen, nach dem der Support
fragen kann. Eine Entfernung, die die Sache bereits weg vorfindet (ein WLAN-Client, der ging, bevor seine Zeile gelöscht wurde), zählt als *Nicht nötig*,
nicht als Ablehnung.

Auf SQLite wird jedes Schreiben des Aktionsdatensatzes (die vor dem Ändern des Geräts geschriebene Absicht, jeder Schritt, jeder
Zustandswechsel, ein genommener Plan) auf die Festplatte synchronisiert, bevor DENIS antwortet oder weitermacht (4.6.0): Ein Stromausfall nimmt keine Aktion zurück,
auf die DENIS bereits gehandelt hat. Der Rest der Datenbank (Geräte, Datenverkehr, Metriken) wird wie zuvor seltener synchronisiert, sodass ein Stromausfall ihre letzten Momente verlieren kann. PostgreSQL synchronisiert jeden Commit nach seinen eigenen Einstellungen.

## Regelaktionen

**Neu in 4.2.** „Eine Reaktion vorbereiten, die ich freigebe“ tut von selbst nichts. „Automatisch reagieren“ ist
**experimentell**: Es wurde nur gegen simulierte Konnektoren getestet, nicht auf echten Geräten. Die API steht unter
[API: rule actions](api.md#regelaktionen).

Jede eigene Regel (eine IT-Regel oder OT-Regel auf der Seite Regeln) und jede Zonenrichtlinie und Positivliste hat eine
Einstellung, **Wenn diese Regel zutrifft**, mit drei Möglichkeiten. Sie erscheint, sobald die Regel gespeichert ist.

* **Nur benachrichtigen** (der Standard). Sie erhalten eine Warnung. DENIS ändert nichts an Ihrem Netzwerk.
* **Eine Reaktion vorbereiten, die ich freigebe.** DENIS macht eine Sperre bereit; nichts passiert, bis Sie sie mit Ihrem
  Passwort freigeben.
* **Automatisch reagieren** (*experimentell*). DENIS sperrt von selbst, für begrenzte Zeit, und meldet es Ihnen; Sie können es
  rückgängig machen.

Unter der Wahl zeigt **Was das bewirken würde**, wie oft die Regel in den letzten 7 Tagen zugetroffen hätte, bei welchen
Geräten, was bei jedem passiert wäre und über welchen Konnektor, und etwa wie viele Reaktionen pro Tag auf
Sie warten würden. Bei einer gespeicherten Regel zählt es die eigenen Warnungen der Regel; bei einer IT- oder OT-Regel, die Sie gerade bearbeiten, ist es eine Schätzung
aus dem, was DENIS gelernt hat (dieselben Zahlen wie beim eigenen Probelauf der Regel). Ein Gerät, für das DENIS nie eine Reaktion vorbereitet,
wird als *nie* mit dem Grund aufgeführt: Industriegeräte (außer dem Absender, den eine OT-Regel nennt), DENIS selbst, das
Gateway, Netzwerkgeräte und Server sowie die Hands-off-Liste. Eine Regel, die mehr als 20 Reaktionen pro Tag vorbereiten würde,
verlangt zuerst ein Häkchen.

**Welche Regel was kann.**

| Regel | Handelt an | Zur Freigabe vorbereiten | Automatisch |
|---|---|---|---|
| Zonenrichtlinie (Verbot) | dem Gerät, das sie verletzt hat | Gerät sperren, Quarantäne | Gerät sperren, Quarantäne |
| Positivliste | dem Gerät, das sie verletzt hat | Gerät sperren, Quarantäne | Gerät sperren, Quarantäne |
| IT-Regel | dem Gerät oder nur seiner Verbindung zu dieser Adresse und diesem Port | Verbindung sperren (Standard), Gerät sperren, Quarantäne | Verbindung sperren, Gerät sperren |
| OT-Regel | dem **Absender** des Befehls, nie dem Ziel (der SPS) | Verbindung des Absenders zum Ziel sperren (Standard), Absender in Quarantäne setzen | nie |

Eingebaute Regeln bleiben in 4.2 bei „nur benachrichtigen“.

**Nach einem Upgrade.** Eine Richtlinie, die das Sperren von Geräten anbot (die 4.1-Einstellung), wird auf „vorbereiten“ gesetzt, über den besten
Konnektor im Weg des Geräts. Eine in 4.1 für automatische Durchsetzung markierte Richtlinie bleibt automatisch und live: Ein Upgrade
macht eine bewusste Markierung nicht rückgängig.

### Wartet auf Ihre Freigabe

Eine auf „vorbereiten“ gesetzte Regel macht aus einem Treffer eine Reaktion, die auf Sie wartet: unter **Netzwerk → Reaktion** (erster Abschnitt),
auf der Seite Warnungen, im Panel des Geräts und hinter der Glocke („Laptop-17 broke 'Cameras: no internet'. A response is
ready for your approval.“). Eine Zonenrichtlinie oder Positivliste bereitet eine nach 3 getrennten Minuten innerhalb von 10 Minuten vor; eine
IT- oder OT-Regel beim ersten Treffer. Jede Zeile sagt, welche Regel zugetroffen hat, wie oft und wann zuletzt, und was bereitsteht: die
Reaktion, wie lange (1 Stunde, sofern die Regel nichts anderes sagt) und über welchen Konnektor, mit dem Grund, aus dem DENIS ihn gewählt hat:

1. eine Firewall im Weg des Geräts (*verifiziert*: Sie routet das Netzwerk des Geräts und ist sein Gateway), das spezifischste
   Netzwerk zuerst. Die Adresse, die ein Controller für das Gerät meldet (UniFi, Meraki, Omada und die anderen, die Clients lesen), zählt
   als Ort, an dem das Gerät jetzt ist, sodass ein Gerät, das hinter einen für DENIS unsichtbaren Router umgezogen ist, trotzdem zugeordnet wird; die Karte sagt, wie
   und wo der Controller es sieht;
2. ein Konnektor, der *dieses Gerät direkt steuert* (ein Controller oder Hypervisor), nur wenn er das Gerät gerade als einen
   eigenen Client auflistet: DENIS liest die Clients der Konnektoren, die das anbieten (schalten Sie *Clients lesen* ein), ordnet
   sie nach Hardwareadresse zu und vertraut einer nicht veralteten Lesung und einem Client, der online ist und vom Controller
   innerhalb von drei Leseintervallen gesehen wurde. Ein nicht an einen Standort gebundener Konnektor zählt nur, wenn die Hardwareadresse zu Geräten
   eines Standorts gehört: Ein an zwei Standorten bekanntes Gerät wird nur von einem an den richtigen Standort gebundenen Konnektor aufgelistet. Die Karte sagt, wie der Controller es sieht (im WLAN an einem Access Point oder kabelgebunden hinter einem Switch). Das ist ein Beleg, kein Beweis, dass der Datenverkehr stoppt: Das Ergebnis der Aktion ist das eigene Zurücklesen des Controllers. Ein Konnektor, der das
   Gerät nicht auflistet, wird nie für Sie gewählt; Sie können ihn dennoch wählen, wenn Sie die Reaktion prüfen, mit seiner Warnung;
3. eine Firewall, die *für das Routing dieses Netzes eingerichtet (nicht geprüft)* ist;
4. bei einer Quarantäne *der Switch-Port, an dem das Gerät hängt*, nur wenn DENIS diesen Port sicher kennt und nichts anderes
   dahinter ist.

Kann DENIS nicht feststellen, welche Firewall im Weg des Geräts liegt, wird die Reaktion trotzdem vorbereitet, und Sie wählen die
Firewall beim Prüfen; der Plandialog verlangt dann, die Warnung zum Weg abzuhaken. Ein in der Regel gewählter Konnektor wird
verwendet, wenn er handeln kann, und die Zeile sagt es, wenn er nicht kann.

* **Prüfen ...** öffnet den normalen Plandialog, ausgefüllt. Ihre eigene Begründung, jedes Warnhäkchen und Ihr Passwort bleiben
  Pflicht: Ein Klick öffnet einen fertigen Dialog, er sperrt nie von selbst.
* **Jetzt nicht** blendet sie für 4 Stunden, 1 Tag oder 3 Tage aus. Sie kommt nur zurück, wenn die Regel danach erneut zutrifft. Eine auf
  automatisches Reagieren gesetzte Regel handelt inzwischen auch nicht danach.
* **Ablehnen**: *Das ist für dieses Gerät normal* oder *Die Regel ist hier falsch*. Keine neue Reaktion für dieses Gerät und diese Regel,
  bis sich die Regel ändert; das zweite bietet an, eine Ausnahme hinzuzufügen.

Ein Gerät und eine Regel haben höchstens eine wartende Reaktion. Eine Regel hat höchstens 20 wartende gleichzeitig und 10 neue pro Stunde;
darüber sagt die Liste, dass die Regel zu breit sein kann, und bietet **Regel auf „nur benachrichtigen“ stellen** an. Keine Reaktion wird
für ein Gerät auf der Hands-off-Liste vorbereitet, für das Gerät eines Konnektors oder Switches oder solange DENIS eine Aktion am
Gerät hat und eine Stunde nach ihrem Ende. DENIS prüft eine wartende Reaktion alle 5 Minuten erneut: Sie wird geschlossen, wenn die
Regel ausgeschaltet, gelöscht oder auf nur benachrichtigen gesetzt wird, wenn das Gerät hands-off wird oder wenn das Gerät bereits
gesperrt ist. Eine nicht freigegebene Reaktion läuft 3 Tage nach ihrer Vorbereitung ab, auch wenn das Gerät weiter zutrifft; der
nächste Treffer bereitet eine neue vor. Jede vorbereitete Reaktion löst ihre eigene Meldung aus, die ihr Gerät nennt und diese
Reaktion öffnet, und höchstens 6 davon pro Stunde erreichen Ihre Benachrichtigungskanäle. Aus einer Benachrichtigung, einem Link
oder einem Telefon wird nichts freigegeben: Links öffnen nur die Konsole.

### Automatisch reagieren

**Experimentell.** Die automatische Wahl bleibt ausgegraut, mit einer Zeile je Grund und einem Link **Lösung:**, bis all
das erfüllt ist: Die Durchsetzung ist an, beide Laborschalter sind an, die Automatisierung durch Regeln ist an (siehe [Automatisierung](#automatisierung)),
Ihr Konto darf die Reaktion verwenden, ein festgelegter Konnektor und eine Methode sind gewählt (nie „bester auf dem Weg“), und die Art der
Regel erlaubt es.

* **Zuerst eine Probezeit.** Die Wahl braucht Ihr Passwort und startet eine Probezeit von mindestens 7 Tagen. Während der Probezeit bereitet DENIS
  weiter Reaktionen zu Ihrer Freigabe vor und führt die ganze automatische Entscheidung aus, ohne sie anzuwenden: Es schreibt
  auf, was es getan hätte (oder warum es nicht gehandelt hätte). **Probeaufzeichnungen ...** unter der Wahl führt sie auf;
  beurteilen Sie jede als *Richtig*, *Hätte nicht handeln sollen* oder *Falsches Gerät*. Die passende Reaktion freizugeben zählt als richtig,
  sie abzulehnen als falsch (eine Freigabe oder Ablehnung beurteilt eine Aufzeichnung, und eine Freigabe zählt nur als richtig, wenn Sie
  angewendet haben, was die Regel getan hätte: dieselbe Reaktion, denselben Konnektor und dasselbe Gerät). Eine Reaktion, die weiter zutrifft, ist
  eine Aufzeichnung pro Tag. Sie kann erst nach der Probezeit selbst handeln, wenn sie mindestens 3 Mal gehandelt hätte (die Aufzeichnungen eines
  Geräts an einem Tag zählen einmal), mindestens 90 % dessen, was Sie beurteilt haben, übereinstimmen und Sie in den letzten
  7 Tagen kein „falsches Gerät“ markiert haben. Sie wirklich einzuschalten
  (in derselben Liste) braucht Ihr Passwort und die eingetippte Phrase **AUTOMATIC ENFORCEMENT**. Die Liste bleibt danach
  90 Tage zum Vergleich lesbar.
* **Zwei Treffer.** Eine IT-Regel handelt erst nach 2 Treffern im Abstand von mindestens 10 Minuten selbst. Eine Verbindungssperre braucht
  außerdem, dass der Administrator, der die Automatisierung eingeschaltet hat, die Berechtigung zum Sperren von Verbindungen hat.
* **Nur, was das Gerät selbst geöffnet hat.** Eine Verbindung mit einer Adresse außerhalb wird beim lokalen Gerät
  festgehalten, egal, wer sie geöffnet hat. Eine Zonenrichtlinie, eine IT-Regel und Autopilot bei einem Sperrvorschlag
  handeln deshalb nur dann selbst, wenn DENIS die TCP-Handshakes gesehen hat und das Gerät genug der Verbindungen
  hinter der Reaktion geöffnet hat: so viele, wie einen Sperrvorschlag ergeben (standardmäßig 3), bei einer
  Zonenrichtlinie, 2 Treffer im Abstand von mindestens 10 Minuten bei einer IT-Regel. Hat die andere Seite sie
  geöffnet, hat DENIS den Anfang nicht gesehen (eine schon lange offene Verbindung, ein älterer Agent), oder bei UDP
  und anderen Protokollen ohne Handshake bleibt die Reaktion vorbereitet und wartet auf Sie (Code
  `opener_not_confirmed`).
* **Verbindungen einer IT-Regel.** Die Datenflussdatensätze von DENIS halten keine Richtung fest (der Port ist der kleinere der beiden), deshalb sagt eine
  von einer IT-Regel vorbereitete Verbindungssperre, dass die Richtung eine Vermutung von DENIS ist. Der Plan warnt davor, sodass eine solche Sperre
  immer auf Sie wartet; sperren Sie stattdessen das Gerät, wenn es von selbst geschehen soll. Eine Verbindung zu einer IPv6-Adresse wird
  von der IPv6-Adresse des Geräts aus gesperrt.
* **Limits.** Höchstens 1 oder 2 automatische Reaktionen je Regel und Stunde (Standard 1), innerhalb der Limits von
  [Was DENIS selbst tut](#was-denis-selbst-tut-und-was-nie). Nie länger als 7 Tage. Nie, wenn
  der Plan eine Warnung hat: Dann wartet die Reaktion auf Sie, und die Zeile sagt, warum DENIS nicht gehandelt hat.
* **Jede Bearbeitung der Regel** oder einer Zone (jede Art von Regel kann Zonen nennen) setzt „automatisch“ auf „vorbereiten“ zurück,
  mit einer Meldung, die den Grund nennt. Ebenso, wenn ihr Konnektor wegfällt. Eine in den letzten 24 Stunden bearbeitete Regel handelt nicht von
  selbst.
* **Das Aufheben dessen, was sie getan hat**, kann die Regel auch pausieren: *Auch pausieren ...* im Aufhebungsdialog setzt sie zurück auf „vorbereiten“
  (dieselbe Reaktion), ohne Passwort.
* **Die Automatisierung auszuschalten** pausiert jede automatische Regel: Sie bereiten stattdessen Reaktionen zur Freigabe vor.
* **Von einer MSP-Konsole** ist „vorbereiten“ eine Änderung der Art Konfigurieren; „automatisch“ und das wirkliche Einschalten sind
  Änderungen der Art Durchsetzen. Eine automatische Reaktion, die ein Techniker gewählt oder wirklich eingeschaltet hat, geht auf „vorbereiten“ zurück, wenn die MSP-Verbindung endet.

Jede Änderung der Einstellung steht im Audit-Protokoll mit altem und neuem Wert (`policies.response`, durch `denis` bei
den automatischen Änderungen), ebenso `policies.response.live`, `nac.prompt.dismissed`, `nac.prompt.reviewed`,
`nac.rule_trial.would` und `nac.rule_trial.judged`. Die Aktion selbst ist `nac.<connector>.<action>`, durch Sie (freigegeben)
oder durch `rule:<policy id>` (automatisch), wie bei jeder anderen Aktion.

**Eine Bedrohungsliste, die auf selbstständiges Sperren gesetzt ist,** durchläuft seit 4.7.0 dieselbe Probezeit (mindestens 7 Tage, mindestens 3 Aufzeichnungen „hätte
blockiert“, 90 % der beurteilten richtig, kein „falsches Gerät“ in den letzten 7 Tagen, dann das Passwort und
**AUTOMATIC ENFORCEMENT**), mit zwei Unterschieden: Sie beurteilen ihre Aufzeichnungen im eigenen Probedialog der Liste (das Freigeben oder
Ablehnen einer vorbereiteten Sperre beurteilt keine), und einmal live sperrt sie nur, was nach dem Scharfschalten zutrifft. Eine Liste,
die vor 4.7.0 selbst gesperrt hat, tut das von Anfang an weiter, ohne Probezeit (beim Upgrade ein- oder ausgeschaltet). Siehe
[Bedrohungslisten](threat-lists.md#die-probezeit-einer-liste-die-selbst-sperrt).

![Eine auf Freigabe wartende Reaktion auf der Seite Warnungen](../../docs/img/enforcement-prompts.png)

## Noch nicht verfügbar

* **Regelaktionen** für die eingebauten Regeln, Freigabe vom Telefon und eine Zeile an der Warnung selbst, die sagt, dass eine Reaktion
  vorbereitet ist.

* **Durchsetzung von einer MSP-Konsole** aus auf dem lokalen Master eines Kunden ist für Aktionen an Geräten nicht gebaut, über das hinaus, was die Stufe
  und die Kästchen der [MSP-Verwaltung](msp-management.md) erlauben.

## Einen Konnektor testen und was das Ergebnis bedeutet (4.5)

* **Verbindung testen liest das Gerät**, auch bei ausgeschalteter Durchsetzung und wenn das Stundenlimit erreicht ist:
  Diese beiden schützen Änderungen, und ein Test ändert nichts. Ein falsches Token, ein falsches Passwort oder ein nicht erreichbares Gerät lässt
  den Test fehlschlagen (vor 4.5 bestanden der Test von FortiGate und der Arten, die durch eine Probesperre getestet wurden, ohne das
  Gerät zu kontaktieren, während die Durchsetzung aus war, und eine fehlgeschlagene Anmeldung bei FortiGate oder UniFi konnte trotzdem ✓ zeigen).
* **Das Ergebnis wird von DENIS gehalten, nicht von der Konsole.** Ein Speichern, das weder die Einstellungen noch ein Zugangsdatum ändert (eine
  Umbenennung, ein Pausieren, ein Fortsetzen), behält das Ergebnis; jedes andere Speichern setzt es auf *Ungetestet*, weil es nicht mehr beschreibt,
  was gespeichert ist. Ein Test, dessen Konnektor während seines Laufs bearbeitet wurde, wird nicht festgehalten. Beim Hinzufügen eines Konnektors wird das Ergebnis
  eines Tests genau dieser Einstellungen in der letzten halben Stunde behalten.
* **Ausstattung hinzufügen speichert eine ungetestete oder fehlgeschlagene Verbindung pausiert** (das Kästchen *Pausiert speichern* ist angehakt, bis der Test
  genau dieser Werte bestanden ist; nehmen Sie das Häkchen weg, um sie trotzdem aktiv zu speichern). Ändern Sie nach einem Test einen Wert, wird das Ergebnis
  gelöscht.
* RADIUS CoA hat keine harmlose Sonde: Sein Test prüft nur die Einstellungen und sagt das; DENIS kontaktiert das Zugangsgerät
  bei der ersten echten Aktion.
* Eine fehlgeschlagene SSH-Anmeldung sagt, warum, wenn ssh es meldet: Benutzername oder Passwort abgelehnt, der Host-Schlüssel geändert oder noch
  nicht bekannt, das Gerät nicht erreichbar.

## Wo Sie es in der Konsole finden

**Netzwerk** ist eine Gruppe im linken Menü, wie Einstellungen, mit sieben Seiten: Karte, Ausstattung, Dienstprüfungen, Anmeldungen, Konfigurationsänderungen, Reaktion und Netzwerkeinrichtung (die drei 4.6.0-Seiten sind unter [Dienstprüfungen](service-checks.md), [RADIUS-Accounting](radius-accounting.md) und [Konfigurationsänderungen](config-changes.md) beschrieben). Die zu Netzwerkgeräten und Reaktionen:

* *Netzwerk → Karte* (früher *Topologie*): das DENIS bekannte Gateway, Ihre Switches und die Kabel dazwischen; klicken Sie auf einen Switch, um seine Ports mit einer Rolle und dem Grund dafür zu sehen (Uplink, Trunk, Link-Aggregation, Verwaltung, Infrastruktur, Access). **Jetzt lesen** gibt es an jedem Switch (in *Ausstattung*).
* *Netzwerk → Ausstattung*: jeder Switch, den DENIS liest, und jede Firewall, jeder Controller und jede Cloud-Plattform, über die es handelt, in einer Tabelle (früher *Einstellungen → Switches* und *Einstellungen → Konnektoren*). Fügen Sie einen Switch oder Konnektor hinzu, lesen oder testen Sie einen und führen Sie den **Schreibtest** eines Switches aus. Wo DENIS Ihr Gateway als Firewall erkennt, bietet es an, diesen Konnektor einzurichten.
  Eine Zeile je physischem Gerät: Ein Switch, den DENIS liest, und ein Konnektor, über den es handelt, sind eine Zeile mit zwei Rollen (*Ports · SNMP*, *Durchsetzung · Art*), wenn die Identitätsebene sagt, dass sie ein Gerät sind, oder wenn beide auf derselben Adresse eingerichtet sind (die Zeile sagt, was: *gleiche Adresse*, *vom Gerät gemeldet*, *vom Administrator verbunden*); die Zeile trägt den Namen des Konnektors, Einstellungen, Zugangsdaten, Bearbeiten und Löschen bleiben je Rolle. Die Zeile zeigt den Zustand in kurzen Worten (*read 2m ago*, *Tested 1d ago*, *keine Weiterleitungstabelle*, *Simulator only*); der Chevron öffnet die Details mit den vollständigen Sätzen, dem Möglichen, der letzten Aktion, dem Standort und wo es verkabelt ist. *Jetzt lesen*, *Test* und *Bearbeiten* bleiben sichtbar, der Rest (*Schreibtest*, *Blockieren…*, *Von Hand zugeordnet …*, *Löschen …*) steht im Menü **⋯**.
* *Netzwerk → Reaktion*: eine Leiste mit dem Stand der Durchsetzung, dem Stundenlimit und dem, was Ihr Konto darf und nicht darf, *Derzeit von DENIS blockiert* (jede Reaktion in Kraft mit ihrem Ursprung: eine Person, eine Automatisierungsrichtlinie mit Namen, Autopilot; das Aufheben einer automatischen kann auch ihre Richtlinie pausieren), die auf Ihre Freigabe wartenden Reaktionen und *Hands-off-Geräte* (gruppiert: eingebaut, Ihre Liste, Konnektorlisten). Was jedes Netzwerkgerät kann, steht unter *Netzwerk → Ausstattung*.
* *Netzwerk → Netzwerkeinrichtung*: eine geführte Einrichtung in sieben Schritten (erkennen, das Gateway bestätigen, Ausstattung hinzufügen, dasselbe Gerät?, Kabel, bei denen DENIS nicht sicher ist, Schreib-Zugangsdaten, Probelauf).

![Netzwerk → Reaktion: die Leiste, die Reaktionen in Kraft und die Hands-off-Geräte](../../docs/img/network-response.png)

![Netzwerk → Ausstattung mit zwei eingerichteten Firewall-Konnektoren](../../docs/img/enforcement.png)

Beide Bilder stammen aus den Demonstrationsdaten; die Reaktionen und die beiden Konnektoren darin sind Ersatzdaten, weil eine Demonstrationskonsole die Durchsetzung nie einschaltet.

*Einstellungen → Reaktionsrichtlinie* enthält, was DENIS tun **darf**: den Notschalter und das Stundenlimit, die Laborschalter und die *Automatisierung*, unter einer Statusleiste. Das Panel eines Geräts hat den Block **Ort und Reaktion** und das Menü **Reagieren …**. *Benutzer* zeigt die Durchsetzungsberechtigungen jedes Administrators.

Alte Adressen funktionieren weiter: `#topology` öffnet *Netzwerk → Karte*, `#settings/switches` und `#settings/connectors` (und ihre Formen `/<id>/<field>`) öffnen *Netzwerk → Ausstattung*, und `#settings/enforcement`, `#settings/nac` und `#settings/automation` öffnen *Einstellungen → Reaktionsrichtlinie*.

## Einzelheiten aus der Konsole

Felder, die jeder Firewall-Konnektor teilt. Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dem (i) eine kurze Notiz; die vollständige Erklärung steht hier. Die Felder, die zu einem Konnektor gehören, sind auf der Seite dieses Konnektors erklärt.

- **Höchstens so viele Sperrregeln von DENIS**: DENIS lehnt eine neue Datenflusssperre ab, wenn es auf diesem Konnektor bereits so viele Sperrregeln verwaltet (Standard 50, von 1 bis 1000). Das Aufheben einer Sperre gibt einen Platz frei.
- **Netzwerke, zwischen denen diese Firewall routet (CIDR, z. B. 10.0.0.0/24)**: Optional. Wenn gesetzt, warnt DENIS vor dem Sperren eines Datenflusses, bei dem ein Gerät in keinem dieser Netzwerke ist, weil der Datenverkehr diese Firewall vielleicht nie passiert. Leer heißt: DENIS kann nicht sagen, ob die Firewall auf dem Weg liegt. Ihre Aktionen stehen dann unter *Weitere Geräte*, werden nie empfohlen und nie von der Automatik verwendet.

## Die Konnektorseiten

[SNMP v2c & v3 (Port-Abschaltung & Quarantäne-VLAN)](nac/snmp.md), [Fortinet FortiGate](nac/fortigate.md), [Palo Alto PAN-OS](nac/paloalto.md),
[OPNsense](nac/opnsense.md), [SonicWall](nac/sonicwall.md), [Check Point](nac/checkpoint.md),
[Juniper SRX](nac/juniper.md), [WatchGuard Firebox](nac/watchguard.md), [MikroTik RouterOS](nac/mikrotik.md),
[Ubiquiti UniFi](nac/unifi.md), [Cisco Meraki](nac/meraki.md), [TP-Link Omada](nac/omada.md), [Cisco Catalyst 9800 Wireless-Controller](nac/ciscowlc.md), [VMware NSX-T Data Center (NSX-T)](nac/nsx.md),
[Amazon Web Services Sicherheitsgruppen (AWS)](nac/aws.md), [Microsoft Azure Netzwerksicherheitsgruppen (NSG)](nac/azure.md), [Microsoft Hyper-V](nac/hyperv.md),
[Proxmox Virtual Environment (VE)](nac/proxmox.md) und [RADIUS Change of Authorization (CoA)](nac/radius_coa.md). Was auf welcher Stufe getestet ist, und die Labor-Checkliste
des Inhabers, steht in [Validierung der Durchsetzung](nac/validation.md). Die Übersicht der Konnektoren steht unter
[Zonen und Richtlinien](segmentation.md#durchsetzungs-konnektoren); die Aktions-API unter [API](api.md).

<!-- source-sha256: b661a68af809d5481c86a2348b3ef9c91853bac746609a2dffb3a6526e41da1d -->
