# Durchsetzung: Juniper SRX

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/juniper.md).*

Status: **Experimentell.** Alles Folgende wurde aus der Dokumentation von Juniper zu NETCONF und der Junos XML API gebaut und gegen eine nachgebildete SRX in den eigenen Tests von DENIS geprüft. Es wurde nie gegen eine echte SRX ausgeführt. Nichts hier ist als auf Hardware validiert geführt.

Laborbetrieb: Die Host-Sperre (Adresssatz) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die in 4.1 neuen Aktionen (Datenflusssperre, Quarantäne, Sitzungen beenden) brauchen zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für die Adressen auf der Schutzliste dieses Konnektors, für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen) und für jede Adresse, die der SRX selbst gehört, bevor irgendetwas gesendet wird. Das Aufheben wird aus diesen Gründen nie abgelehnt.

DENIS spricht mit der SRX über **NETCONF über SSH**, mit dem eigenen Programm `ssh` des Hosts (und `sshpass` für ein Passwort oder einen geschützten Schlüssel): Es implementiert SSH nicht selbst. Beide Programme müssen in einem Systemordner liegen, und sie und ihr Ordner müssen root gehören, ohne Schreibrecht für irgendjemand anderen (seit 4.10.1); `sshpass` aus Homebrew unter macOS wird daher abgelehnt. Seit 4.10.1 zählen nur die Einstellungen des Konnektors: DENIS liest die Konfigurationsdateien von `ssh` weder des Hosts noch des Dienstbenutzers und bietet keinen Schlüssel eines SSH-Agenten an. Junos hat keine REST-API, die so universell ist.

## Was DENIS auf einer SRX tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Adresssatz) | Ein Adressobjekt `denis-<tag>-<id>` (die Adresse des Geräts, `/32`) im globalen Adressbuch, in den Adresssatz aufgenommen, den Sie für Sperren angelegt haben. Dann beendet es die offenen Sitzungen des Geräts, wie viele es auch sind. Lehnt die SRX das ab oder ist sie dafür nicht erreichbar, bleibt die Sperre in Kraft und kann aufgehoben werden, ist aber „Nicht bestätigt“ und sagt, warum. | Es legt die Richtlinie, die den Satz verwendet, nie an und ändert sie nie. Eine Adresse, die bereits unter einem anderen Namen im Satz steht, wird abgelehnt: DENIS übernimmt nie einen Eintrag, den es nicht selbst angelegt hat. |
| **Quarantäne** (Quarantäne-Adresssatz) | Dasselbe, in einen zweiten Adresssatz, den Sie für die Quarantäne angelegt haben. | Es legt nie eine Erlaubnisrichtlinie an und ändert Ihre Richtlinien nie. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Richtlinien für diesen Satz (DHCP, DNS, NTP, ein Remediation-Server). DENIS prüft sie nicht. |
| **Datenfluss sperren** (Sperrregel) | Eine Sicherheitsrichtlinie `denis-<tag>-<id>` (`then deny`, protokolliert) für genau eine Quelle, ein Ziel, ein Protokoll und einen Port, **an erster Stelle in der Richtlinienliste des Zonenpaars**, über das die beiden Adressen erreicht werden, dazu zwei Adressobjekte für einzelne Hosts und, bei einem Port, eine benutzerdefinierte Anwendung, alle danach benannt. Ein Datenfluss in beide Richtungen sind zwei Richtlinien, in den beiden Zonenpaaren. | Nur mit dem Schalter je Instanz *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. Nur sperren: Kein Codepfad baut eine Permit- oder Reject-Richtlinie. Nie `any` als Adresse. Nie eine globale Richtlinie (siehe unten). Bereits offene Sitzungen laufen weiter, bis sie enden oder gelöscht werden: Die Richtlinie verhindert neue. |
| **Sitzungen beenden** (Sitzung löschen) | `clear security flow session source-prefix <ip>/32` und `destination-prefix <ip>/32`, nachdem die Sitzungen der Adresse gezählt wurden (höchstens 2000). | Es lässt sich nicht rückgängig machen. Das Gerät kann sofort neue Sitzungen öffnen. Kann die Zahl nicht gelesen werden oder liegt sie über 2000, beendet DENIS keine. |
| Port deaktivieren | Nicht verfügbar: Eine SRX hat keinen Access-Port, den DENIS ausschalten könnte. (EX-Switches sind ein anderer Konnektor.) | |

