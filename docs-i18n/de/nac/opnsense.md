# Durchsetzung: OPNsense

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../../docs/nac/opnsense.md).*

Status: **Experimentell.** Alles Folgende wurde aus der veröffentlichten REST-API-Dokumentation und den Controller-Quellen von OPNsense gebaut und gegen eine nachgebildete OPNsense in den eigenen Tests von DENIS geprüft. Es wurde nie gegen eine echte OPNsense ausgeführt. Nichts hier ist als auf Hardware validiert geführt.

Laborbetrieb: Die Host-Sperre (Alias) ist nur erlaubt, solange ein Administrator unter *Einstellungen → Reaktionsrichtlinie* *Experimentelle Konnektoren erlauben (Laborbetrieb)* eingeschaltet hat. Die in 4.1 neuen Aktionen (Datenflusssperre, Quarantäne, Sitzungen beenden) brauchen zusätzlich *Experimentelle Aktionen erlauben (Laborbetrieb)*. Das Aufheben einer Aktion und das Entfernen dessen, was DENIS angelegt hat, funktionieren immer.

Neben den eigenen Ablehnungen des Konnektors wird jede Aktion über ihn abgelehnt für eine Loopback-, unspezifizierte, Broadcast- oder Multicast-Adresse, für DENIS selbst und für das Gateway, für die Adressen auf der Schutzliste dieses Konnektors, für eine Adresse in einer offenen `arp_conflict`-Warnung (sofern der Administrator nicht ein Kästchen ankreuzt, um das hinzunehmen) und für jede Adresse, die der OPNsense selbst gehört, bevor irgendetwas gesendet wird. Das Aufheben wird aus diesen Gründen nie abgelehnt.

## Was DENIS auf einer OPNsense tun kann

| Aktion | Was DENIS schreibt | Was es nicht tut |
|---|---|---|
| **Gerät blockieren** (Alias) | Eine Adresse, in den Alias aufgenommen, den Sie für Sperren angelegt haben, dann **Anwenden** (apply) des Firewall-Filters, dann beendet es die offenen States des Geräts (nach bestem Bemühen). | Es legt die Regel, die den Alias nutzt, nie an und ändert sie nie. Eine Adresse, die bereits im Alias steht, wird abgelehnt: Ein Alias-Eintrag hat keinen Namen, DENIS könnte seinen also nicht von Ihrem unterscheiden, und es übernimmt Ihren nie. |
| **Quarantäne** (Quarantäne-Alias) | Dasselbe, in einen zweiten Alias, den Sie für die Quarantäne angelegt haben. | Es legt nie eine Erlaubnisregel an und ändert Ihre Regeln nie. Was ein Gerät in Quarantäne erreichen darf, entscheiden Ihre eigenen Regeln für diesen Alias (DHCP, DNS, NTP, ein Remediation-Server). DENIS prüft sie nicht. |
| **Datenfluss sperren** (Sperrregel) | Eine **Floating**-Sperrregel je Richtung, `denis-<tag>-<id>` (und `-r`), für genau eine Quelle, ein Ziel, ein Protokoll und einen Port: Aktion `block`, `quick`, eingehend, protokolliert, Sequenz 1, über die Filter-API angelegt, geprüft, dass sie vor jeder anderen Floating-Regel steht, die DENIS lesen kann, dann **angewendet**. | Nur mit dem Schalter je Instanz *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen*. Nur sperren: Kein Codepfad baut eine Erlaubnisregel. Nie `any` als Quelle oder Ziel, nie ein Netzwerk oder ein Name. Eine neue Regel trennt keine bereits offenen Verbindungen (pf behält seine States): Sie verhindert neue. |
| **Sitzungen beenden** (State beenden) | Die offenen States einer Adresse: zuerst gelesen, nur beendet, wenn jeder gelesene State genau diese Adresse enthält, höchstens 2000. | Es lässt sich nicht rückgängig machen. Das Gerät kann sofort neue Sitzungen öffnen. Enthält die State-Liste auch States anderer Adressen (eine Freitextsuche wie `10.1.1.5` trifft auch `10.1.1.50`), beendet DENIS keine und sagt das. |
| Port deaktivieren | Nicht verfügbar: Eine Firewall hat keinen Access-Port, den DENIS ausschalten könnte. | |

