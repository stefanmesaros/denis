# Konfigurationsänderungen (wann sich die Konfiguration eines Switches geändert hat)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/config-changes.md).*

**Experimentell** (4.6.0, aus, bis Sie es für einen Switch einschalten). Bei einem Cisco-Switch, den DENIS bereits über SNMP liest,
und teilweise bei fünf Firewalls und Controllern (unten) kann DENIS Ihnen sagen, **dass** sich die Konfiguration geändert hat,
**wann** und bei einem Cisco-Switch, **ob die laufende Konfiguration gespeichert wurde**. Es sagt Ihnen **nicht**, was sich
geändert hat oder wer es geändert hat, und es speichert keine Konfiguration. Der Cisco-Teil wurde nur gegen einen Ersatz-Switch
auf 127.0.0.1 getestet: **Er wurde noch nicht gegen einen echten Switch ausgeführt.** Die Teile für Firewalls und Controller
beruhen auf Messungen im Labor des Eigentümers (in jedem Abschnitt genannt).

Wie sicher jede Aussage auf dieser Seite ist:

* **dokumentiert**: ein MIB-Text oder ein Herstellerdokument sagt es (genannt);
* **verifiziert**: im Quellcode von DENIS gelesen, durch die eigenen Tests von DENIS auf 127.0.0.1 geprüft oder an echten Geräten
  gesehen (dann werden Datum und Gerät genannt);
* **beste Vermutung**: keines von beidem; es muss noch an echten Geräten geprüft werden.

## Was es tut und was nicht

* **Stufe 1: dass sich etwas geändert hat, nicht was.** Die Konsole sagt in jeder Ansicht „DENIS kann sagen, wann sich die
  Konfiguration geändert hat, nicht was sich geändert hat.“ (verifiziert). Konfigurationen von einem Gerät abzuholen
  und den Unterschied zwischen zweien zu zeigen (Stufe 2) ist **nicht gebaut**. Ab 4.11.0 können Sie eine Datei
  speichern, die Sie selbst gesichert haben: [Konfigurationsdateien](config-files.md).
* **Kein Konfigurationstext, kein Befehl, kein Benutzername.** Nichts, was das Gerät über ein paar Zeitstempel hinaus sendet,
  wird gespeichert. Die Cisco-Verlaufstabelle, die auch den Benutzer einer Änderung nennt, wird nicht gelesen, weil ein
  Benutzername ein personenbezogenes Datum ist (verifiziert: Ein Ereignis enthält nur rohe Zeitstempelzahlen und ein Flag, das
  sagt, ob DENIS selbst in dieser Zeit einen Port dieses Switches geändert hat).
* **Nur lesen.** DENIS sendet `GET`-Anfragen mit den Lese-Zugangsdaten des Switches, wie beim Portzustand. In den Switch wird
  nichts geschrieben (verifiziert).
