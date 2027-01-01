# Durchsetzung: Check Point Management API

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/checkpoint.md).*

Status: **Experimentell.** Alles Folgende wurde aus der veröffentlichten Referenz der Management API von Check Point gebaut und gegen einen nachgebildeten Management Server in den eigenen Tests von DENIS geprüft. Es wurde nie gegen einen echten Security Management Server ausgeführt. Die noch unbewiesenen Verhaltensweisen des Herstellers stehen unten unter *Verifiziert und nicht verifiziert*.

Laborbetrieb: Die alte Sperre (*Gerät blockieren*, die Adressgruppe) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Quarantäne und Datenflusssperren sind neu in 4.1 und brauchen diesen Schalter und außerdem *Experimentelle Aktionen erlauben (Laborbetrieb)*. Eine Datenflusssperre braucht zusätzlich, dass auf diesem Konnektor *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* angekreuzt ist. Testen, Lesen und Aufheben funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für DNS- und Verzeichnisserver, für alles in *Diese IP-Adressen nie blockieren* und für die Adresse, mit der Sie die Konsole erreichen. Das Aufheben wird aus diesen Gründen nie abgelehnt.

## Was DENIS auf einem Check Point tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Gruppe) | Ein Host-Objekt (`denis-<tag>-<id>` auf dem neuen Weg, `denis-block-<ip>` auf den alten Wegen), in die Gruppe aufgenommen, die Sie für Sperren angelegt haben, dann ein Publish und eine Installation des Policy-Pakets. | Es legt nicht die Regel an, durch die die Gruppe etwas sperrt: Das tut **Ihre eigene Sperrregel**, die auf die Gruppe verweist. Es beendet keine offenen Verbindungen. |
| **Quarantäne** (Gruppe) | Dasselbe Host-Objekt, in eine zweite Gruppe aufgenommen, die Sie für die Quarantäne angelegt haben, dann Publish und Installation. | Es legt **gar keine Regel** an und nie eine Erlaubnisregel. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Regeln. |
| **Datenfluss sperren** (Sperrregel) | Zwei Host-Objekte (`denis-<tag>-<id>-src` und `-dst`), ein TCP- oder UDP-Dienstobjekt `denis-<tag>-<id>-svc` für ein Protokoll und einen Port und eine Zugriffsregel `denis-<tag>-<id>` mit der Aktion **Drop**, oben in der Zugriffsebene platziert, dann Publish und Installation. Bei beiden Richtungen: eine zweite Regel `denis-<tag>-<id>-r`. | Es schreibt nie eine Accept- oder andere Erlaubnisregel, nie ein Netzwerk, `Any` als Quelle oder Ziel oder eine Regel für die eigenen Adressen des Gateways. ICMP wird abgelehnt (DENIS baut keine ICMP-Dienstobjekte). Nur mit angekreuztem *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. |
| Sitzungen beenden | **Über die Management API nicht möglich.** | Die Management API dokumentiert keinen Aufruf, der eine offene Verbindung beendet. Die eigenen SAM-Befehle des Gateways sind eine andere Produktoberfläche, die DENIS nicht nutzt. |
| Port deaktivieren | Auf einer Firewall nicht möglich. | |

Jedes Objekt, das DENIS anlegt, trägt die Markierung in seinem Kommentar (`DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>`), daher ist das Entfernen exakt: DENIS entfernt anhand des Namens nur, was seine eigene Markierung trägt, und ein Objekt mit dem Tag einer anderen Installation wird nie angefasst. Von Ihnen eingetippter Text (die Begründung) wird nie auf den Check Point geschrieben.

## Publish und Installation gehören zur Aktion

Die Änderungen einer Management-Sitzung sind privat für diese Sitzung, bis sie **veröffentlicht** (publish) wird, und ein Gateway setzt nur durch, was eine **Policy-Installation** übertragen hat. DENIS tut daher Folgendes und hält jeden Teil als Schritt fest, den Sie in den Details der Aktion lesen können:

