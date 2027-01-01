# Zonen und Richtlinien

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/segmentation.md).*

DENIS beobachtet und warnt; es ändert Ihr Netzwerk nicht. **Zonen und Richtlinien beschreiben, wie Ihr
Netzwerk aufgeteilt sein soll. DENIS prüft den Datenverkehr, den es sehen kann, dagegen und sagt Ihnen, wenn
etwas eine Grenze überschreitet. Es blockiert diesen Datenverkehr nicht** — siehe [Sicherheit](security.md) dazu, was
DENIS mit dem Netzwerk selbst tun kann und was nicht. „Richtlinie“ bedeutet hier *wogegen DENIS den Datenverkehr
prüft*, nie eine Regel, die DENIS dem Netzwerk auferlegt.

Dies ist die Sichtbarkeits- und Verifikationshälfte der Segmentierung: was die Zonen sind, welche Wege
zwischen ihnen existieren, welche Wege genehmigt sind und welcher beobachtete Datenverkehr die Genehmigung verletzt. Der
Reiter **Zonen** der Konsole (Administratoren legen an und bearbeiten; jeder mit Konsolenzugriff darf ansehen) ist, wo
das liegt, zwischen *Netzwerk* und *OT*.

## Zonen: jedes Gerät und jede Adresse gehört zu genau einer

Eine **Zone** ist eine benannte Gruppe von Endpunkten, die an einer Netzwerkgrenze gleich behandelt werden sollen — eine
IEC-62443-Zone, ein VLAN voller Kameras, „Büro“, „Server“, „Gäste-WLAN“, „Zelle Linie 1“.
Die Mitgliedschaft wird durch **Selektoren** definiert, nicht durch eine gespeicherte Mitgliederliste, sodass eine neue Kamera mit dem
Tag `cctv` oder eine neue Adresse in `10.0.20.0/24` ihrer Zone beitritt, ohne dass jemand die Zone bearbeitet:

| Selektor | trifft auf |
|---|---|
| `device` | ein bestimmtes Gerät |
| `tag` | ein Gerät, dessen Register-Tags ihn enthalten |
| `meta_zone` | ein Gerät, dessen Registerfeld „Zone / Zelle“ ihm entspricht |
| `purdue` | ein Gerät, dessen Purdue-Ebene im Register ihr entspricht |
| `site` | jedes Gerät an diesem Standort |
| `type` | der wirksame Typ des Geräts |
| `cidr` | ein Gerät, dessen aktuelle IPv4-Adresse im Netzwerk liegt, oder eine bloße Adress-Gegenstelle darin; ein IPv6-Netzwerk (`2001:db8:5::/48`) ordnet nur IPv6-Adress-Gegenstellen zu |

Eine Zone hat außerdem eine **Ausnahme**-Liste in denselben Selektorformen: „10.0.20.0/24 außer dem Drucker“.

Jedes Gerät und jede Adress-Gegenstelle gehört zu **genau einer** Zone, sodass das Bild eine
Aufteilung bleibt statt eines überlappenden Durcheinanders: Ein Gerät mit ausdrücklicher `device`-Festlegung gewinnt direkt;
sonst gewinnt die erste Zone (in Anzeigereihenfolge) mit einem passenden Selektor und ohne passende
Ausnahme; ein Gerät, auf das nichts passt, landet in der Pseudo-Zone **Ohne Zone**. Eine Adresse, die kein
bekanntes Gerät ist, passt zur ersten Zone mit einem `cidr`-Selektor, der sie enthält, sonst zur Pseudo-Zone
**Internet** (öffentlich) oder **Andere private Netzwerke** (privat) — IPv6-Gegenstellen eingeschlossen, wenn IPv6-Datenflüsse
eingeschaltet sind: Unique-local-Adressen (`fc00::/7`) sind privat, globale öffentlich. Der eigene Host von DENIS wird wie
jedes Gerät zugeordnet, aber nie beurteilt (unten). Der Zonen-Editor zeigt Überschneidungen, statt sie zu verbieten
(„14 Geräte passen zu dieser Zone und einer früheren; sie werden in *Server* eingeordnet“), denn sie zu verbieten
würde eine CIDR-basierte und eine tag-basierte Zone unmöglich nebeneinander nutzbar machen.

Jede Zone trägt außerdem:

* **Vertrauen** (`untrusted` / `internal` / `restricted`) — nur Kontext für Anzeige und Bewertung;
* **eingehenden/ausgehenden Standard** (`observe`, der Standard, oder `deny`) — siehe „Datenverkehr beurteilen“ unten;
* eine **Ebene** (optional, zum Ordnen, z. B. nach Purdue) — nur Anzeige, nie beurteilt;
* **Notizen**, freier Text.

Beim Upgrade werden keine Zonen automatisch angelegt — nicht aus den vorhandenen freien `zone`-
Werten des Registers, nicht aus Purdue-Ebenen; ein Administrator fügt jede Zone hinzu. Starthilfen, die aus diesen Werten einen
geprüften Entwurf bauen würden, gibt es noch nicht. Das Registerfeld „Zone / Zelle“ bleibt unverändert
und behält seine jetzige Bezeichnung; das Gerätepanel zeigt die *ermittelte* Segmentierungszone separat
(„Segmentierungszone: *CCTV*, über Tag `cctv`“), sodass die beiden nie verwechselt werden.

