# DENIS in einem industriellen (OT-)Netzwerk einsetzen

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/ot-guide.md).*

Industrielle Netzwerke unterscheiden sich von Büronetzwerken in Punkten, die ändern, wie sich ein Überwachungswerkzeug verhalten
muss:

* Geräte sind **empfindlich**. Manche PLC-/RTU-Firmware stürzt bei unerwarteten Verbindungen, Ping-Fluten oder Portscans ab.
* Der Verkehr ist **überwiegend intern**: Die interessante Frage ist nicht „wer spricht mit dem Internet“, sondern „**wer spricht
  mit welcher Steuerung, und liest er oder ändert er etwas?**“
* Änderungen sind **selten und bewusst**. Ein neues Gerät, ein neuer Kommunikationsweg oder ein STOP-/Download-Befehl ist
  bedeutsam.

DENIS hat deshalb einen OT-Modus, der um **passive Beobachtung** herum gebaut ist.

## Im OT-Modus starten

```bash
denis run --profile ot --iface eth1
```

`--profile ot` bedeutet:

* **Nur lauschen.** Kein ARP-Sweep, kein Ping, kein Portscan (fügen Sie `--active` hinzu, um einen *langsamen* ARP-Sweep zu
  erlauben, mit 50 ms Abstand je Adresse).
* **Verkehrsanalyse an**: Industrieprotokolle werden dekodiert, und eine Kommunikationsmatrix wird aufgebaut.
* In *jedem* Profil werden als industriell erkannte Geräte (nach Protokoll, Hersteller oder Typ; das Fenster des
  Geräts sagt das ab 4.11.0, mit dem Grund) **nie angepingt oder auf Ports
  gescannt**, ebenso wenig ein Gerät, dessen Typ ein Administrator in seinem Registereintrag auf einen industriellen gesetzt hat
  (PLC, HMI, RTU und die anderen; ab 4.7.0 ab dem Moment, in dem er in der Konsole gespeichert wird, durch eine einzelne
  Bearbeitung, eine Massenbearbeitung oder einen Import; sonst innerhalb einer Minute; bis DENIS diese Typen nach seinem Start
  einmal gelesen hat, wird kein Gerät des Registers angepingt oder auf Ports gescannt). Mit `--exclude 10.20.0.0/24` (wiederholbar)
  verbieten Sie Sonden auf ganze Bereiche; diese werden trotzdem passiv beobachtet.

Die industrielle Dekodierung ist in jedem Profil **standardmäßig eingeschaltet**. In einem Netzwerk ohne Industriegeräte kann sie
unter *Einstellungen → Erfassung → Netzwerkschnittstelle → Erweitert → Industrieprotokolle* (sofort, ohne Neustart) oder mit
`--industrial-decoding=false` ausgeschaltet werden; dann erreicht kein Frame einen industriellen Decoder, die industriellen Regeln
sehen keine neuen Konversationen, und Verbindungsabrechnung, LLDP und CDP bleiben, wie sie sind. Solange sie aus ist, sagt die
Zustandsseite das in einem Hinweis (kein Problem) mit einem Link zur Einstellung, und `/metrics` hat `denis_industrial_decoding 0`.

Wurde bei eingeschalteter Dekodierung **7 Tage Mitschnitt lang kein Industrieprotokoll und kein Industriegerät gesehen**, schlägt
DENIS auf dieser Karte und als Hinweis im Zustand leise vor, sie auszuschalten: „Seit 7 Tagen wurde kein Industrieprotokoll
gesehen. Die Dekodierung der Industrieprotokolle ausschalten? Das spart Prozessorzeit. Sie können sie jederzeit wieder
einschalten.“ mit einer Schaltfläche. DENIS schaltet sie nie selbst aus: Nur der Klick eines Administrators tut das.
„Eingeschaltet lassen“ (auf der Karte oder *Für 30 Tage ausblenden* im Zustand) wird gemerkt, und der Vorschlag kommt 30 Tage lang
nicht wieder. Die 7 Tage zählen nur Mitschnittzeit: Ein ausgeschalteter Rechner oder eine springende Uhr ergeben keine ruhige
Woche, und die Zählung beginnt bei null, wenn eine industrielle Konversation oder ein Industriegerät gesehen wird oder wenn die
Dekodierung wieder eingeschaltet wird. MQTT, CoAP und nicht als industriell erkanntes TLS zählen hier nicht als industriell
(dokumentiert: `src/industrial_quiet.rs`).

Die Decoder kosten bei nicht industriellem Verkehr wenig: Bevor ein Decoder läuft, entscheidet eine Vorprüfung der Ports und der
ersten Bytes der Nutzlast, dass ein Paket nicht industriell sein kann (es ist auf keinem industriellen Port und nicht TLS), und
ein solches Paket geht nicht weiter (4.9.0; dieselben industriellen Operationen, Identitäten, Warnungen und Nachweise wie bei der
vollen Dekodierung, gezeigt durch einen Gleichheitstest über den Fuzz-Korpus und erzeugten Verkehr).

### Wo man anschließt

Industrielle Konversationen sind nur sichtbar, wenn sie die Schnittstelle des Collectors überqueren. Schließen Sie DENIS an einen
**SPAN-/Mirror-Port** oder einen **Netzwerk-TAP** des Switches an, der den Verkehr der Zelle bzw. des Bereichs trägt. Verwenden
Sie möglichst eine eigene Mitschnittschnittstelle ohne eigene IP-Adresse und betreiben Sie einen Collector je Segment (oder je
Zelle). Ein nur lesender Mirror-Port kann das Prozessnetz nicht stören.

### Layer-2-Verkehr: GOOSE, Sampled Values, PROFINET

Manche industrielle Verkehrsarten sind gar nicht IP und bleiben in einem Switch oder VLAN, sodass **entscheidet, wo Sie spiegeln,
was Sie sehen**:

* **IEC 61850 GOOSE** (Multicast, EtherType 0x88B8) bleibt auf dem **Stationsbus**. **Sampled Values** (0x88BA) bleiben auf dem
  **Prozessbus**. Ein Mirror des Uplinks zur Leitstelle trägt MMS und IEC 104, aber meist **kein GOOSE**. Um GOOSE-Publisher zu
  sehen, spiegeln Sie einen Stationsbus-Switch (oder seine Verbindung zwischen Switches); für Sampled Values einen
  Prozessbus-Switch.
* **PROFINET**-Echtzeitverkehr und DCP bleiben in der Zelle: Spiegeln Sie den Zellen-Switch. Das Verbindungsmanagement
  (UDP 34964) überquert nur in ungewöhnlichen Aufbauten einen Router.
* GOOSE wird standardmäßig dekodiert, wann immer die OT-Dekodierung an ist (es hat eine geringe Rate). **Sampled Values sind
  standardmäßig aus**: Jeder Strom sendet etwa 4.000 Frames je Sekunde, und ein Prozessbus trägt 10 bis 30 Ströme. Schalten Sie
  sie unter *Einstellungen → Erfassung → Netzwerkschnittstelle → Erweitert → IEC 61850 Sampled Values* ein (oder
  starten Sie mit
  `--ot-sv`); die Änderung gilt nach einem Neustart. DENIS liest dann höchstens einen Frame je Strom und Sekunde, aber die
  Mitschnittschnittstelle empfängt trotzdem jeden Frame, dimensionieren Sie den Collector also dafür.
* Frames mit VLAN-Tag (bei GOOSE und PROFINET üblich) werden akzeptiert. Welche Frames das Programm auf einer bestimmten
  Netzwerkkarte erreichen, hängt von deren VLAN-Offload ab; prüfen Sie, dass die erwarteten Publisher innerhalb weniger Minuten
  auf dem Reiter **OT** erscheinen.
* Redundante Netze: PRP-Duplikate werden normal geparst. HSR-getaggte Frames (EtherType 0x892F) werden **noch nicht** ausgepackt.
* Eine Layer-2-Nachricht hat keine IP-Adresse. GOOSE- und Sampled-Values-Publisher erscheinen als Geräte ohne Adresse, und eine
  Multicast-Veröffentlichung ist nie eine „Konversation“ (sie hat keinen Client), steht also nicht in der Kommunikationsmatrix.
  Zonen aus Adressbereichen können Layer-2-Verkehr nicht beurteilen.

## Was es erkennt

Passiv dekodiert (es wird nie etwas gesendet):

