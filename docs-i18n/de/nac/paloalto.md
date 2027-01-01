# Durchsetzung: Palo Alto Networks PAN-OS

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/paloalto.md).*

Status: **Verifiziert auf Palo Alto PA-220, PAN-OS 10.1.14-h9: Gerät blockieren über die dynamische Gruppe, Aufheben, automatischer Ablauf, Verlängern, Sitzungen beenden, Quarantäne über die dynamische Gruppe (hinein und heraus in etwa 10 s), das Überleben des Tags bei einem Neustart der Firewall mit aktiver Sperre, einen Datenfluss sperren über die statische Regel und einen Commit (langsam: Minuten); nicht getestet: das erneute Registrieren eines verlorenen Tags auf der Hardware, HA, IPv6, die Sperre über die statische Adressgruppe und die statische Quarantänegruppe.** Eine Sperre über die dynamische Gruppe zählt erst als wirksam, wenn die Gruppe auf der Firewall die Adresse aufführt (`show object dynamic-address-group`); DENIS wartet darauf insgesamt bis zu 20 Sekunden, beendet danach die offenen Sitzungen und zeigt die Aktion als nicht bestätigt, wenn die Gruppe die Adresse nie aufführt (das Tag bleibt). Eine Firewall, die dieses Lesen ablehnt, wird nicht erneut gefragt: Die Aktion ist nicht bestätigt, mit dem Text „DENIS could not read the group membership from this firewall“, und die stündliche Prüfung lässt nur die Zeilen dieser Gruppe so, wie sie sind. Die Antwort der XML-API auf dieses Lesen wurde auf dem PA-220 erfasst (leer ohne Sperre, die gesperrte Adresse während einer aufgeführt), und die Tests von DENIS verwenden diese Antworten; die Sperre mit der Wartezeit aus 4.2.1 wurde noch nicht durchgängig auf der Hardware ausgeführt. Sitzungen beenden wurde getestet: Eine offene SSH-Sitzung wurde getrennt, und DENIS meldete Done in 3 Sekunden. Auf der Werkbank gemessen (2026-10-20): *Verbindung testen* fand den Match der dynamischen Gruppe, die Sperrregel an erster Stelle und die User-ID-API als erlaubt; *Gerät blockieren* über die dynamische Gruppe wirkte innerhalb von 10 Sekunden (ein API-Tag, kein Commit), und sein Aufheben dauerte 8 Sekunden; *Verbindung sperren* über die statische Sperrregel mit Commit funktionierte, und ihr vorzeitiges Aufheben dauerte etwa 2,5 Minuten (der Commit). Die verifizierten Aktionen tragen kein *Experimentell*-Kennzeichen und brauchen keine der beiden Laboreinstellungen (4.2). Alles Weitere unten wurde aus der veröffentlichten XML-API-Dokumentation von PAN-OS gebaut und gegen eine nachgebildete Firewall in den eigenen Tests von DENIS geprüft und bleibt *Experimentell*. Die Antworten der User-ID-API, die die nachgebildete Firewall gibt, wurden von demselben PA-220 übernommen. Die Menünamen unten können sich zwischen PAN-OS-Versionen leicht unterscheiden; Ihr erster Test, wie beschrieben, wird es zeigen.

Laborbetrieb: *Gerät blockieren* über die dynamische Adressgruppe und *Verbindung sperren* sind auf echter Ausrüstung validiert und brauchen keine Laboreinstellung. Die Host-Sperre über die statische Adressgruppe ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die anderen Aktionen (Quarantäne über die statische Gruppe) brauchen zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

## Schnelleinrichtung ohne Commits (empfohlen, 4.2)

DENIS sperrt ein Gerät, indem es über die PAN-OS-**User-ID-XML-API** (`type=user-id`) **sein eigenes Tag** für die Adresse
des Geräts registriert. Eine **dynamische Adressgruppe**, die Sie einmal anlegen und deren einziger Match dieses Tag ist, nimmt die Adresse
sofort auf, und **Ihre Sperrregel**, die die Gruppe verwendet, übernimmt das Sperren. Nichts geht in die Candidate-Konfiguration, daher gibt es
für eine Sperre oder ein Aufheben **keinen Commit**: Die Zeit bis zur Sperre beträgt Sekunden, nicht die Minuten, die ein Commit auf einem PA-220 braucht. Dies ist
die Standardmethode für *Gerät blockieren* und *Quarantäne*, wo immer sie eingerichtet ist; die statische Adressgruppe (unten) bleibt als
Ausweichweg, den Sie ausdrücklich wählen.

**Die Tags von DENIS sind seine eigenen.** Jede DENIS-Installation verwendet `denis-blocked-<id>` und `denis-quarantine-<id>`, wobei `<id>`
der sechsstellige Eigentümer-Tag der Installation ist; das Konnektorformular trägt die Namen beim Speichern ein, und *Verbindung testen*
zeigt sie. DENIS hält im Datensatz jeder Aktion genau fest, welche Adresse und welches Tag es registriert hat, liest vor jeder Registrierung und jedem Entfernen die Liste der
registrierten Adressen der Firewall und **registriert oder entfernt nie ein Tag, zu dem es keinen Datensatz hat**:
Trägt eine Adresse bereits das Tag von DENIS ohne eine DENIS-Aktion, wird die Sperre mit dem Befehl abgelehnt, mit dem Sie es auf der
Firewall ansehen, und DENIS übernimmt es nie.

1. *Objects → Tags → Add*: `denis-blocked-<id>` (und `denis-quarantine-<id>`, wenn Sie die Quarantäne verwenden). Verwenden Sie die genauen Namen, die das
   Konnektorformular von DENIS zeigt, nachdem Sie es einmal gespeichert haben (Schritt 7). Ob die dynamische Gruppe das Tag-Objekt braucht oder einen
   eingetippten Namen annimmt, wurde noch nicht geprüft; das Tag-Objekt kostet nichts und macht es auswählbar.
2. *Objects → Address Groups → Add*: Name `DENIS-DYN-BLOCK`, *Type* **Dynamic**, *Add Match Criteria* `denis-blocked-<id>`:
   Der Match lautet `'denis-blocked-<id>'`, und nichts anderes steht darin. DENIS lehnt eine Gruppe ab, deren Match mehr ist
   (zum Beispiel `'denis-blocked-<id>' or 'x'`), weil dann ihre Sperrregel auch andere Adressen sperren würde.
3. *Policies → Security → Add*, dann **nach oben** verschieben: `DENIS-DYN-BLOCK-deny`, Quellzone Ihre interne Zone (oder any),
   Quelladresse `DENIS-DYN-BLOCK`, Ziel any, Anwendung any, Dienst any, Aktion **Drop**, Protokoll am Sitzungsende.
   Optional eine zweite Regel mit `DENIS-DYN-BLOCK` als Ziel. DENIS prüft vor jeder Sperre und jede Minute,
   solange eine Sperre aktiv ist, dass eine aktivierte Sperrregel **alles** von der Gruppe verwirft und dass **keine aktivierte Erlaubnisregel
   darüber steht**. Nur eine Regel mit der Gruppe als Quelle zählt, mit Ziel, Anwendung und Dienst `any`,
   Quell- und Zielzone `any`, ohne negierte Quelle oder Ziel, ohne Zeitplan und ohne Quellbenutzer, URL-Kategorie oder
   HIP-Profil außer `any`: Eine Regel, die nur einen Teil des Datenverkehrs verwirft (eine Zone, `application-default`, eine Anwendung,
   nur nachts) oder nur Datenverkehr *zur* Gruppe, weist die Sperre nicht nach, und DENIS lehnt mit „No enabled deny rule
   uses ...“ ab.
4. Quarantäne (optional): eine dynamische Gruppe `DENIS-DYN-QUARANTINE` mit dem Match `'denis-quarantine-<id>'` und **Ihre eigenen**
   Regeln dafür: Erlaubnisregeln für das, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und **darunter
   eine Sperrregel für den Rest**: Quelle `DENIS-DYN-QUARANTINE`, Ziel any, Zonen any, Anwendung any, **Dienst any
   (nicht `application-default`)**, Aktion Drop. DENIS legt nie eine Erlaubnisregel an. Seit 4.3 prüft es (bei *Verbindung testen*,
   vor jeder Quarantäne und jede Minute, solange eine aktiv ist), dass eine solche Sperrregel **alles andere** von der
   Gruppe verwirft, mit demselben Test wie bei der Sperrregel der Sperre. Eine Sperrregel mit Dienst `application-default` verwirft nur die
   Standardports der Anwendungen und lässt ein Gerät in Quarantäne auf jedem anderen Port hinaus (im Labor des Eigentümers gesehen,
   2026-10-21): DENIS lehnt sie ab und sagt, dass Dienst und Anwendung `any` sein müssen. Ihre Erlaubnisregeln für die Gruppe
   über der Sperrregel werden bei *Verbindung testen* als „allowed out of quarantine: rule ... (applications ...;
   services ...)“ zur Information aufgeführt. Eine aktivierte Erlaubnisregel über der Sperrregel, die die Gruppe **nicht** nennt (zum
   Beispiel eine LAN-zu-Internet-Regel mit Quelle any), kann ein Gerät in Quarantäne hinauslassen und wird wie bei der Sperre abgelehnt.
   Eine aktive Quarantäne, deren Sperrregel nicht mehr besteht, wird bei der nächsten Prüfung als *unconfirmed* angezeigt.
