# Alarmierung: Warnungen zu Ihrem Team bringen

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/alerting.md).*

Warnungen erscheinen immer in der Konsole. **Alarmierung** (*Einstellungen → Benachrichtigungen*, Administratoren) sendet sie auch nach außen, sodass niemand
die Konsole beobachten muss. Fügen Sie beliebig viele Kanäle hinzu; jeder hat seine eigene Mindestbewertung.

| Kanal | Was Sie brauchen | Hinweise |
|---|---|---|
| **Slack** | eine *Incoming Webhook*-URL | eine Nachricht je Warnung mit dem Gerät, warum es so bewertet wurde und was zu tun ist |
| **Microsoft Teams** | eine Webhook-URL aus **Workflows** („Send webhook alerts to a channel“ oder ein Flow, ausgelöst durch *When a Teams webhook request is received*) | als Adaptive Card gesendet. Microsoft hat die alten Office-365-Connectors eingestellt, verwenden Sie also Workflows |
| **Discord** | eine Kanal-Webhook-URL | Erwähnungen sind deaktiviert, sodass ein Gerät namens `@everyone` niemanden anpingen kann |
| **PagerDuty** | ein Integrationsschlüssel der *Events API v2* | zum Alarmieren per Pager. Standard-Mindestbewertung ist 70; Wiederholungen zum selben Gerät werden zu einem Vorfall gefaltet; der Schweregrad wird auf critical / error / warning / info abgebildet |
| **Pushover** | ein Anwendungstoken (pushover.net/apps) und Ihr Benutzer- oder Gruppenschlüssel | Push-Benachrichtigungen an Telefone. *Hohe* Warnungen gehen als hohe Priorität (sie umgehen Ruhezeiten), mittlere als normal, niedrige als niedrig; nichts verlangt eine Bestätigung |
| **ntfy** | die Adresse Ihres Themas, wie `https://ntfy.sh/your-topic` (oder ein Thema auf Ihrem eigenen ntfy-Server); ein Zugriffstoken, falls das Thema geschützt ist | Push-Benachrichtigungen ohne Konto. Die Priorität folgt dem Schweregrad (dringend ab Bewertung 90). Auf dem öffentlichen Server ist der Themenname das einzige Geheimnis: Machen Sie ihn lang und zufällig. Ein Token wird nie über unverschlüsseltes `http://` gesendet |
| **E-Mail** | ein SMTP-Server (STARTTLS oder TLS), Von- und An-Adressen | Nur-Text-Mail mit demselben Inhalt |
| **Jira** | die Adresse Ihrer Jira-Site, Konto-E-Mail, ein API-Token und ein Projektschlüssel | legt je Warnung einen echten Vorgang über die Cloud-REST-API an. DENIS aktualisiert oder schließt ihn danach nie — das geschieht in Jira wie bei jedem anderen Ticket |
| **ServiceNow** | die Adresse Ihrer Instanz, Benutzername und Passwort | legt je Nachricht einen echten Vorfall über die Table API an. Der Schweregrad wird auf Dringlichkeit/Auswirkung abgebildet. DENIS sucht oder aktualisiert keinen früher angelegten Vorfall: Jede Nachricht ist ein neuer Vorfall, und Wiederholungen zum selben Gerät oder zur selben Aktion tragen dieselbe `correlation_id` (derselbe Schlüssel wie bei PagerDuty), sodass eine Geschäftsregel oder ein Filter auf diesem Feld in ServiceNow sie gruppieren kann |
| **Generischer Webhook** | jede URL, die einen JSON-POST annimmt | Mattermost, Zapier, Ihr eigener Code. Optionales Signaturgeheimnis |

Drücken Sie **Test** bei einem Kanal, um eine Testnachricht zu senden und sofort zu sehen, ob er funktioniert.

## Einzeln oder zu Vorfällen gruppiert

Jeder Kanal hat außerdem eine eigene Wahl **Zustellung**:

* **Jede Warnung einzeln** (Standard) — eine Nachricht je Warnung, wie unten beschrieben.
* **Zusammenhängende Warnungen zu Vorfällen zusammenfassen** — eine Nachricht in dem Moment, in dem ein [Vorfall](incidents.md) eröffnet wird, eskaliert oder
  wieder geöffnet wird, plus jede Warnung, die keinem beitrat. Eine Warnung, die schon in einen an diesen Kanal gemeldeten Vorfall aufgenommen wurde,
  sendet nie eine zweite Nachricht dafür. Eine Warnung, die zu einem Vorfall kommt, von dem der Kanal nie gehört hat (der
  Vorfall wurde unter der Mindestbewertung des Kanals eröffnet, oder seine Nachricht wurde aufgegeben oder abgebrochen), wird für sich gesendet,
  sodass eine ernste Warnung nie von einem milden Vorfall verschluckt wird (4.5). PagerDuty aktualisiert bei einer Eskalation denselben Vorfall, statt einen neuen zu eröffnen, dieselbe
  Idee wie sein eigenes Zusammenfalten von Wiederholungen unten; ein für eine Eskalation angelegter ServiceNow-Vorfall trägt dieselbe
  `correlation_id` wie der erste.

Vorfälle ganz abzuschalten — **Zusammenhängende Warnungen zu Vorfällen zusammenfassen** oben unter *Einstellungen → Benachrichtigungen* (standardmäßig
an) — berührt die Zustellung nicht: Es bedeutet nur, dass es für einen auf „gruppiert“ gestellten Kanal nie etwas zu gruppieren gibt,
sodass sich dieser Kanal stillschweigend wie „einzeln“ verhält, bis Vorfälle wieder an sind.

## Was gesendet wird und wann

* Nur echte Warnungen (nicht die niederschwelligen `info`-Ereignisse) ab der **Mindestbewertung** des Kanals. Zwei Verwaltungsnachrichten
  werden allein durch die Einstellung *Welche Warnungen* des Kanals entschieden, unabhängig von seiner Mindestbewertung (4.5): die tägliche Zusammenfassung
  (nur auf einem Kanal „nur wichtige“, wenn sie einen neuen Anbieter eines Infrastruktur- oder Industriegeräts nennt) und
  die Lizenzwarnungen (*die Lizenz läuft bald ab*, *Kulanzzeit*). Ihre Bewertungen (10 bis 55) sagen nichts über Gefahr,
  und ein Standardkanal (Minimum 50, PagerDuty 70) würde sie sonst nie erhalten. Der Kommandozeilen-Webhook behält
  seine `--webhook-min-score`.
* **Eine Nachricht je Warnung**, sofern nicht mehr als fünf auf einen Kanal warten; dann gehen sie als **eine Zusammenfassung** hinaus,
  die die schwersten auflistet. Ein Warnungssturm überflutet nie einen Chatraum. (Das ist das Verhalten bei Einzelwarnungen; ein Kanal, der
  stattdessen gruppierte Vorfälle zustellt, folgt der Regel oben.)
* Ein ausgefallener Kanal verliert keine Warnungen: Er versucht es mit wachsender Pause (bis zu 15 Minuten) erneut und holt auf,
  wenn er zurückkehrt, auch nachdem DENIS neu gestartet wurde oder ein anderer Knoten übernommen hat. Warnungen, die älter als 24 Stunden sind, werden nicht verspätet gesendet:
  Sie werden als nicht zugestellt markiert, gezählt und unter *Zustellungen* aufgeführt (unten). **Die Zustellung erfolgt mindestens einmal, nie
  genau einmal.**
* Ein neuer Kanal beginnt ab *jetzt*; er spielt keine Historie nach.
* **Demodaten werden nie gesendet.** Die Warnungen von *Demodaten laden* (Einstellungen → Daten) sind erfunden: Kein Kanal, kein SIEM- oder
  Syslog-Export und keine MSP-Verbindung erhält sie, auch nicht auf einer Installation, die nur die Demo enthält (4.9.0; durch
  prozessinterne Tests verifiziert). Sie werden weiterhin in der Konsole und in der täglichen Zusammenfassung wie unten beschrieben angezeigt.
