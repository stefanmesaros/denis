# Durchsetzung: Cisco Meraki

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/meraki.md).*

Status: **Experimentell.** Alles Folgende wurde aus der veröffentlichten Dashboard-API-Dokumentation von Meraki gebaut und gegen ein nachgebildetes Dashboard in den eigenen Tests von DENIS geprüft. Nichts hier ist als validiert geführt, weder auf Hardware noch in einer Sandbox.

Nur-Lese-Prüfungen gegen ein echtes Dashboard (Cisco-DevNet-Meraki-Sandbox, 2. Dezember 2026, DENIS 4.6.2): *Verbindung testen*, die Prüfung von Netzwerk und Organisation, die Liste der Gruppenrichtlinien und die Listen der Geräte und Clients wurden verifiziert. Die Ablehnungen für einen unbekannten Client, eine falsche Netzwerk-ID, eine falsche Organisations-ID, eine fehlende Gruppenrichtlinie, eine IP-Adresse statt einer MAC und einen Trunk-Port wurden ebenfalls verifiziert. **Keine Sperr-, Quarantäne- oder Port-Aktion wurde ausgeführt.** Die Sandbox hatte keinen Client, und jeder Switch-Port war ein Trunk, den das Sandbox-Konto nicht ändern konnte. Gerät blockieren, Quarantäne und Port deaktivieren bleiben experimentell. Siehe unten *Was verifiziert ist*.

Laborbetrieb: Die Client-Sperre (die Aktion von vor 4.1) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die in 4.1 neuen Aktionen (Quarantäne per Gruppenrichtlinie, Ausschalten eines Switch-Ports) brauchen zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Das Aufheben einer Aktion funktioniert immer.

Neben den eigenen Ablehnungen dieses Konnektors durchläuft jede Aktion über ihn die gemeinsamen Schutzprüfungen von DENIS, bevor irgendetwas gesendet wird: Loopback-, unspezifizierte, Broadcast- und Multicast-Adressen, DENIS selbst, das Gateway sowie eine Adresse oder MAC in einer offenen `arp_conflict`-Warnung werden abgelehnt, und eine Liste, die DENIS nicht lesen kann, führt zur Ablehnung der Aktion.

## Die drei Meraki-Möglichkeiten

Meraki gibt DENIS drei verschiedene Wege zu handeln, und sie sind nicht gleichwertig. DENIS nutzt die ersten beiden und nutzt den dritten bewusst nicht.

| Möglichkeit | Verwendet für | Was DENIS schreibt | Was es nicht tut |
|---|---|---|---|
| **1. Client-Richtlinie** `Blocked` | **Gerät blockieren** | `PUT /networks/{id}/clients/{mac}/policy` mit `devicePolicy = "Blocked"`. Die Richtlinie, die der Client hatte (einschließlich einer Gruppenrichtlinien-ID), wird festgehalten und zurückgesetzt, wenn die Aktion endet. | Es sperrt nach MAC-Adresse, nicht nach IP-Adresse. Es trennt nicht in jeder Produktlinie eine bereits offene Verbindung (siehe unten). |
| **2. Gruppenrichtlinie** | **Quarantäne** | Derselbe Endpunkt mit `devicePolicy = "Group policy"` und der `groupPolicyId` der Gruppenrichtlinie, die **Sie** für die Quarantäne angelegt haben. Die vorherige Richtlinie wird zurückgesetzt, wenn die Aktion endet. | Es legt nie eine Gruppenrichtlinie an und ändert keine. Was die Gruppenrichtlinie erlaubt, ist Ihre eigene Definition, und DENIS prüft sie nicht. Ein gesperrter Client wird abgelehnt (ihn in die Quarantäne zu verschieben würde die Sperre lockern). |
| **3. MX-Layer-3-Firewallregeln** | nichts | nichts | **Weder für eine Datenflusssperre noch für eine Host-Sperre gebaut.** `PUT .../appliance/firewall/l3FirewallRules` ersetzt die gesamte Regelliste in einem Aufruf ohne Revisionsnummer. Zwei Schreiber verlieren gegenseitig ihre Regeln, und eine Liste, die falsch herauskommt, kann das Netzwerk aussperren. DENIS müsste die ganze Liste lesen, eine markierte Regel hinzufügen und die ganze Liste zurückschreiben, und nichts in der API lässt es ablehnen, wenn sich die Liste dazwischen geändert hat. Eine Host-Sperre über eine `/32`-Sperrregel wurde erwogen und aus demselben Grund weggelassen. |

