# AI visibility

DENIS can tell you which devices on your network talk to which AI services, and which devices run an AI server of
their own. It does this from **metadata only**: the names a device looks up, the server name of a secure connection,
and how many bytes went out and came back. It never reads, keeps or shows what was said.

This page covers the **AI service catalogue** (the list of names DENIS knows as AI services), your **policy per AI
service** (the decision per service, "Your decision" in the console) and the **alerts** that use both, the opt-in **AI use
overview** (which device used which AI service on which day; off by default) with its page, its settings and its section
in saved reports, and **local AI servers**. The sentence every screen of it carries: **DENIS sees that a device talked to
an AI service, never what was said.**

Where it lives in the console: **Governance, AI services** (`#ai-services`), the switch and the retention in
**Settings, Data, AI use overview** (`#settings/data/ai-use`), a line in the device window, a card on the Dashboard, a row
in Health, and the section "AI use" of every report you save. The AI that DENIS itself uses (Settings, AI features) is a
different thing: see "DENIS's own calls" below.

## What is seen, and what is not

| Seen | Not seen |
|---|---|
| Which device looked up a name that is on the catalogue (needs [passive DNS](passive-dns.md)) | What was sent: the question, the answer, a file, an image, a voice |
| The server name of a secure connection, when the capture setting for names on the wire is on | Which model answered |
| How much a device sent to and received from an address it looked up (needs `--flows`) | Which account: a company account and a personal one use the same names |
| Which devices on your network run an AI server (port scan), and whether the internet reached it | Whether a name shared with other use (a suite, a company site) was the AI part: DENIS says "may include AI" and cannot tell |
| | Names hidden by DNS over HTTPS, Encrypted Client Hello or a VPN |
| | An assistant that runs inside an app on the device (no network traffic) |
| | What an agent did next: separate connections are separate rows |

Everything to a cloud AI service is encrypted, and DENIS does not break the encryption. It does not promise to see
"what is sent to" any service. It sees that something went, how much, and from which device.

## The catalogue

The catalogue is a short, sourced list: `data/ai_services.json`, made by `tools/ai-services/gen.py` from
`tools/ai-services/services.tsv`. Every service has:

* `names`: domain names. A name covers everything under it (`chatgpt.com` covers `files.chatgpt.com`); the most specific
  listed name wins, so an API host under a shared company name is told apart. Matching is on whole labels, never on
  part of a word.
* `kind`: `chat`, `api`, `coding`, `media`, `agent`, `suite`, `device` or `router`.
* `ai_only`: `true` when the names carry AI use only. `false` marks a name shared with other use. It is shown as "may
  include AI" and is never counted as AI use.
* `basis`, `source`, `read`: how sure the row is, the address it comes from and the date it was read.
  **documented** means a vendor or standard document says so; **best guess** means practice, a third-party source or
  an inference; **verified** means seen on real traffic or equipment. Nothing in the catalogue is verified yet. A row
  is as sure as its weakest name. The generator refuses a row without a source address or a read date.

The list is **not complete, and cannot be**: names change, new services appear, and some use shared names. The
catalogue holds the large services and the ones that publish their network names; image, voice and video services,
most coding tools, writing assistants, browser assistants, smart-speaker assistants and hosted agent platforms are
**not in it yet** because their names have not been read from each vendor. Add them as your own rows (below).

The catalogue ships with the program. DENIS never downloads a third-party list. While you have switched on **Settings,
Data, "Update the shipped lists automatically"**, a newer catalogue arrives through the same signed file as the other
shipped lists (`lists.json`, checked against the release key; an older or much smaller file is refused and the previous
list stays). When only the AI part of that file fails its check, the other lists in it are still taken, the AI service list
in use before stays (the shipped one if none was taken before), and Health names the refused part (code
`ai_catalogue_refused`) with the reason. With that switch off, the catalogue is the one that came with your version.

### Your own rows, and switching a shipped row off

