# RADIUS-Accounting (Netzwerkanmeldungen)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/radius-accounting.md).*

**Experimentell** (4.6.0, standardmäßig aus). DENIS kann die RADIUS-Accounting-Datensätze (RFC 2866) empfangen, die Ihre
Switches, WLAN-Controller oder Ihr RADIUS-Server ohnehin erzeugen, und zeigen, wer an welchem Gerät angemeldet ist, über
welches Zugangsgerät und welchen Port und seit wann. Getestet wurde es nur gegen von den eigenen Tests von DENIS
auf 127.0.0.1 geschriebene Datensätze und einmal auf echten Geräten (siehe *Laborergebnis 2026-11-18* unten). **Nur dieser eine Lauf auf einem Cisco Catalyst
2960-X ist verifiziert; alles andere wurde noch nicht gegen echte Geräte ausgeführt.**

Wie sicher jede Aussage auf dieser Seite ist:

* **dokumentiert**: Ein RFC oder ein Herstellerdokument sagt es (genannt);
* **verifiziert**: im Quellcode von DENIS gelesen, durch die eigenen Tests von DENIS auf 127.0.0.1 geprüft oder auf echten Geräten gesehen (dann
  sind Datum, Gerät und Version genannt);
* **beste Vermutung**: keines von beidem; es muss noch auf dem Prüfstand geprüft werden.

## Was es tut und was es nicht tut

* **DENIS ist kein RADIUS-Server.** Es öffnet einen UDP-Port, der nur Accounting-Request-Pakete empfängt. Es beantwortet
  nie eine Anmeldeanfrage (Access-Request): Niemand kann sich bei DENIS authentifizieren, und ein Gerät, dessen Anmeldung von
  DENIS abhinge, käme nie hinein. Ein trotzdem ankommender Access-Request wird gezählt, und die Seite Zustand sagt, dass einem Gerät
  gesagt wurde, DENIS als Anmeldeserver zu verwenden (verifiziert).
* **Ein weiterer Accounting-Server.** Sie fügen DENIS Ihren Geräten *neben* dem Accounting-Server hinzu, den Sie schon haben. Ihr
  RADIUS-Server entscheidet weiterhin, wer sich anmelden darf. DENIS bleibt außerhalb des Anmeldewegs (beste Vermutung, dass die Anmeldungen eines Switches
  nicht betroffen sind, wenn DENIS ausgefallen ist; auf dem Prüfstand zu prüfen).
* **Beantwortet erst, nachdem gespeichert wurde** (dokumentiert: RFC 2866 Abschnitt 2). Kann die Datenbank einen Datensatz nicht aufnehmen, antwortet DENIS
  nicht, und das Gerät sendet ihn erneut (verifiziert).