Jedes Objekt, das DENIS anlegt, trägt `DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` in seiner `description`. Text, den Sie als Begründung eingetippt haben, wird nie an die SRX gesendet. DENIS löscht nur Objekte, die seinen eigenen Eigentümer-Tag tragen. Ein Objekt mit einem Namen im DENIS-Stil, das den Tag nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt.

## Der Commit gehört zur Aktion

Junos führt neben der laufenden Konfiguration eine **Kandidatenkonfiguration**, und ein **Commit** veröffentlicht den gesamten Kandidaten. DENIS behandelt das als Teil der Aktion und hält jeden Schritt fest:

1. Es **sperrt** (lock) den Kandidaten und **vergleicht** ihn mit der laufenden Konfiguration. Hat jemand anderes nicht committete Änderungen darin, lehnt DENIS ab und ändert nichts: Ein Commit würde dessen unfertige Arbeit veröffentlichen. Es fasst diese Änderungen nicht an und verwirft sie nicht.
2. Es **bearbeitet** den Kandidaten und **prüft** das Ergebnis (`commit check`), sodass eine Änderung, die die SRX ablehnen würde, abgelehnt wird, ohne dass etwas committet ist. Ein Fehler nach der Bearbeitung lässt den Kandidaten so, wie er war (`discard-changes`, auch aus einer zweiten Sitzung, wenn die erste verloren ging, und nur, wenn der Unterschied die eigenen Namen von DENIS nennt).
3. Eine Änderung, die etwas **hinzufügt** (ein Satzmitglied, eine Richtlinie), wird mit **`commit confirmed 2`** committet: Sofern DENIS nicht bestätigt, nimmt die SRX die Änderung nach zwei Minuten selbst zurück. Stürzt DENIS also ab, verliert die Sitzung oder findet die laufende Konfiguration nicht wie geplant vor, bleibt keine fehlerhafte Richtlinie bestehen.
4. DENIS liest die **laufende** Konfiguration zurück (die Richtlinie ist da, an erster Stelle in ihrem Paar, wie geplant) und sendet erst dann den **bestätigenden Commit**, festgehalten als Schritt *Commit bestätigen*. Das Zurücklesen der Aktion zählt die Änderung nur dann als in Kraft, wenn dieser Schritt abgeschlossen ist. Eine abgelehnte oder verlorene Bestätigung lässt die Aktion *nicht bestätigt* (oder *teilweise angewendet*, wenn sich auch das Aufräumen nicht committen lässt), aktiv und sichtbar, und die SRX nimmt die Änderung zurück.
5. Eine Änderung, die etwas **entfernt**, ist ein einfacher Commit: Das Wegnehmen einer Sperre kann niemanden aussperren. Unter der Sperre der Konfiguration liest DENIS die laufende Konfiguration erneut; ist sie nicht die, aus der das Entfernen vorbereitet wurde, wird nichts entfernt, und die Aktion sagt, dass Sie es erneut versuchen sollen (4.10.1).
6. Die Sperre wird immer aufgehoben.

DENIS nutzt die Commit-Bestätigung nicht als eigenes Rückgängigmachen: Es entfernt, was es angelegt hat, anhand von Name und Eigentümer-Tag.

## Wie eine Datenflusssperre ihre Zonen findet

Eine Sicherheitsrichtlinie gehört zu einem Zonenpaar. DENIS schreibt nie eine Richtlinie, die es keinem zuordnen kann. Es sucht für jede Adresse unter den Schnittstellenadressen der SRX das **direkt verbundene Netzwerk** (das spezifischste) und nimmt die **Zone** dieser Schnittstelle. Liegt die Adresse in keinem verbundenen Netzwerk, fragt es die Routingtabelle (`get-route-information`) nach der Schnittstelle, über die die Route hinausgeht. Kann es das nicht feststellen, ist die Schnittstelle in keiner Zone oder liegen beide Adressen hinter derselben Schnittstelle, lehnt es ab und sagt warum. Eine Ablehnung ist eine normale Antwort, kein Fehler.

