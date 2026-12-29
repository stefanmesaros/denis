# Durchsetzung: Fortinet FortiGate

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/fortigate.md).*

Status: **Verifiziert auf FortiGate 40F, FortiOS 7.2.3: Gerät blockieren (Adressgruppe), Aufheben, Ablauf, Verlängern, einen Datenfluss sperren, Sitzungen beenden (eine offene SSH-Sitzung wurde in 1-2 s getrennt) und Quarantäne über die Quarantäne-Adressgruppe (sperrt den Webzugriff; was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Richtlinien); nicht getestet: IPv6, HA, VDOM-Modus.** Auf dieser FortiGate getestet (2026-10-15 bis 2026-10-21): Gerät blockieren und sein Aufheben (von Hand in 3 s), Ablauf nach 5 Minuten, Verlängern der Zeit, eine Datenflusssperre mit Zurücklesen und echtem gestopptem Datenverkehr (Wirkung und Aufheben sofort), Sitzungen beenden (ein aktiver SSH-Kanal wurde innerhalb von 1 bis 2 s getrennt), Quarantäne über die Quarantäne-Adressgruppe (das Gerät war sofort in der Gruppe, Zurücklesen in Ordnung, Webzugriff gesperrt, und nach 5 Minuten wurde es automatisch aufgehoben, und der Datenverkehr war innerhalb von 1 s wieder da) und die Bereinigung von allem, was DENIS angelegt hat. Noch nicht auf dem Gerät getestet: IPv6, HA, VDOM-Modus, eine verlorene Antwort oder ein Neustart während einer Aktion, eine gleichzeitige Bearbeitung durch einen anderen Administrator, ein Halten über 24 Stunden, wiederholte Zyklen aus Sperren und Aufheben und andere FortiOS-Versionen oder -Modelle. Alle vier Aktionen tragen kein *Experimentell*-Kennzeichen und brauchen keine der beiden Laboreinstellungen.

Laborbetrieb: Keine der FortiGate-Aktionen (*Gerät blockieren*, *Verbindung sperren*, *Quarantäne*, *Sitzungen beenden*) braucht eine Laboreinstellung: Alle vier sind auf echter Ausrüstung validiert. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

## Schnelleinrichtung (etwa 10 Minuten)

Getestet auf einer FortiGate 40F mit FortiOS 7.2.3 (Sperren, Aufheben, Ablauf, Verlängern, Datenflusssperre, Beenden von Sitzungen und Quarantäne). Andere
FortiOS-7.x-Versionen verwenden dieselbe REST-API und sollten funktionieren; sie wurden nicht ausprobiert.

**Bevor Sie beginnen:**

* Die FortiGate muss **im Pfad des Datenverkehrs** sein (siehe unten), und ihre HTTPS-Verwaltungsadresse muss vom
  DENIS-Server aus erreichbar sein (zum Beispiel das `wan` oder eine Verwaltungsschnittstelle mit `https` in *Administrative access*).
* Sie brauchen einen FortiOS-Administrator, der die Firewall-Konfiguration ändern kann, und die IP-Adresse des DENIS-Servers.
* Planen Sie den ersten Test: ein harmloser Client hinter der FortiGate und 5 freie Minuten.

**Was Sie brauchen:** Die FortiGate muss **im Pfad des Datenverkehrs** sein, den Sie stoppen wollen (das Gerät dahinter, durch sie geroutet).
DENIS erreicht die HTTPS-Verwaltungsadresse der FortiGate vom DENIS-Server aus; die REST-API allein kann keinen Datenverkehr stoppen, der
die Firewall nicht passiert.

1. **Objekte und die Sperrrichtlinie** (einmalig; DENIS legt diese nie an). Passen Sie in der FortiGate-CLI (*>_* in der Webkonsole) die
   Schnittstellennamen `lan` und `wan` an:
   ```
   config firewall address
       edit "denis-placeholder"
           set subnet 192.0.2.255 255.255.255.255
       next
   end
   config firewall addrgrp
       edit "DENIS-BLOCK"
           set member "denis-placeholder"
       next
   end
   config firewall policy
       edit 0
           set name "DENIS-BLOCK-deny"
           set srcintf "lan"
           set dstintf "wan"
           set srcaddr "DENIS-BLOCK"
           set dstaddr "all"
           set action deny
           set schedule "always"
           set service "ALL"
           set logtraffic all
       next
   end
   ```
   Verschieben Sie `DENIS-BLOCK-deny` an die **Spitze** der Richtlinientabelle (*Policy & Objects → Firewall Policy*, ziehen Sie sie, oder
   `config firewall policy` und dann `move <id> before <first id>`).
