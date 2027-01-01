# Durchsetzung: TP-Link Omada

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/omada.md).*

Steuert die Clients eines Standorts eines TP-Link-Omada-SDN-Controllers (die Access Points, Switches und Gateways, die er verwaltet) und liest sie für die Karte.

Status: **nicht mehr experimentell (4.4.2).** Am 5. November 2026 wurden die Verbindung, die Anmeldung, der Standort, die Geräte, die Clients und das eigene Flag `blocked` eines Clients auf einem echten Omada Controller 5.15.24.19 mit einem ER605 und einem EAP110 ausprobiert, und der eigene Sperraufruf des Controllers trennte einen WLAN-Client in etwa zwei Sekunden. Was das Protokoll noch nicht enthält, sind eine Sperre durch DENIS auf einem kabelgebundenen Client und die gemessene Wirkung auf seinen Datenverkehr (siehe *Verifiziert und nicht verifiziert* unten); diese Teile sind auf dieser Seite als noch nicht ausprobiert gekennzeichnet. Der Rest dieser Seite wurde aus dem gebaut, was TP-Link über die Open API veröffentlicht, aus der eigenen OpenAPI-Datei des Controllers und dem Code der Integrationen anderer, und wird gegen einen nachgebildeten Omada-Controller in den eigenen Tests von DENIS geprüft.

Laborbetrieb: keiner. Die Client-Sperre ist eine Aktion wie jede validierte: Sie braucht den Notschalter (*Administratoren erlauben, Geräte aus DENIS zu blockieren*), die Berechtigung des Kontos und das Passwort beim Anwenden. Dieser Konnektor ist neu in 4.4 und hat keine ältere Schaltfläche zum Blockieren. Alles läuft über den Dialog Reagieren: ein Plan, den Sie lesen, eine Bestätigung, eine Zeitbegrenzung (standardmäßig eine Stunde) und ein Aufheben, das DENIS auch selbst vornimmt, wenn die Zeit abgelaufen ist. Das Aufheben einer Aktion funktioniert immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für alles auf der Hands-off-Liste und in *Diese MAC-Adressen nie blockieren* und für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen), bevor irgendetwas gesendet wird. Der Konnektor ergänzt: Ein Gerät, das der Controller selbst im Standort verwaltet (ein Access Point, ein Switch oder das Gateway), wird abgelehnt, ebenso ein Client, der die eigene Adresse des Controllers oder eine der eigenen Adressen von DENIS hat.

## Belegkennzeichnungen

Jede Aussage über die Schnittstelle oder Ausrüstung von TP-Link auf dieser Seite trägt eine von drei Kennzeichnungen:

* **dokumentiert**: auf einer Seite geprüft, die TP-Link veröffentlicht (gelesen am 2. November 2026).
* **beste Vermutung**: aus dem Gedächtnis, aus einer Community-Antwort oder aus dem Code anderer; in nichts geprüft, was TP-Link veröffentlicht.
* **verifiziert**: auf echten Geräten geprüft, mit Datum. Was verifiziert ist, steht am Ende unter [Verifiziert und nicht verifiziert](#verifiziert-und-nicht-verifiziert); jede andere Zeile ist es nicht.

## Was DENIS auf einem Omada-Controller tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (`client_block`) | `POST .../clients/{mac}/block` für einen Client des konfigurierten Standorts (beste Vermutung), zurückgelesen in der Liste der gesperrten Clients des Controllers. | Es sperrt keine Adresse, nur eine MAC. Es beendet keine offene Sitzung eines Clients, den der Controller nicht verwaltet. |
| Aufheben | `POST .../clients/{mac}/unblock`, nur solange der Controller den Client noch als gesperrt aufführt. | Es entsperrt nie einen Client, den es nicht gesperrt hat. |
| Quarantäne, einen Datenfluss sperren, einen Port deaktivieren, eine Sitzung beenden | **Nicht angeboten.** | Siehe *Was nicht angeboten wird und warum*. |

DENIS benennt einen Client nach seiner **MAC-Adresse**; eine IP-Adresse kann keinen Omada-Client benennen, daher wird eine Anfrage, die nur eine Adresse nennt, abgelehnt. Von Ihnen eingetippter Text (die Begründung) wird nie an den Controller gesendet.

## Was nicht angeboten wird und warum

* **Eine Sitzung beenden / neu verbinden (WLAN).** Integrationen von Drittanbietern nutzen `POST .../clients/{mac}/reconnect` (beste Vermutung). Die Seiten von TP-Link, die DENIS prüfen konnte, dokumentieren es nicht, daher wird es nicht angeboten.
* **Einen Datenfluss sperren.** Der Controller sperrt Clients und hat eigene Firewall-Regeln am Gateway; DENIS schreibt keine Regeln darauf.
* **Quarantäne in ein anderes Netzwerk und einen Switch-Port deaktivieren.** Die Open API hat Aufrufe für Switches und Ports (beste Vermutung), aber nichts davon wurde hier geprüft, daher sind sie als nicht gebaut aufgeführt.

## Domain sperren: nicht angeboten (4.5)

Omada hat **URL Filtering** (Gateway Rules und EAP Rules) in den Einstellungen des Controllers (in der FAQ von TP-Link dokumentiert), mit Domain-Einträgen mit Platzhaltern. DENIS hat keinen dokumentierten Open-API-Aufruf gefunden, der eine solche Regel anlegt (beste Vermutung: keiner ist veröffentlicht), daher wird *Domain sperren* auf Omada **nicht angeboten**. Nichts wurde ausprobiert. Sperren Sie stattdessen die Adressen, auf die der Name auflöst, auf einer Firewall (*nur Adressen, können sich ändern*), oder legen Sie die URL-Filterregel selbst im Controller an.

## Einrichtung auf dem Controller

1. **Eine Open-API-App.** In der *Global*-Ansicht des Controllers: *Settings → Platform Integration → Open API → Add New App* (dokumentiert). Wählen Sie den Modus **Client**, der für die Nutzung von System zu System ohne Anmeldung eines Benutzers gedacht ist (dokumentiert). Geben Sie der App eine Rolle (siehe *Berechtigungen*). Der Controller zeigt dann die **Client ID** und das **Client Secret** (das Secret hinter einem Augensymbol), die **Omada ID** und die **Interface Access Address** (dokumentiert).
2. **Die Adresse.** Ein Software-Controller antwortet standardmäßig auf Port 8043 (beste Vermutung), zum Beispiel `https://192.0.2.10:8043`. Die Open API wird für einen Controller, der über die TP-Link-Cloud erreicht wird, nicht angeboten (dokumentiert: Die Option wird für einen On-Premises-Controller, auf den über die Cloud zugegriffen wird, nicht angezeigt). Geben Sie die *Interface Access Address* ein, die der Controller anzeigt.
3. **In DENIS** (*Netzwerk → Ausstattung → Connector hinzufügen → TP-Link Omada*): **Controller-Adresse**, **Omada-ID**, **Client-ID**, **Client-Secret** (versiegelt als `nac.omada.client_secret` gespeichert), der **Standort** (Name oder ID), die MACs, die nie gesperrt werden dürfen, und die TLS-Einstellungen unten.

![Netzwerk, Ausstattung mit Konnektoren für TP-Link Omada, Cisco Catalyst 9800 und MikroTik](../../../docs/img/network-equipment-connectors.png)

![Der Konnektordialog für TP-Link Omada: Adresse, Omada-ID, Client-ID, Secret, Standort und die Nur-Lese-Option](../../../docs/img/equipment-omada.png)

## Berechtigungen

Die App muss Standorte, Geräte und Clients lesen und Clients sperren und entsperren können. Ob eine Rolle auf Betrachter-Niveau die Lesevorgänge ausführen kann und welche Rolle sperren darf, ist **beste Vermutung**: Eine Integration eines Drittanbieters berichtet, dass eine Nur-Lese-App keine Geräte steuern kann. Besteht *Verbindung testen*, wird aber eine Sperre mit HTTP 403 abgelehnt, geben Sie der App eine Rolle, die Clients verwalten darf.

## TLS

* **Angeheftetes Zertifikat (empfohlen).** Ein Software-Controller hat meist ein selbstsigniertes Zertifikat. Lassen Sie *TLS-Zertifikat prüfen* angekreuzt und fügen Sie das Zertifikat des Controllers (PEM) in *Angeheftetes Controller-Zertifikat* ein; es wird dann nur als vertrauenswürdig behandelt, wenn es genau dieses ist.
* **Prüfung aus.** Entfernen Sie für ein Labor den Haken bei *TLS-Zertifikat prüfen*. Die Verbindung ist verschlüsselt, aber nicht authentifiziert.

Weiterleitungen wird nie gefolgt: Das Secret geht nur an die Adresse in den Einstellungen. Wird die Adresse, die TLS-Einstellung oder das angeheftete Zertifikat geändert, während das gespeicherte Secret behalten wird, ist Ihr DENIS-Passwort nötig (dieselbe Regel wie bei jedem Konnektor).

## Wie sich DENIS anmeldet

DENIS meldet sich als App mit dem OAuth2-Client-Credentials-Ablauf an: `POST /openapi/authorize/token?grant_type=client_credentials` mit dem JSON-Körper `{omadacId, client_id, client_secret}` (beste Vermutung: eine Community-Antwort von TP-Link), und sendet das Access-Token im Header `Authorization: AccessToken=<token>` (dokumentiert: Der Support-Artikel von TP-Link sagt, das Präfix muss `AccessToken=` sein). Die Antwort ist ein Umschlag `{errorCode, msg, result}`; `errorCode` 0 ist Erfolg und `-44106` ist „client id or secret invalid“ (beste Vermutung). Das Token lebt nur im Arbeitsspeicher, wird von allen Aufrufen dieses Konnektors geteilt, erneuert, wenn der Controller sagt, es sei abgelaufen (Fehler `-44112`/`-44113` oder HTTP 401, beste Vermutung), und nie in den Speicher, das Journal oder das Audit geschrieben.

## Was DENIS den Controller fragt

| Aufruf | Warum | Kennzeichnung |
|---|---|---|
| `GET /api/info` (ohne Anmeldung) | Die `omadacId` des Controllers mit der Omada-ID in den Einstellungen vergleichen; seine Version lesen. Ein Controller, der darauf nicht antwortet, wird ohne den Vergleich getestet. | beste Vermutung |
| `GET /openapi/v1/{omadacId}/sites` | Den Standort nach Name oder ID finden. Zwei Standorte mit demselben Namen werden abgelehnt. | beste Vermutung |
| `GET .../sites/{siteId}/devices` | Die verwalteten Geräte, damit DENIS nie eines sperrt. | beste Vermutung |
| `POST /openapi/v2/{omadacId}/sites/{siteId}/clients` mit `{page, pageSize, scope, filters}` | Die v2-Client-Liste (eine Abfrage, keine Änderung): `scope` 0 alle Clients, 3 gesperrte Clients. DENIS liest bis zu 10 Seiten zu je 1000. | beste Vermutung |
| `POST .../clients/{mac}/block`, `.../unblock` | Die einzigen Änderungen. Die MAC wird so geschrieben, wie der Controller sie auflistet (`AA-BB-CC-DD-EE-FF`). | beste Vermutung |

**Die Sperre wird durch Zurücklesen geprüft.** Mit der v2-Client-Liste liest DENIS die Liste der gesperrten Clients (`scope` 3). Ein Controller ohne diese Liste (Controller 5.15.24.19 beantwortet sie mit HTTP 404, **verifiziert** am 5. November 2026) wird über den eigenen Datensatz des Clients geprüft, `GET .../clients/{mac}`, dessen Flag `blocked` die eigene OpenAPI-Datei des Controllers auflistet (**dokumentiert**; DENIS liest es vor und nach der Änderung auf dieselbe Weise). Ist keines von beidem verfügbar oder trägt der Datensatz kein Flag, weigert sich DENIS zu sperren. Ein Client, den der Controller bereits sperrt, wird abgelehnt (DENIS übernimmt keine Sperre, die es nicht angelegt hat), ebenso ein Client, den der Controller nicht kennt.

## Verbindung testen

*Verbindung testen* meldet sich an, vergleicht die Omada-ID, findet den Standort, zählt die verwalteten Geräte und die gesperrten Clients und **schreibt nichts**. Die einzigen `POST`s, die es sendet, sind die Anmeldung und die Abfrage der Client-Liste.

**Ein Controller, der mehr zählt, als er auflistet (4.11.0).** Manche Listen kommen mit einer Gesamtzahl, die höher ist als die
Zahl der Zeilen, die der Controller liefert (beste Vermutung: Zeilen, die die App nicht sehen darf). DENIS prüft eine
Sperre gegen die Geräte, die der Controller auflistet, und kann die fehlenden nicht als eigene des Controllers
erkennen. Seit 4.11 sagt die Vorschau das in einer Warnung, die eine Person bestätigen muss, und nichts Automatisches
sperrt einen Client an einem solchen Controller. *Verbindung testen* nennt beide Zahlen. Tragen Sie Ihre Access
Points, Switches und Gateways unter *Diese MAC-Adressen nie blockieren* ein. Ein Aufheben ist nicht betroffen. Eine
Geräteliste, die länger ist, als DENIS liest (10 Seiten), lehnt die Sperre
weiterhin ab, ebenso eine Liste gesperrter Clients, die kürzer ist als ihre Gesamtzahl (wie bisher), weil sich die Sperre nicht
zurücklesen ließe.

## Die Clients lesen (optional)

Ist *Die Clients und Geräte lesen, die dieser Controller sieht (nur lesen)* angekreuzt, listet DENIS die Clients des Standorts (MAC, Adresse, Name, WLAN oder kabelgebunden, SSID, Signal, VLAN, Access Point oder Switch und Port) und die verwalteten Geräte auf der Karte und den Geräteseiten auf, alle drei Minuten, mit wachsenden Pausen nach einem Fehlschlag. Es ändert nie etwas auf dem Controller; die Anfragen sind die Anmeldung, die `GET`s oben und die beiden Listenabfragen. Die Listen sind begrenzt (5000 Clients, 1000 Geräte, 10 Seiten), und eine an einer Grenze abgeschnittene Liste wird als teilweise gekennzeichnet. Der übergeordnete Knoten jedes verwalteten Geräts (sein Uplink) kommt aus `uplinkDeviceMac` und `uplinkDevicePort` der Geräteliste oder, wenn diese fehlen, aus `POST .../devices/uplink-info` mit `{deviceMacs}` (beste Vermutung); ein Elternknoten, den der Controller nicht nennt, bleibt unbekannt. Das `lastSeen` eines Clients wird als Millisekunden gelesen, wenn es sehr groß ist, sonst als Sekunden (beste Vermutung). Ein Controller ohne die v2-Liste wird mit `GET .../clients` gelesen (die Online-Clients; beste Vermutung).

## Wenn der Controller einen gesperrten Client nicht mehr liefert (4.5)

Ein Controller ohne die v2-Client-Liste (5.15.24.19) wird nach dem eigenen Datensatz eines Clients gefragt. Ein gesperrter Client, den der
Controller nicht liefert (errorCode -41011, ein offline Client, den er ausgealtert hat), ist keine Lesung der Sperre: Die stündliche Prüfung
behält die Aktion als wirksam, und das Aufheben bittet den Controller trotzdem, ihn zu entsperren (eine Antwort, dass der Client nicht
existiert, zählt als nichts mehr zu entsperren). Eine Zeile, deren Datensatz der Standort oder der Client fehlt, sagt, den Client im
Controller zu entsperren und die Aktion als gelöst zu markieren. Eine Sperre einer privaten (zufälligen) MAC-Adresse sagt im Plan, dass das
Gerät mit einer anderen zurückkommen kann.

## Was DENIS festhält

Die Journalzeile wird geschrieben, bevor sich etwas ändert (`unconfirmed`), der Audit-Eintrag, bevor der Konnektor angefasst wird, und jede Anfrage, die etwas ändert, ist ein Schritt. Die Zeile enthält die MAC, die Adresse des Controllers und den Standort, die Undo-Daten enthalten die Standort-ID und die Schreibweise der MAC durch den Controller. Ein Aufheben oder ein automatisches Ende entsperrt nur, solange der Controller den Client noch als gesperrt aufführt; hat ein Administrator ihn von Hand entsperrt, schreibt DENIS nichts und hält einen übersprungenen Schritt fest. DENIS legt kein Objekt auf dem Controller an, es gibt also nichts als verwaist zu finden oder aufzuräumen.

## Alles von Hand entfernen

Im Controller unter *Clients*: Suchen Sie den Client und wählen Sie *Unblock* (oder entfernen Sie ihn aus der Sperrliste).

## Verifiziert und nicht verifiziert

* **dokumentiert**: Die Open API existiert mit einem Modus Client für die Nutzung von System zu System; die App wird unter *Settings → Platform Integration → Open API* angelegt; der Controller zeigt Client ID, Client Secret, Omada ID und Interface Access Address; der Header `Authorization` braucht das Präfix `AccessToken=` (TP-Link-Support-Artikel 109315). Die Referenz mit jedem Pfad und Körper wird vom Controller selbst bereitgestellt (*Online API Document* im selben Menü) und liegt auf keiner öffentlichen Seite, daher **konnte keiner der Pfade dort geprüft werden**.
* **beste Vermutung**: alles Übrige oben: der Token-Aufruf und sein Körper, die Antwortfelder, die Fehlercodes, jeder Pfad, die v2-Client-Liste mit `scope`, die Schreibweise der MAC, die Identitätsseite des Controllers, die Feldnamen der Geräte und Clients, der Port 8043, die Rollen. Quellen: ein Thread der TP-Link-Community zum Token-Aufruf und der Code zweier Integrationen von Drittanbietern (eine Home-Assistant-Integration und ein MCP-Server für Omada), gelesen am 2. November 2026.
* **verifiziert**, 5. November 2026, TP-Link Omada Controller 5.15.24.19 (Software, Docker) mit einem ER605 v2.30 (Firmware 2.4.5) und einem EAP110(EU) v4.0 (Firmware 5.1.2): die Identitätsseite des Controllers (`/api/info`, `omadacId`, `controllerVer`), die Anmeldung (Client Credentials) und der Header `AccessToken=`, die Standortliste, der Verbindungstest, das Lesen der Geräte und der Clients (die v1-Client-Liste, weil dieser Controller die v2-Liste mit 404 beantwortet), ein WLAN-Client mit seiner Adresse, SSID und seinem Access Point. **Auf diesem Controller noch nicht verifiziert:** die Sperre und das Aufheben selbst, die Wirkung auf den Datenverkehr, ein kabelgebundener Client.
* **Gegen einen lokalen nachgebildeten Controller über TLS verifiziert, in der Testsuite**: die Anmeldung und ihr Header, eine Anmeldung, die alle Aufrufe teilen, ein nach Ablauf erneuertes Token (Fehler und HTTP 401), ein falsches Secret, eine nicht befolgte Weiterleitung von der Anmeldung, der Standort nach Name oder ID, das Blättern, die Ablehnungen, die nichts senden dürfen (ein verwaltetes Gerät, die eigene Adresse des Controllers, eine geschützte MAC, ein bereits gesperrter Client, ein unbekannter Client, ein Controller ohne die v2-Liste), die Sperre mit ihrem Zurücklesen, das Aufheben (auch wenn der Client von Hand entsperrt wurde), ein Controller, der Nein sagt, eine verlorene Antwort nach der Änderung, und dass das Secret in keinem Pfad, keiner Zeile und keinem Schritt vorkommt.

## Welche Hardware es verifizieren würde

Ein Omada-Controller beliebiger Art (ein Software-Controller auf einem PC oder ein Hardware-Controller OC200/OC300) mit einem Access Point (einem EAP) und einem Client daran. Dann: *Verbindung testen*; einen WLAN-Client nach MAC bei laufendem Datenverkehr sperren und aufheben (verliert der Client die Verbindung, und wie schnell); einen kabelgebundenen Client hinter einem Omada-Switch sperren; prüfen, dass die Liste der gesperrten Clients übereinstimmt; prüfen, was eine Rolle mit weniger Berechtigungen kann.

## Grenzen

* Ein Standort je Konnektor. Ein Controller mit mehreren Standorten braucht einen Konnektor je Standort.
* Nur eine MAC; keine IP-Adresse, kein Datenfluss, keine Quarantäne.
* Wie schnell der Controller einen gesperrten Client fallen lässt und ob ein kabelgebundener Client hinter einem unverwalteten Switch abgeschnitten wird, ist nicht bekannt.
* Clients, die nicht in der Client-Liste des Controllers erscheinen, lassen sich nicht sperren. Bei einem Client, der sich gerade verbunden hat, kann es einen Moment dauern, bis er erscheint: Warten Sie kurz und wählen Sie dann *Erneut prüfen* im Plan.

## Konfigurationsänderungen (4.6.0, experimentell)

Aus, bis Sie für diesen Konnektor *Melden, wenn im Audit-Protokoll dieses Standorts eine Änderung erfasst wird (Experimentell)* ankreuzen. Alle
15 Minuten liest DENIS den neuesten Eintrag des Audit-Protokolls des Standorts (`GET /openapi/v1/{omadacId}/sites/{siteId}/audit-logs?page=1&pageSize=1`)
mit der Open-API-App des Konnektors (nur GET, nichts wird geschrieben) und nimmt nur seinen Zeitpunkt. Es sagt, **dass im
Audit-Protokoll des Controllers für diesen Standort eine Änderung erfasst wurde**, nie, was sich geändert hat oder wer es getan hat: Der Text des Eintrags, seine alten und
neuen Werte und der Name der Person werden ungelesen verworfen. Das globale Audit-Protokoll des Controllers wird nicht verwendet (es bewegt sich bei Web-Anmeldungen). Die eigenen Sperren und Entsperrungen von DENIS werden in dasselbe Standortprotokoll geschrieben und als die eigenen von DENIS markiert. Wie lange der
Controller sein Audit-Protokoll behält, wurde nicht gemessen; ein beschnittenes oder geleertes Protokoll ist ein neuer Ausgangspunkt, nie eine
Änderung. Auf einem Omada-Software-Controller mit einem ER605 und einem EAP110 gemessen (verifiziert; die Controller-Version wurde nicht
festgehalten); Einzelheiten, Grenzen und was noch offen ist: [Konfigurationsänderungen](../config-changes.md#omada-das-audit-protokoll-des-standorts).

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Omada-ID**: Neben der Open-API-App auf dem Controller angezeigt (Settings, Platform Integration, Open API).
- **Standort (Name oder ID)**: Der eine Standort des Controllers, auf den dieser Konnektor wirkt.
- **Diese MAC-Adressen nie blockieren**: Führen Sie DENIS selbst, Ihr Gateway, den Controller und jedes Gerät auf, das nie abgeschnitten werden darf. Ein verwalteter Access Point, Switch oder das Gateway des Standorts wird ohnehin abgelehnt.
- **Die Clients und Geräte lesen, die dieser Controller sieht**: Nur lesend. Bei einem neuen Konnektor standardmäßig an. Ein vor 4.3 angelegter Konnektor liest Clients erst, nachdem ein Administrator dies angekreuzt hat.
- **Melden, wenn im Audit-Protokoll dieses Standorts eine Änderung erfasst wird (Experimentell)** (4.6.0): Standardmäßig aus. Nur lesend: Alle 15 Minuten liest DENIS nur den Zeitpunkt des neuesten Eintrags des Audit-Protokolls des Standorts, mit derselben Open-API-App, und sagt, wenn ein neuer Eintrag erschienen ist. Es behält nie, was der Eintrag sagt, seine alten oder neuen Werte oder wer ihn gemacht hat. Die eigenen Sperren und Entsperrungen von DENIS werden in dasselbe Protokoll geschrieben und als die eigenen von DENIS markiert. Siehe [Konfigurationsänderungen](../config-changes.md#omada-das-audit-protokoll-des-standorts).

## 4.6.2: ein Client, den der Controller nicht mehr kennt

Aus dem Code dokumentiert; nicht auf einem Controller ausprobiert. Ein Aufheben eines Clients, dessen Datensatz der Controller nicht mehr beantwortet
(ein offline Client kann noch gesperrt sein), ist „nicht feststellbar“, nie „aufgehoben“: DENIS bittet den Controller trotzdem, ihn zu entsperren,
und wenn der Controller antwortet, dass er den Client nicht kennt, bleibt die Aktion offen mit dem Satz *The Omada
controller has no record of this client any more*. Prüfen Sie die gesperrten Clients im Controller und markieren Sie die Aktion von Hand als gelöst.
Eine Antwort auf den Client-Datensatz, die kein Datensatz ist, ist ein Fehler, nie „unbekannter Client“.

<!-- source-sha256: 0d4a08c2e23f5d512599d300be8b6cb0918c09c21097056a7e52eb63fcb17440 -->