## Richtlinien: Zonenrichtlinien, Positivlisten und Ihre IT- und OT-Regeln

Eine **Richtlinie** ist eine von vier Arten, alle in derselben Tabelle gespeichert, mit Revisionen bei optimistischer Nebenläufigkeit
und einem nur anhängenden Verlauf (sodass „Richtlinie 17 in Revision 3“ ein dauerhaftes Zitat ist und jede Bearbeitung
oder Wiederherstellung aus ihrem Verlauf zurückgenommen werden kann; eine Löschung mit *Rückgängig* in der Meldung,
die darauf folgt, 4.11.0, oder später mit `POST /api/zones/{id}/restore` oder `/api/policies/{id}/restore`. Eine
wiederhergestellte Richtlinie benachrichtigt nur, bis Sie ihre Reaktion erneut festlegen). Seit 4.5 kann eine Zone
nicht gelöscht werden, solange eine Richtlinie sie nennt, ob eingeschaltet
oder nicht (409):

* **`zone_rule`** — „Datenverkehr von Zone A nach Zone B ist erlaubt / verboten“, optional nur für aufgeführte
  Dienste (Protokoll und Ports; `tcp` oder `udp` ohne Ports deckt auch die Industrieprotokolle auf diesem
  Transport ab). `any` ist auf einer Seite erlaubt. `bidirectional: true` deckt beide
  Richtungen mit einer Regel ab.
