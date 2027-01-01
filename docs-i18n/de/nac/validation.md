# Validierung der Durchsetzung

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/validation.md).*

Diese Seite sagt, was für jeden Durchsetzungskonnektor getestet wurde, auf welcher Stufe und was nicht. Sie behauptet
nichts, was nicht getestet ist. Sie hat zwei Teile: die Ergebnisse des **Validierungsrahmens** (eine Liste von Szenarien, die
in der eigenen Testsuite von DENIS gegen ein simuliertes Gerät jedes abgedeckten Konnektors läuft) und die **Labor-Checkliste**
für die Tests, die nur echte Geräte beantworten können.

## Die vier Stufen

| Stufe | Was getan wurde | Was sie zeigen kann |
|---|---|---|
| **Unit-getestet** | Kleine Teile für sich: Konfigurationsprüfungen, Adressprüfungen, Parser, die Schutzprüfungen. | Das Teil tut, was sein Test sagt. |
| **Gegen Simulation integrationsgetestet** | Der echte Konnektor, der echte Code für Plan, Anwenden, Aufheben, Ablauf, Abgleich und Journal, gegen ein **simuliertes** Gerät (ein Ersatzserver, der das Protokoll des Herstellers spricht, aus der Herstellerdokumentation geschrieben). Die Matrix unten ist diese Stufe. | Der eigene Code von DENIS verhält sich so, wie das Szenario sagt, wenn sich das Gerät wie simuliert verhält. Sie sagt **nichts** darüber, wie sich das echte Gerät oder seine Software verhält. |
| **Gegen Live-API validiert** | Der Konnektor gegen einen echten Herstellerdienst oder eine virtuelle Appliance, ohne Auswirkung auf die Produktion. | Was die API des Herstellers wirklich antwortet, für die getestete Version. Bisher nur Teilergebnisse: Cisco-Catalyst-Switches über SNMP sowie Cisco FTD über FDM und über FMC, in der Cisco-DevNet-Sandbox (siehe die Tabellen unten). Ein Sandbox-Gerät kann physisch oder virtuell sein; jedes Ergebnis sagt welches, und ein virtuelles wird nie als echtes Gerät bezeichnet. |
| **Auf echter Hardware validiert** | Das Labor des Inhabers: ein echtes Gerät, ein Test-Client, eine Sonde, die sieht, ob der Datenverkehr wirklich aufgehört hat. Je Aktion festgehalten (Gerät, Aktion, Methode, Version) im eigenen Validierungsprotokoll des Projekts und in den Tabellen *Validiert* der Konnektorseiten. | Was das Gerät wirklich getan hat, für die getestete Version. |

Ein Bestehen auf einer Stufe wird nicht zu einem Bestehen auf der nächsten. Ein Ergebnis für eine Aktion überträgt sich nicht auf eine andere Aktion
desselben Konnektors.

## Die Szenarien

Jedes Szenario läuft in einer Datenbank und mit einem eigenen simulierten Gerät, über denselben Weg wie die Konsole:
der Plan mit seinen Ablehnungen, das Anwenden, das Zurücklesen, das Aufheben, der Ablauf-Job und der Abgleich-Job. Ein Szenario
schaltet nie eine Schutzprüfung ab: Der Notschalter und das Stundenlimit werden so eingestellt, wie die Einstellungsseite sie einstellt, und
sonst wird nichts geändert außer dem simulierten Gerät.