`GET /api/ai-services` shows the catalogue in use. `PUT /api/ai-services` (an administrator signed in to the console,
never an API token) replaces your own rows and the list of shipped services that are switched off:

```json
{"own": [{"name": "Our model server", "names": ["models.example.org"], "kind": "api", "ai_only": true}],
 "off": ["poe"]}
```

The whole change is refused if any part is wrong. The answer is `400` with `{error, code, detail}`:

| Code | Meaning |
|---|---|
| `ai_catalogue_name_invalid` | A name is not a domain DENIS can match: an address, a single word, or a public suffix such as `co.uk`. `detail` names it. |
| `ai_catalogue_row_invalid` | A row has no name, no domain, or a kind that is not one of the eight. |
| `ai_catalogue_too_many` | More than 40 own rows or 400 own names. |
| `ai_catalogue_duplicate` | A name or a row is listed twice. |
| `ai_catalogue_unknown_service` | A switched-off id is not in the shipped list. |

A change is written to the audit log as `ai_catalogue.change` with counts only, no names. The catalogue is one per
installation: a tenant's console cannot change it.

In the console this is the card **AI service list** in Settings → Data (`#settings/data/ai-list`; the page AI services
links to it with "Change the list"). It shows the date of the list and where the shipped rows come from, your own rows
(name, vendor, kind, domain names) and the shipped rows you switched off. An administrator of the whole installation adds,
edits and removes own rows and switches a shipped row off and on again; every edit stays in the card until **Save the list**
sends it as one change, so a refusal leaves everything as you typed it and names the fault in its own sentence. The bounds
(40 own rows, 400 names) are the ones the server states. Everybody else, a site administrator and an MSP technician
included, reads the card but cannot change it. Nothing is kept in the browser.

### DENIS's own calls

When you set a key for "Explain with AI", the computer DENIS runs on calls an AI provider. That is DENIS working for
you, not an AI service in use on your network. The DENIS host is excluded by its own addresses: a name it looks up is
never judged as AI use, whatever the name.

### When the list is old

If the catalogue in use is older than 180 days, Health shows a warning. It names the age and what to do: update DENIS or
switch on the automatic update of the shipped lists. It does not say that anything is wrong with your network.

## Your policy per AI service

For every service of the catalogue you decide one of three things, for the whole tenant and, where you need it, per site:

| Decision | What DENIS does |
|---|---|
| **Allowed** | Counts the use. Never an alert for using it. |
| **Not allowed** | An alert (medium) once per device and day, on every day a device uses it, also while DENIS is still learning. |
| **Not reviewed** (the default for every service) | Learns in silence while DENIS learns your network; after that, an alert (low) the first time each device uses it, then never again for that device. |

`GET /api/ai-services/policy` (every signed-in user, API tokens included) shows every service of the catalogue with the
decision for the whole tenant, the decisions per site you may see, and who saved the policy when. `PUT
/api/ai-services/policy` (an administrator of every site, signed in to the console, never an API token) replaces it:

```json
{"services": {"openai-chatgpt": "allowed", "deepseek": "not_allowed"},
 "sites": {"branch-office-agent-id": {"openai-chatgpt": "not_allowed"}},
 "quiet_allowed_uploads": false}
```

A site is named by its agent id; `""` is the local site. A site's decision wins over the tenant's for that service. The
whole change is refused if any part is wrong, with `400` and `{error, code, detail}`:

| Code | Meaning |
|---|---|
| `ai_policy_decision_invalid` | A decision is not `allowed`, `not_allowed` or `not_reviewed`. |
| `ai_policy_unknown_service` | A service id is not in the catalogue in use (shipped rows and your own rows). |
| `ai_policy_unknown_site` | A site is neither `""` nor the id of one of your agents. |
| `ai_policy_too_many` | More than 64 sites, or more decisions in one scope than the catalogue has services. |
| `ai_policy_changed` (`409`) | The body named `if_at` (the `at` the caller read) and the stored policy is newer: someone else changed it. Read it again. Without `if_at` the policy is replaced as before. |