Jede Regel, die DENIS anlegt, trägt in ihrer Beschreibung `denis-<tag>-<id>; DENIS managed; owner <tag>; action <id>; by <login>; expires <time or never>` (OPNsense-Regeln haben kein Namensfeld, daher beginnt die Beschreibung mit dem Namen). Text, den Sie als Begründung eingetippt haben, wird nie an die OPNsense gesendet. DENIS löscht nur Regeln, die seine eigene Eigentümermarkierung tragen. Eine Regel mit einem Namen im DENIS-Stil, die die Markierung nicht trägt, wird nie angefasst, und die Aktion wird abgelehnt. Einträge eines Alias haben keinen Namen und können keine Markierung tragen: Sie werden nie als verwaiste Objekte aufgeführt. Geht der Datensatz eines solchen Eintrags verloren, entfernen Sie die Adresse von Hand aus dem Alias.

## Der Schritt Anwenden gehört zur Aktion

`addRule`, `delRule` und die Alias-Aufrufe ändern nur, was OPNsense gespeichert hat. DENIS hält deshalb **Filter anwenden** als eigenen Schritt fest:

* ein abgelehntes Anwenden ist eine abgelehnte Aktion: Die von DENIS gespeicherte Regel wird wieder entfernt (und der Filter erneut angewendet), die Aktion endet als *fehlgeschlagen*, und nichts von DENIS bleibt zurück; lässt sich auch dieses Aufräumen nicht anwenden, ist die Aktion *teilweise angewendet* und bleibt aktiv, bis sie aufgehoben wird;
* ein Anwenden, dessen Antwort verloren geht, lässt die Aktion *nicht bestätigt*;
* das Zurücklesen liest die Regeltabelle erneut und zählt die Regel nur dann als in Kraft, wenn das eigene Anwenden der Aktion nicht fehlgeschlagen ist;
* jedes Entfernen wendet ebenfalls an, auch wenn die Regel bereits aus der gespeicherten Konfiguration verschwunden ist, sodass ein Entfernen, dessen Anwenden früher fehlgeschlagen ist, beim nächsten Versuch veröffentlicht wird.

OPNsense wendet **jede** gespeicherte Änderung an seinen Regeln auf einmal an. Eine Änderung, die jemand anderes in der Weboberfläche gespeichert und noch nicht angewendet hat, wird mit angewendet. Der Plan sagt das.

## Einrichtung