| Szenario | Was es prüft | Laborzeile |
|---|---|---|
| Notschalter | Bei ausgeschaltetem Schalter erreicht nichts das Gerät. Ein Plan, der vor dem Ausschalten gemacht wurde, wird beim Anwenden abgelehnt (der Schalter wird erneut geprüft). Ein Aufheben funktioniert bei ausgeschaltetem Schalter trotzdem. | T14 |
| Stundenlimit | Bei einem Limit von eins wird die zweite Aktion abgelehnt und das Gerät nicht angefasst. | T15 (der gleichzeitige Fall nur im Labor) |
| Falsche Zugangsdaten | Zugangsdaten, die das Gerät nicht annimmt: keine Änderung am Gerät, kein falscher Erfolg, und die Bytes der Zugangsdaten erscheinen in keinem Ergebnis, keiner Audit-Zeile und keiner Journalzeile (geprüft, ohne sie auszugeben). Danach funktionieren die richtigen Zugangsdaten wieder. | T02 |
| Nur-Lese-Zugangsdaten | Zugangsdaten, die lesen und nicht schreiben dürfen: nie als durchgesetzt gemeldet, nichts auf dem Gerät gehalten. | T02 |
| Verbindung vor dem Schreiben verloren | Keine Anfrage erreicht das Gerät: nicht als durchgesetzt gemeldet, nichts gehalten, und sobald die Leitung zurück ist, endet alles dort, wo es begann, und eine neue Anfrage funktioniert. | T13 |
| Verbindung nach einem beliebigen Schritt des Anwendens verloren | Bei HTTPS-Geräten wird die Leitung nacheinander nach jeder Verbindung eines Anwendens gekappt (ein Weiterleiter zwischen DENIS und dem simulierten Gerät). Wo auch immer der Schnitt liegt: Hält das Gerät die Änderung, kann eine aktive Journalzeile sie rückgängig machen; „durchgesetzt“ wird nur gemeldet, wenn das Gerät sie hält; nachdem die Leitung zurück ist, bringen Zurücklesen und Aufheben das Gerät dorthin, wo es begann. | T13 |
| Antwort nach erfolgreichem Schreiben verloren | Das Gerät wendet den Schreibvorgang an, und die Antwort kommt nie an: DENIS sagt nicht bestätigt oder durchgesetzt (nie fehlgeschlagen), das Gerät hält die Änderung, eine aktive Zeile kann sie rückgängig machen, DENIS sendet keinen zweiten Schreibvorgang, das Zurücklesen beim Abgleich schließt die Zeile nicht als fehlgeschlagen, und das Aufheben stellt wieder her. | T11 |
| Abweichung beim Zurücklesen | Das Gerät antwortet mit Erfolg und hat die Änderung nicht angewendet: nie als durchgesetzt gemeldet. | T05 |
| Aufheben nach einem DENIS-Neustart | Die Datenbank wird erneut geöffnet, nichts wird im Speicher gehalten; die aktive Zeile ist da, und das Aufheben stellt das Gerät wieder her. | T25 |
| Zeit abgelaufen, während DENIS unten war | Nach einem Neustart jenseits der Endzeit hebt der erste Ablaufdurchlauf die überfällige Aktion auf. | T26 |
| Wert zwischenzeitlich geändert | Jemand anderes ändert das Gerät, nachdem DENIS gehandelt hat (nimmt den Eintrag heraus oder setzt ein anderes VLAN). Das Aufheben überschreibt nicht, was die andere Person getan hat, und lässt die Aktion nicht aktiv. | T19 |
| Doppelte Anfrage | Derselbe Plan zweimal angewendet ist eine Änderung (die zweite Antwort ist eine Wiederholung der ersten). Eine neue Anfrage für ein Ziel mit aktiver Aktion wird abgelehnt. | T09 |
| Geschütztes Ziel | Ein Ziel in der eigenen Schutzliste des Konnektors wird beim Plan abgelehnt, und das Gerät wird nicht angefasst. | T16 |
| Ziel „Hands off“ | Ein Ziel auf der Hands-off-Liste wird beim Plan abgelehnt. | T16 |
| Infrastrukturziel | Ein Ziel, das das Inventar als Gateway oder Switch-Uplink kennt, wird beim Plan abgelehnt. | T16 |

Der Rahmen prüft sich selbst: Seine eigenen Tests machen jeweils eine Sache in einem simulierten Gerät kaputt (Zugangsdaten, die
in einem Protokoll erscheinen, ein Ziel, das nichts schützt, ein Gerät, das nicht dort endet, wo es begann, eines, das die Änderung nicht zeigt)
und verlangen, dass das passende Szenario rot wird.

## Ergebnisse des Rahmens

Führen Sie ihn mit `cargo test --lib validation` aus (etwa eine halbe Minute). Jede Spalte ist ein Konnektor und **seine primäre
Aktion in der Simulation**:

* Cisco: einen Access-Port in das Quarantäne-VLAN verschieben (`vmVlan`), ein simulierter Catalyst 2960-X antwortet.
* Generisches SNMP: einen Access-Port in das Quarantäne-VLAN verschieben (`dot1qPvid`) auf einem simulierten Switch, der den ganzen
  Standardsatz beantwortet, wobei die VLAN-Port-Listen zurückgelesen werden.
* Palo Alto: ein Gerät über die **statische** Adressgruppe blockieren (Kandidatenänderung, Teil-Commit).
* FortiGate: ein Gerät über die Adressgruppe blockieren.
* MikroTik: ein Gerät über die Adressliste blockieren.
* UniFi: einen kabelgebundenen Client über seine Hardwareadresse sperren (`block_sta`).