1. **Anmelden** (eine Sitzung je Aktion).
2. **Zuerst lesen.** Die Gruppe (sie muss existieren und bereits ein Mitglied haben, legen Sie also einen Platzhalter hinein) und für eine Regel die Zugriffsebene. **DENIS lehnt ab, wenn ein anderer Administrator unveröffentlichte Änderungen hat**: Es liest die offenen Sitzungen, und enthält eine eines anderen Änderungen, sagt der Plan, wessen, und nichts wird geschrieben. Kann Ihre Version DENIS diese Liste nicht geben, lehnt DENIS ebenfalls ab, außer Sie kreuzen *Nicht auf unveröffentlichte Änderungen anderer Administratoren prüfen* an (standardmäßig aus; lesen Sie die Warnung dazu).
3. **Die Änderungen** in der Sitzung vornehmen.
4. **Bei einer Regel: Die Regelbasis innerhalb der Sitzung zurücklesen und prüfen, dass die Regel oben steht, bevor irgendetwas veröffentlicht wird.** Ist das nicht so, wird die Sitzung verworfen, und nichts wird je veröffentlicht.
5. **Veröffentlichen** und auf die zugehörige Aufgabe warten.
6. **Das Policy-Paket auf den von Ihnen genannten Gateways installieren** und auf die zugehörige Aufgabe warten. Die Aufgabennummer wird im Schritt behalten, sodass eine spätere Prüfung Check Point erneut fragen kann.
7. **Abmelden.**

* **Schlägt etwas vor dem Publish fehl, verwirft DENIS die Sitzung** (`discard`), sodass nichts Halbfertiges veröffentlicht wird und kein anderer Administrator es sieht.
* **Geht die Antwort auf das Publish verloren,** wird nichts verworfen (es könnte veröffentlicht worden sein): Die Aktion ist *nicht bestätigt*, und DENIS fragt erneut.
* **Eine veröffentlichte, aber nicht installierte Änderung wird nicht durchgesetzt.** DENIS sagt *nicht bestätigt*, bis ein Zurücklesen die Änderung zeigt und die Installationsaufgabe erfolgreich war. Ein späteres *Jetzt prüfen* fragt Check Point, ob die Installationsaufgabe abgeschlossen ist.
* **Eine Installation überträgt alles, was im Paket bereits veröffentlicht ist**, einschließlich veröffentlichter Änderungen anderer Administratoren, die noch nicht installiert wurden. DENIS zeigt das in jedem Plan (und die bestehende Warnung, dass die Installation auch jede andere ausstehende Richtlinienänderung im Paket veröffentlicht, bleibt).
* Ein Publish und eine Installation können jeweils Minuten dauern. Die Zeitbegrenzung einer Aktion beginnt, wenn die Installation abgeschlossen ist.

Ein Aufheben entfernt das Mitglied (und das Host-Objekt), veröffentlicht und installiert. Ein Aufheben, dessen früherer Versuch veröffentlicht, aber nicht installiert hat, installiert nur. DENIS installiert nur auf den Gateways, die die Konnektoreinstellungen nennen; wurde die Sperre auch auf einem Gateway installiert, das nicht mehr genannt ist, bleibt die Aktion offen und nennt dieses Gateway, bis dort eine Policy ohne die Sperre installiert ist (seit 4.10.1). Lehnt Check Point ab oder stehen unveröffentlichte Änderungen eines anderen Administrators im Weg, bleibt die Aktion aktiv, und DENIS versucht es erneut, mit wachsenden Pausen, und sagt es Ihnen.

## Einrichtung auf dem Check Point

Prüfen Sie diese Punkte anhand der Dokumentation von Check Point für Ihre Version, bevor Sie sich darauf verlassen.

