# Durchsetzung: Ubiquiti UniFi

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/unifi.md).*

Status: **Verifiziert auf UniFi Network 10.6.106 / UniFi OS 5.1.33, UCG Ultra: Gerät blockieren über die Firewall-Richtlinie, einen Datenfluss sperren und ihr Aufheben (auch automatischer Ablauf). Nur für WLAN-Clients verifiziert (UCG Ultra mit einem nanoHD-Access-Point, im Labor des Eigentümers, 29. Oktober 2026): Gerät blockieren nach Client-MAC-Adresse und das Trennen des WLAN-Clients. Nicht verifiziert: die Sperre nach MAC eines kabelgebundenen Clients (sie hielt bei einem Client hinter einem anderen Switch nicht) und die Port-Aktionen.** Die verifizierten Aktionen tragen kein *Experimentell*-Kennzeichen und brauchen keine der beiden Laboreinstellungen. Die WLAN-Tests: *WLAN-Client trennen* (die Ereignisse des Controllers zeigten den Client um 15:56:46 getrennt und um 15:56:47 wieder verbunden: ein Telefon verbindet sich meist sofort wieder, was normal ist); *Gerät blockieren* nach MAC (das Telefon konnte sich mit dem richtigen Passwort nicht wieder verbinden, auch nach Aus- und Einschalten seines WLAN); Aufheben von Hand (es verband sich sofort wieder); und das automatische Ende nach 5 Minuten (es verband sich ohne weiteres Zutun wieder). Alles Weitere unten wurde aus dem öffentlich bekannten Verhalten des Controllers gebaut und gegen eine nachgebildete Konsole in den eigenen Tests von DENIS geprüft.

DENIS meldet sich bei UniFi auf eine von zwei Arten an, je Konnektor unter *Wie sich DENIS anmeldet* gewählt: ein **lokales Konto** (Benutzername und Passwort, so wie jede Version vor 4.2 arbeitete) oder ein **API-Schlüssel** der Network-Anwendung (neu in 4.2) oder **beides**. Was jede Art kann, steht in der Tabelle unten. Der Weg über den API-Schlüssel wurde aus den offiziellen Dokumenten der Integration-API und Nur-Lese-Antworten eines Cloud Gateway Ultra (Network 10.6.106) gebaut und gegen eine nachgebildete Konsole in den eigenen Tests von DENIS geprüft; was seitdem an einer echten Konsole verifiziert wurde, steht oben im Status.

Laborbetrieb: Die beiden Aktionen mit Firewall-Richtlinie (API-Schlüssel), die Sperre nach MAC eines **WLAN**-Clients und das Trennen eines WLAN-Clients sind verifiziert und brauchen keine Laboreinstellung. Die Sperre nach MAC eines Clients, den der Controller nicht als drahtlos zeigt (ein kabelgebundener Client), hielt hinter einem anderen Switch nicht und bleibt daher *Experimentell*: DENIS lehnt sie ab, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* nicht sowohl *Experimentelle Aktionen erlauben (Laborbetrieb)* als auch *Experimentelle Aktionen erlauben (Laborbetrieb)* eingeschaltet hat, und verlangt die angekreuzte Warnung. Das Deaktivieren und die Quarantäne eines Switch-Ports bleiben zusätzlich hinter beiden Schaltern. Das Aufheben einer Aktion funktioniert immer.

Neben den eigenen Ablehnungen dieses Konnektors durchläuft jede Aktion über ihn die gemeinsamen Schutzprüfungen von DENIS, bevor irgendetwas gesendet wird: Loopback-, unspezifizierte, Broadcast- und Multicast-Adressen, DENIS selbst, das Gateway sowie eine Adresse oder MAC in einer offenen `arp_conflict`-Warnung werden abgelehnt, und eine Liste, die DENIS nicht lesen kann, führt zur Ablehnung der Aktion.

## Schnelleinrichtung (etwa 10 Minuten)

**Was im Pfad sein muss.** *Gerät blockieren* wirkt am Controller, auf der **MAC-Adresse** eines Clients: Der Controller muss den Client bereits
kennen (er hat sich einmal verbunden). Ein **kabelgebundener** Client ist die offene Frage (siehe unten). Die beiden Port-Aktionen brauchen einen **UniFi-Switch** (Gerätetyp
`usw`); ein Gateway wie das Cloud Gateway Ultra hat keine Switch-Ports dieser Art, und das Trennen eines WLAN-Clients braucht
einen übernommenen Access Point. DENIS muss die Adresse des Controllers direkt über HTTPS erreichen (nicht über `unifi.ui.com`).
Seit 4.2 ist ein UniFi-Konnektor eine Firewall auf dem Pfad wie die anderen: Tragen Sie unter **Netzwerke, zwischen denen diese Firewall routet**
die Netzwerke des Gateways ein (zum Beispiel `192.168.14.0/24`). Nur ein Gerät mit einer aktuellen Adresse in
einem davon erhält die UniFi-Reaktionen in der Antwort des Dialogs Reagieren; für jedes andere Gerät stehen sie unter
*Weitere Geräte*, und die Automatisierung verwendet sie nie. Die Port-Aktionen wirken nur auf einen Port eines
UniFi-Switches: Der Dialog Reagieren bietet sie nie für einen Port eines Switches an, den DENIS über SNMP liest (zum Beispiel einen Cisco).

1. **Ein lokales Konto für DENIS.** In UniFi OS: *Admins & Users → Create New Admin*, *Restrict to Local Access Only* ankreuzen, einen
   Benutzernamen (zum Beispiel `denis`) und ein langes zufälliges Passwort vergeben und die Rolle *Site Admin* der Network-Anwendung für den einen Standort
   (oder die geringste Rolle, die Clients sperren kann; die genauen Rollennamen unterscheiden sich zwischen Versionen). Es darf nicht das Eigentümerkonto sein und auch kein Cloud-Konto (`ui.com`) mit Zweistufenanmeldung: Ein solches Konto kann sich nicht über die
   lokale API anmelden.
2. **Finden Sie zwei Tatsachen heraus:** ob der Controller eine **UniFi-OS-Konsole** (Dream Machine, Cloud Gateway, Cloud Key Gen2+) oder ein
   klassischer Software-Controller ist, und den **Kurznamen der Site** (`default`, sofern nicht umbenannt; er steht in der Adresse der Network-Anwendung, `/network/<site>/`).
3. **In DENIS:** *Netzwerk → Ausstattung → + Connector hinzufügen…* → *Ubiquiti UniFi (lokaler Controller)*:
   **Controller-Adresse** (`https://192.0.2.10`, ohne Pfad; ergänzen Sie `:port`, wenn es nicht 443 ist), **Kurzname
   der Site**, **Benutzername**, **Passwort**, **Dies ist eine UniFi-OS-Konsole (Dream Machine, Cloud Key Gen2+, …)**
   ankreuzen bei einer Konsole (bei einem klassischen Controller leer lassen; eine falsche Wahl schlägt bei der
   Anmeldung fehl und ändert nichts), **Quarantäne-Portprofil (Name oder ID, optional)** nur, wenn Sie eines gebaut
   haben (siehe *Einrichtung*), und **Diese MAC-Adressen nie blockieren**: den eigenen Adapter von DENIS, das Gateway,
   den Controller und jeden Access Point oder Switch, auf den Sie angewiesen sind. **TLS-Zertifikat prüfen** bleibt
   angekreuzt, wenn dem Zertifikat der Konsole vertraut wird; das eigene Zertifikat der Konsole ist selbstsigniert,
   fügen Sie es also als PEM in **Fest hinterlegtes Zertifikat** ein (in einem Labor können Sie den Haken entfernen).
   Drücken Sie **Verbindung testen**.