<!-- matrix:start -->
| Szenario | Cisco | Generisches SNMP | Palo Alto | FortiGate | MikroTik | UniFi |
|---|---|---|---|---|---|---|
| Der Notschalter blockiert Schreibvorgänge (beim Anwenden erneut geprüft); ein Aufheben funktioniert trotzdem | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Stundenlimit hält | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Falsche Zugangsdaten: nichts geschrieben, Zugangsdaten in keinem Protokoll | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Nur-Lese-Zugangsdaten: nichts geschrieben, kein falscher Erfolg | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Verbindung vor dem Schreiben verloren | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Verbindung nach einem beliebigen Schritt des Anwendens verloren (jeder Schnittpunkt) | nicht abgedeckt | nicht abgedeckt | bestanden | bestanden | bestanden | bestanden |
| Antwort nach erfolgreichem Schreiben verloren: unbekannter Zustand, Abgleich, kein zweiter Schreibvorgang | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Abweichung beim Zurücklesen: Erfolg behauptet, nichts angewendet | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Aufheben nach einem DENIS-Neustart | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Zeit abgelaufen, während DENIS unten war: beim erneuten Start aufgehoben | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Wert zwischenzeitlich von jemand anderem geändert: kein Überschreiben | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Doppelte Anfrage: nur eine Änderung | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Geschütztes Ziel abgelehnt | nicht abgedeckt | nicht abgedeckt | bestanden | bestanden | bestanden | bestanden |
| Ziel „Hands off“ abgelehnt | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
| Infrastrukturziel abgelehnt | bestanden | bestanden | bestanden | bestanden | bestanden | bestanden |
<!-- matrix:end -->

„Nicht abgedeckt“ bedeutet, dass die Simulation die Situation nicht erzeugen kann. Nichts wird stillschweigend übersprungen: Jeder Konnektor erklärt
seine nicht abgedeckten Szenarien in seinem Test, und der Test schlägt fehl, wenn die erklärte Liste und das tatsächliche Ergebnis abweichen. Die
Gründe:

<!-- reasons:start -->
- Cisco / Verbindung nach einem beliebigen Schritt des Anwendens verloren (jeder Schnittpunkt): Der Ersatz wird nicht über eine Leitung erreicht, die sich kappen lässt (keine TCP-Verbindung zum Kappen)
- Cisco / Geschütztes Ziel abgelehnt: Der Ersatz hat kein geschütztes Ziel
- Generisches SNMP / Verbindung nach einem beliebigen Schritt des Anwendens verloren (jeder Schnittpunkt): Der Ersatz wird nicht über eine Leitung erreicht, die sich kappen lässt (keine TCP-Verbindung zum Kappen)
- Generisches SNMP / Geschütztes Ziel abgelehnt: Der Ersatz hat kein geschütztes Ziel
<!-- reasons:end -->

So lesen Sie die Tabelle und was sie nicht zeigt:

* Ein Bestehen ist nur die Stufe der Integration gegen Simulation (siehe die Tabelle der Stufen). Die simulierten Geräte wurden aus
  der Herstellerdokumentation geschrieben und, wo vorhanden, aus auf echten Geräten aufgezeichneten Antworten; sie können sich beim
  echten Gerät irren.
* SNMP läuft über UDP. Eine falsche Community, eine verlorene Anfrage und eine verlorene Antwort sehen alle wie Schweigen aus, daher endet bei den beiden SNMP-Spalten eine falsche Zugangsangabe **nicht bestätigt** (nie durchgesetzt, das Gerät unberührt, das Aufheben schließt sie) statt
  abgelehnt, und „Verbindung verloren“ ist eine verlorene Anfrage. Der Transport selbst kann ein identisches, absolutes SET bis zu
  dreimal senden, wenn keine Antwort kommt; das Szenario erlaubt genau das und nicht mehr.
* Ein Switch hat keine eigene Liste geschützter Adressen; ein Gerät hinter einem Port wird durch die Hands-off-Liste
  und durch die Infrastrukturregeln geschützt, die eigene Zeilen haben.
