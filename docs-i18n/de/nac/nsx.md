# Durchsetzung: VMware NSX-T Data Center (NSX-T)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/nsx.md).*

Status: **Experimentell.** Alles Folgende wurde aus der veröffentlichten NSX-T-Policy-API-Referenz von VMware gebaut und gegen einen nachgebildeten NSX Manager in den eigenen Tests von DENIS geprüft. Es wurde nie gegen einen echten NSX Manager ausgeführt. Nichts hier ist als auf Hardware validiert geführt.

Laborbetrieb: Die Host-Sperre (Gruppe) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die in 4.1 neuen Aktionen (Quarantäne, Datenflusssperre) brauchen zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für die Adressen auf der Schutzliste dieses Konnektors, für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen) und für die Adresse des NSX Managers selbst, bevor irgendetwas gesendet wird. Das Aufheben wird aus diesen Gründen nie abgelehnt.

Ziel sind **NSX-T 3.x und 4.x** über die Policy API eines einzelnen NSX Managers ohne Federation (ein „Local Manager“), nicht ein Global Manager, der vor mehreren Standorten steht.

## Was DENIS auf NSX-T tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Gruppe) | Eine IPv4-Adresse, in den statischen `IPAddressExpression` der Gruppe aufgenommen, die Sie für Sperren angelegt haben. Der Schreibvorgang trägt die `_revision` der Gruppe und wartet dann, bis NSX die Änderung als realisiert meldet. | Es legt die Regel, die die Gruppe verwendet, die Richtlinie oder die Domäne nie an und ändert sie nie. Offene Verbindungen werden nicht getrennt: Die verteilte Firewall behält ihre State-Tabelle, die Sperre verhindert also neue Verbindungen. |
| **Quarantäne** (Quarantänegruppe) | Dasselbe, in eine zweite Gruppe, die Sie für die Quarantäne angelegt haben. **Nur Mitgliedschaft.** | Es legt nie eine Erlaubnisregel an und ändert Ihre Regeln nie. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Regeln der verteilten Firewall für diese Gruppe (DHCP, DNS, NTP, ein Remediation-Server). DENIS prüft sie nicht. |
| **Datenfluss sperren** (Sperrregel) | Eine Regel der verteilten Firewall je Richtung in der von Ihnen benannten Sicherheitsrichtlinie, `denis-<tag>-<id>` (und `-r`): Aktion `DROP`, in beide Richtungen, protokolliert, für genau eine Quelle, ein Ziel, ein Protokoll und einen Port, mit den niedrigsten freien Sequenznummern dieser Richtlinie. Dann liest DENIS die Regeln zurück und prüft, dass die Regel an ihrem Platz und vor jeder Regel steht, die nicht von DENIS ist. | Nur mit dem Schalter je Instanz *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. Nur sperren: Kein Codepfad baut eine Erlaubnisregel. Nie `ANY` als Quelle oder Ziel, nie eine Gruppe oder ein Netzwerk. Eine neue Regel trennt keine bereits offenen Verbindungen. |
| Sitzungen beenden | Nicht verfügbar. | Der NSX Manager hat keinen Aufruf, der die offenen Verbindungen einer Adresse beendet. Das geht nur auf der eigenen Befehlszeile des ESXi-Hosts, die DENIS nicht erreicht. |
| Port deaktivieren | Nicht verfügbar: NSX hat keinen Switch-Port, den DENIS ausschalten könnte. | |

Jede Regel, die DENIS anlegt, hat die ID und den Anzeigenamen `denis-<tag>-<id>`, zwei NSX-Tags (`denis-owner` mit dem Eigentümer-Tag dieser Installation und `denis-action` mit der Aktions-ID) und die Beschreibung `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`. Text, den Sie als Begründung eingetippt haben, wird nie an NSX gesendet. DENIS löscht nur Regeln, die seinen eigenen Tag `denis-owner` tragen. Eine Regel mit einem Namen im DENIS-Stil, die den Tag nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt. Ein Eintrag in einer Gruppe kann keinen Tag tragen, daher wird ein Gruppeneintrag nie als verwaist aufgeführt: Geht der Datensatz eines solchen verloren, entfernen Sie die Adresse von Hand aus der Gruppe.

## Einrichtung

