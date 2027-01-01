# Erkennungsregeln

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/detection-rules.md).*

**In der Konsole ansehen und ändern:** Der Reiter **Regeln** ist eine einzige Liste mit einem einzigen Modell. Oben: die
Werkzeugleiste (eine Zusammenfassung, eine Suche, die eine Regel mit der Taste `/` nach Name, ID oder Wörtern findet, die
Filter *Alle*, *Ein*, *AUS*, *Neu in 4.11.0* (die Version, die Sie installiert haben; nur solange eine Regel diese
Markierung noch trägt), *Warnung in 7 Tagen*,
*Geändert*, *Ohne Daten* und ein Menü **+ Neue Regel**), dann die in eine Zeile eingeklappten **Einstellungen für alle
Regeln** (Mindestbewertung, Lernmodus, Leistungsschutz, Ruheprofile; darin liegen auch die Einstellung für die empfohlenen
Regeln einer neuen Version und *Abfolgen und Zählungen (experimentell)*). Danach folgt **eine Karte, Ihre Regeln**: alles,
was Sie geschrieben haben (IT-Regeln, OT-Regeln, Regeln mit mehreren Bedingungen), und in einer Gruppe *Gesendet von <MSP>*
die Regeln, die Ihr MSP geliefert hat, jede mit einer Markierung, die sagt, um welche Art es sich handelt. Darunter die
eingebauten Regeln, nach dem geordnet, was sie erkennen: **IT · Netzwerk** (*Geräte und Anwesenheit*, *Verkehr nach außen*,
*Innerhalb des Netzes*, *DHCP und DNS*, *Switches*) und **OT · Industrie** (*Befehle an Steuerungen*, *Pfade und Grenzen*).
Eine Gruppe ist geschlossen, es sei denn, eine ihrer Regeln hat in den letzten 7 Tagen eine Warnung ausgelöst; ihre
Überschrift zählt die Regeln, wie viele eingeschaltet sind, die Warnungen, die geänderten, die neuen und die, die Daten
brauchen. Am Ende der Seite stehen die ausklappbaren Bereiche *Von Autopilot als normal akzeptiert*, *Unterdrückt durch
„Das ist normal“* und *Wie nützlich ist jede Regel*.

**Jede Regel ist eine Zeile, und jede Zeile hat denselben Schalter mit derselben Bedeutung: ein = die Regel urteilt und löst
Warnungen aus; aus = sie tut nichts** (sie wird nicht ausgeführt und nicht gezählt). Die Zeile zeigt den Schalter, den Namen,
die ID, kleine Markierungen (*Neu in 4.11.0*, *Empfohlen*, *Experimentell*, *Pausiert: zu langsam*, *geändert*, *laut*,
*braucht Verkehrsanalyse*, Ausnahmen, *n nicht ausgelöst*), den [Verarbeitungsaufwand](#verarbeitungsaufwand) der Regel,
**Leiser / Normal / Lauter** (halbes, einfaches und doppeltes Standardgewicht; jedes andere Gewicht erscheint als `×1.5`;
auf dem Telefon eine einzige Auswahl) und **n Warnungen / 7 T**, was diese Warnungen auf der Seite Warnungen öffnet. Der Pfeil
öffnet die Details: was die Regel braucht, eine Zeile *Meldet immer.*, wenn die Regel nie ruhiggestellt werden kann,
*Pausiert: zu langsam* mit der Schaltfläche **Erneut ausführen**, wenn der Überlastschutz sie pausiert hat, das Gewicht
(`0` = aus, `0.5` = halb so laut, `2` = doppelt, Werte sind auf 100 begrenzt), *Warnen erst ab Wert*, die Schwellenwerte
(zum Beispiel, wie viele Standardabweichungen als ungewöhnliche Übertragung zählen oder wie lange ein Gerät still sein muss),
*Warum es nicht ausgelöst hat* und die Ausnahmen. **Der Schalter speichert sofort** (je ein Audit-Log-Eintrag, mit
Rückgängig in der Meldung, für jede Art von Regel; wieder einschalten setzt auf das Standardgewicht zurück). Gewichte und
Schwellenwerte sammeln sich in einer Leiste unten, „n ungespeicherte Änderungen · Verwerfen · Änderungen speichern“. Ist die
Verkehrsanalyse (`--flows`) aus, sagt ein Streifen oben, wie viele Regeln nicht auslösen können. Änderungen wirken innerhalb
von Sekunden, überstehen Neustarts, werden auf dem Server auf sinnvolle Bereiche begrenzt und ins Audit-Log geschrieben;
*Alles auf Standard zurücksetzen* stellt die Standardwerte wieder her. Kommandozeilenoptionen (`--min-score`,
`--rule-weight`, `--silent-minutes`, …) setzen die Startwerte; ein in der Konsole gespeicherter Wert hat Vorrang. Die Konsole
stellt die geprüften Regeln unten ein und fügt drei eigene Dinge hinzu, beschrieben unter
[Die Regeln an Ihr Netz anpassen](#die-regeln-an-ihr-netz-anpassen). API: `GET/PUT/DELETE /api/rules`.

Alle Regeln sind **regelbasiert und erklärbar**: Jede Warnung zeigt die Faktoren, die ihre Bewertung ergeben haben. Die
Bewertungen reichen von 0 bis 100; unter `--min-score` (Standard 30) wird ein Ereignis nur protokolliert. Jede Regel kann
skaliert oder deaktiviert werden: `--rule-weight <rule>=<weight>` (`0` deaktiviert, `0.5` halbiert, bis zu `5`).
Eine Regel mit dem Gewicht `0` löst nichts aus. Seit 4.6.2 wird eine Regel, die beim Beobachten nichts lernt
(`mining_pool`, `anonymizer_contact`, `dns_threat_domain`, `inbound_then_fetch`, `gateway_changed`,
`lifecycle_device_seen`, `mac_flood`, `ot_cross_cell`, `ot_offhours_command`, `ot_remote_access_path`), bei Gewicht `0`
überhaupt nicht ausgeführt, kostet also nichts und hält keinen Abstand zwischen Warnungen ein: Wieder eingeschaltet, warnt
sie beim nächsten Treffer. Jede andere Regel lernt bei Gewicht `0` still weiter (was ein Gerät üblicherweise kontaktiert,
welche Werkzeuge und Protokolle es nutzt), sodass das Wiedereinschalten nicht mit einem Schwall von Warnungen „zum ersten
Mal“ beginnt. `anonymizer_contact` folgt dem Gewicht von `threat_list_match`, bis es ein eigenes hat.

Regelnamen für `--rule-weight`: `new_device`, `new_destination`, `volume_anomaly`, `new_port`,
`unusual_hours`, `arp_conflict`, `device_silent`, `rogue_dhcp`, `new_device_burst`, `threat_list_match`,
`lan_scan`, `lan_sweep`, `outbound_fanout`, `dhcp_options_changed`, `dhcp_starvation`, `new_destination_v6`, `ot_new_conversation`, `ot_control_command`, `ot_internet_exposure`,
`ot_purdue_skip`, `ot_unexpected_writer`, `ot_command_watch`, `ot_write_escalation`, `ot_goose_conflict`, `it_watch`, `segmentation_violation`, `inbound_from_public`,
`dns_resolver_changed`, `port_move`, `new_on_port`, `vlan_change`, `fingerprint_changed`, `ot_new_function`, `ot_program_upload`,
`ot_concurrent_masters`, `ot_identity_changed`, `iot_initiates_admin`, `admin_into_critical`, `dns_threat_domain`,
`remote_access_tool`, `ot_recon`, `ot_cross_cell`, `ot_new_protocol`, `ot_remote_access_path`,
`ot_write_rate`, `ot_offhours_command`, `ot_exception_burst`, `inbound_bruteforce`, `inbound_then_fetch`,
`dns_nxdomain_burst`, `mining_pool`, `vpn_tunnel_start`, `anonymizer_contact`, `admin_spread`, `new_admin_listener`,
`daily_upload_new_owner`, `gateway_changed`, `rogue_dhcpv6`, `lifecycle_device_seen`, `mac_flood`, `hostname_clone`,
`rogue_network_device`, `dynamic_dns_first_use`, `new_domain_for_server`, `upload_to_file_share`,
`inbound_new_country`, `slow_scan`, `cleartext_admin_use`, `llmnr_nbns_responder`, `ot_time_source_changed`,
`ot_register_range`, `threat_list_domain`, `threat_list_url`, `threat_list_address`, `custom_rule`,
`protocol_on_unusual_port`, `cleartext_protocol_in_use`, `risky_protocol_to_internet`, `syslog_login_failures`,
`syslog_config_change`, `ai_service_first_use`, `upload_to_ai_service`, `ai_service_from_unusual_device`,
`quiet_target_touched`, `bittorrent_use`.

Jede Warnung bringt eine **Empfehlung** mit: Klicken Sie auf eine Warnung (Reiter Warnungen oder Ereignisse), um ihre
Zusammenfassung zu sehen, *warum* sie so bewertet wurde und *was als Nächstes zu tun ist*. Dieselbe Empfehlung steht in
`GET /api/meta/options` (`advice`).

## Die in 4.3 hinzugekommenen Regeln auf einen Blick

DENIS 4.3 fügt mehr als 40 Erkennungen hinzu. Jede hat unten einen eigenen Abschnitt mit dem, was sie braucht, wie sie
bewertet und was sie zum Fehlalarm macht; dies ist die einfache Fassung, je ein Satz. Sie sind nur dann aus, wenn Sie ihr
Gewicht auf `0` setzen.

**Industrielle Netze** (siehe den [OT-Leitfaden](ot-guide.md)):

* `ot_new_function`: Ein Gerät nutzt an einer Steuerung eine Funktion, die es nie zuvor genutzt hat.
* `ot_program_upload`: Jemand kopiert das Programm aus einer Steuerung heraus. Wird nie stillgehalten.
* `ot_concurrent_masters`: Zwei verschiedene Rechner schreiben innerhalb von zehn Minuten auf dieselbe Steuerung. Wird nie stillgehalten.
* `ot_identity_changed`: Eine Steuerung meldet eine andere Firmware, Seriennummer, ein anderes Produkt oder einen anderen Hersteller. Wird nie stillgehalten. Unter der Mindestbewertung (eine neu gestartete Lernphase) wird es einmal mitgeteilt und daher als Info-Ereignis gespeichert.
* `ot_recon`: Ein Gerät fragt viele Industriegeräte, wer sie sind, so wie es ein Scanner tut. Unter der Mindestbewertung (eine
  neu gestartete Lernphase) werden eine erste Anfrage und ein größerer Durchlauf einmal mitgeteilt und daher als Info-Ereignisse gespeichert.
* `ot_cross_cell`: Ein Schreibzugriff oder Befehl geht zwischen zwei Geräten hin und her, deren „Zone / Zelle“ im Register verschieden sind, und keine Zonenrichtlinie entscheidet darüber.
* `ot_new_protocol`: Ein Industriegerät beginnt, ein Protokoll oder einen Dienst zu nutzen, den es nie genutzt hat. Unter der Mindestbewertung (eine neu gestartete Lernphase) wird es einmal mitgeteilt und daher als Info-Ereignis gespeichert.
* `ot_remote_access_path`: Ein Remotedesktop- oder Fernwartungswerkzeug erreicht ein Gerät in einer Steuerungszelle.
* `ot_write_rate`: Ein Pfad schreibt weit häufiger, als er es in den letzten 14 Tagen je getan hat.
* `ot_offhours_command`: Ein Schreibzugriff oder Befehl kommt außerhalb der Arbeitszeiten an, die Sie für den Standort festgelegt haben. Die Regel
  tut nichts, bis ein Zeitplan eingerichtet ist.
* `ot_exception_burst`: Ein Gerät weist in wenigen Minuten viele Anfragen zurück, wie beim Abtasten von Registern.

**Büro- und IT-Netze:**

* `inbound_bruteforce`: Ein Netz von außen versucht es immer wieder an einem Anmeldeport eines Geräts.
* `inbound_then_fetch`: Ein Gerät, das aus dem Internet erreicht wurde, holt danach etwas von einer Stelle, die es nie genutzt hat. Wird nie
  stillgehalten.
* `dns_threat_domain`: Ein Gerät schlägt eine Domain nach, die eine Bedrohungsliste als Malware-Infrastruktur nennt. Wird nie stillgehalten.
  Die Liste braucht einen kostenlosen abuse.ch-Schlüssel (siehe [`threat_list_match`](#threat_list_match-kontakt-mit-einer-bekannt-schädlichen-adresse-braucht---flows-und-eine-bedrohungsliste)).
* `dns_nxdomain_burst`: Ein Gerät erhält für viele zufällig wirkende Domains fehlgeschlagene Antworten, wie es bei Malware vorkommt, die ihren Server sucht. Unter der Mindestbewertung (eine neu gestartete Lernphase) wird die Häufung als Info-Ereignis gespeichert, höchstens eines je Gerät alle 6 Stunden (4.7.0: Das Info-Ereignis hat einen eigenen Abstand, unabhängig von dem der Warnung).
* `mining_pool`: Ein Gerät kontaktiert einen Mining-Pool für Kryptowährungen.
* `vpn_tunnel_start`: Ein Gerät öffnet zum ersten Mal einen VPN-Tunnel ins Internet.
* `anonymizer_contact`: Ein Gerät kontaktiert ein Tor-Exit-Relay.
* `remote_access_tool`: Ein Gerät nutzt zum ersten Mal ein Fernzugriffswerkzeug (AnyDesk, TeamViewer und andere).
* `iot_initiates_admin`: Eine Kamera, ein Drucker oder ein anderes IoT-Gerät öffnet eine Administrationssitzung zu einem anderen Gerät.
* `admin_into_critical`: Ein Gerät, das das nie getan hat, öffnet eine Administrationssitzung zu einem Gerät, das Sie als hoch oder kritisch eingestuft haben.
* `admin_spread`: Ein Gerät öffnet an einem Tag Administrationssitzungen zu vielen Geräten.
* `new_admin_listener`: Ein IoT- oder Feldgerät beginnt, Fernadministration anzubieten.
* `daily_upload_new_owner`: Ein Gerät, das kein Server ist, sendet an einem Tag 500 MB oder mehr an einen Anbieter, den es zuvor nicht genutzt hat.
* `gateway_changed`: Die Hardwareadresse des Standard-Gateways hat sich dauerhaft geändert. Wird nie stillgehalten. Unter der Mindestbewertung (eine neu gestartete Lernphase) wird die Änderung als Info-Ereignis gespeichert, höchstens eines je neuem Gateway-Gerät alle 7 Tage (4.7.0: Das Info-Ereignis hat einen eigenen Abstand, unabhängig von dem der Warnung).
* `rogue_dhcpv6`: Ein neues Gerät antwortet als DHCPv6-Server (braucht `--ipv6`). Wird nie stillgehalten.
* `lifecycle_device_seen`: Ein Gerät, das Sie als verloren, gestohlen oder ausgemustert markiert haben, ist im Netz. Für ein verlorenes oder gestohlenes wird es nie stillgehalten.

Einige davon brauchen noch etwas außer der Regel selbst: Verkehrserfassung (`--flows`), passives DNS, einen Spiegelport oder
Ost-West-Erfassung. Der Abschnitt jeder Regel sagt, was, und die Seite Regeln sagt, wie viele Regeln mangels Verkehrsanalyse
nicht auslösen können. Die Liste der Fernzugriffswerkzeuge und der Mining-Pools wird mit DENIS ausgeliefert und mit jedem
Release geprüft; die Portliste der Fernzugriffswerkzeuge wurde nicht gegen die Dokumentation der Hersteller geprüft.

## Die in 4.4 hinzugekommenen Regeln auf einen Blick

DENIS 4.4 fügt zwölf Erkennungen hinzu. Jede hat unten einen eigenen Abschnitt. **Auf einer bereits bestehenden Installation
kommen sie alle ausgeschaltet an**: Nichts urteilt und nichts wird ausgeführt, bis Sie sie einschalten. Auf der Seite Regeln
trägt jede die Markierung **Neu in 4.4.0** zwischen den anderen Regeln ihrer Gruppe, und der Filter *Neu in 4.4.0* mit seinem
Streifen sammelt sie ([wie das funktioniert](#neue-regeln-in-einer-version)). Eine neue Installation bekommt die
**empfohlenen** eingeschaltet. *Geräusch* gibt an, wie oft eine Regel in einem ruhigen, gewöhnlichen Netz voraussichtlich
warnt. Wie viel ihres Zeitbudgets eine Regel auf Ihrem Rechner verbraucht, ist ihr
[Verarbeitungsaufwand](#verarbeitungsaufwand).

| Regel | Was sie erkennt | Empfohlen? | Braucht | Geräusch | Nie still |
|---|---|---|---|---|---|
| [`mac_flood`](#mac_flood-eine-flut-neuer-hardwareadressen-nichts-zusätzliches-nötig) | mehr als 200 neue Hardwareadressen auf einer Erfassungsquelle in einer Minute (eine Switch-Adresstabelle wird geflutet) | ja | nichts Zusätzliches | niedrig | **ja** |
| [`hostname_clone`](#hostname_clone-zwei-geräte-beanspruchen-einen-namen-nichts-zusätzliches-nötig) | zwei Geräte mit Hersteller-Hardwareadressen beanspruchen gleichzeitig einen Namen | nein | nichts Zusätzliches | mittel | nein |
| [`rogue_network_device`](#rogue_network_device-ein-neuer-switch-router-oder-access-point-nichts-zusätzliches-nötig-für-snmp-hinzugefügte-switches-zeigen-den-port) | ein Switch, Router oder Access Point erscheint, wo ein Endgerät erwartet wurde | nein | nichts Zusätzliches; abgefragte Switches zeigen den Port | mittel | nein |
| [`dynamic_dns_first_use`](#dynamic_dns_first_use-ein-dynamic-dns-name-wird-zum-ersten-mal-genutzt-braucht-passives-dns) | ein Server, NAS, Industriegerät oder Arbeitsplatzrechner schlägt zum ersten Mal einen Dynamic-DNS-Namen nach | nein | passives DNS | mittel | nein |
| [`new_domain_for_server`](#new_domain_for_server-ein-ruhiges-gerät-schlägt-eine-neue-domain-nach-braucht-passives-dns) | ein ruhiges Gerät schlägt eine Domain nach, die niemand am Standort nachgeschlagen hat | nein | passives DNS | mittel | nein |
| [`upload_to_file_share`](#upload_to_file_share-ein-großer-upload-zu-einem-filesharing-dienst-braucht---flows-und-passives-dns) | 50 MB oder mehr an einem Tag zu einem öffentlichen Filesharing-Dienst | nein | `--flows`, passives DNS | mittel | nein |
| [`inbound_new_country`](#inbound_new_country-ein-administrationsport-wird-aus-einem-neuen-land-erreicht-braucht---flows-auf-der-verbindung-zum-internet) | ein Administrations- oder VPN-Port wird aus einem Land erreicht, das sich nie verbunden hat | nein | `--flows` auf der Internetverbindung | mittel | nein |
| [`slow_scan`](#slow_scan-ein-langsamer-scan-des-internen-netzes-braucht-ost-west-erfassung-oder-einen-spiegelport) | ein Gerät erreicht an einem Tag 50 oder mehr andere, wo es nie mehr als 10 erreicht hat | nein | Ost-West-Erfassung oder ein Spiegelport | höher bei Servern (sie werden ausgelassen) | nein |
| [`cleartext_admin_use`](#cleartext_admin_use-ein-unverschlüsseltes-administrationsprotokoll-wird-genutzt-braucht-ost-west-erfassung-oder-einen-spiegelport) | Telnet, FTP, rlogin oder unverschlüsseltes VNC zum ersten Mal genutzt | nein | Ost-West-Erfassung oder ein Spiegelport | mittel (alte Geräte) | nein |
| [`llmnr_nbns_responder`](#llmnr_nbns_responder-ein-gerät-beantwortet-namensanfragen-für-fremde-namen-braucht---flows-nur-ipv4-experimentell) | ein Gerät beantwortet Namensanfragen für fünf oder mehr Namen, die nicht seine eigenen sind (ein Werkzeug zum Stehlen von Passwörtern) | ja | `--flows` auf einer Verbindung, die die Anfragen führt | niedrig | **ja** |
| [`ot_time_source_changed`](#ot_time_source_changed-ein-industriegerät-bezieht-seine-zeit-aus-einer-neuen-quelle-braucht-ost-west-erfassung---flows-oder-den-iec-104-decoder-experimentell) | ein Industriegerät bezieht seine Zeit aus einer neuen Quelle | nein | Ost-West-Erfassung, `--flows` oder der IEC-104-Decoder | niedrig bis mittel | nein |
| [`ot_register_range`](#ot_register_range-ein-modbus-schreibzugriff-außerhalb-der-üblichen-register-braucht-die-industriellen-decoder-experimentell) | ein Modbus-Schreibzugriff auf Register, in die der Pfad nie geschrieben hat | nein | die industriellen Decoder | mittel | nein |

**Nie still** bedeutet, dass keine „Das ist normal“-Entscheidung und kein Ruheprofil die Warnungen der Regel verbirgt und
dass der Überlastschutz sie nie pausiert. Nur die zwei Regeln, deren Beleg keine alltägliche Ursache hat, stehen auf der
Liste: eine geflutete Switch-Adresstabelle und ein vergiftender Antwortgeber. Die anderen zehn sind solche, für die ein
Standort gewöhnliche Gründe hat (ein Schreibtisch-Switch, eine geklonte virtuelle Maschine, ein Reisender, ein altes
Telnet-Gerät), sodass Sie DENIS sagen können, dass sie für ein Gerät normal sind. `llmnr_nbns_responder`,
`ot_time_source_changed` und `ot_register_range` sind **experimentell**. Die Daten, die die drei industriellen brauchen,
stehen im [OT-Leitfaden](ot-guide.md#die-44-regeln-und-die-daten-die-jede-braucht).

## Die in 4.5 hinzugekommenen Regeln auf einen Blick

DENIS 4.5 fügt drei Erkennungen für die [Bedrohungslisten](threat-lists.md) hinzu, die Sie selbst anlegen. Es sind eigene
Regeln mit eigenem Schalter, Gewicht und eigenen Ausnahmen: `threat_list_match` und `dns_threat_domain` bewerten weiterhin
die mit dem Produkt gelieferten Listen und die mit `--threat-list` angegebene Datei, genau wie zuvor. **Auf einer bereits
bestehenden Installation kommen sie ausgeschaltet an** und tragen die Markierung **Neu in 4.5.0**, wie jede neue Regel
([wie das funktioniert](#neue-regeln-in-einer-version)); keine ist empfohlen, weil jede gewöhnliche Ursachen hat (ein Name,
der mit einem Content-Netzwerk geteilt wird, ein Eintrag, der für Sie falsch ist), und keine tut etwas, bis Sie eine Liste
hinzugefügt haben.

| Regel | Was sie erkennt | Braucht | Nie still |
|---|---|---|---|
| [`threat_list_domain`](#threat_list_domain-ein-name-ihrer-bedrohungsliste-wurde-nachgeschlagen-oder-kontaktiert-braucht-passives-dns-oder-die-erfassung-von-servernamen-und-eine-liste-mit-namen) | ein Gerät schlägt einen Namen nach oder kontaktiert ihn, den eine Ihrer Listen enthält (und darunterliegende, wo der Eintrag es so sagt) | passives DNS oder Namenserfassung | **ja** |
| [`threat_list_url`](#threat_list_url-eine-webadresse-ihrer-bedrohungsliste-wurde-über-unverschlüsseltes-http-angefordert) | ein Gerät fordert über unverschlüsseltes HTTP eine Webadresse (Host und Pfad) an, die eine Ihrer Listen enthält | Erfassung unverschlüsselter HTTP-Anfragen | **ja** |
| [`threat_list_address`](#threat_list_address-eine-adresse-ihrer-bedrohungsliste-wurde-kontaktiert-braucht---flows-und-eine-liste-mit-adressen) | ein Gerät kontaktiert eine Adresse oder ein Netz, das eine Ihrer Listen enthält | `--flows` | **ja** |

**Was ein Sensor sehen kann und was nicht**, entscheidet darüber, was jede finden kann. DENIS sieht den Namen in einer
*unverschlüsselten* DNS-Antwort; DNS over HTTPS und DNS over TLS verbergen ihn, ebenso ein Resolver, den das Gerät über eine
Verbindung nutzt, die DENIS nicht erfasst. Es sieht den TLS-Servernamen sowie Host und Pfad einer unverschlüsselten
HTTP-Anfrage dort, wo die Erfassung dieser Namen eingeschaltet ist (standardmäßig aus). **Den
Pfad einer HTTPS-Anfrage kann es nicht sehen**: Ein Listeneintrag mit Pfad passt nur auf unverschlüsseltes HTTP, ein
`https`-Eintrag passt auf nichts (die Liste sagt, wie viele sie enthält), und bei HTTPS kann nur der Host passen, was eine
Namensregel ist. Encrypted Client Hello und QUIC verbergen auch den Servernamen. Ein Treffer sagt, dass ein Gerät nach dem
Namen oder der Adresse gefragt hat, nie, dass das Erhaltene schlecht war.

## Die in 4.8 hinzugekommenen Regeln auf einen Blick

DENIS 4.8 fügt acht Erkennungen hinzu: drei, die das **am Inhalt erkannte Protokoll** lesen (siehe [Protokollerkennung am Inhalt](deployment.md#protokollerkennung-am-inhalt)), zwei, die lesen, was ein Syslog-Absender meldet, und drei, die die Nutzung von KI-Diensten betrachten. Jede der ersten drei bewertet nur einen Flow, dessen Protokoll anhand der ersten Pakete bestimmt wurde; ein Flow ohne Entscheidung (eine Verbindung, deren Beginn DENIS nicht gesehen hat, ein Tunnel innerhalb von TLS, Erkennung ausgeschaltet oder pausiert) wird nie bewertet, und keine von ihnen liest einen Port, um ein Protokoll zu erraten. **Auf einer bereits bestehenden Installation kommen sie ausgeschaltet an** und tragen die Markierung **Neu in 4.8.0** ([wie das funktioniert](#neue-regeln-in-einer-version)); keine ist empfohlen, weil jede gewöhnliche Ursachen hat. Die ersten drei brauchen `--flows` auf der Verbindung zum Internet: Die Erkennung arbeitet auf Verkehr zwischen einem Gerät und dem Internet, und **Flows zwischen zwei lokalen Geräten werden in dieser Version nicht bewertet**.

| Regel | Was sie erkennt | Braucht | Nie still |
|---|---|---|---|
| [`protocol_on_unusual_port`](#protocol_on_unusual_port-ein-bekannter-dienst-auf-einem-ungewöhnlichen-port-braucht---flows) | SSH, RDP, SMB, Telnet, FTP, MSSQL, Kerberos, LDAP oder NFS auf einem Port erkannt, der nicht ihr üblicher ist, beim ersten Mal je Gerät und Protokoll | `--flows` | nein |
| [`cleartext_protocol_in_use`](#cleartext_protocol_in_use-ein-unverschlüsseltes-protokoll-ist-in-gebrauch-braucht---flows) | Telnet, FTP, POP3, IMAP oder SMTP erkannt, als ein Befund je Gerät mit einer Anzahl und dem ersten und letzten Zeitpunkt | `--flows` | nein |
| [`risky_protocol_to_internet`](#risky_protocol_to_internet-ein-riskantes-protokoll-mit-dem-internet-braucht---flows) | SMB, NFS, MSSQL, Kerberos, LDAP, RDP, SSH, Telnet oder SNMP mit einer Adresse im Internet (bei einem Industriegerät auch NTP), beim ersten Mal je Gerät und Protokoll | `--flows` | nein |
| [`syslog_login_failures`](#syslog_login_failures-per-syslog-gemeldete-anmeldefehler-braucht-den-syslog-empfang-experimentell) | 10 oder mehr Anmeldefehler, die ein gelisteter Syslog-Absender innerhalb von 5 Minuten für ein Gerät gemeldet hat | die Syslog-Empfang | nein |
| [`syslog_config_change`](#syslog_config_change-eine-per-syslog-gemeldete-konfigurationsänderung-braucht-den-syslog-empfang-experimentell) | eine Konfigurationsänderung, die ein gelisteter Syslog-Absender für ein Gerät gemeldet hat | die Syslog-Empfang | nein |
| [`ai_service_first_use`](#ai_service_first_use-ein-ki-dienst-wird-zum-ersten-mal-genutzt-braucht-passives-dns-oder-die-erfassung-von-servernamen) | ein Gerät nutzt einen KI-Dienst der [Liste der KI-Dienste](ai-visibility.md), bewertet nach Ihrer Richtlinie je Dienst | passives DNS oder die Erfassung von Servernamen | nein |
| [`upload_to_ai_service`](#upload_to_ai_service-ein-großer-upload-zu-einem-ki-dienst-braucht---flows-und-passives-dns) | 20 MB oder mehr an einem Tag von einem Gerät zu einem KI-Dienst (200 MB bei einem als Erlaubt markierten Dienst) | `--flows`, passives DNS | nein |
| [`ai_service_from_unusual_device`](#ai_service_from_unusual_device-ein-ki-dienst-wird-von-einem-server-oder-industriegerät-genutzt-braucht-passives-dns-oder-die-erfassung-von-servernamen) | ein Server, NAS, Hypervisor, Speichersystem, Kamera, Drucker, Industriegerät oder Gerät auf Purdue-Ebene 3 oder darunter nutzt einen KI-Dienst | passives DNS oder die Erfassung von Servernamen | bei Industriegeräten |
| [`quiet_target_touched`](#quiet_target_touched-eine-anfrage-nach-einem-stillen-ziel-experimentell) | eine Anfrage nach einer Adresse oder eine Verbindung zu einem Port, die Sie benannt haben, weil nichts sie verwenden sollte | stille Ziele eingeschaltet; für Ports die Ost-West-Erfassung | nein |
| [`bittorrent_use`](#bittorrent_use-bittorrent-wird-im-netzwerk-verwendet-braucht---flows) | ein Gerät tauscht BitTorrent-Verkehr mit dem Internet aus, am Inhalt erkannt; aus, bis Sie sie einschalten | `--flows` | nein |

**Was der Flow-Datensatz nicht sagen kann.** Er enthält die beiden Enden, den Dienstport, die Bytes in jede Richtung und das
Protokoll, nicht aber, welche Seite die Verbindung geöffnet hat. Die Warnungen sagen deshalb „zwischen dem Gerät und“ und
nennen die Bytes in jede Richtung; sie sagen nie „geöffnet von“. **Bewertungen und Zurückhaltungen sind absichtlich niedrig**
(nichts über mittel, nichts kritisch): Jede Regel ist eine Frage, die man stellen sollte, kein Beweis für einen Angriff.

## Netzwerkregeln

### `new_device`: ein Gerät ist hinzugekommen
Löst aus, wenn ein Asset zum ersten Mal **nach** der Lernphase erscheint (~60 Sekunden später, sobald das Fingerprinting Zeit
hatte zu arbeiten). Bewertung 50, +15, wenn der Typ nicht identifiziert ist, +10, wenn der Hersteller unbekannt ist, −15 bei
einer privaten (zufälligen) MAC, **+20, wenn es in eine Industriezelle eintritt**: ein Subnetz (IPv4 /24 oder IPv6 /64,
Link-Local-Adressen ausgenommen), in dem – den Neuankömmling nicht mitgezählt – mindestens zwei Geräte industriell sind und
sie mindestens die Hälfte der Geräte des Subnetzes ausmachen, oder in dem Sie ein Gerät auf Purdue-Ebene 2 oder darunter
eingeordnet haben. Ein in eine Steuerungszelle gesteckter Laptop ist der erste Schritt der meisten Anlagenvorfälle; ein
flaches Büro- oder Heimnetz mit einer SPS oder einem Solarwechselrichter darin ist keine Zelle und bekommt keine
Zusatzpunkte. Die Subnetze werden höchstens einmal pro Minute aus dem Register gelesen. Geräte, die Sie von Hand registriert
haben, lösen sie nie aus.
*Typischer Fehlalarm:* das Telefon eines Besuchers. Anpassen: das Gewicht senken oder ein Gast-VLAN nutzen.

### `new_destination`: erster Kontakt mit einer Adresse *(braucht `--flows`)*
Ein Gerät, das lange genug beobachtet wurde, kontaktiert eine IP, die es nie genutzt hat. Bewertung 35, +15, wenn kein
anderes Gerät diese Adresse nutzt, −10, wenn sie im selben /24 liegt wie eine, die das Gerät schon nutzt (CDN-Nachbarn), +15
für einen ungewöhnlichen Port, +10/+20 für ≥1 MB/≥50 MB im ersten Fenster gesendet, −10/−20 bei Geräten, die bereits mit
≥100/≥500 Hosts sprechen (Laptops und Telefone tun das naturgemäß), **+20 für eine Engineering-Workstation** (4.3): ein
Gerät, das in den letzten 30 Tagen einen industriellen Steuerbefehl (Stopp/Start, Programm-Download) gesendet hat, weil die
Außenkontakte einer Engineering-Station am meisten zählen. Dieselben +20 gelten für `new_destination_v6` und `new_port`. Die
Liste solcher Stationen wird nach einem Neustart aus den gespeicherten industriellen Konversationen neu aufgebaut. Eine
Warnung je Gerät und Fenster.
*Am besten geeignet für:* NAS, Kameras, Drucker, Server. *Laut bei:* Laptops und Telefonen; geben Sie ihr dort ein geringeres Gewicht.

*Unterdrückung rotierender Ziele:* Drei neue Ziele auf demselben Port innerhalb einer Stunde stufen diesen Port für dieses
Gerät als „rotierend“ ein (ein CDN-Edge, der je Sitzung eine neue Adresse ausgibt, nicht mehrere wirklich getrennte Dienste),
und weitere Kontakte darauf werden still. Die Unterdrückung schluckt jedoch nur Kontakte mit schwachem Signal: Ein neues Ziel
auf einem rotierenden Port löst weiterhin eine Warnung aus, wenn niemand sonst im Netz es kontaktiert hat *und* mindestens
1 MB gesendet wurde, oder wenn der Port einer der Fernadministrations-/Dateifreigabe-/Datenbankports ist, die auch `new_port`
markiert (22, 23, 25, 445, 3389, …) – diese werden nie automatisch als rotierend eingestuft, weil eine Häufung neuer Ziele
dort selbst das Signal ist (Wurmausbreitung über SSH/SMB/RDP, Spam-Fan-out), nicht Rauschen. Ein eingestufter Port
läuft nicht ab. DENIS behält je Gerät und Adressfamilie höchstens 128 davon; darüber
hinaus werden die am wenigsten genutzten vergessen und warnen erneut.

### `new_port`: ein nie zuvor genutzter Dienst-Port *(braucht `--flows`)*
Wird als **Neuer Dienst-Port in Verwendung** angezeigt. Ein Gerät mit einem etablierten Satz von Ports nutzt einen **neuen
TCP- oder UDP-Dienstport** (unter 32768, nicht 53/80/123/443) zu einem bekannten Ziel („Dieses Gerät nutzt zum ersten Mal
UDP-Port 137 in Richtung …“). Dies ist beobachtete Kommunikation, kein Beweis, dass ein Dienst offen ist. Bewertung 40, +15
für Fernadministrations-/Dateifreigabe-/Datenbankports (22, 23, 445, 3389, 3306, …; über UDP seit 4.10.0 nur, wenn die ersten
Pakete das eigene Protokoll des Ports sind, etwa SNMP auf 161: Der Medienstrom einer Kamera kann jede beliebige Nummer
verwenden), +10 für ≥1 MB; ein UDP-Port, der eine Antwort erhalten hat, sagt das in den Gründen. DENIS merkt sich bis zu
1.024 Ports je Gerät; darüber hinaus (etwa ein Gerät, das Ports scannt) werden die am wenigsten genutzten vergessen, sodass
eine erneute Nutzung wieder als neu zählt und erneut warnen kann; regelmäßig genutzte Ports bleiben bekannt.
Protokolle ohne Ports (ICMP, ICMPv6, GRE, ESP, …) werden hier nie bewertet: Ein erster Ping an eine neue Adresse ist Sache
von `new_destination`.

*Besitzer, nicht Adressen (was DENIS still hält):* Die Einheit der Neuheit für `new_destination` und `new_port` ist der
**Besitzer** der Gegenadresse: ihr Netzbetreiber (ASN), wenn die ASN-Datenbank installiert ist, sonst der Domainname, aus dem
das Gerät sie aufgelöst hat, sonst das /24. Große Cloud- und Hosting-Betreiber werden auf das /16 eingegrenzt, denn „dieses
Gerät spricht schon mit einer Cloud“ darf nicht jede Adresse darin entschuldigen. Eine neue Adresse eines Besitzers, den das
Gerät in den letzten 30 Tagen mindestens sechs Stunden lang (oder während seiner Lernphase) genutzt hat, ist **keine
Neuigkeit**; ebenso ein zufälliger hoher UDP-Port (ab 1024, kein bekannter Dienstport: Peer-to-Peer- und Relay-Verkehr wählt
je Sitzung einen neuen) zu einem Ziel, das das Gerät bereits kennt. DENIS verwirft diese nicht: Sie werden als
`info`-Ereignisse mit einem Grundcode (`known_owner`, `p2p_udp`, `learning_digest`, `off_scope_private`) gespeichert,
gezählt und unter „Ruhige anzeigen“ angezeigt. Ein Besitzer, den das Gerät nie genutzt hat, löst weiterhin eine Warnung je
Gerät und Tag aus; weitere Adressen von ihm sind an diesem Tag still. Das Wechselbudget von `new_port` (3) gilt nun je
Besitzer, nicht je Adresse. Nichts aus diesen nie stillen Arten wird je stillgehalten: Treffer in Bedrohungslisten, nicht
autorisiertes DHCP/RA, Änderungen der DHCP-Optionen und Erschöpfung, Resolver-Wechsel, ausgehender Fan-out, ARP-Sweeps,
industrielle Steuer- und Schreibbefehle, Segmentierungsverletzungen, Ankünfte an überwachten Ports, Fingerprint-Änderungen,
ARP/NDP-Konflikte am Gateway, eine Flut neuer Hardwareadressen (`mac_flood`), ein Gerät, das Namensanfragen für fremde Namen
beantwortet (`llmnr_nbns_responder`), und ein neues Gerät (außer einer erkannten Rückkehr mit privater MAC). Ein Flow, der
einen Fernadministrations-/Datenbankport nutzt, die Bedrohungsliste trifft oder im ersten Fenster ≥10 MB an einen Besitzer
sendet, den das Gerät nie genutzt hat, bleibt ausgelöst, unabhängig vom Besitzer. Ein Schalter schaltet all das ab:
„Routinealarme ruhig halten“ (Einstellung `noise`, `enabled`, standardmäßig ein).

*Ruheprofile:* Jedes Gerät hat ein Profil, das sagt, wie viel Routinerauschen seine Rolle erzeugt; es wird aus dem Typ
vorgeschlagen und ist je Gerät änderbar: **IoT-Cloud-Gerät** (Kameras, Fernseher, Lautsprecher, Gadgets: ein niedrig
bewerteter neuer Kontakt, MQTT/CoAP und Volumen unter 25 MB werden still aufgezeichnet), **Persönliches Gerät** (Telefone,
Tablets, Wearables und ein Laptop oder Computer mit privater MAC: Kontakte mit Bewertung unter 50, ungewöhnliche Zeiten,
Abwesenheit und Volumen unter 50 MB werden still aufgezeichnet), **Infrastruktur** (Router, NAS, Server, Drucker: nichts
wird zusätzlich stillgehalten, ein NAS, das einen neuen Anbieter erreicht, ist eine Neuigkeit), **Industrie** (stellt nie
eine Industrieregel still) und **Standard**. Ein Profil verschiebt Ereignisse nur in den aufgezeichneten, gezählten stillen
Strom: Die nie stillen Arten und die Notausgänge hängen nicht davon ab. Ein Neuankömmling mit privater MAC, dessen Hostname
zu einem in den letzten 30 Tagen gesehenen Gerät mit privater MAC passt, wird mit 25 als „wahrscheinlich <name> mit neuer
privater Adresse“ bewertet und ist bei einem persönlichen Gerät still; ein Neuankömmling mit Hersteller-MAC wird nie so
behandelt.

*Seit 4.10.1* gilt das nur, wenn das frühere Gerät weg war, bevor das neue kam. Ist es noch im Netz, ist das neue ein gewöhnliches neues
Gerät: Ein Hostname ist leicht zu kopieren.

### `volume_anomaly`: ungewöhnliches ausgehendes Datenvolumen *(braucht `--flows`)*
Die in einem 5-Minuten-Fenster nach außen gesendeten Bytes übersteigen den eigenen Durchschnitt des Geräts um ≥3
Standardabweichungen (die Abweichung hat eine Untergrenze, damit sehr gleichmäßige Geräte nicht bei Kleinigkeiten warnen;
Zeitabschnitte unter 5 MB werden ignoriert). Bewertung 40 + 10 je zusätzlicher Abweichung. Ein Vorfall wird nicht als neues
Normal gelernt. Eine Warnung je Gerät und Stunde. Eine Warnung, die nicht gespeichert werden konnte, wird beim nächsten Takt
erneut ausgelöst (bis zu dreimal).

*Gedächtnis und Untergrenzen:* Der Durchschnitt erinnert sich nur an etwa einen Tag, sodass nach einem ruhigen Tag ein
gewöhnlicher Upload riesig aussah. DENIS führt deshalb auch die eigene **Spitze je Tag des Geräts über 14 Tage**: Sobald es
drei Tage kennt, wird eine Übertragung bis zum 1,5-Fachen dieser Spitze still aufgezeichnet (`within_peak`, „innerhalb der
eigenen 14-Tage-Spitze dieses Geräts (119 MB)“) statt ausgelöst. Ein Gerät, das fast nichts bewegt (weniger als 24
Zeitabschnitte mit 100 kB am letzten Tag und ein Mittelwert unter 1 MB), hat keine Baseline zum Vergleichen: Nur die Größe
zählt, 40 an der Untergrenze und +10 je Verdoppelung. Die Untergrenze liegt bei 5 MB, bei 25 MB für ein IoT-Cloud-Gerät zu
einem Anbieter, den es nutzt (5 MB zu einem, den es nie genutzt hat), und bei 50 MB für ein persönliches Gerät; kleinere
Übertragungen, die gewarnt hätten, werden still aufgezeichnet (`profile_floor`). Nie still: wenn der größte Teil der Bytes an
einen Anbieter geht, den das Gerät nie genutzt hat (+15), und 200 MB oder mehr in einem Zeitabschnitt von einem Gerät, das
weder Server noch NAS ist.

*Eine gemeldete Übertragung ist noch nicht üblich (4.10.1):* Die Spitze eines Tages zählt ab dem Mittag des nächsten Tages. Bis dahin wird
dieselbe Menge erneut gemeldet, höchstens einmal je Stunde.

### `unusual_hours`: aktiv, wann es sonst nie ist *(braucht `--flows`)*
Nach einer Woche Verlauf: Aktivität (≥ 50 kB) in einer Tagesstunde, in der das Gerät an **weniger als 3** seiner letzten
aktiven Tage aktiv war. Ortszeit. Bewertung 40 (zwei Tage), 50 (einer) oder 60 (keiner). Sechs Stunden Wartezeit. Eine
Warnung, die nicht gespeichert werden konnte, wird beim nächsten Takt erneut ausgelöst (bis zu dreimal).

*Tage, nicht Mengen (4.10.0):* Bis dahin musste die Stunde 2 % der Aktivität des Geräts ausmachen, sodass eine TV-Box oder ein
Babyphone mit leichter, aber regelmäßiger Nutzung in einer Stunde immer wieder warnte. Jetzt zählt DENIS unter den letzten
aktiven Tagen des Geräts (höchstens 31; ein Tag ohne Aktivität zählt nicht, sodass ein Urlaub nichts löscht) die Tage, an
denen das Gerät in dieser Stunde aktiv war. Ab dem dritten Tag ist die Stunde üblich, und sie wird wieder ungewöhnlich, wenn
diese Tage mehr als 31 aktive Tage zurückliegen. Die Einstellung erhöht die drei Tage für ein Gerät mit langem Verlauf: Bei
20 % ist die Stunde ab 7 von 31 Tagen üblich. *Grenze:* Etwas, das an drei Tagen zur selben ungewöhnlichen Stunde läuft, wird
am vierten nicht gemeldet.

*Nach dem Upgrade auf 4.10.0:* Der gespeicherte Verlauf enthält Mengen, keine Tage. Eine Stunde, die vorher üblich war,
bleibt üblich, eine andere Stunde zählt die geringste Zahl von Tagen, aus denen ihre Aktivität stammen kann. Das Upgrade löst
also keine Warnung aus, die die alte Regel nicht ausgelöst hätte, und das Übernommene wird innerhalb von 31 aktiven Tagen
durch echte Tage ersetzt.

### `arp_conflict` / `arp_mismatch`: Adressübernahme
Zwei Geräte beanspruchen innerhalb von 5 Minuten voneinander eine IP-Adresse, oder eine ARP-Nachricht hat eine
widersprüchliche Absenderadresse. Bewertung 70 (Mismatch 45), +25, wenn die umstrittene Adresse das **Standard-Gateway** ist,
+15, wenn der Beanspruchende innerhalb von 10 Minuten ≥3 Adressen nimmt. Unterliegt nicht dem Lernen. Höchstens 5 Warnungen
je Beanspruchendem und 10 Minuten.
*Untersuchen:* die MAC des Beanspruchenden, an welchem Switch-Port er hängt, ob ein DHCP-Server Duplikate ausgibt.

*Die eigene Adresse des Erfassungsrechners (4.8.0):* Wenn beide Hardwareadressen für eine IP antworten und eine davon die des
Erfassungsrechners selbst ist, ergänzen die Belege die Frage „zwei Hardwareadressen eines Rechners?“ (eine zweite
Netzwerkschnittstelle dieses Rechners, die für dieselbe Adresse antwortet). Es ist nur ein Hinweis: Die Warnung wird nicht
unterdrückt, und die Bewertung bleibt gleich.

*Die eigene Adresse von DENIS (seit 4.10.1):* Ein Anspruch auf die Adresse, die DENIS selbst verwendet, wird wie jeder andere gelesen, ebenso ein Anspruch oder eine IPv6-Router-Ankündigung,
die als Ethernet-Quelle die eigene Hardwareadresse dieses Rechners trägt, aber eine andere nennt. Die Adresse von DENIS bleibt
bei diesem Rechner, wie lange sie auch nicht gehört wurde, sodass ein anderes Gerät, das sie beansprucht, immer ein Konflikt ist. Eine andere Netzwerkschnittstelle
desselben Rechners, die für sie antwortet, löst nichts aus. DENIS liest die Adresse des Rechners beim Start: Nach einem Wechsel seiner DHCP-Adresse ist
ein Gerät, das die alte bekommen hat, kein Konflikt.

*Geschwisterschnittstellen:* Ein Router oder Access Point antwortet oft für dieselbe IP aus mehreren Funkmodulen oder Schnittstellen, deren Hardwareadressen sich nur im letzten Byte unterscheiden (bei ASUS-Mesh-Geräten gesehen). Ein solches Paar wird um 50 niedriger bewertet und daher nur protokolliert. Ein Konflikt um die Adresse des Gateways bekommt keinen solchen Abzug, bei IPv4 (seit 4.10.1) wie bei IPv6, und ebenso wenig einer um die Adresse eines Servers, eines NAS, eines Industriegeräts oder eines Geräts, das Sie mit hoch oder kritisch eingestuft haben (seit 4.10.1). (Ein Fälscher, der die Geschwisteradresse eines anderen Geräts wählt, wird daher nur protokolliert.)

*Dasselbe Gerät und bekannte Paare:* Wenn beide Beanspruchenden einen Hostnamen oder Ihren Registernamen teilen,
gehören die zwei Adressen zu einem Gerät (eine zweite Netzwerkschnittstelle oder eine neue private Adresse): −40, und
das Ereignis wird stillgehalten (`same_device`). Ein Name, den Sie im Register vergeben haben, zählt immer. Ein
Hostname, den ein Gerät selbst nennt, zählt nur, wenn der Beanspruchende länger als die Lernzeit bekannt ist, und nie
bei der Adresse eines Servers, eines NAS, eines Industriegeräts oder eines Geräts, das Sie mit hoch oder kritisch
eingestuft haben (seit 4.10.1): Ein Server mit zwei Schnittstellen in einem Netz löst daher Warnungen aus, bis das
Paar bekannt ist; geben Sie beiden im Register denselben Namen, um es sofort stillzuhalten. Ein Paar (Beanspruchender,
Inhaber, Adresse), das Sie als erwartetes Verhalten oder Fehlalarm bestätigt haben oder das an einem Tag mindestens
dreimal wiederkehrte, während beide Geräte in Betrieb blieben (typisch für einen Host mit zwei Schnittstellen in einem
Netz), ist ab dann still (`known_pair`); das erste Vorkommen wird immer ausgelöst. Ein Administrator sieht diese Paare
in den Details der Regel unter *Gerätepaare, die still sind* und kann eines **Vergessen** (seit 4.10.1): Der nächste
Konflikt wird neu beurteilt, was auch immer zuvor bestätigt wurde. Ein Paar gehört zu dem Standort, an dem es gesehen
wurde (4.11.0); eines, das eine frühere Version behalten hat, zählt nur für das eigene Netz dieses Servers, an einem
entfernten Standort wird es also noch einmal gemeldet. Ein Gerät mit privater (lokal verwalteter) MAC, das einmal eine
Adresse übernimmt, ist eine Übergabe, kein Konflikt; es wird erst einer, wenn der frühere Inhaber die Adresse sofort
zurückbeansprucht. Das Gateway und ein Beanspruchender, der drei oder mehr Adressen nimmt, werden nie stillgehalten.

*Gerouteter Verkehr und gefälschte Übergaben (4.0.3):* Ein Router, eine Firewall oder ein Layer-3-Switch transportiert die
Pakete anderer Hosts, daher wird seine Ethernet-Adresse neben vielen IP-Adressen gesehen, die nicht seine eigenen sind. Ein
Gerät, das das Gateway ist, ein Router Advertisement gesendet hat, als Router oder Firewall typisiert ist oder in drei oder
mehr /24-Netzen gesehen wurde, wird nicht für die Adressen der Hosts hinter ihm verantwortlich gemacht (seine eigenen
bekannten Adressen zählen weiterhin), sodass zwei Router, die denselben entfernten Host transportieren, keinen Konflikt mehr
auslösen. Nur abgeleitete Sichtungen werden so entschuldigt: Ein ARP-, DHCP-, mDNS- oder LLDP-Anspruch, den ein Vergifter
stellen muss, wird wie zuvor beurteilt. Das etablierte Gateway behält seine Adresse außerdem eine Stunde lang, nachdem es
zuletzt gesehen wurde, sodass ein ARP-Spoofer, der das Fünf-Minuten-Fenster abwartet, die Adresse nicht mehr übernehmen und
den echten Router zum beschuldigten Beanspruchenden machen kann. Eine DHCP-Lease für eine Adresse, deren Inhaber in der
letzten Minute darauf gesehen wurde, löst `arp_conflict` aus und belässt die Adresse beim Inhaber, sodass eine gefälschte
DHCP-Bestätigung die Adresse eines aktiven Geräts nicht unbemerkt verschieben kann. Von LLDP angekündigte
Switch-Verwaltungsadressen werden nicht von der Quelladresse des jeweiligen Ports beansprucht.

*IPv6 (optional, `--ipv6`):* Zwei Geräte, die eine IPv6-Adresse beanspruchen, lösen genau dieselbe `arp_conflict`-Warnung aus
(gleiches Gewicht, gleiche Wartezeit, Ausnahmen und Gateway-Behandlung; die Details der Warnung sagen `family: ipv6`). IPv6
ist konstruktionsbedingt stiller, weil die eigene Duplicate-Address-Detection von SLAAC die meisten Kollisionen schon
verhindert, daher wird nur ein klarer Streit gemeldet: ein exklusives Neighbor Advertisement (Override-Flag gesetzt; Anycast-
und Proxy-Ankündigungen sind nie ein Anspruch) für eine Adresse, die eben ein anderes Gerät genutzt hat, und nur wenn die
beiden Geräte sie innerhalb von 5 Minuten hin- und hertauschen. Eine Übergabe ist kein Konflikt, sodass ein Gerät mit
Privacy-Adressen, das seine Hardwareadresse geändert hat und nie zurückkehrt, still bleibt. Ein Herausforderer der Adresse
des **IPv6-Routers** (ein Gerät, das Router Advertisements mit einer Lebensdauer ungleich null sendet; eine Stunde lang
gehalten, wie das IPv4-Gateway) wird sofort gemeldet, mit dem Gateway-Zuschlag von +25, und übernimmt die Adresse nie. Ein
Router, der für einen Host antwortet (Proxy-ND), und dasselbe `fe80::1`, das auf mehreren VLANs eines gespiegelten Trunks
wiederverwendet wird, sind keine Konflikte. Eine aus einer Hardwareadresse gebildete Adresse (EUI-64) wird für das Gerät,
aus dem sie gebildet wurde, um 20 niedriger und gegen jeden anderen Beanspruchenden um 10 höher bewertet.

*Belege (4.4.2):* Die Warnung benennt, was sie gesehen hat. Der Warnungsdialog zeigt eine Zeile unter „Beweise“ (vor 4.6.0
unter „Warum diese Bewertung“), zum Beispiel „Gesehen als: eine ARP-Antwort auf enx020000000001, VLAN 150“, und
`raw_details.evidence` der Warnung enthält dieselben Fakten:

```json
"evidence": {
  "via": "arp_reply",
  "interface": "enx020000000001",
  "vlan": 150,
  "ethernet_source": "aa:bb:cc:00:00:01",
  "agent": "site-b",
  "holder": { "via": "arp_request", "interface": "eth0", "vlan": 150, "ethernet_source": "aa:bb:cc:00:00:02" }
}
```

`via` ist die Art der Beobachtung, die den Anspruch gestellt hat: `arp_reply`, `arp_request` (die Absenderfelder einer Anfrage
beanspruchen genauso wie die einer Antwort), `arp_announce` (Gratuitous ARP), `dhcp_ack` (die Bestätigung eines Servers),
`dhcp_renew` (ein Client, der die Adresse mitführt, die er hält), `mdns`, `ssdp`, `neighbor_advert`, `neighbor_echo` und die
abgeleiteten Ansprüche `tcp_source`, `icmp_source` und `flow` (die IP-Quelle eines Pakets oder Flows; schwacher Beleg).
`interface` ist die Erfassungsschnittstelle (die Hauptschnittstelle oder eine Spiegelschnittstelle), auf der der Frame gesehen
wurde; `vlan` ist nur vorhanden, wenn die Erfassung ein Tag gesehen hat; `ethernet_source` ist die Ethernet-Quelle des Frames
(bei einer DHCP-Bestätigung die des Servers, nicht die des Clients); `agent` ist der Agent, der es gemeldet hat (vom Master
gesetzt). `holder` enthält dieselben Fakten für den letzten Anspruch des Inhabers auf diese Adresse, soweit der Collector
sich daran erinnert (nur IPv4-`arp_conflict`; ein Inhaber, dessen Anspruch nicht gemerkt wurde, etwa nach einem Neustart, hat
schlicht kein `holder`; bei IPv6-`ndp_conflict` wird nur die Seite des Beanspruchenden festgehalten). Jeder Schlüssel ist
optional, und eine vor 4.4.2 gespeicherte Warnung hat kein `evidence`-Objekt; es enthält nie Nutzdaten, und der
Schnittstellenname und die Agent-ID werden auf 64 Zeichen gekürzt. `arp_mismatch` und `ndp_mismatch` tragen dasselbe Objekt.
Die Bewertungen und die übrigen Texte sind unverändert.

*Ein Name ist nicht immer ein Nachweis (4.10.1):* Seinen Hostnamen gibt ein Gerät selbst bekannt. Ein gemeinsamer Hostname zählt deshalb nur,
wenn das beanspruchende Gerät länger als die Lernphase bekannt ist, und nie bei der Adresse eines Servers oder NAS, eines Industriegeräts oder
eines Geräts, das Sie als hoch oder kritisch eingestuft haben. Derselbe Registername bei beiden, den eine Person vergeben hat, zählt immer. Auch
die niedrigere Bewertung verwandter Schnittstellen gilt für diese Adressen nicht.

### `lan_scan`: Scan des internen Netzes *(braucht Verkehrsanalyse an einem Spiegelport)*
Ein **bereits bekanntes** Gerät berührt innerhalb eines kurzen gleitenden Fensters plötzlich viele verschiedene lokale Hosts oder viele verschiedene Ports auf einem lokalen Host – die Signatur eines kompromittierten Geräts, das das LAN scannt, was `new_device_burst` (viele *neue* Geräte auf einmal) nicht abdeckt. Auf Breite gestützt, nicht auf den Verbindungszustand, wie der Rest der Regel-Engine: standardmäßig 8 verschiedene lokale Adressen oder 8 verschiedene Ports auf einer lokalen Adresse innerhalb von 2 Minuten. Bewertung 55, +3 je Adresse oder Port über dem Schwellenwert. Eine Warnung je Gerät und Stunde (einstellbar), dann beginnt das Fenster neu. Weil sie Verkehr zwischen Geräten beurteilt, sieht sie nur, was einen Mirror-/SPAN-Port überquert; an einem gewöhnlichen Port sieht sie nur Verkehr zum und vom Collector selbst. Bei eingeschalteten IPv6-Flows (`--ipv6`) zählen auch Unique-Local-IPv6-Adressen (`fc00::/7`) als lokale Hosts, beurteilt mit denselben Schwellenwerten im selben Fenster – ein über beide Adressfamilien verteilter Sweep bleibt ein Sweep. Sobald die Zahl der Adressen wie ein Sweep aussieht, werden die Adressen zuerst zu Geräten zusammengefasst (die IPv4-, Link-Local-, Unique-Local- und globalen Adressen eines Geräts sind ein Host), sodass ein Dual-Stack-Gerät, das mit seinen Nachbarn spricht, nicht mehrfach gezählt wird; die Details der Warnung listen die `addresses` auf. Nur wirklich lokale Adressen zählen für diese Schwellenwerte: die Netze, die der Standort überwacht (das eigene /24 des Geräts, wo keines bekannt ist), und jede Adresse, die das Register als Gerät des Standorts kennt. Andere private Adressen, einschließlich Carrier-Grade-NAT (`100.64.0.0/10`, zum Beispiel die `100.100.100.100` eines Mesh-VPN) und der LAN-Adressen, die ein Peer-to-Peer-Partner preisgibt, werden in einem eigenen Fenster mit **verdoppelten** Schwellenwerten beurteilt, sodass ein echter Sweep eines gerouteten Netzes weiterhin auslöst und das Netz eines Fremden nicht (die Warnung sagt das). Auf einem Host zählt der Windows-Dateifreigabesatz (Ports 135, 137, 138, 139, 445) als ein Port, und UDP-Ports ab 1024 zählen nur, wenn es mindestens 20 davon sind. TCP-Ports des dynamischen Bereichs (49152-65535) zählen als **ein** Port, wenn sie die Mehrheit der auf diesem Host gezählten Ports sind (4.6.0): Die Verkehrsdatensätze von DENIS behalten den niedrigeren der zwei Ports einer Verbindung und nicht, welche Seite sie geöffnet hat, sodass eine Häufung kurzer Verbindungen zu einem Gerät, das auf einem dynamischen Port dient, die eigenen, fast fortlaufenden Quellports des Clients zeigt. Ein Scan von Dienstports zählt weiterhin jeden Port, auch mit beigemischten dynamischen Ports; ein Scan, der nur den dynamischen Bereich berührt, wird nicht als Portscan gemeldet (beste Vermutung: selten, ein Scanner versucht zuerst Dienstports). Der Host-Sweep (viele Adressen) ist unverändert. Die zwei Schwellenwerte können nicht unter 5 gesetzt werden; ein gespeicherter niedrigerer Wert wird einmal auf 5 angehoben, mit einem Audit-Eintrag und einem Hinweis auf der Zustandsseite. Eine Verbindung, deren erste Pakete zeigen, dass die andere Seite sie geöffnet hat, zählt nicht (seit 4.10.1): Ein von vielen Clients erreichter Server ist kein Scanner. Wo der Datensatz nicht sagt, wer sie geöffnet hat, zählt sie wie zuvor. Auch eine Verbindung, von der nur die Antwort des Geräts (SYN+ACK) gesehen wurde, zählt: Eine Erfassung, die nur eine Richtung sieht (ein Spiegelport dessen, was der Switch zum Gerät sendet oder von ihm), kann daher die Antworten eines beschäftigten Servers an seine Clients zählen. Spiegeln Sie beide Richtungen. *Typischer Fehlalarm:* ein Schwachstellenscanner oder Überwachungsserver, der das LAN berechtigt durchläuft – fügen Sie ihn als Ausnahme hinzu.

### `lan_sweep`: interner ARP-Sweep
Ein Absender fragt innerhalb von zwei Minuten per ARP nach mindestens 20 verschiedenen lokalen Adressen: die Signatur von
`nmap -sn`, `arp-scan`, Metasploit oder einem Wurm, der das Subnetz kartiert, bevor er sich ausbreitet. Anders als `lan_scan`
braucht das keinen Spiegelport – ARP-Anfragen sind Broadcasts, also ist es an jedem Switch-Port sichtbar. Bewertung 70, +1 je
Adresse über dem Schwellenwert (auf +20 begrenzt). Das Gateway ist vollständig ausgenommen (es fragt routinemäßig seine ganze
Clienttabelle erneut per ARP ab); ein Erkennungswerkzeug (Fing, die eigene „Netzwerkkarte“ eines Routers, Home Assistant, ein
UniFi-Controller), das während der Lernphase beim Durchlaufen gesehen wird, wird gemerkt und nie wieder beurteilt. Auch ein
Sweep, der in wenigen Sekunden vorbei ist, wird gesehen: Die Erfassung gibt jede verschiedene Adresse weiter, nach der ein
Absender fragt (seit 4.10.0 bis zu 128 je Absender alle 5 Sekunden; ein älterer entfernter Sensor gibt 32 weiter, sodass dort
ein Sweep, der in 5 Sekunden vorbei ist, höchstens als 32 Adressen zählt).
Die Warnung wird bei der ersten Adresse über der Grenze ausgelöst, daher ist die Zahl darin die Grenze, nicht die Größe des
Sweeps.

*Access Points (4.10.0):* Ein Access Point fragt für seine Clients wie ein Router. Ein Gerät, dessen **Typ eine Person**
im Register auf *access point* oder *mesh node* **gesetzt hat**, wird erst ab **100** verschiedenen Adressen in zwei Minuten
gemeldet. Nur der von Ihnen gesetzte Typ zählt: Der Typ, den DENIS errät, stützt sich auf das, was ein Gerät über sich selbst
sagt (ein Name, mDNS, LLDP), was jeder nachahmen kann, daher wird ein erratener Access Point wie jedes andere Gerät
beurteilt. Ein Sweep eines ganzen /24 wird bei einem Access Point trotzdem gemeldet. *Grenze:* Wer die Hardwareadresse eines
benannten Access Points übernimmt, erhält dessen höhere Grenze.

*Übliche Sweeps (4.10.0):* Ein Gerät, dessen Sweep an **vier Tagen** gemeldet wurde (mit mindestens 20 Stunden Abstand und
ohne Lücke von mehr als 14 Tagen), wird danach erst ab dem Anderthalbfachen seiner üblichen Größe gemeldet. Die übliche Größe
ist die kleinste der letzten vier gemeldeten, gemessen bis zum Ende des Sweeps. Die Grenze liegt nie über **64** Adressen,
sodass ein Sweep eines ganzen /24 oder von 64 oder mehr Adressen jedes Mal gemeldet wird, wie oft er auch zuvor vorkam. Ein
Scanner kann die Regel nicht unbemerkt antrainieren: Nur wirklich ausgelöste Warnungen zählen (keine, die eine Ausnahme
verworfen hat, die unter der Mindestbewertung blieb oder nicht gespeichert werden konnte), mehrere an einem Tag zählen einmal,
und ein still gebliebener Sweep hebt die Grenze nie an. Nach 14 Tagen ohne Sweep fängt das Gerät neu an. Was gemerkt wird
(höchstens 1.000 Geräte, das mit dem am längsten zurückliegenden Sweep fällt zuerst heraus), wird gespeichert und übersteht
einen Neustart; *Alle gelernten Baseline-Daten vergessen* löscht es. Ein nicht gemeldeter Sweep wird in *Warum es nicht
ausgelöst hat* als *für dieses Gerät üblich* oder *Gerätetyp ausgelassen* geführt. *Grenze:* Ein Scanner, der klein bleibt
und hinnimmt, an vier Tagen gemeldet zu werden, ist danach unterhalb seiner Grenze still. Die Zahlen 100, 4 und 64 sind eine
beste Vermutung, nicht in vielen Netzen gemessen.

*Nach einem Neustart (4.8.0):* Ein Access Point, ein Telefon oder jedes Gerät, das neu startet, fragt direkt nach dem Booten
nach seinen Nachbarn. Wenn das Gerät von diesem DENIS schon gehört wurde, mindestens 90 Sekunden still war und wieder gehört
wird, werden seine ARP-Anfragen der nächsten 5 Minuten als „nach der eigenen Rückkehr“ markiert, und in dieser Zeit löst nur
ein Schwall von mindestens 40 verschiedenen Adressen (das Doppelte der üblichen 20) die Warnung aus, mit derselben Bewertung.
Ein jetzt erstmals gesehenes Gerät, eines, das zuletzt vor dem Start von DENIS gesehen wurde (nichts beweist, dass es weg
war), und ein Gerät, das lange läuft, warnen ab 20 Adressen.
*Grenze (beste Vermutung, nicht gemessen):* Ein Gerät, das 90 Sekunden still bleibt und dann innerhalb von 5 Minuten weniger
als 40 Adressen durchläuft, sieht für diese Regel wie ein Neustart aus; ein Sweep eines ganzen /24 oder eines größeren Netzes
wird weiterhin gemeldet.

### `iot_initiates_admin`: ein IoT-Gerät öffnet eine Administrationssitzung *(braucht Ost-West-Erfassung oder einen Spiegelport)*
Eine Kamera, ein Drucker, ein Fernseher, ein Smart-Home-Gerät, Telefon, Tablet oder industrielles Feldgerät (SPS, RTU, Antrieb, Sensor, Sicherheits- oder Gebäudesteuerung, Roboter und Ähnliches; nicht HMI, SCADA-Server, Historian oder Engineering-Workstation) **öffnet** SSH (22), Telnet (23), SMB (445, 139), RDP (3389), VNC (5900-5903), WinRM (5985, 5986) oder ADB (5555) zu einem anderen Gerät in Ihrem Netz. Solche Geräte administrieren fast nie andere; eine kompromittierte Kamera, die sich nach innen ausbreitet (im Mirai-Stil), schon. Es zählen nur Verbindungen, deren Öffner die Erfassung durch den TCP-Handshake bewiesen hat (Ost-West-Datensätze mit bestätigtem Initiator), nie einer, der aus Portnummern erraten wurde; UDP zählt nie. Der Typ ist der aus dem Register, mit Ihrer Korrektur angewendet: Ein als Kamera typisierter PC wird durch Korrigieren seines Typs behoben. IPv4 und IPv6.

*Versuche (4.6.0):* Ein SYN, das die Gegenstelle nicht mit SYN-ACK beantwortet hat (abgelehnt, verworfen oder gefiltert), ist
ein Versuch, keine Sitzung: Die Warnung sagt dann, das Gerät habe den Dienst **zu öffnen versucht**, die Belege sagen, dass
keine Verbindung angenommen wurde (`accepted: false` in der Warnung, auch je Gegenstelle), und ein Versuch wird nie als
übliches Paar gelernt. Die Bewertung bleibt gleich: Ein Feldgerät, das Administrationsports an seinen Nachbarn probiert, ist
genau das, was eine sich ausbreitende Infektion tut, ob diese antworten oder nicht. Eine aus einem früheren Erfassungsfenster
übernommene Verbindung und ein Datensatz von einem Agenten älter als 4.6.0 zählen wie zuvor als geöffnet.

*Lernen:* Die Paare, zu denen ein Gerät Administrationssitzungen öffnet, werden gelernt, solange der Standort in seiner
Lernphase ist **und** während der ersten Lernphase, nachdem diese Regel zum ersten Mal Ost-West-Daten vom Standort gesehen hat
(sodass das spätere Einschalten der Ost-West-Erfassung mit einem Lerntag beginnt, nicht mit einem Schwall von Warnungen); die
Lernuhr wird gespeichert und übersteht einen Neustart.
Danach wird ein neues Paar gemeldet und gelernt; höchstens 8 Gegenstellen werden je Gerät und Richtung behalten (die am
längsten nicht gesehene fällt weg; eine mit mehr gespeicherte Baseline wird beim Lesen auf die acht jüngsten gekürzt).

*Bewertung:* 70 (hoch); +10 für ein industrielles Feldgerät; +10, wenn es in einem Fenster drei oder mehr Geräte erreicht hat;
20 weniger für ein Telefon oder Tablet, das nur Dateifreigaben (SMB) geöffnet hat, was Dateimanager-Apps tun, und 20 weniger
für einen Drucker oder Scanner, der nur Dateifreigaben (SMB) geöffnet hat, was Scan-in-Ordner tut. *Wartezeit:* eine Warnung
je Gerät und Stunde, die jede neue Gegenstelle des Fensters nennt; eine in dieser Stunde gesehene neue Gegenstelle wird nicht
gelernt und nach Ablauf der Stunde gemeldet. Nicht auf der Liste der nie stillen Regeln. Verwenden Sie
`--rule-weight iot_initiates_admin=<weight>`.

### `admin_into_critical`: neuer Administrationszugriff auf ein kritisches Gerät *(braucht Ost-West-Erfassung oder einen Spiegelport)*
Ein Gerät, das das nie zuvor getan hat, öffnet eine Fernadministrationssitzung (RDP, SSH, WinRM, VNC oder Telnet) zu einem
Gerät, das Sie im Register als **hoch** oder **kritisch** eingestuft haben (die Kritikalität im Gerätefeld): laterale Bewegung
in Richtung eines Domänencontrollers, Dateiservers oder SCADA-Servers. Dateifreigabe (SMB) wird nicht beurteilt: Die meisten
Clients binden Dateifreigaben ein, und eine Administratorfreigabe lässt sich ohne Lesen der Nutzdaten nicht von einer
Dateifreigabe unterscheiden. Dieselben Handshake-Belege wie bei `iot_initiates_admin`; IPv4 und IPv6.

*Versuche (4.6.0):* Wenn das Ziel keines der SYNs der Quelle mit SYN-ACK beantwortet hat (es hat sie abgelehnt, verworfen oder
gefiltert), sagt die Warnung, die Quelle habe den Dienst **zu öffnen versucht**, nicht, dass sie ihn geöffnet habe, die Belege
sagen, dass die Verbindung nicht angenommen wurde (`accepted: false`), und die Bewertung ist um 20 niedriger: Ein Versuch an
einem Gerät mit Einstufung hoch oder kritisch ist trotzdem einen Blick wert, aber nichts wurde erreicht. Ein Versuch wird nie
als üblicher Administrator gelernt, sodass eine spätere Sitzung von derselben Quelle weiterhin beurteilt wird; die Wartezeit eines Versuchs hält nur weitere Versuche zurück (4.10.1). Bekannte Grenze: Ein SYN im letzten Moment eines Erfassungsfensters, dessen SYN-ACK in das nächste fällt, liest
sich als Versuch (beste Vermutung: selten, die beiden liegen Millisekunden auseinander).

*Lernen:* Die Quellen von Administrationssitzungen werden für **jedes** Gerät gelernt, eingestuft oder nicht, sodass das spätere Einstufen eines Servers als kritisch seine üblichen Administratoren nicht meldet. Lernen wie bei `iot_initiates_admin` (Lernphase des Standorts plus die erste Lernphase der Ost-West-Daten); danach wird eine neue Quelle in ein Gerät mit Einstufung hoch oder kritisch gemeldet und gelernt, und in jedes andere Gerät nur gelernt. Eine mit **admin-workstation** markierte Quelle (Gerätefeld, Tags) wird ohne Warnung gelernt. Höchstens 8 Quellen werden je Gerät behalten (siehe den Lernhinweis zu `iot_initiates_admin`). Bei einem Gerät, das mehr hatte, sagt die Warnung, dass die Quelle keine der neuesten üblichen ist, nicht, dass sie nie zuvor verbunden war, und die Bewertung ist 20 niedriger (seit 4.10.1); kennzeichnen Sie die bekannten Administratoren mit **admin-workstation**.

*Bewertung:* 60 (mittel); +10, wenn das Ziel als kritisch eingestuft ist; +10, wenn die Quelle kein Computer, Laptop, Server,
virtuelle Maschine, Thin Client, Hypervisor oder Engineering-Workstation ist; 20 weniger für einen Versuch, den das Ziel nicht
angenommen hat. *Wartezeit:* einmal je Quelle und Ziel in 24 Stunden. Nicht auf der Liste der nie stillen Regeln. Die Warnung
wird unter dem kritischen Gerät abgelegt; Vorfälle nennen die Quelle als Akteur. Verwenden Sie
`--rule-weight admin_into_critical=<weight>`.

### `outbound_fanout`: Fan-out wie bei Würmern/Spam *(braucht `--flows`)*
Ein bereits bekanntes Gerät kontaktiert innerhalb von fünf Minuten mindestens 10 verschiedene **öffentliche** Adressen auf einem Fernadministrations-, Dateifreigabe-, Datenbank- oder Wurm-/Spam-Signaturport (dieselben Ports, die `new_port` markiert, plus 2323/5555/7547 – Mirais alternativer Telnet-Port, ADB, TR-069): die Signatur der Ausbreitung von Botnetzen der Mirai-Familie und von Spam-Bots. Anders als `lan_scan` (das öffentliche Adressen absichtlich ignoriert) und `new_destination` (dessen Unterdrückung rotierender Häufungen einen Fan-out nach den ersten paar aktiv verbirgt) wird dies jedes Mal neu beurteilt – der Port wird nie als normal gelernt und nie als „rotierend“ eingestuft. Bewertung 75, +1 je Adresse über dem Schwellenwert. Als `server` typisierte Geräte oder solche, deren Typ „mail“ enthält, sind ausgenommen (ein Mailserver verteilt berechtigt auf Port 25). Verbindungen, die die externe Adresse zu einem Dienst geöffnet hat, den dieses Gerät anbietet, zählen nicht (seit 4.10.1); ein Datensatz, der nicht sagt, wer sie geöffnet hat, zählt. Auch öffentliche IPv6-Adressen zählen bei eingeschalteten IPv6-Flows, im selben portweisen Fenster wie IPv4-Adressen.

### `new_destination_v6` / `ndp_mismatch`: die IPv6-Gegenstücke
*Optional (`--ipv6`); siehe [IPv6](concepts.md#ipv6-optional).*
`new_destination_v6` ist der IPv6-Zwilling von `new_destination` *(braucht `--flows`, `--ipv6-subnet`)*: Ein Gerät kontaktiert
eine äußere IPv6-Adresse, die es nie genutzt hat. Sie wird genau wie `new_destination` bewertet (35 für einen ersten Kontakt,
+15, wenn kein anderes Gerät hier die Adresse kontaktiert hat, +15 für einen Port, den das Gerät nie genutzt hat, +10/+20 für
1 MB/50 MB gesendet, -10/-20 für ein Gerät, das schon mit 100/500 IPv6-Hosts spricht), mit einer Anpassung: Eine Adresse im
selben /64 wie eine, die das Gerät bereits nutzt, ist der „Nachbar“ (-10), wo IPv4 dasselbe /24 verwendet. Sie hat ihr eigenes
Gewicht und dieselbe Unterdrückung rotierender Ziele: NTP/STUN und jeder Port, auf dem eine Häufung neuer IPv6-Adressen einen
rotierenden Dienst zeigt, wiederholen sich nach einigen Warnungen nicht mehr, außer der Kontakt ist ein starkes Signal (ein
riskanter Port oder 1 MB oder mehr an eine Adresse gesendet, die niemand sonst nutzt). Dieser Zustand wird getrennt von dem von
IPv4 geführt, sodass eine IPv6-Häufung nie IPv4-Warnungen auf demselben Port stillhält, und IPv6-Ziele werden in ihrer eigenen
Liste gelernt, sodass sie nie zum IPv4-Abschlag „spricht schon mit vielen Hosts“ zählen. Bei eingeschalteten IPv6-Flows
beurteilen die Bedrohungsliste, `lan_scan`, `outbound_fanout`, `ot_internet_exposure` und `segmentation_violation`
IPv6-Verkehr genau wie IPv4-Verkehr, und jede IPv6-Konversation wird als Beziehung aufgezeichnet. IT-Regeln (`it_watch`, die
IPv6-Netze annehmen), `new_port` (ein gelernter Portsatz für beide Familien) und `dns_resolver_changed` (ein IPv6-Resolver wird
gegen die eigenen IPv6-Resolver des Geräts beurteilt, mit eigener Lernuhr) decken IPv6 ebenfalls ab. Industrielle
Konversationen zwischen zwei IPv6-Geräten werden wie IPv4-Konversationen dekodiert (alle OT-Regeln unten gelten), die
Bedrohungsliste passt auch auf einen IPv4-Eintrag, der über eine NAT64-Adresse (`64:ff9b::/96`, `64:ff9b:1::/48`) erreicht wird,
und bei eingeschalteter Ost-West-Erfassung wird IPv6-Verkehr zwischen zwei lokalen Geräten zu Beziehungen und wird wie IPv4 von
`segmentation_violation` beurteilt. `ndp_mismatch` ist der IPv6-Zwilling von `arp_mismatch`: Ein Neighbor Advertisement (die
ARP-Antwort von IPv6) trägt eine Hardwareadresse, die von der eigenen Ethernet-Quelle abweicht. Bewertung 45, in das eigene
Gewicht von `arp_conflict` eingerechnet – seinem IPv4-Zwilling, nicht `new_destination_v6` (kein eigener
`--rule-weight`-Eintrag, dieselbe Abkürzung, die `arp_mismatch` mit dem Gewicht von `arp_conflict` nimmt, sodass das
Herunterdrehen des IPv6-Rotationsrauschens nie unbemerkt auch dieses L2-Spoofing-Signal abschaltet). Höchstens eine Warnung je
Paar aus Beanspruchendem und Adresse und je Wartezeitfenster. Ein Hypervisor, ein Laptop, der eine virtuelle Maschine andockt,
oder ein WLAN-Repeater, der die Adressen seiner Gäste übersetzt, sendet solche Ankündigungen für viele Adressen unter seiner
eigenen Hardwareadresse: Ab der **dritten** verschiedenen Adresse, für die eine Hardwareadresse innerhalb einer Stunde
abweicht, wird es als Bridge behandelt, die Bewertung sinkt von 45 auf 15 (die Warnung erklärt, warum, mit der Anzahl
der Adressen und der verschiedenen Hardwareadressen darin), und es gibt je
Hardwareadresse und Wartezeit eine Warnung statt einer je Gast. Die ersten zwei bleiben in voller Stärke, und ein Mismatch auf
der Adresse des IPv6-Routers wird nie gesenkt.

### `rogue_ra`: ein nicht erkannter IPv6-Router
*Optional (`--ipv6`); siehe [IPv6](concepts.md#ipv6-optional).*
Der IPv6-Zwilling von `rogue_dhcp`, gleiche Form: Ein Gerät, das während der Lernphase keine IPv6-Router-Advertisements
gesendet hat, beginnt sie zu senden – ein nicht autorisierter Router kann den Verkehr jedes IPv6-fähigen Geräts über sich
selbst umleiten. Bewertung 70, in das eigene Gewicht von `rogue_dhcp` eingerechnet. Einmal je neuem Router gemeldet, über
Neustarts hinweg gemerkt (`router_advertisers_v6`). Ein Herausforderer der Adresse des Routers ist Sache von `arp_conflict`,
siehe oben.

### `device_silent` / `agent_offline`: ein zuverlässiges Gerät ist verschwunden
Ein Gerät, das in ≥90 % der Stunden der letzten Woche online war (und ≥48 h beobachtet wurde), ist seit `--silent-minutes` (Standard 120) nicht gesehen worden. Bewertung 45, +15 für Router/NAS/Server/Kameras, +10, wenn es praktisch nie offline war, −10 bei Geräten mit privater MAC. Eine Warnung je Ausfall; ein Info-Ereignis, wenn es zurückkehrt. Wenn ein entfernter Agent aufhört zu berichten, wird **eine** `agent_offline`-Warnung ausgelöst statt einer je Gerät; ihre Bewertung wird mit `device_silent` gewichtet, sodass Gewicht 0 dort auch die Warnung zu einem Agenten zu einem Info-Ereignis macht (die eigene Nachricht der Benachrichtigungskanäle über einen Agenten, der offline ist, hängt nicht davon ab). Jede der beiden Warnungen wird bei der nächsten Prüfung erneut ausgelöst, wenn sie nicht gespeichert werden konnte. Solange der ARP-Sweep ausgeschaltet ist (*Einstellungen → Erfassung → Aktive Abfragen*), werden die Geräte, die DENIS selbst beobachtet, nicht beurteilt, weil ein stilles Gerät dann genauso aussieht wie eines, das weg ist: Ein Server, der wirklich stehen bleibt, wird dann auch nicht gemeldet. Nach dem erneuten Einschalten des Sweeps werden sie beurteilt, sobald ein Sweep abgeschlossen ist und 15 Minuten vergangen sind. Von einem Agenten gemeldete Geräte werden wie zuvor beurteilt. *Braucht aktive Sweeps:* Unter `--passive-only` werden die Geräte, die DENIS selbst beobachtet, nicht beurteilt; entfernte Agenten und ihre Geräte schon.

*Nach dem Ausfall eines Agenten (4.10.1):* Solange der Agent weg war, hat niemand den Standort beobachtet; die Stille seiner Geräte zählt
deshalb ab der Rückkehr des Agenten.

### `rogue_dhcp`: ein neuer DHCP-Server
Ein Gerät, das zuvor keine DHCP-Anfragen beantwortet hat, beginnt Adressen zu vergeben (OFFER/ACK auf der Leitung gesehen). Während der Lernphase gesehene Server sind die normalen und werden über Neustarts hinweg gemerkt. Bewertung 70; 40, wenn es das Standard-Gateway ist (ein Router, der neu DHCP einschaltet). Eine Antwort, die die eigene Adresse von DENIS als Quelle trägt, wird ebenfalls beurteilt, sofern nicht eine andere Schnittstelle dieses Rechners sie gesendet hat (seit 4.10.1). Einmal je Gerät gemeldet. Ein nicht autorisierter DHCP-Server kann jedem Client ein falsches Gateway oder einen falschen DNS-Server geben, daher lohnt es sich, das am ersten Tag zu wissen. *Untersuchen:* die MAC und den Switch-Port in der Warnung; DHCP-Snooping auf verwalteten Switches aktivieren.

### `dhcp_options_changed`: Router oder DNS eines bekannten Servers haben sich verschoben
Ein DHCP-Server, den DENIS schon kennt, beginnt, einen anderen Router (Option 3) oder DNS-Server (Option 6) zu verteilen als zuvor – das DNSChanger-/GhostDNS-Muster, für `rogue_dhcp` unsichtbar, da sich die MAC des Servers nie ändert. Bewertung 60 oder 75, wenn der neue DNS-Server eine öffentliche Adresse ist, die noch kein Gerät im Netz nutzt. Je Server und seit 4.10.1 je Netz, für das er antwortet (ein Server oder Relay bietet jedem VLAN seinen eigenen Router an), neu gelernt, unabhängig von der Lernphase, und über Neustarts hinweg gespeichert; eine Warnung je Server alle sechs Stunden. Wenn die Warnung nicht gespeichert werden kann, werden der frühere Router und DNS-Server als Baseline behalten, sodass die nächste Antwort sie erneut auslöst. *Typischer Fehlalarm:* eigentlich keiner – ein Administrator, der den DNS-Anbieter wechselt oder einen Router ersetzt, ist genau das, was dies sichtbar machen soll, und es ist eine einzige, bestätigbare Warnung.

### `dns_resolver_changed`: ein Gerät nutzt plötzlich einen Resolver, den es nie zuvor verwendet hat *(braucht passives DNS — siehe [Passives DNS](passive-dns.md))*
Ein Gerät erhält eine DNS-Antwort von einer Resolveradresse, von der es zuvor keine erhalten hat, nachdem sich sein eigener Resolversatz setzen konnte (still gelernt für die übliche Lernphase, sobald passives DNS das Gerät zum ersten Mal sieht, sodass das Einschalten der Funktion nicht sofort den bereits vorhandenen Resolver jedes Geräts beurteilt). Beurteilt wird nur die *Änderung*, nie, welchen Resolver ein Gerät von sich aus nutzt – ein Chromecast, der immer `8.8.8.8` fragt, lernt `8.8.8.8` einmal und warnt dafür nie wieder. Basisbewertung 40, +25, wenn der neue Resolver eine öffentliche Adresse ist, die kein anderes Gerät in diesem Netz nutzt, +15, wenn es ein lokales Gerät ist, das weder das Gateway noch ein von Ihrem DHCP verteilter DNS-Server ist, −10 bei einem bekannten öffentlichen Resolver (Google, Cloudflare, Quad9, OpenDNS, …), −30, wenn es der DNS-Server ist, den Ihr eigener DHCP-Server gerade verteilt (höchstwahrscheinlich eine Lease-Erneuerung), −20, wenn mindestens 3 andere Geräte hier ihn bereits nutzen (ein etablierter Resolver). Eine Warnung je Gerät alle sechs Stunden; ein weiterer neuer Resolver, der in dieser Zeit genutzt wird, wird gemeldet, wenn er danach wieder genutzt wird (seit 4.10.1), jeder Resolver einmal. Drei oder mehr Geräte, die innerhalb einer Stunde zum *selben* neuen Resolver wechseln, werden aufgezeichnet, aber nur die ersten drei lösen eine Warnung aus, mit dem Hinweis, dass dies nach einer absichtlichen netzweiten Änderung aussieht. Ein Auslösen hier unterdrückt das passende `new_destination` auf Port 53 zehn Minuten lang, sodass ein Resolverwechsel eine Warnung ist, nicht zwei. *Rotation von IPv6-Präfixen:* Ein neuer globaler IPv6-Resolver mit derselben Interface-Kennung (die letzten 64 Bit, nicht null) wie ein bereits beim Gerät vorhandener, unter einem anderen Präfix, ist derselbe Resolver, nachdem ein Internetanbieter das Präfix geändert hat: Sein Verlauf wandert auf die neue Adresse, keine Warnung wird ausgelöst, und eine informative Notiz (Bewertung 0, `prefix_rotation`) wird je Standort und Kennung und Tag behalten. *Typischer Fehlalarm:* Sie haben den DNS-Anbieter gewechselt, einen VPN-Client eingeschaltet oder den Router ersetzt – die Warnung sagt das offen, und keine Aktion ist nötig, wenn das passiert ist. *Untersuchen:* die Netzwerkeinstellungen und die installierte Software des Geräts; wenn viele Geräte auf einmal gewechselt haben, zuerst den Router und den DHCP-Server prüfen. Die nachgeschlagenen Namen selbst sind nie in dieser Warnung enthalten – nur die Resolveradresse –, da sie sonst Browserdaten ohne Erkennungswert exportieren würden.

### `port_move`: ein Gerät ist an einen anderen Switch-Port gewandert *(braucht per SNMP ausgelesene Switches — siehe [Switches](switches.md))*
Ein registriertes Gerät, das seit **mindestens 7 Tagen** an einem Port gesteckt hat (und dort bei mindestens 3 Abfragen gesehen wurde), taucht an einem anderen Port auf, desselben Switches oder eines anderen Switches desselben Standorts, durch zwei aufeinanderfolgende Abfragen bestätigt. Basisbewertung 30, +25 für ein Gerät, das normalerweise an seinem Platz bleibt (Industrieanlage, ein Server, Drucker, Kamera, Access Point, Firewall, Kassensystem, …), +15, wenn Sie seine Kritikalität als hoch oder kritisch eingestuft haben, +15, wenn der neue Port oder das neue VLAN eines ist, das Sie beobachten, +10, wenn es auf einen anderen Switch gewandert ist, −40 bei einem mobilen Gerät (Laptop, Telefon, Tablet oder eine zufällige Adresse), −10, wenn der Name des neuen Ports eine Vermutung ist, weil der Switch keine Bridge-Port-Zuordnung geliefert hat. So ist eine SPS, die nach Monaten umzieht, **hoch**, ein Büro-PC **niedrig** und ein an einem anderen Schreibtisch andockender Laptop **Info**. Fünf oder mehr Geräte, die in einer Abfrage gemeinsam zwischen denselben zwei Ports wandern, sind eine Warnung (ein Schreibtisch-Switch oder ein Uplink wurde umgesteckt, nicht fünf Geräte). Eine Warnung je Gerät in 24 Stunden. Ein Umzug allein eröffnet nie einen Vorfall. *Typischer Fehlalarm:* jemand hat einen Schreibtisch umgestellt oder ein Kabel umgepatcht. *Untersuchen:* fragen Sie, wer dort arbeitet; bei einem stationären oder kritischen Gerät prüfen, ob die Maschine, die jetzt am Port hängt, wirklich dieselbe ist (eine vertraute Adresse an einem neuen Port mit einer anderen Maschine dahinter ist das klassische MAC-Klon-Muster – `fingerprint_changed` unten sucht genau danach). DENIS meldet dies nur; am Switch wird nichts geändert. Nicht beurteilt, bis ein Switch für die Lernphase verfolgt wurde, und eine nicht registrierte MAC wird nie beurteilt.

### `new_on_port`: ein neues Gerät an einem Port oder VLAN, das Sie beobachten *(braucht per SNMP ausgelesene Switches)*
Löst nur an Ports und VLANs aus, die Sie zum Beobachten gewählt haben (das Kästchen *Watch* auf der Karte eines Ports unter
*Netzwerk* → *Ausstattung*; wenn nichts beobachtet wird, löst diese Regel nie aus). Eine MAC, die in den letzten 30 Tagen nicht
an diesem Port war, erscheint dort: Basis 55, +20, wenn die Adresse nicht im Register steht (ein Minimaleintrag wird für sie
angelegt, die einzige Stelle, an der eine Switch-Regel das tut, damit die Warnung ein Gerät hat, um das es geht), +10, wenn der
Gerätetyp unbekannt ist, −20, wenn sie dort schon vor mehr als 30 Tagen gesehen wurde, +5, wenn sie innerhalb der letzten
Stunde von einem anderen Port hierher gewandert ist. Ihr Schweregrad ist der *Beobachtungs*-Schweregrad: Einen Port zu
beobachten ist eine ausdrückliche Anforderung, daher wird er nie unter Ihr Minimum herabgestuft. Sie ist von der
Switch-Lernphase ausgenommen, sodass ein Port, der beobachtet wird, bevor es Verlauf gibt, jede erste MAC einmal meldet. Mehr
als 10 neue MACs an einem beobachteten Port in einer Abfrage (ein Hub, ein Access Point oder eine Schleife) sind eine Warnung.
Sie gehört zum Schritt *arrival* des Vorfalls `hostile_newcomer`, neben `new_device`.
*Untersuchen:* wer oder was das ist. Wird es nicht erwartet, behandeln Sie es wie ein neues Gerät an einem sensiblen Teil des
Netzes.

### `vlan_change`: ein Gerät hat das VLAN gewechselt *(braucht per SNMP ausgelesene Switches)*
Ein registriertes Gerät, dessen VLAN seit mindestens 7 Tagen stabil war, taucht in einem anderen VLAN auf (durch zwei Abfragen
bestätigt). Basis 40, +20, wenn das neue VLAN beobachtet wird, +15 bei einem stationären oder kritischen Gerät, −15, wenn sich
das Access-VLAN des Ports selbst in derselben Abfrage geändert hat (der Port wurde neu konfiguriert), −10, wenn die
VLAN-Nummer aus der Nummerierung der Weiterleitungstabelle des Switches stammt statt aus einer bestätigten Zuordnung, −25 bei
einem mobilen Gerät. Eine Warnung je Gerät in 24 Stunden; kein Vorfallmuster. Die Änderung der eigenen Konfiguration eines
Ports wird protokolliert und auf der Karte des Ports angezeigt, löst aber für sich keine Warnung aus.
*Typischer Fehlalarm:* Sie haben einen Port absichtlich neu konfiguriert. *Untersuchen:* die Switch-Konfiguration; ein Gerät,
das ohne jede Planung in ein stärker (oder weniger) vertrauenswürdiges VLAN verschoben wurde, ist eine Fehlkonfiguration oder
ein Eindringen.

### `fingerprint_changed`: ein Gerät sieht jetzt wie ein anderer Rechner aus *(nichts Zusätzliches nötig)*
DENIS merkt sich je Gerät, was es passiv über das Betriebssystem auf drei getrennten Grundlagen lernt: die Anfangs-TTL seiner
ICMP-Antworten, die Anfangs-TTL seiner TCP-SYNs und seine DHCP-Herstellerklasse (Windows, Android, Linux, Apple oder das erste
Wort von allem anderen). Die Grundlagen werden nie miteinander verglichen: ICMP 255 und TCP 64 an einem Gerät zählen nie als
Änderung. Wenn eine Grundlage bei einem Gerät, das seit mindestens 7 Tagen im Register ist, eine andere Familie zeigt und die
Familie, die sie ersetzt, mindestens 7 Tage stabil war, ist das ein Flip: Basis 55, +15, wenn im selben Schwung eine zweite
Grundlage gekippt ist, +20, wenn die Adresse innerhalb der letzten Stunde auch den Switch-Port gewechselt hat (das
MAC-Klon-Muster), −20 bei virtuellen Maschinen, Hypervisoren und Einplatinenrechnern, die oft neu aufgesetzt werden. Ein
jüngeres Gedächtnis wird einfach still ersetzt. Wenn die Warnung nicht gespeichert werden kann, wird das frühere Gedächtnis
wiederhergestellt, sodass die nächste Beobachtung sie erneut auslöst.
Eine Warnung je Gerät in 24 Stunden, und sie gehört zum Schritt *arrival* des Vorfalls `hostile_newcomer`: Eine geklonte
Identität, die dann sondiert, ist dieselbe Geschichte wie ein Fremder, der sondiert. JA3 und die DHCP-Parameterliste werden
absichtlich nicht verwendet (zu unbeständig).
*Typischer Fehlalarm:* eine neu installierte Maschine, ein Dual-Boot, ein Gerät hinter einem anderen NAT oder VPN.
*Untersuchen:* was sich an diesem Gerät geändert hat und ob es auch den Port gewechselt hat.

### `inbound_from_public`: eine öffentliche Adresse hat sich nach innen verbunden *(braucht `--flows`)*
Eine öffentliche (nicht private, nicht reservierte) Adresse öffnet eine TCP-Verbindung zu einem lokalen Gerät, zum Beispiel
über eine Portweiterleitung oder eine UPnP-Zuordnung zu einem Solarwechselrichter, einer Kamera oder einem NAS, und das Gerät
nimmt sie an. Die Erfassung folgt dem TCP-Handshake (SYN der Quelle, SYN+ACK des Geräts, ACK der Quelle), sodass die Richtung
**bestätigt** ist, nie aus Portnummern erraten, und ein einzelnes SYN, eine vom Router mit einem Reset abgelehnte Verbindung,
UDP und ICMP nie zählen. Die eigenen Anrufe des Geräts zu seiner Herstellercloud sind nicht eingehend und warnen nie.
IPv6-Quellen zählen, wenn `--ipv6` eingeschaltet ist.

*Was normal ist:* Während seiner Lernphase lernt ein Gerät die Ports, auf denen es Verbindungen aus dem Internet annimmt.
Danach warnt eine abgeschlossene Verbindung auf einem Port, den es dem Internet nie bedient hat; eine auf einem gelernten Port
nicht. Die Regel hat ihre eigene Lernuhr je Standort, die beim ersten Lauf startet, sodass ein Update nicht jede vorhandene
Portweiterleitung in eine Warnung verwandelt (die ersten 24 Stunden lernen nur).

*Bewertung:* 50 für ein Gerät, das nie das Internet bedient hat (35, wenn es andere Ports bedient), +20 für einen
Fernadministrations-, Datenbank- oder Dateifreigabeport, +25 für einen Industrieport, +10 / +20 für ein Quellnetz, das in zehn
Minuten 5 / 20 Geräte erreicht hat. Verwenden Sie `--rule-weight inbound_from_public=<weight>` oder das Gewicht und die
Mindestbewertung auf der Seite Regeln.

*Die Warnung sagt, wer:* Quelladresse, das zwischengespeicherte GeoIP-Land, Netz (ASN) und Reverse-DNS-Name, wenn die
vorhandene Adressanreicherung sie bereits hat (sonst „unbekannt“; für die Warnung wird nichts nachgeschlagen), ob die Adresse
auf Ihrer Bedrohungsliste steht, das Zielgerät, Protokoll und Port (mit dem Dienstnamen bei bekannten Ports), erstmals und
zuletzt gesehen, Verbindungsversuche und abgeschlossene Handshakes, Bytes ein- und ausgehend und die anderen Geräte, die
dasselbe Quellnetz erreicht hat (ein Scan-Indikator). Die Zusammenfassung, die auch der Benachrichtigungstext ist, nennt Quelle
und Port. Im Warnungsdialog haben dieselben Fakten ihren eigenen Abschnitt **Verbindung aus dem Internet** (ein Block je
Quelle: Adresse, Name, Land, Netz, Bedrohungsliste, Dienst und Port, Versuche, abgeschlossene Handshakes, erstmals und zuletzt
gesehen, Bytes in jede Richtung, die erreichten Geräte, plus die Handshake-Belege), nicht nur die Rohdetails.

*Wer geöffnet hat:* Die **Untersuchen**-Pfeile des Warnungsdialogs und die **Letzten Verbindungen** im Gerätefenster (Abschnitt
Verkehr; vor 4.8.0 *Letzte Ziele*, das jetzt auch sagt, [was jede Verbindung war](connection-protocols.md)) tragen eine
Beschriftung **Geöffnet von**: *dieses Gerät*, *die Gegenseite* oder *unbekannt*, jeweils *bestätigt* (ein gesehener
TCP-Handshake oder eine dekodierte Anfrage) oder *vermutet* (aus den Portnummern), mit einem Tooltip. Eine Adresse, die einen
Handshake in das Gerät abgeschlossen hat, ist für den Port, zu dem sie sich verbunden hat, *die Gegenseite (bestätigt)*; jeder
andere Internet-Flow sagt *unbekannt*, weil die Verkehrserfassung die Bytes in jede Richtung behält, aber nicht, wer die
Verbindung gestartet hat, und sein Pfeil zeigt in beide Richtungen statt nach außen.

*Rauschkontrolle:* Treffer aus einem Quellnetz (IPv4 /24, IPv6 /48) sind über alle Geräte eine Warnung je Stunde (ein Scanner,
der 50 Geräte trifft, gibt eine Warnung, die sie auflistet; weitere Treffer werden in den stillen Zählern als
`grouped_source` gezählt) und eine Warnung je Gerät alle 6 Stunden. Eine Quelle, mit der das Gerät schon spricht, oder eine,
die Sie im Warnungsdialog mit **Diesen Anbieter für dieses Gerät erlauben** markiert haben, wird still gespeichert
(`known_owner`), es sei denn, der Port ist ein riskanter oder industrieller. Der Notschalter für den stillen Strom,
Regelausnahmen und die Mindestbewertung je Regel gelten wie bei jeder Regel.

*Als erwartet markieren:* eine Quelle mit **Quelle <Besitzer> wird für <device> erwartet** im eigenen Abschnitt der Warnung
(Administratoren; das ist dieselbe Aktion wie **Diesen Anbieter für dieses Gerät erlauben** mit dem eigenen Besitzerschlüssel
der Quelle, `POST /api/owners/allow`, sodass sie auf die Standorte beschränkt ist, die Sie ändern dürfen, auditiert wird und
spätere Kontakte dieses Besitzers still hält, statt sie stummzuschalten), das Quellnetz mit **Diesen Anbieter erlauben** (für
dieses Gerät oder für alle Geräte eines Ruheprofils); einen Port mit **tcp/<port> auf <device> ist erwartet** im eigenen
Abschnitt der Warnung (Administratoren; es hält den Port als einen fest, den das Gerät normalerweise dem Internet bedient,
`POST /api/assets/{id}/public-inbound/allow`, und wird ins Audit-Log geschrieben). **Mehr → Diese Regel für dieses Gerät
stummschalten…** im Warnungsdialog (vor 4.6.0 *Nie wieder dafür alarmieren* genannt) fügt weiterhin eine Ausnahme für das Gerät
hinzu; sie endet nach der Zeit, die Sie dort wählen (90 Tage, sofern Sie das nicht ändern, oder kein Ablauf). Um ein Gerät
streng zu beurteilen, ganz ohne Lernen (jede abgeschlossene eingehende Verbindung warnt, was immer es während des Lernens getan
hat), schalten Sie **Bei jeder Verbindung aus dem Internet melden** in der Übersicht des Gerätefensters ein (es fügt das Tag
`alert-on-inbound` hinzu; Editoren).

*Zustand:* Wenn eine Häufung von Scans die Fenstergrenzen der Erfassung füllt (`flow::MAX_INBOUND_KEYS` Quellen je Fenster,
`flow::MAX_INBOUND_TRACK` gleichzeitig verfolgte Handshakes), werden die übersprungenen Pakete auf der Zustandsseite gezählt
(**Überwachung von Internetverbindungen** und eine beratende Warnung für eine Stunde, nachdem eine Grenze erreicht wurde). Dies
zählt die eigene Erfassung dieser Konsole und, seit 4.1.0, die Auslassungen, die ein entfernter Agent in seinen eigenen
Berichten meldet (`inbound_dropped`, weggelassen, wenn 0, sodass ein älterer Master oder Agent nicht betroffen ist): Eine
zweite Karte, **Überwachung von Internetverbindungen, entfernte Standorte**, nennt die am stärksten betroffenen Standorte.
**UDP liegt außerhalb des Umfangs:** Die Regel folgt nur TCP-Handshakes, daher gibt es keine UDP-Quelle, die man als erwartet
markieren könnte.

*Es kommt darauf an, wo die Erfassung sitzt:* Die Regel braucht die LAN-Seite des Routers (einen Spiegelport am LAN-Switch oder
einen Collector im LAN), wo die öffentliche Quelladresse noch sichtbar ist. Auf der WAN-Seite ist das Gerät überhaupt nicht
sichtbar. Hinter doppeltem NAT oder einem Reverse Proxy ist die Quelle die Adresse des Proxys.
*Typischer Fehlalarm:* die Cloud des Herstellers, die sich durch eine absichtlich geöffnete Portweiterleitung hineinverbindet:
Markieren Sie ihr Netz als erwartet. *Untersuchen:* die Portweiterleitung oder UPnP-Regel auf dem Router und die Passwörter des
Geräts.

*Ein zweiter Port (4.10.1):* Ein Gerät wird für denselben Port höchstens einmal in sechs Stunden gemeldet. Ein Port, den noch keine Warnung
genannt hat, wird auch innerhalb dieser Zeit einmal gemeldet, außer wenn dasselbe Quellnetz in der letzten Stunde gemeldet wurde.

Solange die Lernuhr der Regel nicht gelesen werden kann, lernt und urteilt die Regel nicht.

### `inbound_bruteforce`: Passwortraten aus dem Internet *(braucht `--flows` auf der Verbindung zum Internet)*
Ein Quellnetz (ein IPv4 /24 oder ein IPv6 /48) schließt **30 oder mehr TCP-Handshakes innerhalb von zehn Minuten** zu einem
Anmelde- oder Fernadministrationsport eines Geräts ab: FTP 21, SSH 22, Telnet 23, SMB 445, OpenVPN über TCP 1194, MS SQL
1433, PPTP 1723, MySQL 3306, RDP 3389, Synology DSM 5000/5001, PostgreSQL 5432, VNC 5900-5903, MikroTik Winbox 8291 und
RouterOS-API 8728/8729. Das ist Passwortraten an einer Portweiterleitung, der klassische Weg in ein kleines Netz.

*Belege:* dieselben Datensätze eingehender Handshakes wie bei `inbound_from_public`: Nur abgeschlossene Handshakes zählen (ein
einzelnes SYN, ein Reset, UDP nie). Webports (80, 443, 8080) werden nicht beurteilt: Ein Browser öffnet viele kurze
Verbindungen.
*Lernen:* Solange der Standort lernt (seine Lernphase und eine Lernphase, nachdem diese Regel zum ersten Mal die eingehenden
Handshakes des Standorts gesehen hat), werden ein Port und ein Quellnetz, die den Schwellenwert erreichen, am Gerät gelernt (je
einmal je Gerät): ein Backup- oder Überwachungsauftrag, der sich den ganzen Tag neu verbindet. Danach werden nur ungelernte
Paare beurteilt.
*Ausgenommen:* eine Quelle, deren Anbieter Sie für das Profil des Geräts erlaubt haben (**Diesen Anbieter für dieses Gerät
erlauben**); Ausnahmen und „Das ist normal“ gelten wie bei jeder Regel.
*Bewertung:* 70 (hoch). *Wartezeit:* eine Warnung je Quellnetz und Stunde an einem Standort, die die anderen Geräte und Ports
nennt, die es im selben Fenster getroffen hat. Nicht auf der Liste der nie stillen Regeln; kann bei Überlast pausiert werden.
Verwenden Sie `--rule-weight inbound_bruteforce=<weight>`.
*Typischer Fehlalarm:* eine Außenstelle oder ein Skript, das sich für jede Anfrage neu verbindet: Erlauben Sie seinen Anbieter
oder fügen Sie eine Ausnahme hinzu. *Untersuchen:* das Anmeldeprotokoll des Geräts auf einen Erfolg nach den Fehlschlägen;
schließen Sie die Portweiterleitung, wenn niemand sie braucht, oder beschränken Sie sie auf bekannte Adressen und schalten Sie
die Sperre nach Fehlversuchen ein.

### `inbound_then_fetch`: ein exponiertes Gerät holt etwas von einer neuen Stelle *(braucht `--flows` auf der Verbindung zum Internet)*
Ein Gerät **hat eine Verbindung aus dem Internet angenommen** (eine `inbound_from_public`- oder `inbound_bruteforce`-Warnung,
die ausgelöst, nicht stillgehalten wurde) und **innerhalb von 60 Minuten einen Anbieter kontaktiert, den es nie genutzt hat**
(`new_destination`, `new_destination_v6`, sofern es nicht nur eine neue Adresse eines ihm bekannten Anbieters war), **eine
Adresse auf einer Bedrohungsliste** (`threat_list_match`, `anonymizer_contact`) **oder einen gelisteten Namen**
(`dns_threat_domain`). So wird ein exponierter Dienst ausgenutzt: Der Angreifer kommt hinein, dann lädt das Gerät die Nutzlast
herunter.

Sie korreliert zwei seltene Warnungen: Sie liest die Warnungen, die die anderen Regeln erstellt haben, nie den Verkehr selbst.
Ein Abruf, der einen Moment vor der eingehenden Warnung desselben Fensters beurteilt wurde (DNS und Flows werden vor den
eingehenden Handshakes beurteilt), zählt ebenfalls.
*Lernen:* keines eigenes: Beide Warnungen, die sie braucht, folgen bereits dem Lernen ihrer Regeln. *Bewertung:* 80 (hoch);
sie kann allein einen Vorfall eröffnen. *Wartezeit:* eine Warnung je Gerät in sechs Stunden. Bei Überlast **nie still und nie
pausiert** (ein Zeichen für Kompromittierung, und günstig); die Regeln, aus denen sie gebildet wird, werden ebenfalls nie
pausiert. Verwenden Sie `--rule-weight inbound_then_fetch=<weight>`.
*Typischer Fehlalarm:* Ein entfernter Benutzer verbindet sich, und in derselben Stunde läuft ein Update. *Untersuchen:* die
eingehende Verbindung und das neue Ziel in der Warnung; ist keines davon erklärt, isolieren Sie das Gerät und schließen Sie die
Portweiterleitung.

### `dhcp_starvation`: Erschöpfung des DHCP-Pools
Ein echter Absender flutet DHCP-DISCOVER/REQUEST-Nachrichten, die innerhalb von fünf Minuten mindestens 20 verschiedene, mit
ziemlicher Sicherheit erfundene Client-Hardwareadressen beanspruchen – die Angriffsklasse von Yersinia/dhcpstarv und die
Lehrbuch-Erstphase von „den echten Server aushungern, dann als nicht autorisierter antworten“ (passt natürlich zu
`rogue_dhcp`). Jeder Standort wird für sich gezählt (4.11.0). Unterliegt weder dem Lernen noch der Gateway-Ausnahme.
Bewertung 85, +1 je Identität über dem Schwellenwert. Die
beanspruchten (falschen) Adressen werden nie zu Assets – nur der echte Absender wird nachgeschlagen und beurteilt. Auch eine
Häufung, die in Sekunden vorbei ist, wird gesehen: Die Erfassung gibt jede verschiedene beanspruchte Adresse eines Absenders
weiter (bis zu 32 je Absender alle 5 Sekunden).
*Typischer Fehlalarm:* Ein MAC-NAT-WLAN-Extender, der DHCP für seine eigene Handvoll Clients weiterleitet, erreicht die
Schwelle von 20 Identitäten in fünf Minuten nie.

### `new_device_burst`: viele Geräte auf einmal
Fünf oder mehr neue Geräte innerhalb von zehn Minuten (nach der Lernphase). Bewertung 50, +4 je zusätzlichem Gerät, bis 80.
Eine Warnung je halbe Stunde; jedes Gerät bekommt weiterhin seinen eigenen `new_device`-Eintrag. Passt zu einem Scan, einer
ARP-Flut oder einem überbrückten Netz, aber auch zu einer Besprechung oder einer Lieferung neuer Geräte.

### `threat_list_match`: Kontakt mit einer bekannt schädlichen Adresse *(braucht `--flows` und eine Bedrohungsliste)*
```bash
denis run --flows --threat-list /var/lib/denis/bad-ips.txt
```
Prüft jede äußere Adresse, die ein Gerät kontaktiert, gegen eine Liste bekannt schädlicher IPv4- und IPv6-Adressen und -Netze
(IPv6-Ziele werden geprüft, wenn IPv6-Flows eingeschaltet sind, `--ipv6`). Zwei Quellen, vereinigt – ein Treffer in einer der
beiden zählt:

* **Ihre eigene Datei**, mit `--threat-list` angegeben: ein Eintrag je Zeile (`203.0.113.9`, `198.51.100.0/24`,
  `2001:db8::9`, `2001:db8:bad::/48`; `#`-Kommentare erlaubt) – das Format der kostenlosen Listen von abuse.ch (Feodo
  Tracker), Spamhaus DROP und ähnlichen. DENIS lädt diese nie selbst herunter: Aktualisieren Sie die Datei selbst (zum Beispiel
  mit cron, indem Sie in einen temporären Namen schreiben und umbenennen, damit DENIS nie eine halb geschriebene Datei liest);
  DENIS bemerkt die Änderung, lädt sie neu und behält die alte Liste, wenn die neue Datei defekt ist.
* **Automatisch abgerufene Quellen**, unter *Einstellungen* → **Daten** → **Quellen für Bedrohungslisten**, jede standardmäßig
  aus und unabhängig einschaltbar, jede mit eigenem Aktualisierungsplan (Täglich / Wöchentlich / Monatlich):
  * **abuse.ch Feodo Tracker** – Adressen von Botnetz-Command-and-Control-Servern.
  * **abuse.ch ThreatFox** – Adressen von Malware-Command-and-Control-Servern (`ip:port`-Indikatoren der letzten 48 Stunden;
    der Port wird verworfen). Seit 4.3 kommen die **Domain-Indikatoren** der letzten 48 Stunden mit (seit 4.4 in derselben
    Antwort der ThreatFox-API, `threatfox-api.abuse.ch/api/v1/`, `get_iocs`, unter demselben Schalter) und werden von
    [`dns_threat_domain`](#dns_threat_domain-eine-bekannt-schädliche-domain-wurde-nachgeschlagen-braucht-passives-dns) gegen die
    Namen abgeglichen, die Geräte nachschlagen, jeder Name mit seinen Subdomains. **ThreatFox braucht einen kostenlosen
    abuse.ch-Auth-Key** (vom Authentication-Portal von abuse.ch, <https://auth.abuse.ch/>; abuse.ch dokumentiert die API unter
    <https://threatfox.abuse.ch/api/>). abuse.ch hat seine alten CSV-Exportadressen 2026 abgeschaltet (sie antworten „410
    gone“); ein DENIS vor 4.4 zeigt das als fehlgeschlagene Aktualisierung an, und die Lösung ist, DENIS zu aktualisieren. Seit
    4.3.0 gibt ein Administrator ihn direkt dort ein, unter der ThreatFox-Zeile: **Key speichern**, **Key ersetzen** und
    **Key löschen**. Er wird wie jedes andere Geheimnis verschlüsselt gespeichert, nie wieder angezeigt (die Konsole und die API
    sagen nur, ob ein Key gesetzt ist), ist weder mit einem API-Token noch über den MSP-Kanal setzbar, und sein Audit-Eintrag
    (`threat.abusech_key`) sagt nur, dass er gesetzt, ersetzt oder gelöscht wurde. Die Umgebungsvariable
    `DENIS_ABUSECH_AUTH_KEY` des DENIS-Dienstes funktioniert weiterhin als Rückfall, wenn in der Konsole kein Key gespeichert
    ist (nur bei der eigenen Konsole der Installation: Auf einem Server mit Mandanten gibt jeder Mandant seinen eigenen Key ein).
    Der Key wird nur an `threatfox-api.abuse.ch` und `urlhaus-api.abuse.ch` (genau diese zwei Namen) über HTTPS gesendet, als
    Header `Auth-Key`, nie entlang einer Weiterleitung und nie protokolliert, auditiert oder angezeigt.
    Ohne Key, oder wenn der Server ihn ablehnt, wird nichts abgerufen, die früheren Listen bleiben, die Zustandsseite sagt,
    welcher der beiden Fälle vorliegt (und wann die behaltene Liste alt wird), eine vor mehr als 7 Tagen abgerufene
    ThreatFox-Liste wird bis zur nächsten erfolgreichen Aktualisierung gar nicht mehr abgeglichen (die Zustandsseite sagt das),
    und `dns_threat_domain` beurteilt weiter mit den anderen Listen (URLhaus-Hosts, Ihre eigene Liste). Eine abgelehnte oder
    geänderte Adresse erscheint als fehlgeschlagene Aktualisierung, nie als leere Liste. *Experimentell:* Die Anfrage und
    Antwort von 4.4 folgen der veröffentlichten API-Beschreibung von abuse.ch; sie konnte vor dem Release nicht mit einem echten
    Key ausprobiert werden.
  * **abuse.ch URLhaus** – Adressen, die derzeit Malware-Downloads ausliefern (URLs, deren Host eine IP-Adresse ist); seit 4.3
    speisen die Hostnamen der anderen URLs `dns_threat_domain` (nur genau dieser Host). Seit 4.4 kommt sie aus der URLhaus-API
    (`urlhaus-api.abuse.ch/v1/urls/recent/`: die neuesten 1000 URLs der letzten 3 Tage, nur die, die abuse.ch als `online`
    markiert) und **braucht denselben kostenlosen abuse.ch-Auth-Key** wie ThreatFox (ein Key für beide); die alten
    Klartext-Download-Listen sind weg („410 gone“). Die Liste ist daher kürzer als die alte Liste „all online URLs“. Ohne Key,
    oder wenn er abgelehnt wird, gelten dieselben Warnungen auf der Zustandsseite und dieselbe 7-Tage-Regel wie bei ThreatFox.
  * **Spamhaus DROP** – gekaperte Netze und Spammer-Netze.
  * **Spamhaus ASN-DROP** – ganze autonome Systeme, die von oder für Kriminelle betrieben werden. Die Liste nennt AS-Nummern,
    keine Adressen, daher macht DENIS daraus mit der GeoIP-ASN-Datenbank, die schon für die IP-Anreicherung genutzt wird
    (*Einstellungen* → **IP-Anreicherung**), Netze, offline – nichts wird online nachgeschlagen. Ohne installierte
    ASN-Datenbank kann diese Quelle nicht abgerufen werden (die Aktualisierung sagt das); die Netze sind so aktuell wie der
    ältere der beiden Downloads.
  * **Die Liste der Exit-Knoten des Tor Project** – aktuelle Tor-Exit-Relays. Keine Malware: Ein Treffer bedeutet, dass ein
    Gerät mit einem Tor-Exit gesprochen hat, was die meisten Netze als Frage der Richtlinie behandeln. **Seit 4.3 ist ein
    Treffer nur auf dieser Liste
    [`anonymizer_contact`](#anonymizer_contact-ein-tor-exit-relay-wurde-kontaktiert-braucht---flows-und-die-tor-exit-liste)
    (50, mittel), kein `threat_list_match` mehr** (85, hoch, nie still); eine Adresse, die auch auf einer anderen Liste steht,
    bleibt ein `threat_list_match`.

  Ein Domain-Indikator wird beim Abruf geprüft: Er muss ein gültiger DNS-Name aus mindestens zwei Labels sein, keine Adresse,
  kein öffentliches Suffix (`co.uk`, `duckdns.org`, `github.io`, …: Sie würden jeden Namen darunter treffen) und keine geteilte
  Plattform, auf der jeder eine Datei ablegen kann (`raw.githubusercontent.com`, `docs.google.com`,
  `cdn.discordapp.com`, …: URLhaus listet sie, weil dort einmal eine einzige Malware-Datei lag). Höchstens 50.000
  Domain-Indikatoren werden je Quelle behalten; die gespeicherte Liste sagt, wie viele abgelehnt wurden oder über der
  Obergrenze lagen.

  Jeder Treffer nennt die Liste, die ihn markiert hat, die spezifischste zuerst (Ihre eigene Datei, dann die abuse.ch-Listen,
  dann Spamhaus, dann Tor). **Jetzt aktualisieren** ruft eine sofort ab; der Anbieter, die Zahl der Einträge und der Zeitpunkt
  des letzten Abrufs werden live angezeigt. Eine Antwort, die sich nicht als echte Liste lesen lässt (ein Captive Portal, ein
  abgebrochener Download), wird abgelehnt, und der frühere Abruf, falls vorhanden, bleibt in Kraft – genau wie bei einer
  defekten lokalen Datei.

Das Einschalten einer abgerufenen Quelle kann nur Abdeckung hinzufügen: Sie wird mit Ihrer eigenen Datei vereinigt, nie als
Ersatz dafür, und eine Quelle, die Sie wieder ausschalten, wird sofort nicht mehr genutzt, auch wenn ihr letzter Abruf noch
zwischengespeichert ist. Ein Gerät, das eine gelistete Adresse kontaktiert, bewertet mit 85 (+10, wenn es ≥100 kB gesendet hat),
ab dem ersten Tag (keine Lernphase), einmal je Gerät und Adresse in sechs Stunden. Ein Treffer nur auf der Tor-Exit-Liste ist
seit 4.3 `anonymizer_contact` (unten); Gewicht, Mindestbewertung und Ausnahmen, die Sie für `threat_list_match` gespeichert
haben, gelten weiterhin für jeden anderen Treffer. Verkehr wird nur gesehen, wenn er die Schnittstelle überquert, auf der DENIS
lauscht (siehe [Konzepte](concepts.md#sichtbarkeit-was-von-wo-aus-gesehen-werden-kann)).

**Wie die Liste passte (4.5.0).** Ein Treffer sagt in seiner Zusammenfassung, seinem ersten Grund und in
`raw_details.match_kind`, welches von drei Dingen die Liste genannt hat:

| Art des Treffers | Wann | Was es bedeutet |
|---|---|---|
| `exact` | die Liste nennt diese Adresse (eine nackte Adresse, `/32` oder `/128`; eine Liste nur aus einzelnen Adressen zählt immer als exakt, auch wo aneinandergrenzende Adressen zusammengeführt wurden) | die heutige Bedeutung: Die Liste sagt, dieser Server sei Malware-, Botnetz- oder Scanner-Infrastruktur |
| `range` | die Adresse liegt in einem Netz, das die Liste als Ganzes nennt (Spamhaus DROP, ein Netz in Ihrer eigenen Datei) | ein Ruf dieses Netzes; die Adresse selbst ist nicht genannt |
| `asn` | Spamhaus ASN-DROP: Die Adresse gehört zu einem autonomen System, das die Liste nennt; die Warnung gibt die AS-Nummer und sein Netz an, wenn die ASN-Datenbank sie kennt | ein Ruf des ganzen Netzbetreibers, **kein Beleg über diese Adresse oder dieses Gerät** |

Die Bewertung (85, +10 ab 100 kB), die Wartezeit von sechs Stunden, der Schweregrad und „nie still“ sind für alle drei gleich.
Was sich ändert, ist die Formulierung: Ein `exact`-Treffer behält die heutige Empfehlung (finden Sie, was die Verbindung
hergestellt hat; wenn nichts sie erklärt, isolieren Sie das Gerät und ändern Sie seine Zugangsdaten); ein `range`- oder
`asn`-Treffer sagt, was zuerst zu prüfen ist (was das Gerät tat, welcher Name beteiligt war, ob Sie das Ziel kennen) und dass Sie
das Gerät nur isolieren oder Zugangsdaten ändern sollten, wenn weitere Belege auf Malware hindeuten. „Wenn ignoriert“ sagt bei
einem Treffer auf ASN-Ebene nicht mehr, das Gerät sei wahrscheinlich kompromittiert. Ein Vorfall, der nur aus Treffern auf
ASN-Ebene besteht, hat **mittlere** statt hoher Konfidenz (seine Bewertung ist unverändert). Der KI-Bewertung wird die Art des
Treffers mitgeteilt und bei einem Range- oder ASN-Treffer, das Gerät nicht allein deshalb als kompromittiert zu bezeichnen. Eine
gemischte Liste (eine einzelne Adresse innerhalb eines Netzes, das sie ebenfalls listet) meldet das Netz: Präzision wird nie
behauptet, wo die zusammengestellte Liste sie nicht zeigen kann.

**Verbindungsbelege (4.5.0).** Die Warnung trägt eine Momentaufnahme des Flow-Fensters, das sie ausgelöst hat
(`raw_details.connection`): das Gerät und seine Adresse, die Gegenadresse, den Dienstport und das Protokoll, gesendete und
empfangene Bytes, die Paketsumme, das Fenster und den Sensor, die Liste, die Art des Treffers und den Eintrag sowie die Namen,
die zur Adresse gehören, jeweils nach Quelle beschriftet: *Observed TLS SNI* und *Observed HTTP Host* (nur, wenn die Erfassung
der Namen für diesen Collector eingeschaltet ist) und *DNS correlated (inferred)* (nur bei eingeschaltetem passiven DNS; mehrere
Kandidaten werden behalten, und die Warnung sagt, dass es mehrdeutig ist; ein Name aus DNS bedeutet nie, dass das Gerät diese
Website besucht hat). Was diese Version nicht aufzeichnet (den Quellport, Pakete je Richtung, erstes und letztes Paket
innerhalb des Fensters, ob ein TCP-Handshake abgeschlossen wurde, die Erfassungsschnittstelle, die DNS-TTL, die CNAME-Kette),
ist als solches aufgeführt, und die Konsole sagt, dass sich aus dem Netz nicht erkennen lässt, welches Programm die Verbindung
hergestellt hat. Die Momentaufnahme lebt so lange wie die Warnung. Siehe
[Bedrohungslisten](threat-lists.md#verbindungsnachweise-450).

*Spamhaus ASN-DROP, klarerer Text (4.8.0).* Wenn die Liste ein ganzes autonomes System nennt, sagt die Warnung das in ihrem
eigenen Text: welches Gerät welche Adresse kontaktiert hat (Protokoll, Port, im Fenster gesendete und empfangene Bytes), dass
diese Adresse nicht selbst gelistet ist, sondern in einem autonomen System (Nummer und, wenn die IP-Anreicherung ihn kennt, der
Name) liegt, das die Liste als Ganzes nennt, und was als Nächstes zu tun ist. Die Belegzeilen ergänzen, wie viele
Erfassungsfenster des Stapels den Kontakt enthalten (ein weiterer Kontakt innerhalb von 6 Stunden löst keine neue Warnung aus),
und den nächsten Schritt; die Verbindungsbelege zeigen den Zeitpunkt. Bewertung, Schweregrad und der Moment, in dem die Warnung
auslöst, sind dieselben wie zuvor.

### `dns_threat_domain`: eine bekannt schädliche Domain wurde nachgeschlagen *(braucht passives DNS)*
Ein Gerät schlägt einen Namen nach, den ein Bedrohungsfeed als Malware-Infrastruktur listet (Domain-Indikatoren von abuse.ch
ThreatFox, die Hosts der Malware-URLs von URLhaus, siehe oben), oder einen Namen auf **Ihrer eigenen Domainliste**. Malware
findet ihren Steuerserver über den Namen, sodass ein Name weiter passt, wenn sich die Adresse dahinter ändert. Der angefragte
Name und das letzte CNAME-Ziel jeder passiven DNS-Antwort werden geprüft, über IPv4 und IPv6.

*Ihre eigene Domainliste:* auf der Seite Regeln, in den Details dieser Regel (Administratoren): ein Name je Zeile, jeder mit
allem darunter abgeglichen (`evil.example` passt auch auf `cdn.evil.example`; ein führendes `*.` wird angenommen und bedeutet
dasselbe). Höchstens 5.000 Namen. Die Liste wird beim Speichern als Ganzes geprüft: Ein Eintrag, der kein gültiger DNS-Name aus
mindestens zwei Labels ist, eine Adresse oder ein öffentliches Suffix wie `co.uk`, wird mit Begründung abgelehnt, und nichts
wird gespeichert. Ihre Liste darf absichtlich eine geteilte Plattform nennen (eine Richtlinie, zum Beispiel eine Paste-Seite).
Sie ist Teil des Regelexports.

*Abgleich:* nur exakte Namen und übergeordnete Domains an Labelgrenzen (`notevil.example` passt nie auf `evil.example`), aus
Mengen, die beim Abrufen eines Feeds oder beim Speichern Ihrer Liste zusammengestellt werden; keine regulären Ausdrücke.

Der Key wird in der Konsole eingegeben, unter *Einstellungen → Daten → Quellen für Bedrohungslisten*; das Feld zeigt keinen Key,
bis Sie einen speichern:

![Das Feld für den abuse.ch-Key ohne Key](../../docs/img/settings-abusech.png)

*Lernen:* keines. Wie `threat_list_match` urteilt sie ab der ersten Abfrage, auch während der Lernphase: Die Listen sind
kuratiert, und ein Gerät, das vor der Installation von DENIS infiziert wurde, darf nicht als normal gelernt werden. Eine von
Hand neu gestartete Lernphase hält sie wie jede Regel unter der Warnschwelle.

*Bewertung:* 80 (hoch); 20 weniger, wenn das Gerät Namen für andere Geräte auflöst (ein lokaler DNS-Server oder Forwarder: Das fragende Gerät steckt dahinter). *Wartezeit:* einmal je Gerät und gelistetem Eintrag in sechs Stunden. **Nie still und nie pausiert**, wie `threat_list_match`: „Das ist normal“ kann sie nicht verbergen. Verwenden Sie `--rule-weight dns_threat_domain=<weight>`. *Vorfall:* Eine Warnung mit hohem Schweregrad eröffnet für sich allein einen Vorfall (seit 4.10.1), wie es ein Name auf einer von Ihnen hinzugefügten Liste tut; die eines lokalen DNS-Servers bewertet niedriger und eröffnet keinen.

*Typischer Fehlalarm:* Ein Feed listet einen Host, den Sie absichtlich nutzen (eine kompromittierte, aber legitime Website):
Melden Sie es dem Herausgeber (der nächste Abruf entfernt ihn), fügen Sie für die Geräte, die ihn nutzen, eine Regelausnahme
hinzu, schalten Sie diesen Feed aus oder senken Sie das Gewicht der Regel. Es gibt keine Positivliste je Domain, und sie kann
nicht als normal markiert werden. *Untersuchen:* das in der Warnung genannte Gerät und was darauf läuft; die Warnung listet jeden
gelisteten Namen, die Liste, ob er über einen CNAME kam, und die Adressen, die geantwortet haben.

### `threat_list_domain`: ein Name Ihrer Bedrohungsliste wurde nachgeschlagen oder kontaktiert *(braucht passives DNS oder die Erfassung von Servernamen und eine Liste mit Namen)*
Ein Gerät schlägt einen Namen nach oder verbindet sich per Name mit einem, den eine Ihrer [Bedrohungslisten](threat-lists.md)
enthält. **Neu in 4.5, aus, bis Sie sie einschalten.** Der angefragte Name und das letzte CNAME-Ziel jeder passiven
DNS-Antwort werden geprüft, über IPv4 und IPv6; derselbe Abgleich beurteilt den TLS-Servernamen (SNI) einer Verbindung und den
Host einer unverschlüsselten HTTP-Anfrage, wenn ein Administrator *Servernamen und Webadressen* am Collector eingeschaltet hat
(`--capture-names` an einem Agenten; nur IPv4, nichts wird gespeichert, siehe
[Bedrohungslisten](threat-lists.md#servernamen-und-webadressen-lesen-opt-in)), und die Warnung sagt, welches der drei sie
gesehen hat (*a DNS lookup*, *the TLS server name*, *the host and path of a plain HTTP request*). Encrypted Client Hello, QUIC,
DoH und DoT verbergen Namen.

*Abgleich:* an Labelgrenzen (`notevil.example` passt nie auf `evil.example`), gegen den Index Ihrer aktivierten Listen. Ein als
`evil.example` geschriebener Eintrag passt nur auf diesen Namen, es sei denn, seine Liste hakt „eine bloße Domain deckt auch
darunter“ an; `*.evil.example` und `.evil.example` passen auf den Namen und alles darunter. Groß- und Kleinschreibung spielt
keine Rolle, internationale Namen werden in Punycode verglichen, ein einzelnes Label und ein öffentliches Suffix werden nie
gelistet. **Ein CNAME auf einen gelisteten Namen zählt**: Die Abfrage eines unschuldigen Namens, die über `edge.bad.example`
beantwortet wird, warnt, und die Warnung sagt, dass er über einen CNAME kam, und nennt das Ziel. Der spezifischste Eintrag
gewinnt; beim selben Namen die zuerst angelegte Liste.

*Die Warnung* nennt die Liste („auf Ihrer Liste Acme ISAC“), den passenden Eintrag (und ob er auf den Namen selbst oder auf eine
übergeordnete Domain „und darunter“ passte), das Gerät, den angefragten Namen, was geantwortet hat (die Adressen), den Resolver
und die Zeit. `raw_details` hat dieselbe Form wie bei `dns_threat_domain` (`summary`, `reasons`, `mac`, `client_ip`, `listed`,
`listed_all`, `source`, `names[]`) plus `list` (`id`, `name`, `action`), `seen_as` und `response`.

*Der Hinweis* (eine Schätzung): Ein Flow trägt nur Adressen, daher löst ein Flow nie allein einen Namenstreffer aus. DENIS behält
je Gerät die Adressen, mit denen ihm geantwortet wurde, für kurze Zeit (zehn Minuten: Passives DNS zeichnet die eigene
Time-to-live der Antwort nicht auf, daher werden fünf Minuten plus fünf Kulanz angenommen; höchstens 128 Adressen je Gerät und
50.000 insgesamt). Wenn ein gelisteter Name passt, ergänzt die Warnung, **als *Schätzung* beschriftet**, für wie viele *andere*
Namen dasselbe Gerät dieselbe Adresse erhalten hat: Eine geteilte Adresse (ein Content-Netzwerk) ist ein schwaches Zeichen, und
eine Sperre nach Adresse könnte auch diese Namen treffen. Der Hinweis löst nie eine Warnung aus und bereitet nie allein eine
Sperre vor. Bei ausgeschaltetem passiven DNS gibt es keinen Hinweis, und ein Flow allein ist nie ein Namenstreffer. Eine
Verbindung zur beantworteten Adresse wird vermerkt und in der Warnung von `threat_list_address` für diese Adresse als „und hat
sich dann verbunden“ gemeldet, sowie in einer Namenswarnung, wenn ein früheres Fenster sie bereits gezeigt hat; eine
gespeicherte Warnung wird nachträglich nicht geändert.

*Lernen:* keines, ab der ersten Abfrage, auch während der Lernphase. *Bewertung:* die Bewertung der Liste (Standard 80, hoch);
20 weniger bei einer Abfrage über ein Gerät, das Namen für andere auflöst. *Wartezeit:* einmal je Gerät und gelistetem Eintrag
in sechs Stunden. **Nie still und nie pausiert.** Verwenden Sie `--rule-weight threat_list_domain=<weight>`.

*Die Aktion der Liste* (`alert`, `prepare_block`, `auto_block`, eine Einstellung der Liste) wird mit der Liste gespeichert. Diese
Regel erstellt die Warnung; bei den anderen beiden reiht sie außerdem eine vorbereitete Sperre ein (auf 50 begrenzt, eine je
Liste und Eintrag), die zu einem Vorschlag unter *Wartet auf Ihre Freigabe* wird (eine Namenssperre auf Geräten, die nach Namen
sperren können, sonst die Adressen, auf die er auflöst, beschriftet mit „nur Adressen, können sich ändern“; siehe
Bedrohungslisten, „Was eine Sperre aus einer Liste tut“). Die Warnung sagt in `response`, ob es einen Weg gibt (`offered`).
Automatisches Sperren ist experimentell und standardmäßig aus.

*Typischer Fehlalarm:* ein Eintrag, der für Sie falsch ist, oder ein Name, den Sie absichtlich nutzen (ein geteilter Dienst).
Entfernen Sie ihn aus der Liste, informieren Sie den Herausgeber, fügen Sie für die betroffenen Geräte eine Regelausnahme hinzu
oder senken Sie das Gewicht. *Untersuchen:* das Gerät und was darauf läuft; die Warnung listet jeden gelisteten Namen, die Liste,
ob er über einen CNAME kam, und die Adressen, die geantwortet haben. Listen gelten je Installation (auf einem Server mit
Mandanten je Kunde): Ein Name auf der Liste eines Kunden wird nie für einen anderen beurteilt.

### `threat_list_url`: eine Webadresse Ihrer Bedrohungsliste wurde über unverschlüsseltes HTTP angefordert
Ein Gerät fordert über unverschlüsseltes HTTP eine Webadresse an, die eine Ihrer Listen enthält: den Host und ein Pfadpräfix
(`http://bad.example/malware` passt auch auf `/malware/x.exe`, nicht auf `/malwarex`), oder einen Pfad mit Query, der nur auf
genau diese Query passt. **Neu in 4.5, aus, bis Sie sie einschalten.** Die Anfrage wird so normalisiert wie die Einträge (Host
in Kleinbuchstaben, Standardport, Fragment und Benutzername weggelassen, Pfad normalisiert), und das längste gelistete Präfix
gewinnt.

**HTTPS-Pfade sind unsichtbar.** Ein Sensor kann den Pfad einer HTTPS-Anfrage nicht sehen, daher kann diese Regel nie auf eine
passen; ein `https`-Eintrag einer Liste passt auf nichts (es sei denn, die Liste hakt „eine HTTPS-Adresse zählt als ihr Host“
an, was ihn zu einem Namenseintrag für `threat_list_domain` macht), und die Liste zeigt, wie viele solche Einträge sie enthält.
Nur die erste Anfrage einer unverschlüsselten HTTP-Verbindung wird gesehen.
Die Warnung behält den gelisteten Eintrag, nie die besuchte Adresse (eine besuchte Adresse kann personenbezogene Daten
enthalten).

Diese Regel braucht die Erfassung unverschlüsselter HTTP-Anfragen: *Einstellungen -> Erfassung -> Netzwerkschnittstelle ->
Erweitert -> Servernamen und Webadressen* (standardmäßig aus; `--capture-names` an einem Agenten). Gelesen werden nur der Host und
der Pfad der ersten Anfrage einer Verbindung auf Port 80, 8000, 8008, 8080, 8081 oder 8888; **die Query-Zeichenkette wird beim
Lesen der Anfrage abgeschnitten** (ein Token in einer URL wird nie behalten), es sei denn, ein Administrator hakt zusätzlich an,
sie für den Abgleich im Speicher zu behalten, und außer `Host` wird kein Header gelesen. Nichts wird gespeichert. Sie teilt den
Abgleich, die Belege und die Wartezeit mit `threat_list_domain`. *Bewertung:* die Bewertung der Liste (Standard 80).
*Wartezeit:* einmal je Gerät und Eintrag in sechs Stunden. **Nie still und nie pausiert.**

### `threat_list_address`: eine Adresse Ihrer Bedrohungsliste wurde kontaktiert *(braucht `--flows` und eine Liste mit Adressen)*
Ein Gerät kontaktiert eine Adresse oder ein Netz, das eine Ihrer Listen enthält (eine Adresse, ein Netz in CIDR-Schreibweise,
IPv4 oder IPv6; eine IPv4-gemappte IPv6-Adresse und eine NAT64-Adresse zählen als die IPv4-Adresse, die sie tragen). **Neu in
4.5, aus, bis Sie sie einschalten.** Sie ist der Zwilling von
[`threat_list_match`](#threat_list_match-kontakt-mit-einer-bekannt-schädlichen-adresse-braucht---flows-und-eine-bedrohungsliste)
für die Listen, die Sie anlegen: `threat_list_match` beurteilt weiterhin die Listen des Produkts und die Datei aus
`--threat-list` und ist unverändert.

Die Warnung nennt die Liste, den **gelisteten Eintrag** (den gespeicherten Bereich: Aneinandergrenzende Bereiche werden beim
Zusammenstellen einer Liste zusammengeführt, sodass ein Netz als das breitere zusammengeführte erscheinen kann), die Adresse,
den Port, das Protokoll und die Bytes; wenn passives DNS die Adresse kürzlich für dieses Gerät nachgeschlagen hat, hat die
Warnung `names` wie andere Flow-Warnungen, und wenn dem Gerät diese Adresse für einen gelisteten Namen geantwortet wurde, fügt
sie den Hinweis hinzu, **als *Schätzung* beschriftet**: „this device asked for *name* (list *L*) and then connected to
*address*; it got that address for *n* other names“. *Bewertung:* die Bewertung der Liste (Standard 80), +10, wenn das Gerät in
einem Fenster 100 kB oder mehr gesendet hat. Kein Lernen. *Wartezeit:* einmal je Gerät und gelistetem Eintrag in sechs Stunden.
**Nie still und nie pausiert.**

### `remote_access_tool`: ein Fernzugriffswerkzeug wird zum ersten Mal genutzt *(braucht passives DNS oder `--flows`)*
Ein Gerät nutzt zum ersten Mal einen Fernzugriffsdienst: AnyDesk, TeamViewer, ConnectWise ScreenConnect, Splashtop, RustDesk,
Atera, LogMeIn, GoTo Assist, BeyondTrust (Bomgar), NinjaOne, Kaseya VSA, Zoho Assist, RemotePC, Supremo, NetSupport Manager,
Ammyy Admin, UltraViewer, Remote Utilities, Action1, MeshCentral (öffentlicher Server), Chrome Remote Desktop, Parsec,
DWService, Pulseway, AeroAdmin und (seit 4.10) VNC. Betrüger überreden Benutzer, diese zu installieren, und
Ransomware-Banden halten sich damit den Weg zurück offen.

*Belege:* die Namen, die es nachschlägt (passives DNS: `anydesk.com` und alles darunter), oder der eigene Protokollport des
Dienstes zu einer öffentlichen Adresse (TeamViewer tcp/udp 5938, AnyDesk tcp/6568, das Relay von ScreenConnect tcp/8041,
RustDesk tcp/21115-21117 und udp/21116, NetSupport tcp/5405, Remote Utilities tcp/5650, VNC tcp/5900), oder (4.10) der Inhalt
der ersten Pakete einer Verbindung zu einer öffentlichen Adresse, **auf beliebigem Port**: VNC (das RFB-Banner des Servers,
RFC 6143: dokumentiert), TeamViewer (nur auf seinem Port 5938), RustDesk und der HTTP-Transport von NetSupport (diese drei:
beste Vermutung, aus öffentlichen Beschreibungen gebaut und noch nicht an echtem Verkehr geprüft). VNC hat keinen Namen im
Katalog: VNC-Server werden über die Adresse erreicht. Dienste, die nur HTTPS verwenden, werden nur am Namen gesehen. Ein Gerät,
das Namen für andere auflöst, wird nicht nach Namen beurteilt (die Abfragen sind die seiner Clients). Der Katalog wird mit DENIS
ausgeliefert und mit jedem Release geprüft; nichts wird dafür abgerufen.

*Worauf die Warnung beruht (4.10.0):* Jede Warnung sagt es, in der Zusammenfassung, im ersten Grund und in jeder Belegzeile sowie im Feld `basis` (mit `tool_basis` je Werkzeug und `recognition`, einem Eintrag je Werkzeug): `name` (das Gerät hat einen Namen des Werkzeugs nachgeschlagen: „recognised by name“), `content` (die ersten Pakete der Verbindung sind das Protokoll des Werkzeugs: „recognised by content“; VNC), `content_best_guess` (die ersten Pakete passen auf eine Signatur, die eine beste Vermutung ist: TeamViewer, RustDesk oder NetSupport, formuliert als „recognised by content, beste Vermutung“ und als Portschätzung bewertet und gelernt, bis eine echte Aufzeichnung die Signatur bestätigt), oder `port` (nur die Portnummer: eine **Portvermutung**). Eine Portschätzung sagt „port guess, content not seen“ und warum der Inhalt nicht gesehen wurde (Erkennung aus oder pausiert, die Verbindung begann, bevor DENIS sie sah, oder es wurde kein Paket mit Inhalt gelesen); wenn die ersten Pakete gelesen wurden und auf kein Protokoll passen, das DENIS kennt, sagt sie stattdessen das („port guess: the content matches no protocol DENIS knows“). Sie sagt nicht mehr, das Gerät habe das Werkzeug „genutzt“, und auch nicht, wer die Verbindung geöffnet hat (der Port kann der eigene des Geräts sein, ein VNC-Server, der aus dem Internet erreicht wird): Ihre Zusammenfassung lautet „*device* had traffic on udp/5938 with the internet, the port TeamViewer uses (port guess, content not seen)“. Wenn DENIS die ersten Pakete dieser Verbindung gelesen hat und sie **ein anderes Protokoll** sind (QUIC, TLS, SSH …), hat der Port nichts gesagt, **es wird keine Warnung ausgelöst** und nichts gelernt. Auf dem VNC-Port 5900 gilt dasselbe, wenn DENIS den Verbindungsbeginn gesehen, die ersten Pakete gelesen und kein RFB-Banner gefunden hat (der VNC-Server spricht immer zuerst). Auf dem Port eines Werkzeugs, dessen Signatur eine beste Vermutung ist (TeamViewer 5938, RustDesk 21115 bis 21117, NetSupport 5405), **wird ebenfalls keine Warnung ausgelöst, wenn die ersten Pakete gelesen wurden und nicht das Werkzeug sind**, auf TCP wie auf UDP: DENIS löst keine TeamViewer-Warnung aus, bis es TeamViewer erkennt (Entscheidung des Eigentümers für 4.10.0). Der Preis, offen gesagt: Die TeamViewer-Signatur ist eine beste Vermutung (aus öffentlichen Beschreibungen gebaut, eine öffentliche Aufzeichnung stimmt überein), sodass ein echter TeamViewer, dessen erste Pakete anders aussehen, **verpasst** wird, bis eine Aufzeichnung im Labor die Signatur bestätigt oder korrigiert; dasselbe gilt für RustDesk und NetSupport. Eine Portschätzung bleibt, wenn kein Inhalt gelesen wurde. „Kein Treffer“ zählt nur, wenn das Programm, das die Pakete gelesen hat, die Signatur trägt: Ein Agent, der älter als 4.10.0 ist, trägt die Signaturen von 4.10.0 nicht, sein „Kein Treffer“ auf diesen Ports (und auf dem von VNC) ist also eine Portschätzung, nie eine fallengelassene Warnung; **aktualisieren Sie die Agenten** für die Inhaltsprüfungen der neuen Protokolle. AnyDesk verwendet TLS auf seinen eigenen Ports (Herstellerdokumentation): TLS dort ist weiterhin eine Portschätzung, formuliert als „the content is TLS, as AnyDesk uses; TLS does not name the tool“, und ihr `recognition`-Eintrag trägt `protocol` `tls` (mit `basis` `port`). *Was ein anderes Protokoll sagen kann und was nicht:* DENIS liest die ersten Pakete der Verbindungen zwischen denselben zwei Adressen auf demselben Port zusammen, sodass „anderes Protokoll“ (oder „nicht das Werkzeug“) die Portschätzung nur aufhebt, wenn der Datensatz **eine** Verbindung enthält. Zwei Verbindungen werden am Port des Clients unterschieden oder, wenn er derselbe ist, am TCP-Handshake (seit 4.10.1). Wenn das Gerät im 10-Sekunden-Fenster mehrere Verbindungen zu dieser Adresse und diesem Port hatte oder der Datensatz von einem Agenten stammt, der es nicht sagt (älter als 4.10.0), wird die Warnung wie vor 4.10.0 als Portschätzung ausgelöst und als „port guess: perhaps not every connection was read“ formuliert (`partly_read` `true` beim `recognition`-Eintrag). Das Gateway von NetSupport spricht auf 5405 HTTP (beste Vermutung); eine Anfrage, deren User-Agent jenseits der ersten 64 Bytes liegt, bleibt schlichtes HTTP, also eine Portschätzung mit der Formulierung „the content is HTTP, as NetSupport Manager uses; HTTP does not name the tool“ (`protocol` `http` beim Eintrag). Die Erkennung am Inhalt sagt, was die ersten Pakete waren, nicht, wer am anderen Ende ist; und keine Warnung bedeutet nicht, dass es keinen Fernzugriff gibt (ein Werkzeug innerhalb von TLS auf Port 443 wird nur am Namen gesehen).

*Erlaubte Tools:* haken Sie auf der Seite Regeln, in den Details dieser Regel (Administratoren), die Werkzeuge an, die Ihre
Organisation nutzt: Ihre Nutzung wird nie gemeldet, an keinem Standort. Teil des Regelexports. Die Werkzeugliste dort sagt je
Werkzeug, wie DENIS es sehen kann (4.10: `recognised_by`, eines oder mehrere von `content`, `name` und `port`), und bei einem
Werkzeug mit Inhaltssignatur, wie sicher diese Signatur ist (`content_evidence`: dokumentiert oder beste Vermutung).

*Lernen:* Jedes Gerät lernt die Werkzeuge, die es nutzt. Während der Standort in seiner Lernphase ist und während der ersten
Lernphase, nachdem diese Regel zum ersten Mal das passive DNS (für Namen) oder die Flows (für Ports) des Standorts gesehen hat,
wird jede Nutzung ohne Warnung gelernt, sodass ein Update oder das Einschalten von passivem DNS nicht jedes vorhandene
Helpdesk-Werkzeug meldet.
Danach wird die erste Nutzung eines Werkzeugs durch ein Gerät einmal gemeldet und gelernt. Eine Portschätzung wird getrennt
gelernt (4.10.0): Sie verbraucht die erste Nutzung nicht, sodass eine spätere Nutzung desselben Werkzeugs, am Namen (oder
Inhalt) gesehen, noch einmal gemeldet wird, mit voller Bewertung und „earlier seen as a port guess“ im ersten Grund. Ein am
Namen gelerntes Werkzeug wird danach nie als Portschätzung gemeldet. Ihre erlaubten Tools gelten für jede Grundlage.

*Bewertung:* 45 (niedrig) für eine Workstation, ein Telefon oder ein anderes Gerät; 70 (hoch) für einen Server, NAS, Industriegerät oder ein Gerät, das Sie auf Purdue-Ebene 3 oder darunter eingeordnet haben. Eine Portschätzung bewertet stattdessen 30 (niedrig) und 55 (mittel) und ist allein nie hoch: Mit den Engineering-Workstation-Punkten oder einem Regelgewicht über 1 wird sie bei 69 gehalten. *Wartezeit:* eine Warnung je Gerät und Stunde; ein in dieser Stunde erstmals gesehenes Werkzeug wird nicht gelernt und nach Ablauf der Stunde gemeldet. Nicht auf der Liste der nie stillen Regeln. Verwenden Sie `--rule-weight remote_access_tool=<weight>`.

Eine Warnung, deren Gegenseite an einem riskanten Port liegt (VNC, tcp/5900), wird nie stummgeschaltet: Sie kann nicht als
normal markiert werden, und eine frühere Markierung „Das ist normal“ für dieses Ziel gilt für sie nicht. Erlauben Sie
stattdessen das Werkzeug, wenn Ihre Organisation es nutzt.

*Typischer Fehlalarm:* das eigene Werkzeug Ihres Helpdesks auf einem neuen Laptop: Erlauben Sie das Werkzeug. *Untersuchen:*
fragen Sie den Benutzer des Geräts; wenn es niemand installiert hat, entfernen Sie es und beenden Sie seine Sitzungen.

### `dns_nxdomain_burst`: eine Häufung fehlgeschlagener Zufallsabfragen *(braucht passives DNS)*
Ein Gerät erhält innerhalb von zehn Minuten für **50 oder mehr verschiedene zufällig wirkende Domains** fehlgeschlagene
Antworten: Malware mit einem Domain-Generation-Algorithmus (DGA) probiert Name um Name, bis einer antwortet.

*Was zählt:* nur Abfragen, die fehlschlugen und keine Adresse zurückgaben. Das registrierbare Label der Domain (`kq3hd8fjs` in `a.kq3hd8fjs.com`, das Label links von `co.uk` und dergleichen) muss maschinell erzeugt wirken: 8 bis 63 Buchstaben und Ziffern, kein Bindestrich, eine hohe Zeichenentropie (mindestens 0,8 x log2 seiner Länge, auf 3,2 Bit begrenzt) und wenige Vokale (höchstens 30 % der Buchstaben) oder Buchstaben, gemischt mit mindestens zwei Ziffern. Jede registrierbare Domain zählt einmal, sodass ein Antivirus- oder Telemetriedienst, der unter seiner eigenen Domain hashartige Namen abfragt, eine Domain ist; eine Abfrage mit Suchsuffix (`wpad.corp.example.com`) wird nach `example` beurteilt. Einzelne Labels (die zufälligen Intranet-Sonden von Chrome), `.arpa`, `.local` und andere rein lokale Suffixe werden nie beurteilt, ebenso wenig ein Gerät, das Namen für andere auflöst. *Lernen:* Solange der Standort lernt, lernt jedes Gerät seine eigene Spitze; danach ist sein Schwellenwert das Doppelte dieser Spitze, wenn das über 50 liegt (höchstens 56; ein Gerät, dessen gelernte Spitze 56 oder mehr ist, wird nicht beurteilt). *Bewertung:* 55 (mittel). *Wartezeit:* eine Warnung je Gerät in sechs Stunden. Nicht auf der Liste der nie stillen Regeln; kann bei Überlast pausiert werden. Verwenden Sie `--rule-weight dns_nxdomain_burst=<weight>`. *Typischer Fehlalarm:* ein Sicherheitsprodukt, das unter vielen Domains Reputationen per DNS prüft, oder ein DNS-Server, der ausfällt: Eine fehlgeschlagene Abfrage sagt, dass keine Adresse zurückkam, nicht dass es den Namen nicht gibt. *Untersuchen:* die Beispiele in der Warnung und was auf dem Gerät läuft.

### `mining_pool`: Kryptowährungs-Mining *(braucht passives DNS oder `--flows` für die Ports)*
Ein Gerät **schlägt einen bekannten Mining-Pool** oder eine Miner-Download-Seite nach (2Miners, Nanopool, F2Pool, Ethermine,
SupportXMR, MoneroOcean, NiceHash, unMineable, MineXMR, HeroMiners und etwa dreißig weitere, jeweils mit ihren Subdomains; die
Liste wird mit DENIS ausgeliefert und mit jedem Release geprüft, nichts wird dafür abgerufen) oder **spricht das
Stratum-Mining-Protokoll** auf TCP 3333, 14433 oder 14444 zu einem Anbieter, den es nie genutzt hat (4444 wird mit zu vielem
anderen geteilt). Kryptojacking auf Servern, NAS und Bürorechnern folgt meist auf einen Einbruch.

*Namen:* der angefragte Name oder der letzte CNAME, an Labelgrenzen abgeglichen; beurteilt ab der ersten Abfrage, auch während
der Lernphase (ein Gerät, das schon vor der Installation von DENIS schürft, darf nicht als normal gelernt werden). Ein Gerät,
das Namen für andere auflöst, wird nicht nach Namen beurteilt. Bewertung 70 (hoch).
*Ports:* beurteilt, sobald die Flows des Standorts von diesen Regeln eine Lernphase lang gesehen wurden; ein Anbieter, den das
Gerät schon nutzt, wird nicht gemeldet. Bewertung 55 (mittel): Ein Port ist ein schwächerer Beleg als ein Name.
*Wartezeit:* eine Warnung je Gerät in sechs Stunden. Nicht auf der Liste der nie stillen Regeln; kann bei Überlast pausiert
werden. Verwenden Sie `--rule-weight mining_pool=<weight>`. *Typischer Fehlalarm:* Sie schürfen absichtlich: Markieren Sie es
für dieses Gerät als normal.
*Untersuchen:* den Prozess, der die Verbindung hergestellt hat, und wie er dorthin gelangt ist.

### `vpn_tunnel_start`: ein neuer VPN-Tunnel ins Internet *(braucht `--flows`)*
Ein Gerät öffnet **zum ersten Mal** einen VPN-Tunnel zu einer öffentlichen Adresse: WireGuard (UDP 51820), OpenVPN (UDP oder TCP 1194), IPsec (IKE UDP 500, NAT-T UDP 4500, ESP), L2TP (UDP 1701) oder PPTP (TCP 1723, GRE). Verkehr im Tunnel ist vor DENIS und vor Ihrer Firewall verborgen. Ein Flow zeichnet den niedrigeren seiner zwei Ports auf, mit einer Regel für Tunnelports: Ein Tunnelport zählt nur als Port der **Gegenstelle**. Der eigene Quellport eines Geräts, der zufällig 1194 ist (Kameras und andere Gadgets senden von zufälligen niedrigen Ports), ist kein Tunnel, ebenso wenig ein Dienst, den das Gerät auf einem Tunnelport betreibt. Also wird WireGuard gesehen, wenn der Port der Gegenstelle 51820 ist oder beide Seiten ihn nutzen, nicht mehr, wenn nur der eigene Port des Geräts 51820 ist. Liegen beide Ports zwischen 1024 und 32767, gilt der Port der Gegenstelle als Dienstport, es sei denn, der TCP-Handshake zeigt, dass das Gerät die lauschende Seite ist: ein SYN der Gegenstelle oder das SYN+ACK des Geräts. Ein Port, auf dem das Gerät ein SYN beantwortet hat, bleibt auch für spätere Pakete sein Dienstport, sodass ein Client hinter Carrier-Grade-NAT, der RDP auf 3389 vom Quellport 20417 erreicht, einen Flow auf 3389 erzeugt, nicht einen je Quellport (durch Tests bestätigt). UDP hat keinen Handshake: Ein UDP-Dienst, den ein Gerät auf 1024..32767 betreibt, erreicht von einem Client-Port unter 32768, wird weiterhin auf dem Port des Clients aufgezeichnet, ebenso eine TCP-Verbindung, deren Handshake DENIS nicht gesehen hat, auf einem Port, auf dem es das Gerät nie antworten sah (der eigene Tunnelport eines Geräts wird nie genommen). GRE und ESP werden **an ihrer IP-Protokollnummer** erkannt, was die Art festlegt. WireGuard, OpenVPN und IKE (IPsec) sowie seit 4.10.0 L2TP (seine Anfrage der Steuerverbindung) und PPTP (seine Anfrage oder Antwort der Steuerverbindung) werden **am Inhalt** ihrer ersten Pakete erkannt, auf jedem Port (4.10.0: Der Flow-Datensatz trägt das von DENIS erkannte Protokoll, siehe [Verbindungsprotokolle](connection-protocols.md)); ein WireGuard-Tunnel auf UDP 443 ist ein Tunnel. Ein Inhaltstreffer bewertet 55 / 70 wie ein Tunnel nach IP-Protokollnummer. Eine Schwachstelle, offen gesagt: Die Datennachricht von WireGuard (Typ 4) wird an vier Bytes und einer Längenregel erkannt (dokumentiert, seit 4.8.0), sodass ein anderes Protokoll, dessen Pakete mit `04 00 00 00` beginnen und eine durch 16 teilbare Länge haben, auf jedem Port für WireGuard gehalten würde und diese Warnung mit 55 / 70 auslösen würde (nicht an echtem Verkehr gemessen; keine der öffentlichen Aufzeichnungen des Korpus tut das). Jeder andere Treffer beruht **nur auf dem Port**, eine Portschätzung. Die Zusammenfassung der Warnung, ihr erster Grund und jede Belegzeile sagen, welche Art es ist, für jede Art („WireGuard (by content)“, „WireGuard (by port, content not seen)“, „IPsec (by IP protocol number)“; ein Porttreffer, dessen erste Pakete gelesen wurden und auf kein Protokoll passen, das DENIS kennt, sagt „by port, the content matches no protocol DENIS knows“), und das Feld `tunnel_basis` gibt es je Tunnel an (`content`, `protocol_number` oder `port`), mit `basis` (die stärkste), `content_seen` und `recognition` (ein Eintrag je Art; `protocol_why` sagt, warum der Inhalt nicht gesehen wurde) daneben. Eine in einem Fenster auf zwei Wegen gesehene Art wird an allen drei Stellen nach dem stärkeren benannt (Inhalt, dann Protokollnummer, dann Port), ihre Belegzeile eingeschlossen; die Belege haben je Art eine Zeile in fester Reihenfolge, sodass derselbe Verkehr jedes Mal denselben Text ergibt. Wenn DENIS die ersten Pakete auf einem Tunnelport gelesen hat und sie sagen, dass es nicht dieser Tunnel ist, **wird keine Warnung ausgelöst** und nichts gelernt: ein anderes, auf irgendeinem Tunnelport erkanntes Protokoll, erste Pakete, die auf dem WireGuard-Port auf nichts passen (jedes Paket von Standard-WireGuard ist erkennbar), auf UDP 1701 von L2TP (4.10.1: Auf seinem Port wird jede Nachricht von L2TP Version 2 und von Version 3 über UDP erkannt, auch mitten in einem Tunnel), oder auf TCP 1194 von OpenVPN oder TCP 1723 von PPTP nach einem gesehenen Handshake. Das gilt, wenn der Datensatz zu einer Verbindung gehört (ein Client-Port und seit 4.10.1 keine zweite von ihm geöffnete Verbindung); bei mehreren im selben Fenster oder von einem Agenten, der es nicht sagt, bleibt die Warnung eine Portschätzung, formuliert als „by port, perhaps not every connection was read“ (`partly_read`). Nur Standard-WireGuard: Eine Variante, die in die drei reservierten Bytes nach dem Typ schreibt (beste Vermutung: Cloudflare WARP tut das) oder andere Handshake-Längen verwendet, passt nicht, sodass sie auf UDP 51820 nichts auslöst; DENIS kann eine solche Variante nicht von anderem Verkehr unterscheiden. Eine wohlgeformte DNS-Nachricht wird nie für einen Tunnel gehalten, welche Transaktions-ID sie auch hat (4.10.1; zuvor konnte eine gewöhnliche Abfrage zufällig „OpenVPN (by content)“ auslösen); ein echter OpenVPN- oder WireGuard-Handshake auf Port 53 ist weiterhin einer. Ein OpenVPN-Datenstrom auf UDP 1194 und ESP innerhalb von UDP 4500 sind nicht erkennbar, sodass dort „kein Treffer“ eine Portschätzung bleibt. „Kein Treffer“ zählt nur, wenn das Programm, das die Pakete gelesen hat, die Signatur trägt: Ein Agent, der älter als 4.10.0 ist, hat keine L2TP- oder PPTP-Signatur (einer mit 4.10.0 kennt nur die erste L2TP-Nachricht), sein „kein Treffer“ auf 1723 oder 1701 ist also eine Portschätzung (aktualisieren Sie die Agenten). Eine nur am Port gesehene Art bewertet 40 statt 55 (seit 4.10.0 jede Art; vorher nur OpenVPN).

*Lernen:* Jedes Gerät lernt die Tunnelarten, die es nutzt: still, solange der Standort lernt und eine Lernphase, nachdem diese
Regeln zum ersten Mal die Flows des Standorts gesehen haben. Danach wird die erste Nutzung einer Art durch ein Gerät einmal
gemeldet und gelernt. Eine Portschätzung wird getrennt gelernt (4.10.0): Eine spätere Nutzung der Art, am Inhalt oder an der
Protokollnummer gesehen, wird noch einmal gemeldet, mit „earlier seen as a port guess“ im ersten Grund. *Bewertung:* 55 (mittel),
40 (niedrig), wenn jede neue Art der Warnung eine Portschätzung ist; +15 (70, hoch; 55, mittel, bei einer Portschätzung) für
einen Server, NAS, ein IoT-Gadget, Industriegerät oder ein Gerät, das Sie auf Purdue-Ebene 3 oder darunter eingeordnet haben. Die
zusätzlichen 15 nutzen, was DENIS über das Gerät weiß, wenn das Fenster mit dem neuen Tunnel beurteilt wird: Ein erstmals
gesehenes Gerät, dessen Typ noch nicht bekannt ist, bewertet 55, und DENIS lernt den Typ eines neuen Geräts oft kurz nach seinen
ersten Frames. Wenn der Typ erst bekannt wird, nachdem die Warnung ausgelöst wurde (innerhalb von 24 Stunden, unabhängig von der
Wartezeit), wird der **Schweregrad dieser Warnung angehoben** auf den, den er bei von Anfang an bekanntem Typ gehabt hätte:
einmal, nie gesenkt, nur solange die Warnung offen ist (nicht bestätigt), mit der ergänzten Grundzeile „+15 it is a server, IoT or
industrial device ...“ und einem Eintrag „raised“ im Verlauf der Warnung (Akteur `system`; er nennt das Gerät nach seiner
internen ID, nicht nach seiner Hardwareadresse; durch prozessinterne Tests bestätigt). Jeder Leser, der Warnungen aus DENIS
entnimmt, folgt auch diesen Einträgen (4.9.0; durch prozessinterne Tests bestätigt): Ein Kanal, dessen Mindestbewertung (oder
*nur wichtige*) die Warnung bei 55 ausgelassen hat, erhält sie einmal bei 70, ein Kanal, der sie schon gesendet hat, wird nicht
erneut informiert, und die Kopien für OpenObserve, SIEM/Syslog und MSP erhalten einen Aktualisierungsdatensatz mit dem neuen
Schweregrad und der neuen Bewertung (siehe [Benachrichtigungen](alerting.md) und [Export](export.md)). Der angehobene
Schweregrad steht auch in der Konsole, der API und im Verlauf der Warnung. Die wartenden Warnungen werden im Speicher gehalten,
sodass ein Neustart innerhalb dieser 24 Stunden sie vergisst. Ein Gerät mit dem Ruheprofil **Persönliches Gerät** (Telefone
öffnen IPsec für WLAN-Anrufe) wird stattdessen im stillen Strom aufgezeichnet. Eine Grenze (dokumentiert, in 4.9.0 nicht
geändert): Wenn die Bewertung ohne die zusätzlichen 15 unter der Mindestbewertung liegt, wird nichts aufgezeichnet, die Art wird
trotzdem gelernt, und nichts wartet auf den Typ, sodass ein später gelernter Typ keine Warnung bringt. Mit den Standardwerten
passiert das nicht (55, oder 40 bei einer Portschätzung, gegenüber dem Minimum von 30); es passiert bei gesenktem Gewicht oder
angehobenem Minimum, zum Beispiel Gewicht 0.5 (28 ohne Typ gegenüber 35 mit Typ) oder ein Minimum zwischen 55 und 70.
*Wartezeit:* eine Warnung je Gerät und Stunde; eine in dieser Stunde erstmals gesehene Art wird danach gemeldet. Nicht auf der
Liste der nie stillen Regeln; kann bei Überlast pausiert werden. Verwenden Sie `--rule-weight vpn_tunnel_start=<weight>`.
*Typischer Fehlalarm:* ein Laptop mit einem neuen Firmen-VPN. *Untersuchen:* fragen Sie, wer das Gerät betreut; entfernen Sie
das Programm oder die Konfiguration, die den Tunnel geöffnet hat, wenn es niemand absichtlich getan hat.

### `anonymizer_contact`: ein Tor-Exit-Relay wurde kontaktiert *(braucht `--flows` und die Tor-Exit-Liste)*
Ein Gerät spricht mit einer Adresse auf **der Liste der Exit-Knoten des Tor Project** (*Einstellungen* → **Daten** → **Quellen für
Bedrohungslisten**). Tor ist eine Frage der Richtlinie, kein Beweis für Malware: Jemand umgeht vielleicht die Webfilterung,
oder Software verbirgt, wohin sie spricht. **Bis 4.3 waren diese Treffer `threat_list_match`-Warnungen (85, hoch, nie still).**

*Bewertung:* 50 (mittel), +10, wenn das Gerät in einem Fenster 100 kB oder mehr gesendet hat; beurteilt ab dem ersten Tag, wie
die Bedrohungsliste. Eine Adresse, die auch auf einer anderen Liste steht, bleibt ein `threat_list_match`. *Wartezeit:* eine
Warnung je Gerät in sechs Stunden, die bis zu fünf Relays nennt (ein Tor-Client und ein öffentlicher Dienst, der über Tor
besucht wird, berühren viele). Nicht auf der Liste der nie stillen Regeln; kann bei Überlast pausiert werden. Verwenden Sie
`--rule-weight anonymizer_contact=<weight>` (`1.7` gibt die alten 85 zurück).
*Upgrade:* Bis Sie dieser Regel ein eigenes Gewicht, eine Mindestbewertung oder eine Ausnahme geben, gelten für sie die, die Sie
für `threat_list_match` gespeichert haben, sodass eine Installation, die Tor-Treffer heruntergeregelt oder ein Gerät
ausgenommen hatte, das behält.
*Typischer Fehlalarm:* ein Gerät, das einen öffentlichen Dienst betreibt, den Tor-Nutzer besuchen. *Untersuchen:* ob Tor auf dem
Gerät erlaubt ist; wenn nicht, entfernen Sie es und sperren Sie Tor an der Firewall.

### `admin_spread`: Administrationssitzungen breiten sich auf viele Geräte aus *(braucht Ost-West-Erfassung oder einen Spiegelport)*
Ein Gerät öffnet an einem Tag Fernadministrationssitzungen (SSH, Telnet, RDP, VNC, WinRM, ADB und SMB) zu vielen verschiedenen
Geräten, mehr als je zuvor. `lan_scan` beurteilt zwei Minuten; Ransomware-Betreiber und Wellen im PsExec-Stil bewegen sich
langsam genug, um darunter durchzuschlüpfen, und sind über einen Tag sichtbar. Dieselben Handshake-Belege wie bei
`iot_initiates_admin` (nur Verbindungen, deren Öffner die Erfassung bewiesen hat); IPv4 und IPv6.

*Wann sie auslöst:* Die Tageszählung (UTC-Tag) der **verschiedenen Geräte bei anderen Protokollen als SMB erreicht 5** oder **10 mit SMB** (Dateifreigabe ist für Clients alltäglich; eine SMB-Welle berührt viele Geräte schnell), **und** sie liegt um mehr als ein Viertel über der höchsten Zahl der vorherigen 13 Tage (ein Gerät, das immer 20 andere administriert, braucht mehr als 25). *Lernen:* Die Tageszählungen werden still aufgezeichnet, solange der Standort lernt und eine Lernphase, nachdem diese Regeln zum ersten Mal Ost-West-Daten vom Standort gesehen haben, und danach immer; vorher wird nichts beurteilt. Ein Tag, der ausgelöst hat, wird wie jeder andere aufgezeichnet: Morgen ist dasselbe Verhalten das neue Normal. Gespeichert werden nur Tage, die 5 erreicht haben (ein Byte je Tag, 14 Tage, in der Baseline des Geräts); die Gegenstellen des Tages werden nur im Speicher gehalten (höchstens 160 je Gerät, 4.000 Geräte). *Grenze:* Ein Gerät, das an einem der vorherigen 13 Tage 128 oder mehr andere administriert hat, wird nicht beurteilt, weil die Menge des Tages endet, bevor ein Viertel mehr erreicht ist (vor 4.10.1 begann dies bei 32). *Bewertung:* 60 (mittel); +10 ab 20 Geräten; 20 weniger für einen Server, Hypervisor, NAS, ein Storage-Array oder eine virtuelle Maschine oder ein Gerät mit dem Tag `admin-workstation`, `monitoring` oder `backup` (Verteilungs-, Backup- und Überwachungswerkzeuge tun das konstruktionsbedingt). *Wartezeit:* eine Warnung je Gerät in 24 Stunden. Nicht auf der Liste der nie stillen Regeln; kann bei Überlast pausiert werden. Verwenden Sie `--rule-weight admin_spread=<weight>`. *Typischer Fehlalarm:* eine Softwareverteilung von einer Workstation. *Untersuchen:* fragen Sie, wer das Gerät nutzt; wenn niemand es erklären kann, isolieren Sie es und prüfen Sie die Geräte, die es erreicht hat (in der Warnung genannt).

### `new_admin_listener`: ein Gerät bietet plötzlich Fernadministration an *(braucht Ost-West-Erfassung oder einen Spiegelport)*
Eine Kamera, ein Drucker, ein Fernseher, ein Smart-Home-Gerät oder ein industrielles Feldgerät (SPS, RTU, Antrieb, Sensor, Sicherheits- oder Gebäudesteuerung, Roboter und Ähnliches) beginnt, anderen Geräten SSH, Telnet, SMB, RDP, VNC, WinRM oder ADB **bereitzustellen**: eine Hintertür oder ein Fernzugriff, den jemand eingeschaltet hat. Das Gerät muss auf einer Verbindung, deren Öffner der Handshake bewiesen hat, mit Daten geantwortet haben, sodass eine Verbindung zu einem geschlossenen Port, die nur ein Reset brachte, nie zählt. Telefone und Tablets (Dateimanager-Apps geben Dateien frei) sowie Computer, Server und NAS (Dienste bereitzustellen ist ihre Aufgabe) werden nicht beurteilt. IPv4 und IPv6.

*Lernen:* Die Protokolle, die ein Gerät bereitstellt, werden (je ein Bit, in seiner Baseline) still gelernt, solange der
Standort lernt und eine Lernphase, nachdem Ost-West-Daten zum ersten Mal gesehen wurden; danach wird die erste Sichtung eines
Protokolls gemeldet und gelernt (zurückgenommen, wenn die Warnung verloren geht). *Bewertung:* 55 (mittel); +10 für ein
industrielles Feldgerät; +10 für Telnet (Passwörter im Klartext). *Wartezeit:* eine Warnung je Gerät in 24 Stunden, abgelegt
unter dem bereitstellenden Gerät. Nicht auf der Liste der nie stillen Regeln; kann bei Überlast pausiert werden. Verwenden Sie
`--rule-weight new_admin_listener=<weight>`. *Typischer Fehlalarm:* ein Drucker, dessen Scan-in-Ordner oder Web-Administration
absichtlich eingeschaltet wurde. *Untersuchen:* wer die Verbindung geöffnet hat (in der Warnung genannt) und ob die
Einstellungen oder die Firmware des Geräts geändert wurden.

### `daily_upload_new_owner`: ein großer Tages-Upload zu einem neuen Anbieter *(braucht `--flows`)*
Ein Gerät, das kein Server ist, sendet an einem Tag **500 MB oder mehr** an einen Anbieter (den Besitzer der Adresse: ihr
autonomes System, sonst ihre Domain, sonst ihr Netz), den es zuvor nicht genutzt hatte. Das 5-Minuten-`volume_anomaly` sieht nie
Daten, die in kleinen Fenstern heraustropfen; die Summe aller über einen Tag schon. Der Anbieter ist der, den der Flow-Durchlauf
bereits aufgelöst hat (er wird nicht zweimal nachgeschlagen). IPv4 und IPv6.

*Welche Anbieter:* ein öffentlicher, den das Gerät nicht etabliert hat (erster Kontakt vor weniger als sechs Stunden oder seit
30 Tagen ungenutzt und weder für das Profil des Geräts noch durch *Diesen Anbieter erlauben* zugelassen). Eine Tagessumme beginnt
beim ersten Fenster mit mindestens 8 kB zu einem solchen Anbieter und läuft 24 Stunden; sie zählt weiter, wenn der Anbieter
inzwischen etabliert wird. Ein Gerät, das noch in seiner eigenen Lernphase ist, wird nicht beurteilt. *Welche Geräte:* alle außer
Server, Hypervisoren, Storage, NAS, Netzwerkinfrastruktur (Router, Firewall, Access Point, VPN-Gateway und dergleichen), der
DENIS-Host und das Standard-Gateway.
*Bewertung:* 60 (mittel); +10 ab 2 GB; +10 für ein IoT- oder Industriegerät; 10 weniger für ein Gerät mit dem persönlichen
Ruheprofil. *Wartezeit:* eine Warnung je Gerät und Anbieter in 24 Stunden. Die Tagessummen liegen im Speicher (höchstens 20.000
(Gerät, Anbieter)-Paare; ein Neustart vergisst den bisherigen Tag). Nicht auf der Liste der nie stillen Regeln; kann bei Überlast
pausiert werden.
Verwenden Sie `--rule-weight daily_upload_new_owner=<weight>`. *Typischer Fehlalarm:* ein neues Cloud-Backup oder eine neue
Synchronisation; *Diesen Anbieter erlauben* in der Warnung erledigt das. *Untersuchen:* fragen Sie den Benutzer des Geräts;
finden Sie das Programm, das es tut.

### `gateway_changed`: das Standard-Gateway hat sich geändert *(nichts Zusätzliches nötig)*
Die Hardwareadresse des Standard-Gateways hat sich dauerhaft und ohne Streit geändert. `arp_conflict` und die einstündige Haltung
des Inventars hindern einen Spoofer daran, die Adresse des Gateways zu übernehmen, solange der echte Router lebt; ein Router, der
**länger als eine Stunde weg** ist, übergibt die Adresse still, ebenso wie ein Angreifer, der abgewartet oder den Router zuerst
vom Netz genommen hat. Bis 4.3 erfuhr niemand davon.

*Belege und was ausgelassen wird:* Das Inventar löst ein `gateway_changed`-Signal aus, wenn ein unbestrittener Anspruch auf die
Gateway-Adresse das Gateway-Kennzeichen von einem Gerät übernimmt, das es hatte, der frühere Inhaber innerhalb der letzten
14 Tage gesehen wurde und seit mehr als einer Stunde still ist. Nichts wird gemeldet, wenn eine der beiden Hardwareadressen eine
virtuelle Routeradresse ist (VRRP, HSRP, GLBP), wenn eines der Geräte nicht im Register steht oder beide an verschiedenen
Standorten sind oder wenn DHCP den Clients ganz eine andere Routeradresse nennt (die Adresse, über die der Collector routet, ist
dann vielleicht nicht das Gateway des Netzes). Das Kennzeichen wandert wie immer; dies sagt nur, dass es geschehen ist.
*Bewertung:* 65 (mittel); +10, wenn DHCP-Angebote diese Adresse als Router nennen (mindestens 3 Angebote); +10, wenn das neue
Gerät kein Netzwerkgerät ist; 15 weniger bei demselben Herstellerpräfix wie das alte (ein gleichartiger Ersatz). *Wartezeit:*
eine Warnung je neuem Gerät in 7 Tagen, abgelegt unter dem neuen Gerät. **Nie still und nie pausiert.** Verwenden Sie
`--rule-weight gateway_changed=<weight>`. *IPv6:* Dies ist das IPv4-Standard-Gateway; der IPv6-Router wird von `rogue_ra` (ein
neuer Router) und dem IPv6-Adresskonflikt (ein Herausforderer seiner Adresse) abgedeckt. *Typischer Fehlalarm:* Sie haben den
Router ersetzt. *Untersuchen:* finden Sie den Switch-Port oder Access Point des neuen Geräts; trennen Sie es, wenn es nicht Ihres
ist.

### `rogue_dhcpv6`: ein neuer DHCPv6-Server *(optional `--ipv6`)*
Der DHCPv6-Zwilling von `rogue_dhcp`, für den **mitm6**-Angriff: Ein Gerät antwortet auf DHCPv6-Anfragen (Advertise oder Reply
von UDP-Port 547) und gibt jedem Windows-Computer den DNS-Server eines Angreifers, dann leitet es die Anmeldungen weiter. Ein
Gerät, das während der Lernphase kein DHCPv6-Server war, beginnt damit. *Lernen:* Die während der Lernphase des Standorts
gesehenen Server sind die normalen, je Standort gespeichert (`dhcpv6_servers`) und über Neustarts hinweg gemerkt; ein danach
neuer wird einmal gemeldet und gelernt (zurückgenommen, wenn die Warnung verloren geht). Ein Standort ganz ohne DHCPv6-Server
ist der beste Fall: Der erste, der erscheint, wird gemeldet. Nur die Tatsache, dass der Absender als Server handelt, wird aus dem
Paket gelesen; nie wird gelernt, was er über einen Client sagt (eine gefälschte Reply würde einem Opfer eine Adresse
unterschieben). *Bewertung:* 75 (hoch); 30 weniger für das Standard-Gateway (ein Router, der neu DHCPv6 einschaltet). **Nie
still und nie pausiert.** Verwenden Sie `--rule-weight rogue_dhcpv6=<weight>`. *Untersuchen:* die MAC und den Switch-Port in der
Warnung; blockieren Sie DHCPv6-Antworten von Ports, an denen kein Server sein darf (DHCPv6-Guard auf verwalteten Switches), oder
schalten Sie IPv6 auf den Computern aus, die es nicht brauchen.

### `lifecycle_device_seen`: ein verlorenes, gestohlenes oder ausgemustertes Gerät ist im Netz *(nichts Zusätzliches nötig)*
Ein Gerät, das Sie im Register als **verloren**, **gestohlen** oder **ausgemustert** markiert haben (der Status im Gerätefeld), wird im Netz gesehen. Bis 4.3 war das nur ein *Befund* (`lost_device_online`, `retired_device_online`, gefunden, wenn jemand die Seite öffnete); ein gestohlener Laptop, der dem WLAN beitritt, ist der Moment zum Handeln, daher ist es jetzt eine Warnung. Die Befunde bleiben: Sie listen den Zustand, bis er behoben ist. *Belege:* das Register und die Anwesenheit, kein Verkehr nötig. Der Detektor hält die kleine Menge markierter Geräte (höchstens einmal je Minute aus dem Register neu aufgebaut: eine Änderung wird innerhalb einer Minute gesehen) und betrachtet in seinem 5-Sekunden-Takt die markierten Geräte unter denen, von denen das Registerlog sagt, dass sie geschrieben wurden (ein Gerät, das das Inventar weggeschrieben hat, weil es gesehen wurde), und ein gerade markiertes Gerät sofort. Ein Gerät gilt als **gesehen**, wenn seine Zuletzt-gesehen-Zeit innerhalb von 15 Minuten liegt und später als der letzte Blick in das Register, bevor Sie es markiert haben, sodass ein Gerät, das kurz nach seinem Weggang markiert wurde, gemeldet wird, wenn es zurückkehrt; eine Bearbeitung eines markierten Geräts in der Konsole ist keine Sichtung. Eine zusammengeführte Schnittstelle wird nach dem Status des Geräts beurteilt, zu dem sie gehört: Die Warnung wird unter der gesehenen Schnittstelle abgelegt und sagt das. *Lernen:* keines, ab der ersten Minute beurteilt. *Bewertung:* 70 (hoch) für verloren und gestohlen, 45 für ausgemustert. *Wartezeit:* eine Warnung je Gerät in 24 Stunden (verloren, gestohlen) oder 7 Tagen (ausgemustert), mit Besitzer und Ort aus dem Register. Ein verlorenes oder gestohlenes Gerät ist **nie still**, und die Regel wird **nie pausiert**; eine Warnung zu einem ausgemusterten Gerät kann wie jede andere heruntergedreht oder stillgehalten werden. Verwenden Sie `--rule-weight lifecycle_device_seen=<weight>`. *Untersuchen:* bei verloren oder gestohlen finden Sie, wo es angeschlossen ist, sperren Sie es am Switch oder Access Point und ändern Sie die Passwörter und Schlüssel, die es hatte; bei ausgemustert trennen und löschen Sie es oder ändern Sie seinen Status.

### `mac_flood`: eine Flut neuer Hardwareadressen *(nichts Zusätzliches nötig)*
*Hinzugefügt in 4.4. Empfohlen: bei einer neuen Installation ein; bei einer aktualisierten Installation kommt sie ausgeschaltet an, bis Sie sie einschalten (Seite Regeln, die Markierung „Neu in 4.4.0“).*

**Was sie erkennt.** Mehr als 200 neue Hardwareadressen (MAC), die innerhalb einer Minute auf einer Erfassungsquelle erscheinen.
Ein Werkzeug wie macof tut das, um die Adresstabelle eines Switches zu füllen: Der Switch sendet dann jeden Frame aus jedem Port,
und der Angreifer kann Verkehr lesen, der nie für ihn bestimmt war. **Was sie braucht.** Nichts außer der Erfassung selbst: Das
Inventar legt ohnehin für jede neue Adresse ein Gerät an (höchstens 2.000 je Minute). **Was sie nicht tut.** Sie sieht den
Switch-Port nicht (die Erfassung weiß nicht, an welchem Port ein Frame hereinkam): Gezählt wird je Erfassungsquelle, sodass an
einem Spiegelport, der einen ganzen Switch trägt, der ganze Switch gezählt wird. Weniger als 200 in einer Minute sind keine Flut:
150 Telefone, die in zehn Minuten dem WLAN eines Veranstaltungsorts beitreten, werden von dieser Regel nicht gemeldet
(`new_device_burst` erzählt diese Geschichte). Solange der Standort lernt, ist sie still, sodass eine erste Synchronisation von
Hunderten Geräten nichts auslöst, und nur in den letzten zwei Minuten angelegte Geräte zählen.
*Bewertung:* 70 (hoch). *Wartezeit:* eine Warnung je Standort und Erfassungsquelle je Stunde, abgelegt unter dem Gerät, das die
Grenze überschritten hat; die Warnung sagt, wie viele neue Adressen erschienen waren. **Nie still und nie pausiert**: Keine „Das
ist normal“-Entscheidung und kein Ruheprofil verbirgt sie, und der Überlastschutz pausiert sie nie (die Regel auszuschalten oder
ihr Gewicht zu senken bleibt Ihre Wahl; ein Labor, das Hunderte virtueller Maschinen auf einmal startet, sollte das tun).
Verwenden Sie `--rule-weight mac_flood=<weight>`. *Typischer Fehlalarm:* eine große Gruppe von Geräten, die auf einmal beitritt
(ein Labor oder ein Standort wird eingeschaltet, ein VM-Host startet Hunderte Gäste). *Untersuchen:* finden Sie an Ihrem Switch
den Port mit den meisten gelernten Adressen, ziehen Sie das Gerät dahinter ab und schalten Sie Port-Security ein (eine Begrenzung
der gelernten Adressen je Port).

### `hostname_clone`: zwei Geräte beanspruchen einen Namen *(nichts Zusätzliches nötig)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen (sie kann bei einem Computer mit zwei Netzwerkadaptern auslösen): bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein neues Gerät meldet über DHCP, DHCPv6 oder mDNS denselben Hostnamen wie ein Gerät, das schon im Netz ist,
und beide haben Hersteller-Hardwareadressen (global verwaltet). So sieht es aus, wenn jemand den Namen einer Maschine kopiert, um
sich als sie auszugeben (um Verbindungen abzufangen, die für einen Dateiserver oder Drucker bestimmt sind), oder wenn eine
Maschine geklont und nicht umbenannt wurde.
**Was sie braucht.** Nichts außer der Erfassung: Das Inventar notiert die Namen, die Geräte melden, und reiht einen ein, wann
immer sich der Name eines Geräts ändert. **Was sie nicht tut.** Sie beurteilt keine privaten (zufälligen) Adressen, keine
virtuellen Maschinen (den Adressbereich eines Hypervisors oder die Typen virtuelle Maschine und Hypervisor, bei denen Klone normal
sind), keine Netzwerkgeräte (ein Switch verwendet an jedem Port einen Namen), keinen Standardnamen, mit dem viele Geräte
ausgeliefert werden (`localhost`, `raspberrypi`, `android`, …), und kein Gerätepaar, das seit mehr als drei Tagen oder aus der
Lernphase besteht: Ein Paar, das das Netz gelernt hat, bleibt gelernt, auch nach einem Neustart. Verglichen wird der Name anhand
seines ersten Labels, sodass `PC-01.corp.example` und `pc-01.local` ein Name sind.
Das etablierte Gerät muss in der letzten Stunde gesehen worden sein, und die letzten Sichtungen der beiden Geräte müssen
innerhalb von 15 Minuten voneinander liegen (die beiden Ansprüche bestehen zur selben Zeit: zwei Adapter, die in Fenstern genutzt
werden, die sich nicht überschneiden, zählen nicht). Die Ansprüche von Geräten, deren Name sich nach einem Neustart nie ändert,
sieht sie erst, wenn diese ihn erneut melden (die nächste Lease-Erneuerung).
*Bewertung:* 45; 15 mehr, wenn das etablierte Gerät ein Server, NAS, Drucker oder als hoch oder kritisch eingestuft ist.
*Wartezeit:* eine Warnung je neuerem Gerät und Name in 7 Tagen, abgelegt unter dem neueren Gerät. Nicht nie still; der
Überlastschutz darf sie pausieren. Verwenden Sie `--rule-weight hostname_clone=<weight>`. *Bekannter Fehlalarm:* Ein Laptop an
einer Dockingstation (Kabel) und gleichzeitig im WLAN meldet einen Namen von zwei Hersteller-Hardwareadressen und sieht genau wie
ein Klon aus, wenn der zweite Adapter in den letzten drei Tagen ins Register kam: Markieren Sie es mit „Das ist normal“.
*Untersuchen:* vergleichen Sie die beiden Hardwareadressen und Switch-Ports; fragen Sie, wem der ursprüngliche Name gehört.

### `rogue_network_device`: ein neuer Switch, Router oder Access Point *(nichts Zusätzliches nötig; für SNMP hinzugefügte Switches zeigen den Port)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen (Schreibtisch-Switches und Access Points sind häufig): bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein Gerät, das Bridge-, Router- oder WLAN-Access-Point-Fähigkeit meldet (LLDP oder CDP),
erscheint, wo ein Endgerät erwartet wurde: Jemand hat einen Schreibtisch-Switch oder einen billigen Router oder einen
Access Point eingesteckt, der Ihr Netz zu einem nicht verwalteten oder fremden überbrücken kann. **Was sie braucht.**
Für die erste Art von Beleg nichts Zusätzliches: die Erfassung selbst, wo LLDP- und CDP-Frames sichtbar sind (ein
Spiegelport oder das Segment des DENIS-Rechners). Für die zweite Art für die SNMP-Abfrage hinzugefügte Switches
(Netzwerk, Ausstattung): ein neuer LLDP-Nachbar an einem Port eines abgefragten Switches. **Was sie nicht tut.** Sie
beurteilt keinen Switch, der schon immer da war (der Erfassungsbeleg gilt nur für ein Gerät, das nach der Lernphase
und in den letzten drei Tagen ins Register kam), keinen Uplink zu einem anderen Ihrer Switches, keinen Port Richtung
Spanning-Tree-Root, kein Mitglied einer Link-Aggregation, keinen Trunk- oder Management-Port, kein Telefon (ein PC ist
meist daran angeschlossen; ein Tischtelefon, das Bridge zusammen mit Telefon meldet, wie es Telefone von Cisco und
Polycom tun, ist ein Telefon mit PC-Port, kein Switch, es sei denn, es meldet zusätzlich Router- oder
Access-Point-Fähigkeit) und keinen Endhost. Ein Switch, der kürzer als die Lernphase verfolgt wird, wird nicht
beurteilt (seine erste Abfrage listet jeden Nachbarn). **Ausgelöst oder nur aufgezeichnet.** Sie wird an einem Port
ausgelöst, den Sie als **überwacht** markiert haben (Seite Switches), oder wenn das Gerät **Router**-Fähigkeit meldet;
sonst wird die Warnung mit Schweregrad *Info* gespeichert und erscheint im Ereignisprotokoll, nicht in der
Warnungsliste. Ein Nachbar an einem nicht überwachten Port bekommt keinen eigenen Registereintrag: Steht er nicht im
Register, wird die Warnung unter dem eigenen Gerät des Switches mit der Hardwareadresse des Nachbarn abgelegt und mit
`filed_under_switch` in ihren Details, und die Konsole bietet von ihr aus keine Aktion an (steht auch der Switch nicht
im Register, sagt das Protokoll das). *Bewertung:* 55; 15 mehr an einem überwachten Port; 10 mehr bei
Router-Fähigkeit; 10 mehr, wenn an diesem Port zuvor Endgeräte gelernt wurden. *Wartezeit:* eine Warnung je Gerät
(Erfassung) oder Chassis (Switch) in 7 Tagen; ein nicht ausgelöster Eintrag hat seine eigenen 7 Tage und hält keine
spätere Warnung zurück. Nicht nie still; der Überlastschutz darf sie pausieren. Verwenden Sie `--rule-weight
rogue_network_device=<weight>`. *Typischer Fehlalarm:* ein genehmigter Schreibtisch-Switch oder Access Point.
*Untersuchen:* den Port in der Warnung; was angeschlossen ist; ziehen Sie es ab, wenn es nicht Ihres ist.

### `dynamic_dns_first_use`: ein Dynamic-DNS-Name wird zum ersten Mal genutzt *(braucht passives DNS)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein Server, NAS, Hypervisor, eine virtuelle Maschine, ein Industriegerät oder ein Arbeitsplatzrechner
schlägt zum ersten Mal einen Namen unter einem Dynamic-DNS-Dienst nach (`my-box.duckdns.org`). Mit Dynamic DNS kann jeder einer
wechselnden Adresse einen kostenlosen Namen geben; es ist ein häufiges Zuhause für Malware-Steuerserver und für
Fernzugriffs-Hintertüren, und ein Geschäftsserver braucht es selten.
**Was sie braucht.** Passives DNS (Einstellungen, Erfassung, Netzwerkschnittstelle, Erweitert). **Die Liste.** Die Anbieter stammen
aus einer mit DENIS gelieferten Liste (`data/ddns_suffixes.json`: eine kleine versionierte Datei mit `version`, `updated` und
`suffixes`; etwa 120 bekannte Anbieter, mit jedem Release aktualisiert und, nur wenn Sie es einschalten, dazwischen automatisch:
siehe [Die mitgelieferten Listen aktualisieren](#die-mitgelieferten-listen-aktualisieren); Beleg: *beste Vermutung*, sie ist
nicht vollständig). Ein Name *unter* einem gelisteten Suffix passt; die eigene Website des Anbieters nicht, und auch nicht die
eigenen **Diensthosts** des Anbieters (4.6.0): die „Wie lautet meine Adresse“-Prüfung und die Update-Server, die ein NAS oder
Router als Client des Anbieters abfragt (`checkip.dyndns.org`, `members.dyndns.org`, `dynupdate.no-ip.com`, `www.duckdns.org`,
`api.dynu.com` und 17 weitere, der Schlüssel `service_hosts` derselben Datei, höchstens 64; jeder ist in der eigenen
Dokumentation des Anbieters oder, in der Quelle als *beste Vermutung* markiert, in einem weit verbreiteten Update-Client
genannt). Eine Abfrage, deren angefragter Name oder CNAME-Ziel ein solcher Host ist, wird weder gemeldet noch gelernt; ein
eigener Name unter dem Anbieter (`my-box.dyndns.org`) weiterhin. Eine zwischen Releases abgerufene Liste kann diese Hosts nicht
entfernen: Die mitgelieferten bleiben. Die Warnung wird einmal je Gerät ausgelöst: Die Dynamic-DNS-Nutzung des Geräts wird mit
seiner Baseline gelernt, die über Neustarts hinweg gespeichert wird, sodass dasselbe Gerät, das jede Nacht denselben Namen
nachschlägt, eine Warnung ist, nicht eine je Nacht (in 4.8.0 mit 15 Nächten und je einem Neustart geprüft). Die Namen, die ein
NAS-Hersteller seinen eigenen Geräten gibt (`synology.me`, `myqnapcloud.com`), stehen nicht auf der Liste. **Was sie nicht tut.**
Sie beurteilt keine Kameras, Drucker, Fernseher und andere IoT-Geräte, keine Telefone, keine Computer mit privater Adresse und
kein Gerät, das Namen für andere auflöst (ein lokaler DNS-Server: Seine Abfragen sind die seiner Clients). Ein Gerät, das Dynamic
DNS nutzte, während das Netz lernte (die ersten `learning_secs`, nachdem passives DNS DENIS zum ersten Mal erreicht hat), hat es
gelernt: Die erste Nutzung danach wird einmal gemeldet und gelernt. Was ein Gerät gelernt hat, wird mit seiner Baseline
gespeichert und über einen Neustart hinweg behalten (vor 4.6.0 verlor ein Gerät, dessen einzige gelernte Tatsache die
Dynamic-DNS-Nutzung war, sie bei jedem Neustart, und seine nächste Nutzung wurde erneut gemeldet). Höchstens 16 Geräte werden je
10-Sekunden-Fenster beurteilt (ein Gerät, das einen solchen Namen auflöst, tut es innerhalb von Minuten wieder, sodass die anderen
folgen); ein nach Typ nicht beurteiltes Gerät wird eine Stunde lang gemerkt, sodass es nichts kostet. *Bewertung:* 45; 15 mehr auf
einem Server, NAS oder Industriegerät.
*Wartezeit:* eine Warnung je Gerät (die erste Nutzung ist die einzige). Nicht nie still; der Überlastschutz darf sie pausieren.
Verwenden Sie `--rule-weight dynamic_dns_first_use=<weight>`. *Typischer Fehlalarm:* ein Fernzugriffsname, den jemand absichtlich
eingerichtet hat.
*Untersuchen:* was auf dem Gerät den Namen angefragt hat; sperren Sie ihn an Ihrem DNS-Server, wenn er nicht erwünscht ist.

### `new_domain_for_server`: ein ruhiges Gerät schlägt eine neue Domain nach *(braucht passives DNS)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein ruhiges Gerät (Server, NAS, Hypervisor, virtuelle Maschine, Storage- oder Datenbankserver oder ein Industriegerät) schlägt eine registrierte Domain nach (`vendor.co.uk`, nicht `update.vendor.co.uk`), die noch kein Gerät am Standort nachgeschlagen hat. Solche Geräte sprechen jahrelang mit denselben wenigen Diensten; ein für den ganzen Standort neuer Name ist, wie der erste Anruf von Malware oder der erste Schritt eines Datentransfers in DNS aussieht. **Was sie braucht.** Passives DNS. **Woher sie weiß, was neu ist.** DENIS führt eine begrenzte Menge (40.000) der registrierten Domains, die irgendein Gerät nachgeschlagen hat; alles, was während der Lernzeit des Netzes nachgeschlagen wurde, ist darin. Die Menge liegt im Speicher, daher wird nach einem Neustart ein Kandidat zuerst gegen die in der Datenbank aufgezeichneten passiven DNS-Namen geprüft (einige Prüfungen je Fenster): Eine Domain, die der Standort schon einmal aufgelöst hat, wird nie gemeldet. **Was sie nicht tut.** Sie beurteilt kein Gerät, das während der Lernzeit viele neue Domains nachgeschlagen hat (mehr als 24: ein Mailserver, ein Crawler: Es ist „gesprächig“ und wird nie beurteilt), kein Gerät, das im Register neuer als die Lernphase ist, kein Gerät, das Namen für andere auflöst, keine rein lokalen Namen (`.local`, `.lan`, `.arpa`), keine Dynamic-DNS-Namen (eigene Regel) und keine fehlgeschlagenen Abfragen. Länder-Suffixe wie `co.uk` und `or.jp` stammen aus einer mitgelieferten Liste der gebräuchlichen; unter einem Suffix, das nicht darauf steht, und auf einer Cloud-Plattform, auf der jeder Kunde einen Namen unter einer Domain hat (`amazonaws.com`, `azurewebsites.net`), zählt das ganze Suffix als eine Domain. **Zeitquellen (4.6.2).** Ein Gerät, das seine Zeit aus dem NTP Pool bezieht (`pool.ntp.org`, auch die Herstellerzonen wie `0.synology.pool.ntp.org`), bekommt immer wieder einen anderen Freiwilligen-Server genannt, und manche Geräte schlagen dann den eigenen Namen dieses Servers nach (oft ein Reverse-Name eines Internetanbieters oder eines Hobby-Hosts), der jedes Mal für den Standort neu ist. Ein solcher Name wird nicht beurteilt, wenn das Gerät NTP spricht (UDP-Port 123 gehört zu den Ports, die es laut Verkehrsanalyse nutzt) und eine der Adressen des Namens eine ist, die demselben Gerät in den letzten 24 Stunden für einen Pool-Namen genannt wurde, und zwar von einem Resolver, der auch für andere Geräte des Standorts antwortet (im DNS-Verkehr des Standorts gesehen). Er wird auch nicht in die Menge bekannter Domains aufgenommen. Die Pool-Namen selbst werden wie zuvor beurteilt, ein Gerät, das kein NTP spricht, wird wie zuvor beurteilt, ebenso eine neue Domain eines NTP-Geräts auf einer Adresse, die keine Pool-Antwort genannt hat. Nach einem Neustart von DENIS sind die Pool-Antworten vergessen, bis das Gerät erneut einen Pool-Namen nachschlägt (*beste Vermutung:* NTP-Clients tun das, wenn sie einen neuen Server wählen). Auf einem Synology-NAS gefunden (*verifiziert:* Der nachgeschlagene Name war ein Mitglied des NTP Pool). *Bewertung:* 45; 10 mehr auf einem Industriegerät. *Wartezeit:* eine Warnung je Gerät in 24 Stunden; die Domain ist ab dann bekannt. Nicht nie still; der Überlastschutz darf sie pausieren. Verwenden Sie `--rule-weight new_domain_for_server=<weight>`. *Typischer Fehlalarm:* ein Softwarehersteller oder Cloud-Dienst, der einem Server hinzugefügt wurde. *Untersuchen:* was auf dem Gerät gefragt haben könnte; schlagen Sie die Domain nach (wer sie registriert hat und wann).

### `upload_to_file_share`: ein großer Upload zu einem Filesharing-Dienst *(braucht `--flows` und passives DNS)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein Gerät sendet an einem Tag 50 MB oder mehr an einen öffentlichen Filesharing-Dienst (Dropbox,
WeTransfer, Mega und andere): die Art, wie Daten von Hand oder von Malware herauskopiert werden. **Was sie braucht.**
Verkehrsanalyse (`--flows`) für das Volumen und passives DNS für den Dienst. **Wie sie den Dienst findet.** Die eigenen
DNS-Antworten des Geräts benennen die Adresse (die letzten drei Namen, die ihm je Adresse genannt wurden), und der Name wird
gegen eine mit DENIS gelieferte Liste geprüft (`data/file_share_domains.json`: eine kleine versionierte Datei mit `version`,
`updated` und `domains`; etwa 45 Dienste, mit jedem Release aktualisiert und, wenn Sie es einschalten, dazwischen automatisch;
Beleg: *beste Vermutung*, sie ist nicht vollständig; die großen Office-Suiten stehen nicht darauf). Ein Flow zu einer Adresse,
die das Gerät nie nachgeschlagen hat, hat keinen Namen und wird nicht beurteilt; für die Verknüpfung wird nichts Neues
gespeichert. **Was sie nicht tut.** Sie beurteilt keine Server, Hypervisoren, Storage, NAS und Netzwerkgeräte, nicht den
DENIS-Host oder das Standard-Gateway, kein Gerät, das während der Lernzeit 50 MB oder mehr an einem Tag zu einem solchen Dienst
gesendet hat (ein regelmäßiger Nutzer), und nichts, solange der Standort lernt. Die Tagessumme (24 Stunden ab dem ersten
Datensatz) liegt in derselben begrenzten Tabelle wie `daily_upload_new_owner`. *Bewertung:* 45; 10 mehr ab 500 MB; 15 mehr auf
einem IoT- oder Industriegerät. *Wartezeit:* eine Warnung je Gerät und Dienst in 24 Stunden. Nicht nie still; der Überlastschutz
darf sie pausieren. Verwenden Sie `--rule-weight upload_to_file_share=<weight>`. *Typischer Fehlalarm:* eine große Datei, die mit
einem Kunden geteilt wurde. *Untersuchen:* fragen Sie den Benutzer des Geräts, was geteilt wurde.

### `inbound_new_country`: ein Administrationsport wird aus einem neuen Land erreicht *(braucht `--flows` auf der Verbindung zum Internet)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein Computer aus einem Land, das sich seit 180 Tagen nicht mit dem Gerät verbunden hat (die 30-Tage-Liste
zeigt die üblichen Länder), schließt einen Handshake zu einem Anmelde-, Fernadministrations- oder VPN-Port ab, den ein Gerät dem
Internet anbietet (die Ports von `inbound_bruteforce`): So sehen gestohlene VPN- oder Remotedesktop-Zugangsdaten aus, wenn sie aus
dem Ausland genutzt werden. **Woher das Land kommt.** Aus dem Cache der Adressanreicherung, den die Konsole schon füllt; die Regel
liest nur diesen Cache und macht **keine eigene Abfrage**. Eine Adresse, die der Cache nicht zuordnen kann (oder kein Cache), wird
weder beurteilt noch gelernt. Höchstens 64 verschiedene (Gerät, Adresse)-Paare werden je Fenster gelesen. **Lernen.** Jedes Gerät
behält bis zu 6 Länder mit dem zuletzt gesehenen Tag (in seiner Baseline, sodass ein Neustart nichts vergisst); jede Sichtung
frischt den Tag auf, und ein seit 30 Tagen nicht gesehenes Land verlässt diese Liste. Dahinter liegt ein längeres Gedächtnis von
bis zu 8 Ländercodes mit dem zuletzt gesehenen Tag (180 Tage): Ein Land, das aus den sechs herausgefallen ist (Scanner-Rauschen
aus vielen Ländern) oder nach einer Pause zurückkehrt, ist nicht neu, solange es im längeren Gedächtnis ist, und ein Gerät, dessen
Sechser-Liste abgelaufen ist, wird nicht als neue Exposition behandelt, solange das längere Gedächtnis etwas enthält. Ein Netz,
dessen Land schon bekannt ist, kostet keinen weiteren Lesezugriff auf den Adresscache, sodass bekannte Scanner-Adressen die 64
Lesezugriffe eines Fensters nicht aufbrauchen können. Sie werden still gelernt, solange der Standort lernt, und immer bei einem
Gerät, das noch kein Land hält (eine neue Exposition ist Sache von `inbound_from_public`). Danach wird die erste Sichtung eines
Landes gemeldet und gelernt (zurückgenommen, wenn die Warnung verloren geht). Mit „Diesen Anbieter erlauben“ zugelassene Ports
sind ausgenommen. *Bewertung:*
60. *Wartezeit:* eine Warnung je Gerät und Land in 24 Stunden. Nicht nie still; der Überlastschutz darf sie pausieren. Verwenden
Sie `--rule-weight inbound_new_country=<weight>`. *Typischer Fehlalarm:* ein Kollege auf Reisen. *Untersuchen:* wer den Dienst
nutzen soll; das Anmeldeprotokoll des Kontos.

### `slow_scan`: ein langsamer Scan des internen Netzes *(braucht Ost-West-Erfassung oder einen Spiegelport)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein Gerät öffnet innerhalb eines UTC-Tages TCP-Verbindungen zu 50 oder mehr verschiedenen Geräten, wo es in
den letzten 14 Tagen nie mehr als 10 erreicht hat: die langsame Variante eines Scans, die `lan_scan` (zwei Minuten) verpasst.
**Was sie braucht.** Ost-West-Erfassung oder einen Spiegelport; nur Verbindungen, deren Öffner der TCP-Handshake bewiesen hat,
zählen. **Wie gezählt wird.** Je Quelle und Tag eine Menge von bis zu 64 Fingerabdrücken der Gegenstellen mit je sechzehn Bit
(exakt unter 64, darüber „64 oder mehr“), im Speicher, höchstens 4.000 Quellen. Der erste Tag, an dem ein Gerät 11 Gegenstellen
erreicht, wird in seine Baseline geschrieben (zwei Bytes); ein Gerät mit einem solchen Tag unter den vorherigen 14 ist von Natur
aus beschäftigt und wird nicht beurteilt, sodass ein Erkennungswerkzeug, das während der Lernzeit lief, gelernt ist und ein
Gerät, das jeden Tag scannt, einmal gemeldet wird. **Was sie nicht tut.** Sie beurteilt keine Server, Hypervisoren, Storage, NAS,
virtuellen Maschinen, Netzwerkgeräte, nicht den DENIS-Host, das Standard-Gateway oder Geräte mit dem Tag `admin-workstation`,
`monitoring` oder `backup` (jedes Überspringen wird in „warum es nicht gewarnt hat“ als ausgeschlossener Typ festgehalten) und
nichts, solange der Standort lernt. *Bewertung:* 55; 10 mehr ab 64 Geräten; 10 mehr auf einem IoT- oder Industriegerät.
*Wartezeit:* eine Warnung je Gerät in 24 Stunden. Nicht nie still; der Überlastschutz darf sie pausieren. Verwenden Sie
`--rule-weight slow_scan=<weight>`. *Typischer Fehlalarm:* ein neues Inventar- oder Backup-Werkzeug.
*Untersuchen:* was auf dem Gerät läuft.

### `cleartext_admin_use`: ein unverschlüsseltes Administrationsprotokoll wird genutzt *(braucht Ost-West-Erfassung oder einen Spiegelport)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein Gerät öffnet eine Telnet- (23), FTP- (21), rlogin/rsh/rexec- (512 bis 514) oder VNC-Sitzung (5900 bis
5903) zu einem anderen Gerät, und der Server antwortet mit Daten, zum ersten Mal, seit das Netz gelernt wurde. Diese Protokolle
senden Passwörter und Daten unverschlüsselt. Die Ports können unverschlüsseltes VNC nicht von VNC über einen verschlüsselten Kanal
unterscheiden, daher sagt die Regel „VNC“ und behauptet nie, ein Passwort sei gesehen worden. **Lernen.** Welches der vier ein
Gerät als Client genutzt hat, wird je Gerät gelernt (je ein Bit, in seiner Baseline), still, solange der Standort lernt; danach
wird die erste Nutzung eines Protokolls gemeldet und gelernt (zurückgenommen, wenn die Warnung verloren geht). Eine Verbindung,
die der Server nicht beantwortet hat oder deren Client der Handshake nicht bewiesen hat, ist keine Nutzung. *Bewertung:* 40; 10
weniger, wenn der Client ein Server oder ein IoT- oder Industriegerät ist oder der Server industriell (alte Geräte werden so
verwaltet: niedriger bewertet, nicht übersprungen). *Wartezeit:* eine Warnung je Gerät und Protokoll in 24 Stunden. Nicht nie
still; der Überlastschutz darf sie pausieren. Verwenden Sie `--rule-weight cleartext_admin_use=<weight>`. *Typischer Fehlalarm:*
ein altes Gerät, das nur Telnet spricht. *Untersuchen:* das Programm, das die Verbindung geöffnet hat; wechseln Sie, wo möglich,
zu SSH, SFTP oder einem verschlüsselten VNC.

### `protocol_on_unusual_port`: ein bekannter Dienst auf einem ungewöhnlichen Port *(braucht `--flows`)*
*Hinzugefügt in 4.8. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an (die Markierung „Neu in 4.8.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein Flow, dessen Protokoll DENIS **am Inhalt** als SSH, RDP, SMB, Telnet, FTP, MSSQL, Kerberos, LDAP oder
NFS erkannt hat, auf einem Port, der nicht der übliche dieses Protokolls ist: SSH auf 2222, RDP auf 4489, Telnet auf 2323. Die
üblichen Ports sind die registrierten (dokumentiert): SSH 22 und 830, RDP 3389, SMB 445 und 139, Telnet 23, FTP 21, MSSQL 1433,
Kerberos 88 und 464, LDAP 389 und 3268, NFS 2049. Der Port ist der Dienstport des Flows, der niedrigere seiner beiden Ports oder
der Port der Gegenstelle oder der Port des Geräts, wenn der TCP-Handshake zeigt, dass das Gerät darauf lauscht (siehe
`vpn_tunnel_start`), sodass eine Verbindung zwischen zwei hohen Ports ohne gesehenen Handshake einen von ihnen nennt. NFS auf
einem Port unter 1024 wird nie beurteilt: Ein Linux-NFS-Client bindet standardmäßig einen reservierten Quellport (`resvport`,
dokumentiert in nfs(5)), sodass dieser Port höchstwahrscheinlich der eigene des Clients ist, und der Flow-Datensatz behält den
anderen nicht (ein NFS-Server auf einem anderen reservierten Port wird daher nicht gemeldet). **Lernen.** Jedes Gerät lernt je
Protokoll (je ein Bit, in seiner Baseline), dass es auf einem ungewöhnlichen Port gesehen wurde: still, solange der Standort lernt
und eine Lernphase, nachdem diese Regeln zum ersten Mal seine Flows gesehen haben.
Danach wird das erste Mal, dass ein Protokoll auf einem ungewöhnlichen Port eines Geräts gesehen wird, einmal gemeldet und gelernt
(zurückgenommen, wenn die Warnung verloren geht); es wird für dieses Gerät und Protokoll nicht erneut gemeldet, egal welcher Port.
*Bewertung:* 35 (niedrig); +10, wenn das andere Ende im Internet ist; +10 auf einem Server, NAS, Industriegerät oder einem Gerät
auf Purdue-Ebene 3 oder darunter; höchstens 55 (mittel).
*Wartezeit:* eine Warnung je Gerät und Stunde; ein in dieser Stunde erstmals gesehenes Protokoll wird danach gemeldet. Nicht nie
still; der Überlastschutz darf sie pausieren. Verwenden Sie `--rule-weight protocol_on_unusual_port=<weight>`. Die Warnung nennt
das Gerät, das Protokoll, den Port und den üblichen, das andere Ende, die Richtung als Bytes in jede Richtung und sagt „recognised
by content“. *Typischer Fehlalarm:* ein Dienst, den ein Administrator absichtlich verlegt hat, und ein Datenbankserver mit
benannter Instanz (MSSQL wählt seinen eigenen Port); das erste Mal ist die einzige Warnung. *Untersuchen:* das Programm auf dem
Gerät, das auf diesem Port lauscht oder sich damit verbindet.

### `cleartext_protocol_in_use`: ein unverschlüsseltes Protokoll ist in Gebrauch *(braucht `--flows`)*
*Hinzugefügt in 4.8. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an.*

**Was sie erkennt.** Ein Flow, der **am Inhalt** als Telnet, FTP, POP3, IMAP oder SMTP erkannt wurde: Sitzungen, die
unverschlüsselt beginnen, sodass ein Name, ein Passwort oder eine Mail von jedem auf dem Weg gelesen werden kann. Es ist ein
Befund je Gerät, nicht eine Warnung je Flow: DENIS führt je Gerät und Protokoll eine kleine Strichliste (die Zahl der
Flow-Fenster, den ersten und letzten Zeitpunkt und eine Beispieladresse mit Port, höchstens 20.000 Strichlisten für den ganzen
Standort, die älteste fällt zuerst weg), und eine Warnung je Gerät in 24 Stunden nennt jedes unverschlüsselte Protokoll, das das
Gerät seit seiner letzten Warnung genutzt hat; die Strichliste beginnt dann von vorn. Die Strichliste liegt im Speicher: Nach
einem Neustart beginnt sie von vorn. Sie wird gezählt, solange der Standort lernt, aber nichts wird ausgelöst, bis die Lernphase
vorbei ist. *Bewertung:* 35 (niedrig); +10, wenn eine Sitzung mit einer Adresse im Internet war; 5 weniger auf einem Industrie-
oder IoT-Gerät (alte Geräte sind oft auf diese Protokolle beschränkt; niedriger bewertet, nicht verborgen); höchstens 45. **SMTP
allein** bewertet 15 (25 bei einer Adresse im Internet), unter der Mindestbewertung von 30 (geändert in 4.8.0): Mail zwischen
Servern auf Port 25 und Einlieferung auf 587 beginnen unverschlüsselt und werden normalerweise mit STARTTLS angehoben, was DENIS
nicht sehen kann, sodass ein Mailserver oder ein Drucker, der Scans per Mail verschickt, sonst jeden Tag eine Warnung bekäme. SMTP
wird weiterhin in der Strichliste gezählt und mit seiner Anzahl in der Warnung genannt, wenn das Gerät auch ein anderes
unverschlüsseltes Protokoll genutzt hat; ein Administrator, der die Mindestbewertung senkt, sieht SMTP allein wieder.
*Wartezeit:* 24 Stunden je Gerät. Nicht nie still; der Überlastschutz darf sie pausieren. Verwenden Sie
`--rule-weight cleartext_protocol_in_use=<weight>`.
**Was sie nicht sagen kann.** „Ohne TLS“ bedeutet, dass der *Anfang* der Sitzung unverschlüsselt war: Ein Flow, den DENIS als
FTP, POP3, IMAP oder SMTP erkannt hat, begann mit der eigenen Begrüßung dieses Protokolls, nicht mit einem TLS-Hello. Eine
Sitzung, die danach angehoben wird (STARTTLS, AUTH TLS), sieht am Anfang gleich aus, und DENIS kann die Anhebung nicht sehen; die
Warnung sagt das. **Vorerst ausgelassen:** SNMP v1 und v2c mit einer Community im Klartext: Der Flow-Datensatz trägt das
Protokoll, nicht die SNMP-Version, sodass eine v3-Sitzung noch nicht von einer Klartext-Community unterschieden werden kann.
*Typischer Fehlalarm:* ein Mailserver, der immer mit STARTTLS anhebt, und ein altes Gerät, das nur Telnet spricht. *Untersuchen:*
das Programm, das die Verbindung geöffnet hat; wechseln Sie zu SSH, SFTP oder der verschlüsselten Form der Mailprotokolle.
Die Regel `cleartext_admin_use` ist die ältere Regel für Telnet, FTP, rlogin und VNC **zwischen zwei lokalen Geräten**, nach Port;
die zwei lesen nicht denselben Verkehr.

### `risky_protocol_to_internet`: ein riskantes Protokoll mit dem Internet *(braucht `--flows`)*
*Hinzugefügt in 4.8. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an.*

**Was sie erkennt.** Ein Flow, der **am Inhalt** als SMB, NFS, MSSQL, Kerberos, LDAP, RDP, SSH, Telnet oder SNMP zwischen einem
Gerät und einer öffentlichen Adresse erkannt wurde. Die ersten fünf sind für das lokale Netz gemacht und sollten das Internet
nicht überqueren; RDP und SSH sind Administrationsprotokolle, die Menschen tatsächlich von außen nutzen, daher bewerten sie
niedriger. **NTP** wird nur bei einem Industriegerät oder einem Gerät auf Purdue-Ebene 3 oder darunter beurteilt, dessen Zeit von
innen kommen sollte; das NTP einer Workstation ist normal und wird nie beurteilt.
**Lernen.** Je Gerät und Protokoll nur beim ersten Mal (je ein Bit, in der Baseline), still gelernt, solange der Standort lernt;
danach wird die erste Nutzung gemeldet und gelernt (zurückgenommen, wenn die Warnung verloren geht); eine Warnung je Gerät in
sechs Stunden nennt jedes neue Protokoll. *Bewertung:* 50 für SMB, NFS, MSSQL, Kerberos, LDAP, Telnet und SNMP; 40 für RDP und
SSH; 45 für NTP eines Industriegeräts; +10 auf einem Server, NAS, Industriegerät oder einem Gerät auf Purdue-Ebene 3 oder
darunter; höchstens 60 (mittel). Ein Gerät mit dem Ruheprofil **Persönliches Gerät**, das nur SSH oder RDP genutzt hat, wird im
stillen Strom aufgezeichnet, nicht ausgelöst. Nicht nie still; der Überlastschutz darf sie pausieren. Verwenden Sie
`--rule-weight risky_protocol_to_internet=<weight>`.
**SNMP zwischen DENIS und den Geräten, die es verwaltet, ist nie ein Befund.** Das Gerät ist der DENIS-Host (sein Poller), oder
das andere Ende ist die Adresse eines Switches auf Ihrer SNMP-Liste (*Einstellungen* → Switches, mit oder ohne Port). Wenn diese
Liste nicht gelesen werden kann, wird ein SNMP-Flow in diesem Moment nicht beurteilt (nicht feststellbar, nie „nicht
verwaltet“). **Was der Datensatz nicht sagen kann:** welche Seite die Verbindung geöffnet hat. Ein Internet-Client, der einen
Dienst erreicht, den Sie absichtlich exponiert haben, sieht genauso aus wie das Gerät, das nach außen greift, daher kann diese
Regel einen exponierten SSH- oder RDP-Server einmal nennen; `inbound_from_public` ist die Regel für die eingehende Seite.
**Vorerst ausgelassen:** DNS (seit 4.11.0 am Inhalt erkannt, aber nicht beurteilt) und NTP anderer
als industrieller Geräte: Kein klares Signal sagt, welche anderen Geräte die Zeit- oder Namensserver des Internets nicht nutzen
sollten, und die Regel rät nicht.
*Typischer Fehlalarm:* eine Person, die aus der Ferne per RDP oder SSH arbeitet, ein Anbieter, der ein Gerät betreut.
*Untersuchen:* ob die Verbindung geplant ist; wenn nicht, schließen Sie den Port an der Firewall und sehen Sie sich das Gerät an.

### `syslog_login_failures`: per Syslog gemeldete Anmeldefehler *(braucht den Syslog-Empfang; Experimentell)*
*Hinzugefügt in 4.8. Empfohlen: Sie tut nichts, bis der Syslog-Empfang eingeschaltet und das Gerät als Absender gelistet ist.*

**Was sie erkennt.** Mindestens 10 Anmeldefehler (`syslog_login_failures_count`, höchstens 64), die die Erkenner des Syslog-Empfangs innerhalb von 5 Minuten (`syslog_login_failures_window_min`) für ein Gerät gelesen haben, nach der Empfangszeit von DENIS. *Bewertung:* 55 (mittel); 75 (hoch), wenn innerhalb des Fensters eine erfolgreiche Anmeldung von einer der fehlschlagenden Gegenadressen gemeldet wird (die Warnung sagt das): Mindestens 3 Fehler genau dieser Adresse gingen ihr voraus, oder, wo keine Adresse 3-mal scheiterte, so viele wie die aktivste hatte, oder (seit 4.10.1) ein Fehler von ihr, wenn der Name, der sich angemeldet hat, einer ist, den auch andere Adressen versucht hatten. Eine Zeile „message repeated N times“ zählt als N Fehler, höchstens für so viele, wie die Warnung braucht. *Wartezeit:* 30 Minuten je Gerät. Eine erfolgreiche Anmeldung von einer der fehlschlagenden Adressen, die nach der mittleren Warnung noch innerhalb des Fensters der Fehler gemeldet wird, löst die hohe Warnung einmal aus (`follows_earlier_alert: true`), auch innerhalb der Wartezeit. Die Belege enthalten die Meldungs-IDs (höchstens 20), die Anzahl, die erste und letzte Empfangszeit, die Gegenadressen (höchstens 8), wie viele Benutzernamen (`user_count`; die Namen selbst kommen nie in eine Warnung, ihre Zeilen zeigen sie, verborgen vor Tokens, dem MSP-Techniker und Rollen unterhalb der Einstellung, wie bei der RADIUS-Erfassung), den Transport und den Absendereintrag und `reported: true`. **Gemeldet, nicht beobachtet:** Der Absender hat es angegeben, und DENIS hat es nicht gesehen, sodass eine gefälschte oder falsche Zeile sie auslösen kann; sie ist **nie eine Quelle für eine automatische Aktion** (Regelreaktionen, automatische Durchsetzung und Autopilot verweigern sie mit dem Code `reported_evidence`; sie macht einen Vorfall nie hoch-konfident, also nie „Jetzt handeln“, welches Gewicht sie auch hat), welcher Transport auch immer, ein Client-Zertifikat eingeschlossen. Ein Mensch kann von der Warnung aus von Hand handeln. Nie aus einer einzelnen fehlgeschlagenen Anmeldung, einer nicht erkannten Zeile, dem Syslog-Schweregrad oder einer an kein Gerät gebundenen Zeile.

### `syslog_config_change`: eine per Syslog gemeldete Konfigurationsänderung *(braucht den Syslog-Empfang; Experimentell)*
*Hinzugefügt in 4.8. Standardmäßig nicht empfohlen: Sie wird zurückgehalten, bis ein Administrator sie annimmt (Konfigurationsarbeit ist oft geplant).*

**Was sie erkennt.** Eine Konfigurationsänderung, die die Erkenner des Syslog-Empfangs für ein Gerät lesen (`CONFIG_I` von Cisco
IOS und die protokollierte Befehlszeile, MikroTik, FortiGate). *Bewertung:* 35 (niedrig). *Wartezeit:* 30 Minuten je Gerät. Die
Warnung sagt „a named user“ und womit, wenn die Zeile das sagt, nie den Namen (ihre Zeilen zeigen ihn, nach derselben Regel) und
nie den Befehl (er wird nicht gespeichert). Gemeldet, nicht beobachtet, und nie eine Quelle einer automatischen Aktion, wie oben.

### `ai_service_first_use`: ein KI-Dienst wird zum ersten Mal genutzt *(braucht passives DNS oder die Erfassung von Servernamen)*
*Hinzugefügt in 4.8. Standardmäßig nicht empfohlen: Welches Gerät welchen KI-Dienst nutzt, ist Überwachung von Menschen bei der
Arbeit, daher wird die Regel bei einem Upgrade zurückgehalten und ist bei einer neuen Installation aus, bis ein Administrator sie
annimmt. Siehe [KI-Sichtbarkeit](ai-visibility.md).*

**Was sie erkennt.** Ein Gerät schlägt einen Namen eines KI-Dienstes aus der [Liste der KI-Dienste](ai-visibility.md#der-katalog)
nach (ChatGPT, Claude, Gemini, die KI-APIs und andere) oder sendet ihn als TLS-Servernamen, wenn die Erfassung der Namen auf der
Leitung eingeschaltet ist. Nur Listenzeilen, die ausschließlich KI führen, zählen: Ein Name, der mit anderer Nutzung geteilt wird
(`ai_only: false`, etwa der gemeinsame Host einer Suite), wird nie als KI-Nutzung gewertet; fügen Sie eine eigene Zeile hinzu,
wenn ein solcher Name beurteilt werden soll. Der DENIS-Host wird nie beurteilt, ebenso wenig die Abfragen eines lokalen
DNS-Servers (sie sind die seiner Clients). **Was geschieht, hängt von Ihrer Richtlinie je KI-Dienst ab** (je Dienst und optional
je Standort, `PUT /api/ai-services/policy`):

| Entscheidung | Was die Regel tut | Bewertung |
|---|---|---|
| **Erlaubt** | gezählt (gelernt), nie gemeldet | keine |
| **Nicht erlaubt** | einmal je Gerät und Dienst je Tag gemeldet, an jedem Nutzungstag, auch während der Standort lernt | 55 (mittel) |
| **Nicht geprüft** (der Standard) | still gelernt, solange der Standort lernt (und für die Lernzeit, nachdem passives DNS oder die Namen auf der Leitung zum ersten Mal gesehen wurden); danach wird die erste Nutzung je Gerät einmal gemeldet und gelernt | 40 (niedrig) |

*Wartezeit:* 24 Stunden je Gerät und Dienst. Das Gerät behält höchstens 32 gelernte Dienste (der älteste fällt zuerst weg).
**Belege:** das Gerät, der Dienst mit Anbieter und Art, die gesehenen Namen (höchstens fünf), wie jeder gesehen wurde (*Name aus
der eigenen DNS-Antwort des Geräts*, *TLS-Servername*), der erste und letzte Zeitpunkt und die Anzahl, die heute an den Dienst
gesendeten Bytes, wenn `upload_to_ai_service` sie gezählt hat, die Entscheidung und der Standort und was DENIS nicht sehen kann.
**Kein Benutzername** wird in die Warnung geschrieben: Warnungen erreichen API-Tokens und den MSP-Techniker, denen die
Identitätseinstellung Namen vorenthält; das Gerätefenster zeigt den Benutzer unter dieser Einstellung. Nicht nie still; der
Überlastschutz darf sie pausieren. Verwenden Sie `--rule-weight ai_service_first_use=<weight>`.
*Typischer Fehlalarm:* keiner im üblichen Sinn: Die Nutzung ist echt, die Frage ist, ob sie genehmigt ist. *Untersuchen:* fragen
Sie den Benutzer des Geräts; markieren Sie den Dienst in der Richtlinie als Erlaubt oder Nicht erlaubt.

### `upload_to_ai_service`: ein großer Upload zu einem KI-Dienst *(braucht `--flows` und passives DNS)*
*Hinzugefügt in 4.8. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an.*

**Was sie erkennt.** Ein Gerät sendet an einem Tag **20 MB** oder mehr (`ai_upload_mb`) an einen KI-Dienst der [Liste der KI-Dienste](ai-visibility.md). Der Dienst wird wie bei `upload_to_file_share` gefunden: Die eigenen passiven DNS-Antworten des Geräts benennen die Adresse, zu der der Flow ging, und dieser Name steht auf der Liste (Zeilen mit `ai_only: false` zählen nie). Ein Flow zu einer Adresse, die das Gerät nie nachgeschlagen hat, wird nicht beurteilt. Wenn dieselbe Adresse mehrere Namen bedient, entscheidet der **neueste Name**, der dem Gerät für die Adresse genannt wurde: Ist er kein KI-Dienst (zum Beispiel `www.googleapis.com` nach `generativelanguage.googleapis.com`), werden die Bytes nicht für den KI-Dienst gezählt; ist er einer, können die Bytes trotzdem zu einer anderen Website gehören, die das Gerät ebenfalls genutzt hat (beste Vermutung; die Warnung zeigt die Namen). Der Tag läuft 24 Stunden ab dem ersten gezählten Datensatz, in derselben begrenzten Tagestabelle wie `daily_upload_new_owner`. **Ihre Richtlinie je KI-Dienst:** Ein als **Erlaubt** markierter Dienst wird erst ab dem größeren Schwellenwert, **200 MB** (`ai_upload_big_mb`), gemeldet, weil ein genehmigter Chat-Dienst noch kein Grund ist, Hunderte Megabyte an ihn zu senden; setzen Sie `quiet_allowed_uploads` in der Richtlinie, um Uploads zu erlaubten Diensten nie zu melden. Die Schwellenwerte sind **beste Vermutung**: Messen Sie die normale Nutzung in Ihrem Netz und ändern Sie sie. **Welche Geräte:** dieselben wie bei `daily_upload_new_owner` (nicht Server, Hypervisoren, Storage, NAS, Netzwerkgeräte, der DENIS-Host und das Standard-Gateway; ein Server, der einen KI-Dienst aufruft, ist Sache von `ai_service_from_unusual_device`). **Lernen:** Ein Gerät, das während der Lernzeit den Schwellenwert oder mehr an einen KI-Dienst gesendet hat, ist ein regelmäßiger Vielnutzer und wird von dieser Regel nicht beurteilt, **außer** bei einem Dienst, den Ihre Richtlinie als **Nicht erlaubt** markiert: Der wird immer beurteilt, für jedes Gerät und auch während der Standort lernt (seit 4.10.1). *Bewertung:* 45 (niedrig); +10 ab 200 MB; +10 für einen als Nicht erlaubt markierten Dienst; +15 auf einem IoT- oder Industriegerät. *Wartezeit:* 24 Stunden je Gerät und Dienst. Die Warnung gibt den Dienst, die Bytes, wann der Tag begann, den Schwellenwert, die Namen und an, was DENIS nicht sehen kann (was gesendet wurde). Nicht nie still; der Überlastschutz darf sie pausieren. Verwenden Sie `--rule-weight upload_to_ai_service=<weight>`. *Typischer Fehlalarm:* eine Person, die ein langes Dokument oder eine Aufnahme für einen genehmigten Zweck hochlädt. *Untersuchen:* fragen Sie, was hochgeladen wurde.

### `ai_service_from_unusual_device`: ein KI-Dienst wird von einem Server oder Industriegerät genutzt *(braucht passives DNS oder die Erfassung von Servernamen)*
*Hinzugefügt in 4.8. Empfohlen: Sie beurteilt Geräte, nicht Menschen, und ist selten.*

**Was sie erkennt.** Ein Gerät eines Typs, der selten Grund hat, einen KI-Dienst aufzurufen, nutzt einen: ein Server,
Datenbankserver, Hypervisor, Speichersystem oder NAS, eine Kamera, ein Drucker, ein Industriegerät oder ein Gerät, das Sie auf
Purdue-Ebene 3 oder darunter eingeordnet haben. Malware hat KI-Dienste als Befehlskanal genutzt (ein KI-Modell, das die nächsten
Befehle schreiben soll; ein KI-Assistentendienst zum Weiterreichen von Nachrichten). Dieselben Namen und Ausschlüsse wie bei
`ai_service_first_use`. **Lernen:** je Gerät und Dienst, still gelernt, solange der Standort lernt (eine zuvor vorhandene
Integration wird nicht gemeldet); danach wird die erste Nutzung einmal gemeldet und gelernt (höchstens 32 Dienste je Gerät).
**Ihre Richtlinie je KI-Dienst bringt sie nicht zum Schweigen:** Erlaubt ist eine Entscheidung darüber, dass Menschen einen Dienst
nutzen, nicht darüber, dass ein Server oder eine Steuerung ihn aufruft. Solange diese Regel läuft, überlässt
`ai_service_first_use` ihr den nicht geprüften Dienst eines solchen Geräts (eine Warnung, nicht zwei). *Bewertung:* 60 (mittel);
+15 (hoch) für ein Industriegerät oder ein Gerät auf Purdue-Ebene 3 oder darunter. **Nie still für Industriegeräte:** „Das ist
normal“ und die Ruheprofile verbergen sie dort nie. *Wartezeit:* 24 Stunden je Gerät und Dienst. Verwenden Sie
`--rule-weight ai_service_from_unusual_device=<weight>`.
**Ein expliziter Web-Proxy (4.9, beste Vermutung, an einem echten Standort messen).** Eine Adresse, die **20 oder mehr
verschiedene TLS-Servernamen innerhalb von 10 Minuten** vorgelegt hat (vom ersten bis zum letzten Namen einschließlich gezählt),
wird für die nächste Stunde als expliziter Web-Proxy angesehen: Sie sendet die ClientHellos ihrer Benutzer, sodass die Namen deren
sind. Für eine solche Adresse wird die Warnung wie zuvor ausgelöst, einmal je KI-Dienstname (nicht einmal je Benutzer), und sagt
das: `explicit_proxy: true` in den Details und „looks like an explicit web proxy“ in der Zusammenfassung; die Bewertung ändert
sich nicht. Die Zählung wird nur im Speicher gehalten (höchstens 2.000 Adressen mit je 20 Namen, etwa 0,5 MB), sodass ein Neustart
neu zählt und eine bereits gemeldete Adresse gelernt bleibt. Nur TLS-Servernamen zählen (die DNS-Abfrage eines lokalen Resolvers
wird durch eine eigene Regel ausgeschlossen).
*Typischer Fehlalarm:* eine von Ihnen genehmigte Produktfunktion (ein Dokumentenserver, der zusammenfasst, eine Kamera mit
Cloud-Assistent).
*Untersuchen:* welches Programm auf dem Gerät die Verbindung hergestellt hat.

### `bittorrent_use`: BitTorrent wird im Netzwerk verwendet *(braucht `--flows`)*
*Hinzugefügt in 4.11. Aus, auch bei einer neuen Installation, bis Sie sie unter Regeln einschalten.*

**Was sie sieht.** Einen Flow zwischen einem Gerät und einer Adresse im Internet, dessen erste Pakete BitTorrent sind:
der Handshake zwischen Peers, eine Nachricht der DHT oder die erste Anfrage an einen UDP-Tracker ([wie es erkannt
wird](connection-protocols.md#bittorrent-4110)). Nur der Inhalt zählt, auf jedem Port; eine für BitTorrent übliche
Portnummer allein löst sie nie aus. Das Gerät selbst muss BitTorrent gesendet haben: Die Begrüßung eines Fremden zählt
nicht, auch dann nicht, wenn das TCP des Geräts oder die Fehlermeldung eines Webservers sie beantwortet hat. Die Seite
Datenverkehr zeigt eine solche Verbindung trotzdem als BitTorrent. Ein Agent muss auf 4.11.0 sein, um zu sagen, wer
gesendet hat.

**Was sie nicht sehen kann.** Verschlüsseltes BitTorrent, das die meisten Programme zwischen Peers nutzen, wenn sie
können, sieht wie zufällige Bytes aus und wird nie geraten. Die DHT und die Tracker sind nicht verschlüsselt, ein
Programm, das sie nutzt, wird also meist trotzdem gesehen (beste Vermutung). Keine Warnung heißt nicht, dass niemand
BitTorrent verwendet. Verkehr zwischen zweien Ihrer eigenen Geräte wird nicht beurteilt.

**Warnung.** Eine je Gerät in 24 Stunden, bei beliebig vielen Peers, auch über einen Neustart von DENIS hinweg.
*Bewertung:* 40 (niedrig). Sie lernt nichts. „Das ist normal“ stellt sie für ein Gerät still, und die
Überlastsicherung kann sie pausieren. Verwenden Sie `--rule-weight bittorrent_use=<weight>`.

**Keine automatische Aktion.** Ob BitTorrent erlaubt ist, ist eine Frage Ihrer Hausregeln. Keine Regelreaktion und
keine Autopilot-Stufe handelt auf diese Warnung hin (die Ablehnung hat den Code `house_rule`), welches Gewicht sie
auch hat, und sie wird nie Teil eines Vorfalls. Eine Person kann *Reagieren* am Gerät weiterhin nutzen.

*Typischer Fehlalarm:* ein Programm, das BitTorrent für eigene Downloads nutzt (Linux-Images, manche Spiele und
Updater). *Untersuchen:* welches Programm es ist und ob Ihre Regeln es erlauben.

### `quiet_target_touched`: eine Anfrage nach einem stillen Ziel *(experimentell)*
*Hinzugefügt in 4.11. Standardmäßig nicht empfohlen: Sie wird zurückgehalten, bis ein Administrator sie annimmt, und
sie tut nichts, bevor jemand stille Ziele einschaltet und eines benennt.*

[Stille Ziele](quiet-targets.md) erklärt die ganze Funktion.

**Was sie erkennt.** Sie benennen eine Adresse, die kein Gerät hat, oder einen Port eines Geräts, den nichts verwenden
sollte. DENIS beantwortet dafür nichts und ändert nichts; es bemerkt eine Anfrage. Drei Dinge lassen sich sehen: Nach
der Adresse wurde **gefragt** (eine ARP-Anfrage oder eine IPv6 Neighbour Solicitation, 40, niedrig), eine Verbindung
zum Port wurde **versucht** (50, mittel), eine Verbindung zum Port wurde **angenommen** (60, mittel). Die Bewertung
erreicht nie „hoch“, welches Gewicht Sie der Regel auch geben. *Wartezeit:* höchstens fünf Warnungen je Ziel und
Stunde, eine je Absender, und höchstens zwanzig je Stunde insgesamt; weitere Anfragen werden gezählt. **Wer sie
gesendet hat, ist nicht sicher bekannt:** Eine Absenderadresse kann jeder setzen, der den Frame sendet, die Warnung
sagt also, welches Gerät die Anfrage nannte, nie, dass dieses Gerät es war. Deshalb ist sie **nie die Quelle einer
automatischen Aktion** (Regelreaktionen und Autopilot lehnen sie mit dem Code `unattributed_evidence` ab), und sie ist
nie Mitglied eines Vorfalls: Ein Vorfall desselben Geräts zeigt sie unter *Außerdem gesehen*, sie ändert die
Einstufung nicht, und den Vorfall zu schließen schließt die Warnung nicht. Gemeldet wird sie trotzdem sofort: Ein
Kanal, der nur wichtige Warnungen sendet, sendet sie. Verwenden Sie `--rule-weight quiet_target_touched=<weight>`.
*Typischer Fehlalarm:* ein Inventarisierungs- oder Überwachungswerkzeug, das nach Geräten sucht, oder eine vertippte
Adresse. *Untersuchen:* was das genannte Gerät zu der Zeit tat und von welchem Switch-Port die Anfrage kam.

### `llmnr_nbns_responder`: ein Gerät beantwortet Namensanfragen für fremde Namen *(braucht `--flows`; nur IPv4; Experimentell)*
*Hinzugefügt in 4.4. Empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet mit der Markierung „Neu in 4.4.0“ an, und Sie schalten sie mit ihrem Schalter ein; bei einer neuen Installation ist sie ein.*

**Was sie erkennt.** Ein Gerät beantwortet innerhalb von fünf Minuten LLMNR- (UDP 5355) oder NetBIOS-Namensdienst-Anfragen (UDP
137) für fünf oder mehr verschiedene Namen, von denen keiner sein eigener ist. Windows-Computer, die einen Namen nicht per DNS
auflösen können, fragen die ganze Verbindung und glauben der ersten Antwort; ein Werkzeug wie Responder beantwortet jede Frage mit
seiner eigenen Adresse, sodass der fragende Computer ihm seinen Benutzernamen und Passwort-Hash sendet. Ein echter Computer
antwortet nur für sich selbst. **Was sie braucht.** Verkehrsanalyse (`--flows`) auf einer Verbindung, die die Anfragen führt (ein
Spiegelport oder das Segment selbst); eine einfache Erkennungserfassung sieht diese Ports nicht. Nur IPv4: Die IPv6-Form von LLMNR
(`ff02::1:3`) wird nicht gelesen. **Wie sie funktioniert.** Der Erfassungsthread liest nur die *Antwort* einer Namensanfrage und
den Namen, für den sie antwortet (keine Adresse, keine Nutzdaten werden behalten), und behält höchstens 32 Namen je Gerät je
5 Sekunden; das Inventar reiht sie als Anspruch ein, wenn sich der Name ändert. Der Detektor behält je antwortendem Gerät bis zu 8
Fingerabdrücke der im 5-Minuten-Fenster beantworteten Namen, höchstens 4.000 Geräte. Namen, unter denen das Gerät registriert ist,
zählen nicht. **Was sie nicht tut.** Sie beurteilt nicht den DENIS-Host, als Domänencontroller, DNS-Server, DHCP-Server oder
WINS-Server typisierte Geräte (ein Namensserver antwortet konstruktionsbedingt), kein Gerät, das schon während der Lernzeit für so
viele Namen geantwortet hat (in seiner Baseline festgehalten), und nichts, solange der Standort lernt (jedes Überspringen wird in
„warum es nicht gewarnt hat“ festgehalten). *Bewertung:* 75; 10 mehr, wenn die Namen `wpad` oder `isatap` enthalten.
*Wartezeit:* eine Warnung je Gerät in 24 Stunden. **Nie still und nie pausiert**: Nichts außer dem Ausschalten der Regel verbirgt
sie, und ein Gerät, das für viele Namen antworten muss (ein WINS-Server), wird behandelt, indem man ihm den Typ „WINS-Server“
gibt. Verwenden Sie `--rule-weight llmnr_nbns_responder=<weight>`.
*Typischer Fehlalarm:* ein WINS- oder alter Dateiserver, der für viele Namen antwortet und während der Lernzeit von DENIS nicht im
Netz war; geben Sie ihm den Typ „WINS-Server“ oder verwenden Sie „Das ist normal“. *Untersuchen:* das Gerät in der Warnung:
Trennen Sie es, finden Sie das Programm, ändern Sie dann die Passwörter der Benutzer, die in den letzten Stunden aktiv waren, und
schalten Sie die LLMNR- und NetBIOS-Namensauflösung auf Ihren Computern aus (Gruppenrichtlinie). *Belege:* Die Nachrichtenformate
sind dokumentiert (RFC 4795, RFC 1002); die Pakete des Werkzeugs Responder wurden aus seinem veröffentlichten Verhalten
nachgebildet, nicht von einem laufenden Werkzeug aufgezeichnet (beste Vermutung).

### `ot_time_source_changed`: ein Industriegerät bezieht seine Zeit aus einer neuen Quelle *(braucht Ost-West-Erfassung, `--flows` oder den IEC-104-Decoder; Experimentell)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Ein Industriegerät (als solches typisiert oder an Hersteller und Protokollen erkannt) bezieht seine Zeit aus einer Quelle, die es zuvor nicht genutzt hat. Eine verstellte Uhr zerstört die Zuordnung von Protokollen und die Bedeutung von Ereignisfolgeaufzeichnungen. **Belege.** Drei Arten: ein NTP-Austausch (UDP-Port 123) zwischen dem Gerät und einem anderen Gerät in den Ost-West-Datensätzen (die Quelle ist das andere Gerät; welche Seite gefragt hat, ist eine Vermutung aus den Ports, weil UDP keinen Handshake hat, daher beurteilt die Regel die Client-Seite des Datensatzes, wenn diese Seite industriell ist: beste Vermutung); ein NTP-Flow vom Gerät zu einer Adresse außerhalb Ihres Netzes (IPv4, eine Quelle je /24, der NTP Pool ist eine Quelle, welcher seiner Server auch antwortet, wenn DENIS die Abfrage des Pool-Namens durch das Gerät in den letzten 24 Stunden gesehen hat, sonst ist jedes neue /24 eine neue Quelle; aus den Flow-Datensätzen); und ein Uhrensynchronisationsbefehl nach IEC 60870-5-104 (Typ 103) an eine Unterstation (die steuernde Station, die ihn gesendet hat, ist die Quelle). **Lernen.** Je Gerät bis zu vier Quell-Fingerabdrücke (je 4 Bytes) in seiner Baseline, still gelernt, solange der Standort lernt und für die Decoder-Schonfrist des Protokolls; ein Gerät ohne gelernte Quelle lernt auch danach seine erste still, weil es nichts zum Vergleichen gibt. Danach wird eine nicht auf der Liste stehende Quelle gemeldet und gelernt (zurückgenommen, wenn die Warnung verloren geht); eine fünfte Quelle verdrängt die am längsten nicht genutzte. *Bewertung:* 45; 15 mehr für eine Quelle außerhalb Ihres Netzes; 10 mehr für ein als hoch oder kritisch eingestuftes Gerät. *Wartezeit:* eine Warnung je Gerät in 24 Stunden. Unter der Mindestbewertung (eine neu gestartete Lernphase) wird die neue Quelle gelernt und einmal mitgeteilt und daher als Info-Ereignis gespeichert, ohne Wartezeit. Nicht nie still; der Überlastschutz darf sie mit der industriellen Zustimmung pausieren. Verwenden Sie `--rule-weight ot_time_source_changed=<weight>`. *Typischer Fehlalarm:* ein ersetzter Zeitserver oder ein neuer SCADA-Master. *Untersuchen:* wer den Zeitserver geändert hat; halten Sie die Zeitquelle in Ihrem eigenen Netz.

### `ot_register_range`: ein Modbus-Schreibzugriff außerhalb der üblichen Register *(braucht die industriellen Decoder; Experimentell)*
*Hinzugefügt in 4.4. Standardmäßig nicht empfohlen: bei einer aktualisierten Installation kommt sie ausgeschaltet an, und bei einer neuen ist sie ebenfalls aus (die Markierung „Neu in 4.4.0“ auf der Seite Regeln).*

**Was sie erkennt.** Eine Modbus/TCP-Schreibanfrage adressiert Register, in die der Pfad (Client, Server, Port) während der
Lernzeit von DENIS nie geschrieben hat. **Was sich im Decoder geändert hat.** Der Modbus-Decoder liest jetzt die Startadresse und
die Anzahl einer Schreibanfrage (Funktionen 5, 6, 15, 16, 22 und 23), und das Konversationsfenster trägt sie als höchstens vier
zusammengeführte Intervalle (ein Klassifizierungsfeld des Konversationsdatensatzes; sonst wird von der Anfrage nichts behalten,
und ein Lesezugriff trägt keine). **Lernen.** Je Pfad bis zu vier Intervalle (16 Bytes) im Speicher und im Einstellungsspeicher
(bis zu 10.000 Pfade; bei voller Zuordnung fällt der am längsten untätige Pfad nach einem Tag weg, sonst wird ein neuer Pfad nicht
verfolgt, und die Ablehnung wird gezählt), still zusammengeführt, solange der Pfad nicht ausgereift ist. Ein Pfad, der während der
Lernzeit nie geschrieben hat, lernt sein erstes Intervall still (ein nur lesender Pfad, der zu schreiben beginnt, ist Sache von
`ot_write_escalation`). Ein Schreibzugriff, der ein gelerntes Intervall überlappt, liegt innerhalb, auch wenn er darüber
hinausreicht; ein Intervall, das nicht mehr passte, wurde mit seinem nächsten Nachbarn zusammengeführt, was einen Schreibzugriff
nur verbergen kann. Das Intervall wird gelernt, wenn die Warnung ausgelöst wird (zurückgenommen, wenn die Warnung verloren geht).
*Bewertung:* 55; 10 mehr, wenn der Schreibzugriff 100 Register oder mehr über das nächstgelegene gelernte hinausgeht; 10 mehr, wenn
der Schreibende keine Engineering- oder Bedienstation ist. *Wartezeit:* eine Warnung je Pfad in 24 Stunden. Nicht nie still; der
Überlastschutz darf sie mit der industriellen Zustimmung pausieren. Verwenden Sie `--rule-weight ot_register_range=<weight>`. Nur
Modbus: Coils und Register teilen sich hier einen Nummernraum, und andere Protokolle adressieren Speicher auf Weisen, die eigene
Leser brauchen. *Typischer Fehlalarm:* ein neuer Sollwert nach einer Programmänderung.
*Untersuchen:* fragen Sie den Integrator; sehen Sie sich die Werte der Steuerung an.

### Ihre eigenen Regeln: IT-Regeln und OT-Regeln

Außer den eingebauten Regeln schreiben Administratoren auf der Seite Regeln **eigene Regeln**, in der einen Karte **Ihre Regeln**
(zuerst auf der Seite, mit einem Menü **+ Neue Regel**; solange es keine gibt, bietet sie die gängigen Vorlagen an; jede Regel
trägt eine Markierung *IT-Regel*, *OT-Regel* oder *Mehrere Bedingungen* und wird **eingeschaltet** gespeichert, sofern Sie sie
nicht im Editor mit **Regel ist eingeschaltet** ausschalten). Es gibt zwei Arten. Eine **IT-Regel** (ID `it_watch`) beobachtet,
wenn ein Gerät mit einer Adresse außerhalb Ihrer Netze spricht. Eine **OT-Regel** (ID `ot_command_watch`) beobachtet
Industriebefehle wie Stopp, Start oder Schreiben. (Vor 4.1 hießen sie Netzwerküberwachungen und OT-Befehlsüberwachungen. Nur die
Wörter haben sich geändert: Die IDs, die Einstellungen, die API-Felder und was an andere Werkzeuge gesendet wird, sind gleich, und
eine vor dem Update ausgelöste Warnung behält ihre alte Formulierung.)

**+ Neue IT-Regel**, **+ Neue OT-Regel** und das Menü **+ Neue Regel** öffnen einen Dialog, mit dem auch eine gespeicherte Regel
bearbeitet wird. Er liest sich wie ein Satz:

* **Zuerst Vorlagen.** Eine neue Regel beginnt auf einem Bildschirm mit den fünf häufigsten Vorlagen (ein Link zeigt den Rest),
  *Von vorn beginnen* und bei IT-Regeln, wenn der KI-Regelassistent eingeschaltet ist, *Beschreiben, KI entwirft*. Eine Vorlage
  füllt nur den Satz aus; jeder Teil davon kann vor dem Speichern geändert werden.
* **Ein Satz, der sich selbst neu schreibt.** „Melden, wenn jedes Gerät mit dem Internet über Port 3389, 22 per beliebigem
  Protokoll spricht, Bewertung 60, höchstens einmal je Gerät und Adresse alle 30 Minuten.“ Er bleibt beim Scrollen sichtbar, und
  was noch fehlt, ist rot markiert.
* **Drei nummerierte Abschnitte:** welche Geräte (oder welches Ziel), was passiert (oder welcher Befehl), dann die Bewertung, wie
  oft wiederholt wird, und der Name. Der Name wird aus dem Satz vorgeschlagen. Felder, die die meisten Regeln nicht brauchen
  (Geräte, für die die Regel nie gilt, eine Datenmenge, pausiert starten), liegen hinter *mehr*. Auf dem Telefon ist jeweils ein
  Abschnitt offen.
* **Was diese Regel getan hätte.** Die Geräte, die die Regel gerade abdeckt, und was sie in den letzten 7 Tagen ausgelöst hätte.
  Bei einer IT-Regel ist diese Zahl eine **Schätzung**: DENIS führt keinen Verlauf jedes Flows, nur die Ziele und Ports, die jedes
  Gerät gelernt hat, sodass ein Ziel, mit dem das Gerät gesprochen hat, einmal zählt. Bei einer OT-Regel wird sie aus den
  industriellen Pfaden gezählt, die DENIS dekodiert hat, die Befehle wie aufgezeichnet. Eine heute gespeicherte Regel zählt erst
  von jetzt an.
* **Fehler direkt am Feld.** Ein Port, der keine Zahl von 1 bis 65535 ist, eine Adresse, die keine Adresse und kein Netz ist, ein
  leerer Name, eine Regel, die auf jeden Flow passen würde: Jedes wird an seiner Stelle markiert, und *Regel speichern* bleibt
  gesperrt (der Tooltip sagt warum), bis es behoben ist.
* **Rückgängig.** Nach dem Speichern bleibt 20 Sekunden lang eine Meldung mit **Rückgängig**: Eine neue Regel wird entfernt, eine bearbeitete kehrt zum vorherigen Stand zurück. Die Reaktion der Regel ist eine eigene Einstellung: Wurde sie im selben Speichern geändert, bleibt sie wie gesetzt, und die Meldung sagt das (seit 4.10.1).

Die beiden Arten sind unten mit ihren IDs beschrieben.

<a id="it_watch-your-own-network-watches-needs---flows"></a>
### `it_watch`: Ihre IT-Regeln *(braucht `--flows`)*

*Regeln* → **Ihre Regeln** (Administratoren): Lassen Sie sich melden, wenn von Ihnen gewählte Geräte mit Adressen oder Ports
sprechen, die Sie nicht erlaubt haben. Eine IT-Regel ist ein Satz von Bedingungen; Verkehr passt, wenn er **alle** gesetzten
Bedingungen erfüllt:

* **Geräte**: für diese Geräte (ein Gerät, ein Gerätetyp, ein Tag, ein Netz, eine Purdue-Ebene, ein Wert der „Zone / Zelle“
  im Register oder ein Standort; leer bedeutet jedes Gerät), und **nie für** die, die Sie auflisten (ein Rekorder, der
  berechtigt mit allem spricht). Dieselbe Auswahl, die die Mitglieder einer Zone bieten, mit derselben Bedeutung. Ein *Netz* ist
  hier die Adresse, die das Gerät **jetzt** hat (nur IPv4): Bekommt das Gerät eine neue Adresse, folgt die Regel dem Gerät,
  nicht der alten Adresse.
  Ausnahmen („Stummschalten“) bieten nur ein Gerät, einen Typ, ein Tag oder ein Netz.
  Eine Geräteliste darf auch eine **Zone** nennen (eine, die Sie im Reiter Zonen angelegt haben). Das ist eine andere Art von
  Subjekt als die anderen: Die Regel **folgt der Zone**, sodass ein Gerät, das der Zone beitritt (sein Tag, Registerfeld, seine
  Purdue-Ebene, Adresse oder sein erkannter Typ ändert sich), ab dann abgedeckt ist, und eines, das sie verlässt, nicht mehr,
  ohne Änderung an der Regel. Geräte, die nur durch ihre Adresse oder einen erkannten Gerätetyp in der Zone sind, zählen auch;
  die Vorschau markiert, wie viele. Weil eine IT-Regel nur den Verkehr eines Geräts zu Adressen **außerhalb** Ihrer Netze
  sieht, bedeutet eine Zone hier „der Verkehr dieser Geräte nach außen“, nie Verkehr innerhalb der Zone (dafür verwenden Sie
  eine Zonenrichtlinie). Wird die Zone gelöscht (die Konsole verweigert das Löschen einer, der eine Regel folgt, aber eine
  wiederhergestellte Sicherung oder eine bearbeitete Datenbank kann es trotzdem), wird die Regel **ausgesetzt**: Sie passt auf
  nichts, nicht einmal auf die Geräte, die sie anders nennt, und ihre Karte sagt das, bis Sie die Zone aus ihr entfernen oder
  die Zone wiederherstellen. Eine IT-Regel wird durch eine fehlende Zone nie erweitert. Siehe
  [Zonen und Richtlinien](segmentation.md#eine-zone-als-subjekt-einer-regel).
* **Protokoll**: beliebig, TCP, UDP oder ICMP.
* **Ports**: beliebig, *nur diese* oder *beliebig außer diesen*.
* **Adressen**: beliebig, *nur diese* oder *beliebig außer diesen*. Ein Eintrag ist ein Netz wie `10.0.5.0/24`, eine einzelne
  Adresse oder eines von zwei Wörtern: `public` (das Internet) und `private` (das lokale Netz: 10/8, 172.16/12, 192.168/16,
  Link-Local und 100.64/10). Multicast und Broadcast sind keines von beiden.
* **Datenmenge**: nur, wenn mindestens so viele kB in einem 10-Sekunden-Fenster bewegt wurden.

*Nur* ergibt eine Sperrliste („bei RDP oder SSH ins Internet melden“), *außer* ergibt eine Positivliste für Verkehr zu Adressen
**außerhalb** der Netze, die DENIS überwacht („ein Gerät darf das Internet nur auf Port 443 erreichen, alles andere warnt“).
Eine IT-Regel sieht immer nur einen Flow – ein Gerät, das mit einer Adresse außerhalb der überwachten Subnetze spricht – sodass
„Kameras dürfen mit dem Rekorder sprechen, sonst nichts“ **nicht** dies ist; wenn der Rekorder auch eines von DENIS’ eigenen
Geräten ist, ist dieser Verkehr lokal zu lokal, und eine IT-Regel sieht ihn überhaupt nicht. Für diesen Fall verwenden Sie
stattdessen eine **Zone oder Richtlinie** (Reiter Zonen → *Positivlisten-Richtlinie*), die über allen beobachteten Verkehr
beurteilt wird, auch zwischen Ihren eigenen Geräten. Die Ansicht **Richtlinien** des Reiters Zonen listet Ihre IT- und OT-Regeln
neben diesen Richtlinien (nur lesbar, mit einem Link zurück auf diese Seite).
Fertige Ausgangspunkte stehen im Formular (Geräte, die mit dem Internet sprechen, Fernzugriff, der die Grenze überquert, alles
außer DNS/Web/Zeit ins Internet, Mail direkt von einem Gerät versendet, große Übertragungen, Geräte, die das lokale Netz
erreichen). Die Warnung nennt die Regel, das Gerät, das Ziel, den Port und die Menge und trägt die Bewertung, die Sie gewählt
haben (1–100). Eine Warnung je Gerät, Adresse und Port je Wartezeit (1–1440 Minuten). Wie OT-Regeln lösen IT-Regeln **auch
während der Lernphase aus** (Sie haben danach gefragt), und das **Gewicht** der Regel skaliert alle davon oder schaltet sie bei 0
aus. Gesehen wird nur, was durch die überwachte Schnittstelle hinaus- oder hineingeht, stellen Sie den Collector also dorthin, wo
der Verkehr ist. Bis zu 500 IT-Regeln.

**Wen deckt diese Regel ab?** Die Schaltfläche **Zeigen, wen das abdeckt** im Regelformular und **Wen deckt das ab?** bei jeder
gespeicherten Regel (Administratoren) listen die Geräte, um die es der Regel *gerade jetzt* geht, aufgeteilt in die von einer
Zone abgedeckten und die von den anderen Subjekten abgedeckten, mit den Zonen, die sie nennt, und wie viele Geräte jede enthält;
nichts wird geschrieben. Sie verwendet denselben Abgleich wie der Warnungsweg und kann daher nicht von dem abweichen, was warnen
wird. Es ist eine Momentaufnahme: Sehen Sie nach dem Ändern einer Zone erneut nach. Die Warnung einer Regel, die über eine Zone
gepasst hat, hält fest, wie die Zone in diesem Moment aufgelöst wurde (Zone, Revision, wie das Gerät eingeordnet war, der
Segmentierungs-Schnappschuss), in der Warnung als **Zone zum Zeitpunkt der Warnung** gezeigt.

#### Fünf durchgerechnete Beispiele

Jedes davon ist eine IT-Regel, hinzugefügt über *Regeln* → **Ihre Regeln** → **+ Neue Regel** → **IT-Regel**. Alle brauchen, dass
`--flows` (Verkehrsanalyse) tatsächlich läuft – die Seite sagt Ihnen offen, wenn es nicht so ist.

1. **„Spricht dieses Gerät mit anderen Geräten im Netz, obwohl es das nicht sollte?“** – ein IoT-Gadget, ein Smart-TV, ein
   Ausweisleser: Geben Sie ihm ein Gerät oder Tag, setzen Sie **Adressen** auf *beliebig außer diesen* und listen Sie `private`
   (das lokale Netz). Alles, was es ins Internet sagt, wird ignoriert; jedes lokale Gerät, das es erreicht – ein Laptop, ein
   Server, ein anderes Gadget, mit dem es nichts zu tun hat –, warnt. Um auch zu markieren, wenn es das Internet erreicht, fügen
   Sie eine zweite IT-Regel mit **Adressen** auf *nur diese* → `public` hinzu.
2. **Ein Drucker oder NAS, das immer nur mit einer Sache sprechen sollte** – setzen Sie **Geräte** auf den Drucker, **Adressen**
   auf *beliebig außer diesen* und listen Sie den einen Server, mit dem er berechtigt spricht (etwa `10.0.5.10`), plus
   `private`, wenn er auch das lokale Netz zur Erkennung braucht. Alles andere, was er erreicht, warnt: genau das Muster der
   Positivliste, auf eine einzige Adresse statt auf das ganze LAN verschärft.
3. **Kameras dürfen nie das Internet erreichen** – **Geräte**: der Typ `camera` (oder ein Tag, wenn Sie stattdessen eines
   verwenden).
   **Adressen**: *nur diese* → `public`. Das ist eine der fertigen Vorlagen, unverändert.
4. **Das Gastnetz darf keine internen Server erreichen** – **Geräte**: das Gast-Subnetz als Netz (`10.30.0.0/24`).
   **Adressen**: *nur diese* → `private`. Kombinieren Sie es mit **Ports** *nur diese* `139, 445, 3389` (SMB/RDP), wenn „das
   interne Netz überhaupt erreichen“ zu weit gefasst ist und Sie sich nur für bestimmte Dienste interessieren.
5. **Eine Admin-Workstation sollte nicht selbst Fernadministration nach außen betreiben** – **Geräte**: diese eine Workstation
   (oder ein Tag wie `no-outbound-admin`). **Ports**: *nur diese* → `22, 3389, 5900`. **Adressen**: als *beliebig* belassen (oder
   auf `public` einschränken, wenn internes RDP/SSH von ihr erwartet wird und nur nach außen zählt). Das fängt ein, dass die
   Workstation selbst benutzt wird, um irgendwohin zu greifen, wohin sie normalerweise nicht würde, nicht nur, dass sie erreicht
   wird.

Die Regeln im **Außer**-Stil (1, 2) sind die, die man zuerst lernen sollte: Statt jedes schlechte Ziel aufzulisten (die Sie nicht
im Voraus kennen können), listen Sie die *wenigen guten* und lassen die Regel alles andere abfangen.

<a id="custom_rule-your-rules-with-several-conditions"></a>
### `custom_rule`: Ihre Regeln mit mehreren Bedingungen

Eine IT-Regel betrachtet Verkehr ins Internet und eine OT-Regel industrielle Befehle, und jede ist eine flache Liste von Bedingungen, die alle gelten müssen. Eine **Regel** im zweiten Modell (Format `denis.rule/1`) kann mehr sagen, zu fünf Arten von Belegen, und wird genauso beurteilt wie jede eingebaute Regel: Ihre Wirkung auf vergangene Warnungen kann berechnet werden, bevor sie geändert wird (*Was würde das ändern?*), und *Warum gewarnt wurde und warum nicht* erklärt sie. Regeln dieser Art werden auf der Seite Regeln (**+ Neue Regel**, dann **Regel mit mehreren Bedingungen**, Administratoren) oder über die API und die Regeldatei (unten) geschrieben; ihre Warnungen erscheinen wie jede andere Warnung. Der Editor ist ein Satz, der zugleich das Formular ist: Sie wählen, was beobachtet wird, fügen Bedingungen (jede nur für diese Art von Belegen gültig) in Gruppen *alle von*, *eines von*, *keines von* oder *nicht alle von* hinzu (eine Gruppenebene innerhalb der Regel, höchstens 12 Bedingungen) und sagen, wie ernst ein Treffer ist, wie oft er sich wiederholen darf und ob er nur beim ersten Mal zählt. Während Sie schreiben, prüft DENIS die Regel, zeigt ihre Kosten (günstig, mäßig oder teuer, in Worten) und was sie in den letzten 7 Tagen getan hätte (gezählt bei industriellen, Ost-West- und Namensregeln, geschätzt bei Flows und bei jeder Regel mit einer Bedingung zu einer Menge oder zu industriellen Befehlen; bei eingehenden Verbindungen und Regeln mit einer Zählung oder Abfolge ist die Vorschau nicht verfügbar). Speichern bleibt gesperrt, bis die Regel gültig ist, und eine Ablehnung wird in einem Satz gesagt. Eine neue Regel wird **eingeschaltet gespeichert**; der Schalter **Regel ist eingeschaltet** im Abschnitt *Dann* des Editors speichert sie stattdessen aus (gelistet, urteilt nichts, bis Sie sie einschalten). Die älteren IT- und OT-Regeln kann man in der neuen Form ansehen, nur lesbar: *In der neuen Form anzeigen* in den Details ihrer Zeile. Die Warnungen aller solcher Regeln sind eine Art `custom_rule`; jede Warnung nennt ihre Regel, und Zählungen und Beurteilungen werden je Regel als `custom_rule:<id>` geführt. Die IT- und OT-Regeln oben sind unverändert und laufen wie zuvor; sie können im selben Modell gelesen werden (`GET /api/rules/v2` zeigt sie, nur lesbar), und ihre Umwandlung ist exakt.

![Der Regeleditor: die Regel in einem Satz, die Bedingungen und was die Regel in den letzten sieben Tagen getan hätte](../../docs/img/rule-editor.png)

**Was eine Regel liest (`source`):**

| Quelle | Belege | Das Gerät, um das es in der Warnung geht (`subject`) | Die Gegenseite (`peer`) |
| --- | --- | --- | --- |
| `flow` | Verkehr eines überwachten Geräts zu einer Adresse außerhalb Ihrer Netze (`--flows`) | das Gerät | die entfernte Adresse |
| `edge` | eine Verbindung zwischen zwei überwachten Geräten, deren Client der Handshake bewiesen hat (Ost-West-Erfassung oder ein Spiegelport) | das Gerät, das sie geöffnet hat | das Gerät, das geantwortet hat |
| `ot` | dekodierte industrielle Konversationen | das Gerät, das die Befehle erhält | der Absender |
| `dns` | Namen, die ein Gerät nachgeschlagen hat (passives DNS) | das Gerät, das gefragt hat | (keine) |
| `inbound` | abgeschlossene Verbindungen von einer öffentlichen Adresse zu einem überwachten Gerät (`--flows` auf der Verbindung zum Internet) | das Gerät, das geantwortet hat | die entfernte Adresse |

**Bedingungen** werden als *alle von* / *eines von* mit *nicht* gruppiert, eine Verschachtelungsebene, höchstens 12 Bedingungen
und 200 Einträge in einer Liste. Eine Bedingung ist ein Feld und seine Werte:

* das Gerät: `subject` (Geräte, Typen, Tags, Netze, Zonen, Purdue-Ebenen), `subject_type`, `subject_vendor`, `criticality`; und bei `edge` und `ot` das andere Gerät: `peer`, `peer_type`, `peer_vendor`, `peer_criticality`. Ein Gerät, dessen Hersteller DENIS nicht kennt, hat keines der Wörter einer Herstellerbedingung, sodass *der Hersteller ist nicht Siemens* auch für es zutrifft: Fügen Sie eine Bedingung zum Typ hinzu, wenn solche Geräte außen vor bleiben sollen;
* der Verkehr: `proto` (tcp, udp, icmp), `port`, `bytes_kb` (mindestens), und bei `flow` und `inbound` die Adresse: `remote`
  (`private`, `public`, eine Adresse oder ein Netz), `peer_country`, `peer_asn`;
* der Name: `name_suffix` (eine Domain und ihre Subdomains);
* Ihre Bedrohungslisten (neu in 4.5): `list`, für `flow`- und `dns`-Regeln: **das Ziel steht auf einer dieser Listen**. Siehe
  unten;
* die Zeit, nach der Uhr des Standorts: `days` (0 ist Montag) und `hours` (Bereiche wie `08:00-17:00`, die über Mitternacht gehen
  dürfen);
* industriell: `ot_proto`, `ot_writes`, `ot_controls`, `ot_any_traffic`, `ot_command` (Wörter in einem Funktionsnamen).

**Die Bedingung `list`** (4.5). Sie nennt Listen, die Sie unter Einstellungen, Daten, Quellen für Bedrohungslisten
hinzugefügt haben, nach ihrer
**ID** (der Editor zeigt Namen; das Umbenennen einer Liste ändert nichts an einer Regel). In einer `flow`-Regel fragt sie, ob die
Adresse außerhalb Ihrer Netze auf einer der Listen steht (deren Adressen und Netze); in einer `dns`-Regel, ob der nachgeschlagene
Name auf einer davon steht (der Name selbst oder unterhalb eines mit *und darunter* gelisteten Namens). Sie lässt sich mit jeder
anderen Bedingung kombinieren: *Das Gerät ist eine Kamera und der Port ist 443 und die Adresse steht auf der Liste „Acme ISAC“*
oder *der Name steht während der Bürozeiten auf der Liste*. *steht auf keiner von* ist das Gegenteil. Das Nachschlagen ist
dasselbe, das die Listenregeln verwenden: keine Speicherzuteilung je Datensatz, und ein Fenster löst wie bei jeder eigenen Regel
höchstens 25 Warnungen je Regel aus. Die Warnung sagt, auf welcher Liste das Ziel steht.
Eine **gelöschte oder ausgeschaltete** Liste (oder ausgeschaltete Listen insgesamt) kann nichts mehr enthalten, sodass die
Bedingung **nie gilt, und ihre Verneinung auch nicht**: Das Löschen einer Liste macht aus „auf der Liste“ nie „nicht auf der
Liste“ und erweitert eine Regel nie.
Der Editor und die Seite Regeln sagen das in Worten (*die Liste gibt es nicht mehr*, *ist ausgeschaltet*), auch wenn die Liste
nicht darauf ausgelegt ist, das zu enthalten, worauf die Regel schaut (eine Liste von Namen, nach einer Adresse gefragt). Eine
Liste ist eine Liste **Ihrer Installation**: Auf einem Server mit Mandanten liest eine Regel die Listen ihres eigenen Mandanten
und keine anderen, und dieselbe Listen-ID in zwei Mandanten sind zwei verschiedene Listen.
Eine Regel, die die Bedingung verwendet, wird im Format `denis.rule/2` geschrieben; jede andere Regel bleibt `denis.rule/1`,
sodass eine Datei ohne die Bedingung weiterhin von 4.4 gelesen werden kann (API: `GET /api/rules/v2` antwortet auch mit `lists`,
den Listen, die eine Regel nennen kann, mit ihrem Zustand, und `list_notes` bei einer Regel, deren Listen nicht funktionieren
können; `POST /api/rules/v2/validate` antwortet mit `list_notes` und denselben Sätzen in `warnings`; die Codes sind
`list_missing`, `list_off` und `list_wrong_kind`), und eine 4.4-Konsole, die auf eine Regel mit der Bedingung trifft, lehnt sie
mit ihrem Satz „stammt von einem neueren DENIS“ ab, statt die Bedingung wegzulassen. IDs unterscheiden sich zwischen Installationen: Ein
MSP kann keine Regel mit dieser Bedingung senden (senden Sie die Liste als
[verwaltete Liste](msp-management.md#bedrohungslisten-an-kunden-senden) und lassen Sie den Kunden sie wählen), und eine
importierte Regel wird mit dem Hinweis importiert, dass ihre Listen geprüft werden müssen.

`first_seen` lässt eine Regel nur beim ersten Mal für jedes Gerät (`device`), Gerät und Gegenstelle (`peer`), Gerät und Port
(`port`) oder Gerät und Name (`name`) auslösen. Das Gedächtnis liegt im laufenden Programm: Nach einem Neustart kann jede noch
einmal auslösen.
Ein Land oder Netz wird aus dem Adresscache gelesen, den die Konsole schon füllt; eine Adresse, die der Cache nicht kennt, wird
nicht beurteilt (ein Fehltreffer löst nie aus, auch nicht unter *nicht*), und nie wird für eine Regel eine Abfrage gesendet. Eine
Regel, die eine Zone nennt, die es nicht mehr gibt, ist ausgesetzt, nicht erweitert. Aus einem Belegfenster werden höchstens 25
Warnungen je Regel und 200 insgesamt ausgelöst; die übrigen werden als zurückgehalten vermerkt.

Eine Regel hat eine Bewertung (1 bis 100, mit dem Gewicht von `custom_rule` auf der Seite Regeln skaliert) und einen Abstand (1
bis 1440 Minuten: höchstens eine Warnung je Gerät, Gegenstelle, Port und Name in dieser Zeit). Ihre Kosten werden als günstig,
mäßig oder teuer gemeldet, aus dem, wonach sie fragt; alle solchen Regeln zusammen sind eine Zeile des Erkennungsmessers, mit
Budget wie die IT- und OT-Regeln (50 ms je Fenster), und werden durch die Einstellung *Ihre eigenen IT-Regeln* pausiert, wenn sie
die Erkennung überlasten. Wie bei diesen kann eine Warnung einer eigenen Regel nicht mit *Das ist normal* verborgen werden, und
ein Vorfall wird darauf eröffnet.

**Was sich eine Regel merkt.** Eine Regel mit *nur beim ersten Mal* merkt sich, wofür sie ausgelöst hat (90 Tage); auch der
Abstand wird gemerkt. Ein Treffer, der nach dem Auslösen zurückgehalten wurde (eine Ausnahme, eine Mindestbewertung),
**verbraucht** das erste Mal **nicht**, sodass die Regel noch auslöst, wenn sie eingeschaltet ist.
Was sich eine Regel merkt, ist an die Regel und ihre Revision gebunden: Das Bearbeiten, Löschen und Neuanlegen einer Regel
beginnt sie mit leerem Gedächtnis. Eine *follows*-Regel wird nur von wirklich ausgelösten Warnungen gespeist.

**Ausnahmen Ihrer eigenen Regeln.** Alle Regeln dieser Art teilen die Warnungsart `custom_rule`, daher wird eine Ausnahme für
**eine** Regel als `custom_rule:<id>` angelegt (das *Ausnahme hinzufügen* der Warnung und die Seite Regeln tun das): Sie
schaltet diese Regel stumm und keine andere. Eine früher zur Art `custom_rule` selbst angelegte Ausnahme funktioniert weiter und
deckt **alle Ihre eigenen Regeln** ab (die Liste der Ausnahmen nennt sie nach der Art).

**Zählungen und Abfolgen (Experimentell, standardmäßig aus, brauchen mehr Speicher).** Eine Regel kann auf mehr als einen Treffer
warten:

* eine **Zählung** (`count: {what, min, window_minutes}`): nur auslösen, wenn das Gerät die Regel mit mindestens `min`
  verschiedenen Gegenstellen, Ports oder Namen (`what` ist `peers`, `ports`, `names` bei Namensregeln oder `events`, um die
  Treffer selbst zu zählen; 2 bis 50 verschiedene, bis zu 1.000 Ereignisse) innerhalb von `window_minutes` (1 bis 1440) erfüllt
  hat. Das Fenster beginnt beim ersten Treffer; die Zählung beginnt von vorn, nachdem die Regel ausgelöst hat und wenn ein
  Fenster endet. Verschiedene Elemente werden durch einen 16-Bit-Fingerabdruck unterschieden, sodass zwei Elemente für eines
  gehalten werden können (eine Zählung kann um eins zu kurz, nie um eins zu viel sein);
* eine **Abfolge** (`follows: {alert, within_minutes}`): nur auslösen, wenn dasselbe Gerät höchstens `within_minutes` (1 bis
  1440) zuvor schon die durch `alert` benannte Warnung hatte (eine eingebaute Art wie `lan_scan` oder eine Ihrer Regeln als
  `custom_rule:<id>`, `it_watch:<id>` oder `ot_command_watch:<id>`). Gemerkt werden nur vom Detektor ausgelöste Warnungen und nur
  solche, die eine Abfolge nennt; eine Warnung wird ab dem Ende des Verarbeitungsschritts gemerkt, der sie ausgelöst hat, sodass
  der passende Beleg in einem späteren Schritt kommen muss.

Beide sind **experimentell** und brauchen die Einstellung **Abfolgen und Zählungen (experimentell)** (`rule_sequences` in
`PUT /api/rules`, Administratoren; standardmäßig aus und nicht Teil einer exportierten Regeldatei). Warum eine Einstellung: Sie
führen für jedes Gerät, dem sie folgen, einen kleinen Datensatz im Speicher. Bei **ausgeschalteter** Einstellung wird nichts
zugeteilt, und die Regeln, die sie verwenden, tun nichts (*Warum es nicht gewarnt hat* sagt „Benötigt Abfolgen und Zählungen
(experimentell), was nicht eingeschaltet ist.“); die Regeln werden trotzdem gespeichert und exportiert. Bei **eingeschalteter**
hält DENIS höchstens etwa 4,4 MB mehr: 896 Geräte je zählender Regel, höchstens 25 solche Regeln und 1.792 gemerkte Warnungen;
ist eine Tabelle voll, werden die Einträge verworfen, die am frühesten enden, sodass eine Flut verschiedener Geräte sie weder
wachsen lassen noch die Tabelle einer anderen Regel füllen kann. Das Ausschalten der Einstellung gibt den Speicher sofort frei.
Eine Regel mit einer Zählung oder Abfolge kann nicht in der Vorschau angesehen werden und kostet mehr Punkte in der
Kostenampel.

**Speicherung und die API.** Jede Regel ist ein gespeicherter Eintrag mit einer Revision und einem Verlauf. `GET /api/rules/v2` (alle Angemeldeten) listet die Regeln mit Zustand, Kosten und Warnungen der letzten 7 Tage und beschreibt die Felder und Grenzen; `POST /api/rules/v2/validate` prüft eine Regel und gibt ihre kanonische Form, ihre Kosten und Warnhinweise zurück; `POST /api/rules/v2/preview` sagt, was eine Regel in den gespeicherten Daten der letzten 7 Tage getan hätte (gezählt bei `ot`, `edge` und `dns`, sofern die Regel keine Bedingung zu einer Menge oder zu Befehlen hat, geschätzt bei `flow`, nicht verfügbar bei `inbound`, dessen Verbindungen nicht gespeichert werden); `PUT` und `DELETE` `/api/rules/v2/{id}` (Administratoren) legen an, ersetzen und löschen. Die Regeln stehen auch in der Regeldatei (`rules_v2`), und der Import einer Datei prüft jede Regel und lehnt ein neueres Format ab. Eine ID ist ein Name über IT-Regeln, OT-Regeln und diese hinweg.

**Export, Import und Vorlagen.** Die Einheit ist eine Regel. *Regeln exportieren* (oder *Exportieren* in einer Zeile) schreibt eine Datei `denis.rules/1`, die die Regeln und sonst nichts enthält: keine Einstellungen, keine Ausnahmen, kein Token oder Passwort; eine Zone, die eine Regel nennt, reist mit ihrem Namen. *Regeln importieren* liest eine solche Datei (oder eine ganze Regeldatei einer früheren Version, aus der nur die Regeln gelesen werden) und zeigt zuerst einen **Plan** mit einer Zeile je Regel: *Neu*, *Schon vorhanden, gleich*, *Schon vorhanden, anders* (mit der Revision, die ersetzt würde), *Konflikt* (die ID gehört zu einer Ihrer IT- oder OT-Regeln) oder *Kann nicht importiert werden*, jede Ablehnung mit ihrem Grund: mehr als 12 Bedingungen, eine Liste mit mehr als 200 Einträgen, eine Zone oder ein Gerät, das es hier nicht gibt (oder eine Zonennummer, die hier eine andere Zone ist), mehr als 25 Regeln mit einer Zählung oder Abfolge, mehr als 500 Regeln. Nichts wird geändert, bis Sie Importieren wählen. Alle diese Regeln zusammen dürfen 20.000 Werte aufführen (Adressen, Ports, Namen; 4.10.1): Ein Speichern, das mehr hinzufügen würde, wird abgelehnt, eine zuvor gespeicherte größere Menge bleibt, wie sie ist, und kann nur schrumpfen. Eine hier schon vorhandene Regel wird **nie ersetzt, sofern Sie es nicht wählen** (ersetzen, als Kopie importieren oder auslassen); ein Import schaltet nie eine vorhandene Regel ein oder aus und schaltet *Abfolgen und Zählungen (experimentell)* nie ein (eine Regel, die es braucht, wird importiert und sagt das). **Jede importierte Regel kommt ausgeschaltet an**, und nichts schaltet sich von selbst ein: Sie schalten sie ein, wenn Sie bereit sind. Eine Regel, die eine von Ihnen ersetzt, **behält den Zustand der ersetzten Regel** (eine eingeschaltete Regel bleibt ein, sodass eine Erkennung durch einen Import nie verloren geht); der Plan sagt das für jede Zeile (*Kommt ausgeschaltet an*, *Bleibt eingeschaltet*) und in einem Satz unter den Zeilen. Eine Regel einer Datei, deren Bedingung dieses DENIS nicht kennt (ein neueres DENIS oder eine von Hand bearbeitete Datei), wird als *Dieser Eintrag ist keine Regel.* **mit dem Grund in einfachen Worten** gezeigt, zum Beispiel dem Namen der Bedingung, die es nicht kennt. Gerätebedingungen nennen ein Gerät nach seiner Nummer, die in einer anderen Installation anders ist, daher warnt der Plan davor und lehnt eine Nummer ab, die es hier nicht gibt. *Vorlagen* ist eine Bibliothek fertiger Regeln (versioniert `name@n`, zum Beispiel *Remotedesktop ins Internet*, *Steuerung kommuniziert mit dem Internet*, *Industrielles Schreiben in der Nacht* und, experimentell, *Admin-Sitzungen breiten sich aus, dann ein großer Upload*): Jede öffnet den Editor ausgefüllt, mit einem Entwurf, der Bedingungen hat und noch keinen eigenen Namen. Importe und Exporte werden auditiert (`rules.import`, `rules.export`, nur IDs; dieselbe Auswahl höchstens einmal je Konto und Stunde), und über eine Verwaltungsverbindung sind sie von derselben Klasse wie die anderen Regeländerungen (Konfigurieren; auch ein Probelauf).

**Eine Datei, die auch Einstellungen enthält (4.10.1).** *Aus Datei importieren …* am Ende der Regelseite liest auch eine Datei mit Gewichten, Schwellenwerten und Ausnahmen.
Enthält die Datei auch Ihre eigene Art von Regeln, werden diese Einstellungen nur angewendet, wenn Sie *Auch die anderen
Einstellungen dieser Datei übernehmen* ankreuzen; das Kästchen ist aus, und der Plan sagt, wie viele Regeln das Gewicht 0 bekommen, wie viele Ausnahmen hinzukommen
und wie viele Fernzugriffswerkzeuge erlaubt würden. Bis 4.10.0 wurden sie zusammen mit den Regeln angewendet.

![Die Vorlagen: fertige Regeln, jede öffnet den Editor ausgefüllt](../../docs/img/rule-templates.png)

![Der Importplan: drei Regeln, die importiert werden können, und eine, die es nicht kann, und der Satz, dass jede importierte Regel ausgeschaltet ankommt](../../docs/img/rule-import.png)

**Regeln, die Ihr MSP sendet.** Ein MSP, der diese Installation verwaltet, kann eine Datei `denis.rules/1` senden (4.4; siehe
[MSP-Verwaltung](msp-management.md#regeln-an-kunden-senden)).
Das ist **standardmäßig aus**: Unter Einstellungen, MSP wählen Sie *Nicht erlaubt*, *Mich fragen* (jeder Satz wartet hier auf
einen Administrator, mit dem Importplan) oder *Neue Regeln sofort übernehmen; sie kommen ausgeschaltet an* (nur neue Regeln;
alles, was eine Regel ersetzen würde oder im Konflikt ist, wartet weiterhin). Die Regeln kommen in einer **Gruppe „Gesendet von
<MSP>“ innerhalb der Karte Ihre Regeln** an, getrennt von Ihren eigenen, jede mit dem Vermerk, wer sie gesendet hat. Sie kommen
**ausgeschaltet** an und schalten sich nie selbst ein. Sie können jede ein- oder ausschalten, ansehen und löschen, und **Alle
zurücknehmen** löscht alles aus einer Lieferung; der Verlauf jeder Regel bleibt erhalten.
Sie können nicht an Ort und Stelle bearbeitet werden (exportieren Sie eine und importieren Sie sie als Kopie, um eine eigene
daraus zu machen). Eine gelieferte Regel trägt nie eine Reaktion oder eine Durchsetzungsaktion, nennt nie ein Gerät oder einen
Standort nach Nummer und nennt ihre Zonen nach Name (die Zone dieses Namens hier wird verwendet; keine oder zwei dieses Namens
sind eine Ablehnung). Das Audit-Protokoll nennt den Techniker (`rules.import` durch `msp:<MSP>:<technician>` oder den
Administrator, der ein Angebot angenommen hat).

### `segmentation_violation`: Verkehr, den Ihre Zonen und Richtlinien nicht erlauben

Alle Einzelheiten, auch wie ein Gerät in eine Zone eingeordnet wird, stehen unter [Zonen und Richtlinien](segmentation.md); kurz:

* Braucht im Reiter *Zonen* eingerichtete **Zonen und Richtlinien** und (für Verkehr zwischen Ihren eigenen Geräten) eingeschaltete
  **Ost-West-Erfassung**, da der größte Teil des Verkehrs dieser Regel daher kommt. Beurteilt jede beobachtete Kante:
  Ost-West-Datensätze, Flows (lokal ↔ außen) und dekodierte industrielle Konversationen gleichermaßen – anders als `it_watch`, das
  nur die letzten davon sieht.
* Drei Ursachen, jede mit eigener Bewertung: Eine ausdrückliche **deny**-Zonenrichtlinie hat gepasst (+70); eine
  **Positivlisten**-Richtlinie hat den Verkehr nicht erlaubt (+ die eigene Bewertung der Richtlinie, standardmäßig 60); die
  **deny**-Grenzvorgabe einer Zone wurde überquert, ohne dass etwas es genehmigt (+55). +15 mehr, wenn der Verkehr ein
  dekodierter Schreib- oder Steuerbefehl war; +10, wenn die Zone der Gegenseite als *restricted* eingestuft ist; +10, wenn die
  Zone der nahen Seite als *untrusted* eingestuft ist.
* Eine Richtlinie oder Zonengrenze im **Aufzeichnungsmodus** erzeugt dasselbe Ereignis mit Schweregrad `info`: gespeichert, unter
  Ereignisse und in den eigenen Verletzungszählungen der Richtlinie sichtbar, nie benachrichtigt – so wird eine neu eingefrorene
  Richtlinie erprobt, bevor sie jemanden alarmieren kann.
* Wird nicht durch Lernen unterdrückt (das Urteil betrifft die Zonen des Paares, nicht seine Geschichte, dieselbe Begründung wie
  bei `ot_purdue_skip`). Wartezeit sechs Stunden je (Client, Gegenstelle, Protokoll, Port, Ursache); eine Häufung gegen denselben
  Client und dieselbe Ursache in einem Stapel wird eine Warnung („and N more“); nach sechs in einer Stunde für einen Client
  werden weitere in dieser Stunde mit `info` gespeichert.
* Gehört zum Vorfallmuster `ot_intrusion` und startet zusammen mit einem Netzwerkscan (`lan_scan`/`lan_sweep`) auf demselben Gerät
  ein eigenes Muster `lateral_movement` – siehe [Vorfälle](incidents.md).
* `ot_purdue_skip` bleibt genau wie es ist: Sobald es Zonen auf Purdue-Ebenen gibt, kann eine ebenenfremde OT-Konversation beide
  Regeln auslösen. Das ist erwartet, kein doppelter Fehler.

## Industrielle (OT-)Regeln
Einzelheiten und Beispiele stehen im [OT-Leitfaden](ot-guide.md). Kurz:

* `ot_new_conversation`: ein Kommunikationspfad, den es während des Lernens nicht gab.
* `ot_control_command`: Stopp/Start, Programm-Download, Neustart. Wird durch Lernen nie unterdrückt.
* `ot_internet_exposure`: ein **üblicherweise von einem Industrieprotokoll genutzter Port**, der die Netzgrenze überquert. Dies
  ist eine Prüfung der Portnummer (bei einigen dieser Ports lässt sich die Nutzlast von außen nicht bestätigen), daher sagt die
  Formulierung „Port X (normalerweise Y)“, statt zu behaupten, der Verkehr sei dieses Protokoll. „Die Grenze überqueren“ bedeutet,
  die überwachten Subnetze zu verlassen, nicht unbedingt ins öffentliche Internet zu gehen: Eine öffentliche Gegenstelle bewertet
  90 („darf die Netzgrenze nie überqueren“), ein anderes privates Netz (etwa ein geroutetes VLAN, das `--mirror-subnet` nicht
  abdeckt) bewertet 50 („überquert in ein anderes internes Netz“). MQTT und CoAP sind konstruktionsbedingt
  Cloud-IoT-Protokolle und bewerten 45 mit eigener Formulierung („ein Cloud-IoT-Protokoll, oft unverschlüsselt“), nicht als
  industrielle Steuerung behandelt. Ein UDP-Flow auf einem reinen TCP-Industrieport (Modbus, S7, OPC UA, IEC 104, MQTT) wird
  ignoriert, da es weit wahrscheinlicher BitTorrent-DHT-/Peer-Verkehr ist, der zufällig auf dieser Portnummer landet, als das
  Protokoll selbst. CoAP (UDP 5683) zu einer nicht öffentlichen IPv6-Adresse wird ignoriert, da Matter- und Thread-Geräte es
  lokal sprechen; eine öffentliche Gegenstelle wird wie zuvor beurteilt. IPv6-Flows (`--ipv6`) werden genauso beurteilt – eine
  öffentliche IPv6-Gegenstelle bewertet 90, eine Unique-Local 50 – und teilen dieselbe Wartezeit von sechs Stunden je Gerät.
  *Bestätigungsstufen:* Ein UDP-Flow auf einer Industrieportnummer ist nur ein **Zufall** (der zufällige Peer-to-Peer-Port einer
  Kamera landet auf 3671 oder 5007), es sei denn, das Gerät ist industriell (SPS, HMI, RTU, ein ICS-Hersteller oder von Ihnen so
  typisiert) oder der Decoder hat dieses Protokoll dafür gesehen. Ein solcher Flow bewertet 35 (niedrig) und wird als stilles
  Ereignis (`port_coincidence`) aufgezeichnet bei einem zufälligen hohen Port oder einem Anbieter, den das Gerät nutzt; eine
  große erste Übertragung, ein Treffer in der Bedrohungsliste oder ein riskanter Port lässt ihn ausgelöst. TCP-Flows und
  industrielle Geräte behalten 90 / 50. Reservierte Adressen, die von VPN- und Proxy-Software verwendet werden (`240.0.0.0/4`,
  `198.18.0.0/15`, `192.0.0.0/24`), sind nie „das Internet“: Sie werden wie ein anderes internes Netz beurteilt (50). GE-SRTP
  (18245), PC Worx (1962) und Niagara Fox (1911) sind nur TCP, wie Modbus und S7.
  *In 4.3 hinzugekommene Ports:* Unitronics PCOM (TCP 20256: die SPSen, die 2023 in Wasserwerken verunstaltet wurden), Red Lion
  Crimson (TCP 789), Niagara Fox über TLS (TCP 4911), MELSEC (TCP 5006) und EtherNet/IP-E/A-Nachrichten (nur **UDP** 2222:
  TCP 2222 ist ein häufiger alternativer SSH-Port und wird nicht beurteilt). Jeder wird nur auf seinem eigenen Transport
  beurteilt und nur für diesen Befund und den industriellen Faktor von `inbound_from_public` (+25): DENIS dekodiert diese
  Protokolle nicht und benennt eine lokale Konversation nie nach ihnen. Die UDP 34962-34964 von PROFINET sind nicht gelistet: Sie
  liegen im Linux-Bereich zufälliger Client-Ports, sodass ein reiner Port-Befund meist falsch wäre.
  *Inhalt (4.10.1):* Wenn DENIS die ersten Pakete gelesen hat und sie eindeutig ein anderes Protokoll sind (SSH, HTTP und jedes
  andere, das es an einer dokumentierten Signatur erkennt), bewertet der Befund 35 (niedrig), unabhängig von der Stufe oben, sein
  Text sagt, was der Inhalt ist, und `tier` ist `content_other` mit dem Protokoll in `content`. Industrieprotokolle senken ihn
  nicht, ebenso wenig TLS und DTLS (was darin läuft, ist nicht sichtbar), ein Datensatz mehrerer Verbindungen oder Inhalt, der
  zu keinem Protokoll passt, das DENIS kennt.
* `ot_purdue_skip`: Zwei industrielle Geräte sprechen über **mehr als eine Purdue-Ebene** hinweg (eine Steuerung direkt zu einem
  Büro-PC; L1 ↔ L4, L2 ↔ L4, L3.5 ↔ L1…). Braucht die Purdue-Ebene beider Geräte im Register. Bewertung 50, +15 bei
  Schreib-/Steuerbefehlen. Benachbarte Ebenen und die DMZ (3.5) neben 3 oder 4 sind in Ordnung. Einmal je Paar in sechs Stunden.
* `ot_unexpected_writer`: Ein **Telefon, Drucker, eine Kamera, ein IoT-Gadget oder Ähnliches** (nach Gerätetyp, Ihre Korrektur
  eingeschlossen) sendet Schreib- oder Steuerbefehle an ein Industriegerät. Bewertung 65, +15 bei Steuerbefehlen. Als *Computer*
  typisierte Engineering-Laptops werden von dieser Regel absichtlich nicht beurteilt.
* `ot_write_escalation`: Ein Pfad, der von einem Industriegerät **immer nur gelesen** hat, beginnt, darauf zu **schreiben**: so
  wird aus einer Überwachungsverbindung eine steuernde. Bewertung 60, +10 bei einem industriellen Ziel, +15 bei Steuerbefehlen.
  Nie während der Lernphase; einmal je Paar in sechs Stunden (einstellbar). Wenn die Warnung nicht gespeichert werden kann, werden
  seine Schreibzugriffe zurückgenommen, sodass der nächste Schreibzugriff sie erneut auslöst. Unter der Mindestbewertung (eine
  neu gestartete Lernphase) wird der erste Schreibzugriff einmal mitgeteilt und daher als Info-Ereignis gespeichert.
* `ot_goose_conflict`: Derselbe IEC-61850-**GOOSE-Steuerblock** (sein Name `gocbRef`) wird gleichzeitig von **zwei verschiedenen
  Quell-MAC-Adressen** veröffentlicht: ein gefälschter oder eingeschleuster Publisher (GOOSE hat ohne IEC 62351 keine
  Authentifizierung) oder ein doppeltes Gerät. Bewertung 60, +15, wenn eine Adresse lokal verwaltet (erfunden) ist, +10, wenn die
  zwei zu verschiedenen Herstellern gehören, +10, wenn der neuere Publisher innerhalb der letzten Stunde erschienen ist. Die
  Warnung wird unter dem **neueren** Publisher abgelegt und zeigt beide Adressen, ihre Hersteller, beide APPIDs und den
  Steuerblock. Die Identität ist der *Name* des Steuerblocks, nicht die APPID: APPIDs wie 0x0000 oder 0x0001 sind
  Herstellervorgaben, die viele IEDs teilen. Ein **PRP-Duplikat** (derselbe Frame über zwei LANs) trägt eine Quelladresse und ist
  ein Publisher; HSR-Frames werden nicht dekodiert. Beide Publisher müssen in den letzten ~50 Minuten gehört worden sein, sodass
  ein durch neue Hardware ersetztes IED nicht in Konflikt gerät, sobald das alte aus ist. Ein Block, den beide Adressen schon
  während der Lernphase (und der Upgrade-Schonfrist des Decoders) veröffentlicht haben, ist die Baseline des Standorts und warnt
  nie; ein Neustart von DENIS vergisst diese Baseline, sodass ein bestehendes Duplikat noch einmal warnen kann (eine Ausnahme in
  der Warnung oder ein geringeres Gewicht bringt es zum Schweigen). Die Konfigurationsrevision und das Simulationsflag werden als
  Belege gezeigt und nicht bewertet. Einmal je neuerem Publisher in sechs Stunden (einstellbar, mit `ot_write_escalation`
  geteilt). Braucht GOOSE-Frames auf dem Spiegel (siehe den
  [OT-Leitfaden](ot-guide.md#layer-2-verkehr-goose-sampled-values-profinet)).
* `ot_new_function` *(4.3)*: Ein Pfad, den DENIS **gelernt** hat (Client, Steuerung, Protokoll), nutzt eine industrielle
  **Funktion, die er nie zuvor genutzt** hat: ein Modbus „write multiple registers“ auf einem Pfad, der nur einzelne Register
  gelesen und geschrieben hat, ein neuer S7- oder CIP-Dienst. Bewertung 30 (niedrig), +25, wenn das Fenster, das sie brachte, auch
  Schreib- oder Steuerbefehle führte (55, mittel). *Lernen:* Ein Pfad wird erst beurteilt, wenn der Standort seine Lernphase
  hinter sich hat, der Decoder des Protokolls seine Upgrade-Schonfrist hinter sich hat **und der Pfad selbst mindestens eine
  Lernphase alt ist** (standardmäßig 24 h): Ein später erscheinender Pfad lernt seine eigenen Funktionen am ersten Tag, still.
  Ein Pfad, der noch keine Funktion aufgezeichnet hat, ein verschlüsselter Pfad und ein Pfad, dessen Funktionsliste voll ist (32
  Namen), werden nicht beurteilt. Ein Steuerbefehl und ein Programm-Upload auf einem Pfad werden `ot_control_command` und
  `ot_program_upload` überlassen. Höchstens eine Warnung je Pfad und Stunde; eine in dieser Stunde erstmals genutzte Funktion wird
  gelernt. *Fehlalarme:* seltene Wartungsfunktionen (ein jährlicher Rezept-Download als Registerschreibzugriffe). Jede Funktion
  warnt einmal, dann ist sie gelernt.
* `ot_program_upload` *(4.3, nie still)*: Ein Client **kopiert das Programm aus einer Steuerung heraus**: S7comm-Upload
  (Funktionen 0x1d-0x1f) oder IEC-61850-MMS-Domain-Upload (29-31). Logikdiebstahl oder der erste Schritt von „hochladen, ändern,
  wieder herunterladen“. Bewertung 70 (hoch), wenn dieser Client zum ersten Mal von dieser Steuerung hochlädt, 45, wenn er es
  zuvor oder während der Lernphase getan hat. Einmal je Client, Steuerung und Protokoll je Stunde. *Fehlalarme:*
  Engineering-Software, die das Online- und Offline-Programm vergleicht („compare“, „upload to project“), oder ein
  Backup-Werkzeug; nach der ersten Warnung bewertet eine solche Station 45. S7comm-plus-Uploads (S7-1200/1500 mit TIA Portal)
  werden nicht gesehen: Der Upload dieses Protokolls wird nicht von Lesezugriffen unterschieden.
* `ot_concurrent_masters` *(4.3, nie still)*: **Zwei verschiedene Clients schreiben (oder steuern) innerhalb von zehn Minuten
  dasselbe Industriegerät**, und mindestens einer von ihnen ist kein **etablierter Schreiber** dafür (ein Client, dessen Pfad zum
  Gerät zuvor geschrieben hat und mindestens eine Lernphase alt ist). Genau so sieht ein nicht autorisierter Master aus, der neben
  dem echten SCADA schreibt. Bewertung 65, +15 bei Steuerbefehlen. Zwei etablierte Schreiber (ein redundantes SCADA-Paar, zwei
  Bedienstationen) warnen nie; nichts wird ausgelöst, während der Standort lernt. Einmal je Gerät und Schreiberpaar in sechs
  Stunden. Höchstens 20.000 Geräte und 4 letzte Schreiber je Gerät werden gemerkt. *Fehlalarme:* eine zweite Bedienstation oder
  ein absichtlich hinzugefügter Engineering-Laptop: Er warnt am ersten Tag, dann ist er etabliert.
* `ot_identity_changed` *(4.3, nie still)*: Ein Industriegerät **meldet eine andere Firmware-Revision, Seriennummer, ein anderes
  Produkt oder einen anderen Hersteller** als zuvor, in seiner eigenen Identifikationsantwort: EtherNet/IP ListIdentity, IEC 61850
  MMS Identify, PROFINET I&M0, Modbus-Geräteidentifikation (Funktion 43/14, je Unit-ID geführt, sodass ein Gateway, das für mehrere
  serielle Geräte antwortet, nie „ein Gerät, das sich ändert“ ist). Bewertung 65 für eine neue Revision, 75 für eine andere
  Seriennummer, ein anderes Produkt, eine andere Bestellnummer oder einen anderen Hersteller (ein anderes physisches Gerät
  antwortet), +10, wenn sich mehr als ein Feld geändert hat. Nur eine Antwort in einem Frame, der keinen Router überquert hat,
  zählt (ein gerouteter Frame trägt die MAC des Routers). Die erste Antwort eines Geräts wird gelernt, nicht beurteilt; nichts wird
  ausgelöst, während der Standort lernt oder der Decoder in seiner Schonfrist ist. Einmal je Gerät und Feld je Tag; ein Gerät, das
  abwechselnd mit zwei Werten antwortet, wird vom Collector höchstens einmal alle fünf Minuten gemeldet. *Fehlalarme:* geplante
  Firmware-Updates und Geräteaustausch. S7comm- (SZL) und BACnet-Identitäten werden nicht beurteilt.
* `ot_recon` *(4.3)*: Ein Gerät **fragt Industriegeräte, wer sie sind**: Modbus read device identification (43) oder report server
  id (17), die EtherNet/IP-ListIdentity-Anfrage, BACnet Who-Is oder Who-Has, die MMS-Identify-Anfrage, OPC-UA-Discovery oder das
  Lesen einer Siemens-S7-Systemstatusliste (SZL). Bewertung 65, wenn es **fünf oder mehr Industriegeräte innerhalb von zehn
  Minuten** fragt, +10, wenn es innerhalb der letzten Stunde begonnen hat, Geräte zu identifizieren; 45 für die **erste
  Identifikationsanfrage** eines Geräts, das nie eine gesendet hat. *Lernen:* Die Geräte, die während der Lernphase andere
  identifiziert haben (und ein Gerät, das damit begann, während der Decoder seines Protokolls in der Schonfrist war), sind für ihre
  erste Lernphase gelernte Entdecker, mit der größten Zahl von Geräten, die sie innerhalb von zehn Minuten gefragt haben; danach
  warnt ein gelernter Entdecker nur, wenn er mehr Geräte fragt (ein SCADA-Server oder ein Asset-Inventar-Werkzeug hält seine
  Routinedurchläufe still). Ein Gerät, das nach der Lernphase beginnt zu identifizieren, wird sofort beurteilt. Abgelegt beim
  fragenden Gerät. Einmal je Gerät und Stunde. *Grenzen:* Eine Broadcast-Anfrage (BACnet Who-Is an das ganze Segment, ein
  ListIdentity-Broadcast) ist keine Konversation und wird nicht gesehen; höchstens 16 Geräte je Client und zehn Minuten, 10.000
  Clients und 10.000 Entdecker werden gemerkt. *Fehlalarme:* ein Inventarwerkzeug oder ein neuer SCADA-Server: Fügen Sie eine
  Regelausnahme dafür hinzu.
* `ot_cross_cell` *(4.3)*: ein **Schreib- oder Steuerbefehl zwischen zwei Geräten, deren „Zone / Zelle“-Werte im Register
  verschieden sind** (getrimmt und ohne Beachtung der Groß-/Kleinschreibung verglichen), wenn keine Zonenrichtlinie das Paar
  entscheidet: Ein Paar, das eine Zonenregel erlaubt oder verweigert, wird `segmentation_violation` überlassen. Bewertung 55, +15
  bei Steuerbefehlen. *Lernen:* Nichts wird ausgelöst, während der Standort lernt, und ein Pfad, der zuvor geschrieben hat und
  mindestens eine Lernphase alt ist, ist gelernt (ein zentrales HMI, das zwei Linien bedient), sodass nur ein neuer
  zellenübergreifender Schreiber warnt. Braucht die Zelle für beide Geräte ausgefüllt. Einmal je Paar in sechs Stunden.
* `ot_new_protocol` *(4.3)*: Ein Industriegerät **stellt ein Protokoll bereit oder spricht eines, das es nie getan hat**: ein
  neues Industrieprotokoll in seinen dekodierten Konversationen (eine SPS, die neben S7 beginnt, Modbus zu beantworten) oder ein
  IT-Dienst im Ost-West-Verkehr (FTP, SSH, Telnet, HTTP(S), SMB, RDP, VNC, SNMP, TFTP, WinRM, MS-RPC, TeamViewer, AnyDesk,
  RustDesk; braucht Ost-West-Erfassung oder einen Spiegel). Bewertung 50, +15, wenn der neu bereitgestellte Dienst einer für
  Fernadministration ist. *Lernen:* je Gerät werden die Industrieprotokolle eine Lernphase lang ab der ersten Konversation
  gelernt, die diese Regel sieht (die vor einem Upgrade gespeicherten Konversationen zählen als gelernt), die IT-Dienste eine
  Lernphase lang ab dem ersten Ost-West-Datensatz; der Standort und der Decoder des Protokolls müssen ihre Lern- und Schonfristen
  hinter sich haben. Jedes (Gerät, bereitgestellt oder gesprochen, Protokoll) warnt einmal und ist dann gelernt. Abgelegt beim
  Gerät. *Fehlalarme:* ein Firmware-Update, das eine Weboberfläche hinzufügt. Höchstens 20.000 Geräte.
* `ot_remote_access_path` *(4.3)*: **RDP, VNC, TeamViewer, AnyDesk oder RustDesk erreicht ein Gerät in einer Steuerungszelle**:
  Ost-West von einem Gerät auf Purdue-Ebene 4 oder höher zu einem auf Ebene 2 oder darunter (Bewertung 70; beide Ebenen müssen im
  Register stehen), oder eine Verbindung aus dem Internet, deren Handshake zu einem Gerät auf Ebene 2 oder darunter oder zu einem
  Industriegerät ohne Ebene abgeschlossen wurde (Bewertung 80). Beide Adressfamilien. Kein Lernen (es geht um das Paar und die
  Ebenen, wie bei `ot_purdue_skip`); einmal je Ziel, Quelle (ein IPv4 /24, ein IPv6 /48 oder der Client) und Port in sechs
  Stunden. *Worauf sie beruht (4.10.0):* Das Feld `basis` und die Zusammenfassung sagen es. Eine Verbindung aus dem Internet wird
  mit dem Flow-Datensatz derselben Verbindung beurteilt: RDP oder VNC, deren erste Pakete RDP oder VNC sind, ist „recognised by
  content“ (`basis` `content`, `protocol` `rdp` oder `vnc`; TeamViewer und RustDesk durch ihre Signaturen mit bester Vermutung:
  `content_best_guess`). Eine Verbindung, deren Inhalt RDP oder VNC ist, zählt **auf jedem Port**, nicht nur auf dem eigenen des
  Werkzeugs, und der Inhalt benennt das Werkzeug vor dem Port (VNC auf Port 3389 wird als VNC gemeldet); `port` ist dann der Port,
  den die Verbindung genutzt hat. Eine Signatur mit bester Vermutung (TeamViewer, RustDesk) zählt nur auf dem eigenen Port dieses
  Werkzeugs: Eine beste Vermutung allein löst diese hohe Warnung nie aus. Wenn die ersten Pakete genau dieser einen Verbindung
  gelesen wurden und ein anderes Protokoll sind, wird **keine Warnung** ausgelöst (`inbound_from_public` meldet die Verbindung
  weiterhin); dasselbe, wenn die ersten Pakete auf dem Port von TeamViewer oder RustDesk gelesen wurden und nicht das Werkzeug
  sind (DENIS löst keine TeamViewer-Warnung aus, bis es TeamViewer erkennt; ein echter TeamViewer, dessen erste Pakete anders
  aussehen als die Signatur mit bester Vermutung, wird verpasst, bis eine Laboraufzeichnung sie bestätigt). TLS auf RDPs 3389 (RDP
  mit TLS-Sicherheit oder ein späteres Fenster einer solchen Verbindung) und auf den Ports von AnyDesk sowie HTTP auf dem
  WebSocket-Port 21118 von RustDesk sind Portschätzungen, die sagen, der Inhalt sei TLS oder HTTP (`protocol` `tls` oder `http`).
  Andernfalls ist die Warnung eine Portschätzung, auch wenn der Datensatz mehr als eine Verbindung enthalten kann
  (`partly_read`), wenn die ersten Pakete auf 3389 oder 5900 gelesen wurden und auf nichts passen (die leere Verbindungsanfrage
  eines Scanners wird nicht als RDP entschieden und sieht trotzdem wie ein RDP-Versuch aus), wenn das Programm, das sie gelesen
  hat, die Signatur nicht trägt (ein Agent älter als 4.10.0: aktualisieren Sie die Agenten), und immer bei Ost-West-Verkehr (DENIS
  liest dessen Inhalt nicht): Die Bewertung bleibt 70 / 80, und die Zusammenfassung endet mit „(port guess)“. *Fehlalarme:* die
  Support-Sitzung eines Herstellers über einen genehmigten Weg: Fügen Sie eine Regelausnahme hinzu.
* `ot_write_rate` *(4.3)*: Ein Pfad **schreibt mehr als das Fünffache seiner größten Stunde der letzten 14 Tage** und mindestens 100-mal in der Uhrstunde. Bewertung 55, +10 bei mehr als dem 20-Fachen (und mindestens 500). *Lernen:* je Pfad die größte Zahl von Schreibzugriffen in einer Uhrstunde je Tag der letzten 14 Tage; ein Pfad wird beurteilt, sobald diese Regel ihn eine Lernphase lang kennt, Standort und Decoder ausgereift sind und Standort und Decoder ausgereift sind. Ein bekannter Pfad, der in den letzten 14 Tagen nichts geschrieben hat (ein monatlicher Stapellauf), hat keine Stunde zum Vergleichen und warnt ab 500 Schreibzugriffen in der Stunde. Die Stunde, die gewarnt hat, wird ebenfalls gelernt: Eine neue stetige Rate (eine bleibende Rezeptänderung) warnt einmal. Die gelernten Raten werden alle zehn Minuten gespeichert und nach einem Neustart zurückgelesen. Einmal je Pfad in sechs Stunden. Höchstens 20.000 Pfade.
* `ot_offhours_command` *(4.3)*: ein **Schreib- oder Steuerbefehl an ein Industriegerät außerhalb des für seinen Standort
  festgelegten Betriebszeitplans** (Seite Regeln, Details der Regel: Tage, Beginn und Ende in Standortzeit; ein Ende vor dem
  Beginn läuft über Mitternacht, gleicher Beginn und gleiches Ende bedeuten den ganzen Tag). Standortzeit ist die Zeitzone des
  Standorts (Seite Standorte), sonst die dieses Servers. Bewertung 60, +15 bei Steuerbefehlen. **Tut nichts für einen Standort
  ohne Zeitplan.** Nichts zu lernen, daher löst sie auch während der Lernphase aus. Einmal je Paar und Stunde. *Fehlalarme:*
  geplante Nachtarbeit oder ein automatischer Nachtauftrag: Fügen Sie für den Absender eine Regelausnahme hinzu. Feiertage sind
  nicht bekannt.
* `ot_exception_burst` *(4.3)*: Ein Gerät **weist innerhalb von zehn Minuten 20 oder mehr Anfragen auf einem Pfad ab**
  (Modbus-Exception-Antworten), mehr als das Dreifache des Höchsten, das dieser Pfad in einem Zehn-Minuten-Abschnitt der letzten
  14 Tage erzeugt hat. Bewertung 45, +10 ab 200. Registerabtasten und Fuzzing sehen so aus; ebenso ein falsch konfiguriertes HMI,
  das nach seiner ersten Warnung gelernt ist. Beurteilt, sobald diese Regel den Pfad eine Lernphase lang kennt. Einmal je Pfad und
  Stunde. Braucht einen Collector ab 4.3 (ältere Agenten melden abgewiesene Anfragen nicht).
* **Schreiben oder Löschen im Programmbereich mit Omron FINS** *(4.3)* ist ein Steuerbefehl: Er erreicht `ot_control_command` wie
  ein S7-Programm-Download.
* `ot_command_watch`: **Ihre eigenen OT-Regeln** für bestimmte Befehle oder für **jede Kommunikation** eines Geräts, das nicht mit
  einer Steuerung sprechen darf (auch wenn sie verschlüsselt ist): siehe den [OT-Leitfaden](ot-guide.md#ot-regeln) und
  [Verschlüsselter Verkehr](ot-guide.md#verschlüsselter-verkehr-wer-mit-wem-spricht-bleibt-sichtbar).

## Befunde: bestehende Probleme mit Behebung

Warnungen sind Ereignisse; **Befunde** (der Reiter *Befunde*, `GET /api/findings`) sind Zustände, die wahr bleiben, bis Sie sie
beheben, sodass sie nach der Behebung von selbst verschwinden. Geräte mit demselben Problem werden zu einem Befund gruppiert,
jeder mit dem, warum es wichtig ist und was zu tun ist.

| Befund | Schweregrad | Bedeutung |
|---|---|---|
| `lost_device_online` | hoch | ein Gerät, das Sie als *verloren* oder *gestohlen* markiert haben, wurde in den letzten 7 Tagen gesehen (der Moment seines Erscheinens ist auch die Warnung `lifecycle_device_seen`) |
| `kev_software` | hoch | ein Dienst meldet eine Softwareversion, die im Bereich einer Schwachstelle auf der Liste der bekannt ausgenutzten von CISA liegt ([unten](#softwareversionen-supportende-und-bekannte-exploits)) |
| `telnet_open` | hoch | Telnet offen |
| `ai_server_open` | mittel | ein KI-Server auf dem Gerät hat gesagt, was er ist, und eine Anfrage nach seiner Startseite beantwortet, ohne eine Anmeldung zu verlangen ([unten](#ki-server-als-befunde)) |
| `rdp_open`, `vnc_open`, `ftp_open`, `mysql_open`, `winbox_open` | mittel | riskante Fernzugriffs- / Datendienste erreichbar |
| `eol_software` | mittel | ein Dienst meldet eine Version, deren Support abgelaufen ist |
| `retired_device_online` | mittel | ein *ausgemustertes* Gerät ist noch im Netz |
| `critical_no_owner` | mittel | Kritikalität hoch/kritisch, aber kein Besitzer eingetragen |
| `smb_open`, `mqtt_open` | niedrig | Dateifreigabe auf einem Nicht-Computer; offener MQTT-Broker |
| `eol_soon` | niedrig | ein Dienst meldet eine Version, deren Support innerhalb von 90 Tagen endet |
| `ai_server_present` | niedrig | ein KI-Server auf dem Gerät hat gesagt, was er ist |
| `ot_no_purdue_level` | niedrig | Industriegerät ohne Purdue-Ebene |
| `unidentified` | niedrig | Typ unbekannt und kein Name eingetragen |
| `warranty_expired` / `warranty_expiring` | niedrig / Info | aus dem von Ihnen eingetragenen Garantiedatum |
| `cert_expired` / `cert_expiring` | mittel / niedrig | ein TLS-Zertifikat ist abgelaufen oder läuft innerhalb von 30 Tagen ab ([Dienstprüfung](#zertifikate-und-webseiten-opt-in), standardmäßig aus) |
| `weak_tls` | mittel | ein TLS-Port akzeptiert noch TLS 1.0/1.1 oder RC4, 3DES, NULL, Export- oder anonyme Chiffren (Dienstprüfung) |
| `cert_self_signed` | Info | ein TLS-Port legt ein selbstsigniertes Zertifikat vor (Dienstprüfung) |
| `critical_unmanaged` | mittel | ein als hoch oder kritisch eingestuftes Gerät ist in Ihrem MDM- oder Endpoint-Protection-Werkzeug *nicht verwaltet* oder *FEHLER* (Kontrollabdeckung; nie aus *Keine Zuordnung*, *Mehrdeutig*, *unbekannt* oder *AUS*) |
| `not_vulnerability_scanned` | niedrig | der Schwachstellenscanner hat keinen Scan des Geräts, oder sein letzter Scan ist älter als die Grenze (Kontrollabdeckung) |
| `coverage_unmatched` | Info | DENIS kann das Gerät nicht in Ihren Werkzeugen nachschlagen: kein brauchbarer Name oder ein mit einem anderen Gerät oder Datensatz geteilter Name. Aufräumarbeit, keine Lücke |

Berücksichtigt werden nur Geräte, die in den letzten 7 Tagen gesehen wurden, und Geräte mit dem Status *Ersatz*, *ausgemustert*,
*verloren* oder *gestohlen* werden nicht wegen exponierter Dienste gemahnt. Befunde zur Exposition stammen aus dem Portscan, sie
erscheinen also nur für gescannte Geräte (nie Industriegeräte).

### KI-Server als Befunde

Seit 4.11.0 ist ein KI-Server, der **selbst gesagt hat, was er ist**, ein ständiger Befund, sodass „welche KI-Server
laufen in meinem Netzwerk“ eine einzige Liste ist. Heute ist das **Ollama**, das eine einfache Anfrage auf Port 11434
mit seinem Namen beantwortet und keine Anmeldung hat: `ai_server_present`, und `ai_server_open`, weil der Port ohne
eine antwortet. DENIS fragt nur nach der Startseite: Ob die Modelle dahinter ohne Anmeldung nutzbar sind, ist nicht
bekannt (ein Proxy kann die Startseite durchlassen und den Rest schützen). Eine für einen KI-Server übliche Portnummer
oder ein Seitentitel ergibt keinen Befund; das bleibt eine Zeile im Gerätefenster. Industriegeräte bekommen keinen.

Ein Scan, der keine Antwort bekommt, während der Port offen ist, beweist nichts: Der Befund bleibt, sagt „im letzten
Scan nicht gesehen“, und ein Arbeitspunkt dazu bleibt offen. Er ist weg, wenn ein Scan den Port geschlossen findet
oder dort eine andere Antwort bekommt, zum Beispiel von einem Proxy, der eine Anmeldung verlangt. Ein Agent älter als
4.11.0 kann eine andere Antwort nicht von keiner unterscheiden, hinter ihm verschwindet der Befund also nur, wenn der
Port geschlossen ist. Ein KI-Server, der dort hingehört, wird für dieses Gerät akzeptiert wie jeder andere Befund.

## Zertifikate und Webseiten (opt-in)

Unter *Einstellungen* → **Erfassung** → **Zertifikate und Webseiten** kann ein Administrator die **Dienstprüfung**
einschalten
(standardmäßig aus; täglich oder wöchentlich). Sie verbindet sich nur mit Ports, die der Portscan **bereits offen gefunden hat** –
sie sucht nie nach neuen – auf lokalen Geräten, die der Scan anfassen darf: nie ein Industriegerät, ein ausgeschlossener Bereich,
ein nur über einen entfernten Agenten gesehenes Gerät oder überhaupt etwas, wenn DENIS mit `--passive-only` läuft oder sein ARP-Sweep
ausgeschaltet ist (*nur mithören*).

* **TLS-Ports** (443, 465, 636, 993, 995, 2376, 5001, 5986, 6443, 8006, 8443, 9443, 10250): Ein gewöhnlicher TLS-1.2/1.3-Handshake liest das Zertifikat (Subjekt, Aussteller, Ablauf, ob es sich selbst signiert hat) sowie Protokoll und Chiffre; zwei kurze zusätzliche Handshakes fragen, ob der Dienst noch TLS 1.0/1.1 oder RC4, 3DES, NULL, Export- oder anonyme Chiffren akzeptieren würde, und werden geschlossen, sobald er antwortet. Bei einem Gerät, das nur TLS 1.0 spricht, wird sein Zertifikat trotzdem gelesen (es wird vor TLS 1.3 unverschlüsselt gesendet); wenn keiner davon ein Zertifikat geliefert hat, fragt ein weiterer Handshake mit den älteren TLS-1.2-Chiffren (seit 4.10.1).
* **Webports** (80, 3000, 8000, 8080, 8888 sowie 443, 5001, 8006, 8443, 9443 über TLS): ein `GET /`, höchstens 64 kB gelesen, und
  das `<title>` der Seite behalten. Weiterleitungen wird nie gefolgt.

Jede Verbindung hat ein kurzes Timeout, höchstens acht Geräte werden gleichzeitig geprüft, mit einer Pause zwischen den
Verbindungen eines Geräts, und höchstens 1.024 Geräte je Lauf; bei mehr beginnt der nächste Lauf nach dem letzten Gerät, das der
vorherige geprüft hat, sodass jedes Gerät der Reihe nach erreicht wird, und ein Gerät, das nicht in einen Lauf gepasst hat,
behält sein früheres Ergebnis. Was zurückkommt, wird als Klartext im Gerätefeld (*Zertifikate und Webseiten*) behalten und speist
die vier Befunde oben.
Das Ausschalten der Prüfung entfernt, was sie gefunden hat, und ein Port, der sich schließt, verliert beim nächsten Lauf sein
Ergebnis. Ein Gerät, bei dem gar kein Port geantwortet hat (beschäftigt, startet neu), behält sein früheres Ergebnis, bis es
wieder antwortet. Das Zertifikat wird nur gelesen, ihm wird nie vertraut: Über diese Verbindungen wird nichts gesendet außer dem
`GET /`.

## Softwareversionen: Supportende und bekannte Exploits

Wenn DENIS die Ports eines Geräts scannt, liest es auch, was die Dienste über sich selbst sagen: das **Banner**, das ein SSH-
(22), FTP- (21) oder SMTP-Server (25) beim Verbinden sendet, und die Header **`Server` / `X-Powered-By`** eines Webservers auf 80,
8000, 8080 oder 8888. Das ist je offenem Port dieser Arten eine zusätzliche, gewöhnliche Verbindung (eine `HEAD /`-Anfrage bei
Webservern); es geschieht nie bei Industriegeräten oder ausgeschlossenen Bereichen, die gar nicht gescannt werden. Die Banner
werden als Klartext behalten (Steuerzeichen entfernt, höchstens 200 Zeichen) und im Gerätefeld gezeigt.

**Erweiterte Banner** (Telnet 23, MySQL/MariaDB 3306, SMB 445, MSSQL 1433) werden genauso gelesen, je ein oder zwei weitere
Verbindungen, nur bei einem Port, den der Scan schon offen gefunden hat – standardmäßig an; `--no-extended-banners` schaltet sie
ab für einen Administrator, der lieber gar nicht zu diesen bestimmten Ports verbinden möchte. Das Telnet-Banner, der
Windows-Build von SMB (aus der NTLMSSP-Challenge eines SMB2 Session Setup gelesen, dieselbe Technik wie `smbclient`/nmaps
`smb-os-discovery`) und der SQL-Server-Build von MSSQL (aus einem TDS-PRELOGIN-Austausch) werden als Beleg im Gerätefeld behalten;
die Begrüßung von MySQL/MariaDB liefert wie die unten ein echtes Produkt und eine echte Version. Windows-/SQL-Server-Buildnummern
werden (noch) nicht gegen Supportdaten oder CVE-Daten abgeglichen – das braucht eine andere Art der Zuordnung als die der
Produkte mit semantischen Versionen unten.

Aus einem Banner entnimmt DENIS ein **Produkt und eine Version** (OpenSSH, Dropbear, nginx, Apache HTTP Server, PHP, OpenSSL,
lighttpd, IIS, Exim, ProFTPD, vsftpd, MySQL, MariaDB) und stellt zwei Fragen dazu. **Keine Version im Banner bedeutet gar keine
Aussage.**

* **Wird diese Version noch unterstützt?** (`eol_software`, `eol_soon`.) Aus [endoflife.date](https://endoflife.date):
  Supportdaten für nginx, Apache HTTP Server, PHP, OpenSSL, Exim und ProFTPD, standardmäßig wöchentlich aktualisiert
  (Einstellungen → Daten → Softwareversionen).
  Ein Release, dessen Datum vergangen ist, ist ein Befund; eines, das innerhalb von 90 Tagen endet, ein niedriger. Für OpenSSH,
  lighttpd, vsftpd, Dropbear, MySQL und MariaDB sind keine veröffentlichten Supportdaten eingebaut, daher werden sie nie so
  beurteilt.
* **Liegt sie im Bereich einer Schwachstelle, die ausgenutzt wird?** (`kev_software`.) Aus dem CISA-Katalog *Known Exploited
  Vulnerabilities*, mit den betroffenen Versionsbereichen von NVD und, sobald dessen Datei abgerufen wurde, einer
  Bewertung der Ausnutzungswahrscheinlichkeit von FIRST.org EPSS; aufgenommen sind nur CVEs, deren NVD-Bereiche sauber
  sind und ein einzelnes
  Produkt betreffen. Dies wird als **kurze Liste mit hoher Konfidenz** ausgeliefert, nicht als die tausend CVEs eines Scanners,
  und kann unter Einstellungen → Daten → Softwareversionen auf zwei Arten erweitert werden:
  * **Jetzt aktualisieren** ruft den aktuellen CISA-Katalog live ab, schlägt Bereiche bei NVD nach und ruft die
    EPSS-Bewertungen ab, für
    dieselben erkannten Produkte oben; daneben steht eine automatische Aktualisierung, standardmäßig an wie die
    Aktualisierung der Supportdaten (sie kann ein, zwei Minuten dauern, da NVD je CVE gedrosselt ist; schalten Sie sie dort aus,
    wenn Sie diese drei Seiten lieber nicht kontaktieren möchten). Sie läuft seit 4.11.0 **täglich**, wo diese
    Einstellungen nie gespeichert wurden; eine Installation, die sie je gespeichert hat, behält ihr Intervall, auch
    ein wöchentliches, bis Sie dort *Täglich* wählen. NVD wird nur nach einer CVE gefragt, die neu auf der Liste ist,
    deren Zeile CISA geändert hat oder deren letzte Antwort einen Monat alt ist. Eine Aktualisierung wird mit der
    vorherigen Liste
    zusammengeführt: Eine CVE, deren NVD-Abfrage diesmal fehlschlug (Timeout oder abgelehnte Anfrage), behält ihren früheren
    Eintrag, und eine Aktualisierung, die die Liste leeren oder sie bei fehlgeschlagenen Abfragen auf weniger als die Hälfte
    schrumpfen würde, wird abgelehnt, und die vorherige Liste bleibt in Gebrauch. Es läuft immer nur eine Aktualisierung;
    **Jetzt aktualisieren** während einer laufenden sagt das. Ein Live-Eintrag, den die mitgelieferte Liste schon hat (dieselbe
    CVE und dasselbe Produkt), wird einmal gezählt.
  * **Eigene CVEs**: Fügen Sie eine von Hand hinzu (CVE-ID, Produkt, Name, Datum, eine exakte Version oder ein Bereich) für
    Software, zu der DENIS noch keine Daten liefert, oder eine, die Sie früher als im nächsten Release markiert haben möchten.
    Wird genau wie die obige Liste abgeglichen. Ein Treffer Ihres eigenen Eintrags sagt „auf Ihrer eigenen Liste“ und
    nicht „auf der Liste der CISA“ (4.11.0).

Eine Zeile eines importierten Scannerergebnisses mit einer CVE wird mit dem **ganzen** Katalog der CISA verglichen,
auch mit den Einträgen, zu denen DENIS keinen Versionsbereich hat (4.11.0; vorher nur mit der kurzen Liste). Der
Katalog wird mit DENIS geliefert, das funktioniert also auch auf einer Installation, die nie nach außen verbindet; die
neuere von mitgelieferter und aktualisierter Fassung zählt. Zu einer CVE gibt es drei Antworten: *gelistet* (von der
CISA, mit dem Tag der Aufnahme, dem Tag, bis zu dem nach der CISA gehandelt werden soll, und dem, was sie verlangt;
oder auf Ihrer eigenen Liste), *nicht gelistet*, nach dem Stand der Daten, der gezeigt wird, und *nicht feststellbar*,
wenn eine gespeicherte Liste nicht gelesen werden konnte. Ein Eintrag Ihrer eigenen Liste wird nie der CISA
zugeschrieben. Auf der Konsole eines Kunden, die Sie betreiben, heißt es „die Liste Ihres Anbieters“, ohne den Namen,
den Sie dem Eintrag gegeben haben; der Kunde sieht weder die Liste noch ihre Notizen und kann sie nicht ändern.

Bringt eine Aktualisierung CVEs, die früher gespeicherte Befunde schon nennen, gibt DENIS **einen Hinweis** mit den
Schwachstellen und den Geräten aus (Administratoren, einmal je Fassung des Katalogs).

**EPSS** (FIRST.org) sagt, wie wahrscheinlich es ist, dass eine Schwachstelle in den nächsten 30 Tagen ausgenutzt
wird. DENIS holt **eine Datei mit den Bewertungen aller CVEs** (etwa 3 MB, von `epss.empiricalsecurity.com`, das FIRST
als Ort dafür nennt), im selben Intervall wie die obige Liste und nie öfter; es fragt nie nach einer einzelnen CVE,
sodass niemand erfährt, welche Sie haben. Die Bewertungen werden nicht mit DENIS geliefert: Bis zum ersten Abruf gibt
es keine. Sie haben einen eigenen Schalter (4.11.0), der dem der Liste folgt, bis Sie ihn setzen. Ein Download, der
abgebrochen, zu groß oder von anderer Form ist, ändert nichts und zählt auf der Seite Zustand als fehlgeschlagener
Lauf. Die Bewertung wird mit dem Tag der Datei gezeigt. Sie ist Kontext: Sie ergibt keinen Befund, und eine niedrige
senkt nie einen Befund, der auf der Liste der CISA steht.

Jeder Befund listet je Gerät auf, was gelesen wurde und was es bedeutet (Produkt, Version, die Release-Reihe und ihr Enddatum
oder die CVE und ihren Namen; „Wird in Ransomware-Kampagnen verwendet.“, wo CISA das sagt).

**Lesen Sie einen Treffer als „prüfen Sie das“, nicht als Urteil.** Eine Distribution (Ubuntu, Debian, Red Hat…) behebt einen
Fehler oft, ohne die Upstream-Versionsnummer zu ändern, daher wird ein Banner, das eine Distribution nennt, entsprechend
formuliert („may have been fixed“). Ein Dienst kann auch eine Version melden, die nicht wirklich installiert ist.
*Erneut prüfen* scannt das Gerät erneut, liest das Banner erneut und sagt, ob es diese Version noch meldet; *Dieses
Risiko akzeptieren …*
funktioniert wie bei jedem Befund.

**Woher die Daten kommen und wie sie gehalten werden.** `data/vulndata.json` wird in DENIS ausgeliefert (ihr Datum
steht unter *Einstellungen* → *Daten* → **Softwareversionen**). Sie wird von `tools/build-vulndata.py` gebaut (braucht
`curl`), das Sie selbst ausführen können: Es ruft die drei Quellen ab, behält eine CVE nur, wenn ihre Versionsbereiche
eindeutig sind, und schreibt die Datei, die Sie lesen und committen können. Der Feed der Herstellerhinweise von CISA
enthält nur die neuesten, daher behält ein Neubau die älteren der vorherigen Datei (bis zu 2000, die ältesten fallen
zuerst weg). Die Supportdaten kann auch **die Konsole aktualisieren**, von endoflife.date, wöchentlich (standardmäßig
an; ein Administrator kann es abschalten) oder auf Anforderung; die Liste der bekannt ausgenutzten wird von CISA, NVD
und FIRST.org aktualisiert, täglich oder wie Sie es eingestellt haben (oben). Das kontaktiert vier öffentliche Seiten
und sendet nichts über Ihr Netz. DENIS sendet nie eine Version oder einen Gerätenamen irgendwohin, um sie
nachzuschlagen.

## Die Regeln an Ihr Netz anpassen

Auf der Seite **Regeln** (Administratoren):

* **Gewicht, Mindestbewertung und Schwellenwerte**, wie zuvor. Jede Regel hat auch **Warnen erst ab Wert**: Darunter wird diese
  Regel nur protokolliert, egal wie das globale Minimum ist. Neue Einstellungen sind unter anderem die Größe und das Fenster der
  Häufung von `new_device_burst`, die Wiederholungsabstände der OT-Regeln und wie viele Purdue-Ebenen Abstand als Überspringen
  zählen. Die Regeln für KI-Dienste haben zwei (4.8.0, beide **beste Vermutung**): `ai_upload_mb` (Standard 20 MB, die ein Gerät
  an einem Tag an einen KI-Dienst sendet) und `ai_upload_big_mb` (Standard 200 MB: der höhere Schwellenwert, der auch für einen als
  Erlaubt markierten Dienst gilt); siehe
  [`upload_to_ai_service`](#upload_to_ai_service-ein-großer-upload-zu-einem-ki-dienst-braucht---flows-und-passives-dns). Die
  Entscheidungen je KI-Dienst sind keine Regeleinstellung: Sie sind
  [Ihre Richtlinie](ai-visibility.md#ihre-richtlinie-je-ki-dienst).
* **Ausnahmen** je Regel: siehe [Ausnahmen](#ausnahmen) unten.
* **Diese Regel für dieses Gerät stummschalten…** in einer Warnung selbst (in ihrem Detaildialog unter **Mehr**; Administratoren;
  vor 4.6.0 *Nie wieder dafür alarmieren* genannt, und *Ausnahme hinzufügen* in älteren Notizen): fügt die richtige Ausnahme für
  genau diese Warnung hinzu, ohne einen Gang zur Seite Regeln, und bestätigt die Warnung im selben Schritt. Es fragt zuerst: Das
  Formular sagt, dass spätere Warnungen der Regel für dieses Gerät **nicht gespeichert und nicht gezählt** werden (anders als *Das
  ist normal*, das sie still behält), fragt nach einer Begründung (mit der Warnung selbst ausgefüllt) und einem Häkchen. Was es
  hinzufügt, hängt von der Regel ab: eine Ausnahme im Gerätebereich für eine gewöhnliche Regel, die nach der im Formular gewählten
  Zeit endet (**30 Tage**, **90 Tage**, vorausgewählt, **1 Jahr** oder **kein Ablauf**); das warnende Gerät zu den eigenen
  Ausnahmen dieser IT-Regel hinzugefügt (`it_watch`); oder der **Absender** (wer den Befehl gesendet hat, nicht
  unbedingt das Gerät, unter dem die Warnung abgelegt ist; das Formular nennt ihn) zu den erlaubten Absendern dieser
  OT-Regel hinzugefügt
  (`ot_command_watch`). Lässt sich der Absender nicht sicher feststellen, zum Beispiel nachdem seine Hardwareadresse
  auf zwei Geräte aufgeteilt wurde, wird nichts hinzugefügt, und das Formular sagt das. Die eigenen Ausnahmen einer
  IT- oder OT-Regel haben **keinen Ablauf** (im Code verifiziert: Diese Listen
  werden nicht nach einem Enddatum beurteilt), und das Formular sagt das, statt eine Wahl anzubieten. Vor 4.6.0 nannte die
  Bestätigung die Ausnahme dauerhaft, obwohl die Ausnahme einer gewöhnlichen Regel nach 90 Tagen endete.
* **OT-Regeln** ([OT-Leitfaden](ot-guide.md#ot-regeln)): Sagen Sie DENIS, bei welchen Befehlen gewarnt werden soll, für welche
  Ziele und von welchen Absendern nie.

*Alles auf Standard zurücksetzen* setzt Gewichte, Schwellenwerte und Mindestbewertungen auf die Standardwerte zurück und
**behält** Ihre Ausnahmen und Regeln (sie sind Ihr Inhalt, keine Abstimmung). Seit 4.5.0 bleibt auch eine Regel aus, die Sie
unter den neuen Regeln als geprüft markiert haben, sowie eine Regel, die das 4.4.1-Update ausgeschaltet hat, als ihre Probezeit
endete („N Regeln, die Sie ausgeschaltet gelassen haben, bleiben aus“): Vorher schaltete ein Zurücksetzen sie ein. Das `DELETE /api/rules` der API tut dasselbe
(vor 4.5.0 entfernte es auch Ausnahmen, Zeitpläne und die anderen Einstellungen).

Das Löschen einer Ihrer Regeln entfernt auch ihre Ausnahmen, sodass eine spätere Regel mit derselben ID sauber beginnt und der
Regelexport dieser Installation sich immer wieder importieren lässt (eine ältere Datei, die eine solche Regel noch nennt, wird
importiert, wobei der Schlüssel als ignoriert aufgeführt wird). Wenn zwei Personen dieselbe Regel bearbeiten, wird das zweite
Speichern mit „this rule was changed since you opened it“ abgelehnt, statt das erste zu überschreiben; eine inzwischen gelöschte
Regel wird durch einen offen gelassenen Editor nicht zurückgebracht.

**Eine von einem neueren DENIS erstellte Regel** (nach einem Zurückgehen auf eine ältere Version, zum Beispiel eine
`denis.rule/2`-Regel auf 4.4) wird oben auf der Seite Regeln aufgeführt und **unangetastet behalten**: Kein Speichern löscht oder
ändert sie, und ihre ID kann nicht von einer neuen Regel genommen werden. Wenn die gespeicherten Regeleinstellungen selbst von
einem neueren DENIS geschrieben wurden und nicht gelesen werden können, läuft die Erkennung mit den Standardwerten, die Seite sagt
das, und DENIS verweigert das Speichern darüber, bis es wieder aktualisiert ist.

## Ausnahmen

Eine Ausnahme sagt einer Regel, bei etwas still zu bleiben. Seit 4.4 hat jede Ausnahme einen Ablauf, eine Begründung, einen
Geltungsbereich und eine Angabe „zuletzt gepasst“, und alle stehen in einer Liste (**Regeln → Ausnahmen**, mit Filtern).

![Die Liste der Ausnahmen: eine, die bald endet, eine abgelaufene, ausgegraut angezeigt, und eine ohne Enddatum](../../docs/img/rule-exceptions.png)

* **Geltungsbereich.** Ein **Gerät** (nach Name), ein **Gerätetyp**, ein **Tag**, ein **Netz** (`10.0.5.0/24`) oder ein
  **Standort** (jedes Gerät eines Standorts; das lokale Netz zählt als Standort). Jedes der ersten vier kann auch **auf einen
  Standort begrenzt** werden, sodass „Kameras“ die Kameras einer Filiale meinen kann. Bei Industriewarnungen zählt auch das
  **sendende** Gerät, sodass das Ausnehmen der Engineering-Station ihre Steuerbefehle zum Schweigen bringt. Eine ausgenommene
  Warnung wird gar nicht gespeichert.
* **Begründung.** Für jede neue Ausnahme erforderlich, bis zu 200 Zeichen (was macht das normal?). Der schnelle Weg von einer
  Warnung aus füllt sie mit der Warnung selbst.
* **Ablauf.** Das Formular bietet **30 Tage**, **90 Tage** (Standard), **1 Jahr** oder **kein Ablauf**. Eine Ausnahme gilt **ab**
  ihrer Ablaufsekunde nicht mehr. Sie wird dann **ausgegraut als „abgelaufen am ...“ angezeigt** und **von DENIS nie gelöscht**:
  Sie verlängern sie (ein neuer Ablauf ab jetzt gezählt, ein Audit-Eintrag) oder löschen sie (der einzige Weg, sie zu entfernen,
  ein Audit-Eintrag).
  Solange sie abgelaufen ist, wird eine Warnung, die sie abgedeckt hätte, wie üblich ausgelöst, und die Beurteilungen sagen
  **Ausnahme abgelaufen** und nennen sie, statt nichts zu sagen. Die Seite Regeln zeigt eine kleine Zeile, wenn Ausnahmen
  innerhalb von 14 Tagen enden oder geendet haben.
* **Wer und wann.** Die Ausnahme hält fest, wer sie wann angelegt hat. DENIS füllt dies selbst aus, aus dem Konto, das sie
  speichert, auf jedem Weg, auf dem eine Ausnahme angelegt wird (das Formular, `PUT /api/rules`, ein Import mit Begründung, ein
  Entwurf von DENIS fragen); eine Anfrage kann keinen anderen Ersteller nennen oder die Zahlen zum letzten Treffer erhöhen, und
  eine zurückgesendete Liste behält, was gespeichert ist. Das Anlegen behält die Berechtigung, die es immer hatte (der
  Administrator; eine Fernverbindung braucht die Klasse Konfigurieren); die Ablaufauswahl fügt keinen zusätzlichen Schritt hinzu.
  Ein auf einige Standorte beschränkter Administrator kann nur Ausnahmen der Standorte hinzufügen, verlängern und löschen, die er
  ändern darf (eine Standortausnahme oder ein Gerät an einem solchen Standort), und sieht nur die der Standorte, die er lesen darf;
  eine, die keinen Standort nennt, ist für jemanden, der jeden Standort liest.
* **Zuletzt gepasst.** Jede Ausnahme zeigt, wann sie zuletzt eine Warnung zum Schweigen gebracht hat und wie viele. DENIS zählt
  im Speicher und schreibt die Zahlen **höchstens einmal pro Minute** in die Datenbank, in einer Zeile für alle Ausnahmen (nie ein
  Schreibvorgang je Warnung und nie die Regeln selbst), sodass ein Neustart höchstens die letzte Minute der Zählung verlieren
  kann.
* **Was eine Ausnahme nicht ändert.** Die Ausnahme eines Administrators verwirft weiterhin die Warnungen ihrer Regel wie immer.
  „Das ist normal“ ([unten](#das-ist-normal-und-wie-nützlich-jede-regel-ist)) kann weiterhin nie die Regeln stillhalten, die nie
  still sein dürfen, unabhängig vom Geltungsbereich oder Ablauf. Diese Entscheidungen sind neben den Ausnahmen gelistet, nur
  lesbar.
* **Alte Dateien.** Eine Regeldatei, ein Export oder eine gespeicherte Einstellung aus der Zeit vor 4.4 wird unverändert
  importiert: Ihre Ausnahmen haben keinen Ablauf und keine Begründung, werden als **kein Ablauf** angezeigt und gelten genau wie
  zuvor. Beim Import wird nicht nach der Begründung einer Ausnahme der alten Form gefragt (eine Datei mit einer
  `format_version`, die dieses DENIS liest, ist ein Import, und eine Ausnahme darin mit nur Art, Wert und Notiz wird behalten, wie
  sie ist; eine mit eigener Begründung behält Begründung und Ablauf, aber ihr Ersteller ist das Konto, das sie importiert, und
  ihre Zahlen zum letzten Treffer beginnen bei keinem); jede andere *neue* Ausnahme, die ohne Begründung an `PUT /api/rules`
  gesendet wird, wird abgelehnt, und ohne `expires_at` bekommt sie die 90 Tage. Ein Export trägt jedes neue Feld, die Zahlen zum
  letzten Treffer eingeschlossen; seit 4.6.2 übernimmt ein Import über `PUT /api/rules` weder den Ersteller noch die Zahlen aus
  der Datei.
* **API.** `GET /api/rules/exceptions?rule=&kind=&site=&state=&text=` (`state` ist `active`, `expiring` für die nächsten 14 Tage,
  `expired` oder `no_expiry`; `site=local` ist das lokale Netz; eine Ausnahme, die keinen Standort nennt, gilt für jeden Standort
  und wird bei jedem aufgeführt) listet jede Ausnahme, die der Aufrufer lesen darf, mit `id`, `rule`, `kind`, `value`, `site`,
  `reason`, `expires_at`, `state`, `created_by`, `created_at`, `last_matched_at` und `match_count` und einer `summary`, wie viele
  enden oder abgelaufen sind. `POST /api/rules/exceptions` legt eine an (`rule`, `kind`, `value`, optional `site` und `note`,
  erforderlich `reason`, sowie `expires_in_days`, `expires_at` oder `no_expiry: true`);
  `POST /api/rules/exceptions/{id}/renew` verlängert; `DELETE /api/rules/exceptions/{id}` löscht. Jedes schreibt den Audit-Eintrag
  `rules.exception_add`, `rules.exception_renew` oder `rules.exception_delete`.

## Eine Behebung prüfen und ein Risiko akzeptieren

Jeder Befund auf der Seite **Befunde** hat zwei Schaltflächen.

**Erneut prüfen** (Editoren und Administratoren) sieht erneut nach und antwortet je Gerät:

| Antwort | Bedeutung |
|---|---|
| **Behoben** | bei einem offenen Port: DENIS hat das Gerät gerade gescannt, und der Port ist geschlossen. Bei einem Registerbefund (kein Besitzer, nicht geprüft, Garantie…): Das Register zeigt ihn nicht mehr. |
| **Weiterhin vorhanden** | gerade gescannt, und der Port ist noch offen, oder das Register zeigt ihn noch |
| **Keine Antwort** | das Gerät hat auf den Scan nicht geantwortet (vielleicht ist es aus), sodass *nichts bestätigt* ist: Ein stilles Gerät wird nicht als „behoben“ behandelt |
| **Von Scans ausgeschlossen** | die Adresse liegt in einem `--exclude`-Bereich: DENIS tastet sie nie an |
| **Nicht gescannt** | Industriegeräte werden **nie** gescannt (prüfen Sie das Gerät und aktualisieren Sie seine Ports von Hand); oder dieses DENIS kann nicht tasten (Betrachtermodus `denis serve` oder `--passive-only`), in dem Fall sagt es das |

Die neue Portliste wird auch ins Register geschrieben. Sie können ein Gerät prüfen (die Schaltfläche *Prüfen* in der Liste der
akzeptierten) oder jedes Gerät eines Befunds.

Ein Befund zeigt außerdem **In Vorfall #12 gesehen** für jeden [Vorfall](incidents.md#zugehörige-befunde), in dem eines seiner
Geräte erschienen ist (noch offen oder in den letzten 30 Tagen aktiv). Es ist ein Link, kein Zustand: Das Abschließen des Vorfalls
schließt den Befund nicht, und das Beheben des Befunds schließt den Vorfall nicht.

**Dieses Risiko akzeptieren …** (nur Administratoren, weil es eine Entscheidung über ein Risiko ist) entfernt gewählte
Geräte aus einem
Befund und hält fest, wer es akzeptiert hat, wann, **warum** (erforderlich: Das liest ein Prüfer) und für wie lange (30, 90, 180
Tage, ein Jahr oder bis zur Rücknahme). Akzeptierte Risiken sind unter den Befunden mit ihrem Enddatum aufgeführt (hervorgehoben,
wenn es innerhalb von zwei Wochen liegt) und können jederzeit **zurückgezogen** werden. Wenn die Zeit um ist, zählt der Befund
von selbst wieder. Eine Entscheidung besteht nur, solange das Problem besteht: Ist das Gerät behoben, sagt der Eintrag *das
Problem ist weg*.

**Akzeptierte Risiken werden beobachtet** (einmal je Stunde, im Hintergrund):

* **Warnungen vor dem Ende**: ein Ereignis `risk_expiring` (Schweregrad niedrig, sodass es an Ihre Benachrichtigungskanäle gehen
  kann) 14 Tage und erneut 3 Tage vor dem Ende einer Entscheidung und `risk_expired`, wenn sie geendet hat und wieder zählt.
* **Etwas Neues unter einer alten Entscheidung**: Eine Entscheidung gilt für den ganzen Befund auf diesem Gerät, auch für eine
  Schwachstelle oder ein Produkt, das dort später auftaucht. Wenn das geschieht, nennen ein Ereignis `risk_changed` (Schweregrad
  mittel) und ein Audit-Eintrag (`risk.changed`, durch *system*) einmal, was neu ist; die Entscheidung selbst bleibt, bis ein
  Mensch sie ändert.
* **Erneute Prüfungen**: Einmal am Tag scannt DENIS die akzeptierten *Offene-Port*-Befunde erneut (nur diese Geräte, nie
  Industriegeräte, und nur, wenn die Konsole scannen kann), sodass eine Behebung bemerkt wird, ohne dass jemand auf *Prüfen*
  drückt.
* **Problem weg**: ein Ereignis `risk_gone` mit `info` und ein Audit-Eintrag (`risk.gone`, durch *system*), wenn das Problem nicht
  mehr da ist. Die Entscheidung wird nie automatisch zurückgezogen: Das bleibt Sache eines Menschen. Wenn das Problem zurückkommt
  und wieder verschwindet, wird es erneut vermerkt.
Das Akzeptieren wird ins [Audit-Protokoll](tour.md#audit-protokoll-administratoren) geschrieben (`risk.accept` / `risk.revoke`,
mit der Begründung), und akzeptierte Risiken erscheinen in den **gespeicherten Berichten** und als `denis_accepted_risks` in
`/metrics`. API: `GET/POST /api/risk-acceptances`, `DELETE /api/risk-acceptances/{id}`, `POST /api/findings/{id}/verify` (siehe
die [API-Referenz](api.md)). Das Löschen eines Geräts oder *Alle Daten löschen* entfernt seine akzeptierten Risiken.

## Wenn die Erkennung überlastet ist

Jede Regel wird gemessen. Wenn eine Regel viel langsamer als ihr Budget ist (mehr als viermal so lang, in drei ihrer letzten sechs
Läufe), verzögert sie die gesamte Erkennung, und danach kann die Erfassung Pakete verlieren. Was DENIS dann tut, ist **Ihre Wahl**
(Seite Regeln, **Einstellungen für alle Regeln**, **Leistungsschutz**; Administratoren ändern es, und es wird auditiert):

* **Die Regel pausieren, die die Erkennung überlastet** (Standard für die neueren eingebauten IT-Regeln und für Ihre eigenen
  IT-Regeln): Die eine langsame Regel wird übersprungen, jede andere läuft weiter, und nichts geschieht stillschweigend: Die
  Zustandsseite sagt, welche Regel pausiert wurde und warum, die Seite Regeln markiert sie **Pausiert: zu langsam**, die
  Administratoren erhalten eine Meldung (höchstens eine je Regel alle sechs Stunden), und das Audit-Protokoll hält es fest. Nach 30
  Minuten versucht DENIS die Regel erneut mit wenig Arbeit, und wenn drei Läufe in Folge schnell genug sind, **läuft sie von
  selbst wieder** (auch auditiert); eine Regel, die wieder langsam ist, wartet länger, auch nach einem Neustart. Ein
  Administrator kann sie jederzeit mit **Erneut ausführen** in den Details der Regel oder unter Zustand, Erkennungsregeln wieder
  einschalten.
* **Alle Regeln weiterlaufen lassen und in Kauf nehmen, dass Pakete verloren gehen können:** Nichts wird pausiert, über die Regel
  wird nur gewarnt, und Paketverlust wird auf der Zustandsseite und durch eine Meldung berichtet.

**Industrielle Regeln** haben ihre eigene Einstellung und stehen standardmäßig auf *nur warnen*: Eine pausierte industrielle Regel
hört auf, Ihr Industrienetz zu überwachen, daher pausiert DENIS eine nur, wenn Sie das wählen, nach einer deutlichen Warnung.

**Einige Regeln werden nie pausiert**, was auch immer Sie wählen, es wird nur vor ihnen gewarnt: jede Regel, die nie stillgehalten
wird (Bedrohungsliste, nicht autorisiertes DHCP und Router-Advertisements, DHCP-Änderungen, Sweeps, Segmentierung,
Fingerprint-Änderungen, ein geändertes Gateway und die industriellen Befehls- und Schreibregeln), die sicherheitskritischen
industriellen Regeln (`ot_program_upload`, `ot_concurrent_masters`, `ot_identity_changed`), `dns_threat_domain`,
`threat_list_domain`, `threat_list_url`, `threat_list_address`, `inbound_then_fetch`, `mac_flood`, `llmnr_nbns_responder` und die
Regeln, aus denen sie gebildet werden, sowie jede eingebaute Regel von 4.2 und früher. Die vollständige Liste, die Zahlen und die
Metriken stehen unter [Betrieb](operations.md#wenn-eine-regel-pausiert-oder-die-erkennung-überlastet-ist). Paketverlust durch
Überlast wird berichtet: Die Zustandsseite zeigt ihn, und eine hohe Meldung wird gesendet, wenn Verkehr verloren ging, während die
Erkennung weit hinterher war.

## Bestätigen und Fehlalarme

**Bestätigen** Sie eine Warnung, sobald sie bearbeitet ist, optional mit einem Grund (*gelöst*, *Fehlalarm*, *erwartetes
Verhalten*). Sie zählt dann nicht mehr zum Risiko des Geräts (und Sie können *Rückgängig* machen). Die Wahl von *Fehlalarm* oder
*erwartetes Verhalten* bietet an, die passende Ausnahme im selben Schritt hinzuzufügen. Mehrere Warnungen können angehakt und
gemeinsam bestätigt werden, und dieselbe Warnungsart, die sich für dasselbe Gerät wiederholt, wird zu einer aufklappbaren Zeile
zusammengefasst.
Bei einem wiederkehrenden harmlosen Muster senken Sie lieber das Gewicht dieser Regel oder erhöhen `--min-score`, als Warnungen zu
ignorieren. Wiederholungen werden durch Wartezeiten unterdrückt, sodass eine Warnung keine Flut ist.

## Das ist normal und wie nützlich jede Regel ist

Im Dialog einer Warnung schließt **Das ist normal …** (Editoren und Administratoren) die Warnung als erwartetes Verhalten und hält
spätere ähnliche Warnungen aus der Liste heraus. Sie wählen, wie weit (*Diese Regel bei diesem Gerät*; *Dieses Gerät und dieses
Ziel*; *alles Gewöhnliche auf diesem Gerät*) und wie lange (standardmäßig 90 Tage, 1 bis 365), mit einer optionalen Notiz. Ein
Administrator der ganzen Installation (kein Standortadministrator, kein API-Token) darf auch **Kein Ablauf (nur
Administratoren)** wählen (4.6.2): Die Konsole warnt dann, dass eine solche Ausnahme spätere Warnungen derselben Art dauerhaft
verbirgt, bis jemand sie unter *Regeln → Unterdrückt durch „Das ist normal“* entfernt, wo sie als *Kein Ablauf* geführt ist.
Nichts wird gelöscht: Die abgedeckten Warnungen werden als stille Einträge mit dem Grund und wer die Ausnahme gemacht hat
gespeichert, **Ruhige anzeigen** listet sie, und die tägliche Zusammenfassung und die Zähler zählen sie. Sie deckt nie ab, was
immer gesehen werden muss: Warnungen zu Adressansprüchen und neuen Geräten, einen riskanten Port, eine Adresse auf der
Bedrohungsliste, eine große Übertragung, Ihre eigenen Regeln (sie haben ihre eigenen Ausnahmen) und industrielle Warnungen hohen
Schweregrads; die Wahl für das ganze Gerät deckt nie eine industrielle oder hochgradige Warnung ab. Ein Administrator entfernt
eine Ausnahme unter *Regeln → Unterdrückt durch „Das ist normal“*, und eine abgelaufene endet von selbst.

![Das ist normal: wie weit, wie lange](../../docs/img/this-is-normal.png)

DENIS zählt außerdem je Regel und Tag, was aus jeder Warnung wurde: wie viele ausgelöst, stillgehalten, bearbeitet (*gelöst*,
*Fehlalarm*, *erwartet*), automatisch geschlossen oder in einen Vorfall gesteckt wurden und wie viele nach einer Woche niemand
geprüft hat. **Regeln → Wie nützlich ist jede Regel** zeigt die letzten 30 oder 90 Tage mit einem CSV-Link. Nur Anzahlen werden
gehalten (keine Adressen), 400 Tage lang, auf diesem System; nichts wird irgendwohin gesendet. Eine Regel, bei der mindestens 20
Warnungen ausgelöst wurden und auf weniger als ein Zehntel reagiert wurde, erhält einen Vorschlag: den Schwellenwert anheben, sie
auf ein Profil beschränken oder in die Zusammenfassung verschieben. „Darauf reagiert“ heißt als gelöst geschlossen; eine Warnung,
die niemand angesehen hat, wird nicht als Fehlalarm gezählt.

![Wie nützlich ist jede Regel](../../docs/img/rule-outcomes.png)

API: `POST /api/alerts/{id}/normal`, `GET /api/rules/normal/suppressed`, `GET /api/rules/outcomes` (und `.csv`); siehe die
[API-Referenz](api.md). Die Einstellungen, die Routinewarnungen von selbst still halten, stehen unter
[Alarmierung](alerting.md#was-denis-ruhig-hält).

## Probezeiten (in 4.4.1 entfernt)

DENIS 4.4.0 konnte eine Regel in eine *Probezeit* setzen: wie üblich beurteilt, ihre Warnungen nur gezählt. Seit 4.4.1 gibt es
**keine Probezeit**: Eine Regel ist ein oder aus, mit einem Schalter in jeder Zeile, und was ein ist, urteilt und löst
Warnungen aus. Das hält eine Bedeutung für den Schalter.

* **Eine Regel, die beim Start von 4.4.1 in einer Probezeit war, wird ausgeschaltet** (eine eingebaute Regel erhält Gewicht 0,
  eine eigene wird aus gespeichert), einmalig, mit einem Eintrag im Audit-Protokoll (`rules.trial_ended_by_update`) und **einer
  Meldung im Benachrichtigungszentrum, die die Regeln nennt**.
  Sie ist aus, nicht ein, weil eine Regel in der Probezeit nie eine Warnung gesendet hat: Sie still einzuschalten würde
  Benachrichtigungen, Vorfälle und Reaktionen starten, denen niemand zugestimmt hat. Schalten Sie sie mit ihrem Schalter ein,
  wenn Sie sie wollen. Nichts geht verloren: Die Datensätze „hätte ausgelöst“ bleiben als gewöhnliche Datensätze gespeichert, und
  die Zählungen je Tag bleiben in den Zählungen von *Wie nützlich ist jede Regel* (die Spalte `trial` ihrer CSV bleibt, mit den
  Werten der Tage vor 4.4.1).
* **Die API.** `PUT /api/rules/trial/{rule}` und `PUT /api/rules/trial-default` antworten `410 Gone` (*Trials were removed in
  4.4.1; turn the rule on or off instead.*); `GET /api/rules/trial` antwortet mit einer leeren Liste. Die Schlüssel `trial` und
  `trial_default` von `PUT /api/rules` werden angenommen und **ignoriert** (die Antwort listet sie als `ignored`), sodass eine von
  4.4.0 exportierte Regeldatei weiterhin importiert wird.
  Der beurteilte Grund `trial` bleibt als Wort für die Geschichte alter Daten (*Testphase (vor 4.4.1)*).

## Neue Regeln in einer Version

Eine Version kann neue Regeln bringen. Auf einer bereits bestehenden Installation **kommt eine in einer Version neue Regel
ausgeschaltet an**: Sie beurteilt nichts und wird nicht als aktivierte Erkennung gezählt, bis Sie sie einschalten. Das ist
Absicht: Eine neue Regel beginnt nie überraschend Warnungen auszulösen. Eine neue Regel hat keinen eigenen Abschnitt und keinen
Wartezustand: Sie steht in ihrer Gruppe zwischen den anderen Regeln, **aus**, und trägt eine kleine Markierung.

![Der Filter Neu in 4.4.0 mit seinem Streifen: Alle einschalten, Die empfohlenen einschalten, Alle als geprüft markieren, und die Markierung an jeder neuen Regel zwischen den anderen ihrer Gruppe](../../docs/img/rules-new.png)

* **Die Markierung.** **Neu in 4.4.0** (die Version, die Sie installiert haben, so wie das Änderungsprotokoll sie nennt) nach dem
  Namen der Regel, mit **Empfohlen** daneben, wenn die Regel wenige Fehlalarme hat. Die Markierung verschwindet, wenn Sie **die
  Regel einschalten** (ihr Schalter oder *Alle einschalten*) oder **sie als geprüft markieren** (*Als geprüft markieren* in ihren
  Details oder *Alle als geprüft markieren*), und kommt nie zurück; eine wieder ausgeschaltete Regel bekommt sie nicht erneut.
  Eine Regel, die in einer späteren Version ankommt, trägt die Markierung dieser Version.
* **Der Filter und der Streifen.** Der Filter **Neu in 4.4.0 (n)** zeigt nur die Regeln, die noch die Markierung tragen, und eine
  Zeile über der Liste sagt **n neue Regeln kamen mit 4.4.0 und sind aus** mit drei Schaltflächen: **Alle n einschalten**, **Die m
  empfohlenen einschalten** und **Alle als geprüft markieren** (das entfernt nur die Markierungen; nichts wird eingeschaltet).
  Jede antwortet mit einer Meldung mit **Rückgängig**. Der Chip und der Streifen verschwinden mit der letzten Markierung. Ein
  Betrachter sieht den Satz ohne die Schaltflächen. Auf einer neuen Installation lautet der Streifen *Die 2 empfohlenen Regeln von
  4.4.0 sind eingeschaltet. 10 weitere sind aus.*
* **Der Schalter entscheidet.** Das Einschalten einer neuen Regel mit ihrem Schalter schaltet sie ein und hält die Entscheidung
  fest (auditiert als `rules.new_accept` mit `mode: "switch"`); in 4.4.0 antwortete der Schalter einer noch wartenden Regel *ein*
  und änderte nichts, was 4.4.1 behebt.
* **Die Meldung.** Die Übersicht zeigt *4.4.0 brachte n neue Regeln. Sie sind aus.* mit dem Link *Prüfen* (zum Filter, auch
  `#rules/new`), und die tägliche Zusammenfassung sagt *n neue Regeln von 4.4.0 sind aus, bis Sie sie einschalten.* Beides verschwindet
  mit der letzten Markierung.
* **Eine neue Installation** bekommt die *empfohlenen* neuen Regeln eingeschaltet; die anderen sind aus wie bei einem Upgrade. Eine
  Datenbank zählt als neu, wenn sie von einem Build erstellt wurde, der diesen Regelsatz kennt (ihr Installationsdatensatz trägt
  `rule_set` 4.4 oder neuer, auch bei einem Vorab-Build, der noch 4.3.0 versioniert ist); jede andere Datenbank ist ein Upgrade.
  Der erste Start schreibt diese Entscheidung einmal (Einstellung `rules.intake`), sodass sie sich später nicht ändern kann.
* **Die empfohlenen Regeln einer neuen Version von selbst einschalten** (*Einstellungen für alle Regeln*, **standardmäßig aus**).
  Ist es ein, werden die empfohlenen Regeln, die eine Version bringt, von selbst eingeschaltet, einmal, mit einem Audit-Eintrag
  (`rules.new_auto`); die anderen bleiben aus. Ohne diese Einstellung **wird für Sie nichts eingeschaltet**.

Unter der Haube hat eine neue Regel, über die niemand entschieden hat, das Gewicht 0 (dasselbe wie ausschalten), und die Regel wird
gar nicht ausgeführt, wenn sie eine eigene Zeile zum Verarbeitungsaufwand hat (sie wird nicht gemessen und auf der Zustandsseite
nicht als laufend gezeigt). Das Entscheiden hält nur die Entscheidung fest (Einstellung `rules.intake`, und
`rules.accepted_version`, sobald nichts mehr die Markierung trägt); die Regel startet bei der nächsten Aktualisierung der Regeln,
innerhalb von Sekunden. Eine Regel, die Sie selbst schon auf Gewicht 0 gesetzt hatten, bleibt aus. Regeln, die nicht neu sind,
werden in keiner Weise angerührt.

API: `GET /api/rules` trägt für jede Regel `since`, `recommended`, `new`, `never_quiet`, `paused` und `impact` und oben
`new_rules` (`{version, release, total, off, recommended_off, origin}`); `GET /api/rules/new` (jeder angemeldete Leser) listet die
neuen Regeln mit ihrem Zustand (`waiting`, `on`, `off`); `POST /api/rules/new/accept` mit
`{mode: all|recommended|ids|reviewed|undo, ids?}` (`all` schaltet jede neue Regel ein, `recommended` die empfohlenen, `ids` die
genannten, `reviewed` entfernt die Markierungen und schaltet nichts ein, `undo` nimmt eine Entscheidung zurück: Die Regeln sind
wieder neu und aus; `trial` wird mit 400 *trials are no longer offered* abgelehnt, `off` ist der alte Name von `reviewed`) und
`PUT /api/rules/new/auto` mit `{enabled}` (Administrator; Klasse Konfigurieren auf einem entfernten Master). Auditiert als
`rules.new_accept`, `rules.new_reviewed` und `rules.new_auto_setting`. Siehe die [API-Referenz](api.md).

## Verarbeitungsaufwand

![Zeilen der Seite Regeln: eine durch den Überlastschutz pausierte Regel mit Erneut ausführen, eine Regel, die immer warnt, und eine neue Regel mit ihrer Markierung und ihren Details](../../docs/img/rules-row.png)

**Verarbeitungsaufwand** ist, wie viel ihres Zeitbudgets eine Regel bei ihren letzten Prüfungen auf diesem Rechner verbraucht hat.
Jede Regel hat ein Budget je Prüfung (ein Verkehrsfenster oder ein Schreibvorgang des Inventars): *niedrig* bedeutet unter einem
Zehntel davon, *mittel* unter der Hälfte, *hoch* die Hälfte oder mehr. *Noch nicht gemessen* heißt, die Regel ist seit dem Start
von DENIS nicht gelaufen (eine ausgeschaltete Regel wird nicht ausgeführt); *Nicht gemessen (Zeitgeber)* ist eine Regel, die
alle paar Sekunden auf einem Zeitgeber läuft, nicht auf Verkehr, und fast nichts kostet. Das Wort steht in **jeder**
Regelzeile, mit einem Tooltip, der die Zahlen angibt (*0.4 ms of 1 ms per check*) und sagt, wann die Regel zusammen mit anderen
desselben Durchlaufs gemessen wird (eine Regel von 4.2 oder früher teilt sich einen Durchlauf mit ihren Nachbarn, und Ihre eigenen
Regeln einer Art teilen sich eine Zahl). Es ersetzt die Spalte *Cost* von 4.4.0, die die Kosten-*Klasse* war, auf die eine Regel
gebaut wurde, nur für die neuen Regeln gezeigt; die Zahl wird jetzt gemessen und ist für alle gleich.

Eine Regel, die weit über ihrem Budget liegt, verzögert die gesamte Erkennung; was DENIS dann tut, wird unter *Leistungsschutz* in
*Einstellungen für alle Regeln* festgelegt (siehe [Wenn die Erkennung überlastet ist](#wenn-die-erkennung-überlastet-ist)). Eine
Regel, die der Schutz pausiert hat, bleibt in Ihren Einstellungen **ein**, zeigt die Markierung **Pausiert: zu langsam** und in
ihren Details die Schaltfläche **Erneut ausführen**. Dieselben Zahlen, in Millisekunden, stehen auf der Zustandsseite unter
*Erkennungsregeln*; der Server berechnet das Wort (`impact` von `GET /api/rules`:
`{word: low|medium|high|not_measured|not_timed, budget_micros, measured_micros, shared_with}`).

## Was würde das ändern

Bevor Sie ein **Gewicht**, eine **Mindestbewertung**, eine **Ausnahme** oder den **Zustand** einer Regel (ein, aus) speichern, kann
DENIS sagen, was dieselbe Änderung mit den Warnungen der letzten 30 Tage getan hätte, zum Beispiel: *In den letzten 30 Tagen
hätte dies 12 statt 40 Warnungen ausgelöst (28 weniger, davon 2, auf die Sie reagiert haben).* Es ist ein Lesen: Es ändert nichts
und blockiert nie das Speichern.

* **Wo es erscheint.** Ein kleines Feld *Was würde das ändern?* unter dem Gewicht und *Warnen erst ab Wert* einer Regel (auch beim
  Verwenden der Schaltflächen *Leiser / Normal / Lauter*), unter der allgemeinen Mindestbewertung, unter dem Formular, das eine
  Ausnahme hinzufügt (sobald Sie gewählt haben, was ausgenommen wird, bevor Sie auf *Hinzufügen* drücken), und im Regeldialog
  einer gespeicherten eigenen Regel, wenn Sie sie ausschalten. Es wartet einen Moment nach dem letzten Tastendruck, stellt eine
  Frage nach der anderen, zeigt *Die letzten 30 Tage werden geprüft …*, während es arbeitet, und sagt *Die Auswirkung konnte nicht
  geprüft werden*, wenn es fehlschlägt.
* **Was es zählt.** Die im Fenster ausgelösten Warnungen und die Warnungen, die es gegeben hätte, die Differenz, auf wie viele der
  entfernten **Sie reagiert haben** (von einer Person bestätigt, Teil eines Vorfalls oder Teil eines Vorfalls, der eine Reaktion
  erhielt; eine durch die Uhr geschlossene Warnung wird nicht als reagiert gezählt), die drei Geräte, die sich am meisten ändern,
  und eine Zahl je Tag.
* **Warum es exakt ist.** Eine Warnung wird mit ihrer Regel, ihrem Gerät, ihrer Zeit und ihrer Bewertung nach dem Gewicht der Regel
  gespeichert, und die Mindestbewertungen und Ausnahmen werden an der einen Stelle angewendet, an der eine Warnung gespeichert
  wird. Die gespeicherte Bewertung, mit dem neuen Gewicht geteilt durch das geltende skaliert und gegen das neue Minimum oder die
  neue Ausnahme genau so beurteilt, wie es der Warnungsweg tut, ergibt also, was ausgelöst worden wäre. Zwei Vorbehalte, in der
  Konsole gesagt: Als zur Zeit einer alten Warnung geltendes Gewicht wird das heute gespeicherte angenommen (die Einstellungen
  führen keinen Verlauf), sodass eine Bewertung an einer Grenze um einen Punkt abweichen kann; und ein gespeichertes Ereignis, das
  die heutigen Einstellungen nicht erklären (zum Beispiel wurde das allgemeine Minimum inzwischen geändert), wird **so gezählt,
  wie es war**, und als *passen nicht zu den heutigen Einstellungen* gemeldet, sodass eine Änderung, die nichts ändert, immer die gespeicherten
  Zahlen ergibt.
* **Was es nicht behauptet.** Es kann nicht sehen, was nie gespeichert wurde. Eine Änderung, die Warnungen **erhöht** (ein höheres
  Gewicht, ein niedrigeres Minimum, eine Ausnahme wegnehmen, eine Regel einschalten), kann nur gespeicherte Ereignisse zählen, daher
  sagt es *mindestens* und dass es eine Untergrenze ist. Das **Entfernen einer Ausnahme** lässt sich gar nicht simulieren (was sie
  verbarg, wurde nie gespeichert), ebenso wenig ein **Parameter** eines Detektors (ein Schwellenwert, ein Fenster): Das hängt davon
  ab, was DENIS über jedes Gerät gelernt hat, was nicht mit jeder Warnung aufbewahrt wird. Für diese sagt die Antwort das offen und
  gibt **keine Zahl**. Eine Regel, die aus ist und nichts in der Geschichte hat, sagt das, statt 0 zu zeigen.
* **Grenzen.** Höchstens 30 Tage und 50.000 gespeicherte Ereignisse werden gelesen, neueste zuerst, in Seiten; wenn die Obergrenze
  den Durchlauf stoppt, sagt das Feld, wie weit die Zahlen zurückreichen. Gezählt werden nur die Warnungen der Standorte, die Sie
  lesen dürfen (ein auf einige Standorte beschränkter Betrachter sieht nur diese), und der Aufruf schreibt nichts (ein Test führt
  ihn auf einer nur lesend geöffneten Datenbank aus).

API: `POST /api/rules/what-if` mit `{change, days?, site?}`, wobei `change` eines ist von
`{kind: "weight", rule, value}`, `{kind: "min_score", rule?, value}` (ohne `rule`: das allgemeine Minimum; `value: null` entfernt
das eigene Minimum einer Regel), `{kind: "exception", rule, scope: {kind, value}}`, `{kind: "exception_remove", rule}`,
`{kind: "mode", rule, state: "on"|"off"}` (`"trial"` wird nicht mehr angeboten) oder `{kind: "param"}`. Jeder angemeldete Leser
darf ihn aufrufen (Rolle Betrachter; API-Tokens im Bereich *Warnungen*; die Klasse Konfigurieren auf einem entfernten Master, wie
beim Probelauf). Siehe die [API-Referenz](api.md).

## Warum gewarnt wurde und warum nicht

Zwei Fragen, die Menschen zu einer Regel stellen: *Warum habe ich das bekommen?* und *Warum hat das nicht gewarnt?* DENIS
beantwortet beide aus dem, was es entschieden hat, ohne Arbeit für jedes Paket hinzuzufügen. Die Arbeit geschieht dort, wo eine
Entscheidung getroffen wird, nie je Paket oder je Datensatz.

![Ein Warnungsdialog mit geöffnetem „Warum Sie das erhalten haben“ und dem Block Benachrichtigungen mit einer Zeile je Kanal (ein Bild aus der Zeit vor 4.6.0, als der Abschnitt „Warum Sie das erhalten haben“ hieß)](../../docs/img/alert-why.png)

* **Warum Sie das erhalten haben.** Eine in 4.4 oder später ausgelöste Warnung trägt in ihren Details die Einstellungen, die für
  sie galten: das Gewicht der Regel, die Mindestbewertung und woher sie kam (die eigene der Regel, die für alle Regeln oder die
  Standard-Mindestbewertung), ob ruhige Warnungen an waren und das Ruheprofil des Geräts, die geprüften Ausnahmen (benannt,
  höchstens acht, mit der Zahl der übrigen) und wie viele *Das ist normal*-Entscheidungen geprüft wurden. Seit 4.6.0 zeigt das
  Warnungsfenster sie im eingeklappten Abschnitt **Bewertung und Regeldetails** (bis 4.6.0 **Warum Sie das erhalten haben**, neben
  **Warum diese Bewertung**), unter *Wie die Regel es beurteilt hat*, nach den bewerteten Gründen und mit einem Link zur Regel;
  ein Gerät in der Liste der geprüften Ausnahmen wird benannt, nicht als `device:20` gezeigt. Die Überschrift des Abschnitts nennt
  die Bewertung, die Zahl der Gründe, das Minimum und dass keine Ausnahme galt. Eine vor 4.4 gespeicherte Warnung hat keinen
  solchen Block und zeigt dort nur ihre bewerteten Gründe. Er wird dort geschrieben, wo eine Warnung gespeichert wird, und nur für
  eine ausgelöste Warnung; die Regeln selbst werden nicht geändert.
* **Warum es nicht gewarnt hat.** Wenn eine Regel entscheidet, etwas nicht auszulösen, was sie gerade tun wollte, notiert DENIS
  das: die Regel, das Gerät, die Zeit und den Grund. Die letzten 64 solcher Entscheidungen jeder Regel werden behalten sowie eine
  Zählung je Grund. Dieselbe Entscheidung über dasselbe Gerät wird in eine Zeile mit Anzahl zusammengefasst, sodass ein durch eine
  Wartezeit gehaltenes Gerät die anderen nicht verdrängt. Die Liste wird **nur im Speicher gehalten**: Sie beginnt nach einem
  Neustart leer, und die Konsole sagt *seit dem letzten Neustart*. Sie hält nie mehr als 64 Zeilen für eine Regel oder Zeilen für mehr
  als 96 Regeln gleichzeitig (die am längsten nicht genutzte Regel fällt zuerst heraus); ihr Speicher ist im selben Budget wie die
  neuen Regeln angegeben (höchstens etwa 0,7 MB).
* **Die Gründe.** `learning` (das Gerät oder das ganze Netz nach *Restart learning mode* lernt noch; mit den verbleibenden Tagen),
  `below_min_score` (die Bewertung lag unter dem Minimum), `exception` (eine von Ihnen gesetzte Ausnahme deckt das Gerät ab;
  welche und wann sie endet), `expired` (eine von Ihnen gesetzte Ausnahme würde das Gerät abdecken, ist aber abgelaufen, daher
  wurde die Warnung ausgelöst), `cooldown` (dieselbe Warnung wurde vor kurzem ausgelöst), `quiet` (als stiller Eintrag
  aufgezeichnet; welcher stille Grund), `normal` (Sie haben es als normal markiert), `trial` (nur in Datensätzen von 4.4.0: Die
  Regel war in einer Probezeit), `held` (*neue Regel, aus*: eine neue Regel, die aus ist, bis Sie sie einschalten),
  `paused_by_meter` (*pausiert: zu langsam*: Die Regel brauchte zu lange, und der Überlastschutz hat sie pausiert),
  `needs_traffic_analysis` (die Regel braucht eine Quelle, die nicht eingeschaltet ist), `excluded_type` (die Regel lässt diese
  Art von Gerät aus), `off` (die Regel ist ausgeschaltet), `waiting` (eine Regel mit einer Zählung oder Abfolge, die sie noch nicht
  erreicht hat) und seit 4.5 `needs_sequences` (*braucht Abfolgen und Zählungen*: eine eigene Regel mit einer Zählung oder Abfolge,
  während *Abfolgen und Zählungen* aus ist; vor 4.5 wurde dies als `needs_traffic_analysis` gemeldet) und seit 4.10.0 `usual` (*für
  dieses Gerät üblich*: Das Gerät tut dies an mehreren Tagen, und diesmal war es nicht größer als üblich; `lan_sweep`). `off`,
  `held`, `paused_by_meter`, `trial`, `needs_traffic_analysis`, `needs_sequences` und `learning` für ein Gerät sind Zustände, keine
  Ereignisse: Sie werden ermittelt, wenn Sie fragen, nicht aufgezeichnet, während die Erkennung läuft. `excluded_type` wird von
  `lan_sweep` für einen Access Point notiert (seit 4.10.0).
* **Wo es erscheint.** In der Zeile einer Regel ein kleines Tag *N nicht ausgelöst* (mit den Zählungen je Grund beim Darüberfahren) und
  in ihren Details ein Abschnitt **Warum es nicht ausgelöst hat** mit den Zuständen, die sie jetzt vom Auslösen abhalten, und
  ihren letzten Entscheidungen. Bei einem Gerät die Liste **Regeln, die dieses Gerät geprüft haben** (die neueste Entscheidung jeder
  Regel, zum Beispiel *Cooldown, 10:42, nicht ausgelöst*), ob das Gerät noch lernt, und die Regeln, die gar nicht urteilen (aus,
  zurückgehalten, pausiert, Quelle fehlt).
* **Was es nicht behauptet.** Es listet nicht jeden Kandidaten, den eine Regel betrachtet hat: Eine Regel, die nichts
  Ungewöhnliches findet, entscheidet nichts und hinterlässt keine Zeile. Einige eingebaute Regeln notieren eine Wartezeit, wo sie
  eine zurückhalten; die anderen zeigen die Gründe, die an der einen Stelle entschieden werden, an der Warnungen gespeichert werden
  (Mindestbewertung, Ausnahmen, still, *Das ist normal*, von Hand neu gestartetes Lernen). Zähler und Listen gelten für die ganze
  Installation; eine auf einige Standorte beschränkte Person sieht nur die Geräte ihrer Standorte und ihren Anteil der Zählungen.

API: `GET /api/rules/{rule}/judgements?asset=` (die letzten Entscheidungen der Regel, die Zählungen, die Zustände und mit `asset`
das Lernen dieses Geräts) und `GET /api/assets/{id}/judgements` (das Gerätefeld). Jeder angemeldete Leser darf sie aufrufen (Rolle
Betrachter; API-Tokens in den Bereichen *Warnungen* und *Inventar*; Leseklasse auf einem entfernten Master). Siehe die
[API-Referenz](api.md).

## Lernmodus und das Vergessen einer Baseline

Außer der anfänglichen Lernphase kann ein Administrator den **Lernmodus** für das ganze Netz **fortsetzen**, für 1 bis 7 Tage
(*Regeln* → *Lernmodus fortsetzen*), etwa nach einer Änderung, die so groß ist, dass die vorhandenen Baselines keinen fairen
Vergleich mehr erlauben (ein neuer Switch, ein umadressiertes Subnetz, ein Schwung neuer Geräte). Er pausiert nur die Warnungen;
jedes Gerät lernt darunter weiter. **Alle gelernten Baseline-Daten vergessen** (dieselbe Stelle, mit eingetippter Bestätigung) ist
das echte Zurücksetzen: Die Ziele, Ports, das Volumen und die aktiven Stunden jedes Geräts beginnen bei null.
Ein Ziel nach dem anderen kann aus der Baseline eines Geräts in seinem Feld entfernt werden oder unter *Regeln* → *Ausnahmen,
akzeptierte Risiken & Baseline*.

**Eine verlorene Warnung bringt DENIS das Verhalten nicht bei.** Wenn eine Warnung nicht gespeichert werden konnte (die Datenbank
war kurz nicht erreichbar), wird zurückgenommen, was die Regel dafür gelernt hatte (die Ziele und Ports von `new_destination` und
`new_port`, ein DHCP-, DHCPv6- oder Router-Advertisement-Server, ein DNS-Resolver, eine industrielle Konversation, ein
Administrationsprotokoll, das ein Gerät bereitstellt), sodass die nächste Sichtung erneut warnt. Zu einer Warnung gehörender
gelernter Zustand wird erst auf die Platte geschrieben, nachdem die Warnung selbst gespeichert ist, sodass dies auch über einen
Neustart gilt. Die Verzögerung beträgt wenige Millisekunden; kommt die Bestätigung nie an, wird das Speichern nach zwei Minuten
fortgesetzt. Dasselbe gilt für die Wiederholungsgrenzen, die eine verlorene Warnung scharfgestellt hat: die sechsstündige Grenze
je Verbindung von `segmentation_violation`, der Tag von `new_on_port`, die Stunde je Quellnetz von `inbound_from_public` (für jedes
Gerät, das die Warnung genannt hat) und die halbe Stunde von `new_device_burst` werden aufgehoben, sodass das nächste Vorkommen
warnt. Eine Regel, die bei bestimmten Daten scheitert (ein Fehler in DENIS, auf der Zustandsseite unter *Fehler* gezählt), gibt
beim nächsten Speichern zurück, was sie aus diesen Daten gelernt hatte, sodass diese Daten warnen, wenn sie erneut gesehen werden.
Ein Gerät, dessen Baseline nicht gespeichert werden konnte, wird bei den nächsten Speichervorgängen erneut versucht (insgesamt
drei).

**Ein Gerät, das für einen Moment nicht gelesen werden kann, kostet nicht seine Warnung.** Eine Regel nennt das Gerät in ihrer
Warnung, also liest sie die Zeile des Geräts; dieses Lesen kann für einen Moment scheitern (eine beschäftigte Datenbank, eine
verlorene PostgreSQL-Verbindung, ein Fail-over). Seit 4.6.2 lesen die Regeln, die sich etwas merken, zuerst das Gerät:
`rogue_dhcp`, `rogue_ra`, `threat_list_match`, `arp_conflict`, `arp_mismatch`, `ndp_mismatch`, der IPv6-Adresskonflikt,
`segmentation_violation`, `dns_resolver_changed` und `inbound_from_public` lösen dann nichts aus, lernen nichts und stellen keine
Wiederholungsgrenze scharf, sodass die nächste Sichtung warnt (zwei Ausnahmen: Die Sofortzählung von `segmentation_violation` wird
vor dem Lesen gezählt, und die Notiz eines Resolvers, der sich mit einem Präfixwechsel verschoben hat, wird davor gesetzt, sodass
das nächste Gerät dieses Resolvers sie nennt) (ein riskanter Port von `inbound_from_public`, der wegen der Mindestbewertung nicht
ausgelöst wird, behält auch seinen Weg durch die Zurückhaltungen). `new_destination`, `new_destination_v6`, `new_port` und
`ot_internet_exposure` geben zurück, was das Flow-Fenster ihnen beigebracht hat, wie bei einer Warnung, die nicht gespeichert
werden konnte. Ein Befund `volume_anomaly` oder `unusual_hours` wartet auf das Gerät und wird bei einer späteren Prüfung
ausgelöst, sobald das Gerät gelesen werden kann; nach 15 Minuten ohne Lesen (oder wenn mehr als 1.024 Befunde warten) wird er ohne
Warnung aufgegeben und seine Wiederholungsgrenze aufgehoben, sodass die nächste Stunde ihn erneut auslösen kann. Ein
fehlgeschlagenes Lesen wird protokolliert, höchstens eine Zeile alle fünf Minuten, die sagt, wie viele seit der letzten Zeile
fehlschlugen und was mit dem Befund geschieht; ein aufgegebener Befund hat eine eigene Protokollzeile (höchstens eine alle fünf
Minuten, mit Regel, Gerät und wie viele seit der letzten Zeile aufgegeben wurden).

**Was ein Neustart behält.** Baselines, die Lernphasen und Lernuhren der Regeln, die bekannten DHCP-, DHCPv6- und
Router-Advertisement-Server, die bekannten Sweeper und Adresspaare, industrielle Konversationen, die auf ihre
`new_device`-Warnung wartenden Geräte (innerhalb von 5 Sekunden gespeichert) und die pausierten Regeln kommen nach einem Neustart
oder auf dem anderen Server eines Hochverfügbarkeitspaars zurück. Die Wiederholungsgrenzen (Wartezeiten), die „erstes Mal“-Marken
Ihrer eigenen Regeln und die Zähler der Regeln, die Wiederholungen zählen, leben nur im Speicher: Nach einem Start wird ein
fortbestehender Zustand (ein Scanner, ein Kontakt mit einer gelisteten Adresse, eine Segmentierungsverletzung) noch einmal
gemeldet, und eine eigene Regel mit *nur beim ersten Mal* meldet ihre ersten Male erneut. Das in den letzten 30 Sekunden vor einem
unsauberen Ende (Absturz, Stromausfall) gespeicherte Lernen geht verloren und wird erneut gelernt.

**Wenn die Uhr springt.** DENIS vergleicht die Systemuhr alle 5 Sekunden mit einer Uhr, die nicht gestellt werden kann. Wenn sich
die Systemuhr um mehr als fünf Minuten über die vergangene Zeit hinaus bewegt (ein Gerät, das mit einer veralteten Uhr startete
und dann von NTP richtiggestellt wird, oder jemand stellt die Uhr), behält eine noch laufende Lernphase ihre Restzeit, statt
sofort zu enden (vorwärts) oder länger zu dauern (rückwärts), und der vorwärts verschobene Start wird gespeichert, sodass ein
Neustart ihn behält. Eine zurückgestellte Uhr verschiebt die Wiederholungsgrenzen mit zurück, sodass sie so lange dauern, wie sie
sollen; eine vorgestellte Uhr verwirft die offenen Volumenfenster ungeprüft (sie würden sofort mit einer Teilzählung
schließen).

Regeleinstellungen können als Datei **exportiert und** auf einer anderen Installation **importiert** werden (*Regeln* → *Als
Datei exportieren* / *Aus Datei importieren …*); die Datei hat dieselbe Form, die `PUT /api/rules` annimmt.

## Details aus der Konsole

Erklärungen, die früher auf den Bildschirmen der Konsole gedruckt waren. Die Konsole zeigt eine kurze Fassung hinter der kleinen
Schaltfläche (i) nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Standardmäßig aus. Wenn ein, wird Verkehr zwischen zweien Ihrer eigenen Geräte (ein Laptop und der Dateiserver, ein HMI und eine
  SPS) als Beziehungen aufgezeichnet: wer mit wem spricht, über welchen Dienst und seit wann. Das ist internes Verhalten, das DENIS
  sonst nicht sieht, also schalten Sie es nur ein, wo das akzeptabel ist. Wirkt sofort, ohne Neustart. Braucht Verkehrserfassung
  (--flows) oder eine Spiegelschnittstelle; entfernte Agenten werden mit --east-west umgeschaltet. Die Grenzen und was sie
  abschneiden stehen auf der Zustandsseite.

## Die mitgelieferten Listen aktualisieren

Zwei Regeln, `dynamic_dns_first_use` und `upload_to_file_share`, lesen Listen, die mit DENIS ausgeliefert werden
(`data/ddns_suffixes.json`, `data/file_share_domains.json`). Sie werden mit jedem Release aktualisiert. **Einstellungen, Daten,
„Mitgelieferte Listen automatisch aktualisieren“** (4.4) lässt DENIS auch zwischen Releases eine neuere Kopie abrufen. Es ist
**standardmäßig aus, und solange es aus ist, macht DENIS dafür keinen Aufruf**: Verwendet werden die Listen, die mit der Version
kamen, was auch immer zuvor abgerufen wurde.

* **Woher.** Von dem Ort, von dem DENIS seine eigenen Updates bezieht: das neueste Release des Repositories (`lists.json`), und
  `usedenis.com` nur, wenn GitHub nicht erreichbar ist und Sie den Ausweich-Host unter Software-Updates erlauben. Ein mit
  `--no-update-check` gestarteter Build ruft nie ab. Nichts über Ihr Netz wird gesendet, und die Anfrage geht durch die
  Richtlinie für ausgehende Verbindungen wie das eigene Update des Programms.
* **Wann.** Sofort beim Einschalten, einmal nachdem DENIS selbst aktualisiert wurde, und dann einmal pro Woche; ein
  fehlgeschlagener Versuch wartet sechs Stunden.
  *Jetzt aktualisieren* ist nur verfügbar, solange es ein ist.
* **Signiert.** Die Datei ist wie das Programm mit dem Release-Schlüssel signiert; eine Kopie, deren Signatur nicht verifiziert,
  wird nicht gelesen.
* **Die vorherige Liste bleibt.** Eine Kopie, die älter als die verwendete Liste ist, viel kleiner (weniger als die Hälfte), zu
  viele ungültige Namen hat oder sich nicht lesen lässt, wird ganz abgelehnt, und der Grund wird gezeigt. Verwendet wird nur eine
  neuere, gültige Liste.
* **Die Liste der KI-Dienste ist die eine Ausnahme (4.8.0).** Wenn Signatur und Format der Datei stimmen und nur ihr Katalog der
  KI-Dienste die Prüfung nicht besteht (ein Katalogformat, das diese Version nicht liest, eine Zeile ohne Quelle oder Lesedatum,
  viel kleiner, viel zu viele Namen), werden die Dynamic-DNS- und Filesharing-Listen darin trotzdem übernommen. Die zuvor
  verwendete Liste der KI-Dienste bleibt in Gebrauch (die mit Ihrer Version gelieferte, wenn zuvor keine übernommen wurde), die
  Seite nennt den abgelehnten Teil, und die Zustandsseite warnt mit dem Code `ai_catalogue_refused` und dem Grund. Das nächste
  Update mit einer gültigen KI-Liste löscht die Warnung. Eine falsche Signatur, ein Dateiformat, das diese Version nicht liest,
  oder eine fehlschlagende Dynamic-DNS- oder Filesharing-Liste lehnt weiterhin die ganze Datei ab.
* **Noch nicht veröffentlicht ist kein Fehlschlag (4.6.2).** Ein Release ohne `lists.json` (4.6.0 und 4.6.1 hatten keines; seit
  4.6.2 hat jedes eines) lässt die Hosts „nicht gefunden“ antworten (HTTP 404). Wenn jeder Host, den DENIS fragt, so antwortet,
  sagt die Seite *Es wurde noch keine neuere Liste veröffentlicht* mit dem Zeitpunkt der letzten Prüfung, in Klartext und nicht als Warnung;
  die vorherigen Listen bleiben in Gebrauch, und die nächste Prüfung ist die wöchentliche (oder die nach einem Update von DENIS).
  Ein „nicht gefunden“ von einem Host, während der andere auf andere Weise scheitert (keine Verbindung, ein Serverfehler), ist
  weiterhin ein Fehlschlag, ebenso eine Kopie, die nicht verifiziert, und eine ältere Kopie.
* **Die Zustandsseite** zeigt das letzte gute Update und den letzten Fehlschlag und warnt, wenn es seit zwei Wochen nicht
  funktioniert hat. Eine nie veröffentlichte Liste zählt nicht als „hat nicht funktioniert“.
* Es ändert nicht die **Quellen der Bedrohungslisten** (abuse.ch, Spamhaus, die Tor-Exit-Liste), die aus bleiben, bis sie einzeln
  eingeschaltet werden, und rührt den abuse.ch-Auth-Key nicht an (nur für ThreatFox und URLhaus gehalten, unter Einstellungen,
  Daten, Quellen der Bedrohungslisten gezeigt).

<!-- source-sha256: 92a19574fee531d01390f0d1379d3abc9ff14ae582dce351a285a5ccc89f58b9 -->
