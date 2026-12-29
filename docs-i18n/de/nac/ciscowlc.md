# Durchsetzung: Cisco Catalyst 9800 WLAN-Controller (WLC)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/ciscowlc.md).*

Liest die Clients und Access Points eines Cisco-Catalyst-9800-WLAN-Controllers (IOS XE) für die Karte und kann die Sitzung eines WLAN-Clients beenden. Er sperrt einen Client **nicht** dauerhaft: Lehnen Sie dafür den Client in der Richtlinie des Servers ab, der ihn anmeldet (RADIUS), oder sperren Sie ihn auf einer Firewall. Auch der [RADIUS-CoA-Konnektor](../nac/radius_coa.md) beendet eine Sitzung; er hält einen Client nicht draußen.

Status: **Experimentell.** Nichts hier ist als auf Hardware validiert geführt (siehe [Validierung der Durchsetzung](../nac/validation.md)).

Laborbetrieb: Das Beenden einer Sitzung ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* sowohl *Experimentelle Aktionen erlauben (Laborbetrieb)* als auch *Experimentelle Aktionen erlauben (Laborbetrieb)* eingeschaltet hat. Dieser Konnektor ist neu in 4.4 und hat keine ältere Schaltfläche zum Blockieren. Alles läuft über den Dialog Reagieren: ein Plan, den Sie lesen, eine Bestätigung und ein Datensatz im Journal. Das Beenden einer Sitzung lässt nichts zurückzugeben, daher schreibt das Aufheben nichts.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für alles auf der Hands-off-Liste und in *Auf diese MAC-Adressen nie anwenden* und für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen), bevor irgendetwas gesendet wird. Der Konnektor ergänzt: Ein Access Point des Controllers wird abgelehnt, ebenso ein Client, der nicht als WLAN-Client angezeigt wird (kabelgebundene Clients und Gast-LAN-Clients), ein Client, den der Controller nicht auflistet, und ein Client, der die eigene Adresse des Controllers oder eine der eigenen Adressen von DENIS hat.

## Belegkennzeichnungen

Jede Aussage über die Schnittstelle oder Ausrüstung von Cisco auf dieser Seite trägt eine von drei Kennzeichnungen:

* **dokumentiert**: auf einer Seite oder in einer Datei geprüft, die Cisco veröffentlicht (gelesen am 2. November 2026): die öffentlichen YANG-Dateien `vendor/cisco/xe/17151` des YangModels-Repositorys und das RESTCONF-Kapitel des *Programmability Configuration Guide, Cisco IOS XE 17.18.x*.
* **beste Vermutung**: aus dem Gedächtnis, aus Berichten aus der Praxis oder aus dem Code anderer; in nichts geprüft, was Cisco veröffentlicht.
* **verifiziert**: auf echten Geräten geprüft, mit Datum. **Noch ist nichts in diesem Konnektor verifiziert.**

## Was DENIS auf einem Catalyst 9800 tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Sitzungen beenden** (`client_delete`) | Ein RESTCONF-Aufruf, `POST /restconf/operations/Cisco-IOS-XE-wireless-client-rpc:apf-ms-delete-all` mit der MAC des Clients (der Aufruf ist dokumentiert, seine URL-Form und sein Körper sind beste Vermutung). Dann schaut es einmal in die Client-Tabelle. | Es ist keine Sperre. Der Client kann sofort wieder beitreten, und viele tun das. Es fasst die Konfiguration des Controllers nicht an. |
| Gerät blockieren, einen Datenfluss sperren, Quarantäne, einen Port deaktivieren | **Nicht angeboten.** | Siehe *Was nicht angeboten wird und warum*. |

DENIS benennt einen Client nach seiner **MAC-Adresse**; eine IP-Adresse wird abgelehnt. Von Ihnen eingetippter Text (die Begründung) wird nie an den Controller gesendet.

Nach dem Aufruf liest DENIS den Eintrag des Clients in der Client-Tabelle einmal (nach etwa 3 Sekunden) und hält eine von drei Notizen fest: Der Controller listet den Client nicht mehr, der Client ist wieder verbunden (klar gesagt als normal für viele Geräte), oder die Tabelle konnte nicht gelesen werden. Keine der drei ändert das Ergebnis: Der Aufruf wurde angenommen.

