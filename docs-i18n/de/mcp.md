# KI-Assistenten (MCP) (Experimentell)

*Hinweis: Dies ist eine maschinelle Übersetzung, die nicht von einem Muttersprachler geprüft wurde. Maßgeblich ist die [englische Seite](../../docs/mcp.md).*

DENIS 4.8.0 kann einen KI-Assistenten die Daten Ihres Netzwerks über das Model Context Protocol (MCP) **lesen** lassen: welche
ernsten Vorfälle offen sind, was über ein Gerät bekannt ist, die Warnungen der letzten Stunde, die Lücken in der Abdeckung. Der
Assistent fragt; DENIS antwortet aus seinen eigenen Daten, als ein API-Token, das lesen und nichts anderes kann.

Es ist **Experimentell** und **standardmäßig aus**: Ein Administrator der gesamten Installation schaltet es je Installation (je
Kunde auf einer Installation mit mehreren Kunden) mit einer eingetippten Phrase und dem Passwort ein. Es ist eine Art zu lesen,
keine Funktion zur Erkennung oder Reaktion: Nichts, was ein Assistent fragt, kann etwas in DENIS oder im Netzwerk ändern, und die
Konsole bleibt der maßgebliche Ort.

**Nicht dasselbe wie die eigenen KI-Funktionen von DENIS.** Mit „KI-Funktionen aktivieren“ (Einstellungen, KI-Funktionen) ruft
DENIS einen Anbieter mit Ihrem Schlüssel auf, um eine Warnung oder einen Vorfall zu erklären. MCP ist die andere Richtung: Ein
Assistent, den Sie betreiben, fragt DENIS, und DENIS ruft niemanden auf. Die beiden haben getrennte Schalter auf getrennten Karten
von Einstellungen, KI-Funktionen; „KI-Funktionen aktivieren“ schaltet MCP nie ein oder aus, und MCP braucht keinen KI-Anbieter in
DENIS.

## Was Ihre Installation verlässt

> Was ein Werkzeug zurückgibt, sendet Ihr Assistent an seinen Anbieter, der in einem anderen Land sein und es nach seinen eigenen
> Bedingungen aufbewahren kann. DENIS selbst sendet es nirgendwohin, kann es nicht zurückholen und sieht nicht, was der Assistent
> damit tut. Ob das in Ihrer Organisation erlaubt ist, entscheiden Sie.

Die Konsole zeigt diesen Hinweis und ein Beispiel der Felder, die jedes Werkzeug zurückgeben kann, bevor der Schalter eingeschaltet
wird (**Einstellungen, KI-Funktionen, Assistenten, die DENIS lesen (MCP)**). Kurz gesagt:

* **Von DENIS geschrieben** (typisiert): IDs, Zeiten, Schweregrade, Zustände, Anzahlen, Bewertungen, Adressen (erneut als IP- oder
  MAC-Adresse gelesen, verworfen, wenn sie keine sind), der Standort jeder Zeile (`local` oder die ID des Standorts).
* **Vom Netzwerk oder von einer Person geschrieben** (beobachteter Text, immer unter `observed`): Gerätenamen, Hersteller,
  Vermutungen zum Betriebssystem, Port- und Switchnamen, Gegenstellen, Titel und Zusammenfassungen von Warnungen, Notizen im
  Zustand, Tags, Orte, der Anzeigename der Konsole. Jeder Wert wird bereinigt (unsichtbare und Steuerzeichen entfernt, Geheimnisse
  durch `[redacted]` ersetzt, auf 128 Zeichen gekürzt); ein Wert, der wie eine Anweisung aussieht, wird durch
  `[hidden: this text looked like an instruction]` ersetzt und die Zeile mit `suspicious: true` markiert. Bei einem langen Text
  (eine Warnungszusammenfassung, eine Faktorenzeile) zählen die Wörter `http`, `json` und `previous` und die Zeichen `<` und `>`
  allein nicht, weil solche Texte sie als Daten enthalten; ein Link (`://`), ein Markdown-Link und die Turn-Marken von
  Chat-Vorlagen (`<|`, `</`) zählen weiterhin (durch Tests verifiziert).