4. **Einstellungen → Reaktionsrichtlinie:** *Administratoren erlauben, Geräte aus DENIS zu blockieren* ankreuzen. Die verifizierten Aktionen brauchen nicht mehr. Die zwei Laborschalter (*Experimentelle Konnektoren erlauben* und *Experimentelle Aktionen erlauben*) öffnen die experimentellen Aktionen **jedes** Konnektors: Kreuzen Sie sie nur an, um eine auszuprobieren.
5. **Erster Test an einem harmlosen Gerät:** *Reagieren → Gerät blockieren* bei einem Testclient für **5 Minuten**. Ein Ziel nur mit einer IP-Adresse wird abgelehnt; der Plan braucht die MAC des Clients. Erwartet: Ein WLAN-Client wird sofort getrennt;
   der Controller zeigt den Client als *Blocked*; am Ende der Zeit (oder beim **Aufheben**) entsperrt DENIS ihn. **Auf einer echten
   Konsole hielt die Sperre bei einem kabelgebundenen Client hinter einem anderen Switch nicht** (der Controller zeigte ihn als *Blocked*, aber
   sein Datenverkehr kam vor Ablauf der Zeit zurück): Verwenden Sie für kabelgebundene Geräte die Methode mit Firewall-Richtlinie. Der Plan warnt, wenn
   der Controller nicht sagt, dass der Client drahtlos ist, und die Methode mit Firewall-Richtlinie ist diejenige, die DENIS vorauswählt, wenn
   beide eingerichtet sind.

**Wenn etwas fehlschlägt:** Ein Fehlschlag der Anmeldung bedeutet, dass das Konto ein Cloud-Konto ist, eine Zweistufenanmeldung hat, kein lokales
Konto ist oder das Kästchen für die Konsole nicht zur Art des Controllers passt; „the controller has no site of that name“ bedeutet, dass der Kurzname
der Site falsch ist; ein Client, von dem „der Controller keinen Datensatz hat“, hat sich nie mit dieser Site verbunden; ein Port wird als
Uplink, Mitglied einer Link-Aggregation, Trunk oder weil ein anderes UniFi-Gerät oder eine aufgeführte MAC dahinter liegt, abgelehnt.

