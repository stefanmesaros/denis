# Was DENIS nicht sehen kann

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/visibility.md).*

DENIS erfährt über Ihr Netzwerk aus den Paketen, die seine Erfassungsports erreichen. Nur diese sieht es. Diese
Seite erklärt den Abschnitt **Was DENIS nicht sehen kann** der Seite Zustand (Zustand > Was DENIS nicht sehen kann) und wie man
die Erfassung einrichtet, damit DENIS mehr von dem sieht, was Ihnen wichtig ist. Sie ist als Bereitstellungsleitfaden geschrieben: Jeder
Befund auf der Seite verlinkt zu dem Absatz unten, der ihn erklärt.

Der Abschnitt zeigt, was DENIS sehen kann und was es weiß, nicht sehen zu können. Er sagt nie, dass DENIS
alles sieht, und er gibt nie eine einzelne Abdeckungszahl an. Manche Verluste kann DENIS überhaupt nicht messen: Ein
Paket, das der Switch oder die Mirror-Sitzung verworfen hat, bevor es den Erfassungsport erreichte, hinterlässt keine Spur.

Jede Zeile sagt, wie sicher sie ist:

| Wort | Bedeutung |
| --- | --- |
| Gemessen | DENIS hat es an einem Erfassungsport gezählt. |
| Geschätzt | Aus den Geräten abgeleitet, die DENIS gesehen hat (zum Beispiel „in diesem Netz wurde drei Tage lang kein Gerät gesehen“). Es kann falsch sein: Ein stilles Netz sieht aus wie ein fehlender Mirror. |
| Nicht messbar | DENIS hat keine Möglichkeit, es zu wissen (zum Beispiel Verlust im Switch, bevor ein Paket den Erfassungsport erreicht). |

Das Bild zeigt den Abschnitt für ein Beispielnetz (die Zahlen sind erfunden): ein Mirror, der Pakete verliert und
viele davon zweimal liefert, ein VLAN, das nicht ankommt, und ein überwachtes Netz ohne Gerät.

![Was DENIS nicht sehen kann](../../docs/img/visibility.png)

## Was der Abschnitt zeigt

* **Erfassungsquellen.** Eine Zeile je Erfassungsschnittstelle (die Hauptschnittstelle und jeder Mirror): ihr Zustand, wann das letzte
  Paket ankam, die gelieferten Pakete und was unterwegs verloren ging oder nicht gelesen werden konnte. Die Zahlen
  werden seit dem Start von DENIS gezählt und, sobald die stündlichen Stichproben vorliegen, über die letzten 24 Stunden. Stunden ohne
  Stichprobe bedeuten, dass DENIS nicht lief, nicht dass nichts ankam.
* **Befunde.** Klare Sätze mit dem, was zu tun ist. Probleme, die DENIS gemessen hat, kommen zuerst; Hinweise zur
  Information folgen.
* **Netzwerke.** Die Netze, die Sie DENIS zu überwachen angegeben haben, mit den in jedem gesehenen Geräten und wann das neueste
  gesehen wurde. Netze, deren Verkehr einen Erfassungsport erreicht, die aber nicht überwacht werden, sind mit einem
  Knopf **Als überwacht hinzufügen…** aufgeführt. DENIS fügt nie von selbst ein Netz hinzu.
* **VLANs.** Die VLANs, die jede Schnittstelle voraussichtlich führt (Sie können sie auflisten), gegenüber den VLANs, die in den letzten
  24 Stunden darauf gesehen wurden. Die Liste der gesehenen ist eine Schätzung: DENIS weiß, in welchen VLANs jedes Gerät gesehen wurde und
  über welche Schnittstelle, nicht welches VLAN auf welcher Schnittstelle ankam.
* **Verlauf.** Die Zähler werden alle paar Minuten abgetastet und stundenweise 90 Tage lang gespeichert, sodass eine Frage wie
  „hat es letzten Dienstag Verkehr empfangen“ eine Antwort hat.

Entfernte Standorte (Agenten) zeigen ihre letzte Meldung. Ihre Erfassungszähler werden in dieser
Version nicht an den Master gesendet, daher sagt die Seite für sie „nicht gemessen“.