## Was nicht angeboten wird und warum

* **Eine dauerhafte Sperre.** Auf einem Catalyst 9800 ist eine bleibende Sperre je MAC eine Änderung der Konfiguration des Controllers (ein Ausschluss- oder Sperreintrag, der mit der laufenden Konfiguration gespeichert wird); der einzige Aufruf je Client, den Cisco in den von DENIS geprüften Modellen veröffentlicht, ist das Löschen oben. DENIS schreibt keine Controller-Konfiguration. **Um einen Client draußen zu halten, legen Sie auf dem RADIUS-Server eine Richtlinie an, die ihn ablehnt, oder sperren Sie ihn auf einer Firewall.** Der [RADIUS-CoA-Konnektor](../nac/radius_coa.md) beendet nur die laufende Sitzung (der 9800 akzeptiert Disconnect nach RFC 5176 von einem konfigurierten Dynamic-Author-Client: beste Vermutung); ohne diese Richtlinie kann sich der Client sofort wieder anmelden.
* **Die CLI.** `clear wireless client mac-address <mac>` existiert als Befehl, aber DENIS baut nie eine Befehlszeile und sendet keinen Text an eine Shell: Ohne Aufruf in den Modellen wird eine Funktion nicht gebaut. Auf IOS XE älter als 17.14 ist der RPC nicht in den öffentlichen Modellen (dokumentiert: die Modulrevision 2024-03-01, Version 1.3.0, „Added RPC for client deauthentication“, erscheint erstmals in den Dateien von 17.14.1), diese Controller werden also gelesen, aber nicht getrennt, und *Verbindung testen* sagt das.
* **Quarantäne, Datenflüsse, Ports.** DENIS ändert weder das VLAN noch die Richtlinie eines Clients auf dem Controller, schreibt keine Regeln darauf, und ein WLAN-Controller hat keinen Switch-Port, den man darüber ausschalten könnte.

## Einrichtung auf dem Controller

Aktivieren Sie RESTCONF über HTTPS mit lokaler Authentifizierung und legen Sie einen eigenen Benutzer an:

```
aaa new-model
aaa authentication login default local
aaa authorization exec default local
username denis-wlc privilege 15 secret <a long password>
restconf
ip http secure-server
ip http authentication local
```

* `restconf` und `ip http secure-server` sind **dokumentiert**. AAA ist als Voraussetzung für RESTCONF **dokumentiert** (der Leitfaden zeigt `aaa new-model`, `aaa authentication login default ... local` und `aaa authorization exec default ... local`). `ip http authentication local` ist **beste Vermutung** (es kommt in Konfigurationen aus der Praxis vor, nicht auf der Seite des Leitfadens).
* **Privilegstufe.** Der Leitfaden erwähnt Benutzer, die „mit Zugriff auf Privilegstufe 15 definiert“ sind (dokumentiert), und zeigt keinen Weg, WLAN-Daten mit weniger zu lesen. Ob ein **Nur-Lese-Benutzer** (zum Beispiel `privilege 1` oder Privilegstufe 15, eingeschränkt durch Befehlsautorisierung oder eine Rolle) die betrieblichen WLAN-Daten über RESTCONF lesen darf, ist **beste Vermutung**: Versuchen Sie zuerst `privilege 1`, und antwortet *Verbindung testen* mit HTTP 401 oder 403, braucht der Benutzer mehr. DENIS selbst liest nur (`GET`) und sendet das eine oben beschriebene `POST`, aber das Konto, das Sie anlegen, kann alles tun, was seine Privilegstufe erlaubt; geben Sie ihm daher ein langes Passwort, verwenden Sie es für nichts anderes und begrenzen Sie, wer den HTTPS-Server erreichen darf, zum Beispiel mit einer Zugriffsliste am HTTP-Server (`ip http access-class`, beste Vermutung für die genaue Syntax Ihrer Version).
* Die Adresse ist `https://<controller>` (Port 443). RESTCONF wird unter `/restconf` bereitgestellt (dokumentiert).
* Ein neuer Konnektor liest die Clients standardmäßig; siehe *Die Clients lesen* unten.