1. **Die Sperrgruppe und Ihre eigene Regel.** Legen Sie eine **Gruppe** an, die den Sperren von DENIS gewidmet ist (mit einem Platzhaltermitglied, zum Beispiel einem Host-Objekt für `192.0.2.255`), und eine **Drop-Regel**, die oben in der Regelbasis darauf verweist. DENIS legt diese Regel nie an und ändert sie nie.
2. **Quarantäne (optional).** Eine zweite Gruppe (mit einem Platzhaltermitglied) und **Ihre eigenen Regeln**, die sie verwenden: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und verwerfen Sie den Rest. DENIS legt diese Regeln nie an, prüft oder ändert sie nicht. Datenverkehr innerhalb des eigenen Subnetzes des Geräts läuft nicht durch das Gateway und ist nicht betroffen.
3. **Datenflusssperren (optional).** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS hier Zugriffsregeln schreibt. Es ist standardmäßig aus; das Einschalten braucht erneut Ihr Passwort, wie das Einschalten der Durchsetzung. Nennen Sie die **Zugriffsebene** (Standard `Network`), in der DENIS seine Regeln oben einfügt. Eine Regel in einer Ebene darüber oder eine vererbte Regel aus einer höheren Richtlinie kann Datenverkehr noch durchlassen, bevor die Regel von DENIS betrachtet wird, und DENIS kann sie nicht sehen.
4. **Ein Administrator für DENIS** (oder ein **API-Schlüssel**, ab R81.20) mit einem Berechtigungsprofil, das die Objekte und die Zugriffsebene lesen und bearbeiten, veröffentlichen, die Richtlinie auf den Gateways installieren und **die Sitzungen anderer Administratoren lesen** darf (für die obige Prüfung; ob ein Profil Sitzungen lesen darf, ist **[verify]**). Verwenden Sie ein eigenes Konto und schalten Sie die Management API ein (*Manage & Settings → Blades → Management API*).
5. **Das Policy-Paket und die Gateways.** Nennen Sie das Policy-Paket und die Gateway- oder Cluster-Objekte, die die Installation als Ziel hat (mindestens eines).
6. **In DENIS** (*Netzwerk → Ausstattung → Connector hinzufügen → Check Point*): **Basis-URL**, **Authentifizierungsmodus**, **Benutzername** (Passwortmodus), das **Secret** (versiegelt als `nac.checkpoint.password` oder `nac.checkpoint.api_key` gespeichert), die **Domäne** (nur Multi-Domain), das **Policy-Paket**, die **Gateways**, die **Sperrgruppe**, die optionale **Quarantänegruppe** und **Zugriffsebene** sowie die Adressen, die nie blockiert werden sollen. Solange der Konnektor aktive Aktionen hat, wird eine Änderung der Domäne wie eine Änderung der Basis-URL abgelehnt: Ihr Aufheben würde in der anderen Domäne suchen.

## Was DENIS festhält

Die Journalzeile wird geschrieben, bevor sich etwas ändert (`unconfirmed`), der Audit-Eintrag, bevor der Konnektor angefasst wird, und jede Anfrage, die etwas ändert, ist ein Schritt (Host angelegt, Mitglied hinzugefügt, Regel angelegt und ihre Position geprüft, Publish und Installation mit Aufgabennummern und Zeiten, Verwerfen). Ein Aufheben oder ein automatisches Ende entfernt anhand von Name und Markierung.

Objekte und Regeln, die die Markierung Ihrer DENIS-Installation tragen, aber zu keiner aktiven Aktion gehören (zum Beispiel nach einer Datenbankwiederherstellung), werden als verwaiste Objekte aufgeführt, mit einer Schaltfläche zum Entfernen. Das Entfernen nimmt sie aus den Gruppen, löscht sie, veröffentlicht und installiert, und wird daher durch dieselbe Prüfung auf unveröffentlichte Änderungen anderer Administratoren zurückgehalten. Objekte mit dem Tag einer anderen Installation und alles ohne die Markierung werden nie als die von DENIS aufgeführt und nie entfernt.

## Die alten Wege

Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)).

## Alles von Hand entfernen

Entfernen Sie in der SmartConsole zuerst das Mitglied aus Ihrer Gruppe, löschen Sie die Host- und Dienstobjekte mit dem Namen `denis-...` und die Regeln mit dem Namen `denis-...`, veröffentlichen Sie und installieren Sie dann die Richtlinie.

## Verifiziert und nicht verifiziert