**Was jede Aktion tut und wie sie verifiziert wird:** *Gerät blockieren* sendet `block-sta` für die MAC und liest den Client zurück
(`blocked`); *WLAN-Client trennen* sendet `kick-sta`, schaut dann einmal in die Client-Liste des Controllers und hält fest, ob der Client weg ist oder sich erneut verbunden hat (ein sofort wieder verbundener Client ist ein normales Ergebnis, kein Fehlschlag); **Aufheben** sendet `unblock-sta` nur, solange der Client noch gesperrt ist. **Verlängern** verlängert die Restzeit oder
setzt ein neues Ende ab jetzt ([wie](../enforcement.md#aktive-reaktionen)) und braucht Ihr Passwort. Die Port-Aktionen ändern **ein Feld eines Port-Eintrags** und werden zurückgelesen.
Auf dem Controller wird nichts mit einem Namen angelegt, daher gibt es nichts von Hand aufzuräumen.

## Was jede Aktion tut und was sie nicht tut

| Aktion | Was DENIS sendet | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (`block_sta`) | `POST cmd/stamgr` `block-sta` für die MAC-Adresse des Clients, liest dann den Client zurück (`stat/user/{mac}`, `blocked`). Aufgehoben mit `unblock-sta`, nur solange der Client noch gesperrt ist. | Es sperrt nach **MAC-Adresse**: Ein Ziel mit nur einer IP-Adresse wird abgelehnt. Ein WLAN-Client wird sofort getrennt. **Nicht zuverlässig für einen kabelgebundenen Client hinter einem anderen Switch** (siehe unten): Der Plan warnt, und das Zurücklesen sagt nur, dass der Controller den Client als gesperrt zeigt. Ein Client, von dem der Controller keinen Datensatz hat, wird abgelehnt. |
| **Einen WLAN-Client trennen** (`kick_sta`, „Sitzungen beenden“) | `POST cmd/stamgr` `kick-sta`, nachdem geprüft wurde, dass `stat/sta` den Client als verbunden und drahtlos zeigt. | **Nur WLAN-Clients.** Ein kabelgebundener Client, ein nicht verbundener Client und ein Client, dessen Zeile nicht sagt, ob er kabelgebunden ist, werden abgelehnt. Der Client kann sich sofort wieder verbinden: Dies beendet eine Sitzung, es hält den Client nicht fern. Das Aufheben schließt nur den Datensatz: Eine beendete Sitzung lässt sich nicht rückgängig machen, nichts wird gesendet. |
| **Port deaktivieren** (`port_disable`) | `PUT rest/device/{id}` mit der Liste der Port-Überschreibungen des Geräts, in der der Eintrag des einen Ports das eingebaute Portprofil **Disabled** des Controllers verwendet. Der Port wird vom Controller zurückgelesen. | Es ändert nie einen anderen Port, ein anderes Feld oder ein Profil oder Netzwerk. Ein Controller ohne Profil namens Disabled lehnt ab. |
| **Quarantäne** (`port_profile`) | Derselbe Schreibvorgang, mit dem Eintrag des einen Ports auf dem **von Ihnen für die Quarantäne angelegten Portprofil**. | DENIS legt nie ein Portprofil oder Netzwerk an und ändert keines, und es schreibt nie eine Firewall-Regel: Was das Quarantänenetzwerk erlaubt, ist Ihre eigene Definition. Das Profil darf nur sein natives Netzwerk führen (keine getaggten Netzwerke), sonst lehnt DENIS ab. |
| **Gerät blockieren: Firewall-Richtlinie auf dem Gateway** (`fw_policy`, API-Schlüssel) | Eine zonenbasierte **Firewall-Richtlinie** je Zonenpaar: von der Zone des Netzwerks des Geräts zu jeder Zone der Site, die eigene Zone des Geräts eingeschlossen, außer der Zone **Gateway** (sofern Sie das nicht ankreuzen). Jede Richtlinie hat die Aktion **BLOCK** (still verworfen, nie REJECT), einen Quellfilter mit genau einem Eintrag, der Adresse des Geräts als `a.b.c.d/32` (nur IPv4: DENIS kann das Netzwerk einer IPv6-Adresse noch nicht bestimmen und lehnt sie ab), und wird **an die erste Stelle** der Reihenfolge ihres Zonenpaars gesetzt; die Reihenfolge wird zurückgelesen. Eine spätere Sperre setzt ihre eigene Richtlinie an die erste Stelle, sodass eine frühere von DENIS nur hinter den eigenen Richtlinien von DENIS steht, was noch als wirksam zählt; eine Richtlinie von jemand anderem davor nicht. Das Zurücklesen vergleicht die ganze Richtlinie mit dem, was DENIS geschrieben hat (Aktion, Zonen, die eine Adresse, die Adressfamilie, `matchOpposite` und bei einem Datenfluss Protokoll und Port): Eine in der Konsole geänderte Richtlinie ist *nicht bestätigt*. Aufgehoben durch Löschen der Richtlinien. | Es gleicht die **IP-Adresse** des Geräts ab, nicht seine MAC-Adresse: Eine andere Adresse des Geräts (IPv6, ein anderes Netzwerk) wird nicht gesperrt, und der Plan sagt das. **Datenverkehr innerhalb des eigenen Netzwerks des Geräts wird geswitcht und erreicht nie das Gateway: Er wird nicht gesperrt.** Das Gerät kann das Gateway selbst noch erreichen (DHCP, DNS), behält also seine Adresse und bleibt sichtbar. **Ob bereits offene Verbindungen getrennt werden, wurde nicht getestet.** Ein Gerät auf der Schutzliste, die eigene Adresse des Gateways und eine Adresse in keinem Netzwerk der Site werden abgelehnt. |
| **Verbindung sperren** (`fw_flow`, API-Schlüssel) | Eine Firewall-Richtlinie von der Zone der Quelle zur Zone des Ziels (`External` für eine Adresse im Internet), mit der Zieladresse als einem `/32`-Eintrag und dem Port und Protokoll des Datenflusses, wenn er sie hat **[verify the port and protocol filter shape on the console]**. An die erste Stelle ihres Paars gesetzt, zurückgelesen, beim Aufheben gelöscht. | Nur Datenverkehr, der das Gateway passiert. Nur mit dem lokalen Konto wird es nicht angeboten. Eine Richtlinie deckt eine Richtung ab: Eine Sperre in beide Richtungen wird abgelehnt (4.10.1); sperren Sie die andere Richtung als eigene Aktion. |

### Was die beiden Port-Aktionen ablehnen (und sich nicht anders sagen lassen)

Nur ein Port, den der Controller als einfachen Port eines UniFi-**Switches** (Gerätetyp `usw`) zeigt, wird geändert. Der Port wird direkt vor dem Schreiben erneut gelesen, und ein seit dem Plan geänderter Port wird abgelehnt. Abgelehnt werden:

* ein **Uplink** (`is_uplink`), ein Mitglied oder Master einer **Link-Aggregation**, ein **Mirror**-Port;
* ein Port mit einem **LLDP-Nachbarn**, ein Port mit **einem anderen UniFi-Gerät** der Site dahinter (seine MAC in der MAC-Tabelle des Ports oder als LLDP-Chassis: Access Points, andere Switches, das Gateway) und ein Port mit einer **MAC-Adresse Ihrer Schutzliste** dahinter. Der Controller weiß nichts über Geräte, die er nicht verwaltet, also **führen Sie DENIS selbst, Ihr Gateway und den Controller in *Diese MAC-Adressen nie blockieren* auf** (dies sind auch die Geräte, über die DENIS erreicht wird). Ein Port, hinter dem eines davon liegt, wird dann abgelehnt;
* ein **Trunk**: ein Port, dessen Profil eine eigene Liste getaggter Netzwerke führt (`forward: customize`);
* ein Port mit **am Port selbst gesetzten Netzwerken**, neben seinem Profil (4.10.1): DENIS ändert nur das Profil und kann nicht feststellen, welchem von beiden der Switch folgt;
* ein Port, den DENIS nicht lesen kann, ein bereits ausgeschalteter Port, ein unbekannter Switch, ein Gerät, das kein Switch ist, eine Portnummer, die keine Zahl von 1 bis 256 ist.

Eine Quarantäne wird außerdem abgelehnt für einen Port mit **mehr als einem Gerät** dahinter, mit einem **Sprachnetzwerk** (dahinter ist wahrscheinlich ein Telefon) oder unter **802.1X-Portsteuerung**. Ein Port, der eigene getaggte Netzwerke durchlässt (Profil „All“, die Werkseinstellung), verlangt einen Haken: DENIS ersetzt das ganze Profil des Ports, sodass er danach nur das Quarantäneprofil trägt.

DENIS hält je Port eine aktive Aktion: Ein Deaktivieren und eine Quarantäne desselben Ports können nicht gleichzeitig aktiv sein.

### Wie die Überschreibungsliste geschrieben wird

Die `port_overrides` eines Geräts werden durch ein `PUT` als Ganzes ersetzt. DENIS liest das Gerät daher unmittelbar vor dem Schreiben, ändert **nur den einen Eintrag des einen Ports** (nur seine `portconf_id`), behält jeden anderen Eintrag genau so, wie der Controller ihn gemeldet hat, und schreibt unter einer Sperre je Controller-Instanz. Das Aufheben ändert **nur dieses eine Feld** zurück und nur, solange der Eintrag noch das Profil von DENIS zeigt: Hat jemand den Port inzwischen auf ein anderes Profil gesetzt, lässt DENIS ihn in Ruhe und sagt das in den Schritten. Gab es den Eintrag vorher nicht, wird er wieder entfernt; gab es ihn, bleibt alles andere darin (ein Name, der PoE-Modus) so, wie es in diesem Moment ist.

## Domain sperren: nicht angeboten (4.5)

Die Firewall-Richtlinien der Konsole können eine **Domain** als Ziel abgleichen (dokumentiert in den Hilfeseiten von Ubiquiti), und ein Drittanbieter-Client der Integration-API modelliert einen Domain-Filter in einer Richtlinie (beste Vermutung für die Feldnamen). DENIS fand **keine Ubiquiti-Dokumentation dieses Feldes in der Schnittstelle, die es verwendet**, und schreibt keine Regelsprache, die es nicht prüfen kann, daher wird *Domain sperren* bei UniFi **nicht angeboten**. Nichts wurde ausprobiert. Der Ausweg ist derselbe wie überall: die Adressen sperren, in die der Name aufgelöst wird (*nur Adressen, können sich ändern*), mit der Methode mit Firewall-Richtlinie.

## Die Arten von Controllern

* **UniFi-OS-Konsole** (Dream Machine, Cloud Gateway, Cloud Key Gen2+): Anmeldung unter `/api/auth/login`, API unter `/proxy/network`, und jeder Aufruf trägt den `X-Csrf-Token` der Anmeldung. Trägt eine Antwort ein neueres Token (`X-Updated-Csrf-Token`), verwendet DENIS von da an dieses.
* **Klassischer Controller** (Software oder selbst gehostet): Anmeldung unter `/api/login`, kein Präfix, kein CSRF-Header.
* Die Konfiguration sagt, welcher es ist (**kein Standardwert**). Eine falsche Wahl schlägt bei der Anmeldung fehl und ändert nichts.
* **Site:** der Kurzname der Site (`default`, sofern nicht umbenannt). Die in 4.1 neuen Aktionen prüfen vor allem anderen, dass der Controller eine Site dieses Namens hat (`GET /api/self/sites`).
* **Lokales Konto und Sitzung:** ein **lokales** Controller-Konto mit Benutzername und Passwort, für jede Aktion angemeldet und verworfen, wenn sie endet. Ein Cloud-Konto (`unifi.ui.com`) mit Zweistufenanmeldung kann sich nicht über die lokale API anmelden. Die Client-Sperre, das WLAN-Trennen und die beiden Port-Aktionen verwenden es (`cmd/stamgr`, `rest/device`), unverändert.
* **API-Schlüssel:** als Header `X-API-KEY` an die Integration-API unter `/proxy/network/integration/v1` gesendet (das eigene selbstsignierte Zertifikat der Konsole: Fügen Sie es in *Fest hinterlegtes Zertifikat* ein, oder geben Sie der Konsole ein Zertifikat, dem DENIS vertraut; schalten Sie *TLS-Zertifikat prüfen* nur in einem vertrauenswürdigen Netzwerk aus). Die Client-Liste, die Netzwerke, die Firewall-Zonen und die Firewall-Richtlinien werden darüber gelesen, und die eigenen Firewall-Richtlinien von DENIS werden darüber hinzugefügt, geordnet und gelöscht. Listen werden Seite für Seite gelesen, höchstens 4000 Einträge; eine längere Liste wird abgelehnt, statt teilweise gelesen zu werden, ebenso eine Antwort, die keine Liste ist (eine Proxy-Seite, ein leerer Body), oder eine Liste, die vor der von der Konsole genannten Anzahl endet: Ein Aufheben folgert nie „nichts mehr übrig“ aus einer Liste, die es nicht lesen konnte. Eine Site mit mehr als 64 Netzwerken wird auf dieselbe Weise abgelehnt. Enthalten mehrere Netzwerke eine Adresse, entscheidet das mit dem längsten Präfix über ihre Zone. *Verbindung testen* liest die Network-Version (9.4 oder neuer ist für Firewall-Richtlinien mit einem Schlüssel nötig), die Site, die Zonen (keine bedeutet, dass die Site nicht die zonenbasierte Firewall verwendet), eine Richtlinie und einen Client und schreibt nichts. Eine zu alte Version oder eine Site ohne Zonen lässt den Test fehlschlagen, mit dem API-Schlüssel allein und mit beiden Anmeldungen (die Methoden mit Firewall-Richtlinie würden nicht funktionieren). Mit dem API-Schlüssel allein werden die Methoden des lokalen Kontos (Client sperren, trennen, die Port-Aktionen) schon im Plan abgelehnt und die Firewall-Richtlinien mit dem lokalen Konto allein, bevor etwas gesendet wird.
* In der Cloud gehostetes UniFi (`unifi.ui.com`) ist außerhalb des Umfangs: DENIS muss den Controller direkt erreichen.

## Einrichtung

1. Legen Sie ein **lokales Konto** des Controllers für DENIS an (oder verwenden Sie eines). Ein *Site Admin* für die eine Site genügt, um Clients zu sperren; das Ändern der Port-Einstellungen eines Switches braucht das Recht, Geräte der Site zu bearbeiten **[verify]**. Verwenden Sie nicht das Eigentümerkonto.
2. Notieren Sie, ob der Controller eine **UniFi-OS-Konsole** oder ein **klassischer** Controller ist, und den **Kurznamen der Site**.
3. **Quarantäne-Portprofil (optional).** Legen Sie im Controller ein Profil *Switch Ports* an (Settings → Profiles): Sein **natives Netzwerk** ist Ihr Quarantäne-VLAN, mit DHCP und den Regeln, die Sie dort wollen, und es führt **keine getaggten Netzwerke**. Tragen Sie seinen **Namen oder seine ID** unter *Quarantäne-Portprofil* ein. Lassen Sie das Feld leer, um die Port-Quarantäne auszuschalten.
4. *Netzwerk → Ausstattung* → **Ubiquiti UniFi** → **Hinzufügen…**: die Controller-Adresse (`https://host[:port]`, ohne Pfad), Site, Benutzername, Passwort, das Kästchen für die Konsole, das Quarantäne-Portprofil und **die MAC-Adressen, die nie gesperrt werden**: den eigenen Adapter von DENIS, das Gateway, den Controller und jeden Access Point oder Switch, auf den Sie angewiesen sind.
5. **Für eine Port-Aktion** ist das Ziel die **MAC-Adresse** des Switches und die **Portnummer**, wie der Controller sie nummeriert (1 bis 256).

### Mit einem API-Schlüssel (4.2)

1. Legen Sie in UniFi OS einen lokalen Administrator für DENIS an (zum Beispiel `denis`) mit Zugriff nur auf die Anwendung **Network**, Fernzugriff aus. Ein Schlüssel trägt **alle Rechte des Administrators, der ihn angelegt hat**, und es gibt keinen engeren Geltungsbereich je Schlüssel: Der Schlüssel kann jede Network-Einstellung ändern, die dieser Administrator ändern kann. Nötig ist eine Rolle, die dem Administrator das Hinzufügen von Firewall-Richtlinien erlaubt (*Site Admin* genügt **[verify the smallest role; a View Only admin's key must be refused when it writes]**).
2. Als dieser Administrator angemeldet, öffnen Sie die Network-Anwendung, *Settings → Control Plane → Integrations*, und erstellen einen **API-Schlüssel**. Er wird einmal angezeigt.
3. Wählen Sie im Konnektor unter *Wie sich DENIS anmeldet*: **API-Schlüssel** (oder **Beide**, um auch die Client-Sperre und die Port-Aktionen des lokalen Kontos zu behalten), fügen Sie den Schlüssel ein und kreuzen Sie **DENIS erlauben, auf dieser Konsole Firewall-Richtlinien anzulegen** an. Nur mit dem Schlüssel darf der Benutzername leer bleiben.
4. Optional: *Firewall-Richtlinien sperren auch den Zugang des Geräts zum Gateway (DHCP, DNS)* (standardmäßig aus) und *Höchstzahl der Firewall-Richtlinien von DENIS an diesem Standort* (standardmäßig 50: DENIS lehnt eine Sperre ab, die darüber ginge).
5. Die Site muss die **zonenbasierte Firewall** verwenden (Network 9 und neuer stellen darauf um). *Verbindung testen* sagt, wenn nicht.

## Entsperren, Aufheben und Ablauf

* **Client-Sperre:** mit `unblock-sta` nur aufgehoben, solange der Client noch gesperrt ist. Ein Client, den schon jemand anderes entsperrt hat, wird in Ruhe gelassen.
* **Was als Antwort über den Client zählt (4.9.0).** DENIS liest `stat/user/{mac}` auf der Site des Konnektors und nimmt
  nur die Datensätze in `data`, die diesen Client (`mac`) nennen. `"blocked": true` ist gesperrt, `"blocked": false` nicht. Ein Datensatz
  des Clients ganz ohne Schlüssel `blocked` wird als nicht gesperrt gelesen (beste Vermutung: ein vom Controller nie gesperrter Client
  trägt keinen solchen Schlüssel; dies wurde nicht auf echter Ausrüstung gesehen). Alles andere ist *nicht feststellbar*: ein `blocked`, das weder true noch
  false ist, widersprüchliche Datensätze, eine Liste, die nur andere Clients enthält, und auch kein Datensatz des Clients auf dieser Site (`404`
  oder eine leere Liste). Eine Sperre eines Clients, von dem der Controller keinen Datensatz hat, wird wie zuvor abgelehnt. Ein Aufheben, das es nicht sagen kann,
  schreibt nichts, sagt nie *restored* und lässt die Aktion aktiv (*Entfernen fehlgeschlagen*), damit sie erneut aufgehoben werden kann, sobald der
  Controller klar antwortet; oder entfernen Sie die Sperre im Controller und schließen den Datensatz mit *Von Hand gelöst*.
* **Anderer Controller oder andere Site.** Eine Sperre wird nur auf dem Controller und der Site aufgehoben, auf denen sie gemacht wurde: Sobald der
  Konnektor auf eine andere Adresse oder eine andere Site zeigt, wird das Aufheben abgelehnt (*Entfernen fehlgeschlagen*), und nichts wird gesendet.
  Das Ändern der Site eines Konnektors mit aktiven Aktionen verlangt dieselbe Bestätigung wie das Ändern seiner Adresse (4.9.0).
* **Port-Aktionen:** siehe oben. Ein Aufheben, das der Controller ablehnt, lässt die Aktion aktiv, markiert und wiederholt; sie wird nie geschlossen.
* Der **Ablauf** nimmt eine Aktion nach ihrer Dauer zurück, was auch immer Notschalter, Stundenobergrenze und beide Laborschalter sagen.
* Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`). Eine Client-Sperre, die das alte *Blockieren* gemacht hat, wird von der Startprüfung von 4.9.0 in eine gewöhnliche Aktion umgewandelt und wie eine solche aufgehoben, wenn ihr Datensatz den Controller und die Site nennt, auf die der Konnektor jetzt zeigt (sonst wird sie zum Aufheben von Hand markiert, Zustand `nac_old_row_other_destination`); jeder andere Datensatz des alten Wegs wird auf dem Controller aufgehoben und mit *Von Hand gelöst* geschlossen ([Durchsetzung](../enforcement.md)).

## Wenn sich eine Sperre auf dem Controller ändert (4.5)

* **Firewall-Richtlinien.** Die stündliche Prüfung und **Jetzt prüfen** schließen eine Aktion nur dann als außerhalb von DENIS entfernt, wenn keine ihrer
  Richtlinien mehr da ist. Eine Richtlinie von jemand anderem (oder einer anderen DENIS-Installation), die in ihrem Zonenpaar vor der von DENIS steht, eine
  auf der Konsole geänderte oder deaktivierte Richtlinie oder eine von mehreren entfernte Richtlinie hält die Aktion mit einem
  Hinweis in Kraft; das Aufheben löscht trotzdem, was übrig ist.
* **Eine in der Konsole umbenannte oder neu beschriebene Richtlinie (4.10.1).** Solange ihre Beschreibung für diese
  Aktion noch *DENIS managed* sagt, ist eine umbenannte Richtlinie eine Abweichung, und das Aufheben löscht sie. Eine
  Richtlinie, die ihren Namen behalten, aber diese Beschreibung verloren hat, wird nicht gelöscht, weil DENIS nicht
  beweisen kann, dass es sie gemacht hat: Das Aufheben wird abgelehnt und sagt das. Löschen Sie die Richtlinie in der
  Konsole, oder benennen Sie sie um, wenn sie bleiben soll, und heben Sie die Aktion erneut auf.
* **Quarantäne.** Eine Quarantäne, deren Portprofil jetzt getaggte Netzwerke durchlässt, hält die Aktion mit einem
  Hinweis in Kraft.
* **Am Port selbst gesetzte Netzwerke (4.10.1).** UniFi kann Netzwerke in den eigenen Einstellungen des Ports
  speichern, neben seinem Profil, und sie können Vorrang vor dem Quarantäneprofil haben (beste Vermutung aus den Daten
  des Controllers). Eine Quarantäne eines solchen Ports wird abgelehnt: Entfernen Sie sie zuerst am Port. Netzwerke,
  die nach der Quarantäne am Port gesetzt werden, lassen die Aktion mit einer Meldung in Kraft.
* **Zwei Aktionen auf einem Port.** Ein Port auf dem Quarantäne-Portprofil wird nicht zusätzlich deaktiviert (heben Sie zuerst die Quarantäne
  auf): Das Aufheben des Deaktivierens würde sonst die Quarantäne zurückgeben, ohne dass noch eine Aktion sie beenden könnte.
* **Aufheben, nachdem das vorherige Profil gelöscht wurde.** Der Port erhält das Profil der Port-Tabelle des Switches, und ein Schritt
  sagt das, statt bei jedem erneuten Versuch abzulehnen. Eine Port-Zeile ohne Undo-Daten sagt, den Port im Controller zu ändern
  und die Aktion als gelöst zu markieren.
* **Ein Port, hinter den DENIS nicht sehen kann.** Fehlt in der Antwort des Controllers die Adresstabelle des Ports,
  die Liste der Geräte des Standorts oder der Switch selbst in dieser Liste, wird der Port abgelehnt: DENIS kann nicht
  feststellen, was dahinter ist.
* **Eine Antwort ohne die Liste der Port-Overrides.** DENIS schreibt diese Liste als Ganzes zurück. Sendet der
  Controller keine, wird eine Port-Aktion immer abgelehnt (`port_list_missing`, 4.11.0; vorher war es eine
  anzukreuzende Warnung), im Plan und noch einmal direkt vor dem Schreiben: Die Einstellungen der anderen Ports gingen
  verloren. Eine leere Liste ist eine Antwort, und in sie wird geschrieben. Ein Aufheben ohne die Liste sagt, dass
  DENIS nicht feststellen kann, ob der Port noch so ist, wie DENIS ihn eingestellt hat; die Aktion bleibt in Kraft und
  kann erneut aufgehoben werden, von Hand oder durch DENIS, sobald der Controller die Liste sendet. Nur wenn der Port
  selbst schon ein anderes Profil zeigt, endet das Aufheben, wie bei einem Port, den jemand geändert hat.
* **Eine Sperre je Konsole und Site** für die Überschreibungsliste der Ports, wie für die Firewall-Reihenfolge: Zwei Konnektor-Instanzen
  einer Site verschachteln nie ihr Lesen und Schreiben.
* **Der eigene Weg von DENIS zum Controller.** Ein Port mit einer der eigenen Hardwareadressen dieses Rechners dahinter wird abgelehnt,
  wie ein Port mit einer geschützten Adresse.
* Ein Aufheben wird nicht durch eine MAC gestoppt, die nach der Sperre auf die Schutzliste gesetzt wurde.
* Eine Sperre einer privaten (zufälligen) MAC-Adresse sagt im Plan, dass das Gerät mit einer anderen zurückkommen kann.

## Verwaiste Objekte

Die Aktionen mit lokalem Konto legen **kein benanntes Objekt** auf dem Controller an: Der Datensatz ist das Journal (die Undo-Daten einer Port-Aktion enthalten den Switch, den Port, ob eine Überschreibung bestand, und das zurückzugebende Profil).

Die Firewall-Richtlinien des API-Schlüssel-Wegs heißen `denis-<install tag>-<action>-<n>` und tragen eine Beschreibung `DENIS managed; owner <tag>; action <id>; by <login>; expires <time>` (nie Ihre Begründung). Eine Richtlinie gehört nur dann DENIS, wenn ihr Name, ihre Beschreibung und die eigene Herkunft `USER_DEFINED` der Konsole alle das sagen: Eine eigene Richtlinie mit ähnlichem Namen wird nie aufgelistet, geändert oder entfernt. Der Abgleich listet solche Richtlinien, für die keine aktive Aktion zuständig ist, als verwaiste Objekte auf, die Sie unter *Netzwerk → Reaktion* entfernen können. Eine Richtlinie, die Sie in der Konsole löschen oder ausschalten, wird als *außerhalb von DENIS geändert* gemeldet; DENIS stellt sie nicht wieder her. Ordnet jemand ein Zonenpaar um, während DENIS seine Richtlinie platziert, wird die Aktion als nicht bestätigt markiert, und die Richtlinie bleibt in Kraft. Das Platzieren einer Richtlinie liest und schreibt die Reihenfolge ihres Zonenpaars unter einer Sperre je Konsolenadresse und Site, sodass sich zwei Konnektoren derselben Site nie verschachteln. Solange das Journal Aktionen mit Firewall-Richtlinie eines Konnektors enthält, ist eine Liste verwaister Objekte, die nicht gelesen werden kann (kein API-Schlüssel mehr), ein Fehler, und die letzte Liste bleibt angezeigt.

## Was verifiziert ist

**Auf einer echten UniFi-Konsole** (UniFi Cloud Gateway Ultra, UniFi Network 10.6.106, UniFi OS 5.1.33, API-Schlüssel, zonenbasierte Firewall, 2026-10): *Gerät blockieren* mit der Firewall-Richtlinie, *Verbindung sperren* und ihr Aufheben von Hand, vorzeitig und beim Ablauf. Mit einem nanoHD-Access-Point (29. Oktober 2026): die Sperre nach MAC und das Trennen eines WLAN-Clients. Nicht auf echter Ausrüstung getestet: die Port-Aktionen (brauchen einen UniFi-Switch); sie bleiben *Experimentell*. Die Client-Sperre nach MAC (Anmeldung *Beide*) wurde an einem kabelgebundenen Client hinter einem anderen Switch ausprobiert und **hielt nicht**: Der Controller zeigte den Client als gesperrt, und DENIS las das zurück, aber der Datenverkehr kam vor Ablauf der Zeit zurück; für einen Client, der kein WLAN-Client ist, bleibt sie *Experimentell*. In den eigenen Tests von DENIS, gegen einen nachgebildeten Controller: die alten Wege machen dieselben Aufrufe und dieselbe Journalzeile wie der Code von vor 4.1 auf einer Konsole und auf einem klassischen Controller; Sperren und Aufheben; Ablehnung eines unbekannten, bereits gesperrten oder geschützten Clients und einer IP-Adresse; die Rotation des CSRF-Tokens; eine Site, die der Controller nicht hat; verlorene Antworten, abgelehnte Schreibvorgänge und Serverfehler; Deaktivieren und Quarantäne eines Ports, wobei jede Überschreibung so bleibt, wie sie war, jede harte Ablehnung der Tabelle oben, ein Port, der sich zwischen Plan und Anwenden ändert, ein Aufheben, das einen geänderten Port in Ruhe lässt, ein Aufheben, das der Controller ablehnt; das WLAN-Trennen und seine Ablehnungen; der Ablauf, der Notschalter, Obergrenze und beide Laborschalter ignoriert; Labor-Ablehnungen, die null Anfragen senden; die Datenflusssperre mit null Anfragen abgelehnt. Ein Cloud Gateway Ultra hat keine UniFi-Switch-Ports: Ein echter Test der Port-Aktionen braucht einen UniFi-Switch.

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `GET stat/device/{mac}` liefert die `_id` des Geräts, `type` (`usw` für einen Switch), `port_table` (je Port `port_idx`, `is_uplink`, `aggregated_by`, `op_mode`, `portconf_id`, `enable`, `lldp_table`, `mac_table`) und `port_overrides`. Ein Port ohne `is_uplink` ist unbekannt und wird abgelehnt.
* `PUT rest/device/{id}` mit `{"port_overrides": [...]}` ersetzt die Liste, wirkt ohne weitere Schritte auf dem Switch, und ein Port, dessen Eintrag das Profil Disabled verwendet, geht aus.
* `GET rest/portconf` listet Profile mit `_id`, `name`, `forward` (`all`, `native`, `customize`, `disabled`), `native_networkconf_id`, `voice_networkconf_id` und `dot1x_ctrl` auf; das eingebaute Profil namens `Disabled` hat `forward: disabled`.
* `GET stat/sta` listet die verbundenen Clients mit `is_wired` auf; `kick-sta` beendet eine WLAN-Sitzung.
* **Was `block-sta` mit einem kabelgebundenen Client macht.** UniFi dokumentiert die Sperre als Trennung für WLAN-Clients. Auf einem UCG Ultra (Network 10.6.106) stoppte sie einen kabelgebundenen Client hinter einem anderen Switch nicht, obwohl der Controller ihn als gesperrt zeigte (2026-10-21). Verwenden Sie für kabelgebundene Geräte die Methode mit Firewall-Richtlinie.
* Dass die Network-Anwendung eine Client-Sperre über einen Neustart der Konsole hinweg behält.
* Die Rolle, die ein eingeschränktes Konto für die Port-Schreibvorgänge braucht.

## Grenzen

* Eine Site je Konnektor-Instanz.
* Firewall-Richtlinien (API-Schlüssel): nur Datenverkehr über das Gateway; keine ACL-Regel auf einem UniFi-Switch wird in dieser Version geschrieben (die zum Testen verwendete Konsole bietet keine Switch-ACLs); Quarantäne und die Port-Aktionen bleiben beim lokalen Konto.
* Datenverkehr innerhalb eines VLAN, der geswitcht und nicht geroutet wird, passiert nie das Gateway: Eine Client-Sperre am Controller ist die einzige Kontrolle, die ihn abdeckt, und ihr Verhalten bei kabelgebundenen Clients ist die Unbekannte oben.
* Eine Switch-Port-Aktion ist keine Firewall-Regel: Sie trennt oder verschiebt einen Port, mit allem dahinter. Die Geräte, die der Switch am Port aufführt (`mac_table`), werden mit der [Hands-off-Liste](../enforcement.md#hands-off-geräte) abgeglichen, und der Plan nennt sie.
* Die lokale Anmeldesitzung wird im Speicher gehalten (siehe unten *Anmeldebegrenzungen*); es gibt kein Keep-alive.

## Anmeldebegrenzungen

Ein UniFi-Controller begrenzt, wie oft sich ein Konto anmelden darf (HTTP 429). Bei *Wie sich DENIS anmeldet = Beide* meldet sich DENIS für die Client-Sperre, das Beenden der WLAN-Sitzung und die Port-Aktionen mit dem lokalen Konto an. Seit 4.2.1 meldet es sich **einmal** an und verwendet diese Sitzung für Planprüfungen, *Erneut prüfen*, *Verbindung testen* und die Aktionen, für bis zu 10 Minuten ohne Nutzung und insgesamt 30 Minuten. Die Sitzung lebt nur im Speicher (nie auf der Festplatte, in einem Log oder im Journal) und wird verworfen, sobald sich die Adresse, der Benutzername oder das Passwort ändert oder wenn der Controller antwortet, dass sie abgelaufen ist (DENIS meldet sich dann noch einmal an). Der Weg über den API-Schlüssel braucht keine Anmeldung.

Wenn der Controller mit 429 antwortet, wartet DENIS so lange, wie der Controller verlangt (`Retry-After`, höchstens 2 Minuten; 1 Minute, wenn er nichts sagt), bevor es sich erneut anzumelden versucht, und zeigt „UniFi begrenzt, wie oft sich DENIS anmelden darf. Warten Sie einige Minuten und prüfen Sie erneut.“ Das ist eine vorübergehende Antwort, keine Ablehnung von DENIS: Nichts wurde geändert, und ein späteres erneutes Prüfen funktioniert.

Verwenden Sie ein **eigenes lokales Konto** für DENIS (eine Rolle, auf das beschränkt, was DENIS braucht, nicht Ihr eigenes Administratorkonto), sodass die Anmeldungen von DENIS und Ihre nie gegeneinander zählen.

## Zugangsdaten

Benutzername (einfache Konfiguration), Passwort (`nac.unifi.password`) und API-Schlüssel (`nac.unifi.api_key`), beide im verschlüsselten Secret-Speicher, im Formular nur beschreibbar. Keines davon wird je in das Journal, den Plan, die Schritte, das Audit-Protokoll, eine Benachrichtigung, eine Logzeile oder ein Support-Paket geschrieben; ein Fehler der Konsole wird auf Status und Code reduziert, bevor DENIS ihn behält.

## Sichtbarkeit der Clients (nur lesend, 4.3)

Ist **Clients lesen, die dieser Controller sieht** angekreuzt, listet DENIS die Clients auf, die die Konsole sieht, und zeigt sie unter
*Netzwerk → Karte* (einen WLAN-Client unter seinem Access Point, mit SSID und VLAN), im Gerätebereich der Karte („Gesehen mit SSID
Corporate, VLAN 120, über AP-07 von UniFi A, vor 2 Min.“) und als *N Clients gesehen* in der Zeile des Konnektors unter *Netzwerk →
Ausstattung*. **Es schreibt nie**: Jede Anfrage ist ein `GET` (plus die Anmeldung des lokalen Kontos), nichts wird auf der Konsole gesperrt,
getrennt oder geändert, und nichts, was es liest, entscheidet über eine Reaktion oder lockert sie: Ein Switch-Port, den DENIS über
SNMP liest, behält seinen Platz auf der Karte, und Port-Aktionen, Pläne und Schutzprüfungen verwenden nie, was ein Controller meldet.

* **Bei einem neuen UniFi-Konnektor standardmäßig an.** Ein vor 4.3 angelegter Konnektor liest nichts, bis ein Administrator das
  Kästchen ankreuzt (Konnektor bearbeiten). Den Haken zu entfernen vergisst, was gelesen wurde.
* **Was gelesen wird**, alle 2 Minuten, nur vom Leader-Knoten:
  * mit dem lokalen Konto: `GET {prefix}/api/s/{site}/stat/sta` (die jetzt verbundenen Clients: MAC, IP, Hostname, kabelgebunden oder
    drahtlos, Access Point, SSID, VLAN, Signal, Switch und Port, erstmals und zuletzt gesehen, das eigene Sperrkennzeichen der Konsole) und
    `GET .../stat/device` (die Namen der Access Points, Switches und des Gateways). `{prefix}` ist `/proxy/network` auf einer
    UniFi-OS-Konsole, nichts auf einem klassischen Controller;
  * nur mit dem API-Schlüssel: `GET /sites/{id}/clients` und `/sites/{id}/devices` der Integration-API (geblättert). Dies liefert
    den Client, seine Adresse, kabelgebunden oder drahtlos und das Gerät, mit dem er verbunden ist, aber **keine SSID, kein VLAN, Signal oder Port**;
    die Zeile der Ausstattung sagt das.
* **Berechtigungen:** Für das Lesen genügt ein lokales Konto mit der Rolle *View Only* für die Network-Anwendung oder ein Schlüssel, den
  ein solcher Administrator angelegt hat. Verwenden Sie ein getrenntes Konto, wenn der Konnektor auch handelt.
* **Grenzen:** höchstens 4.000 Clients je Lesung (20 Seiten zu 200) und 1.000 verwaltete Geräte; jeder Text auf 96
  Zeichen gekürzt; 15 s je Anfrage; die Antwort der Konsole in der Größe begrenzt. Eine längere Liste ist eine *teilweise* Lesung: Clients, die sie
  nicht nennt, werden behalten, wie sie waren, nie als verschwunden genommen. Nach einer fehlgeschlagenen Lesung wird die letzte Liste behalten, die nächste Lesung wartet
  länger (bis zu 30 Minuten), und nach drei verpassten Lesungen sagt Zustand, dass die Konsole nicht gelesen werden konnte.
* **Zuordnung:** nach MAC-Adresse innerhalb der Site des Konnektors, dann nach einer IP-Adresse, die genau ein Gerät dieser Site hat
  (ein Client, den die Konsole unter einer anderen MAC kennt). Ein Client, den DENIS nicht kennt, legt kein Gerät an. Ein Gerät, dessen MAC
  zufällig ist, wird nie nach Adresse zugeordnet. Roaming, eine neue Adresse oder ein neues VLAN wird im Bereich als *Vorher: ...* behalten.
* **Verifiziert mit:** verifiziert auf einem Cloud Gateway Ultra (Network 10.6.106): die MAC des Clients und das Kennzeichen kabelgebunden/drahtlos. Nicht auf
  Hardware verifiziert: Switch-MAC und -Port, VLAN, zuletzt gesehen und jedes WLAN-Feld: die
  Felder `essid`, `vlan`, `ap_mac`, `sw_mac`, `sw_port`, `signal`, `first_seen`, `last_seen` von `stat/sta` und das Gerätemerkmal
  `accessPoint` der Integration-API sind im Code als *unverified* markiert, sodass die Platzierung eines kabelgebundenen Clients an Switch und Port auf
  Feldern beruht, die noch keine Hardware bestätigt hat. In den eigenen Tests von DENIS (eine nachgebildete Konsole): kabelgebundene und WLAN-Clients, 800 Clients auf vier
  Seiten, eine Liste über der Grenze, Roaming zwischen zwei Access Points, eine ausgefallene Konsole, fehlerhafte Antworten und
  dass nie etwas anderes als ein Lesen gesendet wird.

### Wo ist es angeschlossen (4.4)

Ist das Lesen der Clients an, liest DENIS auch, woran jeder Access Point und Switch hängt, sodass die Karte keinen Access
Point mehr frei schweben lässt: Er wird unter sein Gateway oder seinen Switch gezeichnet, mit dem Port an diesem Switch, wenn die Konsole ihn nennt, oder mit
*WLAN-Mesh* markiert, wenn er über Funk an einem anderen Access Point hängt. Die Geräteseite eines WLAN-Clients sagt es in Worten: *WLAN
'Unifi' an Nano HD, Signal -54 dBm*, und darunter *Nano HD ist mit Ubiquiti Cloud Gateway Ultra verbunden*. Ein Gerät, das die Konsole
so platziert, hat keine Schaltfläche „Manuell zuordnen …“: Eine Person hat keinen Grund, es von Hand zu platzieren.

* **Lokales Konto:** `stat/device` gibt jedem Access Point oder Switch einen `uplink` (die MAC des Elternteils `uplink_mac`, das
  Medium `type`, der Port des Elternteils `uplink_remote_port`) oder einen `last_uplink`, wenn er jetzt offline ist. Die Form ist
  auf Hardware über die im Labor gesehenen Felder hinaus **unverified**; der eigene `uplink` des Gateways ist seine Internetseite und wird
  ignoriert.
* **Nur API-Schlüssel:** Die `uplinkDeviceId` (oder `uplink.deviceId`) der Integration-API wird verwendet, wenn die Geräteliste sie trägt;
  wenn nicht, wird nichts gezeichnet.
* **Nie geraten:** Nennt die Konsole kein Elternteil oder eines, das DENIS nicht kennt, bleibt das Gerät, wo es
  war (unter dem Kasten des Konnektors oder dem Gateway). Eine Schleife von Elternteilen wird durchtrennt. Ein Switch, den DENIS über SNMP liest, behält seinen eigenen Platz.
* **Port fehlt:** Nennt die Konsole das Elternteil, aber nicht den Port (`uplink_remote_port` fehlt), und ist das Elternteil ein
  Switch, den DENIS über SNMP liest, ergänzt ihn die [Port-Verknüpfung](../switches.md#port-verknüpfung-der-port-eines-access-points-oder-switches-den-ein-controller-nicht-genannt-hat)
  von diesem Switch, nur wenn genau ein Port passt.
* Die Linie auf der Karte sagt *vom Controller gemeldet*: Es ist das Wort der Konsole, kein Kabel, das DENIS gesehen hat, und nichts
  entscheidet deswegen über eine Reaktion oder lockert sie. `GET /api/topology/controller-clients` trägt es als `infra[].uplink`.

## Konfigurationsänderungen (4.6.0, Experimentell)

Aus, bis Sie für diesen Konnektor *Melden, wenn sich die an ein Gerät übertragene Konfiguration ändert (Experimentell)* ankreuzen. Alle
15 Minuten liest DENIS die Geräteliste der Site (`GET {prefix}/api/s/<site>/stat/device`) mit dem lokalen
Konto des Konnektors (nur GET, nichts wird geschrieben) und nimmt nur die ID und Konfigurationsversion (`cfgversion`) jedes Geräts. Es sagt,
**dass sich die Konfiguration, die der Controller an ein Gerät übertragen hat, geändert hat**, und für wie viele Geräte, nie, welches. Dies ist
eine **teilweise** Überwachung, und eine Änderung **kann auch auf eine Aktualisierung des Controllers oder eines Geräts folgen**. Ein hinzugefügtes oder
entferntes Gerät wird nicht als Konfigurationsänderung gemeldet. DENIS liest nie die Einstellungen der Site oder die WLAN-Netzwerke (sie enthalten
Geheimnisse). Es braucht das lokale Konto: Nur mit dem API-Schlüssel zeigt es „nicht angeboten“. Gemessen an einem Cloud Gateway Ultra
mit einem nanoHD (verifiziert; die Version der Network-Anwendung wurde nicht festgehalten); Einzelheiten, Grenzen und was noch offen ist:
[Konfigurationsänderungen](../config-changes.md#unifi-die-an-ein-gerät-übertragene-konfiguration).

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Quarantäne-Portprofil (Name oder ID, optional)**: Das Switch-Portprofil, das Sie im Controller für die Quarantäne angelegt haben: Sein natives Netzwerk ist Ihr Quarantäne-VLAN, und es führt keine getaggten Netzwerke. DENIS setzt einen Port darauf und setzt das alte Profil zurück, und sonst nichts: Was das VLAN erlaubt, entscheiden Ihre eigenen Regeln. DENIS legt nie ein Portprofil oder Netzwerk an und ändert keines. Lassen Sie das Feld leer, um die Port-Quarantäne für diesen Controller auszuschalten.
- **Diese MAC-Adressen nie blockieren**: Adressen, die DENIS nie sperrt und von denen es nie einen Switch-Port wegverschiebt. Führen Sie hier DENIS selbst, Ihr Gateway und den Controller auf sowie jedes andere Gerät, das DENIS nie abschneiden darf: Ein Switch-Port mit einem davon dahinter wird abgelehnt.
- **DENIS erlauben, auf dieser Konsole Firewall-Richtlinien anzulegen**: Standardmäßig aus. Ist es an und meldet sich DENIS mit einem API-Schlüssel an, kann DENIS eigene Firewall-Richtlinien hinzufügen (nur sperrend, mit dem Namen denis-... und dem Vermerk DENIS managed), sie an die erste Stelle der Reihenfolge ihres Zonenpaars setzen und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisrichtlinie an und ändert nie eine Richtlinie, Zone oder ein Netzwerk, das es nicht angelegt hat. Eine falsche Sperre kann Datenverkehr abschneiden.
- **Melden, wenn sich die an ein Gerät übertragene Konfiguration ändert (Experimentell)** (4.6.0): Standardmäßig aus. Nur lesend: Alle 15 Minuten liest DENIS die Konfigurationsversion, die der Controller jedem Gerät der Site gibt, mit dem lokalen Konto (nicht dem API-Schlüssel) und sagt, wenn sich die an ein Gerät übertragene Konfiguration geändert hat. Es behält nur kurze Fingerabdrücke und die Zahl der Geräte, nie Namen, Adressen oder Einstellungen. Die Version ändert sich auch nach einer Aktualisierung des Controllers oder eines Geräts. Siehe [Konfigurationsänderungen](../config-changes.md#unifi-die-an-ein-gerät-übertragene-konfiguration).

<!-- source-sha256: 59471a769470ff2859dee9384a5ed5c8c005ffea62a50886c01308405c010309 -->
