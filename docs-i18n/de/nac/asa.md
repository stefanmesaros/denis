# Durchsetzung: Cisco Adaptive Security Appliance (ASA)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/asa.md).*

Status: **Experimentell.** Alles Folgende wurde aus der veröffentlichten ASA-Befehlsreferenz von Cisco gebaut und gegen eine nach Skript nachgebildete ASA in den eigenen Tests von DENIS geprüft. Es wurde nie gegen eine echte ASA ausgeführt. Die noch unbewiesenen Verhaltensweisen des Herstellers stehen unten unter *Verifiziert und nicht verifiziert*.

Laborbetrieb: Jede Aktion dieses Konnektors ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* sowohl *Experimentelle Aktionen erlauben (Laborbetrieb)* als auch *Experimentelle Aktionen erlauben (Laborbetrieb)* eingeschaltet hat. Dieser Konnektor ist neu in 4.1 und hat keine ältere Schaltfläche zum Blockieren. Alles läuft über den Dialog Reagieren: ein Plan, den Sie lesen, eine Bestätigung, eine Zeitbegrenzung (standardmäßig eine Stunde) und ein Aufheben, das DENIS auch selbst vornimmt, wenn die Zeit abgelaufen ist.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für DNS- und Verzeichnisserver, für alles in den *geschützten Netzwerken* des Konnektors und in *Diese IP-Adressen nie blockieren*, für die Adresse, mit der Sie die Konsole erreichen, und für jede Adresse der ASA selbst (ihre Schnittstellen, die Verwaltungsschnittstelle und die Standby-Adresse eines Failover-Paars, die DENIS jedes Mal von der ASA liest).

## Was DENIS auf einer ASA tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Objektgruppe) | Ein Netzwerkobjekt `denis-<tag>-<id>` (`host <address>`, seine Beschreibung beginnt mit der Markierung `DENIS managed; owner <tag>; action <id>; ...`), mit `network-object object` in die `object-group network` aufgenommen, die Sie für Sperren angelegt haben. | Es legt nicht die Zugriffsregel an, durch die die Gruppe etwas sperrt: Das tut **Ihre eigene Zugriffsregel**, die auf die Gruppe verweist. Es beendet keine offenen Verbindungen (verwenden Sie *Sitzungen beenden*). |
| **Quarantäne** (Objektgruppe) | Dasselbe Netzwerkobjekt, in eine zweite `object-group network` aufgenommen, die Sie für die Quarantäne angelegt haben. | Es legt **gar keine Zugriffszeile** an und nie eine Permit-Zeile. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Zugriffsregeln. |
| **Datenfluss sperren** (Sperrzeile) | Zwei Netzwerkobjekte (`denis-<tag>-<id>-src` und `-dst`) und, oben in der von Ihnen benannten Zugriffsliste, eine Bemerkung (remark) `DENIS managed denis-<tag>-<id>` und eine Zeile `extended deny`, die auf die beiden Objekte verweist, für einen Quellhost, einen Zielhost, ein Protokoll und einen Port. Bei beiden Richtungen: eine zweite Bemerkung und Zeile `denis-<tag>-<id>-r`. | Es schreibt nie eine Permit-Zeile, ein Netzwerk oder `any` oder eine Zeile für die eigenen Adressen der ASA. Nur mit angekreuztem *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. |
| **Sitzungen beenden** (clear conn) | `clear conn address <address>` für eine IPv4-Adresse, nachdem gezählt wurde, dass nicht mehr als 2000 Verbindungen dafür offen sind. | Es lässt sich nicht rückgängig machen, und das Gerät kann sofort neue Verbindungen öffnen. Nie `clear conn all`, nie eine Adresse der ASA selbst. |
| Port deaktivieren | Auf einer Firewall nicht möglich. | |