5. *Device → Admin Roles → Add* `denis-api-dag`: XML API **User-ID Agent** (Tags registrieren und entfernen), **Operational
   Requests** (die Liste der registrierten Adressen, Sitzungen beenden, Modell und Laufzeit der Firewall) und **Configuration**
   (DENIS liest die Gruppe und die Sicherheitsregeln; für diese Methoden schreibt es keine Konfiguration). Fügen Sie **Commit** nur hinzu, wenn Sie
   auch die statische Gruppe oder Datenflusssperren verwenden. Web UI und REST API aus, Command Line None. *Device → Administrators*: das DENIS-Konto mit dieser Rolle. Ob *User-ID Agent* allein für das Schreiben der Tags genügt, wurde noch nicht geprüft.
6. **Einmal committen.** Dies ist der einzige Commit, den die Methode braucht.
7. In DENIS (*Netzwerk → Ausstattung → + Connector hinzufügen… → Palo Alto Networks PAN-OS*): **Name der dynamischen Block-Adressgruppe (ohne Commit, empfohlen)**
   `DENIS-DYN-BLOCK`; lassen Sie **Sperr-Tag (von DENIS)** leer und speichern Sie: DENIS trägt `denis-blocked-<id>` ein. Verwenden Sie diesen Namen in den Schritten 1 und 2.
   Optional das Quarantänepaar. Der statische **Name der Block-Adressgruppe (statisch, mit Commit)** ist jetzt optional. Drücken Sie **Verbindung testen**: Es
   muss sagen, dass die dynamische Gruppe mit dem richtigen Match gefunden wurde, dass die Sperrregel an erster Stelle steht und dass die User-ID-API
   erlaubt ist. Um Letzteres nachzuweisen, registriert es das eigene Prüf-Tag `denis-probe-<id>` von DENIS für `192.0.2.255` (eine Dokumentationsadresse, die nie geroutet wird und auf keine Gruppe passt) und entfernt es wieder; sonst wird nichts geschrieben. Das funktioniert auch bei
   ausgeschalteter Durchsetzung, sodass Sie testen können, bevor Sie sie einschalten; es wird nicht getan, während DENIS ein Update installiert
   oder auf einem Clusterknoten, der nicht der Leader ist, und der Test sagt dann, dass die User-ID-Berechtigung jetzt nicht getestet wurde.
8. CLI-Prüfung danach: `show object registered-ip all` listet nichts von DENIS auf. Nach einer Sperre listet es die Adresse mit
   `denis-blocked-<id>` auf, und `debug object registered-ip show tag-source ip <address> tag all` zeigt die XML-API als Quelle.

CLI-Entsprechung der Schritte 2 und 3 (Konfigurationsmodus; prüfen Sie die Syntax Ihrer Version):
```
set tag denis-blocked-<id>
set address-group DENIS-DYN-BLOCK dynamic filter "'denis-blocked-<id>'"
set rulebase security rules DENIS-DYN-BLOCK-deny from any to any source DENIS-DYN-BLOCK destination any application any service any action drop log-end yes
move rulebase security rules DENIS-DYN-BLOCK-deny top
commit
```

**Was eine Sperre über die dynamische Gruppe tut.** DENIS liest die Einrichtung und die Tags der Adresse, registriert sein Tag für die
Adresse (ein Aufruf, kein Commit), wartet, bis die dynamische Gruppe die Adresse aufführt (`show object dynamic-address-group`,
jede Sekunde bis zu 20 Sekunden lang) und beendet erst dann die offenen Sitzungen des Geräts (`clear session`), weil eine Änderung
einer dynamischen Gruppe bereits offene Sitzungen möglicherweise nicht beendet und eine Sitzung, die geöffnet wurde, bevor die Gruppe die Adresse hat,
erlaubt bliebe. Die Aktion zählt erst als *enforced*, wenn DENIS das Tag von der Firewall zurückgelesen hat, die Gruppe die
Adresse aufführt und die Einrichtung noch hält. Führt die Gruppe die Adresse nicht rechtzeitig auf, ist die Aktion *unconfirmed* (das
Tag bleibt, die Sitzungen werden einmal beendet, und die nächste Prüfung bestätigt sie, wenn die Gruppe aufgeholt hat; diese Prüfung beendet zuvor die offenen Sitzungen noch einmal, und seit 4.6.0 tut sie das nur, solange die Durchsetzung eingeschaltet ist, DENIS nicht aktualisiert wird und dieser Knoten der Leader ist: sonst bleibt die Aktion bis zu einer späteren Prüfung *unconfirmed*). Ein Aufheben entfernt genau die Tags aus dem Datensatz der Aktion, die die Firewall
noch aufführt, und liest dann zurück. Eine verlorene Antwort lässt die Aktion *unconfirmed*; **Jetzt prüfen** oder ein Aufheben klärt es (beide
Aufrufe lassen sich sicher wiederholen). Ein Aufheben, eine Prüfung und eine erneute Registrierung lesen und schreiben in dem vsys, in dem die Sperre gemacht wurde
(ihr Datensatz sagt, in welchem), und jedes Lesen der registrierten Adressen nennt dieses vsys.

**Neustarts.** Über die User-ID-API registrierte Tags sind Laufzeitdaten, keine Konfiguration. Auf einem PA-220 mit PAN-OS
10.1.14-h9 war ein registriertes Tag nach einem Commit und nach einem vollständigen Neustart noch da; andere Modelle und Versionen, ein HA-Failover und ein Neustart der Dataplane sind nicht getestet. DENIS prüft die Firewall daher regelmäßig und nach jedem Neustart, den es
sieht. Fehlt das Tag einer Sperre, zeigt DENIS die Aktion als unbestätigt und registriert das Tag nach einem Neustart erneut, wenn Ihre Einstellungen
das erlauben.

**Grenzen.** Die registrierten Adressen einer Firewall werden von jeder Quelle geteilt (VM-Überwachung, Panorama, andere
Integrationen). Ein PA-220 und ein PA-820 fassen 1.000, ein PA-850 2.500, ein PA-3200 200.000 (Zahlen von Palo Alto). DENIS lehnt eine
neue Sperre ab, wenn die Firewall bei 95 Prozent der Grenze ihres Modells ist und wenn DENIS selbst bereits *Höchstens so viele
registrierte Adressen* hält (Standard 200). Beides wird beim Plan und erneut direkt vor der Registrierung geprüft, während DENIS
die Tag-Sperre der Firewall hält, und der Anteil von DENIS wird außerdem in derselben Datenbanktransaktion gezählt, die die Aktion festhält, sodass
zwei im selben Moment angewendete Sperren die Grenzen nicht gemeinsam überschreiten können. Jeder DENIS-Konnektor mit derselben Firewall-Adresse
und demselben vsys zählt als einer: Ihre Sperren sind füreinander die von DENIS, nie fremd, nie verwaist. Nur IPv4. Eine Datenflusssperre (eine Quelle, ein Ziel, ein Port) braucht weiterhin eine Regel und
einen Commit: Eine dynamische Gruppe ist eine Menge von Adressen und kann keinen einzelnen Datenfluss ausdrücken. **Eine Verbindung sperren und jede Methode, die
committet (die statische Sperr- und Quarantänegruppe), sagt auf ihrer Karte im Dialog Reagieren und im Plandialog, dass sie einen
Commit braucht und auf einem PA-220 Minuten dauert, und verweist für eine schnelle Eindämmung auf *Gerät blockieren* mit der dynamischen Gruppe (ohne Commit, Sekunden)
(4.2).** Seit 4.11.0 trägt *Verbindung blockieren* „(Commit, kann Minuten dauern)“ im Namen wie die anderen. Auch das Aufheben einer
solchen Aktion braucht einen Commit und dauert ebenso lange; der Dialog zum Aufheben und die Liste der aktiven Reaktionen sagen das,
während die Aktion angewendet oder entfernt wird.

**Restrisiko.** Ein Tag ist ein Name: Jeder mit API-Zugriff kann `denis-blocked-<id>` registrieren oder entfernen. DENIS bemerkt es bei seiner
nächsten Prüfung und entfernt nie ein Tag, das es nicht registriert hat. Findet DENIS sein verlorenes Tag dort wieder von jemand anderem, sagt
die Aktion das: Sie bleibt *unconfirmed*, wird durch dieses Tag nie bestätigt, und ihr Aufheben entfernt nichts. Eine Registrierung wird nur dann
als Überrest von DENIS (verwaistes Objekt) angeboten, wenn die Registrierung einer beendeten Aktion durchging und kein Aufheben dieser Aktion
das Tag danach entfernt hat; ein Tag, das nach dem eigenen Aufheben von DENIS oder bei einer fehlgeschlagenen Aktion erscheint, gehört nicht DENIS.
Zwei Konnektoren eines HA-Paars unter verschiedenen Adressen werden nicht als eine Firewall erkannt.

**Die Standardmethode.** Ist die dynamische Gruppe gesetzt, wählen *Gerät blockieren* und *Quarantäne* sie im Dialog Reagieren vor,
Autopilot und Protect Me verwenden sie, und `denis nac selftest` testet sie. Die statische Gruppe wird als zweite angeboten, beschriftet mit „(commit,
can take minutes)“, und automatisch nur auf einer Instanz ohne dynamische Gruppe verwendet. Sie ist nie ein stiller Ausweichweg:
Eine fehlgeschlagene Sperre über die dynamische Gruppe wird gemeldet, und Sie wählen den statischen Weg selbst. Ein Aufheben verwendet immer die
Methode, mit der die Aktion gemacht wurde.