* Ein auf halbem Weg abgebrochenes Anwenden kann ein ungenutztes, von DENIS angelegtes Objekt hinterlassen (zum Beispiel ein FortiGate-Adressobjekt, das
  in keiner Gruppe ist). Es setzt nichts durch; der Abgleichdurchlauf führt es als verwaistes Objekt auf, und eine Person entfernt es auf der
  Seite Zustand. Der Rahmen entfernt solche Objekte so, wie diese Seite es tut, und vergleicht dann das Gerät mit seinem Ausgangszustand.
  MikroTik behält nach einem Aufheben absichtlich zwei Verwerfregeln `DENIS managed`, sie gehören daher nicht zum
  Vergleich.
* Der Rahmen testet keine gleichzeitigen Aktionen (zwei Browser-Tabs in derselben Sekunde), keinen Neustart eines Geräts, kein 24-stündiges Halten
  und keine wiederholten Zyklen. Das sind Laborzeilen (T15 gleichzeitig, T18, T22, T23, T24).

### Konnektoren, die nicht in der Matrix sind

Diese haben eigene Tests mit simulierten Geräten, die durch denselben Code für Plan, Anwenden und Aufheben laufen, führen aber
die gemeinsame Szenarioliste noch nicht aus. Das ist eine Lücke, kein Bestehen.

- Meraki <!-- not-in-matrix:Meraki -->
- AWS <!-- not-in-matrix:Aws -->
- OPNsense <!-- not-in-matrix:Opnsense -->
- Hyper-V <!-- not-in-matrix:Hyperv -->
- SonicWall <!-- not-in-matrix:Sonicwall -->
- NSX <!-- not-in-matrix:Nsx -->
- WatchGuard <!-- not-in-matrix:Watchguard -->
- Check Point <!-- not-in-matrix:Checkpoint -->
- RADIUS Disconnect <!-- not-in-matrix:RadiusCoa -->
- Juniper SRX <!-- not-in-matrix:Juniper -->
- Azure <!-- not-in-matrix:Azure -->
- Proxmox <!-- not-in-matrix:Proxmox -->
- Cisco ASA <!-- not-in-matrix:Asa -->
- Cisco FTD über FDM <!-- not-in-matrix:FtdFdm -->
- Cisco FTD über FMC <!-- not-in-matrix:FtdFmc -->
- TP-Link Omada <!-- not-in-matrix:Omada -->
- Cisco Catalyst 9800 WLAN-Controller <!-- not-in-matrix:Ciscowlc -->

## Was auf welcher Stufe getestet ist, je Konnektor

Die letzte Spalte wiederholt, was das Validierungsprotokoll des Projekts und die Konnektorseite festhalten; diese Seite
fügt kein eigenes Hardwareergebnis hinzu. Alles, was dort nicht genannt ist, ist nicht auf echten Geräten validiert.

