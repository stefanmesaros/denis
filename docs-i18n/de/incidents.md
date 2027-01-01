# Vorfälle

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/incidents.md).*

Ein belebtes Netzwerk kann für ein echtes Ereignis ein Dutzend Warnungen auslösen: Ein kompromittiertes Gerät kann eine Warnung zu einem neuen Ziel
auslösen, dann eine zu einem neuen Port, dann eine Volumenanomalie, jede eine eigene Zeile auf der Seite Warnungen, wenn niemand sie gruppiert.
**Vorfälle** (eine eigene Seite im Menü, direkt nach Warnungen) erledigt diese Gruppierung für Sie: Zusammengehörige Warnungen werden zu einem Vorfall mit
eigener Priorität, sodass Sie den Vorfall bearbeiten, statt zu raten, welche Warnungen zusammengehören. Die Warnungen selbst sind
unverändert — sie erscheinen weiter auf der Seite Warnungen, lösen Benachrichtigungen weiter auf dieselbe Weise aus und zählen weiter in die
Risikobewertung eines Geräts; ein Vorfall ist eine zweite, übergeordnete Sicht auf dieselben Daten, kein Ersatz dafür. Eine
Warnung, die für sich bleibt, bleibt einfach auf der Seite Warnungen; die Kurzfassung steht auf einer leeren Seite Vorfälle: **Keine Vorfälle. DENIS fasst zusammenhängende Warnungen zu einem
Vorfall zusammen, sobald ein erkanntes Muster (oder mehrere nicht zusammenhängende Signale desselben Geräts) auftritt**.