**DENIS prüft jede Minute (und nach einem Neustart).** Eine aktive Aktion in der Datenbank von DENIS ist kein Nachweis einer Sperre. Jede
Minute und sofort, wenn die Laufzeit der Firewall einen Neustart zeigt, liest DENIS die registrierten Adressen der Firewall für seine
Tags und prüft die Einrichtung der Gruppe erneut. Alles da: Die Aktion zeigt, wann sie zuletzt verifiziert wurde. Ein fehlendes Tag oder eine
geänderte Gruppe oder Sperrregel: Die Aktion wird sofort als *unconfirmed* angezeigt, ins Audit-Protokoll geschrieben und gemeldet. Mit
*Ein Tag erneut registrieren, wenn die Firewall es verloren hat* (standardmäßig an) registriert DENIS dann ein Tag, das mit einem Neustart der Firewall verloren ging, erneut, höchstens dreimal je Aktion und Stunde, nur solange jede Schutzprüfung einer neuen Sperre das Gerät noch zulässt (Notschalter, Laborschalter, geschützte Adressen, Hands off), und nur ein Zurücklesen, das das Tag zeigt, macht die Aktion wieder enforced. Es
zählt nicht gegen die Stundenbegrenzung (es ist dieselbe Aktion). Seit 4.6.0 wartet es außerdem, während DENIS ein Update installiert
und bis die neue Version bestätigt ist (ein paar Minuten): Die Aktion bleibt mit diesem Grund *unconfirmed*, und die nächste
Prüfung nach der Bestätigung registriert das Tag. Der Durchsetzungsschalter und die Führungsrolle dieses Knotens werden direkt vor der
Registrierung erneut abgefragt. Eine
geänderte Einrichtung wird von DENIS nie „repariert“: Reparieren Sie die Gruppe oder die Regel, und die nächste Prüfung bestätigt die Aktion. Wenn die
Firewall nicht gelesen werden kann (auch ihre Sicherheitsregeln, zum Beispiel ohne die Berechtigung Configuration) oder DENIS den Konnektor nicht verwenden
kann (ein gelöschter Konnektor, eine Adresse, die die Ausgangsrichtlinie ablehnt, kein API-Schlüssel), ändert sich nichts, und die Aktion
zeigt, dass DENIS nicht verifizieren konnte, mit der Zeit seines letzten Nachweises. Direkt vor einer erneuten Registrierung liest DENIS die Aktion
erneut: Eine inzwischen aufgehobene, abgelaufene oder geänderte wird nicht erneut registriert. Ein unverändertes Ergebnis wird höchstens
alle zehn Minuten in die Aktion geschrieben, und eine übersprungene erneute Registrierung wird ins Audit-Protokoll geschrieben, wenn ihr Grund neu ist, sonst
höchstens stündlich.

**Um eine Sperre zu beenden, heben Sie sie in DENIS auf.** DENIS registriert ein fehlendes Tag nur dann erneut, wenn die Firewall neu gestartet ist,
nachdem DENIS das Tag dort zuletzt gesehen hat. Ohne Neustart, oder wenn DENIS nicht lesen kann, wie lange die Firewall läuft, kann jemand das
Tag absichtlich abgemeldet haben: DENIS lässt es so, zeigt die Aktion mit diesem Grund als *unconfirmed* und benachrichtigt Sie (4.10.1; davor
registrierte es das Tag in beiden Fällen erneut). Heben Sie die Aktion auf oder planen Sie die Sperre neu.

**Das eigene Zeitlimit der Firewall (4.3, Zustimmung nötig, Experimentell).** Ein ohne Zeitlimit registriertes Tag bleibt, bis es
entfernt wird („never expire“ in `show object registered-ip`): Läuft DENIS nicht, wenn eine Sperre endet, bleibt die Sperre, bis
DENIS zurück ist (der Ablaufjob hebt dann jede überfällige Aktion innerhalb von etwa einer halben Minute nach seinem Start auf, und die
Benachrichtigung sagt „released N min late“, wenn sie mehr als 90 Sekunden nach ihrem Ende endete). Mit *Die Firewall ein zeitlich begrenztes Tag selbst
entfernen lassen (experimentell)* im Konnektor eingeschaltet, registriert eine Sperre oder Quarantäne über eine dynamische Gruppe, **die
ein Ende hat**, das Tag von DENIS mit dem eigenen Zeitlimit von PAN-OS (`<member timeout="...">`): die Dauer plus 15 Minuten. DENIS
hebt die Aktion weiterhin selbst zu ihrem Ende auf, und sein Datensatz bleibt, was zählt; die Firewall entfernt das Tag nur dann selbst,
wenn DENIS es nicht konnte. Einzelheiten:

* Standardmäßig aus und aus bei vor 4.3 gespeicherten Konnektoren. Der Plandialog sagt, wann eine Sperre das Zeitlimit tragen wird, und
  der Datensatz der Aktion und ihre Schritte sagen es („timeout N s“).
* Eine dauerhafte Aktion bekommt nie ein Zeitlimit. Ebenso wenig eine, die länger als 30 Tage abzüglich 15 Minuten ist: PAN-OS nimmt höchstens 30
  Tage an, und ein kürzeres Zeitlimit würde die Sperre vor dem Ende von DENIS beenden.
* **Verlängern** erneuert es: Bevor DENIS das Ende in seinem Datensatz verschiebt, liest es die registrierten Adressen der Firewall (das Tag
  muss da sein und die Registrierung von DENIS sein), registriert das Tag erneut mit dem neuen Zeitlimit (eine zweite Registrierung ersetzt
  das Zeitlimit: auf einem PA-220 beobachtet, siehe unten) und liest das Tag zurück. Wird das abgelehnt oder geht die Antwort verloren, wird das
  Verlängern abgelehnt, und die Aktion behält ihr altes Ende („The end was not moved“). Eine Aktion, deren Tag ein Zeitlimit trägt,
  kann nicht dauerhaft gemacht oder über 30 Tage ab jetzt hinaus verlängert werden (das Zeitlimit lässt sich nicht wieder abnehmen): Heben Sie sie auf und
  sperren Sie erneut.
* **Das Verlängern fragt seine eigene Operation erneut ab (4.5.3).** Das Verlängern trägt den Journaleintrag, für den es gestartet wurde, und die
  Claim-Generation der Aktion. Nach dem Warten auf die anderen Schreibvorgänge der Firewall und nach dem Lesen der registrierten Adressen und direkt
  vor der Registrierungsanfrage prüft DENIS, dass der Eintrag noch die offene Verlängerung dieser Aktion und der Claim unverändert ist; wurde
  ein Eintrag erledigt oder ersetzt (ein zweiter Knoten, eine neue Verlängerung) oder hat ein Aufheben die Aktion beansprucht, wird nichts gesendet. Eine Anfrage,
  die schon unterwegs ist, lässt sich nicht zurückziehen: Die Antwort sagt dann, dass die Firewall das neue Zeitlimit angenommen hat, während die Aktion
  weiterging, DENIS behält das frühere Ende und hebt die Sperre der Adresse dann auf. Die nachgebildete Firewall hält in den Tests dafür eine Anfrage zwischen „angewendet“
  und „beantwortet“; auf der Hardware wurde das nicht ausgeführt.
* Eine erneute Registrierung eines verlorenen Tags (die minütliche Prüfung) trägt ein Zeitlimit für die verbleibende Zeit, nach denselben Regeln.
* Ein Ablauf, der das Tag schon verschwunden findet (das Zeitlimit hat ausgelöst, ein Neustart), ist ein normales Aufheben: Nichts ist zu entfernen,
  und das Zurücklesen bestätigt es.
* Was getestet ist: Auf einem PA-220 mit PAN-OS 10.1.14-h9 (D4-Fixtures F6/F7, 2026-10-19) war ein mit einem Zeitlimit von 120
  Sekunden registriertes Tag nach 130 Sekunden weg, und das erneute Registrieren desselben Tags mit einem Zeitlimit von 600 hielt es über das erste
  Zeitlimit hinaus. Die Liste der registrierten Adressen zeigt keine verbleibende Zeit, daher kann DENIS ein Zeitlimit nicht zurücklesen, nur, dass das Tag
  da ist. Der eigene Weg von DENIS (mit Zeitlimit registrieren, verlängern, ein gestopptes DENIS während einer kurzen Sperre) ist nur gegen
  die nachgebildete Firewall geprüft und ist **Experimentell**, bis er auf der Firewall ausgeführt wurde; die validierte Tabelle wird dadurch
  nicht geändert. Noch auszuführender Laborlauf: DENIS während einer Sperre von 5 Minuten stoppen und das Tag etwa 15 Minuten nach dem Ende verschwinden sehen;
  eine zeitlich begrenzte Sperre verlängern und das Tag über das alte Ende hinaus bleiben sehen.

**Die echte Zeit bis zur Sperre messen.** Die Zeit, die zählt, reicht vom Klick auf *Anwenden* bis zum Stoppen des Datenverkehrs des Geräts,
nicht bis zur Antwort der API. DENIS hält den Moment, in dem die Anwenden-Anfrage ankam, als ersten Schritt der Aktion fest („apply received“, in
Server-Millisekunden). Führen Sie `denis nac probe-listen --listen 0.0.0.0:8099 --log probe.tsv` auf dem DENIS-Server aus, während der Testclient mehrmals pro Sekunde `http://<denis>:8099/probe?seq=<n>` aufruft (eine kleine `curl`-Schleife mit einer Pause von 0,2 Sekunden oder eine
`curl.exe`-Schleife unter Windows): Jede Zeile von `probe.tsv` ist `server_ms`, die Quelladresse und die Folgenummer, auf derselben
Uhr. Die Zeit bis zur Sperre ist die letzte Probe-Anfrage minus „apply received“; die Zeit bis zum Datenfluss nach einem Aufheben ist die
erste Probe-Anfrage nach dem Beginn des Aufhebens. `denis nac selftest` misst dasselbe ab dem Beginn seines eigenen Anwendens
(`--method address_group` führt zum Vergleich den statischen Weg auf derselben Instanz aus).