| Konnektor | Unit-getestet | Integration gegen Simulation (diese Matrix) | Live-API | Echte Hardware |
|---|---|---|---|---|
| Cisco Catalyst (SNMP) | ja (Port-Bewertung, Regeln für Trunks und Nachbarn) | ja, Quarantäne-VLAN | **In der Cisco-DevNet-Sandbox verifiziert, 29. Oktober 2026, DENIS 4.3.0:** Catalyst C9300-24UX (IOS XE 17.15.1, SNMPv2c) und Catalyst C9200CX-12P-2X2G (IOS XE 26.02.1, ein physischer Kompakt-Switch, SNMPv3). Auf jedem: Lesen der Ports, MAC- und VLAN-Tabellen, der Schreibtest, einen Port aus- und einschalten und einen Port in ein Quarantäne-VLAN und zurück verschieben, jeweils durch Zurücklesen des Switches bestätigt. Siehe unten. | Catalyst 2960-X (WS-C2960X-48TS-L, IOS 15.2(7)E4), SNMPv2c und v3: Port deaktivieren, Quarantäne-VLAN, Aufheben, Ablehnung von Uplinks. Die Fehler- und Sicherheitszeilen unten sind nicht festgehalten. |
| Generische SNMP-Steuerung (`dot1qPvid`) | ja | ja, ein simulierter Switch, der den ganzen Standardsatz beantwortet | keine festgehalten | **Keine.** Kein Switch-Modell ist validiert; ein D-Link DGS-1100-08V2 lieferte ein Teilergebnis (Port ausschalten funktioniert; keine Weiterleitungstabelle und keine VLAN-Objekte über SNMP). |
| Palo Alto | ja | ja, die Sperre über die **statische** Adressgruppe (und die anderen Wege mit statischer Gruppe in den eigenen Tests des Konnektors) | keine festgehalten | PA-220, PAN-OS 10.1.14-h9: Sperre über die dynamische Adressgruppe, Datenfluss sperren, Sitzungen beenden, Quarantäne über die dynamische Gruppe. **Die Sperre über die statische Gruppe ist nicht auf Hardware getestet.** Das native Zeitlimit wurde auf dem PA-220 (F6/F7) nur als Sicherheitsnetz getestet. |
| FortiGate | ja | ja, Sperre über die Adressgruppe | keine festgehalten | FortiGate 40F, FortiOS 7.2.3: Gerät blockieren, Datenfluss sperren, Sitzungen beenden, Quarantäne. Nicht getestet: IPv6, HA, VDOM-Modus, T02, T04, T11 bis T15, T21 bis T23. |
| MikroTik | ja | ja, Sperre über die Adressliste | keine festgehalten | E50UG, RouterOS 7.21.4: Gerät blockieren, Datenfluss sperren, Quarantäne nach Adresse, Sitzungen beenden (mit Voraussetzungen); Sperre nach MAC und Trennen eines WLAN-Clients über CAPsMAN (hAP ax lite, 6. und 9. November 2026, unten); eine Sperre eines Clients hinter einem MikroTik-Access-Point funktionierte innerhalb von etwa drei Sekunden (6. November 2026). Nicht getestet: einen Port deaktivieren. |
| UniFi | ja | ja, **Client-Sperre nach MAC** (`block_sta`) | keine festgehalten | Cloud Gateway Ultra (UniFi OS 5.1.33, Network 10.6.106): die beiden Aktionen mit Firewall-Richtlinie; und, mit einem nanoHD-Access-Point, 29. Oktober 2026, **nur für drahtlose Clients**: die Sperre nach MAC (kein erneutes Verbinden, Aufheben von Hand und automatischer Ablauf nach 5 Minuten) und das Trennen des WLAN. **Die Sperre nach MAC eines kabelgebundenen Clients ist nicht validiert** (auf dem Prüfstand kam der Datenverkehr vor Ablauf der Zeit zurück); die Port-Aktionen sind nicht getestet. |
| AWS | ja | nicht in der Matrix (eigene Tests mit nachgebildetem EC2, durch den Code für Plan, Anwenden, Aufheben und Ablauf gelaufen) | **In einem Labor-AWS-Konto (eu-central-1) verifiziert, 3. November 2026:** die Host-Sperre über die Isolations-Sicherheitsgruppe und die Quarantäne, über die private IP-Adresse gefunden, die vier Tags `denis-`, Aufheben beim Ablauf, die Ablehnung für eine Adresse, die keine Instanz hat, die Ablehnungen für geschützte Instanz-IDs und Netzwerke. Nicht getestet: IPv6, mehrere Schnittstellen an einer Instanz, Drosselung. | Kategorie: Cloud (Laborkonto). Es ist keine Hardware beteiligt. |
| Cisco FTD über FDM | ja | nicht in der Matrix (eigene Tests mit simuliertem Gerät) | **Gerät blockieren über die Netzwerkgruppe in der Sandbox verifiziert.** Virtuelle FTD 7.0.1-84 in der Cisco-DevNet-Sandbox, 29. Oktober 2026, DENIS 4.3.1: *Verbindung testen*, Plan, Anwenden (`enforced`, zurückgelesen, Deployment etwa 66 s), Aufheben (`restored`, etwa 63 s), Aufräumen; Anmeldung und Token, Listen, Anlegen von Objekt und Gruppe. Nicht ausgeführt: Quarantäne, Datenflussregeln, HA, andere FTD-Versionen. Siehe [ftd_fdm.md](../nac/ftd_fdm.md). | **Keine.** (Keine physische FTD; DENIS zeigt diese Methode als „In der Sandbox verifiziert“, ohne die Markierung Experimentell und ohne die Laborschalter, und die anderen FDM-Aktionen bleiben experimentell.) |
| Cisco FTD über FMC | ja | nicht in der Matrix (eigene Tests mit simuliertem Gerät) | **Gerät blockieren über das dynamische Objekt in der Sandbox verifiziert.** Virtuelles FMC 7.7.12 in der Cisco-DevNet-Sandbox, 29. Oktober 2026: *Verbindung testen*, Plan, Anwenden (`enforced`) und Aufheben (`restored`), bestätigt durch das Zurücklesen von DENIS und durch eine frische FMC-Anmeldung (die Zuordnung nach dem Anwenden vorhanden, nach dem Aufheben nicht mehr); das Testobjekt wurde gelöscht. Nicht ausgeführt: Sperre über eine Netzwerkgruppe, Quarantäne, Datenflussregeln, Deployment. Siehe [ftd_fmc.md](../nac/ftd_fmc.md). | **Keine.** (Kein physisches FMC; DENIS zeigt diese Methode als „In der Sandbox verifiziert“, und die anderen FMC-Aktionen bleiben experimentell.) |
| Cisco Catalyst 9800 WLAN-Controller | ja (die Anmeldung, das Lesen der Clients und Access Points über RESTCONF, die Ablehnungen, das Trennen und seine Notiz zur Client-Tabelle) | nicht in der Matrix (eigene Tests mit nachgebildetem Controller) | keine festgehalten | **Keine.** Es wurde kein echter Catalyst 9800 verwendet. Die YANG-Modelle, Blätter und der Disconnect-RPC sind in den öffentlichen YANG-Dateien von Cisco dokumentiert; die URL-Form und Antwort des RPC-Aufrufs, das für einen Nur-Lese-Benutzer nötige Privileg, `ip http authentication local`, der Selektor `fields` und die Bedeutung von `neigh-mac` sind beste Vermutungen (siehe [ciscowlc.md](../nac/ciscowlc.md)). Ein 9800-CL-Abbild prüft die Modelle und die Anmeldung; Clients und Nachbarn brauchen einen echten Access Point. |
| TP-Link Omada | ja (die Anmeldung, der Standort, das Sperren und Aufheben, die Ablehnungen, das Lesen der Clients) | nicht in der Matrix (eigene Tests mit nachgebildetem Controller) | **Auf einem echten Controller verifiziert, 5. November 2026:** Omada Controller 5.15.24.19 mit einem ER605 v2.30 und einem EAP110(EU) v4.0. Die Identitätsseite, die Anmeldung, der Standort, die Geräte, die Clients (die v1-Liste; dieser Controller beantwortet die v2-Liste mit 404) und das eigene Flag `blocked` eines Clients; der eigene Sperraufruf des Controllers trennte einen WLAN-Client in etwa zwei Sekunden, und der Client konnte unmittelbar nach dem Aufheben wieder beitreten. | **Nicht mehr experimentell (4.4.2, Entscheidung des Inhabers).** Noch nicht ausprobiert: eine Sperre durch DENIS auf einem kabelgebundenen Client und die gemessene Wirkung auf seinen Datenverkehr. |