In DENIS (*Netzwerk → Ausstattung → Connector hinzufügen → Cisco Catalyst 9800 WLAN-Controller (WLC)*): **Controller-Adresse**, **Benutzername**, **Passwort** (versiegelt als `nac.cisco_wlc.password` gespeichert), die MACs, die nie angefasst werden dürfen, und die TLS-Einstellungen unten.

## TLS

* **Angeheftetes Zertifikat (empfohlen).** Das Zertifikat des Controllers ist oft selbstsigniert. Lassen Sie *TLS-Zertifikat prüfen* angekreuzt und fügen Sie das Zertifikat des Controllers (PEM) in *Angeheftetes Controller-Zertifikat* ein; es wird dann nur als vertrauenswürdig behandelt, wenn es genau dieses ist.
* **Prüfung aus.** Entfernen Sie für ein Labor den Haken bei *TLS-Zertifikat prüfen*. Die Verbindung ist verschlüsselt, aber nicht authentifiziert.

Weiterleitungen wird nie gefolgt: Das Passwort geht nur an die Adresse in den Einstellungen. Wird die Adresse, die TLS-Einstellung oder das angeheftete Zertifikat geändert, während das gespeicherte Passwort behalten wird, ist Ihr DENIS-Passwort nötig (dieselbe Regel wie bei jedem Konnektor).

## Wie sich DENIS anmeldet

HTTP Basic bei jeder Anfrage (`Authorization: Basic base64(user:password)`), nichts wird zwischen Aufrufen behalten, JSON in beide Richtungen (`Accept` und `Content-Type: application/yang-data+json`, dokumentiert). Das Passwort wird nie in den Speicher, das Journal oder das Audit geschrieben.

## Was DENIS den Controller fragt

Alle Lesevorgänge sind `GET /restconf/data/<module>:<container>/<list>` (Wurzel und Medientyp dokumentiert). Die Namen der Module und Blätter sind **dokumentiert** (die öffentlichen YANG-Dateien); dass der Controller sie dem konfigurierten Benutzer in der üblichen RESTCONF-JSON-Form liefert, ist **beste Vermutung**.

| Daten | Warum | Kennzeichnung |
|---|---|---|
| `Cisco-IOS-XE-wireless-access-point-oper`: `ap-name-mac-map` (`wtp-name`, `wtp-mac`, `eth-mac`) | Die Access Points, ihre Funk- und Ethernet-MACs; DENIS handelt nie gegen einen davon. | dokumentiert |
| dasselbe Modul: `capwap-data` (`wtp-mac`, `name`, `wtp-ip`, `ap-state`, `device-detail/static-info/ap-models/model`) | Name, Adresse, Modell jedes Access Points. | dokumentiert |
| dasselbe Modul: `lldp-neigh` (`wtp-mac`, `neigh-mac`, `port-id`) | Der Switch und Port, an dem ein Access Point hängt. | dokumentiert (Bedeutung von `neigh-mac`: beste Vermutung) |
| `Cisco-IOS-XE-wireless-client-oper`: `common-oper-data` (`client-mac`, `ap-name`, `client-type`, `co-state`, `username`) | Die Clients, ihr Access Point und Zustand. | dokumentiert |
| dasselbe Modul: `dot11-oper-data` (`vap-ssid`, `ap-mac-address`), `traffic-stats` (`most-recent-rssi`), `policy-data` (`res-vlan-id`), `sisf-db-mac` (`ipv4-binding/ip-key/ip-addr`) | SSID, Signal, VLAN und Adresse eines Clients. | dokumentiert |
| `Cisco-IOS-XE-native:native/version`, `/hostname` | Die Version und der Hostname für *Verbindung testen* und die angezeigte Version. Optional: Ein Benutzer, der sie nicht lesen darf, funktioniert trotzdem. | beste Vermutung |
| `POST /restconf/operations/Cisco-IOS-XE-wireless-client-rpc:apf-ms-delete-all` | Die einzige Änderung (siehe oben). | RPC und Eingaben dokumentiert, URL-Form und Antwort 204 beste Vermutung |

