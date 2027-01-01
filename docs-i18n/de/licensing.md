# Lizenzierung

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/licensing.md).*

Die Community-Edition wird als vorgefertigte, signierte Binärdateien unter der DENIS Community License verteilt.
Die vollständigen Bedingungen stehen in `LICENSE` im Stammverzeichnis des Repositorys; diese Seite ist eine Zusammenfassung und
ersetzt nicht das Lesen.

## Community-Edition

Kostenlos für **persönliche oder andere nicht kommerzielle Zwecke**, auf einer einzigen Installation,
die **bis zu 100 Geräte** überwacht. Das deckt ein Heimnetzwerk ab oder das Ausprobieren von DENIS.

## Erprobung durch eine Organisation

Ein Unternehmen, eine gemeinnützige Organisation, eine Behörde oder eine andere Organisation darf die Community-Edition **kostenlos
30 Tage lang, gerechnet ab der ersten Installation**, verwenden, um DENIS zu erproben und vorzuführen, auf bis zu 100 Geräten. Der Zeitraum
beginnt nicht neu, wenn DENIS auf einer anderen Maschine erneut installiert wird. Er ist zur Erprobung gedacht, nicht um Ihren Betrieb
mit DENIS zu führen: Stellen Sie nach den 30 Tagen die Nutzung ein oder erwerben Sie eine kommerzielle Lizenz. DENIS schaltet sich nach 30
Tagen nicht selbst ab, und die Lizenzprüfung zählt sie nicht: Die Bedingung steht in der Lizenz (`LICENSE`, Klausel 2A).

## Kommerzielle Nutzung

Über die obige Erprobung hinaus braucht jede Nutzung durch oder für ein Unternehmen, eine gemeinnützige Organisation, eine Behörde oder eine andere Organisation — unabhängig von
der Geräteanzahl — und jede Installation über der Grenze von 100 Geräten eine **kommerzielle Lizenz**. Wie Sie eine erhalten, steht in
`LICENSE-COMMERCIAL.md` im Stammverzeichnis des Repositorys.

## Stufen

| Edition | Gezählte Geräte |
| --- | --- |
| Community | 100 |
| DENIS 500 | 500 |
| DENIS 5000 | 5.000 |
| DENIS 20000 | 20.000 |
| Darüber | auf Anfrage |