### MikroTik-Access-Points: ein Konnektor oder viele

CAPsMAN ist der Weg, viele MikroTik-Access-Points mit einem Konnektor abzudecken (der Konnektor des Managers liest und handelt für die Clients der CAPs); ein eigenständiger Access Point braucht einen eigenen Konnektor, bis es den Massenablauf gibt. Das neue CAPsMAN wurde am 6. November 2026 auf einem echten E50UG (RouterOS 7.21.4, nur das Paket `routeros`: das Menü ist Teil davon) mit einem hAP ax lite als Access Point eingerichtet, und ein Telefon verband sich darüber; DENIS 4.4.3 liest einen solchen Manager als einen mit dem neuen Wi-Fi-Stack. Eine Sperre des Telefons nach MAC über diesen Konnektor meldete es aus dem WLAN ab, ein Beitritt während der Sperre wurde abgelehnt, das Telefon konnte nach Ende der Sperre (5 Minuten) wieder beitreten, und das Trennen für sich allein warf das Telefon in etwa 3 Sekunden hinaus (es trat sofort wieder bei, wie erwartet): am 9. November 2026 **verifiziert** (Sperre nach MAC, Aufheben und Trennen, mit einem Access Point unter einem CAPsMAN-Manager). Nicht ausprobiert: viele Access Points unter einem Manager. Das alte Paket `wireless` und das alte CAPsMAN werden nicht unterstützt. Ein Router ohne jedes Wi-Fi-Menü antwortet, dass er kein Wi-Fi-Paket hat: Reagieren zeigt die WLAN-Methoden dafür als nicht verfügbar an. Siehe [mikrotik.md](../nac/mikrotik.md).

## Cisco-Catalyst-Switches in der Cisco-DevNet-Sandbox (29. Oktober 2026)

Mit dem veröffentlichten DENIS 4.3.0 gegen einen in der Cisco-DevNet-Sandbox reservierten Switch ausgeführt, mit einem freien Testport, einem Quarantäne-VLAN und einem statischen MAC-Eintrag am Port, damit DENIS ein Gerät hatte, das es zuordnen konnte. Alles auf den Switches Angelegte wurde danach entfernt, und nichts wurde in die Startkonfiguration gespeichert. Das sind Sandbox-Ergebnisse: Es sind keine Ergebnisse aus dem Labor des Inhabers, und kein Client war an den Testport angeschlossen.