Eine Liste wird mit dem dokumentierten Selektor `fields` gelesen, wo die Antwort groß wäre; ein Controller, der mit HTTP 400 antwortet, wird ohne ihn erneut gefragt. Die Abfrageparameter `offset` und `limit` sind für IOS XE **nicht dokumentiert** und werden nicht verwendet: Eine Liste wird in einer Anfrage gelesen, begrenzt auf 16 MB und 6000 Zeilen, und eine an einer Grenze abgeschnittene Liste ist eine teilweise Lesung, nie eine Vermutung.

## Verbindung testen

*Verbindung testen* liest die Access-Point-Liste, die Client-Liste und, wenn der Benutzer darf, die Version und den Hostnamen. Es **schreibt nichts** (es sendet nur `GET`). Es sagt, ob die Version älter als 17.14 ist.

## Die Clients lesen (optional)

Ist *Die Clients und Geräte lesen, die dieser Controller sieht (nur lesend, experimentell)* angekreuzt, listet DENIS die Clients des Controllers (MAC, Adresse, WLAN oder kabelgebunden, SSID, Signal, VLAN, Access Point) und die Access Points (Name, Modell, Adresse) auf der Karte und den Geräteseiten auf, alle zwei Minuten, mit wachsenden Pausen nach einem Fehlschlag. Es ändert nie etwas auf dem Controller. Die Listen sind begrenzt (5000 Clients, 1000 Access Points), und eine an einer Grenze abgeschnittene oder abgelehnte Liste wird als teilweise gekennzeichnet. Eine Detailliste, die der Benutzer nicht lesen darf (Signal, VLAN, Adresse), lässt dieses Detail weg.

* **Uplink eines Access Points.** DENIS zeichnet einen Access Point nur dann unter den Switch, wenn der Access Point ihn in seiner **LLDP**-Nachbartabelle meldet (`lldp-neigh`): die MAC des Nachbarn und dessen Port. Die CDP-Tabelle (`cdp-cache-data`) benennt einen Nachbarn nach Geräte-ID und Adresse, nicht nach MAC, deshalb wird sie nicht verwendet. Ein Access Point braucht eingeschaltetes LLDP (beste Vermutung: in seinem AP-Join-Profil) und einen Switch, der es sendet. Ein Access Point, der keinen Nachbarn meldet, hat keinen Uplink; DENIS rät keinen. Der übergeordnete Knoten jedes Access Points ist der Controller selbst.
* Die MAC des Access Points ist seine **Ethernet**-MAC aus `ap-name-mac-map`, wo der Controller sie liefert (die Adresse, die der Access Point auf der Leitung zeigt), sonst seine Funk-MAC.

## Was DENIS festhält

Die Journalzeile wird geschrieben, bevor sich etwas ändert (`unconfirmed`), der Audit-Eintrag, bevor der Konnektor angefasst wird, und der Aufruf ist ein Schritt mit der späteren Notiz zur Client-Tabelle. Die Zeile enthält die MAC und die Adresse des Controllers. DENIS legt kein Objekt auf dem Controller an, es gibt also nichts als verwaist zu finden oder aufzuräumen.

## Alles von Hand entfernen

DENIS legt auf dem Controller nichts an. Entfernen Sie den angelegten Benutzer und, wenn Sie RESTCONF nicht mehr brauchen, `no restconf`.

## Verifiziert und nicht verifiziert

