# Dienstprüfungen (Erreichbarkeit von diesem Server aus)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/service-checks.md).*

**Experimentell** (4.6.0). Ein Administrator listet Dienste auf, und DENIS fragt jeden davon immer wieder vom
DENIS-Server aus: ein Ping, ein TCP-Port, eine DNS-Abfrage oder eine Webseite. Jede Antwort wird zu einem von vier klaren Zuständen, und ein
Dienst, der aufhört zu antworten, löst einen Hinweis aus. Getestet wurde es nur gegen nachgebildete Dienste auf 127.0.0.1 und mit
den eigenen Tests von DENIS. **Es wurde noch nicht in einem Kundennetz ausgeführt.**

Wie sicher jede Aussage auf dieser Seite ist:

* **dokumentiert**: Ein RFC oder ein Herstellerdokument sagt es (genannt);
* **verifiziert**: im Quellcode von DENIS gelesen oder durch die eigenen Tests von DENIS auf 127.0.0.1 geprüft, nie auf echten Geräten;
* **beste Vermutung**: keines von beidem; es muss noch in einem echten Netzwerk geprüft werden.

## Was es tut und was es nicht tut

* **Nur, was ein Administrator eintippt.** DENIS fragt den Host, Port oder DNS-Server, der in einer Prüfung steht, und nichts anderes.
  Es durchsucht nie ein Netzwerk und nimmt nie ein Ziel aus dem Inventar, aus einer Webseite, aus einer Weiterleitung oder aus einer DNS-Antwort außer der Auflösung des eingetippten Namens (verifiziert).
* **Nur von diesem Server aus.** Jeder Zustand ist „vom DENIS-Server aus gesehen“. Eine Prüfung sagt nicht, was ein Benutzer an einem anderen
  Ort sieht (verifiziert). Eine Ablesung durch einen entfernten Agenten ist nicht Teil von 4.6.0.
* **Schreibgeschützt, keine Zugangsdaten.** Eine Webprüfung sendet ein `GET`, keinen Body, keine zusätzlichen Header und keine Anmeldung; eine URL mit
  Benutzername oder Passwort wird abgelehnt. Eine Prüfung, die eine Anmeldung braucht, ist in 4.6.0 nicht möglich (verifiziert).
* **Keine Warnung, kein Vorfall, keine Aktion.** Eine fehlschlagende Prüfung ist ein Hinweis (die Glocke und Ihre Benachrichtigungskanäle), nie eine
  Sicherheitswarnung, und keine Regel, Reaktion oder Autopilot startet daraus (verifiziert).
* **Nur die Hauptinstallation.** Ein gehosteter Mandant bekommt `404 not_available_here` (verifiziert).
* **Wird unter `--passive-only` nicht ausgeführt.** Ein nur passiv gestarteter Server führt keine Prüfungen aus, und die Zustandsseite sagt das (verifiziert).
  Nur der aktive Knoten eines Hochverfügbarkeitspaars führt sie aus; der Bereitschaftsserver fragt nichts (verifiziert).

## Die vier Zustände und „dieser Server kann nicht prüfen“