**Warum nie eine globale Richtlinie.** Junos wertet zuerst die Richtlinien eines Zonenpaars aus und **globale** Richtlinien erst danach. Eine Sperre in einer globalen Richtlinie würde keinen Datenverkehr stoppen, den eine Richtlinie des Zonenpaars erlaubt, sie sähe also wie eine Sperre aus und würde nichts stoppen. DENIS lehnt stattdessen einen Datenfluss ab, dessen Zonen es nicht bestimmen kann.

## Einrichtung

1. **Sperrsatz.** Legen Sie in `security address-book global` einen **Adresssatz** für die Sperren von DENIS und eine **Sperrrichtlinie** (oder eine Reject-Richtlinie) an, die ihn verwendet, weit oben in der Richtlinienliste. DENIS legt diese Richtlinie nie an und ändert sie nie. Junos behält keinen Adresssatz ohne Mitglied, legen Sie also eine Platzhalteradresse in den Satz (zum Beispiel `192.0.2.255/32`, eine Dokumentationsadresse, die nie geroutet wird). DENIS lehnt einen Satz ohne Mitglied ab und nimmt nie das letzte Mitglied aus einem Satz heraus.
2. **Quarantäne-Satz (optional).** Legen Sie auf dieselbe Weise einen zweiten Adresssatz an, wieder mit einem Platzhalter, und **Ihre eigenen Richtlinien** dafür: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und sperren Sie den Rest. DENIS legt diese nie an. Tragen Sie seinen Namen unter *Name des Quarantäne-Adresssatzes* ein. Lassen Sie ihn leer, um die Quarantäne auszuschalten.
3. **Konto.** Legen Sie für DENIS einen Benutzer mit einer Login-Klasse an, die NETCONF über SSH nutzen darf (`set system services netconf ssh`; DENIS nutzt das NETCONF-Subsystem auf Port 830 oder auf dem SSH-Port, falls NETCONF dort bereitgestellt wird). Geben Sie ihm nur, was er braucht: Konfigurationszugriff auf `security address-book`, `security policies` und `applications` (Datenflusssperren), die Berechtigung `commit`, `view` für Schnittstellen, Zonen und Routen und die Betriebsbefehle `show security flow session` und `clear security flow session`. Ein Schlüssel oder ein Passwort (*SSH-Passwort*; bei einem geschützten Schlüssel die Passphrase). Der Host, auf dem DENIS läuft, braucht `ssh` und, für ein Passwort oder einen geschützten Schlüssel, `sshpass`.
4. **Hostschlüssel.** Legen Sie den Hostschlüssel der SRX in eine `known_hosts`-Datei, die der DENIS-Prozess lesen kann, und geben Sie ihren Pfad an. DENIS vertraut einem unbekannten Schlüssel nie beim ersten Kontakt. Schalten Sie die Prüfung nur bei einem Laborgerät aus.
5. *Netzwerk → Ausstattung* → **Juniper SRX** → **Hinzufügen…**: Adresse, Port, Benutzer, Authentifizierung, Secrets, Name des Sperr-Adresssatzes, *Diese IPv4-Adressen nie blockieren* (DENIS selbst, das Gateway, die SRX) und optional den Quarantäne-Satz.
6. **Datenflusssperren:** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Richtlinien auf dieser SRX schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Richtlinie an; eine, die es vorher angelegt hat, wird weiterhin entfernt, wenn ihre Aktion aufgehoben wird. Ein Ändern braucht Ihr Passwort. Eine falsche Sperrrichtlinie kann Datenverkehr abschneiden; die Commit-Bestätigung nimmt sie zurück, wenn DENIS sie nicht bestätigen kann.

