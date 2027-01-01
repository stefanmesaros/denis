# Exporting data: OpenObserve, SIEM (syslog) and Elasticsearch/OpenSearch

DENIS can push its data to [OpenObserve](https://openobserve.ai) so a customer who already runs it (for
logs, deep-packet-inspection output, etc.) can see network inventory, alerts and trends in the same console.

## Turn it on

```bash
export DENIS_OPENOBSERVE_USER='root@example.com'
export DENIS_OPENOBSERVE_PASSWORD='…'          # environment only, never a command-line flag
denis run --openobserve-url https://openobserve.example.com
```

| Option | Default | Meaning |
|---|---|---|
| `--openobserve-url` / `DENIS_OPENOBSERVE_URL` | off | server address only (no path, user name or query) |
| `--openobserve-org` / `DENIS_OPENOBSERVE_ORG` | `default` | organisation |
| `--openobserve-prefix` | `denis` | stream name prefix |
| `--openobserve-interval` | `15` | seconds between export cycles (5–3600) |

With systemd, put the two credentials in an `EnvironmentFile=` readable only by the service user.

## What is sent

| Stream | Contents | When |
|---|---|---|
| `denis_events` | every event and alert: kind, severity, score, summary, details, and the device's name/IP/MAC | as they happen |
| `denis_audit` | who changed what (sign-ins, edits, user and token administration) | as they happen |
| `denis_metrics` | 5-minute trend samples: devices, online, bytes in/out, alerts, per site | once a sample is 10 minutes old |
| `denis_assets` | the inventory, including the fields you maintain (owner, location, serial number, criticality, zone, Purdue level…) | when a device changes, and a full snapshot every 6 hours |

Timestamps are in `_timestamp` (microseconds), the field OpenObserve indexes on. History that already exists
is sent the first time you enable the export.

Demo data (*Load demo data*, Settings → Data) is fictional and is never exported: not its alerts, not its devices and
not its sites' trend samples (4.9.0; verified by in-process tests).

**Raised alerts (4.9.0).** When DENIS raises the severity of an alert that was already exported (the tunnel rule, see
[detection rules](detection-rules.md)), it sends one more document to `denis_events`: the same `id`, the new
`severity` and `score`, the details with the added reason, and two added fields, `"update": "raised"` and `raised_at`
(when it was raised, Unix seconds). `_timestamp` stays the alert's own time. Keep the newest document per `id` to
correct your copy (at least once, as everything here: rarely the same update arrives twice). An alert raised before it was exported is exported once, already raised, without these fields
(verified by in-process tests against a simulated endpoint).

## Behaviour you can rely on

* **DENIS never waits for OpenObserve.** Detection and the UI are unaffected by a slow or dead server; the
  exporter simply catches up later from its saved position (kept in the database, so restarts resume).
* **At least once.** After a crash a batch may arrive twice. Events and audit entries carry their `id`;
  de-duplicate on it if that matters for your dashboards.
* **Only a confirmed batch counts** (4.11.0): when the answer does not say how many documents were stored and how many were
  refused (it was cut short, or a proxy answered with its own page), the export is shown as failing and the same batch is
  sent again.
* **Health is visible**: the header shows `export ok 12s ago`, or `FAILING` with the reason underneath.
* Documents OpenObserve refuses (for example a field whose type clashes with an earlier schema) are logged
  and skipped rather than retried for ever.
* Trend samples that reach a master *late* from an agent (older than the newest sample already exported) are
  not exported.

## Security

* Credentials travel as HTTP Basic auth and are never logged or shown. Use **https://**; DENIS logs a
  warning if you use plain `http://` to another machine.
* Use a dedicated OpenObserve user that may only write to these streams.
* The audit log contains user names and the details of edits; treat the destination as sensitive.

## Not verified

The exporter is tested against a simulated OpenObserve endpoint (paths, authentication, batching, retry,
resume). It has **not yet been tried against a real OpenObserve server**: do that before promising it.

---

# SIEM export (syslog: CEF, LEEF or JSON)

*This sends DENIS's own events out. The other direction, DENIS receiving the log lines of your equipment, is the [Syslog input](syslog-input.md).*

Fully configured from the console — **Settings → Integrations → SIEM / Log export** — with no restart: turn it on, pick a
format and a transport, choose which streams to send, and use **Send a test message** to check a target
before saving it.

* **Format**: **CEF** (ArcSight; Splunk, QRadar, Wazuh, Microsoft Sentinel, Graylog and others parse it
  natively), **LEEF** (IBM QRadar's own format), or plain **JSON** (one object per message, for anything
  else — a custom collector, …). All three share the same RFC 5424 syslog envelope; only the body
  differs. For Elasticsearch/OpenSearch specifically, use the **Elasticsearch (Bulk API)** transport below
  instead of routing JSON through a syslog collector.