Eine Prüfung befindet sich immer in einem der vier Zustände, die unter [Was die vier Zustände bedeuten](operations.md#was-die-vier-zustände-bedeuten) beschrieben sind:
*In Ordnung*, *Beeinträchtigt*, *Von diesem Server aus nicht erreichbar* und *Nicht bekannt*. Zwei Fälle brauchen Sorgfalt.

| Was geschah | Zustand | Warum |
|---|---|---|
| Der Dienst antwortete wie erwartet | In Ordnung | |
| Er antwortete, aber langsamer als „Langsam ab“, mit einem nicht erwarteten Status, ohne den verlangten Text, mit einem abgelaufenen, bald ablaufenden oder nicht vertrauenswürdigen Zertifikat oder mit einer DNS-Antwort, der der erwartete Wert fehlt | Beeinträchtigt | er hat diesem Server geantwortet, und etwas an der Antwort stimmt nicht |
| Nichts antwortete: keine Echo-Antwort, die Verbindung lief ab oder wurde abgelehnt, keine HTTP-Statuszeile, keine DNS-Antwort, oder der Name existiert nicht | Von diesem Server aus nicht erreichbar | eine Frage hat diesen Server verlassen und nichts kam zurück. Es heißt nie „down“ oder „offline“ |
| Dieser Server konnte nicht fragen: keine Berechtigung, einen Ping zu senden, sein eigener Resolver ausgefallen, die Hauptnetzwerkschnittstelle hat keinen Link oder fehlt, der lokale Netzwerkstapel weigerte sich zu senden, oder die Zieladresse ist nicht erlaubt | Nicht bekannt | keine Frage ging hinaus, oder DENIS weiß, dass die eigene Seite schuld ist, deshalb sagt es nichts über den Dienst |

**„Von diesem Server aus nicht erreichbar“ und „Dieser Server kann gerade nicht prüfen“ sind zwei verschiedene Dinge**
(verifiziert). Das Erste bedeutet, dass eine Frage gesendet wurde und nichts zurückkam. Das Zweite bedeutet, dass
keine Frage gesendet wurde oder dass dieser Server weiß, dass seine eigene Seite schuld ist; der Zustand ist dann
*Nicht bekannt*, und DENIS löst **einen** Hinweis aus, „Dieser Server kann seine Prüfungen gerade nicht ausführen“,
statt einen je Prüfung. DENIS entscheidet dies nur anhand eines positiven Belegs für einen lokalen Fehler (ein Fehler
des Netzwerkstapels dieses Servers, der Zustand seiner Hauptschnittstelle, sein eigener Resolver). Es rät nicht „alles
ist gleichzeitig fehlgeschlagen, also muss es dieser Server sein“: Genau so sieht ein echter Ausfall des Zielnetzes
aus. Nur ein Fehler dieses Servers als Ganzes (seine Hauptschnittstelle ohne Link oder fehlend, sein eigener Resolver
ausgefallen) löst diesen einen Hinweis aus. Der Resolver gilt als ausgefallen, wenn er bei zwei verschiedenen Namen
fehlschlug und dazwischen für keinen Namen eine Antwort kam; bei einem Namen allein können es die eigenen Server
dieser Domain sein, und nur deren Prüfung wird *Nicht bekannt* (4.10.1). Ein ausgefallener Mitschnitt ist eine Sache
für Zustand, nicht für die Prüfungen: Sie fragen weiterhin. Ein Fehler des Wegs zu einem Ziel (keine Route zu dieser
Adresse, zum Beispiel ein IPv6-Ziel auf einem Server ohne IPv6, oder ein vom Netzwerkstapel abgelehntes Senden) macht
nur diese Prüfung *Nicht bekannt*, mit ihrem Grund, sodass eine solche Prüfung den Hinweis nicht für alle anderen
öffnet und schließt.

Eine deaktivierte oder noch nicht ausgeführte Prüfung ist *Nicht bekannt*, angezeigt als „Nicht überwacht“ oder „Nicht bekannt“ in Grau, nie als
Fehler und nie als offline (verifiziert). Eine Prüfung, deren letzte Beurteilung älter ist als drei Intervalle plus ihre Zeitüberschreitung,
liest sich ebenfalls als *Nicht bekannt*, sodass ein angehaltener Job nie ein altes „In Ordnung“ zeigt (verifiziert).

Ein Zustand braucht **zwei schlechte Läufe in Folge**, um zu öffnen, und **zwei gute Läufe in Folge**, um zu schließen, dieselbe Regel wie beim Portzustand
(verifiziert). Ein bald ablaufendes Zertifikat öffnet nach einem Lauf, weil ein Datum nicht flattert.

## Die vier Arten von Prüfung

| Art | Was ein Lauf tut | Einstellungen |
|---|---|---|
| Ping (ICMP) | bis zu 3 Echo-Anfragen im Abstand von 1 Sekunde, 16 Byte Daten | „Langsam ab“ (Millisekunden) |
| TCP-Port | öffnet eine Verbindung zum Port und schließt sie | der Port; „Langsam ab“ |
| DNS-Abfrage | stellt einem DNS-Server (als IP-Adresse eingegeben, standardmäßig Port 53) eine Frage vom Typ A, AAAA, CNAME, MX, TXT oder NS; erwartet optional einen Wert in der Antwort | der Server, der Name, der Typ, „Erwartete Antwort“ |
| Webseite (HTTP oder HTTPS) | ein `GET` eines Pfads auf dem eingegebenen Host und Port, mit dem `User-Agent` `DENIS-check`; keiner Weiterleitung wird gefolgt (eine Weiterleitung ist ein Status wie jeder andere); kein Proxy | der Pfad (höchstens 1.024 Byte, darf eine Abfrage enthalten: Schreiben Sie kein Token hinein, jeder, der den Standort der Prüfung lesen darf, sieht den Pfad), erwarteter Status (zum Beispiel `200-399`, `200` oder `200,204`), ein zu findender Text, „Zertifikat prüfen“, „so viele Tage vor dem Ablauf des Zertifikats warnen“, „Langsam ab“ |

Für eine Webseite über HTTPS liest DENIS das Serverzertifikat aus derselben Verbindung, die die Anfrage trägt, und
zeigt Ablaufdatum, Inhaber und Aussteller (bereinigt und auf 200 Zeichen gekürzt). Ohne „Zertifikat prüfen“ wird jedes
Zertifikat akzeptiert und nur sein Ablaufdatum beurteilt; damit entscheiden die öffentlichen Stammzertifikate, die DENIS mitbringt,
ob ihm vertraut wird und ob der Name passt. Eine private Zertifizierungsstelle ist in 4.6.0 daher „nicht vertrauenswürdig“
(im Code verifiziert; wie sich dies mit einer echten internen Stelle verhält, ist beste Vermutung).

DENIS behält nichts, was ein Ziel geschrieben hat, außer diesem Zertifikatstext. Ein Lauf speichert Zahlen und einen Begründungscode.

## Grenzen

All dies sind Konstanten im Programm, die der Konsole von `GET /api/checks` (`limits`) gezeigt werden (verifiziert):

| Grenze | Wert |
|---|---|
| Prüfungen in einer Installation | 100 (beste Vermutung für einen Server, nicht gemessen) |
| Intervall | 30 Sekunden bis 24 Stunden; standardmäßig 5 Minuten |
| Wartezeit (Zeitüberschreitung) | 1 bis 10 Sekunden, nie mehr als ein Drittel des Intervalls; standardmäßig 5 Sekunden. Sie zählt ab Beginn des Laufs, das Nachschlagen eines Namens eingeschlossen, und begrenzt jeden Schritt davon (auch einen TLS-Handshake und eine byteweise eintreffende Antwort); ein Ping wartet so lange auf jedes Echo |
| Läufe in der Ausführung | 8 insgesamt, 1 je Prüfung, 2 je Ziel wie eingegeben (ein Name und seine Adresse zählen als zwei Ziele) |
| Gelesene Webantwort | Statuszeile und Header höchstens 16 KiB; Body höchstens 64 KiB, und nur, wenn ein Text gefunden werden soll |
| Zu findender Text oder erwarteter Wert | höchstens 200 Byte; ein zu findender Text wird byteweise verglichen, ein DNS-Wert so, wie DNS ihn schreibt (eine Adresse in jeder ihrer Formen, ein Name in jeder Schreibweise und mit oder ohne abschließenden Punkt, ein TXT-Wert byteweise) |
| DNS-Antwort | höchstens 4 KiB |
| Name einer Prüfung | 1 bis 80 Zeichen |
| „Jetzt ausführen“ | für 30 Sekunden nach dem letzten Lauf abgelehnt (`409 too_soon`) und für eine ausgeschaltete Prüfung (`409 check_disabled`) |
| Eine Abhängigkeitskette | höchstens 4 Ebenen |

Beim kürzesten Intervall sind 100 Prüfungen etwa 3 Läufe pro Sekunde (Rechnung, verifiziert). Gemeinsam gespeicherte Prüfungen laufen nicht alle
gemeinsam: Der Zeitplan jeder Prüfung bekommt einen kleinen Versatz von bis zu 10 % ihres Intervalls, und eine neue Prüfung läuft erstmals innerhalb von
10 Sekunden (verifiziert).

## Welche Adressen eine Prüfung fragen darf

Private Adressen sind der Sinn der Funktion, deshalb sind sie erlaubt. Die Regeln werden beim Speichern einer Prüfung angewendet und
erneut **bei jedem Lauf, auf jede Adresse, in die der Name aufgelöst wird** (ein Name kann sich ändern) (verifiziert):

* Nie, egal was angehakt ist: die eigenen Adressen dieses Rechners, Loopback, Link-Local (mit der Cloud-Metadaten-Adresse),
  die anderen Cloud-Metadaten-Adressen, unspezifizierte, Multicast, Broadcast, `0.0.0.0/8` und `240.0.0.0/4`. Dasselbe gilt
  für eine solche IPv4-Adresse, die in einer IPv6-Adresse steht (NAT64 `64:ff9b::/96` und `64:ff9b:1::/48`, 6to4 `2002::/16`,
  das alte IPv4-kompatible `::a.b.c.d`). Die Ablehnung heißt `target_denied`.
* Eine **öffentliche Adresse** braucht bei dieser Prüfung den Haken *außerhalb meiner Netze*, und dafür zu fragen verlangt erneut Ihr Passwort
  (`target_outside`, `reauth_required`, `bad_password`).
* Ein Name wird einmal je Lauf aufgelöst, jede Antwort muss bestehen, und die Verbindung geht an die geprüfte Adresse, nie wieder an
  den Namen, sodass ein Name, der sich zwischen Prüfung und Verbindung ändert, keine abgelehnte Adresse erreichen kann. Der Name
  wird trotzdem im `Host`-Header und für TLS gesendet.
* Eine DNS-Prüfung wird an ihrem **Server** abgesichert (der eine IP-Adresse sein muss); der abgefragte Name ist Daten, kein Ziel.
* Auch die Richtlinie des Mandanten für ausgehende Verbindungen wird gefragt.

Ein Lauf, den der Schutz ablehnt, ist *Nicht bekannt* (Grund `target_denied` oder `target_outside`): DENIS hat nicht gefragt, deshalb sagt es
nichts über das Ziel.

## Industrienetze: aus, bis Sie sie einschalten

Eine Prüfung ist ein aktives Prüfen, und DENIS hält aktiven Datenverkehr von Industriegeräten fern. Eine Prüfung wird als
industriell behandelt und **zurückgehalten**, wenn (verifiziert):

* ihre Zieladresse zu einem Gerät gehört, das DENIS als industriell erkannt hat (haben jetzt mehrere Geräte die
  Adresse, genügt eines davon), oder
* die eigene Purdue-Ebene des Geräts oder die Ebene seiner Zone 3 oder darunter ist (Ebene 3.5 ist nach dieser Regel nicht industriell), oder
* die Installation mit `--profile ot --active` gestartet wurde (jede Prüfung ist dann industriell; unter
  `--profile ot` ohne `--active` läuft gar keine Prüfung).

Eine zurückgehaltene Prüfung sendet nichts. Sie zeigt „Nicht ausgeführt: Das Ziel ist ein Industriegerät, und Prüfungen sind für
seinen Standort oder seine Zone nicht eingeschaltet“, mit dem Zustand *Nicht bekannt*. Die Einstellung, die Prüfungen Industriegeräte erreichen lässt, ist auf jeder
Installation leer und wird nie durch ein Update befüllt. Ein Administrator der gesamten Installation listet die Standorte und Zonen unter
*Prüfungen an Industriegeräte* in der Konsole auf (`PUT /api/checks/ot-policy`), mit erneutem Passwort; die Änderung wird
protokolliert. Eine Ping-Prüfung an eine Adresse in einem Netzwerk, in dem Ping ausgeschaltet ist, wird ebenfalls zurückgehalten. Kann DENIS das
Inventar, die Zonen oder die Einstellung nicht lesen, wird der Lauf zurückgehalten (`ot_unknown`): Er fällt nie auf „erlaubt“ zurück.

Gefragt wird das Inventar **jedes** Standorts, nicht nur das des eigenen Standorts der Prüfung: Wenn irgendein Gerät, das die
Adresse des Ziels jetzt hat, industriell ist, wird die Prüfung zurückgehalten, sodass eine von einem Agenten eines anderen Standorts gesehene Steuerung nie
angefragt wird. Der Standort der Prüfung entscheidet nur, welcher Eintrag von *Prüfungen an Industriegeräte* sie durchlässt. Wo zwei Standorte
dieselben privaten Adressen verwenden, kann eine Prüfung daher für ein Gerät des anderen Standorts zurückgehalten werden; führen Sie den Standort oder die Zone auf,
damit sie läuft.

Ein Ziel, das nicht im Inventar ist, ist nach dieser Regel nicht industriell, weil DENIS es nicht wissen kann. Tragen Sie nicht die Adresse
einer Steuerung ein, die DENIS noch nicht gesehen hat.

## Abhängigkeiten und „betroffen“

Ohne Hilfe würde ein DNS-Server, der aufhört zu antworten, einen Hinweis für sich selbst und je einen für dreißig Prüfungen auslösen,
die ihn brauchen. Eine Prüfung darf deshalb **ein** übergeordnetes Element nennen: eine andere Prüfung desselben Standorts oder einen Switch, den DENIS liest
(verifiziert: keine Schleife, höchstens vier Ebenen; ein gelöschtes übergeordnetes Element leert das Feld seiner Abhängigen).

* Eine abhängige Prüfung, die fehlschlägt, **während ihr übergeordnetes Element fehlschlägt**, löst keinen eigenen Hinweis aus. Sie durchläuft weiterhin ihre eigenen
  Zustände, sodass ihr Verlauf stimmt, und die Konsole zeigt daneben „Betroffen durch *übergeordnetes Element*“.
* Eine übergeordnete Prüfung, die **geantwortet hat**, nur langsam oder mit einem Zertifikat, das abläuft, abgelaufen
  oder nicht vertrauenswürdig ist, ist keine Ursache: Die davon abhängigen lösen ihre eigenen Hinweise aus (4.10.1).
  Eine übergeordnete Prüfung mit falschem HTTP-Status oder Text, falscher DNS-Antwort oder fehlgeschlagenem
  TLS-Handshake kann die Ursache sein und hält ihre abhängigen zurück wie eine, die nicht antwortet.
* Eine abhängige Prüfung, die fehlschlägt, während ihre übergeordnete das **nicht** tut, wartet auf die nächste
  Antwort der übergeordneten. DENIS führt dafür die übergeordnete Prüfung sofort aus, unabhängig von ihrem Intervall
  (4.10.1).
* Der Hinweis des übergeordneten Elements und sein Eintrag in der Konsole sagen, wie viele Prüfungen betroffen sind.
* Eine abhängige Prüfung, die **nach** der Erholung ihres übergeordneten Elements weiter fehlschlägt, löst dann ihren eigenen Hinweis aus.
* DENIS entdeckt nie Abhängigkeiten: Nur was Sie deklariert haben, wird verwendet. Zwei Prüfungen, die wegen einer gemeinsamen, von niemandem deklarierten
  Ursache fehlschlagen, lösen zwei Hinweise aus. Um das zu vermeiden, deklarieren Sie die Abhängigkeit von der Prüfung, die die gemeinsame Ursache testet.

## Einrichten

*Netzwerk → Dienstprüfungen* in der Konsole, wie in der Konsole (Administratoren der gesamten Installation fügen Prüfungen hinzu, ändern,
entfernen und führen sie aus; jede angemeldete Person, die den Standort lesen darf, sieht sie, und ein API-Token des Bereichs Netzwerk
liest sie). Die Seite öffnet mit einer Statuszeile: ob der Prüfungsauftrag auf diesem Server läuft, wie viele Prüfungen angesehen werden
sollten, wann die letzte lief, *Neu lesen* und *Details unter Zustand*. Ihr Reiter **Prüfungen** enthält *Prüfung hinzufügen* und die Liste,
die schlechteste zuerst; ihr Reiter **Einrichtung** (`#network/checks/setup`) enthält *Prüfungen an Industriegeräte* und wohin eine fehlschlagende
Prüfung gemeldet wird. Die leere Liste erklärt, was eine Prüfung ist und dass DENIS nur fragt, wohin Sie zeigen; ein
Administrator kann mit einem Beispiel beginnen (*Ein Gerät anpingen*, *Eine DNS-Anfrage an meinen DNS-Server*, *Eine Webseite*), das das
Formular mit dieser Art öffnet. Das Formular weist Werte außerhalb der Grenzen ab, bevor es sie sendet.

1. Fügen Sie eine Prüfung hinzu: einen Namen, die Art, das Ziel, das Intervall und die Wartezeit. Lassen Sie den Rest zunächst auf dem Standard.
2. Wählen Sie den Standort, dessen Personen die Prüfung sehen dürfen. Eine Prüfung ohne Standort gehört zur gesamten Installation und wird nur
   von jemandem gelesen, der jeden Standort lesen darf.
3. Drücken Sie *Jetzt ausführen*, um die erste Antwort zu sehen (nicht öfter als alle 30 Sekunden).
4. Für einen Dienst hinter einem anderen (zum Beispiel hinter dem DNS-Server) wählen Sie das übergeordnete Element.

## Was Sie sehen

* **Die Tabelle**: Name, Art, Ziel, Standort, der Zustand als Wort (bei *Nicht erreichbar* mit ausgeschriebenem „von diesem Server aus“),
  seit wann, die letzte Antwortzeit und bei HTTPS die verbleibenden Tage des Zertifikats.
* **Ein Verlaufsdiagramm** je Prüfung: 24 Stunden, 7, 30 und 90 Tage und ein Jahr, höchstens 300 Abschnitte. Farbe und Wort
  tragen beide den Zustand. Kurze Zeiträume werden aus den Rohläufen gezeichnet, längere aus Stundenwerten; die Antwort sagt, woraus
  (`source`) und ab wann Daten vorhanden sind (`kept_from`).
* **Ein Dienst, der langsam war und dann nicht mehr antwortet** (4.10.1): Ist schon ein milderer Zustand gemeldet
  (*Beeinträchtigt*, ein Zertifikat) und bekommen zwei Läufe in Folge keine Antwort, wird `check_not_reachable`
  ausgelöst, und der mildere Hinweis schließt. Hinter einer übergeordneten Prüfung, die auch fehlschlägt, wartet er
  wie jede andere abhängige.
* **Hinweise** (Kategorie *services*): `check_not_reachable` (high), `check_degraded` (warn), `check_cert_expiring` (warn,
  für Bearbeiter und Administratoren), `check_recovered` (info, an dieselben Leser wie der Hinweis, den er schließt; keiner, wenn kein
  Hinweis offen war), `checks_vantage_cannot_check` und `checks_vantage_can_check`.
  Jeder trägt den Namen der Prüfung und sagt „von diesem Server aus“. Der Hinweis wird nach der ID der Prüfung und der
  Art des Problems dedupliziert, nie nach einem Namen oder einer Adresse. Ein Hinweis wird mindestens einmal ausgelöst, auch wenn DENIS zwischen dem Schreiben
  und dem Hinweis anhält (verifiziert).
* **Zustand** (wie in der Konsole): ein Abschnitt für Dienstprüfungen, mit den Warnungen unten.

### Zustandswarnungen der Dienstprüfungen

Jede Warnung hat einen stabilen Code. Die ersten vier sind Fehler; die letzten zwei sind Ratschläge.

| Code | Sagt | Was zu tun ist |
|---|---|---|
| `checks_job_stalled` | Der Prüfungsauftrag hat seit N Minuten keinen Durchlauf beendet (mehr als 2 Minuten, obwohl er laufen sollte). | Sehen Sie ins Dienstprotokoll; starten Sie DENIS neu, wenn er sich nicht erholt. |
| `checks_late` | N Dienstprüfungen laufen verspätet (mehr als 2 Minuten überfällig). | Zu viele Prüfungen für die möglichen gleichzeitigen Läufe oder ein langsames Netzwerk: Erhöhen Sie die Intervalle oder entfernen Sie Prüfungen. |
| `checks_icmp_not_permitted` | Dieser Server darf keine Echo-Anfragen senden, deshalb können Ping-Prüfungen nicht laufen. Eine Stunde lang angezeigt, nachdem es gesehen wurde. | Geben Sie dem Dienst unter Linux die Fähigkeit `CAP_NET_RAW` oder erlauben Sie unprivilegierten Ping (`net.ipv4.ping_group_range`). |
| `checks_store_failing` | Die Dienstprüfungen können seit einem Zeitpunkt nicht aus der Datenbank gelesen werden; bis dahin läuft keine Prüfung. | Prüfen Sie die Datenbank und den freien Speicherplatz. |
| `checks_passive_only` (Ratschlag) | Prüfungen laufen nicht: Dieser Server wurde nur passiv gestartet. | Starten Sie ohne `--passive-only`, wenn Sie Prüfungen möchten. |
| `checks_near_limit` (Ratschlag) | N von höchstens 100 Prüfungen sind angelegt (ab 90 angezeigt). | Entfernen Sie Prüfungen, die Sie nicht brauchen. |

### Metriken

`/metrics` enthält `denis_checks_runs_total{outcome}`, `denis_checks_state{state}` (Anzahl der Prüfungen, keine Kennzeichnung je Prüfung),
`denis_checks_skipped_total` und `denis_checks_last_pass_seconds` (im Code verifiziert; siehe
[Betrieb](operations.md#denis-selbst-überwachen-prometheus)).

## Verlauf und Aufbewahrung

Jeder Lauf speichert eine kleine Zeile: die Zeit, das Ergebnis, einen Begründungscode und Zahlen wie die Antwortzeit. Rohläufe werden
`check_history_days` (1 bis 30, standardmäßig 8) aufbewahrt und die daraus gebildeten Stundenwerte `check_rollup_days`
(30 bis 800, standardmäßig 400). Beide werden unter *Datenaufbewahrung* in der Konsole oder über `PUT /api/retention`
eingestellt ([Betrieb](operations.md#aufbewahrung)). Die Zeilen einer Prüfung, die Sie
entfernen, werden mit ihr gelöscht. *Alle Daten löschen* löscht sie ebenfalls.

## Privatsphäre und Sicherheit

Eine Prüfung enthält kein Geheimnis, deshalb wird die gesamte Prüfung protokolliert (`checks.created`, `checks.updated`, `checks.deleted`,
`checks.run_now` und `checks.ot_policy` mit den Standorten und Zonen vorher und nachher). Das für eine öffentliche
Adresse oder die Industrie-Einstellung abgefragte Passwort wird nie gespeichert, ins Serverprotokoll oder ins Audit geschrieben. Was DENIS wohin sendet, steht unter
[Sicherheit](security.md#dienstprüfungen-460-experimentell).

## Was verifiziert ist und was nicht

Verifiziert (die eigenen Tests von DENIS, gegen nachgebildete Dienste auf 127.0.0.1): der Schutz bei jeder aufgelösten Adresse und die
Ablehnung eines Namens, der sich zwischen Prüfung und Verbindung ändert; das Zurückhalten bei Industriegeräten; die Zwei-und-zwei-Regel; ein Hinweis für ein
übergeordnetes Element und seine Abhängigen; dass eine fehlschlagende lokale Seite einen Hinweis öffnet und keine je Prüfung; die Schranken oben.

**Nicht verifiziert:** irgendein Lauf in einem Kundennetz; eine Ping-Prüfung auf einem Server ohne das Recht, Echo-Anfragen zu senden
(die Warnung ist gebaut, das Verhalten auf jedem Betriebssystem ist beste Vermutung); eine Zertifikatskette von einer privaten
Stelle; ein reines IPv6-Netzwerk; wie 100 Prüfungen an der 30-Sekunden-Untergrenze einen kleinen Server belasten (beste Vermutung, nicht gemessen);
wie eine Firewall oder ein Intrusion-Prevention-System auf den Ping, die TCP-Verbindung und die Anfrage `DENIS-check` reagiert (siehe
[Sicherheitswerkzeuge, die DENIS melden können](security-tools.md)).

<!-- source-sha256: 2a91d47e9b1ba0d1537b33d2b8c66d9df8006041f35351e38c60d965159313be -->