## Verbindung

DENIS meldet eine Erfassungsschnittstelle ohne Verbindung (Link), eine, die nicht existiert, oder eine, die es nicht öffnen konnte.

* Das Kabel kann abgezogen sein, oder der Switch-Port ist aus oder in einem Fehlerzustand.
* Bei einem Mirror wurde womöglich die Monitor-Sitzung auf dem Switch entfernt oder geändert; prüfen Sie, dass ihr
  Ziel der Port ist, in dem das Kabel steckt.
* Ein abgezogener Adapter oder eine umbenannte Schnittstelle „Fehlt“. Stecken Sie ihn ein oder korrigieren Sie den
  Namen unter Einstellungen > Erfassung.
* „Konnte nicht geöffnet werden“ ist meist eine fehlende Mitschnittberechtigung. Die Seite Zustand zeigt den genauen Fehler.

Eine Schnittstelle, die seit 15 Minuten kein Paket hatte, wird als ruhig angezeigt. Ein stilles Netz tut das, und ebenso
eine Mirror-Sitzung, die nichts sendet.

## Verworfene Pakete

* **Vom Computer verworfen** (Kernel-Drops): DENIS hat die Pakete nicht schnell genug gelesen. Spiegeln Sie weniger
  Verkehr, zum Beispiel weniger Ports oder nur eine Richtung, oder verwenden Sie einen schnelleren Computer.
* **Von der Netzwerkkarte verworfen**: Der Empfangsring der Karte war voll. Sehen Sie sich die Ringgröße mit
  `ethtool -g <interface>` an und vergrößern Sie ihn mit `ethtool -G <interface> rx <size>`.

Eine Erfassungsquelle wird gemeldet, wenn die Verluste mindestens 0,1 % der Pakete und mindestens 100 Pakete betragen. Alles, was DENIS
zu einer Quelle anzeigt, beruht auf den Paketen, die es tatsächlich gelesen hat.

## Erfassungszeit und die Verzögerung der Analyse

DENIS beurteilt jedes Paket nach der Zeit, zu der es erfasst wurde, nicht nach dem Moment, in dem es dazu kommt. Die Zehn-Sekunden-Verkehrsfenster,
die Zeiten „erstmals gesehen“ und „zuletzt gesehen“ eines Geräts, die Ruhezeiten zwischen wiederholten Warnungen und die Stunden
einer Regel folgen alle der Erfassungszeit. Nach einem Verkehrsschub kann DENIS etwas hinter dem Netzwerk analysieren; es holt dann
auf und soll zu denselben Fenstern und Warnungen kommen wie in Echtzeit, nur später. Liegt die Erkennung 256 Verkehrsfenster
zurück, wartet das nächste Fenster auf Platz, statt verworfen zu werden (seit 4.8.0); während
es wartet, wartet auch die Erfassung, und wenn die Netzwerkkarte oder der Kernel dann Pakete verwirft, wird diese Zeit als
Lücke erfasst (unten). Ein Fenster, das nach einer Minute noch immer keinen Platz findet (die Erkennung hängt, ist nicht nur langsam), wird gezählt
(`denis_flow_windows_dropped_total`) und als Lücke erfasst. Eine Grenze bleibt: Die Meldungen entfernter Agenten und die
periodischen Prüfungen, während 30 Sekunden lang kein Paket erfasst wurde, werden nach der eigenen Uhr des Servers beurteilt.

Bei mehreren Erfassungsschnittstellen (der Hauptschnittstelle und Mirrors) hat DENIS bis zur Erfassungszeit der Schnittstelle analysiert,
die am weitesten zurückliegt. Eine Schnittstelle, deren Erfassung 5 Sekunden lang nichts liefert, während die anderen liefern, wird als
**stehen geblieben** (stalled) markiert und hält die Analyse nicht mehr auf; was sie später liefert, wird trotzdem analysiert (als verspätet gezählt, nie
verworfen).

### Lücken in der Abdeckung