* **Nie**: Passwörter, Token, Schlüssel, Sitzungen, Lizenzschlüssel, gespeicherte Einstellungen, Verantwortliche, Abteilungen, die
  Notizen eines Geräts, Preise, E-Mail-Adressen, die Benutzernamen von Personen (wer ein Gerät angelegt oder bearbeitet, eine
  Warnung oder einen Vorfall bestätigt oder geschlossen, eine Reaktion gestartet oder aufgehoben, über einen Vorschlag entschieden
  hat) und warum, was eine Bearbeitung geändert hat (die alten und neuen Werte), Konversationen zwischen Geräten, Verzeichnisnamen,
  Fehlertexte, Dateipfade.
* **Der Verlauf eines Geräts** (`device_history`): Jeder Satz der Zeitachse gibt nur die für ihn in `docs/mcp-tools.json`
  aufgeführten Stellen durch (IDs, Arten, Zustandswörter, VLANs, Adressen und die beobachteten Namen von Switches, Ports,
  Gegenstellen, Warnungen und Geräten). Jede andere Stelle bleibt leer, zum Beispiel „Incident #12 resolved by {actor}“ oder
  „{user} changed {changes}“; ein Satz, der nicht aufgeführt ist, gibt keine Stelle durch (durch Tests verifiziert).

Die genaue Liste je Werkzeug ist `docs/mcp-tools.json` (aus dem Programm erzeugt, dokumentiert).

## Ein- und Ausschalten

1. **Einstellungen, KI-Funktionen, Assistenten, die DENIS lesen (MCP)**: einschalten. Der Dialog zeigt den Hinweis oben und das
   Beispiel und bittet Sie, die Phrase `tool results leave this installation` und Ihr Passwort einzugeben. Ein Konto, das sich nur
   mit Single Sign-on oder einem Passkey anmeldet, bestätigt stattdessen mit einer Anmeldung aus den letzten zehn Minuten. Nur ein
   Administrator der gesamten Installation kann das tun (kein auf einige Standorte beschränkter Administrator, kein Token, kein
   MSP).
2. Erstellen Sie ein Token für den Assistenten (unten).
3. Verbinden Sie den Assistenten (unten).

Das Ausschalten braucht kein Passwort, von derselben Karte oder mit `POST /api/mcp/disable`; auch ein MSP-Techniker mit der Stufe
Admin darf ausschalten, nie einschalten. Solange es aus ist, antwortet `POST /api/mcp` mit `404 {"code": "mcp_off"}`, bevor es die
Anfrage liest, und kein Werkzeug läuft. Beide Änderungen stehen im Audit-Protokoll (`mcp.settings.updated`, `mcp.disabled`).
Solange es ein ist, zeigt Zustand den Hinweis „Assistenten können DENIS über MCP lesen (Experimentell)“.

## Das Token für einen Assistenten

**Benutzer, API-Token**, ein neues Token, bei dem der Bereich **mcp** angehakt ist und sonst nichts:

* `mcp:read` **allein**: Das Token kann `POST /api/mcp` und keine andere Route der API aufrufen. DENIS lehnt ein Token ab, das
  daneben einen anderen Bereich nennt (`400 token_scopes`, `mcp_alone`).
* **Betrachter**: Die Rolle ergibt sich aus der Liste; ein Token über Betrachter kann MCP nicht nutzen.
* **Höchstens 90 Tage**: Eine längere Laufzeit wird abgelehnt (`400 token_lifetime`, `mcp_max_days`). Wechseln Sie es für eine
  längere Nutzung; der Wechsel behält die Bezeichnung und die Standorte.
* **Als Konto handeln, das auf die Standorte beschränkt ist, die der Assistent sehen soll**: Das Token liest Zeile für Zeile, was
  dieses Konto liest; ein Gerät eines anderen Standorts wird nicht angezeigt, auch nicht anhand seiner genauen ID.