* **`allow_list`** — „diese Geräte sprechen **nur** mit diesen Gegenstellen und Diensten“: der Fall
  Kameras-zum-Rekorder, und was das [Einfrieren des Verhaltens eines
  Geräts](#das-beobachtete-verhalten-eines-geräts-einfrieren) erzeugt. Gegenstellen können ein Gerät, Typ, Tag, CIDR,
  eine Zone (auch eine
  Pseudo-Zone), `public`, `private` oder `any` sein; jeder Eintrag kann auch eine **Rolle** verlangen (das Subjekt
  hat die Verbindung geöffnet, die Gegenstelle, oder eines von beiden), nur geprüft, wenn die Richtung der Kante
  bestätigt ist.
* **`it_watch` / `ot_watch`** — Ihre bestehenden IT- und OT-Regeln, **wortgleich übernommen**
  mit byteweise demselben Abgleich, Grenzen von je 30 auf 500 angehoben. Sie beurteilen weiterhin nur,
  was sie immer beurteilt haben: einen Datenfluss (lokales Gerät zu einer Adresse **außerhalb** der Netzwerke, die DENIS
  überwacht) bei `it_watch`, ein dekodiertes industrielles Gespräch bei `ot_watch`. Sie werden auf der
  Seite *Regeln* genau wie zuvor bearbeitet. Die Ansicht **Richtlinien** des Reiters Zonen führt sie ebenfalls auf, schreibgeschützt, jede
  mit einem Chip „IT-Regel“ oder „OT-Regel“, dem, wonach sie sucht und wen sie betrifft, und einer
  Schaltfläche **Unter „Regeln“ bearbeiten**, die die Seite Regeln bei dieser Regel öffnet; die Seite Regeln verlinkt zurück
  (**Zonenrichtlinien**), sodass alles, was zu Datenverkehr warnen kann, in einer Liste steht. Siehe [Erkennungsregeln › Ihre eigenen IT-Regeln](detection-rules.md#it_watch-ihre-it-regeln-braucht---flows),
  warum eine IT-Regel nicht die Lösung für „diese zwei Geräte sollen nur miteinander sprechen“ ist, sobald beide
  in von DENIS überwachten Netzwerken sind — eine `zone_rule` oder `allow_list` ist es.

Eine IT- oder OT-Regel und eine Zonenrichtlinie überschneiden sich nur in einem engen Fall: „diese Art von Gerät darf nicht mit jener
Art von Ort sprechen“. Eine IT-Regel (Kameras zum Internet) und eine `zone_rule` (CCTV nach Internet: deny) können
beide existieren und beide feuern; sie lösen verschiedene Warnungen aus (`it_watch`, `segmentation_violation`) mit eigenen
Sperrzeiten. Eine eigene Regel heißt „sag mir, wenn das passiert“ über einen Datenfluss oder einen Befehl; eine Zonenrichtlinie heißt
„dieser Weg ist (nicht) genehmigt“ über die Wege, die DENIS gesehen hat, kann im Modus `record` ausprobiert werden und wird nach
Revision zitiert. Eine Warnung für bestimmte Geräte stummzuschalten ist ein Drittes, eine **Ausnahme**, auf der Seite
Regeln. Die Auswahl für „welche Geräte“ ist auf beiden Seiten dieselbe: ein Gerät, ein Typ, ein Tag, ein Netzwerk und
(bei Zonen und Ihren Regeln) eine Purdue-Ebene, das Registerfeld „Zone / Zelle“ oder ein Standort.

<a id="a-zone-as-a-watchs-subject"></a>
### Eine Zone als Subjekt einer Regel

Eine IT- oder OT-Regel darf in ihren Gerätelisten eine **Zone** nennen (bei einer IT-Regel *für diese Geräte* und *nie für*,
bei einer OT-Regel *Ziele* und *erlaubte Absender*; nie eine Ausnahme). Sie wird als `{"kind": "zone", "value": "z:<id>"}`
gespeichert und bedeutet genau, was die Zone bedeutet: die Geräte, die in sie aufgelöst werden (die erste passende Zone nach Position, eine Geräte-Festlegung zuerst). Wissenswert, bevor Sie es nutzen:

* **Die Regel folgt der Zone.** Das Bearbeiten der Zone, das Bearbeiten einer anderen Zone, die ihr Geräte wegnimmt
  (die erste passende Zone gewinnt), oder das Verschieben eines Geräts (Tag, Registerfeld, Purdue-Ebene, Adresse)
  ändert, welche Geräte die Regel erfasst, ohne Bearbeitung der Regel. Die eigenen Attribute des Geräts werden beim
  Abgleich gelesen wie bei jedem anderen Regelsubjekt; die Zonendefinitionen sind die, die die Segmentierungs-Engine
  bei ihrem letzten Neuladen übersetzt hat (innerhalb von Sekunden nach einer Zonenbearbeitung). Auch der
  Live-Detektor baut seine Zonen einmal pro Minute neu auf, sodass ein Gerät, dessen Tag, Typ oder Adresse sich
  geändert hat, oder ein neues Gerät im Netzwerk einer Zone, innerhalb einer Minute in seiner neuen Zone beurteilt
  wird (bis dahin wird das, was ein neues Gerät tut, von keiner Richtlinie beurteilt); ein fehlschlagendes Neuladen
  (die Datenbank war kurz nicht erreichbar) wird 5 Sekunden später erneut versucht.
* **Beobachtete Zuordnungen zählen.** Ein Gerät, das nur durch seine Adresse (`cidr`) oder durch einen erkannten Typ in einer Zone ist, wird
  wie jedes andere erfasst; die Vorschau meldet, wie viele nur so in der Zone sind, da ein Gerät diese selbst ändern kann.
* **IT-Regeln sehen nur Verkehr nach außen.** Eine Zone in einer IT-Regel bedeutet den Datenverkehr dieser Geräte zu Adressen
  außerhalb der Netzwerke, die DENIS überwacht. Die Karte, das Formular und die Richtlinienliste sind mit *nur Verkehr nach außen* beschriftet.
  OT-Regeln sehen dekodierte industrielle Gespräche zwischen Geräten, Ost-West eingeschlossen.
* **Eine fehlende Zone setzt die Regel aus.** Eine Regel, die eine nicht existierende Zone nennt (gelöscht, noch keine Zonen übersetzt
  oder nach einem Import nicht gefunden), passt auf nichts und wird auf der Seite Regeln als ausgesetzt angezeigt; sie wird nie
  ausgeweitet. Die Konsole lehnt das Löschen einer Zone ab, der eine Regel folgt (`409`, mit Nennung der Regeln), und ein *neues* Zonen-Subjekt
  muss beim Speichern eine existierende Zone nennen. Zonen können nicht deaktiviert werden; nur eingebaute Orte (Ohne Zone, Internet, Andere
  private Netzwerke) können nicht genannt werden.
* **Die Zonenseite sagt, wer ihr folgt.** Die Zonenliste, der Zonen-Editor und sein Verlauf nennen die Regeln, die der Zone folgen,
  und nach dem Bearbeiten, Löschen oder Wiederherstellen einer Zone meldet die Konsole, wie viele Geräte jede gefolgte Zone
  gewonnen oder verloren hat (auch im Audit-Protokoll vermerkt, `watches_following`), weil das Verschieben eines Geräts aus einer Zone es in
  eine andere bringen kann.
* **Warum es passte, später.** Eine Regelwarnung hat keine Richtlinienrevision, deshalb hält eine, die über eine Zone passte, in ihren Details die Zonen-ID, den Namen und die Revision, wie das Gerät zugeordnet war, und den Segmentierungs-Schnappschuss fest (`zone_subject`); der
  Inhalt der Revision steht im Verlauf der Zone.
* **Export und Import.** `GET /api/rules/export` schreibt jedes Zonen-Subjekt mit dem Zonennamen in `note`. Der Import einer
  Datei, deren Zonen-ID hier unter anderem Namen existiert, wird abgelehnt (Zonen-IDs unterscheiden sich zwischen Installationen), ebenso eine, die
  eine nicht existierende Zone nennt. Ein älteres DENIS lehnt die neue Art beim Import mit „unknown subject kind“ ab. Wird DENIS
  mit einer solchen gespeicherten Regel herabgestuft, behandelt die ältere Version ein Zonen-Subjekt als auf kein Gerät passend: Eine Regel, deren Liste *für diese Geräte*
  oder *Ziele* nur Zonen nennt, passt dann auf nichts, aber eine Zone in einer Liste *nie für* oder *erlaubte Absender* schließt niemanden
  aus, sodass diese Regel bei mehr warnen würde. Entfernen Sie Zonen-Subjekte vor dem Herabstufen.

Eine `zone_rule` oder `allow_list` hat einen **Modus**: `alert` (Standard, sobald von Hand gespeichert) oder `record`.
Im Modus `record` werden dieselben Verstöße mit Schweregrad `info` gespeichert — sichtbar in Ereignissen und in der
eigenen Verstoßzahl der Richtlinie — und nie als Warnung ausgelöst oder irgendwohin gesendet. So wird eine Richtlinie
ausprobiert, bevor sie jemanden alarmieren kann. Eine Richtlinie im Modus `record` steht nie vor einer anderen
(4.10.1): Verstößt dieselbe Verbindung auch gegen eine Richtlinie im Modus `alert` oder gegen einen Grenzstandard,
löst diese ihre Warnung aus, und was nur aufgezeichnet wird, verbraucht nicht die Warnungen des Clients für die
Stunde.

Grenzen (die Ihre Regeln zuvor hatten, angehoben, nicht entfernt): 500 `it_watch`, 500 `ot_watch`,
1000 `zone_rule`, 500 `allow_list` (jede bis zu 200 Einträge), 64 Zonen.

## Datenverkehr beurteilen: `segmentation_violation`

DENIS beurteilt jede **Kante**, die es beobachtet — Ost-West-Datensätze (lokal ↔ lokal, standardmäßig aus, braucht
Datenflusserfassung), Datenflüsse (lokal ↔ außen) und dekodierte industrielle Gespräche — live gegen die aktuellen
Zonen und Richtlinien, im Detektor, wo jede ohnehin beobachtet wird. Das ist eine Verallgemeinerung
der Form der bestehenden Regel `ot_purdue_skip` (paarbasiert, ohne Lernen, feste Sperrzeit), liest aber
*Zonen*, nicht nur Purdue-Ebenen, und jede Kantenquelle, nicht nur dekodierten industriellen
Datenverkehr.

Für eine Kante mit Client-Seite C und Server-Seite S:

1. **Prüfung der Positivliste.** Für jede aktivierte `allow_list`, die C oder S als Subjekt nennt: Passt nichts in
   ihrer `allowed`-Liste zum Datenverkehr aus Sicht dieses Subjekts, ist das ein Verstoß.
2. **Zonenprüfung** (nur wenn C und S in verschiedene Zonen aufgelöst werden):
   * eine aktivierte **deny**-`zone_rule`, die Paar und Dienst abdeckt, gewinnt direkt (vor jeder
     Erlaubnis geprüft, sodass ein ausdrückliches Verbot nie von einer breiteren Erlaubnis überstimmt wird);
   * sonst gibt eine aktivierte **allow**-`zone_rule`, die es abdeckt, den Datenverkehr frei;
   * sonst, wenn der **eingehende Standard** der Zielzone oder der **ausgehende
     Standard** der Quellzone `deny` ist, ist der Übergang ein Verstoß („eine Zonengrenze, die nichts erlaubt“);
   * sonst ist der Übergang einfach *ungeprüft* — beschrieben, ohne Warnung.
   * Ist die Richtung der Kante nicht bestätigt (ein Datenfluss oder ein vermuteter Port-Treffer), werden beide Richtungen
     geprüft, und **ein Verstoß wird nur ausgelöst, wenn beide das sagen** — im Zweifel
     für den Datenverkehr, sodass eine vermutete Richtung nie einen erlaubten Weg umgekehrt zu
     „Zone X erreichte Zone Y“ macht.
3. Datenverkehr innerhalb einer Zone wird nie auf Zonenebene beurteilt (eine `allow_list` kann ihn trotzdem abdecken). Der eigene
   Datenverkehr von DENIS und aus der Baseline vorbelegte Kanten ohne echte Beobachtung dahinter werden nie beurteilt.

Jeder Verstoß trägt eine feste, dokumentierte Punktzahl: **+70** bei ausdrücklichem Verbot, **+(die eigene
Punktzahl der Richtlinie, standardmäßig 60)** bei einem Treffer außerhalb der Positivliste, **+55** bei einem Grenzstandard ohne Erlaubnis;
**+15** mehr bei einem dekodierten Schreib-/Steuerbefehl, **+10**, wenn die Zone der Gegenseite als
*restricted* eingestuft ist, **+10**, wenn die Zone der nahen Seite als *untrusted* eingestuft ist. Die Warnung nennt die Geräte,
die Zonen (mit der Zuordnung jeder Seite — durch Tag/Typ usw. behauptet oder nur aus einer
Adresse beobachtet), die Richtlinie und ihre Revision und die Sicherheit der Richtung, im selben Abschnitt
*Segmentierung* des Warnungsdialogs.

Rauschdämpfung: eine Sperrzeit von `segmentation_cooldown_hours` (Standard 6) je (Client, Gegenstelle, Protokoll,
Port, Ursache); jeder frische Verstoß desselben Clients und derselben Ursache in einem Erfassungsstapel wird zu **einer**
Warnung („und N weitere“); nach sechs Warnungen für einen Client in einer Stunde werden weitere in dieser Stunde nur mit
`info` gespeichert. `segmentation_violation` fügt sich in das bestehende Vorfallsmuster `ot_intrusion` ein und
bildet zusammen mit einem Netzwerkscan (`lan_scan`/`lan_sweep`) auf demselben Gerät einen eigenen
Vorfall **`lateral_movement`** — siehe [Vorfälle](incidents.md).

`ot_purdue_skip` bleibt genau wie es ist. Sobald Zonen auf Purdue-Ebenen existieren (die Purdue-Starthilfe), kann ein
ebenenübergreifendes OT-Gespräch beide Regeln auslösen — das ist erwartet, kein Fehler, und `ot_purdue_skip`
kann auf der Seite Regeln ausgeschaltet werden, wenn es für einen Standort überflüssig wird.

## Sicherheitsmodell

* **Das Beurteilen von Datenverkehr, das Auslösen von Warnungen und das Auflösen der Zonenmitgliedschaft sind automatisch** — sie sind
  Beobachtung, derselbe Maßstab, den DENIS überall sonst anlegt.
* **Anlegen, Bearbeiten, Löschen oder Wiederherstellen einer Zone oder Richtlinie ist immer ein Administrator**, über
  die Konsole, mit Vorschau vor dem Speichern und Versionierung danach (`revision`, 409 bei veralteter Bearbeitung,
  Verlauf und Wiederherstellung). Keine erneute Passworteingabe — dies ändert, was DENIS *sagt*, nicht das Netzwerk,
  derselbe Maßstab wie bei `PUT /api/rules`.
* **DENIS lernt nie selbst eine Richtlinie.** Nichts befördert beobachteten Datenverkehr von selbst zu „erlaubt“;
  nur das Speichern durch eine Person legt eine Richtlinie an oder weitet sie aus.
* **Standardmäßig blockiert oder ändert hier nichts etwas im Netzwerk.** Keine Zone, Richtlinie oder kein Verstoß
  bewirkt von selbst eine Sperre: Sperren macht ein Administrator, eine nach der anderen, über die
  unter [Durchsetzungs-Konnektoren](#durchsetzungs-konnektoren) beschriebenen Konnektoren. Was die
  Zonen und Richtlinien darin einspeisen, ist nur ein *Vorschlag* (der nächste Punkt). Die einzige Ausnahme ist die
  automatische Durchsetzung durch Regeln (Stufe (b), experimentell, standardmäßig aus): Sobald ein Administrator
  sie einschaltet und eine Richtlinie dafür markiert, kann diese Richtlinie ein Gerät, das sie wiederholt
  verletzt, blockieren oder in Quarantäne setzen (siehe [Durchsetzung, Automatisierung](enforcement.md#automatisierung)).
* **Wenn diese Richtlinie zutrifft** (4.2, [Regelaktionen](enforcement.md#regelaktionen)). Eine gespeicherte Zonenrichtlinie oder Positivliste
  hat die Wahl in ihrem Formular: *Nur benachrichtigen* (Standard), *Eine Reaktion vorbereiten, die ich freigebe* oder *Automatisch
  reagieren* (experimentell). Mit „vorbereiten“ zählt DENIS, wie oft ein Gerät die Richtlinie wiederholt verletzt, und bereitet, sobald es
  das wiederholt getan hat (standardmäßig in 3 getrennten Minuten im Abstand von mindestens 10 Minuten innerhalb eines Tages), eine
  Reaktion vor: das Gerät, die Reaktion (Gerät sperren oder Quarantäne), wie lange und den Konnektor im Weg des
  Geräts. Sie wartet auf Sie unter „Wartet auf Ihre Freigabe“ (Netzwerk → Reaktion, die Seite Warnungen, das Panel des Geräts und
  die Glocke). **Prüfen ...** öffnet nur den Plandialog, ausgefüllt; nichts wird gesperrt, bis Sie Ihre Begründung schreiben und
  mit Ihrem Passwort bestätigen, genau wie bei jeder anderen Aktion. Eine daraus gemachte Sperre schließt sie. Reaktionen werden nur
  vorbereitet, solange die Durchsetzung eingeschaltet ist und ein Konnektor oder Switch am Gerät handeln könnte; nie für DENIS
  selbst, das Gateway, Netzwerkgeräte und Server, Industriegeräte, ein Gerät mit offenem Adresskonflikt oder
  auf der Hands-off-Liste, nicht solange DENIS am Gerät handelt, und nicht für ein Gerät, das eine Ausnahme der Segmentierungsregel
  erfasst (das Gerät oder das erreichte Gerät), noch solange diese Regel als Probelauf läuft (4.5: auch ihre Warnung wird nicht ausgelöst), und ein unter dem eigenen *Warnen erst ab Wert*
  der Regel bewerteter Verstoß zählt nicht dazu. Sie schließen sich nach 3 Tagen ohne neuen
  Verstoß von selbst. Nur eine aktivierte Richtlinie im Modus `alert` (nicht `record`) bereitet eine vor. Die Schwellen werden
  unter der Einstellung `nac_prompts` gespeichert, und `GET /api/nac/prompts` zeigt die geltenden Werte. Die 4.1-Einstellung „Sperren von Geräten,
  die dies verletzen, anbieten“ (`offer_block`) wird als „vorbereiten“ gelesen.

  *Verifiziert vs. nicht verifiziert:* Das Zählen, die Schranken, die Konnektorwahl und die Speicherung sind durch Tests mit
  von Hand gebauten Verstößen und simulierten Konnektoren abgedeckt und laufen auf SQLite und PostgreSQL; in einem echten
  Netzwerk wurde noch nichts gesehen.

## Die Zonenmatrix

Die Standardansicht des Reiters Zonen: Ein Hintergrundjob alle 5 Minuten durchsucht `edges`, beurteilt jede Zeile mit
demselben `segmentation::judge`, den der Live-Detektor verwendet, und gruppiert das Ergebnis nach Zonenpaar. Eine Zelle zeigt
*Verstoß* (rot), *ungeprüft* (bernsteinfarben), *erlaubt* oder *verweigert, nichts beobachtet* (grün — die zweite ist
die Zelle für den Compliance-Nachweis: Eine Sperrregel oder ein Grenzstandard deckt das Paar ab, und im gewählten
Zeitfenster ist nichts übergegangen), *nichts beobachtet* (leer — keine Regel, kein Verkehr) oder **nicht abgedeckt** (grau schraffiert).

**Nicht abgedeckt ist der eine Zustand, den man sorgfältig lesen sollte.** Lokal-zu-lokal-Verkehr außer dekodierten
industriellen Protokollen ist nur sichtbar, wo die Ost-West-Erfassung eingeschaltet ist (Einstellungen → Erfassung →
Netzwerkschnittstelle; standardmäßig aus). Ein Zonenpaar am selben Standort, dessen einzig mögliche Belege
Ost-West-Verkehr sind
und dessen Standort sie nicht eingeschaltet hat, zeigt *nicht abgedeckt* — nie *nichts beobachtet* und nie *verweigert,
nichts beobachtet* —, weil DENIS tatsächlich keine Belege in die eine oder andere Richtung hat. Die Kopfzeile der Matrix sagt das in
klaren Worten, wann immer ein Standort nicht abgedeckt ist. Ein Zeitraum gilt nur dann als abgedeckt, wenn dieser Verkehr
über den ganzen Zeitraum aufgezeichnet wurde: Eine ausgeschaltete Erfassung, oder ein DENIS oder ein Agent, das bzw. der länger als einen Tag nicht lief, lässt ihn
neu beginnen, und ein längerer Zeitraum zeigt *nicht abgedeckt*, bis genug Tage vergangen sind. Ein zonenübergreifendes Paar, das nie über ein Gerätepaar am selben Standort
beobachtet werden könnte (kein Standort hat Mitglieder in beiden Zonen), unterliegt dieser Schranke nicht: Es
zeigt seinen gewöhnlichen Zustand, da nie etwas zu verbergen war.

Ein Klick auf eine Zelle öffnet eine Schublade mit den Gerätepaaren und Diensten dahinter (neueste zuerst,
nach Standort beschränkt wie die anderen Beziehungsabfragen eines Betrachters) und Schaltflächen *Erlauben…*/*Verweigern…*,
die das Formular der Zonenrichtlinie mit diesem Paar und dieser Entscheidung vorausgefüllt öffnen — dasselbe geprüfte Formular, durch das jede
andere Zonenrichtlinie geht, nie automatisch angewendet. Der eigene Abschnitt
*Segmentierung* einer Warnung `segmentation_violation` (Zonen, Ursache, Richtlinie, Sicherheit der Richtung) hat dieselbe Schaltfläche
*Dies erlauben…*, aus den gespeicherten Belegen der Warnung vorausgefüllt.

Die Wahl des Zeitfensters (1/7/30 Tage) und die oben beschriebene Überlegung zu Abdeckung und Compliance gelten für
die volle Matrix und die Schublade einer Zelle gleichermaßen.

Seit 4.5 behält jede Zelle die **zuletzt gesehenen** Kanten (bis 200) und von den Verstößen und den ungeprüften Kanten
jeweils die eigenen neuesten 200, seit 4.11.0 für jedes Standortpaar einzeln, sodass der Zustand einer Zelle in jedem
Fenster, und für jemanden, der nur einen Standort liest, der ist, den der ganze Scan liefert: Eine alte Kante mit
niedriger Nummer,
die heute noch aktiv ist, wird nie von neueren Zeilen verdrängt. Die Antwort trägt `truncated: true`, wenn der Scan an
seiner Grenze (2.000.000 Kanten) stoppte und ältere Kanten nicht angesehen wurden.

## Das beobachtete Verhalten eines Geräts einfrieren

Der Block Segmentierung des Gerätefensters (Abschnitt Netzwerk) hat *Verhalten dieses Geräts einfrieren…* (Administratoren). Es
liest die eigenen `edges` dieses Geräts der letzten 1-30 Tage (standardmäßig 14) und macht daraus einen
prüfbaren `allow_list`-Entwurf: einen Kandidateneintrag je (Gegenstelle, Protokoll, Port, Rolle) mit eigenen
Belegen (erstmals/zuletzt gesehen, Erfassungsfenster, Sicherheit der Richtung, welche Quellen ihn speisten). Ein Kandidat,
der nur in einem Erfassungsfenster gesehen wurde, ist standardmäßig nicht angehakt („einmal gesehen — oft Rauschen oder ein Einzelfall“), und
mehr als fünf verschiedene öffentliche Adressen mit gemeinsamem Protokoll/Port werden zu einem Eintrag „jede öffentliche
Adresse“ zusammengefasst (ein rotierender Dienst, damit die Liste prüfbar bleibt). **Das Berechnen eines Entwurfs schreibt
nichts.** Er wird zur Prüfung angezeigt — jeder Eintrag kann an- oder abgehakt, Name, Modus, Punktzahl und
Sperrzeit bearbeitet werden — und wird erst zu einer echten Richtlinie, wenn ein Administrator ihn über *Speichern* an dasselbe
`POST /api/policies` sendet, durch das jede handgeschriebene Richtlinie geht. Er wird standardmäßig im Modus `record` gespeichert:
Verstöße werden gespeichert und angezeigt, nie benachrichtigt, bis ein Administrator ihn auf `alert` umstellt.

Ein Standort mit ausgeschalteter Ost-West-Erfassung bekommt im Entwurf eine Warnung: Die eingefrorene Liste enthält nur
Verkehr zu externen Adressen und dekodierte industrielle Gespräche und würde den lokalen Geräteverkehr beanstanden,
sobald die Ost-West-Erfassung eingeschaltet wird.

„Jeden {type} an diesem Standort einfrieren“ (der eigene Typfilter der Geräteliste, derselbe Dialog) löst jedes
passende Gerät auf — ohne den DENIS-Host selbst und ausgemusterte/verlorene Geräte — und nennt jedes
ausdrücklich als `device`-Subjekt (das heutige Selektor-Vokabular hat keinen einzelnen Selektor „Typ UND Standort“,
deshalb wird eine begrenzte Gruppe bestimmter Geräte durch eine ausdrückliche Liste ausgedrückt). Abgelehnt,
nicht stillschweigend gekürzt, ab mehr als 50 passenden Geräten („freeze a smaller group, or write a zone policy
instead“) oder mehr als 200 verschiedenen Gegenstellen/Diensten über die Gruppe.

## Durchsetzungs-Konnektoren

Unter *Einstellungen → Reaktionsrichtlinie* erlaubt ein Administrator DENIS, ein Gerät zu blockieren. Das ist von Zonen und Richtlinien getrennt:
Keine Richtlinie blockiert von selbst etwas. Alles ist aus, bis jemand es einschaltet, und jede Sperre ist die
Entscheidung eines Administrators, für ein Gerät nach dem anderen.

* **Der Schalter.** *Administratoren erlauben, Geräte aus DENIS zu blockieren* ist standardmäßig aus. Ausschalten stoppt neue Sperren
  sofort und macht keine rückgängig. Dieselbe Seite legt die höchste Zahl an Sperren pro Stunde fest (standardmäßig 10, höchstens 100, alle
  Administratoren zusammen). Schalter und Obergrenze gelten für Switch-Ports und jeden Konnektor unten.
* **Wer und wie.** Nur ein angemeldeter Administrator (nie ein API-Token, nie `--insecure-no-auth`). Eine Sperre beginnt mit einem
  **Probelauf**, der zeigt, was geschähe, und jede Warnung oder Ablehnung, dann braucht sie eine **Begründung** (3 bis 200 Zeichen)
  und erneut das **Passwort** des Administrators. Die Passwortprüfung zählt gegen die [Anmeldegrenzen
  des Kontos](security.md#anmeldegrenzen-und-sperren). Jede Sperre wird protokolliert (`nac.<connector>.block…`), in einem Journal geführt und
  auf den Benachrichtigungskanälen gemeldet.
* **Aufheben** ist immer möglich: Es wird **nicht** vom Schalter oder der Stundenobergrenze gestoppt und nie von den
  Schutzregeln unten abgelehnt. Sperren, die DENIS gemacht und nicht rückgängig gemacht hat, stehen unter *Derzeit von DENIS blockiert* mit einer
  Schaltfläche **Aufheben** und im Panel des Geräts. Eine Sperre eines inzwischen entfernten oder pausierten Konnektors bleibt
  aufgeführt, ohne die Schaltfläche. Eine über die alte Anfrage *Blockieren…* eines Konnektors gemachte Sperre (bis 4.6) wird seit
  4.9.0 nicht von DENIS aufgehoben (das alte *Entsperren…* antwortet `410 retired`): Heben Sie sie am Gerät auf und schließen Sie den Datensatz dann mit
  *Von Hand gelöst …* ([Durchsetzung](enforcement.md)).
* **Die Konnektoren.** Alle zweiundzwanzig Arten im Code sind angeschlossen: Switch-Ports über SNMP, FortiGate, Palo
  Alto, Check Point, Juniper SRX, Cisco ASA, Cisco FTD über FDM und über FMC, SonicWall, WatchGuard, OPNsense,
  MikroTik RouterOS (eine Adressliste und zwei Drop-Regeln in der Forward-Kette über die REST-API), NSX-T, UniFi, TP-Link Omada, Meraki, Cisco Catalyst 9800, AWS, Azure,
  Hyper-V, Proxmox und RADIUS Disconnect. Jede hat eine Einrichtungsseite in `docs/nac/` (unter *Hinweise zur
  Einrichtung* des Konnektors genannt). Firewalls blockieren eine Adresse, indem sie eine Gruppe oder Liste ändern,
  die Ihnen gehört; UniFi, Omada und Meraki blockieren eine MAC; AWS, Azure, Hyper-V und Proxmox verschieben eine VM
  in eine Quarantänegruppe oder -firewall; RADIUS und der Catalyst 9800 beenden eine Sitzung. Welche dieser Aktionen als
  *Experimentell* gekennzeichnet sind und die Laborschalter brauchen und welche ohne sie funktionieren, steht je Aktion in der
  [Fähigkeitsmatrix](enforcement.md#fähigkeitsmatrix).
* **Geschützte Listen.** Jeder Konnektor hat eine eigene Liste *Diese ... nie blockieren* (Adressen, MACs, VM-Namen, Instanz-IDs,
  Gäste oder Ziele). Setzen Sie DENIS selbst, das Gateway und Ihre Verwaltungsrechner darauf; für Hyper-V und Proxmox muss sie
  die VM oder den Gast nennen, in dem DENIS läuft.
* **Schutzregeln, die keine Einrichtung brauchen.** Bei jedem Konnektor, der eine Adresse oder MAC annimmt, wird eine Sperre abgelehnt, bevor
  etwas gesendet wird, bei einer Loopback-, unspezifizierten, Broadcast- oder Multicast-Adresse, bei DENIS selbst und beim Gateway und wenn die
  Adressliste, gegen die DENIS prüft, nicht gelesen werden kann. Bei einer Adresse oder MAC, die in einer **offenen Adresskonflikt-Warnung (`arp_conflict`) der letzten 24 Stunden** genannt ist, und seit 4.7.0 auch bei einer Adresse, die **laut Geräteinventar am Standort des Konnektors zwei Geräte jetzt halten**,
  gleich was die Warnungen sagen (eine bestätigte Warnung zählt nicht, das
  Inventar schon). „Jetzt halten“ folgt der Regel von [die Adressen, die ein Gerät jetzt hat](enforcement.md): Der neueste Anspruch
  gewinnt, sodass ein Gerät, das vor Tagen mit der Adresse gesehen wurde, bevor ein anderes sie übernahm, kein zweiter Inhaber ist; zwei Geräte
  zählen nur, wenn beide innerhalb von zwei Minuten voneinander mit ihr gesehen wurden (fünfzehn Minuten bei IPv6). Der Probelauf
  zeigt eine Warnung und ein Kästchen, **Ich verstehe, dass zwei Geräte diese Adresse beanspruchen und die Sperre das falsche treffen kann**, das der Administrator anhaken muss; wenn
  DENIS seine Warnungen oder Geräte nicht lesen kann, wird die Sperre ohne Kästchen abgelehnt. Das Anhaken wird im Audit-Protokoll festgehalten. VM- und
  Instanz-Ziele sind keine Adressen, für sie gilt also nur ihre geschützte Liste.

**Experimentelle Aktionen.** Die Konsole markiert eine Aktion als *Experimentell*, wo sie es ist; was verifiziert wurde, wo und wann, steht in
[Validierung](nac/validation.md). **Laborschalter:** Solange *Experimentelle Konnektoren erlauben (Laborbetrieb)* und *Experimentelle Aktionen erlauben
(Laborbetrieb)* (Einstellungen → Reaktionsrichtlinie, nur Administratoren, protokolliert) aus sind, was bei einer Neuinstallation der Standard ist, lehnt DENIS eine
experimentelle Aktion ab, in der Vorschau und erneut beim Anwenden; Testen, Lesen und Aufheben funktionieren weiter. **Eine Aktion, die nicht
experimentell ist, fragt diese Schalter nicht:** Der Schalter, der jede neue Sperre stoppt, ist *Administratoren erlauben, Geräte aus DENIS zu blockieren*. Eine Installation,
die beim Upgrade schon einen Konnektor hatte, bekommt den Schalter einmal eingeschaltet, mit einem Hinweis in der Konsole und einem
Audit-Eintrag (`nac.lab.auto_enabled`), damit nichts stillschweigend aufhört zu funktionieren; ein Administrator kann ihn ausschalten. Behandeln Sie die erste Sperre über jeden Konnektor als Test an einem Gerät, dessen Verlust Sie verschmerzen können, und heben Sie sie auf, um
den Rückweg zu prüfen.

Das Sicherheitsmodell, die fünf Aktionen, Quarantäne, Laufzeiten, Berechtigungen und die Tabelle, was jeder Konnektor kann,
siehe [Durchsetzung](enforcement.md).

## Wie Zonen und Richtlinien in die Sperren einfließen

Zonen und Richtlinien blockieren von selbst nichts. Sie fließen auf zwei Arten in die Sperren ein:

* **Der einer Person gezeigte Grund.** Der Segmentierungsabschnitt des Gerätepanels (`GET /api/assets/{id}/segmentation`)
  zeigt die Zonenzuordnung eines Geräts, seine offenen Verstöße (jeweils mit der Richtlinie und ihrer Revision) und welche Richtlinien
  von ihm als genehmigter Gegenstelle abhängen, sodass Sie sehen, *warum* eine Sperre durch eine Richtlinie gestützt wäre und ob das Sperren des
  Geräts auch einen genehmigten Fluss unterbrechen würde, der davon abhängt („Kameras → Rekorder“, 15 Geräte).
* **Automatische Durchsetzung durch Regeln** (Stufe (b), experimentell, standardmäßig aus). Eine Richtlinie nimmt nur teil, wenn sie
  aktiviert ist, im Modus `alert`, das Sperren verletzender Geräte anbietet und ein Administrator sie mit seinem Passwort für die
  Automatisierung markiert hat; jede Bearbeitung der Richtlinie löscht diese Markierung. Das Speichern einer Richtlinie macht sie nie von selbst
  durchsetzbar. Ein Gerät kann sich nie allein durch Ändern seiner eigenen Adresse eine Sperre verdienen: DENIS handelt nie an DENIS
  selbst, dem Gateway, industriellen (OT) Geräten oder Netzwerkinfrastruktur, und jede automatische Aktion ist zeitlich
  begrenzt und protokolliert. Siehe [Durchsetzung, Automatisierung](enforcement.md#automatisierung).

<!-- source-sha256: f5497ccf9650d49c9b70fe2d9f50d59279d4cd9e8fa859fde3b53bbaeabb1573 -->
