# Daten exportieren: OpenObserve, SIEM (Syslog) und Elasticsearch/OpenSearch

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/export.md).*

DENIS kann seine Daten an [OpenObserve](https://openobserve.ai) schicken, sodass ein Kunde, der es schon betreibt (für
Protokolle, Ausgaben von Deep Packet Inspection usw.), Netzwerkinventar, Warnungen und Trends in derselben Konsole sehen kann.

## Einschalten

```bash
export DENIS_OPENOBSERVE_USER='root@example.com'
export DENIS_OPENOBSERVE_PASSWORD='…'          # environment only, never a command-line flag
denis run --openobserve-url https://openobserve.example.com
```

| Option | Standard | Bedeutung |
|---|---|---|
| `--openobserve-url` / `DENIS_OPENOBSERVE_URL` | aus | nur die Serveradresse (kein Pfad, Benutzername oder Query) |
| `--openobserve-org` / `DENIS_OPENOBSERVE_ORG` | `default` | Organisation |
| `--openobserve-prefix` | `denis` | Präfix der Stream-Namen |
| `--openobserve-interval` | `15` | Sekunden zwischen den Exportzyklen (5–3600) |

Legen Sie bei systemd die beiden Zugangsdaten in eine `EnvironmentFile=`, die nur der Dienstbenutzer lesen kann.

## Was gesendet wird

| Stream | Inhalt | Wann |
|---|---|---|
| `denis_events` | jedes Ereignis und jede Warnung: Art, Schweregrad, Bewertung, Zusammenfassung, Details sowie Name/IP/MAC des Geräts | sobald sie eintreten |
| `denis_audit` | wer was geändert hat (Anmeldungen, Bearbeitungen, Benutzer- und Token-Verwaltung) | sobald sie eintreten |
| `denis_metrics` | 5-Minuten-Trendwerte: Geräte, online, Bytes ein/aus, Warnungen, je Standort | sobald ein Wert 10 Minuten alt ist |
| `denis_assets` | das Inventar, einschließlich der Felder, die Sie pflegen (Verantwortlicher, Standort, Seriennummer, Kritikalität, Zone, Purdue-Ebene …) | wenn sich ein Gerät ändert, und alle 6 Stunden ein vollständiger Stand |

Zeitstempel stehen in `_timestamp` (Mikrosekunden), dem Feld, nach dem OpenObserve indiziert. Bereits vorhandene Historie
wird beim ersten Einschalten des Exports gesendet.

Demodaten (*Demodaten laden*, Einstellungen → Daten) sind fiktiv und werden nie exportiert: weder ihre Warnungen noch ihre
Geräte noch die Trendwerte ihrer Standorte (4.9.0; durch prozessinterne Tests verifiziert).

**Höher eingestufte Warnungen (4.9.0).** Wenn DENIS den Schweregrad einer schon exportierten Warnung anhebt (die
Tunnelregel, siehe [Erkennungsregeln](detection-rules.md)), sendet es ein weiteres Dokument an `denis_events`:
dieselbe `id`, die neue `severity` und `score`, die Details mit dem hinzugefügten Grund und zwei hinzugefügte Felder,
`"update": "raised"` und `raised_at` (wann sie angehoben wurde, Unix-Sekunden). `_timestamp` bleibt die eigene Zeit der
Warnung. Behalten Sie je `id` das neueste Dokument, um Ihre Kopie zu berichtigen (mindestens einmal, wie alles hier: selten
kommt dieselbe Aktualisierung zweimal an). Eine Warnung, die vor ihrem Export angehoben wurde, wird einmal exportiert, schon
angehoben, ohne diese Felder (durch prozessinterne Tests gegen einen simulierten Endpunkt verifiziert).

## Verhalten, auf das Sie sich verlassen können

* **DENIS wartet nie auf OpenObserve.** Erkennung und Oberfläche bleiben von einem langsamen oder toten Server unberührt;
  der Exporter holt später von seiner gespeicherten Position aus auf (in der Datenbank gehalten, sodass Neustarts fortsetzen).