Jedes Objekt, das DENIS anlegt, trägt die Markierung in seiner Beschreibung (und in der Bemerkung einer Zeile), daher ist das Entfernen exakt: DENIS entfernt anhand des Namens nur, was seine eigene Markierung trägt, und ein Objekt mit dem Tag einer anderen Installation wird nie angefasst. Von Ihnen eingetippter Text (die Begründung) wird nie auf die ASA geschrieben: Die Markierung enthält nur den eigenen Tag von DENIS, die Aktionsnummer, Ihren Anmeldenamen und die geplante Endzeit.

## Kein Commit, kein Rollback-Timer: was das bedeutet

Eine ASA hat keine Kandidatenkonfiguration. **Jeder Befehl wirkt in der laufenden Konfiguration in dem Augenblick, in dem die ASA ihn annimmt**, und es gibt keine Sperre und keinen Timer, der ihn rückgängig macht. DENIS tut deshalb Folgendes:

* es hält **jeden Befehl** als Schritt der Aktion fest (Sie können sie in den Details der Aktion lesen);
* es schreibt die **Markierung zuerst** (die Beschreibung eines Objekts vor seiner Adresse), sodass ein nur halb angelegtes Objekt noch erkennbar von DENIS stammt und wieder entfernt wird;
* es macht die angenommenen Schritte rückgängig, wenn ein späterer Schritt abgelehnt wird, und wenn das nicht geht, lässt es die Aktion aktiv und als teilweise markiert, sodass ein Aufheben (oder der nächste automatische Versuch) sie zu Ende führt;
* es liest danach die Konfiguration zurück: bei einer Mitgliedschaftsaktion das Gruppenmitglied und das Objekt und bei einer Datenflusssperre die **Position der Zeilen in der Zugriffsliste** (die ersten Zeilen der Liste müssen die eigene Bemerkung und Zeile von DENIS sein, mit nichts als anderen DENIS-Zeilen darüber). Eine Zeile, die nicht oben gelandet ist, wird wieder entfernt, und die Aktion schlägt fehl. **Trefferzähler werden nie als Beweis verwendet.**

### `write memory`

DENIS führt standardmäßig **kein** `write memory` aus. Seine Änderungen leben nur in der laufenden Konfiguration,
sodass ein Neustart (reload) der ASA sie entfernt, was zu einer Aktion passt, die von selbst endet. `write memory`
speichert jede nicht gespeicherte Änderung auf der ASA, einschließlich unfertiger Änderungen anderer Administratoren,
daher macht DENIS das nicht für Sie, sofern Sie es nicht verlangen. Nach einem Aufheben schaut DENIS in die
gespeicherte Konfiguration und warnt, wenn ein Neustart die Sperre zurückbringen würde: nur, wenn eine gespeicherte
Gruppe oder eine aktive gespeicherte Sperrzeile das Objekt noch verwendet (4.11.0; ein Objekt allein sperrt nichts).

Kreuzen Sie *Konfiguration nach jeder Änderung speichern (write memory)* an, führt DENIS nach einer Änderung und nach deren Entfernen `write memory` aus, und der Plan sagt, dass dadurch auch alles andere Ungespeicherte gespeichert wird. Ein fehlgeschlagenes Speichern macht die Änderung nicht rückgängig: Die Aktion bleibt in Kraft, und das fehlgeschlagene Speichern ist ein Schritt in ihren Details. Im Multiple-Context-Modus gehört das Speichern zum jeweiligen Kontext.

## Kontexte, Failover und Privilegien