| Switch | Lesen | Schreibtest | Port deaktivieren, dann Aufheben | Quarantäne-VLAN, dann Aufheben |
|---|---|---|---|---|
| Catalyst C9300-24UX, IOS XE 17.15.1, SNMPv2c | Ports, MAC-Tabelle, Tabellen je VLAN, Trunk-Tabelle | bestanden (Schreiben desselben Werts des Port-Zustands und des Access-VLANs) | bestanden, durch Zurücklesen des Switches bestätigt | bestanden, durch Zurücklesen des Switches bestätigt |
| Catalyst C9200CX-12P-2X2G, IOS XE 26.02.1, SNMPv3 (authPriv, SHA-1 und AES-128, getrennte Lese- und Schreibbenutzer) | Ports, MAC-Tabelle, Tabellen je VLAN, Ort nach zwei geplanten Lesungen zugeordnet | über den Schreibbenutzer bestanden | bestanden, durch Zurücklesen des Switches bestätigt | bestanden, durch Zurücklesen des Switches bestätigt |
| Catalyst-9200L-Stack, zwei C9200L-24P-4G, IOS XE 26.02.1, SNMPv3 (authPriv, SHA-1 und AES-128, getrennte Lese- und Schreibbenutzer), 5. November 2026, DENIS 4.4.0 | die Ports beider Mitglieder über eine Adresse (Gi1/0/x und Gi2/0/x), die Stack-Ports, MAC-Tabelle, VLAN-Liste, PoE | über den Schreibbenutzer bestanden | auf einem Port des zweiten Mitglieds bestanden, durch Zurücklesen des Switches bestätigt | auf demselben Port bestanden, durch Zurücklesen des Switches bestätigt |

Was die Sandbox-Läufe außerdem gezeigt haben:

* **Ein Stack** antwortet für alle seine Mitglieder unter einer Adresse. DENIS lehnt die Stack-Ports (keine physischen Ports), den Management-Port und den Uplink ab, dessen Weg die eigene Verbindung von DENIS tragen kann; ein gewöhnlicher Access-Port des zweiten Mitglieds wird wie einer des ersten ausgeschaltet und in das Quarantäne-VLAN verschoben. Nicht ausprobiert: ein Client am Port, ein Mitglied entfernen oder neu laden, LLDP.

* Die Schutzprüfungen funktionierten wie entworfen: Der Schreibtest wird abgelehnt, solange die Durchsetzung aus ist, Port-Optionen bleiben verborgen, bis das Konto die Berechtigung hat, und ein Plan braucht den eingetippten Portnamen und das Passwort.
* Auf dem C9200CX bekam die SNMPv2c-Abfrage mit einer Community keine Antwort (der Switch läuft in einem sicheren Modus, und das Management liegt in einem getrennten VRF; die Ursache wurde nicht weiter eingegrenzt). SNMPv3 funktionierte über dieses VRF. Verwenden Sie für neueres IOS XE SNMPv3.
* Die Switch-Familie wird bei IOS XE als „IOS“ angezeigt: rein kosmetisch.
* **Nicht getestet:** ein echter Client am Port und die Wirkung auf seinen Datenverkehr, das Entfernen oder Neustarten eines Stack-Mitglieds, Ablehnungen für Link-Aggregation und Trunk auf echten Ports, LLDP, SHA-256 und AES-256 für SNMPv3.
* **Cisco IOL in der Cisco-DevNet-Sandbox Cisco Modeling Labs (virtuelle Switches): Nichts wird behauptet.** Der virtuelle IOL-L2-Switch liefert über SNMP keine Weiterleitungstabelle, daher las DENIS nur seine Ports und lehnte jede Port-Aktion ab, wie vorgesehen (es rät nicht). SNMPv3-Benutzer wurden von diesem Abbild nicht angenommen, daher war dort kein SNMPv3-Test möglich.

## Labor-Checkliste für den Inhaber