## Schnelleinrichtung mit der statischen Adressgruppe (Ausweichweg, etwa 20 Minuten, plus die Commits)

**Was im Pfad des Datenverkehrs sein muss.** Die Firewall muss **den Datenverkehr routen oder switchen, den Sie stoppen wollen** (das Gerät sitzt
hinter einer ihrer Schnittstellen und spricht durch sie). Die XML-API kann keinen Datenverkehr stoppen, der die Firewall nicht passiert, und
zwei Geräte im selben Subnetz auf einer Seite davon treffen sie nie. DENIS erreicht die Verwaltungsadresse der Firewall über HTTPS
vom DENIS-Server aus.

**Zwei Dinge vorab.** Jede Änderung geht in die *Candidate*-Konfiguration und zählt erst nach einem **Commit**, der auf einem PA-220
Sekunden bis mehrere Minuten dauert; eine Sperre dauert daher merklich länger als auf anderen Geräten. Und ein normaler
Commit veröffentlicht die ausstehenden Änderungen *aller*, daher committet DENIS nur die Änderungen seines eigenen Administratorkontos (der
*Commit-Geltungsbereich*, Schritt 3).

1. **Von Hand angelegte Objekte und die Sperrregel** (einmalig; DENIS legt diese nie an). In der Weboberfläche:
   * *Objects → Addresses*: `denis-placeholder`, Typ IP Netmask, `192.0.2.255/32` (eine nie geroutete Dokumentationsadresse). Eine statische Gruppe braucht mindestens ein Mitglied.
   * *Objects → Address Groups*: `DENIS-BLOCK`, Typ **Static**, Mitglied `denis-placeholder`. DENIS lehnt eine dynamische Gruppe
     oder eine Gruppe ohne statisches Mitglied ab.
   * *Policies → Security*, an der **Spitze**: `DENIS-BLOCK-deny`, Quellzone Ihre interne Zone, Quelladresse `DENIS-BLOCK`,
     Zielzone any, Zieladresse any, Anwendung any, Dienst any, Aktion **Drop** (oder Deny), Protokoll am Sitzungsende. Unter Ihren eigenen Regeln, die Datenverkehr erlauben, täte diese Regel nichts, daher muss sie an erster Stelle stehen.
   * Committen.
2. **Das API-Konto.** *Device → Admin Roles → Add* `denis-api-role`: Unter *XML API* **Configuration**, **Operational
   Requests** und **Commit** aktivieren; **Commit for other admins**, Report, Log, Import und Export aus lassen; *Web UI* ganz aus; *Command
   Line* None; *REST API* ganz aus. *Device → Administrators → Add* `denis-api`: *Role Based*, Profil `denis-api-role`, ein langes
   zufälliges Passwort. Fügen Sie in *Device → Setup → Interfaces → Management* (oder der verwendeten Schnittstelle) den DENIS-Server zu
   *Permitted IP Addresses* hinzu; die Liste gilt für jeden Administrator, behalten Sie also Ihre eigenen Adressen darin. Committen.
3. **Der API-Schlüssel.** Erstellen Sie ihn mit einem POST, der das Passwort von der Standardeingabe liest, damit es weder in einer URL noch in Ihrer Shell-Historie
   noch in der Liste der laufenden Programme steht. `fw.pem` ist das Zertifikat der Verwaltungsschnittstelle der Firewall oder der CA, die es
   signiert hat (exportieren Sie es unter *Device → Certificate Management → Certificates*):
   ```
   read -rs PW
   printf '%s' "$PW" | curl -s --cacert fw.pem -X POST 'https://<firewall address>/api/?type=keygen' \
        --data-urlencode 'user=denis-api' --data-urlencode 'password@-'
   unset PW
   ```
   Die Antwort trägt `<key>...</key>`. Fügen Sie ihn direkt in DENIS ein (Schritt 4); bewahren Sie ihn nirgendwo sonst auf. DENIS sendet ihn im
   Header `X-PAN-KEY` und verwendet nur die XML-API. (Überspringen Sie die Zertifikatsprüfung nicht
   mit `-k`: Das Passwort ginge an jeden, der antwortet.)
4. **In DENIS:** *Netzwerk → Ausstattung → + Connector hinzufügen…* → *Palo Alto Networks PAN-OS*: **Basis-URL**
   `https://<firewall address>`, **vsys** (`vsys1`, sofern Sie kein anderes verwenden), **Name der
Block-Adressgruppe** `DENIS-BLOCK`, **API-Schlüssel**, **Diese IP-Adressen nie blockieren** (die eigenen
   Adressen der Firewall, das Gateway und DENIS), **Commits auf diesen Administrator beschränken (optional)**
   `denis-api` (immer setzen; eine Datenflusssperre weigert sich ohne ihn zu laufen), **Name der Quarantäne-Adressgruppe (optional)** (leer, wenn Sie diese Gruppe nicht gebaut haben) und **TLS-Zertifikat prüfen** (machen Sie das
   Zertifikat vertrauenswürdig, oder fügen Sie ein selbstsigniertes als PEM in **Fest hinterlegtes Zertifikat** ein;
   entfernen Sie den Haken nur im Labor). Drücken Sie **Verbindung testen**: Es liest nur und schreibt nichts, und *Commit
   → Preview Changes* muss leer bleiben.
5. **Einstellungen → Reaktionsrichtlinie:** Kreuzen Sie *Administratoren erlauben, Geräte aus DENIS zu blockieren* an. Die Sperre über die statische
   Adressgruppe (der erste Test dieses Schritts) braucht außerdem *Experimentelle Konnektoren erlauben (Laborbetrieb)*;
   die Quarantäne über die statische Gruppe zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Die Datenflusssperre, das Beenden
   von Sitzungen, die Quarantäne über die dynamische Gruppe und die Sperre über die dynamische Gruppe sind validiert und brauchen
   keinen von beiden.
6. **Erster Test an einem harmlosen Gerät:** *Reagieren → Gerät blockieren* für **5 Minuten** bei einem Testclient hinter der Firewall.
   Erwarten Sie eine Wartezeit von bis zu einigen Minuten, während der Commit-Job läuft (DENIS zeigt in den Schritten der Aktion, wie lange er dauerte; *Monitor →
   Tasks* zeigt den Job). Dann verliert der Client seine Verbindung, `DENIS-BLOCK` enthält ein Objekt `denis-<tag>-<id>`, dessen
   Beschreibung mit `DENIS managed; owner` beginnt, und am Ende der Zeit (oder beim **Aufheben**) wird das Objekt entfernt,
   committet und zurückgelesen. Danach muss *Commit → Preview Changes* leer sein.