* **dokumentiert**: die RESTCONF-Wurzel und der JSON-Medientyp; `restconf` und `ip http secure-server`; AAA als Voraussetzung; die Parameter `fields` und `depth`; die Modelle, Listen und Blätter in der Tabelle oben; der RPC `apf-ms-delete-all` mit seinen Eingaben (`mac-addr`, `ip-addr` oder `user-name` sowie `zone-id`) und dass er ab den Dateien von 17.14.1 in den Modellen ist.
* **beste Vermutung**: `ip http authentication local`; dass ein Benutzer mit Privilegstufe 1 (nur lesend) die WLAN-Daten lesen kann; die genaue URL, der Körper und die Antwort des RPC-Aufrufs; dass `native/version` und `native/hostname` lesbar sind; dass der Selektor `fields` mit diesen Pfaden beachtet wird; die Bedeutung von `neigh-mac`; dass CDP- und LLDP-Nachbarn vorhanden sind, wenn die Access Points sie eingeschaltet haben; das Verhalten von `ip http access-class`.
* **verifiziert**: nichts. Es wurde kein echter Catalyst 9800 verwendet.
* **Gegen einen lokalen nachgebildeten Controller über TLS geprüft, in der Testsuite**: Basic-Anmeldung bei jeder Anfrage, ein falsches Passwort, eine nicht befolgte Weiterleitung, ein abgelehnter `fields`-Selektor, eine fehlende, leere, verbotene, bösartige oder zu lange Liste, das Lesen von Clients, Access Points und dem LLDP-Uplink, die Ablehnungen, die nichts senden dürfen (ein Access Point, ein kabelgebundener Client, ein unbekannter Client, die eigene Adresse des Controllers, eine geschützte MAC, eine IP-Adresse), das Trennen mit seiner Notiz zur Client-Tabelle, ein Controller ohne den Aufruf, ein Controller, der Nein sagt, eine verlorene Antwort, und dass das Passwort in keinem Pfad, keiner Zeile und keinem Schritt vorkommt.

## Welche Hardware es verifizieren würde

Ein Catalyst 9800 (eine virtuelle Maschine 9800-CL genügt für die Modelle und die Anmeldung; **Clients und die Nachbarn der Access Points brauchen einen echten Access Point und einen Client**, zum Beispiel einen Access Point der Serie Catalyst 9100 und ein Telefon) mit IOS XE 17.14 oder neuer. Dann: *Verbindung testen* mit einem Nur-Lese-Benutzer und mit einem Benutzer der Privilegstufe 15; die Clients und Access Points lesen und mit der eigenen Sicht des Controllers vergleichen; den LLDP-Uplink mit LLDP an und aus prüfen; die Sitzung eines WLAN-Clients beenden und beobachten, ob er wieder beitritt; es auf einer IOS-XE-Version vor 17.14 ausprobieren; den RADIUS-CoA-Konnektor gegen denselben Controller für die dauerhafte Sperre prüfen.

## Grenzen

* Nur eine Sitzung beenden; keine dauerhafte Sperre, keine IP-Adresse, kein Datenfluss, keine Quarantäne.
* Ein Client, der sofort wieder beitritt, ist normal; seine Sitzung zu beenden ist kein Weg, ihn draußen zu halten.
* Nur WLAN-Clients. Kabelgebundene Clients und Gast-LAN-Clients werden abgelehnt.
* Ein Controller mit IOS XE älter als 17.14 wird gelesen, aber nicht getrennt.
* Ein Controller je Konnektor. Ein Hochverfügbarkeitspaar wird über seine Verwaltungsadresse erreicht; was bei einer Umschaltung während eines Lesevorgangs geschieht, ist nicht bekannt.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Benutzername**: Ein lokaler Benutzer des Controllers; geben Sie ihm nur die Rechte, die dies braucht.
- **Auf diese MAC-Adressen nie anwenden**: Führen Sie DENIS selbst, Ihr Gateway, den Controller und jedes Gerät auf, das nie abgeschnitten werden darf. Ein Access Point des Controllers wird ohnehin abgelehnt.
- **Die Clients und Geräte lesen, die dieser Controller sieht**: Nur lesend. Bei einem neuen Konnektor standardmäßig an. Ein vor 4.3 angelegter Konnektor liest Clients erst, nachdem ein Administrator dies angekreuzt hat.

## 4.6.2: nicht lesbare Antworten

Aus dem Code dokumentiert; nicht auf einem Controller ausprobiert. Eine Antwort 200, die kein JSON ist oder kein Objekt, das die Liste enthält,
ist ein Fehler: Die Access-Point-Prüfung lehnt ab, statt „keine Access Points“ zu lesen, und der Blick nach dem Trennen sagt,
die Tabelle habe nicht gelesen werden können, statt „der Client ist weg“.

<!-- source-sha256: fb2e15e25a387dbe11448c6e3165c76ffa2ee9df2a7f55d7f99c5254f6210895 -->