1. **Block-Alias.** Legen Sie in OPNsense einen Firewall-Alias vom Typ *Host(s)* (*Firewall → Aliases*) an, der den Sperren von DENIS gewidmet ist, und eine **Sperrregel**, die ihn verwendet (als Quelle oder Ziel, wie Sie es brauchen), weit oben in den Regeln. DENIS legt diese Regel nie an und ändert sie nie. Der Alias darf leer sein; er muss existieren.
2. **Quarantäne-Alias (optional).** Legen Sie einen zweiten Alias vom Typ *Host(s)* und **Ihre eigenen Regeln** dafür an: Erlauben Sie, was ein Gerät in Quarantäne braucht (DHCP, DNS, NTP, den Remediation-Server), und sperren Sie den Rest. DENIS legt diese nie an. Tragen Sie den Alias-Namen unter *Name des Quarantäne-Alias* ein. Lassen Sie ihn leer, um die Quarantäne auszuschalten.
3. **API-Benutzer.** Legen Sie einen Benutzer für DENIS an (*System → Access → Users*) und geben Sie ihm nur die Rechte, die er braucht, und erstellen Sie dann seinen API-Schlüssel und sein Secret. Lesen und Schreiben: *Firewall: Alias: Edit* (Alias-Einträge) und, für Datenflusssperren, *Firewall: Rules: Edit* und *Firewall: Automation: Filter*. Lesen: *Diagnostics: Interfaces* (um die eigenen Adressen der Firewall zu lesen) und *Diagnostics: Firewall* (States). Das Anwenden des Filters braucht das Recht *Firewall: Rules*. Erlauben Sie den API-Benutzer nur von der Adresse von DENIS aus, wenn Ihre OPNsense das einschränken kann.
4. *Netzwerk → Ausstattung* → **OPNsense** → **Hinzufügen…**: Basis-URL, API-Schlüssel, API-Secret, Name des Block-Alias, *Diese IP-Adressen nie blockieren* (DENIS selbst, das Gateway, die OPNsense) und optional den Quarantäne-Alias. OPNsense hat meist ein selbstsigniertes Zertifikat: Lassen Sie *TLS-Zertifikat prüfen* angekreuzt und fügen Sie es als PEM in *Fest hinterlegtes Zertifikat* ein.
5. **Datenflusssperren:** Kreuzen Sie *DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen* nur an, wenn Sie hinnehmen, dass DENIS Regeln auf dieser OPNsense schreibt. Es ist standardmäßig aus, und solange es aus ist, legt DENIS keine Regel an; eine vorher angelegte wird beim Aufheben ihrer Aktion trotzdem entfernt. Ein Ändern braucht Ihr Passwort. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## Wie eine Datenflusssperre platziert wird

OPNsense wertet Floating-Regeln vor den Regeln der Schnittstellen aus, und eine `quick`-Regel beendet die Auswertung beim ersten Treffer. DENIS legt seine Regel als Floating (keine Schnittstelle), `quick`, eingehend, mit Sequenz 1, dem niedrigsten Wert, an und liest dann die Regeln zurück: Hat eine andere aktivierte Floating-Regel, die es lesen kann, eine Sequenz von 1 oder niedriger (oder eine Sequenz, die DENIS nicht lesen kann), lehnt DENIS beim Plan ab und entfernt, wenn die Prüfung erst nach dem Anlegen der Regel fehlschlägt, die Regel wieder. Geben Sie Ihren eigenen Floating-Regeln eine Sequenz über 1. Eine Regel auf den klassischen Seiten *Firewall → Rules* oder eine, die die Filter-API nicht auflistet, kann DENIS nicht sehen.

## Was verifiziert ist

Nur gegen den nachgebildeten OPNsense-Server in `src/nac_opnsense/tests.rs`: das Hinzufügen und Löschen im Alias mit dem Anwenden, der Quarantäne-Alias, das Anlegen, Finden nach Name, Prüfen der Position und Löschen der Regel (beide Richtungen, TCP, UDP und ICMP für IPv4 und IPv6, Portbereiche), das Anwenden als Schritt mit seiner Ablehnung, seiner verlorenen Antwort und seiner Kompensation, verlorene Antworten bei jedem Schreibvorgang (die Aktion ist *nicht bestätigt* und lässt sich noch aufheben), ein abgelehnter Schritt (kompensiert, nichts zurückgelassen, oder *teilweise angewendet* und noch aufhebbar), die Ablehnungen wegen fehlender Zustimmung und Laborschalter, ein fehlender oder leerer Alias, die eigenen Adressen der Firewall, verwaiste Objekte, die über die Eigentümermarkierung gefunden und nur entfernt werden, wenn sie sie tragen, und das begrenzte Beenden von Sitzungen (unbegrenzter Treffer, unlesbare Tabelle, mehr als 2000 States, nichts offen). **Auf keiner echten OPNsense verifiziert.**

Verhaltensweisen, die unbewiesene Herstellerangaben sind (im Code mit **[verify]** markiert):