* **Multiple-Context-Modus.** Nennen Sie den Kontext unter *Sicherheitskontext*. DENIS liest `show mode`, wechselt mit `changeto context <name>` und prüft, dass der Prompt `hostname/<name>` zeigt, was im Multiple-Modus der Standardprompt ist. Es schreibt nie im Systemkontext und lehnt ab, wenn der Prompt den Kontext nicht zeigt. Auf einer ASA im Einzelmodus muss der Kontext leer sein.
* **Failover.** DENIS ändert nur die **aktive** Einheit; erreicht es die Standby-Einheit, lehnt es ab. Richten Sie den Konnektor auf die Adresse der aktiven Einheit. Die aktive Einheit repliziert Konfigurationsänderungen zu ihrem Partner.
* **Privilegien.** Das Konto braucht Privilegstufe 15, damit es nach dem Anmelden bei `hostname#` landet (mit `aaa authorization exec ... auto-enable` oder einem lokalen Benutzer mit Privilegstufe 15, wo Ihre ASA-Version das tut), oder Sie speichern das Enable-Passwort des Kontos (*Enable-Passwort*, versiegelt als `nac.asa.enable_password`). Ohne eines davon lehnt DENIS ab.

## Einrichtung auf der ASA

Die Befehle sind die ASA-CLI; prüfen Sie sie anhand der Dokumentation von Cisco für Ihre Softwareversion, bevor Sie sich darauf verlassen.

1. **SSH vom DENIS-Host.** `ssh <DENIS address> 255.255.255.255 <interface name>` (zum Beispiel `ssh 192.0.2.5 255.255.255.255 inside`) und `aaa authentication ssh console LOCAL`. Der DENIS-Host braucht einen OpenSSH-Client (`ssh`) und `sshpass` in seinem Pfad, wie beim Juniper-Konnektor. Eine ASA, die nur alte SSH-Algorithmen anbietet (zum Beispiel `diffie-hellman-group1-sha1`), wird von aktuellen OpenSSH-Clients abgelehnt: Erlauben Sie auf der ASA einen aktuellen Schlüsselaustausch (`ssh key-exchange group dh-group14-sha256`).
2. **Ein Benutzer.** `username denis password <a long random password> privilege 15`. Cisco hat keine Lese-Schreib-Rolle unter 15, die die Befehle abdeckt, die DENIS ohne Befehlsautorisierung sendet; verwenden Sie Befehlsautorisierung (TACACS+ oder lokal), erlauben Sie mindestens: `terminal`, `show mode`, `show failover`, `show version`, `show running-config` (object, object-group, access-list, access-group, interface), `show interface ip brief`, `show conn`, `changeto context`, `configure terminal` und darin `object network`, `object-group network`, `network-object`, `host`, `description`, `access-list`, `no`, `exit`, `end`, `clear conn` und `write memory`, wenn Sie die Speicheroption ankreuzen.
3. **Die Sperrgruppe und Ihre eigene Regel.** `object-group network DENIS-BLOCK` (sie muss mindestens ein Mitglied haben, bevor DENIS sie nutzt: DENIS fügt nichts in eine leere Gruppe ein; fügen Sie einen Platzhalter hinzu, zum Beispiel ein Netzwerkobjekt für `192.0.2.255`) und **Ihre eigene** Zugriffsregel, die die Gruppe sperrt, weit oben in der Liste, die Ihre Schnittstelle verwendet: `access-list OUTSIDE_IN extended deny ip object-group DENIS-BLOCK any` (und dasselbe mit der Gruppe als Ziel, wenn Sie auch den Datenverkehr dorthin stoppen wollen).
4. **Quarantäne (optional).** Eine zweite `object-group network` (mit einem Platzhaltermitglied) und **Ihre eigenen Zugriffsregeln**, die sie verwenden: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und sperren Sie den Rest. DENIS legt diese Regeln nie an, prüft oder ändert sie nicht.
5. **Datenflusssperren (optional).** Nennen Sie die erweiterte Zugriffsliste, oben in die DENIS Sperrzeilen setzen darf. Sie muss mit `access-group <list> in interface <name>` (oder `global`) an eine Schnittstelle gebunden sein. DENIS lehnt eine Liste ab, die nicht so gebunden ist, und eine Liste, die auch mit `control-plane` gebunden ist. Eine Zeile stoppt nur Datenverkehr, der in die Schnittstelle eintritt, an die die Liste gebunden ist, und nur **neue** Verbindungen: Offene bleiben offen (verwenden Sie auch *Sitzungen beenden*). Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Zeilen in Zugriffslisten auf dieser ASA schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Datenflussregel an. Das Einschalten braucht erneut Ihr Passwort, wie das Einschalten der Durchsetzung.
6. **In DENIS** (*Netzwerk → Ausstattung → Connector hinzufügen → Cisco ASA*): **Geräteadresse**, **SSH-Port**, **SSH-Benutzername** und **SSH-Passwort** (versiegelt als `nac.asa.password`), die **Sperr-Objektgruppe**, die optionale Quarantänegruppe, Zugriffsliste und der Kontext sowie die Einstellungen zum Hostschlüssel unten.

