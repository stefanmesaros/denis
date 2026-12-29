# Durchsetzung: MikroTik RouterOS

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/mikrotik.md).*

Status: **Verifiziert auf MikroTik E50UG, RouterOS 7.21.4: Gerät blockieren (Adressliste), einen Datenfluss sperren, Quarantäne nach Adresse, Sitzungen beenden (braucht ausgeschaltetes Loose TCP Tracking und Drop-invalid-Regeln, siehe die Einrichtungshinweise) und deren Aufheben; auf dem neuen `wifi`-Stack mit einem Access Point unter einem CAPsMAN-Manager (4.5): WLAN-Client per MAC sperren, dessen Aufheben und WLAN-Client trennen; nicht getestet: einen Port deaktivieren.** Getestet auf einem echten MikroTik E50UG (hEX-Familie, RouterOS 7.21.4) mit einem Laptop dahinter: Datenfluss sperren (Regel angelegt, Datenverkehr gestoppt, die Zähler des Routers bestätigen die Verwerfungen, der Ablauf entfernte die Regel); Gerät blockieren (Pings stoppten innerhalb von 3 s, DENIS las den Eintrag zurück und bestätigte ihn, manuelles Aufheben innerhalb von 3 s, und auch der automatische Ablauf hob es auf; die Korrektur des Zurücklesens aus 4.2 funktioniert); Quarantäne nach Adresse (wirksam innerhalb von 3 s, Aufheben innerhalb von 3 s, Verlängern der Zeit, eine wiederholte Quarantäne als Konflikt abgelehnt, Ablauf); Sitzungen beenden (eine bestehende SSH-Sitzung wurde getrennt, aber nur bei ausgeschaltetem Loose TCP Tracking und einer Drop-invalid-Regel in den Ketten input und forward; der Plan warnt, wenn sie fehlen); und die Ablehnung von Datenflusssperren, solange *DENIS erlauben, Sperrregeln zu erstellen* aus ist. Nicht getestet: einen Port deaktivieren, das Entfernen der Verbindungen einer IPv6-Adresse, verlorene Antworten, ein Neustart, eine gleichzeitige Änderung durch einen anderen Administrator, ein Halten über 24 Stunden, wiederholte Zyklen, andere RouterOS-Versionen oder Modelle. Die verifizierten Aktionen tragen kein *Experimentell*-Kennzeichen und brauchen keine der beiden Laboreinstellungen; das Deaktivieren eines Ports bleibt *Experimentell* und braucht die Laborschalter unten.

Laborbetrieb: *Gerät blockieren*, *Verbindung sperren*, die Quarantäne nach Adresse und *Sitzungen beenden* sind auf echter Ausrüstung validiert und brauchen keine Laboreinstellung. Das Deaktivieren eines Ports ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* sowohl *Experimentelle Aktionen erlauben (Laborbetrieb)* als auch *Experimentelle Aktionen erlauben (Laborbetrieb)* eingeschaltet hat. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer. Das Lesen der WLAN-Clients und Access Points ist *Experimentell*. *WLAN-Client per MAC sperren* und *WLAN-Client trennen* sind auf dem neuen `wifi`-Stack (ein Access Point unter einem CAPsMAN-Manager) verifiziert und brauchen keine Laboreinstellung; ein Client auf dem alten Stack (nicht unterstützt) wird abgelehnt, sofern nicht beide Laboreinstellungen an sind (siehe *WLAN* unten).

Neben den eigenen Ablehnungen des Konnektors wird jede Sperre durch ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für DNS- und Verzeichnisserver, für alles in den *geschützten Netzwerken* des Konnektors und für eine Adresse in einem offenen `arp_conflict`-Alarm, sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen, bevor irgendetwas gesendet wird. Das Entsperren wird nie aus einem dieser Gründe abgelehnt.

## Schnelleinrichtung (etwa 10 Minuten)

Getestet auf einem MikroTik E50UG mit RouterOS 7.21.4 (Gerät blockieren, Datenflusssperre, Quarantäne nach Adresse, Sitzungen beenden, Aufheben, Ablauf und
Verlängern). Andere RouterOS-7-Versionen haben dieselbe REST API und sollten funktionieren; sie wurden nicht ausprobiert.
RouterOS 6 hat keine REST API und wird nicht unterstützt.

**Was im Pfad des Datenverkehrs sein muss.** Die Geräte, die Sie stoppen wollen, müssen **von diesem MikroTik geroutet werden**: Die Sperre wirkt in der
Kette `forward` der Firewall, daher erreicht Datenverkehr, der innerhalb einer Bridge oder eines Switches bleibt (zwei Geräte im selben Subnetz an Bridge-Ports), sie nie, und auch Datenverkehr, den der Switch-Chip in Hardware weiterleitet, nicht. DENIS erreicht die HTTPS-Adresse des Routers (`www-ssl`) vom DENIS-Server aus.

**Bevor Sie beginnen:** Seien Sie per WinBox (auch über die MAC-Adresse) oder SSH mit dem Router verbunden, am besten im *Safe Mode* (Ctrl-X), damit
sich ein Fehler selbst zurücknimmt; kennen Sie die IP-Adresse des DENIS-Servers; machen Sie vorher eine Sicherung
(`/system backup save name=pre-denis` und `/export file=pre-denis`).

1. **HTTPS und der API-Benutzer.** Im RouterOS-Terminal (ersetzen Sie `<router address>` und `<DENIS address>`). **Das Zertifikat
   ist nicht optional**: RouterOS hat standardmäßig kein Zertifikat auf `www-ssl`, und ohne eines nimmt der Router die TCP-Verbindung an, aber der TLS-Handshake schlägt fehl, sodass DENIS keine Verbindung herstellen kann. Die Beschränkung `address=` hält den Dienst und den Benutzer
   nur von DENIS aus erreichbar. (Erreicht DENIS den Router über eine andere Schnittstelle, muss die Firewall-Kette `input` des Routers
   außerdem TCP 443 vom DENIS-Server erlauben.)
   ```
   /certificate add name=denis-rest common-name=<router address> subject-alt-name=IP:<router address> days-valid=3650 key-usage=key-cert-sign,crl-sign,digital-signature,key-encipherment,tls-server
   /certificate sign denis-rest
   /ip service set www-ssl certificate=denis-rest disabled=no address=<DENIS address>/32
   /user group add name=denis-api policy=read,write,rest-api
   /user add name=denis group=denis-api password=<a long random password> address=<DENIS address>/32
   ```
2. **Quarantäneregel (nur wenn Sie die *Quarantäne* wollen; einmal von Hand).** Die Regel muss in `forward` **vor der
   Fasttrack-Regel** stehen, sonst werden bereits offene Verbindungen nicht getrennt:
   ```
   /ip firewall filter add chain=forward action=drop src-address-list=denis-quarantine place-before=[find where action=fasttrack-connection] comment="DENIS quarantine"
   ```
   *Gerät blockieren* braucht keine eigene Regel von Ihnen (DENIS legt seine zwei Drop-Regeln oben in der Filtertabelle an).
3. **In DENIS:** *Netzwerk → Ausstattung → + Connector hinzufügen…* → *MikroTik RouterOS (Adressliste)*: **Basis-URL (www-ssl-Dienst)**
   `https://<router address>`, **REST-API-Benutzer** `denis` und sein **Passwort**, **Name der Sperr-Adressliste** `denis-blocked`,
   **Name der Quarantäne-Adressliste (optional)** `denis-quarantine` (nur, wenn Sie die Regel in Schritt 2 angelegt haben), und unter **Diese IP-Adressen nie
   blockieren** die eigenen Adressen des Routers, das Gateway und DENIS. Für das Zertifikat fügen Sie es entweder in **Gepinntes
   Router-Zertifikat** ein (Export: `/certificate export-certificate denis-rest type=pem`, dann die Datei
   `cert_export_denis-rest.crt` unter *Files* als Text öffnen) oder entfernen Sie im Labor den Haken bei **TLS-Zertifikat prüfen**. Drücken Sie **Verbindung
   testen**: Es liest die Identität, die Version und die eigenen Adressen des Routers und schreibt nichts.
   Kreuzen Sie dann unter *Einstellungen → Reaktionsrichtlinie* *Administratoren erlauben, Geräte aus DENIS zu blockieren* an. Gerät blockieren,
   Datenfluss sperren, die Quarantäne nach Adresse und Sitzungen beenden sind validiert und brauchen keine Laboreinstellung; das Deaktivieren eines Ports braucht
   beide Laborschalter (*Experimentelle Konnektoren erlauben (Laborbetrieb)* und *Experimentelle Aktionen
   erlauben (Laborbetrieb)*). Damit Sitzungen beenden laufende TCP-Sitzungen trennt, richten Sie den Router wie in *Sitzungen beenden: was der
   Router haben muss* unten ein (Loose TCP Tracking aus, Drop-invalid-Regeln in input und forward).
4. **Probieren Sie es an einem harmlosen Gerät:** *Reagieren → Gerät blockieren* für 5 Minuten bei einem Testclient hinter dem MikroTik. Der Client muss
   seine Verbindung verlieren und sie am Ende (oder beim **Aufheben**) zurückbekommen. **Datenfluss sperren** (ein Datenfluss) braucht *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* angekreuzt (es fragt erneut nach Ihrem Passwort); der Plan zeigt Protokoll und Port und „any“, wenn keine
   angegeben wurden. In WinBox zeigt *IP → Firewall → Filter Rules* die Regeln von DENIS mit ihren Paketzählern, und *Address Lists*
   zeigt den Eintrag.

Wenn etwas fehlschlägt: HTTP 403 bedeutet, dass der Gruppe `rest-api` fehlt oder die *address* des Benutzers den DENIS-Server nicht umfasst;
die Verbindung scheitert beim TLS-Schritt, wenn `www-ssl` kein Zertifikat zugewiesen hat oder das Zertifikat
die Adresse in der Basis-URL nicht nennt; „angenommen, aber noch erreichbar“ bedeutet, dass der Datenverkehr die Kette forward nicht durchläuft
oder die Quarantäneregel nicht vor `fasttrack` steht.

### Was auf dem Router passiert, in Reihenfolge

* **Gerät blockieren:** DENIS stellt sicher, dass seine zwei Drop-Regeln existieren (`chain=forward`, eine für `src-address-list`, eine für
  `dst-address-list`, vor die erste Regel gesetzt, also vor Fasttrack), fügt das Gerät `denis-blocked` hinzu, entfernt die
  offenen Verbindungen des Geräts und liest die Liste und die Regeln zurück. **Aufheben** (oder das Ende der Zeit) entfernt den Listeneintrag. Die zwei Drop-Regeln bleiben (sie treffen nichts, solange die Liste leer ist).