* **Verifiziert (gegen einen lokalen nachgebildeten Management Server über TLS, in der Testsuite):** die Anfragefolge und dass sie für die alten Wege dieselbe ist, die Ablehnung, solange ein anderer Administrator unveröffentlichte Änderungen hat (und wenn die Sitzungen nicht gelesen werden können, und mit ausgeschalteter Prüfung), das Verwerfen nach jeder Ablehnung vor dem Publish, kein Verwerfen nach einer verlorenen Publish-Antwort, dass eine Regel innerhalb der Sitzung oben geprüft wird und eine dort nicht gelandete Regel verworfen und nie veröffentlicht wird, dass immer nur Drop-Regeln gebaut werden, dass die Quarantäne nur Mitgliedschaftsaufrufe sendet, eine Installation, die nie endet (nicht bestätigt, dann durch erneutes Fragen der Aufgabe geklärt), eine fehlgeschlagene Installation, ein Aufheben, das nur installiert, Auflisten und Entfernen verwaister Objekte nur nach Markierung, ein fremdes Objekt unter einem DENIS-Namen, das in Ruhe gelassen wird, und dass Ablehnungen nichts senden.
* **Nicht verifiziert: alles auf einem echten Security Management Server.** Insbesondere Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):
  * `login` liefert `sid` und die `uid` der Sitzung; `X-chkp-sid` wird bei jedem anderen Aufruf angenommen; die Anmeldeform mit API-Schlüssel funktioniert ab R81.20.
  * **`show-sessions` (mit `view-published-sessions` false) listet die offenen Sitzungen mit `user-name`, `uid` und einer `changes`-Zahl auf**, und eine Sitzung eines anderen Administrators mit Änderungen ist unveröffentlichte Arbeit. Dokumentiert: Die API-Referenz von Check Point (2.0) führt `changes` („Number of pending changes“) für eine Sitzung auf. Beste Vermutung: dass ein Server es immer sendet; DENIS fragt nach den vollständigen Angaben, um es dort sicher zu bekommen, wo es existiert, und eine Sitzung ohne es zählt als „nicht lesbar“. Antwortet Ihre Version anders, lehnt DENIS ab, bis Sie die obige Option ankreuzen.
  * `add-host`, `add-service-tcp` und `add-service-udp` nehmen einen Text `comments`, und `set-group` nimmt `members.add` und `members.remove`; `delete-host` wird abgelehnt, solange noch eine Gruppe auf das Objekt verweist; eine **leere Gruppe wird angenommen** (DENIS erzeugt nie eine: Es weigert sich, in eine leere Gruppe einzufügen).
  * `add-access-rule` mit `position` `top` und `action` `Drop` setzt die Regel an die erste Stelle der Ebene; **`show-access-rulebase` zeigt die eigenen unveröffentlichten Änderungen der Sitzung** und verschachtelt Regeln in `access-section`-Einträgen (DENIS durchläuft sie). DENIS prüft die Position, indem es die Regelbasis selbst liest, sodass eine Version, die die Regel anderswo platziert, die Aktion fehlschlagen lässt, statt sie zu veröffentlichen.
  * `publish` und `install-policy` antworten mit einer `task-id`, und `show-task` meldet `succeeded`, `failed`, `partially succeeded` oder `in progress`. Die API von Check Point hat keinen Aufruf, der liest, was ein Gateway derzeit durchsetzt; *durchgesetzt* bedeutet daher, dass die Installationsaufgabe erfolgreich war und die Datenbank die Änderung zeigt, nicht dass DENIS gesehen hat, wie ein Gateway Datenverkehr verwirft.
  * Ob `discard` in jedem Fall nichts zurücklässt; ob eine Sitzung, die nie abgemeldet wird, weiter Sperren hält (DENIS meldet sich immer ab).

## Grenzen