Eine Sitzung, ein Alt-Token ohne Bereichsliste, der MSP-Verwaltungskanal und jede Administratorroute werden abgelehnt. Das
Widerrufen des Tokens stoppt den Assistenten bei seinem nächsten Aufruf.

## Einen Assistenten verbinden

**Unterstützt in 4.8.0: ein Assistent, der lokale MCP-Server auf Ihrem Computer startet** (Claude Desktop ist der Client, mit dem
dies getestet ist). Er startet die Brücke, die Teil des DENIS-Programms ist:

```
denis mcp --url https://<your console>:8443 --ca <the console's CA file>
```

mit dem Token in der Umgebungsvariablen `DENIS_MCP_TOKEN` (oder in einer mit `--token-file` genannten Datei, die nur Sie lesen
können, `chmod 600`). Das Token ist **nie** ein Argument: Andere auf demselben Computer können Argumente lesen, deshalb lehnt die
Brücke eines ab. `--ca` nennt die Zertifizierungsstelle der Konsole (zum Beispiel die eigene `ca.pem` von DENIS); ohne sie vertraut
die Brücke den in sie eingebauten öffentlichen Stellen, **nicht** dem eigenen Speicher des Computers, eine Firmen-CA muss also mit
`--ca` angegeben werden. Reines `http://` wird nur für eine Konsole auf demselben Computer akzeptiert (`127.0.0.1`, `[::1]` oder
`localhost`, wenn es nur dorthin aufgelöst wird). Die Brücke liest eine Nachricht je Zeile von der Standardeingabe, schreibt jede
Antwort als eine Zeile auf die Standardausgabe, protokolliert auf die Standardfehlerausgabe, öffnet keinen Listener und hält
keinen Zustand.

Für Claude Desktop der Eintrag in seiner MCP-Konfiguration (`claude_desktop_config.json`, `mcpServers`; vom Anbieter
dokumentiert, der Ort der Datei wird in Stufe 0 vor der Version geprüft):

```json
{
  "mcpServers": {
    "denis": {
      "command": "/usr/local/bin/denis",
      "args": ["mcp", "--url", "https://denis.example.com:8443", "--ca", "/path/to/ca.pem"],
      "env": { "DENIS_MCP_TOKEN": "dnt_..." }
    }
  }
}
```

Die Konfigurationsdatei enthält dann das Token: Halten Sie sie nur für Sie lesbar oder verwenden Sie `--token-file`.

**Nicht unterstützt in 4.8.0: Assistenten, die in der Cloud eines Anbieters laufen** (ChatGPT, per URL hinzugefügte Connectoren).
Sie bräuchten die aus dem Internet erreichbare Konsole und einen Anmeldeablauf (OAuth), den DENIS nicht anbietet; eine spätere
Version entscheidet. Direktes HTTP von einem anderen Programm zu `POST /api/mcp` funktioniert (die Brücke nutzt es), ist aber kein
dokumentierter Weg hinein.

## Die Werkzeuge

Fünfzehn nur lesende Werkzeuge, jedes ein bestehendes `GET` der [API](api.md), als das Token ausgeführt und auf eine
Feld-Erlaubnisliste gekürzt. Kein Werkzeug schreibt, handelt, exportiert oder liest zwei Routen.