Jede Lizenz kann auch als MSP-Lizenz dienen: Es gibt keine eigene MSP-Edition und keinen eigenen Schalter (siehe
[MSP-Kunden](#von-der-msp-lizenz-abgedeckte-msp-kunden)).

DENIS wird noch nicht verkauft. Kommerzielle Lizenzen werden auf Anfrage einzeln und kostenlos ausgestellt; es gibt keinen
Kauf im Selbstbedienungsweg. Support wird nicht als Dienstleistung angeboten. Bei Interesse melden Sie sich über das Kontaktformular unter
<https://usedenis.com/evaluation/>.

## Wie Geräte gezählt werden

Ein **Gerät** ist ein physisches Gerät, nicht eine Hardwareadresse: Die Zeilen, die DENIS zu einer Identität zusammengeführt hat, zählen einmal
(siehe die Identitätsgruppen unter Netzwerk). Ein Gerät **zählt, solange es aktiv ist**: innerhalb der letzten **30 Tage** gesehen. Eine
Lizenz kann ein anderes Zeitfenster tragen (`count_window_days`, 7 bis 365); die Konsole zeigt das geltende Fenster.

![Einstellungen, System, Lizenz: die Stufe DENIS 500, die in den letzten 30 Tagen aktiven Geräte und wie viele bekannt sind](../../docs/img/settings-license.png)

* Solange die aktiven Geräte in die Grenze passen, bleibt die Geräteliste **vollständig**: Geräte, die eine Weile nicht gesehen wurden,
  sind auch aufgeführt, sie zählen nur nicht.
* Oberhalb der Grenze wird die Liste (und ihre CSV, der druckbare Bericht, das Software-Inventar und die anderen darauf aufbauenden Listen)
  auf die Grenze gekürzt. Die behaltenen Geräte werden jedes Mal auf dieselbe Weise gewählt: **aktive zuerst**, dann nach Klasse,
  **Server, dann OT/ICS-Geräte, dann Laptops und Desktops, dann Telefone und Tablets, dann alles andere** (Drucker,
  IoT, Kameras, Geräte unbekannten Typs) und **Netzwerkinfrastruktur zuletzt** (Switches, Access Points, Router,
  Firewalls: Sie zählen, werden aber als erste aus der Liste gelassen); dann die niedrigste ID. Die Menge ändert sich nicht
  von Stunde zu Stunde; ein Gerät verlässt sie erst, wenn es nicht mehr aktiv ist oder ein wichtigeres auftaucht. Stellen Sie den
  Typ eines Geräts in seinen Details ein, wenn DENIS falsch geraten hat.
* **Erkennung, Warnungen und Schutz hören nie auf.** Jedes Gerät wird überwacht, ob es aufgeführt ist oder nicht.

Ein Banner zeigt die Zahlen („Es werden 100 von 140 Geräten angezeigt. 120 waren in den letzten 30 Tagen aktiv ...“), und einmal wird eine
Warnung niedrigen Schweregrads ausgelöst, wenn die Grenze erstmals überschritten wird.

## Was sich ohne Lizenz ändert

Nichts wird verkrüppelt. Erkennung, Warnungen und alles, was Sie schützt, funktioniert genau
gleich, auf jedem Gerät, das DENIS findet. Begrenzt ist die **durchsuchbare Liste**: Jenseits der Grenze von 100 Geräten
zeigt die Seite Geräte (samt CSV und druckbarem Bericht) 100 Geräte, wie oben beschrieben gewählt, sodass es immer
dieselben sind, nicht jedes Mal andere 100. Ein Banner erklärt mit den Zahlen den Grund, wann immer
Sie über der Grenze sind oder eine Lizenzdatei nicht verifiziert werden kann (abgelaufen, bearbeitet oder für einen
anderen Build ausgestellt).

## Eine Lizenz installieren

Eine Lizenz ist eine kleine signierte Textdatei: die Lizenz, ihre Signatur und, ab 4.11.0, eine zweite,
Post-Quanten-Signatur (SLH-DSA-SHA2-128s) in der dritten Zeile. Eine Datei mit zwei Zeilen bleibt gültig. Die erste
Signatur entscheidet: Ist die dritte Zeile da und lässt sich nicht verifizieren, sagt DENIS das, und die Lizenz zählt
trotzdem. DENIS vor 4.11.0 liest nur die ersten zwei Zeilen, und seine Konsole lehnt einen längeren Text ab: Fügen Sie
dort nur diese zwei ein. Der einfachste Weg: **Einstellungen → System → Lizenz** (ein
Administrator), den ganzen Inhalt der Datei einfügen und speichern — sie wird sofort verifiziert, kein Neustart nötig, und
wenn sie nicht verifiziert wird, sagt die Seite warum. Das sollten die meisten Installationen verwenden.

Alternativ funktioniert eine Datei auf der Festplatte genauso und wirkt beim Start:

```bash
denis serve --db denis.db --license-file /path/to/license.key
# or, for the full discovery/detection mode:
denis run --license-file /path/to/license.key
```

`DENIS_LICENSE_FILE` funktioniert genauso als Umgebungsvariable. Eine in
Einstellungen → System → Lizenz eingefügte Lizenz hat immer Vorrang vor `--license-file`, wenn beide vorhanden sind. Seit 4.5 wird eine eingefügte
Lizenz, die verifiziert wird, aber nicht in Kraft ist (nach ihrer Kulanzzeit abgelaufen oder für eine andere Installation ausgestellt),
mit dem Grund abgelehnt und nichts geändert, sodass das Einfügen einer alten Datei eine gültige nicht mehr ersetzen kann.

Die Laufzeit einer Lizenz zählt ab dem ersten Mal, an dem diese Installation sie verifiziert hat (ihr Aktivierungszeitpunkt, in der
Datenbank gespeichert). Seit 4.5 wird dieser Zeitpunkt nur einmal geschrieben: Ein Moment, in dem die Datenbank nicht gelesen werden kann (ein ausgelasteter Speicher,
ein Failover), oder ein gespeicherter Wert, der nicht gelesen werden kann, startet die Laufzeit nicht mehr neu.

Die Lizenz gehört auf die oberste Installation, die eine Konsole hat: Ihre eigene Instanz, wenn Sie
ein einzelnes Unternehmen sind, oder den Master des MSP, wenn Sie ein MSP sind. Agenten, die an einen Master berichten, brauchen nie
eine eigene Lizenz; die Grenze und die Bedingungen gelten für die Installation als Ganzes, nicht je Agent. Ein Kunde, der
seinen eigenen Master betreibt und mit einem MSP verknüpft ist, ist durch die Lizenz des MSP abgedeckt (unten).

Die Gültigkeit einer Lizenz wird **ab dem ersten Verifizieren auf dieser Installation** gezählt, nicht ab dem
Tag ihrer Ausstellung.

**Eine Lizenz wird für eine Installation ausgestellt.** Einstellungen → System → Lizenz zeigt die ID dieser Installation (eine
zufällige Kennung, die sie einmal erzeugt hat; sie ändert sich nie und ist kein Geheimnis). Senden Sie sie mit Ihrer Bestellung,
und die Lizenz, die Sie erhalten, funktioniert nur auf dieser Installation — auf einen anderen Server kopiert, wird sie
dort abgelehnt, und dieser Server bleibt bei der Community-Edition. Dafür wird nichts online gesendet:
Sie geben die ID selbst weiter, sodass es vollständig ohne Netzanbindung (air-gapped) funktioniert. Die ID wird in der Datenbank von DENIS gespeichert, sodass
das Zurückspielen einer Sicherung auf einen Ersatzserver sie behält (und damit die Lizenz). Lizenzen, die vor der Einführung der
Installations-IDs ausgestellt wurden, sind an keine gebunden und funktionieren weiter genau wie zuvor.

Der Ablauf wird gegen eine Lizenzuhr beurteilt, die nie rückwärts läuft: Das Zurückstellen der Systemuhr
verlängert eine Lizenz nicht. Kleine Korrekturen (NTP und Ähnliches, bis zu 10 Minuten) werden toleriert.

**Wenn die Uhr des Servers vorspringt** um mehr als 31 Tage (4.10.1), kann das Datum einfach falsch sein, zum Beispiel
nach einer leeren Uhrenbatterie. DENIS übernimmt die neue Zeit dann nicht von selbst: Die Lizenz wird weiter nach der
Zeit beurteilt, die DENIS gezählt hat, sodass ein Start im Jahr 2030 eine gültige Lizenz nicht ablaufen lässt. Die
neue Zeit wird übernommen, wenn eines davon sie bestätigt:

* **Ein Zeitserver**, der dieselbe Zeit nennt wie der Server (höchstens 10 Minuten Unterschied). Er wird über NTP
  (UDP-Port 123) gefragt und nur, solange die Zeit in Zweifel steht, höchstens einmal pro Stunde;
  `time.cloudflare.com`, sofern Sie im Feld keinen anderen eintragen, etwa Ihren eigenen. Ein leeres Feld fragt
  keinen. Mit `--passive-only` wird er nie gefragt (auch nicht mit `--no-capture` und nicht im OT-Profil ohne
  `--active`), und nur dort, wo die Richtlinie für ausgehende Verbindungen es erlaubt. NTP-Antworten sind nicht
  signiert; die Antwort wird nur für die Lizenz benutzt und ändert die Uhr des Servers nicht.
* **Ein Administrator.** Einstellungen, System, Lizenz zeigt beide Zeiten und fragt, ob die Zeit des Servers stimmt.
  Die Antwort braucht das Passwort des Administrators und wird ins Audit-Protokoll geschrieben.

Wird stattdessen die Uhr berichtigt, bleibt von dem Sprung nichts zurück.

Eine bestätigte Zeit wird festgehalten, und die Lizenzzeit geht nie hinter sie zurück. Wurde eine falsche Zeit
bestätigt, wird eine neue Lizenz gebraucht: Ihre Tage zählen ab ihrer Installation. Eine Installation, deren
Lizenzzeit ein falsches Datum schon vor 4.10.1 vorgerückt hatte, wird einmal berichtigt, wenn ein Zeitserver die
jetzige Zeit bestätigt; ohne Zeitserver braucht sie eine neue Lizenz. Auch bei einem Server, der wirklich mehr als 31
Tage ausgeschaltet war, wird gefragt; bis jemand antwortet, zählen diese Tage nicht zulasten der Lizenz.

**Geräte werden über die ganze Installation gezählt**: alles, was diese Konsole hält (ihre eigenen Geräte, die jedes
Agenten und die Standorte, die von einem anderen DENIS mit `denis run --report-to` hineingeleitet werden) und jeder Mandant innerhalb der
Installation (unten).

## Von der MSP-Lizenz abgedeckte MSP-Kunden

Der eigene Master eines Kunden, der **mit einem MSP verknüpft** ist (unter Einstellungen, MSP gekoppelt), braucht **keine eigene
Lizenz**, solange die Lizenz des MSP gültig ist. Er wird unter Einstellungen, Lizenz als **Lizenziert über <MSP>** angezeigt.

* **So funktioniert es.** Alle 15 Minuten teilt der Master des Kunden seinem MSP über die bereits authentifizierte und gepinnte
  Verbindung mit, wie viele Geräte aktiv sind (eine Zahl: keine Gerätedaten gehen mit), und erhält eine kurze **signierte Erklärung**
  zurück, dass er abgedeckt ist. Die Erklärung ist mit dem Verbindungsschlüssel des MSP signiert, den der Kunde beim Koppeln gepinnt hat, und trägt
  den eigenen frischen Zufallswert des Kunden, sodass eine alte Antwort nicht wieder eingespielt werden kann. Sie gilt **14 Tage** nach dem letzten
  erfolgreichen Austausch, gemessen an der Lizenzuhr des Kunden: Ist die Verbindung unterbrochen, bleibt die Konsole zwei Wochen lang
  abgedeckt und zeigt nach einem Tag Funkstille ein Banner. Die Abdeckung funktioniert weiter, wenn der Kunde Trennen drückt
  (das unterbricht die Verwaltung, nicht die Lizenzierung). Nichts braucht eine Netzverbindung zum Hersteller, sodass auch Installationen ohne Netzanbindung (air-gapped) funktionieren.
* **Der Hersteller bestätigt den MSP (4.10.1).** Die eigene Signatur des MSP sagt nur, dass der MSP den Kunden
  abdeckt. Ein **mit 4.10.1 oder neuer installierter** Kunde braucht zusätzlich ein Zertifikat, das der Hersteller für
  den Verbindungsschlüssel des MSP signiert hat, mit demselben Schlüssel, mit dem jede Lizenz signiert wird. Es kommt
  mit der Antwort des MSP, also geht auch hier nichts online. Ohne es (oder nach seinem Datum) hat der Kunde den
  30-Tage-Testzeitraum unten, und Einstellungen, Lizenz sagt, man solle den MSP fragen. Eine Installation von vor
  4.10.1 behält ihre Abdeckung ohne das Zertifikat und zeigt nur, dass der MSP nicht bestätigt ist. **Der MSP** führt
  auf seinem Master `denis msp coverage` aus, sendet den angezeigten Verbindungsschlüssel an den Hersteller und
  speichert die zurückkommende Datei mit `denis msp coverage --set <file>`. Nach `denis msp key rotate` bleiben schon
  bestätigte Kunden bestätigt; ab dann gekoppelte Kunden brauchen ein Zertifikat für den neuen Schlüssel. Erneuern Sie
  es mit der Lizenz.
* **Was der MSP zählt.** Der Master des MSP addiert seine eigenen aktiven Geräte, die von seinen abgedeckten Kunden gemeldeten
  aktiven Geräte und die seiner Mandanten gegen seine Grenze. Ein Kunde mit einer **eigenen gültigen Lizenz** verwendet diese und
  wird nicht im Pool gezählt. Spiegelt der Kunde außerdem seine Geräte mit `--report-to`, wird die größere der gemeldeten
  Zahl und der eigenen Zählung des Spiegels verwendet, und die gespiegelten Zeilen gehören nicht zur eigenen Liste des MSP.
* **Über der Pool-Grenze** wird nur die eigene Liste des MSP-Masters gekürzt (nie unter 100 Geräte); **Kunden sind nicht
  betroffen**, und niemand zahlt für einen anderen. Der MSP sieht ein Banner mit den Zahlen. Unter Operator, Kunden zeigt jeder
  Kunde seine gemeldeten aktiven Geräte und ob er abgedeckt ist, eine eigene Lizenz hat oder nicht abgedeckt ist (nur Zahlen).
* **Der Kunde** sieht nur seine eigene Zahl, nie die Gesamtzahl des Pools oder andere Kunden.
* Ein MSP mit der Community-Edition kann keine Kunden abdecken: Es ist eine kommerzielle Lizenz nötig.
* Endet die Lizenz des MSP (nach ihrer Kulanzzeit), erfährt es der Kunde beim nächsten Austausch und folgt dem Weg unten.

### Einen MSP verlassen oder die Abdeckung verlieren

Wenn der Kunde die Verknüpfung löst, der MSP ihn entfernt, die Lizenz des MSP endet oder 14 Tage ohne Kontakt vergehen, wird die Konsole
sofort zu einer Community-Edition, mit einer **30-tägigen Testzeit**: Die Geräteliste wird während der Testzeit nicht gekürzt, und ein
Banner zählt die Tage herunter. Nach der Testzeit wird die Liste auf 100 begrenzt (aktive zuerst, wie oben); die Erkennung läuft weiter,
Ihre Daten bleiben erhalten, und Sie können jederzeit Ihre eigene Lizenz einfügen. Die Testzeit wird **einmal je Installation je
365 Tage** gewährt (auch wenn der zweite Verlust der Abdeckung vor dem ersten datiert ist; die Testzeit und ihr Eintrag werden zusammen
gespeichert, 4.5). Sie ist getrennt von der 30-tägigen Erprobung, die bei der ersten Installation beginnt.

## Mandanten innerhalb einer Installation

Die Geräte aller Mandanten einer Installation (`denis tenant add`) werden **mit denen der Standardkonsole summiert** gegen
die eine Lizenz der Installation, also die Lizenz, die in der Standardkonsole eingefügt oder mit `--license-file` angegeben wurde.
Mandantenkonsolen werden mit „In der Lizenz dieser Installation enthalten.“ angezeigt und nie gekürzt; nur die eigene Liste der
Standardkonsole wird gekürzt, wenn die Summe über der Grenze liegt (nie unter 100 Geräte). Ohne kommerzielle
Lizenz behält eine Mandantenkonsole das Community-Verhalten.

## Ablauf und eine Kulanzzeit von 7 Tagen

Nichts ändert sich plötzlich. Einstellungen → System → Lizenz zeigt immer, wann die aktuelle Lizenz abläuft und,
sobald es näher rückt, wie viele Tage noch bleiben:

* **30 Tage vor Ablauf**: Alles bleibt genau wie lizenziert. Ein Banner erscheint oben in der
  Konsole, und einmal wird eine Warnung niedrigen Schweregrads ausgelöst (nicht jeden Tag wiederholt), sodass es nicht
  übersehen wird, auch wenn zufällig niemand die Einstellungen öffnet.
* **Nach dem Ablauf**: Noch wird nichts ausgeblendet. Es beginnt eine **Kulanzzeit von 7 Tagen**, in der
  die Lizenz weiter voll funktioniert — bewusst großzügig, damit eine laufende Verlängerung (eine
  Rechnung in Bearbeitung, eine noch nicht neu installierte Datei) nie mitten in den Geschäftszeiten eine
  Überraschung verursacht. Eine Warnung höheren Schweregrads markiert den Beginn der Kulanzzeit.
* **Wenn auch die Kulanzzeit vergangen ist**, fällt die Installation auf die Community-Edition zurück (die
  Grenze von 100 Geräten und alles oben Beschriebene), bis wieder eine gültige Lizenz installiert ist.

<!-- source-sha256: d67a42e593cca8379b9d124077919120092f73979f66cc28b33584b55290aee4 -->
