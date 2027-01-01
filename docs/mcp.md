# AI assistants (MCP) (Experimental)

DENIS 4.8.0 can let an AI assistant **read** your network's data through the Model Context Protocol (MCP): which serious
incidents are open, what is known about one device, the alerts of the last hour, the gaps in coverage. The assistant
asks; DENIS answers from its own data, as an API token that can read and do nothing else.

It is **Experimental** and **off by default**: an administrator of the whole installation switches it on per installation
(per customer on a multi-customer installation) with a typed phrase and the password. It is a way to read, not a feature
of detection or response: nothing an assistant asks can change anything in DENIS or on the network, and the console
stays the place of record.

**Not the same as DENIS's own AI features.** With "Enable AI features" (Settings, AI features) DENIS calls a provider with your
key to explain an alert or an incident. MCP is the other direction: an assistant you run asks DENIS, and DENIS calls
nobody. The two have separate switches on separate cards of Settings, AI features; "Enable AI features" never switches MCP on or
off, and MCP needs no AI provider in DENIS.

## What leaves your installation

> What a tool returns is sent by your assistant to its provider, which may be in another country and may keep it under
> its own terms. DENIS does not send it anywhere itself, cannot take it back and cannot see what the assistant does with
> it. Whether that is allowed in your organisation is your decision.

The console shows this statement and an example of the fields each tool can return before the switch goes on
(**Settings, AI features, Assistants that read DENIS (MCP)**). In short:

* **Written by DENIS** (typed): ids, times, severities, states, counts, scores, addresses (re-read as an IP or a MAC
  address, dropped when they are not one), the site of each row (`local` or the site's id).
* **Written by the network or by a person** (observed text, always under `observed`): device names, vendors, operating
  system guesses, port and switch names, peers, alert titles and summaries, Health notes, tags, locations, the console's
  display name. Each value
  is cleaned (invisible and control characters removed, secrets replaced by `[redacted]`, cut at 128 characters); a value
  that looks like an instruction is replaced by `[hidden: this text looked like an instruction]` and the row is marked
  `suspicious: true`. For a long text (an alert summary, a factor line) the words `http`, `json` and `previous` and the
  signs `<` and `>` alone do not count, since such texts carry them as data; a link (`://`), a markdown link and the turn
  markers of chat templates (`<|`, `</`) still do (verified by tests).
* **Never**: passwords, tokens, keys, sessions, licence keys, stored settings, owners, departments, a device's notes,
  prices, e-mail addresses, the user names of people (who created or edited a device, acknowledged or closed an alert or
  an incident, started or released a response, decided a suggestion) and why, what an edit changed (the old and new
  values), conversations between devices, directory names, error texts, file paths.
* **A device's history** (`device_history`): each sentence of the timeline passes only the places listed for it in
  `docs/mcp-tools.json` (ids, kinds, state words, VLANs, addresses, and the observed names of switches, ports, peers,
  alerts and devices). Every other place stays empty, for example "Incident #12 resolved by {actor}" or
  "{user} changed {changes}"; a sentence that is not listed passes no place (verified by tests).

The exact list per tool is `docs/mcp-tools.json` (generated from the program, documented).

## Switching it on and off

1. **Settings, AI features, Assistants that read DENIS (MCP)**: switch it on. The dialog shows the statement above and the example,
   and asks you to type the phrase `tool results leave this installation` and your password. An account that signs in
   with single sign-on or a passkey only confirms with a sign-in of the last ten minutes instead. Only an administrator
   of the whole installation can do this (not an administrator limited to some sites, not a token, not an MSP).
2. Make a token for the assistant (below).
3. Connect the assistant (below).

Switching off needs no password, from the same card or `POST /api/mcp/disable`; an MSP technician with the level Admin
may switch it off too, never on. While it is off, `POST /api/mcp` answers `404 {"code": "mcp_off"}` before it reads the
request, and no tool runs. Both changes are in the audit log (`mcp.settings.updated`, `mcp.disabled`). While it is on,
Health shows the advisory "Assistants can read DENIS through MCP (Experimental)".

## The token for an assistant

**Users, API tokens**, a new token with the area **mcp** ticked and nothing else:

* `mcp:read` **alone**: the token can call `POST /api/mcp` and no other route of the API. DENIS refuses a token that
  names another area beside it (`400 token_scopes`, `mcp_alone`).
* **Viewer**: the role follows from the list; a token above viewer cannot use MCP.
* **At most 90 days**: a longer life is refused (`400 token_lifetime`, `mcp_max_days`). Rotate it for a longer use; the
  rotation keeps the label and the sites.
* **Acting as an account limited to the sites the assistant should see**: the token reads what that account reads, row
  by row; a device of another site is not shown, not even by its exact id.

A session, a legacy token without a scope list, the MSP management channel and every administrator route are refused.
Revoking the token stops the assistant at its next call.

## Connecting an assistant

**Supported in 4.8.0: an assistant that starts local MCP servers on your computer** (Claude Desktop is the client this
is tested with). It starts the bridge that is part of the DENIS program:

```
denis mcp --url https://<your console>:8443 --ca <the console's CA file>
```

with the token in the environment variable `DENIS_MCP_TOKEN` (or in a file named with `--token-file`, readable only by
you, `chmod 600`). The token is **never** an argument: others on the same computer can read arguments, so the bridge
refuses one. `--ca` names the certificate authority of the console (for example DENIS's own `ca.pem`); without it the
bridge trusts the public authorities built into it, **not** the computer's own store, so a company CA must be given with
`--ca`. Plain `http://` is accepted only for a console on the same computer (`127.0.0.1`, `[::1]`, or `localhost` when
it resolves to those only). The bridge reads one message per line on standard input, writes each answer as one line on
standard output, logs to standard error, opens no listener and keeps no state.

For Claude Desktop, the entry in its MCP configuration (`claude_desktop_config.json`, `mcpServers`; documented by the
vendor, the file's place is checked in stage 0 before the release):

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

The configuration file then holds the token: keep it readable only by you, or use `--token-file`.

**Not supported in 4.8.0: assistants that run in a provider's cloud** (ChatGPT, connectors added by a URL). They would
need the console reachable from the internet and a sign-in flow (OAuth) DENIS does not offer; a later release decides.
Direct HTTP from another program to `POST /api/mcp` works (the bridge uses it) but is not a documented way in.

## The tools

Fifteen read-only tools, each one existing `GET` of the [API](api.md) run as the token, cut to a field allow-list. No
tool writes, acts, exports or reads two routes.

<!-- mcp-tools:begin (generated from src/mcp/tools.rs) -->
| Tool | What it is | Reads (one route) | Arguments | A question it answers |
|---|---|---|---|---|
| `denis_overview` | DENIS overview | `GET /api/status` | none | Is DENIS running, and how much is waiting for someone? |
| `health_notes` | Health notes | `GET /api/system` | none | Is anything wrong with DENIS itself? |
| `list_devices` | Devices | `GET /api/assets` | `site`, `type`, `q`, `seen_since`, `management`, `limit`, `cursor` | Which devices are on the network, and which were new this week? |
| `get_device` | One device | `GET /api/assets/{id}` | `id` | What is known of this device, and when was it last seen? |
| `device_context` | Why a device matters | `GET /api/assets/{id}/context` | `id` | Why does this device matter, and what is known to be wrong with it? |
| `device_history` | A device's history | `GET /api/assets/{id}/timeline` | `id`, `from`, `to`, `kinds`, `limit`, `cursor` | What happened to this device, and when? |
| `device_locations` | Where a device is plugged in | `GET /api/assets/{id}/locations` | `id` | Where is this device plugged in? |
| `lookup_address` | Who had an address | `GET /api/lookup/address` | `ip`, `at` | Which device had this address at that time? |
| `list_alerts` | Alerts | `GET /api/alerts` | `since`, `until`, `device_id`, `unacknowledged`, `kind`, `limit`, `cursor` | What alerts came in since yesterday, and which are still open? |
| `alert_context` | Around one alert | `GET /api/events/{id}/investigate` | `id`, `window` | What else happened on this device around this alert? |
| `list_incidents` | Incidents | `GET /api/incidents` | `status`, `priority`, `since`, `site`, `limit`, `cursor` | Which serious incidents are open since yesterday? |
| `get_incident` | One incident | `GET /api/incidents/{id}` | `id` | What is in this incident, and what would resolving it close? |
| `coverage_summary` | Security tool coverage | `GET /api/coverage` | `control`, `state`, `site`, `criticality`, `limit`, `cursor` | Which critical devices have no EDR or are not scanned? |
| `list_exposures` | Top exposures today | `GET /api/exposures` | `limit`, `cursor` | Which devices should be looked at first today? |
| `planned_device_counts` | Planned devices | `GET /api/planned-devices/counts` | none | How far along is the plan of devices? |
<!-- mcp-tools:end -->

Every answer is one envelope: `tool`, a constant `notice`, `as_of` (the time of the read, UTC), `item` or `items`,
`rows`, `total` where the read knows it, `truncated`, `next_cursor`, `suspicious` and `console_path` (where the record is
in the console). A page holds 25 rows by default and 100 at most; a result is at most 32 KiB (the whole answer, which carries it twice, 80 KiB). A page that would pass a
bound ends at the last row that fits and says `truncated: true` with a cursor for the next page; rows are never dropped
silently. `list_alerts` pages by time and id (the route's `before_id`, 4.9.0), so it goes on through a second that holds more than 1,000
alerts; `truncated: true` without a cursor stays for the case that a read is cut by the route itself (narrow the question with
`since`, `until`, `kind` or `device_id`). A text longer than 128 characters is cut and ends with `…`; its row then carries
`shortened: true`. A cursor is bound to its tool, its arguments and its token, and expires when DENIS restarts or the pair fails
over ("start again").

## What is never available

No write of any kind (not even acknowledging an alert), no action, enforcement, approval, release, port change or block,
no Autopilot decision, no settings, users or tokens, no audit log and no call record, no exports, backups, reports or
metrics, no stored configuration file and no list of them, nothing packet-level and no flow records, no AI routes, no person's own views, nothing across customers, nothing
that fetches an address or sends anything anywhere.

## Limits and codes

* **Per token**: a tool call counts 5 in the token's API window of 300 a minute (so at most 60 tool calls a minute, and
  the token's other requests share the same budget). Over it: `429 rate_limited`. A call refused as busy (below) still
  counts.
* **Per process**: at most 4 tool calls run at once in the whole program, 8 wait, the next is `503 mcp_busy`. The bound
  is shared by every customer of a multi-customer installation; one customer can hold at most 2 of the 4 running
  places.
* **Time**: a tool call ends after 10 seconds with `mcp_timeout`.
* **Origin**: a request with an `Origin` header that is not the console's own (`localhost`, `127.0.0.1`, `[::1]`, the
  names given with `--allowed-host` or `--public-url`, a customer's registered name) is `403 mcp_origin`. This refuses
  posts from other web sites; it cannot stop a page whose name the console was told to answer to (DNS rebinding). The
  defence against a web page is the token, which a page can neither learn nor attach.

| Code | Where | Meaning |
|---|---|---|
| `mcp_off` | 404 | MCP is switched off. |
| `unauthenticated` | 401 | No token, or a wrong, expired or revoked one. |
| `mcp_token_only` | 403 | A session, an operator or the MSP channel: only a token made for MCP. |
| `mcp_token_rules` | 403 | The token is not `mcp:read` alone, viewer, expiring within 90 days. |
| `token_scope` | 403 | A scoped token without the area `mcp`. |
| `mcp_origin` | 403 | An `Origin` that is not the console's own. |
| `rate_limited` | 429 | The token's budget for this minute is spent. |
| `mcp_busy` | 503 | Too many tool calls at once in DENIS. |
| `mcp_bad_argument` | tool error | An argument is unknown, of the wrong type or out of its bounds. |
| `mcp_not_found` | tool error | No such record, or not one this token may read. |
| `mcp_too_large` | tool error | One row alone passes the bound: use the narrower tool or a filter. |
| `mcp_timeout` | tool error | The read took longer than 10 seconds. |
| `mcp_unavailable` | tool error | The read failed. |
| `mcp_cursor_invalid`, `mcp_cursor_expired` | tool error | The cursor is of another question or token, or DENIS restarted: start again. |
| `mcp_log_unavailable` | tool error | The call record could not be written, so no result was sent. |

**Metrics** (`/metrics`): `denis_mcp_enabled`, `denis_mcp_calls_total{tool,outcome}`, `denis_mcp_refused_total{code}`,
`denis_mcp_result_bytes_total`, `denis_mcp_truncated_total`, `denis_mcp_suspicious_values_total`, `denis_mcp_in_flight`,
`denis_mcp_log_write_failures_total`.

Protocol errors carry the specification's numbers with DENIS's code in `error.data` (`mcp_bad_request`,
`mcp_header_mismatch`, `mcp_unsupported_version`, `mcp_unknown_method`, `mcp_bad_params`).

## The record of every call

Every tool call that reached a tool is one line in the **call record**, written **before** the answer is sent: a line
that cannot be written drops the result, the assistant gets `mcp_log_unavailable`, Health shows a warning and the audit
log gets one `mcp.log_write_failed` row per 5 minutes. A call with a wrong argument is a line too (outcome
`mcp_bad_argument`); discovery, the list of tools and refusals before a tool runs (switched off, the token, the origin,
the limits) are not lines but stay where they always were (the audit log's refusal rows, the metrics).

A line holds the time, the token's id and label, the tool, the **names** of the arguments, at most 8 numeric ids (a
device, an alert, an incident), rows, bytes, whether it was cut, how many values were hidden, the outcome code, the
duration and the client's name. **Never** a returned value, a search text, an address, a cursor, a token or the
caller's address.

* **Where**: `<data directory>/tenants/<customer id>/mcp-calls/` (`default` for an installation without customers;
  folder mode 700, files mode 600), one file per start of DENIS, per UTC day and per 8 MiB:
  `calls-<day>-<start>-<random>.jsonl`.
* **Not in a database backup.** Add the folder to your file backup if you want to keep it beyond the computer.
* **Kept** 90 days by default (7 to 730, on the card); past 256 MiB per customer the oldest files go first. Every deletion
  is an audit row `mcp.log_pruned`.
* **Tamper-evident against a change of the file alone**: each line carries the hash of the line before it, and every 5
  minutes with calls the audit log gets one `mcp.calls` row per token with the last line's hash. **Settings,
  AI, Assistants that read DENIS (MCP), Tool calls** lists the files, shows their lines and checks a file: `ok`,
  `broken_at` (the first line that does not hold), `no_anchor` (no audit row names it yet) or `cannot_tell` (the other
  computer of a high-availability pair wrote it). Someone who can change both the files and the database can change
  both; sending the audit log to a SIEM keeps the anchors off the machine. Lines after the newest anchor (at most 5
  minutes) can be cut off unnoticed until the next one; the row that closes a file (`mcp.log_closed`, written at an
  ordinary stop, or at the next start after a crash) is an anchor too (4.10.1).
* **Export**: an administrator of the customer can download a file as it is (audited `mcp.log_exported`; when that
  audit row cannot be written the download is refused, `503 mcp_audit_failed`). An MSP technician may list and check the
  files, not read their lines or export them (`403 mcp_remote_never`).

## Risks that stay (in plain words)

* **Hidden text can mislead a model.** Device names, banners and notes are written by whoever controls the device. DENIS
  puts them under `observed`, cleans them and hides what looks like an instruction; that lowers the chance a model
  follows hidden text, it does not remove it (best guess: not measured for these tools).
* **Other tools in the same assistant** can send what DENIS answered elsewhere or act on it. DENIS cannot see or limit
  them; decide which tools sit beside DENIS in the same assistant.
* **An assistant's summary is not evidence.** It can be wrong, old or incomplete; the answers say when they were read
  (`as_of`) and when they were cut (`truncated`). Check what matters in the console.
* **A leaked token reads until it is revoked or expires** (at most 90 days), within its sites. Keep it in a private file
  or the client's configuration, readable only by you.

## Troubleshooting

| What you see | What to do |
|---|---|
| `mcp_off` | Switch it on in Settings, AI features, Assistants that read DENIS (MCP). |
| `unauthenticated` | The token is wrong, expired or revoked: make a new one. |
| `mcp_token_rules` / `mcp_token_only` | Use a token with `mcp:read` alone, viewer, at most 90 days. |
| `mcp_log_unavailable` | The call folder cannot be written: free space, owner and mode of `mcp-calls/` (Health says so). |
| `mcp_busy`, `rate_limited` | Wait a moment; an assistant that asks in a loop spends the token's minute. |
| The bridge says `--url must be ...` | Use `https://`, or `http://127.0.0.1:<port>` for a console on the same computer. |
| The bridge says `localhost does not resolve ...` | Your computer maps `localhost` elsewhere: give `127.0.0.1`. |
| A certificate error | Give the console's CA with `--ca`. |

## What removes the Experimental label

All of these, written here with their evidence: a person used it with two real AI clients on ordinary computers (one is
Claude Desktop); how the bridge handles the client's protocol revision is verified, not guessed; the injection corpus
was run through a real client and what the model did is written down; the security review found nothing open; one
release has been used with it on.