* **Quarantäne nach Adresse:** die gleiche Art Eintrag in `denis-quarantine`; das Verwerfen ist **Ihre** Regel (Schritt 2), die
  vor der Fasttrack-Regel stehen muss, sonst werden Verbindungen, die schon offen waren, nicht getrennt. DENIS legt dafür keine Regel an.
* **Datenfluss sperren:** eine Drop-Regel für genau eine Quelle, ein Ziel, ein Protokoll und einen Port oben in der Filtertabelle, zurückgelesen, um ihre Position zu prüfen, am Ende entfernt.
* **Verlängern** addiert standardmäßig die gewählte Zeit auf die verbleibende (eine Aktion mit 4 Minuten Rest, um 15 verlängert, endet in
  19); die andere Wahl, *from now*, setzt das neue Ende so lange ab dem Moment, in dem Sie bestätigen. Der Dialog zeigt das neue Ende
  als Uhrzeit, bevor Sie Ihr Passwort eingeben. Der Ablaufjob hebt etwa 30 Sekunden nach dem Ende auf. (Im getesteten
  Build, vor 4.2, zählte Verlängern immer ab jetzt.)
* **Eine wiederholte Aktion** auf derselben Adresse wird als Konflikt abgelehnt (kein doppelter Eintrag).
* **Persistenz:** RouterOS übernimmt REST-Änderungen sofort in seine Konfiguration. DENIS entfernt am Ende, was es angelegt hat; die
  Befehle unter *Alles von Hand entfernen* unten tun es manuell.

### Bekannte Probleme im getesteten Build und was 4.2 ändert

Diese wurden auf dem E50UG mit einem Build vor 4.2 gesehen. 4.2 ändert den Code für jedes davon; die Korrektur des Zurücklesens beim Gerät blockieren wurde auf dem Router selbst bestätigt (2026-10-21), die anderen sind gegen Antworten getestet, die aus der RouterOS-Dokumentation gebaut wurden.

* **Zurücklesen beim Gerät blockieren.** Auf dem E50UG wurde das Gerät blockiert (Datenverkehr gestoppt, Pakete gezählt, der Ablauf stellte
  den Client wieder her), aber DENIS meldete das Zurücklesen des Eintrags als fehlgeschlagen: Das Zurücklesen zählte die Standardregeln der Kette input
  über den Drop-Regeln von DENIS mit. 4.2 zählt nur Regeln der Kette forward, die den Datenverkehr durchlassen können. Die Korrektur wurde auf dem E50UG (RouterOS 7.21.4) bestätigt: DENIS las den Eintrag zurück und meldete die Sperre als bestätigt. Wenn Sie trotzdem ein fehlgeschlagenes
  Zurücklesen sehen, prüfen Sie den Router (*Address Lists* und die Paketzähler der Regeln) und die Schritte der Aktion, bevor Sie
  sie wiederholen.
* **Quarantäne nach Hardware-Adresse** aus dem Dialog Reagieren wurde abgelehnt, wenn eine alte Adresse des Geräts in einem Netzwerk
  liegt, das unter *Adressen in diesen Netzwerken nie blockieren* aufgeführt ist. In 4.2 ist eine Adresse, die das Gerät vor mehr als einem Tag verlassen hat, mit einer
  seither frischen Adresse außerhalb dieser Netzwerke eine Warnung, die Sie abhaken (der Plan nennt die alte Adresse); eine neuere wird weiterhin
  abgelehnt.
* Ein ohne Protokoll und Port eingegebener Datenfluss wird für **alle** Protokolle und Ports zwischen den beiden Adressen gesperrt. In 4.2
  sagt der Plan das („Covers traffic of any protocol and to any port ...“).