## Hostschlüssel

Die Prüfung ist **standardmäßig an**: DENIS führt `ssh` mit `StrictHostKeyChecking=yes` gegen die von Ihnen benannte `known_hosts`-Datei aus, sodass eine Verbindung zu einem Gerät, dessen Schlüssel nicht in dieser Datei steht, abgelehnt wird. DENIS nimmt nie beim ersten Kontakt einen Schlüssel an. Legen Sie den Schlüssel der ASA selbst dort ab, zum Beispiel mit `ssh-keyscan -t ecdsa <address>`, geprüft gegen den Fingerabdruck, den die ASA anzeigt (`show ssh fingerprint`, wo Ihre Version ihn hat). Den Haken bei *SSH-Hostschlüssel prüfen* zu entfernen ist nur für ein Labor: Jede Verbindung nimmt dann den Schlüssel an, der antwortet.

## Wie DENIS mit der ASA spricht

DENIS startet `ssh` und `sshpass` nur aus einem Systemordner und nur, wenn das Programm und sein Ordner root gehören und niemand sonst sie beschreiben darf (seit 4.10.1). Ein in einem eigenen Ordner eines Benutzers installiertes Programm, zum Beispiel `sshpass` aus Homebrew unter macOS, wird mit diesem Grund abgelehnt.

Jeder Aufruf öffnet eine SSH-Sitzung mit dem eigenen `ssh` des Hosts (`-tt`, ein Passwortversuch, kein Agent, keine Benutzerkonfigurationsdatei, `TERM=dumb`; sowohl `ssh` als auch `sshpass` müssen in einem Systemordner liegen und root gehören, daher wird `sshpass` aus Homebrew unter macOS abgelehnt, seit 4.10.1), meldet sich an, setzt `terminal pager 0` und `terminal width 511`, erledigt seine Arbeit und schließt. Das Passwort wird dem Kindprozess nur über seine Umgebung übergeben (`sshpass -e`), nie auf der Befehlszeile. Jedes Warten hat eine Frist (25 Sekunden je Befehl, 60 Sekunden für `write memory`, 4 Minuten für eine ganze Sitzung), die Antwort eines Befehls wird bei 2 MB abgeschnitten, und eine Sitzung, die bei einer Rückfrage anhält (`[confirm]`, ein Passwort, `--More--`), wird beendet, nie beantwortet. Eine Zeile, die DENIS sendet, enthält nur Buchstaben, Ziffern und die Satzzeichen eines Namens oder einer Adresse, nie ein Fragezeichen (das eine ASA um Hilfe bittet). Namen, die eine Befehlszeile erreichen (die Gruppen, die Liste, der Kontext), sind beim Speichern der Einstellungen auf Buchstaben, Ziffern, Punkte, Bindestriche und Unterstriche beschränkt.

DENIS führt je ASA-Konnektor eine Sitzung zur Zeit aus, sodass zwei eigene Aktionen ihre Lese- und Schreibvorgänge nicht verschachteln.

## Zugangsdaten

Ein Benutzername (einfache Konfiguration), ein Passwort (`nac.asa.password`) und optional ein Enable-Passwort (`nac.asa.enable_password`). Beide werden versiegelt gespeichert, nie protokolliert, im Audit erfasst oder zurückgegeben.

## Was DENIS festhält