* **Eine hochgestufte Warnung erreicht einen Kanal, der sie ausgelassen hatte (4.9.0).** Wenn DENIS den Schweregrad einer Warnung anhebt, weil eine Tatsache
  nach ihr eintraf (die Tunnel-Regel, [Erkennungsregeln](detection-rules.md)), erhält ein Kanal, dessen Mindestbewertung oder
  Einstellung *nur wichtige* die Warnung bei ihrer ersten Bewertung ausgelassen hat, sie einmal bei der höheren, als gewöhnliche
  Warnungsnachricht mit einer Zeile „Raised from“ (zum Beispiel `Raised from: MEDIUM 55`). Sie wird nur einmal gesendet: Die Nachricht ist
  über die Warnung und den Kanal verschlüsselt, sodass eine Wiederholung, ein Neustart oder ein anderer übernehmender Knoten sie nicht erneut sendet. Einem
  Kanal, der die Warnung schon gesendet hat (oder noch warten hat), wird nichts erneut gesagt: Eine zweite Nachricht über dieselbe
  Warnung würde sie nur wiederholen. Die anderen Filter gelten weiterhin (Wartungsmodus, Stummschaltdatum eines Geräts, das Alter von 24 Stunden,
  Vorfallsgruppierung, Demodaten). Das Hochstufen einer Warnung, die der Kanal noch nicht gelesen hat, braucht nichts Zusätzliches: Der Kanal
  liest sie, wie sie jetzt ist. Ein nach der Hochstufung hinzugefügter Kanal erhält sie nicht (durch prozessinterne Tests verifiziert). Unter
  *Zustellungen* steht eine solche Nachricht als *Alert #n, raised*.
* **Wartungsmodus** (*Einstellungen → Benachrichtigungen*): *Alle* Kanäle für 30 Minuten bis 7 Tage während geplanter Arbeiten stummschalten. Während
  er an ist, zeigt jeder Bildschirm ein Banner, und in dieser Zeit ausgelöste Warnungen und Hinweise werden **nicht** nachträglich gesendet.
  Nachrichten, die beim Beginn schon warteten (eine Warnung, die gegen einen ausgefallenen Empfänger erneut versucht wird, eine
  Wochenübersicht), werden zurückgehalten, nicht verworfen, und gehen hinaus, wenn die Wartung endet, sofern sie dann nicht älter als 24 Stunden sind (4.5).
  Kann DENIS die Wartungseinstellung nicht lesen oder verstehen (die Datenbank antwortet nicht, oder der gespeicherte Wert ist beschädigt), rät es nicht „aus“: Diese Nachrichten warten wie während der Wartung, werden gesendet, sobald die Einstellung gelesen werden kann, und die Seite Zustand nennt *Wartungseinstellung für Benachrichtigungen* nach drei fehlgeschlagenen Versuchen in Folge. Durchsetzungs- und MSP-Nachrichten werden während der Wartung wie bisher gesendet, ebenso der SIEM-Strom **Vorfälle**: Er ist ein
  Export, wie der SIEM-Ereignisstrom, den der Wartungsmodus auch nicht stoppt.
* **Ein Gerät stummschalten**: im Bearbeitungsformular eines Geräts *Benachrichtigungen stumm bis* ein Datum (bis zum Ende dieses Tages in der
  eigenen Zeitzone des Standorts bzw. der Konsole für das eigene Netz der Konsole; vor 4.5 endete der Tag um Mitternacht UTC).
  Die Warnungen des Geräts erscheinen weiterhin in der Konsole.
* **Einen Kanal ausschalten** (und wieder einschalten) bricht seine wartenden Warnungen ab (sie kommen von der Stelle des Kanals im
  Warnungsstrom zurück, die sich nicht bewegt, solange er aus ist), **hält** aber seine Durchsetzungs- und MSP-Nachrichten zurück: Sie werden gesendet, sobald
  der Kanal wieder an ist, oder nach 24 Stunden aufgegeben (4.5; vorher wurden sie endgültig abgebrochen). **Das Löschen** eines
  Kanals bricht alles ab, was auf ihn wartet.
* Das Bearbeiten der Adresse eines Kanals sendet das noch Wartende an die neue Adresse.
* Jede Änderung an Kanälen und Wartungsmodus steht im Audit-Protokoll.

## Was mit einer Benachrichtigung geschah

Jede Nachricht an einen Kanal (eine Warnung, eine Zusammenfassung, ein Vorfall, ein Durchsetzungs- oder Systemhinweis) wird in eine Warteschlange in
der Datenbank geschrieben und von dort gesendet, sodass Sie sehen können, wo sie steht.

![Einstellungen, Benachrichtigungen: jeder Kanal mit dem, was wartet und was in 24 Stunden zugestellt wurde, und die Liste Zustellungen](../../docs/img/settings-notifications.png)

* **Bei einer Warnung oder einem Vorfall** hat der Dialog einen Block **Benachrichtigungen**: eine Zeile je Kanal mit dem Zustand in Worten
  (*Zugestellt 12:03*, *Wartet, nächster Versuch in 4 Minuten*, *Nicht zugestellt: beim Senden schon zu alt*, *In einer
  Zusammenfassung von 7 Warnungen, zugestellt 12:05*), der Zahl der Versuche und dem Ticketschlüssel, wenn der Empfänger einen geliefert hat. Ein Kanal,
  der nicht aufgeführt ist, hat die Warnung nicht angenommen: Seine Mindestbewertung, seine Einstellung *Welche Warnungen*, der Wartungsmodus oder ein stummgeschaltetes
  Gerät hielten sie fern. Jeder, der die Warnung lesen darf, sieht Kanal und Zustand; der Fehlertext des Empfängers ist
  für Administratoren.
* **Einstellungen → Benachrichtigungen** zeigt je Kanal, wie viele Nachrichten warten und seit wann, wie viele in den letzten 24 Stunden
  zugestellt und wie viele aufgegeben wurden, den letzten Erfolg und den letzten Fehler. Diese Zahlen stammen
  aus der Datenbank, überstehen also einen Neustart. **Nicht zugestellte erneut senden** versucht die aufgegebenen Nachrichten eines Kanals
  erneut (Warnungen bis 7 Tage alt). Die Liste **Zustellungen** unten zeigt die Warteschlange, neueste zuerst, nach Kanal und
  Zustand filterbar, und jede wartende oder aufgegebene Zeile hat **Erneut senden**. **Test** sendet weiterhin sofort eine Nachricht und ist nicht in der
  Warteschlange.
* **Wiederholungen:** Ein fehlgeschlagener Versand wird nach 15 Sekunden erneut versucht, dann mit sich verdoppelnder Pause bis 15 Minuten. Ein Empfänger,
  der *später versuchen* sagt (HTTP 429 oder 503 mit `Retry-After`), wird bis zu 15 Minuten befolgt. Eine Ablehnung, die weitere
  Versuche nicht heilen (falscher Schlüssel oder falsche URL: 400, 401, 403, 404, 413), wird nach drei Versuchen aufgegeben; das Bearbeiten des
  Kanals gibt seinen kürzlich aufgegebenen Nachrichten einen weiteren Versuch. Die Antworten von Telegram werden genauso gelesen (4.5): Ein blockierter
  Bot, ein widerrufenes Token, ein nicht existierender Chat und ein noch nicht gekoppelter Kanal sind Ablehnungen, Telegrams eigenes
  *retry after N* wird befolgt.
* **Einen E-Mail-Kanal bearbeiten:** Ein leeres Passwortfeld behält das gespeicherte Passwort (seit 4.10.1; früher sendete die Konsole
  ein leeres, was es entfernte: Ging nach dem Bearbeiten des Kanals keine E-Mail mehr hinaus, geben Sie das Passwort erneut ein).
* **Telegram** (*Einstellungen → Benachrichtigungen*, 4.10.1): Fügen Sie das Token eines mit @BotFather erstellten Bots ein. Der Kanal sendet
  nichts, bis sein Chat unter *Autopilot → Freigabe per Telefon* gekoppelt ist.
* **Zusammenfassungen an PagerDuty:** Jede Zusammenfassung (ein Warnungssturm, ein Rückstau) ist ein eigener PagerDuty-Vorfall, und eine
  Rückstau-Zusammenfassung trägt Schweregrad und Bewertung der schwersten enthaltenen Warnung, nicht der ersten (4.5).