| Protokoll | Port | Erkannte Lese-/Schreib-/Steuerzugriffe | Gelernte Identität |
|---|---|---|---|
| Modbus/TCP | 502 | Lesen, Schreiben (mit den Registern, die ein Schreiben adressiert, 4.4), Diagnose (Neustart/Listen-only); abgelehnte Anfragen (Exception-Antworten) je Weg gezählt | Hersteller, Produktcode, Revision je Unit-ID (die Antwort auf Read Device Identification, 43/14) |
| Siemens S7comm (S7-300/400, S7-1200/1500 mit PUT/GET) | 102 | Variable lesen/schreiben, **Programm-Download**, **Programm-Upload**, **SPS-Start/-Stopp**, Lesen der Systemzustandsliste (SZL) | – |
| Siemens S7comm-plus (S7-1200/1500: TIA Portal, die meisten HMIs) | 102 | Sitzungsaufbau, Lesen, Schreiben. **Stopp/Start und Programm-Download werden nicht als Steuerbefehle gemeldet** (siehe unten). Markiert mit `s7plus` | Engineering- oder HMI-Client |
| EtherNet/IP + CIP | 44818 | CIP Lesen/Schreiben, Reset/Start/**Stopp** | Hersteller, Produkt, Seriennummer, Revision (ListIdentity) |
| DNP3 | 20000 | Lesen, Schreiben, Select/Operate, Neustarts, Anwendung stoppen | – |
| BACnet/IP | 47808 | ReadProperty, WriteProperty, **ReinitializeDevice**, DeviceCommunicationControl, Who-Is/Who-Has | Geräteinstanz, Hersteller (I-Am) |
| OPC UA (binär, `opc.tcp`) | 4840 | Lesen, Durchsuchen, Abonnieren/Veröffentlichen, **Schreiben**, Historie aktualisieren, Adressraumänderungen, **Methodenaufruf (als Schreiben gezählt)**, Sitzung und die Art der Benutzeridentität (anonym, Benutzername, Zertifikat, ausgestelltes Token). Nur wenn der Kanal nicht verschlüsselt ist: siehe *Verschlüsselter Verkehr* | die Endpunktadresse, die der Client verlangt hat |
| IEC 61850 MMS (Umspannwerke; auch ICCP/TASE.2) | 102 | Lesen, Schreiben, **Operate / Select** (das Steuermodell von IEC 61850), Program-Invocation Start/Stopp/Reset/Kill, Domain-Download, Dateiübertragung, Datensatzänderungen. Ein IEC-61850-Gerät wird nicht mehr als Siemens-SPS geführt, nur weil es auf Port 102 antwortet | Hersteller, Modell, Revision (Identify-Antwort) |
| IEC 61850 GOOSE | Sicherungsschicht (0x88B8) | wer veröffentlicht, nicht was: GOOSE ist Multicast, es gibt also keine „Konversation“ | die Steuerblöcke, die jeder Publisher ankündigt (höchstens 8 je Gerät) |
| IEC 61850 Sampled Values | Sicherungsschicht (0x88BA) | standardmäßig aus: siehe *Layer-2-Verkehr*. Nur mit von Hand gebauten Frames geprüft (es gibt keinen öffentlichen Mitschnitt) | die Ströme, die jeder Publisher ankündigt |
| PROFINET IO | UDP 34964 (Verbindungsmanagement), Sicherungsschicht (DCP Set) | eine Steuerung, die sich mit einem IO-Gerät verbindet, Record lesen/schreiben, **DCP Stationsname / IP-Adresse setzen**, **DCP-Werksreset** | Bestellnummer, Seriennummer und Firmware (I&M-Daten; nur mit von Hand gebauten Frames geprüft: Der öffentliche Mitschnitt zeigt das Record-Lesen, nicht die Antwort) |
| CODESYS V2 / V3 | TCP 1200, 2455, 11740, UDP 1740–1743 | **nur erkannt**: Die Laufzeitumgebung wird erkannt und der Weg angezeigt, nichts wird im Sinne eines Befehls gelesen, geschrieben oder gesteuert | – |
| IEC 60870-5-104 | 2404 | Befehle (Typen 45–64), Uhrzeitsynchronisation, Reset | – |
| Omron FINS (nur UDP) | 9600 | Speicher/Parameter/Programmbereich lesen/schreiben, **Programmbereich schreiben/löschen** (seit 4.3 ein Steuerbefehl), **erzwungenes Setzen/Rücksetzen (forced set/reset)** (seit 4.10.1), **Run/Stopp** | – |
| HART-IP | 5094 | nur Protokoll und Sitzung (siehe unten) | – |
| MQTT | 1883 | PUBLISH von einem Client (Schreiben; was der Broker an einen Abonnenten weitergibt, zählt nicht), SUBSCRIBE (Lesen) | – |
| CoAP | 5683 | GET (Lesen), POST/PUT/DELETE (Schreiben) | – |
| KNXnet/IP | 3671 | nur Protokoll und Nachrichtenart (siehe unten) | – |
| LLDP, CDP | Sicherungsschicht | – | Systemname/-beschreibung, Port, Fähigkeiten |
| PROFINET DCP | Sicherungsschicht | Identify-/Hello-Antworten (und Set, oben) | Stationsname, Hersteller, Rolle, IP |

Wie viel von einem Befehlsstrom jeder Decoder verfolgt (TCP; „vollständige Nachrichten“ = jede in einem Segment, bis zu 16):

| Protokoll | Nachrichten je Segment | Über Segmente verteilt | Fragmente auf Protokollebene |
|---|---|---|---|
| Modbus/TCP | alle vollständigen | zurückgehalten und vervollständigt | nicht zutreffend |
| S7comm | alle vollständigen (TPKT) | zurückgehalten und vervollständigt | COTP-Stücke (EOT nicht gesetzt) werden zusammengefügt und dekodiert, wenn das letzte eintrifft (bis 4 KB) |
| S7comm-plus | alle vollständigen (TPKT); **Stopp/Start/Download werden bewusst nie als Steuerung gemeldet** | zurückgehalten und vervollständigt | COTP-Stücke wie bei S7comm zusammengefügt; die eigenen Fortsetzungsfragmente von S7comm-plus werden nicht verfolgt |
| IEC 61850 MMS | alle vollständigen (TPKT); jedes Element eines Schreibens wird geprüft (ein `Oper` als zweites Element zählt) | zurückgehalten und vervollständigt | COTP-Stücke wie bei S7comm zusammengefügt |
| EtherNet/IP + CIP | alle vollständigen; ein Multiple Service Packet (0x0A) und ein Unconnected Send (0x52) werden geöffnet (2 Ebenen, 16 Dienste) | zurückgehalten und vervollständigt | nicht zutreffend |
| DNP3 | alle vollständigen Link-Frames in einem TCP-Segment oder einem UDP-Datagramm | zurückgehalten und vervollständigt | Transportsegmente (FIR bis FIN) zusammengefügt: Der Funktionscode wird aus den zusammengefügten Daten gelesen, wo immer die Frames ihn ablegen, und die späteren Frames einer Nachricht werden nicht als eigene Nachrichten gezählt |
| IEC 104 | alle vollständigen APDUs (ein Überwachungsframe vor einem Befehl ist in Ordnung) | zurückgehalten und vervollständigt | nicht zutreffend |
| OPC UA | alle vollständigen Chunks; **keine Steuerklasse**: Ein Methodenaufruf ist ein Schreiben | zurückgehalten; lange Chunks aus ihrem ersten 1 KB klassifiziert | der erste Chunk einer Nachricht aus mehreren Chunks wird klassifiziert, die mittleren sind „message chunk“ |
| MQTT | alle vollständigen Pakete | zurückgehalten und vervollständigt | nicht zutreffend |
| BACnet, FINS, CoAP, KNX (UDP) | erste Nachricht des Datagramms (diese Protokolle tragen eine Nachricht je Datagramm) | nicht zutreffend | nicht verfolgt |
| HART-IP, CODESYS | nur die erste Nachricht (benannt, nicht gelesen) | nein | nein |

**IP-Fragmente** (seit 4.1.2): Für jedes Protokoll oben, über TCP und UDP, IPv4 und IPv6 (Fragment-Erweiterungsheader), wird ein
in IP-Fragmente zerlegtes Datagramm zwischen zwei lokalen Geräten vor dem Dekodieren wieder zusammengesetzt, wenn es zu einem
dieser Ports geht oder von ihm kommt, in beliebiger Fragmentreihenfolge. Grenzen und Ablehnungen stehen unter
[Grenzen, die man kennen sollte](#grenzen-die-man-kennen-sollte).

Jeder Decoder verifiziert die eigene Signatur des Protokolls (Magic Bytes, ein Längenfeld, das passen muss, eine angegebene
Version). **Kein Decoder prüft eine Prüfsumme oder CRC**, und DENIS validiert TCP-Sequenznummern nicht gegen den Zustand des
Empfängers, ein gefälschter Frame, der richtig aussieht, wird also wie ein echter dekodiert. So wird gewöhnlicher Verkehr, der nur
dieselbe Portnummer nutzt, nicht für industriellen Verkehr gehalten, und **eine Portnummer allein gilt nie als Erkennung**.
**HART-IP**, **KNXnet/IP** und **CODESYS** werden benannt und ihre Richtung ist bekannt, aber nicht weiter gelesen: Die
Befehlstabelle von HART und der cEMI/APCI-Aufbau von KNX bräuchten einen Mitschnitt, um die genauen Byte-Positionen zu prüfen, den
DENIS nicht hatte, also bleibt es bei „das ist HART-IP“ / „das ist KNXnet/IP“, statt Lesen oder Schreiben zu raten. CODESYS ist
ebenso, mit einem weiteren Vorbehalt: CODESYS veröffentlicht keine Protokollbeschreibung, und **es wurde kein öffentlicher
Mitschnitt seines Verkehrs gefunden**, sodass die CODESYS-Signaturen aus Forschungsarbeiten Dritter gebaut und nur gegen von Hand
geschriebene Byte-Fixtures getestet wurden, nie gegen eine echte Laufzeitumgebung. Die UDP-Prüfung (1740–1743) ist schwächer als
die TCP-Prüfung. Zeigt Port 1200 in Ihrem Netzwerk falsche CODESYS-Wege, sagen Sie es uns: Er wird mit fremder Software geteilt,
und V2 auf diesem Port kann entfallen. Die anderen Decoder (einschließlich HART-IP und KNXnet/IP) wurden gegen einen echten
Mitschnitt dieses Protokolls geprüft, entnommen aus öffentlichen Sammlungen von Mitschnitten aus der Industriesteuerung; OPC UA
wird gegen Verkehr aus einer unabhängigen Open-Source-Implementierung geprüft.

Wogegen die Decoder von 2026 geprüft wurden, ehrlich. **Echte Aufzeichnungen**: S7comm-plus-Lesen, -Schreiben und -Explore-Anfragen
(S7-1200 und S7-1511 mit TIA Portal und HMIs), MMS Lesen, Schreiben, Namensliste, Identify und ein erstes Schreiben,
GOOSE-Publisher, PROFINET DCP Set IP-Adresse und ein Record-Lesen des Connection Managers. **Nur von Hand gebaute Frames** (es gibt
keine öffentliche Aufzeichnung, oder die vorhandenen sind unbrauchbar): MMS Operate/Select, Start/Stopp und Domain-Download,
Sampled Values, die PROFINET-I&M-Identität und der DCP-Werksreset, die Client-Art bei S7comm-plus und die Absicherung dagegen, dass
verschlüsseltes OPC UA für ein Schreiben gehalten wird. **Nur erkannt, nicht dekodiert**: CODESYS (kein öffentlicher Mitschnitt).
Taucht einer der von Hand gebauten Fälle erstmals in Ihrem Netzwerk auf, bestätigen Sie ihn, und sagen Sie uns, wenn er falsch ist.

Wie viel jedes Protokoll zeigt, in einfachen Worten:

* **Dekodiert**: Die Funktion (Lesen, Schreiben, Steuerung) ist vom Draht ablesbar: Modbus, S7comm, EtherNet/IP, DNP3, BACnet,
  OPC UA (unverschlüsselte oder signierte Kanäle), IEC 61850 MMS, IEC 104, FINS, MQTT, CoAP, PROFINET-Verbindungsmanagement und
  DCP Set.
* **Teilweise dekodiert**: S7comm-plus. Lesen, Schreiben und Sitzungsaufbau werden unterschieden (der Sitzungsaufbau zählt nie als
  Schreiben). Mit TLS zeigt sich nur der Weg. Ein CPU-Stopp/-Start oder ein Programm-Download aus TIA Portal sieht für einen
  passiven Beobachter wie jedes andere Schreiben aus, sofern keine Aufzeichnung zum Prüfen existiert, und keine war verfügbar,
  deshalb werden diese **nicht** als Steuerbefehle gemeldet (die Regel `ot_control_command` löst für S7-1200/1500 über
  S7comm-plus nicht aus). Das klassische S7comm derselben SPS meldet sie weiterhin.
* **Nur erkannt**: HART-IP, KNXnet/IP, CODESYS. Weg und Protokoll werden angezeigt, die Befehle nicht.
* **Nur Publisher**: GOOSE und Sampled Values zeigen, wer veröffentlicht und welche Steuerblöcke oder Ströme er ankündigt; die
  Prozesswerte darin (Schalterstellungen, Messwerte) werden nie gelesen oder gespeichert.

Ports, deren Protokoll **keine öffentliche, prüfbare Signatur** hat (Niagara Fox 1911, GE SRTP 18245, MELSEC 5007, PCWorx 1962,
CODESYS-V3-Gateway 1217), werden **nur** für den unten beschriebenen Befund *„industrieller Port überquert die Grenze“* verwendet:
Diesen Port das Netzwerk verlassen zu sehen ist einen Blick wert, gleich was wirklich darauf läuft, aber DENIS benennt nie eine
Konversation oder beurteilt Lesen oder Schreiben allein anhand einer Portnummer. Die CODESYS-Laufzeitports (11740, 2455) stehen in
dieser Liste *und* werden wie oben dekodiert, der Befund löst also auch allein durch den Port aus.

Daraus leitet DENIS automatisch **Rollen** (Server/SPS oder Client/HMI), Typen (`plc`, `rtu`, `hmi`, `building controller`,
`industrial switch`, `industrial device`…) und Symbole ab und zeigt sie auf dem Reiter **OT**.

## Der Reiter OT

* **Industriegeräte**: Name, IP, Purdue-Ebene, Zone, Typ, Protokolle mit Rollen (`S` Server, `C` Client) und die vom Gerät
  angekündigte Identität (Produkt, Hersteller, Seriennummer).
* **Kommunikationsmatrix**: `client → server`, Protokoll, Anzahlen von **Lesen, Schreiben, Steuerbefehlen**, zuletzt gesehen.
  Zeilen mit Steuerbefehlen sind rot, mit Schreibzugriffen bernsteinfarben. Filtern Sie nach Protokoll oder zeigen Sie nur
  Schreiben/Steuerung. **Gesehene Befehle** listet die Funktionen, die der Weg benutzt hat, und wie oft
  (`write single register (6)` ×1200, `PLC stop (0x29)` ×1). Klicken Sie auf eine, um dafür eine [OT-Regel](#ot-regeln)
  anzulegen, mit diesem Protokoll und Ziel vorausgefüllt.

Setzen Sie je Gerät die **Purdue-Ebene** (0–5, 3.5 für die DMZ) und **Zone / Zelle** (Gerät bearbeiten). Sie erscheinen auf dem
Reiter OT, in der Matrix und in Berichten, sodass Sie zum Beispiel erkennen, wenn ein Gerät der Büroebene (L4) direkt mit einer
Steuerung (L1) spricht.

Der eigene Zustand eines Switches ist keine OT-Regel: Eine ausgefallene Verbindung, ein neu gestarteter Switch, ein Port mit
Fehlern kommen als Hinweise zum [Portzustand](switches.md#portzustand-datenverkehr-fehler-und-neustarts-experimentell-460)
(Experimentell, 4.6.0, aus, bis Sie es je Switch einschalten) und in der Liste *Braucht Aufmerksamkeit* des Dashboards; sie ändern
nie etwas am Switch.

## OT-Warnungen

| Regel | Wann | Punktzahl |
|---|---|---|
| `ot_new_conversation` | ein Weg aus Client/Server/Protokoll erscheint, den es in der Lernphase nicht gab | 50; +20 Schreiben; +25 Steuerbefehle; +10 das Ziel ist eine Steuerung; +10 der Client selbst ist neu (<1 h); −15 nur Sitzungsaufbau |
| `ot_control_command` | DENIS **sieht** einen STOP-/START-Befehl, Programm-Download, Neustart oder Operate-Befehl (nicht jeder Befehl ist sichtbar: Lesen Sie *Grenzen, die man kennen sollte*; Stopp und Download bei S7comm-plus werden nie gemeldet). Der Aufbau einer CIP-Verbindung (Forward Open), den jedes Bedienpanel macht, ist kein Befehl (seit 4.10.1; ein älterer Agent meldet ihn weiterhin als einen, bis er aktualisiert wird). Wird nie durch Lernen unterdrückt | 85, wenn diese Quelle es zum ersten Mal mit diesem Ziel tut; 45, wenn sie es schon getan hat; 60 während des Lernens; +10 für industrielle Ziele. Wiederholungen werden 10 Min. zurückgehalten |
| `ot_goose_conflict` | derselbe **GOOSE-Steuerblock** (`gocbRef`) wird von zwei verschiedenen Quell-MAC-Adressen veröffentlicht: ein gefälschter oder doppelter Publisher. PRP-Kopien (eine Adresse) zählen nicht; Blöcke, die beide Adressen während des Lernens veröffentlichten, sind die Baseline | 60; +15 eine erfundene (lokal verwaltete) Adresse; +10 verschiedene Hersteller; +10 der neuere Publisher ist neu (<1 h). Einmal je 6 h je Gerät, unter dem neueren Publisher abgelegt; confRev und das Simulationsflag sind nur Nachweis |
| `ot_internet_exposure` | industrieller Protokollverkehr zwischen einem Gerät und einer Adresse **außerhalb des lokalen Netzwerks** (seit 4.3 auch Unitronics PCOM 20256, Red Lion 789, Niagara Fox TLS 4911, MELSEC 5006 über TCP und EtherNet/IP I/O 2222 über UDP) | 90, keine Lernphase; 35, wenn der Inhalt gelesen wurde und ein anderes Protokoll ist (seit 4.10.1); einmal je 6 h je Gerät |
| `ot_new_function` | ein **gelernter** Weg (Client, Steuerung, Protokoll) nutzt eine **Funktion, die er nie nutzte**: ein Modbus-Schreiben mehrerer Register auf einem Weg, der nur las, ein neuer CIP-Dienst. Beurteilt erst, wenn Standort und Weg jeweils mindestens eine Lernphase alt sind; Steuerbefehle und Uploads haben eigene Regeln | 30; +25, wenn dasselbe Fenster Schreiben oder Steuerbefehle enthielt. Einmal je Weg und Stunde |
| `ot_program_upload` | ein Client **kopiert das Programm aus** einer Steuerung (S7comm-Upload, MMS-Domain-Upload). Nie stumm | 70, wenn dieser Client es zum ersten Mal mit dieser Steuerung tut; 45, wenn er es schon getan hat, oder während des Lernens. Einmal je Paar und Stunde |
| `ot_concurrent_masters` | **zwei Clients schreiben innerhalb von 10 Minuten auf ein Industriegerät**, einer davon kein etablierter Schreiber (ein Weg, der schon früher schrieb und mindestens eine Lernphase alt ist). Nie stumm | 65; +15 mit Steuerbefehlen. Ein redundantes Paar etablierter Schreiber alarmiert nie. Einmal je Gerät und Paar je 6 h |
| `ot_identity_changed` | die **eigene Identifikationsantwort** eines Geräts (EtherNet/IP ListIdentity, MMS Identify, PROFINET I&M0, Modbus 43/14) nennt nun eine andere **Firmware-Revision**, **Seriennummer**, ein anderes Produkt oder einen anderen Hersteller. Nie stumm | 65 eine neue Revision; 75 eine andere Seriennummer/ein anderes Produkt/ein anderer Hersteller; +10 mehrere Felder. Einmal je Gerät und Feld pro Tag; nicht während des Lernens |
| `ot_recon` | ein Gerät **fragt Industriegeräte, wer sie sind** (Modbus 43/17, ListIdentity, Who-Is/Who-Has, MMS Identify, OPC-UA-Erkennung, S7-SZL-Lesen): fünf oder mehr innerhalb von zehn Minuten oder überhaupt zum ersten Mal. Erkennende Geräte der Lernphase werden mit ihrer üblichen Durchlaufgröße gelernt, bis zu 256 Geräte in zehn Minuten (4.10.1; vorher 16): Ein Gerät, das gewöhnlich mehr als das fragt, löst keine Durchlaufwarnung aus | 65 ein Durchlauf; +10 innerhalb der Stunde begonnen; 45 eine erste Anfrage. Einmal je Gerät und Stunde |
| `ot_cross_cell` | ein **Schreib- oder Steuerbefehl zwischen zwei Zellen** des Registers („Zone / Zelle“), ohne dass eine Zonenrichtlinie das Paar entscheidet. Ein Weg, der eine Lernphase lang geschrieben hat, ist gelernt | 55; +15 Steuerung. Einmal je Paar je 6 h |
| `ot_new_protocol` | ein Industriegerät **bedient oder spricht ein Protokoll, das es nie tat**: ein neues Industrieprotokoll oder ein IT-Dienst (SSH, Telnet, Web, SMB, RDP, VNC, ...) im Ost-West-Verkehr. Je Gerät eine Lernphase lang gelernt | 50; +15 Bedienen eines Fernwartungsdienstes. Einmal je Gerät und Protokoll |
| `ot_remote_access_path` | **RDP, VNC, TeamViewer, AnyDesk oder RustDesk in eine Steuerungszelle**: von Purdue-Ebene 4+ zu Ebene 2 oder darunter (Ost-West) oder aus dem Internet zu Ebene 2 oder darunter oder zu einem Industriegerät ohne Ebene | 70; 80 aus dem Internet. Einmal je Ziel, Quelle und Port je 6 h |
| `ot_write_rate` | ein Weg **schreibt mehr als das Fünffache seiner größten Stunde** der letzten 14 Tage (und mindestens 100 in der Stunde) | 55; +10 beim 20-Fachen. Einmal je Weg je 6 h |
| `ot_offhours_command` | ein Schreib- oder Steuerbefehl an ein Industriegerät **außerhalb des erklärten Betriebsplans des Standorts** (Standortzeit). Ohne Plan: inaktiv | 60; +15 Steuerung. Einmal je Paar und Stunde |
| `ot_exception_burst` | ein Gerät **lehnt innerhalb von zehn Minuten 20 oder mehr Anfragen auf einem Weg ab** (Modbus-Exception-Antworten), mehr als das Dreifache des gelernten Maximums des Wegs | 45; +10 bei 200 oder mehr. Einmal je Weg und Stunde |
| `ot_time_source_changed` (4.4) | ein Industriegerät **bezieht seine Zeit aus einer Quelle, die es vorher nicht nutzte**: ein anderes Gerät, das seine NTP-Anfragen beantwortet (Ost-West), ein Server außerhalb des Netzwerks (NTP-Verbindung, IPv4) oder eine Leitstation, die ihm IEC-104-Uhrzeitsynchronisation sendet. Die erste Quelle eines Geräts nach dem Lernen wird ohne Warnung gelernt | 45; +15 eine Quelle außerhalb des Netzwerks; +10 ein als hoch oder kritisch eingestuftes Gerät. Einmal je Gerät pro Tag |
| `ot_register_range` (4.4) | eine **Modbus-Schreibanfrage adressiert Register, auf die der Weg nie schrieb**, während er gelernt wurde (Startadresse und Anzahl werden aus der Anfrage gelesen). Ein Schreiben, das einen gelernten Bereich überlappt, liegt darin | 55; +10 hundert Register oder mehr darüber hinaus; +10 der Schreiber ist keine Engineering- oder Bedienstation. Einmal je Weg pro Tag |

*Lernen:* In den ersten 24 Stunden (`--learning-minutes`) werden normale Wege still aufgezeichnet. Lassen Sie DENIS durch einen
**repräsentativen Produktionszeitraum** laufen (einschließlich Wartungsfenstern, wenn Ingenieure Programme herunterladen), bevor
Sie sich auf `ot_new_conversation` verlassen.

*Lernen in den 4.3-Regeln:* `ot_new_function` braucht gelernte Funktionen eines Wegs: Der Standort hat seine Lernphase hinter
sich, und der Weg selbst ist mindestens eine Lernphase alt (ein später auftauchender Weg lernt seine Funktionen an seinem ersten
Tag). `ot_concurrent_masters` nennt einen Client einen *etablierten Schreiber*, sobald sein Weg geschrieben hat und eine Lernphase
alt ist. `ot_identity_changed` vergleicht mit dem Wert, den das Gerät zuvor angekündigt hat; die erste Antwort wird gelernt. Ein
über EtherNet/IP durchgeführtes Firmware-Update (ein öffentlicher Mitschnitt einer EtherNet/IP-Firmwareänderung zeigt Tausende
Tag-Schreibzugriffe und einen Reset) wird als Reset von `ot_control_command` gesehen und, sobald das Gerät wieder ListIdentity
beantwortet, als neue Revision von `ot_identity_changed`; DENIS hat für CIP keinen eigenen Befehlsnamen „Firmware-Update“, weil
kein Mitschnitt des Dienstes selbst zur Prüfung verfügbar war. BACnet DeviceCommunicationControl und ReinitializeDevice sind
Steuerbefehle (sie bringen eine Steuerung zum Schweigen oder starten sie neu) und erreichen `ot_control_command`.

*Lernen in den 4.3-Regeln des zweiten Pakets:* `ot_recon` lernt, welche Geräte andere identifizieren (SCADA-Server,
Inventarwerkzeuge) und wie viele Geräte sie gewöhnlich fragen; ein Gerät, das nach der Lernphase damit beginnt, wird sofort
beurteilt. `ot_new_protocol` lernt die Protokolle jedes Industriegeräts eine Lernphase lang, ab dem Zeitpunkt, an dem es das Gerät
erstmals sieht (Industrieprotokolle aus den Konversationen, IT-Dienste aus dem Ost-West-Verkehr). `ot_write_rate` und
`ot_exception_burst` lernen die größte Stunde an Schreibzugriffen und die größten zehn Minuten abgelehnter Anfragen jedes Wegs über
14 Tage und beurteilen einen Weg, sobald sie ihn eine Lernphase lang kennen; die gelernten Werte werden alle zehn Minuten
gespeichert. `ot_cross_cell` lernt die zellübergreifenden Schreiber der Lernphase. `ot_remote_access_path` und
`ot_offhours_command` lernen nichts: Sie beurteilen, was das Register und Ihr Plan sagen.

*Betriebsplan (`ot_offhours_command`):* Regeln → *Eingebaute OT-Regeln* → *OT: Befehl außerhalb der Betriebszeiten* → Details →
*Betriebsplan*. Wählen Sie den Standort, die Arbeitstage sowie Beginn und Ende des Arbeitstags in der Ortszeit des Standorts
(setzen Sie die Zeitzone des Standorts auf der Standortseite). Eine Nachtschicht wird mit einem Ende vor ihrem Beginn geschrieben
(22:00 bis 06:00 beginnt an den angehakten Tagen). Dieselbe Einstellung ist `ot_schedules` in `PUT /api/rules`, zum Beispiel
`{"ot_schedules": {"local": {"days": ["mon","tue","wed","thu","fri"], "start": "06:00", "end": "22:00"}}}`
(`local` ist der eigene Standort dieses Servers, der Standort eines Agenten ist seine ID; `null` entfernt einen Plan).

*Lernen in den 4.4-Regeln des dritten Pakets:* `ot_time_source_changed` hält in seiner Baseline bis zu vier Zeitquellen je Gerät
(einen Fingerabdruck des Geräts oder der Adresse des NTP-Servers oder der IEC-104-Leitstation) und lernt sie still, während der
Standort lernt; es beurteilt nur Geräte, die industriell sind, und bei NTP zwischen Geräten nur die Seite, die DENIS für den
Client hält (UDP hat keinen Handshake, das ist also eine Vermutung aus den Portnummern). `ot_register_range` hält je Modbus-Weg bis
zu vier Registerintervalle, die alle zehn Minuten gespeichert werden; der Decoder liest Adresse und Anzahl von Schreibanfragen
(Funktionen 5, 6, 15, 16, 22, 23), und sonst wird nichts davon behalten. Beide Regeln sind Experimentell: Sie wurden gegen
synthetischen Verkehr und die Störszenarien getestet, nicht gegen eine lange Aufzeichnung einer Anlage. Sie sind nicht
standardmäßig empfohlen: Bei einem Upgrade kommen sie ausgeschaltet an, mit der Markierung *Neu in 4.4.0*, bis Sie sie
einschalten.

*Überlast:* Keine der 4.3-Regeln des zweiten Pakets steht auf der Liste „nie stumm“ oder „nie pausiert“. Unter der
standardmäßigen Einstellung für industrielle Überlast (*nur warnen*) werden sie nie pausiert; mit der erweiterten Zustimmung kann
eine Regel des zweiten Pakets, die ihr Budget fortlaufend überschreitet, wie jede andere nicht kritische industrielle Regel
pausiert werden.

### Die 4.4-Regeln und die Daten, die jede braucht

Zwei der zwölf 4.4-Regeln sind industriell (`ot_time_source_changed`, `ot_register_range`, beide Experimentell); die anderen zehn
stehen in der [Übersicht der Erkennungsregeln](detection-rules.md#die-in-44-hinzugekommenen-regeln-auf-einen-blick). Bei einem Upgrade
kommen sie ausgeschaltet an. Keine steht auf der Liste „nie stumm“, sodass „Das ist normal“ und ein ruhiges Profil sie stumm
schalten können; bei der standardmäßigen Einstellung für industrielle Überlast (*nur warnen*) wird keine pausiert, und mit der
erweiterten Zustimmung kann der Sicherungsmechanismus sie pausieren.

| Regel | Daten, die sie braucht | Woher sie kommen | Wenn die Daten fehlen |
|---|---|---|---|
| `ot_time_source_changed` | ein NTP-Austausch (UDP 123) zwischen zweien Ihrer Geräte oder eine NTP-Verbindung von einem Industriegerät zu einer externen Adresse oder ein IEC-104-Befehl zur Uhrzeitsynchronisation (Typ 103) | Ost-West-Abrechnung oder ein Mirror-Port, der den Verkehr zwischen Geräten trägt; Verkehrsanalyse (`--flows`); der IEC-104-Decoder | die fehlende Art von Nachweis wird nicht beurteilt; die Regel schweigt dazu. Die erste Quelle eines Geräts wird ohne Warnung gelernt |
| `ot_register_range` | die Startadresse und die Anzahl der Register von Modbus/TCP-Schreibanfragen (Funktionen 5, 6, 15, 16, 22, 23) | die industriellen Decoder (Einstellungen → Erfassung → Netzwerkschnittstelle → Erweitert), auf einem Mirror-Port oder Tap, der den Modbus-Verkehr sieht | ohne Decoder keine Beurteilung; ein Weg, der während des Lernens des Standorts nie schrieb, lernt seinen ersten Bereich still |

Alles andere an einer Anfrage bleibt ungelesen (es werden keine Werte behalten).

*Engineering-Arbeitsplätze* laden berechtigterweise Programme herunter. Nach der ersten Warnung erhält eine Warnung zur selben
Quelle und zum selben Ziel 45 statt 85 Punkte und wird 10 Minuten zurückgehalten; ist es für Sie Routine, senken Sie
`--rule-weight ot_control_command=…` oder bestätigen Sie sie.

<a id="command-watches"></a>
## OT-Regeln

![Die eingebauten OT-Regeln auf der Seite Regeln, ab der Überschrift OT abwärts (die eigenen OT-Regeln stehen in der Karte Ihre Regeln darüber)](../../docs/img/ot-watches.png)

*Regeln → Ihre Regeln.* Eine OT-Regel sagt: **Wenn dieser Befehl jenes Gerät erreicht, sag es mir**. **+ Neue Regel → OT-Regel**
(in der Karte *Ihre Regeln* oder oben auf der Seite) öffnet den unter
[Eigene Regeln](detection-rules.md#ihre-eigenen-regeln-it-regeln-und-ot-regeln) beschriebenen Dialog, mit einer Vorlage für
jeden häufigen Fall und einer Vorschau, wie oft die Regel ausgelöst hätte.

| Feld | Bedeutung |
|---|---|
| Name | In der Warnung angezeigt: `Stop commands to line 1: HMI sent PLC stop (0x29) to PLC Line 1 (s7)`. |
| Protokoll | ein Protokoll (Modbus, Siemens S7, S7comm-plus, EtherNet/IP, DNP3, BACnet, OPC UA, IEC 104, IEC 61850 MMS / GOOSE / Sampled Values, PROFINET IO / DCP, CODESYS oder *beliebiges TLS* und die abgesicherten Varianten) oder beliebig. |
| Was | **jede Kommunikation überhaupt** (auch verschlüsselte: siehe unten), **beliebiger Steuerbefehl** (Stopp, Start, Download, Neustart, Operate), **beliebiger Schreibzugriff** (Register, Coils, Tags, Sollwerte) und/oder **Funktionen, deren Name** von Ihnen eingegebene Wörter enthält (`PLC stop`, `write single register`, `0x29`, `restart`). Trifft eines davon zu, genügt das. Das Formular bietet die in Ihrem Netzwerk tatsächlich gesehenen Funktionen an. |
| Ziele | nur wenn das empfangende Gerät eines davon ist: Geräte, Gerätetypen, Tags, Netze (die Adresse, die es jetzt hat, IPv4 oder IPv6), eine Purdue-Ebene, ein Wert „Zone / Zelle“ des Registers oder ein Standort. Leer = jedes Gerät. |
| Erlaubte Absender | nie für diese Absender (dieselbe Auswahl wie bei Zielen): zum Beispiel Ihr **Engineering-Arbeitsplatz**. |
| Punktzahl / Abstand | die Punktzahl, die die Warnung erhält (1-100; sie wird ausgelöst, auch wenn sie unter dem globalen Minimum liegt, weil Sie darum gebeten haben) und höchstens eine Warnung je Absender, Ziel und Protokoll in so vielen Minuten. |

Beginnen Sie mit einer fertigen („Siemens S7: CPU-Stopp“, „Modbus: beliebiger Schreibzugriff“, „DNP3: Neustart“, „BACnet: Gerät neu
initialisieren“, „IEC 61850: operate or select“, „OPC UA: jeder Schreibzugriff oder Methodenaufruf“, „PROFINET: device renamed,
re-addressed or factory reset“…) und passen Sie sie an. Weil OPC-UA-Methodenaufrufe als Schreiben gezählt werden, deckt
„beliebiger Schreibzugriff“ sie ebenfalls ab; ein Methodenaufruf kann alles von „Linie starten“ bis „eine Liste zurückgeben“ tun,
daher nennt DENIS ihn keinen Steuerbefehl, und ein Administrator, der weiß, welche Methoden zählen, verwendet eine OT-Regel.
OT-Regeln funktionieren auch während der Lernphase. Sie stehen den eingebauten Regeln gleich: Die *Gewichtung* von
`ot_command_watch` skaliert oder schaltet sie alle ab, und ihre Warnungen tragen dieselben Hinweise und gehen an dieselben Kanäle.
Eine OT-Regel vergleicht, was DENIS vom Draht dekodiert (siehe *Was es erkennt*); **jede Kommunikation** braucht keine Dekodierung
des Inhalts (nächster Abschnitt), aber trotzdem eine Nachricht, die DENIS rahmen kann (ein Segment, mit dem es nichts anfangen
kann, ergibt nichts).

## Verschlüsselter Verkehr: Wer mit wem spricht, bleibt sichtbar

Ist ein Protokoll verschlüsselt (OPC UA über TLS, Modbus/TCP Security, IEC 104 oder DNP3 über TLS, MQTT über TLS oder reines TLS
zum Web- oder Management-Port einer Steuerung), kann DENIS nicht lesen, was gesagt wird, aber die Header sind im Klartext, und für
die OT-Sicherheit reicht das oft: **Ein Gerät, das nie mit einem Client sprechen sollte und es doch tut, ist das Problem, was auch
immer es sagt.**

DENIS sieht zwischen zwei lokalen Geräten, ohne irgendeinen Inhalt zu lesen:

* **dass sie sprechen**, über welchen Port, in welcher Richtung (wer die Sitzung geöffnet hat), wie viele Pakete und Bytes und
  wann;
* das **Protokoll**, wenn ein TLS-gesicherter Port es nennt: `opcua-tls` (4843), `modbus-tls` (802), `iec104-tls` (19998),
  `dnp3-tls` (19999), `mqtt-tls` (8883) oder schlicht `tls` auf jedem anderen Port;
* aus dem **TLS-Handshake**: die Protokollversion (1.0 bis 1.3: Eine Steuerung, die noch TLS 1.0 verwendet, ist wissenswert) und
  den **Servernamen**, den der Client verlangt hat (SNI). Sie erscheinen in der Spalte *Gesehene Befehle* des Reiters OT, zum
  Beispiel `TLS 1.3 handshake (server name plc1.plant.local)`.

### Was jede Art von Schutz wirklich verbirgt

* **OPC UA (`opc.tcp`, Port 4840).** Der Sicherheits-*Modus* entscheidet. Bei **None** sind die Dienste lesbar. Bei **Sign**
  werden die Nachrichten signiert, aber **nicht verschlüsselt**, DENIS liest sie also genau wie bei None (Sign ist nicht
  „verschlüsselt“). Bei **Sign & Encrypt** sieht DENIS die Verbindung, die Sicherheitsrichtlinie (in der
  Kanal-Öffnungsnachricht genannt, zum Beispiel `Basic256Sha256`), Nachrichtengrößen und -anzahlen, aber **nicht, ob eine
  Nachricht liest oder schreibt**: Diese Nachrichten werden als `encrypted or unrecognised message` aufgeführt und zählen als
  keines von beidem. DENIS nennt eine Nachricht nur dann Lesen oder Schreiben, wenn auch der gesamte folgende Request-Header mit
  glaubwürdigen Werten parst, sodass verschlüsselte Bytes nie für ein Schreiben gehalten werden. Über TLS (Port 4843) sind nur
  TLS-Version und Servername sichtbar, wie oben.
* **S7comm-plus.** Ältere S7-1200/1500-Firmware und TIA-Portal-Versionen vor V17 verwenden Integritätsschutz, der **keine**
  Verschlüsselung ist: Lesen und Schreiben sind sichtbar. Bei „secure PG/HMI communication“ (TIA Portal V17 und neuer) wechselt die
  Sitzung nach dem Aufbau zu TLS: DENIS zeigt, wer mit welcher SPS spricht (`s7plus-tls`), und die TLS-Version, **nicht, was
  gesagt wird**.
* **IEC 61850 MMS** über TLS (Port 3782, IEC 62351-4) erscheint als `mms-tls`: der Weg, nicht der Inhalt. GOOSE und Sampled Values
  mit Sicherheit nach IEC 62351-6 werden weiterhin als Publisher erkannt; ihre Authentifizierungsdaten werden nicht geprüft.
* **CODESYS** V3 hat eine verschlüsselte Variante; DENIS kann erkennen, dass der Kanal CODESYS und (wenn er es ist) verschlüsselt
  ist, mehr nicht.

Diese Wege speisen dieselben Regeln wie die dekodierten: `ot_new_conversation` alarmiert, wenn ein nie dagewesener Weg erscheint
(mit dem Grund „the content is encrypted: DENIS sees who talks to whom, not what is said“ und ohne den Abzug für „only set-up
traffic“), und die **OT-Matrix** listet sie. TLS zwischen zwei gewöhnlichen Rechnern (zwei Büro-PCs) wird **nicht**
aufgezeichnet: nur Wege, an denen ein Industriegerät oder ein bekannter industrieller Port beteiligt ist. Reines TLS auf einem
Port, den kein Industrieprotokoll nutzt (etwa 8443), zählt nur dann als industrielle Konversation, wenn eines der beiden Geräte
eigene industrielle Nachweise hat (ein dekodiertes Industrieprotokoll oder ein industrieller Gerätetyp; ein Herstellername reicht
nicht), und wird dann als *TLS (nicht als industriell erkannt)* angezeigt. Ein Weg allein markiert ein Gerät nie als industriell.

### Eine Positivliste: Nur diese Geräte dürfen mit ihm sprechen

Die stärkste Regel für verschlüsselte OT betrifft nicht den Inhalt, sondern das **Wer**. Fügen Sie eine OT-Regel hinzu (*Regeln* →
*Neue OT-Regel* oder beginnen Sie mit **Nur diese Geräte dürfen mit ihm sprechen**), haken Sie **jede Kommunikation überhaupt** an,
setzen Sie die **Ziele** auf die Steuerung und die **erlaubten Absender** auf die Geräte, die mit ihr sprechen sollen (die HMI,
den Engineering-Arbeitsplatz). Jedes andere Gerät, das mit dieser Steuerung spricht, über irgendein Protokoll, verschlüsselt oder
nicht, löst die Warnung `ot_command_watch` mit dem Namen der Regel, dem Absender, dem Ziel und „communication“ oder „encrypted
communication“ aus. Sie löst ab der ersten Minute aus, während alles andere noch lernt. Geben Sie ein Protokoll an (zum Beispiel
*OPC UA (TLS)*), um sie einzuengen, oder lassen Sie *beliebiges Protokoll*.

Dafür muss der Mirror-Port den Verkehr zwischen den Geräten tragen (dieselbe Voraussetzung wie für alles im OT-Modus).

## Ohne Anlage ausprobieren

* **`denis replay capture.pcap`** schickt jeden Ethernet-Paketmitschnitt durch dieselben Decoder, dasselbe Inventar
  und dieselben Regeln für industrielle Konversationen wie der Live-Collector und gibt die Geräte, die Konversationen
  (mit den verwendeten Funktionen) und die Warnungen aus. Die Regeln für anderen Verkehr (Verbindungen ins Internet,
  Scans) laufen auf einer Datei nicht, sodass eine leere Warnungsliste über diesen Verkehr nichts aussagt. Eine
  abgeschnittene oder beschädigte Datei wird bis dorthin gelesen, und die Ausgabe sagt das. Nichts wird gespeichert.
  `--subnet` engt ein, was als lokal zählt; `--learning-secs` legt fest, wie lange neue Wege still akzeptiert werden
  (Standard 0, sodass jeder neue Weg alarmiert).
* **Die Stichprobenprüfung** (ein Skript aus dem eigenen Testsatz des Projekts, nicht Teil des Release-Pakets) lädt echte
  Mitschnitte aus den öffentlichen Sammlungen [ICS-pcap](https://github.com/automayt/ICS-pcap) und ITI ICS-Security-Tools (Modbus,
  Siemens S7 und S7comm-plus, IEC 61850 MMS und GOOSE, PROFINET, IEC 104, BACnet, EtherNet/IP-Firmwareänderung…) und prüft, dass
  DENIS findet, was jeder bekanntermaßen enthält, und erzeugt einen Mitschnitt verschlüsselten Verkehrs aus echten
  OpenSSL-Handshakes. Sie prüft auch OPC UA gegen Verkehr aus dem Open-Source-Stack `asyncua` (je eine Sitzung in den Modi None,
  Sign und Sign & Encrypt, mit einem Lesen, einem Schreiben und einem Methodenaufruf; wird mit einem Hinweis übersprungen, wenn
  `asyncua` nicht installiert ist). Sie läuft vor jeder Version. Denselben Effekt erzielen Sie mit `denis replay` auf jedem
  Mitschnitt, den Sie haben.
* Für einen *Live*-Prüfstand gibt es Open-Source-Simulatoren (zum Beispiel Conpot, einen ICS-Honeypot, der Modbus, S7 und BACnet
  spricht, und OpenPLC, eine Soft-SPS mit Modbus-, DNP3- und EtherNet/IP-Servern); führen Sie einen in einer VM aus, setzen Sie
  DENIS auf den Mirror des virtuellen Switches und richten Sie einen Client darauf. DENIS wurde hier nicht gegen sie ausgeführt;
  die Mitschnitte oben sind das, womit es geprüft wurde.

## Grenzen, die man kennen sollte

* Die Dekodierung ist **bewusst flach**: genug, um zu sagen, *welches Protokoll, wer der Server ist, ob es ein Lesen, ein Schreiben
  oder eine Zustandsänderung ist*, und bei Modbus, welche Register ein Schreiben adressiert. Sie dekodiert keine Tags oder Werte, kann also
  nicht sagen, *was* geschrieben wurde.
* **Eine fehlende Warnung ist kein Beweis, dass kein Befehl gesendet wurde.** DENIS dekodiert **je TCP-Segment**, mit einer kleinen,
  begrenzten Hilfe für Nachrichten, die nicht in ein Segment passen; es setzt TCP-Ströme **nicht** wieder zusammen. Genau
  abgedeckt ist:
  * **Mehrere Nachrichten in einem Segment** (Modbus/TCP, S7comm und die anderen ISO-on-TCP-Protokolle, EtherNet/IP, DNP3,
    IEC 104, OPC UA, MQTT): Jede vollständige Nachricht wird gelesen, bis zu 4.096 je Segment, und das Segment wird als die stärkste
    Nachricht darin gemeldet (Steuerung, dann Schreiben, dann Lesen). Eine harmlose Nachricht vor einem Befehl verbirgt ihn
    nicht.
  * **Eine Nachricht über zwei oder mehr Segmente verteilt**: Je Richtung einer Verbindung wird eine unvollständige Nachricht
    zurückgehalten (höchstens 4 KB, höchstens 30 s, in höchstens 1.024 Verbindungen, die am längsten nicht genutzte zuerst
    hinaus) und durch das **nächste Segment in Folge** vervollständigt. Ein an beliebigem Byte, Header inbegriffen,
    abgeschnittener Befehl wird gesehen. Alles außer der Reihe, mit Lücke, überlappend oder nach Ablauf der Zeit verwirft das
    Zurückgehaltene und wird gezählt (`reassembly gap`): DENIS ordnet Segmente nie um. Diese Zähler stehen unter `/metrics`
    (`denis_ot_stream_*`, `denis_ot_conversations_dropped_total`), und Zustand warnt, wenn Verbindungszustände vergessen werden
    mussten, ein Segment mehr Nachrichten enthielt, als gelesen werden, oder tausend Fortsetzungen verloren gingen. Eine
    Nachricht länger als 4 KB wird nicht klassifiziert (OPC UA schon, aus ihrem ersten 1 KB); die Bytes danach werden
    übersprungen, damit die nächste Nachricht gefunden wird.
  * Ein Mitschnitt, der **mitten im Strom** beginnt, nimmt den Strom beim ersten Segment auf, das mit einem gültigen Header
    beginnt.
  * Ein **exakt doppeltes** Segment (eine Neuübertragung oder eine doppelte SPAN-Kopie) wird nicht zweimal gezählt.
  * **Eine in COTP-Stücken gesendete Nachricht** (ISO-on-TCP-Daten-TPDUs mit nicht gesetztem End-of-Transmission-Bit: eine große
    S7comm- oder MMS-Nachricht) wird aus ihren Stücken in Reihenfolge zusammengesetzt, bis 4 KB, und dekodiert, wenn das letzte
    Stück eintrifft. Eine Nachricht, die die 4 KB überschreitet, wird samt ihren restlichen Stücken verworfen (als zu lang zum
    Lesen gezählt).
  * **Eine DNP3-Nachricht über mehrere Link-Frames** (Transport FIR bis FIN) wird genauso zusammengesetzt: Der Funktionscode wird
    aus den zusammengefügten Anwendungsdaten gelesen, sodass ein Befehl, dessen Funktionscode im zweiten Frame liegt oder nach
    einem ersten Frame mit nur dem Transportbyte, trotzdem gesehen wird, und die Fortsetzungsframes werden nicht als eigene
    Nachrichten gezählt. Frames außerhalb der Transportreihenfolge werden auf die alte Weise gelesen (als „continuation
    fragment“).
  * **Mehrere DNP3-Frames in einem UDP-Datagramm** werden alle gelesen (der stärkste wird gemeldet). Die anderen UDP-Protokolle
    tragen genau eine Nachricht je Datagramm, und nur diese wird gelesen.
  * **Eine durch IP-Fragmentierung zerschnittene Nachricht** (seit 4.1.2) wird wieder zusammengesetzt, IPv4 wie IPv6,
    in beliebiger Fragmentreihenfolge, wenn das Datagramm zu einem industriellen Port geht oder von ihm kommt (die
    Ports in der Tabelle oben); anderer Verkehr wird nie zusammengesetzt, und unfragmentierte Pakete nehmen denselben
    Weg wie zuvor. Harte Grenzen je Mitschnitt-Thread: höchstens 64 Datagramme gleichzeitig in Arbeit und 16 je
    Quelladresse (darüber wird das älteste verworfen), 1 MB Puffer insgesamt und 256 KB je Quell-IP-Adresse (seit
    4.1.3; eine Quelle über ihrem Anteil verdrängt zuerst ihre eigenen ältesten Datagramme), 64 Fragmente und 65.535
    Bytes je Datagramm und 5 Sekunden vom ersten bis zum letzten Fragment. **Fragmente, die bereits empfangene Bytes
    mit anderen überschreiben** (die Overlap- und Teardrop-Umgehungen), oder zwei verschiedene Enden eines Datagramms
    verwerfen das ganze Datagramm, und seine restlichen Fragmente werden ignoriert: DENIS rät nie, welcher Kopie das
    Gerät glauben wird. Eine exakte Wiederholung eines Fragments wird akzeptiert. **Winzige Fragmente** werden
    abgelehnt: ein erstes Fragment ohne den ganzen TCP- oder UDP-Header oder ein anderes Fragment als das letzte mit
    weniger als 48 Bytes. Wird der Platz knapp, gehen Datagramme, deren erstes Fragment noch nicht da ist, vor einem
    industriellen, und anderer Verkehr verdrängt nie eines. Seit 4.1.3: Ein zusammengesetztes **UDP**-Datagramm wird
    nur bis zu seinem UDP-Längenfeld gelesen, wie das empfangende Gerät es liest (Bytes danach werden ignoriert; eine
    UDP-Länge unter 8 oder über das Datagramm hinaus verwirft es, `malformed`). Die TCP- oder UDP-**Prüfsumme** eines
    zusammengesetzten Datagramms wird über den IPv4- oder IPv6-Pseudo-Header geprüft; eine falsche stoppt die
    Dekodierung **nicht** (ein Gerät, dessen Stack keine Prüfsummen verifiziert, führt einen solchen Befehl aus), sie
    wird gezählt (`denis_ot_checksum_mismatch_total{reassembled="true"}`) und in der Zustandswarnung angezeigt.
    Dasselbe **zweimal gesehene Datagramm** (gleiche Adressen, Protokoll, IP-Identifikation und Bytes innerhalb von 5
    Sekunden) unter einer anderen Quell-MAC, wie ein Mirror, der beide Seiten eines Routers sieht, es liefert, wird
    einmal dekodiert (`denis_ot_fragments_duplicate_total`); eine exakte Wiederholung unter derselben Quell-MAC wird
    erneut dekodiert. Die Zähler stehen unter `/metrics` (`denis_ot_fragments_reassembled_total`,
    `denis_ot_fragments_dropped_total{reason="timeout|limit|overlap|oversize|tiny|malformed|truncated"}`) und zählen
    nur Datagramme mit industriellen Ports; Zustand warnt beim ersten überlappenden, winzigen, zu großen oder
    verdrängten Datagramm, beim ersten mit falscher Prüfsumme oder nach hundert unvollständigen. Bekannte Grenzen: Der
    Speicheranteil gilt je Quell-IP-Adresse, ein Absender mit vielen lokalen Adressen erhält also weiterhin viele
    Anteile, und über der 1-MB-Grenze wird das älteste offene Datagramm irgendeiner Quelle verdrängt (als `limit`
    gezählt und gemeldet); eine Kopie eines Datagramms von einer anderen MAC wird nicht von der Kopie eines Routers
    unterschieden (sie wird als Duplikat gezählt, nicht dekodiert).
  * **Nicht abgedeckt**: protokollinterne Fragmentierung oberhalb dieser Schichten (S7comm-plus- und OPC-UA-Nachrichten aus
    mehreren Chunks werden aus ihrem ersten Chunk klassifiziert); HART-IP und CODESYS (nur benannt); alles Verschlüsselte. Ein
    Gerät im Zellennetz kann jedes davon absichtlich nutzen, und eine Mitschnittkarte mit eingeschaltetem GRO/LRO fügt Frames
    selbst zusammen. **Schalten Sie GRO/LRO auf der Mitschnittschnittstelle ab**: siehe
    [Bereitstellung, Receive-Offload](deployment.md#receive-offload-grolro-auf-der-erfassungsschnittstelle) dafür, wie es nach
    einem Neustart erhalten bleibt, und zur Zustandswarnung, die sagt, wenn es noch eingeschaltet ist.
  * **Keine Prüfung von Prüfsumme, CRC oder TCP-Gültigkeit stoppt die Dekodierung**, ein gefälschter oder beschädigter Frame wird
    also wie ein echter gelesen (ein gefälschter Frame kann die 10-Minuten-Wiederholsperre von `ot_control_command` starten).
    TCP-/UDP-Prüfsummen werden nur gezählt (`denis_ot_checksum_mismatch_total`, `reassembled="false"` für unfragmentierte
    Pakete, deren Prüfsumme Offload und Receive-Zusammenfassung auf dem mitschneidenden Host unvollendet lassen können;
    `"true"` für zusammengesetzte).
  * Verschlüsselte oder undurchsichtige Kanäle (TLS, Sign & Encrypt, S7comm-plus mit TLS) zeigen nur die Verbindung, nie die
    Befehle.
  * Anzahlen sind „gesehene Nachrichten“, keine Summen. S7comm-plus und MMS akzeptieren auch ein Segment, das ohne den üblichen
    ISO-on-TCP-Header beginnt (headerlose COTP-Fortsetzung); klassisches S7comm erhält diese Toleranz **nicht** (ein einzelner
    TPKT-Header, gefolgt vom Rest im nächsten Segment, wird durch das Zurückhalten oben behandelt).
* OPC-UA-Lesen, -Schreiben und -Methodenaufrufe werden nur dekodiert, wenn der Kanal None oder Sign ist; bei Sign & Encrypt sind
  sie nicht sichtbar (siehe *Verschlüsselter Verkehr*). Eine Nachricht über mehrere Chunks zählt als ein „message chunk“. OPC UA
  PubSub, die HTTPS- und WebSocket-Abbildungen und OPC Classic (DCOM) werden nicht dekodiert. Bei Reverse Connect (der Server
  wählt den Client an) wird die Richtung aus dem Nachrichtentyp genommen.
* S7comm-plus wird vom klassischen S7comm unterschieden, aber CPU-Stopp/-Start und Programm-Download werden nicht als
  Steuerbefehle gemeldet, und TLS-geschützte Sitzungen erscheinen nur als Wege. Siemens veröffentlicht keine Spezifikation, der
  Decoder meldet daher nur, was er gegen Aufzeichnungen verifiziert hat, und sagt sonst „unrecognised“.
* IEC 61850 GOOSE und Sampled Values: nur Publisher und ihre Steuerblöcke, und nur wenn der Mirror den Stationsbus (GOOSE) oder
  den Prozessbus (Sampled Values) trägt: siehe *Layer-2-Verkehr*. DENIS verfolgt keine State- oder Sequenznummern, erkennt also
  kein wiedergespieltes GOOSE; es meldet denselben, von zwei Quelladressen veröffentlichten Steuerblock (`ot_goose_conflict`).
  R-GOOSE / R-SV (über UDP) und HSR-getaggte Frames werden nicht dekodiert.
* PROFINET: Verbindungsmanagement, Record-Lesen und -Schreiben, DCP Set und die I&M-Identität werden dekodiert. Die zyklischen
  Echtzeitdaten und Alarme werden **nicht** gemeldet (sie würden nichts hinzufügen, was der Verbindungsaufbau nicht schon sagt).
* CODESYS wird nur erkannt (siehe *Was es erkennt*).
* Verschlüsselte Industrieprotokolle (OPC UA mit Sign & Encrypt, S7comm-plus mit TLS, alles in TLS) erscheinen als **Wege** (wer
  mit wem spricht, wie viel, TLS-Version und Servername), nie als Befehle: siehe *Verschlüsselter Verkehr*. Cipher-Suites,
  Zertifikate und zeitliche Verkehrsmuster werden nicht analysiert.
* Nach einer Aktualisierung, die DENIS mehr von einem Protokoll dekodieren lehrt (zum Beispiel OPC-UA-Lesen und -Schreiben oder
  S7comm-plus), werden die neu entdeckten Wege eine Lernphase lang still gelernt, sodass die Aktualisierung selbst keine
  Warnungen auslöst. Steuerbefehle werden davon nie zurückgehalten. Nach dem Aktualisieren eines entfernten Collectors gilt
  dasselbe für die Wege, die er neu meldet.
* IPv4 und (mit `--ipv6`) IPv6; die Echtzeitschicht von PROFINET und EtherCAT werden nicht analysiert.
* Alles, was am Mirror-Port nicht sichtbar ist, wird nicht gesehen. Prüfen Sie, dass der Port wirklich den Verkehr trägt, der
  Sie interessiert (der Reiter **OT** sollte die erwarteten Steuerungen innerhalb von Minuten zeigen).
* DENIS ist ein **Überwachungs**werkzeug. Es sendet nie Befehle an Steuerungen und sperrt standardmäßig nie selbst etwas (ein
  Administrator kann optional einen Switch-Port darüber deaktivieren; siehe
  [Einen Port deaktivieren](switches.md#einen-port-deaktivieren); die automatische Durchsetzung ist ein separater,
  experimenteller, standardmäßig ausgeschalteter Schalter, siehe [Durchsetzung](enforcement.md)).

## SCL-Import (Engineering-Datei nach IEC 61850)

Ein Umspannwerk nach IEC 61850 wird durch eine **SCL-Datei** aus dem Engineering-Werkzeug beschrieben (eine SCD für die ganze
Station oder eine CID, ICD oder IID für ein IED). Sie nennt jedes IED, wo jedes im Netzwerk sitzt und welche GOOSE-,
Sampled-Values- und Report-Control-Blöcke es laut Projektierung veröffentlichen soll. DENIS kann sie importieren und als
**Kontext** verwenden: Es zeigt, welche beobachteten Geräte in der Datei stehen und welche nicht und welche projektierten IEDs es
nicht gesehen hat. Es löst aus der Datei **keine** Warnung aus und sperrt nichts. (Eine darauf aufbauende Positivlisten-Regel,
„GOOSE von einer Quelle, die nicht in der Datei steht“, ist ein möglicher späterer Schritt.)

**Import.** Wählen Sie auf dem Reiter **OT** unter *Engineering-Datei (IEC 61850 SCL)* die Datei und drücken Sie *SCL-Datei
importieren*. Nur ein Administrator kann importieren oder löschen. Jeder Standort (die lokale Konsole und der Standort jedes
entfernten Collectors) hat seinen eigenen Import, und ein erneuter Import **ersetzt** den vorherigen dieses Standorts.
*Import löschen* entfernt ihn. Jeder Import und jedes Löschen wird ins Audit-Protokoll geschrieben, mit wer es tat, dem SHA-256
der Datei und den Anzahlen, nie dem Inhalt der Datei. Die Datei selbst wird nicht gespeichert: nur der extrahierte Kontext.

**Was gelesen wird.**

| Aus der Datei | Verwendet für |
|---|---|
| jedes IED: Name, Typ, Hersteller, Konfigurationsversion | die Liste der projektierten IEDs; in Zeile und Panel des Geräts als *Im SCL projektiert* angezeigt |
| die Adresse des IED im Abschnitt `Communication` (IP, Subnetz, Gateway und seine MAC, wenn die Datei eine angibt) | die Zuordnung eines IED zu einem entdeckten Gerät |
| jeder GOOSE-Steuerblock: Name, Datensatz, `confRev`, GOOSE-ID und die `GSE`-Adresse (Multicast-MAC, APPID, VLAN-ID und Priorität) | festzustellen, ob ein beobachteter Publisher projektiert ist; die Steuerblockreferenz wird so zusammengesetzt, wie der Draht sie trägt (`<IED name><LDevice inst>/LLN0$GO$<name>` oder das `ldName` des logischen Geräts) |
| jeder Sampled-Values-Steuerblock: Name, `smvID`, Datensatz, `confRev`, Abtastrate und die `SMV`-Adresse | dasselbe für Sampled-Values-Ströme |
| Report-Control-Blöcke und ob ein Access Point einen `Server` enthält | die Anzahl der Report-Blöcke und welche IEDs MMS-Server sind |

**Was nie gelesen oder behalten wird.** Werte jeglicher Art (`Val`, also keine Einstellung, kein Sollwert und kein
Datenattributwert), die Datentypvorlagen, die Datensatzmitglieder, der Substation-Abschnitt und alles aus einer privaten
Erweiterung eines Herstellers. Diese Teile der Datei werden nur auf Wohlgeformtheit geprüft und verworfen.

**Was der Reiter OT nach einem Import zeigt.**

* Die Liste der projektierten IEDs, mit dem entdeckten Gerät, dem jedes zugeordnet wurde (nach IP-Adresse oder nach MAC, wenn die
  Datei die eigene MAC des IED angibt). Ein zugeordnetes Gerät zeigt außerdem *Im SCL projektiert: IED-Name, Hersteller,
  Steuerblöcke* in der Tabelle der OT-Geräte und in seinem Detailpanel.
* **Beobachtete Publisher und Server: im SCL oder nicht.** Eine Zeile je Gerät und Protokoll (GOOSE, Sampled Values, MMS-Server):
  *im SCL*, *teilweise im SCL* (einige der gesehenen Steuerblöcke sind projektiert, andere nicht) oder *nicht im SCL*. Ein GOOSE-
  oder Sampled-Values-Publisher wird nach dem Steuerblock beurteilt, den er veröffentlicht (dem auf dem Draht gesehenen `gocbRef`
  oder `svID`), sodass ein Gerät, das einen Block veröffentlicht, den die Datei nicht hat, *nicht im SCL* ist, auch wenn seine
  Adresse zu einem IED passt. Die Details sagen auch, wenn die APPID oder die Konfigurationsrevision eines Blocks von der Datei
  abweicht (eine geänderte Revision bedeutet, dass der Publisher seit Erstellung der Datei neu konfiguriert wurde). Ein MMS-Server
  wird nach seiner Adresse beurteilt.
* **Im SCL erwartet, aber nicht gesehen**: IEDs, die laut Datei etwas veröffentlichen oder bereitstellen sollen, das DENIS an
  diesem Standort nicht beobachtet hat, mit dem, was fehlte, und ob überhaupt ein Gerät mit dieser Adresse im Netzwerk ist.

**Grenzen, die man kennen sollte.**

* Dies ist eine Datei, die Sie bereitstellen, nichts, was DENIS verifiziert. Ist die Datei veraltet, sehen Geräte korrekterweise
  nach „nicht im SCL“ aus. Ein als *nicht im SCL* geführtes Gerät ist eine zu stellende Frage, kein Befund.
* Sampled Values werden nur dekodiert, wenn das eingeschaltet ist (Einstellungen, Erfassung, Netzwerkschnittstelle, Erweitert),
  und der Mirror-Port muss das Segment tragen: Ein als nicht gesehen geführtes IED kann schlicht auf einem Segment liegen, das der
  Mirror nicht abdeckt.
* Die Multicast-Adresse in einem `GSE`- oder `SMV`-Element ist das *Ziel*. DENIS hält das Ziel eines Frames nicht fest, die
  projektierte MAC wird daher gespeichert und zur Orientierung angezeigt, aber ein Publisher wird über seine
  Steuerblockreferenz und seine eigene Adresse zugeordnet, nicht über die Multicast-MAC.
* Der Leser ist bewusst streng: nur UTF-8, höchstens 5 MB, eine Datei mit einem `DOCTYPE` oder irgendeiner Entity-Deklaration wird
  abgelehnt (das schließt External-Entity- und „Billion laughs“-Angriffe aus), ebenso Dateien mit mehr als 64 Verschachtelungsebenen,
  mehr als 400.000 Elementen, mehr als 64 Attributen an einem Element, mehr als 1.000 IEDs oder mehr als 4.000 Steuerblöcken einer
  Art. Die Datei muss im SCL-Namensraum von IEC 61850 (`http://www.iec.ch/61850/2003/SCL`) liegen. Elemente aus anderen
  Namensräumen (Herstellererweiterungen) werden übersprungen. Eine abgelehnte Datei ändert nichts, und der Grund wird angezeigt.
* Was validiert wurde: der Parser gegen kleine, von Hand geschriebene Dateien, die der Struktur des öffentlichen
  IEC-61850-6-Schemas folgen, und die Form der GOOSE-Steuerblockreferenz gegen die GOOSE-Aufzeichnungen, die der OT-Abschnitt
  bereits verwendet. Er wurde **nicht** gegen echte SCD-Dateien aus jedem Engineering-Werkzeug ausprobiert; eine Datei, die DENIS
  anders liest als Ihr Werkzeug, ist eine Meldung wert. Die Hinweise, die DENIS zu einer Datei ausgibt (Duplikate, eine Adresse,
  die keine ist, eine Adresse für einen Steuerblock, den das IED nicht hat), werden unter dem Import angezeigt.

<!-- source-sha256: df92a41289c13ec91dff521ce06ff5041fcbb7ac7c372cb3c41df57cb45f6ae7 -->