1. **Block-Gruppe.** Legen Sie im NSX Manager eine **Gruppe** (*Inventory, Groups*) an, die DENIS gewidmet ist, mit einem statischen IP-Adress-Ausdruck (er darf leer beginnen; nimmt DENIS die letzte Adresse heraus, entfernt es den ganzen Ausdruck, weil NSX mindestens eine Adresse darin verlangt: beste Vermutung, nicht auf einem Manager geprüft), und eine **Sperrregel** der verteilten Firewall, die die Gruppe verwendet, nahe dem Anfang einer Sicherheitsrichtlinie. Halten Sie die Gruppe für DENIS frei. Eine Adresse, die Sie von Hand hinzufügen, bleibt darin: DENIS fügt nur seine eigene Adresse hinzu und entfernt nur diese und schreibt alles andere in der Gruppe so zurück, wie es gelesen wurde. Eine Gruppe, deren Adressliste mit **AND** an eine andere Bedingung geknüpft ist, wird für eine Sperre abgelehnt, weil eine Adresse darin nicht für sich allein gesperrt wäre.
2. **Quarantänegruppe (optional).** Legen Sie eine zweite Gruppe derselben Art und Ihre eigenen Regeln dafür an (DHCP, DNS, NTP und den Remediation-Server erlauben, den Rest sperren). Geben Sie DENIS ihre ID. Lassen Sie die Einstellung leer, um die Quarantäne auszuschalten.
3. **Sicherheitsrichtlinie für Sperrregeln (nur für Datenflusssperren).** Legen Sie eine Sicherheitsrichtlinie (*Security, Distributed Firewall*) an, die für die Regeln von DENIS gedacht ist, in derselben Domäne, und geben Sie DENIS ihre ID:
   * ihr **applied to** muss die ganze verteilte Firewall (`DFW`) sein. DENIS lehnt eine Richtlinie mit eingeschränktem Geltungsbereich ab, weil eine Regel darin nicht jeden Workload abdecken würde. Wird der Geltungsbereich eingeschränkt, nachdem eine Sperre gesetzt wurde, sagt die regelmäßige Prüfung, dass die Sperre geschwächt ist (4.10.1);
   * sie muss die **erste Richtlinie ihrer Kategorie** sein. DENIS lehnt eine Richtlinie ab, vor der eine andere Richtlinie derselben Kategorie steht. Die Kategorie **Emergency** wird vor allen anderen ausgewertet und ist der richtige Ort. Eine Richtlinie einer früheren Kategorie (Ethernet, Emergency, Infrastructure, Environment kommen vor Application) wird zuerst ausgewertet und kann weiterhin zuerst entscheiden: DENIS kann davor nur warnen;
   * DENIS setzt seine Regeln an die niedrigsten freien Sequenznummern unterhalb jeder Regel, die nicht von DENIS ist. Beginnen Ihre eigenen Regeln in dieser Richtlinie bei Nummer 0 oder lassen sie davor keine Nummer frei, lehnt DENIS ab. Am einfachsten ist eine Richtlinie, die nichts als die Regeln von DENIS enthält.
4. **NSX-Manager-Konto.** Legen Sie ein Konto für DENIS an und geben Sie ihm eine Rolle, die Gruppen und Sicherheitsrichtlinien der Domäne lesen und schreiben kann. **[verify]** Die eingebaute Rolle *Security Engineer* kann das; sie ist umfassender, als DENIS braucht, und NSX-T hat keine Möglichkeit, von Hand eine engere Rolle zu bauen. Für einen Konnektor, der nur über Gruppen blockiert und in Quarantäne setzt (keine Regeln), ist dieselbe Rolle für das Schreiben der Gruppe nötig. Lesen, Testen und Aufheben brauchen dasselbe Konto.
5. **Domänen-ID.** Der Standard für einen einzelnen Standort in NSX-T ist `default`. Jede Aktion hält die Domäne fest, in der sie gemacht wurde, und ihr Aufheben
   und Zurücklesen gehen dorthin. Solange der Konnektor aktive Aktionen hat, braucht eine Änderung der Domänen-ID dieselbe Bestätigung
   wie eine Änderung der Gruppen oder der Richtlinie.