* **Test** eines PagerDuty-Kanals löst den Testvorfall direkt nach dem Eröffnen auf; ein Test an den generischen Webhook
  trägt eine `delivery_id` und einen `Idempotency-Key` (`test-<time>`) wie eine echte Nachricht (4.5). Ein Test an Jira oder
  ServiceNow legt ein echtes Ticket an.
* **Eine Flut:** Wenn auf einen Kanal bereits 50 Nachrichten warten, werden neue Warnungen für ihn zu einer Zusammenfassung gefaltet, die
  sie zählt; bei 1.000 wartenden Nachrichten für einen Kanal (20.000 für alle) werden neue abgelehnt und gezählt. Durchsetzungs- und
  MSP-Nachrichten werden nie zusammengefaltet und zuerst gesendet, in ihrer eigenen Spur, vor dem Warnungsstrom.
* **Die Seite Zustand** warnt, wenn in der letzten Stunde etwas aufgegeben wurde, wenn die älteste Nachricht eines Kanals länger als
  15 Minuten gewartet hat und wenn Nachrichten abgelehnt wurden, weil zu viele warteten.
* Der SIEM-Strom **Vorfälle** (siehe [SIEM-Export](export.md)) verwendet dieselbe Warteschlange als Kanal namens *Vorfallstrom
  an das SIEM*, schreibgeschützt angezeigt, sobald er einen Datensatz hatte.

## Welche Warnungen ein Kanal erhält: jede oder nur wichtige

Jeder Kanal hat eine Einstellung **Welche Warnungen**:

* **nur wichtige** (Standard für einen neuen Kanal) sendet, was es wert ist, jemanden zu unterbrechen: eine Bewertung von 70 oder
  mehr, die Arten, die nie ruhig gehalten werden (Treffer in einer Bedrohungsliste, Rogue-DHCP oder -Router-Advertisement, Änderung einer DHCP-Option,
  DHCP-Aushungern, Resolver-Änderung, Fan-out, Adresskonflikt am Gateway, Segmentierungsverstöße und
  dergleichen) ab mittel, ein Adresskonflikt, industrielle Steuer- und Schreibbefehle und ein neues unbekanntes Gerät
  ab einer Bewertung von 50. Die tägliche Zusammenfassung wird nur gesendet, wenn sie einen Anbieter nennt, den ein Infrastruktur- oder Industriegerät
  noch nie verwendet hatte. Routineereignisse werden nie gesendet: Sie stehen in der Konsole und in der täglichen Zusammenfassung.
* **Jede Warnung ab der Mindestpunktzahl** ist, was ein Kanal immer getan hat. Ein Kanal, der vor dieser
  Einstellung existierte, behält sie; ein Upgrade ändert nichts an dem, was ein Pager erhält, bis Sie es am Kanal ändern.

Ein Kanal, der nur die tägliche Zusammenfassung nimmt oder dessen Richtlinie *Autopilot* ist, erhält keine Nachrichten über Vorfälle
(seit 4.10.1): Die Zusammenfassung und die eigenen Nachrichten von Autopilot tragen sie. Ein Kanal, der nur wichtige Warnungen nimmt und auf
Vorfälle eingestellt ist, erhält einen Vorfall nur, wenn mindestens eine seiner Warnungen wichtig ist oder seine Priorität *sofort handeln* ist (seit 4.10.1;
vorher jeden Vorfall ab der Mindestpunktzahl des Kanals). Ein Vorfall, der später *sofort handeln* wird, wird dann gesendet, und
eine wichtige Warnung, die zu einem Vorfall kommt, den der Kanal nicht erhalten hat, wird einzeln gesendet.

## Autopilot und Ihre Kanäle

[Autopilot](autopilot.md) (experimentell, standardmäßig aus) sortiert Warnungen in „jetzt unterbrechen“, das tägliche
Briefing, den Wochenbericht und „abgelegt“ und fragt Sie, bevor er etwas ändert. Er ändert nicht,
was Ihre Kanäle tun: Ein Kanal behält die Richtlinie, die Sie ihm gegeben haben (jede Warnung oder nur wichtige), genau
wie bisher, und im Schattenmodus wird überhaupt nichts gesendet. Was Autopilot bei Nachrichten hinzufügt, ist eine
einzeilige Erklärung, eine vorgeschlagene Antwort und das Briefing, und er verwendet denselben Test „nur wichtige“
wie die eigene Richtlinie eines Kanals, sodass beide nie uneinig darüber sind, was wichtig ist.

Eine Warnung, die Sie Autopilot für ein Gerät als normal zu akzeptieren gesagt haben, wird **nicht** verworfen: Sie wird als
leiser Eintrag gespeichert und in der täglichen Zusammenfassung aufgeführt (siehe unten „Was DENIS ruhig hält“), und die Seite Regeln
listet jede solche Akzeptanz mit ihrem Ablauf und einem Knopf, sie zurückzunehmen.

## Was DENIS ruhig hält

Ein Routineereignis (eine neue Adresse eines Anbieters, den ein Gerät schon nutzt, zufällige Peer-to-Peer-Ports, ein abwesendes Telefon,
ein Volumen weit innerhalb dessen, was ein Gerät normalerweise sendet, und Ähnliches) wird nicht gelöscht und nicht versteckt: Es wird **ruhig gehalten**. Es wird als
`info`-Ereignis mit einem Vermerk des Grundes gespeichert (`raw_details.quiet`: der Grundcode, das Ruheprofil des Geräts, ein einfacher Satz
und was es gewesen wäre), gezählt und in der **täglichen Zusammenfassung** aufgeführt. Nichts Leises wird je
an einen Kanal gedrängt.

* **Ruhige anzeigen** auf der Seite Warnungen listet die leisen Ereignisse mit ausgegrauter Zeile samt Grund. Die Zeile über der
  Liste sagt, wie viele Warnungen geprüft werden müssen und wie viele heute ruhig gehalten wurden.
* **Die tägliche Zusammenfassung** ist ein gespeicherter Bericht je Standort und lokalem Tag (die Übersicht zeigt den von gestern, sein Dialog
  zeigt jedes Gerät: was es ausgelöst hat, was ruhig gehalten wurde und warum, welche Anbieter es erreicht hat und welche davon
  neu waren). Sie ist Daten, keine Warnung: Sie zählt nicht als offene Warnung und nimmt nicht an Vorfällen teil.
* **Gründe**, deren Codes sich nie ändern: `known_owner`, `p2p_udp`, `port_coincidence`, `off_scope_private`,
  `smb_fallback`, `within_peak`, `profile_floor`, `same_device`, `known_pair`, `mac_rotation`, `personal_presence`,
  `personal_hours`, `learning_digest`, `watch_quiet`.
* **Nie ruhig gehalten:** Unabhängig von Profil, Besitzer oder Einstellung werden ein Treffer in einer Bedrohungsliste, ein Rogue-DHCP-Server oder
  -Router-Advertisement, eine Änderung einer DHCP-Option, DHCP-Aushungern, eine Resolver-Änderung, ausgehender Fan-out, ein Durchsuchen Ihres
  Netzwerks, industrielle Steuer- und Schreibbefehle, Segmentierungsverstöße, ein neues Gerät an einem überwachten Port, eine
  Änderung des Fingerabdrucks, ein Konflikt an der Adresse des Gateways und ein neues Gerät mit Hersteller-MAC immer ausgelöst. Ebenso
  jedes Ereignis mit einem riskanten Port, einer Adresse aus einer Bedrohungsliste, 10 MB oder mehr an einen neuen Anbieter oder 200 MB oder mehr in fünf Minuten
  von einem Gerät, das kein Server ist.
* **Ruheprofile** (standard, IoT cloud, personal, infrastructure, industrial) entscheiden, welche Routineereignisse für ein Gerät ruhig
  gehalten werden. DENIS schlägt eines aus dem Gerätetyp vor; ändern Sie es im Gerätepanel. Die Seite Regeln
  listet jedes Profil, wie viele Geräte es haben und was es ändert.
* **Diesen Anbieter für dieses Gerät erlauben** (im Dialog einer Warnung): hält einen Anbieter als einen fest, den dieses Gerät nutzt, sodass, was es als Nächstes tut,
  ruhig gehalten wird. Es fügt keine Ausnahme hinzu und steht im Audit-Protokoll. Ein Administrator kann ihn für jedes Gerät eines
  Profils erlauben. **Alle ähnlichen bestätigen** schließt jede offene Warnung derselben Art zum selben Anbieter aus den
  letzten 7 Tagen (nie für die oben genannten Arten).