* **Mindestens einmal.** Nach einem Absturz kann ein Stapel zweimal ankommen. Ereignisse und Audit-Einträge tragen ihre
  `id`; entfernen Sie Duplikate danach, falls das für Ihre Dashboards wichtig ist.
* **Nur ein bestätigter Stapel zählt** (4.11.0): Wenn die Antwort nicht sagt, wie viele Dokumente gespeichert und wie
  viele abgelehnt wurden (sie wurde abgeschnitten, oder ein Proxy antwortete mit einer eigenen Seite), wird der Export
  als fehlerhaft angezeigt und derselbe Stapel erneut gesendet.
* **Der Zustand ist sichtbar**: Die Kopfzeile zeigt `export ok 12s ago` oder `FAILING` mit dem Grund darunter.
* Dokumente, die OpenObserve ablehnt (zum Beispiel ein Feld, dessen Typ mit einem früheren Schema kollidiert), werden
  protokolliert und übersprungen statt ewig wiederholt.
* Trendwerte, die einen Master *verspätet* von einem Agenten erreichen (älter als der neueste schon exportierte Wert),
  werden nicht exportiert.

## Sicherheit

* Zugangsdaten werden als HTTP-Basic-Authentifizierung übertragen und nie protokolliert oder angezeigt. Verwenden Sie
  **https://**; DENIS protokolliert eine Warnung, wenn Sie unverschlüsseltes `http://` zu einem anderen Rechner verwenden.
* Verwenden Sie einen eigenen OpenObserve-Benutzer, der nur in diese Streams schreiben darf.
* Das Audit-Protokoll enthält Benutzernamen und die Details von Änderungen; behandeln Sie das Ziel als sensibel.

## Nicht verifiziert

Der Exporter ist gegen einen simulierten OpenObserve-Endpunkt getestet (Pfade, Authentifizierung, Stapelbildung, Wiederholung,
Fortsetzen). Er wurde **noch nicht gegen einen echten OpenObserve-Server ausprobiert**: Tun Sie das, bevor Sie ihn zusagen.

---

# SIEM-Export (Syslog: CEF, LEEF oder JSON)

*Damit werden die eigenen Ereignisse von DENIS hinausgesendet. Die andere Richtung, DENIS empfängt die Protokollzeilen Ihrer Geräte, ist der [Syslog-Empfang](syslog-input.md).*

Vollständig in der Konsole konfigurierbar — **Einstellungen → Integrationen → SIEM / Protokollexport** —, ohne Neustart:
Schalten Sie ihn ein, wählen Sie ein Format und eine Übertragung, wählen Sie die zu sendenden Streams und prüfen Sie ein Ziel
mit **Testnachricht senden**, bevor Sie speichern.

* **Format**: **CEF** (ArcSight; Splunk, QRadar, Wazuh, Microsoft Sentinel, Graylog und andere lesen es nativ), **LEEF** (das
  eigene Format von IBM QRadar) oder schlichtes **JSON** (ein Objekt je Nachricht, für alles andere — ein eigener Sammler, …).
  Alle drei teilen denselben RFC-5424-Syslog-Umschlag; nur der Inhalt unterscheidet sich. Für Elasticsearch/OpenSearch
  verwenden Sie die Übertragung **Elasticsearch (Bulk API)** unten, statt JSON durch einen Syslog-Sammler zu leiten.