6. Füllen Sie den Konnektor aus: *Basis-URL*, *Benutzername*, *Passwort* (Geheimnis), *Domänen-ID*, *ID der Block-Gruppe*, optional *Id der Quarantänegruppe* und *Sicherheitsrichtlinie für DENIS-Sperrregeln* sowie die IP-Adressen, die nie gesperrt werden sollen. Hat der NSX Manager ein selbstsigniertes Zertifikat, lassen Sie *TLS-Zertifikat prüfen* angekreuzt und fügen Sie es als PEM in *Fest hinterlegtes Zertifikat* ein.
7. **Datenflusssperren:** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Regeln auf diesem NSX Manager schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Regel an; eine vorher angelegte wird beim Aufheben ihrer Aktion trotzdem entfernt. Es braucht die ID der Sicherheitsrichtlinie oben. Ein Ändern braucht Ihr Passwort. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## Realisierung und was „fertig“ bedeutet

NSX speichert, was DENIS schreibt, als *Intent* und realisiert es dann auf den Hosts, einen Augenblick später. DENIS hält deshalb nach jedem Schreiben **auf die Realisierung warten** als eigenen Schritt fest und fragt den realisierten Zustand der Gruppe oder Richtlinie ab, im Abstand von einer Sekunde, höchstens 30 Mal:

* `success` ist fertig;
* `partial_success` lässt die Aktion *nicht bestätigt*: NSX meldet einige Hosts ohne die Änderung;
* `failed` ist eine abgelehnte Aktion: Die von DENIS gespeicherte Änderung wird zurückgenommen, die Aktion endet als *fehlgeschlagen*, und lässt sich auch dieses Aufräumen nicht realisieren, ist die Aktion *teilweise angewendet* und bleibt aktiv, bis sie aufgehoben wird;
* eine Abfrage, die ohne Antwort ausläuft, lässt die Aktion *nicht bestätigt*: Die Änderung ist in NSX gespeichert und kann durchaus in Kraft sein, aber DENIS sagt es nicht. Sie kann noch aufgehoben werden, und der Abgleich-Job schaut erneut.

Das Zurücklesen nach einem Schreiben liest die Gruppe oder die Regelliste erneut, ein paar Mal mit kurzer Pause (ein Manager, der aus einer Replik antwortet, kann einen Augenblick nachhinken), und zählt die Änderung nur dann als in Kraft, wenn es sie sieht und der eigene Realisierungsschritt der Aktion abgeschlossen ist.

## Gleichzeitige Bearbeitungen und Ratenbegrenzungen

* **Ein Schreibvorgang auf eine Gruppe trägt die gelesene `_revision`.** Hat jemand anderes die Gruppe dazwischen geändert, lehnt NSX den Schreibvorgang ab (`409` oder `412`), und DENIS liest die Gruppe erneut und wiederholt die Änderung, höchstens dreimal, statt die andere Bearbeitung zu überschreiben. Nach dem dritten Versuch lehnt es ab und sagt das; die Gruppe ist unverändert.
* **Ratenbegrenzungen.** Der NSX Manager antwortet mit `429` und einem `Retry-After`, wenn ein Client zu schnell fragt. DENIS wartet (jedes Mal höchstens 10 Sekunden) und wiederholt die Anfrage höchstens dreimal. Ein `429`, das nicht weggeht, ist eine Ablehnung, die nichts geändert hat.

## Minimale Berechtigungen

| Benötigt für | Was das NSX-Manager-Konto dürfen muss |
|---|---|
| Gerät blockieren, Quarantäne | Lesen und Schreiben der beiden Gruppen (`GET` und `PATCH /policy/api/v1/infra/domains/{domain}/groups/{group}`) und den realisierten Zustand lesen (`GET /policy/api/v1/infra/realized-state/status`) |
| Datenfluss sperren | Zusätzlich: die Sicherheitsrichtlinie lesen und die Richtlinien der Domäne auflisten; Regeln der einen Richtlinie auflisten, anlegen und löschen (`GET`, `PUT`, `DELETE .../security-policies/{policy}/rules/{rule}`) |

**[verify]** die Rollennamen und ob in Ihrer NSX-T-Version eine auf eine Domäne beschränkte Berechtigung möglich ist. DENIS legt nie eine Gruppe oder Richtlinie an und ändert nie die eigenen Einstellungen der Richtlinie.