Die Journalzeile wird geschrieben, bevor sich etwas ändert (`unconfirmed`), der Audit-Eintrag, bevor der Konnektor angefasst wird, und jeder Befehl ist ein Schritt. Ein Aufheben oder ein automatisches Ende entfernt anhand von Name und Markierung und liest die Konfiguration zurück; lehnt die ASA ab, bleibt die Aktion aktiv, und DENIS versucht es erneut, mit wachsenden Pausen, und sagt es Ihnen.

Die regelmäßige Prüfung aktiver Aktionen (4.6.1) liest die ASA auf dieselbe Weise. Eine Sperrzeile, die noch in der
Liste, aber nicht mehr oben ist oder nicht mehr so, wie DENIS sie geschrieben hat (zum Beispiel mit hinzugefügtem
`log` oder `inactive`), und ein DENIS-Objekt, das noch in der Sperrgruppe ist, dessen Adresse oder Markierung aber
geändert wurde, lassen die Aktion aktiv und werden als außerhalb von DENIS geändert angezeigt; seit 4.11.0 gilt
dasselbe für eine Sperrzeile, deren Adressobjekte geändert wurden, und eine solche Sperre wird nicht als bestehend
gemeldet; das Aufheben entfernt sie trotzdem. Erst wenn keine Bemerkung und keine Sperrzeile der Aktion mehr übrig ist
(ein Datenfluss) oder die Gruppe das Objekt von DENIS nicht mehr enthält (eine Mitgliedschaft), wird die Aktion als
außerhalb von DENIS entfernt geschlossen. Eine Zugriffsliste oder Gruppe, die nicht gelesen werden kann oder unter
ihrem Namen nicht gefunden wird, ist *nicht feststellbar*, nie *entfernt*.

Objekte und Zeilen, die die Markierung Ihrer DENIS-Installation tragen, aber zu keiner aktiven Aktion gehören (zum Beispiel nach einer Datenbankwiederherstellung), werden als verwaiste Objekte aufgeführt, mit einer Schaltfläche zum Entfernen. Objekte mit dem Tag einer anderen Installation und alles ohne die Markierung werden nie als die von DENIS aufgeführt und nie entfernt.

## Alles von Hand entfernen

* Objekte: `show running-config object network | include denis-` und `no object network denis-<tag>-<id>` (entfernen Sie es zuerst aus Ihrer Gruppe: `object-group network DENIS-BLOCK`, `no network-object object denis-<tag>-<id>`).
* Zeilen: `show running-config access-list <list>`, dann `no access-list <list> ...` mit dem Text jeder Zeile, die `DENIS managed` trägt oder auf ein `denis-`-Objekt verweist.
* Sitzungen lassen sich nicht wiederherstellen.

## Verifiziert und nicht verifiziert