* `POST /api/firewall/filter/addRule` mit `{"rule": {...}}`, `GET searchRule`, `POST delRule/<uuid>` und `POST apply` existieren und verhalten sich wie dokumentiert. Sie gehören zu OPNsense 24.1 und neuer; ältere Versionen haben keine Filter-REST-API, und DENIS lehnt dann eine Datenflusssperre ab und sagt das.
* Eine Regel **ohne Schnittstelle** ist eine Floating-Regel, und eine Floating-Regel mit `quick` wird vor den Regeln der Schnittstellen ausgewertet.
* `searchRule` liefert `sequence`, `interface`, `enabled`, `description` und die Übereinstimmungsfelder jeder Regel, und eine niedrigere `sequence` wird zuerst ausgewertet, mit 1 als niedrigstem Wert.
* `filter/apply` antwortet bei Erfolg mit `{"status": "OK"}`.
* `alias/getAliasUUID/<name>` antwortet mit einer `uuid` für einen vorhandenen Alias (DENIS nutzt das nur, um einen fehlenden Alias von einem leeren zu unterscheiden; wenn es nicht antworten kann, wird ein leerer Alias abgelehnt).
* `alias_util/add` und `delete` ändern die Live-Tabelle; ob der Eintrag auch in der Konfiguration des Alias gespeichert wird und einen Neustart übersteht, ist nicht verifiziert. Das Zurücklesen nach dem Anwenden zeigt, ob das Anwenden ihn verworfen hat.
* `diagnostics/interface/getInterfaceConfig` listet die eigenen Adressen der Firewall in `ipv4[].ipaddr` und `ipv6[].ipaddr` auf. Lässt es sich nicht lesen, wird eine Datenflusssperre abgelehnt; eine Host-Aktion geht durch (dann schützt nur die Schutzliste die eigene Adresse der Firewall).
* `diagnostics/firewall/query_states` nimmt `{"filter": ...}` und liefert Zeilen mit `src_addr` und `dst_addr`, und `kill_states` mit demselben Filter beendet genau die States, die der erste Aufruf gezeigt hat.
* `description` nimmt die 255 Zeichen lange Markierung an.
* pf behält bestehende States: Eine neue Sperrregel beendet keine offenen Verbindungen. **Sitzungen beenden** ist der Weg, diese zu trennen, für alle Sitzungen der Adresse.
* OPNsense bietet kein sicheres „anwenden und zurücknehmen, falls nicht bestätigt“, auf das sich DENIS stützt. (Neuere Versionen haben einen Savepoint-Aufruf für den Filter; DENIS nutzt ihn nicht.)

## Grenzen

* IPv4 und IPv6 für Datenflüsse und Host-Aktionen (ein Alias fasst beide).
* Datenverkehr zwischen zwei Geräten im selben Subnetz läuft nicht durch die Firewall, und keine Regel darauf hält ihn auf.
* Eine Datenflussregel ist Floating und eingehend: Sie wird nur an die erste Stelle unter den Floating-Regeln gesetzt. Keine andere Position wird angeboten.
* Eine Sperrregel für einen Datenfluss in beiden Richtungen sind zwei Regeln (`denis-<tag>-<id>` und `denis-<tag>-<id>-r`).
* NAT: OPNsense filtert auf die ursprüngliche Quelle, vor dem ausgehenden NAT, und nachdem eine Portweiterleitung das Ziel übersetzt hat.

## Zugangsdaten

Das API-Secret wird nur im verschlüsselten Secret-Speicher (`nac.opnsense.api_secret`) gespeichert und als HTTP-Basic-Authentifizierung mit dem API-Schlüssel gesendet. Es wird nie in das Journal, das Audit-Protokoll oder eine Benachrichtigung geschrieben.

## Bestehende Instanzen