* Nur IPv4.
* Eine Änderung ist erst nach der Installation in Kraft, Minuten später, ein Aufheben ebenso. Der Dialog Reagieren, der Plan und das Aufheben sagen das (4.11.0). Wählen Sie eine Zeitbegrenzung von mindestens mehreren Minuten.
* Gerät blockieren und Quarantäne tun nichts, bis **Ihre eigene** Regel auf die Gruppe verweist.
* Eine Sperre stoppt neue Verbindungen; offene Verbindungen bleiben offen. Sie stoppt keinen Datenverkehr innerhalb eines Subnetzes.
* Ebenen über der Ebene von DENIS, vererbte Regeln und Regeln in anderen Policy-Paketen sind für DENIS nicht sichtbar.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Name der Quarantänegruppe (optional)**: Die Gruppe, die Sie für die Quarantäne angelegt haben. DENIS verschiebt ein Gerät hinein und wieder heraus, und sonst nichts: Was die Gruppe erreichen darf, entscheiden Ihre eigenen Regeln auf dem Check Point. DENIS legt nie eine Erlaubnisregel an. Lassen Sie das Feld leer, um die Quarantäne für diesen Check Point auszuschalten.
- **Zugriffsebene für Sperrregeln (Standard Network)**: Die Zugriffsebene Ihres Policy-Pakets, in der DENIS oben eine Sperrregel einfügt, wenn Sie einen Datenfluss sperren. Lassen Sie das Feld leer, um Network zu verwenden.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Drop-Regel oben in der Zugriffsebene anlegen, mit dem Namen denis-... und dem Vermerk DENIS managed, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an und verwendet nie eine andere Adresse als die beiden Hosts des Datenflusses. Eine falsche Sperrregel kann Datenverkehr abschneiden: Schalten Sie dies nur ein, wenn Sie das hinnehmen.
- **Nicht auf unveröffentlichte Änderungen anderer Administratoren prüfen**: Standardmäßig aus. Das Installieren einer Richtlinie überträgt alles, was im Paket bereits veröffentlicht ist, und DENIS weigert sich zu veröffentlichen und zu installieren, solange ein anderer Administrator unveröffentlichte Änderungen in einer offenen Sitzung hat oder wenn es die offenen Sitzungen nicht lesen kann. Kreuzen Sie dies nur an, wenn Ihre Version DENIS diese Liste nicht geben kann und Sie hinnehmen, dass DENIS handeln kann, während jemand anderes bearbeitet.

## 4.5.0: Prüfungen, Installationen und Sitzungen

* **Veröffentlicht, aber nicht installiert.** Eine Aktion, deren Host oder Regel wie geplant auf dem Management Server liegt, deren
  Installation aber fehlgeschlagen ist, bleibt aktiv und nicht bestätigt („... not installed on the gateways yet“), statt zu schließen; eine noch laufende
  Installation ist „nicht feststellbar“. Eine Regel, die nicht mehr an erster Stelle oder nicht mehr wie geplant ist, lässt die Aktion mit einem
  Hinweis aktiv.
* **„install started“** wird mit der Aufgaben-ID festgehalten, bevor DENIS wartet, sodass eine spätere Prüfung nach einem Stopp die Aufgabe fragt.
* **Das Entfernen einer Sperre, die nie installiert wurde,** braucht keine eigene Installation: keine reinen Installationswiederholungen des ganzen
  Pakets.
* **Ein Aufheben eines Datenflusses**, dessen Dienst- oder Host-Objekt sich nicht löschen lässt (eine Regel eines Administrators verwendet es), entfernt
  und veröffentlicht die Regeln trotzdem; die Objekte werden als zurückgelassen aufgeführt.
* **Eine eigene frühere Sitzung von DENIS.** DENIS nennt seine Management-Sitzungen „DENIS“. Eine frühere Sitzung des eigenen
  Kontos von DENIS unter diesem Namen, die noch Änderungen enthält (eine verlorene Publish-Antwort, ein Stopp), wird vor dem
  nächsten Schreiben anhand ihrer ID verworfen; eine, die sich nicht verwerfen lässt, wird als die eigene von DENIS benannt („An earlier Management session of DENIS ...“).
  Seit 4.6.0 geschieht das nur, wenn DENIS schreibt (ein Anwenden, ein Aufheben, ein Entfernen), als erster festgehaltener Schritt dieser
  Aktion; das Erstellen eines Plans liest nur die Sitzungen und ändert nichts auf dem Management Server.
  **[verify]** auf einem echten Server, dass `show-sessions` den Sitzungsnamen liefert.

## 4.6.2: eine umbenannte Gruppe und ein bearbeiteter Host

Aus dem Code dokumentiert. Eine Sperrgruppe, die unter ihrem Namen nicht gefunden wird, während das Host-Objekt von DENIS noch vorhanden ist, ist „nicht feststellbar“:
Das Aufheben entfernt nichts und bleibt offen, die Prüfung zeigt, dass sie es nicht feststellen kann. Ein Host von DENIS in der Gruppe mit bearbeitetem
Kommentar oder bearbeiteter Adresse ist eine Abweichung, nicht verschwunden; das Aufheben nimmt ihn aus der Gruppe.