* **Von den Switches in 4.6.0 nur Cisco.** Die Zeitstempel werden nur von einem Switch erfragt, den DENIS als Cisco erkennt. Ein
  anderer Hersteller zeigt „nicht unterstützt“, und es wird nichts behauptet (verifiziert). Eine FortiGate wird **nur
  teilweise** überwacht, siehe [FortiGate: eine teilweise Überwachung](#fortigate-eine-teilweise-überwachung); eine
  Palo-Alto-Firewall anhand ihrer Commits, siehe
  [Palo Alto: Commits und Änderungen, die auf einen warten](#palo-alto-commits-und-änderungen-die-auf-einen-warten); ein
  MikroTik-Router anhand seines eigenen Verlaufs, siehe
  [MikroTik: der Änderungsverlauf des Routers](#mikrotik-der-änderungsverlauf-des-routers); ein UniFi-Controller **teilweise**
  anhand dessen, was er an seine Geräte überträgt, siehe
  [UniFi: die an ein Gerät übertragene Konfiguration](#unifi-die-an-ein-gerät-übertragene-konfiguration); ein Omada-Controller
  anhand seines Audit-Protokolls je Standort, siehe
  [Omada: das Audit-Protokoll des Standorts](#omada-das-audit-protokoll-des-standorts).
* **Keine Warnung, kein Vorfall, keine Aktion.** Eine Änderung ist eine Benachrichtigung (die Glocke und Ihre Kanäle), nie eine
  Sicherheitswarnung, und keine Regel, Reaktion oder Autopilot startet daraus (verifiziert). Ob eine Änderung berechtigt war, hat
  ein Mensch zu sagen.
* **Je Switch, standardmäßig aus.** Ein Switch, der vor der Aktualisierung da war, ist „nicht entschieden“ und wird nicht befragt,
  bis ein Administrator der gesamten Installation die Überwachung einschaltet (verifiziert).

## Wie es funktioniert

Jede Lesung eines Switches mit eingeschalteter Überwachung (der normale Zeitplan oder *Jetzt lesen*) fragt den Switch außerdem in
einer Anfrage nach vier Werten der CISCO-CONFIG-MAN-MIB und seiner eigenen Betriebszeit (dokumentiert: Die MIB nennt sie; dass ein
bestimmtes Catalyst-Modell sie beantwortet, ist beste Vermutung):

| Wert | Bedeutung (dokumentiert) |
|---|---|
| `ccmHistoryRunningLastChanged` (`1.3.6.1.4.1.9.9.43.1.1.1.0`) | die Betriebszeit des Switches, als sich seine laufende Konfiguration zuletzt geändert hat |
| `ccmHistoryRunningLastSaved` (`...43.1.1.2.0`) | wann die laufende Konfiguration zuletzt irgendwohin kopiert wurde (nicht nur in die Startkonfiguration) |
| `ccmHistoryStartupLastChanged` (`...43.1.1.3.0`) | wann sich die Startkonfiguration zuletzt geändert hat |
| `sysUpTime` | die Betriebszeit bei der Lesung, um diese in Zeitpunkte umzurechnen |

DENIS hält je Switch eine Zeile (die neueste Erfassung und die rohen Zahlen, gegen die verglichen wird) und je Ereignis eine Zeile.
Es vergleicht nur **rohe Zahlen eines Starts des Switches**, nie Uhrzeiten, sodass ein Sprung der Uhr des DENIS-Servers oder der
Kalenderuhr des Switches weder eine Änderung erfinden noch eine verbergen kann (in den Tests verifiziert).

Die Ereignisse:

| Ereignis | Bedeutet | Wie sicher die Zeit ist |
|---|---|---|
| `changed` | die laufende Konfiguration hat sich seit der vorigen Lesung geändert | der eigene Zeitstempel des Switches oder „Zwischen zwei Lesungen bemerkt“, wenn er keinen gab |
| `saved` | die Startkonfiguration wurde geschrieben | ebenso |
| `restart_unsaved` | der Switch wurde neu gestartet, während Änderungen nicht gespeichert waren | zwischen zwei Lesungen bemerkt |
| `log_reset` (4.10.1) | das Audit-Protokoll eines Omada-Standorts wurde geleert oder ging zurück, oder ein MikroTik-Router wurde neu gestartet: eine Änderung kurz davor ist nicht zu sehen | zwischen zwei Lesungen bemerkt |

**Gespeichert oder nicht.** DENIS sagt, die laufende Konfiguration ist *gespeichert*, wenn die Startkonfiguration zum Zeitpunkt der
letzten Änderung der laufenden oder danach geschrieben wurde. Es zählt sie auch als gespeichert, wenn sich die laufende
Konfiguration zuletzt innerhalb von fünf Minuten nach dem Start des Switches geändert hat (das ist das Laden der
Startkonfiguration beim Booten; beste Vermutung, eine Konstante im Programm). `ccmHistoryRunningLastSaved` wird dafür nicht
verwendet, weil es sich auch bewegt, wenn die Konfiguration auf einen Dateiserver kopiert wird (in der MIB dokumentiert). Wurde
ein dafür nötiger Wert nicht gelesen, ist die Antwort *nicht bekannt*, nie „nicht gespeichert“ (verifiziert).

### Was nie zu einer Änderung wird

* **Eine fehlgeschlagene Lesung.** Ein Switch, der nicht oder nur teilweise geantwortet hat, ergibt ein eigenes Resultat
  (`failed`, `partial`, `not_supported`, `ok`). Ein nicht gelesener Wert wird nie mit einem gelesenen verglichen, sodass eine
  fehlgeschlagene Lesung nie eine „Änderung“ erzeugen und nie die Baseline verbergen kann (verifiziert; ein Test je Regel).
* **Die erste Lesung**, nachdem Sie die Überwachung einschalten, erzeugt kein Ereignis: Es gibt nichts zu vergleichen
  (verifiziert).
* **Ein Neustart des Switches.** Die Betriebszeit geht zurück, die alten Zahlen bedeuten also nichts: DENIS beginnt eine neue
  Baseline und nennt es keine Änderung (verifiziert). Seit 4.6.1 zählt auch eine Betriebszeit, die kürzer ist als die Zeit seit
  der vorigen Lesung, als Neustart (der Switch wurde nach dieser Lesung gestartet, auch wenn er seither länger läuft als bei der
  Baseline; beste Vermutung aus dem Code, noch nicht an einem echten Switch gesehen). Dieselbe Prüfung wird bei den
  Portlesungen verwendet. Waren beim Neustart Änderungen nicht gespeichert, sagt das Ereignis `restart_unsaved` das, und eine
  offene Benachrichtigung „nicht gespeichert“ schließt ohne zweite Nachricht (sie sagt nie „jetzt gespeichert“: Die Änderungen
  sind verloren). Der Überlauf der Betriebszeit nach 497 Tagen ist kein Neustart: eine neue Baseline, kein `restart_unsaved`, und
  wartende Änderungen behalten ihre Zeit (in den Tests von DENIS verifiziert).
* **Eine Lesung ohne Betriebszeit.** Ohne sie lässt sich ein Neustart nicht ausschließen, also wird nichts verglichen, und
  „gespeichert“ ist in dieser Lesung „nicht bekannt“ (in den Tests von DENIS verifiziert).
* **Ein Gerät, das nicht gelesen werden kann**, zeigt nie „geändert“ oder „nicht gespeichert“ als gegenwärtige Tatsache. Es zeigt
  „jetzt nicht bekannt“ und das zuletzt Bekannte mit seiner Zeit (verifiziert).

DENIS kann nur sehen, dass sich **zwischen zwei Lesungen** etwas geändert hat, mehrere Änderungen zwischen zwei Lesungen sind also
ein Ereignis (beste Vermutung; verglichen wird der Zeitstempel des Switches, der sich bei jeder Änderung bewegen sollte).

## Einrichten

1. Stellen Sie sicher, dass der Switch in der Liste ist ([Switches](switches.md)) und dass DENIS ihn lesen kann (die
   Lese-Zugangsdaten genügen; Schreib-Zugangsdaten sind nicht nötig).
2. Unter *Netzwerk* gibt es in der Zeile des Switches in *Ausstattung* beim Switch eine Zeile „Konfiguration“ (wie in der
   Konsole); ein Administrator der gesamten Installation schaltet die Überwachung für einen oder mehrere Switches ein
   (`PUT /api/switches/config-watch`). Das Ausschalten behält den Verlauf und schließt eine offene Benachrichtigung „nicht
   gespeichert“ ohne Nachricht (nichts liest den Switch mehr, also würde nichts sie schließen); ebenso, wenn ein Switch entfernt
   oder pausiert oder die Überwachung eines Connectors ausgeschaltet wird.
3. *Netzwerk → Konfigurationsänderungen* (wie in der Konsole) öffnet mit einer Statuszeile („2 von 3 Switches überwacht, dazu
   1 FortiGate (teilweise)“, was nicht gelesen werden konnte, was nicht gespeichert ist) und ihrem Reiter **Änderungen**: die
   Geräte, deren Änderungen nicht gespeichert sind, dann die neuesten Änderungen, die neuesten zuerst, aller überwachten Geräte
   oder eines, das Sie wählen. Der Reiter **Einrichtung** (`#network/config-changes/setup`) listet jedes Gerät in drei Spalten:
   das Gerät und was DENIS davon liest, die Überwachung (das Häkchen eines Switches; eine Firewall, ein Router oder ein Controller
   wird in seinem eigenen Formular geschaltet; ein Hersteller, der es nicht anbietet, sagt „Für diesen Hersteller nicht
   unterstützt“) und den Zustand mit der letzten Lesung und der Zeile zum Speichern.
4. Wählen Sie auf dem Reiter Einrichtung, nach wie vielen Stunden nicht gespeicherter Änderungen die Benachrichtigung „nicht
   gespeichert“ öffnet: 1 bis 168, standardmäßig 1 (`unsaved_after_hours`, `PUT /api/config-watch/settings`).

Wer was darf: Jede angemeldete Person, die den Standort eines Switches lesen darf, liest die Liste und die Ereignisse, ebenso ein
API-Token des Bereichs Netzwerk. Nur ein Administrator der gesamten Installation schaltet die Überwachung ein oder aus oder ändert
die Einstellung (kein Token, kein Standortadministrator); beides wird auditiert (`switches.config_watch`,
`config_watch.settings`).

## Benachrichtigungen

Alle in der Kategorie *Infrastruktur*, für Bearbeiter und Administratoren (verifiziert):

| Benachrichtigung | Wann | Kanäle |
|---|---|---|
| `config_changed` | die Konfiguration hat sich geändert | Glocke und Kanäle, zusammengefasst (siehe unten) |
| `config_saved` | die Startkonfiguration wurde geschrieben | nur Glocke |
| `config_unsaved` / `config_unsaved_cleared` | Änderungen sind seit den gewählten Stunden nicht gespeichert / wurden gespeichert | Glocke und Kanäle |
| `config_restart_unsaved` | der Switch wurde mit nicht gespeicherten Änderungen neu gestartet | Glocke und Kanäle, hoher Schweregrad |
| `config_log_reset` (4.10.1) | dasselbe für ein Omada-Audit-Protokoll oder einen MikroTik-Router; Wiederholungen innerhalb einer Stunde sind eine Zeile | Glocke und Kanäle, Warnung |

Eine Benachrichtigung sagt, wann, und wie sicher die Zeit ist („Der eigene Zeitstempel des Switches“ oder „Zwischen zwei Lesungen
bemerkt“). Wenn DENIS selbst in dieser Zeit (aus seinem eigenen Aktionsprotokoll) einen Port dieses Switches geändert hat, sagt die
Benachrichtigung das, sodass Sie Ihre eigene Aktion von der eines anderen unterscheiden können. Eine Aktion, die DENIS als
fehlgeschlagen ohne Wirkung am Gerät festgehalten hat, zählt nicht, und die betrachtete Zeit ist nie länger als die letzten 24
Stunden (in den Tests von DENIS verifiziert). Eine Benachrichtigung wird mindestens einmal ausgelöst, auch wenn DENIS zwischen dem
Schreiben und der Benachrichtigung stoppt, und eine Wiederholung wird in dieselbe Zeile gefaltet (verifiziert). Nur der aktive
Knoten eines Hochverfügbarkeitspaars kündigt an.

**Zusammenfassen** (in den Tests von DENIS verifiziert). Eine Änderung wird in die Benachrichtigung der vorhergehenden Änderung
gefaltet, solange sie weniger als eine Stunde auseinander liegen, sodass eine Arbeitssitzung eine Benachrichtigung ist, die
hochzählt: Jede Änderung schiebt die Stunde weiter. Eine Benachrichtigung deckt nie mehr als einen Tag ab: Eine neue beginnt
spätestens um Mitternacht UTC. Der Grund ist, dass eine zusammengefasste Änderung nicht erneut an die Kanäle gesendet wird: Ohne
diese Grenze bliebe ein Gerät, das sich in den meisten Lesungen ändert, tagelang eine Benachrichtigung, und nur seine erste
Änderung würde je gesendet. Eine Änderung, während DENIS selbst gehandelt hat, ist eine eigene Benachrichtigung, sodass die
Änderung einer Person nach einer von DENIS nie ungesehen hineingefaltet wird. Speicherungen (`config_saved`) werden ebenso
gefaltet.

## Zustandswarnungen und Zustände

Ein überwachter Switch hat einen der vier Zustände
([Was die vier Zustände bedeuten](operations.md#was-die-vier-zustände-bedeuten)): *Beeinträchtigt* (Grund `config_unsaved`),
solange „nicht gespeichert“ gilt; *Nicht bekannt* (Grund `config_not_read`), wenn die Lesung fehlgeschlagen ist und die letzte
beantwortete Lesung (ganz oder teilweise) älter als drei Intervalle ist; *Nicht bekannt* als „Nicht überwacht“, wenn die
Überwachung aus ist. Der Zustand zeigt diese Warnungen, jede mit einem stabilen Code:

| Code | Sagt |
|---|---|
| `config_not_supported` (Hinweis) | Die Konfigurationsüberwachung ist an, aber dieser Switch bietet keine Zeitstempel der Konfiguration. |
| `config_partial` | Nur ein Teil der Zeitstempel konnte gelesen werden; ein nicht gelesener Wert wird nie verglichen. |
| `config_read_failing` | Die Zeitstempel konnten über mehr als 3 Lesungen nicht gelesen werden; inzwischen vorgenommene Änderungen werden bei der nächsten Lesung gefunden. |

`/metrics` führt `denis_config_events_total{kind}` und `denis_config_unsaved` (die Zahl der überwachten Geräte, deren „nicht
gespeichert“ gilt; ein entferntes oder nicht mehr überwachtes Gerät wird nicht gezählt) (im Code verifiziert).

## Aufbewahrung

Ereignisse werden `config_history_days` lang behalten (30 bis 1.825, standardmäßig 400; einzustellen unter *Datenaufbewahrung* in
der Konsole oder über `PUT /api/retention`, siehe [Betrieb](operations.md#aufbewahrung)) und höchstens 100.000 Zeilen, die
ältesten gehen zuerst. Das Entfernen eines Switches aus der Liste oder eines Connectors oder *Alle Daten löschen* löscht seine
Zeilen. Der Datensatz enthält kein Geheimnis und keine Konfiguration.

## FortiGate: eine teilweise Überwachung

**Experimentell**, aus, bis Sie *Melden, wenn sich überwachte Teile der Konfiguration ändern (Experimentell)* im eigenen Formular
des FortiGate-Connectors anhaken (Netzwerk → Ausstattung, die FortiGate, dann Bearbeiten). DENIS sagt dann „Eine Änderung in einem
der überwachten Teile der Konfiguration“, **nie** „die Konfiguration hat sich geändert“: Es liest eine feste Liste von Teilen, und
eine Änderung anderswo wird nicht gesehen.

**Was gemessen wurde** (verifiziert an echten Geräten: die FortiGate 40F des Eigentümers, 2026-11-18, mit einer nur lesenden
Sonde, die der Eigentümer im Labor ausgeführt hat; die FortiOS-Version wurde bei der Messung nicht festgehalten, dasselbe Gerät
lief in früheren Tests mit 7.2.3, beste Vermutung, dass es das noch tut):

* Jede `cmdb`-Tabellenantwort der REST-API trägt ein eigenes `revision`-Token (32 Hex-Zeichen), und das Token bewegt sich genau
  mit einer Änderung dieser Tabelle: Ein Richtlinienkommentar änderte das Token von `firewall/policy` und nicht das von
  `system/global`; ein Hostname änderte `system/global` und nicht `firewall/policy`. Zwei Lesungen ohne Änderung gaben dieselben
  Token.
* Eine Lesung mit einem `format=`-Filter (`?format=policyid|name`) trägt das Token weiterhin, deshalb fragt DENIS nur die
  Schlüsselfelder ab.
* Keine einzelne Lesung deckt die ganze Konfiguration ab: `monitor/system/ha-checksums` antwortet auf einem eigenständigen Gerät
  nichts, und `monitor/system/config-revision` listet gespeicherte Revisionen und bewegte sich nach einer Richtlinien- oder
  Hostnamensänderung nicht.
* Nach wiederholt abgelehnten Aufrufen (HTTP 403, die Quelladresse war kein Trusted Host) antwortet die FortiGate mit HTTP 429.

**Wie DENIS sie liest.** Alle 15 Minuten, nur auf dem Knoten, der handeln darf, sendet DENIS je überwachte Tabelle ein `GET` mit
der eigenen Adresse, dem API-Token und der TLS-Einstellung des Connectors, mit 2 Sekunden zwischen zwei Lesungen (in den Tests von
DENIS gegen eine Ersatz-FortiGate auf 127.0.0.1 verifiziert). Auf die FortiGate wird nichts geschrieben. Es vergleicht jedes Token
mit dem der letzten Lesung und speichert nur die Tabellennamen und einen kurzen Hash jedes Tokens, nie ein Token, einen
Objektnamen oder eine Konfiguration (in denselben Tests verifiziert).

Die überwachten Teile (16 Tabellen; die ersten beiden verifiziert, die anderen beste Vermutung, dass sie sich gleich verhalten):

| Teil | Tabellen |
|---|---|
| Firewall-Richtlinien | `firewall/policy` (verifiziert) |
| Systemeinstellungen | `system/global` (verifiziert) |
| Adressen, Adressgruppen und virtuelle IPs | `firewall/address`, `firewall/addrgrp`, `firewall/vip` |
| Dienste und Dienstgruppen | `firewall.service/custom`, `firewall.service/group` |
| Schnittstellen und Zonen | `system/interface`, `system/zone` |
| statische Routen | `router/static` |
| IPsec-VPN-Tunnel | `vpn.ipsec/phase1-interface`, `vpn.ipsec/phase2-interface` |
| DHCP-Server | `system.dhcp/server` |
| lokale Benutzer und Benutzergruppen | `user/local`, `user/group` |
| Administratoren | `system/admin` |

**Was das bedeutet, und seine Grenzen:**

* **„Nicht gespeichert“ trifft nicht zu.** FortiOS speichert eine Änderung in seinem Standardmodus beim Vornehmen
  (`cfg-save automatic`: dokumentiert), die Konsole zeigt also „Gespeichert, sobald geändert“, und es gibt keine Benachrichtigung
  „nicht gespeichert“.
* **Wann:** „zwischen“ zwei Lesungen (von DENIS gesehen), nie eine Zeit von der FortiGate.
* **Nicht abgedeckt:** alles außerhalb der 16 Tabellen (zum Beispiel Sicherheitsprofile, SD-WAN, Protokollierung, Zertifikate,
  andere VDOMs). Eine Änderung dort wird nicht gesehen.
* **VDOM:** die VDOM, die der Connector nennt, sonst die Standard-VDOM der FortiGate (root). Andere VDOMs werden nicht gelesen
  (beste Vermutung, dass die globalen Tabellen in jeder VDOM gleich antworten).
* **Eine Tabelle, die dieses Modell nicht hat** (HTTP 404 oder 424), ist „nicht angeboten“ und nie eine Änderung.
* **Eine abgelehnte oder fehlgeschlagene Lesung wird nie zu einer Änderung.** HTTP 401 oder 403 stoppt die Lesung sofort, ohne
  Wiederholung. HTTP 429 wird einmal nach 2 Sekunden wiederholt, dann wartet die Lesung auf den nächsten Zyklus. Was nicht gelesen
  wurde, behält seinen letzten Wert und wird beim nächsten Lesen verglichen, eine inzwischen vorgenommene Änderung wird also dann
  gefunden. Eine Lesung, die nichts gelesen hat, ist „konnte nicht gelesen werden“; eine, die nur einige Teile gelesen hat, ist
  „teilweise gelesen“ (in den Tests von DENIS verifiziert).
* **Das API-Token** braucht Lesezugriff auf jede aufgeführte Tabelle; eine Tabelle, die es nicht lesen darf, stoppt diese Lesung
  (HTTP 403), sodass die Teile danach nur teilweise gelesen werden. Aus diesem Grund wird die Administratorentabelle zuletzt
  gelesen.
* **Die erste Lesung** vermerkt nur die Token; eine Änderung wird ab der zweiten Lesung gefunden.
* **Die eigenen Änderungen von DENIS.** Jede Sperre und Aufhebung, die DENIS über diese FortiGate vornimmt, schreibt in überwachte
  Tabellen (Adressen, Adressgruppen, Richtlinien, Dienste). Wenn DENIS zwischen den beiden Lesungen über diesen Connector eine
  Aktion angewendet oder aufgehoben hat, sagen das Ereignis und die Benachrichtigung „DENIS selbst hat in dieser Zeit über diesen
  Connector etwas geändert.“; das Ereignis wird trotzdem angezeigt, weil eine Person in denselben Minuten etwas geändert haben
  kann (in den Tests von DENIS verifiziert). Eine nur teilweise gelesene Lesung behält die Zeit der letzten vollständigen als
  Beginn von „zwischen“, dieser Beginn kann also weit zurückliegen; ob DENIS gehandelt hat, wird weiterhin nur in den letzten 24
  Stunden nachgeschlagen.
* **Die Zeit jeder Lesung** ist die Zeit, zu der sie begann (eine Lesung von 16 Tabellen dauert etwa eine Minute), eine während
  ihres Laufs vorgenommene Änderung wird also von der nächsten mit dem richtigen „zwischen“ gefunden (in den Tests von DENIS
  verifiziert). Dasselbe gilt für jeden Connector unten.

## Palo Alto: Commits und Änderungen, die auf einen warten

**Experimentell**, aus, bis Sie *Melden, wenn ein Commit stattfindet oder Änderungen auf einen warten (Experimentell)* im eigenen
Formular des Palo-Alto-Connectors anhaken (Netzwerk → Ausstattung, die Firewall, dann Bearbeiten). DENIS sagt dann, **dass ein
Commit stattgefunden hat** und **ob Änderungen auf einen Commit warten**. Es sagt nicht, was sich geändert hat oder wer den Commit
ausgeführt hat.

**Was gemessen wurde** (verifiziert an echten Geräten: die PA-220 des Eigentümers mit PAN-OS 10.1.14-h9, ein einzelnes vsys,
eigenständig, 2026-11-18, mit einer nur lesenden Sonde und einem API-Schlüssel einer Rolle mit XML-API-Zugriff auf operative
Anfragen und Konfigurationslesungen):

* Die Antwort von `show system last-commit-info` (`type=op`, etwa 6 kB) war in jeder Lesung ohne Commit gleich, änderte sich nach
  einem Commit und änderte sich **nicht** bei einer nicht committeten Änderung.
* Die Antwort von `show config list change-summary` war kurz und fest (55 Bytes), solange keine Änderung wartete, anders (95
  Bytes), während eine nicht committete Änderung bestand, und nach dem Commit wieder wie zuerst.
* `show system info` ändert sich bei jeder Lesung (es enthält die Betriebszeit): Es wird nicht verwendet.

**Wie DENIS sie liest.** Alle 15 Minuten, nur auf dem Knoten, der handeln darf, sendet DENIS die zwei Befehle als
`GET /api/?type=op&cmd=…` mit Adresse, API-Schlüssel (im Header `X-PAN-KEY`, nie in der Adresse) und TLS-Einstellung des
Connectors, mit 2 Sekunden Abstand (in den Tests von DENIS gegen eine Ersatz-Firewall auf 127.0.0.1 verifiziert). Auf die Firewall
wird nichts geschrieben, und es wird kein Commit ausgeführt.

* **Ein Commit** ist eine Änderung der ersten Antwort seit der letzten Lesung: Ereignis `changed`, „Zwischen zwei Lesungen
  bemerkt“. DENIS behält nur einen kurzen Fingerabdruck (16 Hex-Zeichen eines SHA-256) dieser Antwort, nie ihren Text. Die Antwort
  nennt den Administrator, der den Commit ausgeführt hat, und die Zeit (beste Vermutung: Ihre Felder wurden nicht gelesen), DENIS
  erfährt also nur „zwischen diesen zwei Lesungen hat ein Commit stattgefunden“.
* **Nicht committet** („gespeichert“ in den Worten des Switches): Änderungen warten, wenn das `<result>` der zweiten Antwort nicht
  leer ist. Dass die leere Antwort ein leeres `<result>`-Element ist, ist eine beste Vermutung aus ihrer gemessenen Größe; die
  Prüfung ignoriert Leerraum, Attributreihenfolge und `<result/>`. Eine nicht lesbare Antwort ist „Nicht bekannt, ob Änderungen auf
  einen Commit warten“, nie „committet“ und nie „nicht committet“ (in den Tests von DENIS verifiziert). Haben Änderungen die von
  Ihnen gewählten Stunden gewartet (`unsaved_after_hours`, standardmäßig 1), öffnet die Benachrichtigung „hat Änderungen, die nicht
  committet sind“; sie schließt, wenn nichts mehr wartet (ein Commit, oder die Änderungen wurden zurückgenommen).
* **Die eigenen Commits von DENIS.** Eine Sperre über die statische Adressgruppe führt einen Commit aus. Wenn DENIS zwischen den
  beiden Lesungen über diesen Connector eine Aktion angewendet oder aufgehoben hat (sein eigenes Aktionsprotokoll), sagen das
  Ereignis und die Benachrichtigung „DENIS selbst hat in dieser Zeit über diesen Connector etwas geändert.“ Das Ereignis wird
  trotzdem angezeigt: Eine Person kann in denselben Minuten einen Commit ausgeführt haben (in den Tests von DENIS verifiziert).
  Eine Sperre über die dynamische Gruppe führt keinen Commit aus.
* **Mehrere Commits zwischen zwei Lesungen** sind ein Ereignis.
* **Eine abgelehnte oder fehlgeschlagene Lesung wird nie zu einer Änderung.** HTTP 401 oder 403 oder die eigene Antwort „Invalid
  Credential“ von PAN-OS stoppt die Lesung sofort, ohne Wiederholung; HTTP 429 wird einmal nach 2 Sekunden wiederholt, dann wartet
  die Lesung auf den nächsten Zyklus. Was nicht gelesen wurde, behält seinen letzten Wert (in den Tests von DENIS verifiziert).
* **Die erste Lesung** vermerkt nur den Fingerabdruck; ein Commit wird ab der zweiten Lesung gefunden.

**Offen (beste Vermutung, nicht gemessen):** ob die Antwort den Administrator nennt (bewusst nicht angesehen); ob der Commit, den
PAN-OS nach einem Neustart selbst ausführt, die erste Antwort bewegt (wenn ja, zeigt sich ein Neustart als ein `changed`); ob ein
teilweiser Commit oder ein von Panorama ausgeführter Commit gleich aussieht (beste Vermutung: ja); ein Hochverfügbarkeitspaar (jede
Firewall ist ein eigener Connector und meldet ihre eigenen Commits); Multi-vsys (die Befehle gelten geräteweit, beste Vermutung);
andere PAN-OS-Versionen und -Modelle.

## MikroTik: der Änderungsverlauf des Routers

**Experimentell**, aus, bis Sie *Melden, wenn sich seine Konfiguration ändert (Experimentell)* im eigenen Formular des
MikroTik-Connectors anhaken (Netzwerk → Ausstattung, der Router, dann Bearbeiten). DENIS sagt dann, **dass sich die Konfiguration
mindestens einmal zwischen zwei Lesungen geändert hat**. Es sagt nicht, was sich geändert hat oder wer es geändert hat. **Nur
RouterOS 7**: RouterOS 6 hat keine REST-API (nur die binäre API) und wird nicht unterstützt.

**Was gemessen wurde** (verifiziert an echten Geräten: der hEX E50UG des Eigentümers mit RouterOS 7.21.4, 2026-11-18, mit einer
nur lesenden Sonde):

* `GET /rest/system/history` (auch mit `?.proplist=time`) antwortete in jeder Lesung ohne Änderung gleich; jede im Terminal
  vorgenommene Konfigurationsänderung (Hinzufügen eines Eintrags einer Adressliste, sein Entfernen) fügte einen Eintrag hinzu (IDs
  `*6`, `*7`, die neuesten zuerst) und änderte die Antwort.
* `GET /rest/system/resource?.proplist=uptime` ändert sich mit der Zeit (es wird nur für die Laufzeit gelesen).
* Auch das Protokoll des Routers wuchs mit jeder Änderung, ist aber verrauscht und wird im Speicher gehalten: nicht verwendet.

**Wie DENIS ihn liest.** Alle 15 Minuten, nur auf dem Knoten, der handeln darf, sendet DENIS
`GET /rest/system/history?.proplist=.id,time` und 2 Sekunden später `GET /rest/system/resource?.proplist=uptime` mit Adresse,
Benutzer, Passwort, gepinntem Zertifikat und TLS-Einstellung des Connectors (in den Tests von DENIS gegen einen Ersatzrouter auf
127.0.0.1 verifiziert). Nur `.id` und `time` zu verlangen bedeutet, dass die Befehle und Benutzernamen des Verlaufs nie an DENIS
gesendet werden (`.proplist` ist dokumentierte REST-Syntax; dass diese Version `.id,time` so wie `time` allein beantwortet, ist
beste Vermutung). Auf den Router wird nichts geschrieben.

* **Eine Änderung** ist ein neuer neuester Eintrag oder ein anderer Fingerabdruck aller Eintrags-IDs: Ereignis `changed`,
  „Zwischen zwei Lesungen bemerkt“. DENIS behält die neueste ID und einen 16 Zeichen langen Fingerabdruck, nie den Text eines
  Eintrags. Die Zeiten der Einträge sind nicht im Fingerabdruck: Ob RouterOS die Zeit eines älteren Eintrags relativ zu heute
  schreibt (sodass sich ihr Text um Mitternacht ändert), ist nicht gemessen, und die IDs allein bewegen sich mit jedem neuen
  Eintrag. Ein von einem früheren Test-Build geschriebener Fingerabdruck wird durch die erste Lesung ohne Ereignis ersetzt (in den
  Tests von DENIS verifiziert).
* **Der Verlauf behält höchstens 100 Einträge** (dokumentiert, MikroTik „Configuration Management“). Ist er voll, verdrängt ein
  neuer Eintrag den ältesten, und die Zahl der Einträge bleibt 100. DENIS **vergleicht daher nie die Zahl der Einträge**; es
  vergleicht die neueste ID und den Fingerabdruck, die sich beide bewegen (in den Tests von DENIS verifiziert). Mehrere Änderungen
  zwischen zwei Lesungen sind ein Ereignis („mindestens einmal“).
* **„Nicht gespeichert“ trifft nicht zu.** RouterOS wendet eine Änderung sofort an und behält sie (dokumentiert), die Konsole zeigt
  also „Gespeichert, sobald geändert“, und es gibt keine Benachrichtigung „nicht gespeichert“.
* **Ein Neustart.** Ging die Laufzeit zurück oder liegt der daraus folgende Start mehr als 2 Minuten nach dem bekannten, nimmt
  DENIS eine neue Baseline und nennt es keine Änderung, was auch immer der Verlauf sagt (in den Tests von DENIS verifiziert). Die
  zweite Prüfung verwendet die Uhr des DENIS-Servers: Ein Sprung dieser Uhr nach vorn kann wie ein Neustart aussehen, was nur eine
  neue Baseline erzeugt (eine Änderung kann übersehen, keine erfunden werden). Der Verlauf wird nur in einer Lesung verglichen,
  die auch die Laufzeit gelesen hat.
  Seit 4.10.1 ist es das Ereignis `log_reset` mit eigener Benachrichtigung: Eine Änderung zwischen der letzten
  Lesung und dem Neustart ist nicht zu sehen.
* **Die eigenen Änderungen von DENIS.** Wenn DENIS zwischen den beiden Lesungen über diesen Connector eine Aktion angewendet oder
  aufgehoben hat, sagen das Ereignis und die Benachrichtigung das; das Ereignis wird trotzdem angezeigt.
* **Eine abgelehnte oder fehlgeschlagene Lesung wird nie zu einer Änderung.** HTTP 401 oder 403 stoppt die Lesung sofort, ohne
  Wiederholung; HTTP 429 wird einmal nach 2 Sekunden wiederholt, dann wartet die Lesung auf den nächsten Zyklus. Was nicht gelesen
  wurde, behält seinen letzten Wert (in den Tests von DENIS verifiziert).
* **Die erste Lesung** vermerkt nur den Verlauf; eine Änderung wird ab der zweiten Lesung gefunden.

**Offen (beste Vermutung, nicht gemessen):** ob eine über die REST-API vorgenommene Änderung (wie die eigenen Sperren von DENIS)
im Verlauf erscheint; ob ein Neustart den Verlauf leert (so oder so behandelt: Ein Neustart ist eine neue Baseline); ob im Safe
Mode zurückgerollte Änderungen einen Eintrag hinterlassen; andere RouterOS-7-Versionen und -Modelle; ob die Gruppe des Benutzers
mehr als die Richtlinien `read`, `api` und `rest-api` braucht, um den Verlauf zu lesen (der Benutzer des Connectors hat mehr, er
kann es also).

## UniFi: die an ein Gerät übertragene Konfiguration

**Experimentell**, aus, bis Sie *Melden, wenn sich die an ein Gerät übertragene Konfiguration ändert (Experimentell)* im Formular
des UniFi-Connectors anhaken (Netzwerk → Ausstattung, der UniFi-Connector, dann Bearbeiten). DENIS sagt dann, **dass sich die
Konfiguration geändert hat, die der Controller an ein Gerät des Standorts übertragen hat**, und bei wie vielen Geräten. Es sagt
nicht, bei welchem Gerät, was sich geändert hat oder wer es geändert hat. Dies ist eine **teilweise** Überwachung: Sie sieht, was
der Controller an seine Geräte überträgt, nicht jede Einstellung des Controllers.

**Was gemessen wurde** (verifiziert an echten Geräten: das UniFi Cloud Gateway Ultra des Eigentümers mit einem Access Point
nanoHD, 2026-11-18, mit einer nur lesenden Sonde und einem lokalen Nur-Lese-Konto (Network: View Only); die Version der
Network-Anwendung wurde nicht festgehalten):

* Jede Zeile von `GET /proxy/network/api/s/default/stat/device` trägt `cfgversion` (16 Hex-Zeichen). Sie blieb in jeder Lesung
  ohne Änderung gleich (der Rest der Antwort ändert sich bei jeder Lesung: Zähler).
* Das Umbenennen des Access Points bewegte `cfgversion` **beider** Geräte. Das Ändern der DHCP-Lease-Zeit des Standardnetzes
  bewegte sie nur bei **einem** Gerät (dem Gateway, beste Vermutung aus dem Verhalten).
* Eine Aktualisierung des Controllers bewegte sie erneut (bei einem Gerät während der Aktualisierung, bei beiden danach): Eine
  Aktualisierung wird als übertragene Konfiguration gesehen. **Eine Änderung kann daher auch auf eine Aktualisierung des
  Controllers oder eines Geräts folgen.**
* Das Hinzufügen und Umbenennen eines Clients bewegte nichts: Clientnamen sind keine Gerätekonfiguration.
* Das Zurücksetzen der Lease-Zeit brachte den früheren Wert **nicht** zurück. Der Wert sagt „eine Konfiguration wurde erneut
  übertragen“, er ist kein Fingerabdruck der Einstellungen: DENIS sagt nie „zurückgeändert“.

**Wie DENIS ihn liest.** Alle 15 Minuten, nur auf dem Knoten, der handeln darf, sendet DENIS
`GET {prefix}/api/s/<site>/stat/device` mit dem lokalen Konto des Connectors (dieselbe Anmeldung und Sitzung wie die Aktionen des
Connectors, also keine zusätzliche Anmeldung, solange die Sitzung lebt), Adresse, Standort und TLS-Einstellung, mit 2 Sekunden
zwischen zwei Connectoren (in den Tests von DENIS gegen eine Ersatzkonsole auf 127.0.0.1 verifiziert). Aus jeder Zeile nimmt es
nur `_id` und `cfgversion`; der Rest der Zeile (Namen, MAC- und IP-Adressen, Ports, Zähler) wird übersprungen und nie behalten.
DENIS behält je Gerät einen kurzen Fingerabdruck seiner ID und einen über diese und ihre Version sowie die Zahl der Geräte (in den
Tests von DENIS verifiziert). Es liest nie die Standorteinstellungen (`rest/setting`) oder die WLAN-Netze (`rest/wlanconf`): Sie
enthalten Geheimnisse wie WLAN-Schlüssel. Auf den Controller wird nichts geschrieben.

* **Eine Änderung** ist ein in beiden Lesungen vorhandenes Gerät, dessen Version sich bewegt hat: Ereignis `changed`, „Zwischen
  zwei Lesungen bemerkt“, mit der Zahl der geänderten und der Zahl der überwachten Geräte. Mehrere Änderungen zwischen zwei
  Lesungen sind ein Ereignis.
* **Ein Gerät, das erscheint oder verschwindet** (übernommen, entfernt, oder seine Zeile ist weg), ist eine Änderung dessen, was
  am Standort ist, nicht einer Konfiguration: DENIS nimmt es in seinen Datensatz auf oder lässt es **ohne** Ereignis fallen (in den
  Tests von DENIS verifiziert). Eine Änderung eines anderen Geräts in derselben Lesung wird trotzdem gemeldet, gezählt nur mit
  diesem Gerät. Die Netzwerkkarte zeigt die Geräte selbst.
* **Ein Gerät, dessen Zeile keine Version hat**, behält seinen letzten Wert und wird nicht verglichen (die Lesung zeigt
  „teilweise gelesen“); eine Liste, in der kein Gerät eine gibt, oder ein Connector, der sich nur mit dem API-Schlüssel anmeldet,
  zeigt „nicht angeboten“: Ob die Integration-API die Version gibt, ist nicht gemessen.
* **„Nicht gespeichert“ trifft nicht zu.** Der Controller wendet eine Änderung sofort an. Die Zeilen tragen auch
  `known_cfgversion` und `last_config_applied_*`; was sie bedeuten, ist eine beste Vermutung, deshalb liest DENIS sie nicht und
  sagt nichts über „gespeichert“.
* **Die eigenen Änderungen von DENIS.** Eine Portaktion von DENIS (Portprofil, deaktivierter Port) ändert die Konfiguration eines
  Switches. Wenn DENIS zwischen den beiden Lesungen über diesen Connector eine Aktion angewendet oder aufgehoben hat, sagen das
  Ereignis und die Benachrichtigung „DENIS selbst hat in dieser Zeit über diesen Connector etwas geändert.“; das Ereignis wird
  trotzdem angezeigt.
* **Eine abgelehnte oder fehlgeschlagene Lesung wird nie zu einer Änderung.** HTTP 401 (eine vergessene Sitzung: eine neue
  Anmeldung, die eigene der Sitzung) oder 403 stoppt die Lesung; HTTP 429 wird einmal nach 2 Sekunden wiederholt, dann wartet die
  Lesung auf den nächsten Zyklus. Was nicht gelesen wurde, behält seinen letzten Wert (in den Tests von DENIS verifiziert).
* **Die erste Lesung** vermerkt nur die Versionen; eine Änderung wird ab der zweiten Lesung gefunden.

**Offen (beste Vermutung, nicht gemessen):** eine Änderung an WLAN, Firewall oder Portprofil (beste Vermutung: Der Controller
überträgt sie, und die Version bewegt sich); ein klassischer Controller (nicht UniFi OS); ob die Integration-API mit einem
API-Schlüssel die Version gibt; andere Versionen der Network-Anwendung; große Standorte (höchstens 2.000 Geräte werden gelesen;
eine längere Liste wird nicht gelesen).

## Omada: das Audit-Protokoll des Standorts

**Experimentell**, aus, bis Sie *Melden, wenn im Audit-Protokoll dieses Standorts eine Änderung erfasst wird (Experimentell)* im
Formular des Omada-Connectors anhaken (Netzwerk → Ausstattung, der Omada-Connector, dann Bearbeiten). DENIS sagt dann, **dass im
Audit-Protokoll des Controllers für diesen Standort eine Änderung erfasst wurde**, zwischen zwei Lesungen. Es sagt nicht, was sich
geändert hat oder wer es geändert hat.

**Was gemessen wurde** (verifiziert an echten Geräten: der Omada-Software-Controller des Eigentümers mit einem Router ER605 und
einem Access Point EAP110, 2026-11-18, mit einer nur lesenden Sonde und einer Open-API-App mit der Rolle Viewer; die
Controller-Version wurde diesmal nicht festgehalten):

* `GET /openapi/v1/{omadacId}/sites/{siteId}/audit-logs?page=1&pageSize=1` antwortete mit einer Zeile, zu deren Feldern `time`
  (Millisekunden seit 1970) gehört. Die Zeile enthält auch, was sich geändert hat, die alten und neuen Werte, wer es getan hat und
  von wo.
* Das Protokoll war vor jeder Änderung leer. Eine neue neueste Zeile erschien nach dem Umbenennen des Access Points, dem Sperren
  eines Clients, seinem Entsperren und dem Zurückbenennen des Access Points.
* Eine einfache Web-Anmeldung und -Abmeldung bewegte das Standortprotokoll **nicht**. Das **globale** Audit-Protokoll
  (`/openapi/v1/{omadacId}/audit-logs`) bewegte sich bei Web-Anmeldungen, ist also kein Zeichen einer Konfigurationsänderung, und
  DENIS liest es nie.
* Die Geräteliste des Standorts hat keine Konfigurationsversion: Sie wird nicht verwendet.

**Wie DENIS ihn liest.** Alle 15 Minuten, nur auf dem Knoten, der handeln darf, fragt DENIS die Standortliste ab (um die ID des
Standorts zu finden, wie der Connector es tut) und 2 Sekunden später die neueste Zeile des Audit-Protokolls des Standorts, mit der
Open-API-App des Connectors (`Authorization: AccessToken=…`; das Token wird im Speicher mit den Aktionen des Connectors geteilt),
Adresse, Omada-ID, Standort, gepinntem Zertifikat und TLS-Einstellung (in den Tests von DENIS gegen einen Ersatzcontroller auf
127.0.0.1 verifiziert). Aus der Antwort nimmt es nur das `time` der Zeile und verwirft den Rest ungelesen: Was die Zeile sagt, ihre
alten und neuen Werte und der Name der Person werden nie gespeichert, protokolliert oder angezeigt (in den Tests von DENIS
verifiziert, die in jedes andere Feld einen Wert einsetzen und in allem, was DENIS speichert und antwortet, danach suchen). Auf den
Controller wird nichts geschrieben.

* **Eine Änderung** ist eine neueste Zeile, die später als die bekannte ist, oder eine erste Zeile in einem Protokoll, das leer
  war: Ereignis `changed`, „Zwischen zwei Lesungen bemerkt“. Mehrere Zeilen zwischen zwei Lesungen sind ein Ereignis.
* **Ein leeres Protokoll** ist der Ausgangspunkt „noch kein Eintrag“, kein Fehler.
* **Ein beschnittenes oder geleertes Protokoll.** Geht die neueste Zeit zurück oder wird das Protokoll leer, nimmt DENIS einen
  neuen Ausgangspunkt und nennt es **keine** Änderung (eine Änderung kann übersehen, keine erfunden werden; in den Tests von DENIS
  verifiziert). **Wie lange der Controller sein Audit-Protokoll behält, wurde nicht gemessen.**
  Seit 4.10.1 ist es das Ereignis `log_reset` mit eigener Benachrichtigung: Neuere Einträge fehlen, eine davor
  erfasste Änderung ist also nicht erkennbar.
* **Die eigenen Sperren und Entsperren von DENIS** werden in dasselbe Protokoll geschrieben (verifiziert). Wenn DENIS zwischen den
  beiden Lesungen über diesen Connector eine Aktion angewendet oder aufgehoben hat, sagen das Ereignis und die Benachrichtigung
  „DENIS selbst hat in dieser Zeit über diesen Connector etwas geändert.“; das Ereignis wird trotzdem angezeigt, weil eine Person
  in denselben Minuten etwas geändert haben kann.
* **„Nicht gespeichert“ trifft nicht zu.** Der Controller wendet eine Änderung sofort an (beste Vermutung), es gibt also kein „nicht
  gespeichert“.
* **Eine abgelehnte oder fehlgeschlagene Lesung wird nie zu einer Änderung.** Ein abgelehntes Token wird einmal erneuert und die
  Lesung einmal wiederholt; HTTP 403 stoppt die Lesung sofort; HTTP 429 wird einmal nach 2 Sekunden wiederholt, dann wartet die
  Lesung auf den nächsten Zyklus. Was nicht gelesen wurde, behält seinen letzten Wert (in den Tests von DENIS verifiziert).
* **Die erste Lesung** vermerkt nur die neueste Zeit; eine Änderung wird ab der zweiten Lesung gefunden.

**Offen (beste Vermutung, nicht gemessen):** die Aufbewahrung des Audit-Protokolls; ob das Audit-Protokoll auf einem Controller
ausgeschaltet werden kann (dann wird nie etwas gesehen); ob jede Art von Änderung protokolliert wird; ob die Rolle Viewer das
Protokoll auf jeder Controller-Version lesen darf (hier konnte sie es); ein cloudbasierter Controller (beste Vermutung: dieselbe
Form, eine andere Adresse); andere Controller-Versionen.

## Was verifiziert ist und was nicht

Verifiziert (eigene Tests von DENIS, gegen einen Ersatz-Switch auf 127.0.0.1): jeder Fall des Vergleichs (eine erste Lesung, eine
fehlgeschlagene oder teilweise Lesung, ein Neustart, ein rückwärts gehender Zeitstempel, eine Änderung zwischen zwei Lesungen,
Uhrsprünge), dass nichts außer Zeitstempelzahlen gespeichert wird, die Benachrichtigungen und ihr Zusammenfassen und die Rollen.

**Nicht verifiziert:** irgendein echter Switch. Welche Catalyst- oder anderen Cisco-Modelle und IOS- oder IOS-XE-Versionen die drei
Objekte beantworten, und mit welchen Zahlen; ob sich `ccmHistoryRunningLastChanged` bei jeder Art von Änderung bewegt
(einschließlich einer durch einen Controller oder ein Skript vorgenommenen); wie ein Switch-Stack sie meldet; und ob die
Fünf-Minuten-Regel für die Startkonfiguration beim Booten zu echten Modellen passt (beste Vermutung). Nichts wurde gegen einen
echten Switch ausgeführt.

Nicht gebaut: das Speichern von Konfigurationen, das Zeigen, was sich geändert hat, das Benennen, wer es geändert hat, andere
Hersteller (eine FortiGate wird nur teilweise überwacht, eine Palo-Alto-Firewall anhand ihrer Commits, ein MikroTik-Router mit
RouterOS 7 anhand seines Verlaufs, ein UniFi-Controller teilweise anhand dessen, was er an seine Geräte überträgt, ein
Omada-Controller anhand des Audit-Protokolls seines Standorts, siehe oben; RouterOS 6 wird nicht unterstützt) und eine
Erkennungsregel „unerwartete Konfigurationsänderung“.

<!-- source-sha256: 6d1c531f8180e5613c1bd8f2eaac90c1af30a6bd31cf333855238c78f1033346 -->