Ein Zeitraum, den DENIS nicht vollständig analysiert hat, wird als **Lücke** erfasst, nie als Stille gelesen: Frames, die die Netzwerkkarte oder
der Kernel verworfen hat, bevor die Erfassung sie las (mit der Anzahl; die Lücke reicht bis zum ersten nach
dem Verlust gelesenen Frame), eine stehen gebliebene Erfassung, eine Schnittstelle, deren Erfassung nicht lief oder die abgeschaltet war, und ein Verkehrsfenster,
das nicht beurteilt wurde. Die Seite Zustand zeigt die Anzahl und die neueste Lücke unter **Lücken in der Abdeckung**; `GET /api/health`
listet die neuesten 20 (`capture.analysis.gaps`: Schnittstelle, Art, von, bis, Anzahl; die Erfassungszeiten sind Unix-Sekunden).
Die Liste wird im Arbeitsspeicher gehalten (die neuesten 1.000) und beginnt nach einem Neustart leer; die Zeit, in der DENIS nicht lief, wird
nicht als Lücke erfasst. Eine Lücke der Hauptschnittstelle (außer abgeschaltet) und ein Verkehrsfenster, das auf keiner Schnittstelle
beurteilt wurde, halten die Geräte dieser Installation davon ab, ein Anwesenheitsfenster nach der Lücke als verstummt gemeldet zu werden;
ebenso eine Analyse, die mehr als ein Anwesenheitsfenster zurückliegt. Ein Mirror, der abgezogen, entfernt,
abgeschaltet ist, Frames verliert oder stehen bleibt, wird angezeigt, pausiert aber weder Anwesenheit noch Automatisierung für den ganzen Standort.
Die automatische Durchsetzung lehnt Belege ab, die eine solche Lücke abdeckt (siehe [Durchsetzung](enforcement.md)).

**Was das Warten kostet.** Wenn die Erkennung dauerhaft langsamer ist als der Verkehr (mehr als zehn Sekunden, um jedes Fenster zu beurteilen),
bremst das Warten auf sie den Collector und dann die Erfassung selbst: Der Ring der Erfassung läuft voll, und der Kernel verwirft Frames
jeder Art (auch Adress-, DHCP- und Neues-Gerät-Verkehr, nicht nur Flows), wobei jeder solche Verlust als Lücke erfasst wird. Vor 4.8.0
gingen nur die Verkehrsfenster verloren. Die Seite Zustand zeigt es als Fenster, die gewartet haben (`flow_windows_waited`), und als Wartezeiten an der
vollen Beobachtungswarteschlange.

Die Seite Zustand zeigt dies als **Verzögerung der Analyse**: die jetzige Zeit minus der Erfassungszeit, bis zu der DENIS analysiert hat, und diese
Erfassungszeit (`analysis_delay_seconds` und `analysed_until` in `GET /api/health`, `denis_analysis_delay_seconds` in
`/metrics`). Sie ist normalerweise nahe null. Eine Warnung behält die Zeit, zu der sie ausgelöst wurde, in ihrem `timestamp`; wenn diese
von der Zeit abweicht, zu der sie beurteilt wurde, tragen ihre Details `observed_at` (Unix-Sekunden): bei einem Verkehrsfenster das Ende
des Fensters, bei anderen Warnungen die Erfassungszeit, bis zu der DENIS analysiert hatte, als es sie beurteilte. Die Konsole zeigt sie als
„beobachtet …“ neben der Zeit der Warnung, wenn die beiden mehr als zehn Sekunden auseinander liegen.

## Nicht lesbare und abgeschnittene Frames

* **Nicht lesbare** Frames haben einen Netzwerk-Header, den DENIS nicht lesen kann. Die übliche Ursache ist ein Mirror, der einen
  Header hinzufügt, den DENIS nicht entpackt: ein ERSPAN-, GRE-, VXLAN- oder Geneve-Tunnel (siehe [Tunnel-Mirroring](tunnel-mirroring.md))
  oder ein herstellerspezifisches Tag. Beschädigte Frames bewirken dasselbe.