2. **Der API-Benutzer** (geringste Rechte, auf den DENIS-Server beschränkt). Ersetzen Sie `<DENIS address>`:
   ```
   config system accprofile
       edit "denis-api"
           set sysgrp read-write
           set netgrp read
           set fwgrp custom
           config fwgrp-permission
               set policy read-write
               set address read-write
               set service read-write
           end
       next
   end
   config system api-user
       edit "denis"
           set accprofile "denis-api"
           config trusthost
               edit 1
                   set ipv4-trusthost <DENIS address> 255.255.255.255
               next
           end
       next
   end
   execute api-user generate-key denis
   ```
   Der letzte Befehl zeigt das **Token einmal**: Kopieren Sie es direkt in DENIS (Schritt 3), fügen Sie es nirgendwo sonst ein. Geht es verloren,
   führen Sie den Befehl erneut aus; das alte Token funktioniert dann nicht mehr.
   * **Warum System read-write?** Das Beenden von Sitzungen (der Teil *Sitzungen beenden* einer Sperre und die gleichnamige Aktion) braucht
     unter FortiOS 7.2.3 `System: Read/Write`; nur mit *Read* antwortet FortiOS auf diesen Aufruf mit 401/403. **System read-write ist eine
     starke Berechtigung**: Beschränken Sie den REST-API-Administrator mit *Trusted Hosts* auf den DENIS-Server (oben erledigt) und halten Sie das
     Token privat. Alle anderen Berechtigungen bleiben *None*; verwenden Sie nie `super_admin`.
   * *Gerät blockieren* und *Quarantäne* brauchen die Berechtigung *Firewall* für Adressen (read-write); *Datenfluss sperren* zusätzlich Richtlinie und Dienst
     (read-write); *Network* read ist für die Routing-Abfrage einer Datenflusssperre nötig.
   * **Trusted Hosts sind in der Praxis nicht optional.** Weil das Profil weit ist, sollte der REST-API-Administrator nur von der
     Adresse des DENIS-Servers nutzbar sein (`trusthost` oben). Meldet DENIS bei jedem Aufruf 401 oder 403, ist die Adresse, *von* der DENIS
     sich verbindet, wahrscheinlich nicht die, die Sie eingetragen haben.
3. **In DENIS:** *Netzwerk → Ausstattung → + Connector hinzufügen…* → *Fortinet FortiGate (Adressgruppe)*: **Basis-URL**
   `https://<FortiGate address>`, **VDOM (für den globalen Modus leer lassen)** (leer, wenn VDOMs aus sind), **Name der Block-Adressgruppe**
   `DENIS-BLOCK`, **API-Token**, **Name der Quarantäne-Adressgruppe (optional)** (leer lassen, wenn Sie diese Gruppe nicht gebaut haben) und unter
   **Diese IP-Adressen nie blockieren** die eigenen Adressen der FortiGate, das Gateway und DENIS. Lassen Sie **TLS-Zertifikat prüfen**
   angekreuzt und machen Sie das Zertifikat der FortiGate vertrauenswürdig, wenn Sie können (das Standardzertifikat ist selbstsigniert: Entfernen Sie den Haken nur im
   Labor). Drücken Sie **Verbindung testen**: Es muss erfolgreich sein und schreibt nichts.
   Kreuzen Sie dann unter *Einstellungen → Reaktionsrichtlinie* *Administratoren erlauben, Geräte aus DENIS zu blockieren* an. Alle vier Aktionen
   (Gerät blockieren, Datenflusssperre, Quarantäne, Sitzungen beenden) sind validiert und brauchen keine Laboreinstellung.
4. **Probieren Sie es an einem harmlosen Gerät:** *Reagieren → Gerät blockieren* für einen Testclient hinter der FortiGate für 5 Minuten. Der Client muss
   seine Verbindung verlieren und sie am Ende zurückbekommen (DENIS entfernt alles, was es angelegt hat). Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*
   nur an, wenn Sie *Datenfluss sperren* wollen.

Wenn etwas fehlschlägt: HTTP 401/403 beim Beenden von Sitzungen bedeutet, dass *System* nicht read-write ist oder der Trusted Host den
DENIS-Server nicht enthält; „keine Wirkung“ bei angenommener Sperre bedeutet, dass die Sperrrichtlinie nicht an erster Stelle steht oder der Datenverkehr diese
FortiGate nicht passiert (prüfen Sie Schnittstellen, NAT und Richtlinienreihenfolge); eine Sperre, die mit „the group has no member“ abgelehnt wird, bedeutet,
dass der Platzhalter in `DENIS-BLOCK` fehlt (FortiOS behält keine leere Adressgruppe).

### Was auf der FortiGate der Reihe nach geschieht

* **Gerät blockieren** für eine Dauer: DENIS legt ein Adressobjekt für das Gerät an (`denis-<tag>-<id>`, mit der DENIS-Markierung im Kommentar), fügt es `DENIS-BLOCK` hinzu, beendet die offenen Sitzungen des Geräts und liest die Gruppe zurück. Die Sperrrichtlinie, die Sie angelegt haben, verwirft dann den Datenverkehr. Das **Aufheben** (oder das Ende der Zeit) entfernt das Objekt aus der Gruppe, löscht es
  und liest die Gruppe zurück. Nichts anderes auf der FortiGate wird angefasst.