* **Verifiziert (gegen eine nach Skript nachgebildete ASA und die SSH-Schicht gegen ein Ersatzskript für `ssh`, in der Testsuite):** die Befehlsfolge jeder Aktion, die Markierung, die Reihenfolge (Markierung vor Adresse), die Gruppenmitgliedschaft, dass nie eine Permit-Zeile geschrieben wird, die Positionsprüfung und das Entfernen einer Zeile, die nicht oben gelandet ist, die Kompensation eines fehlgeschlagenen Schritts und der teilweise Zustand, wenn er nicht rückgängig zu machen ist, eine verlorene Antwort, die durch Zurücklesen geklärt wird, Ablehnungen (eigene Adressen, leere oder fehlende Gruppe, eine nicht gebundene Zugriffsliste, die Control Plane, ein fremdes Objekt oder eine fremde Zeile unter dem Namen von DENIS, Objekte einer anderen Installation), Kontexte, die Standby-Einheit, das Enable-Passwort, die Speicherrichtlinie, Auflisten und Entfernen verwaister Objekte und dass Ablehnungen nichts senden.
* **Nicht verifiziert: alles auf einer echten ASA.** Insbesondere Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):
  * Die Prompts nach dem Anmelden (`hostname#`, `hostname(config)#`, `hostname(config-network-object)#`, `hostname(config-network-object-group)#`, `hostname/context#`) und dass `terminal pager 0`, `terminal width 511` und `show mode` angenommen werden.
  * `show running-config object-group id <name>` und `show running-config object network <name>` geben für ein nicht existierendes Objekt nichts aus (oder einen Fehler, der das sagt).
  * `show running-config access-list <name>` listet Bemerkungen und erweiterte Zeilen in Auswertungsreihenfolge auf, gibt einen TCP- oder UDP-Port mit seinem Schlüsselwort aus (`eq https` für 443; DENIS kennt etwa 80 Schlüsselwörter und liest alles andere als „nicht feststellbar“) und gibt einen Objektverweis als `object <name>` aus.
  * `access-list <name> line 1 extended deny ... object A object B` und `access-list <name> line 1 remark ...` fügen oben ein, eine Bemerkung zählt als eigene Zeile, und `no access-list <name> <die Zeile wie angezeigt>` löscht sie.
  * `no object network <name>` wird abgelehnt, solange eine Zugriffsliste oder Gruppe noch darauf verweist (DENIS entfernt zuerst die Verweise).
  * `clear conn address <address>` beendet die Verbindungen, deren Quelle oder Ziel diese Adresse ist, und antwortet mit `N connection(s) deleted.`.
  * Zugriffslisten gleichen auf ASA 8.3 und neuer echte (nicht übersetzte) Adressen ab: Ein Datenfluss, dessen Ziel hinter einem statischen NAT liegt, wird über seine echte Adresse getroffen.
  * `show failover | include This host` enthält auf der Standby-Einheit das Wort Standby.
  * Ob eine gerade geleerte Objektgruppe von den Zugriffsregeln, die sie verwenden, so behandelt wird, wie Sie es erwarten (der Grund, warum DENIS eine Gruppe nie leer lässt).
  * Ob der Text einer Bemerkung mit den Zeichen, die DENIS verwendet, angenommen wird, und die Höchstlängen von Objektnamen (64), Beschreibungen (200) und Bemerkungen (100); die Markierung und die Namen von DENIS bleiben darunter.

## Grenzen