Zwei weitere Dinge, beide auf **MS-Switches**:

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Port deaktivieren** | `PUT /devices/{serial}/switch/ports/{portId}` mit `enabled = false` auf einem Port eines MS-Switches im konfigurierten Netzwerk, dann liest es den Port zurück. Aufgehoben mit `enabled = true`, nur wenn der Port noch ausgeschaltet ist und der Switch noch in dem Netzwerk ist, in dem er abgeschaltet wurde (4.10.1; sonst prüft ein Mensch den Port und markiert die Aktion als *von Hand erledigt*). | Nie ein Uplink (der Port, über den das Dashboard den Switch erreicht), ein Trunk, ein Mitglied einer Link-Aggregation, ein Port mit einem LLDP- oder CDP-Nachbarn oder ein Port, für den DENIS nicht zeigen kann, dass er ein einfacher Access-Port ist. Es wird auch abgelehnt, wenn der Port bereits aus ist. |
| Quarantäne per VLAN (`access_vlan`) | In dieser Version nicht gebaut. | |
| Sitzungen beenden | Nicht verfügbar: Meraki dokumentiert keinen Weg, eine Sitzung auf einem MX oder MS zu beenden. | |

Eine Datenflusssperre (eine Sperrregel für zwei Hosts) ist auf Meraki **nicht unterstützt**, aus dem in Möglichkeit 3 genannten Grund. Sie wird ausgegraut mit diesem Grund angezeigt.

## Einrichtung

1. **API-Schlüssel.** Legen Sie im Dashboard einen API-Schlüssel für ein **eigenes Administratorkonto** an (Organization → Settings → Dashboard API access, dann das eigene Profil des Benutzers → API access). Die Rolle ist *Network admin* (Lesen und Schreiben) auf dem einen Netzwerk, das DENIS verwaltet. *Read-only* genügt zum Testen und Lesen, kann aber nicht sperren. Verwenden Sie keinen Organisationsadministrator. Halten Sie den Schlüssel aus allem außer DENIS heraus: Der Schlüssel wird bei jedem Aufruf als Header `X-Cisco-Meraki-API-Key` gesendet und nur im verschlüsselten Secret-Speicher (`nac.meraki.api_key`) gespeichert.
2. **Organisation und Netzwerk.** Notieren Sie die **Organisations-ID** und die **Netzwerk-ID** (beide stehen in den URLs des Dashboards; eine Netzwerk-ID sieht aus wie `L_646829496481099333`). DENIS prüft, dass das Netzwerk zur Organisation gehört (`GET /networks/{id}` liefert `organizationId`), und lehnt die neuen Aktionen ab, wenn nicht, und eine Port-Aktion braucht ein Netzwerk mit Switches.
3. **Quarantäne-Gruppenrichtlinie (optional).** Legen Sie im Dashboard eine Gruppenrichtlinie an (Network-wide → Group policies) und legen Sie fest, was ein Client in Quarantäne darf: DHCP, DNS, einen Remediation-Server, sonst nichts. DENIS legt sie nie an und ändert sie nie. Tragen Sie ihren **Namen oder ihre ID** unter *Quarantäne-Gruppenrichtlinie* ein. Lassen Sie das Feld leer, um die Quarantäne für dieses Netzwerk auszuschalten.
4. *Netzwerk → Ausstattung* → **Cisco Meraki** → **Hinzufügen…**: die Dashboard-API-Adresse (`https://api.meraki.com`; ein regionaler Shard wie `api.meraki.cn` oder `api.gov-meraki.com` nur, wenn Ihre Organisation dort liegt), Organisations-ID, Netzwerk-ID, der API-Schlüssel, die MACs, die nie gesperrt werden sollen (DENIS selbst, das Gateway, Ihre Access Points und Switches), und die Quarantäne-Gruppenrichtlinie.
5. **Für eine Port-Aktion:** Das Ziel sind die **Seriennummer** des Switches und die **Port-ID**, wie das Dashboard sie anzeigt (zum Beispiel `7`). Nur ein MS-Switch des konfigurierten Netzwerks wird angenommen.

## Ratenbegrenzungen

Die Dashboard-API erlaubt etwa zehn Anfragen pro Sekunde je Organisation und antwortet mit `429` und einem `Retry-After` (Sekunden), wenn das überschritten wird. Ein `429` bedeutet, dass die Anfrage **nicht verarbeitet** wurde, daher wartet DENIS die angegebene Zeit (höchstens 10 Sekunden, höchstens dreimal) und sendet sie erneut. Läuft das Warten aus, wird die Aktion ohne Änderung abgelehnt, nie als „unbekannt“ festgehalten. Die alten Wege nutzen dasselbe Warten. Eine Port-Aktion macht vor dem Schreiben vier bis sechs Leseaufrufe; eine Client-Aktion zwei.