* **Übertragung**: **UDP** (ein Datagramm je Nachricht, abgeschickt und vergessen), **TCP** (durch Zeilenumbrüche getrennt, nach einem Fehler wiederholt, sodass der Rückstand in Reihenfolge ankommt) oder **TLS** (TCP in Verschlüsselung gehüllt — die übliche Wahl, sobald etwas anderes als ein vertrauenswürdiges LAN oder ein VPN durchquert wird). DENIS prüft das Zertifikat des Sammlers gegen seine eingebaute Liste öffentlicher Zertifizierungsstellen, nicht gegen die Liste des Betriebssystems. Für einen Sammler mit einem Zertifikat **Ihrer eigenen Zertifizierungsstelle** oder einem selbstsignierten fügen Sie dieses Zertifikat (PEM) in die Einstellungen ein (seit 4.10.1): Dann wird nur diesem vertraut, und der Name im Zertifikat wird weiterhin geprüft. Gar nicht zu prüfen ist der letzte Ausweg, eine ausdrückliche Abwahl. Beides gilt nur für Syslog über TLS: Das Zertifikat von Elasticsearch wird immer geprüft.
* **Die Länge vor jeder Nachricht senden** (4.10.1, TCP und TLS): Octet Counting, die Rahmung, die RFC 5425 über TLS
  verlangt. Standardmäßig aus, sodass ein bestehender Kollektor bekommt, was er vorher bekam. Schalten Sie es für
  einen Kollektor ein, der über TLS Nachrichten ablehnt, die mit einem Zeilenvorschub enden, zum Beispiel den
  [Syslog-Empfang](syslog-input.md) eines anderen DENIS.