Instanzen aus früheren Versionen funktionieren weiter, und für sie ändert sich nichts: derselbe Block-Alias, derselbe Eintrag als rohe Adresse, dasselbe Anwenden und derselbe lockere `kill_states`-Aufruf, dieselben Journalzeilen. Die alte Anfrage *Blockieren* wurde in 4.7.0 und das alte *Entsperren* in 4.9.0 eingestellt (beide antworten mit `410 retired`): DENIS hebt eine von ihnen angelegte Sperre nicht mehr auf; heben Sie sie auf dem Gerät auf und schließen Sie dann den Datensatz mit *Von Hand gelöst* ([Durchsetzung](../enforcement.md)). Datensätze der neuen Aktionen werden über die Aktionsliste aufgehoben. Solange Datensätze des alten Weges offen sind, lässt sich die Einstellung *Block-Alias* nicht ändern (4.6.2).

## Details aus der Konsole

Die Konsole zeigt unter jedem Feld eine kurze Zeile und hinter dessen (i) eine kurze Notiz. Die vollständige Erklärung jedes Feldes steht hier.

- **Name des Quarantäne-Alias (optional)**: Der Alias, den Sie für die Quarantäne angelegt haben. DENIS verschiebt eine Adresse hinein und wieder heraus, und sonst nichts: Was der Alias erreichen darf, entscheiden Ihre eigenen Regeln auf der OPNsense. DENIS legt nie eine Erlaubnisregel an. Lassen Sie das Feld leer, um die Quarantäne auszuschalten.
- **DENIS erlauben, Sperrregeln auf dieser Firewall zu erstellen**: Standardmäßig aus. Ist es an, kann DENIS je Datenflusssperre eine Floating-Sperrregel auf dieser OPNsense anlegen, an erster Stelle in der Regelreihenfolge, mit dem Namen denis-... und dem Vermerk DENIS managed, die Regeln anwenden und die Regel wieder löschen, wenn die Aktion endet. Es legt nie eine Erlaubnisregel an. Eine falsche Sperrregel kann Datenverkehr abschneiden.

## 4.5.0: Prüfungen und die Gerätesperre

* **Eine Sperrregel, die jemand** unter eine andere Floating-Regel **verschoben**, deaktiviert oder bearbeitet hat, lässt die Aktion mit einem Hinweis aktiv;
  das Aufheben entfernt sie. Nur verschwundene Regeln schließen die Aktion.
* Nur die **Sperr**-Regeln von DENIS zählen als „Regeln von DENIS vor dieser“.
* Jeder Schreibweg nimmt die Gerätesperre (eine Änderung zur Zeit je OPNsense), wie bei FortiGate und PAN-OS. Der Block-Alias gehört DENIS allein: Eine Adresse, die jemand anderes darin aufgenommen hat, wird beim Aufheben derselben Adresse durch DENIS entfernt.

## 4.10.1: eine Regel, deren Beschreibung bearbeitet wurde

Aus dem Code dokumentiert; nicht auf einer echten OPNsense ausprobiert.

* Die auf der Firewall umbenannte Sperrregel von DENIS, deren Beschreibung noch den Text *DENIS managed* enthält, ist
  eine Abweichung; das Aufheben entfernt sie.
* Ist auch dieser Text weg, hält die Regel die Aktion offen: DENIS kennt sie über die ID, die OPNsense ihr gegeben
  hat, löscht sie ohne den Text aber nicht. Eine Sperrregel, die Sie selbst für denselben Verkehr hinzugefügt haben,
  hat eine andere ID und hält das Aufheben nicht auf. Nur wenn DENIS die ID nie erfahren hat (die Antwort ging
  verloren), hält jede Sperrregel für denselben Verkehr, die beim Plan nicht da war, die Aktion offen. Löschen Sie sie
  in OPNsense, wenden Sie die Änderung an, und heben Sie die Aktion erneut auf; um die Regel zu behalten, schließen
  Sie die Aktion mit *Von Hand gelöst*. Vor 4.10.1 gemachte Aktionen haben keine Liste der damaligen Regeln und werden
  wie zuvor beurteilt.

<!-- source-sha256: 8af6f5722b58249ff70ab77c7756d855dd913b335760fc4e81ec80f824467ee5 -->