Für jeden Konnektor auf echten Geräten, mit den Hardware-Testnotizen des Projekts (ein Sonden-Client, ein Protokoll dessen, was das Gerät
geantwortet hat) und einer Möglichkeit, Fehler einzuschleusen (eine gekappte Leitung, eine verlorene Antwort). Führen
Sie zuerst den geführten Selbsttest aus (`denis nac selftest`, während DENIS auf derselben Datenbank läuft: Seit
4.11.0 schlägt seine Ablaufprüfung fehl, wenn der Server die Sperre nicht rechtzeitig beendet hat); die Zeilen unten
sind
die, die die Matrix nicht beantworten kann. Halten Sie jedes Ergebnis je Gerät, Aktion, Methode und Version im Validierungsprotokoll fest, nicht in dieser Matrix.

1. **T02 Fehler bei den Zugangsdaten.** Setzen Sie ein falsches Geheimnis, testen Sie, dann Blockieren. Erwartet: abgelehnt, nichts geschrieben, Geheimnis in keinem
   Protokoll. (Die Matrix zeigt das Verhalten von DENIS gegen ein simuliertes Gerät, das die Zugangsdaten ablehnt.)
2. **T11 und T12 verlorene Antwort, T13 abgebrochene Verbindung.** Verzögern Sie die Schreibantwort über das Zeitlimit von DENIS hinaus; verwerfen Sie getrennt
   davon während eines Schreibvorgangs den Datenverkehr zum Gerät. Erwartet: *nicht bestätigt* (nie „abgelehnt, nichts geändert“), die Sonde zeigt
   den wirklichen Zustand, das Zurücklesen schließt die Zeile, das Aufheben funktioniert.
3. **T14 Notschalter, T15 Stundenlimit.** Einschließlich des gleichzeitigen Falls (zwei Tabs, dieselbe Sekunde), den die Matrix
   nicht abdeckt.
4. **T25 Aufheben nach Neustart.** Sperren, DENIS stoppen, starten, aufheben. Erwartet: Das Gerät ist wieder dort, wo es begann.
5. **T26 Ablauf, während DENIS unten ist.** Sperren Sie für fünf Minuten, stoppen Sie DENIS vor dem Ende, starten Sie es danach. Erwartet: Die
   Aktion wird beim Start aufgehoben. Auf dem **Palo Alto** mit eingeschaltetem nativem Zeitlimit: Das Tag muss etwa
   15 Minuten nach dem Ende der Sperre verschwinden, auch wenn DENIS nie zurückkehrt; verlängern Sie dann eine Sperre bei eingeschaltetem Zeitlimit und prüfen Sie,
   dass das Tag bis zum neuen Ende lebt. (Das native Zeitlimit bleibt standardmäßig aus, bis dies ausgeführt wurde.)
6. **T19 gleichzeitige Bearbeitung.** Ändern Sie das Gerät von Hand, während DENIS handelt und nachdem es gehandelt hat; DENIS darf Ihre Änderung nicht rückgängig machen.
7. **Unterbrochenes Anwenden.** Kappen Sie die Leitung zum Gerät zwischen zwei Schreibvorgängen einer Aktion (FortiGate: nach dem Adressobjekt,
   vor dem Gruppenmitglied; Palo Alto: nach der Kandidatenänderung, vor dem Commit). Erwartet: Die Seite Zustand
   führt das ungenutzte Objekt als verwaist auf, das Entfernen funktioniert, und das Gerät hält keine Sperre.
8. **Nur SNMP.** Mit einer Paketaufzeichnung auf dem Switch, eine verlorene Antwort: Dasselbe SET desselben VLANs kommt bis zu dreimal
   an, und kein anderer Wert wird geschrieben. Dann eine falsche Schreib-Community: Auf dem Switch ändert sich nichts.
9. **T18 Neustart, T22 Wiederholung (20 Zyklen), T23 Dauerlauf (24 Stunden), T24 zwei Instanzen.** Neustart des Geräts und von DENIS während einer Aktion, zwanzig Zyklen aus Anwenden und Aufheben nacheinander, ein 24-stündiger Dauerlauf und zwei DENIS-Instanzen gegen ein Gerät; jeder muss damit enden, dass das Gerät in den erwarteten Zustand zurückgelesen wird.

Besteht eine Laborzeile, ändert sich die Matrix nicht: Das Hardwareergebnis geht in das Validierungsprotokoll für dieses Gerät, diese Aktion
und diese Version. Schlägt eine Laborzeile fehl, fügen Sie die Situation zuerst dem simulierten Gerät hinzu (damit sie gefunden bleibt) und reparieren Sie dann den
Konnektor.

<!-- source-sha256: 843942e2189cc8575a4cbe0494d1eb1797a07407e08e234eb72ff90ea7987c03 -->