* **Abgeschnittene** Frames wurden mit weniger Bytes erfasst, als sie auf der Leitung hatten. Ihr Inhalt fehlt,
  sodass Namen, Gerätefingerabdrücke und industrielle Nachrichten nicht gelesen werden können. Erhöhen Sie die Paketgrößengrenze der
  Mirror-Sitzung oder schalten Sie das Packet Slicing auf dem Switch ab.

Eine Erfassungsquelle wird gemeldet, wenn mindestens 1 % ihrer Pakete betroffen sind und mindestens 100 Frames.

## Promiscuous-Modus abgelehnt

Lehnt der Treiber einer Mirror-Schnittstelle den Promiscuous-Modus ab, sieht DENIS dort nur Broadcasts und den Verkehr des eigenen
Computers, und die Zustandsseite sagt das (4.11.0). Verwenden Sie eine andere Netzwerkkarte oder erlauben Sie bei einer virtuellen
Maschine den Promiscuous-Modus auf ihrem virtuellen Switch.

## Receive-Offload

Eine Netzwerkkarte mit Receive-Offload (GRO oder LRO) fasst mehrere Pakete zu einem großen Frame zusammen, bevor DENIS
ihn sieht. Der Frame ist größer, als das Netzwerk tragen kann. Das Zählen der Bytes funktioniert noch, aber industrielle
Dekoder verlieren die Grenzen der ursprünglichen Pakete und können Nachrichten übersehen. DENIS meldet es, wenn eine Erfassungsquelle
mindestens 20 solche Frames empfangen hat und der letzte innerhalb eines Tages lag. Schalten Sie das Offload an der Erfassungsschnittstelle
ab:

```
ethtool -K <interface> gro off lro off
```

Machen Sie es in Ihrer Netzwerkkonfiguration dauerhaft, denn es übersteht keinen Neustart. Derselbe Rat steht im
[OT-Leitfaden](ot-guide.md).

## Doppelte Pakete

Eine Mirror-Sitzung, die beide Richtungen zweier miteinander sprechender Ports kopiert, übergibt DENIS jedes Paket
zweimal. Die Verkehrsvolumina dieser Quelle werden dann zu hoch gezählt. Standardmäßig zählt DENIS die Kopien (Einstellungen >
Erfassung, doppelte Pakete: Anzahl) und entfernt keine. Es warnt, wenn mehr als 5 % der betrachteten Pakete
Kopien sind. Eine Neuübertragung ist keine Kopie: Sie kommt meist Hunderte Millisekunden später an (und das Entfernen berührt nie
IPv6-Pakete, IPv4-Pakete mit ID 0, TCP-Segmente ohne Nutzlast oder Fragmente, bei denen ein zweites Paket genau
wie eine Kopie aussehen kann).

Die beste Abhilfe ist am Switch: Spiegeln Sie je Port eine Richtung, oder spiegeln Sie das VLAN statt seiner Ports. Wenn der
Switch nicht geändert werden kann, kann ein Administrator **Kopien entfernen** für diese Schnittstelle einschalten (Einstellungen >
Erfassung, Duplikatentfernung je Schnittstelle). DENIS verwirft dann die zweite Kopie vor jeder Analyse, und die Zeile der Quelle
zeigt, wie viele es entfernt hat. Es entfernt nie:

* eine industrielle Nachricht (GOOSE, Sampled Values, PROFINET oder TCP und UDP auf einem industriellen Port), sodass kein
  industrieller Befehl verloren geht;
* eine Kopie, die über eine andere Verbindung kam (andere Ethernet-Adressen oder ein anderes VLAN, wie auf beiden Seiten eines Routers):
  Sie trägt die Layer-2-Belege des Geräts auf dieser Seite, also wird sie gezählt und behalten;
* die erste Kopie oder irgendetwas auf einer Schnittstelle, die nur zählt oder aus ist.

Das Entfernen ist nie standardmäßig an und wird je Schnittstelle mit einer Bestätigung eingeschaltet. Erweisen sich mehr als 60 % der
Pakete einer Schnittstelle als Kopien (ein verdoppelter Strom ist 50 %), oder muss ihre feste Tabelle mehr als
10 % ihrer Pakete zu früh aufgeben, schaltet DENIS diese Schnittstelle auf reines Zählen zurück, hält es im
Audit-Protokoll fest und warnt auf der Seite Zustand, bis ein Administrator das Entfernen wieder einschaltet.