<!-- mcp-tools:begin (generated from src/mcp/tools.rs) -->
| Werkzeug | Was es ist | Liest (eine Route) | Argumente | Eine Frage, die es beantwortet |
|---|---|---|---|---|
| `denis_overview` | DENIS-Überblick | `GET /api/status` | keine | Läuft DENIS, und wie viel wartet auf jemanden? |
| `health_notes` | Zustandshinweise | `GET /api/system` | keine | Stimmt mit DENIS selbst etwas nicht? |
| `list_devices` | Geräte | `GET /api/assets` | `site`, `type`, `q`, `seen_since`, `management`, `limit`, `cursor` | Welche Geräte sind im Netzwerk, und welche waren diese Woche neu? |
| `get_device` | Ein Gerät | `GET /api/assets/{id}` | `id` | Was ist über dieses Gerät bekannt, und wann wurde es zuletzt gesehen? |
| `device_context` | Warum ein Gerät wichtig ist | `GET /api/assets/{id}/context` | `id` | Warum ist dieses Gerät wichtig, und was ist bekanntermaßen daran nicht in Ordnung? |
| `device_history` | Der Verlauf eines Geräts | `GET /api/assets/{id}/timeline` | `id`, `from`, `to`, `kinds`, `limit`, `cursor` | Was ist mit diesem Gerät passiert, und wann? |
| `device_locations` | Wo ein Gerät angeschlossen ist | `GET /api/assets/{id}/locations` | `id` | Wo ist dieses Gerät angeschlossen? |
| `lookup_address` | Wer eine Adresse hatte | `GET /api/lookup/address` | `ip`, `at` | Welches Gerät hatte zu diesem Zeitpunkt diese Adresse? |
| `list_alerts` | Warnungen | `GET /api/alerts` | `since`, `until`, `device_id`, `unacknowledged`, `kind`, `limit`, `cursor` | Welche Warnungen kamen seit gestern, und welche sind noch offen? |
| `alert_context` | Rund um eine Warnung | `GET /api/events/{id}/investigate` | `id`, `window` | Was ist auf diesem Gerät rund um diese Warnung sonst noch passiert? |
| `list_incidents` | Vorfälle | `GET /api/incidents` | `status`, `priority`, `since`, `site`, `limit`, `cursor` | Welche ernsten Vorfälle sind seit gestern offen? |
| `get_incident` | Ein Vorfall | `GET /api/incidents/{id}` | `id` | Was steckt in diesem Vorfall, und was würde sein Lösen schließen? |
| `coverage_summary` | Abdeckung durch Sicherheitswerkzeuge | `GET /api/coverage` | `control`, `state`, `site`, `criticality`, `limit`, `cursor` | Welche kritischen Geräte haben kein EDR oder werden nicht gescannt? |
| `list_exposures` | Größte Risiken heute | `GET /api/exposures` | `limit`, `cursor` | Welche Geräte sollte man heute zuerst ansehen? |
| `planned_device_counts` | Geplante Geräte | `GET /api/planned-devices/counts` | keine | Wie weit ist der Plan der Geräte? |
<!-- mcp-tools:end -->

Jede Antwort ist ein Umschlag: `tool`, ein konstanter `notice`, `as_of` (die Zeit des Lesens, UTC), `item` oder
`items`, `rows`, `total`, wo das Lesen es kennt, `truncated`, `next_cursor`, `suspicious` und `console_path` (wo der
Datensatz in der Konsole liegt). Eine Seite hat standardmäßig 25 Zeilen und höchstens 100; ein Ergebnis ist höchstens
32 KiB groß (die ganze Antwort, die es zweimal trägt, 80 KiB). Eine Seite, die eine Grenze überschreiten würde, endet
bei der letzten passenden Zeile und sagt `truncated: true` mit einem Cursor für die nächste Seite; Zeilen werden nie
still weggelassen. `list_alerts` blättert nach Zeit und ID (das `before_id` der Route, 4.9.0), geht also durch eine
Sekunde mit mehr als 1.000 Warnungen weiter; `truncated: true` ohne Cursor bleibt für den Fall, dass ein Lesen von der
Route selbst abgeschnitten wird (schränken Sie die Frage mit `since`, `until`, `kind` oder `device_id` ein). Ein Text
mit mehr als 128 Zeichen wird gekürzt und endet mit `…`; seine Zeile trägt dann `shortened: true`. Ein Cursor ist an
sein Werkzeug, seine Argumente und sein Token gebunden und läuft ab, wenn DENIS neu startet oder das
Paar umschaltet („Neu beginnen“).

## Was nie verfügbar ist