* **Das ist normal** (Dialog einer Warnung; editors und Administratoren): bestätigt die Warnung als erwartetes Verhalten und speichert eine Ausnahme für 90 Tage (1 bis 365; ein Administrator der gesamten Installation kann auch *Kein Ablauf* wählen, mit dem Hinweis, dass dies spätere Warnungen derselben Art dauerhaft verbirgt, bis sie entfernt wird, 4.6.2). *Diese Regel bei diesem Gerät*, *diese Regel, dieses Gerät und dieses Ziel* oder *alles Gewöhnliche auf diesem Gerät*. Eine spätere Warnung, die sie abdeckt, wird ruhig gehalten (Grund `owner_exception`, mit dem Ersteller der Ausnahme), nie verworfen: **Ruhige anzeigen** listet sie, die tägliche Zusammenfassung und die Zähler zählen sie, und `GET /api/rules/normal/suppressed` listet sie je Ausnahme. Entfernen Sie eine Ausnahme auf der Seite Regeln (Administratoren), und die Regel warnt wieder; läuft sie ab, geschieht dasselbe. Sie deckt nie die oben genannten, nie ruhig gehaltenen Arten ab, keine Warnungen zu Adressansprüchen und neuen Geräten, keine Warnung mit einem riskanten Port, einer Adresse aus einer Bedrohungsliste oder einer großen Übertragung, keine Ihrer eigenen Regeln (sie haben ihre eigenen Ausnahmen) und keine industrielle Warnung hohen Schweregrads; auch die Wahl für das ganze Gerät deckt nie eine industrielle oder schwere Warnung ab. Bei einer Warnung, die sie nie abdecken kann, sagt der Dialog dies und warum, sobald er sich öffnet, ohne Formular (seit 4.10.1); ein Administrator bekommt dort stattdessen den Weg zu *Diese Regel für dieses Gerät stummschalten …*, dessen Warnungen dann gar nicht gespeichert werden.
* **Wie oft auf jede Regel reagiert wurde**: DENIS hält je Regel und Tag fest, wie viele Warnungen ausgelöst, ruhig gehalten,
  als behoben, falsch oder erwartet bestätigt, automatisch geschlossen oder in einen Vorfall gelegt wurden und wie viele nach einer Woche niemand
  geprüft hatte. Es sind nur Zählungen (keine Adressen), 400 Tage aufbewahrt, unabhängig von der Aufbewahrung der Ereignisse.
  Ihre eigenen Regeln werden einzeln gezählt. `GET /api/rules/outcomes` (und `.csv`) liest sie.