## Was verifiziert ist

Nur gegen den nachgebildeten SRX-Server in `src/nac_juniper/tests.rs` (eine Kandidaten- und eine laufende Konfiguration als XML-Bäume, bearbeitet durch dieselben Anfragen, die DENIS sendet; ein bestätigter Commit, der zurückgenommen wird, sofern er nicht bestätigt wird; das CLI-Passthrough): Anlegen, Finden nach Name, an die erste Stelle Setzen und Löschen der Richtlinie, der Adressen und der Anwendung in beide Richtungen; die Verschiebung in die Quarantäne und die Wiederherstellung; die Ablehnungen beim Mitglied (fehlender Satz, leerer Satz, letztes Mitglied, eine bereits im Satz vorhandene Adresse); das Beenden von Sitzungen nach Präfix; das gesamte Commit-Modell (ein unsauberer Kandidat, eine abgelehnte Sperre, eine abgelehnte Prüfung, ein abgelehnter Commit, eine abgelehnte oder verlorene Bestätigung, eine verlorene Antwort bei der Bearbeitung oder beim Commit, ein Gerät, das nicht rechtzeitig antwortet); die Ablehnungen wegen fehlender Zustimmung und Laborschalter; verwaiste Objekte, die über den Eigentümer-Tag gefunden und nur entfernt werden, wenn sie ihn tragen; und dass die alten Wege weiterhin dieselben Aufrufe machen. **Auf keiner echten SRX verifiziert.**

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `<commit-configuration>` mit `<confirmed/>` und `<confirm-timeout>` (Minuten), `<check/>` und `<log>` funktionieren über NETCONF, und ein unbestätigtes `commit confirmed` wird vom Gerät selbst zurückgenommen.
* `<get-configuration compare="rollback" rollback="0" format="text"/>` liefert eine leere Ausgabe, wenn der Kandidat der laufenden Konfiguration entspricht. Kann nicht gefragt werden, lehnt DENIS ab.
* Das globale Adressbuch ist `<address-book><name>global</name>...` (eine Ebene). Der Code, der vor 4.1 in DENIS war, schreibt das Element zweimal und wurde nie auf einer echten SRX ausgeführt: Die alten Wege tun das noch, DENIS liest beide Formen, und die neuen Aktionen schreiben die einfache Ebene. **Antwortet Ihre SRX auf die alten Wege mit einem Fehler, ist dies die erste Stelle zum Nachsehen.**
* Eine Adresse nimmt `description` und `ip-prefix` an; eine benutzerdefinierte `application` nimmt `protocol` und `destination-port` an (auch einen Bereich wie `5000-5010`); die vordefinierten Anwendungen `junos-tcp-any`, `junos-udp-any` und `junos-icmp-all` existieren.
* `<policy insert="first">` setzt eine Richtlinie an die erste Stelle der Liste des Zonenpaars, und `then { deny; log { session-init; } }` wird angenommen.
* Ein Satz ohne Mitglied wird von Junos beim Commit abgelehnt.
* `<get-route-information><destination>` liefert die Schnittstelle in `via`.
* `clear security flow session source-prefix <ip>/32` (und `destination-prefix`) beendet nur die Sitzungen dieser Adresse, `show security flow session ... summary` gibt `Total sessions: N` aus, und das Passthrough `<command format="text">` führt beide aus. Die alten Wege verwenden einen anderen Befehl (`destination-address`), der ebenfalls nie bestätigt wurde und unverändert gelassen ist.
* Richtlinien wirken nur für neue Sitzungen; offene Sitzungen laufen weiter, sofern sie nicht gelöscht werden (außer `policy-rematch` ist an).
* Die Commit-Zeit einer SRX kann lang sein: DENIS wartet bis zu 180 Sekunden auf einen Commit und lässt die Aktion dann *nicht bestätigt*.

## Grenzen