* **Der Empfänger ist schreibgeschützt.** Er zeigt Sitzungen und ändert nichts. Seit 4.10.0 kann eine Person eine aktuelle Anmeldung
  aus dem Gerätefenster beenden (**Diese Netzwerkanmeldung beenden…**, Experimentell, nie gegen echte Geräte ausgeführt). Das ist eine
  Aktion des eigenen [RADIUS-CoA-Konnektors](nac/radius_coa.md#diese-netzwerkanmeldung-beenden-eine-aufgezeichnete-sitzung), mit seinen
  eigenen Einstellungen und beiden Laborschaltern, standardmäßig aus. Die hier empfangenen Datensätze entscheiden, ob die Sitzung genannt werden darf,
  und beweisen, dass sie endete.
* **Keine Sperre, keine VLAN-Änderung, keine Automatisierung.** Keine Regel und kein Autopilot nutzt Anmeldungen zum Handeln.
* **Nur die Hauptinstallation.** Gehostete Mandanten haben in 4.6.0 keinen Empfänger; ihre Konsole sagt das (verifiziert).
* **Kein Empfänger auf einem entfernten Agenten.** Die Geräte müssen den UDP-Port des Masters erreichen, über eine Route oder ein VPN
  (verifiziert).
* **Kein RadSec** (RADIUS über TLS) und kein RADIUS über TCP (verifiziert).
* **Er läuft auch unter `--passive-only`.** `--passive-only` hindert DENIS daran, Prüfpakete ins Netzwerk zu senden; der
  Empfänger sendet nichts von sich aus, er lauscht nur und beantwortet die ihm gesendeten Datensätze, sodass ein konfigurierter Empfänger
  weiterläuft (verifiziert, aus dem Code). Für eine Probe auf einer Kopie einer Datenbank schalten Sie den Empfänger zuerst in dieser
  Kopie aus oder starten ihn auf einer Loopback-Adresse, die die Geräte nicht erreichen.

## Zwei Wege, Datensätze an DENIS zu senden

| | Das Zugangsgerät sendet selbst an DENIS (Quellenart *Zugangsgerät*) | Der RADIUS-Server leitet weiter (Quellenart *RADIUS-Server*) |
|---|---|---|
| Wie | Jeder Switch oder Controller bekommt DENIS als einen weiteren Accounting-Server. | Ihr RADIUS-Server kopiert jeden Accounting-Datensatz an DENIS. |
| Was DENIS sieht | Die eigene Adresse des Zugangsgeräts, ein Geheimnis je Gerät. | Eine Adresse (der RADIUS-Server) und ein Geheimnis; das Zugangsgerät ist nur aus NAS-IP-Address oder NAS-Identifier im Datensatz bekannt. |
| Wenn DENIS ausgefallen ist | Das Gerät wiederholt einen Datensatz einige Male und gibt dann auf: Diese Datensätze gehen verloren, Sitzungen veralten und kommen mit dem nächsten Zwischendatensatz zurück (dokumentiert: Neuübertragung nach RFC 2866; wie oft ein Catalyst es wiederholt: beste Vermutung). | Nichts geht verloren, wenn der RADIUS-Server seine Kopien behält und erneut versucht (dokumentiert für FreeRADIUS `copy-acct-to-home-server`, v3.2.x). |
| Funktioniert mit | Jedem Gerät, das RFC-2866-Accounting sendet. | FreeRADIUS (dokumentiert); Microsoft NPS und Cisco ISE haben eine eigene Weiterleitung, nicht untersucht. |

Für einen RADIUS-Server, der weiterleitet, können Sie die Zugangsgeräte auflisten, für die er sprechen darf (*Zugangsgeräte, für die sie sprechen darf*); ein Datensatz, der ein anderes Zugangsgerät nennt, wird beantwortet, aber nicht gespeichert (verifiziert). Leer bedeutet jedes Zugangsgerät,
das der Server weiterleitet.

## Einrichtung in DENIS

*Netzwerk → Anmeldungen → Einrichtung* (ein Administrator der gesamten Installation; ein Standort-Administrator, ein
Bearbeiter, ein Betrachter und ein API-Token können sie nicht öffnen, verifiziert):

1. **Quellen.** Fügen Sie je sendender Adresse eine Quelle hinzu: einen Namen, die Art (*Zugangsgerät* oder *RADIUS-Server*), die eine IP-Adresse, von der sie sendet (kein Hostname, kein Präfix; IPv4 oder IPv6), den Standort, zu dem ihre Sitzungen gehören, den Zwischenabstand,
   auf den sie eingestellt ist (0, wenn sie keine sendet, sonst 60 bis 86.400 Sekunden; standardmäßig 900) und ihr **gemeinsames Geheimnis**. Höchstens 64
   Quellen; zwei Quellen mit derselben Adresse werden abgelehnt (verifiziert).
2. **Das gemeinsame Geheimnis, je Quelle.** Mindestens 16 Zeichen (dokumentiert: RFC 2865 Abschnitt 3 verlangt mindestens 16
   Oktette), höchstens 128. Es wird versiegelt gespeichert, nie wieder angezeigt, auch nicht Administratoren, nie in eine Protokollzeile oder einen Audit-Eintrag geschrieben und aus Backups ausgelassen: Geben Sie es nach einer Wiederherstellung erneut ein (verifiziert). Verwenden Sie einen langen zufälligen Wert
   und für jede Quelle einen anderen.
3. **Die Empfangsadresse.** Eine Adresse dieses Servers und ein Port, zum Beispiel `192.0.2.20:1813` (1813 ist der Accounting-Port, dokumentiert: RFC 2866 Abschnitt 3). Es gibt keinen Standard, der überall lauscht; `0.0.0.0` oder `::` wird
   nur akzeptiert, wenn Sie *Auf jeder Adresse dieses Servers empfangen* anhaken (verifiziert). Bevorzugen Sie die Adresse in Ihrem Verwaltungsnetzwerk. Ihre Firewall muss UDP von den aufgeführten Quellen dorthin durchlassen. Bei *jeder Adresse* wählt das Betriebssystem
   die Absenderadresse jeder Antwort nach seiner Route: Auf einem Server mit einer zweiten Adresse im selben Netzwerk oder
   bei asymmetrischem Routing kann eine Antwort von einer anderen Adresse ausgehen als der, an die das Gerät gesendet hat, und das
   Gerät ignoriert sie dann und sendet den Datensatz erneut (dokumentiert: Verhalten von Linux und BSD bei einem an
   jede Adresse gebundenen Socket; in keinem Test gesehen). Eine eigene Empfangsadresse vermeidet das.
   Der Port darf nicht der UDP-Port des Syslog-Empfangs (Experimentell, 4.8.0) sein, wenn dieser mit UDP auf derselben Adresse eingeschaltet ist (standardmäßig 5514); das Speichern wird mit `port_used_by_syslog_input` abgelehnt (durch einen Test verifiziert), und das Speichern des Syslog-Empfangs lehnt den RADIUS-Port ebenso ab.
4. **Wer Benutzernamen sehen darf** und **wie lange beendete Sitzungen aufbewahrt werden** (siehe *Datenschutz* und *Aufbewahrung* unten).
5. Haken Sie *RADIUS-Accounting empfangen* an und drücken Sie **Speichern**. Das Speichern verlangt erneut Ihr Passwort, ebenso jede Änderung an der
   Adresse, den Quellen, einem Geheimnis oder daran, wer Benutzernamen sehen darf; jede Änderung wird als `radius.accounting.updated`
   mit den Namen und Adressen der Quellen protokolliert, nie mit einem Geheimnis (verifiziert). Das Speichern weckt den Empfänger sofort: Der Port
   ist deutlich unter einer Sekunde nach dem Speichern offen (durch einen Test auf Loopback verifiziert; vor der Behebung in 4.6.0 dauerte es bis zu fünf
   Sekunden), und inzwischen sagt die Seite *Zustand* *startet*. Das Dienstprotokoll sagt dann
   `RADIUS accounting: receiving on udp <address> from <n> source(s)` (verifiziert). Ein Datensatz, der gesendet wird, bevor der Port offen ist,
   erreicht keinen Empfänger und wird nicht beantwortet; das Gerät sendet ihn nach seinem Timeout (5 Sekunden bei einem Catalyst) erneut,
   und diese Kopie wird gespeichert (dokumentiert: Neuübertragung nach RFC 2866). Richten Sie die Geräte ein, nachdem die Zeile erschienen ist. Ein
   Catalyst zählt einen solchen Datensatz in `show aaa servers` als Timeout und Neuübertragung; nichts geht verloren. Eine Änderung, die gespeichert wird, während Datensätze ankommen, startet den Empfänger neu: Schon empfangene Datensätze werden noch
   zuerst gespeichert und beantwortet (durch einen Test verifiziert, höchstens zwei Sekunden), während des Neustarts gesendete Datensätze sendet
   das Gerät erneut.

*Empfänger jetzt ausschalten* braucht kein Passwort; der Port wird sofort geschlossen, deutlich unter einer Sekunde (durch einen Test
auf Loopback verifiziert). Bereits aufgezeichnete Sitzungen bleiben, veralten und enden nach sieben Tagen Stille von selbst.

**Ausgeschaltet bedeutet keine Arbeit.** Solange der Empfänger aus ist und keine Quelle aufgeführt ist (eine Neuinstallation), läuft nichts davon:
kein Port, kein eigener Timer, kein geöffnetes Geheimnis, kein Datenbanklesen außer der Einstellungszeile alle zehn Minuten
als Sicherheitsnetz, und *Zustand* und `/metrics` zeigen nichts und lesen nichts (durch einen Test verifiziert, der jeden
Datenbankzugriff zählt). Solange er aus ist, aber noch Sitzungen offen sind, läuft der Sitzungszeit-Job einmal pro Minute, bis die
letzte beendet ist, und stoppt dann (durch einen Test verifiziert).

Der **Message-Authenticator** eines Datensatzes wird, sofern vorhanden, so geprüft, wie RFC 5176 Abschnitt 3.4 es für Disconnect-Pakete beschreibt (dokumentiert für Disconnect und CoA; beste Vermutung, dass Accounting-Sender ihn ebenso berechnen). Werden alle
Datensätze einer Quelle als *bad Message-Authenticator* verworfen, obwohl das Geheimnis stimmt, haken Sie nur für diese Quelle *Message-Authenticator dieser Quelle ignorieren*
an.

## Einrichtung auf einem Cisco-Switch (IOS 15.2, Catalyst 2960-X)

Geschrieben für einen Catalyst 2960-X mit IOS 15.2(7)E4 (den Labor-Switch des Eigentümers). Die Adressen sind Beispiele: der Switch
`192.0.2.5` (sein Verwaltungs-VLAN 10), Ihr RADIUS-Server `192.0.2.10`, DENIS `192.0.2.20`. Die Geheimnisse sind
Platzhalter: Wählen Sie eigene.

**Lesen Sie dies, bevor Sie etwas tippen.** Diese Zeilen ändern die AAA-Konfiguration des Switches, die entscheidet, wer sich
auf dem Switch selbst und an seinen Ports anmelden darf. Zwei Fehler sperren Menschen aus:

* Auf einem Switch ohne `aaa new-model` (Anmeldungen mit Line-Passwörtern) stellt `aaa new-model` die Fernanmeldung auf die AAA-Methoden um: Ohne einen lokalen Benutzer und zuvor `aaa authentication login default local` kann sich niemand mehr aus der Ferne
  anmelden (dokumentiert: Cisco-IOS-Konfigurationsleitfaden zu AAA; dass ein Switch ohne lokalen Benutzer dann vty-Anmeldungen ablehnt, ist eine
  beste Vermutung aus dem IOS-Verhalten).
* Auf einem Switch, der schon 802.1X macht, nennen seine `aaa ... default`-Zeilen bereits Ihre RADIUS-Gruppe (zum Beispiel
  `group ISE`). Die Accounting-Zeile unten **ersetzt** Ihre aktuelle Zeile `aaa accounting dot1x default`: Nennen Sie die
  Gruppe(n), die sie heute nennt, dann `G-DENIS`. Tippen Sie auf einem solchen Switch nicht die Zeilen `aaa authentication dot1x` oder `aaa authorization network`
  des Laborblocks ein: Sie würden Ihre Listen der Anmeldemethoden ersetzen.

Arbeiten Sie also in einem Sicherheitsnetz (`reload in 15`: Wird nicht abgebrochen, kehrt der Switch nach 15
Minuten zu seiner gespeicherten Konfiguration zurück), sorgen Sie zuerst dafür, dass Ihre eigene Anmeldung weiter funktioniert, und speichern Sie erst, wenn eine zweite Anmeldung klappt.

```
! --- 0. Look first; change nothing yet
show version
show running-config | include aaa|radius|dot1x|username|login
!     Note the group your "aaa accounting dot1x default" line names today (below: G-RADIUS).
!
! --- 1. Safety net: unless cancelled, the switch reloads its SAVED configuration in 15 minutes.
!     Answer "no" if it asks to save. Never "write memory" until step 5.
reload in 15
configure terminal
!
! --- 2. ONLY on a switch that does not have "aaa new-model" yet: keep your own login working first.
!     Skip the username line if a local administrator already exists.
username <local admin> privilege 15 secret <a password of your own>
aaa new-model
aaa authentication login default local
aaa authorization exec default local
!
! --- 3. DENIS as one more ACCOUNTING server. Nothing here changes who may sign in.
radius server DENIS
 address ipv4 192.0.2.20 auth-port 1812 acct-port 1813
 key <secret of the DENIS source, 16 characters or more>
 exit
ip radius source-interface Vlan10
aaa group server radius G-DENIS
 server name DENIS
 exit
!     This line REPLACES your current "aaa accounting dot1x default" line: name the group(s) it names today, then G-DENIS.
aaa accounting dot1x default start-stop broadcast group G-RADIUS group G-DENIS
aaa accounting update newinfo periodic 15
end
!
! --- 4. Check, from a SECOND session (a new SSH login) before closing this one:
!     you can still log in; "show aaa servers" lists DENIS; DENIS Health shows accepted records.
!
! --- 5. Only when all of step 4 is fine:
reload cancel
write memory
```

**Nur für einen Labor-Switch, der noch kein 802.1X macht** (das hat der Laborlauf des Eigentümers verwendet; nie auf einem Switch, an dessen
Ports sich schon Menschen anmelden): Fügen Sie im selben Fenster `reload in 15`, nach Schritt 2 und vor Schritt 3, Ihren RADIUS-Server hinzu und schalten Sie 802.1X ein, mit dem Testport im offenen Modus, damit der Datenverkehr fließt, auch wenn eine Anmeldung fehlschlägt:

```
radius server MY-RADIUS
 address ipv4 192.0.2.10 auth-port 1812 acct-port 1813
 key <secret of your RADIUS server>
 exit
aaa group server radius G-RADIUS
 server name MY-RADIUS
 exit
aaa authentication dot1x default group G-RADIUS
aaa authorization network default group G-RADIUS
radius-server vsa send accounting
dot1x system-auth-control
interface GigabitEthernet1/0/10
 authentication open
 authentication port-control auto
 mab
 exit
```

| Zeile | Was sie tut | Wie sicher |
|---|---|---|
| `reload in 15` / `reload cancel` | Das Sicherheitsnetz: Wird nicht abgebrochen, lädt der Switch nach 15 Minuten seine gespeicherte Konfiguration neu, was jede nicht gespeicherte Zeile rückgängig macht. | dokumentiert (Cisco-IOS-Befehlsreferenz); im Labor des Eigentümers am 2026-11-18 verwendet (verifiziert) |
| `aaa authentication login default local` (mit einem lokalen `username`) | Hält die Fernanmeldung mit einem lokalen Benutzer funktionsfähig, sobald `aaa new-model` an ist. | dokumentiert (Cisco-IOS-Konfigurationsleitfaden zu AAA); im Labor des Eigentümers am 2026-11-18 verwendet; dass der Switch die Fernanmeldung behielt, ist eine beste Vermutung (nicht festgehalten) |
| `aaa authorization exec default local` | Ein lokaler Benutzer mit Berechtigungsstufe 15 landet nach der Anmeldung im privilegierten Modus. | beste Vermutung (dokumentierter Befehl, im Laborlauf nicht verwendet) |
| `aaa accounting dot1x default start-stop broadcast group G-RADIUS group G-DENIS` | Sendet jedes Start, Interim und Stop an den ersten Server **jeder** Gruppe, sodass Ihr RADIUS-Server und DENIS es beide bekommen. | dokumentiert (Befehlsreferenz Catalyst 2960-X 15.2(2)E: `broadcast`); auf 15.2(7)E4 angenommen und behalten, und Start und Stop erreichten DENIS, 2026-11-18 (verifiziert); dass der RADIUS-Server sie in diesem Lauf auch bekam: beste Vermutung |
| DENIS nur in `G-DENIS`, nie in den Zeilen `aaa authentication` oder `aaa authorization` | DENIS wird nie zu einer Anmeldung befragt. | beste Vermutung, dass ein Switch bei ausgefallenem DENIS Clients wie zuvor anmeldet; Punkt für den Prüfstand |
| `aaa accounting update newinfo periodic 15` | Alle 15 Minuten ein Zwischendatensatz: Er sagt DENIS, dass eine Sitzung noch läuft. Stellen Sie den Zwischenabstand der Quelle in DENIS passend auf 900 Sekunden. | dokumentiert (IOS-Befehlsreferenz, Minuten, standardmäßig aus); verifiziert auf 2960-X, IOS 15.2(7)E4 (2026-11-18): mit 1 Minute erreichte etwa jede Minute ein Datensatz DENIS; dass ein neuer Abstand nur für eine nach der Änderung geöffnete Sitzung gilt: beste Vermutung aus diesem Lauf |
| `radius-server vsa send accounting` | Lässt den Switch Cisco-Attribute (die Audit-Session-ID) in Accounting-Datensätze schreiben. | dokumentiert (Cisco-802.1X-Bereitstellungsleitfaden); auf 2960-X, IOS 15.2(7)E4 nicht behalten (danach nicht in der laufenden Konfiguration; beste Vermutung: standardmäßig an) |
| `ip radius source-interface Vlan10` | Lässt den Switch von der Adresse dieser Schnittstelle senden. Es muss die Adresse sein, die Sie in DENIS als Quelle aufgeführt haben, sonst wird jeder Datensatz als *not listed* verworfen. Schreiben Sie sie **vor** die Blöcke `aaa group server radius` (oder verlassen Sie die Gruppe zuerst mit `exit`): Direkt nach den Zeilen einer Gruppe geschrieben, nimmt der Switch sie als Befehl dieser Gruppe. | verifiziert auf 2960-X, IOS 15.2(7)E4, 2026-11-18 (angenommen; die Reihenfolge zählt wie beschrieben) |
| `radius server …` / `address ipv4 … acct-port 1813` / `key`, `aaa group server radius`, `aaa new-model`, `dot1x system-auth-control` | Die übliche RADIUS- und 802.1X-Konfiguration. | verifiziert auf 2960-X, IOS 15.2(7)E4, 2026-11-18 (angenommen und in der laufenden Konfiguration behalten) |
| Die Port-Zeilen (`authentication port-control auto`, `dot1x pae authenticator`, `mab`) | 802.1X auf einem Port. Auf einem Switch, der 802.1X nutzt, schon vorhanden. | `authentication port-control auto` und `mab` (mit `authentication open`) verifiziert auf 2960-X, IOS 15.2(7)E4, 2026-11-18; `dot1x pae authenticator` beste Vermutung (in diesem Lauf nicht verwendet) |

Prüfen Sie zuerst mit `show version`, dass das Image LAN Base oder höher ist (802.1X ist nicht in LAN Lite: beste Vermutung). Der verifizierte
Switch ist ein WS-C2960X-48TS-L (dass das Suffix L LAN Base bedeutet, ist eine beste Vermutung).

## Laborergebnis 2026-11-18

Erster Lauf auf echten Geräten, im Labor des Eigentümers: Cisco Catalyst WS-C2960X-48TS-L, IOS 15.2(7)E4; FreeRADIUS 3.2.6
(Docker), das MAC Authentication Bypass vom Switch akzeptiert; DENIS 4.6.0 empfängt auf UDP 1813 von einer Quelle der Art
*Zugangsgerät*. Verifiziert: Der Switch sendete Accounting Start und Stop für eine MAB-Anmeldung (2 Starts, 1 Stop, nachdem das
Kabel neu eingesteckt wurde), und DENIS speicherte sie; *Netzwerk, Anmeldungen* zeigte die aktive MAB-Anmeldung mit genanntem
Zugangsgerät; *Zustand* zeigte 5 angenommen, 0 verworfen, 1 aktive und 1 beendete Sitzung; `show aaa servers` zeigte 4 erfolgreiche Accounting-Transaktionen, 0 fehlgeschlagene. Der Switch zählte einen Timeout und eine Neuübertragung zu DENIS (längste Antwort
etwa 6,2 Sekunden); kein Datensatz ging verloren. Die langsame erste Antwort war sehr wahrscheinlich ein Datensatz, der in der Lücke von bis zu fünf
Sekunden zwischen *Speichern* und offenem Port gesendet und aus seiner Neuübertragung beantwortet wurde (beste Vermutung; die Lücke selbst wurde auf
Loopback gemessen, 4,8 Sekunden); 4.6.0 öffnet den Port sofort nach dem Speichern.
Zwischendatensätze, am selben Tag verifiziert: Mit `aaa accounting update newinfo periodic 1` (eine Minute, für den Test gesetzt) und einer neuen
Sitzung (das Kabel neu eingesteckt) sendete der Switch etwa jede Minute einen Datensatz; *Zustand* zählte sie (8, dann 10 angenommen),
die Zahl der Sitzungen änderte sich nicht (1 aktiv, 2 beendet) und die Sitzung blieb aktiv. Ein geänderter Abstand gilt für eine
neue Sitzung, nicht für eine schon offene (beste Vermutung aus diesem Lauf: In den ersten Minuten nach der Änderung zeigte sich nichts).
Nicht erprobt: 802.1X mit einem Supplicant (EAP), die Topologie mit FreeRADIUS-Weiterleitung, das Binden einer
Sitzung an ein bekanntes Gerät (das Labor-DENIS hatte keine Geräte). Disconnect/CoA wurde nicht erprobt.

**Der Disconnect-Port wird für Accounting nicht gebraucht.** `aaa server radius dynamic-author` (UDP 1700 standardmäßig auf Cisco
IOS, 3799 auf den meisten anderen Geräten und in RFC 5176) ist das, was der eigene [RADIUS-CoA](nac/radius_coa.md)-Konnektor verwendet,
um eine Sitzung zu beenden. Accounting an DENIS braucht nur, dass der Switch UDP an die Empfangsadresse senden kann (dokumentiert für
die Ports: RFC 5176 Abschnitt 3, Cisco-IOS-XE-AAA-Leitfaden; beste Vermutung, dass der 2960-X denselben Standard verwendet).

## Einrichtung auf FreeRADIUS (Weiterleitung)

FreeRADIUS 3.2 kann Accounting mit seinem mitgelieferten virtuellen Server `copy-acct-to-home-server` an DENIS kopieren; er liest
die Datei `detail` und wiederholt einen Datensatz, bis er beantwortet ist (dokumentiert: `raddb/sites-available/copy-acct-to-home-server`,
v3.2.x). Die Konfiguration ist dieselbe wie für jeden anderen Home-Server: in `proxy.conf` ein Home-Server, der auf die Empfangsadresse von DENIS
zeigt, und der virtuelle Server `copy-acct-to-home-server` aktiviert. Fügen Sie in DENIS die Adresse des FreeRADIUS-Servers als Quelle der Art *RADIUS-Server* hinzu und führen Sie Ihre
Switches unter *Zugangsgeräte, für die sie sprechen darf* auf. Dass das Modul `detail` in genau die Datei schreiben muss, die der virtuelle
Server liest, ist eine beste Vermutung, in der Probe zu prüfen.

## Was Sie in der Konsole sehen

* **Netzwerk → Anmeldungen → Einrichtung**: der Schalter, die Empfangsadresse, die Quellen mit *Geheimnis gesetzt* oder
  *Noch kein Geheimnis gesetzt*, der Zustand des Empfängers (*hört auf … seit …*, *konnte nicht geöffnet werden …*) und wie viele Anmeldungen
  aufbewahrt werden (verifiziert).
* **Das Gerätefenster, Abschnitt Netzwerk, Block „Netzwerkanmeldungen“**: die aktuelle Anmeldung und die früheren: Benutzer- oder Zertifikatsname, wie
  das Zugangsgerät ihn gemeldet hat (oder *Verborgen*), wie die Anmeldung erfolgte (802.1X oder MAC Address Bypass, mit *abgeleitet*, wenn DENIS
  es aus dem Benutzernamen ermittelt hat), das Zugangsgerät, der Port oder das WLAN, das VLAN, falls gemeldet, seit wann,
  wann zuletzt gehört, warum sie endete und *Wie sicher* (*Sicher*, *Wahrscheinlich*, *Unklar* mit Begründung). Ein Wert, den der
  Datensatz nicht enthielt, heißt *Nicht gemeldet*, nie eine Vermutung (verifiziert). Der Block wird auf einer Installation nicht gezeigt, auf der
  der Empfänger nie eingerichtet wurde.
* **Der Warnungsdialog**: eine Zeile *Angemeldet zur Zeit der Warnung: …*, wenn eine Sitzung des Geräts der Warnung den
  Zeitpunkt der Warnung abdeckt; sie öffnet den Block des Geräts (verifiziert).
* **Netzwerk → Anmeldungen**: jede aufgezeichnete Anmeldung, zuletzt gehörte zuerst, mit Filtern nach Zustand, Standort, Quelle, Hardware-Adresse, Zugangsgerät und Text sowie *Nur die keinem Gerät zugeordneten* (verifiziert).
* **Zustand**, *Überwachung*, Zeile *Netzwerkanmeldungen* (`#health/sign-ins`): der Empfänger, jede Quelle, der zuletzt
  gehörte Datensatz und die Zahlen angenommener und verworfener Datensätze der letzten Stunde (verifiziert).

**Wie eine Sitzung einem Gerät zugeordnet wird**: nur durch die exakte Hardware-Adresse in Calling-Station-Id, gegen die
Geräte des eigenen Standorts der Quelle; nie nach Benutzername, Hostname oder IP-Adresse. Eine Adresse, die auf mehr
als ein Gerät aufgeteilt ist, wird als *Kann zu diesem Gerät gehören* angezeigt; ein Datensatz ohne Hardware-Adresse ist *nicht zugeordnet*.
Accounting legt nie ein Gerät an und schreibt nichts in das Inventar (verifiziert).

**Frisch oder veraltet.** Eine Sitzung ist *Aktiv*, solange Datensätze innerhalb des Doppelten ihres Zwischenabstands plus zwei
Minuten eintreffen (24 Stunden bei einer Quelle, die keine Zwischendatensätze sendet). Danach ist sie *Veraltet*, angezeigt als *zuletzt beobachtet
um …*, nie als bestätigt aktiv; eine veraltete Sitzung, von der sieben Tage nichts gehört wurde, wird als *7 Tage lang nichts gehört* beendet
(verifiziert). Ein Accounting-On eines Zugangsgeräts (es wurde neu gestartet) beendet die offenen Sitzungen dieses Geräts (verifiziert).

**Zwei Uhren (4.6.0).** „Eintreffen“ wird mit der Uhr dieses Servers gemessen: wann der neueste Datensatz ankam, nicht die
Zeit, die das Gerät hineingeschrieben hat. Die eigene Zeit des Geräts (Event-Timestamp) ordnet nur die Datensätze einer Sitzung
untereinander. Ein Datensatz, dessen Zeit mehr als 5 Minuten von der Uhr dieses Servers abweicht, ohne dass Acct-Delay-Time das erklärt
(ein Switch ohne NTP oder einer, der neu startete, bevor seine Uhr gestellt war), wird stattdessen mit der Ankunftszeit dieses Servers angewendet,
und die Sitzung sagt *Wahrscheinlich: die Zeiten stammen von der Uhr von DENIS, nicht vom Zugangsgerät*. Warum: Mit der Uhr des Geräts ließ ein Switch,
der zwei Stunden nachging, jede Sitzung veralten und beendete sie nach einer Woche, während sie noch in Gebrauch war, ein Switch, der ein Jahr vorging,
hielt Sitzungen ein Jahr lang *Aktiv*, und der Neustart-Datensatz eines Switches, dessen Uhr noch nicht gestellt war, beendete nichts. Mit
dieser Regel verwenden Neustart, Anfangs- und Endzeiten, *wer zur Zeit einer Warnung angemeldet war*, die Reihenfolge der Liste
und die Aufbewahrung alle eine Uhr (durch Tests verifiziert mit einer Uhr, die zwei Stunden nachgeht, ein Jahr vorgeht, und einer, die
mitten in einer Sitzung richtig gestellt wurde).

**Ein Zwischendatensatz von einem anderen Gerät (4.6.0).** Wenn für eine offene Sitzung ein Zwischendatensatz ankommt, der aber eine
andere Hardware-Adresse nennt als die Sitzung hat, behält die Sitzung Benutzer, Adresse und Port, wird als *Unklar:
Datensätze einer anderen Hardwareadresse kamen mit dieser Sitzungsnummer an* gezeigt, und der Datensatz wird gezählt
(`interim_mismatch`); es wird keine neue Sitzung angelegt. Warum: Ein Switch, der neu startet, nummeriert seine Sitzungen wieder ab 1; gingen sein
Neustart-Datensatz und der Start der neuen Sitzung verloren, tragen die Zwischendatensätze des nächsten Geräts die alte Nummer, und
ihren Benutzernamen zu übernehmen, würde die falsche Person als *Sicher* an einem Gerät zeigen. Dasselbe geschieht bei einem Ende-Datensatz, der
nicht passt (durch Tests verifiziert).

**Eine Sitzungsnummer, die dasselbe Gerät erneut verwendet.** Wurde ein Neustart nicht gemeldet und meldet sich
dasselbe Gerät mit demselben Benutzernamen unter seiner alten Nummer an, kann DENIS das nicht von einem wiederholten
Startdatensatz unterscheiden, solange die alte Sitzung *Aktiv* ist: Die Sitzung bleibt, wie sie ist, und ihr
Enddatensatz wird möglicherweise als einer gezeigt, der nicht passt. Ist die alte Sitzung *Veraltet*, öffnet ein
Startdatensatz mit einer neueren Zeit des Zugangsgeräts eine neue Sitzung (durch Tests verifiziert).

## Zustandswarnungen

Jede Warnung verlinkt auf die Einstellungsseite. Der Code ist der stabile Name in `GET /api/system` (verifiziert: `src/health.rs`).
Eine Quelle, die nur aufgeführt ist, während der Empfänger aus ist, bekommt eine Zeile und keine Warnung.

| Code | Wann |
|---|---|
| `radius_listen_failed` | Der Empfänger kann seine Adresse nicht öffnen (belegt, keine Adresse dieses Servers, `0.0.0.0` ohne Haken). Er versucht es alle paar Sekunden erneut. |
| `radius_bad_secret` | Eine Quelle sendete in der letzten Stunde 5 oder mehr Datensätze, die die Prüfung des gemeinsamen Geheimnisses nicht bestanden, und keinen, der sie bestand: Die Geheimnisse unterscheiden sich sehr wahrscheinlich. |
| `radius_bad_authenticator` | Wie oben, während andere Datensätze von derselben Adresse bestanden: ein zweites Gerät mit anderem Geheimnis oder gefälschte Datensätze. |
| `radius_queue_full` | In der letzten Stunde wurden Datensätze verworfen, weil die Warteschlange zur Datenbank voll war. |
| `radius_rate_limited` | In der letzten Stunde wurden Datensätze verworfen, weil eine Quelle mehr als 2.000 pro Sekunde sendete. |
| `radius_store_failing` | Datensätze der letzten 10 Minuten konnten nicht gespeichert werden und wurden deshalb nicht beantwortet. |
| `radius_no_secret` | Eine aufgeführte Quelle hat kein gespeichertes Geheimnis (zum Beispiel nach einer Wiederherstellung): Nichts, was sie sendet, wird gelesen. |
| `radius_unknown_source` | In der letzten Stunde kamen 3 oder mehr Pakete von nicht aufgeführten Adressen an (die Adressen werden angezeigt), Anmeldeanfragen von solchen Adressen eingeschlossen. |
| `radius_access_request` | In der letzten Stunde kamen 3 oder mehr Anmeldeanfragen von einer aufgeführten Quelle an: Entfernen Sie DENIS aus den Authentifizierungsservern dieses Geräts. |
| `radius_source_silent` | Eine Quelle mit offenen Sitzungen hat länger als ihr Fenster nichts gesendet: Ihre Sitzungen veralten. |
| `radius_clock` | 10 oder mehr Datensätze einer Quelle in der letzten Stunde trugen eine Zeit, die mehr als 5 Minuten von der Uhr dieses Servers abwich: Prüfen Sie NTP. Diese Datensätze werden mit der Uhr dieses Servers angewendet (siehe *Zwei Uhren*). |
| `radius_near_cap` | Die aufbewahrten Sitzungen erreichen 90 % der Grenze von 200.000. |
| `radius_open_limit` | Datensätze der letzten Stunde hätten eine Sitzung über der Grenze offener Sitzungen geöffnet (siehe *Aufbewahrung*): nicht gespeichert und nicht beantwortet. |
| `radius_disk_low` | Datensätze der letzten Stunde, die eine Sitzung hinzugefügt hätten, wurden nicht gespeichert und nicht beantwortet, weil der Datenträger mit der Datenbank fast voll ist. |
| `radius_tick_stalled` | Der Sitzungszeit-Job hat 5 Minuten lang keinen Durchlauf beendet, sodass Sitzungen nicht rechtzeitig als veraltet markiert oder beendet werden. |

`/metrics` fügt `denis_radius_listening`, `denis_radius_listen_failed`, `denis_radius_packets_total`,
`denis_radius_unlisted_packets_total`, `denis_radius_queue_depth`, `denis_radius_queue_high` und
`denis_radius_source_heard_age_seconds` hinzu (verifiziert: `src/web/system.rs`).

Warum `radius_source_silent` offene Sitzungen braucht (4.6.0): Eine Quelle, die nichts zu melden hat, sendet nichts (ein ruhiger
Switch nachts nach seinem letzten Ende-Datensatz). Das ist kein Fehler, und eine Warnung jede Nacht ab einer halben Stunde nach
der letzten Abmeldung würde den Menschen beibringen, sie zu ignorieren; die Zeile *Still* in der Tabelle zeigt es trotzdem. Eine Quelle mit offenen
Sitzungen, die verstummt, ist ein Fehler: Ihre Sitzungen veralten. Ein Paket, das jeder ohne Geheimnis senden kann, löst weder
`radius_unknown_source` noch `radius_access_request` aus; falsch eingerichtete Geräte versuchen es sofort erneut, sodass ein echter
Fehler innerhalb von Sekunden 3 erreicht (durch Tests verifiziert).

## Datenschutz

Die Datensätze nennen Personen (Benutzer- oder Zertifikatsnamen) und ihre Geräte: Das sind personenbezogene Daten.

* **Wer Benutzernamen sieht**: standardmäßig Bearbeiter und Administratoren. Ein Administrator kann *Nur Administratoren*
  oder *Alle, die sich anmelden können (auch Betrachter)* wählen. Alle anderen sehen *Verborgen*, und der Textfilter trifft keine Namen,
  die sie nicht sehen dürfen (verifiziert).
* **API-Tokens und ein MSP-Techniker sehen Benutzernamen nie**, egal was gewählt ist (verifiziert).
* **Wohin sie gehen**: Nur die Seiten und die API des RADIUS-Accounting lesen die Sitzungstabelle; Benachrichtigungen, Kanalnachrichten, Syslog- und SIEM-Exporte, Berichte und die Eingaben von Autopilot und KI tun es nicht (verifiziert durch eine Suche im Quellcode
  nach jedem Leser der Tabelle; kein automatischer Test hält es so).
* Die Sitzungen eines Geräts werden mit dem Gerät und mit seinem Standort gelöscht und mit dem Inventar entfernt (verifiziert). Sie
  sind wie der Rest der Datenbank in einem Datenbank-Backup (beste Vermutung).
* Informieren Sie Ihre Benutzer oder Ihren Datenschutzbeauftragten, bevor Sie es einschalten.

## Aufbewahrung

Beendete Sitzungen werden standardmäßig 30 Tage aufbewahrt (1 bis 365, unter *Beendete Anmeldungen so viele Tage
behalten*), und jenseits von 200.000 Zeilen gehen die ältesten beendeten zuerst, gleich wie alt sie sind. Offene
Sitzungen werden nie entfernt; sie enden von selbst nach sieben Tagen Stille. Ihre Zahl ist begrenzt (4.10.1):
höchstens 50.000 offene Sitzungen einer Quelle und 150.000 insgesamt, damit keine Quelle die Tabelle zulasten der
anderen füllen kann. Ein Datensatz, der eine weitere öffnen würde, wird nicht gespeichert und nicht beantwortet,
sodass das Gerät ihn erneut sendet; Datensätze zu Sitzungen, die DENIS schon kennt, kommen immer durch. Dasselbe gilt
für jeden Datensatz, der eine Sitzung hinzufügen würde, solange der Datenträger mit der Datenbank fast voll ist (durch
Tests verifiziert). Der stündliche Aufbewahrungsdurchlauf löscht höchstens 10.000 Zeilen nach Alter auf einmal; die
Zeilen über der Grenze von 200.000 haben ein eigenes Budget, sodass die Tabelle nach jedem Durchlauf wieder an ihrer
Grenze ist, wie viele Sitzungen auch in einer Stunde enden (4.6.0); eine Einstellungszeile, die nicht gelesen werden
kann, löscht in dieser Stunde nichts (verifiziert). Größe: etwa 90 MB an der Grenze (beste Vermutung: etwa 450 Bytes
je Zeile mit ihren Indizes).

## Grenzen

* **UDP und MD5.** RFC 2866 hat keinen Schutz dagegen, dass ein kopierter Datensatz erneut gesendet wird, und sein
  Authenticator ist ein MD5-Hash mit dem gemeinsamen Geheimnis (dokumentiert). DENIS merkt sich, solange das Programm
  läuft, die letzten 8.192 Datensätze jeder Quelle (4.10.1), sodass eine Kopie eines davon nichts ändert. Jemand auf
  dem Weg kann einen älteren Datensatz wiedereinspielen: Er kann eine beendete Sitzung offen aussehen lassen, bis sie
  veraltet, oder mit einer Kopie des Datensatzes, den ein Zugangsgerät beim Neustart sendet, dessen offene Sitzungen
  in der Liste bis zu ihrem nächsten Datensatz schließen; er kann DENIS nicht dazu bringen, etwas im Netzwerk zu
  ändern, und eine kopierte Anmeldung gilt nicht als Beweis, dass eine Anfrage zum Beenden einer Sitzung gewirkt hat,
  weil ihre eigene Zeit nicht verwendet wird. Ein Zugangsgerät ohne NTP liefert diesen Beweis daher auch nie. Jemand,
  der eine aufgeführte Adresse fälscht, kann das Budget dieser Quelle aufbrauchen, sodass echte Datensätze verworfen
  und erneut gesendet werden. Ein schwaches Geheimnis lässt sich offline aus einem mitgeschnittenen Datensatz erraten.
  Halten Sie Accounting im Verwaltungsnetzwerk und verwenden Sie ein langes zufälliges Geheimnis.
* **Schranken.** 2.000 Datensätze pro Sekunde je Quelle (Spitzen von 4.000), eine Warteschlange von 4.096 Datensätzen, Pakete von höchstens 4.096
  Bytes (dokumentiert: RFC 2865 Abschnitt 3). Darüber werden Datensätze verworfen und gezählt, und das Gerät sendet sie
  erneut (verifiziert).
* **Was ein echter Switch sendet, ist noch nicht bekannt.** Welche Attribute ein Catalyst in seine Start-, Interim- und Stop-Datensätze schreibt, wie er die Hardware-Adresse schreibt, ob er Event-Timestamp, Framed-IP-Address, das VLAN oder die
  Anmeldemethode sendet: alles beste Vermutung bis zum Prüfstand. Jedes Attribut ist in DENIS optional, und die Konsole sagt, was nicht
  gemeldet wurde.
* **Hochverfügbarkeit**: Nur der führende Knoten betreibt den Empfänger; die Geräte müssen an die Adresse senden, die dem
  Leader folgt (beste Vermutung, dass nichts weiter nötig ist; auf einem Paar nicht getestet).
* Unbekannte Attribute und Hersteller werden übersprungen und gezählt, nie abgelehnt (verifiziert).

Mehr zur Sicherheit des Empfängers unter [Sicherheit](security.md#der-radius-accounting-empfänger-460-experimentell) und zu seinem
Betrieb (Protokolle, Wiederherstellung, Aufbewahrung) unter [Betrieb](operations.md#der-radius-accounting-empfänger-460-experimentell).
Die Routen stehen in der [API-Referenz](api.md#radius-accounting).

<!-- source-sha256: ab246294e300c298237e1cdd94a9ea3690199ea8998b33259e31e7a0301bcdcd -->
