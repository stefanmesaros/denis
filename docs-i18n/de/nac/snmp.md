# Port-Steuerung: SNMP v2c und v3 (Port abschalten und Quarantäne-VLAN) auf Switches (Cisco Catalyst, D-Link und andere)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/snmp.md).*

Status je Switch:

| Switch | Status |
|---|---|
| **Cisco Catalyst 2960-X** (getestet: WS-C2960X-48TS-L, IOS 15.2(7)E4) | **Auf echter Ausrüstung validiert**, mit SNMPv2c und mit SNMPv3 (SHA-1, AES-128, `authPriv`): Lesen, einen Port deaktivieren, einen Port in ein Quarantäne-VLAN verschieben, Aufheben, Verlängern der Zeit, die Schaltfläche Aufheben, die Ablehnung eines Uplinks und das Zuordnen eines Geräts, das sich über LLDP ankündigt. |
| **D-Link DGS-1100** (getestet: DGS-1100-08V2, Firmware 1.00.015) | **Teilweise getestet.** Das Lesen der Ports und das Aus- und Einschalten eines Ports über `ifAdminStatus` funktionieren. Dieses Modell beantwortet SNMP nur für die Systemgruppe und die Schnittstellentabelle: keine Weiterleitungstabelle und kein LLDP, daher kann DENIS Geräte dahinter nicht selbst zuordnen (Sie ordnen sie von Hand zu), und es hat keine VLAN-Objekte, daher gibt es kein Quarantäne-VLAN. Dies ist eine Grenze des Modells. |
| Jeder andere verwaltete Switch | Lesen über SNMPv2c und SNMPv3 sowie `ifAdminStatus` folgen denselben Standardtabellen und sollten funktionieren. Auf anderen Fabrikaten **nicht getestet**. Der VLAN-Wechsel auf einem Switch, der nicht Cisco IOS ist (`dot1qPvid`), läuft nur über die **[experimentelle generische SNMP-Steuerung](#experimentell-generische-snmp-steuerung-jeder-switch-der-nicht-cisco-ios-ist)** (4.3): standardmäßig aus, nach einem bestandenen Schreibtest. Nur gegen nachgebildete Switches getestet; **noch kein Modell ist validiert**. |

Wird je Switch konfiguriert, nicht über die allgemeine Liste *Connector hinzufügen* (es ist älter als diese): *Netzwerk → Ausstattung → + Switch
hinzufügen…*. Die beiden Aktionen, die einen Switch ändern, sind **Port deaktivieren** und **Port in das Quarantäne-VLAN verschieben**. Die
Seite hat für jeden getesteten Switch eine Schnelleinrichtung und danach die Einzelheiten, die für jeden Switch gelten.

* [Schnelleinrichtung: Cisco Catalyst 2960-X](#schnelleinrichtung-cisco-catalyst-2960-x)
* [Schnelleinrichtung: D-Link DGS-1100](#schnelleinrichtung-d-link-dgs-1100)
* [Was jede Aktion auf einem Switch tut](#was-jede-aktion-auf-einem-switch-tut)
* [Experimentell: generische SNMP-Steuerung (jeder Switch, der nicht Cisco IOS ist)](#experimentell-generische-snmp-steuerung-jeder-switch-der-nicht-cisco-ios-ist)

## Was gesperrt wird

Ein einzelner physischer Access-Port eines Switches, durch Ausschalten von `ifAdminStatus` (MIB-II, OID `1.3.6.1.2.1.2.2.1.7`) für den
`ifIndex`, an dem die MAC des Geräts in der letzten Abfrage gelernt wurde. Alles andere, was am selben Port steckt, wird ebenfalls
abgeschnitten: Der Dialog listet auf, was DENIS darüber weiß, bevor Sie bestätigen.

## Schnelleinrichtung: Cisco Catalyst 2960-X

**Verifiziert mit:** Cisco Catalyst 2960-X, IOS 15.2, SNMPv3 `authPriv` (SHA-1, AES-128) und SNMPv2c mit einer Schreib-Community; das Ausschalten eines Ports und das Verschieben in das Quarantäne-VLAN wurden im Labor des Eigentümers verifiziert.

Getestet auf einem Catalyst WS-C2960X-48TS-L mit IOS 15.2(7)E4, SNMPv2c und SNMPv3 (SHA-1, AES-128, `authPriv`). Andere
Catalyst-Modelle und IOS-15.x-Versionen verwenden dieselben MIBs und sollten funktionieren; sie wurden nicht ausprobiert.

**Was im Pfad sein muss.** Eine Switch-Port-Aktion wirkt auf den Port, an dem das Gerät steckt, daher muss das Gerät an einem
**Access-Port dieses Switches** angeschlossen sein (direkt oder über einen nicht verwalteten Mini-Switch, vor dem DENIS warnt).
DENIS erreicht die Verwaltungsadresse des Switches über UDP 161 vom DENIS-Server aus. Ein Gerät, das das Netzwerk nur
über einen anderen Switch erreicht, braucht auch diesen Switch hinzugefügt. Datenverkehr muss keine Firewall passieren.

1. **Auf dem Switch** (Beispiel-DENIS-Server `192.0.2.10`; ersetzen Sie die Namen, Passwörter und die Adresse). Verwenden Sie SNMPv3, wo
   Sie können; die v2c-Zeilen sind für einen Switch, den Sie nicht auf v3 umstellen können.

   SNMPv3 (IOS 15.x bietet nur SHA-1 und AES-128):
   ```
   lldp run
   ip access-list standard DENIS-SNMP
    permit 192.0.2.10
    deny any log
   snmp-server view DENIS-READ iso included
   snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
   snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
   snmp-server group DENIS-RO v3 priv read DENIS-READ access DENIS-SNMP
   snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ access DENIS-SNMP
   snmp-server group DENIS-RW v3 priv read DENIS-READ write DENIS-WRITE access DENIS-SNMP
   snmp-server user denis-ro DENIS-RO v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
   snmp-server user denis-rw DENIS-RW v3 auth sha <auth password> priv aes 128 <privacy password> access DENIS-SNMP
   ```
   SNMPv2c:
   ```
   lldp run
   ip access-list standard DENIS-SNMP
    permit 192.0.2.10
    deny any log
   snmp-server view DENIS-WRITE 1.3.6.1.2.1.2.2.1.7 included
   snmp-server view DENIS-WRITE 1.3.6.1.4.1.9.9.68.1.2.2.1.2 included
   snmp-server community <long random read community> RO DENIS-SNMP
   snmp-server community <long random write community> view DENIS-WRITE RW DENIS-SNMP
   ```
   Was diese bewirken: Der Lesebenutzer oder die Lese-Community liest alles, was DENIS abfragt (Ports, MAC-Tabelle je VLAN, LLDP, CDP, Trunk-Modus, VLAN-Liste); der Schreibbenutzer oder die Schreib-Community darf **nur** `ifAdminStatus` (einen Port ausschalten) und `vmVlan`
   (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`, einen Access-Port in ein anderes VLAN verschieben) schreiben. **Die `vmVlan`-Zeile ist für das Quarantäne-VLAN nötig**: Ohne sie wird das Verschieben abgelehnt. Beide sind durch die Zugriffsliste auf die Adresse des DENIS-Servers beschränkt. Lassen Sie
   die `vmVlan`-Zeile weg, wenn Sie das Quarantäne-VLAN nie verwenden werden. `lldp run` lässt DENIS ein Gerät, das sich
   über LLDP ankündigt (ein Telefon, ein Access Point, ein Laptop mit LLDP), namentlich zuordnen; lassen Sie CDP an (der Standard), weil DENIS es nur verwendet, um
   einen Port abzulehnen, hinter dem Netzwerktechnik liegt. `snmp-server ifindex persist` hält die Portnummern über einen
   Neustart hinweg gleich und ist eine sinnvolle Ergänzung.

   Die Zeilen `snmp-server user` erscheinen nicht in `show running-config`; `show snmp user` listet sie auf. Ein Ändern von
   `snmp-server engineID` macht sie ungültig: Legen Sie die Benutzer neu an.
2. **Quarantäne-VLAN (nur wenn Sie es wollen).** Legen Sie das VLAN an, geben Sie ihm einen DHCP-Bereich und die Dienste, die ein Gerät in Quarantäne
   braucht (DNS, NTP, Ihren Remediation-Server), dazu die Regeln, die Sie dort wollen. DENIS legt nichts davon an.
   ```
   vlan 99
    name denis-quarantine
   ```
   Setzen Sie von Hand ein Testgerät an einen Port in diesem VLAN und prüfen Sie, dass es eine Adresse bekommt und diese Dienste erreicht.
3. **In DENIS:** *Netzwerk → Ausstattung → + Switch hinzufügen…*: **Name**, **Adresse** (`192.0.2.2` oder `192.0.2.2:1161` für einen anderen
   Port), **SNMP-Version**.
   * *SNMPv3:* unter **Lesebenutzer**: **Benutzername** `denis-ro`, **Sicherheitsstufe** `authPriv`, **Authentifizierungsprotokoll**
     *SHA-1* (ein einfaches `sha` auf dem Switch bedeutet SHA-1, nicht SHA-256), **Authentifizierungspasswort**, **Datenschutzprotokoll**
     *AES-128*, **Datenschutzpasswort**. Öffnen Sie **DENIS erlauben, Ports auf diesem Switch zu deaktivieren** und geben Sie den **Schreibbenutzer**
     `denis-rw` mit derselben Stufe und denselben Protokollen und seinen Passwörtern ein.
   * *SNMPv2c:* **SNMP-Community (nur lesend)**; öffnen Sie **DENIS erlauben, Ports auf diesem Switch zu deaktivieren** und geben Sie die
     **SNMP-Write-Community** ein.
   * Lassen Sie **Cisco: Weiterleitungstabelle pro VLAN** auf *Automatisch*. Lassen Sie **Diesen Switch regelmäßig lesen** angekreuzt (die Port-Steuerung
     braucht, dass der Switch gelesen wird; DENIS könnte sonst nicht bemerken, dass ein Port zurückkommt).
   * Für die Quarantäne: Öffnen Sie **Quarantäne per VLAN**, geben Sie das **Quarantäne-VLAN** (`99`) ein und kreuzen Sie **Ich habe
     dieses VLAN getestet** nur an, nachdem Schritt 2 funktioniert hat. Ohne den Haken bietet der Switch keine Quarantäne an.
   * Speichern Sie und drücken Sie dann **Jetzt lesen**. Es muss Ports, Nachbarn und MAC-Adressen melden. Fehlt ein anderes VLAN als 1,
     siehe *Wenn etwas fehlschlägt* unten.
4. **Einstellungen → Reaktionsrichtlinie:** Kreuzen Sie *Administratoren erlauben, Geräte aus DENIS zu blockieren* an (und sehen Sie sich die Begrenzung der
   Sperren pro Stunde an). Das Deaktivieren eines Ports und der VLAN-Wechsel sind auf diesem Switch validiert, mit SNMPv2c und mit SNMPv3 (SHA-1,
   AES-128), und brauchen keinen Laborschalter.
5. **Probieren Sie es an einem harmlosen Gerät.** Öffnen Sie das Fenster eines Testclients, *Reagieren …* → *Port deaktivieren*, Dauer **5 Minuten**, geben Sie
   den Namen des Ports ein (zum Beispiel `Gi1/0/5`), Ihre Begründung und Ihr Passwort. Erwartet: Der Client verliert seinen Link;
   `show interfaces Gi1/0/5 status` sagt *disabled*; `show running-config interface Gi1/0/5` zeigt `shutdown`. Nach den fünf
   Minuten (plus etwa 30 Sekunden) kommt der Port von selbst zurück. Probieren Sie dann **Aufheben** vor dem Ende und **Verlängern …** (die
   Restzeit verlängern oder ein neues Ende ab jetzt setzen). Für die Quarantäne: *Reagieren …* → den Port in das Quarantäne-VLAN verschieben;
   `show vlan id 99` listet den Port auf; das Aufheben setzt ihn exakt in sein VLAN zurück.

**Wenn etwas fehlschlägt**

* *Das Verschieben in die Quarantäne wird vom Switch abgelehnt, oder ein Fehler bei Jetzt lesen sagt, das Schreiben sei abgelehnt worden:* Die Schreib-View muss
  `1.3.6.1.4.1.9.9.68.1.2.2.1.2` (`vmVlan`, `vmMembershipEntry.2`) ebenso wie `ifAdminStatus`
  (`1.3.6.1.2.1.2.2.1.7`) enthalten. Eine Schreib-View nur mit `ifAdminStatus` schaltet Ports aus, lässt aber jedes Verschieben in die Quarantäne fehlschlagen.
  Prüfen Sie `show snmp group` (welche View die Schreibgruppe verwendet) und `show snmp view | include DENIS`.
* *Port deaktivieren und das Verschieben in die Quarantäne fehlen im Dialog Reagieren:* Der Switch hat in DENIS keine Schreib-Zugangsdaten.
  Bei SNMPv2c brauchen die Port-Aktionen die **SNMP-Write-Community**; ohne sie erscheinen sie einfach nicht, ohne Fehler.
* *„The switch rejected the authentication“:* Das Authentifizierungsprotokoll auf dem Switch und in DENIS muss dasselbe sein. IOS
  15.x: nur SHA-1 und AES-128. Ein falsches **Datenschutz**passwort führt meist zu gar keiner Antwort statt zu einem Fehler.
* *„No answer from the device“:* UDP 161 vom DENIS-Server, die Zugriffsliste, der Benutzername oder die Community.
* *Geräte in VLAN 20 werden nicht zugeordnet:* Bei SNMPv3 braucht die Lesegruppe die
  Zeile `snmp-server group DENIS-RO v3 priv context vlan- match prefix read DENIS-READ ...` oben; bei v2c verwendet das Lesen
  je VLAN `<community>@<vlan>`. Drücken Sie **Jetzt lesen** und sehen Sie sich die Karte des Switches an.
* *Die Karte des Switches nennt VLANs, die nicht geantwortet haben:* Ein VLAN ohne Port im Zustand up hat auf IOS keine Weiterleitungstabelle und bleibt
  stumm (`show spanning-tree vlan 20` sagt, die Instanz existiert nicht); das ist normal. DENIS liest die anderen VLANs und
  lehnt in 4.2.4 eine Port-Aktion nur auf einem Port ab, der ein VLAN führt, das es nicht lesen konnte.
* Die vollständige Tabelle (Text auf der Karte des Switches, Ursache, Prüfung, Behebung) mit den `show`-Befehlen und einem `snmpwalk`-Test steht in
  [Switches: Fehlerbehebung bei einem Cisco-Switch](../switches.md#fehlerbehebung-bei-einem-cisco-switch).
* *Ein Port wird abgelehnt:* der Port, hinter dem DENIS oder das Gateway liegt, der Weg zum Switch selbst, `Fa0`, ein Mirror-Port; beim
  VLAN-Wechsel außerdem ein Trunk, ein EtherChannel-Mitglied, mehr als ein Gerät, ein Voice-VLAN, 802.1X oder MAC-Authentifizierung. Der
  Plan nennt den Grund. Ein Uplink, ein Trunk, ein EtherChannel-Mitglied oder ein Port mit einem CDP-Nachbarn kann **nur von Hand**
  ausgeschaltet werden, mit je einer abzuhakenden Warnung (siehe [Switches](../switches.md#ports-die-keine-einfachen-access-ports-sind-nur-von-hand-mit-abzuhakenden-warnungen)).
* *Ein Port ist nach einem Neustart des Switches wieder da:* DENIS ändert nur die laufende Konfiguration und speichert nie; ein Neustart bringt
  den Port in seinen gespeicherten Zustand zurück. DENIS hält beim Anwenden die Laufzeit des Switches (`sysUpTime`) fest; wenn das Zurücklesen die
  Änderung verschwunden und die Laufzeit kleiner findet, wird die Aktion als entfernt geschlossen, mit dem Grund *the device restarted* (das Zustandsprotokoll
  sagt `device_restarted`).
* *„Neue Engine-ID bestätigen“ in der Zeile des Switches:* Die SNMP-Engine-ID des Switches hat sich geändert (ersetzt, zurückgesetzt, oder jemand
  antwortet an seiner Stelle). Prüfen Sie und bestätigen Sie sie dann unter *Netzwerk → Ausstattung*.

## Schnelleinrichtung: D-Link DGS-1100

Getestet auf einem DGS-1100-08V2, Firmware 1.00.015, SNMPv2c. Andere DGS-1100-Modelle und Firmware sollten sich gleich verhalten,
wurden aber nicht ausprobiert. Diese Serie hat kein SNMPv3.

**Was dieser Switch für DENIS kann und nicht kann.** Über SNMP liefert er nur die Systemgruppe und die Schnittstellentabelle. Also:

* DENIS liest seine **Ports** (Namen `port1` bis `port8`, Link, ein oder aus) und kann einen Port über `ifAdminStatus`
  **aus- und einschalten**. Dies wurde mit der Schreib-Community ausprobiert: Das SET wurde angenommen und zurückgelesen, und der Port kam mit
  einem SET zurück auf ein. Ein SET mit der **Lese**-Community bekommt gar keine Antwort (Stille, kein Fehler) und ändert nichts.
* Er liefert **keine Weiterleitungstabelle, kein LLDP und keine VLAN-Objekte**, daher **kann DENIS nicht sehen, welches Gerät an welchem Port ist**. Ein
  Plan aus dem Fenster eines Geräts wird mit „keine Weiterleitungstabelle“ abgelehnt, bis Sie das Gerät von Hand einem Port zuordnen
  (unten). Auf diesem Switch gibt es **kein Quarantäne-VLAN**.

**Was im Pfad sein muss.** Das Gerät muss an diesem Switch stecken, und DENIS muss die Adresse des Switches über
UDP 161 erreichen.

1. **Auf dem Switch:** Schalten Sie in der Weboberfläche SNMP ein und legen Sie zwei Communities an: eine **nur lesende** und eine **getrennte
   lesend-schreibende**, lang und zufällig; wenn der Switch sie auf die Adresse des DENIS-Servers beschränken kann, tun Sie das. (Die Menünamen
   unterscheiden sich zwischen Firmware-Versionen; verwenden Sie den SNMP-Abschnitt der Weboberfläche oder das Handbuch Ihrer Firmware.) Verwenden Sie
   wenn möglich ein Verwaltungs-VLAN: SNMPv2c sendet die Communities unverschlüsselt.
2. **In DENIS:** *Netzwerk → Ausstattung → + Switch hinzufügen…*: **Name**, **Adresse**, **SNMP-Version** *SNMPv2c*, **SNMP-Community
   (nur lesend)**. Lassen Sie **Cisco: Weiterleitungstabelle pro VLAN**, wie es ist (es gilt nicht). Öffnen Sie **DENIS erlauben, Ports auf
   diesem Switch zu deaktivieren** und geben Sie die **SNMP-Write-Community** ein. Speichern Sie und drücken Sie **Jetzt lesen**: Es meldet die Ports und keine
   MAC-Adressen.
3. **Einstellungen → Reaktionsrichtlinie:** Kreuzen Sie *Administratoren erlauben, Geräte aus DENIS zu blockieren* an. Die Port-Steuerung (Netzwerk → Ausstattung, die
   Port-Karte des Switches) ist auf diesem Switch validiert. Das Zuordnen eines Geräts von Hand ist **experimentell** und braucht *Experimentelle
   Aktionen erlauben (Laborbetrieb)*.
4. **Ordnen Sie das Gerät von Hand zu.** Öffnen Sie das Fenster des Geräts, *Ort und Reaktion* → **Manuell zuordnen …**: Wählen Sie den Switch und
   den Port (die Liste zeigt einfache Access-Ports mit Link), fügen Sie eine Notiz hinzu, speichern Sie. Das Fenster sagt dann *von Hand zugeordnet*.
   Die Zuordnung gilt **30 Tage** oder bis sich der Link des Ports ändert (DENIS liest `ifLastChange`) und kann geändert,
   erneut bestätigt oder gelöscht werden.
5. **Erster Test.** *Reagieren …* → *Port deaktivieren* für **5 Minuten** bei einem Testclient. Der Plan zeigt eine Warnung, die angekreuzt
   werden muss („DENIS cannot verify what is on this port“); geben Sie den Namen des Ports (`port3`), Ihre Begründung und Ihr Passwort ein. Der
   Client verliert seinen Link und bekommt ihn am Ende oder bei **Aufheben** zurück.

**Wenn etwas fehlschlägt:** „keine Weiterleitungstabelle“ bedeutet, dass das Gerät nicht zugeordnet ist; „learned on more than one port“ und Ähnliches
gelten hier nicht. Eine Zuordnung wird abgelehnt, wenn der Port keinen Link hat, wenn er ein Uplink ist oder einen Nachbarn hat oder wenn
ein anderer Switch, den DENIS liest, sagt, dass das Gerät anderswo ist. Antwortet ein Switch auf eine größere Anfrage mit `tooBig`, fragt DENIS
weniger Zeilen ab (dieser Switch tut das).

## Was jede Aktion auf einem Switch tut

| Aktion | Was DENIS schreibt | Rückgängig | Wie verifiziert |
|---|---|---|---|
| **Port deaktivieren** | `ifAdminStatus` **eines** Ports auf *down*, nach dem eingetippten Portnamen, dem Passwort und einem frischen Lesen des Switches. | Der Port wird am Ende der Zeit, bei **Aufheben** oder bei **Aktivieren** wieder auf *up* gesetzt. Nur ein Port, den DENIS ausgeschaltet hat, wird je eingeschaltet. | DENIS liest den Port nach dem Schreiben zurück; der stündliche Job liest ihn erneut. |
| **In das Quarantäne-VLAN verschieben** (Cisco) | `vmVlan` **eines** Access-Ports auf Ihr Quarantäne-VLAN. Auf einem Switch, der nicht Cisco ist: `dot1qPvid`, nur über die [experimentelle generische SNMP-Steuerung](#experimentell-generische-snmp-steuerung-jeder-switch-der-nicht-cisco-ios-ist) (nicht auf echter Ausrüstung ausprobiert). | Das vorherige VLAN des Ports wird festgehalten und **nur dann zurückgeschrieben, wenn der Port noch im Quarantäne-VLAN ist**. | Dasselbe Zurücklesen und dieselbe stündliche Prüfung. |
| Ein Gerät blockieren, einen Datenfluss sperren, Sitzungen beenden | Nicht angeboten: Ein Switch kann das nicht. | | |

* **Eine Dauer** (Minuten, Stunden, Tage oder dauerhaft; der Standard ist eine Stunde). Eine dauerhafte Aktion braucht einen Haken. Ist
  die Zeit abgelaufen, setzt DENIS den Port zurück, auch wenn die Port-Steuerung ausgeschaltet ist; der Ablaufjob wartet 30 Sekunden länger
  als die eingestellte Zeit und läuft nur auf dem aktiven HA-Knoten.
* **Verlängern** verlängert die Restzeit oder setzt ein neues Ende ab jetzt ([wie](../enforcement.md#aktive-reaktionen)) und braucht Ihr Passwort. **Aufheben** braucht kein Passwort.
* **Drift:** Ein Port, den jemand inzwischen geändert hat (`no shutdown`, ein anderes VLAN), wird als *anderswo entfernt* festgehalten und
  von DENIS nie zurückgeändert. Eine nicht eingetroffene Antwort lässt die Aktion *nicht bestätigt*: Verwenden Sie **Jetzt prüfen**.
* **Persistenz:** Die Änderung steht nur in der laufenden Konfiguration; DENIS speichert sie nie. Ein Neustart des Switches bringt den Port
  in seinen gespeicherten Zustand zurück.

## Einrichtung allgemein

1. Legen Sie auf dem Switch **eigene Schreib-Zugangsdaten** an: vorzugsweise einen **SNMPv3-Schreibbenutzer** (siehe
   [switches.md](../switches.md#snmpv3) und die Cisco-IOS-Schritte oben), sonst eine eigene **Schreib-Community** (verwenden Sie
   nicht die nur lesende für die Abfrage wieder). Beschränken Sie sie auf eine Zugriffsliste, die nur die Adresse des DENIS-Servers zulässt, und, wenn
   der Switch SNMP-Views unterstützt, auf das Schreiben von nur `ifAdminStatus` (auf einem Cisco-Switch auch `vmVlan`,
   `1.3.6.1.4.1.9.9.68.1.2.2.1.2`, für den Wechsel in das Quarantäne-VLAN).
2. *Netzwerk → Ausstattung* → den Switch bearbeiten → „DENIS erlauben, Ports auf diesem Switch zu deaktivieren“ öffnen →
   den Schreibbenutzer und seine Passwörter (SNMPv3) oder die Schreib-Community (SNMPv2c) eingeben.
3. *Einstellungen → Reaktionsrichtlinie*: „Administratoren erlauben, Geräte aus DENIS zu blockieren“ einschalten.

## Zugangsdaten

Je Switch eine von zwei Arten, neben den Lese-Zugangsdaten dieses Switches gespeichert:

* **SNMPv3 (empfohlen):** ein **Schreibbenutzer** mit eigener Sicherheitsstufe, eigenen Protokollen und Passwörtern, getrennt vom
  Lesebenutzer. Die Nachricht ist signiert (und bei `authPriv` verschlüsselt), sodass beim Deaktivieren oder Aktivieren eines Ports nichts Brauchbares
  im Klartext übertragen wird. Die Passwörter werden verschlüsselt gespeichert, nie zurückgegeben und nie protokolliert. An einen auf SNMPv3 eingestellten Switch wird
  nie mit einer Community geschrieben.
* **SNMPv2c:** eine Schreib-Community-Zeichenkette. Sie wird bei jedem Deaktivieren oder Aktivieren eines Ports **unverschlüsselt** übertragen, genau
  wie die Lese-Community bei der Abfrage; das Switch-Formular sagt das.

Die Port-Steuerung über SNMPv3 ist auf dem Catalyst 2960-X validiert (SHA-1, AES-128, `authPriv`) und nicht mehr experimentell:
Seit 4.2 braucht sie kein *Experimentelle Aktionen erlauben (Laborbetrieb)*, wie SNMPv2c. Andere Switch-Modelle bleiben wie oben beschrieben
(sollten funktionieren, nicht getestet).

Lehnt der Switch die Zugangsdaten ab, bevor er die Anfrage ansieht (falscher Benutzer, falsches Passwort oder falsche Stufe), meldet DENIS eine
Ablehnung, und nichts wurde geändert; kommt keine Antwort zurück, ist das Ergebnis „nicht bestätigt“, und der Port wird erneut gelesen.

### SNMPv3 auf einem anderen Switch

Legen Sie einen zweiten SNMPv3-Benutzer mit `authPriv` an (SHA-256 oder SHA-512 und AES-128, wo angeboten), setzen Sie ihn in eine Gruppe, deren Schreib-View nur `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) und für den Wechsel in das Quarantäne-VLAN auf einem Cisco-Switch `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`) enthält, erlauben Sie nur der Adresse des DENIS-Servers, ihn zu verwenden, und geben Sie
ihn im Switch-Formular ein. DES und MD5 werden nicht unterstützt.

## Cisco IOS (Catalyst 2960-X und Familie)

* **Standort in jedem VLAN.** Die Weiterleitungstabelle wird einmal je VLAN über `<community>@<vlan>` gelesen (SNMPv3: der
  Kontext `vlan-<n>` mit demselben Benutzer; Einstellung *Cisco: Weiterleitungstabelle pro VLAN*, standardmäßig automatisch), sodass ein Gerät in VLAN 20 gefunden wird, nicht nur eines in VLAN 1.
* **Abgelehnt, was immer bestätigt wird:** der Port-Channel selbst (kein physischer Port); der Verwaltungsport `Fa0`.
* **Nur von Hand, mit einer Warnung, die beim Plan und erneut beim Anwenden anzukreuzen ist** (4.2; nie vorgeschlagen, nie automatisiert): ein
  802.1Q-Trunk (CISCO-VTP-MIB `vlanTrunkPortDynamicStatus`), auch mit nur einer MAC; ein Port, dessen Trunk-Modus der Switch nicht
  gemeldet hat, sofern nicht genau ein Gerät und kein Nachbar dahinter liegt (ein Endgerät, das sich ankündigt, etwa ein Laptop, ist
  das Gerät, kein Nachbar); ein EtherChannel-Mitglied; ein Port mit einem CDP-Nachbarn (auch der Port eines Cisco-IP-Telefons); mehr
  als 24 MACs (lässt sich senken, `trunk_mac_threshold`).
* **Erneutes Lesen bei der Bestätigung.** Direkt vor dem SET wird die Weiterleitungstabelle des Switches erneut gelesen; ein Gerät, das
  ausgesteckt, ersetzt oder umgesteckt wurde, oder ein hinzugekommenes zweites Gerät stoppt die Sperre, ohne etwas zu ändern.
* **Schreib-View.** `snmp-server community <rw> view <view> RW <acl>` (SNMPv2c) oder die Schreibgruppe oben (SNMPv3), mit einer
  View, die nur `ifAdminStatus` (`1.3.6.1.2.1.2.2.1.7`) und für den Wechsel in das Quarantäne-VLAN `vmVlan` (`1.3.6.1.4.1.9.9.68.1.2.2.1.2`) enthält; das SET ändert nur die laufende Konfiguration, und DENIS speichert sie nie.
* Die MIB-Objekte für die VLAN-Liste, den Trunk-Modus, die Link-Aggregation und CDP antworteten auf dem 2960-X wie erwartet; auf einem anderen
  Modell oder einer anderen IOS-Version führt eine Tabelle, die nicht antwortet, dazu, dass DENIS vor dem Port warnt (`class_unknown`), statt zu raten.

## Der Reaktionsdialog (4.1): einen Port deaktivieren oder in das Quarantäne-VLAN verschieben

Jeder Switch erscheint auch im Reaktionsdialog (Reagieren, von einem Gerät, einem Port oder einem Vorfall aus) als
Konnektor `snmp:<switch id>`. Zwei Aktionen sind gebaut; die Port-Schaltflächen auf der Port-Karte des Switches (Netzwerk → Ausstattung) funktionieren genau wie
zuvor und teilen dieselben Ablehnungen. Der Dialog fügt hinzu, was jede Reaktion hat (siehe [Durchsetzung](../enforcement.md)):

* **Eine Dauer**: Minuten, Stunden, Tage oder dauerhaft. Der Standard ist **eine Stunde**. Eine dauerhafte Aktion trägt eine zusätzliche
  Warnung und ein anzukreuzendes Kästchen. Ist die Zeit abgelaufen, setzt DENIS den Port **exakt so zurück, wie er war**, auch wenn die Port-Steuerung
  ausgeschaltet ist; der Ablaufjob wartet 30 Sekunden länger als die eingestellte Zeit und läuft nur auf dem aktiven HA-Knoten. Jemand
  kann sie auch jederzeit von Hand aufheben (Aktive Reaktionen).
* **Ein gespeicherter Plan**, der einmal, innerhalb von zwei Minuten, nur von der Person verwendet werden kann, für die er erstellt wurde.
* **Eine Aktion je physischem Port.** Ein zweiter Plan auf einem Port mit aktiver Aktion wird abgelehnt, welche Aktion es auch
  ist, ebenso ein Port, den die alten Wege deaktiviert haben.
* **Der eingetippte Name des Ports** zur Bestätigung (dies ist eine Aktion mit hohem Risiko).
* **Schritte und Undo-Daten**: Was DENIS gelesen hat, bevor es geschrieben hat (der vorherige Admin-Status oder das VLAN des Ports), wird mit der
  Aktion aufbewahrt und ist das, was ein Aufheben wiederherstellt. DENIS liest den Port direkt vor dem Schreiben erneut.
* **Zurücklesen und Drift**: Nach dem Schreiben liest DENIS den Port; der stündliche Abgleichjob liest ihn erneut. Ein Port, den
  jemand inzwischen geändert hat, wird als *anderswo entfernt* festgehalten und **von DENIS nie zurückgeändert**.

Beide Aktionen brauchen die Schreib-Zugangsdaten des Switches (SNMPv3-Schreibbenutzer oder v2c-Schreib-Community, wie oben), und der Switch muss
regelmäßig gelesen werden.

### Port deaktivieren (`if_admin_status`)

Dieselben Ablehnungen, dasselbe erneute Lesen der Weiterleitungstabelle und dieselben anzukreuzenden Warnungen
(mehrere Geräte, ein Nachbar, der kein Switch ist, nichts gesehen) wie bei der alten Schaltfläche, und seit 4.10.1
eine für einen DNS- oder Verzeichnisserver hinter dem Port. Auf dem Catalyst 2960-X validiert und früher für das SET
und das Zurücklesen auf dem D-Link-Switch validiert (2026-10-01). Undo-Daten: Der Port war **ein** (DENIS deaktiviert
nie einen Port, der bereits aus ist).

### Quarantäne per VLAN (`access_vlan`)

DENIS verschiebt **einen Access-Port** in ein Quarantäne-VLAN, das **Sie** gebaut haben, und verschiebt ihn zurück. Es legt nie das VLAN, seinen
DHCP-Bereich, sein Gateway oder eine Regel an und bearbeitet nie eine VLAN-Liste.

Einrichtung je Switch (*Netzwerk → Ausstattung* → den Switch bearbeiten → *Quarantäne per VLAN*):

1. Legen Sie auf dem Switch das VLAN an (zum Beispiel 99) und geben Sie ihm DHCP und die Dienste, die ein Gerät in Quarantäne braucht (DNS,
   NTP, Ihren Remediation-Server), dazu die Regeln, die Sie darauf wollen. Nichts davon ist Sache von DENIS.
2. Setzen Sie ein Testgerät an einen Port in diesem VLAN und prüfen Sie, dass es eine Adresse bekommt und diese Dienste erreicht.
3. Geben Sie die VLAN-Nummer ein (2 bis 4094, nicht 1002 bis 1005) und kreuzen Sie *Ich habe dieses VLAN getestet* an. **Ohne den Haken bietet der Switch
   keine Quarantäne an.** Ein Ändern der Nummer entfernt den Haken.

Was DENIS schreibt: auf einem **Cisco-IOS**-Switch `vmVlan` (CISCO-VLAN-MEMBERSHIP-MIB, `1.3.6.1.4.1.9.9.68.1.2.2.1.2.<ifIndex>`,
INTEGER); auf **jedem anderen Switch** `dot1qPvid` (Q-BRIDGE-MIB, `1.3.6.1.2.1.17.7.1.4.5.1.1.<bridge port>`, Gauge32), wobei der
Bridge-Port über `dot1dBasePortIfIndex` gefunden wird. Auf einem Switch, der nicht Cisco ist, ändert sich nur das VLAN des Ports. Manche Switches
brauchen auch, dass der Port ein ungetaggtes Mitglied des neuen VLAN ist, was DENIS nicht tut (siehe die Liste unten). Der Wechsel auf einem
Cisco-Switch ist auf dem 2960-X validiert; das Schreiben von `dot1qPvid` ist auf **keinem** echten Switch ausprobiert, und seit 4.3 läuft es
nur über die [experimentelle generische SNMP-Steuerung](#experimentell-generische-snmp-steuerung-jeder-switch-der-nicht-cisco-ios-ist),
mit eigener Zustimmung, Schreibtest, Nachweisen und Zurücklesen der VLAN-Portlisten.

**Abgelehnt, was immer angekreuzt wird** (dieselbe harte Liste wie beim Deaktivieren eines Ports, plus diese):

* ein Trunk-Port oder ein Mitglied eines EtherChannel oder einer Link-Aggregation (kein einzelnes Access-VLAN zu ändern: schalten Sie ihn stattdessen von Hand
  aus), der Verwaltungsport, ein Mirror-Port, der Port, an dem DENIS selbst oder das Gateway sitzt;
* ein Uplink, ein Port mit einem CDP-Nachbarn oder ein Port, dessen Art der Switch nicht gesagt hat, trägt dieselben anzukreuzenden Warnungen wie
  beim Ausschalten eines Ports und wird ohnehin abgelehnt, wenn mehr als ein Gerät dahinter liegt (unten);
* ein Port mit **mehr als einem Gerät** dahinter (ein Hub, ein Telefon mit PC) oder einem LLDP-Nachbarn darauf (ein Telefon oder ein
  Access Point) oder mit auf ihm gelerntem Datenverkehr aus mehr als einem VLAN oder mit nur teilweise gelesenen Tabellen;
* ein **Voice-VLAN** am Port (Cisco `vmVoiceVlanId`); ein Cisco-Switch, der nicht antwortet, wird ebenfalls abgelehnt;
* ein Port, dessen VLAN kein einzelnes festes Access-VLAN ist (Cisco `vmVlanType` ungleich static, also VMPS oder mehrere VLANs), oder
  dessen VLAN der Switch nicht gesagt hat;
* **802.1X oder MAC-Authentifizierung** am Port aktiv (IEEE8021-PAE-MIB `dot1xAuthAuthControlledPortControl` liest *auto*,
  während `dot1xPaeSystemAuthControl` an ist). Ein Cisco-Switch, der nicht antwortet, wird abgelehnt; auf dem Switch eines anderen Herstellers kann DENIS
  es nicht sagen, und es ist stattdessen eine Warnung, die Sie ankreuzen müssen;
* ein Quarantäne-VLAN, das **auf dem Switch nicht existiert** (aus der VLAN-Liste des Switches gelesen, Cisco `vtpVlanState`), oder
  das DENIS nicht nachschlagen konnte;
* ein Port, der **bereits im Quarantäne-VLAN** ist;
* kein Quarantäne-VLAN für den Switch gesetzt, oder der Haken *getestet* fehlt.

Eine Warnung, die Sie ankreuzen müssen: ein **OT**-Gerät hinter dem Port (Ruheprofil OT) und die oben als Warnungen
markierten Fälle. Auch ein **DNS- oder Verzeichnisserver** hinter dem Port ist eine solche Warnung, bei der Quarantäne
und bei *Port deaktivieren* (4.10.1, Code `server_behind_port`): Er geht mit dem Port vom Netz.

**Bounce** (standardmäßig aus). Der Dialog kann den Port nach dem Wechsel einmal aus- und einschalten (`ifAdminStatus` down, dann up),
damit das Gerät erneut eine Adresse anfragt, und tut nach dem Zurückverschieben dasselbe. Lassen Sie ihn bei einem Gerät mit
statischer Adresse oder einem OT-Gerät aus: Es ist einfach abgeschnitten, bis der Port wiederhergestellt ist. Ist am Port 802.1X oder MAC-Authentifizierung
aktiv, kann der Switch die Änderung selbst rückgängig machen; DENIS hält die Änderung dann als anderswo entfernt fest und wiederholt
sie nicht. Lässt sich der Port nach dem Bounce nicht wieder einschalten, macht DENIS den Wechsel rückgängig und versucht, ihn einzuschalten.
Der Bounce wurde nicht auf einem echten Gerät ausprobiert.

**Rückgängig.** Das vorherige VLAN des Ports wird festgehalten. Beim Aufheben oder am Ende der Zeit verschiebt DENIS den Port **nur dann zurück, wenn er
noch im Quarantäne-VLAN ist**; ein Port, den jemand anderes verschoben hat, bleibt, wo er ist. Die Änderung steht nur in der laufenden
Konfiguration (DENIS speichert sie nie), sodass ein Neustart des Switches den Port in sein gespeichertes VLAN zurückbringt.

### Aufheben und Zurücklesen: was DENIS prüft (4.5)

Diese Regeln wurden in 4.5 hinzugefügt (Zustandsprüfung des Codes). Sie wurden gegen den Ersatz-Switch in den eigenen Tests von DENIS getestet, nicht auf einem
echten Switch.

* **Ein unterbrochener Bounce wird zu Ende geführt.** Stoppt DENIS zwischen „Port aus“ und „Port ein“ eines Bounce (ein Neustart, ein Update,
  ein Absturz), sagen das die Schritte der Aktion. Das Aufheben verschiebt das VLAN zurück und schaltet den Port wieder ein, mit dem Schritt
  „the bounce that DENIS started was not finished“. Ein Port, den jemand nach einem abgeschlossenen Bounce ausgeschaltet hat, bleibt aus.
  Bis sie aufgehoben ist, wird eine solche Aktion als **Teilweise erledigt** angezeigt, nie als wirksam: Der Port ist im Quarantäne-VLAN,
  aber noch aus (4.6.1). Jetzt prüfen und die stündliche Prüfung sagen das; DENIS schaltet den Port nicht von selbst ein.
* **Ein Bounce, dessen „aus“ nicht stattfand, sagt das** mit dem Ergebnis: Das Gerät kann seine alte Adresse behalten, bis es sie erneuert.
* **Gleicher Switch, gleiche Adresse.** Jede Aktion hält die Adresse des Switches fest. Zeigt der Eintrag des Switches in den Einstellungen seitdem
  auf eine andere Adresse, lehnen das Aufheben und das Zurücklesen ab („the switch's settings changed“) und senden nichts an die
  neue Adresse. Das Speichern einer solchen Adressänderung warnt, dass DENIS diese Ports unter der neuen Adresse nicht ändern wird.
* **Eine Antwort mit Fehler wird zurückgelesen.** Antwortet der Switch auf ein SET mit einem Fehlerstatus, liest DENIS den Port mit
  den Lese-Zugangsdaten. Zeigt er den Wert, den DENIS verlangt hat, zählt die Änderung als gemacht (Schrittnotiz „the switch answered with
  an error but shows the change“). Zeigt er den Wert von vorher, ist es die Ablehnung, die der Switch gesagt hat. `undoFailed` oder
  nichts Lesbares ist „nicht bestätigt“, nie „nichts wurde geändert“.
* **Ein umnummerierter Port wird nach seinem Namen gefunden.** Trägt der Index der Aktion nicht mehr den Namen des Ports (keine ifIndex-Persistenz, ein Stack-Mitglied umnummeriert oder ersetzt), suchen das Aufheben und das Zurücklesen den einen Port mit diesem Namen
  und wirken dort (Schritt „port ... moved from index A to index B“). Kein Port oder mehr als einer mit diesem Namen: DENIS ändert
  nichts und sagt, den Port zu prüfen und *Von Hand gelöst* zu verwenden. Für einen Port, den die erste Port-Steuerung ausgeschaltet hat (vor 4.2), ist dasselbe *Von Hand gelöst* (4.7.0) der Weg, einen Datensatz zu schließen, den DENIS nicht mehr aufheben kann: Es liest zuerst den Port und schreibt nie an den Switch. Eine neue Aktion auf demselben Port an seinem neuen Index wird abgelehnt.
* **Der Bridge-Port muss derselbe sein** (Switches, die nicht Cisco sind). Bildet der Switch den Port auf einen anderen Bridge-Port ab
  als beim Verschieben durch DENIS, lehnt das Aufheben ab und ändert nichts.
* **Das generische Aufheben wird auch mit den VLAN-Portlisten** zurückgelesen: Ein Port, der in seinem VLAN zurück ist, aber noch ein ungetaggtes
  Mitglied des Quarantäne-VLAN ist, wird nicht als aufgehoben gemeldet.
* **Mehr Verwaltungsports.** Neben `Fa0`, `Gi0/0`, `mgmt0` und `Management*` sind die Namen `me0`, `me1`, `em0`, `fxp0`,
  `eth0`, `oobm` und `mgmt-intf` der Verwaltungsport des Switches und werden abgelehnt. Ebenso der Port mit der Adresse, unter der DENIS
  den Switch erreicht (`ipAdEntIfIndex`, nur IPv4), ein gerouteter Port.
* **Eine Schreibfolge je Switch zur Zeit.** Eine Sperre, ein Aufheben und der Standard-Schreibtest eines Switches warten aufeinander
  (eine Sperre oder ein Aufheben wartet bis zu 30 Sekunden und wird dann abgelehnt, bevor etwas gesendet wird; vor 4.6.1 fuhr es fort). Der Schreibtest wählt nie einen Port, um den es in einer aktiven Aktion von
  DENIS geht.
* **Eine zweite Aktion auf einem Port** wird mit dem abgelehnt, was DENIS dort tut: deaktiviert, in das Quarantäne-VLAN verschoben oder ein laufender
  Schreibtest.
* **SNMPv3-Schreibbenutzer.** Der Fingerabdruck, der einen Plan und den Schreibtest der generischen Steuerung an die Schreib-Zugangsdaten bindet, deckt jetzt
  auch das Authentifizierungsprotokoll, das Datenschutzprotokoll und das Datenschutzpasswort ab. Führen Sie nach der Aktualisierung auf 4.5 den
  generischen Schreibtest auf einem SNMPv3-Switch, der die generische Steuerung verwendet, erneut aus.

DENIS bemerkt einen Neustart eines Switches beim nächsten Zurücklesen (siehe oben, *Ein Port ist nach einem Neustart des Switches wieder an*); es prüft nicht, ob jemand die laufende Konfiguration gespeichert hat.

### Was verifiziert ist und was nicht

Auf einem echten Catalyst WS-C2960X-48TS-L (IOS 15.2(7)E4), SNMPv2c und SNMPv3 (SHA-1, AES-128) getestet: Der Port wurde in
das Quarantäne-VLAN verschoben (`show vlan id` bestätigte es), kam beim Aufheben zurück, die Zeit ließ sich verlängern, die Schaltfläche Aufheben
funktionierte, ein Uplink wurde abgelehnt, und ein sich über LLDP ankündigendes Gerät wurde namentlich zugeordnet. Der Rest wurde gegen einen
Ersatz-Switch in den eigenen Tests von DENIS getestet (Plan, Anwenden, Ablauf, Drift, jede Ablehnung, eine verlorene Antwort oder Anfrage, das erneute Lesen
vor dem Schreiben, die Regel eine Aktion je Port). Auf dem 2960-X:

* `vmVlan` ist mit einer lesend-schreibenden Community oder einem SNMPv3-Schreibbenutzer beschreibbar, das Schreiben braucht, dass die View
  `1.3.6.1.4.1.9.9.68.1.2.2.1.2` enthält, und das neue VLAN wirkt in der laufenden Konfiguration.
* `vmVlanType` liest static(1) auf einem Access-Port; `vmVoiceVlanId` antwortet und liest „none“ (DENIS behandelt 4095 und 4096
  und alles außerhalb von 1 bis 4094 als keines) ohne Voice-VLAN.
* `dot1xPaeSystemAuthControl` und `dot1xAuthAuthControlledPortControl` antworten, und ein MAB- oder 802.1X-Port liest *auto*. (Auf IOS
  braucht MAB `dot1x system-auth-control`.) Antworten sie nicht, wird eine Quarantäne auf einem Cisco-Switch abgelehnt: Das ist der
  sichere Ausgang, kein Fehler.
* `vtpVlanState` für die Management-Domäne 1 sagt operational(1) für ein vorhandenes VLAN (auch bei einem VTP-Transparent-Switch).

**Nicht ausprobiert:** `dot1qPvid` auf einem Switch, der nicht Cisco ist (manche Switches brauchen auch die Egress-Mitgliedschaft); der Bounce auf
einem echten Gerät; ob eine Sperre auf irgendeinem Switch einen Neustart des Switches übersteht.

## Experimentell: generische SNMP-Steuerung (jeder Switch, der nicht Cisco IOS ist)

**Experimentell (4.3). Nur gegen nachgebildete Switches getestet. Noch kein Switch-Modell ist validiert.** DENIS hat nur für Cisco IOS einen
Herstelleradapter. Auf jedem anderen verwalteten Switch läuft die Aktion *Port in das Quarantäne-VLAN verschieben* über
die **generische SNMP-Steuerung**: ein Standard-Schreibvorgang, Q-BRIDGE-MIB `dot1qPvid` (RFC 4363), und sonst nichts. Ein Switch kann
dieses Schreiben annehmen und etwas anderes tun (den Port nur teilweise ändern, ihn auch in seinem alten VLAN behalten, es ablehnen, sofern
der Port nicht schon Mitglied des neuen VLAN ist), daher wird dieser Weg strenger bewacht als jeder andere.

*Port deaktivieren* (`ifAdminStatus`) wird dadurch **nicht** geändert: Es ist auf jedem Fabrikat derselbe Standard-Schreibvorgang, auf einem
D-Link DGS-1100-08V2 validiert, mit allen üblichen Schutzprüfungen.

### Was wahr sein muss, bevor DENIS einen Port verschiebt

All dies, geprüft beim Erstellen des Plans und erneut direkt vor dem Schreiben:

1. **Die generische Steuerung ist für diesen Switch eingeschaltet.** Sie ist **standardmäßig aus**. *Netzwerk → Ausstattung* → das
   ⋯-Menü des Switches → **Experimentelle generische Steuerung…** → **Einschalten…**. Der Dialog nennt die Risiken; Sie tippen den Namen des Switches und
   Ihr Passwort ein. Sie ist an die Adresse des Switches gebunden. Das Ausschalten ist ein Klick und braucht nichts weiter. Protokolliert als
   `nac.generic.control`.
2. **Der generische Schreibtest wurde bestanden** auf diesem Switch, wie er jetzt ist (unten). Eine neue Adresse, neue Schreib-Zugangsdaten oder ein
   anderes Fabrikat oder Modell in den Antworten des Switches machen den Test veraltet, und DENIS lehnt ab, bis er wieder bestanden ist. Ein neuer
   Test, der nicht zu Ende läuft oder dessen Ergebnis nicht gespeichert werden kann, setzt auch das ältere Bestehen aus (4.10.1).
3. **Experimentelle Aktionen sind erlaubt** (*Einstellungen → Reaktionsrichtlinie*, *Experimentelle Aktionen erlauben
   (Laborbetrieb)*), sofern das Modell nicht in der Tabelle der validierten ist (heute leer).
4. **Eine Person verlangt es.** Eine Regel oder der Autopilot verwendet die generische Steuerung nie.
5. **DENIS kann nachweisen, dass der Port ein Access-Port ist**, aus dem, was der Switch selbst antwortet (siehe
   [switches.md](../switches.md#jeder-verwaltete-switch-mit-standard-snmp-experimentell-43)):
   * der Switch wird auf der Stufe *Ports, wer an jedem steckt und das VLAN jedes Geräts* gelesen;
   * seine VLAN-Portlisten (`dot1qVlanStaticEgressPorts`/`UntaggedPorts` oder das `Current`-Paar) wurden bis zum Ende gelesen, und
     seine Bridge-Port-Zuordnung (`dot1dBasePortIfIndex`) verbindet sie mit Schnittstellen;
   * der Port ist ungetaggtes Mitglied **genau eines** VLAN, in keinem getaggt, und dieses VLAN ist sein Port-VLAN
     (`dot1qPvid`); das aktuelle Port-VLAN direkt vor dem Schreiben ist das gelesene;
   * der Standort des Geräts wurde vom Switch gelesen, nicht von Hand zugeordnet oder geraten;
   * nichts kennzeichnet ihn als etwas anderes als einen einfachen Access-Port: kein Uplink, Trunk, keine Aggregation, kein Nachbar (LLDP oder CDP) oder
     andere Ausstattung dahinter.
6. Alles, was die [Quarantäne per VLAN](#quarantäne-per-vlan-access_vlan) schon ablehnt, lehnt weiterhin ab (DENIS selbst, das
   Gateway, der Weg zum Switch, der Verwaltungs- oder Mirror-Port, die Hands-off-Liste, mehr als ein Gerät, ein unbekanntes oder
   fehlendes Quarantäne-VLAN), und der Notschalter, die Stundenbegrenzung und eine Aktion je Port gelten wie bei jeder Aktion.

Alles, was sich nicht zeigen lässt, ist eine Ablehnung mit ihrem Grund im Plan; nichts wird geraten.

### Was DENIS tut und wie es das prüft

1. Der Plan hält das VLAN des Ports (den wiederherzustellenden Wert) im Datensatz der Aktion fest, **bevor** etwas geschrieben wird.
2. DENIS schreibt `dot1qPvid.<bridge port> = <quarantine VLAN>` mit den Schreib-Zugangsdaten.
3. Es liest das Port-VLAN **und** die VLAN-Portlisten zurück: Der Port muss ein ungetaggtes (und Egress-)Mitglied des
   Quarantäne-VLAN sein und kein ungetaggtes Mitglied seines alten VLAN mehr. Hat der Switch das Port-VLAN übernommen, seine Listen aber
   nicht nachgezogen, verschiebt DENIS den Port sofort zurück, und die Aktion **schlägt fehl**. Keine Antwort oder ein Zurücklesen, das die
   Änderung nicht zeigt, lässt die Aktion **nicht bestätigt**; sie wird nie als angewendet gemeldet.
4. Das **Aufheben** (von Hand, am Ende der Zeit, nach einem Neustart von DENIS) schreibt **das festgehaltene VLAN** zurück, nie einen
   Standardwert, und nur, solange der Port noch im Quarantäne-VLAN ist: Ein inzwischen von jemandem verschobener Port bleibt, wo er ist.

Der Plan, der Datensatz der Aktion, die Liste *Aktive Reaktionen* und die Audit-Einträge sagen **Experimentell** für jeden so
gemachten Wechsel auf einem Modell, das nicht validiert ist.

### Der Schreibtest (auf einem freien Port ausführen, bevor Sie einem Switch vertrauen)

*Netzwerk → Ausstattung* → das ⋯-Menü des Switches → **Experimentelle generische Steuerung…** → **Schreibtest ausführen…**. Er braucht die
eingeschaltete Durchsetzung, die eingeschaltete generische Steuerung, Schreib-Zugangsdaten und ein auf dem Switch gesetztes (und vorhandenes)
Quarantäne-VLAN.

* DENIS wählt einen **freien Port**: einen physischen Port, der **eingeschaltet** ist, aber **keinen Link** hat, ohne etwas Gelerntes darauf, ohne
  Nachbarn, keine Verbindung zu einem anderen Switch, kein Mirror-Port und von keiner Aktion verwendet. (Die API nimmt auch den von Ihnen
  gewählten Port, `{"ifindex": 7}`, und lehnt ihn ab, wenn er nicht frei ist.) Stecken Sie vor dem Start einen unbenutzten Port aus, wenn es
  keinen gibt.
* Anders als *Schreibtest* **ändert** dieser Test den freien Port für einen Moment **wirklich**: Er schaltet ihn aus und ein, verschiebt ihn dann
  in das Quarantäne-VLAN und zurück und liest jeden Schritt vom Switch zurück, die VLAN-Portlisten eingeschlossen. Die ursprünglichen
  Werte werden vor dem ersten Schreiben in das Audit-Protokoll geschrieben (`nac.generic.write_test.start`); kommt während des Tests am
  Port ein Link hoch, hält DENIS an.
* Seit 4.3.0 geht außerdem jede Art des Schreibens (Ausschalten, VLAN wechseln) durch **den Aktionsdatensatz wie eine echte
  Aktion**: Eine Zeile mit dem ursprünglichen Wert wird vor dem Schreiben angelegt und erst geschlossen, wenn der Port so zurückgelesen wird, wie
  er war. Eine offen bleibende Zeile (DENIS mittendrin gestoppt, oder der Switch hat nicht bestätigt, dass der Port zurück ist) wird vom
  selben Ablaufjob wie jede Aktion beendet, spätestens etwa zehn Minuten später und erneut nach einem Neustart: Er schaltet den
  Port wieder ein und verschiebt ihn in das festgehaltene VLAN zurück und lässt einen Port, den jemand anderes inzwischen geändert hat, wie er ist. Diese
  Zeilen sind in *Aktive Reaktionen* mit **Schreibtest** und im Audit-Protokoll mit `test: true` markiert, tragen kein Gerät und werden nicht
  ein zweites Mal auf die Stundenbegrenzung angerechnet (der Test selbst zählt einmal).
* Das Ergebnis sagt in klaren Worten: ob der Switch abgelehnt hat (eine nur lesende oder falsche Community, eine View ohne
  `ifAdminStatus` oder `dot1qPvid`), ob der VLAN-Wechsel sauber war, ob die VLAN-Portlisten des Switches dem neuen
  Port-VLAN gefolgt sind und ob der Port wieder ist, wie er war. Wenn nicht, prüfen Sie diesen Port sofort am Switch.

Nur ein bestandener Test lässt die generische Steuerung handeln. Das Ergebnis wird je Switch mit Fabrikat, Modell und `sysObjectID` aufbewahrt, gegen die es
gelaufen ist, und als `nac.generic.write_test` protokolliert.

### Melden, was Ihr Switch getan hat

Jedes Ergebnis hilft, ein fehlgeschlagenes ebenso wie ein bestandenes: Die Tabelle der validierten wächst nur aus echten Tests. Bitte melden Sie
es mit der Vorlage **Integration testing feedback**, wie im [Leitfaden für Tester](../community-testing.md#5-wie-sie-melden-was-sie-finden) beschrieben:

* Fabrikat, Modell und Firmware-Version des Switches und was seine Karte sagt (*Erkannt als …*, die Stufe, *Antwortet mit: …*);
* das Ergebnis des Schreibtests: die angezeigten Sätze und die Werte `admin` und `vlan` (`done`, `refused`, `unconfirmed`,
  `inconsistent`, `skipped`);
* wenn möglich, die Ausgabe der `snmpwalk`-Prüfungen in [switches.md](../switches.md#jeder-verwaltete-switch-mit-standard-snmp-experimentell-43)
  für `dot1qPvid` und `dot1qVlanStatic` vor und nach dem Test;
* ob ein Gerät in Quarantäne wirklich sein altes VLAN verloren und eine Adresse im Quarantäne-VLAN erhalten hat.

Entfernen Sie die SNMP-Communities und SNMPv3-Passwörter, bevor Sie etwas posten (siehe *Was Sie vor dem Teilen von Protokollen und Screenshots entfernen* im
Leitfaden für Tester).

## Einschränkungen

Siehe [Switches](../switches.md#einen-port-deaktivieren) zum Sicherheitsmodell (erneute Abfrage vor dem Plan, Auswirkungsradius, die Ablehnungen gegen
Selbstaussperrung, die Warnungen bei Uplink und LAG zum Ankreuzen, Drift-Erkennung).

## 4.6.2: der Standard-Schreibtest braucht eine Antwort auf sein SET

Der Standard-Schreibtest schreibt den Wert, den ein freier Port bereits hat, sodass das Zurücklesen des Ports ein angewandtes Schreiben nicht von einem unterscheiden kann, das
der Switch nie beantwortet hat (ein SNMPv2c-Agent bleibt bei einer falschen Community stumm). Seit 4.6.2 ist der Test nur bestanden, wenn der
Switch das SET ohne Fehler beantwortet hat; keine Antwort oder eine Antwort, die den Wert nicht bestätigt hat, ist „unconfirmed“ mit dem
eigenen Satz des SET (aus dem Code dokumentiert; dass eine falsche Community mit Stille beantwortet wird, ist dokumentiertes SNMP-Verhalten, für einen
bestimmten Switch beste Vermutung).

## 4.10.1: ein Aus- und Einschalten des Ports, das nicht fertig wurde

Aus dem Code dokumentiert; nicht durch Anhalten von DENIS an einem echten Switch ausprobiert.

Eine Quarantäne oder ihr Aufheben kann den Port aus- und wieder einschalten. Hält DENIS zwischen den beiden Hälften an
oder verliert es seine Lease, bleibt der Port wegen DENIS aus. Das wird jetzt beim Aufheben ebenso erkannt wie bei der
Quarantäne: Die Aktion ist nicht „aufgehoben“, solange der Port aus ist, die regelmäßige Prüfung zeigt es als
Abweichung, und das nächste Aufheben schaltet den Port ein. Ein Port, den eine Person nach einem abgeschlossenen Aus-
und Einschalten abgeschaltet hat, bleibt wie zuvor aus. Sagt der Switch nicht, ob der Port an ist, sagt ein Schritt
das; es wird nicht als „aus“ festgehalten.

## 4.10.1: ein DNS- oder Verzeichnisserver hinter dem Port

Das Abschalten eines Ports und sein Verschieben ins Quarantäne-VLAN warnen, wenn ein DNS- oder Verzeichnisserver
(Active Directory) hinter dem Port ist: einer, dessen Typ eine Person gesetzt hat, oder einer, der nur wegen eines
offenen Ports oder eines geratenen Typs so aussieht. Um weiterzumachen, haken Sie die Warnung an; die Automatisierung
tut das nie. Können die Angaben eines Geräts hinter dem Port nicht gelesen werden, lehnt der Plan ab. Ein Server, der
zwischen Plan und Anwenden bekannt wurde, hält das Anwenden an, und an den Switch wird nichts gesendet.

<!-- source-sha256: 07a813d13f10a13efee0019fec5bd332cedabeb8cfc08de8b0a11e045608fbde -->