* **Transport**: **UDP** (one datagram per message, fire and forget), **TCP** (newline-framed, retried after
  a failure so the backlog arrives in order), or **TLS** (TCP wrapped in encryption — the usual choice
  crossing anything but a trusted LAN or a VPN). DENIS checks the
  collector's certificate against its built-in list of public authorities, not against the list of the operating system.
  For a collector with a certificate of **your own authority**, or one it signed itself, paste that certificate (PEM) into
  the settings (4.10.1): then only it is trusted, and the name in the certificate is still checked. Not checking at all is
  the last resort, an explicit opt-out. Both are for TLS syslog only: the certificate of Elasticsearch is always checked.
* **Send the length in front of each message** (4.10.1, TCP and TLS): octet counting, the framing RFC 5425 asks for over
  TLS. Off by default, so an existing collector gets what it got before. Switch it on for a collector that refuses
  messages that end with a line feed over TLS, for example the [syslog input](syslog-input.md) of another DENIS.
* **Streams**, each independently on or off:
  * **Events and alerts** — everything the detector raised (the same as every DENIS release before this
    one sent); `info`-level events are skipped as noise for a SIEM.
  * **Findings** — standing weaknesses (end-of-support software, known-exploited vulnerabilities, risky
    open ports, …). These have no natural sequence, so each one is sent once, the first time it is seen,
    and again if it clears and later comes back. Since 4.10.1 they are the open findings of the Findings page
    (looked at every five minutes): a risk somebody accepted is not sent, and the control-coverage findings are.
    The single rows of an imported vulnerability scanner are not sent.
  * **Audit log** — who changed what in the console. Since 4.10.1 each record also has the field `detail`: the details
    of the change as JSON text, at most 1,024 characters. They can name people, devices and addresses, never a password or
    key.
  * **Incidents** — one record per [incident](incidents.md) opened, escalated, acknowledged, resolved or re-opened,
    each with its `status` after the change (and, when resolved, its `disposition`); never a repeat for
    every alert already sent above through **Events and alerts**. Since 4.4 this stream goes through the same
    delivery queue as the notification channels ([Alerting](alerting.md#what-happened-to-a-notification)): a SIEM that
    is down for a while gets the records when it returns (for up to 24 hours), and a record that cannot be sent is
    listed under *Settings → Notifications → Deliveries*. Delivery is at least once: after a crash between sending
    and noting it, a record can arrive twice, so de-duplicate on `incidentId` together with the action and time.

A CEF message looks like this (LEEF and JSON carry the same fields, in their own format):

```
<163>1 2026-09-20T21:42:48Z denis-host denis - arp_conflict - CEF:0|DENIS|DENIS|1.13.0|arp_conflict|192.0.2.10 claimed by two devices|8|rt=1789940568000 cs1Label=score cs1=85 src=192.0.2.130 smac=02:00:5e:10:00:01 shost=Laptop-42 msg=+60 claims the gateway address; +25 first seen 2 min ago eventId=7
```

* Facility `local4`; syslog severity error / warning / notice for high / medium / low; CEF severity 1–10.
* Fields: `src` (IP), `smac`, `shost` (the device's name), `cs1` score, `eventId`, `site` (for agents), `basis` (three alert kinds, 4.10.0), `msg`
  the reasons behind the score or, for a finding, what to do about it, `rt`/`devTime` the event time.
* Like the OpenObserve export each stream runs from its own saved position in the database, so a dead SIEM
  never affects detection, and delivery is at least once (de-duplicate on `eventId` for events).
* **On what an alert rests (4.10.0):** an alert of `remote_access_tool`, `vpn_tunnel_start` or `ot_remote_access_path` carries
  `basis=<value>` (JSON: `"basis"`; ECS: `labels.basis`) with one of `content`, `content_best_guess`, `name`, `protocol_number`
  or `port`. `port` is a guess: only the port number was seen. `content_best_guess` is a match with a signature that is a best
  guess, not yet checked on real traffic. The same words are in the summary, for example "(port guess, content not seen)". An
  alert written before 4.10.0 has no `basis`. `basis` is not a field of the CEF dictionary; a SIEM that parses CEF strictly keeps
  it as an extension. The other alert kinds do not carry it.
* The demo data's alerts are never sent (4.9.0).
* **Raised alerts (4.9.0):** an alert sent before and raised since is sent once more as an update record: the same
  `eventId`, the new severity and score (`cs1`), the reasons with the added line, and the added field `update=raised`
  (JSON: `"update": "raised"`; ECS: `labels.update`). Replace your copy with the record that carries the mark. An
  alert raised before it was sent goes once, already raised, without the mark (verified by in-process tests with a
  UDP receiver). The update records follow the events stream: they are sent only while it is on.
* LEEF carries the sentence of the record as `summary` and names its time format as `devTimeFormat` (4.10.1).
* Text from the network (device names, hostnames) is escaped so it cannot forge a CEF/LEEF field or an
  extra record, in any of the three formats.
* Health shows in the header (`syslog ok …` / `FAILING`). Since 4.5 a target that fails shows `FAILING` with the
  error (a refused connection, an expired certificate) and keeps the time of the last success; before, the line
  kept saying `ok` with an ever older time. The count of records sent is since DENIS started.
* The first time the export is switched on, each stream starts from the beginning of what is stored: the whole event
  history and audit log are sent, up to 20,000 records every 15 seconds (documented; a "start from now" choice is
  not offered).
* Settings saved by an older release that a newer one no longer accepts (a rule that was tightened) keep the export
  running as configured: the settings page names what is wrong (`invalid` in `GET /api/siem`) and the header line
  shows `FAILING` with *The saved SIEM export settings are not valid any more* until they are corrected and saved.
  Before 4.5 such settings switched the export off without a word.
* On an HA pair only the leader exports (4.5): a node that lost its lease sends nothing and moves no position.
* **Send a test message** over UDP can only say *sent*: UDP has no answer, so a closed port or a collector that drops
  it looks the same (`unconfirmed: true` in the answer).

## The legacy `--syslog` flag

```bash
denis run --syslog udp://siem.example.com:514        # or tcp://…:6514, or tls://…:6514
```

Still works, for a headless install or a config-management script: CEF, the events stream only, exactly as
before. It only **seeds** the console's own setting, once, the first time nothing has been saved there yet —
after that, Settings → Integrations → SIEM / Log export is authoritative, and the flag is ignored on every later start.

---

# Elasticsearch / OpenSearch export (ECS over the Bulk API)

The same **Settings → Integrations → SIEM / Log export** page, transport **Elasticsearch (Bulk API)**: documents go straight
to an index or data stream via `POST .../_bulk`, shaped as [Elastic Common Schema](https://www.elastic.co/guide/en/ecs/current/index.html)
— no Logstash or Filebeat in between, and no syslog envelope. Selecting this transport switches the format to
`ecs` automatically; it is the only format this transport accepts.

* **Elastic URL**: the full base address, e.g. `https://es.example.com:9200`. Must be `https://` (or a
  loopback address, for local testing). A user name and password in the URL (`https://user:pass@…`) are refused
  since 4.5: they would be stored and shown in clear; use an API key. One saved before is never shown back.
* **Index or data stream**: where documents are written, e.g. `denis-events`.
* **API key** (optional): sent as `Authorization: ApiKey <key>`. Like every other secret in DENIS, the
  console never shows it back to you; saving the form again without retyping it keeps the one already stored,
  and an explicitly empty field clears it. Since 4.5 it is stored sealed in a row of its own (`siem.api_key`) like
  the other integration secrets, so it is not in a backup: after a restore, enter it again (the restore notice
  names it). A key an older version kept in the export settings is moved there at the first start.
* **Streams** (events/findings/audit/incidents) work exactly as for syslog, independently toggled, same cursor-based
  at-least-once delivery, same health line in the header.

A document's ECS field groups: `event.*` (kind, action, reason, severity 0–3, risk_score), `source.ip`/`mac`,
`host.name`, `observer.*` (DENIS itself, plus `observer.name` for the reporting agent/site), `user.name`, and
`labels.*` for anything else DENIS carries that has no dedicated ECS field (`eventId`, `assetId`, …) — ECS's
own place for free-form extension data, rather than inventing new top-level field groups.

```json
{"@timestamp":"2026-09-20T21:42:48Z","ecs":{"version":"8.11"},"event":{"kind":"event","category":["network"],"action":"arp_conflict","reason":"192.0.2.10 claimed by two devices","severity":3,"risk_score":85},"message":"192.0.2.10 claimed by two devices","source":{"ip":"192.0.2.130","mac":"02:00:5e:10:00:01"},"host":{"name":"Laptop-42"},"observer":{"product":"DENIS","vendor":"DENIS","type":"network-monitor","version":"2.9.0","hostname":"denis-host"},"labels":{"eventId":"7"}}
```

The answer of the Bulk API is read for each document (4.10.1; before, a request answered 200 counted as delivered,
whatever became of its documents). A document that Elasticsearch refuses for itself (400, for example a field that does
not fit the index mapping) is skipped, written to DENIS's log with the reason and counted in the export's health line
(`refused` in the API). When some documents were not taken for another reason (429 too busy, 401, 403, 5xx), when every
document was refused, or when the answer is not one of the Bulk API, the export shows as failing and nothing is skipped:
the documents are sent again. Each one has an id made of its own content (`create` with `_id`), so one that had arrived
is not stored twice in an index. The id of a finding is made of the finding and the time it opened (4.11.0), so one that is
sent again later is the same document. Findings and incidents go in requests of at most 500 documents, and what one
request delivered is not sent again when the next one fails. The number of answers must be the number of documents sent.
In a data stream that holds within its current backing index. The API key needs the
`create_doc` privilege for the index.

## Details from the console

Explanations that used to be printed on the console screens. The console shows a short version behind the small (i) button after the label it explains; "More in the docs" in it leads here.

* A report is a snapshot of your network at one moment: devices, findings, accepted risks, alerts, trends, the compliance overview and, from 4.8.0, the section AI use (see [AI visibility](ai-visibility.md#in-a-saved-report)). Reports are kept here on the DENIS server, so you can open, download or print last month's again, for an auditor or a customer.