## Was DENIS auf einem MikroTik tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Adressliste) | Ein Eintrag in der von Ihnen benannten Adressliste (Standard `denis-blocked`), sein Kommentar beginnt mit `denis-<tag>-<id>`; die zwei Drop-Regeln von DENIS (`chain=forward`, `src-address-list` und `dst-address-list`), wenn sie noch nicht existieren, oben in der Kette forward; entfernt die offenen Verbindungen des Geräts. | Es bearbeitet, verschiebt, aktiviert oder löscht nie eine andere Regel. Die zwei Drop-Regeln bleiben nach einem Aufheben (sie treffen nichts, solange die Liste leer ist). |
| **Quarantäne** (Quarantäneliste) | Die gleiche Art Eintrag in einer zweiten Adressliste, die Sie für die Quarantäne angelegt haben. Entfernt die offenen Verbindungen des Geräts. | Es legt **überhaupt keine Regel** an und nie eine Erlaubnisregel. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Firewallregeln, die diese Liste verwenden (DHCP, DNS, NTP, ein Remediation-Server). DENIS prüft sie nicht. |
| **Datenfluss sperren** (Drop-Regel) | Eine Filterregel `chain=forward action=drop` für genau einen Quellhost, Zielhost, ein Protokoll und einen Port, oben in der Filtertabelle (über jeder Fasttrack-Regel), ihr Kommentar `denis-<tag>-<id> DENIS managed; owner <tag>; ...`; die offenen Verbindungen des Datenflusses werden entfernt. | Nur mit dem Schalter je Instanz *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. Nur Drop: Kein Codepfad baut eine Accept-, Fasttrack- oder andere Regel. Nie ein Netzwerk, eine Liste oder ein Name. Nie die Ketten `input` oder `output`, sodass die eigene Verwaltung des Routers nicht abgeschnitten werden kann. |
| **Port deaktivieren** (Ethernet) | `PATCH interface/ethernet/<id>` mit `disabled=true` für einen Ethernet-Port, nach der eingetippten Bestätigung seines Namens; aufgehoben mit `disabled=false`. | Nie ein Uplink, ein Trunk, ein Mitglied einer Link Aggregation, ein gerouteter Port, der Port, über den DENIS erreicht wird, der Port des Gateways oder eine Verbindung zu anderer Netzwerkausrüstung (siehe unten). Kann DENIS es nicht feststellen, lehnt es ab. Nie ein Port mit einem [„Hands off“-Gerät](../enforcement.md#hands-off-geräte) dahinter: DENIS liest die Geräte aus der Bridge-Host-Tabelle (`interface/bridge/host`). |
| **Sitzungen beenden** (Verbindungen entfernen) | Entfernt die Einträge einer Adresse aus der Verbindungstabelle, höchstens eine Minute lang. Sind dann noch welche da, ist die Aktion „Nicht bestätigt“ und sagt, wie viele. | Es kann nicht rückgängig gemacht werden. Das Gerät kann sofort neue Verbindungen öffnen. Nie die eigenen Adressen des Routers. |
| **WLAN-Client per MAC sperren** (`block_client_mac`) | Ein Eintrag in der WLAN-Zugriffsliste des Routers, der die MAC-Adresse des Clients ablehnt, an erster Stelle in der Liste, sein Kommentar beginnt mit `denis-<tag>-<id>`; dann wird die Zeile des Clients aus der Registrierungstabelle entfernt, sodass er getrennt wird. | Es bearbeitet nie einen anderen Eintrag. Nur WLAN-Clients; ein kabelgebundenes Gerät, ein CAPsMAN-Access-Point, ein Nachbar und der Router selbst werden abgelehnt. Siehe *WLAN* unten. |
| **WLAN-Client trennen** (`disconnect_client`) | Entfernt die Zeile des Clients aus der WLAN-Registrierungstabelle. | Sperrt nichts: Der Client kann sich sofort wieder verbinden. |
| In Quarantäne-VLAN verschieben | In dieser Version nicht gebaut. | |

Jedes Objekt, das DENIS auf dem neuen Weg anlegt, trägt `denis-<tag>-<id> DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in seinem Kommentar (RouterOS hat für eine Regel oder einen Listeneintrag kein Namensfeld, daher ist der Kommentar der Name). Text, den Sie als Begründung eingetippt haben, wird nie an den Router gesendet. DENIS löscht nur Objekte, deren Kommentar mit seinem eigenen Namen und Eigentümer-Tag beginnt. Ein Objekt mit einem Namen im DENIS-Stil, das die Markierung nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt.

### Die fünf Aktionen des Dialogs Reagieren in einfachen Worten

Der Dialog benennt eine Aktion danach, was sie mit dem Gerät tut, und dann danach, wie der Konnektor es tut. Unter *Gerät blockieren* bietet ein MikroTik *Zur Block-Adressliste hinzufügen* (kabelgebundenes oder beliebiges Gerät hinter dem Router) oder *WLAN-Client per MAC-Adresse sperren* (ein WLAN-Client); unter *Seine Sitzungen beenden* bietet er *Offene Verbindungen des Geräts entfernen* oder *WLAN-Client trennen*. Die Quarantäne hat einen Weg. Die Befehle unten sind RouterOS-Terminalbefehle, um das Ergebnis auf dem Router anzusehen; sie lesen nur.

| Im Dialog | Was es bedeutet | Was DENIS auf dem Router tut | Wie Sie es sehen | Was es nicht tut |
|---|---|---|---|---|
| **Gerät blockieren: Zur Block-Adressliste hinzufügen** | Das Gerät kann **durch diesen Router** nichts mehr senden oder empfangen, bis aufgehoben wird oder die Zeit endet. | Fügt die Adresse des Geräts der Adressliste `denis-blocked` hinzu (Kommentar `denis-<tag>-<id> DENIS managed; ...`), stellt sicher, dass seine zwei Drop-Regeln existieren (Quelle in der Liste, Ziel in der Liste, oben in der Kette `forward`, vor Fasttrack), und entfernt die offenen Verbindungen des Geräts. Auf echter Ausrüstung verifiziert. | `/ip firewall address-list print where list=denis-blocked` und `/ip firewall filter print where comment~"DENIS managed"` | Nur eine Adresse (der Plan listet auf, was nicht abgedeckt ist: eine andere Adresse, IPv6, ein anderes Netzwerk). Datenverkehr, der die Kette forward des Routers nicht durchläuft (zwei Geräte an einem Switch oder einer Bridge, per Hardware ausgelagerter Datenverkehr), wird nicht gestoppt. Die zwei Drop-Regeln bleiben nach dem Aufheben. |
| **Gerät blockieren: WLAN-Client per MAC-Adresse sperren** | Der WLAN-Client kann sich nicht mehr mit dem WLAN verbinden, welche Adresse er auch verwendet, und wird jetzt getrennt. | Fügt der WLAN-Zugriffsliste des Routers einen Eintrag hinzu (`reject`, an erster Stelle in der Liste, markiert mit `denis-<tag>-<id>`) und entfernt dann den Client aus der Registrierungstabelle. Auf dem neuen `wifi`-Stack mit einem Access Point unter einem CAPsMAN-Manager verifiziert. | `/interface/wifi/access-list print where comment~"denis-"` und `/interface/wifi/registration-table print` | Kabelgebundene Geräte und die eigenen Schnittstellen des Routers werden abgelehnt. Ein Telefon mit einer privaten (zufälligen) MAC kann sich unter einer anderen Adresse wieder verbinden (der Plan warnt). Altes `wireless` und altes CAPsMAN werden nicht unterstützt. |
| **Seine Sitzungen beenden: Offene Verbindungen des Geräts entfernen** | Jede Verbindung, die der Router für die Adresse verfolgt, wird jetzt getrennt. Das Gerät ist nicht gesperrt und kann sofort neue öffnen. | Entfernt die Einträge der Adresse aus der Verbindungstabelle (Quelle, Ziel und die Antwortseite). Auf echter Ausrüstung verifiziert, mit ausgeschaltetem Loose TCP Tracking und einer Drop-invalid-Regel (der Plan warnt, wenn sie fehlen). | `/ip firewall connection print where src-address=<address>` vorher und nachher | Es kann nicht rückgängig gemacht werden und sperrt nichts. Ein laufender TCP-Datenstrom wird nur dann wirklich getrennt, wenn der Router ungültige Pakete verwirft (siehe *Sitzungen beenden: was der Router haben muss*). |
| **Seine Sitzungen beenden: WLAN-Client trennen** | Der WLAN-Client wird jetzt vom Access Point geworfen. | Entfernt die Zeile des Clients aus der WLAN-Registrierungstabelle. Auf dem neuen `wifi`-Stack mit CAPsMAN verifiziert. | `/interface/wifi/registration-table print` | Sperrt nichts: Viele Geräte verbinden sich sofort wieder, was normal und kein Fehler ist. |
| **Gerät in Quarantäne setzen** | Das Gerät kommt in die Quarantäne-Adressliste. Was das bedeutet, ist **Ihre** Firewallregel: Üblicherweise wird alles außer DHCP, DNS, NTP und einem Remediation-Server verworfen. | Fügt die Adresse der Adressliste hinzu, die Sie für die Quarantäne benannt haben (Standard `denis-quarantine`), und entfernt seine offenen Verbindungen. Es legt **keine Regel** an. Auf echter Ausrüstung mit einer von Hand angelegten Drop-Regel vor Fasttrack verifiziert. | `/ip firewall address-list print where list=denis-quarantine` und `/ip firewall filter print where src-address-list=denis-quarantine` | Ohne Ihre Regel tut der Listeneintrag nichts. Die Regel muss vor der Fasttrack-Regel stehen, sonst werden Verbindungen, die schon offen waren, nicht getrennt. DENIS prüft Ihre Regeln nicht. |

Jede Aktion endet mit dem Zurücklesen des Routers. *Aufheben*, das Ende der Zeit und der Ablaufjob entfernen nur Objekte, deren Kommentar die eigene Markierung von DENIS für diese Aktion trägt, und fassen nie einen anderen Eintrag an, auch keinen mit einem DENIS-ähnlichen Namen. Eine Sperre, die Sie auf dem Router von Hand entfernt haben, wird vom nächsten vollständigen Zurücklesen als *Außerhalb von DENIS geändert* gemeldet (nach einem Neustart erfolgt dieses Lesen zwei Minuten später, dann stündlich).

## Domain sperren (4.5, Experimentell)

Belegkennzeichnungen für diesen Abschnitt: **dokumentiert** (in den veröffentlichten Seiten des Herstellers), **beste Vermutung** (aus dem Produkt oder dem Code anderer, nicht in einer veröffentlichten Seite geprüft), **verifiziert** (auf echter Ausrüstung ausprobiert, mit Datum). **Nichts in diesem Abschnitt ist verifiziert**; er wurde nur gegen das nachgebildete Gerät von DENIS gebaut und ausprobiert, daher ist die Aktion Experimentell und braucht beide Laborschalter.

**Was DENIS schreibt** (Methode `dns_static`): einen statischen DNS-Eintrag (`ip/dns/static`) für den Namen mit `type=FWD`, `forward-to` = der erste DNS-Server, den der Router verwendet, `match-subdomain=yes` bei *und darunter*, `address-list` = **die eigene Namensliste von DENIS** `<block list>-names` (nie die Liste der Host-Sperre, deren zwei Regeln beide Richtungen verwerfen), sein Kommentar `denis-<tag>-<id> DENIS managed; owner <tag>; ...`. Die erste Namenssperre legt außerdem die Kette von DENIS mit demselben Namen an: einen Sprung oben in der Kette forward für Datenverkehr **zu** einer Adresse in der Namensliste (`dst-address-list`), dann in der Kette je eine `return`-Regel pro Adresse, die nie verworfen wird (private, geteilte, Loopback-, Link-Local-, Multicast- und reservierte IPv4-Bereiche, die *geschützten Adressen* und *geschützten Netzwerke* des Konnektors, die eigenen DNS-Server des Routers und die bekannten öffentlichen Resolver), dann eine `drop`-Regel. Ein `return` geht zur Kette forward unterhalb des Sprungs zurück, sodass Ihre eigenen Regeln und die anderen Regeln von DENIS weiterhin für diesen Datenverkehr gelten. Das Aufheben löscht den Eintrag, und das Aufheben der letzten Namenssperre entfernt den Sprung und die Kette. Braucht *DENIS erlauben, Sperrregeln zu erstellen*. Ein statischer Eintrag für denselben Namen, den DENIS nicht angelegt hat, oder eine Regel in der Kette von DENIS, die DENIS nicht angelegt hat, wird nie angefasst, und die Aktion wird abgelehnt.

**Die Adressen, zu denen der Name aufgelöst wird.** Weil der Router den Namen in Adressen umsetzt, löst der Plan den Namen jetzt auf und lehnt die Sperre ab, wenn irgendeine Antwort eine Adresse ist, die DENIS nie sperrt (privat, intern oder speziell, eine geschützte Adresse, die Adresse von DENIS, der Sitzung des Administrators oder des Routers oder ein DNS-Resolver), und listet die Adressen auf. Der Plan sagt außerdem, dass sich die Adressen ändern können, nachdem die Sperre angewendet ist: Die return-Regeln oben sind es, die verhindern, dass eine spätere Antwort dieser Art verworfen wird. Seit 4.6.2 wird ein Name, den DENIS beim Planen oder Anwenden nicht auflösen kann, abgelehnt, und die stündliche Prüfung löst die Namen aktiver Namenssperren erneut auf und meldet einen, dessen Name jetzt zu einer solchen Adresse aufgelöst wird (einmal je Menge von Adressen); die Sperre bleibt wirksam, bis eine Person sie aufhebt, wer auch immer sie angelegt hat, und die `return`-Regeln verhindern unterdessen, dass eine solche Adresse verworfen wird. Das stündliche Zurücklesen beurteilt eine Namenssperre danach, was DENIS gehört: Ist der markierte statische DNS-Eintrag weg, bedeutet das, die Sperre ist weg; ein deaktivierter Eintrag, einer, der eine andere Liste speist, oder einer mit geänderter Subdomain-Einstellung wird als Abweichung gemeldet (die Sperre bleibt in Kraft, ein Hinweis sagt, was abweicht, und das Aufheben entfernt den Eintrag weiterhin). Ist die heutige Ausnahmemenge gewachsen (eine geschützte Adresse oder ein geschütztes Netzwerk hinzugefügt, die DNS-Server des Routers geändert, zum Beispiel ein neuer Resolver des Anbieters, oder ein Resolver zur Liste von DENIS hinzugefügt), meldet ein Zurücklesen die Sperre als geändert und schreibt nicht (4.6.0: eine Prüfung liest nur). Ist *DENIS erlauben, Sperrregeln zu erstellen* an, fügt die stündliche Prüfung von DENIS dann die fehlenden `return`-Regeln der Kette von DENIS als eigenen Schritt hinzu (festgehalten als `reapply`, auditiert als `nac.reapplied`; eine `return`-Regel lässt nur mehr durch, daher ist keine Person nötig), nur solange die Durchsetzung eingeschaltet ist, dieser Knoten der Leader ist und kein Update von DENIS auf Bestätigung wartet, und liest die Sperre erneut. *Jetzt prüfen* und *Von Hand gelöst* lesen nur. Eine Kette, die jemand geändert hat (eine Regel, die DENIS nicht angelegt hat, eine deaktivierte Regel, ein fehlender Sprung oder eine fehlende Drop-Regel), wird als Abweichung gemeldet: Die Aktion bleibt in Kraft, ein Hinweis sagt, was abweicht, DENIS ändert sie nicht, und das Aufheben entfernt den Eintrag weiterhin.

**Was sie tut:** jedes Gerät hinter diesem Router, das den Router als seinen DNS-Server verwendet.

**Was sie nicht tut:** Sie funktioniert nur für Namen, die der Router selbst auflöst (*IP, DNS, allow remote requests* an, und Geräte auf den Router eingestellt). Ein Gerät mit einem anderen Resolver, verschlüsseltem DNS oder einer direkten Verbindung über die Adresse wird nicht gestoppt (der Router kann den Namen nicht kennen). Die bereits gelernten Adressen bleiben in der Liste, bis ihre DNS-Lebensdauer endet, **auch nach dem Aufheben**. Nur IPv4. **Beste Vermutung, nicht in einer veröffentlichten Seite oder auf einem Router geprüft:** dass `address-list` bei einem statischen `FWD`-Eintrag in der verwendeten RouterOS-Version funktioniert und dass `match-subdomain` dafür gilt.

**Was wir ausprobiert haben:** den nachgebildeten Router in den Tests von DENIS (Eintrag und Kette angelegt und zurückgelesen, ein zweiter Name, der sich die Kette teilt, Aufheben und Entfernen der Kette mit dem letzten Namen, Entfernen verwaister Objekte, ein fremder Eintrag oder eine fremde Kettenregel abgelehnt, kein DNS-Server abgelehnt, ein Name, der zu einer privaten, geschützten oder Resolver-Adresse aufgelöst wird, abgelehnt). Nichts auf einem echten RouterOS. **Dokumentiert, nicht verifiziert:** dass eine `return`-Regel in einer angesprungenen Kette die Kette forward unterhalb des Sprungs fortsetzt (die Aktionen `jump` und `return` der RouterOS-Firewallfilter); nicht auf einem Router ausprobiert.

## Wie eine Host-Sperre funktioniert (die alte Methode, immer noch dieselbe)

Eine Sperre einer IPv4- oder IPv6-Adresse über die RouterOS-**REST-API ab 7.1** des Routers (`https://<router>/rest/...`):

1. **Stellt sicher, dass die zwei Drop-Regeln von DENIS existieren**, je Adressfamilie, und legt sie an, wenn sie fehlen: `chain=forward action=drop src-address-list=<list>` und `chain=forward action=drop dst-address-list=<list>`, jede mit dem Kommentar `DENIS managed (...)`, **vor die erste vorhandene Regel** gesetzt (oben in der Kette forward).
2. **Fügt die Adresse** der Liste hinzu. Für die alten Schaltflächen ist der Kommentar `DENIS <ledger id> <timestamp>`, für die neuen Aktionen `denis-<tag>-<id> DENIS managed; ...`.
3. **Entfernt die Verbindungen des Ziels** aus der Connection-Tracking-Tabelle (`/ip/firewall/connection` oder `/ipv6/firewall/connection`): Eine verfolgte oder per Fasttrack beschleunigte Verbindung wird von einer neuen Regel nicht erneut betrachtet. Es entfernt zuerst die per Fasttrack beschleunigten, liest die Tabelle erneut und macht weiter, bis keine mehr da ist, höchstens eine Minute lang. Bleiben welche übrig, lässt sich die Tabelle nicht lesen oder lehnt der Router die Entfernung ab, bleibt die Sperre in Kraft und kann aufgehoben werden, ist aber „Nicht bestätigt“ und sagt, warum. Die Quarantäne und die Datenflusssperre tun dasselbe mit ihren Verbindungen.
4. **Liest** den Listeneintrag und die zwei Regeln zurück. Erst dann ist die Sperre „Blockiert“; andernfalls ist sie
   „Nicht bestätigt“. Das Zurücklesen prüft außerdem, dass nichts über den zwei Regeln von DENIS den Datenverkehr der
   Adresse durchlassen kann: eine `accept`-, `fasttrack-connection`-, `jump`- oder `return`-Regel der Kette
   **forward**. Regeln der Ketten `input` und `output` zählen nicht (sie sehen nie Datenverkehr, der durch den Router
   läuft), ebenso wenig deaktivierte Regeln, die eigene dynamische Zählerregel von RouterOS oder Regeln, die verwerfen
   oder nur protokollieren. Die Standardregeln `accept in ipsec policy` und `accept out ipsec policy` zählen nur, wenn
   der Router eine IPsec-Richtlinie in Kraft hat. Steht eine solche Regel über den Regeln von DENIS, bleibt die Sperre
   „Nicht bestätigt“, und die Schritte der Aktion nennen die Regel. Die stündliche Prüfung einer Sperre und einer
   Datenflusssperre fragt den Router auch nach seinen per Fasttrack beschleunigten Verbindungen. Solange eine, die die
   Sperre stoppen sollte, noch offen ist, sagt die Aktion das und bleibt aktiv. (Beste Vermutung, nicht auf einem
   Router geprüft: dass die REST-API Verbindungen nach `fasttrack` filtert.) Eine Quarantäne wird so nicht geprüft,
   weil Ihre eigenen Regeln eine solche Verbindung erlauben können.

Ein Entsperren entfernt die Einträge von DENIS zu dieser Adresse aus der Liste und liest die Liste zurück. Wurde die eigene Drop-Regel von DENIS auf dem Router deaktiviert, wird die Sperre mit einem Satz abgelehnt, der das sagt, statt dass die Regel stillschweigend geändert wird.

### Was eine Host-Sperre abdeckt und was nicht

Die zwei Drop-Regeln stehen in der Kette `forward`, sodass die Sperre alles stoppt, was von oder zu der Adresse **durch den Router läuft**: das Internet und die anderen Netzwerke, die der Router routet (dokumentiert: der Zweck der Kette; das Internet wurde verifiziert, andere Netzwerke wurden nicht ausprobiert). Sie stoppt nicht:

* **Datenverkehr, der nicht durch den Router läuft.** Ein Gerät am selben Switch oder Access Point, im selben Netzwerk, spricht direkt mit seinen Nachbarn, daher isoliert eine Sperre über den Router es nicht von ihnen. Um ein Gerät von seinen Nachbarn abzuschneiden, setzen Sie seinen Switch-Port in Quarantäne (ein kabelgebundenes Gerät) oder verwenden Sie ein Quarantäne-VLAN, oder sperren Sie es an seinem Access Point (ein WLAN-Client: ein Access Point mit eigenem Konnektor oder der CAPsMAN-Manager).
* **Datenverkehr zum Router selbst** (DHCP, beim Router angefragtes DNS, Ping seiner Adresse). Diese Pakete gehören zur Kette `input`, die die Regeln von DENIS nie anfassen: Das Gerät behält seine Adresse und kann den Router weiterhin nach Namen fragen, aber nicht erreichen, was die Antworten nennen.
* **Die WLAN-Verbindung.** Ein Access Point hinter dem Router weiß nichts von der Sperre; das Gerät bleibt mit dem WLAN verbunden.

Am 6. November 2026 auf dem E50UG (RouterOS 7.21.4) des Eigentümers ausprobiert, mit einem Client, der über einen eigenständigen MikroTik-Access-Point (einen cAP lite) verbunden war: Sein Datenverkehr stoppte innerhalb von etwa zwei bis drei Sekunden, die Zähler der Regel `drop from list` stiegen, und das Aufheben stellte den Datenverkehr innerhalb von etwa zwei bis drei Sekunden wieder her und ließ die Liste leer zurück.

## Die Datenflussregel und wohin sie kommt

Eine Datenflusssperre schreibt eine Regel (zwei, wenn beide Richtungen gesperrt werden: Die zweite ist `denis-<tag>-<id>-r`) mit `chain=forward action=drop src-address=<src> dst-address=<dst>`, plus `protocol` und `dst-port`, wenn der Datenfluss sie hat. DENIS bittet RouterOS, sie vor die erste Regel der Filtertabelle zu setzen (`place-before`), liest die Tabelle zurück und prüft, dass keine Regel davor den Datenfluss durchlassen kann (dieselbe Prüfung wie oben für die Regeln der Host-Sperre). Ein Router, der `place-before` ignoriert, wird einmal gebeten, die Regel zu verschieben; steht die Regel dann immer noch nicht oben, entfernt DENIS sie, und die Aktion endet *failed*. Regeln an der Spitze stehen über der Standardregel `fasttrack-connection`, und das lässt die Drop-Regel Pakete von Verbindungen sehen, die zuvor per Fasttrack beschleunigt wurden. DENIS entfernt außerdem die offenen Verbindungen des Datenflusses aus der Verbindungstabelle (nur Einträge zwischen den beiden Adressen und mit diesem Protokoll und Port; eine Verbindung, die über eine Portweiterleitung hereinkam, wird an der internen Adresse und dem Port erkannt, die ihr antworten), weil eine bestehende oder per Fasttrack beschleunigte Verbindung von einer neuen Regel nicht erneut bewertet wird.

RouterOS prüft die Kette forward **nach Destination-NAT und vor Source-NAT**: Ein Ziel hinter einer Portweiterleitung wird über seine interne Adresse getroffen und eine Quelle hinter Masquerade über ihre Adresse vor der Umsetzung.

## Einen Port deaktivieren: was DENIS ablehnt

DENIS handelt nur auf einem Port, der unter *Interfaces, Ethernet* aufgeführt ist, und nur, nachdem es den Router gelesen hat. Es lehnt ab und sendet nichts, wenn der Port:

* Mitglied einer Bonding-Schnittstelle (Link Aggregation) ist;
* eine IP-Adresse trägt oder die Schnittstelle eines DHCP-Clients oder PPPoE-Clients ist (ein gerouteter Port oder Uplink);
* einen darauf gesehenen Nachbarn hat (LLDP, MNDP oder CDP: eine Verbindung zu anderer Netzwerkausrüstung);
* auf einem Bridge-VLAN getaggt ist, eine VLAN-Schnittstelle trägt oder ein Bridge-Port ist, der getaggte Frames zulässt (ein Trunk);
* der Port ist, über den DENIS erreicht wird: DENIS findet die Schnittstelle des verbundenen Netzwerks, in dem die Adresse von DENIS liegt, oder die Route dorthin, und wenn das eine Bridge ist, sucht es den DENIS-Host in der ARP-Tabelle und der Host-Tabelle der Bridge, um den genauen Port zu finden; findet es ihn nicht, wird jeder Port dieser Bridge abgelehnt;
* der Port des Standardgateways ist, auf dieselbe Weise gefunden (IPv4 und, wenn der Router das IPv6-Paket hat, IPv6);
* bereits deaktiviert ist oder nicht existiert oder dessen Name etwas anderes als Buchstaben, Ziffern, Punkte, Bindestriche und Unterstriche enthält.

Schlägt eines dieser Lesen fehl, lehnt DENIS ab („nicht feststellbar“); es nimmt nie an, dass ein Port ein einfacher Access-Port ist. Die Prüfung erfolgt, wenn Sie den Plan anfordern, und erneut direkt vor dem Schreiben. Der Portname muss in der Bestätigung eingetippt werden. Der Port bleibt in der Konfiguration des Routers deaktiviert, auch nach einem Neustart, bis er wieder aktiviert wird.

## Sitzungen beenden: was der Router haben muss

*Sitzungen beenden* entfernt die Datensätze der Adresse aus der Verbindungstabelle des Routers. Ein laufender TCP-Datenstrom wird dadurch allein nicht beendet: Solange **Loose TCP Tracking** an ist, legt RouterOS einen neuen Datensatz an, wenn das nächste Paket des Datenstroms ankommt, und ein Datenstrom, den der Router nicht mehr verfolgt, stoppt nur, wenn eine **Drop-invalid**-Regel seine Pakete verwirft. Auf einem so eingerichteten Router wurde bestätigt, dass das Entfernen der Datensätze eine bestehende SSH-Sitzung beendet (RouterOS 7.21.4, E50UG):

`/ip firewall connection tracking set loose-tcp-tracking=no`
`/ip firewall filter add chain=input action=drop connection-state=invalid place-before=0`
`/ip firewall filter add chain=forward action=drop connection-state=invalid place-before=0`

Die Standardkonfiguration von RouterOS hat die zwei Drop-invalid-Regeln bereits (*defconf: drop invalid*); ein Router, der zurückgesetzt oder ohne sie aufgebaut wurde, hat sie nicht. Seit 4.2.1 liest der Plan von *Sitzungen beenden* beide Einstellungen und zeigt eine Warnung, die Sie abhaken, wenn Loose Tracking an ist oder eine aktivierte Drop-invalid-Regel in der Kette input oder forward fehlt (die Warnung nennt, welche); kann der Router nicht gelesen werden, sagt die Warnung das, und der Plan funktioniert trotzdem. *Verbindung testen* zeigt dieselbe Warnung. Automatische Aktionen nehmen nie eine Warnung hin.

DENIS berichtet, was es getan hat: „removed N of M connection records“ in den Schritten und „no connection records for this address“ nur, wenn es keine gab. Selbst mit den obigen Einstellungen ist **Gerät blockieren der verlässliche Weg, Sitzungen zu trennen**: Es verhindert auch, dass die Adresse neue öffnet.

## Was es nicht tut

* **Keine MAC-Sperre kabelgebundener Geräte.** Die Adresslisten-Aktionen lehnen ein Ziel nur mit MAC ab. Das Sperren nach MAC auf Layer 2 (`/interface/bridge/filter`, Bridge-Hosts) ist nicht Teil dieses Konnektors. Die WLAN-Aktionen unten verwenden die MAC-Adresse, nur für WLAN-Clients.
* **Nur Datenverkehr, der die Kette `forward` des Routers durchläuft, wird gestoppt.** Zwei Geräte, die innerhalb einer Bridge oder eines Switches ohne Bridge-Firewall (`use-ip-firewall`) miteinander sprechen, erreichen sie nie, und Datenverkehr, den der Switch-Chip des Routers in Hardware weiterleitet (Hardware Offload), erreicht die CPU-Firewall überhaupt nie. Die Sperre folgt der Adresse: Ein DHCP-Lease kann die Adresse später an ein anderes Gerät vergeben, bestätigen Sie also unmittelbar vor dem Sperren, dass die Adresse noch die richtige ist.
* **Es verwaltet nicht die anderen Firewallregeln, NAT, DHCP oder Benutzer des Routers.**
* **Es legt nicht den Benutzer, die Gruppe oder das Zertifikat an** (unten) und aktiviert den Dienst `www-ssl` nicht.

## Einrichtung auf dem Router

Die Befehle sind RouterOS-CLI (Terminal in WinBox oder SSH); dasselbe lässt sich in WinBox tun. Prüfen Sie sie anhand der Dokumentation von MikroTik für Ihre RouterOS-Version, bevor Sie sich darauf verlassen.

1. **Ein Zertifikat für `www-ssl`.** RouterOS hat standardmäßig kein Zertifikat auf `www-ssl`. Erstellen Sie ein selbstsigniertes, das die Adresse nennt, mit der sich DENIS verbindet:
   `/certificate add name=denis-rest common-name=192.168.88.1 subject-alt-name=IP:192.168.88.1 days-valid=3650 key-usage=key-cert-sign,crl-sign,digital-signature,key-encipherment,tls-server`, dann `/certificate sign denis-rest`.
2. **Aktivieren Sie den Dienst** mit diesem Zertifikat, nur von DENIS aus erreichbar:
   `/ip service set www-ssl certificate=denis-rest disabled=no address=<DENIS address>/32`
   (die REST API wird auf dem Port `www-ssl` bedient, standardmäßig 443; auch das einfache `www` bedient sie, aber DENIS spricht nur HTTPS).
3. **Eine Gruppe und ein Benutzer mit geringsten Rechten.** Die Richtlinien, die DENIS braucht, sind **`read`, `write` und `rest-api`**: `read` für die Lesevorgänge, `write` für die Adressliste, die Filterregeln, die Verbindungstabelle und die Ethernet-Ports, `rest-api`, um die REST API überhaupt zu nutzen. `policy` (Benutzer- und Gruppenverwaltung) und `test`, `ssh`, `winbox` und die anderen sind nicht nötig. Dies ist der im E50UG-Test verwendete Satz. Antwortet der Router mit HTTP 403, prüfen Sie zuerst das `address=` des Benutzers; fügen Sie erst dann `api` und dann `web` einzeln hinzu und teilen Sie uns mit, welches nötig war.
   `/user group add name=denis-api policy=read,write,rest-api`
   `/user add name=denis group=denis-api password=<a long random password> address=<DENIS address>/32`
4. **Quarantäne (optional).** Legen Sie eine zweite Adressliste für die Quarantäne an (sie darf leer sein) und **eigene Firewallregeln**, die sie verwenden: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und verwerfen Sie den Rest, über den Regeln, die es sonst durchlassen würden. DENIS legt diese nie an. Tragen Sie den Namen der Liste unter *Name der Quarantäne-Adressliste* ein. Lassen Sie ihn leer, um die Quarantäne auszuschalten.
5. **In DENIS** (*Netzwerk → Ausstattung → + Connector hinzufügen… → MikroTik RouterOS (Adressliste)*): **Basis-URL** `https://<router address>` (fügen Sie `:port` hinzu, wenn Sie ihn geändert haben), **REST-API-Benutzer** und **Passwort** (versiegelt als `nac.mikrotik.password` gespeichert), der **Name der Adressliste** (Standard `denis-blocked`), nie zu sperrende Adressen und die TLS-Einstellungen unten. Verwenden Sie **Verbindung testen**: Es liest die Identität, die Version und die eigenen Adressen des Routers sowie die DENIS-Regeln und schreibt nichts.
6. **Datenflusssperren:** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Filterregeln auf diesem Router schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Datenflussregel an. Das Einschalten braucht erneut Ihr Passwort und wird ins Audit-Protokoll geschrieben. Eine falsche Drop-Regel kann Datenverkehr abschneiden.
7. **Einen Port deaktivieren:** Verwenden Sie als Gerätenamen eines Ports den Namen dieses Konnektors (oder die Identität des Routers) und den Namen des Ports, zum Beispiel `ether3`.

## TLS

RouterOS wird mit selbstsignierten Zertifikaten ausgeliefert, daher bietet DENIS zwei Wege:

* **Gepinntes Zertifikat (empfohlen).** Lassen Sie *TLS-Zertifikat prüfen* angekreuzt und fügen Sie das Zertifikat des Routers (PEM) in *Gepinntes Router-Zertifikat* ein. Exportieren Sie es auf dem Router mit `/certificate export-certificate denis-rest type=pem` (es erzeugt `cert_export_denis-rest.crt` unter *Files*) und öffnen Sie diese Datei als Text. Mit einem Pin vertraut DENIS **nur** diesem Zertifikat. Das Zertifikat muss die Adresse in der Basis-URL nennen (`subject-alt-name=IP:...` oben), sonst wird die Verbindung abgelehnt.
* **Prüfung aus.** Entfernen Sie für ein Labor den Haken bei *TLS-Zertifikat prüfen*. Die Verbindung ist verschlüsselt, aber nicht authentifiziert.

Das Ändern der Basis-URL, der TLS-Einstellungen oder des gepinnten Zertifikats bei beibehaltenem gespeichertem Passwort braucht Ihr DENIS-Passwort (dieselbe Regel wie für jeden Konnektor).

## Zugangsdaten

Ein Benutzername (normale Konfiguration) und ein Passwort (`nac.mikrotik.password`), bei jeder Anfrage als HTTP-Basic-Authentifizierung gesendet. Das Passwort wird nie protokolliert, auditiert oder zurückgegeben.

## Was DENIS festhält

Die Journalzeile wird geschrieben, bevor sich etwas ändert (`unconfirmed`), der Audit-Eintrag, bevor der Konnektor angefasst wird, und der Audit-Eintrag des Ergebnisses trägt die Identität und die RouterOS-Version des Routers. Jeder Schritt einer Aktion (Regel angelegt, Regel verschoben, Prüfung an der Spitze, Verbindungen entfernt, Port deaktiviert) wird mit seinem Ergebnis festgehalten. Ein Schreiben, dessen Antwort verloren ging (ein Zeitablauf, ein Reset, ein 5xx), wird zurückgelesen und als `unconfirmed` festgehalten, wenn das Zurücklesen widerspricht; eine eindeutige Ablehnung (ein 4xx) nach einem früheren Schritt wird kompensiert (die früheren Schritte werden rückgängig gemacht), und die Aktion endet *failed* oder *partial* und noch aufhebbar, wenn auch das Rückgängigmachen abgelehnt wird.

## Für diesen Konnektor spezifische Ablehnungen

Die **eigenen Adressen** des Routers (IPv4 aus `/ip/address`, IPv6 aus `/ipv6/address`; können sie nicht gelesen werden, wird die Sperre abgelehnt), auch für eine Datenflusssperre, ein Ende des Datenflusses und das Beenden von Sitzungen; die Adresse in der Basis-URL, wenn sie eine wörtliche IP ist, die Adresse, von der DENIS selbst in Richtung Router sendet, die Liste *Diese IP-Adressen nie blockieren*, ein RouterOS älter als 7.1 (keine REST API), eine deaktivierte oder ungültige Drop-Regel von DENIS und ein Listeneintrag für die Adresse, den DENIS nicht angelegt hat.

## Wenn sich eine Sperre auf dem Router ändert (4.5)

Die stündliche Prüfung und **Prüfen** unterscheiden eine Sperre, die weg ist, von einer, die nur geschwächt ist. *Weg* (als außerhalb von DENIS
entfernt geschlossen) nur, wenn das eigene Objekt von DENIS nicht mehr da ist: der markierte Adresslisteneintrag, die Drop-Regel(n) einer
Datenflusssperre, der markierte Eintrag der WLAN-Zugriffsliste. Ist das Objekt noch da, aber nicht mehr wirksam, bleibt die Aktion
mit einem Hinweis in Kraft, und ihr Aufheben entfernt das Objekt weiterhin:

* eine Host-Sperre, deren Eintrag in der Liste steht, während eine der zwei Drop-Regeln von DENIS fehlt oder deaktiviert ist;
* eine Datenflusssperre, deren Regel nicht mehr an erster Stelle der Kette forward steht, geändert oder deaktiviert wurde oder von deren zwei
  Richtungen nur eine übrig ist;
* eine WLAN-Sperre, deren Client wieder verbunden ist (ein Eintrag über dem von DENIS oder ein anderer WLAN-Stack lässt ihn herein) oder deren
  Eintrag deaktiviert wurde.
* eine Namenssperre, deren statischer DNS-Eintrag deaktiviert, in eine andere Adressliste verschoben wurde oder deren Subdomain-Einstellung
  geändert wurde (der Eintrag ist noch da, das Aufheben entfernt ihn also weiterhin).

Bevor DENIS seine zwei Drop-Regeln erneut anlegt (weil jemand sie gelöscht hat), entfernt es die Einträge in der Liste, die
seine Markierung tragen und deren Journalzeile gelesen ist und beendet wurde (ein Eintrag, dessen Zeile fehlt, nicht gelesen werden kann oder dessen Name
keine Aktions-ID trägt, bleibt stehen): Eine neu angelegte Regel würde sie erneut sperren, ohne eine Aktion, die sie beendet.
Jedes Schreiben auf einen Router hält diesen Router, sodass sich zwei Aktionen an der gemeinsamen Kette, den Regeln oder der Reihenfolge der
Zugriffsliste nie verschränken; eine zweite Kopie der Drop-Regel von DENIS in der Namenskette ist seine eigene, und die nächste Namenssperre entfernt sie. Ein
aufgehobener Port wird über die bei der Sperre festgehaltene Schnittstellen-ID gefunden, sodass auch nach einem umbenannten Router, Konnektor oder Port
wieder aktiviert wird. Das Aufheben
einer WLAN-Sperre liest ebenfalls die bei der Sperre festgehaltene Zugriffsliste, und eine Zugriffsliste, die es nicht lesen kann, stoppt das Aufheben,
ohne dass etwas geändert wird (nur ein Menü, das der Router nicht mehr hat, zählt als weg). Eine Datenflussregel unter dem Namen von DENIS, deren Kommentar
die Markierung von DENIS verloren hat, wird nicht entfernt: Das Aufheben sagt das; entfernen Sie sie von Hand und markieren Sie die Aktion als gelöst.

## Alles von Hand entfernen

* Einträge: `/ip firewall address-list remove [find comment~"^DENIS"]` und `... [find comment~"^denis-"]` (und `/ipv6 firewall address-list ...`).
* Regeln: `/ip firewall filter remove [find comment~"^DENIS managed"]` und `... [find comment~"^denis-"]` (und `/ipv6 firewall filter ...`).
* Ein Port: `/interface ethernet enable ether3`.
* WLAN-Einträge: `/interface wifi access-list remove [find comment~"^denis-"]`, `/interface wireless access-list remove [find comment~"^denis-"]` und `/caps-man access-list remove [find comment~"^denis-"]`.

## Verifiziert und nicht verifiziert

* **Auf einem echten E50UG (RouterOS 7.21.4), 6. November 2026, für einen Client hinter einem Access Point:** Gerät blockieren über die Adressliste stoppte den Datenverkehr eines iPhones, das mit einem eigenständigen, per Kabel an das LAN des Routers angeschlossenen MikroTik-Access-Point (cAP lite) verbunden war, innerhalb von etwa zwei bis drei Sekunden, die Zähler der Drop-Regel stiegen, und das Aufheben stellte den Datenverkehr innerhalb von etwa zwei bis drei Sekunden wieder her und ließ die Liste leer zurück (siehe *Was eine Host-Sperre abdeckt*).
* **Auf einem echten E50UG (RouterOS 7.21.4):** Datenfluss sperren (Drop-Regel an der Spitze, Datenverkehr gesperrt, Zähler bestätigen die Verwerfungen,
  der Ablauf entfernte die Regel und stellte den Datenverkehr wieder her); Gerät blockieren (wirksam, Regeln vor Fasttrack, Tausende Pakete
  verworfen, der Ablauf stellte den Client wieder her und ließ die Liste leer; das Zurücklesen wurde als fehlgeschlagen gemeldet, siehe oben);
  Quarantäne nach Adresse mit einer von Hand angelegten Regel vor Fasttrack (wirksam mit Zurücklesen, manuelles Aufheben stellte sofort wieder her,
  Verlängern funktionierte, eine wiederholte Quarantäne als Konflikt abgelehnt, Ablauf); der Schalter *DENIS erlauben,
  Sperrregeln zu erstellen* wird vom Server durchgesetzt. Am 21. Oktober 2026, mit dem korrigierten
  Zurücklesen: Gerät blockieren bestätigt und aufgehoben, und Sitzungen beenden (eine offene SSH-Sitzung wurde getrennt, mit den Voraussetzungen, die
  der Plan nennt). **Noch nicht getan:** einen Port deaktivieren, verlorene Antworten, ein Neustart, eine gleichzeitige Änderung, ein Halten über 24 Stunden, wiederholte Zyklen. Ergebnis: Gerät blockieren, Datenflusssperre, Quarantäne nach
  Adresse und Sitzungen beenden sind validiert; Port deaktivieren und die Domainsperre nicht.
* **In den eigenen Tests von DENIS, gegen einen nachgebildeten RouterOS-REST-Server über TLS:** die Anfragefolge, die Form der Regeln (nur forward, nur Drop, Spitze der Kette, einmal angelegt), die Kommentare von Eintrag und Regel, ein idempotentes zweites Sperren, das Entfernen von Verbindungen für alle vier Adressfelder und nur für die eigenen Verbindungen eines Datenflusses, das Entsperren, das die Regeln der Host-Sperre stehen lässt, die Quarantäne, die keine Regel schreibt, die Positionsprüfung und der Ausweichweg über das Verschieben, das Entfernen einer Regel, die nicht an die Spitze gesetzt werden kann, ein fremdes Objekt unter einem DENIS-Namen, das abgelehnt und nie angefasst wird, ein abgelehntes Schreiben nach früheren Schritten (kompensiert oder partial), eine verlorene Antwort (zurückgelesen, aufhebbar), die Ablehnungen beim Port eine nach der anderen, der eingetippte Portname, das Deaktivieren und Aktivieren eines Ports, die Ablehnung der eigenen Adressen des Routers, das gepinnte Zertifikat, Fehler bei Authentifizierung und Berechtigung, 4xx, 5xx und Zeitabläufe, IPv6-Pfade, verwaiste Objekte, nach Markierung gefunden und nur entfernt, wenn sie sie tragen.

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* **`place-before` in einem REST-`PUT`** an `ip/firewall/filter` setzt die Regel vor die angegebene Regel. Tut es das nicht, versucht DENIS `POST ip/firewall/filter/move` mit `numbers` und `destination` und prüft erneut.
* **Hardware Offload und Fasttrack.** Datenverkehr, den ein Switch-Chip in Hardware weiterleitet, und per Fasttrack beschleunigte Verbindungen können die CPU-Firewall umgehen; DENIS entfernt verfolgte Verbindungen, kann aber einen hardwareweitergeleiteten Datenfluss zwischen zwei Ports einer Bridge nicht stoppen.
* `PATCH interface/ethernet/<id>` mit `disabled=true` (und `false`) deaktiviert und aktiviert den Port, und `disabled` wird als `true` oder `false` zurückgelesen.
* Ein `GET` mit `name=`, `interface=`, `address=` oder `mac-address=` filtert die Zeilen.
* `ip/neighbor` listet LLDP-, MNDP- und CDP-Nachbarn mit der Schnittstelle auf, auf der sie gesehen wurden, und ein Nachbar eines gewöhnlichen Hosts (keine Netzwerkausrüstung) kann einen Port wie Infrastruktur aussehen lassen; DENIS lehnt dann ab, nie umgekehrt.
* Zeilen von `ip/route` tragen `immediate-gw` (`<address>%<interface>` oder einen Schnittstellennamen) und `dst-address`, und `active=true` wählt die aktiven aus.
* `interface/bridge/host` listet den Port, auf dem eine MAC-Adresse gelernt wurde, in `on-interface`, und die IPv6-Nachbartabelle ist `ipv6/neighbor`.
* RouterOS nimmt die Abfrage `.proplist` und das zeichenkettenwertige JSON an, das der Code liest, und ein 404 bei einem Löschen bedeutet, dass das Objekt bereits weg ist.
* Das Kommentarfeld nimmt die Markierung von 255 Zeichen an.

## Grenzen

* Die Port-Klassifizierung liest IPv4-Routen und -Adressen immer, IPv6 nur, wenn der Router das IPv6-Paket hat. Ein Router, dessen einziger Weg nach außen etwas ist, das DENIS nicht auflösen kann, wird für jeden Port abgelehnt, der auf dem Pfad liegen könnte.
* Das Verschieben in ein Access-VLAN ist nicht gebaut.
* IPv4 und IPv6 werden für Host-Sperren, Quarantäne, Datenflusssperren und das Beenden von Sitzungen unterstützt.

## WLAN: Clients, Access Points, Sperren und Trennen

Seit 4.4 kann der Konnektor die WLAN-Clients und Access Points eines RouterOS-Routers lesen und einen WLAN-Client sperren oder trennen. Die Sperre per MAC, ihr Aufheben und das Trennen sind auf dem neuen `wifi`-Stack mit einem Access Point unter einem CAPsMAN-Manager **verifiziert** (4.5) und brauchen keinen Laborschalter. Auf dem alten Stack werden sie abgelehnt, sofern nicht beide Laborschalter (*Experimentelle Konnektoren erlauben (Laborbetrieb)* und *Experimentelle Aktionen erlauben (Laborbetrieb)* unter *Einstellungen → Reaktionsrichtlinie*) an sind. Das Lesen ist *Experimentell* und hinter einem eigenen Haken. Wo diese Seite „dokumentiert“ sagt, ist die Quelle die Hilfeseiten von MikroTik (Seiten RouterOS WiFi, REST API und CAPsMAN); wo sie „angenommen“ sagt, stammt der Punkt aus den Konsolenbefehlen oder aus Forenantworten und muss auf einem Router geprüft werden.

### Die zwei WLAN-Stacks

RouterOS 7 hat zwei WLAN-Stacks. DENIS unterstützt das neue Paket `wifi` (das auf aktuellen MikroTik-Access-Points ausgeliefert wird und als einziges auf echter Ausrüstung ausprobiert wurde). Das alte Paket `wireless` und das alte CAPsMAN werden **nicht unterstützt**: Der Code dafür existiert und wurde nur gegen einen nachgebildeten Router getestet, er funktioniert vielleicht oder nicht, und er wird nicht als unterstützte Art angeboten, DENIS zu betreiben. Seit 4.5 lehnt der Plan eine Sperre oder ein Trennen eines Clients, den DENIS auf dem alten Stack findet, ab, sofern nicht beide Laborschalter an sind. Die Tabelle listet auf, was jeder Stack verwendet:

| | Neues Paket `wifi` | Altes Paket `wireless` |
|---|---|---|
| Schnittstellen | `/interface/wifi` | `/interface/wireless` |
| Registrierte Clients | `/interface/wifi/registration-table` (dokumentiert: `mac-address`, `interface`, `ssid`, `signal`, `uptime`, `tx-rate`, `rx-rate`) | `/interface/wireless/registration-table` (angenommen, dieselben Felder zu tragen; das Signal kann als `-62dBm@5GHz` geschrieben sein) |
| Zugriffsliste | `/interface/wifi/access-list`, `action=reject` (dokumentiert: `accept`, `reject`, `query-radius`; die erste passende Regel gewinnt; es gibt kein implizites reject) | `/interface/wireless/access-list`, `authentication=no` und `forwarding=no` (aus Forenantworten, gültig, solange die Schnittstelle `default-authentication=yes` hat) |
| CAPsMAN | Im selben Paket: `/interface/wifi/capsman/remote-cap` (dokumentiert: `identity`, `base-mac`, `address`, `board-name`) | Altes CAPsMAN: `/caps-man/remote-cap`, `/caps-man/registration-table`, `/caps-man/access-list` (dokumentiert: `accept`, `reject`, `query-radius`) |
| Paketnamen, nach denen DENIS sucht | `wifi-qcom`, `wifi-qcom-ac`, `wifiwave2` (angenommen) | `wireless` |

DENIS findet über `/system/package` heraus, welchen Stack der Router hat (ein deaktiviertes Paket zählt nicht). Ein Router kann beide haben. Kann die Paketliste nicht gelesen werden, versucht das Lesen beide und ignoriert den fehlenden; die Aktionen lehnen ab, weil sie wissen müssen, wo der Client ist.

### Viele Access Points: CAPsMAN verwenden, ein Konnektor

Wenn Sie viele MikroTik-Access-Points betreiben, ist der Weg, sie mit **einem** Konnektor abzudecken, CAPsMAN: Die Access Points (CAPs) werden von einem Router (dem Manager) verwaltet, und DENIS liest und handelt über den Konnektor dieses Managers. Ein CAP braucht keinen eigenen Konnektor.

* **Altes CAPsMAN** (`/caps-man`) verwaltet Access Points, die das Paket `wireless` ausführen. **Neues CAPsMAN** (`/interface/wifi/capsman`) verwaltet Access Points, die das Paket `wifi` ausführen (`wifi-qcom`, `wifi-qcom-ac`; `wifiwave2` vor RouterOS 7.13). Dokumentiert: Das Handbuch von MikroTik zum neuen CAPsMAN deckt die Pakete `wifi-qcom` und `wifi-qcom-ac` ab, und das Paket `wireless` kann nicht zusammen mit `wifi-qcom` auf einem Router laufen (help.mikrotik.com, Seiten WiFi und Packages).
* **Welches Paket der Manager-Router selbst braucht**: im Labor auf einem hEX (E50UG, RouterOS 7.21.4) ausprobiert, dessen einziges Paket `routeros` ist: Das Menü `/interface/wifi/capsman` ist vorhanden, und ein hAP ax lite (RouterOS 7.20.8) ist ihm als CAP beigetreten, wurde provisioniert, und ein Telefon verband sich darüber und bekam eine Adresse aus dem Netzwerk des Managers. Seit 4.4.3 sucht DENIS auch dann nach dem Menü `/interface/wifi`, wenn kein WLAN-Paket genannt ist, sodass ein solcher Manager nicht als „no Wi-Fi package“ gemeldet wird. Die Sperre per MAC, ihr Aufheben und das Trennen eines Clients, der an einem CAP des neuen Pakets hängt, funktionieren über die Zugriffsliste und die Registrierungstabelle des Managers: mit einem Access Point unter dem Manager verifiziert (4.5); eine Einrichtung mit mehreren Access Points wurde nicht ausprobiert.
* **Das neue CAPsMAN einrichten** (Schritte, die im Labor funktionierten, Manager mit RouterOS 7.21.4, CAP hAP ax lite): auf dem Manager `/interface/wifi/capsman set enabled=yes interfaces=bridge`, ein `security`-Profil, eine `configuration` mit SSID, `security` und `datapath.bridge=bridge` und eine `provisioning`-Regel mit `action=create-dynamic-enabled`; auf dem CAP `/interface/wifi/cap set enabled=yes discovery-interfaces=bridge` und `/interface/wifi set wifi1 configuration.manager=capsman` (ein CAP, der noch die lokale Konfiguration von *Quick Set > Home AP* hat, behält seine SSID und wird nicht übernommen); wenn das Funkmodul auf dem Manager erscheint (`/interface/wifi/radio print`), aber keine SSID gesendet wird, `/interface/wifi/radio provision 0`. Im Labor wurde die WLAN-Schnittstelle des CAP nicht durch `datapath.bridge` in dessen Bridge aufgenommen, und Clients bekamen keine Adresse, bis auf dem CAP `/interface/bridge/port add bridge=bridge interface=wifi1` hinzugefügt wurde; prüfen Sie dort `/interface/bridge/port print`.
* Ein **eigenständiger** Access Point (RouterOS mit eigenem Funkmodul, nicht unter CAPsMAN) braucht vorerst einen eigenen Konnektor. Jeder ist ein normaler Konnektor mit demselben REST-Benutzer. Einen Sammelweg, sie hinzuzufügen, gibt es noch nicht.
* Ein Router **ohne WLAN-Paket** (zum Beispiel ein hEX) hat keinen eigenen WLAN-Client. Sobald DENIS ihn gelesen und das festgestellt hat, führt *Reagieren* *WLAN-Client per MAC sperren* und *WLAN-Client trennen* dieses Konnektors unter „not available“ mit dem Grund „no Wi-Fi package“ auf und wählt sie nie vor. Vor dem ersten Lesen ist nichts bekannt, und die Optionen erscheinen wie gewohnt; der Plan lehnt dennoch mit demselben Satz ab.

### Die Clients und Access Points lesen

Kreuzen Sie im Formular des Konnektors *WLAN-Clients und Access Points dieses Routers lesen (nur lesend, Experimentell)* an (bei einem vor 4.4 angelegten Konnektor ist es aus, bei einem neuen an). DENIS liest dann alle 120 Sekunden, nur mit `GET`-Anfragen, mit demselben Benutzer und Passwort wie die anderen Aktionen. Es listet auf:

* **Clients:** MAC-Adresse, IP-Adresse (aus der ARP-Tabelle und den DHCP-Leases des Routers, wenn er sie hat), Hostname (der Lease), SSID, Signal, die WLAN-Schnittstelle und der Access Point (der Router selbst oder der CAP). Kabelgebundene Clients werden nicht aufgeführt, und nichts wird erfunden: Ein Feld, das der Router nicht geliefert hat, bleibt leer.
* **Access Points:** die CAPs des CAPsMAN (Identität, Basis-MAC, Adresse, Board), die unter dem Router hängen, der sie verwaltet; und, wenn der Router Funkmodule und keine CAPs hat, der Router selbst als Access Point. Ein eigenständiger Access Point hängt am Nachbarn aus `/ip/neighbor` (ein Switch oder Router mit einer MAC-Adresse), wenn genau ein solcher Nachbar an einem Port gesehen wird, der keine WLAN-Schnittstelle ist; bei keinem oder mehreren wird kein übergeordnetes Gerät gezeichnet.
* An welchem CAP ein Client des neuen CAPsMAN hängt, wird aus dem `radio-name` der Zeile oder aus der Funk-MAC seiner Schnittstelle gegen die Basis-MAC des CAP (die ersten fünf Oktette) angenommen; ein Client, den DENIS nicht zuordnen kann, wird am Router gezeigt.

Das Lesen braucht die Richtlinie `read` für den Benutzer. Die Daten verwenden dieselben Verbindungseinstellungen (Zertifikats-Pin oder *TLS prüfen*) wie die Aktionen. Das Lesen ist begrenzt: höchstens 5000 Clients und 1000 Access Points, ein Zeitlimit je Lesen, ein Größenlimit je Antwort, und aus einem unvollständigen Lesen wird nie geschlossen, dass ein Client weg ist.

### Einen WLAN-Client per MAC sperren

1. DENIS findet den Client in den Registrierungstabellen (die eigenen Funkmodule des Routers und, über CAPsMAN, seine CAPs). Eine Anfrage nur mit IP wird über die ARP-Tabelle und die DHCP-Leases nur dann in eine MAC aufgelöst, wenn genau eine MAC gefunden wird; sonst wird sie abgelehnt.
2. Es fügt der Zugriffsliste, die für den Client gilt, einen Eintrag als ersten Eintrag hinzu (`place-before` den ersten Eintrag; das ist für Firewallregeln dokumentiert und für Zugriffslisten angenommen): neuer Stack und altes CAPsMAN `action=reject`, alte lokale Funkmodule `authentication=no forwarding=no`. Der Kommentar beginnt mit `denis-<tag>-<id> DENIS managed; owner <tag>; ...`, wie bei den Adresslisteneinträgen. DENIS prüft, dass der Eintrag an erster Stelle steht; hat der Router `place-before` ignoriert, wird ein Verschieben versucht (`POST .../move`, angenommen); steht der Eintrag immer noch nicht an erster Stelle, wird er entfernt, und die Aktion schlägt fehl.
3. Es entfernt die Zeile des Clients aus der Registrierungstabelle, sodass der Client getrennt wird (dokumentiert). Ein neuer Eintrag allein trennt eine bereits verbundene Station nicht, deshalb ist dieser Schritt Teil der Sperre.
4. **Zurücklesen:** Der Eintrag steht in der Liste, und die MAC ist nicht mehr in den Registrierungstabellen. **Aufheben** (oder das Ende der Zeit) entfernt nur die Einträge, die die Markierung von DENIS für diese Aktion tragen; jeder andere Eintrag, auch einer mit DENIS-ähnlichem Namen, bleibt in Ruhe.

Der reject-Eintrag wirkt immer: Der neue Stack hat keine implizite reject-Regel, die erste passende Regel gewinnt, und DENIS setzt seinen Eintrag an die erste Stelle. Wird die Aktion des Eintrags später geändert oder ein Eintrag darüber gesetzt, der den Client hereinlassen kann, sagt die Prüfung, dass die Sperre geschwächt ist (4.10.1); das Aufheben entfernt den Eintrag trotzdem. Hat die Zugriffsliste bereits irgendeinen Eintrag für diese MAC, den DENIS nicht angelegt hat, wird der Plan abgelehnt. Ein Telefon mit einer privaten (zufälligen) MAC-Adresse bekommt eine Warnung, die Sie abhaken: Es kann sich mit einer anderen Adresse wieder verbinden.

**Abgelehnt** (der Plan sagt warum, und nichts wird geschrieben): eine MAC auf der Liste *Diese MAC-Adressen nie sperren (WLAN-Clients)* des Konnektors, eine der eigenen Schnittstellen des Routers, ein CAPsMAN-Access-Point oder ein Nachbar, den der Router sieht, ein Client mit einer Adresse von DENIS oder des Routers, eine MAC, die kein verbundener WLAN-Client ist (ein kabelgebundener Client oder einer, der nicht da ist), eine IP-Adresse ohne eindeutige MAC und alles, was DENIS nicht lesen konnte.

### Einen WLAN-Client trennen

Entfernt die Zeile des Clients aus der Registrierungstabelle (`DELETE /rest/interface/wifi/registration-table/<id>`, die REST-Form des dokumentierten `remove`). Es sperrt nichts. Ein Blick danach wird in den Schritten festgehalten: Der Client ist weg, oder er hat sich sofort wieder verbunden (bei vielen Geräten normal; kein Fehler). Hat der Router keine der Zeilen des Clients zum Entfernen gefunden und führt ihn weiterhin auf, wurde nichts getrennt, und die Aktion schlägt fehl.

### Den Router-Benutzer einrichten

Das WLAN-Lesen und die WLAN-Aktionen verwenden denselben REST-Benutzer wie der Rest dieser Seite: Gruppenrichtlinien `read,write,rest-api`. `read` liest die Tabellen, `write` fügt die Einträge der Zugriffsliste und die Registrierungszeilen hinzu und entfernt sie, `rest-api` ist für jeden REST-Aufruf nötig. Sonst ist nichts nötig (angenommen; antwortet der Router mit HTTP 403, prüfen Sie zuerst die *address* des Benutzers, wie oben, und teilen Sie uns dann mit, welche weitere Richtlinie nötig war). Bei einem Konto nur mit Leserecht funktioniert das Lesen, und jede Aktion wird vom Router abgelehnt.

### Grenzen

* Nur Datenverkehr, den die eigenen Funkmodule des Routers oder seine CAPsMAN-Access-Points tragen. Ein nicht von CAPsMAN verwalteter Access Point wird vom Router nicht gesehen (fügen Sie ihn als eigenen Konnektor hinzu, wenn er RouterOS ausführt).
* Ein Client an einem CAP des *neuen* Pakets erscheint in der `/interface/wifi/registration-table` des Managers, und die Zugriffsliste des Managers gilt für ihn: mit einem Access Point unter dem Manager verifiziert (4.5), nicht mit mehreren.
* Eine Sperre per MAC stoppt kein Gerät, das sich mit einer anderen MAC-Adresse verbindet, und eine kabelgebundene Verbindung desselben Geräts ist nicht betroffen.
* Der Eintrag von DENIS steht an erster Stelle, daher kann keine frühere Regel (etwa eine `query-radius`- oder `ssid-regexp`-Regel) den Client hereinlassen; Regeln darunter werden weder gelesen noch geändert.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: dieselbe Sperrliste, dieselben zwei Drop-Regeln, dieselben Einträge (Kommentar `DENIS <ledger id> <timestamp>`), dieselben Journalzeilen. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben.

## Konfigurationsänderungen (4.6.0, Experimentell)

Aus, bis Sie für diesen Router *Melden, wenn sich seine Konfiguration ändert (Experimentell)* ankreuzen. Alle 15 Minuten liest DENIS
den eigenen Verlauf der Konfigurationsänderungen des Routers (`GET /rest/system/history?.proplist=.id,time`) und seine Laufzeit
(`GET /rest/system/resource?.proplist=uptime`) mit dem Benutzer des Konnektors (nur GET, nichts wird geschrieben) und sagt, **dass
sich die Konfiguration zwischen zwei Lesungen mindestens einmal geändert hat**. Es liest nie die Befehle des Verlaufs oder wer sie ausgeführt
hat. RouterOS übernimmt eine Änderung sofort, daher gibt es kein „nicht gespeichert“. RouterOS 6 wird nicht unterstützt (keine REST API).
Gemessen auf einem hEX E50UG mit RouterOS 7.21.4 (verifiziert); Einzelheiten, Grenzen und was noch offen ist:
[Konfigurationsänderungen](../config-changes.md#mikrotik-der-änderungsverlauf-des-routers).

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Name der Quarantäne-Adressliste (optional)**: Die Adressliste, die Sie für die Quarantäne angelegt haben. DENIS fügt ihr ein Gerät hinzu und nimmt es wieder heraus, und sonst nichts: Was die Liste erreichen darf, entscheiden Ihre eigenen Firewallregeln auf dem Router. DENIS legt dafür nie eine Regel an. Leer lassen, um die Quarantäne für diesen Router auszuschalten.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Drop-Regel in der Kette forward dieses Routers anlegen, oben in der Filtertabelle, markiert mit denis-... und DENIS managed, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an und verwendet nie eine andere Adresse als die beiden Hosts des Datenflusses. Eine falsche Drop-Regel kann Datenverkehr abschneiden: Schalten Sie dies nur ein, wenn Sie das hinnehmen.
- **Melden, wenn sich seine Konfiguration ändert (Experimentell)** (4.6.0): Standardmäßig aus. Nur lesend: Alle 15 Minuten liest DENIS ID und Zeit jedes Eintrags des eigenen Verlaufs der Konfigurationsänderungen des Routers (`/system/history`) und seine Laufzeit, mit demselben Benutzer, und sagt, wann sich der Verlauf bewegt hat. Es liest nie die Befehle des Verlaufs oder wer sie ausgeführt hat. Nur RouterOS 7: RouterOS 6 hat keine REST API und wird nicht unterstützt. Siehe [Konfigurationsänderungen](../config-changes.md#mikrotik-der-änderungsverlauf-des-routers).

## 4.6.2: ein bearbeiteter Eintrag, ein deaktivierter Eintrag und eine eingeengte Regel

Aus dem Code dokumentiert; nicht auf einem Router ausprobiert.

* Ein Eintrag für die gesperrte Adresse in der Liste von DENIS, dessen Kommentar die Markierung von DENIS nicht mehr
  trägt (in WinBox bearbeitet oder von jemandem hinzugefügt), und eine Drop-Regel in der Form des Datenflusses, deren
  Kommentar nicht mehr mit dem Namen der Aktion beginnt, sperren weiterhin: Die Prüfung zeigt eine Abweichung und hält
  die Aktion offen, und das Aufheben entfernt das Objekt nicht und sagt nicht „aufgehoben“ (*... no longer carries
  DENIS's marker, so DENIS does not remove it*). Prüfen Sie es auf dem Router, entfernen Sie es, wenn es die Sperre
  von DENIS ist, und markieren Sie die Aktion dann als gelöst. Eine Drop-Regel derselben Form, die schon vor der
  Planung der Datenflusssperre auf dem Router war, gehört jemand anderem und wird nicht gezählt. Eine Regel, die
  hinzugefügt wird, während die Sperre in Kraft ist: siehe 4.10.1 unten.
* Der auf dem Router ausgeschaltete Listeneintrag von DENIS (das X-Flag) sperrt nichts: eine Abweichung, nicht in Kraft; das Aufheben
  entfernt ihn trotzdem. Eine Sperre, die den eigenen Eintrag von DENIS ausgeschaltet vorfindet, wird abgelehnt statt „schon da“.
* Eine der zwei Drop-Regeln von DENIS, die durch einen weiteren Matcher eingeengt ist (eine Schnittstelle, eine Adresse, ein Port), zählt wie eine deaktivierte Regel,
  und eine Datenflussregel mit einem Matcher, den DENIS nie setzt (eine Schnittstelle, ein Quellport), ist nicht wie geplant in Kraft.
* Ein mit 200 beantwortetes Lesen einer Tabelle mit etwas, das keine Liste ist, heißt „das Gerät hat geantwortet, aber nicht mit etwas, das DENIS
  lesen kann“, nie eine leere Tabelle. Dasselbe gilt für die eigenen Adressen des Routers (eine Aktion auf einer Adresse des Routers wird
  dann abgelehnt, nie durchgelassen) und für seine IPsec-Richtlinien (dann „nicht feststellbar“, nie „keine IPsec-Richtlinie“).

### 4.6.2: WLAN- und statische DNS-Einträge

Ein Eintrag der Zugriffsliste für die gesperrte MAC oder ein statischer DNS-Eintrag des gesperrten Namens, der die Liste von DENIS speist, dessen Kommentar
die Markierung von DENIS nicht mehr trägt, ist eine Abweichung, nie „weg“; das Aufheben entfernt ihn nicht, sagt das und bleibt offen (die
Namenskette bleibt ebenfalls). Prüfen Sie es auf dem Router und markieren Sie dann die Aktion als von Hand gelöst. Aus dem Code dokumentiert.

### 4.10.1

* **Ein ausgeschalteter oder bearbeiteter Quarantäne-Eintrag oder einer ohne das Kennzeichen von DENIS ist eine
  Abweichung**, wie bei *Gerät blockieren*: Die Aktion bleibt offen, und nur eine Adresse, die nicht mehr in der
  Quarantäneliste ist, schließt sie.
* **Jede Bedingung, die jemand einer der Regeln von DENIS hinzufügt** (ein Verbindungszustand, eine Zeit, eine
  Ratenbegrenzung, eine Paketgröße, TCP-Flags und so weiter, nicht nur eine Schnittstelle, eine Adresse oder ein
  Port), macht die Regel enger als die Sperre: eine Abweichung, und eine neue Sperre zählt die Regel nicht als
  funktionierend.
* **Eine eigene Drop-Regel von Ihnen für denselben Datenfluss, hinzugefügt, während die Sperre von DENIS in Kraft
  ist**, hält das Aufheben nicht auf: Sobald der Router bestätigt hat, dass die Regel von DENIS gelöscht ist, gehört
  eine übrig bleibende Regel Ihnen und wird nicht angefasst. Ohne diese Bestätigung (jemand hat die Regel von DENIS
  bearbeitet oder entfernt, oder die Antwort auf ihr Anlegen oder Entfernen ging verloren) kann DENIS nicht
  feststellen, wessen Regel es ist, und die Aktion bleibt offen. DENIS richtet sich nach seiner eigenen Entfernung und
  nicht nach einer gemerkten Regel-ID, weil RouterOS nicht dokumentiert, dass eine ID über einen Neustart oder ein
  wiederhergestelltes Backup gleich bleibt (beste Vermutung: Sie bleibt es). Aus dem Code dokumentiert; nicht auf
  einem Router ausprobiert.

<!-- source-sha256: 7a104a43fdc19400e0fabeac0a7352d6db83529a750a29b5a6bc4cb84568a034 -->