## Entsperren und Aufheben

* **Client-Sperre:** Die vorherige Richtlinie wird **vor** der Sperre gelesen und in die Journalzeile geschrieben, **bevor** das Dashboard angefasst wird, sodass eine verlorene Antwort keinen gesperrten Client mit vergessener alter Richtlinie zurücklassen kann. Das Aufheben setzt diese Richtlinie exakt zurück (einschließlich einer Gruppenrichtlinien-ID). Ist der Client nicht mehr gesperrt (jemand hat es geändert), lässt DENIS ihn in Ruhe und sagt das in den Schritten. DENIS weigert sich, eine Sperre zu entfernen, zu der es keinen Datensatz hat.
* **Quarantäne:** dasselbe, nur solange der Client noch in der Gruppenrichtlinie von DENIS ist.
* **Port:** nur solange der Port noch ausgeschaltet ist.
* Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)).

### Änderungen seit 4.5

* Ein Client in der Quarantäne-Gruppenrichtlinie wird nicht zusätzlich gesperrt: Heben Sie zuerst die Quarantäne auf. Sonst würde das Aufheben
  des einen dem Client den Zustand des anderen zurückgeben.
* Ein Aufheben, dessen vorherige Gruppenrichtlinie im Dashboard gelöscht wurde, gibt dem Client die Richtlinie Normal, und ein Schritt sagt das.
* Ein Client, den das Dashboard nicht mehr kennt (404), ist keine Lesung einer Sperre: Die stündliche Prüfung behält die Aktion als wirksam.
* Ein Aufheben wird nicht durch eine MAC gestoppt, die nach der Sperre auf die Schutzliste gesetzt wurde.
* Eine Sperre einer privaten (zufälligen) MAC-Adresse sagt im Plan, dass das Gerät mit einer anderen zurückkommen kann.

## Verwaiste Objekte und warum eine Client-Richtlinie nicht aufgelistet werden kann

Eine Client-Richtlinie hat keinen Namen und kann keine Markierung tragen, daher kann DENIS allein aus dem Dashboard keinen Client finden, den es gesperrt zurückgelassen hat. Der Datensatz ist das Journal: Das Ziel und die Undo-Daten der Zeile enthalten die MAC, die vorherige Richtlinie und die vorherige Gruppenrichtlinie, und ein von DENIS gesperrter Client bleibt unter *Aktive Reaktionen* sichtbar, bis er aufgehoben wird oder abläuft. Das einzige Meraki-Objekt mit einem Namen ist eine Gruppenrichtlinie, und DENIS legt keine an. Die Prüfung auf verwaiste Objekte listet daher Gruppenrichtlinien mit dem Namen `denis-<tag>-...` auf (ein Name, der behauptet, von dieser Installation angelegt zu sein) und löscht nie eine: Entfernen Sie sie im Dashboard, wenn sie nicht verwendet wird.

## Was verifiziert ist

Nur gegen das nachgebildete Dashboard in `src/nac_meraki/orch_tests.rs` (und die früheren Tests in `src/nac_meraki.rs`): Die alten Wege machen dieselben Aufrufe und dieselbe Journalzeile wie der Code von vor 4.1; Sperren und Aufheben mit der vorherigen Richtlinie (normal, auf der Positivliste, Gruppenrichtlinie); Ablehnung eines unbekannten, bereits gesperrten oder geschützten Clients und einer IP-Adresse; Quarantäne nach Name und ID der Gruppenrichtlinie, Wiederherstellen einer vorherigen Gruppenrichtlinie, Ablehnung eines gesperrten Clients, eines bereits dort befindlichen Clients und einer fehlenden Gruppenrichtlinie; ein Aufheben, das einen Client in Ruhe lässt, den jemand anderes geändert hat; verlorene Antworten, abgelehnte Schreibvorgänge und Serverfehler; ein Netzwerk in der falschen Organisation; das Deaktivieren eines Ports (zurückgelesen, aufgehoben, in Ruhe gelassen, wenn jemand ihn eingeschaltet hat), jede harte Ablehnung (Uplink, Trunk, LLDP, CDP, Link-Aggregation, bereits aus, kein Switch, ein Switch eines anderen Netzwerks, unbekannter Port, ungültige Port-ID, unlesbare Status); ein Port, der sich zwischen Plan und Anwenden ändert; Warten bei `429` und ein endloses `429`; Labor-Ablehnungen, die null Anfragen senden. **Kein Schreibvorgang wurde auf einer echten Meraki-Organisation verifiziert.**