Eine Gruppe, die ohne ihre Mitgliederliste beantwortet wird, ist eine Antwort, die DENIS nicht lesen kann, nie eine leere Gruppe (auch für eine Zeile des alten
Weges: Ihr Aufheben entfernt dann nichts und ist nicht „aufgehoben“). Eine in der SmartConsole umbenannte Drop-Regel einer Datenflusssperre (sie trägt noch den Kommentar von DENIS und nennt die eigenen
Hosts der Aktion) ist eine Abweichung, nie „verschwunden“; das Aufheben entfernt sie.

## 4.10.1: eine bearbeitete Regel und eine Entfernung, die nicht installiert ist

Aus dem Code dokumentiert; nicht auf einem echten Management Server ausprobiert.

* **Eine Regel, die DENIS angelegt und eine Person bearbeitet hat, wird nicht gelöscht.** Wurden der Kommentar, die
  Aktion, die Adressen oder der Dienst der Regel von DENIS in SmartConsole geändert, wird das Aufheben abgelehnt und
  nennt die Regel, und die Aktion bleibt als Abweichung offen. Prüfen Sie die Regel, löschen Sie sie in SmartConsole,
  wenn sie nicht gebraucht wird, veröffentlichen Sie, und heben Sie die Aktion erneut auf. Eine Regel, die nur
  verschoben, deaktiviert oder umbenannt wurde, entfernt das Aufheben weiterhin. Dasselbe gilt für eine bearbeitete
  Regel, die auch umbenannt wurde: DENIS findet sie über seine eigenen Host-Objekte.
* **Eine bearbeitete Regel übernehmen.** Wollen Sie die Regel behalten, wählen Sie nach dem abgelehnten Aufheben *Von
  Hand gelöst …* und bestätigen, dass Sie sie übernehmen. Das braucht einen Grund und Ihr Passwort und wird ins
  Audit-Protokoll geschrieben. Der Datensatz schließt als *Außerhalb von DENIS geändert*; die Regel und die Objekte
  von DENIS, die sie benutzt, bleiben, und DENIS überwacht und beendet sie nicht mehr. Eine Regel, die noch so ist,
  wie DENIS sie gesetzt hat, wird abgelehnt: Heben Sie sie stattdessen auf.
* **Eine Entfernung, die nicht installiert ist, ist nicht „verschwunden“.** Hat DENIS die Entfernung einer Sperre
  veröffentlicht und die Installation schlug fehl, setzen die Gateways die Sperre weiterhin durch: Die regelmäßige
  Prüfung antwortet „nicht feststellbar“, bis eine Gateway-Richtlinie da ist, die neuer als die letzte
  Veröffentlichung ist. Heben Sie die Aktion erneut auf.
* **Auch eine Entfernung, die jemand anderes veröffentlicht und nicht installiert hat, ist nicht „verschwunden“.**
  DENIS vergleicht die Zeit der letzten Veröffentlichung (`show-last-published-session`) mit dem Installationsdatum
  der Richtlinie jedes Gateways in den Einstellungen (`show-gateways-and-servers`). Bis jedes neuer ist, ist die
  Aktion *nicht bestätigt*; Daten, die nicht gelesen werden können, sind „nicht feststellbar“. Installieren Sie die
  Richtlinie in SmartConsole, oder heben Sie die Aktion auf: DENIS installiert sie dann. Auch jede spätere
  Veröffentlichung zählt, sodass die Aktion auf einem Server mit vielen Veröffentlichungen bis zur nächsten
  Installation offen bleiben kann. Eine Veröffentlichung während einer laufenden Installation kann installiert
  aussehen (beste Vermutung: Check Point datiert die Installation, nicht die kompilierte Revision).
* **Ein Gateway, das die Sperre hatte und vom Management Server nicht aufgeführt wird** (umbenannt, vor dem DENIS-Konto
  verborgen oder außer Betrieb genommen), ist „nicht feststellbar“: DENIS weiß nicht, ob es noch sperrt. Die Aktion
  bleibt offen und nennt das Gateway. Prüfen Sie es; wenn es nicht sperrt, markieren Sie die Aktion als *Von Hand gelöst*.

<!-- source-sha256: cb66f9256bd056f2ace79dcec338da233adf856969ce1d9d16228a8b236f605f -->