* Nur IPv4.
* Eine Datenflusssperre, deren Zeilen noch oben in einer Liste stehen, die nicht mehr an eine Schnittstelle oder global gebunden ist (durch eine andere `access-group` ersetzt), stoppt nichts: Seit 4.6.2 zeigt die Prüfung dies als Abweichung, nicht in Kraft, und das Aufheben entfernt die Zeilen trotzdem. Eine nicht lesbare Bindung ist „nicht feststellbar“.
* Eine Datenflusssperre, die ihre Bemerkung (remark) oder eine ihrer Zeilen verloren hat, ist eine Abweichung (4.10.1). Eine Liste, die leer gelesen wird, während die Objekte von DENIS noch da sind, ist „nicht feststellbar“.
* Eine Datenflussregel stoppt neue Verbindungen, die in die Schnittstelle eintreten, an die die Liste gebunden ist. Sie stoppt keinen Datenverkehr innerhalb eines Subnetzes und trennt keine offenen Verbindungen.
* Gerät blockieren und Quarantäne tun nichts, bis **Ihre eigene** Zugriffsregel auf die Gruppe verweist.
* Eine ASA zur Zeit je Konnektor; ein Failover-Paar ist ein Konnektor, der auf die aktive Einheit zeigt.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Sicherheitskontext (nur im Multiple-Context-Modus)**: Auf einer ASA im Einzelmodus leer lassen. Auf einer ASA im Multiple-Context-Modus nennen Sie den Kontext, in dem DENIS arbeitet. DENIS prüft, dass es ihn erreicht hat, und schreibt nie im Systemkontext.
- **Name der Sperr-Objektgruppe**: Die Objektgruppe (Netzwerk), die Sie für Sperren angelegt haben. DENIS fügt ihr ein Netzwerkobjekt für das Gerät hinzu und nimmt es wieder heraus, und sonst nichts: Ob die Gruppe etwas sperrt, entscheidet Ihre eigene Zugriffsregel, die darauf verweist. Offene Verbindungen bleiben offen, bis sie enden oder Sie auch die Sitzungen beenden.
- **Name der Quarantäne-Objektgruppe (optional)**: Die Objektgruppe (Netzwerk), die Sie für die Quarantäne angelegt haben. DENIS verschiebt ein Gerät hinein und wieder heraus, und sonst nichts: Was die Gruppe erreichen darf, entscheiden Ihre eigenen Zugriffsregeln auf der ASA. DENIS legt nie eine Erlaubnisregel an. Lassen Sie das Feld leer, um die Quarantäne für diese ASA auszuschalten.
- **Zugriffsliste für Flusssperren (optional)**: Die Zugriffsliste, oben in die DENIS Sperrzeilen setzt, wenn Sie einen Datenfluss sperren. Sie muss an eine Schnittstelle (in) oder global gebunden sein. Die Regel stoppt nur Datenverkehr, der in die Schnittstelle eintritt, an die die Liste gebunden ist. Lassen Sie das Feld leer, um Datenflusssperren für diese ASA auszuschalten.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Sperrzeile oben in die oben genannte Zugriffsliste setzen, davor eine Bemerkung, dass DENIS sie verwaltet, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Permit-Zeile an und verwendet nie eine andere Adresse als die beiden Hosts des Datenflusses. Eine falsche Sperrzeile kann Datenverkehr abschneiden: Schalten Sie dies nur ein, wenn Sie das hinnehmen.
- **Konfiguration nach jeder Änderung speichern (write memory)**: Standardmäßig aus: DENIS ändert nur die laufende Konfiguration, sodass ein Neustart seine Änderungen entfernt. Ist es an, führt DENIS nach einer Änderung und nach deren Entfernen write memory aus. Write memory speichert jede nicht gespeicherte Änderung auf der ASA, einschließlich unfertiger Änderungen anderer Administratoren.

## 4.5.0: Aufhebungen

* **Gespeicherte Konfiguration.** Ist das Speichern aus, schaut ein Aufheben in die gespeicherte Konfiguration: Hat das eigene
  `write memory` eines Administrators das Objekt von DENIS gespeichert, sagt das Ergebnis, dass die Sperre nach einem Neustart zurückkommt („The ASA's saved
  configuration still holds DENIS's object ...“).
* **Ein anderswo verwendetes Objekt** (`no object network` abgelehnt) lässt das Aufheben nicht mehr fehlschlagen: Die Mitgliedschaft oder die
  ACL-Zeilen sind die Sperre; das Objekt wird als zurückgelassen aufgeführt. Das Zurücklesen eines Aufhebens fragt nur nach jenen.
* Nur die eigenen `extended deny`-Zeilen von DENIS zählen als Zeilen von DENIS über seiner Regel.

## 4.6.2: eine Gruppe oder Zugriffsliste, die unter ihrem Namen nicht gefunden wird

Aus dem Code dokumentiert. Ein Aufheben, dessen Sperrgruppe unter dem von der Aktion festgehaltenen Namen nicht gefunden wird, während das Objekt von DENIS
noch auf der ASA ist, oder dessen Zugriffsliste leer gelesen wird, während die Objekte des Datenflusses von DENIS noch da sind (die Gruppe oder Liste wurde
umbenannt oder neu aufgebaut), entfernt nichts und ist nicht „aufgehoben“: Die Aktion bleibt offen (*The firewall has no group … any more*,
*The firewall has no access list … any more*). Das Zurücklesen eines solchen Aufhebens ist „nicht feststellbar“.

<!-- source-sha256: ed09014ebf9aed0e495d221a4f4c7ed5bfe8b836eeec034be497591baf2e4d23 -->