**Nur lesend gegen ein echtes Dashboard verifiziert** (Cisco-DevNet-Meraki-Sandbox, 2. Dezember 2026, DENIS 4.6.2; ein MX100, ein
MS350-48LP, ein MR52 und ein MV12W, keine Clients):

* Der API-Schlüssel in `X-Cisco-Meraki-API-Key` wird angenommen, und *Verbindung testen* antwortet.
* `GET /networks/{id}/clients/{mac}/policy` antwortet mit `404` für einen Client, den das Netzwerk nicht kennt. DENIS sagt, dass es keinen
  Datensatz des Clients hat.
* `GET /networks/{id}` liefert `organizationId` als Zeichenkette. Ein Netzwerk einer anderen Organisation wird abgelehnt, und eine
  unbekannte Netzwerk-ID antwortet mit `404` und wird abgelehnt.
* `GET /networks/{id}/groupPolicies` lässt sich lesen. Ein nicht existierender Name einer Gruppenrichtlinie wird abgelehnt.
* Das Lesen der Clients: `GET /organizations/{id}/devices?networkIds[]=...` (die Array-Form funktioniert) listete die vier Geräte auf,
  und `GET /networks/{id}/clients` gab eine leere Liste.
* Port deaktivieren wird für die Trunk-Ports des Switches abgelehnt.

Dort nicht ausgeführt: jeder Schreibvorgang (Sperre, Quarantäne, Port, Aufheben, Verlängern, Ablauf), die Wartezeiten bei `429` und die Verzögerung, bevor eine
Änderung wirkt. Diese bleiben wie oben beschrieben, nur gegen das nachgebildete Dashboard geprüft.