Das läuft vollständig nach den eigenen Regeln von DENIS — keine KI ist am Öffnen, Wachsen oder Priorisieren eines Vorfalls beteiligt. Ein KI-Anbieter
kann optional eine zweite Meinung zu einem Vorfall hinzufügen, den Sie gerade ansehen (siehe
unten [Folgen mit KI bewerten](#folgen-mit-ki-bewerten)), aber das eigene Urteil von DENIS sehen Sie zuerst, und es
steuert jede Benachrichtigung.

## Was einen Vorfall eröffnet

Drei verschiedene Dinge können einen starten, und DENIS sagt Ihnen durch den Inhalt des Vorfalls, welches es war:

* **Ein erkanntes mehrstufiges Muster.** Bestimmte Folgen von Warnungen desselben Geräts (oder desselben Standorts bei
  netzweiten Problemen) innerhalb eines passenden Zeitfensters sind spezifisch genug, um sie zu benennen:
  * *Jemand versucht, das Gateway oder der DNS-Server des Netzwerks zu werden* — eskalierende Rogue-DHCP-/RA-Aktivität,
    jetzt auch ergänzt um Geräte, die tatsächlich zu einem neuen Resolver wechseln (`dns_resolver_changed` — siehe
    [Passive DNS](passive-dns.md)), was eine gefälschte Ankündigung zu einer echten Umleitung macht.
  * *Eine nicht autorisierte Station kommuniziert mit einem Industriecontroller und verändert ihn dann.*
  * *Ein Gerät kartiert das Netzwerk und verbreitet einen wurmtypischen Port nach außen.*
  * *Ein Gerät hat das Netzwerk durchsucht und dann erstmals etwas Neues verwendet.*
  * *Ein Gerät hat das Netzwerk durchsucht und ist dann in eine Zone gewechselt, die ihm nicht erlaubt ist* (`lateral_movement`:
    ein Scan oder ARP-Durchlauf, gefolgt von einer `segmentation_violation` desselben Geräts — siehe
    [Zonen und Richtlinien](segmentation.md)).
  * *Ein Gerät hat Kontakt zu bekannt bösartiger Infrastruktur aufgenommen und zeigt weitere Anzeichen einer Kompromittierung.*
  * *Ein Gerät, das sich gerade erst verbunden hat, hat das Netzwerk sofort untersucht oder sich als Netzwerkgerät ausgegeben.*
  * *Mehrere zuverlässig online befindliche Geräte sind gleichzeitig verstummt.*

  Eine Warnung kann ein Schritt mehrerer davon sein (ein Scan gehört zu vieren): Seit 4.10.1 wird jedes Muster für
  sich beurteilt, mit seiner eigenen Zeitgrenze, und eine Warnung zählt nur als ein Schritt.

  Jedes hat seine eigene Prioritätslogik (unten); der Titel auf der Seite Vorfälle ist genau die Beschreibung in Klartext
  oben — nichts zu entschlüsseln.
* **Eine einzelne Warnung hohen Schweregrads**, bei einer Art von Warnung, die ernst genug ist, dass sie nie eine
  zweite Warnung braucht, um ihren eigenen Vorfall zu rechtfertigen (Kontakt mit einer bekanntermaßen bösartigen
  Adresse, ein Rogue-DHCP-Server, ein ARP-Konflikt am Gateway …). Das gilt auch, wenn dasselbe Gerät schon ein
  früheres, nicht zusammenhängendes Anzeichen hatte, das noch auf ein zweites wartete (4.10.1): Der Vorfall enthält
  dann beide.
* **Mehrere nicht zusammenhängende Arten von Warnungen zum selben Gerät, kurz hintereinander** — auch wenn keine davon einzeln
  zu einem der obigen benannten Muster passt, sind zwei oder mehr wirklich verschiedene Arten von Warnungen zu einem Gerät in kurzer Zeit für sich
  einen Blick wert, daher eröffnet DENIS dafür einen schlichten Vorfall „zusammengehörige Warnungen“.

Zwei Arten von Warnungen eröffnen nie einen Vorfall und treten nie einem bei (4.11.0): die eines [stillen
Ziels](quiet-targets.md), deren Absenderadresse gefälscht sein kann, und [`bittorrent_use`](detection-rules.md), eine
Hausregel. Ein berührtes stilles Ziel wird neben dem Vorfall gezeigt.

Ein Vorfall nimmt weiter passende Warnungen auf (und kann von einem niederrangigen Muster zu einem höheren eskalieren), solange
sie eintreffen; er wächst nicht mehr, wenn eine Weile nichts Neues hinzugekommen ist. Kommt eine neue Warnung zu einem Vorfall, den
jemand schon bestätigt oder behoben hatte, geht der Vorfall von selbst auf **Offen** zurück und sagt warum; die neue Warnung
ist ebenfalls offen, und die geschlossenen Warnungen bleiben geschlossen.

## Einen Vorfall bearbeiten: bestätigen, abschließen, wieder öffnen

Ein Vorfall hat drei Zustände, oben auf seiner Detailseite als Leiste angezeigt, mit wer jeden Schritt wann gemacht hat:

| Zustand | Bedeutung | Wie man hineingelangt |
|---|---|---|
| **Offen** | niemand hat ihn übernommen | DENIS hat ihn eröffnet, eine neue Warnung kam hinzu oder eine Person hat ihn wieder geöffnet |
| **Bestätigt** | jemand kümmert sich darum | **Vorfall bestätigen** (keine Begründung nötig) |
| **Behoben** | eine Entscheidung wurde getroffen | **Abschließen…**: Sie wählen *Behoben*, *Fehlalarm* oder *Erwartetes Verhalten* (erforderlich) und können eine Notiz hinzufügen |

Die Knöpfe sagen genau, was sie tun werden, denn derselbe Satz wird im Verlauf festgehalten: *Abschließen…* öffnet
mit „12 offene Warnungen werden mit dieser Entscheidung geschlossen; 3 bereits geschlossene behalten ihre eigene“. Die Regeln:

* **Eine Entscheidung wirkt auf die Warnungen des Vorfalls und nirgendwo sonst.** Bestätigen schließt seine noch offenen Warnungen als
  gesehen (ohne Begründung); Abschließen gibt ihnen Ihre Einstufung, auch den, die dieser Vorfall beim bloßen
  Bestätigen geschlossen hat. Es ändert nie einen Befund, eine Arbeitsaufgabe oder einen anderen Vorfall.
* **Die frühere eigene Entscheidung einer Person wird nicht überschrieben.** Eine Warnung, die jemand schon mit eigener Begründung geschlossen hat, behält
  sie; der Dialog zählt diese („3 bereits geschlossene behalten ihre eigene“).
* **Alles ist protokolliert.** Jeder Schritt ist eine Zeile in einem nur anfügbaren Verlauf — wer, wann, von was auf was, die
  Begründung, Ihre Notiz und bei einer Warnung, dass sie *über Vorfall #12* geschlossen wurde — unter **Entscheidungen** im
  Vorfall und unter **Verlauf** in jeder seiner Warnungen (vor 4.6.0 auch dort **Entscheidungen**) angezeigt, im Audit-Protokoll gespeichert (`incident.ack`, `incident.resolve`, `incident.reopen`)
  und, wenn Sie den Strom Vorfälle eingeschaltet haben, wird jede Vorfallsentscheidung auch an Ihr SIEM gesendet. Eine Notiz ist Freitext und
  wird immer als Text angezeigt.
* **Fehler sind billig rückgängig zu machen.** **Wieder öffnen** setzt den Vorfall mit einem Klick auf offen zurück (eine Notiz ist optional) und hinterlässt
  eine Zeile; die Warnungen, die er geschlossen hatte, bleiben geschlossen, denn das war ihre Entscheidung. Das Zurücknehmen der Bestätigung einer einzelnen Warnung funktioniert
  genauso: Die frühere Entscheidung bleibt im Verlauf.
* **Ein Status, den diese Version nicht kennt, bleibt unverändert.** Ein Vorfall, den eine neuere Version von DENIS geschrieben hat (zum Beispiel nach einem
  Downgrade), mit einem anderen Status als den drei oben, nimmt keine Aktion an: Bestätigen, Abschließen und Wiederöffnen
  antworten, dass der Status unbekannt ist und dass DENIS auf die Version aktualisiert werden sollte, die ihn geschrieben hat, und eine neue Warnung,
  die hinzukommt, öffnet ihn nicht wieder.

Die Vorfallsliste filtert *Offen*, *Bestätigt*, *Behoben* oder *Alle*; die Zahl in der Seitenleiste zählt nur offene Vorfälle auf
*Jetzt handeln* oder *Heute untersuchen*. Das Bestätigen oder Abschließen eines Vorfalls entfernt seine Warnungen nicht aus dem Verlauf der
Seite Warnungen: Sie sind einfach bestätigt, mit dem genannten Vorfall.

## Zugehörige Befunde

Ein Vorfall ist ein Fall, den jemand bearbeitet; ein [Befund](detection-rules.md#befunde-bestehende-probleme-mit-behebung) ist ein
stehender Zustand, der wahr bleibt, bis seine Ursache behoben ist. Sie sind verknüpft, nie zusammengeführt: **Das Schließen eines Vorfalls schließt nie
einen Befund, und das Beheben eines Befunds schließt nie einen Vorfall.**

Die Verknüpfungen werden beim Ansehen aus den Geräten ermittelt, um die es im Vorfall geht (das Gerät hinter jeder Warnung, nicht das
Gerät, an dem für eine Warnung gehandelt wurde):

* **Zugehörige Befunde** des Vorfalls listet die offenen Befunde zu diesen Geräten (mit ihrem Status des akzeptierten Risikos und ihrer
  Arbeitsaufgabe, falls vorhanden) und die, die seit Beginn des Vorfalls behoben wurden („seit 2 Oct nicht mehr vorhanden“): ein Anstoß,
  den Vorfall noch einmal anzusehen, mehr nicht. Ein Befund, der erst nach der letzten Warnung des Vorfalls auftrat, wird aufgeführt
  und sagt das.
* **Behebung verfolgen…** neben einem Befund erzeugt eine [Arbeitsaufgabe](operations.md#eine-behebung-verfolgen-arbeitsaufgaben), die sich merkt, dass sie
  aus diesem Vorfall verfolgt wurde („Aus Vorfall #12“), was die Antwort auf „was haben Sie deswegen getan“ ist.
* Wenn Sie einen Vorfall abschließen, während einige zugehörige Befunde ohne Arbeitsaufgabe offen sind, sagt der Dialog das und bietet
  **Behebung verfolgen…** an; er hält Sie nie auf.
* In der anderen Richtung zeigt ein Befund auf der Seite **Befunde** oder im Panel eines Geräts **In Vorfall #12 gesehen** für
  jeden Vorfall, in dem dieses Gerät vorkam, der noch offen ist oder in den letzten 30 Tagen aktiv war.

Sie sehen immer nur Verknüpfungen zwischen Dingen, die Sie lesen dürfen: Ein Vorfall eines Standorts, den Sie nicht lesen dürfen, wird nie neben einem
Befund aufgeführt, und ein Gerät eines solchen Standorts erscheint nie in den Befunden eines Vorfalls.

## Priorität: was zuerst zu tun ist

Jeder Vorfall bekommt eine von vier Prioritäten, als farbige Marke angezeigt, aus zwei Dingen, die DENIS schon darüber weiß:
**Zuversicht** (wie sicher die Mustererkennung ist — hoch/mittel/niedrig) und **Auswirkung** (was auf dem Spiel steht — ganz oben das ganze
Netzwerk oder ein physischer/industrieller Prozess, dann ein kritisches, erhöhtes, normales oder unwichtiges
Gerät). Die Kombination ergibt:

| | Priorität | Bedeutung |
|---|---|---|
| 🔴 | **Jetzt handeln** | hohe Zuversicht und ernste Folgen (oder eines der beiden ins Extrem getrieben) — das vor allem anderen ansehen |
| 🟠 | **Heute untersuchen** | noch Aufmerksamkeit am selben Tag wert, aber kein Notfall |
| 🟡 | **Prüfen** | einen Blick wert, wenn Sie dazu kommen |
| ⚪ | **Kann warten** | geringe Zuversicht und geringe Folgen — wahrscheinlich Rauschen, aber festgehalten, falls doch nicht |

Seit 4.10.1 ist die Auswirkung die höchste des Geräts, das es getan hat, **und des Geräts, dem es angetan wurde**: Ein
Laptop, der auf eine Steuerung auf Purdue-Ebene 1 schreibt, ist *Jetzt handeln*, obwohl der Laptop selbst wenig zählt.
Ein Vorfall von vor 4.10.1 wird neu eingestuft, wenn die nächste Warnung zu ihm kommt.

Die Vorfallsliste sortiert zuerst nach Priorität, sodass *Jetzt handeln* und *Heute untersuchen* immer oben stehen, unabhängig davon,
wann sie eingingen; die Zahl in der Seitenleiste bei **Vorfälle** zählt nur diese beiden. Klicken Sie auf einen Vorfall für das Gesamtbild: ein
Zeitverlauf aller zugehörigen Warnungen in der Reihenfolge, welche Geräte beteiligt sind, und dieselben Faktoren für Bewertung, Zuversicht und Auswirkung
in einem Satz ausformuliert.

## Folgen mit KI bewerten

Ist ein KI-Anbieter konfiguriert und **Einstellungen → KI-Funktionen → Vorfallsfolgen** eingeschaltet, bekommt die Detailseite eines Vorfalls
einen Knopf **Folgen mit KI bewerten**: Beim Klick sendet er die eigenen Warnungen des Vorfalls (Arten, Bewertungen, Gründe,
Alter) und die beteiligten Geräte (Typ, Kritikalität, Purdue-Ebene und Zone — nie Besitzer, Seriennummer, Tags oder ein
anderes von Ihnen eingegebenes Inventardetail) an den von Ihnen gewählten Anbieter und zeigt zurück, was realistisch passieren könnte, wenn er
ignoriert wird, harmlose Erklärungen, die ihn unbedenklich machen würden, und die eine Tatsache, die es so oder so entscheiden
würde. Dies ist eine zweite, deutlich gekennzeichnete Meinung neben der regelbasierten Priorität von DENIS — nie ein Ersatz
dafür und nie das, was eine Benachrichtigung steuert. Weisen die Einschätzung der KI und die eigene Priorität von DENIS in verschiedene Richtungen, sagt
die Antwort das ausdrücklich, statt die beiden nebeneinander stehen zu lassen. Kommt nach dem Schreiben einer Bewertung eine neuere Warnung zum Vorfall,
wird sie als veraltet markiert, mit dem Angebot, erneut zu fragen. Das Bestätigen, Abschließen oder Wiederöffnen durch eine Person tut das
nicht (seit 4.5.0: vorher zeigte jeder solche Schritt die Bewertung als veraltet an).

**Einstellungen → KI-Funktionen → Vorfallsfolgen, automatisch** (ohne dass der Knopf oben ebenfalls eingeschaltet ist, sinnlos) schreibt dieselbe
Bewertung im Hintergrund für offene Vorfälle, die schon auf *Jetzt handeln* oder *Heute untersuchen* sind — sobald ein Vorfall
fünf Minuten lang keine neuen Warnungen mehr aufgenommen hat, höchstens einmal je Vorfall und Änderung, begrenzt auf 50 Aufrufe pro Tag
über alle Vorfälle, sodass Sie die Einschätzung der KI beim Öffnen eines ernsten Vorfalls sehen, statt auf einen Klick zu warten.

## Abschalten und Vorfälle nach außen senden

**Einstellungen → Benachrichtigungen → Zusammenhängende Warnungen zu Vorfällen zusammenfassen** (standardmäßig an) ist der eine Schalter für
alles oben: Ihn auszuschalten beendet neue Korrelation sofort — die Warnungen selbst und ihre eigene Zustellung an
Ihre Benachrichtigungskanäle bleiben in beiden Fällen völlig unberührt; bestehende Vorfälle bleiben, wie sie sind.

Jeder Benachrichtigungskanal (Slack, Teams, E-Mail, PagerDuty, …) wählt in seiner eigenen Einstellung **Zustellung** zwischen
*Jede Warnung einzeln* (Standard) und *Zusammenhängende Warnungen zu Vorfällen zusammenfassen*: Letztere sendet eine Nachricht in dem
Moment, in dem ein Vorfall eröffnet wird oder eskaliert, plus jede Warnung, die keinem beitrat — nie eine Wiederholung für jede Warnung, die schon
in einen bereits gemeldeten Vorfall aufgenommen wurde. Seit 4.5.0 sendet er auch eine Nachricht, wenn eine neue Warnung einen
Vorfall wieder öffnet, den eine Person behoben hatte (unter der eigenen Mindestbewertung des Kanals), sodass diese Warnung nicht stumm bleibt. Ein Vorfall, dessen
neueste Warnung mehr als einen Tag alt ist, wenn DENIS ihn korreliert (Korrelation nach einer Weile wieder eingeschaltet oder ein langer
Stillstand), wird gespeichert, aber nicht gesendet, wie bei der eigenen Grenze des Stroms je Warnung. PagerDuty und ServiceNow aktualisieren bei einer Eskalation denselben Vorfall/dasselbe Ticket,
statt einen neuen zu eröffnen. Die Kanäle selbst siehe [Alarmierung](alerting.md).

Der SIEM-/Protokollexport kennt dieselbe Idee: Schalten Sie den Strom **Vorfälle** ein (Einstellungen → Integrationen), um je Vorfall,
der eröffnet, eskaliert, bestätigt, behoben oder wieder geöffnet wird, einen Datensatz zu senden (mit seinem Status und, bei einem behobenen, wie er endete),
neben oder statt dem Strom einzelner Warnungen — siehe [Export](export.md).

## API

`GET /api/incidents` listet sie (nach Standort gefiltert wie alles andere; seitenweise mit `?limit=`); `GET
/api/incidents/{id}` liefert einen mit seinem vollständigen Zeitverlauf und seinen zugehörigen Befunden; `POST
/api/incidents/{id}/ack`, `/resolve` (mit erforderlichem `reason`) und `/reopen` treffen die Entscheidungen oben; `GET
/api/incidents/{id}/log` und `GET /api/events/{id}/log` lesen den Verlauf. Der Verlauf hat seine eigene Aufbewahrung
(standardmäßig 3 Jahre, Administratoren können sie unter *Einstellungen → Daten → Datenaufbewahrung* ändern oder für
immer behalten) und überlebt die Warnungen und Vorfälle: Jede Zeile einer Warnung hält Art, Schweregrad, Bewertung,
Gerät und Standort der Warnung fest, sodass „wer hat Warnung 123 wann und warum geschlossen“ auch nach ihrem Auslaufen
noch beantwortet werden kann. `PUT /api/incidents/settings` schaltet den obigen Gruppierungsschalter um. Siehe die
[API-Referenz](api.md).

## Details aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen standen. Die Konsole zeigt eine kurze Fassung hinter dem kleinen (i)-Knopf nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* DENIS korreliert zusammengehörige Warnungen im Hintergrund zu Vorfällen mit benannten Mustern (die Seite Vorfälle). Das Ausschalten beendet die Korrelation sofort; die Warnungen und ihre eigene Zustellung bleiben in beiden Fällen unberührt.

<!-- source-sha256: e497632b508c65a80282db3a404fd34bcd0a0408807d8e9c6ee03da769435532 -->