## Was verifiziert ist

Nur gegen den nachgebildeten NSX Manager in `src/nac_nsx/tests.rs`: das Schreiben der Gruppe mit der Revision, ein verlorenes Wettrennen (wiederholt, dann abgelehnt), Warten bei `429` (begrenzt), ein nachhinkendes Zurücklesen (begrenzt), der Schritt zum realisierten Zustand mit seinem Fehlschlag, dem Auslaufen der Abfrage und der Kompensation, die Quarantänegruppe (nur `PATCH` der Gruppe, sonst wird nie etwas gesendet), Anlegen, Finden nach Name, Prüfen der Position und Löschen der Regel (beide Richtungen, TCP, UDP und ICMP für IPv4 und IPv6, Portbereiche, eine Auflistung in mehreren Seiten), eine abgelehnte Regel (nichts zurückgelassen), eine verlorene Antwort bei der Regel (die Aktion ist *nicht bestätigt* und kann noch aufgehoben werden), die zweite Regel eines Datenflusses abgelehnt (die erste wird zurückgenommen), ein Manager, der die Regel hinter Ihre umnummeriert, die Prüfungen der Richtlinie (fehlend, eingeschränkter Geltungsbereich, nicht die erste ihrer Kategorie, keine freie Sequenznummer), die Ablehnungen wegen fehlender Zustimmung und Laborschalter, verwaiste Objekte, die über den Tag gefunden und nur entfernt werden, wenn sie ihn tragen, Regeln einer anderen DENIS-Installation, die in Ruhe gelassen werden, und der Ablauf. **Auf keinem echten NSX Manager verifiziert.**

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `PUT /infra/domains/{d}/security-policies/{p}/rules/{id}` legt eine Regel mit dieser ID an, und `GET .../rules` listet die Regeln einer Richtlinie auf (mit einem `cursor` für die nächste Seite).
* `source_groups` und `destination_groups` nehmen eine einzelne IP-Adresse (IPv4 und IPv6) an, `service_entries` nehmen einen `L4PortSetServiceEntry` (`l4_protocol`, `destination_ports`) und einen `ICMPTypeServiceEntry` (`protocol` `ICMPv4` oder `ICMPv6`) an, und `services: ["ANY"]` bedeutet jeden Dienst.
* Eine niedrigere `sequence_number` wird innerhalb einer Richtlinie zuerst ausgewertet, und `category` und `sequence_number` der Richtlinie ordnen die Richtlinien so, wie DENIS sie liest.
* `PATCH` einer Gruppe mit der zuvor gelesenen `_revision` antwortet mit `409` oder `412`, wenn sich die Gruppe inzwischen geändert hat.
* Die Abfrage des realisierten Zustands antwortet für einen Sicherheitsrichtlinienpfad und für einen Gruppenpfad, mit `state` `success`, `partial_success`, `failed` oder einem anderen Wert, solange sie läuft.
* Eine neue Regel beendet keine bereits offenen Verbindungen (die verteilte Firewall behält ihre State-Tabelle).
* `PATCH` des `expression` einer Gruppe ersetzt die Liste (JSON Merge Patch) und lässt die anderen Felder in Ruhe.

## Grenzen

* Die Block-Gruppe und die Quarantänegruppe enthalten nur **IPv4**-Adressen (eine Gruppenaktion lehnt eine IPv6-Adresse ab). Ein Datenfluss kann IPv4 oder IPv6 sein.
* Die verteilte Firewall filtert auch den Datenverkehr zwischen zwei Maschinen eines Subnetzes (sie wird auf der virtuellen Netzwerkkarte des Hosts durchgesetzt), daher kann eine Datenflussregel hier Ost-West-Verkehr stoppen, den eine Gateway-Firewall nie sieht.
* Eine Datenflussregel ist die erste innerhalb ihrer Richtlinie, nicht die erste aller Richtlinien. Siehe die Einrichtung oben.
* Eine Sperrregel für einen Datenfluss in beide Richtungen sind zwei Regeln (`denis-<tag>-<id>` und `denis-<tag>-<id>-r`).
* NAT: Die verteilte Firewall sieht die Adressen der eigenen Schnittstelle der virtuellen Maschine, vor jedem NAT eines Edge-Gateways.
* IPv4-Hosts werden nach ihrer Adresse gesperrt und in Quarantäne gesetzt, nicht nach der virtuellen Maschine: Eine Maschine, deren Adresse sich ändert, entkommt bis zur nächsten Aktion.