Dieser Lauf zeigte außerdem, dass das Dashboard sowohl für einen unbekannten Client als auch für ein unbekanntes Netzwerk mit `404` antwortet. *Verbindung
testen* bestand daher mit einer falschen Netzwerk-ID. Die nächste Version liest auch das Netzwerk, wenn das Lesen des Clients
mit `404` antwortet, sodass eine falsche Netzwerk-ID oder Organisations-ID den Test fehlschlagen lässt.

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `GET /networks/{id}` liefert `productTypes`; `GET /networks/{id}/groupPolicies` listet `groupPolicyId` und `name` auf (dass `organizationId` geliefert wird und dass die Liste lesbar ist, ist oben verifiziert).
* `GET /devices/{serial}` liefert `networkId` und `model` (`MS...` für einen Switch).
* `GET` und `PUT /devices/{serial}/switch/ports/{portId}` lesen und ändern `enabled` und `type` (`access` oder `trunk`), und ein `PUT` liefert den Port, wie er jetzt ist. DENIS behandelt ein `PUT`, das ohne den Port antwortet, als unbekannt, nicht als erledigt.
* `GET /devices/{serial}/clients?timespan=86400` listet die Clients auf, die ein Switch am letzten Tag gesehen hat, jeden mit seiner `mac` und seinem `switchport`. DENIS liest das vor einer Port-Aktion, um zu wissen, welche Geräte hinter dem Port sind ([„Hands off“-Geräte](../enforcement.md#hands-off-geräte)). Hat das Dashboard keine solche Liste für den Switch oder nennt es keinen Client am Port, hat der Plan eine anzukreuzende Warnung.
* `GET /devices/{serial}/switch/ports/statuses` meldet `isUplink`, `lldp` und `cdp` je Port. Ein Port ohne `isUplink` ist unbekannt und wird abgelehnt.
* `GET /networks/{id}/switch/linkAggregations` listet für jede Aggregation `serial` und `portId` der Mitglieder auf.
* Ob eine Client-Richtlinie `Blocked` eine bereits offene Verbindung beendet, hängt von der Produktlinie ab: Ein Access Point entfernt einen gesperrten Client aus der SSID, ein Switch oder eine Appliance wendet eine Datenverkehrsrichtlinie an, die neuen Datenverkehr stoppt, von der aber nicht dokumentiert ist, dass sie eine offene Sitzung abbaut.
* Die Ratenbegrenzung von etwa zehn Anfragen pro Sekunde und der Header `Retry-After` in Sekunden.

## Grenzen

* Ein Netzwerk je Konnektor-Instanz.
* Ein Client wird nach seiner **MAC-Adresse** benannt. Ein Ziel mit nur einer IP-Adresse wird abgelehnt. Datenverkehr innerhalb des eigenen Subnetzes des Clients läuft nicht durch einen MX und ist von einer dort durchgesetzten Richtlinie nicht betroffen.
* MR-Access-Points werden über die Client-Richtlinie gesperrt; ihre Ports sind keine Ports.
* Switch-Ports nur auf MS-Switches des konfigurierten Netzwerks. Eine Port-ID eines gestapelten oder modularen Switches wird angenommen, wie das Dashboard sie anzeigt.

## Zugangsdaten

Ein einzelner Dashboard-API-Schlüssel (`nac.meraki.api_key`), bei jedem Aufruf als Header `X-Cisco-Meraki-API-Key` gesendet: Es gibt keine Sitzung, und nichts wird zwischen Aufrufen behalten. Er wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben.

## Sichtbarkeit der Clients (nur lesend, 4.3, experimentell)

Ist **Die Clients lesen, die dieses Netzwerk sieht** angekreuzt (bei einem neuen Meraki-Konnektor standardmäßig an), listet DENIS die Clients
des einen Netzwerks des Konnektors auf und zeigt sie unter *Netzwerk → Karte* (einen WLAN-Client unter seinem Access Point mit seiner SSID
und seinem VLAN, einen kabelgebundenen Client an seinem MS-Switch und Port, wenn kein von DENIS gelesener Switch ihn zuordnet), im Gerätebereich der Karte und als
*N Clients gesehen · Experimentell* in der Zeile der Ausstattung. **Es schreibt nie**: Jede Anfrage ist ein `GET`, nichts wird im Dashboard gesperrt
oder geändert, und nichts, was es liest, entscheidet über eine Reaktion oder lockert sie.

* **Was gelesen wird**, alle 5 Minuten (das Dashboard aktualisiert seine Client-Liste höchstens alle fünf Minuten), nur vom Leader-Knoten: `GET /api/v1/organizations/{organizationId}/devices?networkIds[]={networkId}` (Namen und Produkttypen der
  Access Points, Switches und Appliances) und `GET /api/v1/networks/{networkId}/clients?perPage=1000&timespan=86400`
  (MAC, IP, Beschreibung, erstmals und zuletzt gesehen, VLAN, SSID, Switch-Port, das Gerät, an dem er gesehen wurde, kabelgebunden oder drahtlos,
  online oder offline). Beide Listen werden über den Header `Link` (`rel=next`) geblättert; einem Link zu einem anderen Host wird nie gefolgt.
  `GET /devices/{serial}/clients` wird nicht benötigt und nicht verwendet; `GET /networks/{id}/devices` ist von Cisco abgekündigt und wird nicht
  verwendet.
* **Wo ein Access Point angeschlossen ist (4.4):** Für jeden Access Point (höchstens 30 je Lesung, eine Anfrage zur Zeit)
  liefert `GET /api/v1/devices/{serial}/lldpCdp` den LLDP- oder CDP-Nachbarn an seinem kabelgebundenen Port. Ist dieser Nachbar genau
  ein anderes Gerät des Netzwerks (zuerst nach Verwaltungsadresse, dann nach Name), wird der Access Point auf der Karte unter es gezeichnet,
  mit dem Port des Nachbarn. Ein unbekannter Nachbar oder ein mehrdeutiger Name zeichnet nichts.
  Für jeden Switch (höchstens 20 je Lesung, nach den Access Points) wird `GET /api/v1/devices/{serial}/switch/ports/statuses` gelesen
  und nur der Port mit `isUplink` true verwendet: Sein LLDP- oder CDP-Nachbar ist der Elternknoten, wenn er genau ein anderes Gerät
  des Netzwerks ist. Kein Port markiert, zwei oder mehr markiert (eine Aggregation, ein doppelter Uplink) oder ein unbekannter Nachbar zeichnet nichts;
  DENIS nimmt nie einen Downlink für den Uplink. Dokumentiert: Die Antwort hat `isUplink`, `lldp` und `cdp` je Port (sie hat kein
  Feld namens `uplink`). Beste Vermutung: dass der Nachbar des markierten Ports immer ausgefüllt ist. Konnte ein Switch nicht
  gefragt werden (Aufruflimit, Zeitbudget, abgelehnte Antwort), trägt der Schnappschuss einen Hinweis, dass die Lesung teilweise war.
  Auf einer echten Organisation **nicht verifiziert**.
* **Berechtigungen:** Für das Lesen genügt ein API-Schlüssel eines Organisationsadministrators mit **Nur-Lese**-Zugriff.
* **Ratenbegrenzungen:** Das Dashboard erlaubt etwa zehn Anfragen pro Sekunde je Organisation, geteilt mit jedem anderen Werkzeug der
  Organisation. Das Lesen von 2.000 Clients braucht drei Anfragen, plus eine je Access Point (höchstens 30). Ein `429` wird für das angegebene `Retry-After` abgewartet (höchstens
  10 s, höchstens dreimal je Anfrage); dann schlägt das Lesen fehl, und das nächste wartet länger (bis zu 30 Minuten).
* **Grenzen:** höchstens 6 Seiten und 5.000 Clients, 1.000 Geräte, 8 MB je Antwort, 20 s je Anfrage, jeder Text auf 96
  Zeichen gekürzt. Eine an einer Grenze abgeschnittene Liste ist *teilweise* und wird nie verwendet, um zu folgern, dass ein Client weg ist. Nach drei verpassten
  Lesungen sagt Zustand, dass das Dashboard nicht gelesen werden konnte; die letzte Liste wird weiter angezeigt, mit *nicht aktuell* markiert.
* **Verifiziert mit:** nur einem Simulator (`src/controller_clients/tests.rs`): 2.000 Clients über zwei Seiten, weggelassene Geräte eines
  anderen Netzwerks, Warten bei `429` und ein endloses `429`, ein `Link` zu einem anderen Host, fehlerhafte Antworten. Gegen die
  aktuelle API-Referenz von Cisco geprüft (2026-10-28). Auf einer echten Organisation **nicht verifiziert**: die Einheit von `firstSeen` und
  `lastSeen` (als Unix-Sekunden gelesen, aus den Beispielen der Referenz) und die Array-Form des Parameters `networkIds[]`.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Quarantäne-Gruppenrichtlinie (Name oder ID, optional)**: Die Gruppenrichtlinie, die Sie im Dashboard für die Quarantäne angelegt haben. DENIS setzt die Richtlinie eines Clients darauf und setzt die alte Richtlinie zurück, und sonst nichts: Was die Gruppenrichtlinie erlaubt, ist Ihre eigene Definition, und DENIS legt nie eine Gruppenrichtlinie an oder ändert eine. Lassen Sie das Feld leer, um die Quarantäne für dieses Netzwerk auszuschalten.

## 4.6.2: das Netzwerk der Sperre, unbekannte Clients und Richtlinien, die nicht zurückgegeben werden können

Aus dem Code dokumentiert; nicht auf einem Dashboard ausprobiert.

* Ein Aufheben und sein Zurücklesen schauen in das Netzwerk, in dem die Sperre gemacht wurde (mit der Aktion festgehalten), nicht in das Netzwerk, das der
  Konnektor heute nennt.
* Ein Aufheben eines Clients, den das Dashboard dort nicht kennt (404: vergessen, oder der API-Schlüssel kann ihn nicht sehen), ist „nicht feststellbar“,
  nie „aufgehoben“: Die Aktion bleibt offen. Prüfen Sie die Richtlinie des Clients und markieren Sie die Aktion von Hand als gelöst.
* Eine Liste der Link-Aggregationen, die keine Liste ist, lehnt einen Port ab; eine nicht lesbare Liste der Gruppenrichtlinien lehnt die Sperre eines
  Clients ab, der in einer Gruppenrichtlinie ist.
* Eine Sperre eines Clients, dessen Richtlinie DENIS nicht so zurückschreiben kann, wie sie ist (alles außer Normal, Whitelisted oder einer Gruppenrichtlinie, etwa
  eine Richtlinie je SSID), wird beim Plan abgelehnt, sodass ein Aufheben nie dauerhaft fehlschlägt.
* Ein Port, den DENIS abgeschaltet hat, wird über die Seriennummer des Switches gefunden (4.10.1), sodass sein
  Aufheben auch funktioniert, nachdem der Konnektor auf ein anderes Netzwerk gerichtet oder der Switch in eines
  verschoben wurde. Eine neue Aktion verlangt weiterhin, dass der Switch im Netzwerk des Konnektors ist.

<!-- source-sha256: 0f4918ed6de44a0a6c99b9f7ba9144196b66764a058b1692c9b7a5049a66b4be -->