A change is written to the audit log as `ai_policy.change` with counts only, no service or site names, and applies to
the detection within seconds. The policy belongs to each tenant: on an MSP installation every customer decides their own,
and the MSP's technician can read it and never change it.

## Alerts

| Rule | When | Needs |
|---|---|---|
| [`ai_service_first_use`](detection-rules.md#ai_service_first_use-an-ai-service-used-for-the-first-time-needs-passive-dns-or-the-capture-of-server-names) | A device uses an AI service, judged by your policy (above). | passive DNS, or the capture of server names |
| [`upload_to_ai_service`](detection-rules.md#upload_to_ai_service-a-large-upload-to-an-ai-service-needs---flows-and-passive-dns) | A device sends 20 MB or more in a day to one AI service; for a service marked Allowed only from 200 MB, or never when `quiet_allowed_uploads` is set. Both thresholds are best guess and can be changed on the Rules page. | `--flows` and passive DNS |
| [`ai_service_from_unusual_device`](detection-rules.md#ai_service_from_unusual_device-an-ai-service-used-by-a-server-or-an-industrial-device-needs-passive-dns-or-the-capture-of-server-names) | A server, NAS, hypervisor, storage system, camera, printer, industrial device or a device at Purdue level 3 or below uses an AI service. Your policy does not silence it. Never quieted for industrial devices. | passive DNS, or the capture of server names |

How sure an alert is: the matching of a name to a service is **documented** for the rows whose basis says so, and **best
guess** for the others (each alert gives the row's basis). That a name was seen is what DENIS observed. None of these rules
has been **verified** on real traffic yet.

What every AI rule keeps to:

* **Names only.** A name is matched against the catalogue in memory and forgotten; a name that is not on it is never kept.
  The rules only use names DENIS already reads (passive DNS, and the TLS server name when the capture of names on the wire
  is on); they never make the capture larger.
* **A shared name is never proof.** A row with `ai_only: false` ("may include AI") never raises an alert. If you want such a
  name judged, add an own row with `ai_only: true`.
* **No user names in alerts.** An alert travels to API tokens, the MSP's technician, notifications and exports. Which user
  was behind a device is shown in the device window, under the identity setting (`identity_visible_to`), not in the alert.
* **No scoring of people.** The rules judge a device and a service, never a person's character or productivity.
* **The DENIS host is never judged**, and neither are a local DNS server's lookups (they are its clients').
* **New rules are held.** On an installation that already existed they arrive switched off with the mark *New in 4.8.0*;
  on a new installation `ai_service_first_use` and `upload_to_ai_service` are off until you accept them, because they are
  monitoring of people at work. `ai_service_from_unusual_device` is on for a new installation: it judges servers and
  industrial devices, not people.

## The AI use overview

Off by default. When an administrator switches it on, DENIS keeps **one line per device, AI service and day**:
connections, bytes out and in, how the names were seen, the hours of the day it was used, and the first and last time.
It keeps no name that is not on the list of AI services, no address, no user name and no content. Alerts about AI
services work without it.

* **The day** is the day of the device's own site (its time zone), or of this server when the site has none.
* **Seen and attributed** are kept apart. A service is *seen* when a name on the list was looked up by the device (DNS
  answer) or sent as a TLS server name. The bytes are *attributed*: counted by the address the device looked up, so when
  one address serves several names, some bytes may belong to another site (best guess, `bytes_basis:
  "dns_answer_of_address"`). While following connections is off, bytes are not counted (`null`, never 0).
* **Never recorded**: names shared with other use (the "may include AI" rows), the DENIS host, a local DNS server's
  lookups. Servers and industrial devices are recorded.
* **Bounds**: at most 32 services per device and day and 500,000 lines per tenant. At the bound a line that exists is
  still updated and a new one is not recorded; what is skipped is counted (`limits.dropped_24h`). A device that hides
  the names it looks up (DNS over HTTPS, Encrypted Client Hello, a VPN) is missing here, not zero.
* **How long**: 30 days by default, 1 to 90, never longer than the general retention. **Switching off deletes
  nothing**: nothing new is recorded and the lines age out. Only "Delete all" (`DELETE /api/ai-use`) removes them now; it
  asks your password again (or, for an account without one, a sign-in of the last ten minutes) and also drops the
  lines still waiting to be written, so none comes back afterwards. Deleting a device, or removing a site, removes the
  lines of those devices, including the ones still waiting; merging two devices adds the lines together on SQLite and
  on PostgreSQL alike; "Erase all data" empties it.
* **User names** are never stored. They are joined when you read, from the sign-ins (RADIUS accounting) of the device
  that overlap the day, and shown only to a person whose role is at least the one set for sign-ins
  (`identity_visible_to`; editors by default). An API token and the MSP's technician never see them (`identity:
  "hidden"`); with no sign-in source the answer says `identity: "none"`. The summary for the Dashboard never holds a
  user name.

**In the device window and on the Dashboard.** While the overview is on, a device's window shows what that device used. In
**Overview**, one line under the asset information names up to three AI services, each as a link to its row on the AI services
page: **daily** means it was used on 5 or more of the last 7 days, otherwise the number of days it was used in the period
(**3 days**, **1 day**); more than three end in "and 2 more". In **Traffic**, above the connections, the card **AI services** lists
per service your decision (a mark, the word and a border form, never colour alone), the days it was used, the hours of the day it
was used (always the words, for example "between 08:00 and 19:00", with a strip of 24 cells beside them; no hour is called late or
unusual), the first and last time, the bytes sent and received (marked **≈**: a best guess, counted by the address the device
looked up; "not counted" while following connections is off), how DENIS saw the name, and a link to the open alert when the device
sent 20 MB or more to the service in one day. Under the table: who was signed in on the device in that time (only for a person the
identity setting allows; otherwise a line says it is hidden; nothing when there is no sign-in source), the sentence that DENIS sees
that a device talked to an AI service and never what was said, and a link to all AI services. While the overview is off, the line in
Overview says "not recorded (the AI use overview is off)" with a link to *Settings, Data*, and Traffic draws nothing. The **Dashboard**
card **AI on your network** (the third card of the last row) exists only while the overview is on: "4 devices used 6 AI services
this week", at most six services with their first devices, and for each *This is fine* (an administrator of the whole installation;
it sets Allowed for the whole network, with **Undo**), *You said this is fine*, *You said no* or, for anyone else, *Not decided yet*.
When a device has an owner set, **Show for** adds *Devices of <owner>*, and each service then carries one factual line ("Used on 5 of
the last 7 days, last ..."); nothing is compared, judged or blocked. These screens are read-only views of the record described
above. How sure DENIS is about the figures: documented for the list, best guess for the bytes; nothing is verified on real traffic yet.

| Route | Who | What |
|---|---|---|
| `GET /api/ai-use?days=&site=&department=&device_type=` | every reader (API tokens: area inventory) | one row per service used in the period, with your decision, devices, users, sites, days active, bytes |
| `GET /api/ai-use/services/{id}` | every reader | the devices of one service |
| `GET /api/ai-use/summary?days=&owner=` | every reader | the Dashboard card (no user names) |
| `GET /api/ai-use/export.csv` | every reader | one line per device, service and day; at most 50,000 lines (10,000 for a token) |
| `GET /api/assets/{id}/ai-use` | every reader of the device's site | the device window |
| `GET /api/ai-use/settings` | every reader (area settings) | the switch, the retention, what is recorded now |
| `PUT /api/ai-use/settings` | an administrator of every site, signed in (never a token, never the MSP's technician) | `{enabled?, retention_days?}` |
| `DELETE /api/ai-use` | an administrator of every site, with the password again (the MSP's technician at the level Admin, with a second factor of the last ten minutes) | removes every line |

Switching, the retention and delete-all are written to the audit log (`ai_use.settings`, `ai_use.purge`, the export as
`ai_use.export`) with counts only. **Tell your users** before you switch it on: see Privacy below. Nothing about AI
traffic is verified on a real network yet: the figures are what the record holds, not a measurement DENIS checked.

### The page, the settings and Health

* **The page** (Governance, AI services; see the [console tour](tour.md#ai-services)) has one row per service used in the
  period: your decision, devices, users (only where you may see them), sites, days used, and bytes marked as a best guess.
  Click a service to unfold its devices. An administrator of the whole installation sets the decision in the row; the
  page works for the decisions even while the overview is off. Shared names ("may include AI") are listed and never
  counted. **Export CSV** gives one line per device, service and day (columns in the [API](api.md)).
* **Settings, Data, AI use overview** holds the switch (off by default; switching **on** asks once, with the sentence about
  monitoring of staff), the time the lines are kept (1 to 90 days, default 30, never longer than the general retention),
  what is recorded now, which names DENIS reads (passive DNS, server names on the wire, following connections) and
  **Delete all AI use records**. Only the customer's own administrator can change it; an MSP technician cannot.
* **Health** has the row "AI use overview" (on or off, lines and devices recorded) and two warnings, neither of which says
  anything is wrong with the network: `ai_use_no_source` (the overview is on but DENIS reads no names, so it records
  nothing: switch on passive DNS or the capture of server names) and `ai_use_at_limit` (lines were skipped at the limit of
  500,000: shorten the time the lines are kept or delete them).

### In a saved report

Every report you save (by hand or on the schedule) gets the section **AI use**, after Alerts. It is made when the report
is saved and is then **frozen** like every other part of the page: a decision you change later, or lines you delete later,
do not change a report already saved. The live report ("Open a live report without saving it") does not carry it.

* The period and "Decisions as they stood when this report was saved (last saved by ... on ...)", and the date of the list
  of AI services.
* "10 devices used 6 AI services. Decisions: 2 allowed, 1 not allowed, 3 not reviewed." and one row per service: kind,
  decision, devices, days used, bytes sent and received (best guess, or "not counted" while following connections is off)
  and how sure the list row is (documented, best guess or verified).
* **Devices per service**: at most ten device names for each, most days first, with the site, then "and N more".
* **Uploads above the threshold**: the `upload_to_ai_service` alerts of the period (day, device, service, bytes that day,
  threshold, alert number and whether it is acknowledged).
* **AI servers on the network**: the devices on which the port scan found one, how sure (confirmed by its answer, or port
  guess), and whether the internet reached it in the period.
* **What this section cannot show**: the five limits below and the sentence "This is an inventory, not a statement about
  compliance with any law or standard."

**Never a user name**, because a saved report is mailed and shared by link. With the overview off at that moment the part
about services is one sentence saying so; the uploads and the AI servers stay (they come from alerts and the port scan,
which work without the overview). With nothing at all to say the section is left out. A report is as old as its date: the
decisions and the figures are those of that day.

### How sure, in one place

The same three words are used on this page and in the console. **documented**: a vendor or standard document says so.
**best guess**: practice, a third-party source or an inference (every byte figure is one, because bytes are counted by the
address a device looked up). **verified**: seen on real traffic or equipment. Nothing about AI traffic, the AI rules, the
overview or local AI servers is verified on a real network yet. The overview carries no "Experimental" label: it is opt-in
and off by default.

### Limits, said plainly

* DENIS does not see what was said, which model answered, or whether a company account or a personal one was used.
* A device that hides the names it looks up (DNS over HTTPS, Encrypted Client Hello, a VPN) is missing, not zero.
* The AI part of a suite is not counted; an assistant inside an app makes no traffic of its own.
* The list of AI services is short and sourced, not complete, and bytes are counted by the address a device looked up.
* The overview is an inventory, not a statement about compliance with any law or standard.

## Privacy

AI use is personal data. In a company, which AI service a person uses and when is monitoring of staff. Many countries
require a legal basis, a proportionality test before you start, and telling your staff; in some countries a works
council has a say. **This is not legal advice**: ask yours. What DENIS does to keep this small:

* It is **off by default**, and switching it on asks once and says so.
* It keeps **metadata only**: one line per device, service and day, with counts and times. No content, no address, no name
  that is not on the list of AI services, and **no user name** (a user is joined from sign-ins only when you read, and only
  for a person whose role may see them).
* It keeps the lines for **30 days** unless you choose 1 to 90, and you can delete them all at once.
* It never ranks or scores a person: there is no "top users" list.
* The catalogue holds no customer data, and DENIS sends no names or counts to any outside service to classify them.

## AI servers on your own network

Many people run an AI server themselves (Ollama, LM Studio, ComfyUI, a vector database, an automation tool). Such a
server is often reachable by every device on the network, and sometimes from the internet, without a password. DENIS
finds them in two ways, and tells you how sure it is:

| Wording | What it means | How sure |
|---|---|---|
| `Ollama (port guess)` | A device has the port open that Ollama usually uses (11434). Ports may be changed, and a port number never proves a service. | best guess (IANA registers 11434 for Ollama, so the port is documented; that this device runs it is a guess) |
| `Ollama, confirmed by its answer` | The service answered a single plain `GET /` with `Ollama is running` in the device's latest port scan. DENIS keeps the time of the scan with the answer; after a later scan in which the answer was not read again (the port did not answer in time, or another service answers there now), it is a port guess again until Ollama answers once more. | documented (that is the answer Ollama's own documentation describes); not yet seen on real equipment by DENIS |

The ports are: 11434 (Ollama), 1234 (LM Studio), 7860 (Gradio, also text-generation-webui and Langflow), 8188
(ComfyUI), 6333 (Qdrant), 19530 (Milvus), 5678 (n8n), 9931 (llama.cpp server). Apart from Ollama these ports are **best guess**. Ports 3000,
8000, 8080 and 8888 are not AI ports (many other things use them): there only the page title decides, and only while
the service probe (Settings, Capture, Certificates and web pages) is on: "Open WebUI", "ComfyUI", "vLLM" and "Jupyter" are recognised that way.
A title counts while the probe read it at most 14 days before the device's latest port scan; an older one, or one read
before 4.10.1 and not again since, counts for nothing until the probe reads it again.
Jupyter is a notebook server, not an AI server: it is named the same way, but its role is "notebook server" and the
alert says **Notebook server reachable from the internet, password: cannot tell**.

How it works, and what it does not do:

* The port scan checks these ports like any other port. It never runs under `--passive-only`, never on industrial
  devices and never on ranges you excluded, exactly as before.
* For Ollama, DENIS makes one plain `GET /` request on port 11434 of a device whose scan found that port open. It
  asks nothing else: no model list, no prompt.
* A device with a confirmed AI server carries the role "AI server" in the reasons of its type guess ("notebook
  server" for Jupyter). Its type is not changed. A port guess alone never makes a role. In the alert's details,
  `ai_server.kind` is `ai` or `notebook`.
* The alert "inbound from public" (a connection opened from the internet to a device) names the server in its
  evidence. Where the answer proves that no password was asked (Ollama has no sign-in and answered an anonymous
  request), the alert says: **AI server without a password reachable from the internet**. Where DENIS named the server
  by a page title it says "password: cannot tell"; for a port guess it adds nothing about a password.
* Since 4.11.0 a confirmed AI server is also a standing [finding](detection-rules.md#ai-servers-as-findings) on its device:
  `ai_server_present` (low), and `ai_server_open` (medium) because its start page answers without a sign-in. A port guess or
  a page title alone makes no finding.
* The fix is on the side of whoever runs the server: let it listen on the local address only, or put it behind a
  proxy that asks for a password. DENIS does not change the server.