Zwei Erfassungsschnittstellen desselben DENIS, die denselben Verkehr sehen, werden als Schätzung gemeldet („scheinen denselben Verkehr
zu sehen“). Mit eingeschaltetem **Kopien über Erfassungsschnittstellen hinweg zusammenführen** sucht DENIS auch nach einem Paket in
der Tabelle der höher eingestuften Schnittstelle (die, die ihre Kopie behalten soll, dann die Hauptschnittstelle, dann nach Name):
Eine Schnittstelle, die Kopien entfernen soll, verwirft ein Paket, das die höher eingestufte schon geliefert hat; eine, die nur zählt,
zählt es. Das funktioniert nur innerhalb eines DENIS. Kopien zwischen dem Agenten eines entfernten Standorts und dem Master werden nicht
zusammengeführt.

## Wohin mit dem Sensor

* DENIS sieht den Verkehr, der seinen Erfassungsport erreicht. An einem Switch erreicht ihn Verkehr zwischen zwei anderen Geräten
  nicht, es sei denn, der Switch spiegelt ihn. Mit nur einem Netzwerkport sieht DENIS, was dieser Port empfängt
  (Broadcasts und den Verkehr zum und vom Computer selbst).
* Verwenden Sie einen **Mirror-(SPAN-)Port** auf dem Switch oder einen Netzwerk-**TAP**, an eine freie Netzwerkkarte des
  DENIS-Computers angeschlossen, und fügen Sie ihn unter Einstellungen > Erfassung als Mirror hinzu. Ein TAP liefert jedes Paket einer Verbindung,
  verwirft unter Last nie und kostet ein Gerät. Ein SPAN-Port ist kostenlos, kann aber Pakete verwerfen, wenn die gespiegelten
  Ports mehr tragen als der Zielport.
* Ein über das Netzwerk geliefertes Mirroring (RSPAN, ERSPAN, VXLAN) wird in [Tunnel-Mirroring](tunnel-mirroring.md)
  behandelt. ERSPAN und die anderen Tunnel sind standardmäßig aus.
* Netze hinter einem Router: Wenn Sie nur die Ports eines Switches spiegeln, wird der Verkehr eines gerouteten Netzes nur dort
  gesehen, wo er diese Ports kreuzt. Ein wichtiges geroutetes Netz braucht seinen eigenen Mirror (den Port des Routers oder den
  Switch, der es führt) oder seinen eigenen Erfassungsrechner oder Agenten.
* Setzen Sie einen Sensor dorthin, wo der Verkehr, der Ihnen wichtig ist, vorbeikommt: Der Uplink zum Router sieht den Verkehr zwischen
  Netzen und zum Internet, aber nicht den Verkehr innerhalb eines Netzes.

## Beide Richtungen

Ein Mirror kann die empfangenen Pakete eines Ports, die gesendeten Pakete oder beide führen. DENIS kann nicht messen, was davon. Ein Mirror
nur einer Richtung zeigt die Anfragen, aber nicht die Antworten, oder umgekehrt, und Flows sehen dann
einseitig aus. Spiegeln Sie auf dem Switch beide Richtungen jedes Ports (empfangen und gesendet), aber jedes Paket einmal (siehe
Duplikate oben). Auf einem Cisco-Switch ist das Schlüsselwort `both`; andere Hersteller nennen es „rx and tx“ oder „ingress and
egress“.