Kein Schreiben jeglicher Art (nicht einmal das Bestätigen einer Warnung), keine Aktion, Durchsetzung, Freigabe, Aufhebung,
Portänderung oder Sperre, keine Autopilot-Entscheidung, keine Einstellungen, Benutzer oder Token, kein Audit-Protokoll und kein
Aufrufprotokoll, keine Exporte, Backups, Berichte oder Metriken, keine gespeicherte Konfigurationsdatei und keine
Liste davon, nichts auf Paketebene und keine Verbindungsdatensätze, keine
KI-Routen, keine eigenen Ansichten einer Person, nichts über Kunden hinweg, nichts, das eine Adresse abruft oder irgendetwas
irgendwohin sendet.

## Grenzen und Codes

* **Je Token**: Ein Werkzeugaufruf zählt 5 im API-Fenster des Tokens von 300 je Minute (also höchstens 60 Werkzeugaufrufe je
  Minute, und die anderen Anfragen des Tokens teilen sich dasselbe Budget). Darüber: `429 rate_limited`. Ein als beschäftigt
  abgelehnter Aufruf (unten) zählt trotzdem.
* **Je Prozess**: Höchstens 4 Werkzeugaufrufe laufen im ganzen Programm gleichzeitig, 8 warten, der nächste ist `503 mcp_busy`.
  Die Grenze wird von jedem Kunden einer Installation mit mehreren Kunden geteilt; ein Kunde kann höchstens 2 der 4 laufenden
  Plätze belegen.
* **Zeit**: Ein Werkzeugaufruf endet nach 10 Sekunden mit `mcp_timeout`.
* **Herkunft**: Eine Anfrage mit einem Header `Origin`, der nicht der der Konsole ist (`localhost`, `127.0.0.1`, `[::1]`, die mit
  `--allowed-host` oder `--public-url` angegebenen Namen, der registrierte Name eines Kunden), ist `403 mcp_origin`. Das lehnt
  Posts von anderen Websites ab; es kann keine Seite aufhalten, auf deren Namen die Konsole antworten soll (DNS-Rebinding). Die
  Abwehr gegen eine Webseite ist das Token, das eine Seite weder erfahren noch anhängen kann.

| Code | Wo | Bedeutung |
|---|---|---|
| `mcp_off` | 404 | MCP ist ausgeschaltet. |
| `unauthenticated` | 401 | Kein Token oder ein falsches, abgelaufenes oder widerrufenes. |
| `mcp_token_only` | 403 | Eine Sitzung, ein Operator oder der MSP-Kanal: nur ein für MCP erstelltes Token. |
| `mcp_token_rules` | 403 | Das Token ist nicht `mcp:read` allein, Betrachter, innerhalb von 90 Tagen ablaufend. |
| `token_scope` | 403 | Ein Token mit Geltungsbereich ohne den Bereich `mcp`. |
| `mcp_origin` | 403 | Ein `Origin`, der nicht der der Konsole ist. |
| `rate_limited` | 429 | Das Budget des Tokens für diese Minute ist aufgebraucht. |
| `mcp_busy` | 503 | Zu viele Werkzeugaufrufe gleichzeitig in DENIS. |
| `mcp_bad_argument` | Werkzeugfehler | Ein Argument ist unbekannt, vom falschen Typ oder außerhalb seiner Grenzen. |
| `mcp_not_found` | Werkzeugfehler | Kein solcher Datensatz oder keiner, den dieses Token lesen darf. |
| `mcp_too_large` | Werkzeugfehler | Schon eine Zeile überschreitet die Grenze: Verwenden Sie das engere Werkzeug oder einen Filter. |
| `mcp_timeout` | Werkzeugfehler | Das Lesen dauerte länger als 10 Sekunden. |
| `mcp_unavailable` | Werkzeugfehler | Das Lesen ist fehlgeschlagen. |
| `mcp_cursor_invalid`, `mcp_cursor_expired` | Werkzeugfehler | Der Cursor gehört zu einer anderen Frage oder einem anderen Token, oder DENIS wurde neu gestartet: neu beginnen. |
| `mcp_log_unavailable` | Werkzeugfehler | Das Aufrufprotokoll konnte nicht geschrieben werden, deshalb wurde kein Ergebnis gesendet. |