**Was jede Aktion tut und wie sie verifiziert wird.** *Gerät blockieren* und *Quarantäne* fügen der Gruppe ein Adressobjekt hinzu
und entfernen es, jeweils mit Commit; die Aktion zählt erst als enforced, wenn DENIS die **laufende** Konfiguration zurückgelesen und
die Änderung gefunden hat. *Datenfluss sperren* schreibt eine Sperr-Sicherheitsregel oben in die Regelbasis (und ihre Adress- und Dienstobjekte) mit
einem Teil-Commit von `denis-api`. *Sitzungen beenden* führt `clear session` für die Adresse aus und ändert keine Konfiguration. **Verlängern**
verlängert die Restzeit oder setzt ein neues Ende ab jetzt ([wie](../enforcement.md#aktive-reaktionen)) und braucht Ihr Passwort. Ein Commit, der noch läuft, wenn DENIS aufhört
zu warten, lässt die Aktion *unconfirmed*; **Jetzt prüfen** oder ein Aufheben klärt es. Antwortet die Firewall auf einen Commit mit
„nothing to commit“, liest DENIS die laufende Konfiguration erneut, bevor es die Änderung veröffentlicht nennt (4.6.1): Zeigt die laufende
Konfiguration die Änderung von DENIS nicht (zum Beispiel ein Teil-Commit für einen Administrator, unter dem die Änderung nicht
aufgeführt ist), wurde nichts veröffentlicht, DENIS macht seine eigenen Bearbeitungen in der Candidate-Konfiguration rückgängig, und die Sperre schlägt fehl oder das Aufheben
bleibt offen; kann es die laufende Konfiguration nicht lesen, ist die Aktion *unconfirmed*.

**Wenn etwas fehlschlägt**

* *Eine Ablehnung, weil bei einem anderen Administrator Änderungen warten:* Ohne den Commit-Geltungsbereich lehnt DENIS einen vollständigen Commit ab, der
  die Arbeit eines anderen veröffentlichen würde. Setzen Sie den Geltungsbereich, oder committen oder verwerfen Sie zuerst die ausstehenden Änderungen.
* *Fehler bei Authentifizierung oder Berechtigung:* Der API-Schlüssel gehört zum Konto in *Commits auf diesen Administrator beschränken*; die
  Rolle braucht XML API Configuration, Operational Requests und Commit; der DENIS-Server muss in den erlaubten IP-Adressen sein.
* *„The group has no static member“:* Der Platzhalter fehlt, oder die Gruppe ist dynamisch.
* *Die Sperre ist in DENIS wirksam, aber der Datenverkehr fließt noch:* `DENIS-BLOCK-deny` steht nicht an erster Stelle in der Regelbasis, oder eine Panorama-Pre-Regel erlaubt den Datenverkehr (DENIS kann die Regeln von Panorama nicht sehen), oder „rematch all sessions on config policy change“ ist aus,
  sodass offene Sitzungen weiterlaufen, bis sie enden (verwenden Sie **Sitzungen beenden**).
* *Ein hängender oder fehlgeschlagener Commit:* *Monitor → Tasks* zeigt den Job. DENIS zieht seine eigenen Candidate-Bearbeitungen zurück, wenn ein Commit fehlschlägt.

## Was DENIS auf PAN-OS tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (dynamische Gruppe, Standard, wenn gesetzt) | Das Tag `denis-blocked-<id>` von DENIS für die Adresse des Geräts, über die User-ID-API. Kein Commit. Beendet die offenen Sitzungen des Geräts. | Es legt nie die dynamische Gruppe oder die Sperrregel an und ändert sie nie, registriert oder entfernt nie ein anderes Tag und übernimmt nie ein Tag, das vorher da war. |
| **Quarantäne** (dynamische Quarantänegruppe, Standard, wenn gesetzt) | Das Tag `denis-quarantine-<id>` von DENIS für die Adresse des Geräts. Kein Commit. | Es legt nie eine Erlaubnisregel an. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Regeln für diese Gruppe. |
| **Gerät blockieren** (Adressgruppe) | Ein Adressobjekt für das Gerät, in die von Ihnen für Sperren angelegte statische Adressgruppe aufgenommen, dann ein Commit. Beendet die offenen Sitzungen des Geräts. | Es legt nie die Sperrregel an, die die Gruppe verwendet, und ändert sie nie. |
| **Quarantäne** (Quarantänegruppe) | Dasselbe, in eine zweite statische Adressgruppe, die Sie für die Quarantäne angelegt haben. | Es legt nie eine Erlaubnisregel an und ändert Ihre Regeln nie. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Sicherheitsregeln für diese Gruppe (DHCP, DNS, NTP, ein Remediation-Server). DENIS prüft sie nicht. |
| **Datenfluss sperren** (Sperrregel) | Eine Sperr-Sicherheitsregel `denis-<tag>-<id>` für genau einen Quellhost, Zielhost, ein Protokoll und einen Port, oben in die Sicherheitsregelbasis gesetzt und dort geprüft, plus Adressobjekte für einzelne Hosts (und ein Dienstobjekt, wenn ein Protokoll oder Port angegeben ist), die nach ihr benannt sind, dann ein Commit. | Nur mit dem Schalter je Instanz *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* und nur, wenn der Commit auf einen Administrator beschränkt ist. Nur sperren: Kein Codepfad baut eine Erlaubnisregel. Nie ein Netzwerk, ein Name oder eine andere Adresse als die beiden Hosts. |
| **Sitzungen beenden** (session clear) | `clear session all filter source <ip>` und `... filter destination <ip>`: höchstens zwei Aufrufe, nie ein Aufruf ohne Filter. | Es kann nicht rückgängig gemacht werden. Das Gerät kann sofort neue Sitzungen öffnen. Es ändert keine Konfiguration und braucht keinen Commit. **Abgeschlossen**, wenn PAN-OS beide Aufrufe angenommen hat (keine unabhängige Prüfung, dass jede Sitzung endete). Hat es nur einen angenommen, ist die Aktion *unbestätigt* und sagt, dass einige Sitzungen noch offen sein können (4.10.1). **Fehlgeschlagen**, wenn es beide abgelehnt hat: Nichts wurde geschlossen, und DENIS liest eine Ablehnung nicht als „keine offene Sitzung“. **Unbestätigt**, wenn keine brauchbare Antwort zurückkam. |
| Port deaktivieren | Nicht verfügbar: Eine Firewall hat keinen Access-Port, den DENIS ausschalten kann. | |

Jedes Objekt, das DENIS anlegt, trägt `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in seiner Beschreibung. Text, den Sie als Begründung eingetippt haben, wird nie an die Firewall gesendet. DENIS löscht nur Objekte, die seinen eigenen Eigentümer-Tag tragen. Ein Objekt mit einem Namen im DENIS-Stil, das den Tag nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt.

## Domain sperren (4.5, Experimentell)

Belegkennzeichnungen für diesen Abschnitt: **dokumentiert** (in den veröffentlichten Seiten des Herstellers), **beste Vermutung** (aus dem Produkt oder dem Code anderer, nicht in einer veröffentlichten Seite geprüft), **verifiziert** (auf echter Ausrüstung ausprobiert, mit Datum). **Nichts in diesem Abschnitt ist verifiziert**; er wurde nur gegen das nachgebildete Gerät von DENIS gebaut und ausprobiert, daher ist die Aktion Experimentell und braucht beide Laborschalter.

**Was DENIS schreibt** (Methode `url_category`): eine **benutzerdefinierte URL-Kategorie** `denis-<tag>-<id>` vom Typ URL List mit dem Eintrag `name/` (und bei *und darunter* auch `*.name/`) oder, für eine einfache HTTP-Adresse mit Pfad, `name/path` und `name/path/*` (beste Vermutung, aus den Regeln für URL-Kategoriemuster von PAN-OS, nicht auf einer Firewall geprüft: Ein Eintrag ohne das abschließende `/` trifft auch längere Namen wie `name.au`, und `*.name` ist die Art, wie PAN-OS die Namen darunter schreibt; eine Webadresse mit einer Abfrage oder mit `*` oder `^` im Pfad wird abgelehnt, weil PAN-OS diese Zeichen als Muster liest), deren Beschreibung `DENIS managed; owner <tag>; ...` trägt, und eine **Sperr-Sicherheitsregel** `denis-<tag>-<id>` (Zone any zu Zone any, beliebige Quelle und beliebiges Ziel, diese Kategorie, Aktion deny, Protokoll am Sitzungsende), an die **Spitze** der Regelbasis verschoben und dort geprüft, dann ein Commit. Das Aufheben löscht die Regel und die Kategorie und committet. Braucht *DENIS erlauben, Sperrregeln zu erstellen* und den **auf einen Administrator beschränkten Commit**, genau wie die Datenflusssperre, und folgt denselben Regeln für Commit und Rückgängig (DENIS macht seine eigenen Candidate-Bearbeitungen rückgängig, wenn ein Schritt fehlschlägt).

**Was sie tut:** Alle Geräte hinter dieser Firewall werden daran gehindert, den Namen zu erreichen. Eine einfache HTTP-Adresse mit Pfad (`http://example.com/a/b`) wird zu den Einträgen `example.com/a/b` und `example.com/a/b/*` (beste Vermutung); ein HTTPS-Pfad wird nie gesperrt.

**Was sie nicht tut:** PAN-OS sieht den Namen im HTTP-Host-Header oder im TLS-Servernamen; ein verschlüsselter Servername (ECH) oder eine Verbindung über die Adresse wird nicht getroffen. Panorama-Pre-Regeln werden zuerst ausgewertet. **Unbekannt:** ob eine benutzerdefinierte URL-Kategorie in einer Sicherheitsregel eine URL-Filtering-Lizenz auf der Firewall braucht (beste Vermutung: nein, auf einem Gerät zu bestätigen). Braucht einen Commit, also Minuten auf einer kleinen Firewall.

**Was wir ausprobiert haben:** die nachgebildete Firewall in den Tests von DENIS (Anlegen, Zurücklesen aus der laufenden Konfiguration, Aufheben, Entfernen verwaister Objekte, eine fremde Kategorie oder Regel unter dem Namen abgelehnt). Nichts auf einem echten PAN-OS.

## Das Commit-Modell und warum es hier wichtig ist

Eine über die XML-API gemachte Änderung landet in der *Candidate*-Konfiguration und tut nichts, bis ein Commit sie veröffentlicht. Ein einfacher Commit veröffentlicht **alles, was aussteht, einschließlich der unfertigen Bearbeitungen anderer Administratoren.** DENIS behandelt den Commit daher als den wichtigsten Teil jeder Aktion:

* **Beschränken Sie den Commit.** Tragen Sie unter *Commits auf diesen Administrator beschränken* das PAN-OS-Konto ein, zu dem der API-Schlüssel von DENIS gehört. Jeder Commit, den DENIS macht, ist dann ein Teil-Commit der eigenen Änderungen dieses Kontos. Eine Datenflusssperre (sie schreibt eine Regel) **weigert sich, ohne ihn zu laufen**.
* **Ohne den Geltungsbereich** funktionieren Gerät blockieren und Quarantäne weiterhin, der Plan sagt, dass ein vollständiger Commit alles Ausstehende veröffentlicht, und DENIS **lehnt ab**, wenn es sehen kann, dass bei einem anderen Administrator Änderungen warten (`show config list changes`, **[verify]**). Bearbeitungen des eigenen Kontos von DENIS, die ein früherer Commit nicht veröffentlicht hat, zeigen sich auf dieselbe Weise und halten neue Sperren auf. Sie halten das Aufheben der Aktion, die sie hinterlassen hat, nicht auf (4.10.1): DENIS hält das Konto fest, unter dem seine Bearbeitungen aufgeführt waren, und macht weiter, wenn nur dieses Konto aufgeführt ist und die aufgeführten Änderungen die Objekte dieser Aktion betreffen (soweit die Firewall sie nennt; beste Vermutung, nicht auf einer Firewall geprüft). Nennt die Firewall sie nicht, geht das Aufheben nur nach einem Commit weiter, dessen Antwort verloren ging. Nennen Sie das Konto in den Einstellungen, stellt sich die Frage nicht.
* **DENIS wartet auf den Commit-Job** (bis zu drei Minuten, alle zwei Sekunden abfragend und nie über zehn Minuten ab dem Start des Laufs der Aktion hinaus, wie lange die Antwortzeiten der Firewall auch sind) und hält in den Schritten der Aktion fest, wie lange es dauerte. Ein Commit dauert auf einer echten Firewall Sekunden bis mehrere Minuten.
* **Ein Commit wird nie angenommen.** Die Aktion ist nur dann *enforced*, wenn DENIS die **laufende** Konfiguration zurückgelesen und die Änderung darin gefunden hat. Ein Commit, der beim Ende des Wartens noch läuft oder dessen Antwort verloren ging, lässt die Aktion *unconfirmed* (die Zeile bleibt aktiv, und eine spätere Prüfung oder ein Aufheben klärt es).
* **Ein Commit, den die Firewall ablehnt oder dessen Job mit etwas anderem als OK endet, veröffentlicht nichts.** DENIS zieht dann seine eigenen Candidate-Objekte zurück, sodass nichts davon übrig bleibt, das der Commit eines anderen veröffentlichen könnte. Die Aktion endet *failed*; wird selbst das Zurückziehen abgelehnt, endet sie *partial* und bleibt aufhebbar.
* **Eine Änderung zur Zeit auf einer Firewall (4.1.2).** Eine Sperre, ein Aufheben oder das Entfernen eines verwaisten Objekts hält die Firewall für seinen gesamten Lauf, den Commit eingeschlossen; ein anderes wartet bis zu zwei Minuten und wird dann ohne Änderung abgelehnt. So veröffentlicht ein Commit nie die halb gemachten Bearbeitungen einer anderen DENIS-Aktion. Das Beenden von Sitzungen und das Lesen halten sie nicht.
* **Eine halbe Aktion bleibt nie in der Candidate-Konfiguration (4.1.2).** DENIS führt während eines Laufs einer Aktion oder eines Aufhebens eine Liste seiner eigenen Candidate-Bearbeitungen. Wird ein Schritt abgelehnt (ein Schreiben, ein Löschen eines seiner Objekte, der Commit) oder geht eine Antwort verloren, bevor ein Commit gesendet wurde, macht es genau diese Bearbeitungen rückgängig, die neueste zuerst: Es löscht, was es angelegt hat, und setzt zurück, was es gelöscht hat (eine gelöschte oder verschobene Regel kommt wieder an ihren Platz zwischen denselben Nachbarn, 4.10.1; sind beide Nachbarn weg, sagt die Aktion das). Es fasst nie etwas an, was es in diesem Lauf nicht selbst geändert hat. Ein Commit mit unbekanntem Ausgang behält die Bearbeitungen, weil dieser Commit-Job sie noch veröffentlichen kann; die Aktion ist dann *unconfirmed*, und das Zurücklesen der laufenden Konfiguration entscheidet.
* **Das Aufheben** committet nur, wenn die laufende Konfiguration noch etwas von DENIS enthält (oder wenn ein früherer Commit der Aktion ohne brauchbare Antwort endete, weil dieser Job noch durchgehen kann). Eine Candidate-Bearbeitung, die nie die laufende Konfiguration erreicht hat, wird einfach gelöscht. Ein Objekt, das in der Candidate-Konfiguration fehlt, aber noch in der laufenden Konfiguration steht, wird ebenfalls als Rest aufgeführt, und sein Entfernen committet (4.10.1).

## Einrichtung

1. **Sperrgruppe.** Legen Sie in PAN-OS eine **statische Adressgruppe** für die Sperren von DENIS an (*Objects → Address Groups*) und eine **Sperrregel**, die sie als Quelle (oder Ziel) verwendet, oben in der Sicherheitsrichtlinie. Eine statische Gruppe braucht mindestens ein Mitglied, setzen Sie also eine Platzhalteradresse in die Gruppe (zum Beispiel ein Adressobjekt für `192.0.2.255/32`, eine nie geroutete Dokumentationsadresse). DENIS weigert sich, eine Gruppe ohne statisches Mitglied oder eine dynamische Gruppe zu verwenden, und sagt das. DENIS legt diese Regel nie an und ändert sie nie.
2. **Quarantänegruppe (optional).** Legen Sie eine zweite statische Adressgruppe an, wieder mit einem Platzhaltermitglied, und **eigene Sicherheitsregeln** dafür: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und sperren Sie den Rest. DENIS legt diese nie an. Tragen Sie den Namen der Gruppe unter *Name der Quarantäne-Adressgruppe* ein. Lassen Sie ihn leer, um die Quarantäne auszuschalten.
3. **API-Konto.** Legen Sie einen Administrator für DENIS an (eine rollenbasierte oder benutzerdefinierte Admin-Rolle) und erzeugen Sie seinen **API-Schlüssel**. Die Rolle braucht die XML-API für *Configuration* (die Objekte und für Datenflusssperren die Sicherheitsregelbasis lesen und schreiben), *Commit* (und *Commit for other admins* ist **nicht** nötig) und *Operational Requests* (Jobstatus, Sitzungen löschen, `show config list changes`). Beschränken Sie den Verwaltungszugriff des Kontos auf den DENIS-Rechner.
4. **vsys.** Nennen Sie das vsys, das die Gruppen enthält (PAN-OS hat immer mindestens `vsys1`).
5. *Netzwerk → Ausstattung* → **Palo Alto Networks PAN-OS** → **Hinzufügen…**: Basis-URL, vsys, Name der Sperrgruppe, API-Schlüssel, *Diese IP-Adressen nie blockieren* (DENIS selbst, das Gateway, die Firewall), *Commits auf diesen Administrator beschränken* (das Konto des API-Schlüssels) und optional die Quarantänegruppe.
6. **Datenflusssperren:** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Sicherheitsregeln auf dieser Firewall schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Regel an; eine vorher angelegte wird beim Aufheben ihrer Aktion trotzdem entfernt. Das Einschalten braucht erneut Ihr Passwort und wird ins Audit-Protokoll geschrieben. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## Wie eine Datenflusssperre aussieht

Die Regel ist `from any to any`, Quelle `denis-<tag>-<id>-src` (ein einzelnes `/32`-Adressobjekt), Ziel `denis-<tag>-<id>-dst`, Anwendung `any`, Dienst `any` oder das Dienstobjekt `denis-<tag>-<id>-svc` (TCP oder UDP mit dem angegebenen Port oder Bereich oder dem ganzen Portbereich, wenn nur ein Protokoll angegeben ist), Aktion **deny**, Protokoll am Sitzungsende. Die beiden Hostadressen allein machen die Regel exakt, daher schlägt DENIS keine Zonen oder Schnittstellen nach. Bei beiden Richtungen vertauscht eine zweite Regel `denis-<tag>-<id>-r` die beiden. ICMP wird nicht gebaut (PAN-OS gleicht es über eine Anwendung ab); DENIS lehnt einen Datenfluss mit ICMP ab und sagt warum.

Nach dem Anlegen der Regel verschiebt DENIS sie an die Spitze der Regelbasis und liest die Regelbasis zurück: Nur die eigenen Regeln von DENIS (gleicher Eigentümer-Tag) dürfen davor stehen. Ist sie nicht oben gelandet, entfernt DENIS sie, und die Aktion endet *failed*. Nach dem Commit prüft es dasselbe in der laufenden Konfiguration, und dass die Adress- und Dienstobjekte der Regel noch die zwei Adressen und den Port enthalten (4.10.1).

## Was verifiziert ist

**Auf einem echten PA-220 (PAN-OS 10.1.14-h9), 2026-10-20:** *Verbindung testen* (der Match der dynamischen Gruppe, die Sperrregel an erster Stelle,
die User-ID-API erlaubt); *Gerät blockieren* über die dynamische Gruppe wirksam innerhalb von 10 Sekunden, ohne Commit, aufgehoben
in 8 Sekunden; *Verbindung sperren* über die statische Sperrregel mit Commit, vorzeitig aufgehoben nach etwa 2,5 Minuten (der
Commit). **Nicht auf der Firewall getestet:** die Sperre über die statische Adressgruppe, die Quarantäne über die statische Gruppe,
das erneute Registrieren eines verlorenen Tags auf der Hardware, HA, IPv6. In den eigenen Tests von DENIS, gegen eine nachgebildete Firewall: Anlegen, Finden nach Name, Verschieben und Löschen der Regel, der Adressobjekte und des Dienstes; das Verschieben in die Quarantäne und Wiederherstellen; Beenden von Sitzungen; der Teil- und der vollständige Commit und was jeder veröffentlicht; ein langsamer Commit, ein fehlschlagender Commit, ein von der Firewall abgelehnter Commit, ein noch laufender oder dessen Antwort verloren ging (die Aktion ist *unconfirmed* und lässt sich noch aufheben); ein abgelehnter Schritt nach früheren Schritten (kompensiert, nichts zurückgelassen, oder *partial* und noch aufhebbar); die Ablehnungen wegen fehlender Zustimmung, Commit-Geltungsbereich und Laborschalter; verwaiste Objekte, nach Eigentümer-Tag gefunden und nur entfernt, wenn sie ihn tragen.

**Die Sperren über eine dynamische Gruppe (4.2).** Auf einem PA-220 mit PAN-OS 10.1.14-h9 beobachtet, mit einem Test-Tag, auf das keine Gruppe
passte (die nachgebildete Firewall antwortet in diesen Formen): Eine Registrierung antwortet mit Erfolg; eine zweite Registrierung desselben Tags
antwortet mit `status="error"` und der Eintragsmeldung `... already exists, ignore` (DENIS liest das als „das Tag war schon
da“, nie als sein eigenes); ein Entfernen antwortet mit Erfolg, ob das Tag da war oder nicht (daher liest DENIS davor und
danach zurück); die Liste der registrierten Adressen hat die Adresse, `from_agent`, `persistent` und die Tags und keine verbleibende Zeit;
der Header `X-PAN-KEY` funktioniert für `type=user-id`; ein Zeitlimit je Mitglied funktioniert, und eine zweite Registrierung ersetzt es (DENIS setzt nur
eines mit der Zustimmungseinstellung von 4.3, siehe „Das eigene Zeitlimit der Firewall“); das Tag war nach einem Commit und nach einem
vollständigen Neustart noch da. In den eigenen Tests von DENIS, gegen
die nachgebildete Firewall: Registrierung und Aufheben genau des Tags von DENIS, ein bereits vorhandenes Tag abgelehnt und nie entfernt, ein Tag,
das zwischen Plan und Schreiben erscheint, nicht übernommen, ein anderes DENIS-Tag und fremde Adressen als Warnungen, verlorene
Antworten bei Registrierung und Entfernen, die Prüfung der Einrichtung (fehlende Gruppe, statische Gruppe, ein Match mit mehr als dem Tag, keine oder eine
deaktivierte Sperrregel, eine Erlaubnisregel darüber), die Grenze der Firewall und der Anteil von DENIS, eine Firewall, die die Liste nicht blättert,
der Verbindungstest mit seinem Prüf-Tag (eines, das ein früherer Test zurückgelassen hat, wird zuerst entfernt, und die statischen Gruppen werden geprüft, wie eine Sperre sie prüft, 4.10.1), verwaiste Objekte aus beendeten Aktionen.

Noch **[verify]** für die dynamische Gruppe: die durchgängige Zeit vom Klick bis zum gesperrten Datenverkehr, ob offene Sitzungen
ohne `clear session` getrennt werden, das Blättern von `show object registered-ip` (`limit`, `start-point`; DENIS weicht auf ein
nicht geblättertes Lesen aus), die XML-Form von `show object registered-ip all option count` (DENIS weicht auf das Zählen der Liste aus), die
Rolle mit geringsten Rechten (*User-ID Agent* allein für das Schreiben der Tags), ob der Match der Gruppe das Tag-Objekt braucht, IPv6-Adressen, ein Neustart der Dataplane, ein HA-Failover, andere Modelle und Versionen.

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `type=config&action=move&where=top` setzt eine Sicherheitsregel an die erste Stelle, und `type=config&action=get` auf der Regelbasis listet die Regeln in Auswertungsreihenfolge auf. DENIS prüft die Position nach dem Verschieben und entfernt die Regel, wenn sie nicht oben gelandet ist.
* Eine Sicherheitsregel mit `any` als Quell- und Zielzone wird angenommen und trifft den Datenfluss, in welchen Zonen die beiden Hosts auch sind.
* `get` und `show` auf ein nicht existierendes Objekt antworten mit Erfolg und leerem Ergebnis oder mit einem Fehler, der sagt, dass das Objekt nicht existiert. DENIS liest beides als „nicht da“ und jeden anderen Fehler als „nicht feststellbar“ (nie als „nicht vorhanden“).
* Eine statische Adressgruppe braucht mindestens ein Mitglied, und `set` am Knoten `static` der Gruppe fügt ein Mitglied hinzu, ohne die anderen zu ersetzen. DENIS entfernt seinen eigenen Eintrag nicht, wenn er das einzige Mitglied ist, und sagt Ihnen, dass Sie einen Platzhalter hinzufügen sollen.
* `show config list changes` listet die ausstehenden Änderungen mit dem Administrator auf, der jede gemacht hat. Kann seine Antwort nicht gelesen werden, kann DENIS nicht feststellen, wessen Änderungen ein Commit veröffentlichen würde: Es lehnt die Aktion ab, bevor es etwas schreibt.
* Ein Commit-Job endet mit dem Ergebnis `OK`; jedes andere Ergebnis bedeutet, dass nichts veröffentlicht wurde.
* Ein Teil-Commit eines Administrators veröffentlicht nur die Änderungen dieses Administrators, auch wenn das Objekte sind, auf die die Regel verweist.
* `clear session all filter source <ip>` und `... filter destination <ip>` beenden die Sitzungen dieser Adresse. PAN-OS kann mit einem Fehler antworten, wenn keine Sitzung passt. DENIS meldet die Aktion dann als fehlgeschlagen (nichts geändert) statt als abgeschlossen.
* Ob bereits offene Sitzungen durch eine neue Sperrregel getrennt werden, hängt von der Einstellung für das erneute Zuordnen von Sitzungen ab („rematch all sessions on config policy change“). DENIS ändert sie nicht.
* Sicherheitsregeln gleichen die Adressen vor NAT und die Zonen nach NAT ab. Ein Ziel hinter einem Destination-NAT wird über seine öffentliche (ursprüngliche) Adresse getroffen.
* **Panorama.** Pre-Regeln, die Panorama an diese Firewall überträgt, werden vor der eigenen Regelbasis der Firewall ausgewertet, sodass sie einen Datenfluss noch erlauben können, den die Regel von DENIS sperrt. DENIS spricht mit der Firewall, nicht mit Panorama, und kann sie nicht sehen. Der Plan sagt das bei jeder Datenflusssperre. Das Platzieren der Regel von DENIS in einer Panorama-Gerätegruppe ist nicht gebaut.
* Die Felder `description` von Regel, Adresse und Dienst nehmen die Markierung an (deutlich unter ihrer Grenze von 1023 Zeichen).

## Grenzen

* Nur IPv4.
* Datenverkehr zwischen zwei Geräten im selben Subnetz passiert die Firewall nicht, und keine Regel darauf stoppt ihn.
* Die Regelposition ist nur die Spitze der lokalen Sicherheitsregelbasis. Kein anderer Anker wird angeboten, und gemeinsame oder Panorama-Regelbasen werden nicht geschrieben.
* Eine Sperrregel für einen Datenfluss in beide Richtungen besteht aus zwei Regeln (`denis-<tag>-<id>` und `denis-<tag>-<id>-r`).
* Für die statische Gruppe, die Datenflusssperre und ihre Objekte ist die Markierung in der Beschreibung das, was die Objekte von DENIS identifiziert. Eine
  registrierte Adresse hat keine Beschreibung: Dort identifizieren die eigenen Tag-Namen von DENIS und der Datensatz der Aktion die
  Registrierungen von DENIS.

## Zugangsdaten

Der API-Schlüssel wird nur im verschlüsselten Secret-Speicher (`nac.panos.api_key`) gespeichert und als Header `X-PAN-KEY` gesendet. Er wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben. DENIS verwendet nur die XML-API, nicht die REST-API: Nur die XML-API hat einen Commit und die Operationsbefehle, die DENIS braucht.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: dieselbe Sperrgruppe, dieselben Adressobjekte (`denis-block-<ip>`), dieselben Journalzeilen, derselbe eine Commit je Sperre. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben.

## Konfigurationsänderungen (4.6.0, Experimentell)

Aus, bis Sie für diese Firewall *Melden, wenn ein Commit stattfindet oder Änderungen auf einen warten (Experimentell)* ankreuzen. Alle 15
Minuten liest DENIS mit dem API-Schlüssel des Konnektors zwei Operationsbefehle `show` (nur GET, nichts wird geschrieben):
`show system last-commit-info` und `show config list change-summary`. Es sagt, **dass ein Commit stattgefunden hat** (zwischen zwei
Lesungen) und **ob Änderungen auf einen Commit warten** („not committed since …“, mit einem Hinweis nach der von Ihnen gewählten Stundenzahl).
Es sagt nie, was sich geändert hat oder wer committet hat: Es behält nur einen kurzen Fingerabdruck der ersten Antwort und „leer oder nicht“
der zweiten. Gemessen auf einem PA-220 mit PAN-OS 10.1.14-h9 (verifiziert); Einzelheiten, Grenzen und was noch offen ist:
[Konfigurationsänderungen](../config-changes.md#palo-alto-commits-und-änderungen-die-auf-einen-warten).

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Commits auf diesen Administrator beschränken (optional)**: Das PAN-OS-Administratorkonto, zu dem der API-Schlüssel von DENIS gehört. Ist es gesetzt, ist jeder Commit, den DENIS macht, ein Teil-Commit der eigenen Änderungen dieses Administrators, sodass ausstehende Änderungen anderer Administratoren nicht veröffentlicht werden. Ohne es macht DENIS einen vollständigen Commit, der alles Ausstehende veröffentlicht. Eine Datenflusssperre (Sperrregel) braucht es.
- **Name der Quarantäne-Adressgruppe (optional)**: Die statische Adressgruppe, die Sie für die Quarantäne angelegt haben. DENIS verschiebt ein Gerät hinein und zurück, und sonst nichts: Was die Gruppe erreichen darf, entscheiden Ihre eigenen Sicherheitsregeln. DENIS legt nie eine Erlaubnisregel an. Lassen Sie das Feld leer, um die Quarantäne für diese Firewall auszuschalten.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Sperr-Sicherheitsregel auf dieser Firewall anlegen, oben in der Sicherheitsregelbasis, mit dem Namen denis-... und als DENIS managed markiert, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an und verwendet nie eine andere Adresse als die beiden Hosts des Datenflusses. Es braucht den auf einen Administrator beschränkten Commit. Eine falsche Sperrregel kann Datenverkehr abschneiden: Schalten Sie dies nur ein, wenn Sie das hinnehmen.
- **Name der dynamischen Block-Adressgruppe (ohne Commit, empfohlen)**: Die dynamische Adressgruppe, die Sie für Sperren angelegt haben, mit genau einem Match: dem Sperr-Tag von DENIS unten. DENIS registriert dieses Tag für ein gesperrtes Gerät über die User-ID-API, sodass die Gruppe das Gerät ohne Commit in Sekunden aufnimmt; Ihre Sperrregel, die die Gruppe verwendet, oben in den Sicherheitsregeln, übernimmt das Sperren. DENIS legt die Gruppe oder die Regel nie an und ändert sie nie und prüft beide vor jeder Sperre.
- **Sperr-Tag (von DENIS)**: Leer lassen: DENIS trägt beim Speichern denis-blocked- und den sechsstelligen Tag dieser Installation ein. Geben Sie den gespeicherten Namen in einfachen Anführungszeichen als Match der dynamischen Gruppe in PAN-OS ein. Ein eigener Name muss mit denis- beginnen (Kleinbuchstaben, Ziffern und Bindestriche). DENIS registriert oder entfernt nie ein anderes Tag.
- **Name der Block-Adressgruppe (statisch, mit Commit)**: Optional, wenn die dynamische Gruppe gesetzt ist. Die statische Adressgruppe, der DENIS ein Gerät hinzufügt, gefolgt von einem Commit, der Minuten dauern kann. Sie ist der Ausweichweg, den Sie ausdrücklich wählen.
- **Name der dynamischen Quarantäne-Adressgruppe (optional, ohne Commit)**: Die dynamische Adressgruppe, die Sie für die Quarantäne angelegt haben, mit genau einem Match: dem Quarantäne-Tag von DENIS unten. DENIS registriert das Tag für ein Gerät in Quarantäne und entfernt es, wenn die Aktion endet, ohne Commit. Was die Gruppe erreichen darf, entscheiden Ihre eigenen Sicherheitsregeln. DENIS legt nie eine Erlaubnisregel an. Leer lassen, um dies auszuschalten.
- **Quarantäne-Tag (von DENIS)**: Leer lassen: DENIS trägt beim Speichern denis-quarantine- und den sechsstelligen Tag dieser Installation ein. Geben Sie den gespeicherten Namen in einfachen Anführungszeichen als Match der dynamischen Quarantänegruppe in PAN-OS ein.
- **Ein Tag erneut registrieren, wenn die Firewall es verloren hat**: Standardmäßig an. DENIS liest die registrierten Adressen der Firewall jede Minute und direkt, nachdem es einen Neustart sieht. Fehlt das Tag einer aktiven Sperre oder Quarantäne, wird die Aktion sofort als unbestätigt angezeigt, und wenn dies an ist, registriert DENIS das Tag nach einem Neustart der Firewall erneut, höchstens dreimal je Aktion und Stunde, nur solange jede Schutzprüfung das Gerät noch zulässt, und schreibt es ins Audit-Protokoll. Aus: DENIS zeigt die Aktion nur als unbestätigt und benachrichtigt Sie, wie immer, wenn das Tag ohne Neustart verschwand.
- **Höchstens so viele registrierte Adressen**: DENIS lehnt eine neue Sperre oder Quarantäne über eine dynamische Gruppe ab, wenn es auf dieser Firewall bereits so viele registrierte Adressen hält (Standard 200, von 1 bis 1000). Die eigene Grenze der Firewall wird mit jeder anderen Quelle geteilt (ein PA-220 fasst 1000); DENIS lehnt auch ab, wenn die Firewall bei 95 Prozent davon ist.
- **Die Firewall ein zeitlich begrenztes Tag selbst entfernen lassen (experimentell)** (4.3): Standardmäßig aus. Ist es an, registriert eine Sperre oder Quarantäne über eine dynamische Gruppe, die ein Ende hat, das Tag von DENIS mit dem eigenen Zeitlimit der Firewall, dem Ende plus 15 Minuten, sodass die Firewall das Tag selbst entfernt, wenn DENIS am Ende nicht läuft. DENIS hebt die Aktion weiterhin zu ihrem Ende auf. Verlängern erneuert zuerst das Zeitlimit und wird abgelehnt (das Ende bleibt), wenn es das nicht kann. Eine dauerhafte Aktion oder eine länger als 30 Tage erhält kein Zeitlimit. Experimentell: Das Zeitlimit selbst wurde auf einem PA-220 mit PAN-OS 10.1.14-h9 als funktionierend gesehen, die Nutzung durch DENIS wurde noch nicht auf einer Firewall ausgeführt (siehe „Das eigene Zeitlimit der Firewall“).

- **Melden, wenn ein Commit stattfindet oder Änderungen auf einen warten (Experimentell)** (4.6.0): Standardmäßig aus. Nur lesend: Alle 15 Minuten sendet DENIS mit demselben API-Schlüssel zwei `show`-Befehle, einen für den letzten Commit und einen für die Änderungen, die auf einen Commit warten, und sagt, wann ein Commit stattfand und ob Änderungen auf einen warten. Es liest oder speichert nie die Konfiguration und nie, wer committet hat. Siehe [Konfigurationsänderungen](../config-changes.md#palo-alto-commits-und-änderungen-die-auf-einen-warten).

## 4.5.0: Prüfungen, die dynamische Gruppe und Commits

* **Das vsys wird** für jede Methode festgehalten (vorher: nur für die dynamischen Gruppen); Aufhebungen und
  Zurücklesen gehen an das vsys, in dem die Aktion gemacht wurde. Eine vor 4.5.0 gemachte Aktion verwendet die heutige
  Einstellung. Seit 4.10.1 sieht die Suche nach übrig gebliebenen Objekten beendeter Aktionen in das vsys und die Gruppen der
  heutigen Einstellungen und in die, die die Datensätze von DENIS für diesen Konnektor nennen (gegen eine simulierte Firewall getestet);
  ein vsys, das kein Datensatz nennt, prüfen Sie selbst auf Objekte namens `denis-...`.
* **Mehrere vsys sind nicht auf Geräten geprüft.** Der Befehl, der die offenen Sitzungen einer gesperrten Adresse beendet, nennt kein vsys. Auf
  einer Firewall mit mehreren vsys, die dieselben privaten Adressen verwenden, kann er auch Sitzungen dieser Adresse in einem anderen vsys
  beenden (beste Vermutung: auf einer solchen Firewall nicht ausprobiert). Dort können sie neu geöffnet werden; die Sperre selbst bleibt in ihrem eigenen vsys.
* **Ein zurückkommendes Tag.** Findet der Abgleichjob das Tag von DENIS wieder, direkt bevor er es registrieren würde
  (ein Neustart füllt die Tabelle neu, ein HA-Partner synchronisiert), wird es als die eigene Registrierung von DENIS genommen: nicht zweimal registriert,
  vom nächsten Durchlauf bestätigt und vom Aufheben entfernt. Es wird nur dann als das eines anderen (`lost_to_other`) markiert, wenn
  eine andere aktive Aktion dieser Installation dafür zuständig ist. Eine Auflistung mit voller Seite oder mehr wird Adresse für
  Adresse geprüft, bevor eine Adresse als fehlend zählt. Eine von einer früheren Version markierte Aktion, deren eigene Schritte die Registrierung
  von DENIS zeigen, wird trotzdem aufgehoben.
* **Das eigene Zeitlimit der Firewall** wird nie durch ein dauerhaftes Tag ersetzt: Eine Registrierung mit Zeitlimit, deren Datensatz kein Ende hat, wird
  nicht erneut registriert, und eine Zeile hinter ihrem Ende bleibt dem Ablauf überlassen.
* **Regelmethoden** (Datenfluss, URL-Kategorie): Eine Regel, die noch in der laufenden Konfiguration, aber nicht mehr an erster Stelle, deaktiviert oder
  bearbeitet ist, lässt die Aktion mit einem Hinweis aktiv; eine Regel nur in der Candidate-Konfiguration ist „noch nicht committet“; nur eine Regel, die
  in beiden weg ist, schließt die Aktion. Nur die eigenen Sperrregeln dieser Installation zählen über der Regel von DENIS.
* **Der Commit eines anderen.** Wird der Commit von DENIS abgelehnt, nachdem ein anderer Commit (eines Administrators, ein Panorama-Push)
  die halb gemachte Änderung von DENIS bereits veröffentlicht hat, bleibt die Aktion offen (unbestätigt), und ihr Aufheben committet die Entfernung,
  statt als „nichts wurde geändert“ zu schließen (beste Vermutung zum Zeitablauf; die Prüfung liest die laufende Konfiguration).
* Kann die Firewall nicht erreicht werden, um zu fragen, wer ausstehende Änderungen hat, nennt die Ablehnung jetzt den Transportfehler.

## 4.10.1: was als verschwunden zählt

* **Adressgruppe (statisch):** Das Objekt von DENIS in der laufenden Gruppe mit einer anderen Adresse ist eine
  Abweichung; eines, das nur in der Candidate-Konfiguration steht, ist „noch nicht committet“; nur ein Objekt, das in
  keiner von beiden steht, schließt die Aktion.
* **Dynamische Gruppe:** Ein Tag, das noch registriert ist, während die Gruppe die Adresse nicht aufführt oder die
  Sperrregel nicht mehr sperrt, ist eine Abweichung. Nur ein Tag, das nicht mehr registriert ist, zählt als verloren.
* **Sperren von Datenflüssen und Webadressen:** Fehlt eine von mehreren Regeln in der laufenden Konfiguration, ist das
  eine Abweichung.

<!-- source-sha256: 5daa62028f08185d838a96db7994d97796ca0d6a7f3d2672887c0c3f9b1d418a -->