DENIS **schätzt** es aus den TCP-Gesprächen, die es sieht. Ein TCP-Gespräch hat immer zwei Richtungen (selbst eine
Übertragung in eine Richtung erhält Bestätigungen zurück), sodass eines mit mindestens 10 Paketen mit Bytes in eine Richtung und keinen in
die andere ein Zeichen für eine einseitige Sicht ist. Je Erfassungsschnittstelle und entferntem Netz (/24), über die letzten 30
Minuten: Wenn mindestens 50 solche Gespräche gesehen wurden und mehr als 80 % davon dieselbe einzelne Richtung zeigen,
listet der Abschnitt das Paar unter **Nur in einer Richtung gesehener Verkehr** auf und fügt einen Befund hinzu, zum Beispiel „auf eth1
sieht DENIS Verkehr von 10.0.20.0/24 nach 10.0.30.0/24, aber fast nichts zurück“. Die lokale Seite sind die
Netze der beteiligten Geräte.

Es ist eine Schätzung, als solche gekennzeichnet, und nie eine Warnung: Manche Netze leiten die Antworten absichtlich über eine andere Verbindung
(asymmetrisches Routing), dann gilt der Rat nicht. Wo er gilt, spiegeln Sie beide Richtungen des Ports
oder VLANs. Dafür wird nichts je Paket gemessen: DENIS zählt die Flow-Fenster, die es ohnehin führt. Die
Gespräche eines entfernten Standorts werden auf dem Master nicht beurteilt.

## Netzwerke

* **Kein Gerät in einem überwachten Netz gesehen.** DENIS schätzt dies aus den Geräten, die es kennt. Ein Netz kann
  still oder neu sein, oder sein Verkehr erreicht keinen Erfassungsport. Prüfen Sie, dass ein Mirror der Ports oder des VLANs,
  das es führt, existiert. Wird das Netz nicht mehr genutzt, entfernen Sie es unter Einstellungen > Erfassung, überwachte
  Netze.
* **Verkehr aus einem nicht überwachten Netz.** DENIS hat Frames von Adressen außerhalb aller überwachten
  Netze gesehen und erfasst keine Geräte daraus. Wenn es Ihr Netz ist, fügen Sie es hinzu (der Knopf **Als überwacht hinzufügen…**
  öffnet die Einstellung); ist es Verkehr von außen, zum Beispiel die Internetseite eines Routers, lassen Sie es.

## VLANs

Wenn Sie die VLANs auflisten, die eine Schnittstelle führen soll (auf der Seite **Erwartete VLANs…**), vergleicht DENIS die Liste mit
den in den letzten 24 Stunden gesehenen VLANs:

* ein VLAN auf der Liste, das nicht gesehen wurde: Der Switch spiegelt es womöglich nicht. Fügen Sie es der Monitor-Sitzung hinzu oder
  prüfen Sie, dass der Trunk es führt. Ein stilles VLAN sieht genauso aus;
* ein gesehenes VLAN, das nicht auf der Liste steht: nur zur Information.

VLANs sind DENIS nur bekannt, wenn Frames es mit einem VLAN-Tag erreichen (siehe [Tunnel-Mirroring](tunnel-mirroring.md#rspan-und-vlan-getaggte-frames));
eine Linux-Netzwerkkarte kann das Tag entfernen.

## IPv6

IPv6-Verkehr, der einen Erfassungsport erreicht, während DENIS mit ausgeschaltetem IPv6 läuft, wird nicht analysiert. DENIS zählt
ihn in einer kurzen Stichprobe und sagt es Ihnen. Um ihn einzubeziehen, starten Sie DENIS mit `--ipv6`.

## Entfernte Standorte

Der Agent eines entfernten Standorts sendet seine Geräte und Flows an den Master, in dieser Version aber nicht seine
Erfassungszähler. Öffnen Sie die eigene Konsole des Standorts für dessen Erfassungsquellen. Die Seite zeigt, wann sich der Agent zuletzt gemeldet hat, und
warnt, wenn er seit mehr als 15 Minuten still ist.

## Für Integrationen

`GET /api/visibility?site=` liefert denselben Bericht als JSON (siehe die [API-Referenz](api.md)): die Erfassungsquellen, die
Netze, die VLANs, die Befunde mit Text, Werten und dem Link zu diesem Leitfaden sowie den Verlauf. Ein Token
braucht den Bereich Netzwerk, um ihn zu lesen.

<!-- source-sha256: 9eb00ec57570d3c1d1a9f9fb982b0928ddd62268198ce402a0ff58aed945897d -->