## Zugangsdaten

Der Benutzername ist einfache Konfiguration. Das Passwort wird nur im verschlüsselten Secret-Speicher (`nac.nsx.password`) gespeichert und bei jeder Anfrage als HTTP-Basic-Authentifizierung gesendet. Es wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: dieselbe Block-Gruppe, dasselbe Lesen und `PATCH` ihres `expression`, dieselbe Realisierungsabfrage, die nur eine Notiz ist, dieselben Journalzeilen. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben.

## Wo ist es angeschlossen (4.4)

Ist **Virtuelle Maschinen dieses Hosts lesen (nur lesend)** angekreuzt (bei einem neuen Konnektor angekreuzt; ein vor 4.4 angelegter Konnektor bleibt aus, bis Sie es ankreuzen), liest DENIS die virtuellen Maschinen, ihre virtuellen Schnittstellen, die logischen Ports und die Segmente vom NSX Manager und zeichnet jede virtuelle Maschine unter den Host (Transportknoten), auf dem sie läuft, mit ihrem Segment als Port. Es werden nur `GET`-Anfragen gesendet, mit derselben Adresse, demselben Benutzer, Passwort und derselben Zertifikatseinstellung wie im Rest dieses Konnektors. Ein Nur-Lese-Konto (Auditor) genügt. Belegkennzeichnungen:

* **dokumentiert** (geprüft am 2026-11-02, NSX-API-Leitfaden von Broadcom): Eine Listenantwort wird in Seiten geliefert, mit einem `cursor`, der für die nächste Seite zurückgegeben wird, und `result_count`. HTTP Basic verwendet dieser Konnektor bereits.
* **beste Vermutung** (die Endpunktpfade werden von Werkzeugen Dritter genannt, zum Beispiel der NSX-T-Matrix von IP Fabric; die Feldlisten konnten nicht abgerufen werden, sie stehen in der OpenAPI-Datei eines laufenden Managers unter `/api/v1/spec/openapi/nsx_api.json`): `GET /api/v1/fabric/virtual-machines` (`external_id`, `display_name`, `host_id`, `power_state` = `VM_RUNNING`), `GET /api/v1/fabric/vifs` (`owner_vm_id`, `mac_address`, `lport_attachment_id`), `GET /api/v1/logical-ports` (`attachment.id`, `logical_switch_id`, `address_bindings[]` mit `ip_address` und `vlan`), `GET /policy/api/v1/infra/segments` (`unique_id`, `display_name`, `vlan_ids`) und die Verknüpfungen zwischen ihnen (VM `external_id` = Schnittstelle `owner_vm_id`; Schnittstelle `lport_attachment_id` = Port `attachment.id`; Port `logical_switch_id` = Segment `unique_id`).
* **verifiziert**: noch nichts. Kein NSX Manager hat diese Aufrufe für DENIS beantwortet.

Grenzen und was ausgelassen wird:

* Höchstens 5.000 Zeilen jeder Liste der Maschinen, Schnittstellen und Ports (und 4.000 Segmente), in Seiten zu 1000 gelesen, eine Anfrage zur Zeit, innerhalb einer Zeitgrenze; alle 5 Minuten gelesen. Eine längere Liste bricht an der Grenze ab (seit 4.6.2: vorher wurden bis zu 20 Seiten gelesen und alle Zeilen außer 5.000 ohne ein Wort verworfen); eine längere Liste, eine fehlende Seite oder die Zeitgrenze macht die Lesung teilweise, sodass eine abgeschnittene Maschine nie als verschwunden markiert wird. Jede Liste wird auf das reduziert, was DENIS behält, bevor die nächste gelesen wird.
* Die Listen der virtuellen Maschinen und Schnittstellen werden benötigt; fehlt die Liste der Ports oder Segmente, ist die Lesung teilweise und zeigt keine Adresse und kein Segment.
* Der Host wird nach seiner NSX-`host_id` angezeigt (sein Anzeigename wird nicht gelesen). Nur die erste IPv4-Adressbindung eines Ports wird angezeigt; ein VLAN wird aus dieser Bindung angezeigt, sonst aus einem Segment mit genau einer VLAN-ID.
* Nur das Inventar des Local Managers; Federation, Container (Kubernetes), physische Server und Edge-Knoten werden nicht gelesen.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Id der Quarantänegruppe (optional)**: Die Gruppe, die Sie für die Quarantäne angelegt haben. DENIS verschiebt eine Adresse hinein und wieder heraus, und sonst nichts (eine von Hand hinzugefügte Adresse bleibt): Was die Gruppe erreichen darf, entscheiden Ihre eigenen Regeln der verteilten Firewall. DENIS legt nie eine Erlaubnisregel an. Lassen Sie das Feld leer, um die Quarantäne auszuschalten.
- **Sicherheitsrichtlinie für DENIS-Sperrregeln (optional)**: Die Sicherheitsrichtlinie, die Sie für die Sperrregeln von DENIS angelegt haben, in derselben Domäne, auf die ganze verteilte Firewall angewendet und die erste in ihrer Kategorie. DENIS fügt nur seine eigenen Regeln darin hinzu und löscht nur diese und ändert die Richtlinie nie. Nur nötig für „DENIS erlauben, Sperrregeln zu erstellen“.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Drop-Regel in der oben genannten Sicherheitsrichtlinie anlegen, mit den niedrigsten Sequenznummern dieser Richtlinie, mit dem Namen denis-... und dem Tag denis-owner, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## 4.5.0: Prüfungen und Aufhebungen

* **Eine von Hand gelöschte Gruppe** lässt das Aufheben einer Host-Sperre oder Quarantäne schließen: Nichts von DENIS bleibt darin
  (früher wurde es dauerhaft abgelehnt). Seit 4.6.1 gilt dies in der Domäne, in der die Aktion gemacht wurde (der Plan hält sie fest); das
  Aufheben und das Zurücklesen gehen in diese Domäne, auch wenn die Domäne des Konnektors seitdem geändert wurde. Eine Aktion des älteren
  Sperrweges hält keine Domäne fest: Eine dort nicht gefundene Gruppe ist „nicht feststellbar“, und die Aktion bleibt offen, damit Sie sie prüfen und von Hand
  lösen.
* **4.6.1: Eine Gruppenlesung, die DENIS nicht lesen kann, wird nie überschrieben.** Eine Antwort, die keine Gruppe mit ihrer Revision ist, ist ein
  Fehler, keine leere Gruppe; jede Gruppenbearbeitung trägt die Revision, aus der sie gebaut wurde (NSX lehnt sie ab, wenn sich die Gruppe
  inzwischen geändert hat: beste Vermutung aus der Dokumentation, nicht auf einem echten NSX Manager verifiziert), und DENIS bearbeitet eine Gruppe einmal zur Zeit.
* **`partial_success` ist nicht „realisiert“.** Der NSX Manager meldet einige Hosts ohne die Änderung; der Schritt ist *unbekannt* mit
  „realized on some hosts only“, und die Aktion bleibt *nicht bestätigt*, bis NSX vollen Erfolg meldet.

### 4.10.1

* **Eine Datenflusssperre, deren Regeln im NSX Manager verschoben, deaktiviert oder bearbeitet wurden oder die eine
  ihrer beiden Regeln verloren hat, ist eine Abweichung:** Die Aktion bleibt mit einer Meldung offen. Nur wenn keine
  der Regeln mehr in der Richtlinie steht oder die Richtlinie selbst aus der Domäne der Aktion verschwunden ist, wird
  sie als verschwunden geschlossen.
* **Die Richtlinie für die Regeln von DENIS braucht eine niedrigere Sequenznummer als jede andere Richtlinie ihrer
  Kategorie.** Auch eine gleiche Nummer wird abgelehnt, weil NSX nicht sagt, welche der beiden es zuerst anwendet
  (beste Vermutung, nicht auf einem echten NSX Manager verifiziert). Wird später eine andere Richtlinie davor gesetzt,
  zeigt die regelmäßige Prüfung eine Abweichung.

<!-- source-sha256: 4baf93bde3fe9072caa86eaef7f2b5ef3f59da3a0a63eb5667cde8f6ba50c649 -->