* **Verlängern** verlängert die Restzeit oder setzt ein neues Ende ab jetzt ([wie](../enforcement.md#aktive-reaktionen)); es braucht Ihr Passwort. Der Ablaufjob wartet etwa 30
  Sekunden über das Ende hinaus und hebt dann auf.
* **Datenfluss sperren** (braucht *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*) legt eine Sperrrichtlinie `denis-<tag>-<id>` für eine
  Quelle, ein Ziel, ein Protokoll und einen Port oben in der Tabelle an, liest die Tabelle zurück, um ihre Position zu prüfen, und entfernt sie
  am Ende. Ein ohne Protokoll und Port eingegebener Datenfluss wird für **alle** Protokolle und Ports zwischen den beiden Adressen gesperrt;
  der Plan sagt das.
* **Persistenz:** Änderungen über die REST-API werden sofort in die Konfiguration der FortiGate geschrieben; DENIS entfernt am Ende, was es angelegt hat.
  Ein Objekt, das jemand inzwischen entfernt hat, wird als anderswo entfernt festgehalten (verwenden Sie **Jetzt prüfen**).

### Zu erwartendes bekanntes Verhalten

* **Das Beenden von Sitzungen** wird von der FortiGate mit *System: Read/Write* angenommen; es wird nicht rückgängig gemacht, und das Gerät kann sich
  sofort wieder verbinden. Eine neue Sperrrichtlinie oder ein neues Gruppenmitglied muss bereits offene Sitzungen nicht trennen, abhängig von der globalen
  Einstellung `firewall-session-dirty` (Standard `check-all`, was sie trennt); DENIS ändert sie nicht.
* Eine Änderung zur Zeit auf einer FortiGate: Eine zweite Aktion wartet bis zu zwei Minuten und wird dann ohne Änderung abgelehnt.

## Was DENIS auf einer FortiGate tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Adressgruppe) | Ein Adressobjekt für das Gerät, in die von Ihnen für Sperren angelegte Adressgruppe aufgenommen. Beendet die offenen Sitzungen des Geräts. | Es legt nie die Sperrrichtlinie an, die die Gruppe verwendet, und ändert sie nie. |
| **Quarantäne** (Quarantänegruppe) | Dasselbe, in eine zweite Adressgruppe, die Sie für die Quarantäne angelegt haben. | Es legt nie eine Erlaubnisregel an und ändert Ihre Richtlinien nie. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Richtlinien für diese Gruppe (DHCP, DNS, NTP, ein Remediation-Server). DENIS prüft sie nicht. |
| **Datenfluss sperren** (Sperrregel) | Eine Sperrrichtlinie `denis-<tag>-<id>` für genau eine Quelle, ein Ziel, ein Protokoll und einen Port, oben in die Richtlinientabelle gesetzt, plus Adressobjekte für einzelne Hosts (und ein benutzerdefinierter Dienst, wenn ein Port angegeben ist), die nach ihr benannt sind. | Nur mit dem Schalter je Instanz *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. Nur sperren: Kein Codepfad baut eine Allow-, Accept- oder Permit-Regel. Nie `any` für eine Schnittstelle oder Adresse, nie ein Netzwerk oder ein Name. |
| **Sitzungen beenden** (session clear) | `firewall/session/close-multiple` für die Adresse des Geräts, einmal als Quelle und einmal als Ziel: höchstens zwei Aufrufe, nie ein Aufruf ohne Filter. | Es kann nicht rückgängig gemacht werden. Das Gerät kann sofort neue Sitzungen öffnen. Nur IPv4. |
| Port deaktivieren | Nicht verfügbar: Eine Firewall hat keinen Access-Port, den DENIS ausschalten kann. | |

Jedes Objekt, das DENIS anlegt, trägt `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in seinem Kommentar. Text, den Sie als Begründung eingetippt haben, wird nie an die FortiGate gesendet. DENIS löscht nur Objekte, die seinen eigenen Eigentümer-Tag tragen. Ein Objekt mit einem Namen im DENIS-Stil, das den Tag nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt.

## Domain sperren (4.5, Experimentell)

Belegkennzeichnungen für diesen Abschnitt: **dokumentiert** (in den veröffentlichten Seiten des Herstellers), **beste Vermutung** (aus dem Produkt oder dem Code anderer, nicht in einer veröffentlichten Seite geprüft), **verifiziert** (auf echter Ausrüstung ausprobiert, mit Datum). **Nichts in diesem Abschnitt ist verifiziert**; er wurde nur gegen das nachgebildete Gerät von DENIS gebaut und ausprobiert, daher ist die Aktion Experimentell und braucht beide Laborschalter.

**Was DENIS schreibt** (Methode `fqdn_group`): ein Adressobjekt `denis-<tag>-<id>` vom Typ `fqdn` mit dem Namen (dokumentiert: FortiOS-Firewall-Adresstyp „FQDN“) und bei *und darunter* ein zweites Objekt `denis-<tag>-<id>-w` vom Typ `wildcard-fqdn` mit `*.name` (dokumentiert: der Typ Wildcard-FQDN; beste Vermutung, dass ein Wildcard-Objekt nicht den nackten Namen trifft, daher werden beide angelegt). Beide werden in die **Adressgruppe für Domain-Sperren** aufgenommen, die Sie selbst anlegen und in den Einstellungen des Konnektors benennen (*Adressgruppe für Domain-Sperren*). Das Aufheben entfernt sie aus der Gruppe und löscht die Objekte. Jedes Objekt trägt `DENIS managed; owner <tag>; ...` in seinem Kommentar; ein Objekt mit demselben Namen, das das nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt.

**Was Sie zuerst einrichten:** die Gruppe (mit einem Platzhaltermitglied, FortiOS behält keine leere Gruppe) und eine **eigene Sperrrichtlinie, die die Gruppe als Ziel verwendet**, über Ihren Erlaubnisrichtlinien. Eine Sperre „tut nichts“, wenn diese Richtlinie fehlt oder unter einer Erlaubnis steht: Das liegt außerhalb von DENIS, wie bei den anderen Gruppen. Die Gruppe muss sich von der Sperrgruppe und der Quarantänegruppe unterscheiden (diese werden als Quelle verwendet).

**Die Adressen, in die der Name aufgelöst wird.** FortiOS macht aus einem FQDN-Objekt die Adressen, in die der Name aufgelöst wird, und die Sperrrichtlinie sperrt dann diese Adressen für alles hinter der Firewall. Der Plan löst den Namen jetzt auf und **lehnt** die Sperre ab, wenn eine Antwort eine Adresse ist, die DENIS nie sperrt (privat, intern oder speziell, eine geschützte Adresse oder ein geschütztes Netzwerk, die Adresse von DENIS, der Sitzung des Administrators oder der Firewall oder ein DNS-Resolver), und listet die Adressen auf. **Warnung:** Die Adressen können sich ändern, nachdem die Sperre angewendet ist, und FortiOS folgt dem Namen, nicht der Prüfung von DENIS: Ein Name, der später in eine interne Adresse aufgelöst wird, würde diese Adresse sperren. Seit 4.6.2 wird ein Name abgelehnt, den DENIS beim Planen oder Anwenden nicht auflösen kann, und die stündliche Prüfung von DENIS löst die Namen aktiver Namenssperren erneut auf: Eine Sperre, deren Name jetzt in eine solche Adresse aufgelöst wird, wird gemeldet (einmal je Adressmenge) und bleibt in Kraft, bis eine Person sie aufhebt, wer auch immer sie gemacht hat (siehe [Sperren nach Domainnamen](../enforcement.md#sperren-nach-domainnamen-45-experimentell)). Bis sie aufgehoben ist, folgt die Firewall dem Namen, verwenden Sie die Namenssperre also nur für Namen, von denen Sie erwarten, dass sie auf öffentlichen Adressen bleiben.

**Was sie tut:** Alle Geräte hinter dieser FortiGate werden daran gehindert, den Namen zu erreichen, nicht nur das Gerät, das ihn besucht hat. Der Plan sagt das.

**Was sie nicht tut:** FortiOS löst den Namen selbst auf, sodass ein Gerät, das ihn anderswo auflöst (DoH/DoT) oder sich über die Adresse verbindet, durchkommen kann (beste Vermutung). Sie beendet keine offenen Sitzungen. Die Auflösung von IPv4 und IPv6 ist die von FortiOS selbst (nicht ausprobiert). Eine Webadresse mit Pfad wird hier nicht angeboten (kein URL-Objekt).

**Was wir ausprobiert haben:** die nachgebildete FortiGate in den Tests von DENIS: die Objekte anlegen/wiederverwenden, zur Gruppe hinzufügen, zurücklesen, Aufheben, Ablauf, ein fremdes Objekt unter dem Namen (abgelehnt), das letzte Mitglied (abgelehnt), das Entfernen verwaister Objekte, eine fehlende Gruppe und eine leere Gruppe (abgelehnt). Nichts auf einer echten FortiGate.

## Einrichtung

1. **Sperrgruppe.** Legen Sie in FortiOS eine Adressgruppe für die Sperren von DENIS an (*Policy & Objects → Addresses*) und eine **Sperrrichtlinie**, die sie als Quelle verwendet, oben in der Richtlinientabelle. FortiOS behält keine Adressgruppe ohne Mitglied, setzen Sie also eine Platzhalteradresse in die Gruppe (zum Beispiel ein Adressobjekt für `192.0.2.255/32`, eine nie geroutete Dokumentationsadresse). DENIS weigert sich, eine Gruppe ohne Mitglied zu verwenden, und sagt das.
2. **Quarantänegruppe (optional).** Legen Sie eine zweite Adressgruppe an, wieder mit einem Platzhaltermitglied, und **eigene Richtlinien** dafür: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und sperren Sie den Rest. DENIS legt diese nie an. Tragen Sie den Namen der Gruppe unter *Name der Quarantäne-Adressgruppe* ein. Lassen Sie ihn leer, um die Quarantäne auszuschalten.
3. **API-Benutzer.** Legen Sie ihn wie in der Schnelleinrichtung oben an (*System → Administrators → REST API Admin* oder die dortigen CLI-Befehle): ein Administratorprofil mit *System* read-write (nötig für das Beenden von Sitzungen unter FortiOS 7.2.3), *Firewall*-Richtlinie, -Adresse und -Dienst read-write, *Network* read, alles andere *None*, und Trusted Hosts, auf den DENIS-Rechner beschränkt. Erzeugen Sie sein Token.
4. **VDOM.** Sind VDOMs aktiviert, nennen Sie das, das die Gruppen enthält; sonst leer lassen.
5. *Netzwerk → Ausstattung* → **+ Connector hinzufügen…** → **Fortinet FortiGate (Adressgruppe)**: Basis-URL, VDOM, Name der Block-Adressgruppe, API-Token, *Diese IP-Adressen nie blockieren* (DENIS selbst, das Gateway, die FortiGate) und optional der Name der Quarantäne-Adressgruppe.
6. **Datenflusssperren:** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Richtlinien auf dieser FortiGate schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Richtlinie an; eine vorher angelegte wird beim Aufheben ihrer Aktion trotzdem entfernt. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## Beispiel für Quarantänerichtlinien

DENIS verschiebt nur ein Gerät in die Quarantäne-Adressgruppe; die Richtlinien für diese Gruppe sind Ihre. Dies hat auf der
FortiGate 40F funktioniert (passen Sie die Schnittstellennamen `lan` und `wan` und die Mitgliedsadresse an; das Mitglied ist ein Platzhalter, der
die Gruppe nicht leer werden lässt, wie bei der Sperrgruppe):

```
config firewall address
    edit "denis-q-placeholder"
        set subnet 192.0.2.254 255.255.255.255
    next
end
config firewall addrgrp
    edit "DENIS-QUARANTINE"
        set member "denis-q-placeholder"
    next
end
config firewall policy
    edit 0
        set name "DENIS-Q-allow"
        set srcintf "lan"
        set dstintf "wan"
        set srcaddr "DENIS-QUARANTINE"
        set dstaddr "all"
        set action accept
        set schedule "always"
        set service "DNS" "NTP" "PING"
        set nat enable
    next
    edit 0
        set name "DENIS-Q-deny"
        set srcintf "lan"
        set dstintf "any"
        set srcaddr "DENIS-QUARANTINE"
        set dstaddr "all"
        set action deny
        set schedule "always"
        set service "ALL"
    next
end
```

Beide Richtlinien müssen **über** Ihren normalen Erlaubnisrichtlinien stehen (verwenden Sie *move* in der CLI oder ziehen Sie sie in *Policy & Objects →
Firewall Policy*), mit `DENIS-Q-allow` zuerst und `DENIS-Q-deny` direkt danach. Liegt der DNS-Server in einem anderen Netzwerk,
das das Gerät in Quarantäne über die FortiGate erreicht (zum Beispiel ein Laborserver), braucht er vielleicht eine eigene Erlaubnisrichtlinie
ohne NAT. Tragen Sie `DENIS-QUARANTINE` als *Name der Quarantäne-Adressgruppe* ein.

## Wie eine Datenflusssperre ihre Schnittstellen findet

Eine FortiOS-Richtlinie braucht eine Quell- und eine Zielschnittstelle. DENIS verwendet nie `any`: Ob Ihr FortiOS-Build dort `any` annimmt, ist nicht verifiziert, daher ermittelt DENIS stattdessen die Schnittstelle jeder Adresse. Es sucht zuerst das direkt angeschlossene Netzwerk (das spezifischste) unter den Schnittstellen der FortiGate und fragt dann die Routingtabelle (`monitor/router/lookup`). Ist eine Schnittstelle Mitglied einer Zone, nennt die Richtlinie die Zone. Kann DENIS es nicht sagen oder liegen beide Adressen hinter derselben Schnittstelle, lehnt es ab und sagt warum. Eine Ablehnung ist eine normale Antwort, kein Fehler.

## Was verifiziert ist

**Auf einer echten FortiGate 40F (FortiOS 7.2.3):** Gerät blockieren mit Zurücklesen, Aufheben (von Hand in 3 s), Ablauf nach 5 Minuten, Verlängern der Zeit, eine Datenflusssperre mit Zurücklesen und echtem gestopptem Datenverkehr (ein Client zu einer öffentlichen Adresse auf Port 443; Wirkung und Aufheben sofort), Beenden von Sitzungen (mit *System: Read/Write* angenommen; ein aktiver SSH-Kanal wurde innerhalb von 1 bis 2 s getrennt), Quarantäne über die Quarantäne-Adressgruppe (sofort drin und zurückgelesen, Webzugriff gesperrt, nach 5 Minuten automatisch aufgehoben mit Datenverkehr innerhalb von 1 s wieder da) und eine Bereinigung, die nichts auf dem Gerät zurückließ. Der erste Laborlauf bestand auch die Ablehnungen geschützter Ziele. **Nicht gezeigt:** IPv6, HA, VDOM-Modus, verlorene Antworten, Verhalten bei Neustart und gleichzeitiger Bearbeitung, ein Halten über 24 Stunden und wiederholte Zyklen. Ergebnis: Alle vier Aktionen je Aktion validiert (Entscheidung des Eigentümers, 4.2 und 2026-10-21).

**In den eigenen Tests von DENIS, gegen eine nachgebildete FortiGate:** Anlegen, Finden nach Name, Verschieben und Löschen der Richtlinie, der Adressobjekte und des Dienstes; das Verschieben in die Quarantäne und Wiederherstellen; Beenden von Sitzungen; verlorene Antworten (die Aktion ist *unconfirmed* und lässt sich noch aufheben); ein abgelehnter Schritt nach früheren Schritten (kompensiert, nichts zurückgelassen, oder *partial* und noch aufhebbar); die Ablehnungen wegen fehlender Zustimmung und Laborschalter; verwaiste Objekte, nach Eigentümer-Tag gefunden und nur entfernt, wenn sie ihn tragen.

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `PUT cmdb/firewall/policy/<id>?action=move&before=<id>` setzt eine Richtlinie an die Spitze, und eine neue Richtlinie bekommt die nächste freie ID. DENIS prüft die Position nach dem Verschieben und entfernt die Richtlinie, wenn sie nicht oben gelandet ist.
* `GET monitor/router/lookup?destination=<ip>` antwortet mit der Schnittstelle in `results.interface`.
* Zonenmitglieder sind in `cmdb/system/zone` als `interface[].interface-name` aufgeführt, und ein Zonenmitglied muss über seine Zone referenziert werden.
* Die vordefinierten Dienste `ALL`, `ALL_TCP`, `ALL_UDP` und `ALL_ICMP` existieren.
* FortiOS behält keine Adressgruppe ohne Mitglied (daher ist ein Platzhalter nötig). DENIS entfernt seinen eigenen Eintrag nicht, wenn er das einzige Mitglied ist, und sagt Ihnen, dass Sie einen Platzhalter hinzufügen sollen.
* `firewall/session/close-multiple` mit den Abfrageparametern `saddr` oder `daddr` schließt die Sitzungen dieser Adresse.
* Ob bereits offene Sitzungen durch eine neue Sperrrichtlinie getrennt werden, hängt von der globalen Einstellung `firewall-session-dirty` ab (Standard `check-all`). DENIS ändert sie nicht.
* FortiOS gleicht die ursprüngliche Quelladresse ab (vor Source-NAT). Ein Ziel hinter einer virtuellen IP wird über die virtuelle IP getroffen.
* Die Felder `comments` der Richtlinie und `comment` der Adresse nehmen die 255 Zeichen lange Markierung an.

**Was Sitzungen beenden meldet.** DENIS sagt, was FortiOS geantwortet hat, und nur das:

* **Abgeschlossen** bedeutet, dass FortiOS die Anfrage für mindestens eine Richtung *angenommen* (`status: success`) und keine
  abgelehnt hat (in der anderen Richtung hatte es vielleicht nichts zu schließen). Es ist keine unabhängige Prüfung, dass jede offene
  Sitzung endete; DENIS liest danach nicht die Sitzungstabelle.
* **Abgeschlossen, nichts offen**: FortiOS antwortete für beide Richtungen, dass keine Sitzung passte (nur eine Antwort, die das sagt, wird
  so gelesen). Nichts wurde geschlossen, weil nichts offen war; die Meldung sagt das, und seit 4.2 zählt es nicht
  gegen die Stundenbegrenzung (vor 4.2 wurde es als fehlgeschlagen gemeldet und gezählt).
* **Fehlgeschlagen** mit „HTTP 401 or 403“: Das API-Token ist falsch oder abgelaufen, der Trusted Host enthält den DENIS-Server nicht, oder dem Administratorprofil fehlt *System* read-write. „HTTP 424“: Der Sitzungsfilter fehlte oder wurde nicht
  angenommen. In beiden Fällen wurde nichts geschlossen.
* **Unbestätigt**, wenn FortiOS eine Richtung angenommen, die andere aber nicht (die Meldung nennt beide) oder keine brauchbare
  Antwort gegeben hat (keine Verbindung, ein Timeout, ein unerklärter Serverfehler oder ein Erfolgscode ohne Bestätigung): Sitzungen
  können geschlossen worden sein oder auch nicht. Prüfen Sie auf der FortiGate (*Dashboard → FortiView Sessions* oder
  `diagnose sys session filter src <ip>` und `diagnose sys session list`).

Dieselbe Anfrage wird gesendet, wenn *Gerät blockieren* angewendet wird; dort wird ihre Antwort als Notiz in den Schritten der
Aktion festgehalten und ändert nie das Ergebnis der Sperre selbst.

## Grenzen

* Nur IPv4. FortiOS führt IPv6-Objekte auf eigenen Endpunkten, die DENIS nicht verwendet.
* Datenverkehr zwischen zwei Geräten im selben Subnetz passiert die Firewall nicht, und keine Regel darauf stoppt ihn.
* Die Richtlinie steht nur oben in der Tabelle. Kein anderer Anker wird angeboten.
* Eine Sperrrichtlinie für einen Datenfluss in beide Richtungen besteht aus zwei Richtlinien (`denis-<tag>-<id>` und `denis-<tag>-<id>-r`).
* Eine Änderung zur Zeit auf einer FortiGate (4.1.2): Eine Sperre, ein Aufheben oder das Entfernen eines verwaisten Objekts hält die Firewall für
  seinen gesamten Lauf; ein anderes wartet bis zu zwei Minuten und wird dann ohne Änderung abgelehnt. Das Beenden von Sitzungen hält
  sie nicht.

## Wo ist es angeschlossen (4.4)

Ist **Lesen, was diese Firewall verwaltet (nur lesend)** angekreuzt (bei einem neuen Konnektor angekreuzt; ein vor 4.4 angelegter Konnektor bleibt aus, bis Sie es ankreuzen), liest DENIS, welche FortiAP- und FortiSwitch-Einheiten diese FortiGate verwaltet, und die WLAN-Clients auf ihren FortiAPs. Die Karte zeichnet dann eine verwaltete Einheit unter die FortiGate, mit der Schnittstelle, die die FortiGate nennt, statt sie frei schweben zu lassen, und die Geräteseite eines WLAN-Clients sagt, an welchem FortiAP er ist, die SSID und das Signal. DENIS sendet nur `GET`-Anfragen, mit demselben API-Token, derselben Adresse, VDOM und Zertifikatseinstellung wie im Rest dieses Konnektors. Ein Nur-Lese-Administratorprofil (Lesezugriff auf Wireless, Switch controller und System) genügt. Jede Aussage über FortiOS unten trägt eine Kennzeichnung:

* **dokumentiert** (geprüft am 2026-11-02): das Konfigurationsobjekt des Switches `GET /api/v2/cmdb/switch-controller/managed-switch` und seine Felder `switch-id`, `name`, `sn` und `fsw-wan1-peer` (die FortiGate-Schnittstelle, über die der Switch angeschlossen ist) sowie der Antwortumschlag mit `results`. Fortinets eigene Antwortreferenz für die Monitor-Aufrufe liegt hinter einem Fortinet-Entwicklerlogin, das nicht verfügbar war.
* **beste Vermutung** (aus Berichten aus der Praxis, **nicht geprüft**): die Monitor-Aufrufe `GET /api/v2/monitor/wifi/managed_ap` (`wtp_id`, `name`, `connecting_from`, `connecting_interface`, `mesh_uplink`), `GET /api/v2/monitor/switch-controller/managed-switch/status` (`serial`, `name`, `connecting_from`, `fgt_peer_port_name`, `peer_device_name`, `peer_port_name`) und `GET /api/v2/monitor/wifi/client` (`mac`, `ip`, `ssid`, `wtp_id`, `wtp_name`, `signal`, `vlan`) und dass die Schnittstelle eines FortiAP durch `connecting_interface` benannt wird.
* **verifiziert**: noch nichts. Keine FortiGate hat diese Aufrufe für DENIS beantwortet.

Was die Karte zeigt und was nicht:

* Eine Einheit wird nur dann unter die FortiGate gezeichnet, wenn die Antwort eine Schnittstelle für sie nennt. Ein FortiSwitch, dessen Antwort einen anderen verwalteten Switch als Gegenstelle nennt, wird unter diesen Switch gezeichnet, mit dem Port der Gegenstelle. Ein FortiAP, der sagt, er sei an einer Mesh-Verbindung, wird unter nichts gezeichnet (sein übergeordneter Access Point wird nicht genannt).
* Die Antwort nennt die Schnittstelle, über die eine Einheit verbunden ist, nicht das Kabel dahinter: Ein in einen FortiSwitch gesteckter FortiAP wird weiterhin unter die FortiGate gezeichnet, bis DENIS den Port vom Switch selbst erfährt: Wenn dieser FortiSwitch auch einer der Switches ist, die DENIS über SNMP liest, wird der Port durch die [Port-Verknüpfung](../switches.md#port-verknüpfung-der-port-eines-access-points-oder-switches-den-ein-controller-nicht-genannt-hat) ergänzt (die Zeile sagt dann *Port von ... über LLDP gelernt* oder *über die MAC-Tabelle*); sonst sagt die Zeile *vom Controller gemeldet*.
* Kabelgebundene Clients hinter einem FortiSwitch werden in dieser Version nicht gelesen. Wird eine der drei Listen nicht beantwortet, wird das Beantwortete angezeigt, und die Lesung zählt als teilweise.
* Die eigene Hardwareadresse der FortiGate ist nicht bekannt, daher ist es der Kasten des Konnektors auf der Karte, unter dem die Einheiten hängen.

## Zugangsdaten

Das API-Token wird nur im verschlüsselten Secret-Speicher (`nac.fortigate.api_token`) gespeichert und als `Authorization: Bearer <token>` gesendet. Es wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: dieselbe Sperrgruppe, dieselben Adressobjekte (`denis-block-<ip>`), dieselben Journalzeilen. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Name der Quarantäne-Adressgruppe (optional)**: Die Adressgruppe, die Sie für die Quarantäne angelegt haben. DENIS verschiebt ein Gerät hinein und zurück, und sonst nichts: Was die Gruppe erreichen darf, entscheiden Ihre eigenen Richtlinien auf der FortiGate. DENIS legt nie eine Erlaubnisregel an. Lassen Sie das Feld leer, um die Quarantäne für diese FortiGate auszuschalten.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Sperrrichtlinie auf dieser FortiGate anlegen, oben in der Richtlinientabelle, mit dem Namen denis-... und dem Vermerk DENIS managed, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an und verwendet nie irgendeine Schnittstelle oder irgendeine Adresse. Eine falsche Sperrregel kann Datenverkehr abschneiden: Schalten Sie dies nur ein, wenn Sie das hinnehmen.
- **Melden, wenn sich überwachte Teile der Konfiguration ändern (Experimentell)**: Standardmäßig aus. Nur lesend: Alle 15 Minuten liest DENIS die Markierung `revision` von 16 Teilen der Konfiguration (Richtlinien, Adressen, Dienste, Schnittstellen, Routen, IPsec-VPN, DHCP, Benutzer, Administratoren, Systemeinstellungen) mit demselben API-Token und sagt, wenn sich einer davon geändert hat, nie, was sich geändert hat. Eine Änderung in einem anderen Teil wird nicht gesehen. Siehe [Konfigurationsänderungen](../config-changes.md#fortigate-eine-teilweise-überwachung).

## 4.5.0: Prüfungen und Aufhebungen

* **Das VDOM wird** im Datensatz der Aktion festgehalten (`vdom`); ihr Aufheben und Zurücklesen gehen an dieses VDOM, auch nachdem die
  VDOM-Einstellung des Konnektors geändert wurde. Eine vor 4.5.0 gemachte Aktion verwendet wie zuvor die heutige Einstellung.
* **Eine Sperrrichtlinie, die jemand** unter eine Erlaubnisrichtlinie verschoben, deaktiviert oder bearbeitet hat, lässt die Aktion mit einem Hinweis aktiv
  („DENIS's policy ... is still on the FortiGate, but no longer on top ...“); das Aufheben entfernt sie. Erst eine
  verschwundene Richtlinie schließt die Aktion.
* Ein Aufheben eines Datenflusses, das seine Dienst- oder Adressobjekte nicht löschen oder lesen kann, führt sie sofort als zurückgelassen auf.

## 4.10.1: geänderte Objekte

* **Ein Objekt von DENIS, das noch mit anderer Adresse oder anderem Typ in der Gruppe ist, oder eines der beiden
  Objekte einer Namenssperre, das herausgenommen wurde, ist eine Abweichung:** Die Aktion bleibt mit einer Meldung
  offen. Nur eine Gruppe, die keines der Objekte der Aktion enthält, schließt sie.
* Auch eine Datenflusssperre, die eine ihrer beiden Richtlinien verloren hat, ist eine Abweichung, nicht „nicht
  feststellbar“. Ebenso eine, deren Adressobjekte oder Dienst nicht mehr die zwei Adressen und den Port enthalten.
* **Eine Kopie bleibt unberührt.** Eine Kopie der Richtlinie von DENIS unter einem anderen Namen wird nicht gelöscht, solange die eigene
  von DENIS da ist oder nachdem das Aufheben sie gelöscht hat. Nur wenn der Name von DENIS fehlt, gilt die andere als die umbenannte Richtlinie.
* **Ein umbenanntes Objekt wird über das Kennzeichen von DENIS gefunden.** Wurde die Richtlinie oder das Adressobjekt
  von DENIS auf dem FortiGate umbenannt, zeigt die regelmäßige Prüfung eine Abweichung, und das Aufheben entfernt es
  unter dem Namen, den es jetzt hat. Dass FortiOS den neuen Namen in der Gruppe zeigt, ist dokumentiert, nicht
  verifiziert.

<!-- source-sha256: 15ca4a6d9c364820910c7b0d378134603b9193d33df34dbd2bdbac8625bd5a16 -->