* Nur IPv4 (flow-basiertes IPv6-Forwarding ist eine getrennte Einstellung auf einer SRX).
* Nur das **globale** Adressbuch wird bearbeitet.
* Datenverkehr zwischen zwei Geräten im selben Subnetz läuft nicht durch die Firewall, und keine Richtlinie darauf hält ihn auf.
* Die Richtlinie wird nur an die erste Position des Zonenpaars gesetzt. Kein anderer Anker wird angeboten.
* Der Kandidat ist gemeinsam: Solange DENIS die Sperre hält, kann niemand anderes committen, und es hält sie für die Dauer der Änderung (Sekunden bis ein oder zwei Minuten bei einem langsamen Commit). Auch ein Aufheben committet. Der Dialog Reagieren, der Plan und das Aufheben sagen das (4.11.0).
* In einem Chassis-Cluster geht der Commit an den ganzen Cluster; DENIS schaut nicht auf die Knoten.
* NAT: Junos gleicht Richtlinien nach statischem und Ziel-NAT und vor Quell-NAT ab.

## Zugangsdaten

Das SSH-Passwort (`nac.juniper.password`) und die Schlüssel-Passphrase (`nac.juniper.key_passphrase`) werden nur im verschlüsselten Secret-Speicher gespeichert und dem `ssh`-Kindprozess in seiner Umgebung übergeben, nie in seinen Argumenten, im Journal, im Audit-Protokoll oder in einer Benachrichtigung. Der private Schlüssel ist ein Dateipfad, den DENIS lesen können muss.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: derselbe Sperr-Adresssatz, dieselben Adressobjekte (`denis-block-<ip>`), derselbe einfache Commit, dieselben Journalzeilen. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben.

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Name des Quarantäne-Adresssatzes (optional)**: Der Adresssatz, den Sie für die Quarantäne angelegt haben, im globalen Adressbuch. DENIS verschiebt eine Adresse hinein und wieder heraus, und sonst nichts: Was der Satz erreichen darf, entscheiden Ihre eigenen Sicherheitsrichtlinien auf der SRX. DENIS legt nie eine Erlaubnisrichtlinie an. Lassen Sie das Feld leer, um die Quarantäne auszuschalten.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Sperr-Sicherheitsrichtlinie auf dieser SRX anlegen, an erster Stelle in der Richtlinienliste des Zonenpaars, mit dem Namen denis-... und dem Vermerk DENIS managed, sie mit einem automatischen Zurücksetzen committen, das es abbricht, sobald die laufende Konfiguration die Richtlinie zeigt, und sie wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisrichtlinie an. Eine falsche Sperrrichtlinie kann Datenverkehr abschneiden.

## 4.5.0: der Kandidat und die Richtlinienreihenfolge

* **Eigener Überrest von DENIS im Kandidaten** (ein Stopp zwischen Bearbeitung und Commit) wird zu Beginn der nächsten Änderung entfernt,
  wenn jede geänderte Zeile Objekte dieser Installation nennt, und das wird in einem Schritt gesagt; alles andere im Kandidaten wird weiterhin
  abgelehnt. Das Aufräumen nach einer verlorenen Sitzung fragt ein paar Mal nach der Sperre, bevor es aufgibt.
* Nur die eigenen Sperrrichtlinien dieser Installation (Name, Markierung und Aktion) zählen als „Richtlinien von DENIS vor dieser“.

## 4.6.2: ein umbenannter Adresssatz und eine bearbeitete Beschreibung

Aus dem Code dokumentiert; nicht auf einer SRX ausprobiert.

* Eine `get-config`-Antwort ohne das Konfigurationselement ist ein Fehler, nie eine leere Konfiguration.
* Ein Adresssatz, der unter seinem Namen nicht gefunden wird, während das Adressobjekt von DENIS noch vorhanden ist, ist „nicht feststellbar“: Das Aufheben entfernt
  nichts und bleibt offen.
* Die regelmäßige Prüfung unterscheidet jetzt ein geändertes Mitglied von einem entfernten: Der Name von DENIS im Satz mit einer anderen Adresse oder einer bearbeiteten
  Beschreibung ist eine Abweichung, verschwunden erst, wenn der Name nicht im Satz ist.