* **Streams**, jeder unabhängig ein oder aus:
  * **Ereignisse und Warnungen** — alles, was der Detektor ausgelöst hat (dasselbe, was jede DENIS-Version vor dieser
    gesendet hat); Ereignisse auf Stufe `info` werden als Rauschen für ein SIEM übersprungen.
  * **Befunde** — stehende Schwachstellen (Software am Support-Ende, bekannte ausgenutzte Schwachstellen, riskante
    offene Ports, …). Sie haben keine natürliche Reihenfolge, deshalb wird jeder einmal gesendet, wenn er erstmals
    gesehen wird, und erneut, wenn er verschwindet und später wiederkehrt. Seit 4.10.1 sind es die offenen Befunde der
    Seite Befunde (alle fünf Minuten angesehen): Ein Risiko, das jemand akzeptiert hat, wird nicht gesendet, die
    Befunde zur Kontrollabdeckung schon. Die einzelnen Zeilen eines importierten Schwachstellenscanners werden nicht
    gesendet.
  * **Audit-Protokoll** — wer in der Konsole was geändert hat. Seit 4.10.1 hat jeder Eintrag auch das Feld `detail`:
    die Einzelheiten der Änderung als JSON-Text, höchstens 1.024 Zeichen. Sie können Personen, Geräte und Adressen
    nennen, nie ein Passwort oder einen Schlüssel.
  * **Vorfälle** — ein Datensatz je [Vorfall](incidents.md), der eröffnet, eskaliert, bestätigt, gelöst oder wieder geöffnet
    wird, jeweils mit seinem `status` nach der Änderung (und, wenn gelöst, seiner `disposition`); nie eine Wiederholung für
    jede schon oben über **Ereignisse und Warnungen** gesendete Warnung. Seit 4.4 geht dieser Stream durch dieselbe
    Zustellwarteschlange wie die Benachrichtigungskanäle ([Alarmierung](alerting.md#was-mit-einer-benachrichtigung-geschah)):
    Ein SIEM, das eine Weile ausfällt, bekommt die Datensätze, wenn es zurück ist (bis zu 24 Stunden lang), und ein
    Datensatz, der nicht gesendet werden kann, steht unter *Einstellungen → Benachrichtigungen → Zustellungen*. Die
    Zustellung erfolgt mindestens einmal: Nach einem Absturz zwischen Senden und Vermerken kann ein Datensatz zweimal
    ankommen, entfernen Sie also Duplikate anhand von `incidentId` zusammen mit Aktion und Zeit.

Eine CEF-Nachricht sieht so aus (LEEF und JSON tragen dieselben Felder in ihrem eigenen Format):

```
<163>1 2026-09-20T21:42:48Z denis-host denis - arp_conflict - CEF:0|DENIS|DENIS|1.13.0|arp_conflict|192.0.2.10 claimed by two devices|8|rt=1789940568000 cs1Label=score cs1=85 src=192.0.2.130 smac=02:00:5e:10:00:01 shost=Laptop-42 msg=+60 claims the gateway address; +25 first seen 2 min ago eventId=7
```

* Facility `local4`; Syslog-Schweregrad error / warning / notice für hoch / mittel / niedrig; CEF-Schweregrad 1–10.
* Felder: `src` (IP), `smac`, `shost` (der Name des Geräts), `cs1` Bewertung, `eventId`, `site` (für Agenten), `basis` (drei
  Warnungsarten, 4.10.0), `msg` die Gründe hinter der Bewertung oder, bei einem Befund, was zu tun ist, `rt`/`devTime` der
  Ereigniszeitpunkt.
* Wie beim OpenObserve-Export läuft jeder Stream von seiner eigenen gespeicherten Position in der Datenbank aus, sodass ein
  totes SIEM die Erkennung nie beeinträchtigt, und die Zustellung erfolgt mindestens einmal (entfernen Sie Duplikate bei
  Ereignissen anhand von `eventId`).
* **Worauf eine Warnung beruht (4.10.0):** Eine Warnung von `remote_access_tool`, `vpn_tunnel_start` oder
  `ot_remote_access_path` trägt `basis=<value>` (JSON: `"basis"`; ECS: `labels.basis`) mit einem von `content`,
  `content_best_guess`, `name`, `protocol_number` oder `port`. `port` ist eine Vermutung: Nur die Portnummer wurde gesehen.
  `content_best_guess` ist ein Treffer mit einer Signatur, die eine beste Vermutung ist und an echtem Verkehr noch nicht
  geprüft wurde. Dieselben Wörter stehen in der Zusammenfassung, zum Beispiel „(Port-Schätzung, Inhalt nicht gesehen)“. Eine
  vor 4.10.0 geschriebene Warnung hat kein `basis`. `basis` ist kein Feld des CEF-Wörterbuchs; ein SIEM, das CEF streng
  liest, behält es als Erweiterung. Die anderen Warnungsarten tragen es nicht.
* Die Warnungen der Demodaten werden nie gesendet (4.9.0).
* **Höher eingestufte Warnungen (4.9.0):** Eine zuvor gesendete und seither höher eingestufte Warnung wird noch einmal als
  Aktualisierungsdatensatz gesendet: dieselbe `eventId`, der neue Schweregrad und die neue Bewertung (`cs1`), die Gründe mit
  der hinzugefügten Zeile und das hinzugefügte Feld `update=raised` (JSON: `"update": "raised"`; ECS: `labels.update`).
  Ersetzen Sie Ihre Kopie durch den Datensatz, der die Markierung trägt. Eine Warnung, die vor dem Senden höher eingestuft
  wurde, geht einmal hinaus, schon höher eingestuft, ohne die Markierung (durch prozessinterne Tests mit einem UDP-Empfänger
  verifiziert). Die Aktualisierungsdatensätze folgen dem Ereignis-Stream: Sie werden nur gesendet, solange er an ist.
* LEEF führt den Satz des Eintrags als `summary` mit und nennt sein Zeitformat als `devTimeFormat` (4.10.1).
* Text aus dem Netzwerk (Gerätenamen, Hostnamen) wird maskiert, sodass er in keinem der drei Formate ein CEF-/LEEF-Feld oder
  einen zusätzlichen Datensatz fälschen kann.
* Der Zustand erscheint in der Kopfzeile (`syslog ok …` / `FAILING`). Seit 4.5 zeigt ein fehlschlagendes Ziel `FAILING` mit
  dem Fehler (eine abgelehnte Verbindung, ein abgelaufenes Zertifikat) und behält den Zeitpunkt des letzten Erfolgs; zuvor
  sagte die Zeile weiter `ok` mit immer älterer Zeit. Die Zahl der gesendeten Datensätze gilt seit dem Start von DENIS.
* Beim ersten Einschalten des Exports beginnt jeder Stream am Anfang des Gespeicherten: Die gesamte Ereignishistorie und das
  Audit-Protokoll werden gesendet, bis zu 20.000 Datensätze alle 15 Sekunden (dokumentiert; eine Wahl „ab jetzt beginnen“
  wird nicht angeboten).
* Von einer älteren Version gespeicherte Einstellungen, die eine neuere nicht mehr akzeptiert (eine verschärfte Regel), lassen
  den Export wie konfiguriert weiterlaufen: Die Einstellungsseite nennt, was nicht stimmt (`invalid` in `GET /api/siem`),
  und die Kopfzeile zeigt `FAILING` mit *The saved SIEM export settings are not valid any more*, bis sie korrigiert und
  gespeichert sind. Vor 4.5 schalteten solche Einstellungen den Export wortlos ab.
* Auf einem HA-Paar exportiert nur der Leader (4.5): Ein Knoten, der seine Lease verloren hat, sendet nichts und bewegt keine
  Position.
* **Testnachricht senden** über UDP kann nur *sent* sagen: UDP hat keine Antwort, sodass ein geschlossener Port oder ein
  Sammler, der die Nachricht verwirft, gleich aussieht (`unconfirmed: true` in der Antwort).

## Das alte Flag `--syslog`

```bash
denis run --syslog udp://siem.example.com:514        # or tcp://…:6514, or tls://…:6514
```

Funktioniert weiterhin, für eine Installation ohne Bildschirm oder ein Skript zur Konfigurationsverwaltung: CEF, nur der
Ereignis-Stream, genau wie zuvor. Es **befüllt** nur die eigene Einstellung der Konsole, einmal, beim ersten Mal, wenn dort
noch nichts gespeichert wurde — danach ist Einstellungen → Integrationen → SIEM / Protokollexport maßgeblich, und das Flag
wird bei jedem späteren Start ignoriert.

---

# Export nach Elasticsearch / OpenSearch (ECS über die Bulk API)

Dieselbe Seite **Einstellungen → Integrationen → SIEM / Protokollexport**, Übertragung **Elasticsearch (Bulk API)**:
Dokumente gehen über `POST .../_bulk` direkt in einen Index oder Data Stream, geformt als
[Elastic Common Schema](https://www.elastic.co/guide/en/ecs/current/index.html) — kein Logstash oder Filebeat dazwischen und
kein Syslog-Umschlag. Die Wahl dieser Übertragung schaltet das Format automatisch auf `ecs`; es ist das einzige Format, das
diese Übertragung akzeptiert.

* **Elastic-URL**: die vollständige Basisadresse, z. B. `https://es.example.com:9200`. Muss `https://` sein (oder eine
  Loopback-Adresse, zum lokalen Testen). Ein Benutzername und Passwort in der URL (`https://user:pass@…`) werden seit 4.5
  abgelehnt: Sie würden im Klartext gespeichert und angezeigt; verwenden Sie einen API-Schlüssel. Eine zuvor gespeicherte wird
  nie zurückgezeigt.
* **Index oder Data Stream**: wohin die Dokumente geschrieben werden, z. B. `denis-events`.
* **API-Schlüssel** (optional): wird als `Authorization: ApiKey <key>` gesendet. Wie jedes andere Geheimnis in DENIS zeigt
  die Konsole ihn Ihnen nie wieder; erneutes Speichern des Formulars ohne erneute Eingabe behält den gespeicherten, und ein
  ausdrücklich leeres Feld löscht ihn. Seit 4.5 wird er versiegelt in einer eigenen Zeile (`siem.api_key`) wie die anderen
  Integrationsgeheimnisse gespeichert, steht also nicht in einem Backup: Geben Sie ihn nach einer Wiederherstellung erneut
  ein (der Wiederherstellungshinweis nennt ihn). Ein Schlüssel, den eine ältere Version in den Exporteinstellungen hielt,
  wird beim ersten Start dorthin verschoben.
* **Streams** (Ereignisse/Befunde/Audit/Vorfälle) funktionieren genau wie bei Syslog, unabhängig schaltbar, dieselbe
  cursorbasierte Zustellung mindestens einmal, dieselbe Zustandszeile in der Kopfzeile.

Die ECS-Feldgruppen eines Dokuments: `event.*` (kind, action, reason, severity 0–3, risk_score), `source.ip`/`mac`,
`host.name`, `observer.*` (DENIS selbst, dazu `observer.name` für den meldenden Agenten/Standort), `user.name` und `labels.*`
für alles andere, das DENIS führt und das kein eigenes ECS-Feld hat (`eventId`, `assetId`, …) — ECS' eigener Platz für
freie Erweiterungsdaten, statt neue Feldgruppen auf oberster Ebene zu erfinden.

```json
{"@timestamp":"2026-09-20T21:42:48Z","ecs":{"version":"8.11"},"event":{"kind":"event","category":["network"],"action":"arp_conflict","reason":"192.0.2.10 claimed by two devices","severity":3,"risk_score":85},"message":"192.0.2.10 claimed by two devices","source":{"ip":"192.0.2.130","mac":"02:00:5e:10:00:01"},"host":{"name":"Laptop-42"},"observer":{"product":"DENIS","vendor":"DENIS","type":"network-monitor","version":"2.9.0","hostname":"denis-host"},"labels":{"eventId":"7"}}
```

Die Antwort der Bulk API wird für jedes Dokument gelesen (4.10.1; vorher zählte eine mit 200 beantwortete Anfrage als
zugestellt, was auch immer aus ihren Dokumenten wurde). Ein Dokument, das Elasticsearch um seiner selbst willen
ablehnt (400, zum Beispiel ein Feld, das nicht zum Index-Mapping passt), wird übersprungen, mit dem Grund in das Log
von DENIS geschrieben und in der Zustandszeile des Exports gezählt (`refused` in der API). Wurden einige Dokumente aus
einem anderen Grund nicht angenommen (429 überlastet, 401, 403, 5xx), wurde jedes Dokument abgelehnt oder ist die
Antwort keine der Bulk API, zeigt der Export einen Fehler und nichts wird übersprungen: Die Dokumente werden erneut
gesendet. Jedes hat eine aus seinem eigenen Inhalt gebildete ID (`create` mit `_id`), sodass eines, das schon
angekommen war, in einem Index nicht zweimal gespeichert wird. Die ID eines Befunds wird aus dem Befund und dem
Zeitpunkt gebildet, an dem er geöffnet wurde (4.11.0), sodass ein später erneut gesendeter dasselbe Dokument ist.
Befunde und Vorfälle gehen in Anfragen mit höchstens 500 Dokumenten, und was eine Anfrage zugestellt hat, wird nicht
erneut gesendet, wenn die nächste fehlschlägt. Die Zahl der Antworten muss der Zahl der gesendeten Dokumente
entsprechen. In einem Data Stream gilt das innerhalb seines
aktuellen Backing-Index. Der API-Schlüssel braucht das Privileg `create_doc` für den Index.

## Details aus der Konsole

Erklärungen, die früher auf den Bildschirmen der Konsole gedruckt waren. Die Konsole zeigt eine Kurzfassung hinter der
kleinen Schaltfläche (i) nach der Beschriftung, die sie erklärt; „Mehr in der Dokumentation“ darin führt hierher.

* Ein Bericht ist eine Momentaufnahme Ihres Netzwerks: Geräte, Befunde, akzeptierte Risiken, Warnungen, Trends, die
  Compliance-Übersicht und, seit 4.8.0, der Abschnitt KI-Nutzung (siehe
  [KI-Sichtbarkeit](ai-visibility.md#in-einem-gespeicherten-bericht)). Berichte werden hier auf dem DENIS-Server aufbewahrt,
  sodass Sie den vom letzten Monat erneut öffnen, herunterladen oder drucken können, für einen Prüfer oder einen Kunden.

<!-- source-sha256: cfb4127cb448c39a55c023fe2823cada75356f0cf5bd72ea4e5c45e590580cef -->
