# MSP-Verwaltung

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/msp-management.md).*

> Die Fernverwaltung des Masters eines Kunden durch seinen MSP ist aus, bis ein Administrator des Kunden mit einem MSP koppelt, und sie ist
> so gebaut, dass der Kunde das Sagen behält. Halten Sie sie auf der niedrigsten Stufe, die die Aufgabe erledigt, und lesen Sie
> [Was ein MSP nie tun kann](#was-ein-msp-nie-tun-kann).

Ein MSP (ein Unternehmen, das für andere Netzwerke betreut) betreibt ein Master-DENIS. Jeder seiner Kunden betreibt einen eigenen
Master mit eigenen Agenten in seinen Segmenten und Zonen. Mit der MSP-Verwaltung öffnet ein Techniker des MSP die
Konsole des Kunden aus der Konsole des MSP und arbeitet darin: dieselben Seiten, dieselben Einstellungen, dieselben
Listen, wie der Kunde sie sieht, in der eigenen Version des Kunden.

* **Der Master des Kunden ist die Autorität.** Er entscheidet, was eine Fernanfrage darf, führt sein eigenes Audit-Protokoll und
  kann die Verbindung jederzeit kappen.
* **Der Kunde verbindet sich nach außen.** Der Master des Kunden wählt die Annahmeadresse des MSP an. Beim Kunden lauscht nichts,
  es funktioniert also hinter NAT und Firewalls.
* **Nichts wird verwaltet, bis ein Administrator des Kunden es sagt.** Er fügt einen Kopplungscode ein, den ihm der MSP gegeben hat, vergleicht den
  Schlüssel-Fingerabdruck des MSP, wählt eine Stufe und bestätigt mit seinem Passwort.
* **Ein Kunde, der offline ist, kann nicht geändert werden.** Der MSP sieht weiterhin den Spiegel der Geräte und Warnungen (nur lesend),
  den eine Kopplung einschaltet (4.10.0) oder `--report-to` sendet. Nichts wird eingereiht.

## Für Kunden

![Die Seite MSP-Verwaltung einer Kundenkonsole, gekoppelt auf der Stufe Lesen und Schreiben](../../docs/img/msp-management.png)

### Koppeln

**Mit einer Einladung (4.4).** Ihr MSP schickt Ihnen einen **Link** (oder einen Code, der mit `dml3.` oder `dml2.`
beginnt, oder einen QR-Code des Links) und liest Ihnen am Telefon **vier Wörter** vor. Öffnen Sie den Link in Ihrer
DENIS-Konsole (melden Sie sich zuerst an, falls verlangt: Der Code wird für diesen Browser-Tab behalten): Er führt auf
*Einstellungen, MSP* mit dem bereits eingetragenen Code und zeigt die Zustimmungsseite. **Tippen Sie die vier Wörter**
ein, die Ihnen der MSP vorgelesen hat (die Konsole zeigt keine), prüfen Sie, was er darf (der Vorschlag des MSP ist
ausgefüllt, Sie entscheiden), tippen Sie Ihr Passwort ein und drücken Sie *„<Name des MSP>“ erlauben*. *Jetzt nicht*
vergisst den Code und speichert nichts. Die Wörter sind ein Zufallsgeheimnis, das der MSP für diese eine Einladung
erzeugt hat; sie stehen in keinem Code, Link oder Datensatz. Der Code trägt nur eine Festlegung (Commitment) darauf,
sodass Ihre Konsole prüfen kann, was Sie eingetippt haben: Ein unterwegs geänderter Code (ein anderer MSP-Schlüssel,
ein anderer Link, eine andere Festlegung) kann nicht zu den Wörtern passen, die der echte MSP vorgelesen hat, und ein
durchgesickerter Code kann von niemandem beansprucht werden, der sie nicht gehört hat (der MSP erlaubt fünf
Fehlversuche und widerruft dann die Einladung). Der Link funktioniert **einmal**, **24 Stunden** lang. Ohne Link:
*Start, Ich habe einen Code von meinem MSP*, oder fügen Sie den Code unter *Einstellungen, MSP* ein. Der Code steht im
Fragment des Links (`#join=`), das kein Server, Proxy-Protokoll oder Referer je sieht; die Konsole entfernt es sofort
aus der Adresszeile. Die Einladung enthält nur ein Einmal-Token: Das eigene Relay-Token Ihrer Konsole wird erst
ausgegeben, wenn die Einladung verwendet wird, nicht vorher, und eine verwendete, widerrufene oder abgelaufene
Einladung ist nichts wert. Ein Satz, der nicht passt (falsche Wörter, eine abgelaufene oder verwendete Einladung),
hält an, bevor etwas gespeichert wird. Aus einer Shell: `DENIS_LINK_CODE=<code> denis msp-link connect --phrase "<the
four words, typed>"` (ohne `--phrase` zeigt es nur, von wem der Code stammt, und speichert nichts; bei einer Einladung
genügt der Fingerabdruck allein nicht). Bricht die Verbindung genau in dem Moment ab, in dem die Konsole des MSP die
Einladung annimmt, ist die Einladung dort verbraucht und Ihre Konsole hat nichts gespeichert: Bitten Sie Ihren MSP um
eine neue.

**Die Zustimmungsseite (4.10.0).** Eine Seite, eine Bestätigung, in dieser Reihenfolge:

* **Die Adresse, mit der sich dieses DENIS verbinden wird**, groß (der Host, darunter die vollständige Adresse). Das ist das eine in einem Code,
  das Sie selbst erkennen können: die eigene Domain Ihres MSP. **Der Name**, den sich der Absender gegeben hat, wird klein und in Anführungszeichen gezeigt: Ein
  Code kann jeden Namen tragen, der Name beweist also nichts.
* **Die vier Wörter**, die Ihnen Ihr MSP genannt hat.
* **Was sie tun dürfen**: *Nur lesen*, *Lesen und Schreiben* oder *Vollzugriff*, mit seinem Vorschlag angehakt, darunter der Satz der gewählten
  Stufe, und *Was jede Stufe bedeutet* für alle drei.
* Das **Spiegel**-Kästchen, nicht angehakt (unten).
* *Mehr*: was der MSP mit Regeln tun darf, die er sendet, der lange Fingerabdruck, die Codeversion und der Ablauf.
* *Sie behalten das Sagen* (Ihr Audit-Protokoll, Trennen ist ein Klick), Ihr Passwort, *„<Name>“ erlauben* und *Jetzt nicht*.

Die Wörter werden von diesem DENIS geprüft, wenn Sie *Erlauben* drücken (die Prüfung braucht den Server; ein falsches Wort speichert und sendet
nichts, `words_mismatch`). Nach *Erlauben* sagt die Seite, was die Wörter bewiesen haben (*Die Wörter stimmen: Diese Einladung ist
unverändert, die Adresse eingeschlossen* für einen `dml3.`-Code), und wird zum Statusblock: die Verbindung, der Verbindungsaufbau und die
Spiegelzeile, die innerhalb einer Minute von *startet* zu *sendet* übergeht.

**Eine private CA des MSP (4.10.0).** Verwendet die Adresse Ihres MSP ein Zertifikat seiner eigenen Zertifizierungsstelle, benennt die
Einladung diese CA (ihren SHA-256 und die Adresse der MSP-Konsole, die sie unter `/tls/ca.pem` veröffentlicht). Nachdem die Wörter
gepasst haben, holt dieses DENIS dort das Zertifikat, verwendet es nur, wenn sein SHA-256 genau der im Code ist, vertraut ihm
für die Kopplung und behält es mit der Verbindung für jede spätere Verbindung und den Spiegel. Lässt es sich nicht holen oder passt es
nicht, hält die Kopplung mit `msp_ca_unavailable` an, und nichts wird beansprucht: Derselbe Code funktioniert wieder, sobald Ihr MSP
das behoben hat. Vor 4.10.0 wurde die CA nicht behalten, sodass ein MSP mit privater CA nicht per Einladung gekoppelt werden konnte. Kommt die
Beanspruchung gar nicht durch, nennt die Meldung die wahrscheinlichen Gründe: Der Name lässt sich aus Ihrem Netzwerk nicht auflösen, eine
Firewall oder ein Zertifikat, dem dieses DENIS nicht vertraut (dann setzt Ihr MSP seine CA unter *Adressen für Einladungen* und
erstellt eine neue Einladung).

**Der Spiegel wird mit der Kopplung eingeschaltet (4.10.0).** Die Kopplungsseite hat das Kästchen *Eine Kopie der
Geräteliste und der Warnungen beim MSP aufbewahren (der Spiegel)*, seit 4.10.1 nicht angehakt. Haken Sie es an, sendet
Ihr Master seine Geräte und Warnungen an den MSP, mit dem er gekoppelt ist, über dieselbe Adresse und mit demselben
Token, das die Kopplung gespeichert hat: kein zweites Token, keine Umgebungsdatei, keine Startoption und kein
Neustart. Die erste Kopie (die ganze Geräteliste, wie sie ist, und die **ab dem Moment der Kopplung** ausgelösten
Warnungen; frühere Warnungen werden nicht gesendet, Ihr MSP sieht sie über die Verbindung in Ihrer Konsole) geht
innerhalb einer Minute hinaus. Der Statusblock unter *Einstellungen, MSP* sagt dann *Spiegel: sendet* mit der Zeit der
letzten Kopie, oder warum er nicht sendet (siehe [Der Zustand des Spiegels](#der-zustand-des-spiegels)). Aus einer
Shell nimmt die Kopplung `--mirror on|off` (die Ausgabe sagt welcher; seit 4.10.1 ist der Standard aus, und ein
API-Aufruf ohne das Feld lässt ihn ebenfalls aus). Die Kopie bleibt beim MSP, wenn dieses DENIS offline ist, und auch
nach einem Trennen: Das ist der Sinn des Spiegels und der Grund, warum er eine eigene Zustimmung ist.

**Was die vier Wörter abdecken (4.6.2).** Ein Einladungscode gibt es in zwei Versionen, und die Konsole zeigt vor dem Koppeln unter
*Code* und danach unter *Gekoppelt mit*, welche:

* **`dml3.`** (ab 4.6.2): Die vier Wörter decken **alles im Code außer seinem Einmal-Token** ab: die Adresse, mit der sich Ihr
  Master verbindet, die private CA (ihren SHA-256 und wo sie veröffentlicht ist), Name und Schlüssel des MSP, die Verbindung sowie Ablauf und
  Vorschläge der Einladung. Passen die Wörter, ist die Adresse die, die Ihr MSP in den Code gesetzt hat; ein Code,
  an dem etwas davon geändert wurde, wird mit dem Code `words_mismatch` abgelehnt wie vertippte Wörter, und nichts wird gespeichert oder gesendet.
* **`dml2.`** (4.4 bis 4.6.1 und für einen Kunden, den der MSP als älteres DENIS markiert hat): Die vier Wörter decken den Schlüssel
  des MSP und die Verbindung ab, nicht die Adresse. Die Konsole bittet Sie, die Adresse mit der zu vergleichen, die Ihr MSP vorliest.

Das DENIS Ihres MSP erzeugt einen `dml3.`-Code, es sei denn, Ihr Master hat ein DENIS älter als 4.6.2 gemeldet oder Ihr MSP hat `dml2.` verlangt (4.10.0; vorher bekam ein Kunde, dessen Version nicht bekannt war, `dml2.`). Sobald dieser Master mit
einem MSP über einen `dml3.`-Code gekoppelt hat, wird hier ein älterer Code (`dml2.` oder ein `dml1.`-Kopplungscode)
desselben MSP oder für dieselbe Verbindung abgelehnt (`code_downgrade`), auch nach einem Trennen und nach dem Koppeln
mit einem anderen MSP (dieser Master merkt sich seine letzten 32 solchen Kopplungen), und die Konsole des MSP erzeugt
Ihnen keinen. **Ab 4.11.0 koppelt ein DENIS nur mit einem `dml3.`-Code** (in 4.10.1 galt das für neue Installationen):
Ein älterer Code wird mit `code_too_old` abgelehnt, in der Konsole und aus der Shell. Eine Verbindung, die mit einem
solchen Code hergestellt wurde, funktioniert weiter. **Ebenfalls ab 4.11.0 geht keine neue Verbindung zu einer reinen
`http://`-Adresse** (`msp_link_plain_http`, außer zu dieser Maschine), auch nicht mit `--allow-plain-http`; eine
ältere solche Verbindung funktioniert weiter, und der Zustand bittet Sie, neu zu koppeln. Ein DENIS älter als 4.6.2
kann einen `dml3.`-Code nicht prüfen: Seine Konsole sagt,
der Code sei nicht gültig (oder übernimmt ihn, als Link geöffnet, nicht). Ab 4.6.2 wird ein Code einer neueren
Version, als dieses DENIS kennt, mit *Aktualisieren Sie DENIS, um mit diesem Code zu koppeln* beantwortet
(`newer_code`).

**Mit einem Kopplungscode (`dml1.`; nur auf einem DENIS älter als 4.11.0, das vor 4.10.1 installiert wurde).**

1. Ihr MSP gibt Ihnen einen **Kopplungscode** (er beginnt mit `dml1.`) und nennt Ihnen am Telefon oder persönlich seinen
   **Schlüssel-Fingerabdruck**.
2. Öffnen Sie in Ihrer Konsole **Einstellungen, MSP**, fügen Sie den Code ein und drücken Sie *Code prüfen*. Die Seite zeigt den Namen des MSP,
   seine Adresse und den **aus dem Code gelesenen** Schlüssel-Fingerabdruck.
3. Vergleichen Sie diesen Fingerabdruck mit dem, den Ihnen der MSP genannt hat. Weichen sie ab, brechen Sie ab: Jemand anders hat Ihnen vielleicht den Code geschickt.
4. Wählen Sie die Stufe (siehe unten) und was der MSP mit **Regeln, die er sendet,** tun darf (*Nicht erlaubt*, *Jedes Mal fragen* (Standard) oder *Neue Regeln sofort übernehmen; sie kommen
   ausgeschaltet an*; siehe [Regeln an Kunden senden](#regeln-an-kunden-senden)), haken Sie an, dass die Fingerabdrücke
   identisch sind, tippen Sie Ihr Passwort ein und drücken Sie *Koppeln*.

Der Schlüssel des MSP wird fest gebunden. Von da an muss jede Anfrage damit signiert sein. Das Relay-Token im Code wird
mit dem Geheimschlüssel dieser Installation versiegelt gespeichert und nie wieder angezeigt.

Aus einer Shell, ohne die Konsole: `DENIS_LINK_CODE=<code> denis msp-link connect` gibt den Fingerabdruck aus und speichert
nichts; führen Sie es erneut mit `--fingerprint "<what you compared>"` aus, um zu koppeln (`--level read|configure|full`, `--rule-push off|ask|accept`, `--replace`, um erneut zu
koppeln). Ein laufender Master übernimmt die Verbindung innerhalb von zehn Sekunden (eine in der Konsole gekoppelte sofort).

Eine neue Verbindung startet auf **Lesen und Schreiben** (`configure`). Die Durchsetzungskästchen starten **nicht angehakt**. Die Mitgenehmigung startet **aus**.

### Stufen

Sie wählen, was der MSP darf. Die Rolle, die der MSP einem Techniker auf seiner Seite gibt, kann dies nur einengen, nie erweitern.

| Stufe | Was der MSP darf |
| --- | --- |
| Aus | Nichts. Auch der Spiegel der Geräte und Warnungen (von der Verbindung gesteuert, 4.10.0, oder mit `--report-to` gestartet) stoppt, solange die Stufe Aus ist (4.6.2), und was währenddessen geschieht, wird nie später gesendet. |
| Nur lesen | Alles ansehen, was die Konsole zeigt, außer den Konten, den API- und Agent-Tokens und der Anmelderichtlinie (4.10.1). Optional nur einige Ihrer entfernten Standorte. |
| Lesen und Schreiben (`configure`) | Zusätzlich die Konten und Tokens sehen (nie ein Geheimnis) und Regeln, Richtlinien, Zonen, Integrationen, Warnungen, Vorfälle, Berichte, Aufbewahrung, Benachrichtigungskanäle, die Einstellungen Ihrer Standorte und den Aktualisierungsmodus Ihrer Agenten ändern. Geheimnisse können geschrieben, aber nie gelesen werden. |
| Vollzugriff | Zusätzlich Benutzer verwalten, die keine Administratoren sind, **Administratoren anlegen**, Agenten-Token ausstellen, **diesen Master neu starten und aktualisieren**, **die gespeicherten [Konfigurationsdateien](config-files.md) Ihrer Ausstattung lesen, speichern und löschen, mit den Passwörtern darin** (4.11.0), und, nur für die Aktionen, die Sie anhaken, die Durchsetzung. Jedes davon braucht beim MSP einen Nachweis mit zweitem Faktor aus den letzten 10 Minuten. |

**Durchsetzungskästchen** (Gerät sperren, Verbindung sperren, Quarantäne, Port abschalten, Sitzungen beenden) gibt es
nur bei Vollzugriff, und sie sind aus, bis Sie sie anhaken. Ein MSP mit angehaktem Kästchen kann Geräte und Verkehr
von Ihrem Netzwerk abschneiden. Jede Aktion braucht außerdem einen unter Einstellungen, Reaktionsrichtlinie
eingerichteten Connector. Sie können nur die Aktionen anhaken, die Ihr eigenes Konto ausführen darf (4.10.1,
`enforce_right_required`); ein schon angehaktes Kästchen darf bleiben, und das Entfernen eines Häkchens braucht nichts.
**Standortbeschränkung** (nur bei Nur lesen): Haken Sie die Standorte an, die der MSP sehen darf; der eigene Standort
des Masters ist verborgen, solange eine Beschränkung an ist.

Das Senken der Stufe, das Entfernen aller Häkchen, das Hinzufügen einer Standortbeschränkung oder das Sperren eines Technikers wirkt sofort und braucht
kein Passwort. **Alles, was dem MSP mehr gibt, verlangt in derselben Anfrage das Passwort Ihres Administrators.**

### Was ein MSP nie tun kann

Aus der Ferne, auf keiner Stufe (die Anfrage wird abgelehnt, bevor sie ausgeführt wird, egal was der MSP sendet):

1. Die Verbindung selbst lesen oder ändern: die Stufe, die Kästchen, die Standortbeschränkung, die gesperrten Techniker, die Kopplung, den MSP-Schlüssel.
2. Das Audit-Protokoll lesen oder ändern, seine Aufbewahrung kürzen oder ändern, wohin es gesendet wird.
3. Ihre eigenen Administratoren ändern, deaktivieren oder löschen oder ihre Passwörter, zweiten Faktoren, Passkeys oder Sitzungen zurücksetzen.
   (Das Anlegen eines neuen Administrators ist bei Vollzugriff erlaubt, ist auffällig und kann auf Ihre Genehmigung warten.)
4. Sich als einer Ihrer Benutzer anmelden, jemandes Authenticator oder Passkeys entfernen oder einrichten oder
   API-Token erstellen. Ein Konto, das der MSP bei Vollzugriff anlegt oder dessen temporäres Passwort er zurückgesetzt
   hat, gehört dem MSP nur, solange der MSP bei Vollzugriff verbunden ist: Es wird **abgeschaltet** (nicht gelöscht),
   und seine Sitzungen enden in dem Moment, in dem Sie auf Trennen drücken, die Verbindung zum MSP aufheben oder die
   Stufe senken, und es wird unter Einstellungen, MSP mit „Wieder einschalten“ aufgeführt (dabei wird Ihr Passwort
   verlangt). In einem Fall bleibt es an: wenn es der letzte aktive Administrator der Installation ist, weil DENIS Sie
   nie aus Ihrer eigenen Konsole aussperrt. Trennen, die Stufenänderung und `denis msp-link off` sagen das dann
   (`code` `msp_made_not_all_off`, ein Hinweis hoher Stufe „Vom MSP angelegte Konten sind noch eingeschaltet“); legen Sie einen
   eigenen Administrator an, und DENIS schaltet das Konto innerhalb von fünf Minuten ab. Ein Konto, das Sie selbst
   schon abgeschaltet hatten, als die Verbindung endete, bleibt wie es ist, und es auf der Seite Benutzer wieder
   einzuschalten, ist Ihre Entscheidung. Ab 4.6.2 wird ein Konto, das der MSP wieder einschaltet oder dem er eine
   höhere Rolle gibt, genauso aufgeführt (*switched on*, *Rolle erhöht*), ein neues Zurücksetzen oder Einschalten durch
   den MSP macht ein aufgeführtes Konto wieder zu einem des MSP, und schaltet einer Ihrer Administratoren ein
   aufgeführtes Konto auf der Seite Benutzer ein, ist es Ihres und verlässt die Liste. Ab 4.10.1 kann ein solches
   Konto nicht erweitern, was der MSP darf (die Stufe, die Kästchen, die Kopplung), keine Anfragen des MSP genehmigen
   und anderen keine Konten, Passwörter oder Single Sign-on geben, auch nicht, wenn sich hier jemand damit anmeldet
   (`403`, `code` `msp_made_account`). Ist es Ihr einziger Administrator, übernehmen Sie es auf dem Server: `denis
   user enable NAME`. Wir empfehlen die [Mitgenehmigung](#mitgenehmigung-vier-augen) für jeden Kunden mit Vollzugriff.
5. Die einmalige Anmeldung (Single Sign-on) oder eine Anmelderegel ändern.
6. Das TLS-Zertifikat, die Lausch-Adressen, die erlaubten Hosts, die öffentliche Adresse oder die Erfassungsschnittstellen ändern.
7. Backups herunterladen, hochladen oder wiederherstellen, einen Mandanten exportieren, Daten löschen oder den Demomodus umschalten. Er darf erhöhen, wie viele
   Backups behalten werden, sie aber nie senken (das Senken löscht sofort die ältesten). Ebenso (4.6.2) darf er eine
   Aufbewahrungszeit (*Einstellungen → Datenaufbewahrung*) verlängern, nie verkürzen: Eine kürzere löscht bei der
   nächsten Bereinigung den älteren Verlauf (`403`, `code` `msp_retention_shorter`).
8. DENIS eine Möglichkeit geben, einen Switch zu ändern, oder sie ihm nehmen (4.6.2): Das Hinzufügen, Ändern oder Löschen der Schreib-Community oder des SNMPv3-Schreibbenutzers eines Switches, das Entfernen eines Switches, der einen hat, oder das Vergeben einer anderen Adresse wird auf jeder
   Stufe abgelehnt (`403`, `code` `msp_switch_write`). Ihr Administrator bestätigt „DENIS kann seine eigenen Sperren auf diesem
   Switch nicht mehr rückgängig machen“; der MSP nie. Der MSP darf weiterhin Switches hinzufügen, die DENIS nur liest, und ihre anderen Einstellungen bearbeiten. Das
   Quarantäne-VLAN eines Switches und seine Markierung „getestet“ gehören zur Quarantäne (4.10.1): Sie zu ändern braucht Full mit
   dem Häkchen *Quarantäne* und einen frischen zweiten Faktor (`403`, `code` `msp_enforce`, oder `401`, `code` `msp_stepup_required`).
9. Gespeicherte Geheimnisse lesen oder ein Geheimnis zwischen Installationen verschieben. (Eine gespeicherte
   [Konfigurationsdatei](config-files.md) steht nicht in dieser Liste: Mit Vollzugriff kann der MSP sie herunterladen,
   mit jedem Passwort, das sie enthält.) Dazu gehört auch, eine Integration auf eine andere
   Adresse zu richten und dabei ihren gespeicherten Schlüssel zu behalten: Die lokale Adresse des KI-Anbieters und die Adresse eines Connectors müssen mit
   jedem Zugang erneut gesendet werden, oder ein Administrator hier tut es.
10. Ändern, wohin dieser Master seine Daten sendet (`--report-to`, `--backup-upstream`), oder, ab 4.10.1, an wen
    geplante Berichte per E-Mail gehen (`403`, `code` `msp_report_recipients`). Geplante Berichte werden auch nicht
    über einen E-Mail-Kanal gesendet, den der MSP hinzugefügt oder umgeleitet hat. Sehen Sie sich die jetzigen
    Empfänger einmal an (*Berichte*): Die Liste kann älter sein als diese Regel.
11. Alles, was jemandem ohne Sitzung ausgeliefert wird (geteilte Berichtslinks, Freigabelinks für Telefone), und die Operator-Seiten.
12. Alles, was selbst über einen weiteren Verwaltungskanal weitergeleitet würde (nur ein Sprung).
13. Ein Gerät in Ihrem Netzwerk fragen, was es ist (Netzwerk → Ausstattung → **Ausstattung hinzufügen** → *Herausfinden*, neu in 4.3). Diese Anfrage
    startet aus Ihrem Netzwerk und geht an eine Geräteadresse, sie wird also nur von einem Ihrer eigenen Administratoren gestellt, nie
    aus der Ferne und nie mit einem API-Token.

14. Die Regeln zurücknehmen, die er gesendet hat. (Ihre Wahl, welche Regeln er senden darf, gehört Ihnen, aber ein Techniker mit der Administrator-Rolle darf über eine Verbindung auf *Lesen und Schreiben* oder höher ein Angebot ablehnen und diese Wahl ändern, mit einem frischen zweiten Faktor für eine freizügigere, und es steht in Ihrem Audit-Protokoll; seit 4.10.1 kann er sie nur ändern, solange Sie kein eigenes aktives Administratorkonto haben; halten Sie die Verbindung auf *Nur
    lesen*, um jede Entscheidung bei Ihren eigenen Leuten zu lassen. Siehe [Regeln an Kunden senden](#regeln-an-kunden-senden).)

15. Ihr Wartungsfenster oder Ihre Liste der Techniker, die Host-Aufträge verlangen dürfen, ändern, „Den Computer betreuen“
    oder seinen automatischen Neustart einschalten, die Verwaltungsadresse ändern oder den Computer herunterfahren (4.8.0; siehe
    [Host-Aufträge vom MSP](#host-aufträge-vom-msp)).

Diese bleiben bei Ihnen, damit Sie immer sehen können, was geschah, den Zugriff entziehen und sich erholen können.

### Host-Aufträge vom MSP

Ab 4.8.0 kann DENIS den Computer betreuen, auf dem es läuft, über den Host-Helfer ([Den Computer betreuen](host-care.md),
Experimentell, standardmäßig aus). Ihr MSP darf einige dieser Aufträge (Sicherheitsupdates des Betriebssystems installieren,
den DENIS-Dienst oder den Computer neu starten, die CPUs, die DENIS verwenden darf) nur verlangen, wenn **alle vier** gelten:

1. die Verbindung ist auf **Vollzugriff**;
2. der Techniker steht auf **Ihrer Liste** für diesen Computer, für die **aktuelle** Verbindung (eine für eine frühere Verbindung erstellte Liste zählt als
   niemand, sodass Aufheben oder erneutes Koppeln keine Aufräumarbeit braucht);
3. der Techniker hat seinen zweiten Faktor in den letzten 10 Minuten bestätigt (wie bei jeder Anfrage der Klasse Admin; mit
   eingeschalteter Mitgenehmigung wartet sie wie üblich auf Ihre Genehmigung);
4. Ihr **Wartungsfenster** ist jetzt offen: Wochentage und Stunden der eigenen Zeit dieses Computers, zum Beispiel Montag bis
   Freitag 22:00 bis 04:00 (ein über Mitternacht laufendes Fenster gehört zu dem Tag, an dem es beginnt; ein Wechsel zur oder von der Sommerzeit
   wird wie im Aktualisierungsfenster behandelt). **Kein Fenster bedeutet nie.**

Setzen Sie beides unter **Einstellungen → Dieser Computer → Wer über einen MSP anfragen darf → Ändern …**, nur an Ihrer eigenen Konsole (mit Ihrem Passwort). Ein
Techniker ist an der Nummer erkennbar, die ihm der MSP gibt; der Editor bietet die Nummern und Namen an, die Ihr Audit-Protokoll gesehen hat. Jede
Änderung wird auditiert (`host.service_window`, `host.msp_operators`) mit dem Wert davor und danach. Der MSP kann das
Fenster und die Liste lesen (um zu wissen, wann er fragen soll), aber nie ändern, und er ändert nie den Schalter „Den Computer
betreuen“, den automatischen Neustart, die Verwaltungsadresse oder das Herunterfahren des Computers. Außerhalb des Fensters sieht der
Techniker die Aufträge und Listen nur lesend, mit dem Satz „Outside the customer's service window“.

### Regeln an Kunden senden

Ein MSP kann **eine Datei mit Regeln** (`denis.rules/1`, die Datei, die *Regeln exportieren* erzeugt) an mehrere seiner Kunden senden. Der MSP
sendet nur; **jede Entscheidung trifft der Kunde** (die einzige Ausnahme ist ein Kunde ohne eigenen Administrator: siehe unten).

![Die Seite Regeln des Kunden: ein Angebot des MSP, das auf eine Entscheidung wartet, und vom MSP gelieferte Regeln, als vom MSP verwaltet markiert](../../docs/img/rule-managed.png)

**Was der Kunde entscheidet** (Einstellungen, MSP, *Regeln von Ihrem MSP*). Die Wahl wird **beim Herstellen der Verbindung** getroffen: Der
Kopplungsdialog (und `denis msp-link connect --rule-push off|ask|accept`) hat eine Wahl, und für einen mit einem MSP gekoppelten Kunden ist der Standard
*Jedes Mal fragen*. Danach ändert sie ein an der Konsole des Kunden angemeldeter Administrator oder ein MSP-Techniker (siehe unten):

| Wahl | Was geschieht |
| --- | --- |
| *Nicht erlaubt* | Ein Push wird abgelehnt, auch als Prüfung. Nichts wird gespeichert. |
| *Jedes Mal fragen* | Der Push wartet als **Angebot**. Ein Administrator öffnet es auf der Seite Regeln, sieht den Plan des Imports (neu, hier schon vorhanden, anders, im Konflikt, abgelehnt, jeweils mit Grund), wählt je Regel und nimmt an oder lehnt ab. Jede angenommene Regel kommt ausgeschaltet an. |
| *Neue Regeln sofort übernehmen; sie kommen ausgeschaltet an* | Neue Regeln werden sofort übernommen und **kommen ausgeschaltet an**: Der Kunde schaltet jede ein, wenn er bereit ist. Eine Regel, die eine **ersetzen** würde oder in Konflikt steht, wartet weiterhin als Angebot: Nichts wird still ersetzt. |

* **Wer ein Angebot beantwortet.** Ein Angebot beantwortet der Kunde: Das **Annehmen** ist Sache des eigenen Administrators des Kunden, angemeldet
  an der Konsole des Kunden. Über die Verbindung nimmt kein Techniker es an, egal welche Rolle er beim MSP hat (`403 accept_needs_customer`),
  wie bei Listen. Ein Techniker mit der Rolle **Administrator** bei diesem Kunden darf über eine Verbindung auf *Lesen und Schreiben* oder *Vollzugriff*
  ein Angebot **ablehnen**, und das Audit nennt `msp:<MSP>:<technician>` (`rules.push.offered`, `rules.push.declined`; ein Annehmen durch
  den Administrator des Kunden ist `rules.push.accepted` und `rules.import`). Derselbe Techniker
  darf die obige Wahl ändern, und **sie freizügiger zu machen** (Jedes Mal fragen oder neue Regeln sofort übernehmen) braucht seinen frischen zweiten Faktor aus den
  letzten 10 Minuten, wie das Passwort für den eigenen Administrator des Kunden; eine vorsichtigere Wahl braucht nichts. Ein Techniker unter
  der Administratorrolle und eine Verbindung unter *Lesen und Schreiben* können beides nicht. **Eine Lieferung zurückzunehmen** bleibt bei den eigenen
  Administratoren des Kunden. Um jede Entscheidung bei Ihren Leuten zu lassen, halten Sie die Verbindung auf *Nur lesen*: Bei *Lesen und Schreiben* kann ein Administrator-Techniker dem MSP erlauben, einem Kunden Regeln zu senden. Seit 4.10.1 kann er das nur bei einem Kunden ohne eigenes aktives Administratorkonto: Sonst wird jede Änderung der Wahl über die Verbindung abgelehnt (`403 customer_has_admin`), auch eine vorsichtigere.
* **Das Erhöhen der Wahl verlangt das Passwort.** In der Konsole des Kunden verlangt das Ändern von *Regeln von Ihrem MSP* auf eine freizügigere Wahl
  (*Nicht erlaubt* zu *Jedes Mal fragen* oder *Neue Regeln sofort übernehmen*, oder *Jedes Mal fragen* zu *Neue Regeln sofort übernehmen*) das Passwort des Administrators, wie das Erhöhen der Zugriffsstufe;
  das Senken verlangt nichts.
* **Der MSP wird informiert.** Die Benachrichtigungskanäle des MSP (über den Zustellungs-Postausgang) bekommen einen Hinweis, wenn ein Push **geliefert**,
  **angeboten** oder **abgelehnt** wird, und einen, wenn der Kunde Regeln **annimmt**, **ablehnt** oder **zurücknimmt**: Anzahlen und Namen, nie eine
  Regel. Die Antworten des Kunden reisen mit der nächsten Abfrage des Verwaltungskanals (Sekunden). Die Administratoren des Kunden bekommen einen
  Hinweis (`msp_rules_offer`), wenn ein Angebot eintrifft.
* **Ihre eigene Gruppe.** Gelieferte Regeln erscheinen in einer Gruppe **„Gesendet von <MSP>“** in der Karte *Ihre Regeln* auf der Seite Regeln, getrennt von den eigenen des Kunden, jede mit dem Absender markiert (der Name des MSP aus der gebundenen Verbindung, nie aus einer Anfrage). Der Kunde kann sie ein- und ausschalten, ansehen und löschen, aber nicht direkt bearbeiten. **Alle zurücknehmen** nimmt eine Lieferung zurück: Eine Regel, die sie hinzugefügt hat, wird gelöscht, und eine Regel, die sie nur aktualisiert hat, erhält ihre frühere Fassung zurück und bleibt eingeschaltet oder ausgeschaltet, wie sie jetzt ist (seit 4.10.1; vorher wurde auch eine solche Regel gelöscht); der Revisionsverlauf jeder Regel bleibt. Eine gelieferte Regel läuft wie jede Regel.
* **Gestufte Einführung.** Eine gelieferte Regel kommt **ausgeschaltet** an und wird nie von selbst eingeschaltet.
* **Keine Durchsetzung.** Eine gelieferte Regel trägt nie eine Reaktion oder Durchsetzungsaktion: Eine Datei, die eine hat, wird abgelehnt.
* **Für jeden Kunden passend.** Eine Regel, die ein Gerät oder einen Standort nach Nummer benennt, wird abgelehnt (Nummern unterscheiden sich je Kunde); eine Zone wird
  nach ihrem **Namen** abgeglichen (die Zone dieses Namens beim Kunden; keine oder zwei sind eine Ablehnung). Die Konsole des MSP prüft das, bevor sie
  irgendetwas an jemanden sendet; der Kunde prüft erneut mit seinen eigenen Zonen und Grenzen.
* **Rollen.** Der Techniker braucht beim MSP die Rolle **Administrator** bei dem Kunden (die Regelrouten des Kunden sind die
  des Administrators), und der Kunde muss mindestens *Lesen und Schreiben* gewährt haben. Ein echter Push braucht einen Nachweis mit zweitem Faktor aus den
  letzten 10 Minuten; eine Prüfung braucht den Faktor und einen Nachweis in der Sitzung. Ein Kunde, dessen Master nicht verbunden ist, wird mit
  *nicht verbunden* beantwortet: Nichts wird eingereiht.
* **Audit.** Beim Kunden wird ein gepushter Import als `rules.import` durch `msp:<MSP>:<technician>` geschrieben (nur IDs), ein angenommenes Angebot durch
  den annehmenden Administrator, mit `push` und `managed_by`; Angebote, Ablehnungen und Zustimmungsänderungen sind `rules.push.offered`,
  `rules.push.declined`, `rules.push.consent`. Beim MSP `msp.rules.push` je Kunde, mit einem kurzen Hash der Datei und nie ihren
  Regeln.

Auf der Operator-Seite des MSP, unter den Kunden: **Regeln an Kunden senden**: Wählen Sie die Datei, die Kunden und eine optionale Notiz, **Prüfen**
(nichts wird gesendet oder geändert) und **Senden**. **Senden** ist erst nach einem **Prüfen** genau der jetzt gewählten Datei, Kunden und
Notiz verfügbar; eine Änderung an einem davon verlangt zuerst ein neues Prüfen (4.5). Die Antwort hat eine Zeile je Kunde. Dasselbe aus der API:
`POST /api/operator/msp/rules/push` ([API](api.md)).

### Bedrohungslisten an Kunden senden

Neu in 4.5. Ein MSP kann die **Definition** einer Bedrohungsliste (siehe [Bedrohungslisten](threat-lists.md)) an ausgewählte Kunden senden: woher sie kommt
(eine Webadresse, eine TAXII-Sammlung oder ein MISP-Feed), wie sie gelesen wird, was ein Treffer tut, wie oft sie abgeholt wird. Die Liste wird beim Kunden zu einer
**verwalteten Liste**: Der Kunde sieht sie, als *Gesendet von <MSP>* markiert, und kann ihre Quelle nicht ändern. Dieselbe Regel wie für Regeln
gilt: Der MSP sendet nur; **jede Entscheidung trifft der Kunde.**

* **Die Zustimmung ist die für Regeln** (*Regeln von Ihrem MSP*: *Nicht erlaubt*, *Jedes Mal fragen*, *Neue sofort übernehmen*). *Nicht erlaubt* lehnt einen
  Push ab, auch als Prüfung. *Jedes Mal fragen* behält ihn als **Angebot** unter Einstellungen, Daten, Quellen für
  Bedrohungslisten, das ein Administrator des Kunden annimmt oder ablehnt (ein Techniker mit der
  Administratorrolle darf es nur ablehnen, genau wie bei Regeln, und es steht im Audit-Protokoll). Solange
  die Zustimmung *Nicht erlaubt* ist, wird ein noch wartendes Angebot nicht über die Verbindung beantwortet; ein Administrator beim Kunden darf es weiterhin.
  *Neue sofort übernehmen* übernimmt **neue** Listen sofort (ausgeschaltet); eine Änderung einer Liste, die der Kunde **eingeschaltet** hat, wartet ebenfalls als
  Angebot, wie das Ersetzen einer Regel, sodass sich an einer benutzten Liste nichts ohne den Kunden ändert.
* **Sie kommt ausgeschaltet an.** Nichts wird abgeholt, bis der Kunde die Liste einschaltet. Eine gepushte Liste erlaubt nie eine Adresse innerhalb des
  Netzwerks des Kunden, nie reines http und kann nicht so eingestellt werden, dass sie von selbst sperrt: *warnen* und *eine Sperre zur Genehmigung vorbereiten* können gesendet werden,
  automatisches Sperren (Experimentell) wählt der Kunde selbst.
* **Niemals Zugangsdaten.** Eine Definition hat kein Feld für Schlüssel, Token oder Passwort, und eine mit einem so aussehenden Feld wird
  (`push_list_credential`) auf der Konsole des MSP und erneut beim Kunden abgelehnt. Eine Webadresse mit Query oder Fragment wird ebenfalls abgelehnt,
  weil ein Schlüssel darin im Klartext reisen würde (`push_list_url_query`). Schlüssel und Token gehören in die Zugangsdaten, nie in die Adresse
  oder die Notiz: Adresse und Notiz einer Definition werden gespeichert, wie sie sind, nicht versiegelt. Der Kunde setzt seine eigenen Zugangsdaten **von Hand** auf seiner Seite
  Bedrohungslisten; sie werden auf dieser Installation versiegelt, nur an die Adresse der Liste gesendet und nie angezeigt, exportiert, in ein Diagnosepaket gelegt oder an den MSP
  zurückgegeben (dem MSP wird nur gesagt, ob welche gesetzt sind). Verschiebt ein späterer Push die Liste auf einen **anderen Server**, werden die für den
  alten gesetzten Zugangsdaten entfernt und die Liste ausgeschaltet, sodass für einen Server eingegebene Zugangsdaten nie an einen anderen gehen, weil ein MSP darum bat.
* **Was der Kunde weiterhin kann:** sie ein- und ausschalten, die Zugangsdaten setzen oder entfernen, sie aktualisieren, sie löschen. Nicht Adresse, Aktion
  oder Zeitplan ändern. Das Löschen einer Liste ist allein Sache des Kunden: Es ist über die Verwaltungsverbindung nicht erreichbar (der MSP nimmt seine eigenen
  Listen per Schlüssel zurück).
* **Idempotent.** Dieselbe Definition erneut zu senden, ändert nichts (`unchanged`); eine geänderte aktualisiert die Liste an Ort und Stelle und behält ihren
  Schalter, ihre Zugangsdaten und Einträge. Eine Liste wird über den MSP und den **Schlüssel** abgeglichen, den der MSP ihr gab, nie nur über den Namen: Der Push eines anderen MSP
  mit demselben Schlüssel wird abgelehnt, und eine Liste, die der Kunde selbst mit demselben Namen angelegt hat, wird abgelehnt (`push_list_name_taken`). Eine Lieferung, die die Liste auf einen anderen Server verschiebt, wird mit `push_list_busy` abgelehnt, während ein Abruf dieser Liste läuft (später erneut senden).
* **Zurücknehmen.** Der MSP, der eine Liste sandte, kann sie per Schlüssel zurücknehmen: Die Liste, ihre Einträge und versiegelten Zugangsdaten werden beim
  Kunden gelöscht, ebenso ein noch wartendes Angebot dafür (ein Schlüssel, der nur ein Angebot hat, nimmt das Angebot zurück) (auch wenn die Zustimmung
  inzwischen gesenkt wurde, weil dies nur verringert, was der MSP gegeben hat). Ein späterer Push desselben Schlüssels ersetzt ein wartendes Angebot. Eine Regel, die die Liste nannte, behält ihre
  Bedingung, die dann nie zutrifft; der Regeleditor sagt das. Löscht der Kunde die Liste selbst, geht der Vermerk des MSP dazu mit.
* **Mandanten.** Nichts wird zwischen Kunden geteilt: Ein Push erreicht nur die in der Anfrage genannten Kunden (1 bis 50, jeder einer, den der Techniker
  verwaltet), und was er schreibt, liegt in den eigenen Listen dieser Installation. Der MSP hält keine Einträge eines Kunden.
* **Der Abgleich bleibt beim Kunden.** Der Master des Kunden gleicht ab und löst die Warnungen aus, die die Liste nennen; der MSP sieht sie in der Konsole
  des Kunden und über das Relay wie jede Warnung.
* **Audit.** Beim Kunden: `threat_list.managed.push` (durch `msp:<MSP>:<technician>`: Schlüssel, Listen-ID, Ergebnis), `.offered`, `.accepted`, `.declined`,
  `.revoke`, `.refused`. Beim MSP: `msp.lists.push` und `msp.lists.revoke` je Kunde, mit dem Schlüssel und einem Hash der Definition, nie ihrer Adresse.
* **Rollen.** Wie bei Regeln: die Administratorrolle bei dem Kunden beim MSP, eine Verbindung auf *Lesen und Schreiben* oder höher, ein Nachweis mit zweitem Faktor aus den letzten
  10 Minuten für Senden und Zurücknehmen (eine Prüfung und *Was haben sie?* brauchen irgendeinen Nachweis in der Sitzung). Ein nicht verbundener Kunde wird mit
  *nicht verbunden* beantwortet: Nichts wird eingereiht.

Auf der Operator-Seite des MSP, unter *Regeln an Kunden senden*: **Eine Bedrohungsliste an Kunden senden**: Beschreiben Sie die Liste, wählen Sie die Kunden, **Prüfen**,
**Senden**, **Zurücknehmen** oder **Was haben sie?**. Aus der API: `POST /api/operator/msp/lists/push`, `/revoke` und `/status` ([API](api.md)).

### Benachrichtigungen

Die Handlungen des MSP werden jedem aktiven Benachrichtigungskanal sofort angekündigt (der Bewertungsfilter eines
Kanals verbirgt sie nicht) und als `msp.notified` ins Audit-Protokoll geschrieben: ein vom MSP angelegtes Konto oder
zurückgesetztes Passwort; die Stufe, die Kästchen oder die Standortbeschränkung geändert (von einer der Seiten); eine
Anfrage, die auf Ihre Genehmigung wartet; eine ausgeführte Durchsetzungsanfrage (seit 4.11.0 kein Plan und keine
Anfrage, die DENIS abgelehnt hat). Jede davon steht in der Glocke und
im Audit-Protokoll. Der Versand an die Kanäle ist auf fünf je Art je zehn Minuten begrenzt: Die über der Grenze gehen
nur in die Glocke, zu einer Zeile je zehn Minuten zusammengefasst („n-mal wiederholt“), und werden in der nächsten
versandten Nachricht gezählt. Ein vom MSP angelegtes Administratorkonto wird immer versandt. Seit 4.10.1 wird ein
Konto, das der MSP hochgestuft, eingeschaltet oder mit Single Sign-on verknüpft hat, ebenso angekündigt. Wird die
Verbindung gekappt, während der MSP ein Konto anlegt, wird das Konto abgeschaltet, sobald es festgehalten ist.

Auch eine automatische Durchsetzung, die ein Techniker für eine Richtlinie eingeschaltet hat, endet mit der Verbindung: Sie wird entfernt, wenn der MSP
getrennt, aufgehoben oder unter Vollzugriff gesenkt wird, sodass Sie selbst neu zustimmen müssen.

**Benachrichtigungskanäle, die der MSP hinzugefügt oder umgeleitet hat** (4.6.1). Auf Konfigurieren darf ein Techniker einen Benachrichtigungskanal
hinzufügen oder ändern; jede Warnung und jeder Hinweis geht an einen Kanal, deshalb wird ein Kanal, den der MSP **hinzugefügt** oder dessen **Ziel** er
geändert hat (die Adresse, die Empfänger, das Konto), sofort angekündigt und versandt („Der MSP hat einen Benachrichtigungskanal hinzugefügt oder geändert“, `msp_channel_made`) und unter Einstellungen, MSP aufgeführt. Er wird **abgeschaltet** (nicht
gelöscht), wenn Sie den MSP trennen oder die Verbindung aufheben oder die Stufe auf Lesen oder Aus senken, mit einem Hinweis hoher Stufe „Vom MSP angelegte Benachrichtigungskanäle wurden ausgeschaltet“ und dem Audit-Eintrag `msp.channels.disabled`; das Senken von Vollzugriff auf Konfigurieren
behält ihn. Schalten Sie ihn unter Einstellungen, Benachrichtigungen (**Aktivieren**) wieder ein: Jede Bearbeitung des Kanals durch einen Ihrer eigenen
Administratoren macht ihn zu Ihrem (`msp.channel.vouched`), und er bleibt von da an an. Die fünfminütliche Prüfung schaltet
einen solchen Kanal ab, der noch an ist, während die Stufe unter Konfigurieren liegt. Eine Änderung nur seines Namens, seiner Bewertung oder Formulierung ist kein
neues Ziel und wird nicht festgehalten. Lässt sich die Liste nicht lesen, wird der Kanal, den ein Techniker gerade hinzugefügt hat, sofort
abgeschaltet (`msp.channel.unrecorded`).

**Erneut koppeln** (4.6.2). Das Koppeln mit einer anderen Verbindung (*replace*: ein anderer MSP oder eine neue Einladung) beendet zuerst die alte
Verbindung wie Trennen, mit dem Audit-Eintrag `msp.disconnected`: Die vom alten MSP angelegten Konten werden abgeschaltet und seine
Zustimmungen zur automatischen Durchsetzung entfernt, sodass nichts, was er angelegt oder eingeschaltet hat, in die Zustimmung übergeht, die Sie der neuen
Verbindung geben. Das erneute Koppeln derselben Verbindung oder einer Verbindung desselben MSP (dieselbe Adresse) behält die Techniker, die Sie gesperrt haben. Eine
Regel, die ein Techniker auf automatisch gestellt hat, handelt nur unter der Zustimmung des eigenen MSP dieses Technikers.

**Ein Abbruch mittendrin wird repariert** (4.6.1). Die Stufenänderung, ihr Audit-Eintrag (`msp.level.changed`, `msp.disconnected`,
`msp.unlinked`) und das Abschalten dessen, was der MSP angelegt hat, sind getrennte Schreibvorgänge. Die Stufe wird immer zuerst geschrieben, sodass der MSP
seinen Zugriff verliert, bevor irgendetwas anderes geschieht, und die Änderung wird festgehalten, bis jeder Schritt erledigt ist. Hält DENIS mittendrin an
(ein Absturz, ein Neustart, ein Datenbankfehler), führt es die Änderung beim nächsten Start zu Ende und prüft alle
fünf Minuten erneut: Ein Senken, ein Trennen oder Aufheben wird vollendet, ein nie geschriebenes Erhöhen verworfen, und das
Audit-Protokoll erhält `msp.link_change.repaired` (ein von der Reparatur geschriebener Audit-Eintrag trägt `"repaired": true`). Eine neue
Änderung vor dem Lauf der Reparatur beendet zuerst die unterbrochene. Dieselbe
Prüfung schaltet jedes vom MSP angelegte Konto ab, das noch an ist, während die Stufe unter Vollzugriff liegt, egal was es anließ. Lässt sich
die Liste der vom MSP angelegten Konten nicht lesen, sagt DENIS das, statt eine leere Liste zu zeigen
(`made_users_unreadable` in `GET /api/msp-link`), überschreibt sie nie und schaltet ein neues vom MSP angelegtes Konto sofort
ab (`msp.user.unrecorded`), weil es später nicht abgeschaltet werden könnte. Das ist dokumentiert und durch Tests abgedeckt; gegen
eine auf echter Hardware ausfallende Datenbank wurde es nicht geprüft.

### Mitgenehmigung („Vier Augen“)

Unter *Genehmigung durch einen Administrator hier* können Sie die **Durchsetzungsanfragen des MSP und Anfragen, einen
Administrator anzulegen,** warten lassen, bis einer Ihrer Administratoren sie mit seinem Passwort genehmigt. Die
Anfrage des MSP wird mit `202 awaiting approval` beantwortet; die Warteschlange zeigt, wer, was und bis wann (10
Minuten). Das Genehmigen führt die gespeicherte Anfrage erneut durch Ihre Konsole aus, als Techniker des MSP, wobei
jede Prüfung gegen die Stufe, wie sie *jetzt* ist, wiederholt wird. Das Verweigern verwirft sie. Standardmäßig aus;
das Abschalten verlangt Ihr Passwort. Eine Anfrage, die zu groß ist, um für die Genehmigung aufbewahrt zu werden, wird
abgelehnt (`msp_hold_too_big`, 4.10.1) und nie ohne sie ausgeführt.

### Der Zustand des Spiegels

Der Spiegel ist die beim MSP gehaltene Kopie Ihrer Geräteliste und Warnungen (`msp_relay`, dieselben Daten, die `--report-to` sendet).
Ab 4.10.0 steuert ihn die Verwaltungsverbindung. Vor jedem Zyklus (60 Sekunden, `--report-to-interval`) entscheidet Ihr Master,
wohin er sendet:

1. **Mit `--report-to`** und dessen Token gestartet: dorthin, genau wie bisher. Er wird angehalten, solange die Verbindung aus ist oder eine
   andere Adresse nennt (`other_msp`, 4.7.0), und auch, während Sie den Spiegel in der Konsole ausgeschaltet haben (das *Aus* eines Administrators
   wird nie durch eine Startoption überstimmt). Eine Standortbeschränkung hält ihn nicht an (wie vor 4.10.0; siehe unten).
2. **Sonst, eine Verbindung auf Lesen oder höher, deren Spiegel an ist**: an die eigene Adresse der Verbindung, mit Token und CA, die die Kopplung
   gespeichert hat.
3. **Sonst** nichts, und die Seite sagt warum.

*Einstellungen, MSP* zeigt eine Zeile *Spiegel* mit *Spiegel einschalten* (Ihr Passwort: Es gibt dem MSP mehr) oder
*Spiegel ausschalten* (jeder Administrator, kein Passwort, der nächste Sendevorgang wird gestoppt). Aus einer Shell:
`denis msp-link mirror on|off`, und `denis msp-link status` gibt eine Spiegelzeile aus (soweit eine Shell es sagen
kann: Sie kennt die Startoptionen des Dienstes und seine letzte Kopie nicht). `GET /api/msp-link` hat das Objekt
`mirror` mit `wanted`, `source` (`start_option` oder `link`), `state`, `reason`, `address` (nur Schema, Host und
Port), `last_ok_at`, `last_try_at`, `last_devices`, `last_alerts`, `alerts_refused` (seit 4.10.1: Warnungen, zu denen
der MSP geantwortet hat, dass er sie nicht angenommen hat, meist weil er das Gerät nicht führt), `error` und `choice`
(`on`, `off`, `absent`); `PUT /api/msp-link/mirror` nimmt `{on, password}`.

**Wenn der MSP keinen Platz für ein Gerät hat (4.11.0).** Der MSP nennt die Geräte, die er nicht angenommen hat (eine
Grenze für Geräte oder Standorte). Das DENIS des Kunden bietet sie in jedem Zyklus erneut an und liest dafür seine ganze
Geräteliste. Ihre Warnungen warten bis zu einem Tag auf das Gerät (nach einem Neustart von vorn gezählt) und werden dann
in `alerts_refused` gezählt; Warnungen anderer Geräte gehen weiter. Schaffen Sie beim MSP Platz, um das zu beenden.

| `state` / `reason` | Was es bedeutet |
| --- | --- |
| `off` / `mirror_off` | Der Spiegel ist für diese Verbindung aus: ausgeschaltet oder nie eingeschaltet. **Eine vor 4.10.0 gekoppelte Verbindung hat keine Wahl**, und die Aktualisierung startet keinen Spiegel von selbst: Schalten Sie ihn ein, wenn Sie ihn wollen. |
| `waiting` / `first_cycle` | Er sendet innerhalb einer Minute. |
| `sending` | Die letzte Kopie ging um `last_ok_at` hinaus. |
| `held` / `disconnected`, `unlinked`, `unreadable` | Die Verbindung ist aus oder wurde entfernt, oder die Verbindung oder Spiegel-Einstellung ist nicht lesbar. |
| `held` / `other_msp` | `--report-to` nennt eine andere Adresse als der gekoppelte MSP. Entfernen Sie `--report-to` aus dem Dienst, dann sendet die Verbindung an den MSP, mit dem Sie gekoppelt sind. |
| `held` / `site_limit` | Sie haben den MSP auf einige Standorte beschränkt (Stufe Lesen). Der Spiegel würde alle kopieren, deshalb sendet die Verbindung nicht (im Zweifel geschlossen). Ein mit `--report-to` gestarteter Spiegel wird durch eine Standortbeschränkung nicht angehalten und sendet jeden Standort, wie vor 4.10.0. |
| `held` / `not_leader`, `process_disabled` | Dieser Knoten ist nicht der aktive; die MSP-Verwaltung ist für dieses Programm aus (`--no-msp-management`). |
| `held` / `no_address`, `token_unreadable`, `plain_http` | Die Verbindung hat keine brauchbare Adresse; das gespeicherte Token ist nicht lesbar (erneut koppeln); die Adresse des MSP ist `http://` zu einem anderen Host (nur mit `--report-to-allow-plain-http`). |
| `failing` / `refused_token` | Der MSP antwortete 401 oder 403: Er hat Sie vielleicht entfernt oder gesperrt. |
| `failing` / `msp_unreachable`, `msp_error`, `local_error` | Der MSP war nicht erreichbar, nahm die Kopie nicht an, oder dieser Master konnte sie nicht vorbereiten. Er versucht es jeden Zyklus erneut, und nichts geht verloren: Was nicht gesendet wurde, geht mit der nächsten Kopie. |

Das Abschalten des Spiegels wirkt wie die Stufe Aus: Was ausgelöst wird, während er aus ist, wird nie später gesendet, auch nicht, wenn
er wieder eingeschaltet wird (er beginnt ab diesem Moment). Ein- oder Ausschalten schreibt `msp.mirror.on` oder `msp.mirror.off`
ins Audit-Protokoll (wer, die ID der Verbindung), und `msp.paired` trägt `mirror`. Über die MSP-Verbindung kann die Wahl weder gelesen
noch geändert werden (*Was ein MSP nie tun kann*, Punkt 1). **Die Zustandsseite** warnt, wenn der Spiegel gewollt, aber wegen eines Problems angehalten ist
(`other_msp`, `site_limit`, `unreadable`, `no_address`, `token_unreadable`, `plain_http`) oder seit 10 Minuten fehlschlägt; absichtlich
aus, die Verbindung aus, ein anderer aktiver Knoten oder `--no-msp-management` ist keine Warnung.

**Eine bestehende `--report-to`-Einrichtung auf die Verbindung umstellen.** Schalten Sie den Spiegel in der Konsole ein, entfernen Sie `--report-to` und die
Umgebungsdatei mit dem Token aus dem Dienst, starten Sie einmal neu. Hatte das von Hand ausgestellte Token eine andere Relay-ID als die
Verbindung, hat der MSP dann Ihren Standort zweimal (die alte Kopie wird nicht mehr aktualisiert): Der MSP entfernt das alte Token
(`denis agent-token revoke`) und seinen Standort.

### Sehen und stoppen

* Ein **Banner auf jeder Seite** sagt *Verwaltet von <MSP>*, die Stufe und wann der MSP zuletzt gefragt hat, mit *Ansehen, was getan wurde*
  und *Trennen*. Ein Techniker, der in Ihrer Konsole arbeitet, sieht ein Banner, das ihn selbst und den MSP nennt.
* **Was der MSP getan hat** führt die Audit-Einträge auf, die der MSP verursacht hat: seine Änderungen (`msp.request`, einer je schreibender Anfrage,
  mit derselben Anfrage-ID wie die eigenen Einträge des Handlers, die den Benutzer `msp:<MSP>:<technician>` tragen), Ablehnungen,
  gesperrte Techniker, Genehmigungen, Stufenänderungen und eine Zusammenfassung `msp.session.reads` je Techniker und fünf Minuten mit
  der Zahl der Lesungen (Lesungen werden zusammengefasst, nicht einzeln protokolliert).
* **Diesen Techniker sperren** stoppt die Anfragen eines Technikers. Techniker sind an der Nummer erkennbar, die ihnen der MSP gibt,
  und der MSP nennt diese Nummer selbst: Sperren kann einen lügenden MSP nicht aufhalten. Verwenden Sie Trennen, wenn Sie ihm nicht vertrauen.
* **TRENNEN** (jeder Administrator, ein Klick, kein Passwort) setzt die Stufe auf Aus. Der Kanal fällt innerhalb von Sekunden, die
  nächste Anfrage wird abgelehnt. `denis msp-link off` macht dasselbe aus einer Shell und funktioniert, wenn die Konsole nicht erreichbar ist.
  Den MSP zurückzuholen, braucht das Passwort eines Administrators. Seit 4.6.2 stoppen Trennen, Verbindung aufheben und `denis msp-link off`
  auch den Spiegel sofort, ohne Neustart: Ein mit `--report-to` gestarteter Master sendet ab dem Moment, in dem die Änderung
  festgehalten ist, keine Geräte und Warnungen mehr an den MSP (er liest die Verbindung vor jedem Senden), und die MSP-Seite der Konsole sagt
  *Meldet nicht*. Das erneute Erhöhen der Stufe oder das erneute Koppeln nach einem Aufheben (mit demselben oder einem anderen MSP) startet
  den Spiegel wieder **ab diesem Moment**: Die ausgelösten Warnungen und Geräteänderungen während der ausgeschalteten Verbindung werden nie
  gesendet, auch nicht später. Dieser Teil ist für den MSP absichtlich verloren: Die Verbindung abzuschalten heißt, dass dem MSP nicht gesagt wird, was
  inzwischen geschah. Die regelmäßige vollständige Kopie des Registers (alle sechs Stunden) sendet dann die Geräte, wie sie zu diesem
  Zeitpunkt sind. Seit 4.7.0 beginnt die erste Geräteänderung nach dem Wiedereinschalten der Verbindung einen neuen Revisionslauf des Spiegels
  ([Bereitstellung](deployment.md#msp-geräte-und-warnungen-live-vom-eigenen-master-eines-kunden)), sodass ein MSP, der keine Kopie
  der früheren hat, auch in diesem Moment nicht das ganze Register verlangt. Ein Master, der mit `--report-to` weiterleitet und nie
  gekoppelt war, ist nicht betroffen. Der Verbindungsstatus (`GET /api/msp-link`) liefert `relay_held`: `disconnected`, `unlinked`,
  `unreadable` (die Verbindung ist nicht lesbar, also wird nichts gesendet, bis sie es ist), `other_msp` (unten, 4.7.0), `mirror_off`
  oder `site_limit` (4.10.0, [Der Zustand des Spiegels](#der-zustand-des-spiegels)) oder `null`.
* **Der Spiegel geht nur an den MSP, mit dem die Verbindung gekoppelt ist (4.7.0).** Ein Kopplungscode trägt die Adresse des MSP. Solange die
  Verbindung mit einem MSP unter einer anderen Adresse gekoppelt ist, als `--report-to` nennt (zum Beispiel nach einem Aufheben und einer Kopplung
  mit einem anderen MSP, während `--report-to` noch den alten nennt), sendet der Master keine Geräte und Warnungen an die
  `--report-to`-Adresse: Das Protokoll sagt einmal `MSP relay stopped (other_msp): --report-to names <address>, but this master
  is paired with the MSP at <address> (the address in its link code)`, `relay_held` ist `other_msp`, und `relay_addresses`
  liefert `{report_to, paired}`, und die MSP-Seite der Konsole sagt *Meldet nicht* und nennt beide Adressen. Die Adressen
  werden nach Schema, Host und Port wie geschrieben verglichen (`https://msp.example` und `https://msp.example:443/` sind dieselbe
  Adresse; ein Hostname und seine IP-Adresse nicht, ebenso wenig ein interner und ein öffentlicher Name oder zwei Ports). **Bei
  der Aktualisierung auf 4.7.0** stoppt das auch einen Master, der immer an denselben MSP unter einer anderen Schreibweise als der
  im Kopplungscode weitergeleitet hat (zum Beispiel `--report-to https://10.8.0.1:9000` über ein VPN gegenüber einem Kopplungscode mit
  `https://msp.example:9000`): `--report-to` muss dieselbe Adresse wie die Kopplungsverbindung verwenden. Um wieder weiterzuleiten, starten Sie den
  Master mit `--report-to` auf genau die Adresse des gekoppelten MSP, wie Protokoll und Konsole sie nennen, oder koppeln Sie mit dem
  MSP, den `--report-to` nennt (ein neuer Kopplungscode mit `--url` auf die Adresse, die der Kunde erreicht). Die inzwischen ausgelösten
  Warnungen werden aufbewahrt: Sie werden an den gekoppelten MSP gesendet, sobald `--report-to` ihn nennt (eine Kopplung mit dem anderen MSP
  beginnt stattdessen ab diesem Moment, wie jede Kopplung nach Trennen oder Aufheben). Eine ohne Adresse gekoppelte Verbindung
  (die Adresse ist `--report-to` selbst) wird nicht verglichen. Dokumentiert und durch Tests gegen einen simulierten MSP
  auf Loopback geprüft.
* **Verknüpfung aufheben** vergisst den MSP vollständig (seinen Schlüssel, das gespeicherte Token, die Sperrliste) sowie die Regelangebote, die er sandte und die
  niemand beantwortet hat. Das Koppeln mit einer anderen Verbindung macht dasselbe für die Angebote der alten: Ein Angebot wird nur unter der
  Verbindung, die es sandte, gezeigt und angenommen.
* `denis run --no-msp-management` (oder `DENIS_NO_MSP_MANAGEMENT=1`) schaltet die ganze Funktion für den Prozess aus,
  egal was die Konsole sagt: Dieser Master verbindet sich dafür nie nach außen (auch das Koppeln wird abgelehnt), und eine MSP-Konsole bedient nie Kunden.
* **Die Zustandsseite** warnt, wenn eine Verbindung an ist, aber dieser Knoten nicht der aktive seines Paares ist, oder wenn dieser Master
  den MSP seit 10 Minuten nicht erreicht hat.

### Hochverfügbarkeit

Nur der Leader eines Paares wählt den MSP an und beantwortet seine Anfragen; der Bereitschaftsknoten nie. Eine während eines
Failovers laufende Anfrage scheitert und wird vom Techniker wiederholt. Ein Kunde lehnt eine Anfrage ab, die signiert wurde, bevor er startete (die
Wiedereinspiel-Prüfung); eine nach dem Start zurückgestellte Uhr (ein Gerät ohne Echtzeituhr, dessen Zeit spät korrigiert wurde) lässt
ihn nicht mehr für die Dauer der Korrektur frische Anfragen ablehnen. Ab 4.7.0 hinterlässt jede vom Kunden angenommene Änderungsanfrage (alles außer
einer Lesung) eine Quittung in seiner Datenbank, die beide Knoten eines Paares teilen: Dieselbe Anfrage wird
nach einem Neustart oder der Übernahme durch den anderen Knoten kein zweites Mal ausgeführt. Eine Anfrage, deren Quittung nicht
geschrieben werden kann, wird mit `503 msp_receipt_unavailable` beantwortet, und nichts wird geändert; der Techniker versucht es erneut.

Eine Quittung beweist, dass eine Anfrage **angenommen** wurde, nicht, dass ihre Änderung **vorgenommen** wurde: Sie wird geschrieben, bevor die Anfrage
läuft, und ein Abbruch dazwischen (oder kurz nach der Änderung) hinterlässt keine Spur vom Ergebnis. Eine Wiederholung einer angenommenen
Anfrage wird daher mit `401` mit `code: msp_frame_already_accepted` und `result: unknown` beantwortet, führt nichts aus, und
der Satz sagt dem Techniker, den aktuellen Wert beim Kunden zu lesen und, wenn die Änderung noch nötig ist, eine
neue Anfrage zu senden (eine neue Anfrage hat eine eigene Nummer und läuft). Jede Quittung, alt oder neu, bedeutet „Ergebnis unbekannt“;
eine Quittung trägt kein Ergebnis.

**Kopplung.** Eine Einladung ist verbraucht, sobald der MSP sie annimmt: Geht die Antwort unterwegs verloren oder kann die Verbindung
danach nicht gespeichert werden, sagt die Kopplung das, und Sie brauchen eine neue Einladung vom MSP.

### Lizenzierung

Ein mit einem MSP verbundener Master braucht keine eigene Lizenz, solange die Lizenz des MSP gültig ist: Einstellungen, Lizenz
zeigt **Lizenziert über <MSP>**. Alle 15 Minuten (auch bei Stufe Aus) sendet Ihr Master dem MSP eine Zahl,
wie viele Geräte in den letzten 30 Tagen aktiv waren, und bekommt eine signierte Erklärung zurück, dass er abgedeckt ist. Nichts über
Ihre Geräte wird gesendet. Ist der MSP nicht erreichbar, gilt die Erklärung 14 Tage. Danach, oder wenn Sie die Verbindung aufheben oder
der MSP die Abdeckung beendet, wird die Konsole zur Community-Edition mit 30 Tagen Testzeit (die Geräteliste wird
währenddessen nicht gekürzt, ein Banner zählt die Tage), danach ist die Liste auf 100 begrenzt; die Erkennung läuft weiter, und Ihre
Daten bleiben erhalten. Haben Sie eine eigene Lizenz, wird sie verwendet, und der MSP zählt Ihre Geräte nicht. Einzelheiten:
[Lizenzierung](licensing.md#von-der-msp-lizenz-abgedeckte-msp-kunden).

## Für MSPs

### Was Sie brauchen

* Den Annahme-Listener Ihres Masters (`--ingest-listen`), für Ihre Kunden über **HTTPS** erreichbar (ein Kunde darf reines
  `http://` nur mit `--report-to-allow-plain-http` verwenden, für Tests und vertraute Tunnel). Der Kopplungscode trägt seine Adresse.
* `--public-url https://denis.msp.example`: die Adresse Ihrer eigenen Konsole, an die Passkeys gebunden sind.
* Eine **Portal-Domain** mit einem Wildcard-Zertifikat und einem Wildcard-DNS-Eintrag, eine Adresse je Kunde
  (`acme.portal.example`), die auf den Listener Ihrer Konsole zeigt. Siehe den nächsten Abschnitt.
* Operatoren (Techniker) mit einem **zweiten Faktor** (Authenticator-App oder Passkey) für **jeden** Operator, der
  einen Kunden öffnet, Betrachter eingeschlossen: Das Öffnen eines Kunden und jede Anfrage danach brauchen einen eingerichteten Faktor und einen Nachweis in
  der laufenden Sitzung. Legen Sie sie unter *Einstellungen, MSP, Techniker* an (4.10.0, siehe unten) oder mit `denis operator add`.

### Dieses DENIS als MSP einrichten (4.10.0)

*Einstellungen, MSP* beginnt mit einer Checkliste dessen, was ein MSP braucht, der Reihe nach, jede Zeile *Erledigt*, *Offen*, *Braucht Aufmerksamkeit*
oder *DENIS kann es nicht erkennen*, mit einem Satz, was zu tun ist: Fernverwaltung an, der Control Store auf der Festplatte gehalten,
ein zweiter Schritt auf Ihrem eigenen Konto, die Adresse, mit der sich Kunden verbinden (der Annahme-Listener: in *Einstellungen, Erfassung* gespeichert
und beim nächsten Start angewendet; „gespeichert, lauscht aber noch nicht“ heißt, ein Neustart steht aus), dass sie nicht den Port der
Konsole teilt, die Adresse dieser Konsole (`--public-url`), die Namen und das Enddatum des Zertifikats, das DENIS selbst
vorzeigt (verglichen mit der Adresse der Konsole und der Portal-Domain), die in Einladungen eingesetzte Adresse, die Portal-Domain (eine mit der Konsole geteilte Domain wird nie als erledigt gezeigt: Sie funktioniert und ist weniger sicher), der Signaturschlüssel und ein
Techniker mit zweitem Schritt. `--public-url` und `--no-msp-management` sind Startoptionen: DENIS nennt die zu setzende Zeile
und kann sich nicht mit anderen Optionen neu starten. Hinter einem Reverse Proxy zeigt DENIS das Zertifikat nicht vor und sagt,
dass es das nicht erkennen kann.

*Jetzt testen* prüft die Adresse in Einladungen und die Adresse der Konsole von diesem Server aus: Es löst den Namen auf und
stellt, nur wenn der Name auf eine Adresse dieses Computers zeigt, eine TLS-Verbindung her und sendet nichts weiter. Ist
das antwortende Zertifikat das, das DENIS selbst ausliefert, sagt die Zeile, dass sie von diesem Server erreicht wurde; ein anderes
Zertifikat (ein Proxy davor) oder ein anderswohin zeigender Name (ein Router, NAT) ergibt *DENIS kann es nicht erkennen*: DENIS sendet
nichts außerhalb dieses Computers, testen Sie also aus dem Netzwerk eines Kunden. Nur die gespeicherten Adressen werden je getestet. (dokumentiert
aus dem Code: Der Selbsttest wurde gegen zwei lokale Testserver ausgeführt, nicht gegen eine echte MSP-Einrichtung.)

Nicht von DENIS erledigt: das Zertifikat, DNS-Namen, die Firewall und die Installation des Dienstes.

### Techniker (4.10.0)

Unter *Einstellungen, MSP, Techniker* legt der Konsolenadministrator der Installation die Techniker des MSP an und
ändert sie, ohne Shell und ohne Neustart: einen hinzufügen (ein Passwort wird erzeugt und **einmal** angezeigt), wählen, welche
Kunden er mit welcher Rolle öffnen darf, ihn deaktivieren oder aktivieren, ihm ein neues Passwort geben, seine zweiten Schritte entfernen
(ein verlorenes Telefon) und ihn löschen. *Mich selbst als Techniker hinzufügen* füllt Ihren eigenen Namen ein: Das Technikerkonto bleibt eine
eigene Identität mit eigenem Passwort und zweitem Schritt, weil das Audit-Protokoll, die Sperrliste und die Host-Auftragsliste des Kunden den Techniker nennen, nie Ihr Konsolenkonto.

Wer das darf: ein Administrator der gesamten Installation, an der eigenen Konsole der Installation mit seinem eigenen
Konto angemeldet (kein API-Token, kein Standortadministrator, kein in der Konsole arbeitender Techniker, keine Konsole eines anderen
Mandanten). Was eine Änderung braucht:

* Änderungen, die etwas **geben** (ein neuer Techniker, ein hinzugefügter Kunde oder eine erhöhte Rolle, Aktivieren, ein neues Passwort, das Entfernen
  zweiter Schritte, Löschen), brauchen in dieser Reihenfolge: eine auf Ihrem Konto eingerichtete Authenticator-App, einen in den letzten 10 Minuten
  in dieser Anmeldesitzung eingegebenen Code daraus (der Dialog *Bestätigen Sie, dass Sie es sind* fragt bei Bedarf danach) und Ihr Passwort
  in derselben Anfrage. Ein Konto, das sich mit Single Sign-on oder nur mit Passkey anmeldet, gibt statt des Passworts eine Anmeldung der letzten
  10 Minuten an. Passkeys können für diesen Nachweis noch nicht verwendet werden: Richten Sie eine Authenticator-App ein.
* Ab 4.10.1 muss die Authenticator-App für eine Änderung, die etwas gibt, mindestens einen Tag alt sein
  (`msp_admin_factor_too_new`): Wer eine Sitzung oder ein Passwort übernommen hat, kann nicht eine App einrichten und
  sie sofort benutzen. Am ersten Tag verwenden Sie `denis operator` auf dem Host. Änderungen, die etwas wegnehmen, das
  Löschen eines Technikers und das Entfernen eines Kunden warten nicht.
* Änderungen, die **nehmen** (Deaktivieren, ein entfernter Kunde oder eine gesenkte Rolle), brauchen nichts davon: Nehmen ist nie
  schwerer als Geben.
* Das Passwort eines Technikers wird nur über HTTPS oder auf dem Computer angezeigt, auf dem DENIS läuft, in einer Antwort, die Browser nicht
  behalten, und nie im Audit-Protokoll oder in einer Benachrichtigung. Ein neuer Techniker hat auf Ihrer eigenen Konsole **keine** Rolle, sofern Sie
  nicht unter *Mehr* eine wählen, und kann keinen Kunden öffnen, bis er auf der Operator-Seite einen zweiten Schritt eingerichtet hat.
* Ein neues Passwort oder entfernte zweite Schritte beenden die Sitzungen des Technikers sofort. Deaktivieren meldet ihn sofort ab.
* Der letzte aktive Techniker, der diese Installation verwaltet (die Rolle Administrator auf *dieser Konsole*, nötig für die
  Kundenliste auf der Operator-Seite), wird nicht gelöscht: Legen Sie zuerst einen anderen an oder deaktivieren Sie ihn. Das schützt nur vor einem
  Versehen; es ist keine Garantie (die Rolle kann vorher entfernt werden, und Sie können immer einen neuen Techniker anlegen).
* Jede Änderung wird als `msp.technician.created`, `.access`, `.disabled`, `.enabled`, `.password_reset`,
  `.factors_reset` oder `.deleted` unter Ihrem Namen auditiert, und jede gebende Änderung wird auf jedem Benachrichtigungskanal angekündigt
  (`msp_technician_changed`), unabhängig von den Filtern des Kanals. Ebenso Zugriff, der in der Konsole von der Seite eines Kunden aus
  oder beim Hinzufügen eines Kunden gegeben wird; das Entziehen oder Senken nicht.

* Ein MSP, der will, dass der Host die einzige Vertrauenswurzel bleibt, startet DENIS mit `--no-msp-console-admin` (oder
  `DENIS_NO_MSP_CONSOLE_ADMIN=1`): Jede Änderung auf dieser Karte wird dann abgelehnt (`msp_console_admin_off`), die Liste kann weiter
  gelesen werden, und die Zustandsseite sagt es (als Information, nicht als Warnung: Es ist die Wahl des Hosts). Aus dem Web kann es nicht wieder
  eingeschaltet werden. Es lehnt auch die Konsolenänderungen der Kunden ab (unten); die Operator-Seite ist nicht betroffen.
* Was dies nicht garantieren kann: Ein Administrator, der noch keine Authenticator-App hat, kann eine allein mit dem
  Passwort einrichten und einen Tag später Techniker anlegen. Zustand nennt solche Administratoren, solange die
  Installation Techniker hat (4.10.1), und DENIS kündigt das Einrichten oder Abschalten einer Authenticator-App jedes
  Administrators auf jedem Benachrichtigungskanal an, sodass die Einrichtung eines Fremden sofort gesehen wird.
  Richten Sie Ihre eigene Authenticator-App gleich nach der Installation ein und verlangen Sie unter *Einstellungen,
  Anmeldesicherheit* einen zweiten Schritt für Administratoren. Das Abschalten Ihrer eigenen Authenticator-App braucht
  einen Code daraus oder einen Wiederherstellungscode (oder einen Nachweis in dieser Anmeldesitzung), nie nur das
  Passwort, auch auf der Seite *Benutzer*; ohne beides entfernt sie ein anderer Administrator oder die Shell (`denis
  user reset-mfa`). Eine App, die dieser Server nicht mehr öffnen kann (sein Schlüssel ging verloren), wird mit einem
  Wiederherstellungscode, von einem anderen Administrator oder aus der Shell abgeschaltet. Das Entfernen der App eines
  Administrators auf der Seite *Benutzer* und das Ernennen eines Benutzers mit App zum Administrator werden ebenfalls
  auf jedem Kanal angekündigt.
* Ein hier angelegter oder mit neuem Passwort versehener Techniker muss bei der ersten Anmeldung auf der
  Operator-Seite ein eigenes Passwort wählen (4.10.0): Bis dahin antwortet jede Operator-Route außer Anmeldung,
  Abmeldung und Passwortänderung `operator_password_change_required`, und nichts (kein Kunde, kein Mandant) kann
  geöffnet werden. Dasselbe gilt seit 4.10.1 für ein Passwort aus `denis operator add` und `denis operator
  reset-password`; vorher angelegte Konten werden nicht gefragt. Die Liste *Techniker* zeigt, wer es noch nicht getan
  hat.

Eine mit `denis operator ...` vorgenommene Änderung bei laufendem DENIS wird bei der nächsten Anfrage gesehen, ohne Neustart (4.9.0: Der
Control Store `control.db` wird beim ersten Start angelegt).

### Wo Kundenkonsolen ausgeliefert werden: die Portal-Domain

Eine Kundenkonsole führt Seiten aus, die vom eigenen Master des Kunden ausgeliefert werden. Wird dieser Master je übernommen, laufen diese Seiten im
Browser Ihres Technikers. DENIS empfiehlt daher, Kundenkonsolen auf einer **eigenen Domain** getrennt von der Ihrer
Konsole auszuliefern (`portal.example` neben `denis.example`), mit:

* einem **Wildcard-Zertifikat** für `*.portal.example`. DENIS beschafft keine Zertifikate. Geben Sie der Konsole entweder ein
  Zertifikat, dessen Namen die eigene Adresse der Konsole und `*.portal.example` enthalten (`--tls-cert` und `--tls-key` oder
  *Einstellungen, Anmeldung & Sicherheit, HTTPS-Zertifikat*; die erzeugte lokale CA deckt nur die eigenen Namen der
  Konsole ab), oder terminieren Sie TLS in einem
  Reverse Proxy, der das Wildcard-Zertifikat hält und den ursprünglichen `Host`-Header weitergibt (siehe
  [Bereitstellung](deployment.md#die-oberfläche-sicher-erreichen-https-ist-standardmäßig-an));
* einem **Wildcard-DNS-Eintrag** `*.portal.example`, der auf diesen Listener zeigt;
* der unter der Operator-Seite, *Portal-Domain*, oder mit `denis msp portal --domain portal.example` gesetzten Domain.

Ein kleiner MSP darf stattdessen die eigene Domain seiner Konsole verwenden. DENIS bittet Sie dann, das Risiko zu bestätigen
(`denis msp portal --allow-same-domain` oder das Kästchen auf der Operator-Seite), und behält den verbleibenden Schutz:
Host-only-`__Host-`-Cookies, an die Sitzung des Technikers gebunden, eine strenge Content Policy und kein Teilen von Cookies. DENIS lehnt immer
eine Kundenadresse ab, die der Adresse Ihrer Konsole entspricht oder darunter liegt, und eine auf der registrierbaren Domain Ihrer Konsole,
sofern die Bestätigung nicht gesetzt ist (eine Heuristik ohne Public-Suffix-Liste). Was auf einer geteilten Domain kein Header verhindern kann:
Eine feindliche Kundenseite kann ein Cookie für die gemeinsame Elterndomain setzen (Cookie Tossing). Seit 4.10.0
heißen das Sitzungscookie der Konsole und das eigene Operator-Cookie des Technikers hinter TLS `__Host-denis_session` und
`__Host-denis_operator`, was ein solches Cookie nicht setzen, ersetzen oder überschatten kann (bei reinem HTTP behalten sie ihre alten Namen und
dieser Schutz gilt nicht; [Einzelheiten](security.md#das-sitzungscookie-4100)). Eine eigene Domain ist dennoch die stärkere
Einrichtung: Verwenden Sie eine, wenn Sie können.

### Einen Kunden hinzufügen

**In der Konsole (4.4; 4.10.0: ohne Operator-Anmeldung).** *Einstellungen, MSP*, *MSP-Kunden*. Seit 4.10.0 tut das der Konsolenadministrator der Installation direkt mit der Konsolensitzung, unter demselben Nachweis wie bei den Technikern
(eine Authenticator-App auf Ihrem Konto, ein Code daraus in den letzten 10 Minuten, Ihr Passwort in derselben Anfrage; der
Dialog *Bestätigen Sie, dass Sie es sind* fragt nach dem Fehlenden); das Operator-Anmeldefeld ist weg. Es gelten dieselben Regeln und dieselben
Audit-Aktionen wie auf der Operator-Seite (`operator.msp.customer_add`, `.invite`, `.invite_revoke`, `.member_set`,
`.customer_update`, `.customer_remove`, `.defaults`, `.portal`, `.key_rotate`), mit Ihrem Konsolennamen als Handelndem und
`"via": "console"` im Detail; eine hier erstellte Einladung vermerkt `console:<your name>` als Ersteller. Aus der
Konsole setzen Sie auch, wer einen Kunden öffnen darf (*Techniker*), sperren oder setzen ihn fort, entfernen ihn (mit eingetipptem Namen), setzen die
Portal-Domain und rotieren den Signaturschlüssel. Der frühere Kopplungscode, das Senden von Regeln und das Senden von Listen bleiben auf der Operator-Seite. `--no-msp-console-admin` lehnt auch diese Änderungen ab. Setzen Sie zuerst
die Adresse, mit der sich Ihre Kunden verbinden, und, falls Ihr Agenten-Listener eine private CA verwendet, deren SHA-256 und die Adresse dieser
Konsole, die das Zertifikat unter `/tls/ca.pem` veröffentlicht (*Adressen für Einladungen*; sie gehen in jede Einladung). Die
Konsole des Kunden holt das Zertifikat von dieser Adresse, nachdem die vier Wörter gepasst haben, und verwendet es nur, wenn sein SHA-256
genau der in der Einladung ist; die Kopplung und jede spätere Verbindung werden dann allein gegen dieses Zertifikat geprüft. Dann *Kunden hinzufügen*: der Name, die eigene Konsolenadresse des Kunden (optional: nur verwendet,
um den Link zu bilden), die vorgeschlagene Zugriffsstufe (standardmäßig *Nur lesen*), was Sie als Regeln senden dürfen, und die Techniker, die den
Kunden öffnen dürfen.

**Der Dialog seit 4.10.0.** *Kunden hinzufügen* zeigt drei Felder: den **Namen** (das einzige Pflichtfeld), den **vorgeschlagenen
Zugriff** (*Nur lesen*) und eine **Notiz** nur für Sie (nie an den Kunden gesendet; *Notiz* in der Zeile ändert sie). Unter
*Mehr*: die Konsolenadresse des Kunden (für einen anklickbaren Link), der Haken *Dieser Kunde betreibt ein DENIS älter als
4.6.2* (er erzeugt einen `dml2.`-Code; ohne ihn ist der Code `dml3.`), die Techniker, die ihn öffnen dürfen (hier ist niemand vorausgewählt;
die Liste sagt dann *Noch kein Techniker darf diesen Kunden öffnen*), die Regeln, die Sie senden dürfen, die Kunden-ID, seine Portal-Adresse und die Relay-ID. Die Adresse, mit der sich Kunden verbinden, steht nicht im Dialog: Sie kommt aus *Adressen für
Einladungen*. Ist keine gespeichert, fragt *Kunden hinzufügen* zuerst danach, vorausgefüllt mit einem Vorschlag (der Host der öffentlichen
Adresse dieser Konsole und der Port, auf dem DENIS für Kunden lauscht); prüfen Sie den Port, wenn DENIS hinter NAT steht, speichern Sie ihn
einmal (dieselbe Bestätigung), und der Dialog öffnet sich. Das Ergebnis wird einmal angezeigt: die **vier Wörter** zum Vorlesen am Telefon (senden Sie sie nicht mit dem
Link; sie werden nur jetzt angezeigt und nirgends aufbewahrt, gehen sie verloren, erstellen Sie eine neue Einladung), der **Link**, der **QR-Code** und
der Code, **24 Stunden** gültig und **einmal** verwendbar. Das Erstellen einer Einladung ändert nichts, was schon funktioniert: Ein bereits
gekoppelter Kunde behält seine Verbindung, bis die neue Einladung verwendet wird (sie verlangt *replace*), und eine nie verwendete,
abgelaufene oder widerrufene Einladung lässt alles, wie es war. Die Kundentabelle zeigt je
Kunde die Einladung (ausstehend, abgelaufen, widerrufen), ob er gekoppelt ist und wann er zuletzt gesehen wurde, die gemeldete Stufe, seine
Lizenz (abgedeckt, eigene, nicht abgedeckt) und seine aktiven Geräte (nur Zahlen). *Neue Einladung* widerruft eine ausstehende und erstellt eine
neue; *Einladung widerrufen* beendet sie sofort. Die Operator-Seite funktioniert weiter wie bisher.

**Auf den Kunden warten (4.10.0).** Die Einladung bleibt in einem Panel offen: *1* der Link (mit *Kopieren* und dem QR-Code),
*2* die vier Wörter zum Vorlesen am Telefon, *3* die Wartezeile, die alle 5 Sekunden fragt, solange das Panel offen und die
Seite sichtbar ist: *Warten auf den Kunden, 23 h übrig. Falsche Wörter versucht: 0 von 5*. Sie wechselt von selbst zu *Gekoppelt um 14:12
von 203.0.113.7. Warten auf seine erste Verbindung*, dann *Gekoppelt um 14:12 von 203.0.113.7. Von ihm gewählte Stufe: Nur lesen.
Gekoppelt und verbunden. Warten auf die ersten Geräte und Warnungen* und hört bei *Gekoppelt. Geräte und Warnungen treffen ein:
letzte Kopie 14:13* mit dem Beobachten auf. Sie endet mit *Jemand hat fünfmal falsche Wörter versucht. Diese Einladung ist beendet: Erstellen Sie eine neue und senden Sie
den Link auf anderem Weg* oder *Die Einladung ist abgelaufen*. *Gekoppelt* stammt nur aus den eigenen Aufzeichnungen des MSP (die Einladung wurde
verwendet und das DENIS des Kunden hat sich dann verbunden), nie aus dem, was der Kunde meldet. Die vier Wörter verschwinden von der Seite, wenn
die Einladung beansprucht oder beendet ist und wenn das Panel geschlossen wird. Die Adresse nach *von* ist die, von der der Listener dieses DENIS
die Beanspruchung kommen sah: hinter einem Reverse Proxy ist es die des Proxys, und sie ist nie ein Beweis, wer gekoppelt hat.

**Immer ein Link, eine fertige Nachricht und ein Befehl (4.10.0).** Hat diese Konsole eine öffentliche https-Adresse
(`--public-url`), hat jede Einladung auch einen Link auf die **Beitrittsseite** dieser Konsole,
`https://<your console>/join#<code>`; das Panel zeigt ihn als den Link, wenn Sie keine Adresse der eigenen
Konsole des Kunden angegeben haben, und der QR-Code enthält ihn. Der Code steht im Teil nach `#`, den ein Browser an keinen Server sendet, nicht einmal an
Ihren. Die Beitrittsseite braucht keine Anmeldung und enthält keine Daten Ihrer Installation: Sie zeigt die Adresse Ihrer Konsole groß (der
Kunde sieht *Ihre* Domain in der Adresszeile, bevor er etwas tut, was die eine Prüfung ist, die gegen eine falsche
Einladung hilft), *Code kopieren* mit den drei Klicks zum Einfügen (Einstellungen, MSP-Verwaltung) und ein Feld *Adresse Ihres
DENIS*, das `https://<what they typed>/#join=<code>` öffnet. Nichts anderes benennt, wohin es geht: kein Teil der eigenen Adresse der
Seite, keine Query und kein Header, sodass die Seite niemanden woandershin schicken kann. Die Seite stellt gar keine Anfrage (ihre Content
Policy sagt `connect-src 'none'` und `form-action 'none'`), sendet keinen Referrer und hat kein Inline-Skript; sie wird nur auf
Ihrer Konsole ausgeliefert, nie auf der Portaladresse eines Kunden, und der MSP-Kanal darf sie nie aufrufen. *Nachricht kopieren* kopiert einen
fertigen Text für den Administrator des Kunden: was zu tun ist (den Link öffnen oder den Code einfügen) und bis wann; er enthält nie
die vier Wörter. Für einen Kunden, der nur eine Shell hat, enthält *Für einen Kunden ohne Konsole* einen Befehl,
`DENIS_LINK_CODE='<code>' denis msp-link connect --level read --phrase "<the four words>"`, mit der vorgeschlagenen Stufe;
die vier Wörter stehen nicht darin, der Kunde tippt sie an die Stelle des Platzhalters.

**Was die Kundenliste sagt (4.10.0).** Ein Satz je Kunde, nur aus Ihren eigenen Aufzeichnungen (die Einladung, wann
der Kunde zuletzt verbunden war, wann seine Geräte und Warnungen zuletzt eintrafen); die Übersicht führt ihn als `state`:

| `state` | Satz |
|---|---|
| `invitation_pending` | Warten auf den Kunden (23 h übrig). Falsche Wörter versucht: 0 von 5. |
| `paired_not_connected` | Gekoppelt um 14:12 von 203.0.113.7. Warten auf seine erste Verbindung. |
| `waiting_first_data` | Gekoppelt und verbunden. Warten auf die ersten Geräte und Warnungen (die ersten 3 Minuten nach der Kopplung). |
| `no_data` | Gekoppelt und verbunden, aber es kommen keine Geräte oder Warnungen an. Die Konsole des Kunden sagt unter Einstellungen, MSP-Verwaltung warum (der Spiegel ist vielleicht aus oder auf einige Standorte beschränkt). |
| `older_customer` | Gekoppelt und verbunden. Keine Geräte oder Warnungen: Der Kunde betreibt ein DENIS älter als 4.10.0, bei dem der Spiegel von Hand auf seinem Host eingerichtet wird (`--report-to`). |
| `receiving` | Gekoppelt. Geräte und Warnungen treffen ein: letzte Kopie 14:27. |
| `stale` | Verbunden, aber die letzten Geräte und Warnungen sind älter als 15 Minuten. |
| `waiting_first_data`, `no_data`, `older_customer`, `receiving` oder `stale`, seit 10 Minuten ohne Verbindung | Gekoppelt, aber seit 14:27 nicht verbunden. Prüfen Sie, ob das DENIS des Kunden läuft und Sie erreicht. (4.10.1, in der Konsole; `state` behält seinen Wert, `online` und `last_poll_at` sagen es) |
| `invitation_wrong_words`, `invitation_expired`, `invitation_revoked` | Die Einladung ist beendet (fünf falsche Wörter, abgelaufen, widerrufen). |
| `suspended`, `not_paired` | Von Ihnen gesperrt; nie eingeladen oder verbunden. |

**Was der Kunde sagt (4.10.0).** Ein Kunde auf 4.10.0 oder neuer sagt in jeder Runde seiner Verbindung auch, was sein
Spiegel tut (der Zustand und Grund aus seinen eigenen Einstellungen, MSP-Verwaltung: aus, wartet, sendet, angehalten oder schlägt fehl, mit dem
Grund wie ausgeschaltet oder auf einige Standorte beschränkt). Wo Geräte und Warnungen fehlen oder alt sind (`waiting_first_data`,
`no_data`, `stale`), fügt der Satz es hinzu, immer gekennzeichnet: *Der Kunde sagt: Spiegel aus (ausgeschaltet)*. Das ist nur
Anzeige: Es entscheidet nie den Zustand, der aus Ihren eigenen Aufzeichnungen kommt, und ein Kunde kann dort alles sagen. Es wird im
Speicher des laufenden Programms behalten (`customer_says` der Übersicht), sodass es nach einem Neustart mit der nächsten Verbindung
des Kunden zurück ist; ein älterer Kunde sagt nichts, und ein älterer MSP ignoriert es.

Eine Zeile, deren Kunden niemand öffnen darf, sagt *Noch kein Techniker darf diesen Kunden öffnen*. Die 3 und 15 Minuten sind
Vermutungen. Aus einer Shell: `denis msp customer list` hat die Spalten *INVITATION*, *MIRROR LAST* und *STATE* (und *LAST POLL*,
wann er zuletzt verbunden war), und `denis msp customer status acme` gibt den Satz mit den Aufzeichnungen dahinter aus (wann und
von wo er gekoppelt hat, letzte Abfrage, letzte Kopie, Version, Notiz).

![Einstellungen, MSP-Kunden: die Kunden, ihr Zustand, die gemeldete Stufe und die aktiven Geräte, die jeder meldet](../../docs/img/msp-customers.png)

![Der Dialog Kunden hinzufügen](../../docs/img/msp-add-customer.png)

![Die Einladung, einmal angezeigt: die vier Wörter zum Vorlesen am Telefon, der Link und der Code](../../docs/img/msp-invitation.png)

Aus einer Shell, mit derselben Wirkung:

```
denis msp defaults set --ingest-url https://msp.example:9000 [--ca-sha256 <hex> --ca-url https://msp.example:8443]
denis msp defaults show
denis msp customer add acme --name "Acme" --host acme.portal.example
denis msp customer invite acme [--replace] [--address https://denis.acme.example:8443] [--code dml3|dml2]
denis msp customer list
denis msp customer status acme
```

`denis msp defaults set` (4.10.0) speichert dieselben drei *Adressen für Einladungen* wie die Konsole, mit denselben Regeln
(nur https, eine private CA braucht die Adresse, die sie veröffentlicht); `--url` und `--ca-sha256` von `customer add` und
`customer invite` überschreiben sie weiterhin für eine Einladung.

**Portalnamen (4.10.1).** Ein Portalname, den ein Kunde hatte, während er verbunden war, wird nie einem anderen
Kunden, einem Mandanten oder Ihrer eigenen Konsole gegeben, auch nicht, nachdem der Kunde entfernt wurde
(`portal_name_used`): Seine Seiten liefen unter diesem Namen in den Browsern Ihrer Techniker. Derselbe Kunde kann
seinen eigenen Namen zurücknehmen; ein Kunde, der entfernt und wieder hinzugefügt wird, ist ein neuer und braucht
einen neuen Namen. Der Name eines Kunden, der nie verbunden war, ist wieder frei.

`customer add` erzeugt ab 4.11.0 von selbst eine Einladung (`--invite` wird weiterhin angenommen und ändert nichts).
Vorher gab es den früheren `dml1.`-Kopplungscode aus, wenn `--invite` nicht angegeben war: Ein Skript, das seine
Ausgabe liest, findet jetzt einen `dml3.`-Code und die vier Wörter. Leitet der Kunde bereits mit `--report-to` weiter
und Sie verwenden seine Relay-ID erneut, wird jenes Token ersetzt, wenn der Kunde die Einladung annimmt; geben Sie der
Verwaltungsverbindung stattdessen eine eigene ID (`--relay-id acme-link`), damit beide weiter funktionieren.

Beide geben die vier Wörter, den langen Fingerabdruck und den Code aus (und einen Link, wenn `--address` angegeben ist).

**Welcher Code (4.6.2; 4.10.0).** Eine Einladung ist ein `dml3.`-Code, dessen vier Wörter auch die Adresse darin abdecken, sodass der
Kunde sie nicht vergleichen muss. Seit 4.10.0 gilt das auch, wenn die Version des Kunden nicht bekannt ist (ein neuer
Kunde oder einer, der sich nie verbunden hat); vorher bekam ein solcher Kunde `dml2.`. Ein Kunde, der ein DENIS älter als
4.6.2 gemeldet hat, bekommt von selbst einen `dml2.`-Code; bei einem neuen Kunden, von dem Sie wissen, dass er 4.4 bis 4.6.1 betreibt, haken Sie *Dieser Kunde betreibt ein DENIS älter
als 4.6.2* an (`--code dml2`): Lesen Sie dem Kunden dann auch die Adresse vor (die Einladung zeigt sie). Ein älteres DENIS, dem ein
`dml3.`-Code gegeben wird, sagt, der Code sei nicht gültig, oder übernimmt ihn nicht aus dem Link. In der API behält `code: "auto"` seinen Namen;
nur seine Bedeutung bei unbekannter Version hat sich geändert. Ein `dml2.`-Code wird für einen Kunden abgelehnt, der `dml3.` prüfen kann (`dml3_required`). Die Kundentabelle zeigt die Version der letzten Einladung jedes Kunden.

**Der frühere Code** ist nur für einen Kunden mit DENIS 4.10 oder älter: Ab 4.11.0 koppelt ein Kunde mit einer
Einladung (`dml3.`) und lehnt diesen ab. Auf der Operator-Seite (`/operator.html`), als Administrator des
Standardmandanten mit einem in den letzten 10 Minuten nachgewiesenen zweiten Faktor: *Ihre Kunden verwalten, Einen
Kunden hinzufügen* (die Shell erzeugt ab 4.11.0 nur Einladungen). Sie zeigt den **Kopplungscode** einmal und den
**Schlüssel-Fingerabdruck**. Geben Sie den Code dem Administrator des Kunden (er enthält ein Geheimnis) und **lesen
Sie ihm den Fingerabdruck am Telefon oder persönlich vor**: Er vergleicht ihn vor dem Koppeln. Dieser Code kann keine
private CA benennen: Verwenden Sie dafür eine Einladung (`dml2.` oder `dml3.`). Leitet der Kunde bereits mit
`--report-to` weiter und Sie verwenden seine Relay-ID erneut, wird kein neuer Code erzeugt (sein Token bleibt); geben
Sie der Verwaltungsverbindung stattdessen eine eigene ID (`acme-link`), sodass Relay und Kanal je ihr Token behalten.

Dann geben Sie jedem Techniker eine Rolle bei dem Kunden (`denis msp customer grant alex acme editor` oder *Wer es öffnen darf* auf
der Operator-Seite): `viewer`, `editor` oder `admin`. Die Rolle engt nur ein, was der Kunde gewährt hat.

### Ihre Lizenz deckt Ihre Kunden ab

Jede Lizenz kann als MSP-Lizenz wirken; es gibt keine eigene Edition. Die mit Ihnen verbundenen Master Ihrer Kunden
sind durch Ihre Lizenz abgedeckt (sie brauchen keine eigene), und ihre aktiven Geräte werden Ihrem Pool hinzugefügt: Ihre eigenen
aktiven Geräte, die gemeldeten Zahlen Ihrer abgedeckten Kunden (nur Zahlen: keine Gerätedaten) und die Ihrer Mandanten. Die
Zahl jedes Kunden steht auf der Operator-Seite unter *Kunden*, mit der Angabe, ob er abgedeckt ist, eine eigene Lizenz hat
(dann ist er nicht in Ihrem Pool) oder nicht abgedeckt ist. Der Spiegel eines Kunden (`--report-to`) wird als das Größere aus
der gemeldeten Zahl und der eigenen Zählung des Spiegels gezählt und gehört nicht zu Ihrer eigenen Liste. Über der Obergrenze wird nur Ihre eigene Liste
gekürzt (nie unter 100 Geräte); Kunden sind nie betroffen. Ein MSP mit Community-Edition kann keine
Kunden abdecken. Siehe [Lizenzierung](licensing.md#von-der-msp-lizenz-abgedeckte-msp-kunden).

### Einen Kunden öffnen

Der Techniker meldet sich auf Ihrer Konsole (`/operator.html`) mit Passwort und zweitem Faktor an, sieht die Kunden, die er
öffnen darf (Online-Zustand, Version, die vom Kunden zuletzt gemeldete Stufe: nur Anzeige), und drückt **Öffnen**. DENIS gibt
dem Browser eine einmal verwendbare Adresse auf dem Portal-Host des Kunden (60 Sekunden gültig). Diese Adresse zeigt zuerst eine Seite „Sie öffnen den Kunden als Techniker“ und
wartet auf einen Klick im selben Browser (sodass ein an einen Kollegen geschickter Link oder eine gefälschte Anfrage von einer anderen Website niemanden
anmeldet). Der Klick setzt ein `__Host-`-Cookie und zeigt die Konsole des Kunden. Das Banner nennt den Techniker und den MSP.

Ist der Master des Kunden nicht verbunden, sieht der Techniker eine Seite, die sagt, wann er zuletzt verbunden war, mit einem Link zu
den gespiegelten Geräten und Warnungen (nur lesend). Nichts wird eingereiht.

**Zwei Tabs.** Ein Konsolen-Tab arbeitet in dem Kunden, für den er geöffnet wurde. Wählt der Techniker in einem
anderen Tab einen anderen Kunden, wird die nächste Anfrage des ersten Tabs (auch eine Lesung) mit `409
tenant_switched` abgelehnt: Seine Dialoge schließen, seine Aktualisierung stoppt, und ein Banner bietet an, ihn in den
nun gewählten Kunden neu zu laden. Nichts, was er noch auf dem Bildschirm hatte, erreicht den anderen Kunden. Arbeitet
der Techniker in keinem Kunden mehr (abgemeldet oder in einem anderen Tab zurück zur Kundenliste, die Sitzung
abgelaufen, der Zugriff entzogen), wird der Tab mit `409 tenant_not_open` abgelehnt und nie aus den eigenen Daten des
MSP beantwortet; ein Tab der eigenen Konsole des MSP wird ebenso abgelehnt (`409 tenant_switched`), sobald in einem
anderen Tab ein Kunde gewählt wird. (Ein Client, der den Kunden des Tabs nicht sendet, etwa ein Skript, arbeitet wie
zuvor.)

### Verstärkte Bestätigung (Step-up)

Anfragen der Klassen Admin und Enforce (Benutzer, Token, Neustart, Aktualisierung, Durchsetzung, neue Administratoren) brauchen einen
Nachweis mit zweitem Faktor aus den letzten 10 Minuten. Ist er veraltet, zeigt die Kundenkonsole *Bestätigen Sie auf Ihrer MSP-Konsole* und
öffnet die Step-up-Seite Ihrer Konsole (`/operator.html#stepup=<customer>`) in einem eigenen Fenster, wo der
Code der Authenticator-App oder der Passkey geprüft wird. Passkeys funktionieren daher: Die Zeremonie läuft auf der eigenen
Adresse Ihrer Konsole, nie auf einer Portaladresse. Der Nachweis liegt im Speicher: Nach einem Neustart muss der Techniker erneut nachweisen.

### Schlüssel, Sperren, Entfernen

* `denis msp key rotate` (oder die Operator-Seite) erzeugt einen neuen Signaturschlüssel. Die Kunden folgen innerhalb von 7 Tagen von selbst
  (der alte Schlüssel signiert einen Hinweis auf den neuen). `--revoke-old` löscht den alten Schlüssel sofort: Jeder Kunde muss
  erneut mit einem neuen Code koppeln. Verwenden Sie es, wenn der Schlüssel durchgesickert sein könnte.
* *Sperren* (`denis msp customer suspend acme`) stoppt den Kanal des Kunden und verweigert das Öffnen. Seit 4.10.0 lehnt es auch
  den Spiegel des Kunden ab: `POST /api/v1/msp-sync` antwortet 403 mit dem Code `customer_suspended`, und die
  Konsole des Kunden sagt *Spiegel: schlägt fehl. Der MSP hat dieses DENIS abgewiesen*. Seine Kopien werden nach *Fortsetzen* wieder angenommen. Ein
  mit einem Relay-Token ohne entfernten Kunden gesendeter Spiegel (`--report-to` ohne Kopplung) ist nicht betroffen. *Entfernen*
  vergisst ihn und beendet mit `--revoke-token` auch seinen Spiegel.
* Ein Techniker, der sein Telefon verloren hat: `denis operator reset-factors <name>`.

### Was der MSP sendet und was zurückkommt

Die Methode, Pfad und Query, vier Header (`content-type`, `accept`, `accept-language`, `if-none-match`) und der Body,
mit dem Verbindungsschlüssel des MSP signiert, zusammen mit Identität und Rolle des Technikers und der Zeit seines
letzten Nachweises mit zweitem Faktor. Browser-Cookies und `Authorization`-Header gehen nie hinüber. Zurück kommen:
Status, Body und höchstens sechs Header (`content-type`, `content-disposition`, `etag`, `cache-control`,
`content-language` und, seit 4.7.0, `x-denis-next`, der die nächste Seite einer seitenweisen Liste wie der
Scanner-Befunde benennt). `Set-Cookie`, Weiterleitungen und die eigenen Sicherheitsheader des Kunden werden verworfen;
der MSP fügt eigene hinzu (eine Content Policy, die die Seite nur mit ihrer eigenen Portaladresse sprechen lässt, kein
Einbetten, kein Referrer, `nosniff`, Same-Origin-Isolation; nur die eigene Seite des Portals, die vor dem Öffnen eines
Kunden fragt, nennt ihre Adresse, dem Portal selbst).

Eine Änderung, die beim Kunden innerhalb von 30 Sekunden keine Antwort bekommt, wird mit `504 customer_timeout` mit
`may_have_committed: true` und „Die Änderung wurde möglicherweise ausgeführt: Prüfen Sie es, bevor Sie es erneut
versuchen“ beantwortet: Sie kann gelaufen sein, und eine Wiederholung ist eine neue Anfrage, die sie erneut ausführt.
Eine Anfrage, deren Handler beim Kunden fehlschlägt, wird mit `500 customer_error` beantwortet; der Kanal des Kunden
läuft weiter. Hat der Kunde eine Änderung angenommen und kam seine Antwort nie zurück (die Verbindung brach ab, oder
es dauerte länger, als der MSP wartet), antwortet die Konsole des MSP dasselbe: den Code des Fehlers,
`may_have_committed: true` und `rid`, die Anfrage-ID, die beide Audit-Protokolle haben (4.10.1). Dasselbe gilt für
einen Regel- oder Listen-Push, der nicht rechtzeitig Antwort bekommt.

Grenzen: 2 MiB Anfrage-Body, 16 MiB Antwort, 40 Sekunden je Anfrage, 32 Anfragen gleichzeitig je Kunde. Je Techniker
und Kunde: dauerhaft 20 Anfragen pro Sekunde, 2 Schreibvorgänge pro Sekunde und eine Pause von fünf Minuten nach 30
Ablehnungen vom Kunden. Beim Kunden: 60 Schreibvorgänge und 20 Admin- oder Enforce-Anfragen pro Minute. Jede Änderung
(`POST`, `PUT`, `PATCH`, `DELETE`) wird ins Audit-Protokoll des MSP geschrieben, mit Techniker, Kunde, Anfrage-ID und
Status, nie mit Bodys oder Query-Strings. Eine abgelehnte Anfrage eines angemeldeten Technikers wird mit ihrem Grund
geschrieben, höchstens einmal pro Minute je Grund und Kunde (kein Zugriff, Kunde gesperrt, zweiter Schritt fehlt, zu
viele Anfragen, zu groß, ein benutzter oder fremder Öffnungslink); eine Anfrage ohne Sitzung nennt niemanden und wird
nicht geschrieben. Lesungen werden gezählt und fünf Minuten nach der ersten zusammengefasst, und wenn der Techniker
geht; ein Neustart des DENIS des MSP verliert die Zählung höchstens dieser fünf Minuten.

## Wie eine Anfrage beurteilt wird

Die eigene Konsole des Kunden entscheidet und liest bei jeder Anfrage die Verbindungseinstellungen erneut (es gibt keinen Cache, der Not-Aus ist also die nächste Anfrage). Der Reihe nach: der Prozessschalter, die Verbindung und ihre Stufe, die gesperrten Techniker, die Klasse der
Route (jede Route hat eine; eine ohne wird abgelehnt), die Rolle des Technikers, das Alter des Step-ups für Admin und
Enforce, die angehakten Kästchen für Enforce, die Ratenbegrenzungen, die unantastbaren Administratoren, die Mitgenehmigung. Dann läuft die Anfrage durch die eigenen
Handler der Konsole als Benutzer `msp:<MSP>:<technician>`, unter jeder Prüfung, unter der ein lokaler Benutzer steht. Eine Fernanfrage wird nie
so behandelt, als käme sie von der lokalen Maschine.

## Was nicht möglich ist

* Eine Signatur beweist, dass der Master des MSP die Identität eines Technikers behauptet hat, nicht dass eine bestimmte Person an der
  Tastatur saß. Ihr Audit-Protokoll beweist, dass der MSP gefragt hat.
* Ein Kunde, der offline ist, kann nicht geändert werden, und Anfragen werden nicht eingereiht.
* Kundenkonsolen werden nicht verschachtelt: Ein MSP kann keinen Kunden verwalten, der selbst Fernkunde eines MSP ist, und eine
  Wiederverkäuferkette ist nicht gebaut.
* Große Uploads (über 2 MiB) werden abgelehnt: Machen Sie sie in der eigenen Konsole des Kunden. Die eine Ausnahme
  ist, ab 4.11.0 auf beiden Seiten, eine [Konfigurationsdatei](config-files.md) von bis zu 8 MB (8 MiB), je Kunde eine
  zur gleichen Zeit; an einen älteren Kunden wird sie mit `413` und dem `code` `upload_needs_newer_customer`
  abgelehnt.
* Ein MSP je Kunde und nur der Standardmandant des Kunden.
* KI-Assistenten (MCP, Experimentell) gehen nie durch den Verwaltungskanal. Der eigene Administrator des Kunden schaltet
  MCP an der Konsole des Kunden ein und erstellt das Token des Assistenten; ein Assistent liest je Konversation einen Kunden,
  mit dem Token dieses Kunden. Ein Techniker darf die MCP-Einstellungen lesen, die Aufrufdateien auflisten und prüfen und MCP abschalten
  (Stufe Admin), nie einschalten oder die Dateien exportieren ([KI-Assistenten (MCP)](mcp.md)).
* Das „Verwaltung erlauben“ mit einem Klick für einen Kunden, der bereits mit `--report-to` weiterleitet, ist nicht gebaut: Ein solcher
  Kunde koppelt wie jeder andere mit einem neuen Kopplungscode.

## Versionen

Der Kunde liefert seine eigene Konsole aus und führt seine eigene API aus, sodass der MSP nichts über die Routen des Kunden wissen muss: Ein neuerer
MSP und ein älterer Kunde mit 4.1 (oder umgekehrt) funktionieren einfach. Nur das Kanalprotokoll ist versioniert (diese und die
vorherige Version werden verstanden). Ein Kunde, der älter als 4.1 ist, hat keine Verwaltung und leitet weiterhin an den Spiegel weiter.

## Sicherheitshinweise

* **Portalnamen** (4.10.1). Eine auf einer Portaladresse ausgelieferte Konsole kann keinen Service Worker
  installieren, und dem Browser wird gesagt, zu vergessen, was die Seite gespeichert hat, wenn der Techniker geht oder
  die Sitzung endet. Geben Sie jedem Kunden einen eigenen Portalnamen, und verwenden Sie den Namen eines entfernten
  Kunden nicht für einen anderen. Das Passwort des MSP wird nie auf einer Portaladresse eingegeben.
* Ab 4.10.1 gehören das Branding und Logo eines Kunden, seine Lizenz, die Einstellungen der Dienstabfrage und die
  Agent-Aktualisierungen zur Klasse Admin: Die Verbindung braucht dafür die Stufe Vollzugriff.
* Die Zahl der Anfragen, die eine Verwaltungsverbindung pro Minute bringen darf, ist begrenzt, ab 4.10.1 auch die der lesenden (`429`, `code` `msp_rate_limited`).
* Der Kanal wird vom Kunden aufgebaut, vom MSP signiert (Ed25519), mit einem Wiedereinspiel-Fenster von zwei Minuten, einer Nonce-Menge, einem Body-Hash und einer Verbindungs-ID, die passen muss. Ein Rahmen, der eines davon nicht erfüllt, wird nie ausgeführt. Eine Änderungsanfrage
  braucht außerdem ihre Quittung in der Datenbank des Kunden (eine Stunde aufbewahrt), sodass sie einmal angenommen wird, auch über einen Neustart und einen
  Wechsel des aktiven Knotens hinweg (die Quittung beweist die Annahme, nicht dass die Änderung vorgenommen wurde: siehe Hochverfügbarkeit).
* Jede Route der Kundenkonsole hat eine Klasse (Read, Configure, Admin, Enforce oder Never); ein Vollständigkeitstest
  lässt den Build scheitern, wenn eine Route keine hat, und eine Route ohne Klasse wird zur Laufzeit abgelehnt.
* Versiegelte Geheimnisse verlassen den Kunden nie: Keine API gibt sie zurück. Gespeicherte
  [Konfigurationsdateien](config-files.md) verlassen ihn, wenn ein Techniker mit Vollzugriff eine herunterlädt: Jedes
  Herunterladen braucht einen zweiten Faktor aus den letzten 10 Minuten und steht im Audit-Protokoll des Kunden, bevor
  die Datei gesendet wird.
* Wird der Master des MSP übernommen, kann ein Angreifer bei jedem Kunden das tun, was dieser Kunde erlaubt hat, solange er online
  ist und innerhalb der Ratenbegrenzungen, und jede Handlung erscheint im Audit-Protokoll und Banner dieses Kunden. Der Kunde kann lokal trennen und
  sich erholen, weil seine Administratoren, Anmelderichtlinie, sein Audit-Protokoll und seine Backups nicht aus der Ferne angerührt werden können.
* Wird der Master eines Kunden übernommen, kann er den MSP belügen (wie schon immer) und dem Techniker feindliche Seiten ausliefern,
  was die getrennte Portal-Domain, die `__Host-`-Cookies und die Content Policy des Proxys eindämmen.

Siehe auch [Sicherheit](security.md#msp-verwaltung) und [Bereitstellung](deployment.md#msp-fernverwaltung-des-eigenen-masters-eines-kunden).

## Befehle

| Befehl | Wo | Was |
| --- | --- | --- |
| `denis msp customer add\|list\|remove\|set-hosts\|suspend\|resume\|grant\|revoke` | MSP | Kunden, ihre Adressen und wer sie öffnen darf |
| `denis msp key rotate [--revoke-old]` · `denis msp key show` | MSP | Der Signaturschlüssel und der Fingerabdruck, den Kunden vergleichen |
| `denis msp coverage [--set FILE \| --clear]` | MSP | Das Zertifikat des Herstellers, dass Ihre Lizenz Ihre Kunden abdeckt ([Lizenzierung](licensing.md#von-der-msp-lizenz-abgedeckte-msp-kunden), 4.10.1) |
| `denis msp portal [--domain D \| --clear] [--allow-same-domain \| --no-same-domain]` | MSP | Wo Kundenkonsolen ausgeliefert werden |
| `denis operator reset-factors <name>` | MSP | Die zweiten Faktoren eines Operators entfernen |
| `denis operator require-factor [on\|off]` | MSP | Von jedem Operator einen zweiten Faktor verlangen, auch in den Mandanten dieser Installation (4.10.1) |
| `denis msp-link connect\|off\|status` | Kunde | Aus einer Shell koppeln (`--mirror on\|off`, seit 4.10.1 Standard aus), der Not-Aus, der Zustand |
| `denis msp-link mirror on\|off` | Kunde | Der Spiegel der Geräte und Warnungen beim MSP (4.10.0) |
| `denis run --no-msp-management` · `DENIS_NO_MSP_MANAGEMENT=1` | beide | Die Funktion für den Prozess abschalten |

<!-- source-sha256: c8414c2dcee76c91b4121d03d2de85eea9993e332e715fcf0d68c07f0cabf5a8 -->