**Metriken** (`/metrics`): `denis_mcp_enabled`, `denis_mcp_calls_total{tool,outcome}`, `denis_mcp_refused_total{code}`,
`denis_mcp_result_bytes_total`, `denis_mcp_truncated_total`, `denis_mcp_suspicious_values_total`, `denis_mcp_in_flight`,
`denis_mcp_log_write_failures_total`.

Protokollfehler tragen die Nummern der Spezifikation mit dem Code von DENIS in `error.data` (`mcp_bad_request`,
`mcp_header_mismatch`, `mcp_unsupported_version`, `mcp_unknown_method`, `mcp_bad_params`).

## Das Protokoll jedes Aufrufs

Jeder Werkzeugaufruf, der ein Werkzeug erreicht hat, ist eine Zeile im **Aufrufprotokoll**, geschrieben, **bevor** die Antwort
gesendet wird: Eine nicht schreibbare Zeile verwirft das Ergebnis, der Assistent erhält `mcp_log_unavailable`, Zustand zeigt eine
Warnung, und das Audit-Protokoll erhält eine Zeile `mcp.log_write_failed` je 5 Minuten. Auch ein Aufruf mit falschem Argument ist
eine Zeile (Ergebnis `mcp_bad_argument`); die Erkennung, die Liste der Werkzeuge und Ablehnungen, bevor ein Werkzeug läuft
(ausgeschaltet, das Token, die Herkunft, die Grenzen), sind keine Zeilen, sondern bleiben, wo sie immer waren (die
Ablehnungszeilen des Audit-Protokolls, die Metriken).

Eine Zeile enthält die Zeit, ID und Bezeichnung des Tokens, das Werkzeug, die **Namen** der Argumente, höchstens 8 numerische IDs
(ein Gerät, eine Warnung, ein Vorfall), Zeilen, Bytes, ob gekürzt wurde, wie viele Werte verborgen wurden, den Ergebniscode, die
Dauer und den Namen des Clients. **Nie** einen zurückgegebenen Wert, einen Suchtext, eine Adresse, einen Cursor, ein Token oder die
Adresse des Aufrufers.

* **Wo**: `<data directory>/tenants/<customer id>/mcp-calls/` (`default` bei einer Installation ohne Kunden; Ordnermodus 700,
  Dateimodus 600), eine Datei je Start von DENIS, je UTC-Tag und je 8 MiB:
  `calls-<day>-<start>-<random>.jsonl`.
* **Nicht in einem Datenbank-Backup.** Nehmen Sie den Ordner in Ihr Datei-Backup auf, wenn Sie ihn über den Computer hinaus
  behalten wollen.
* **Aufbewahrt** standardmäßig 90 Tage (7 bis 730, auf der Karte); über 256 MiB je Kunde gehen die ältesten Dateien zuerst. Jedes
  Löschen ist eine Audit-Zeile `mcp.log_pruned`.
* **Manipulationssicher erkennbar gegen eine Änderung allein an der Datei**: Jede Zeile trägt den Hash der
  vorhergehenden Zeile, und alle 5 Minuten mit Aufrufen erhält das Audit-Protokoll je Token eine Zeile `mcp.calls` mit
  dem Hash der letzten Zeile. **Einstellungen, KI, Assistenten, die DENIS lesen (MCP), Werkzeugaufrufe** listet die
  Dateien, zeigt ihre Zeilen und prüft eine Datei: `ok`, `broken_at` (die erste Zeile, die nicht passt), `no_anchor`
  (noch nennt keine Audit-Zeile sie) oder `cannot_tell` (der andere Computer eines Hochverfügbarkeitspaars hat sie
  geschrieben). Wer sowohl die Dateien als auch die Datenbank ändern kann, kann beides ändern; das Audit-Protokoll an
  ein SIEM zu senden hält die Anker außerhalb des Rechners. Zeilen nach dem neuesten Anker (höchstens 5 Minuten)
  können bis zum nächsten unbemerkt abgeschnitten werden; auch die Zeile, die eine Datei schließt (`mcp.log_closed`,
  geschrieben bei einem gewöhnlichen Stopp oder beim nächsten Start nach einem Absturz), ist ein Anker (4.10.1).