* Ein Aufheben lehnt nicht mehr dauerhaft ab, wenn die Beschreibung des Adressobjekts von DENIS bearbeitet wurde: Der Name wird aus
  dem Satz genommen (die Sperre), das Objekt bleibt an Ort und Stelle und wird als zurückgelassen aufgeführt. Seit 4.10.1 ebenso, wenn eine andere Adressgruppe oder
  Richtlinie von Ihnen das Objekt verwendet: Junos würde das Löschen ablehnen und mit ihm das ganze Aufheben.
* Dasselbe gilt für eine Datenflusssperre: Eine Sperrrichtlinie mit dem Namen der Aktion, deren Beschreibung bearbeitet wurde, gehört weiterhin DENIS, wenn sie
  nur aus den eigenen Adressobjekten der Aktion besteht, und das Aufheben entfernt sie; eine Adresse oder Anwendung, deren Beschreibung
  bearbeitet wurde, bleibt an Ort und Stelle und wird als zurückgelassen aufgeführt und hält das Zurücklesen nicht mehr zurück. Eine Richtlinie dieses Namens,
  die aus anderen Objekten besteht, wird weiterhin abgelehnt.
* Eine Antwort, die die Konfiguration enthält, aber ihren Sicherheitsteil (das globale Adressbuch) auslässt, sagt nichts über den
  Satz: Das Aufheben entfernt nichts und bleibt offen, die Prüfung zeigt, dass sie es nicht feststellen kann. Eine Antwort, die den Sicherheitsteil enthält,
  aber kein globales Adressbuch (dessen letzte Adresse auf der SRX gelöscht wurde), enthält nichts von DENIS: Das Aufheben hat nichts
  zu entfernen und ist aufgehoben (4.6.2; beste Vermutung, was Junos dann antwortet, auf einer Labor-SRX nachzulesen).
* Das Aufheben einer Zeile des alten Weges (vor dem Aktionsweg angelegt) wird nur anhand einer Antwort bestätigt, die das Adressbuch
  enthält, und ein nicht gefundener Satz, während sein Adressobjekt `denis-block-...` noch vorhanden ist, ist „nicht feststellbar“, nie aufgehoben.

## 4.10.1: eine geänderte Datenflussrichtlinie

* **Eine Datenflussrichtlinie, die unter eine andere verschoben, deaktiviert oder bearbeitet wurde, oder von der eine
  der beiden Richtungen gelöscht wurde, ist eine Abweichung:** Die Aktion bleibt mit einer Meldung offen. Nur wenn
  keine der beiden Richtlinien mehr in der laufenden Konfiguration steht, wird sie als verschwunden geschlossen. Eine
  Antwort ohne den Teil security ist „nicht feststellbar“.
* **Ein deaktivierter Teil der Konfiguration ist nicht in Kraft.** Wurde die Richtlinie, die Adresse oder der
  Adresssatz von DENIS auf der SRX deaktiviert, zeigt die regelmäßige Prüfung eine Abweichung, und eine neue Sperre in
  einen deaktivierten Satz wird abgelehnt. Das Aufheben entfernt weiterhin, was da ist. Dass Junos einen solchen Teil
  in seiner Antwort kennzeichnet, ist dokumentiert, nicht auf einer echten SRX verifiziert.
* **Ein umbenanntes Objekt wird über das Kennzeichen von DENIS gefunden.** Wurde die Adresse oder Richtlinie von DENIS
  umbenannt, zeigt die Prüfung eine Abweichung, und das Aufheben entfernt sie unter dem Namen, den sie jetzt hat.
* **Eine Prüfung während der Bestätigungszeit bestätigt nichts.** Weiß DENIS nicht, ob sein bestätigender Commit
  angekommen ist, kann die SRX die Änderung noch zurücknehmen; bis diese Zeit vorbei ist, antwortet die Prüfung „nicht
  feststellbar“.

<!-- source-sha256: c16a8c8c89ff6e0cba332541eef4647b10b5b5dc05d2a42891afdf89f788ce41 -->