* **Ausgeschaltete Regeln** beurteilen nichts, lösen also nichts aus, und keiner Ihrer Kanäle hört davon: Eine in einer
  Version neue Regel kommt ausgeschaltet an (siehe [Neue Regeln in einer Version](detection-rules.md#neue-regeln-in-einer-version)). Die Probezeiten, die 4.4.0 hatte, wurden
  in 4.4.1 entfernt ([Trials (removed in 4.4.1)](detection-rules.md#probezeiten-in-441-entfernt)).
* **Niedrige Warnungen automatisch schließen** (*Einstellungen → Benachrichtigungen → Routinewarnungen ruhig halten*, standardmäßig aus): Eine niedrige Warnung, die
  3 bis 30 Tage lang (standardmäßig 7) nicht wieder aufgetreten ist (gleiches Gerät, gleiche Art und gleicher Anbieter), wird vom System bestätigt.
  Der Verlauf der Warnung sagt das, und es kann rückgängig gemacht werden. Mittlere und hohe Warnungen, die oben genannten Arten und Warnungen eines Vorfalls,
  den noch niemand behoben hat (offen oder bestätigt, egal wie lange er her ist), werden nie auf diese Weise geschlossen.
* **Der Notschalter**: *Routineereignisse ruhig halten* im selben Kasten. Aus wird jedes Ereignis wie bisher als Warnung ausgelöst.
  Er wirkt innerhalb von Sekunden.
* Die Warnungsliste ist standardmäßig nach **Priorität** geordnet: zuerst Warnungen in einem Vorfall, dann die Arten, die nie
  ruhig gehalten werden, dann die höchste Bewertung, dann die neueste.
* `GET /api/quiet/counters`, `GET /api/digest` und `GET/PUT /api/noise` lesen und ändern all dies (siehe die API-Referenz); `/metrics` hat `denis_alerts_quieted_total{kind,reason}` und `denis_digest_devices` (die neueste Zusammenfassung jedes Standorts, zusammengezählt).

Offline spielt das projekteigene Noise-Replay-Werkzeug diese Richtlinienschicht über einen CSV-Export der Warnungen nach, und ein zweites Werkzeug
macht einen Export sicher zum Weitergeben. Keines ist Teil des Release-Pakets.

## Nachrichten über Durchsetzungsaktionen

Wenn DENIS etwas blockiert, unter Quarantäne stellt, freigibt oder verlängert oder eine Blockierung planmäßig endet, erhält jeder aktivierte Kanal
eine Nachricht, unabhängig von seiner Mindestbewertung und auch im Wartungsmodus. Der Titel sagt, was geschah
(`Blocked: laptop-anna`, `Released: …`, `Block extended: …`, `Block ended on schedule: …`,
`Block ended later than planned: …`, `Check: …`, wenn die
Änderung nicht bestätigt werden konnte). Die Zeilen nennen:

* das Gerät: seinen Namen, den Hostnamen, den DENIS in Ihrem Netzwerk gelernt hat, seine IP-Adresse und MAC-Adresse;
* bei einem Datenfluss oder einer Adresse außerhalb Ihres Netzwerks: die Adresse, ihren Reverse-DNS-Namen, ihr Land (in Chat- und Push-Nachrichten eine Flagge und das
  Länderkürzel, in E-Mail und Tickets der Name des Landes) und den Netzbetreiber. Diese
  stammen aus der IP-Anreicherung, die DENIS bereits führt (Einstellungen → Erfassung → Netzwerkintelligenz): Das
  Senden einer Nachricht wartet nie
  auf eine Abfrage, und eine interne Adresse wird nie abgefragt. Ein noch nicht bekannter Reverse-Name wird im
  Hintergrund angefragt (höchstens 30 Adressen pro Minute, nur wenn Reverse-DNS eingeschaltet ist), sodass er in der ersten Nachricht fehlen kann;
* die Firewall oder den Switch, die Endzeit, wer es getan hat (eine Person, eine Automatisierungsrichtlinie, Autopilot oder der Zeitplan) und
  die Begründung, die diese Person geschrieben hat.

Zwei Optionen je Kanal (**Bearbeiten…**): **Grund und Person weglassen** (für einen Kanal, den viele lesen) und
**Kürzere Nachrichten** (keine MAC-Adresse, kein Netzbetreiber). Bei Pushover verlinkt die Nachricht auf die Aktion, wenn DENIS
seine eigene Adresse kennt (`--public-url`). PagerDuty faltet jede Nachricht über eine Aktion in einen Vorfall;
ServiceNow legt jede Nachricht als eigenen Vorfall mit dem Schlüssel der Aktion als `correlation_id` an. **Grund und Person weglassen**
entfernt sie auch aus den Details, die ein generischer Webhook erhält (`by`, `reason` und dergleichen), und
die Switch-Port-Nachrichten nennen die Person nur auf ihrer eigenen Zeile *By*.

## Das Benachrichtigungszentrum

Die Glocke in der oberen Leiste, zwischen dem Hell/Dunkel-Schalter und Ihrem Konto, listet, was Sie wissen sollten: Aktionen, die DENIS
ausgeführt hat oder nicht bestätigen konnte, aufgehobene, verlängerte oder beendete Blockierungen, was Automatisierung oder Autopilot getan haben, das
erreichte stündliche Aktionslimit, ein Connector, den DENIS nicht erreichen konnte, Änderungen am Notschalter, den Laborschaltern und
der Nicht-anfassen-Liste, ein Standort, dessen Agent sich nicht mehr meldet, eine fehlgeschlagene Sicherung, eine verfügbare oder
installierte Aktualisierung, die Lizenz und ein MSP, der eine Fernsitzung öffnet. Eine ausfallende und zurückkehrende Erfassungsschnittstelle wird
hier ebenfalls erscheinen.

* Die Zahl an der Glocke zählt, was Sie nicht gelesen haben (rot, wenn etwas Handlung erfordert). Ein Hinweis wird gelesen, wenn Sie
  ihn öffnen oder **Alle als gelesen markieren** wählen; das Öffnen der Glocke markiert nichts.
* **Alle anzeigen** öffnet die ganze Liste mit Filtern nach Kategorie, Schweregrad und ungelesen. Unter **In der Glocke anzeigen** können Sie
  Kategorien in Ihrer eigenen Glocke ausblenden (die Kanäle senden sie weiterhin). Eine MSP-Fernsitzung wird immer angezeigt.
* Jeder sieht, was seine Rolle an den Standorten, die er lesen darf, erlaubt. Nachrichten über Durchsetzung und Automatisierung (was
  von wem und warum, auf welcher Firewall oder welchem Switch blockiert wurde, das stündliche Limit) sind für Administratoren, wie die
  Aktionsseiten; editors sehen außerdem Erfassungsschnittstellen und Standorte, die sich nicht mehr melden; Administratoren sehen alles,
  einschließlich Connector-, Lizenz-, Sicherungs-, Aktualisierungs- und MSP-Hinweisen. Ein Hinweis gehört zum Standort des Geräts, Switches
  oder Connectors, um den es geht. Jeder MSP-Techniker hat seinen eigenen Gelesen-Status und seine eigenen Glockeneinstellungen, und das Markieren als gelesen ist
  auf der Stufe *Read* des MSP erlaubt.
* Derselbe Text geht an die Kanäle. Wiederholungen werden zu einem Eintrag mit Zähler gefaltet und nicht erneut gesendet. Eine
  Durchsetzungsnachricht wird sofort an jeden Kanal gesendet; andere Hinweise beachten die Mindestbewertung eines Kanals und
  den Wartungsmodus, und rein informative (eine Aktualisierung ist verfügbar) werden nur in der Glocke angezeigt. Ein Kanal
  erhält höchstens 30 gewöhnliche Hinweise in zehn Minuten, dann eine Nachricht, dass weitere warten; Durchsetzungs- und MSP-Nachrichten
  (eine MSP-Fernsitzung eingeschlossen) und seit 4.5 jeder Hinweis `high` (eine fehlgeschlagene Sicherung, ein Connector, den DENIS
  nicht erreichen kann) werden durch dieses Limit nie zurückgehalten und zählen nicht dazu. Das Limit wird im Arbeitsspeicher gezählt und
  beginnt nach einem Neustart neu. Wenn DENIS die Kanalliste (die Datenbank antwortet nicht, oder das versiegelte
  Geheimnis eines Kanals kann nicht geöffnet werden, zum Beispiel nach einer Wiederherstellung mit einem anderen Schlüssel) oder die Geräteänderungen nicht lesen kann, wird ein Hinweis nicht
  als „für niemanden“ genommen: Er bleibt *Wartet auf das Senden*, das Protokoll sagt warum, und er wird gesendet, sobald die Liste gelesen werden kann (4.6.2).
* Jeder Hinweis sagt darunter, ob er die Kanäle erreicht hat (4.5): *Wartet auf das Senden*, *An die Kanäle gesendet*, *Nicht
  an jeden Kanal zugestellt*, *Konnte an keinen Kanal zugestellt werden* oder *Nicht gesendet: Der Wartungsmodus war an*. Ein
  Hinweis, der nur in der Glocke angezeigt wird oder den kein Kanal annimmt, sagt nichts.
* PagerDuty: Ein Hinweis, der nicht eine Aktion oder ein Gerät betrifft (ein Connector, den DENIS nicht erreichen kann, ein Standort offline), verwendet
  seinen eigenen Schlüssel, `denis-notice-<key>`, und der Hinweis, der den Zustand beendet (der Standort ist zurück), löst den Vorfall auf.
  Eine so kurze Erholung, dass DENIS sie nur in der Glocke zeigt, löst ihn nicht auf: Lösen Sie ihn in PagerDuty auf. Ein Zustand,
  der ohne eigene Nachricht endet (ein Connector, der wieder antwortet, eine abgeschaltete Erfassungsschnittstelle, ein entfernter
  Standort), löst seit 4.5 seinen PagerDuty-Vorfall mit demselben Schlüssel auf; die anderen Kanäle erhalten nichts.
* Eine fehlschlagende Sicherung ist ein Hinweis am Tag. Ein Standort, der offline war, als DENIS neu startete, ist weiterhin als
  offline bekannt; bei einem entfernten Standort wird der Hinweis geschlossen. Die Standorte der Demodaten melden sich nie und werden nie
  als offline angekündigt (4.5), und die tägliche Zusammenfassung lässt Demogeräte aus, wenn echte Geräte da sind (eine Installation nur mit der
  Demo zeigt sie), wie die Berichte.
* Hinweise werden 90 Tage aufbewahrt (ein noch gültiger, etwa ein Standort, der offline ist, bis er endet).

### Infrastrukturhinweise (4.6.0)

*Infrastruktur* ist eine Kategorie des Benachrichtigungszentrums (der Glocke und ihrer Filter), verwendet vom [Port-Zustand](switches.md#portzustand-datenverkehr-fehler-und-neustarts-experimentell-460)
(Experimentell): eine überwachte Verbindung, die ausgefallen ist, ein Switch, der neu gestartet ist, ein Switch, der von diesem Server aus nicht gelesen werden kann, und
die Markierungen *errors* und *stark ausgelastet* an einem Port. Dies sind **Hinweise, keine Warnungen**: Sie haben keine Bewertung, eröffnen nie einen Vorfall,
starten nie eine Erkennungsregel, eine Reaktion, einen Blockiervorschlag oder einen Autopilot-Vorschlag und ändern nie etwas an einem
Switch. Welcher Hinweis welche Person und welchen Kanal erreicht, steht in der Tabelle unter
[what is announced](switches.md#portzustand-wie-ein-switch-gelesen-wird-und-was-gemeldet-wird-460). Wie jede Kategorie kann sie
in Ihrer eigenen Glocke unter *In der Glocke anzeigen* ausgeblendet werden; die Kanäle senden sie weiterhin.

### Die Festplatte mit den Daten von DENIS ist weg (4.10.0)

Nur wenn die Daten auf eine andere Festplatte verschoben wurden ([Die Daten auf einer anderen Festplatte halten](operations.md#die-daten-auf-einer-anderen-festplatte-halten-denis-storage-4100-experimentell), Experimentell):
Wenn diese Festplatte verschwindet, während DENIS läuft, erhält jeder aktivierte Kanal eine Nachricht (`kind` `storage_lost`, Schweregrad hoch), und DENIS stoppt. Sie
wird unabhängig von der Mindestbewertung des Kanals, der Richtlinie und dem Wartungsmodus gesendet, einmal und ohne Wiederholung, weil auch die Liste der zu sendenden Nachrichten auf dieser Festplatte liegt.

## Der generische Webhook

Der Rumpf ist JSON:

```json
{
  "version": 1, "sent_at": 1789940568, "test": false,
  "event":  { "id": 42, "type": "new_port", "severity": "high", "score": 80, "timestamp": 1789940560,
              "summary": "…", "reasons": ["+40 …"], "details": { } },
  "device": { "id": 7, "name": "Reception printer", "ip": "10.0.0.5", "mac": "00:11:22:33:44:55", "site": null },
  "advice": "What to do about this kind of alert…"
}
```

Eine Nachricht über eine Durchsetzungsaktion oder einen anderen Hinweis (siehe unten) trägt außerdem `subject` (`asset_id`, `name`,
`hostname`, `ip`, `mac`, `external`, `action_id`), `title`, `lines` (`label` und `value`) und, wenn die Adresse der Konsole
bekannt ist, `link`. Die Felder oben sind unverändert.

Wenn Sie ein **Signaturgeheimnis** (16+ Zeichen) festlegen, trägt jede Anfrage `X-Denis-Signature: sha256=<hex>`, den
HMAC-SHA256 des exakten Anfragerumpfs. Verifizieren Sie ihn mit einem Vergleich in konstanter Zeit, bevor Sie der Nachricht vertrauen,
und verwenden Sie `sent_at`, um alte Wiedereinspielungen abzulehnen.

Eine wiederholte Nachricht (der Empfänger war ausgefallen, oder DENIS startete neu, bevor es wusste, dass die Nachricht angekommen war) wird
mit demselben Header **`Idempotency-Key`** erneut gesendet, und ihr Rumpf trägt `delivery_id` (derselbe Wert) und `event_id` (die ID
der Warnung oder des Vorfalls, um den es geht), beide innerhalb des signierten Rumpfs. `sent_at` ändert sich bei jedem Versuch; um also
eine Wiederholung zu ignorieren, merken Sie sich `delivery_id` einen Tag lang und verwerfen Sie eine Nachricht, deren `delivery_id` Sie schon bearbeitet haben; vergleichen
Sie nicht die Rümpfe.

### Tickets und Mail bei einer Wiederholung

* **Jira:** Jeder Vorgang erhält ein Label `denis-` plus 16 Zeichen des Schlüssels der Zustellung. Wird eine Nachricht wiederholt, sucht DENIS
  zuerst im Projekt nach einem Vorgang mit diesem Label und legt, wenn es einen findet, keinen weiteren an. Die Suche braucht
  die Berechtigung „Browse projects“; wird sie verweigert oder findet sie nichts, wird der Vorgang angelegt. Die Suche von Jira kann einige
  Sekunden hinter einem neuen Vorgang zurückliegen, sodass eine sehr schnelle Wiederholung trotzdem einen zweiten erzeugen kann. Experimentell, bis gegen
  Jira Cloud ausprobiert.
* **ServiceNow:** Die Beschreibung endet mit einer Zeile `DENIS delivery: <key>`. Bei einer Wiederholung sucht DENIS zuerst nach einem Vorfall
  mit derselben Korrelations-ID und dieser Zeile und legt nichts an, wenn es einen findet. Das Konto braucht Lesezugriff auf
  `incident`; ohne ihn wird der Vorfall erneut angelegt. Experimentell, bis auf einer echten Instanz ausprobiert.
* **E-Mail:** Die `Message-ID` ist für die Nachricht fest, sodass eine Wiederholung dieselbe trägt; ein Mailsystem, das
  wiederholte IDs verwirft, verwirft die Wiederholung.
* Slack, Teams, Discord, Pushover, ntfy und Telegram haben keine Möglichkeit, eine Wiederholung zu erkennen: Nach einem Absturz zwischen Senden
  und Vermerken kann dieselbe Nachricht zweimal erscheinen.

## Sicherheit

* Webhook-URLs, Integrationsschlüssel, SMTP-Passwörter und Signaturgeheimnisse sind **Geheimnisse**. Sie werden in der
  Datenbank mit dem Schlüssel der Installation versiegelt gespeichert (seit 4.5 auch die Adresse eines Slack-, Teams-, Discord-, generischen Webhook-
  oder ntfy-Kanals, dessen Pfad oder Thema es ist, was jedem das Posten erlaubt; sie wird beim ersten Start von 4.5 versiegelt) und aus
  Sicherungen ausgelassen (eine wiederhergestellte Sicherung listet sie unter den erneut einzugebenden Geheimnissen), werden **nie wieder angezeigt** (die Konsole sagt nur „set“), erscheinen nie
  in Protokollen oder Fehlermeldungen und werden nicht ins Audit-Protokoll geschrieben. Verwenden Sie **Bearbeiten…** eines Kanals, um eines zu ändern —
  lässt man ein Geheimnisfeld beim Speichern leer, bleibt das gespeicherte erhalten.
* Slack-, Teams- und Discord-URLs müssen `https://` sein. Unverschlüsseltes `http://` wird für einen generischen Webhook an Ihr
  eigenes System (und zum lokalen Testen) akzeptiert. Ein Passwort über SMTP ohne Verschlüsselung wird abgelehnt.
* Text aus dem Netzwerk (Gerätenamen, Hostnamen) wird für jedes Ziel maskiert, sodass er keine Erwähnungen oder
  Markup einschleusen kann.
* Eine Nachricht geht an die Adresse im Kanal und nirgendwohin sonst: Seit 4.6.1 wird einem Empfänger, der mit einer Weiterleitung
  (HTTP 3xx) antwortet, nicht gefolgt. Der Versuch zählt als abgelehnt (er wird nicht wiederholt), und der Kanal zeigt den Status.
  Richten Sie den Kanal auf die endgültige Adresse.

### Lokale Ziele

**Einstellungen → Benachrichtigungen → Lokale Ziele → Lokale Ziele ablehnen** (4.6.1): Solange es an ist, verbinden sich Benachrichtigungskanäle,
Integrationen (CMDB, Cloud, Scanner, SIEM, KI) und Durchsetzungs-Connectoren nicht mit diesem Host selbst (Loopback,
die Adressen seiner eigenen Schnittstellen), mit Link-Local-Adressen (etwa dem Cloud-Metadatendienst `169.254.169.254`) oder
mit `0.0.0.0/8`. Private Netze (10/8, 172.16/12, 192.168/16, fd00::/8) bleiben erlaubt: Dort leben Ihre Switches, Firewalls und
Empfänger. Ein abgelehnter Test antwortet mit dem Code `outbound_local_refused` und sagt, wo man es ändert.

* Eine **neue Installation** von 4.6.1 oder später startet mit **an**. Eine von einer früheren Version **aktualisierte** Installation
  verbindet sich wie bisher (der Schalter ist aus), bis ein Administrator ihn einschaltet.
* Ein Empfänger oder Relay auf dem DENIS-Host selbst (ein lokales Mail-Relay auf `localhost:25`, ntfy auf derselben Maschine) braucht
  den Schalter aus.
* Ein DENIS, das mit einem Proxy in seiner Umgebung gestartet wird (`HTTPS_PROXY`), verwendet weiter den Proxy; der Proxy stellt dann
  die Verbindung her, sodass die Regel für Web-Anfragen darüber nicht angewendet werden kann (dokumentierte Grenze).
* Nur die Administratoren der Installation können es ändern, nie ein MSP über die Verwaltungsverbindung, und es gilt sofort.
  Die Konsole eines Kunden auf einer mandantenfähigen Installation folgt stattdessen den Regeln des MSP
  ([Mandantenfähigkeit](multi-tenancy.md)).

## Außerdem verfügbar

* `--webhook <url>` auf der Kommandozeile: ein einfacher Slack-/Discord-kompatibler Text-Webhook (älter; die Kanäle
  oben sind leistungsfähiger und können ohne Neustart bearbeitet werden). Seit 4.4 wird er wie jeder Kanal in der
  Datenbank gehalten: Warnungen überstehen einen Neustart und einen Ausfall von bis zu 24 Stunden, und jede Anfrage
  trägt einen `Idempotency-Key` und einen Header `X-Denis-Event-Id` (der Rumpf ist unverändert). Wie die Kanäle ist er
  während des Wartungsmodus und für ein stummgeschaltetes Gerät still. Die Option `--webhook-volatile` (die
  Warteschlange im Arbeitsspeicher von 4.3) bewirkt seit 4.10.1 nichts mehr. 4.11.0 nimmt sie noch an; eine spätere
  Version entfernt sie, nehmen Sie sie also aus den Optionen des Dienstes.
* [SIEM-Export (CEF/LEEF/JSON) und OpenObserve](export.md) für SIEMs und Protokollplattformen — mit eigenem, getrenntem
  Strom **Vorfälle**, neben der Gruppierung je Kanal oben.
* [Vorfälle](incidents.md): wie zusammengehörige Warnungen überhaupt gruppiert werden und was die Priorität einer gruppierten
  Nachricht bedeutet.

## Was eine Warnung zu einem Adresskonflikt gesehen hat

Eine `arp_conflict`-, `arp_mismatch`- oder `ndp_mismatch`-Warnung nennt ihre Belege: Der Warnungsdialog zeigt unter „Beweise“ eine Zeile wie „Gesehen als: eine ARP-Antwort auf enx020000000001, VLAN 150“ (vor 4.6.0 unter „Warum diese Bewertung“; die Art des Frames, der den Anspruch stellte, die Erfassungsschnittstelle, das VLAN, wenn der Frame getaggt war, die Ethernet-Quelle, der meldende Agent und der letzte Anspruch des Inhabers, wenn der Collector sich daran erinnert). Dieselben Fakten werden in `raw_details.evidence` der Warnung gespeichert, erreichen also einen Webhook und die API. Vor 4.4.2 gespeicherte Warnungen haben keine solche Zeile. Die Arten und die genaue Form sind unter `arp_conflict` in [detection-rules.md](detection-rules.md) aufgeführt.

## Die Verbindungen hinter einer Warnung

Seit 4.10.0 führt DENIS bei jeder Warnung, die eine andere Seite nennt (eine Adresse oder ein anderes Gerät), eine Aufzeichnung der
Verbindungen zwischen dem Gerät und dieser Seite um die Zeit der Warnung. Die [Verbindungszeilen](operations.md#verbindungszeilen)
und die nachgeschlagenen Namen, aus denen sie entsteht, werden früher gelöscht: nach der Aufbewahrungsfrist oder nach dem Platzlimit, sobald die Warnung
bestätigt ist. Die Aufzeichnung lebt so lange wie die Warnung, bestätigt oder nicht, und steht in den Sicherungen.

Der Warnungsdialog zeigt sie unter **Beweise** als **Verbindungen hinter dieser Warnung**; Skripte lesen sie mit
`GET /api/events/{id}/evidence` ([API](api.md)).

* **Was Sie sehen:** eine Tabelle der Verbindungen (Zeit und wie jede endete, wer sie öffnete, Dienst und Ports, die Adresse der anderen
  Seite, Bytes und Pakete, Notizen), die nachgeschlagenen Namen mit ihrer jeweiligen Herkunft und in Worten, was nicht erfasst wurde oder
  nicht festgestellt werden kann. Ein leeres Feld sagt „nicht aufgezeichnet“. Solange die Aufzeichnung noch nicht geschrieben ist, sagt der Dialog, wann sie fällig ist; eine
  Warnung ohne eine sagt, warum. Eine nicht lesbare Aufzeichnung wird als solche angezeigt, mit **Erneut versuchen**, nie als leere Liste.
* **Unter Datenverkehr öffnen** öffnet die Seite [Datenverkehr](traffic.md), gefiltert auf das Gerät der Warnung und die Adresse der anderen Seite,
  über alles, was noch gespeichert ist. Datenverkehr kann weniger enthalten als die Aufzeichnung (Zeilen werden früher gelöscht) oder mehr. Eine
  Verbindung, die das andere Gerät geöffnet hat, ist dort unter jenem Gerät aufgeführt.
* **Aufzeichnung herunterladen (JSON)** speichert die Antwort der API als Datei, in Ihrem Browser erzeugt. Sie enthält Namen und Adressen
  (personenbezogene Daten, wenn ein Gerät einer Person gehört) und verlässt DENIS mit demjenigen, der sie herunterlädt; der Download wird nicht
  ins Audit-Protokoll geschrieben.

* **Wann sie geschrieben wird:** zwei Minuten nach der Zeit der Warnung, einmal. Sie wird später nicht geändert: Eine Verbindung, die
  noch offen war, sagt das (`open_when_written`), und ihre Byte-Zähler sind die des Moments, als die offene Zeile gespeichert wurde.
* **Was sie enthält:** die Verbindungszeilen, die die Zeit von 15 Minuten vor bis 1 Minute nach der Warnung berühren, höchstens
  **20** (zuerst die auf dem eigenen Port der Warnung, dann die zeitlich nächsten; `total` sagt, wie viele es waren), jede mit
  Beginn, Ende, Richtung, Transport, Protokoll, beiden Ports, ausgehenden und eingehenden Bytes, den Paketen, die das Gerät gesendet und empfangen hat, und
  bei TCP [wie weit der Handshake gesehen wurde](traffic.md#pakete-in-jede-richtung-und-der-tcp-handshake); und höchstens **8** Namen, die das Gerät
  für die Adresse nachgeschlagen hat, die neuesten zuerst. Ein Name ist eine Schlussfolgerung: Dem Gerät wurde diese Adresse für diesen Namen genannt, was
  nicht beweist, wofür die Verbindung war. Eine vom anderen Gerät geöffnete Verbindung wird aus Sicht des Geräts der Warnung dargestellt.
* **Mehrere Ziele:** Listet eine Warnung mehrere, so betrifft die Aufzeichnung das erste, und `other_destinations` gehört zu
  dem, was nicht erfasst wurde.

**Was fehlt, wird gesagt.** `connections` und `names` haben je einen `status`, und `why` listet die Ursachen als Codes:

| `status` | Bedeutung |
|---|---|
| `recorded` | mindestens eines ist in der Aufzeichnung |
| `none_found` | DENIS hat das ganze Fenster erfasst, und es gibt keines |
| `cannot_tell` | keines wurde gefunden, aber es kann verpasst worden sein: die Historie beginnt später (`history_starts_later`), es ist gar keine Verbindung gespeichert (`no_history`), Datensätze gingen verloren (`records_lost`, mit Zeiten und Gründen), das Gerät hatte mehr als 20.000 Zeilen, und nur die neuesten wurden durchsucht (`search_cut`), die Warnung kam von einem Agenten, dessen Erfassungseinstellungen diese Konsole nicht kennt (`agent_capture_not_known`), oder die Warnung ist in der Zukunft datiert (`clock_ahead`) |
| `not_recorded` | beim Erstellen der Aufzeichnung wurde nichts erfasst: Die Verbindungszeilen sind ausgeschaltet, nicht bestätigt, noch nicht entschieden oder pausiert (`lines_switched_off`, `lines_not_confirmed`, `lines_not_decided`, `lines_paused`), diese Konsole zählt keine Flows (`flows_off`), Passive DNS ist aus (`passive_dns_off`), oder die Warnung hat keine Adresse (`no_address`) |

Ob die Erfassung an war, wird gelesen, wenn die Aufzeichnung erstellt wird, zwei Minuten nach der Warnung; ein dazwischen umgelegter Schalter wird nicht gesehen.
Ein Feld, das einer Verbindungszeile fehlt, ist leer und in `missing` dieser Zeile genannt. Was DENIS über keine
Verbindung erfasst, ist in `not_recorded` aufgeführt: die Erfassungsschnittstelle.
Ein nachgeschlagener Name sagt, wie lange seine Antwort behalten werden darf (die DNS-Time-to-live) und welche CNAME-Namen zur Adresse führten, oder dass
dies nicht erfasst ist; siehe [Passive DNS](passive-dns.md#time-to-live-und-cname-kette).

**Eine Warnung ohne Aufzeichnung** sagt warum (`reason`): Sie nennt keine andere Seite (`no_other_side`); sie ist ein Eintrag des Protokolls, ein
leises Ereignis oder eine Probe (`not_an_alert`); sie wurde vor dieser Version ausgelöst (`before_records`); sie wurde aus dem DENIS eines Kunden
kopiert, wo ihre Verbindungen erfasst wurden (`copied_alert`: Die Aufzeichnung wird nicht über die MSP-Verbindung gesendet); oder die Tabelle war voll
(`records_full`). Eine Warnung, die noch keine zwei Minuten alt ist, ist `waiting`.

**Die Grenze.** Höchstens 50.000 Aufzeichnungen werden geführt, jede höchstens 24 KB (beste Vermutung: 1 bis 5 KB bei den meisten). Solange so viele vorhanden sind,
bleiben die gespeicherten, und eine neue Warnung bekommt keine; die Seite Zustand sagt es und zählt sie. Wieder Platz gibt es, wenn Warnungen durch die
Aufbewahrungsfrist ausscheiden. Wer eine Aufzeichnung lesen darf, steht unter [Sicherheit](security.md#namen-auf-der-leitung-datenschutz).

## Der Warnungsdialog

Seit 4.6.0 öffnet sich eine Warnung in einem Layout, in dieser Reihenfolge (in den eigenen Prüfungen der Konsole verifiziert, `tools/ui-smoke.mjs`):

* **Der Kopf:** der Name der Regel als Titel, der Schweregrad in Worten, die Bewertung, die Zeit und der Zustand (*Offen*,
  *Bestätigt* oder *still gehalten*) und **×** zum Schließen. Ein Bildschirmleser kündigt den Dialog mit diesem Titel an.
* **Der eine Satz** der Warnung und bei einem leisen Ereignis, warum es ruhig gehalten wurde.
* **Fakten:** das **Gerät** (sein Name öffnet es, seine Hardwareadresse, sein Ruheprofil), das **Ziel** oder die **Gegenstelle**,
  wenn die Warnung eine hat (bei einem Scan: eine private Adresse in Ihrem Netz oder in keinem Ihrer überwachten Netze), was
  **Gesehen** wurde (die Ports, die Adressen; bei einer Regel ohne eigene Fakten ihre bewerteten Gründe) und **Vorher**: wie viele Warnungen
  dieser Regel für dieses Gerät in der Liste sind, die die Konsole geladen hat (keine Zählung aller Zeiten).
  Eine Adresse in einer Faktenzeile wird in Worten beschrieben, die DENIS belegen kann: *eine private Adresse in Ihrem Netz*, *eine private
  Adresse in keinem Ihrer überwachten Netze* (die eigene Formulierung einer Scan-Regel), *eine gemeinsam genutzte Adresse (Carrier-Grade-NAT oder ein VPN),
  keine öffentliche*, *eine öffentliche Adresse*. Die Klasse wird in der Konsole aus der Adresse selbst ermittelt (in
  `ui/alert-dialog.js` verifiziert); eine lange Liste bricht nach einigen Einträgen ab und sagt „and N more“.
* **Hinweise**, höchstens drei Zeilen: **Wenn es echt ist**, **Normal, wenn** und **Nächster Schritt**, ein für die Regel geschriebener Satz.
  Die 15 Regeln, die am häufigsten auslösen, haben eine (eine beste Vermutung, welche Regeln das sind: Es werden keine Feldzahlen erhoben); bei
  den anderen ist die dritte Zeile ein Link, *Was zu tun ist*, zum vollständigen Rat der Regel, der unter *Untersuchen* für
  jede Regel erhalten bleibt und weiterhin unverändert an E-Mail und die anderen Kanäle geht.
* **Beweise**, wenn die Regel eigene hat (Verbindungsbelege, eine Verbindung aus dem Internet, Netzwerkkontext,
  Segmentierung, die Zone zu dem Zeitpunkt).
* Geschlossene Abschnitte, jeder mit einer einzeiligen Zusammenfassung in der Kopfzeile: **Untersuchen** (die anderen Warnungen des Geräts um diese herum,
  die Gegenstelle, wer sie sonst kontaktiert hat, der Vorfall; er öffnet sich von selbst, wenn die Warnung zu einem Vorfall gehört),
  **KI-Einschätzung** (siehe unten), **Bewertung und Regeldetails** (jeder bewertete Grund und wie die Regel die Warnung beurteilt hat) und
  **Benachrichtigungen** (was aus jeder Nachricht wurde; er öffnet sich von selbst, wenn eine aufgegeben wurde). **Verlauf** listet, wer was wann entschieden
  hat, wenn jemand es getan hat.
  Ist [RADIUS-Accounting](radius-accounting.md) an (Experimentell) und deckt eine erfasste Netzwerkanmeldung des Geräts die
  Zeit der Warnung ab, hat *Untersuchen* eine Zeile, *Angemeldet zur Zeit der Warnung: Benutzer, wie, an welchem Zugangsgerät und
  Port*; wenn der Eintrag zum Gerät gehören kann, ohne sicher zu sein, sagt die Zeile das stattdessen. Sie öffnet den Block
  *Netzwerkanmeldungen* des Geräts. Ohne Accounting oder ohne Anmeldung zu dieser Zeit gibt es keine Zeile.
* **Die Knöpfe**, die in Sicht bleiben: **Bestätigen** (ein Menü mit dem Grund: behoben, erwartet, Fehlalarm oder keiner;
  danach lautet der Knopf *Bestätigung zurücknehmen*), **Das ist normal…**, **Reagieren …** nur, wenn DENIS jetzt etwas an diesem
  Gerät tun kann (sonst sagt *Untersuchen* warum), **Mehr** (Diese Regel für dieses Gerät stummschalten…, Regel öffnen, Gerät öffnen und die
  Aktionen eines genannten Anbieters) und **Schließen**. Ein Betrachter hat nur Schließen. Auf einem Telefon füllt der Dialog den Bildschirm, und Bestätigen
  nimmt die volle Breite ein.

Was verschoben wurde und wo die alten Wege jetzt sind:

* *Nie wieder dafür alarmieren …* ist **Mehr → Diese Regel für dieses Gerät stummschalten…**, für Administratoren. Das Formular sagt jetzt den
  Ablauf, den es wirklich anwendet (90 Tage vorausgewählt, oder 30 Tage, 1 Jahr, kein Ablauf); vorher sagte es „dauerhaft“, während die
  Ausnahme einer gewöhnlichen Regel nach 90 Tagen endete. Details unter [Ausnahmen](detection-rules.md#ausnahmen).
* Das Bestätigen als *Erwartet* oder *Fehlalarm* öffnet das Ausnahmeformular nicht mehr von selbst (im Dialog und in der
  Liste); der Hinweis bietet *Solche Meldungen ruhig halten…* an, das *Das ist normal* öffnet.
* *Warum diese Bewertung* und *Warum Sie das erhalten haben* sind ein Abschnitt, *Bewertung und Regeldetails*. Die Zeile „This alert scored N“ ist die
  Bewertung im Kopf. Die eigene Zeile der Warnung wird nicht mehr in ihrem eigenen Zeitverlauf unter *Untersuchen* wiederholt.
* Die Anbieteraktionen (*Diesen Anbieter für dieses Gerät erlauben*, *Für alle Geräte dieses Profils erlauben*, *Alle ähnlichen
  bestätigen*) sind Einträge von **Mehr**, mit ihrer Erklärung als zweite Zeile.
* *Mit KI bewerten und erklären* ist **KI um eine Einschätzung bitten**, im Rumpf nach *Untersuchen*. Die Antwort ist ein geschlossenes Panel,
  dessen Kopfzeile das Risiko in Worten, die Einordnung der KI und den Anbieter nennt („not DENIS's own severity“). Darin: ihre
  kurze Begründung, was sie zu prüfen vorschlägt, und *Eine Frage zu dieser Meldung stellen…* für die Nachfrage. Das eigene
  „Was das bedeutet“ und „Wenn ignoriert“ der KI werden nicht mehr angezeigt, weil die Orientierung oben beides in den geprüften Worten von DENIS sagt;
  die API (`POST /api/ai/assess`) liefert weiterhin `meaning` und `consequences`. Die Antwort wird nicht mit der Warnung gespeichert.
* Die Zeile in der Warnungsliste behält ihren Knopf Bestätigen und die Grundauswahl.

## Details aus der Konsole

Erklärungen, die früher auf den Konsolenbildschirmen standen. Die Konsole zeigt eine kurze Fassung hinter dem kleinen (i)-Knopf nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* An (empfohlen): Routinedinge wie eine neue Adresse eines Anbieters, den ein Gerät schon nutzt, werden als leise Ereignisse gespeichert, in der täglichen Zusammenfassung gezählt und nie gesendet, statt Warnungen zu werden. Nichts wird gelöscht, und riskante Ereignisse (Treffer in Bedrohungslisten, Rogue-DHCP, Portscans, industrielle Schreibbefehle und dergleichen) werden nie ruhig gehalten. Aus: Jedes Ereignis wird wie bisher als Warnung ausgelöst.
* Standardmäßig aus. Wenn an, wird eine unbestätigte niedrige Warnung, die die gewählte Zahl von Tagen lang nicht wieder aufgetreten ist (gleiches Gerät, gleiche Art, gleicher Anbieter), vom System bestätigt, in ihrem Verlauf als automatisch geschlossen vermerkt und kann rückgängig gemacht werden. Mittlere und hohe Warnungen, riskante Arten und Warnungen in einem offenen Vorfall werden nie auf diese Weise geschlossen.

<!-- source-sha256: f6859243ad444a968c09384459d6ab71ac66becf8ac7772d1aaa06535f820140 -->