* **Exportieren**: Ein Administrator des Kunden kann eine Datei so, wie sie ist, herunterladen (auditiert als `mcp.log_exported`; kann
  diese Audit-Zeile nicht geschrieben werden, wird der Download abgelehnt, `503 mcp_audit_failed`). Ein MSP-Techniker darf die
  Dateien auflisten und prüfen, ihre Zeilen weder lesen noch exportieren (`403 mcp_remote_never`).

## Verbleibende Risiken (in einfachen Worten)

* **Versteckter Text kann ein Modell irreführen.** Gerätenamen, Banner und Notizen schreibt, wer das Gerät kontrolliert. DENIS
  legt sie unter `observed`, bereinigt sie und verbirgt, was wie eine Anweisung aussieht; das senkt die Wahrscheinlichkeit, dass
  ein Modell verstecktem Text folgt, beseitigt sie aber nicht (beste Vermutung: für diese Werkzeuge nicht gemessen).
* **Andere Werkzeuge im selben Assistenten** können das, was DENIS geantwortet hat, anderswohin senden oder danach handeln. DENIS
  kann sie nicht sehen oder begrenzen; entscheiden Sie, welche Werkzeuge im selben Assistenten neben DENIS stehen.
* **Die Zusammenfassung eines Assistenten ist kein Beleg.** Sie kann falsch, alt oder unvollständig sein; die Antworten sagen,
  wann sie gelesen wurden (`as_of`) und wann sie gekürzt wurden (`truncated`). Prüfen Sie, was zählt, in der Konsole.
* **Ein durchgesickertes Token liest, bis es widerrufen wird oder abläuft** (höchstens 90 Tage), innerhalb seiner Standorte.
  Bewahren Sie es in einer privaten Datei oder in der Konfiguration des Clients auf, nur für Sie lesbar.

## Fehlerbehebung

| Was Sie sehen | Was zu tun ist |
|---|---|
| `mcp_off` | Schalten Sie es unter Einstellungen, KI-Funktionen, Assistenten, die DENIS lesen (MCP) ein. |
| `unauthenticated` | Das Token ist falsch, abgelaufen oder widerrufen: Erstellen Sie ein neues. |
| `mcp_token_rules` / `mcp_token_only` | Verwenden Sie ein Token mit `mcp:read` allein, Betrachter, höchstens 90 Tage. |
| `mcp_log_unavailable` | Der Aufrufordner kann nicht beschrieben werden: freier Speicher, Eigentümer und Modus von `mcp-calls/` (Zustand sagt es). |
| `mcp_busy`, `rate_limited` | Warten Sie einen Moment; ein Assistent, der in einer Schleife fragt, verbraucht die Minute des Tokens. |
| Die Brücke sagt `--url must be ...` | Verwenden Sie `https://` oder `http://127.0.0.1:<port>` für eine Konsole auf demselben Computer. |
| Die Brücke sagt `localhost does not resolve ...` | Ihr Computer bildet `localhost` anderswohin ab: Geben Sie `127.0.0.1` an. |
| Ein Zertifikatsfehler | Geben Sie die CA der Konsole mit `--ca` an. |

## Was das Etikett Experimentell entfernt

All das, hier mit seinen Belegen festgehalten: Eine Person hat es mit zwei echten KI-Clients auf gewöhnlichen Computern benutzt
(einer ist Claude Desktop); wie die Brücke die Protokollrevision des Clients behandelt, ist verifiziert, nicht geraten; der
Injektionskorpus wurde durch einen echten Client geschickt, und was das Modell tat, ist aufgeschrieben; die Sicherheitsprüfung hat
nichts Offenes gefunden; eine Version wurde mit eingeschaltetem MCP benutzt.

<!-- source-sha256: bfefe20bd1ad34d6fa5a7012d725b660d5f3e7043049ec167365bb3acc2db68c -->
